import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sistema_tcc_final/service/Model/aluno/aluno.dart';
import 'package:sistema_tcc_final/service/consultas_alunos.dart';
import 'package:sistema_tcc_final/service/escola.dart';

import 'painel_risco_test.dart';

const _celular = Size(390, 844);
const _desktop = Size(1440, 900);

FonteMemoria _fonteComUmAluno() {
  final fonte = FonteMemoria([
    Aluno(
      idAuth: 'a1',
      matricula: 2026001,
      nomeCompleto: 'Ana Souza',
      email: '',
      turma: '3ª Série A',
      frequencia: 45,
      notaMediaGeral: 3,
      riscoEvasao: 1,
      classificacaoRisco: 'Alto',
      fatoresRisco: ['Frequência de 45%, abaixo do mínimo legal de 75%.'],
      perfilRisco: 'Frequência entre 40% e 50%: perfil aprendido.',
    ),
  ]);
  fonte.privados['a1'] = const DadosPrivados(
    cpf: '000.000.000-00',
    dataNascimento: '01/01/2012',
    nomeResponsavel: 'Rui Souza',
    telefoneResponsavel: '(91) 99999-0000',
    faixaRenda: 'baixa',
  );
  fonte.historicos['a1'] = [
    RegistroHistorico(
      de: 'Médio',
      para: 'Alto',
      em: DateTime(2026, 10, 20, 9, 30),
      frequencia: 45,
      notaMedia: 3,
      versaoModelo: 'v1',
    ),
  ];
  fonte.ocorrencias['a1'] = [
    RegistroOcorrencia(
      tipo: 'Atraso',
      descricao: 'Chegou depois da segunda aula.',
      data: DateTime(2026, 10, 15),
    ),
  ];
  return fonte;
}

Future<void> _abrirFicha(WidgetTester tester, FonteMemoria fonte) async {
  await tester.tap(find.text('Ana Souza'));
  await tester.pumpAndSettle();
}

Future<void> _aba(WidgetTester tester, String nome) async {
  // No celular a barra de abas rola: a aba pode estar fora da tela
  await tester.ensureVisible(find.widgetWithText(Tab, nome));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(Tab, nome));
  await tester.pumpAndSettle();
}

