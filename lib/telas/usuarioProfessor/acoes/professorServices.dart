import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class ProfessorService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const String colecaoAlunos = 'alunos';
  static const String colecaoProfessores = 'professores';
  static const String subColecaoDisciplinas = 'disciplinas';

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
      // FILTRAGEM REAL: Pega apenas os alunos que pertencem à turma selecionada no dropdown
      QuerySnapshot snapAlunos = await _db
          .collection(colecaoAlunos)
          .where('turma', isEqualTo: turma)
          .get();

      List<Map<String, dynamic>> listaAlunos = [];

      for (var doc in snapAlunos.docs) {
        var dadosAluno = doc.data() as Map<String, dynamic>;

        // Vai na subcoleção desse aluno para pegar as notas da disciplina específica
        DocumentSnapshot docDisciplina = await _db
            .collection(colecaoAlunos)
            .doc(doc.id)
            .collection(subColecaoDisciplinas)
            .doc(disciplina)
            .get();

        List<double> notasAtuais = [0.0, 0.0, 0.0, 0.0];

        if (docDisciplina.exists) {
          var dadosDisc = docDisciplina.data() as Map<String, dynamic>;
          if (dadosDisc['notas'] != null) {
            notasAtuais = List<double>.from(dadosDisc['notas']);
          }
        }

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
