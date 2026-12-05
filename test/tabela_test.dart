import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';
import 'package:sistema_tcc_final/telas/usuarioProfessor/listas_celular.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';
import 'package:sistema_tcc_final/widgets/tabela.dart';

double _contraste(Color a, Color b) {
  final (claro, escuro) = a.computeLuminance() > b.computeLuminance()
      ? (a, b)
      : (b, a);
  return (claro.computeLuminance() + 0.05) / (escuro.computeLuminance() + 0.05);
}

Future<void> _mostrar(
  WidgetTester tester,
  Widget tela, {
  double largura = 1000,
}) async {
  tester.view.physicalSize = Size(largura, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: EstilosApp.temaDoApp(),
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: tela,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('iniciais: duas primeiras palavras com letra', () {
    expect(iniciaisDoNome('Ana Beatriz Rocha'), 'AB');
    expect(iniciaisDoNome('Aluno 0008 da Silva'), 'AS'); // pula número e "da"
    expect(iniciaisDoNome('josé'), 'J');
    expect(iniciaisDoNome('Li'), 'L');
    expect(iniciaisDoNome('  '), '?');
  });

  test('estado da nota enquanto o professor digita', () {
    expect(estadoDaNota('', null), EstadoNota.semNota);
    expect(estadoDaNota('', 8.0), EstadoNota.salva); // vazio não apaga
    expect(estadoDaNota('8', 8.0), EstadoNota.salva);
    expect(estadoDaNota('8,0', 8.0), EstadoNota.salva);
    expect(estadoDaNota('8,5', 8.0), EstadoNota.alterada);
    expect(estadoDaNota('7', null), EstadoNota.alterada);
    expect(estadoDaNota('12', null), EstadoNota.invalida);
    expect(estadoDaNota('abc', 7.0), EstadoNota.invalida);
  });

  test('etiquetas de risco legíveis (AA) e com o nível escrito', () {
    for (final nivel in NivelRisco.values) {
      expect(
        _contraste(nivel.corTexto, nivel.fundo),
        greaterThanOrEqualTo(4.5),
        reason: nivel.rotulo,
      );
    }
  });

  group('tabela', () {
    const colunas = [
      ColunaTabela('Aluno', flex: 3, ordenavel: true),
      ColunaTabela('Média', largura: 90, numerica: true, ordenavel: true),
      ColunaTabela('Situação', largura: 150),
    ];

    testWidgets('títulos em maiúsculas; clicar ordena pela coluna', (
      tester,
    ) async {
      final pedidos = <int>[];
      await _mostrar(
        tester,
        TabelaDoSistema(
          colunas: colunas,
          ordem: const OrdemTabela(0),
          aoOrdenar: pedidos.add,
          linhas: [
            LinhaDaTabela([
              const CelulaPessoa(nome: 'Ana Souza', detalhe: 'Matrícula 1'),
              const TextoNota(6.5),
              const EtiquetaStatus.aviso('Recuperação'),
            ]),
          ],
        ),
      );
      expect(find.text('ALUNO'), findsOneWidget);
      expect(find.text('SITUAÇÃO'), findsOneWidget);
      expect(find.text('6,5'), findsOneWidget);
      expect(find.text('AS'), findsOneWidget); // avatar
      expect(find.byIcon(Icons.arrow_upward), findsOneWidget); // coluna ativa

      await tester.tap(find.text('MÉDIA'));
      expect(pedidos, [1]);
      // Situação não é ordenável: o título não é botão
      await tester.tap(find.text('SITUAÇÃO'));
      expect(pedidos, [1]);
    });

    testWidgets('mesma coluna inverte o sentido; nova começa crescente', (
      tester,
    ) async {
      const ordem = OrdemTabela(1);
      expect(ordem.alternar(1).crescente, isFalse);
      expect(ordem.alternar(1).alternar(1).crescente, isTrue);
      expect(ordem.alternar(0).coluna, 0);
      expect(ordem.alternar(0).crescente, isTrue);
    });

    testWidgets('estreita demais rola para o lado em vez de estourar', (
      tester,
    ) async {
      await _mostrar(
        tester,
        TabelaDoSistema(
          colunas: colunas,
          larguraMinima: 700,
          linhas: [
            for (var i = 0; i < 3; i++)
              LinhaDaTabela([
                CelulaPessoa(nome: 'Aluno $i com um nome bem comprido'),
                const TextoNota(4.0),
                const EtiquetaStatus.perigo('Reprovado'),
              ]),
          ],
        ),
        largura: 380,
      );
      expect(tester.takeException(), isNull);
      expect(
        find.descendant(
          of: find.byType(TabelaDoSistema),
          matching: find.byType(SingleChildScrollView),
        ),
        findsOneWidget,
      );
    });

    testWidgets('sem linhas mostra o aviso', (tester) async {
      await _mostrar(
        tester,
        const TabelaDoSistema(
          colunas: colunas,
          linhas: [],
          vazio: AvisoDaTabela('Nenhum aluno nesta turma.'),
        ),
      );
      expect(find.text('Nenhum aluno nesta turma.'), findsOneWidget);
      expect(find.text('ALUNO'), findsNothing);
    });
  });

  test('frequência abaixo de 75% e nota abaixo de 5 em vermelho', () {
    expect(corDaNota(4.9), EstilosApp.perigo);
    expect(corDaNota(5.0), EstilosApp.avisoTexto);
    expect(corDaNota(7.0), EstilosApp.tituloCartao);
    expect(corDaNota(null), EstilosApp.textoDica);
  });
}
