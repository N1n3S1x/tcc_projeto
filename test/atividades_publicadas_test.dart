import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sistema_tcc_final/service/Model/aluno/aluno.dart';
import 'package:sistema_tcc_final/service/Model/professor/atividade.dart';
import 'package:sistema_tcc_final/telas/usuarioProfessor/atividades_publicadas_view.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

class AcoesFalsas implements AcoesAtividades {
  AcoesFalsas({this.alunos = const [], this.entregas = const []});

  final List<Aluno> alunos;
  List<EntregaAtividade> entregas;
  final List<String> feitas = [];
  final List<String?> disciplinasPedidas = [];
  Object? erro;
  final _fluxo = StreamController<List<EntregaAtividade>>.broadcast();

  void _registrar(String acao) {
    if (erro != null) throw erro!;
    feitas.add(acao);
  }

  @override
  Future<void> editarAtividade(
    String id, {
    required String titulo,
    required String descricao,
  }) async => _registrar('editar:$id:$titulo:$descricao');

  @override
  Future<void> alterarPrazo(String id, DateTime inicio, DateTime fim) async =>
      _registrar(
        'prazo:$id:${inicio.day}/${inicio.month}-${fim.day}/${fim.month}',
      );

  @override
  Future<void> definirAberta(String id, bool aberta) async =>
      _registrar('aberta:$id:$aberta');

  @override
  Future<List<Aluno>> buscarAlunosAtivosDaTurma(
    String turma, {
    String? disciplina,
  }) async {
    if (erro != null) throw erro!;
    disciplinasPedidas.add(disciplina);
    return alunos
        .where((a) => disciplina == null || a.cursa(disciplina))
        .toList();
  }

  @override
  Stream<List<EntregaAtividade>> observarEntregas(String atividadeId) async* {
    yield entregas;
    yield* _fluxo.stream;
  }

  @override
  Future<void> marcarEntrega(
    String atividadeId, {
    required String alunoUid,
    required String alunoNome,
    required bool entregue,
  }) async {
    _registrar('entrega:$atividadeId:$alunoUid:$entregue');
    entregas = entregue
        ? [
            ...entregas,
            EntregaAtividade(alunoUid: alunoUid, alunoNome: alunoNome),
          ]
        : entregas.where((e) => e.alunoUid != alunoUid).toList();
    _fluxo.add(entregas);
  }
}

AtividadePublicada _atividade(
  String titulo, {
  String turma = '3ª Série A',
  String disciplina = 'Matemática',
  DateTime? inicio,
  DateTime? fim,
  DateTime? criadoEm,
}) => AtividadePublicada(
  id: titulo,
  titulo: titulo,
  descricao: 'Descrição de $titulo',
  turma: turma,
  disciplina: disciplina,
  dataInicio: inicio ?? DateTime(2026, 11, 10),
  dataFim: fim ?? DateTime(2026, 11, 20),
  criadoEm: criadoEm ?? DateTime(2026, 11, 9),
);

final _lista = [
  _atividade('Equações', criadoEm: DateTime(2026, 11, 1)),
  _atividade(
    'Frações',
    turma: '3ª Série B',
    inicio: DateTime(2026, 12, 1),
    fim: DateTime(2026, 12, 5),
    criadoEm: DateTime(2026, 11, 3),
  ),
  _atividade(
    'Redação',
    disciplina: 'Língua Portuguesa',
    inicio: DateTime(2026, 10, 1),
    fim: DateTime(2026, 10, 5),
    criadoEm: DateTime(2026, 11, 2),
  ),
];

Future<void> _abrir(
  WidgetTester tester, {
  Stream<List<AtividadePublicada>>? atividades,
  List<String> turmas = const ['3ª Série A', '3ª Série B'],
  List<String> disciplinas = const ['Matemática', 'Língua Portuguesa'],
  DateTimeRange? periodo,
  Size tamanho = const Size(1440, 900),
  bool assentar = true,
  AcoesAtividades? acoes,
  DateTimeRange? prazo,
}) async {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: EstilosApp.temaDoApp(),
      home: Scaffold(
        // Mesma situação da tela do professor: margem de 32 dentro de uma rolagem
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: AtividadesPublicadasView(
            atividades: atividades ?? Stream.value(_lista),
            turmas: turmas,
            disciplinas: disciplinas,
            escolherPeriodo: (_, _) async => periodo,
            escolherPrazo: (_, _) async => prazo,
            acoes: acoes ?? AcoesFalsas(),
            hoje: () => DateTime(2026, 11, 15),
          ),
        ),
      ),
    ),
  );
  // Carregando, a animação nunca termina: um quadro só já basta
  assentar ? await tester.pumpAndSettle() : await tester.pump();
}

