import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sistema_tcc_final/service/Model/aluno/aluno.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';
import 'package:sistema_tcc_final/telas/usuarioAluno/tela_aluno.dart';
import 'package:sistema_tcc_final/telas/usuarioProfessor/acoes/professorServices.dart'
    show Presenca;
import 'package:sistema_tcc_final/telas/usuarioProfessor/listas_celular.dart';
import 'package:sistema_tcc_final/widgets/area_segura.dart';
import 'package:sistema_tcc_final/widgets/tabela.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

/// Celular com barra de status (48 px) e barra de navegação (24 px).
void _celular(
  WidgetTester tester, {
  Size tamanho = const Size(390, 844),
  double letra = 1.0,
  bool comBarras = false,
}) {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1.0;
  if (comBarras) {
    tester.view.padding = const FakeViewPadding(top: 48, bottom: 24);
  }
  tester.platformDispatcher.textScaleFactorTestValue = letra;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

Future<void> _mostrar(WidgetTester tester, Widget corpo) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: EstilosApp.temaDoApp(),
      home: Scaffold(body: SingleChildScrollView(child: corpo)),
    ),
  );
  await tester.pumpAndSettle();
}

SubjectGrade _disciplina(String nome, List<double> notas) => SubjectGrade(
  nome,
  notas,
  mediaDasNotasLancadas(notas),
  SituacaoDisciplina.de(notas),
);

Aluno _aluno(String id, String nome) => Aluno(
  idAuth: id,
  matricula: 2026001,
  nomeCompleto: nome,
  email: '',
  turma: '3ª Série A',
  frequencia: 88,
  aulasRegistradas: 25,
);

const _tamanhos = [
  ('360×640, letra 1,3', Size(360, 640), 1.3),
  ('390×844, letra 1,0', Size(390, 844), 1.0),
];

