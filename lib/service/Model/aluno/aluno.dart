// ignore_for_file: avoid_print

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sistema_tcc_final/service/Model/user/class_usuario.dart';
import 'package:sistema_tcc_final/service/escola.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';

class Aluno extends Usuario {
  // --- 1. Propriedades/Atributos Principais (Privados) ---

  // Informações Imutáveis
  final int _matricula;
  final String _nomeCompleto;
  final String turma;

  // Informações Mutáveis
  String? _telefone;
  final List<double> _notas;
  int _faltas;
  int aulasRegistradas;
  int faltasJustificadas;
  String statusMatricula;
  int totalIntervencoes; // registros em alunos/{id}/intervencoes
  bool temAcesso; // já tem conta para entrar no app
  // Disciplinas que cursa: só nelas o aluno entra na chamada e no lançamento
  // de notas. Editadas na ficha do aluno (gestão).
  List<String> disciplinas;

  // Indicadores usados pelo modelo de evasão (TCC)
  double? _frequencia; // % de presença; null = nenhuma aula registrada
  double? notaMediaGeral; // 0 a 10, mantida pelo app ao lançar notas
  String? faixaRenda; // 'baixa' | 'media' | 'alta' | null (não informada)
  double _renda; // campo antigo (R$); a API converte para faixa se preciso

  // Resultado da IA — gravado SOMENTE pela API (o app só lê)
  double? _riscoEvasao; // fração das redes que preveem evasão (0 a 1)
  String? classificacaoRisco;
  List<String> fatoresRisco;
  String? perfilRisco;
  String? motivoRisco;
  DateTime? riscoAtualizadoEm;
  String? versaoModelo;

  // --- 2. Construtor ---
  Aluno({
    required String idAuth, // Agora o ID obrigatório é o do Firebase Auth
    required int matricula,
    required String nomeCompleto,
    required String email,
    required this.turma,
    double? frequencia,
    double renda = 0.0,
    this.notaMediaGeral,
    this.faixaRenda,
    double? riscoEvasao,
    String? telefone,
    List<double>? notas,
    int? faltas,
    this.aulasRegistradas = 0,
    this.faltasJustificadas = 0,
    this.statusMatricula = StatusMatricula.ativo,
    this.totalIntervencoes = 0,
    this.temAcesso = false,
    List<String>? disciplinas,
    this.classificacaoRisco,
    List<String>? fatoresRisco,
    this.perfilRisco,
    this.motivoRisco,
    this.riscoAtualizadoEm,
    this.versaoModelo,
  }) : _matricula = matricula,
       _nomeCompleto = nomeCompleto,
       _telefone = telefone,
       _frequencia = frequencia,
       _renda = renda,
       _riscoEvasao = riscoEvasao,
       _notas = notas ?? [], // Se não passar notas, inicia vazia
       _faltas = faltas ?? 0,
       disciplinas = disciplinas ?? List.of(disciplinasDaEscola),
       fatoresRisco = fatoresRisco ?? [],
       super(id: idAuth, nome: nomeCompleto, email: email, perfil: 'Aluno');

  // --- 3. Getters (Para Leitura no resto do App) ---
  int get getMatricula => _matricula;
  String get getNomeCompleto => _nomeCompleto;
  String? get getTelefone => _telefone;
  List<double> get getNotas => List.unmodifiable(_notas);
  int get getFaltas => _faltas;
  double? get getFrequencia => _frequencia;
  double get getRenda => _renda;
  double? get getRiscoEvasao => _riscoEvasao;
  String get getTurma => turma;

  bool get estaAtivo => statusMatricula == StatusMatricula.ativo;

  /// Se o aluno cursa a disciplina (entra na chamada e no lançamento de notas).
  bool cursa(String disciplina) => disciplinas.contains(disciplina);

  NivelRisco get nivelRisco =>
      NivelRisco.de(classificacaoRisco, risco: _riscoEvasao);

  // Getter Calculado: média das notas lançadas (0,0 = bimestre sem nota)
  double get media => mediaDasNotasLancadas(_notas) ?? 0.0;

  /// Média usada nos painéis. Vem das notas por disciplina: o app a grava ao
  /// lançar notas e a API a corrige ao recalcular o risco.
  double? get mediaGeral => notaMediaGeral;

  // Getter Calculado: Verifica a situação do aluno
  String get situacao {
    if (media >= 7.0) {
      return 'APROVADO';
    } else if (media >= 5.0) {
      return 'EM RECUPERAÇÃO';
    } else {
      return 'REPROVADO';
    }
  }

  // --- 4. Setters (Para Modificação Controlada) ---

  set renda(double novaRenda) {
    if (novaRenda >= 0.0) {
      _renda = novaRenda;
    } else {
      throw ArgumentError("Renda inválida. Deve ser maior ou igual a 0.");
    }
  }

  set frequencia(double? novaFrequencia) {
    if (novaFrequencia == null ||
        (novaFrequencia >= 0.0 && novaFrequencia <= 100.0)) {
      _frequencia = novaFrequencia;
    } else {
      throw ArgumentError("Frequência inválida. Deve estar entre 0 e 100.");
    }
  }

