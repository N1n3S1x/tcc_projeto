import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:sistema_tcc_final/service/Model/aluno/aluno.dart';
import 'package:sistema_tcc_final/service/Model/professor/chamada.dart';
import 'package:sistema_tcc_final/service/Model/professor/atividade.dart';
import 'package:sistema_tcc_final/service/escola.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';

/// Situação de um aluno numa chamada (aula).
enum Presenca { presente, falta, justificada }

class ProfessorService implements AcoesAtividades, FonteHistoricoChamadas {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const String colecaoAlunos = 'alunos';
  static const String colecaoProfessores = 'professores';
  static const String subColecaoDisciplinas = 'disciplinas';
  static const String colecaoChamadas = 'chamadas';
  static const String colecaoAtividades = 'atividades';
  static const String subColecaoEntregas = 'entregas';

  /// Busca a lista de disciplinas que o professor leciona a partir do perfil dele no Firestore
  Future<List<String>> buscarDisciplinasDoProfessor(String uidProfessor) async {
    try {
      DocumentSnapshot doc = await _db
          .collection(colecaoProfessores)
          .doc(uidProfessor)
          .get();

      if (doc.exists) {
        var data = doc.data() as Map<String, dynamic>;
        // Retorna a lista de disciplinas do professor, ou vazia se não houver
        return List<String>.from(data['disciplinas'] ?? []);
      }
    } catch (e) {
      if (kDebugMode) {
        print("❌ Erro ao buscar disciplinas do professor: $e");
      }
    }
    return [];
  }

