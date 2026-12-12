import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sistema_tcc_final/service/Model/professor/chamada.dart';
import 'package:sistema_tcc_final/service/Model/professor/professor.dart';
import 'package:sistema_tcc_final/service/texto.dart';
import 'package:sistema_tcc_final/telas/usuarioProfessor/acoes/professorServices.dart'
    show Presenca;
import 'package:sistema_tcc_final/telas/usuarioProfessor/historico_frequencia_view.dart';
import 'package:sistema_tcc_final/telas/usuarioProfessor/perfil_professor_view.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

const _desktop = Size(1280, 900);
const _celular = Size(390, 844);

Future<void> _mostrar(WidgetTester tester, Widget tela, Size tamanho) async {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: EstilosApp.temaDoApp(),
      home: Scaffold(body: tela),
    ),
  );
  await tester.pumpAndSettle();
}

// ---------------------------------------------------------------------------
// Meu perfil
// ---------------------------------------------------------------------------
class _AcoesPerfilFalsas implements AcoesPerfilProfessor {
  final List<String> salvos = [];
  final List<String> senhas = [];
  String senhaCorreta = 'antiga1';

  @override
  Future<void> salvarDados(
    String uid, {
    required String nome,
    required String telefone,
  }) async => salvos.add('$uid|$nome|$telefone');

  @override
  Future<void> trocarSenha({
    required String senhaAtual,
    required String novaSenha,
  }) async {
    if (senhaAtual != senhaCorreta) {
      throw FirebaseAuthException(code: 'invalid-credential');
    }
    senhas.add(novaSenha);
  }
}

Professor _professor() => Professor(
  idAuth: 'p1',
  nome: 'Maria Professora',
  email: 'maria@escola.test',
  matricula: 2026002,
  telefone: '(91) 3333-0000',
  turmas: ['3ª Série A', '3ª Série B'],
  disciplinas: ['Matemática'],
);

Finder _botao(String texto) => find.ancestor(
  of: find.text(texto),
  matching: find.byWidgetPredicate((w) => w is ElevatedButton),
);

bool _habilitado(WidgetTester tester, String texto) =>
    tester.widget<ElevatedButton>(_botao(texto)).onPressed != null;

Finder _campo(String rotulo) => find.widgetWithText(TextFormField, rotulo);

// ---------------------------------------------------------------------------
// Aulas registradas
// ---------------------------------------------------------------------------
class _FonteFalsa implements FonteHistoricoChamadas {
  _FonteFalsa(this.chamadas);

  final List<ChamadaRegistrada> chamadas;
  Object? erro;

  @override
  Future<List<ChamadaRegistrada>> listarChamadas({
    required String turma,
    required String disciplina,
  }) async {
    if (erro != null) throw erro!;
    return chamadas;
  }

  @override
  Future<Map<String, String>> nomesDosAlunos(
    Iterable<String> ids, {
    required String turma,
  }) async => {'a1': 'Ana Souza', 'a2': 'Bruno Lima'}; // a3 saiu da turma
}

List<ChamadaRegistrada> _tresAulas() => [
  ChamadaRegistrada(
    data: DateTime(2026, 10, 15), // quinta
    presencas: {
      'a1': Presenca.presente,
      'a2': Presenca.falta,
      'a3': Presenca.justificada,
    },
  ),
  ChamadaRegistrada(
    data: DateTime(2026, 10, 14),
    presencas: {'a1': Presenca.presente, 'a2': Presenca.falta},
  ),
  ChamadaRegistrada(
    data: DateTime(2026, 10, 13),
    presencas: {'a1': Presenca.presente, 'a2': Presenca.presente},
  ),
];

