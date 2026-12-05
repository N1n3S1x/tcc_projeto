import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sistema_tcc_final/api/api_ia.dart';
import 'package:sistema_tcc_final/service/perfis.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';
import 'package:sistema_tcc_final/telas/tela_login.dart';
import 'package:sistema_tcc_final/telas/usuarioAluno/tela_aluno.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

void main() {
  group('NivelRisco', () {
    test('lê a classificação gravada pela API', () {
      expect(NivelRisco.de('Alto'), NivelRisco.alto);
      expect(NivelRisco.de('Médio'), NivelRisco.medio);
      expect(NivelRisco.de('Baixo'), NivelRisco.baixo);
      expect(NivelRisco.de('Não calculado'), NivelRisco.naoCalculado);
    });

    test('aceita formatos antigos do banco', () {
      expect(NivelRisco.de('Baixo Risco'), NivelRisco.baixo);
      expect(NivelRisco.de(null, risco: 1.0), NivelRisco.alto);
      expect(NivelRisco.de(null, risco: 0.0), NivelRisco.baixo);
    });

    test('sem dados nunca vira baixo risco', () {
      expect(NivelRisco.de(null), NivelRisco.naoCalculado);
      expect(NivelRisco.de(''), NivelRisco.naoCalculado);
    });

    test('alto e médio pedem atenção', () {
      expect(NivelRisco.alto.pedeAtencao, isTrue);
      expect(NivelRisco.medio.pedeAtencao, isTrue);
      expect(NivelRisco.baixo.pedeAtencao, isFalse);
      expect(NivelRisco.naoCalculado.pedeAtencao, isFalse);
    });
  });

  group('regras de negócio', () {
    test('transferência não é evasão e aluno ativo não tem rótulo', () {
      expect(StatusMatricula.rotuloParaIA(StatusMatricula.evadido), 1);
      expect(StatusMatricula.rotuloParaIA(StatusMatricula.concluido), 0);
      expect(StatusMatricula.rotuloParaIA(StatusMatricula.transferido), isNull);
      expect(StatusMatricula.rotuloParaIA(StatusMatricula.ativo), isNull);
    });

    test('média ignora bimestres sem nota (0,0)', () {
      expect(mediaDasNotasLancadas([8.0, 0.0, 0.0, 0.0]), 8.0);
      expect(mediaDasNotasLancadas([6.0, 8.0, 0.0]), 7.0);
      expect(mediaDasNotasLancadas([0.0, 0.0]), isNull);
    });

    test(
      'notas editadas no console: inteiro vale, lixo vira bimestre sem nota',
      () {
        // O console grava 8 como inteiro; antes isso esvaziava a turma no Lançar Notas
        expect(notasDosBimestres([8, 7.5]), [8.0, 7.5, 0.0, 0.0]);
        expect(notasDosBimestres(['9', null, 6, 5.5, 4]), [0.0, 0.0, 6.0, 5.5]);
        expect(notasDosBimestres(null), [0.0, 0.0, 0.0, 0.0]);
        expect(notasDosBimestres(7), [0.0, 0.0, 0.0, 0.0]);
      },
    );

    test('nota digitada: só números de 0 a 10, com vírgula ou ponto', () {
      expect(lerNota('8,5'), 8.5);
      expect(lerNota(' 7.25 '), 7.25);
      expect(lerNota('0'), 0.0);
      expect(lerNota('10'), 10.0);
      for (final invalida in [
        '85',
        '-1',
        '10,1',
        'abc',
        '8,5,1',
        'NaN',
        'Infinity',
        '',
      ]) {
        expect(lerNota(invalida), isNull, reason: invalida);
      }
    });

    test('score aparece como votos do comitê, não como probabilidade', () {
      expect(descreverVotos(0.0), '0 de 7 redes');
      expect(
        descreverVotos(0.8571),
        '6 de 7 redes',
      ); // a API arredonda a 4 casas
      expect(descreverVotos(0.1429), '1 de 7 redes');
      expect(descreverVotos(1.0), '7 de 7 redes');
      expect(descreverVotos(0.62), '≈ 4 de 7 redes'); // renda não informada
    });

    test('boletim: bimestre sem nota não conta como zero', () {
      final so1oBimestre = [8.0, 0.0, 0.0, 0.0];
      expect(mediaDasNotasLancadas(so1oBimestre), 8.0);
      expect(SituacaoDisciplina.de(so1oBimestre), SituacaoDisciplina.cursando);
      expect(
        SituacaoDisciplina.de([0.0, 0.0, 0.0, 0.0]),
        SituacaoDisciplina.semNotas,
      );
      expect(SituacaoDisciplina.de([]), SituacaoDisciplina.semNotas);
    });

    test('boletim: resultado final só com os quatro bimestres', () {
      expect(
        SituacaoDisciplina.de([7.0, 7.0, 7.0, 7.0]),
        SituacaoDisciplina.aprovado,
      );
      expect(
        SituacaoDisciplina.de([6.9, 6.9, 6.9, 6.9]),
        SituacaoDisciplina.recuperacao,
      );
      expect(
        SituacaoDisciplina.de([5.0, 5.0, 5.0, 5.0]),
        SituacaoDisciplina.recuperacao,
      );
      expect(
        SituacaoDisciplina.de([4.9, 4.9, 4.9, 4.9]),
        SituacaoDisciplina.reprovado,
      );
      // Três notas altas ainda não aprovam, e três baixas ainda não reprovam
      expect(
        SituacaoDisciplina.de([9.0, 9.0, 9.0, 0.0]),
        SituacaoDisciplina.cursando,
      );
      expect(
        SituacaoDisciplina.de([2.0, 2.0, 2.0, 0.0]),
        SituacaoDisciplina.cursando,
      );
    });

    test('boletim: bimestre sem nota aparece vazio, não como 0,0', () {
      final linha = SubjectGrade(
        'Matemática',
        [8.0, 0.0],
        8.0,
        SituacaoDisciplina.cursando,
      );
      expect(linha.notaDoBimestre(0), '8,0');
      expect(linha.notaDoBimestre(1), '—');
      expect(linha.notaDoBimestre(3), '—'); // lista antiga, com menos notas
    });

    test('frequência a partir dos contadores de chamada', () {
      expect(frequenciaPercentual(40, 10), 75.0);
      expect(frequenciaPercentual(0, 0), isNull);
      expect(
        frequenciaPercentual(10, 15),
        0.0,
      ); // faltas nunca passam das aulas
    });

    test('faixas de renda', () {
      expect(FaixaRenda.de('media'), FaixaRenda.media);
      expect(FaixaRenda.de(null), isNull);
      expect(FaixaRenda.de('rica'), isNull);
    });

    test('perfil na forma canônica (o banco já teve "Diretor")', () {
      expect(perfilCanonico('direcao'), perfilDirecao);
      expect(perfilCanonico('Diretor'), perfilDirecao);
      expect(perfilCanonico('Secretário'), perfilSecretaria);
      expect(perfilCanonico('Coordenação'), perfilCoordenacao);
      expect(perfilCanonico('Funcionário'), isNull);
    });

    test('só a direção vê "Atualizar modelo" (a API recusa os outros)', () {
      expect(podeAtualizarModelo('direcao'), isTrue);
      expect(podeAtualizarModelo('Diretora'), isTrue);
      expect(podeAtualizarModelo('coordenacao'), isFalse);
      expect(podeAtualizarModelo('secretaria'), isFalse);
      expect(podeAtualizarModelo(null), isFalse);
    });
  });

  test('erro de login vira mensagem para o usuário', () {
    const senhaErrada = 'E-mail ou senha incorretos.';
    expect(mensagemErroLogin('invalid-credential'), senhaErrada);
    expect(mensagemErroLogin('wrong-password'), senhaErrada);
    expect(mensagemErroLogin('user-not-found'), senhaErrada);
    expect(mensagemErroLogin('too-many-requests'), contains('Aguarde'));
    expect(mensagemErroLogin('network-request-failed'), contains('internet'));
    expect(mensagemErroLogin('qualquer-outro'), contains('Não foi possível'));
  });

  test('resposta da API é convertida', () {
    final r = ResultadoRisco.fromJson({
      'risco': 0.857,
      'classificacao': 'Alto',
      'fatores': ['Frequência de 45%, abaixo do mínimo legal de 75%.'],
      'perfil': 'Frequência entre 31% e 68%...',
      'versaoModelo': '20261013-1836-e0dbfb',
    });
    expect(r.risco, 0.857);
    expect(NivelRisco.de(r.classificacao), NivelRisco.alto);
    expect(r.fatores, hasLength(1));
  });

  testWidgets('etiqueta mostra o nível escrito e os votos', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: EtiquetaRisco(nivel: NivelRisco.alto, risco: 0.8571),
        ),
      ),
    );
    expect(find.text('Alto'), findsOneWidget);
    expect(find.text('6 de 7 redes'), findsOneWidget);
  });

  group('Frequência na tela do aluno', () {
    test('mostra o percentual e as faltas do diário', () {
      const r = ResumoFrequencia(percentual: 88, faltas: 3, aulas: 25);
      expect(r.valor, '88%');
      expect(r.detalhe, '3 faltas em 25 aulas');
      expect(r.abaixoDoMinimo, isFalse);
      expect(
        const ResumoFrequencia(percentual: 100, faltas: 0, aulas: 1).detalhe,
        '0 faltas em 1 aula',
      );
    });

    test('abaixo de 75% avisa, sem arredondar 74,6% para "75%"', () {
      const r = ResumoFrequencia(percentual: 74.6, faltas: 1, aulas: 4);
      expect(r.abaixoDoMinimo, isTrue);
      expect(r.valor, '74,6%');
      expect(r.detalhe, 'Abaixo de 75%: 1 falta em 4 aulas');
      // Exatamente o mínimo não é "abaixo"
      expect(
        const ResumoFrequencia(
          percentual: 75,
          faltas: 1,
          aulas: 4,
        ).abaixoDoMinimo,
        isFalse,
      );
    });

    test('sem aula registrada não inventa frequência', () {
      const r = ResumoFrequencia(percentual: null, faltas: 0, aulas: 0);
      expect(r.semRegistro, isTrue);
      expect(r.valor, '—');
      expect(r.detalhe, 'Nenhuma aula registrada');
    });

    test('cadastro antigo só com o percentual', () {
      const r = ResumoFrequencia(percentual: 60, faltas: 0, aulas: 0);
      expect(r.detalhe, 'Abaixo do mínimo de 75%');
    });

    Future<void> mostrar(WidgetTester tester, Map<String, dynamic>? dados) =>
        tester.pumpWidget(
          MaterialApp(
            theme: EstilosApp.temaDoApp(),
            home: Scaffold(body: CartaoFrequencia(dados: Stream.value(dados))),
          ),
        );

    testWidgets('cartão lê os contadores de chamada do aluno', (tester) async {
      await mostrar(tester, {'aulasRegistradas': 20, 'faltas': 6});
      await tester.pump();
      expect(find.text('Frequência'), findsOneWidget);
      expect(find.text('70%'), findsOneWidget);
      expect(find.text('Abaixo de 75%: 6 faltas em 20 aulas'), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    });

    testWidgets('cartão sem chamada mostra "—"', (tester) async {
      await mostrar(tester, {'aulasRegistradas': 0, 'faltas': 0});
      await tester.pump();
      expect(find.text('—'), findsOneWidget);
      expect(find.text('Nenhuma aula registrada'), findsOneWidget);
    });
  });

  group('boletim: disciplina encerrada', () {
    testWidgets('mostra "Encerrada" e mantém as notas e a média', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: EstilosApp.temaDoApp(),
          home: Scaffold(
            body: GradeTableWidget(
              subjects: [
                SubjectGrade(
                  'Geografia',
                  const [7.0, 8.0, 0.0, 0.0],
                  7.5,
                  SituacaoDisciplina.cursando,
                  encerrada: true,
                ),
                SubjectGrade(
                  'História',
                  const [9.0, 0.0, 0.0, 0.0],
                  9.0,
                  SituacaoDisciplina.cursando,
                ),
              ],
            ),
          ),
        ),
      );
      expect(find.text('Encerrada'), findsOneWidget);
      expect(find.text('Cursando'), findsOneWidget);
      expect(find.text('7,5'), findsOneWidget); // a média continua aparecendo
      expect(find.text('8,0'), findsOneWidget);
      expect(find.textContaining('Saiu da disciplina'), findsOneWidget);
    });
  });
}
