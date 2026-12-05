import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sistema_tcc_final/service/consultas_alunos.dart';
import 'package:sistema_tcc_final/telas/usuarioDiretoria/calendario_view.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

class FonteEventosMemoria implements FonteEventos {
  final List<EventoEscolar> eventos = [];
  final List<DateTime> mesesPedidos = [];

  @override
  Future<List<EventoEscolar>> listarEventos(
    DateTime inicio,
    DateTime fim,
  ) async {
    mesesPedidos.add(inicio);
    return eventos
        .where((e) => !e.data.isBefore(inicio) && e.data.isBefore(fim))
        .toList()
      ..sort((a, b) => a.data.compareTo(b.data));
  }

  @override
  Future<void> criarEvento({
    required String titulo,
    required DateTime data,
    String? detalhes,
  }) async {
    eventos.add(
      EventoEscolar(
        id: 'e${eventos.length}',
        titulo: titulo,
        data: data,
        detalhes: detalhes,
      ),
    );
  }

  @override
  Future<void> removerEvento(String id) async {
    eventos.removeWhere((e) => e.id == id);
  }
}

/// Erro como o Firestore do Windows devolve quando as regras recusam a leitura.
class _FonteSemPermissao extends FonteEventosMemoria {
  bool negar = true;

  @override
  Future<List<EventoEscolar>> listarEventos(DateTime inicio, DateTime fim) {
    if (negar) {
      throw PlatformException(
        code: 'firebase_firestore',
        message: 'Missing or insufficient permissions.',
        details: {'code': 'permission-denied'},
      );
    }
    return super.listarEventos(inicio, fim);
  }
}

final _hoje = DateTime(2026, 11, 3); // uma terça-feira

Future<void> _abrir(
  WidgetTester tester,
  FonteEventosMemoria fonte, {
  Size tamanho = const Size(1440, 900),
}) async {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: EstilosApp.temaDoApp(),
      home: Scaffold(
        body: CalendarioView(fonte: fonte, hoje: _hoje),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('mostra o mês atual, com a quantidade certa de dias', (
    tester,
  ) async {
    final fonte = FonteEventosMemoria();
    await _abrir(tester, fonte);
    expect(find.text('Novembro 2026'), findsOneWidget);
    expect(find.text('30'), findsOneWidget);
    expect(find.text('31'), findsNothing);
    expect(fonte.mesesPedidos.single, DateTime(2026, 11));

    await tester.tap(find.byTooltip('Próximo mês'));
    await tester.pumpAndSettle();
    expect(find.text('Dezembro 2026'), findsOneWidget);
    expect(find.text('31'), findsOneWidget);
    expect(fonte.mesesPedidos.last, DateTime(2026, 12));

    await tester.tap(find.byTooltip('Próximo mês'));
    await tester.tap(find.byTooltip('Próximo mês'));
    await tester.pumpAndSettle();
    expect(find.text('Fevereiro 2027'), findsOneWidget);
    expect(find.text('28'), findsOneWidget);
    expect(find.text('29'), findsNothing);
  });

  testWidgets('o dia 1º cai na coluna certa da semana', (tester) async {
    await _abrir(tester, FonteEventosMemoria()); // 01/11/2026 é domingo
    final grade = tester.widget<GridView>(find.byType(GridView));
    final delegate = grade.childrenDelegate as SliverChildBuilderDelegate;
    expect(delegate.childCount, 30); // nenhuma célula vazia antes do dia 1

    await tester.tap(find.byTooltip('Próximo mês')); // 01/12/2026 é terça
    await tester.pumpAndSettle();
    final dezembro = tester.widget<GridView>(find.byType(GridView));
    final delegateDezembro =
        dezembro.childrenDelegate as SliverChildBuilderDelegate;
    expect(delegateDezembro.childCount, 2 + 31);
  });

  testWidgets('cria, filtra pelo dia e remove um evento', (tester) async {
    final fonte = FonteEventosMemoria();
    await _abrir(tester, fonte);
    expect(find.textContaining('Nenhum evento'), findsOneWidget);

    await tester.tap(find.text('20'));
    await tester.pumpAndSettle();
    expect(find.text('Eventos do dia 20'), findsOneWidget);

    await tester.tap(find.text('Novo evento'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(find.text('Informe o título'), findsOneWidget);
    expect(fonte.eventos, isEmpty);

    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(0), 'Reunião de Pais');
    await tester.enterText(campos.at(1), '19:00, Auditório');
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(fonte.eventos.single.data, DateTime(2026, 11, 20));
    expect(find.text('Reunião de Pais'), findsOneWidget);
    expect(find.text('19:00, Auditório'), findsOneWidget);
    expect(find.text('20/11/2026'), findsOneWidget);

    await tester.tap(find.text('21'));
    await tester.pumpAndSettle();
    expect(find.text('Reunião de Pais'), findsNothing);
    await tester.tap(find.text('21')); // toque de novo: volta para o mês todo
    await tester.pumpAndSettle();
    expect(find.text('Reunião de Pais'), findsOneWidget);

    await tester.tap(find.byTooltip('Remover evento'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remover'));
    await tester.pumpAndSettle();
    expect(fonte.eventos, isEmpty);
    expect(find.text('Reunião de Pais'), findsNothing);
  });

  testWidgets('sem permissão no banco a tela avisa e deixa tentar de novo', (
    tester,
  ) async {
    final fonte = _FonteSemPermissao();
    await _abrir(tester, fonte);
    expect(tester.takeException(), isNull);
    expect(find.text('Novembro 2026'), findsOneWidget); // o calendário continua
    expect(find.textContaining('Não foi possível carregar'), findsOneWidget);

    fonte.negar = false;
    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nenhum evento'), findsOneWidget);
  });

  testWidgets('no celular nada estoura a largura da tela', (tester) async {
    final fonte = FonteEventosMemoria();
    fonte.eventos.add(
      EventoEscolar(
        id: 'e0',
        titulo: 'Conselho de Classe',
        data: DateTime(2026, 11, 26),
        detalhes: '14:00, Sala de Reuniões',
      ),
    );
    await _abrir(tester, fonte, tamanho: const Size(360, 740));
    expect(find.text('Conselho de Classe'), findsOneWidget);
    await tester.tap(find.text('Novo evento'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
