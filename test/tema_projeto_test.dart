import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

Future<BuildContext> _montar(
  WidgetTester tester, {
  Color destaque = EstilosApp.destaque,
  ThemeData? temaDoApp,
}) async {
  late BuildContext contexto;
  await tester.pumpWidget(
    MaterialApp(
      theme: temaDoApp,
      home: TemaDoProjeto(
        destaque: destaque,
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
    expect(tema.colorScheme.primary, EstilosApp.destaque);
    expect(tema.scaffoldBackgroundColor, EstilosApp.background);

    final botao = tema.elevatedButtonTheme.style!;
    expect(botao.backgroundColor!.resolve({}), EstilosApp.destaque);
    expect(botao.foregroundColor!.resolve({}), Colors.white);
    final forma = botao.shape!.resolve({})! as RoundedRectangleBorder;
    expect(forma.borderRadius, BorderRadius.circular(8));

    final campos = tema.inputDecorationTheme;
    expect(campos.enabledBorder, isA<OutlineInputBorder>());
    expect(campos.focusedBorder!.borderSide.color, EstilosApp.destaque);

    expect(tema.appBarTheme.backgroundColor, Colors.white);
    expect(tema.dialogTheme.backgroundColor, Colors.white);
    expect(tema.tabBarTheme.indicatorColor, EstilosApp.destaque);
  });

  testWidgets('a Diretoria usa o destaque dela', (tester) async {
    final tema = Theme.of(
      await _montar(tester, destaque: EstilosApp.destaqueDiretoria),
    );
    expect(tema.colorScheme.primary, EstilosApp.destaqueDiretoria);
    expect(
      tema.elevatedButtonTheme.style!.backgroundColor!.resolve({}),
      EstilosApp.destaqueDiretoria,
    );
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
    expect(temaDaJanela.colorScheme.primary, EstilosApp.destaque);
  });
}
