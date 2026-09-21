import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:sistema_tcc_final/service/Model/aluno/aluno.dart';
import 'package:sistema_tcc_final/service/Model/professor/professor.dart';
import 'package:sistema_tcc_final/service/Model/user/class_funcionario.dart';
// import 'package:sistema_tcc_final/service/Model/user/class_usuario.dart';

// ============================================================================
// SERVIÇO DE BANCO DE DADOS (Responsável apenas por salvar/ler dados)
// ============================================================================
class BancoDados {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Fim das "Magic Strings": Variáveis constantes e seguras
  static const String colecaoGeral = 'DBSistemaTCC';
  static const String colecaoAlunos = 'alunos';
  static const String colecaoProfessores = 'professores';
  static const String colecaoFuncionarios = 'funcionarios';
  static const String subColecaoDisciplinas = 'disciplinas';

  // Salva os dados básicos do usuário (NÃO SALVA A SENHA! Pq o FireAuth já faz isso)
  Future<void> salvarUsuarioGlobal({
    required String uid,
    required String email,
    required String perfil,
    required String nome,
  }) async {
    try {
      await _db.collection(colecaoGeral).doc(uid).set({
        'nome': nome,
        'email': email,
        'perfil': perfil,
        'criadoEm': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      if (kDebugMode) print("Erro ao salvar usuário global: $e");
      throw Exception("Falha ao salvar dados do usuário.");
    }
  }

  // Salvar ou atualizar um Aluno Específico (Sempre usando o UID do Auth)
  Future<void> salvarAluno(String uidAuth, Aluno aluno) async {
    try {
      await _db.collection(colecaoAlunos).doc(uidAuth).set({
        'nome': aluno.getNomeCompleto,
        'email': aluno.email,
        'telefone': aluno.getTelefone,
        'matricula': aluno.getMatricula, // Matrícula é informação interna
        'notas': aluno.getNotas,
        'faltas': aluno.getFaltas,
        'frequencia': aluno.getFrequencia,
        'renda': aluno.getRenda,
        'riscoEvasao': aluno.getRiscoEvasao,
      });
      if (kDebugMode) {
        print("✅ Aluno ${aluno.getNomeCompleto} salvo em $colecaoAlunos!");
      }
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao salvar aluno: $e");
    }
  }

  // Salvar ou atualizar um Professor Específico (Sempre usando o UID do Auth)
  Future<void> salvarProfessor(String uidAuth, Professor professor) async {
    try {
      await _db.collection(colecaoProfessores).doc(uidAuth).set({
        'nome': professor.nome,
        'email': professor.email,
        'telefone': professor.telefone,
        'matricula': professor.matricula, // Matrícula é informação interna
        'disciplinas': professor.disciplinas,
      });
      if (kDebugMode) {
        print("✅ Professor ${professor.nome} salvo em $colecaoProfessores!");
      }
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao salvar professor: $e");
    }
  }

  Future<void> salvarFuncionario(
    String uidAuth,
    Funcionario funcionario,
  ) async {
    try {
      await _db.collection(colecaoFuncionarios).doc(uidAuth).set({
        'nome': funcionario.nome,
        'email': funcionario.email,
        'telefone': funcionario.telefone,
        'matricula': funcionario.matricula, // Matrícula é informação interna
        'cargo': funcionario.cargo,
      });
      if (kDebugMode) {
        print(
          "✅ Funcionário ${funcionario.nome} salvo em $colecaoFuncionarios!",
        );
      }
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao salvar funcionário: $e");
    }
  }

  // Buscar dados completos de um aluno
  // Buscar dados completos de um aluno
  Future<Aluno?> buscarAluno(String uidAuth) async {
    try {
      DocumentSnapshot doc = await _db
          .collection(colecaoAlunos)
          .doc(uidAuth)
          .get();

      if (doc.exists) {
        var data = doc.data() as Map<String, dynamic>;

        // Dica Pro: Se você tiver o factory fromMap na classe Aluno,
        // a linha abaixo (descomentada) substitui tudo isso:
        // return Aluno.fromMap(data, uidAuth);

        return Aluno(
          idAuth: uidAuth,
          matricula: data['matricula'] ?? 0,
          nomeCompleto: data['nome'] ?? 'Nome não cadastrado',
          email: data['email'] ?? '',
          telefone: data['telefone'],
          frequencia: (data['frequencia'] ?? 0.0)
              .toDouble(), // Protege contra inteiros (0)
          notas: data['notas'] != null ? List<double>.from(data['notas']) : [],
          faltas: data['faltas'] ?? 0,

          renda: (data['renda'] ?? 0.0).toDouble(),
          riscoEvasao: data['riscoEvasao']?.toDouble(),
        );
      }
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao buscar aluno: $e");
    }
    return null;
  }

  // Buscar boletim/disciplinas
  Future<List<Map<String, dynamic>>> buscarDisciplinas(String uidAuth) async {
    try {
      QuerySnapshot querySnapshot = await _db
          .collection(colecaoAlunos)
          .doc(uidAuth)
          .collection(subColecaoDisciplinas)
          .get();

      return querySnapshot.docs.map((doc) {
        var data = doc.data() as Map<String, dynamic>;
        return {
          'nome': data['nome'] ?? 'Disciplina sem nome',
          'notas': List<double>.from(data['notas'] ?? [0.0, 0.0, 0.0, 0.0]),
        };
      }).toList();
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao buscar disciplinas: $e");
      return [];
    }
  }

  // Atualizar notas de uma disciplina
  Future<void> atualizarDisciplina(
    String uidAuth,
    String nomeDisciplina,
    List<double> novasNotas,
  ) async {
    try {
      QuerySnapshot querySnapshot = await _db
          .collection(colecaoAlunos)
          .doc(uidAuth)
          .collection(subColecaoDisciplinas)
          .where('nome', isEqualTo: nomeDisciplina)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        DocumentReference docRef = querySnapshot.docs.first.reference;
        await docRef.update({'notas': novasNotas});
        if (kDebugMode) print("✅ Notas de $nomeDisciplina atualizadas!");
      } else {
        if (kDebugMode) print("⚠️ Disciplina $nomeDisciplina não encontrada!");
      }
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao atualizar disciplina: $e");
    }
  }

  Future<void> adicionarDisciplina(
    String uidAuth,
    String nomeDisciplina,
  ) async {
    try {
      await _db
          .collection(colecaoAlunos)
          .doc(uidAuth)
          .collection(subColecaoDisciplinas)
          .doc(nomeDisciplina)
          .set({
            'nome': nomeDisciplina,
            'notas': [0.0, 0.0, 0.0, 0.0], // Inicializa com notas zeradas
          });
      if (kDebugMode) print("✅ Disciplina $nomeDisciplina adicionada!");
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao adicionar disciplina: $e");
    }
  }
}









// ... Aguardando mais funcionalidades ...