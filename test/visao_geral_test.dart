import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sistema_tcc_final/service/Model/DataBase/bancoDados.dart';
import 'package:sistema_tcc_final/service/consultas_alunos.dart';
import 'package:sistema_tcc_final/service/escola.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';
import 'package:sistema_tcc_final/telas/usuarioDiretoria/tela_diretoria.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

/// Indicadores de uma escola de 3.000 alunos, sem Firebase.
class BancoFalso extends BancoDados {
  int consultas = 0;

  @override
  Future<IndicadoresPainel> carregarIndicadoresPainel(int ano) async {
    consultas++;
    return IndicadoresPainel(
      risco: const ContagemRisco(
        total: 3000,
        porNivel: {
          NivelRisco.alto: 420,
          NivelRisco.medio: 380,
          NivelRisco.baixo: 2050,
          NivelRisco.naoCalculado: 100,
        },
      ),
      professores: 120,
      ocorrencias: 860,
      matriculasPorMes: [300, 250, 40, 20, 10, 5, 30, 15, 10, 5, 2, 1],
      turmas: [
        for (final (i, turma) in turmasDaEscola.indexed)
          ResumoTurma(
            turma: turma,
            alunosAtivos: 214,
            alunosComNota: 200,
            media: 5 + i % 5,
          ),
      ],
    );
  }
}

void main() {
  for (final (nome, tamanho) in [
    ('celular', const Size(390, 844)),
    ('tablet', const Size(800, 1280)),
    ('desktop', const Size(1440, 900)),
  ]) {
    testWidgets('visão geral cabe na tela: $nome', (tester) async {
      tester.view.physicalSize = tamanho;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final banco = BancoFalso();

      await tester.pumpWidget(
        MaterialApp(
          theme: EstilosApp.temaDoApp(),
          home: Scaffold(
            body: TelaDiretoria(
              activeSection: 'visao-geral',
              bancoDados: banco,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull); // nenhum estouro de layout
      expect(find.text('3000'), findsOneWidget);
      expect(find.text('3ª Série B'), findsOneWidget); // última turma da lista
      expect(banco.consultas, 1);

      // Reconstruir a tela não refaz as consultas ao banco
      await tester.pumpWidget(
        MaterialApp(
          theme: EstilosApp.temaDoApp(),
          home: Scaffold(
            body: TelaDiretoria(
              activeSection: 'visao-geral',
              bancoDados: banco,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(banco.consultas, 1);
    });
  }
}