void main() {
  group('área segura', () {
    testWidgets('o topo das telas fica abaixo do relógio e da câmera', (
      tester,
    ) async {
      _celular(tester, comBarras: true);
      final chave = GlobalKey<ScaffoldState>();
      await tester.pumpWidget(
        MaterialApp(
          theme: EstilosApp.temaDoApp(),
          builder: (context, tela) => AreaSeguraDoApp(child: tela!),
          home: Scaffold(
            key: chave,
            drawer: const Drawer(
              child: Column(
                children: [Text('Logo do menu'), Spacer(), Text('Sair')],
              ),
            ),
            body: const Column(
              children: [Text('Barra da tela'), Spacer(), Text('Rodapé')],
            ),
          ),
        ),
      );
      expect(tester.getTopLeft(find.text('Barra da tela')).dy, 48);
      expect(tester.getBottomLeft(find.text('Rodapé')).dy, 844 - 24);

      chave.currentState!.openDrawer();
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Logo do menu')).dy, 48);
      expect(tester.getBottomLeft(find.text('Sair')).dy, 844 - 24);
    });

    testWidgets('ícones da barra de status escuros, para serem legíveis', (
      tester,
    ) async {
      await tester.pumpWidget(const AreaSeguraDoApp(child: SizedBox.expand()));
      final regiao = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
        find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
      );
      expect(regiao.value.statusBarIconBrightness, Brightness.dark);
      expect(regiao.value.systemNavigationBarIconBrightness, Brightness.dark);
    });
  });

  group('boletim', () {
    final disciplinas = [
      _disciplina('Biologia', [7.0, 8.0, 0, 0]),
      _disciplina('Matemática', [4.0, 5.0, 0, 0]),
    ];

    for (final (nome, tamanho, letra) in _tamanhos) {
      testWidgets('no celular ($nome) a média e a situação ficam à vista', (
        tester,
      ) async {
        _celular(tester, tamanho: tamanho, letra: letra);
        await _mostrar(
          tester,
          Padding(
            padding: const EdgeInsets.all(16),
            child: GradeTableWidget(subjects: disciplinas),
          ),
        );
        expect(
          find.byType(TabelaDoSistema),
          findsNothing,
        ); // cartões, não tabela
        expect(find.text('7,5'), findsOneWidget);
        expect(find.text('4,5'), findsOneWidget);
        expect(find.text('Cursando'), findsNWidgets(2));
        expect(find.text('4º bim.'), findsNWidgets(2));
        expect(find.byType(Checkbox), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('no computador continua a tabela, sem caixas de seleção', (
      tester,
    ) async {
      _celular(tester, tamanho: const Size(1280, 800));
      await _mostrar(tester, GradeTableWidget(subjects: disciplinas));
      expect(find.byType(TabelaDoSistema), findsOneWidget);
      expect(find.byType(Checkbox), findsNothing);
      expect(find.text('7,5'), findsOneWidget);
    });
  });

  group('lançar notas no celular', () {
    for (final (nome, tamanho, letra) in _tamanhos) {
      testWidgets('o campo da nota fica ao lado do nome ($nome)', (
        tester,
      ) async {
        _celular(tester, tamanho: tamanho, letra: letra);
        final controladores = {
          'a1': TextEditingController(),
          'a2': TextEditingController(text: '8.5'),
        };
        addTearDown(() {
          for (final c in controladores.values) {
            c.dispose();
          }
        });
        await _mostrar(
          tester,
          ListaNotasCelular(
            alunos: const [
              {
                'uid': 'a1',
                'nome': 'Maria Eduarda dos Santos Oliveira',
                'matricula': 2026001,
              },
              {'uid': 'a2', 'nome': 'Bruno Lima', 'matricula': 2026002},
            ],
            controladores: controladores,
          ),
        );
        expect(tester.takeException(), isNull);
        // O campo está dentro da tela, à direita do nome
        final campo = find.byKey(const ValueKey('nota-a1'));
        expect(tester.getTopRight(campo).dx, lessThanOrEqualTo(tamanho.width));
        await tester.enterText(campo, '7,5');
        expect(controladores['a1']!.text, '7,5');
        expect(find.text('8.5'), findsOneWidget);
      });
    }
  });

  testWidgets('lançar notas no celular: cada aluno mostra o estado da nota', (
    tester,
  ) async {
    _celular(tester);
    final controladores = {
      'a1': TextEditingController(),
      'a2': TextEditingController(text: '8.5'),
    };
    addTearDown(() {
      for (final c in controladores.values) {
        c.dispose();
      }
    });
    await _mostrar(
      tester,
      ListaNotasCelular(
        bimestre: 1,
        alunos: const [
          {
            'uid': 'a1',
            'nome': 'Ana Souza',
            'matricula': 2026001,
            'notas': [7.0, 0.0, 0.0, 0.0],
          },
          {
            'uid': 'a2',
            'nome': 'Bruno Lima',
            'matricula': 2026002,
            'notas': [6.0, 8.5, 0.0, 0.0],
          },
        ],
        controladores: controladores,
      ),
    );
    expect(find.text('Matrícula 2026001 · sem nota'), findsOneWidget);
    expect(find.text('Matrícula 2026002 · salva'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('nota-a1')), '12');
    await tester.pump();
    expect(find.text('Nota inválida: use de 0 a 10'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('nota-a2')), '9');
    await tester.pump();
    expect(find.text('Alterada, não salva'), findsOneWidget);
  });

  group('chamada no celular', () {
    for (final (nome, tamanho, letra) in _tamanhos) {
      testWidgets('os botões de presença cabem na tela ($nome)', (
        tester,
      ) async {
        _celular(tester, tamanho: tamanho, letra: letra);
        final marcados = <String>[];
        final presencas = {'a1': Presenca.presente, 'a2': Presenca.presente};
        await _mostrar(
          tester,
          ListaChamadaCelular(
            alunos: [
              _aluno('a1', 'Maria Eduarda dos Santos Oliveira'),
              _aluno('a2', 'Bruno Lima'),
            ],
            presencas: presencas,
            aoMarcar: (id, p) => marcados.add('$id:${p.name}'),
          ),
        );
        expect(tester.takeException(), isNull);
        final botoes = find.byKey(const ValueKey('presenca-a2'));
        expect(tester.getTopRight(botoes).dx, lessThanOrEqualTo(tamanho.width));
        expect(find.textContaining('88%'), findsNWidgets(2));

        await tester.tap(
          find.descendant(of: botoes, matching: find.text('Falta')),
        );
        await tester.pumpAndSettle();
        expect(marcados, ['a2:falta']);
      });
    }
  });
}
