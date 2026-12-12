import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sistema_tcc_final/service/Model/aluno/aluno.dart';
import 'package:sistema_tcc_final/service/escola.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';

void main() {
  test('documento atual: contadores de chamada e risco gravado pela API', () {
    final aluno = Aluno.fromMap({
      'nome': 'Ana Souza',
      'matricula': 2026010,
      'turma': '3ª Série A',
      'aulasRegistradas': 40,
      'faltas': 22,
      'notaMediaGeral': 3.0,
      'faixaRenda': 'baixa',
      'statusMatricula': 'Ativo',
      'riscoEvasao': 1.0,
      'classificacaoRisco': 'Alto',
      'fatoresRisco': [
        'Frequência de 45%, abaixo do mínimo legal de 75% (LDB, art. 24).',
      ],
      'riscoAtualizadoEm': Timestamp.fromDate(DateTime(2026, 10, 13, 9, 30)),
    }, 'a1');

    expect(aluno.getFrequencia, 45.0);
    expect(aluno.mediaGeral, 3.0);
    expect(aluno.nivelRisco, NivelRisco.alto);
    expect(aluno.fatoresRisco, hasLength(1));
    expect(aluno.riscoAtualizadoEm, DateTime(2026, 10, 13, 9, 30));
    expect(aluno.estaAtivo, isTrue);
  });

  test(
    'registro antigo: risco em texto, matrícula em texto e renda em reais',
    () {
      final aluno = Aluno.fromMap({
        'nome': 'João Aluno',
        'matricula': '2026001',
        'frequencia': 92.5,
        'renda': 1500.0,
        'riscoEvasao': 'Baixo Risco',
      }, 'joao');

      expect(aluno.getMatricula, 2026001);
      expect(aluno.getFrequencia, 92.5);
      expect(aluno.getRiscoEvasao, isNull);
      expect(aluno.nivelRisco, NivelRisco.baixo);
      expect(aluno.statusMatricula, StatusMatricula.ativo);
    },
  );

  test('aluno recém-matriculado fica "Não calculado"', () {
    final aluno = Aluno.fromMap({
      'nome': 'Bia Lima',
      'turma': '2ª Série B',
      'aulasRegistradas': 0,
      'faltas': 0,
    }, 'b2');

    expect(aluno.getFrequencia, isNull);
    expect(aluno.mediaGeral, isNull);
    expect(aluno.nivelRisco, NivelRisco.naoCalculado);
  });

  test('o que o app grava não inclui campos de risco (só a API grava)', () {
    final aluno = Aluno(
      idAuth: 'x',
      matricula: 1,
      nomeCompleto: 'Teste',
      email: 'teste@escola.com',
      turma: '3ª Série A',
      riscoEvasao: 0.9,
      classificacaoRisco: 'Alto',
    );
    final mapa = aluno.toMap();
    expect(mapa.containsKey('riscoEvasao'), isFalse);
    expect(mapa.containsKey('classificacaoRisco'), isFalse);
  });

  test('dados pessoais não vão para o documento que os professores leem', () {
    final aluno = Aluno(
      idAuth: 'x',
      matricula: 1,
      nomeCompleto: 'Teste',
      email: 'teste@escola.com',
      telefone: '9999',
      faixaRenda: 'baixa',
      turma: '3ª Série A',
    );
    final principal = aluno.toMap();
    for (final campo in ['email', 'telefone', 'faixaRenda', 'cpf', 'renda']) {
      expect(principal.containsKey(campo), isFalse, reason: campo);
    }
    expect(aluno.dadosPrivados, {
      'email': 'teste@escola.com',
      'telefone': '9999',
      'faixaRenda': 'baixa',
    });
  });

  test('o campo antigo `notas` do documento principal é ignorado', () {
    // As notas atuais ficam em alunos/{id}/disciplinas; esse campo ninguém atualiza
    final aluno = Aluno.fromMap({
      'nome': 'João Aluno',
      'notas': [10.0, 10.0],
    }, 'joao');
    expect(aluno.mediaGeral, isNull);
    expect(aluno.toMap().containsKey('notas'), isFalse);
  });

  test('lê intervenções e acesso do documento', () {
    final aluno = Aluno.fromMap({
      'nome': 'Ana',
      'totalIntervencoes': 2,
      'temAcesso': true,
    }, 'a1');
    expect(aluno.totalIntervencoes, 2);
    expect(aluno.temAcesso, isTrue);
    expect(Aluno.fromMap({'nome': 'Bia'}, 'b').totalIntervencoes, 0);
    expect(Aluno.fromMap({'nome': 'Bia'}, 'b').temAcesso, isFalse);
  });

  group('disciplinas que o aluno cursa', () {
    test('cadastro sem o campo cursa todas as disciplinas da escola', () {
      final aluno = Aluno.fromMap({'nome': 'Ana'}, 'a1');
      expect(aluno.disciplinas, disciplinasDaEscola);
      expect(aluno.cursa('Geografia'), isTrue);
    });

    test('lê a lista gravada pela gestão', () {
      final aluno = Aluno.fromMap({
        'nome': 'Ana',
        'disciplinas': ['Matemática', ' História ', '', 7],
      }, 'a1');
      expect(aluno.disciplinas, ['Matemática', 'História', '7']);
      expect(aluno.cursa('Geografia'), isFalse);
    });

    test('ordem: as da escola primeiro, depois as demais', () {
      expect(
        ordenarDisciplinas({
          'Robótica',
          'História',
          'Espanhol',
          'Matemática',
          'Física',
        }),
        ['Matemática', 'Física', 'História', 'Espanhol', 'Robótica'],
      );
    });

    test('a lista de disciplinas não vai no toMap (só a ficha a altera)', () {
      final aluno = Aluno.fromMap({
        'nome': 'Ana',
        'disciplinas': ['Matemática'],
      }, 'a1');
      expect(aluno.toMap().containsKey('disciplinas'), isFalse);
    });
  });
}