  /// Lança ou atualiza as notas de um aluno específico em uma determinada disciplina.
  Future<bool> lancarNotasAluno({
    required String uidAluno,
    required String nomeDisciplina,
    required List<double> novasNotas,
  }) async {
    try {
      QuerySnapshot querySnapshot = await _db
          .collection(colecaoAlunos)
          .doc(uidAluno)
          .collection(subColecaoDisciplinas)
          .where('nome', isEqualTo: nomeDisciplina)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        DocumentReference docRef = querySnapshot.docs.first.reference;
        await docRef.update({'notas': novasNotas});

        if (kDebugMode) {
          print(
            "✅ Notas da disciplina $nomeDisciplina atualizadas para o aluno UID: $uidAluno",
          );
        }
        return true;
      } else {
        if (kDebugMode) {
          print(
            "⚠️ Disciplina não encontrada. Criando nova disciplina para o aluno...",
          );
        }

        await _db
            .collection(colecaoAlunos)
            .doc(uidAluno)
            .collection(subColecaoDisciplinas)
            .doc(nomeDisciplina)
            .set({'nome': nomeDisciplina, 'notas': novasNotas});

        return true;
      }
    } catch (e) {
      if (kDebugMode) {
        print("❌ Erro ao lançar notas: $e");
      }
      return false;
    }
  }

  /// Busca todos os alunos para o professor poder selecionar quem vai avaliar
  Future<List<Map<String, dynamic>>> buscarTodosAlunos() async {
    try {
      QuerySnapshot snapshot = await _db.collection(colecaoAlunos).get();

      return snapshot.docs.map((doc) {
        var data = doc.data() as Map<String, dynamic>;
        return {
          'uid': doc.id,
          'nome': data['nome'] ?? 'Nome não informado',
          'matricula': data['matricula'] ?? 0,
        };
      }).toList();
    } catch (e) {
      if (kDebugMode) {
        print("❌ Erro ao listar alunos: $e");
      }
      return [];
    }
  }

  /// Busca os alunos e, para cada um, já traz as notas da disciplina selecionada.
  Future<List<Map<String, dynamic>>> buscarAlunosComNotas(
    String turma,
    String disciplina,
  ) async {
    try {
      // Alunos da turma que cursam a disciplina (a gestão pode tirar o aluno de
      // uma disciplina na ficha dele; cadastro antigo sem o campo cursa todas)
      final snapTurma = await _db
          .collection(colecaoAlunos)
          .where('turma', isEqualTo: turma)
          .get();
      final docsAlunos = snapTurma.docs
          .where(
            (doc) => disciplinasDoAluno(
              doc.data()['disciplinas'],
            ).contains(disciplina),
          )
          .toList();

      List<Map<String, dynamic>> listaAlunos = [];

      // Notas da disciplina de todos os alunos da turma, lidas em paralelo
      // (antes era uma leitura por vez: segundos de espera numa turma cheia)
      final notasDaDisciplina = await Future.wait(
        docsAlunos.map(
          (doc) => _db
              .collection(colecaoAlunos)
              .doc(doc.id)
              .collection(subColecaoDisciplinas)
              .doc(disciplina)
              .get(),
        ),
      );

      for (var i = 0; i < docsAlunos.length; i++) {
        final doc = docsAlunos[i];
        var dadosAluno = doc.data();
        DocumentSnapshot docDisciplina = notasDaDisciplina[i];

        // Aceita nota gravada como inteiro (edição no console do Firebase): antes
        // uma única nota assim esvaziava a lista da turma inteira
        final dadosDisc = docDisciplina.data() as Map<String, dynamic>?;
        final notasAtuais = notasDosBimestres(dadosDisc?['notas']);

        listaAlunos.add({
          'uid': doc.id,
          'nome': dadosAluno['nome'] ?? 'Sem Nome',
          'matricula': dadosAluno['matricula'] ?? 0,
          'notas': notasAtuais,
        });
      }
      return listaAlunos;
    } catch (e) {
      print("❌ Erro ao buscar notas por turma: $e");
      return [];
    }
  }

  /// Atualiza SOMENTE o bimestre selecionado, sem apagar os outros
  Future<bool> atualizarNotaBimestre({
    required String uidAluno,
    required String disciplina,
    required int indexBimestre, // 0 = 1º Bim, 1 = 2º Bim...
    required double novaNota,
    required List<double> notasAtuais,
  }) async {
    try {
      // Substitui apenas a nota do bimestre que o professor está editando
      notasAtuais[indexBimestre] = novaNota;

      await _db
          .collection(colecaoAlunos)
          .doc(uidAluno)
          .collection(subColecaoDisciplinas)
          .doc(disciplina)
          .set(
            {'nome': disciplina, 'notas': notasAtuais},
            SetOptions(merge: true),
          ); // merge=true garante que não vai apagar outros dados acidentalmente

      return true;
    } catch (e) {
      return false;
    }
  }

  /// Publica uma nova atividade para uma turma e disciplina específicas
  Future<bool> publicarAtividade({
    required String turma,
    required String disciplina,
    required String titulo,
    required String descricao,
    required DateTime dataInicio,
    required DateTime dataFim,
    required String professorUid,
  }) async {
    try {
      // Cria a atividade numa coleção global de atividades
      await _db.collection('atividades').add({
        'turma': turma,
        'disciplina': disciplina,
        'titulo': titulo,
        'descricao': descricao,
        'dataInicio': Timestamp.fromDate(
          dataInicio,
        ), // Salva como Timestamp nativo do Firebase
        'dataFim': Timestamp.fromDate(dataFim),
        'professorUid': professorUid,
        'criadoEm':
            FieldValue.serverTimestamp(), // Data exata em que clicou em publicar
        'status':
            'Ativa', // Pode usar isto no TCC para filtrar atividades expiradas
      });
      return true;
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao publicar atividade: $e");
      return false;
    }
  }

  /// Atividades publicadas pelo professor, atualizadas ao vivo.
  Stream<List<AtividadePublicada>> observarAtividadesPublicadas(
    String professorUid,
  ) {
    return _db
        .collection('atividades')
        .where('professorUid', isEqualTo: professorUid)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => AtividadePublicada.fromMap(d.data(), d.id))
              .toList(),
        );
  }

  @override
  Future<void> editarAtividade(
    String id, {
    required String titulo,
    required String descricao,
  }) => _db.collection(colecaoAtividades).doc(id).update({
    'titulo': titulo,
    'descricao': descricao,
  });

  @override
  Future<void> alterarPrazo(String id, DateTime inicio, DateTime fim) =>
      _db.collection(colecaoAtividades).doc(id).update({
        'dataInicio': Timestamp.fromDate(inicio),
        'dataFim': Timestamp.fromDate(fim),
      });

  @override
  Future<void> definirAberta(String id, bool aberta) =>
      _db.collection(colecaoAtividades).doc(id).update({
        'status': aberta
            ? AtividadePublicada.statusAberta
            : AtividadePublicada.statusFechada,
      });

  @override
  Stream<List<EntregaAtividade>> observarEntregas(String atividadeId) {
    return _db
        .collection(colecaoAtividades)
        .doc(atividadeId)
        .collection(subColecaoEntregas)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => EntregaAtividade.fromMap(d.data(), d.id))
              .toList(),
        );
  }

  @override
  Future<void> marcarEntrega(
    String atividadeId, {
    required String alunoUid,
    required String alunoNome,
    required bool entregue,
  }) {
    final entrega = _db
        .collection(colecaoAtividades)
        .doc(atividadeId)
        .collection(subColecaoEntregas)
        .doc(alunoUid);
    if (!entregue) return entrega.delete();
    return entrega.set({
      'alunoNome': alunoNome,
      'entregueEm': FieldValue.serverTimestamp(),
    });
  }

  // Ocorrências

  /// Registra uma nova ocorrência para um aluno no Firestore
  Future<bool> registrarOcorrencia({
    required String alunoUid,
    required String alunoNome,
    required String turma,
    required String tipo, // 'Disciplinar', 'Pedagógica', 'Atraso'
    required String descricao,
    required String professorUid,
  }) async {
    try {
      await _db.collection('ocorrencias').add({
        'alunoUid': alunoUid,
        'alunoNome': alunoNome,
        'turma': turma,
        'tipo': tipo,
        'descricao': descricao,
        'professorUid': professorUid,
        'data': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  // Frequência

  /// Alunos ativos da turma, com os contadores de frequência atuais. Com
  /// [disciplina], só os que a cursam: quem saiu dela não entra na chamada nem
  /// nas entregas, e as aulas dessa disciplina não contam na frequência dele.
  @override
  Future<List<Aluno>> buscarAlunosAtivosDaTurma(
    String turma, {
    String? disciplina,
  }) async {
    final snap = await _db
        .collection(colecaoAlunos)
        .where('turma', isEqualTo: turma)
        .get();
    final alunos = snap.docs
        .map((doc) => Aluno.fromMap(doc.data(), doc.id))
        .where((a) => a.estaAtivo)
        .where((a) => disciplina == null || a.cursa(disciplina))
        .toList();
    alunos.sort((a, b) => a.getNomeCompleto.compareTo(b.getNomeCompleto));
    return alunos;
  }

  static String _idChamada(String turma, String disciplina, DateTime data) {
    String limpar(String texto) => texto
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
    final dia =
        '${data.year}-${data.month.toString().padLeft(2, '0')}-${data.day.toString().padLeft(2, '0')}';
    return '${limpar(turma)}_${limpar(disciplina)}_$dia';
  }

  /// Todas as aulas registradas da turma e disciplina. Só filtros de igualdade:
  /// o Firestore responde sem índice composto; a ordem é feita aqui.
  @override
  Future<List<ChamadaRegistrada>> listarChamadas({
    required String turma,
    required String disciplina,
  }) async {
    final snap = await _db
        .collection(colecaoChamadas)
        .where('turma', isEqualTo: turma)
        .where('disciplina', isEqualTo: disciplina)
        .get();
    return snap.docs.map((d) => ChamadaRegistrada.fromMap(d.data())).toList()
      ..sort((a, b) => b.data.compareTo(a.data));
  }

  /// Nomes dos alunos da turma; quem já saiu dela é buscado um a um.
  @override
  Future<Map<String, String>> nomesDosAlunos(
    Iterable<String> ids, {
    required String turma,
  }) async {
    final snap = await _db
        .collection(colecaoAlunos)
        .where('turma', isEqualTo: turma)
        .get();
    final nomes = {
      for (final d in snap.docs) d.id: '${d.data()['nome'] ?? 'Sem nome'}',
    };
    final faltando = ids.where((id) => !nomes.containsKey(id)).toList();
    final outros = await Future.wait(
      faltando.map((id) => _db.collection(colecaoAlunos).doc(id).get()),
    );
    for (final d in outros) {
      if (d.exists) nomes[d.id] = '${d.data()?['nome'] ?? 'Sem nome'}';
    }
    return nomes;
  }

  /// Presenças já registradas na chamada (vazio se ainda não houver).
  Future<Map<String, Presenca>> buscarChamada({
    required String turma,
    required String disciplina,
    required DateTime data,
  }) async {
    final doc = await _db
        .collection(colecaoChamadas)
        .doc(_idChamada(turma, disciplina, data))
        .get();
    final presencas = Map<String, dynamic>.from(doc.data()?['presencas'] ?? {});
    return {
      for (final e in presencas.entries)
        e.key: Presenca.values.byName(e.value.toString()),
    };
  }

  /// Grava a chamada e atualiza, numa única transação, os contadores de cada
  /// aluno (aulas, faltas e frequência). Salvar de novo a mesma chamada só
  /// aplica a diferença, sem contar a aula duas vezes.
  Future<bool> registrarChamada({
    required String turma,
    required String disciplina,
    required DateTime data,
    required Map<String, Presenca> presencas,
    required String professorUid,
  }) async {
    final refChamada = _db
        .collection(colecaoChamadas)
        .doc(_idChamada(turma, disciplina, data));
    try {
      await _db.runTransaction((tx) async {
        // Todas as leituras antes das escritas (regra das transações)
        final snapChamada = await tx.get(refChamada);
        final anteriores = Map<String, dynamic>.from(
          snapChamada.data()?['presencas'] ?? {},
        );
        final alunos = <String, DocumentSnapshot<Map<String, dynamic>>>{};
        for (final id in presencas.keys) {
          alunos[id] = await tx.get(_db.collection(colecaoAlunos).doc(id));
        }

        tx.set(refChamada, {
          'turma': turma,
          'disciplina': disciplina,
          'data': Timestamp.fromDate(DateTime(data.year, data.month, data.day)),
          'professorUid': professorUid,
          'presencas': {for (final e in presencas.entries) e.key: e.value.name},
          'atualizadoEm': FieldValue.serverTimestamp(),
        });

        for (final entrada in presencas.entries) {
          final dados = alunos[entrada.key]!.data();
          if (dados == null) continue;
          final antes = anteriores[entrada.key]?.toString();
          final agora = entrada.value.name;
          int contador(String campo) => (dados[campo] as num?)?.toInt() ?? 0;
          int vale(String? status, Set<String> conta) =>
              conta.contains(status) ? 1 : 0;

          final aulas = contador('aulasRegistradas') + (antes == null ? 1 : 0);
          final faltas =
              contador('faltas') +
              vale(agora, {'falta', 'justificada'}) -
              vale(antes, {'falta', 'justificada'});
          final justificadas =
              contador('faltasJustificadas') +
              vale(agora, {'justificada'}) -
              vale(antes, {'justificada'});

          tx.update(alunos[entrada.key]!.reference, {
            'aulasRegistradas': aulas,
            'faltas': faltas,
            'faltasJustificadas': justificadas,
            'frequencia': frequenciaPercentual(aulas, faltas),
            'frequenciaAtualizadaEm': FieldValue.serverTimestamp(),
          });
        }
      });
      return true;
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao registrar chamada: $e");
      return false;
    }
  }

  /// Busca os alunos de uma turma específica para preencher os seletores de ocorrência
  Future<List<Map<String, dynamic>>> buscarAlunosPorTurma(String turma) async {
    try {
      QuerySnapshot snap = await _db
          .collection('alunos')
          .where('turma', isEqualTo: turma)
          .get();

      return snap.docs.map((doc) {
        var data = doc.data() as Map<String, dynamic>;
        return {
          'uid': doc.id,
          'nome': data['nome'] ?? 'Sem Nome',
          'matricula': data['matricula'] ?? 0,
        };
      }).toList();
    } catch (e) {
      return [];
    }
  }
}
