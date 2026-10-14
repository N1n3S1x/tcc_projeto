import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sistema_tcc_final/api/api_ia.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';
import 'package:sistema_tcc_final/service/texto.dart';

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
    FaixaRenda? faixaRenda, // opcional: a família pode preferir não informar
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
      // Frequência e média começam vazias: o risco fica "Não calculado" até
      // haver chamadas e notas lançadas (nunca "baixo" por falta de dados).
      DocumentReference alunoRef = await _db.collection('alunos').add({
        'nome': nomeAluno,
        'nomeBusca': normalizarBusca(nomeAluno), // busca por nome no painel
        'cpf': cpf,
        'dataNascimento': dataNascimento,
        'turma': turma,
        'matricula': int.parse(
          DateTime.now().millisecondsSinceEpoch.toString().substring(5),
        ), // Gerador simples de número de matrícula
        'disciplinas': disciplinasPadrao,
        'responsavel': {
          'nome': nomeResponsavel,
          'telefone': telefoneResponsavel,
        },
        'faixaRenda': ?faixaRenda?.valor,
        'statusMatricula': StatusMatricula.ativo,
        'aulasRegistradas': 0,
        'faltas': 0,
        'faltasJustificadas': 0,
        // Resultado "vazio": o aluno já aparece no painel (ordenado por risco)
        'riscoEvasao': null,
        'classificacaoRisco': 'Não calculado',
        'criadoEm': FieldValue.serverTimestamp(),
      });

      // 3. Regista também o histórico na coleção 'matriculas' da secretaria.
      // Só o necessário para a listagem (LGPD: CPF e contatos ficam apenas no aluno).
      await _db.collection('matriculas').add({
        'alunoUid': alunoRef.id, // Referência ao ID do aluno criado
        'aluno': nomeAluno,
        'turma': turma,
        'responsavel': nomeResponsavel,
        'data': FieldValue.serverTimestamp(),
        'status': 'Confirmada',
      });

      // A API registra o motivo ("faltam dados") e atualiza o resumo da turma
      unawaited(ApiIA.recalcularRiscoAluno(alunoRef.id));

      return true;
    } catch (e) {
      return false;
    }
  }
}
