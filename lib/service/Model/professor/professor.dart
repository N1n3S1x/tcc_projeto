import 'package:sistema_tcc_final/service/Model/user/class_funcionario.dart';

class Professor extends Funcionario {
  List<String> disciplinas;
  List<String> turmas;
  Map<String, List<String>> horariosPorTurma;
  bool temAcesso; // já tem conta para entrar no app (preenchido na listagem)

  Professor({
    required super.idAuth,
    required super.nome,
    required super.email,
    required super.matricula,
    super.telefone,
    super.salario = null,
    List<String>? disciplinas,
    List<String>? turmas,
    Map<String, List<String>>? horariosPorTurma,
    this.temAcesso = false,
  }) : disciplinas = disciplinas ?? [],
       turmas = turmas ?? [],
       horariosPorTurma = horariosPorTurma ?? {},
       super(perfil: 'Professor');

  // =========================================================================
  // INTEGRAÇÃO FIREBASE
  // =========================================================================

  @override
  Map<String, dynamic> toMap() {
    // Pega as informações básicas de Funcionario e adiciona as de Professor
    var mapBase = super.toMap();
    mapBase.addAll({
      'disciplinas': disciplinas,
      'turmas': turmas,
      'horariosPorTurma': horariosPorTurma,
    });
    return mapBase;
  }

  factory Professor.fromMap(Map<String, dynamic> map, String documentId) {
    // Tratamento seguro para mapas aninhados vindos do Firestore
    var mapaHorarios = map['horariosPorTurma'] as Map<String, dynamic>? ?? {};
    Map<String, List<String>> horariosFormatados = {};

    mapaHorarios.forEach((key, value) {
      horariosFormatados[key] = List<String>.from(value);
    });

    return Professor(
      idAuth: documentId,
      nome: map['nome'] ?? 'Sem Nome',
      email: map['email'] ?? '',
      matricula: map['matricula'] is int
          ? map['matricula']
          : int.tryParse(map['matricula'].toString()) ?? 0,
      telefone: map['telefone'],
      salario: (map['salario'] ?? 0.0).toDouble(),
      disciplinas: map['disciplinas'] != null
          ? List<String>.from(map['disciplinas'])
          : [],
      turmas: map['turmas'] != null ? List<String>.from(map['turmas']) : [],
      horariosPorTurma: horariosFormatados,
    );
  }

  // --- Exibição ---
  @override
  void imprimirInformacoes() {
    super.imprimirInformacoes();
    print('Disciplinas: $disciplinas');
    print('Turmas: $turmas');
    print('Horários por Turma: $horariosPorTurma');
    print('=======================================');
  }
}