void main() {
  for (final (nome, tamanho) in [
    ('desktop', _desktop),
    ('celular', _celular),
  ]) {
    testWidgets('todas as abas abrem sem estourar a tela no $nome', (
      tester,
    ) async {
      final fonte = _fonteComUmAluno();
      await abrirPainel(tester, fonte, tamanho: tamanho);
      await _abrirFicha(tester, fonte);

      // Risco: a renda vem da subcoleção privada, não do documento do aluno
      expect(find.textContaining('Até 2 salários mínimos'), findsOneWidget);
      expect(find.textContaining('abaixo do mínimo legal'), findsOneWidget);

      await _aba(tester, 'Intervenções');
      expect(find.text('Registrar intervenção'), findsOneWidget);
      expect(find.textContaining('Nenhuma intervenção'), findsOneWidget);

      await _aba(tester, 'Histórico');
      expect(find.text('Médio → Alto'), findsOneWidget);
      expect(find.text('20/10/2026 09:30'), findsOneWidget);

      await _aba(tester, 'Ocorrências');
      expect(find.text('Atraso'), findsOneWidget);
      expect(find.text('Chegou depois da segunda aula.'), findsOneWidget);

      await _aba(tester, 'Disciplinas');
      expect(find.text('Salvar disciplinas'), findsOneWidget);
      expect(
        find.byType(CheckboxListTile),
        findsNWidgets(disciplinasDaEscola.length),
      );

      await _aba(tester, 'Dados');
      expect(find.text('Rui Souza'), findsOneWidget);
      expect(find.text('(91) 99999-0000'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'registra a intervenção e o resultado; a lista mostra a contagem',
    (tester) async {
      final fonte = _fonteComUmAluno();
      await abrirPainel(tester, fonte);
      final paginas = fonte.paginasPedidas.length;
      await _abrirFicha(tester, fonte);
      await _aba(tester, 'Intervenções');

      await tester.tap(find.text('Registrar intervenção'));
      await tester.pumpAndSettle();
      // Sem descrição não grava
      await tester.tap(find.text('Registrar'));
      await tester.pumpAndSettle();
      expect(find.text('Descreva em poucas palavras'), findsOneWidget);
      expect(fonte.intervencoes['a1'], isNull);

      await tester.enterText(
        find.byType(TextFormField),
        'Ligação para o responsável',
      );
      await tester.tap(find.text('Registrar'));
      await tester.pumpAndSettle();

      final registrada = fonte.intervencoes['a1']!.single;
      expect(registrada.tipo, tiposDeIntervencao.first);
      expect(registrada.riscoNaEpoca, 'Alto');
      expect(find.text('Ligação para o responsável'), findsOneWidget);
      expect(find.text(Intervencao.emAndamento), findsOneWidget);

      await tester.tap(find.text('Registrar resultado'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Família compareceu');
      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(fonte.intervencoes['a1']!.single.aberta, isFalse);
      expect(find.textContaining('Família compareceu'), findsOneWidget);
      expect(find.text('Registrar resultado'), findsNothing);

      await tester.tap(find.byTooltip('Fechar'));
      await tester.pumpAndSettle();
      expect(find.textContaining('1 intervenção'), findsOneWidget);
      expect(fonte.paginasPedidas.length, paginas); // atualizou só esse aluno
    },
  );

  group('aba Disciplinas', () {
    Finder caixa(String disciplina) =>
        find.widgetWithText(CheckboxListTile, disciplina);
    bool marcada(WidgetTester tester, String disciplina) =>
        tester.widget<CheckboxListTile>(caixa(disciplina)).value == true;
    // ElevatedButton.icon cria uma subclasse: procurar pelo tipo exato não acha
    Finder salvar() => find.ancestor(
      of: find.text('Salvar disciplinas'),
      matching: find.byWidgetPredicate((w) => w is ElevatedButton),
    );
    bool habilitado(WidgetTester tester) =>
        tester.widget<ElevatedButton>(salvar()).onPressed != null;
    // A lista das 12 disciplinas rola; o botão de salvar fica no rodapé fixo
    Future<void> tocar(WidgetTester tester, String disciplina) async {
      await tester.ensureVisible(caixa(disciplina));
      await tester.pumpAndSettle();
      await tester.tap(caixa(disciplina));
      await tester.pumpAndSettle();
    }

    testWidgets('troca a disciplina; as notas da que sai ficam no boletim', (
      tester,
    ) async {
      final fonte = _fonteComUmAluno();
      fonte.comNota['a1'] = {'Geografia'};
      await abrirPainel(tester, fonte);
      await _abrirFicha(tester, fonte);
      await _aba(tester, 'Disciplinas');

      // Cadastro sem o campo: o aluno cursa todas as disciplinas da escola
      expect(marcada(tester, 'Geografia'), isTrue);
      expect(habilitado(tester), isFalse); // nada mudou ainda

      await tocar(tester, 'Geografia');
      expect(
        find.text('Sai ao salvar; as notas ficam no boletim'),
        findsOneWidget,
      );
      expect(
        find.textContaining('já lançadas em Geografia continuam'),
        findsOneWidget,
      );
      expect(habilitado(tester), isTrue);

      await tester.tap(salvar());
      await tester.pumpAndSettle();
      expect(fonte.disciplinasSalvas['a1'], [
        for (final d in disciplinasDaEscola)
          if (d != 'Geografia') d,
      ]);
      expect(find.text('Disciplinas atualizadas.'), findsOneWidget);
      // Depois de salvar, a disciplina aparece como encerrada e dá para voltar
      expect(marcada(tester, 'Geografia'), isFalse);
      expect(find.text('Encerrada: as notas ficam no boletim'), findsOneWidget);
      expect(habilitado(tester), isFalse);

      await tocar(tester, 'Geografia');
      expect(find.text('Entra ao salvar'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('não deixa o aluno sem nenhuma disciplina', (tester) async {
      final fonte = _fonteComUmAluno();
      fonte.alunos.single.disciplinas = ['Matemática'];
      await abrirPainel(tester, fonte);
      await _abrirFicha(tester, fonte);
      await _aba(tester, 'Disciplinas');

      await tocar(tester, 'Matemática');
      expect(find.text('Marque pelo menos uma disciplina.'), findsOneWidget);
      expect(habilitado(tester), isFalse);
      expect(fonte.disciplinasSalvas, isEmpty);
    });

    testWidgets('erro ao salvar avisa e mantém a escolha', (tester) async {
      final fonte = _fonteComUmAluno();
      fonte.erroAoSalvarDisciplinas = Exception('sem permissão');
      await abrirPainel(tester, fonte);
      await _abrirFicha(tester, fonte);
      await _aba(tester, 'Disciplinas');

      await tocar(tester, 'História');
      await tester.tap(salvar());
      await tester.pumpAndSettle();
      expect(find.textContaining('Não foi possível salvar'), findsOneWidget);
      expect(marcada(tester, 'História'), isFalse);
      expect(habilitado(tester), isTrue);
      expect(fonte.alunos.single.disciplinas, contains('História'));
    });

    testWidgets('no celular a aba cabe na tela', (tester) async {
      final fonte = _fonteComUmAluno();
      // Disciplina antiga (do fundamental), fora da lista da escola
      fonte.comNota['a1'] = {'Ciências'};
      fonte.alunos.single.disciplinas = ['Matemática', 'Ciências'];
      await abrirPainel(tester, fonte, tamanho: _celular);
      await _abrirFicha(tester, fonte);
      await _aba(tester, 'Disciplinas');
      expect(
        find.byType(CheckboxListTile),
        findsNWidgets(disciplinasDaEscola.length + 1),
      );
      expect(marcada(tester, 'Ciências'), isTrue);
      expect(find.text('Salvar disciplinas').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('falha ao carregar uma aba permite tentar de novo', (
    tester,
  ) async {
    final fonte = _FonteComFalha(_fonteComUmAluno().alunos);
    await abrirPainel(tester, fonte);
    await _abrirFicha(tester, fonte);
    await _aba(tester, 'Histórico');
    expect(find.textContaining('criando o índice'), findsOneWidget);

    fonte.falhar = false;
    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();
    expect(find.textContaining('ainda não mudou'), findsOneWidget);
  });
}

class _FonteComFalha extends FonteMemoria {
  _FonteComFalha(super.alunos);

  bool falhar = true;

  @override
  Future<List<RegistroHistorico>> listarHistoricoRisco(String id) async {
    if (falhar) throw Exception('[cloud_firestore/failed-precondition]');
    return super.listarHistoricoRisco(id);
  }
}
