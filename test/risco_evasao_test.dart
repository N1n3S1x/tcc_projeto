import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sistema_tcc_final/api/api_ia.dart';
import 'package:sistema_tcc_final/service/perfis.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';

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

  testWidgets('etiqueta mostra ícone, rótulo e percentual', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: EtiquetaRisco(nivel: NivelRisco.alto, risco: 0.857),
        ),
      ),
    );
    expect(find.text('Alto · 86%'), findsOneWidget);
    expect(find.byIcon(NivelRisco.alto.icone), findsOneWidget);
  });
}
