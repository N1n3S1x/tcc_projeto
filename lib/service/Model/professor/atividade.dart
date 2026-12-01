import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sistema_tcc_final/service/Model/aluno/aluno.dart';
import 'package:sistema_tcc_final/service/texto.dart';

DateTime _dia(DateTime d) => DateTime(d.year, d.month, d.day);

/// O que aparece no cartão da atividade. Fechar é uma decisão do professor; o prazo
/// vencido só avisa, e a atividade continua aberta até ele fechar.
enum SituacaoAtividade {
  aberta('Aberta'),
  prazoEncerrado('Prazo encerrado'),
  fechada('Fechada');

  const SituacaoAtividade(this.rotulo);

  final String rotulo;
}

/// Atividade da coleção `atividades`, publicada por um professor.
class AtividadePublicada {
  static const statusAberta = 'Ativa'; // valor gravado ao publicar
  static const statusFechada = 'Encerrada';

  final String id;
  final String titulo;
  final String descricao;
  final String turma;
  final String disciplina;
  final DateTime? dataInicio;
  final DateTime? dataFim;
  final String status;

  /// Null enquanto o servidor não confirma a publicação.
  final DateTime? criadoEm;

  const AtividadePublicada({
    required this.id,
    required this.titulo,
    required this.descricao,
    required this.turma,
    required this.disciplina,
    this.dataInicio,
    this.dataFim,
    this.status = statusAberta,
    this.criadoEm,
  });

  factory AtividadePublicada.fromMap(Map<String, dynamic> map, String id) {
    DateTime? data(Object? valor) => valor is Timestamp ? valor.toDate() : null;
    return AtividadePublicada(
      id: id,
      titulo: '${map['titulo'] ?? 'Sem título'}',
      descricao: '${map['descricao'] ?? ''}',
      turma: '${map['turma'] ?? ''}',
      disciplina: '${map['disciplina'] ?? ''}',
      dataInicio: data(map['dataInicio']),
      dataFim: data(map['dataFim']),
      status: '${map['status'] ?? statusAberta}',
      criadoEm: data(map['criadoEm']),
    );
  }

  String get periodo =>
      '${formatarData(dataInicio)} até ${formatarData(dataFim)}';

  bool get fechada => status == statusFechada;

  SituacaoAtividade situacao(DateTime hoje) {
    if (fechada) return SituacaoAtividade.fechada;
    final prazo = dataFim;
    if (prazo != null && _dia(prazo).isBefore(_dia(hoje))) {
      return SituacaoAtividade.prazoEncerrado;
    }
    return SituacaoAtividade.aberta;
  }

  /// Publicadas por último primeiro. Sem `criadoEm` é porque acabou de ser
  /// publicada e o servidor ainda não respondeu: fica no topo.
  static int maisRecentePrimeiro(AtividadePublicada a, AtividadePublicada b) {
    if (a.criadoEm == null || b.criadoEm == null) {
      return (a.criadoEm == null ? 0 : 1) - (b.criadoEm == null ? 0 : 1);
    }
    return b.criadoEm!.compareTo(a.criadoEm!);
  }
}

/// Filtros da lista de atividades publicadas (null = sem filtro).
class FiltroAtividades {
  final DateTime? inicio;
  final DateTime? fim;
  final String? turma;
  final String? disciplina;

  const FiltroAtividades({this.inicio, this.fim, this.turma, this.disciplina});

  bool get ativo =>
      inicio != null || fim != null || turma != null || disciplina != null;

  /// Com período escolhido, vale qualquer atividade disponível em algum dia dele.
  bool aceita(AtividadePublicada atividade) {
    if (turma != null && atividade.turma != turma) return false;
    if (disciplina != null && atividade.disciplina != disciplina) return false;
    if (inicio == null || fim == null) return true;
    final comeca = atividade.dataInicio;
    final termina = atividade.dataFim ?? comeca;
    if (comeca == null || termina == null) return false;
    return !_dia(comeca).isAfter(_dia(fim!)) &&
        !_dia(termina).isBefore(_dia(inicio!));
  }
}

/// Aluno que fez uma atividade (atividades/{id}/entregas/{aluno}).
class EntregaAtividade {
  final String alunoUid;
  final String alunoNome;
  final DateTime? entregueEm; // null até o servidor confirmar a marcação

  const EntregaAtividade({
    required this.alunoUid,
    required this.alunoNome,
    this.entregueEm,
  });

  factory EntregaAtividade.fromMap(Map<String, dynamic> map, String alunoUid) {
    final em = map['entregueEm'];
    return EntregaAtividade(
      alunoUid: alunoUid,
      alunoNome: '${map['alunoNome'] ?? 'Aluno'}',
      entregueEm: em is Timestamp ? em.toDate() : null,
    );
  }
}

/// O que o professor pode fazer com uma atividade já publicada.
abstract class AcoesAtividades {
  Future<void> editarAtividade(
    String id, {
    required String titulo,
    required String descricao,
  });

  Future<void> alterarPrazo(String id, DateTime inicio, DateTime fim);

  Future<void> definirAberta(String id, bool aberta);

  /// Alunos ativos da turma; com [disciplina], só os que a cursam.
  Future<List<Aluno>> buscarAlunosAtivosDaTurma(
    String turma, {
    String? disciplina,
  });

  Stream<List<EntregaAtividade>> observarEntregas(String atividadeId);

  Future<void> marcarEntrega(
    String atividadeId, {
    required String alunoUid,
    required String alunoNome,
    required bool entregue,
  });
}