  set telefone(String? novoTelefone) {
    _telefone = novoTelefone;
  }

  // Correção do seu validador de Email (Agora um método próprio)
  void atualizarEmail(String novoEmail) {
    if (novoEmail.contains('@') && novoEmail.trim().isNotEmpty) {
      email = novoEmail.trim(); // Atualiza a variável herdada de Usuario
    } else {
      throw ArgumentError("Email inválido. Deve conter '@' e não ser vazio.");
    }
  }

  // --- 5. Métodos de Ação/Comportamento ---

  void adicionarNota(double nota) {
    if (nota >= 0.0 && nota <= 10.0) {
      _notas.add(nota);
    } else {
      print('Aviso: Nota $nota ignorada. O valor deve ser entre 0.0 e 10.0.');
    }
  }

  void registrarFalta() {
    _faltas++;
  }

  // =========================================================================
  // 6. INTEGRAÇÃO FIREBASE (Padrão de Mercado)
  // =========================================================================

  // Dados que o app pode gravar no documento principal, que os professores leem.
  // Os campos de risco não entram (só a API grava), nem os pessoais (dadosPrivados).
  // As notas também não: ficam em alunos/{id}/disciplinas, uma por disciplina.
  Map<String, dynamic> toMap() {
    return {
      'matricula': _matricula,
      'nome': _nomeCompleto,
      'faltas': _faltas,
      'aulasRegistradas': aulasRegistradas,
      'faltasJustificadas': faltasJustificadas,
      'frequencia': _frequencia,
      'notaMediaGeral': notaMediaGeral,
      'turma': turma,
      'statusMatricula': statusMatricula,
    };
  }

  /// O que vai para alunos/{id}/privado/dados (só a gestão e o aluno leem).
  Map<String, dynamic> get dadosPrivados => {
    if (email?.isNotEmpty ?? false) 'email': email,
    'telefone': ?_telefone,
    'faixaRenda': ?faixaRenda,
  };

  // Cria um objeto Aluno a partir dos dados que chegam do Firestore,
  // aceitando também os formatos antigos (risco em texto, matrícula em texto...)
  factory Aluno.fromMap(Map<String, dynamic> map, String documentId) {
    double? numero(dynamic valor) => valor is num ? valor.toDouble() : null;
    int inteiro(dynamic valor) =>
        valor is num ? valor.toInt() : int.tryParse('${valor ?? ''}') ?? 0;

    final aulas = inteiro(map['aulasRegistradas']);
    final faltas = inteiro(map['faltas']);
    final riscoBruto = map['riscoEvasao'];
    final atualizado = map['riscoAtualizadoEm'];

    return Aluno(
      idAuth: documentId, // O ID do documento se torna o idAuth
      matricula: inteiro(map['matricula']),
      nomeCompleto: (map['nome'] ?? 'Sem Nome').toString(),
      email: (map['email'] ?? '').toString(),
      telefone: map['telefone']?.toString(),
      turma: (map['turma'] ?? 'Sem Turma').toString(),
      frequencia:
          frequenciaPercentual(aulas, faltas) ?? numero(map['frequencia']),
      renda: numero(map['renda']) ?? 0.0,
      notaMediaGeral: numero(map['notaMediaGeral']),
      faixaRenda: FaixaRenda.de(map['faixaRenda']?.toString())?.valor,
      // O campo `notas` do documento principal é antigo e ninguém o atualiza:
      // ler daqui mostraria notas velhas (as atuais estão em `disciplinas`)
      faltas: faltas,
      aulasRegistradas: aulas,
      faltasJustificadas: inteiro(map['faltasJustificadas']),
      statusMatricula: (map['statusMatricula'] ?? StatusMatricula.ativo)
          .toString(),
      totalIntervencoes: inteiro(map['totalIntervencoes']),
      temAcesso: map['temAcesso'] == true,
      disciplinas: disciplinasDoAluno(map['disciplinas']),
      riscoEvasao: numero(riscoBruto),
      // Registros antigos guardavam o risco como texto ("Baixo Risco")
      classificacaoRisco:
          map['classificacaoRisco']?.toString() ??
          (riscoBruto is String ? riscoBruto : null),
      fatoresRisco: map['fatoresRisco'] is List
          ? List<String>.from((map['fatoresRisco'] as List).map((f) => '$f'))
          : [],
      perfilRisco: map['perfilRisco'] as String?,
      motivoRisco: map['motivoRisco'] as String?,
      riscoAtualizadoEm: atualizado is Timestamp ? atualizado.toDate() : null,
      versaoModelo: map['versaoModelo'] as String?,
    );
  }

  List<double> get notas => _notas;

  // --- Exibição ---
  void exibirDetalhes() {
    print('=======================================');
    print('DADOS DO ALUNO: $_nomeCompleto (Matrícula: $_matricula)');
    print('Email: $email');
    print('Telefone: ${_telefone ?? "Não Cadastrado"}');
    print('Faltas: $_faltas | Frequência: ${formatarPercentual(_frequencia)}');
    print('Média Final: ${media.toStringAsFixed(2)}');
    print('Risco de Evasão: ${nivelRisco.rotulo}');
    print('SITUAÇÃO: $situacao');
    print('=======================================');
  }
}
