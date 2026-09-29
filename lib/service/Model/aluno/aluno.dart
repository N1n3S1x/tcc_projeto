// ignore_for_file: avoid_print

import 'package:sistema_tcc_final/service/Model/user/class_usuario.dart';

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

  // Variáveis para o Modelo de Evasão (TCC)
  double _frequencia;
  double _renda;
  double? _riscoEvasao;

  // --- 2. Construtor ---
  Aluno({
    required String idAuth, // Agora o ID obrigatório é o do Firebase Auth
    required int matricula,
    required String nomeCompleto,
    required String email,
    required double frequencia,
    required double renda,
    required this.turma,
    double? riscoEvasao,
    String? telefone,
    List<double>? notas,
    int? faltas,
  }) : _matricula = matricula,
       _nomeCompleto = nomeCompleto,
       _telefone = telefone,
       _frequencia = frequencia,
       _renda = renda,
       _riscoEvasao = riscoEvasao,
       _notas = notas ?? [], // Se não passar notas, inicia vazia
       _faltas = faltas ?? 0,
       super(id: idAuth, nome: nomeCompleto, email: email, perfil: 'Aluno');

  // --- 3. Getters (Para Leitura no resto do App) ---
  int get getMatricula => _matricula;
  String get getNomeCompleto => _nomeCompleto;
  String? get getTelefone => _telefone;
  List<double> get getNotas => List.unmodifiable(_notas);
  int get getFaltas => _faltas;
  double get getFrequencia => _frequencia;
  double get getRenda => _renda;
  double get getRiscoEvasao => _riscoEvasao ?? 0.0;
  String get getTurma => turma;

  // Getter Calculado: Calcula a média das notas
  double get media {
    if (_notas.isEmpty) return 0.0;
    double soma = _notas.reduce((a, b) => a + b);
    return soma / _notas.length;
  }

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

  set riscoEvasao(double? novoRisco) {
    if (novoRisco == null || (novoRisco >= 0.0 && novoRisco <= 100.0)) {
      _riscoEvasao = novoRisco;
    } else {
      throw ArgumentError(
        "Risco de evasão inválido. Deve estar entre 0 e 100.",
      );
    }
  }

  set frequencia(double novaFrequencia) {
    if (novaFrequencia >= 0.0 && novaFrequencia <= 100.0) {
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

  // Transforma o objeto Aluno em um formato que o Firestore entende
  Map<String, dynamic> toMap() {
    return {
      'matricula': _matricula,
      'nome': _nomeCompleto,
      'email': email,
      'telefone': _telefone,
      'notas': _notas,
      'faltas': _faltas,
      'frequencia': _frequencia,
      'renda': _renda,
      'riscoEvasao': _riscoEvasao,
      'turma': turma,
    };
  }

  // Cria um objeto Aluno a partir dos dados que chegam do Firestore
  factory Aluno.fromMap(Map<String, dynamic> map, String documentId) {
    return Aluno(
      idAuth: documentId, // O ID do documento se torna o idAuth
      matricula: map['matricula'] ?? 0,
      nomeCompleto: map['nome'] ?? 'Sem Nome',
      email: map['email'] ?? '',
      telefone: map['telefone'],
      turma: map['turma'] ?? 'Sem Turma',
      frequencia: (map['frequencia'] ?? 0.0).toDouble(),
      renda: (map['renda'] ?? 0.0).toDouble(),
      riscoEvasao: map['riscoEvasao']?.toDouble(),
      notas: map['notas'] != null ? List<double>.from(map['notas']) : [],
      faltas: map['faltas'] ?? 0,
    );
  }

  get notas => _notas;

  // --- Exibição ---
  void exibirDetalhes() {
    print('=======================================');
    print('DADOS DO ALUNO: $_nomeCompleto (Matrícula: $_matricula)');
    print('Email: $email');
    print('Telefone: ${_telefone ?? "Não Cadastrado"}');
    print('Faltas: $_faltas | Frequência: $_frequencia%');
    print('Média Final: ${media.toStringAsFixed(2)}');
    print(
      'Risco de Evasão: ${(_riscoEvasao != null ? '$_riscoEvasao' : 'Não calculado')}',
    );
    print('SITUAÇÃO: $situacao');
    print('=======================================');
  }
}