void main() {
  group('Meu perfil', () {
    for (final (nome, tamanho) in [
      ('desktop', _desktop),
      ('celular', _celular),
    ]) {
      testWidgets('mostra os dados e cabe na tela no $nome', (tester) async {
        await _mostrar(
          tester,
          PerfilProfessorView(
            professor: _professor(),
            acoes: _AcoesPerfilFalsas(),
          ),
          tamanho,
        );
        expect(find.text('maria@escola.test'), findsOneWidget);
        expect(find.text('3ª Série A, 3ª Série B'), findsOneWidget);
        expect(find.text('Matemática'), findsOneWidget);
        expect(_habilitado(tester, 'Salvar dados'), isFalse); // nada mudou
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('salva nome e telefone formatado', (tester) async {
      final acoes = _AcoesPerfilFalsas();
      await _mostrar(
        tester,
        PerfilProfessorView(professor: _professor(), acoes: acoes),
        _desktop,
      );

      await tester.enterText(_campo('Telefone (opcional)'), '9199');
      await tester.pump();
      await tester.tap(_botao('Salvar dados'));
      await tester.pumpAndSettle();
      expect(find.textContaining('10 ou 11 dígitos'), findsOneWidget);
      expect(acoes.salvos, isEmpty);

      await tester.enterText(_campo('Nome completo'), '  Maria  da   Silva ');
      await tester.enterText(_campo('Telefone (opcional)'), '91999990000');
      await tester.pump();
      await tester.tap(_botao('Salvar dados'));
      await tester.pumpAndSettle();
      expect(acoes.salvos, ['p1|Maria da Silva|(91) 99999-0000']);
      expect(find.text('Dados atualizados.'), findsOneWidget);
    });

    testWidgets('troca a senha só com a senha atual certa', (tester) async {
      final acoes = _AcoesPerfilFalsas();
      await _mostrar(
        tester,
        PerfilProfessorView(professor: _professor(), acoes: acoes),
        _desktop,
      );
      await tester.ensureVisible(_botao('Trocar senha'));

      // Validações do formulário
      await tester.tap(_botao('Trocar senha'));
      await tester.pumpAndSettle();
      expect(find.text('Digite a senha atual'), findsOneWidget);
      expect(find.text('Use ao menos 6 caracteres'), findsOneWidget);

      await tester.enterText(_campo('Senha atual'), 'errada');
      await tester.enterText(_campo('Nova senha'), 'nova123');
      await tester.enterText(_campo('Confirme a nova senha'), 'nova124');
      await tester.tap(_botao('Trocar senha'));
      await tester.pumpAndSettle();
      expect(find.text('As senhas não são iguais'), findsOneWidget);

      await tester.enterText(_campo('Confirme a nova senha'), 'nova123');
      await tester.tap(_botao('Trocar senha'));
      await tester.pumpAndSettle();
      expect(find.text('A senha atual está incorreta.'), findsOneWidget);
      expect(acoes.senhas, isEmpty);

      await tester.enterText(_campo('Senha atual'), 'antiga1');
      await tester.tap(_botao('Trocar senha'));
      await tester.pumpAndSettle();
      expect(acoes.senhas, ['nova123']);
      expect(find.textContaining('Senha alterada'), findsOneWidget);
      // Os campos são limpos depois da troca
      expect(
        tester.widget<TextFormField>(_campo('Nova senha')).controller!.text,
        isEmpty,
      );
    });
  });

  group('Aulas registradas', () {
    for (final (nome, tamanho) in [
      ('desktop', _desktop),
      ('celular', _celular),
    ]) {
      testWidgets('lista as aulas e o resumo por aluno no $nome', (
        tester,
      ) async {
        await _mostrar(
          tester,
          SingleChildScrollView(
            child: HistoricoFrequencia(
              fonte: _FonteFalsa(_tresAulas()),
              turma: '3ª Série A',
              disciplina: 'Matemática',
              aoCorrigir: (_) {},
            ),
          ),
          tamanho,
        );
        expect(find.text('3 aulas registradas'), findsOneWidget);
        // 4 presenças em 7 registros
        expect(find.textContaining('57%'), findsOneWidget);
        expect(find.text('qui., 15/10/2026'), findsOneWidget);
        expect(
          find.text('1 presente · 1 falta · 1 justificada'),
          findsOneWidget,
        );
        expect(find.text('2 presentes · 0 faltas'), findsOneWidget);

        await tester.tap(find.text('Por aluno'));
        await tester.pumpAndSettle();
        expect(find.text('Ana Souza'), findsOneWidget);
        expect(find.text('100%'), findsOneWidget); // Ana: 3 de 3
        expect(find.text('33%'), findsOneWidget); // Bruno: 1 de 3
        expect(find.text('Aluno não encontrado'), findsOneWidget); // a3
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('por aluno: clicar no título ordena pela frequência', (
      tester,
    ) async {
      await _mostrar(
        tester,
        SingleChildScrollView(
          child: HistoricoFrequencia(
            fonte: _FonteFalsa(_tresAulas()),
            turma: '3ª Série A',
            disciplina: 'Matemática',
            aoCorrigir: (_) {},
          ),
        ),
        _desktop,
      );
      await tester.tap(find.text('Por aluno'));
      await tester.pumpAndSettle();
      double y(String nome) => tester.getTopLeft(find.text(nome)).dy;

      // Começa pelo nome
      expect(y('Ana Souza'), lessThan(y('Bruno Lima')));

      await tester.tap(find.text('FREQUÊNCIA'));
      await tester.pumpAndSettle();
      // Menor frequência primeiro: quem precisa de atenção aparece em cima
      expect(y('Aluno não encontrado'), lessThan(y('Bruno Lima'))); // 0%
      expect(y('Bruno Lima'), lessThan(y('Ana Souza'))); // 33% < 100%

      await tester.tap(find.text('FREQUÊNCIA'));
      await tester.pumpAndSettle();
      expect(y('Ana Souza'), lessThan(y('Bruno Lima')));
    });

    testWidgets('abre a aula e leva para corrigir aquele dia', (tester) async {
      DateTime? corrigir;
      await _mostrar(
        tester,
        SingleChildScrollView(
          child: HistoricoFrequencia(
            fonte: _FonteFalsa(_tresAulas()),
            turma: '3ª Série A',
            disciplina: 'Matemática',
            aoCorrigir: (dia) => corrigir = dia,
          ),
        ),
        _desktop,
      );
      await tester.tap(find.text('qua., 14/10/2026'));
      await tester.pumpAndSettle();
      expect(find.text('Bruno Lima'), findsOneWidget);
      expect(find.text('Falta'), findsOneWidget);
      expect(find.text('Presente'), findsOneWidget);

      await tester.tap(find.text('Corrigir esta chamada'));
      expect(corrigir, DateTime(2026, 10, 14));
    });

    testWidgets('sem aulas e com erro', (tester) async {
      final fonte = _FonteFalsa([]);
      await _mostrar(
        tester,
        SingleChildScrollView(
          child: HistoricoFrequencia(
            fonte: fonte,
            turma: '3ª Série A',
            disciplina: 'Matemática',
            aoCorrigir: (_) {},
          ),
        ),
        _desktop,
      );
      expect(find.textContaining('Nenhuma aula registrada'), findsOneWidget);

      fonte.erro = Exception('sem conexão');
      await tester.tap(find.byTooltip('Atualizar'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Não foi possível carregar'), findsOneWidget);

      fonte.erro = null;
      await tester.tap(find.text('Tentar de novo'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Nenhuma aula registrada'), findsOneWidget);
    });

    test('lê a chamada gravada e soma a frequência por aluno', () {
      final chamada = ChamadaRegistrada.fromMap({
        'data': Timestamp.fromDate(DateTime(2026, 10, 13)),
        'presencas': {'a1': 'presente', 'a2': 'justificada', 'a3': 'xyz'},
      });
      expect(chamada.data, DateTime(2026, 10, 13));
      expect(chamada.presencas.keys, ['a1', 'a2']); // situação desconhecida sai

      final linhas = {
        for (final l in frequenciaPorAluno(_tresAulas())) l.alunoId: l,
      };
      expect(linhas['a2']!.aulas, 3);
      expect(linhas['a2']!.faltas, 2);
      expect(linhas['a2']!.percentual, closeTo(33.3, 0.1));
      expect(linhas['a3']!.justificadas, 1);
      expect(linhas['a3']!.faltas, 0); // a justificada fica na própria coluna
      expect(linhas['a3']!.percentual, 0); // mas é ausência na frequência
    });

    test('formatação de data com o dia da semana e de telefone', () {
      expect(formatarDataComDia(DateTime(2026, 12, 6)), 'dom., 06/12/2026');
      expect(formatarTelefone('91 99999 0000'), '(91) 99999-0000');
      expect(formatarTelefone('9133330000'), '(91) 3333-0000');
      expect(formatarTelefone(''), '');
      expect(formatarTelefone('123'), isNull);
    });
  });
}
