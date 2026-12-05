import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sistema_tcc_final/api/api_ia.dart';
import 'package:sistema_tcc_final/service/escola.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';
import 'package:sistema_tcc_final/service/texto.dart';

class SecretariaServices {
  // late: só conecta quando usado (os testes de tela trocam o serviço)
  late final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Matrículas mais recentes, da mais nova para a mais antiga.
  Stream<List<Map<String, dynamic>>> matriculasRecentes(int limite) => _db
      .collection('matriculas')
      .orderBy('data', descending: true)
      .limit(limite)
      .snapshots()
      .map((consulta) => [for (final doc in consulta.docs) doc.data()]);

  // Registrar nova matrícula e criar o documento do aluno no Firestore
  Future<bool> matricularAluno({
    required String nomeAluno,
    required String cpf,
    String? email, // opcional: usado depois para gerar o acesso do aluno
    required String dataNascimento,
    required String turma,
    required String nomeResponsavel,
    required String telefoneResponsavel,
    FaixaRenda? faixaRenda, // opcional: a família pode preferir não informar
  }) async {
    try {
      // 1. Cria o documento oficial do aluno na coleção 'alunos'
      // (Essencial para o Professor conseguir lançar notas e buscar a turma!)
      // Frequência e média começam vazias: o risco fica "Não calculado" até
      // haver chamadas e notas lançadas (nunca "baixo" por falta de dados).
      // Tudo no mesmo lote: não existe aluno sem os dados privados ou sem matrícula.
      final lote = _db.batch();
      final alunoRef = _db.collection('alunos').doc();
      lote.set(alunoRef, {
        'nome': nomeAluno,
        'nomeBusca': normalizarBusca(nomeAluno), // busca por nome no painel
        'turma': turma,
        'matricula': int.parse(
          DateTime.now().millisecondsSinceEpoch.toString().substring(5),
        ), // Gerador simples de número de matrícula
        'disciplinas': disciplinasDaEscola,
        'statusMatricula': StatusMatricula.ativo,
        'aulasRegistradas': 0,
        'faltas': 0,
        'faltasJustificadas': 0,
        // Resultado "vazio": o aluno já aparece no painel (ordenado por risco)
        'riscoEvasao': null,
        'classificacaoRisco': 'Não calculado',
        'criadoEm': FieldValue.serverTimestamp(),
      });

      // 2. Dados pessoais: só a gestão e o próprio aluno leem (professores não)
      final emailAluno = email?.trim().toLowerCase();
      lote.set(alunoRef.collection('privado').doc('dados'), {
        'cpf': cpf,
        if (emailAluno != null && emailAluno.isNotEmpty) 'email': emailAluno,
        'dataNascimento': dataNascimento,
        'responsavel': {
          'nome': nomeResponsavel,
          'telefone': telefoneResponsavel,
        },
        'faixaRenda': ?faixaRenda?.valor,
      });

      // 3. Regista também o histórico na coleção 'matriculas' da secretaria.
      // Só o necessário para a listagem (LGPD: CPF e contatos não entram aqui).
      lote.set(_db.collection('matriculas').doc(), {
        'alunoUid': alunoRef.id, // Referência ao ID do aluno criado
        'aluno': nomeAluno,
        'turma': turma,
        'responsavel': nomeResponsavel,
        'data': FieldValue.serverTimestamp(),
        'status': 'Confirmada',
      });
      await lote.commit();

      // A API registra o motivo ("faltam dados") e atualiza o resumo da turma
      unawaited(ApiIA.recalcularRiscoAluno(alunoRef.id));

      return true;
    } catch (e) {
      return false;
    }
  }
}
