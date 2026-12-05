import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

Future<BuildContext> _montar(
  WidgetTester tester, {
  ThemeData? temaDoApp,
}) async {
  late BuildContext contexto;
  await tester.pumpWidget(
    MaterialApp(
      theme: temaDoApp,
      home: TemaDoProjeto(
        child: Builder(
          builder: (c) {
            contexto = c;
            return const Scaffold(body: SizedBox.shrink());
          },
        ),
      ),
    ),
  );
  return contexto;
}

void main() {
  testWidgets('botões, campos e cores seguem o padrão do projeto', (
    tester,
  ) async {
    final tema = Theme.of(await _montar(tester));
    expect(tema.colorScheme.primary, EstilosApp.primary);
    expect(tema.scaffoldBackgroundColor, EstilosApp.background);

    final botao = tema.elevatedButtonTheme.style!;
    expect(botao.backgroundColor!.resolve({}), EstilosApp.primary);
    expect(botao.foregroundColor!.resolve({}), Colors.white);
    final forma = botao.shape!.resolve({})! as RoundedRectangleBorder;
    expect(forma.borderRadius, BorderRadius.circular(8));

    final campos = tema.inputDecorationTheme;
    expect(campos.enabledBorder, isA<OutlineInputBorder>());
    expect(campos.focusedBorder!.borderSide.color, EstilosApp.primary);

    expect(tema.appBarTheme.backgroundColor, Colors.white);
    expect(tema.dialogTheme.backgroundColor, Colors.white);
    expect(tema.tabBarTheme.indicatorColor, EstilosApp.primary);
  });

  test('cores de texto e de botão têm contraste AA (4,5:1)', () {
    double contraste(Color a, Color b) {
      final (claro, escuro) = a.computeLuminance() > b.computeLuminance()
          ? (a, b)
          : (b, a);
      return (claro.computeLuminance() + 0.05) /
          (escuro.computeLuminance() + 0.05);
    }

    // Texto branco sobre a cor (botões, avisos) e a cor como texto em fundo branco
    const comBranco = {
      'primary': EstilosApp.primary,
      'sucesso': EstilosApp.sucesso,
      'perigo': EstilosApp.perigo,
      'info': EstilosApp.info,
      'avisoTexto': EstilosApp.avisoTexto,
      'textoSecundario': EstilosApp.textoSecundario,
      'rotuloCampo': EstilosApp.rotuloCampo,
      'textDark': EstilosApp.textDark,
    };
    for (final MapEntry(key: nome, value: cor) in comBranco.entries) {
      expect(
        contraste(cor, Colors.white),
        greaterThanOrEqualTo(4.5),
        reason: nome,
      );
    }
    // Texto secundário também direto no fundo cinza das telas
    expect(
      contraste(EstilosApp.textoSecundario, EstilosApp.background),
      greaterThanOrEqualTo(4.5),
    );
    // Texto sobre os fundos claros de etiqueta
    expect(
      contraste(EstilosApp.primariaEscura, EstilosApp.primariaSuave),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contraste(EstilosApp.sucesso, EstilosApp.sucessoFundo),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contraste(EstilosApp.perigoTexto, EstilosApp.perigoFundo),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contraste(EstilosApp.avisoTexto, EstilosApp.avisoFundo),
      greaterThanOrEqualTo(4.5),
    );
    // Ícones e barras: 3:1
    expect(contraste(EstilosApp.aviso, Colors.white), greaterThanOrEqualTo(3));
  });

  testWidgets('mantém a fonte definida pelo app', (tester) async {
    final tema = Theme.of(
      await _montar(tester, temaDoApp: ThemeData(fontFamily: 'Arial')),
    );
    expect(tema.textTheme.bodyMedium!.fontFamily, 'Arial');
    // Estes estilos substituem o texto inteiro: sem herdar, a fonte mudaria
    final estilos = <TextStyle?>[
      tema.appBarTheme.titleTextStyle,
      tema.dialogTheme.titleTextStyle,
      tema.elevatedButtonTheme.style!.textStyle!.resolve({}),
      tema.chipTheme.labelStyle,
    ];
    for (final estilo in estilos) {
      expect(estilo!.fontFamily, 'Arial');
    }
  });

  testWidgets('janelas abertas a partir da tela herdam o tema', (tester) async {
    final contexto = await _montar(tester);
    late ThemeData temaDaJanela;
    showDialog<void>(
      context: contexto,
      builder: (c) {
        temaDaJanela = Theme.of(c);
        return const AlertDialog(title: Text('Janela'));
      },
    );
    await tester.pumpAndSettle();
    expect(temaDaJanela.colorScheme.primary, EstilosApp.primary);
  });
}
