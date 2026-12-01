import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sistema_tcc_final/telas/usuarioProfessor/acoes/professorServices.dart'
    show Presenca;

/// Uma aula com a chamada registrada (`chamadas/{turma_disciplina_data}`).
class ChamadaRegistrada {
  final DateTime data;
  final Map<String, Presenca> presencas; // id do aluno -> situação

  const ChamadaRegistrada({required this.data, required this.presencas});

  /// Lê o documento gravado por `ProfessorService.registrarChamada`. Situação
  /// desconhecida (edição manual no console) é ignorada, e não vira falta.
  factory ChamadaRegistrada.fromMap(Map<String, dynamic> map) {
    final bruto = map['data'];
    final presencas = <String, Presenca>{};
    (map['presencas'] as Map? ?? {}).forEach((id, valor) {
      final situacao = Presenca.values.asNameMap()['$valor'];
      if (situacao != null) presencas['$id'] = situacao;
    });
    return ChamadaRegistrada(
      data: bruto is Timestamp ? bruto.toDate() : DateTime(1970),
      presencas: presencas,
    );
  }

  int _contar(Presenca p) => presencas.values.where((v) => v == p).length;
  int get presentes => _contar(Presenca.presente);
  int get faltas => _contar(Presenca.falta);
  int get justificadas => _contar(Presenca.justificada);
  int get alunos => presencas.length;
}

/// Frequência de um aluno numa turma e disciplina, somando as aulas registradas.
/// presencas + faltas + justificadas = aulas. No percentual, a falta
/// justificada também é ausência, como no cálculo da IA.
class FrequenciaNaDisciplina {
  final String alunoId;
  int aulas = 0;
  int presencas = 0;
  int faltas = 0; // sem justificativa
  int justificadas = 0;

  FrequenciaNaDisciplina(this.alunoId);

  double? get percentual => aulas == 0 ? null : 100 * presencas / aulas;
}

/// Uma linha por aluno que apareceu em alguma das chamadas.
List<FrequenciaNaDisciplina> frequenciaPorAluno(
  Iterable<ChamadaRegistrada> chamadas,
) {
  final porAluno = <String, FrequenciaNaDisciplina>{};
  for (final chamada in chamadas) {
    chamada.presencas.forEach((id, situacao) {
      final linha = porAluno.putIfAbsent(id, () => FrequenciaNaDisciplina(id));
      linha.aulas++;
      switch (situacao) {
        case Presenca.presente:
          linha.presencas++;
        case Presenca.falta:
          linha.faltas++;
        case Presenca.justificada:
          linha.justificadas++;
      }
    });
  }
  return porAluno.values.toList();
}

/// De onde a tela de histórico lê as aulas (os testes usam uma versão falsa).
abstract class FonteHistoricoChamadas {
  /// Chamadas da turma e disciplina, da mais recente para a mais antiga.
  Future<List<ChamadaRegistrada>> listarChamadas({
    required String turma,
    required String disciplina,
  });

  /// Nome de cada aluno (inclusive de quem já saiu da turma).
  Future<Map<String, String>> nomesDosAlunos(
    Iterable<String> ids, {
    required String turma,
  });
}
