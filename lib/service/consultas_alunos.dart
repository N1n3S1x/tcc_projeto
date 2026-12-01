// Tipos das consultas paginadas de alunos (painel de risco da diretoria).
// O painel depende só da interface FonteAlunos: no app quem atende é o
// BancoDados (Firestore); nos testes, uma fonte em memória.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sistema_tcc_final/service/Model/aluno/aluno.dart';
import 'package:sistema_tcc_final/service/Model/professor/professor.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';

DateTime? _data(Object? valor) => valor is Timestamp ? valor.toDate() : null;
String? _texto(Object? valor) {
  final texto = valor?.toString().trim();
  return texto == null || texto.isEmpty ? null : texto;
}

/// Filtros aplicados no próprio Firestore (nada é filtrado no aparelho).
class FiltroAlunos {
  final bool somenteAtivos;
  final String? turma;
  final NivelRisco? nivel;
  final String busca; // nome (prefixo) ou matrícula

  /// Ordem do nome em vez da ordem de risco (telas da secretaria, que não mostram
  /// o risco). Só considera a situação: turma e nível são ignorados.
  final bool ordemAlfabetica;

  const FiltroAlunos({
    this.somenteAtivos = true,
    this.turma,
    this.nivel,
    this.busca = '',
    this.ordemAlfabetica = false,
  });

  FiltroAlunos copiar({
    bool? somenteAtivos,
    String? Function()? turma,
    NivelRisco? Function()? nivel,
    String? busca,
  }) => FiltroAlunos(
    somenteAtivos: somenteAtivos ?? this.somenteAtivos,
    turma: turma != null ? turma() : this.turma,
    nivel: nivel != null ? nivel() : this.nivel,
    busca: busca ?? this.busca,
    ordemAlfabetica: ordemAlfabetica,
  );
}

/// Uma página de resultados e o cursor para buscar a próxima.
class PaginaAlunos {
  final List<Aluno> alunos;
  final Object? cursor;
  final bool temMais;

  const PaginaAlunos({required this.alunos, this.cursor, this.temMais = false});
}

/// Quantos alunos há em cada nível de risco (consultas `count()` no servidor).
class ContagemRisco {
  final int total;
  final Map<NivelRisco, int> porNivel;

  /// Cadastros sem `statusMatricula` (antigos): o Firestore não os inclui nas
  /// consultas filtradas por situação, então ficam fora da lista e das contagens.
  final int semSituacao;

  const ContagemRisco({
    required this.total,
    required this.porNivel,
    this.semSituacao = 0,
  });

  /// Alunos ainda sem nenhum resultado da IA (cadastros antigos, por exemplo).
  int get semResultado =>
      total - porNivel.values.fold<int>(0, (soma, n) => soma + n);
}

/// Dados pessoais do aluno (alunos/{id}/privado/dados): só a gestão e o próprio
/// aluno leem, por isso ficam fora do documento que os professores acessam.
class DadosPrivados {
  final String? cpf;
  final String? dataNascimento;
  final String? nomeResponsavel;
  final String? telefoneResponsavel;
  final String? faixaRenda;
  final String? telefone;
  final String? email;

  const DadosPrivados({
    this.cpf,
    this.dataNascimento,
    this.nomeResponsavel,
    this.telefoneResponsavel,
    this.faixaRenda,
    this.telefone,
    this.email,
  });

  factory DadosPrivados.fromMap(Map<String, dynamic> map) {
    final responsavel = map['responsavel'];
    return DadosPrivados(
      cpf: _texto(map['cpf']),
      dataNascimento: _texto(map['dataNascimento']),
      nomeResponsavel: responsavel is Map ? _texto(responsavel['nome']) : null,
      telefoneResponsavel: responsavel is Map
          ? _texto(responsavel['telefone'])
          : null,
      faixaRenda: FaixaRenda.de(_texto(map['faixaRenda']))?.valor,
      telefone: _texto(map['telefone']),
      email: _texto(map['email']),
    );
  }
}

/// Mudança de nível de risco gravada pela API (auditoria das predições).
class RegistroHistorico {
  final String? de;
  final String para;
  final DateTime? em;
  final double? frequencia;
  final double? notaMedia;
  final String? versaoModelo;

  const RegistroHistorico({
    this.de,
    required this.para,
    this.em,
    this.frequencia,
    this.notaMedia,
    this.versaoModelo,
  });

  factory RegistroHistorico.fromMap(Map<String, dynamic> map) {
    final entrada = map['entrada'];
    return RegistroHistorico(
      de: _texto(map['de']),
      para: _texto(map['para']) ?? 'Não calculado',
      em: _data(map['em']),
      frequencia: entrada is Map
          ? (entrada['frequencia'] as num?)?.toDouble()
          : null,
      notaMedia: entrada is Map
          ? (entrada['notaMedia'] as num?)?.toDouble()
          : null,
      versaoModelo: _texto(map['versaoModelo']),
    );
  }
}

