import 'package:cloud_firestore/cloud_firestore.dart';

class SecretariaServices {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Registrar nova matrícula e criar o documento do aluno no Firestore
  Future<bool> matricularAluno({
    required String nomeAluno,
    required String cpf,
    required String dataNascimento,
    required String turma,
    required String nomeResponsavel,
    required String telefoneResponsavel,
  }) async {
    try {
      // 1. Define disciplinas base padrão com base na turma (ou um array padrão para o TCC)
      List<String> disciplinasPadrao = [
        "Matemática",
        "Português",
        "Ciências",
        "História",
        "Geografia",
      ];

      // 2. Cria o documento oficial do aluno na coleção 'alunos'
      // (Essencial para o Professor conseguir lançar notas e buscar a turma!)
      DocumentReference alunoRef = await _db.collection('alunos').add({
        'nome': nomeAluno,
        'cpf': cpf,
        'dataNascimento': dataNascimento,
        'turma': turma,
        'matricula': DateTime.now().millisecondsSinceEpoch.toString().substring(
          5,
        ), // Gerador simples de número de matrícula único
        'disciplinas': disciplinasPadrao,
        'criadoEm': FieldValue.serverTimestamp(),
      });

      // 3. Regista também o histórico na coleção 'matriculas' da secretaria
      await _db.collection('matriculas').add({
        'alunoUid': alunoRef.id, // Referência ao ID do aluno criado
        'aluno': nomeAluno,
        'cpf': cpf,
        'dataNascimento': dataNascimento,
        'turma': turma,
        'responsavel': nomeResponsavel,
        'telefone': telefoneResponsavel,
        'data': FieldValue.serverTimestamp(),
        'status': 'Confirmada',
      });

      return true;
    } catch (e) {
      return false;
    }
  }
}