Aluno _aluno(String id, String nome) => Aluno(
  idAuth: id,
  matricula: 1,
  nomeCompleto: nome,
  email: '',
  turma: '3ª Série A',
);

Finder _filtroDe(String rotulo) => find.ancestor(
  of: find.text(rotulo),
  matching: find.byType(DropdownButtonFormField<String?>),
);

Future<void> _escolher(WidgetTester tester, String rotulo, String opcao) async {
  await tester.tap(_filtroDe(rotulo));
  await tester.pumpAndSettle();
  await tester.tap(find.text(opcao).last);
  await tester.pumpAndSettle();
}

void main() {
  group('leitura do documento', () {
    test('converte o que o app grava', () {
      final a = AtividadePublicada.fromMap({
        'titulo': 'Equações',
        'descricao': 'Lista 1',
        'turma': '3ª Série A',
        'disciplina': 'Matemática',
        'dataInicio': Timestamp.fromDate(DateTime(2026, 11, 10)),
        'dataFim': Timestamp.fromDate(DateTime(2026, 11, 20)),
        'criadoEm': Timestamp.fromDate(DateTime(2026, 11, 9, 8)),
      }, 'x');
      expect(a.id, 'x');
      expect(a.periodo, '10/11/2026 até 20/11/2026');
      expect(a.criadoEm, DateTime(2026, 11, 9, 8));
    });

    test('publicação ainda sem confirmação do servidor não quebra', () {
      final a = AtividadePublicada.fromMap({'titulo': 'Nova'}, 'x');
      expect(a.criadoEm, isNull);
      expect(a.periodo, '— até —');
    });
  });

  group('situação da atividade', () {
    final hoje = DateTime(2026, 11, 15);

    test('status gravado vira aberta ou fechada', () {
      expect(
        AtividadePublicada.fromMap({'status': 'Ativa'}, 'x').fechada,
        isFalse,
      );
      expect(AtividadePublicada.fromMap({}, 'x').fechada, isFalse);
      expect(
        AtividadePublicada.fromMap({'status': 'Encerrada'}, 'x').fechada,
        isTrue,
      );
    });

    test('o último dia do prazo ainda conta como aberta', () {
      expect(
        _atividade('a', fim: DateTime(2026, 11, 15)).situacao(hoje),
        SituacaoAtividade.aberta,
      );
      expect(
        _atividade('a', fim: DateTime(2026, 11, 14)).situacao(hoje),
        SituacaoAtividade.prazoEncerrado,
      );
    });

    test('fechar vale mais que o prazo', () {
      const fechada = AtividadePublicada(
        id: 'x',
        titulo: 'x',
        descricao: '',
        turma: '',
        disciplina: '',
        status: AtividadePublicada.statusFechada,
      );
      expect(fechada.situacao(hoje), SituacaoAtividade.fechada);
    });
  });

  group('filtro', () {
    final ativ = _atividade('A'); // disponível de 10 a 20/11

    bool noPeriodo(DateTime i, DateTime f) =>
        FiltroAtividades(inicio: i, fim: f).aceita(ativ);

    test('período: vale qualquer dia em comum', () {
      expect(noPeriodo(DateTime(2026, 11, 1), DateTime(2026, 11, 30)), isTrue);
      expect(noPeriodo(DateTime(2026, 11, 12), DateTime(2026, 11, 13)), isTrue);
      expect(noPeriodo(DateTime(2026, 11, 20), DateTime(2026, 11, 25)), isTrue);
      expect(noPeriodo(DateTime(2026, 11, 1), DateTime(2026, 11, 10)), isTrue);
    });

    test('período: sem dia em comum fica de fora', () {
      expect(noPeriodo(DateTime(2026, 11, 1), DateTime(2026, 11, 9)), isFalse);
      expect(
        noPeriodo(DateTime(2026, 11, 21), DateTime(2026, 11, 30)),
        isFalse,
      );
    });

    test('o horário não atrapalha a comparação por dia', () {
      final comHora = _atividade(
        'B',
        inicio: DateTime(2026, 11, 10, 23, 30),
        fim: DateTime(2026, 11, 20, 0, 0),
      );
      expect(
        FiltroAtividades(
          inicio: DateTime(2026, 11, 20, 12),
          fim: DateTime(2026, 11, 21),
        ).aceita(comHora),
        isTrue,
      );
    });

    test('turma, matéria e combinação', () {
      expect(const FiltroAtividades(turma: '3ª Série A').aceita(ativ), isTrue);
      expect(const FiltroAtividades(turma: '3ª Série B').aceita(ativ), isFalse);
      expect(
        const FiltroAtividades(disciplina: 'Língua Portuguesa').aceita(ativ),
        isFalse,
      );
      expect(
        const FiltroAtividades(
          turma: '3ª Série A',
          disciplina: 'Matemática',
        ).aceita(ativ),
        isTrue,
      );
      expect(const FiltroAtividades().ativo, isFalse);
      expect(const FiltroAtividades().aceita(ativ), isTrue);
    });

    test('atividade sem data sai quando há período escolhido', () {
      const semData = AtividadePublicada(
        id: 'x',
        titulo: 'x',
        descricao: '',
        turma: '',
        disciplina: '',
      );
      expect(const FiltroAtividades().aceita(semData), isTrue);
      expect(
        FiltroAtividades(
          inicio: DateTime(2026),
          fim: DateTime(2027),
        ).aceita(semData),
        isFalse,
      );
    });
  });

  group('lista', () {
    for (final (nome, tamanho) in [
      ('desktop', const Size(1440, 900)),
      ('celular', const Size(390, 844)),
    ]) {
      testWidgets('mostra e filtra sem estourar a tela no $nome', (
        tester,
      ) async {
        await _abrir(tester, tamanho: tamanho);
        expect(find.text('3 atividades'), findsOneWidget);
        expect(find.text('Equações'), findsOneWidget);
        await _escolher(tester, 'Todas as turmas', '3ª Série B');
        expect(find.text('Frações'), findsOneWidget);
        expect(find.text('Equações'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('publicadas por último aparecem primeiro', (tester) async {
      await _abrir(tester);
      final y = [
        'Frações',
        'Redação',
        'Equações',
      ].map((t) => tester.getTopLeft(find.text(t)).dy).toList();
      expect(y[0], lessThan(y[1]));
      expect(y[1], lessThan(y[2]));
    });

    testWidgets('filtra por matéria e limpa os filtros', (tester) async {
      await _abrir(tester);
      await _escolher(tester, 'Todas as matérias', 'Língua Portuguesa');
      expect(find.text('1 atividade'), findsOneWidget);
      expect(find.text('Redação'), findsOneWidget);

      await tester.tap(find.text('Limpar filtros'));
      await tester.pumpAndSettle();
      expect(find.text('3 atividades'), findsOneWidget);
      expect(find.text('Limpar filtros'), findsNothing);
    });

    testWidgets('filtra por período e deixa limpar só o período', (
      tester,
    ) async {
      await _abrir(
        tester,
        periodo: DateTimeRange(
          start: DateTime(2026, 12, 1),
          end: DateTime(2026, 12, 31),
        ),
      );
      await tester.tap(find.text('Todas as datas'));
      await tester.pumpAndSettle();
      expect(find.text('01/12/2026 até 31/12/2026'), findsOneWidget);
      expect(find.text('Frações'), findsOneWidget);
      expect(find.text('Equações'), findsNothing);

      await tester.tap(find.byTooltip('Limpar período'));
      await tester.pumpAndSettle();
      expect(find.text('Todas as datas'), findsOneWidget);
      expect(find.text('3 atividades'), findsOneWidget);
    });

    testWidgets('cancelar a escolha de período não muda nada', (tester) async {
      await _abrir(tester);
      await tester.tap(find.text('Todas as datas'));
      await tester.pumpAndSettle();
      expect(find.text('Todas as datas'), findsOneWidget);
      expect(find.text('3 atividades'), findsOneWidget);
    });

    testWidgets('filtro de matéria só aparece com mais de uma', (tester) async {
      await _abrir(
        tester,
        atividades: Stream.value([_atividade('Equações')]),
        disciplinas: const ['Matemática'],
      );
      expect(find.text('Todas as matérias'), findsNothing);
      expect(find.text('Todas as turmas'), findsOneWidget);
    });

    testWidgets('matéria antiga já publicada também conta para o filtro', (
      tester,
    ) async {
      await _abrir(tester, disciplinas: const ['Matemática']);
      expect(find.text('Todas as matérias'), findsOneWidget);
    });

    testWidgets('não oferece os textos de lista vazia como filtro', (
      tester,
    ) async {
      await _abrir(
        tester,
        atividades: Stream.value(const []),
        turmas: const ['Nenhuma turma vinculada'],
        disciplinas: const ['Nenhuma disciplina vinculada'],
      );
      await tester.tap(_filtroDe('Todas as turmas'));
      await tester.pumpAndSettle();
      expect(find.text('Nenhuma turma vinculada'), findsNothing);
      expect(find.text('Todas as matérias'), findsNothing);
    });

    testWidgets('avisa quando não há nada e quando o filtro não acha', (
      tester,
    ) async {
      await _abrir(tester, atividades: Stream.value(const []));
      expect(find.textContaining('ainda não publicou'), findsOneWidget);

      await _abrir(
        tester,
        atividades: Stream.value([_atividade('Equações')]),
        turmas: const ['3ª Série A', '3ª Série B'],
      );
      await _escolher(tester, 'Todas as turmas', '3ª Série B');
      expect(
        find.textContaining('Nenhuma atividade encontrada'),
        findsOneWidget,
      );
    });

    testWidgets('atividade recém-publicada aparece sem recarregar', (
      tester,
    ) async {
      final fluxo = StreamController<List<AtividadePublicada>>();
      addTearDown(fluxo.close);
      await _abrir(tester, atividades: fluxo.stream, assentar: false);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      fluxo.add([_atividade('Equações')]);
      await tester.pumpAndSettle();
      expect(find.text('1 atividade'), findsOneWidget);

      // Ainda sem confirmação do servidor (criadoEm nulo): entra no topo
      fluxo.add([
        _atividade('Equações'),
        const AtividadePublicada(
          id: 'n',
          titulo: 'Nova',
          descricao: '',
          turma: '3ª Série A',
          disciplina: 'Matemática',
        ),
      ]);
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Nova')).dy,
        lessThan(tester.getTopLeft(find.text('Equações')).dy),
      );
    });

    testWidgets('erro ao carregar aparece na tela', (tester) async {
      await _abrir(tester, atividades: Stream.error('sem permissão'));
      expect(find.textContaining('Não foi possível carregar'), findsOneWidget);
      expect(find.textContaining('sem permissão'), findsOneWidget);
    });

    group('ações na atividade', () {
      final uma = [_atividade('Equações')];

      testWidgets('mostra a situação de cada atividade', (tester) async {
        await _abrir(
          tester,
          atividades: Stream.value([
            _atividade('Em dia'),
            _atividade('Vencida', fim: DateTime(2026, 11, 14)),
            _atividade('No último dia', fim: DateTime(2026, 11, 15)),
            const AtividadePublicada(
              id: 'f',
              titulo: 'Fechada à mão',
              descricao: '',
              turma: '3ª Série A',
              disciplina: 'Matemática',
              status: AtividadePublicada.statusFechada,
            ),
          ]),
        );
        expect(find.text('Aberta'), findsNWidgets(2));
        expect(find.text('Prazo encerrado'), findsOneWidget);
        expect(find.text('Fechada'), findsOneWidget);
        expect(find.text('Reabrir'), findsOneWidget);
        expect(find.text('Fechar'), findsNWidgets(3));
      });

      testWidgets('fecha e reabre', (tester) async {
        final acoes = AcoesFalsas();
        await _abrir(tester, atividades: Stream.value(uma), acoes: acoes);
        await tester.tap(find.text('Fechar'));
        await tester.pumpAndSettle();
        expect(acoes.feitas.single, 'aberta:Equações:false');
      });

      testWidgets('reabrir manda abrir', (tester) async {
        final acoes = AcoesFalsas();
        await _abrir(
          tester,
          acoes: acoes,
          atividades: Stream.value(const [
            AtividadePublicada(
              id: 'f',
              titulo: 'Fechada',
              descricao: '',
              turma: '',
              disciplina: '',
              status: AtividadePublicada.statusFechada,
            ),
          ]),
        );
        await tester.tap(find.text('Reabrir'));
        await tester.pumpAndSettle();
        expect(acoes.feitas.single, 'aberta:f:true');
      });

      testWidgets('muda o prazo', (tester) async {
        final acoes = AcoesFalsas();
        await _abrir(
          tester,
          atividades: Stream.value(uma),
          acoes: acoes,
          prazo: DateTimeRange(
            start: DateTime(2026, 11, 10),
            end: DateTime(2026, 11, 30),
          ),
        );
        await tester.tap(find.text('Mudar prazo'));
        await tester.pumpAndSettle();
        expect(acoes.feitas.single, 'prazo:Equações:10/11-30/11');
      });

      testWidgets('cancelar o prazo não grava nada', (tester) async {
        final acoes = AcoesFalsas();
        await _abrir(tester, atividades: Stream.value(uma), acoes: acoes);
        await tester.tap(find.text('Mudar prazo'));
        await tester.pumpAndSettle();
        expect(acoes.feitas, isEmpty);
      });

      testWidgets('edita título e descrição, com título obrigatório', (
        tester,
      ) async {
        final acoes = AcoesFalsas();
        await _abrir(tester, atividades: Stream.value(uma), acoes: acoes);
        await tester.tap(find.text('Editar'));
        await tester.pumpAndSettle();
        final campos = find.byType(TextFormField);
        expect(find.text('Equações'), findsWidgets); // já vem preenchido

        await tester.enterText(campos.at(0), '   ');
        await tester.tap(find.text('Salvar'));
        await tester.pumpAndSettle();
        expect(
          find.text('O título da atividade é obrigatório'),
          findsOneWidget,
        );
        expect(acoes.feitas, isEmpty);

        await tester.enterText(campos.at(0), ' Lista 2 ');
        await tester.enterText(campos.at(1), 'Nova descrição');
        await tester.tap(find.text('Salvar'));
        await tester.pumpAndSettle();
        expect(acoes.feitas.single, 'editar:Equações:Lista 2:Nova descrição');
      });

      testWidgets('falha ao salvar avisa e libera os botões', (tester) async {
        final acoes = AcoesFalsas()..erro = Exception('sem rede');
        await _abrir(tester, atividades: Stream.value(uma), acoes: acoes);
        await tester.tap(find.text('Fechar'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Não foi possível salvar'), findsOneWidget);
        final botao = tester.widget<TextButton>(
          find.ancestor(
            of: find.text('Fechar'),
            matching: find.byWidgetPredicate((w) => w is TextButton),
          ),
        );
        expect(botao.onPressed, isNotNull);
      });

      for (final (nome, tamanho) in [
        ('desktop', const Size(1440, 900)),
        ('celular', const Size(360, 740)),
      ]) {
        testWidgets('Quem fez: abre e marca sem estourar a tela no $nome', (
          tester,
        ) async {
          final acoes = AcoesFalsas(
            alunos: [_aluno('a1', 'Ana Souza'), _aluno('a2', 'Bruno Lima')],
            entregas: [
              EntregaAtividade(
                alunoUid: 'a1',
                alunoNome: 'Ana Souza',
                entregueEm: DateTime(2026, 11, 12),
              ),
            ],
          );
          await _abrir(
            tester,
            atividades: Stream.value(uma),
            acoes: acoes,
            tamanho: tamanho,
          );
          await tester.tap(find.text('Quem fez'));
          await tester.pumpAndSettle();

          expect(find.text('1 de 2 fizeram'), findsOneWidget);
          expect(find.text('Fez em 12/11/2026'), findsOneWidget);
          expect(find.text('Ainda não fez'), findsOneWidget);

          await tester.tap(find.text('Bruno Lima'));
          await tester.pumpAndSettle();
          expect(acoes.feitas.single, 'entrega:Equações:a2:true');
          expect(find.text('2 de 2 fizeram'), findsOneWidget);

          await tester.tap(find.text('Ana Souza'));
          await tester.pumpAndSettle();
          expect(acoes.feitas.last, 'entrega:Equações:a1:false');
          expect(find.text('1 de 2 fizeram'), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }

      testWidgets('Quem fez: separa quem fez de quem não fez', (tester) async {
        final acoes = AcoesFalsas(
          alunos: [_aluno('a1', 'Ana Souza'), _aluno('a2', 'Bruno Lima')],
          entregas: const [
            EntregaAtividade(alunoUid: 'a1', alunoNome: 'Ana Souza'),
          ],
        );
        await _abrir(tester, atividades: Stream.value(uma), acoes: acoes);
        await tester.tap(find.text('Quem fez'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Não fizeram (1)'));
        await tester.pumpAndSettle();
        expect(find.text('Bruno Lima'), findsOneWidget);
        expect(find.text('Ana Souza'), findsNothing);

        await tester.tap(find.text('Fizeram (1)'));
        await tester.pumpAndSettle();
        expect(find.text('Ana Souza'), findsOneWidget);
        expect(find.text('Bruno Lima'), findsNothing);
      });

      testWidgets('Quem fez: só lista quem cursa a disciplina da atividade', (
        tester,
      ) async {
        final semMatematica = _aluno('a2', 'Bruno Lima')
          ..disciplinas = ['Língua Portuguesa', 'História'];
        final acoes = AcoesFalsas(
          alunos: [_aluno('a1', 'Ana Souza'), semMatematica],
        );
        await _abrir(tester, atividades: Stream.value(uma), acoes: acoes);
        await tester.tap(find.text('Quem fez'));
        await tester.pumpAndSettle();
        expect(acoes.disciplinasPedidas.last, 'Matemática');
        expect(find.text('Ana Souza'), findsOneWidget);
        expect(find.text('Bruno Lima'), findsNothing);
        expect(find.text('0 de 1 fizeram'), findsOneWidget);
      });

      testWidgets('Quem fez: entrega de quem saiu da turma continua na lista', (
        tester,
      ) async {
        final acoes = AcoesFalsas(
          alunos: [_aluno('a1', 'Ana Souza')],
          entregas: const [
            EntregaAtividade(alunoUid: 'x9', alunoNome: 'Caio Reis'),
          ],
        );
        await _abrir(tester, atividades: Stream.value(uma), acoes: acoes);
        await tester.tap(find.text('Quem fez'));
        await tester.pumpAndSettle();
        expect(find.text('Caio Reis'), findsOneWidget);
        expect(find.textContaining('não está mais na turma'), findsOneWidget);
        expect(find.text('1 de 2 fizeram'), findsOneWidget);
      });

      testWidgets('Quem fez: turma vazia e erro de permissão', (tester) async {
        await _abrir(tester, atividades: Stream.value(uma));
        await tester.tap(find.text('Quem fez'));
        await tester.pumpAndSettle();
        expect(find.text('Nenhum aluno ativo nesta turma.'), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();

        final comErro = AcoesFalsas()..erro = Exception('[permission-denied]');
        await _abrir(tester, atividades: Stream.value(uma), acoes: comErro);
        await tester.tap(find.text('Quem fez'));
        await tester.pumpAndSettle();
        expect(find.textContaining('regras do Firestore'), findsOneWidget);
        comErro.erro = null;
        await tester.tap(find.text('Tentar de novo'));
        await tester.pumpAndSettle();
        expect(find.text('Nenhum aluno ativo nesta turma.'), findsOneWidget);
      });
    });

    testWidgets('lista longa carrega aos poucos', (tester) async {
      await _abrir(
        tester,
        atividades: Stream.value([
          for (var i = 0; i < 45; i++)
            _atividade(
              'A$i',
              criadoEm: DateTime(2026, 1, 1).add(Duration(days: i)),
            ),
        ]),
      );
      expect(find.text('45 atividades'), findsOneWidget);
      expect(find.textContaining('Descrição de A'), findsNWidgets(20));
      await tester.ensureVisible(find.text('Mostrar mais'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mostrar mais'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Descrição de A'), findsNWidgets(40));
      await tester.ensureVisible(find.text('Mostrar mais'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mostrar mais'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Descrição de A'), findsNWidgets(45));
      expect(find.text('Mostrar mais'), findsNothing);
    });
  });
}