class RegistroOcorrencia {
  final String tipo;
  final String descricao;
  final DateTime? data;

  const RegistroOcorrencia({
    required this.tipo,
    required this.descricao,
    this.data,
  });

  factory RegistroOcorrencia.fromMap(Map<String, dynamic> map) =>
      RegistroOcorrencia(
        tipo: _texto(map['tipo']) ?? 'Ocorrência',
        descricao: _texto(map['descricao']) ?? '',
        data: _data(map['data']),
      );
}

const List<String> tiposDeIntervencao = [
  'Contato com a família',
  'Reunião com o responsável',
  'Conversa com o aluno',
  'Reforço escolar',
  'Encaminhamento (assistência social, psicologia)',
  'Outro',
];

/// O que a escola fez por um aluno. Fecha o ciclo do apoio à decisão e separa, no
/// treino da IA, quem ficou por conta própria de quem ficou porque a escola agiu.
class Intervencao {
  static const emAndamento = 'Em andamento';
  static const concluida = 'Concluída';

  final String id;
  final String tipo;
  final String descricao;
  final String responsavelNome;
  final DateTime? data;
  final String status;
  final String? resultado;
  final DateTime? concluidaEm;
  final String? riscoNaEpoca;

  const Intervencao({
    required this.id,
    required this.tipo,
    required this.descricao,
    required this.responsavelNome,
    this.data,
    this.status = emAndamento,
    this.resultado,
    this.concluidaEm,
    this.riscoNaEpoca,
  });

  bool get aberta => status != concluida;

  factory Intervencao.fromMap(Map<String, dynamic> map, String id) =>
      Intervencao(
        id: id,
        tipo: _texto(map['tipo']) ?? 'Outro',
        descricao: _texto(map['descricao']) ?? '',
        responsavelNome: _texto(map['responsavelNome']) ?? 'Equipe',
        data: _data(map['data']),
        status: _texto(map['status']) ?? emAndamento,
        resultado: _texto(map['resultado']),
        concluidaEm: _data(map['concluidaEm']),
        riscoNaEpoca: _texto(map['riscoNaEpoca']),
      );
}

abstract class FonteAlunos {
  static const int tamanhoPagina = 50;

  Future<PaginaAlunos> buscarPagina(FiltroAlunos filtro, {Object? depoisDe});

  /// Contagens por nível respeitando situação e turma (ignora nível e busca).
  Future<ContagemRisco> contarPorNivel(FiltroAlunos filtro);

  Future<List<String>> listarTurmas();

  Future<Aluno?> buscarAluno(String id);

  Future<void> atualizarSituacaoAluno(String id, String status);

  // Ficha do aluno (cada aba carrega o seu quando é aberta)
  Future<DadosPrivados?> buscarDadosPrivados(String id);

  Future<List<RegistroHistorico>> listarHistoricoRisco(String id);

  Future<List<RegistroOcorrencia>> listarOcorrencias(String id);

  Future<List<Intervencao>> listarIntervencoes(String id);

  Future<void> registrarIntervencao(
    String alunoId, {
    required String tipo,
    required String descricao,
    String? riscoNaEpoca,
  });

  Future<void> concluirIntervencao(
    String alunoId,
    String intervencaoId,
    String resultado,
  );

  /// Disciplinas em que o aluno já tem nota lançada. Se ele sair de uma delas,
  /// as notas continuam no boletim (como "Encerrada") e na média geral.
  Future<Set<String>> disciplinasComNota(String alunoId);

  /// Troca as disciplinas que o aluno cursa (campo `disciplinas` de alunos/{id}).
  Future<void> atualizarDisciplinasAluno(
    String alunoId,
    List<String> disciplinas,
  );
}

/// Quem são os professores da escola e o que cada um leciona.
abstract class FonteProfessores {
  Future<List<Professor>> listarProfessores();

  Future<void> atualizarProfessor(
    String uid, {
    required List<String> turmas,
    required List<String> disciplinas,
  });
}

class EventoEscolar {
  final String id;
  final String titulo;
  final DateTime data;
  final String? detalhes;

  const EventoEscolar({
    required this.id,
    required this.titulo,
    required this.data,
    this.detalhes,
  });
}

abstract class FonteEventos {
  /// Eventos com data em [inicio] (inclusive) até [fim] (exclusive), em ordem.
  Future<List<EventoEscolar>> listarEventos(DateTime inicio, DateTime fim);

  Future<void> criarEvento({
    required String titulo,
    required DateTime data,
    String? detalhes,
  });

  Future<void> removerEvento(String id);
}
