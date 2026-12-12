import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sistema_tcc_final/service/Model/aluno/aluno.dart';
import 'package:sistema_tcc_final/service/consultas_alunos.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';
import 'package:sistema_tcc_final/service/texto.dart';
import 'package:sistema_tcc_final/telas/usuarioDiretoria/painel_risco_alunos.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

/// Fonte em memória com o mesmo contrato do Firestore (ordenada por risco,
/// paginada por cursor). Registra o que o painel pediu.
class FonteMemoria implements FonteAlunos {
  FonteMemoria(this.alunos);

  final List<Aluno> alunos;
  final List<FiltroAlunos> paginasPedidas = [];
  final List<String> situacoes = [];

  Iterable<Aluno> _filtrar(FiltroAlunos f) => alunos.where(
    (a) =>
        (!f.somenteAtivos || a.estaAtivo) &&
        (f.turma == null || a.turma == f.turma),
  );

  @override
  Future<PaginaAlunos> buscarPagina(FiltroAlunos f, {Object? depoisDe}) async {
    paginasPedidas.add(f);
    var lista = _filtrar(
      f,
    ).where((a) => f.nivel == null || a.nivelRisco == f.nivel).toList();
    if (f.busca.isNotEmpty) {
      final termo = normalizarBusca(f.busca);
      lista = lista
          .where((a) => normalizarBusca(a.getNomeCompleto).startsWith(termo))
          .toList();
    } else {
      lista.sort(
        (a, b) => (b.getRiscoEvasao ?? -1).compareTo(a.getRiscoEvasao ?? -1),
      );
    }
    final inicio = (depoisDe as int?) ?? 0;
    final fim = math.min(inicio + FonteAlunos.tamanhoPagina, lista.length);
    return PaginaAlunos(
      alunos: lista.sublist(inicio, fim),
      cursor: fim,
      temMais: fim < lista.length,
    );
  }

  @override
  Future<ContagemRisco> contarPorNivel(FiltroAlunos f) async {
    final base = _filtrar(f).toList();
    return ContagemRisco(
      total: base.length,
      porNivel: {
        for (final n in NivelRisco.values)
          n: base.where((a) => a.nivelRisco == n).length,
      },
    );
  }

  @override
  Future<List<String>> listarTurmas() async =>
      {for (final a in alunos) a.turma}.toList()..sort();

  @override
  Future<Aluno?> buscarAluno(String id) async =>
      alunos.where((a) => a.id == id).firstOrNull;

  @override
  Future<void> atualizarSituacaoAluno(String id, String status) async {
    situacoes.add('$id:$status');
    alunos.firstWhere((a) => a.id == id).statusMatricula = status;
  }

  // ---- ficha do aluno ----
  final Map<String, DadosPrivados> privados = {};
  final Map<String, Set<String>> comNota = {};
  final Map<String, List<String>> disciplinasSalvas = {};
  Object? erroAoSalvarDisciplinas;

  @override
  Future<Set<String>> disciplinasComNota(String id) async => comNota[id] ?? {};

  @override
  Future<void> atualizarDisciplinasAluno(
    String id,
    List<String> disciplinas,
  ) async {
    if (erroAoSalvarDisciplinas != null) throw erroAoSalvarDisciplinas!;
    disciplinasSalvas[id] = disciplinas;
    alunos.firstWhere((a) => a.id == id).disciplinas = disciplinas;
  }

  final Map<String, List<RegistroHistorico>> historicos = {};
  final Map<String, List<RegistroOcorrencia>> ocorrencias = {};
  final Map<String, List<Intervencao>> intervencoes = {};

  @override
  Future<DadosPrivados?> buscarDadosPrivados(String id) async => privados[id];

  @override
  Future<List<RegistroHistorico>> listarHistoricoRisco(String id) async =>
      historicos[id] ?? [];

  @override
  Future<List<RegistroOcorrencia>> listarOcorrencias(String id) async =>
      ocorrencias[id] ?? [];

  @override
  Future<List<Intervencao>> listarIntervencoes(String id) async =>
      intervencoes[id] ?? [];

  @override
  Future<void> registrarIntervencao(
    String alunoId, {
    required String tipo,
    required String descricao,
    String? riscoNaEpoca,
  }) async {
    (intervencoes[alunoId] ??= []).insert(
      0,
      Intervencao(
        id: 'i${intervencoes[alunoId]!.length}',
        tipo: tipo,
        descricao: descricao,
        responsavelNome: 'Pedro',
        data: DateTime(2026, 11, 3),
        riscoNaEpoca: riscoNaEpoca,
      ),
    );
    alunos.firstWhere((a) => a.id == alunoId).totalIntervencoes++;
  }

  @override
  Future<void> concluirIntervencao(
    String alunoId,
    String intervencaoId,
    String resultado,
  ) async {
    final lista = intervencoes[alunoId]!;
    final i = lista.indexWhere((x) => x.id == intervencaoId);
    lista[i] = Intervencao(
      id: lista[i].id,
      tipo: lista[i].tipo,
      descricao: lista[i].descricao,
      responsavelNome: lista[i].responsavelNome,
      data: lista[i].data,
      status: Intervencao.concluida,
      resultado: resultado,
      concluidaEm: DateTime(2026, 11, 4),
    );
  }
}

List<Aluno> gerarAlunos(int n) {
  const niveis = ['Alto', 'Médio', 'Baixo', 'Não calculado'];
  return List.generate(n, (i) {
    final risco = (i % 4 == 3) ? null : ((i * 37) % 100) / 100;
    return Aluno(
      idAuth: 'a$i',
      matricula: 9000 + i,
      nomeCompleto: 'Aluno ${i.toString().padLeft(4, '0')} da Silva',
      email: '',
      turma: '${i % 3 + 1}ª Série A',
      frequencia: 60 + (i % 40).toDouble(),
      notaMediaGeral: 3 + (i % 7),
      riscoEvasao: risco,
      classificacaoRisco: niveis[i % 4],
    );
  });
}

Future<void> abrirPainel(
  WidgetTester tester,
  FonteMemoria fonte, {
  Size tamanho = const Size(1440, 900),
}) async {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: EstilosApp.temaDoApp(),
      home: Scaffold(body: PainelRiscoAlunos(fonte: fonte, usarApi: false)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('com 3.000 alunos busca uma página e monta só o que aparece', (
    tester,
  ) async {
    final fonte = FonteMemoria(gerarAlunos(3000));
    await abrirPainel(tester, fonte);

    expect(fonte.paginasPedidas, hasLength(1));
    expect(find.text('RISCO (IA)'), findsOneWidget); // tabela no desktop
    final linhasMontadas = find.textContaining('Matrícula ').evaluate().length;
    expect(linhasMontadas, lessThan(FonteAlunos.tamanhoPagina));
    expect(linhasMontadas, greaterThan(5));
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('aba-alto')),
        matching: find.text('750'),
      ),
      findsOneWidget,
    ); // contagem do servidor
  });

  testWidgets('rolar até o fim carrega a próxima página', (tester) async {
    final fonte = FonteMemoria(gerarAlunos(3000));
    await abrirPainel(tester, fonte);

    await tester.dragUntilVisible(
      find.byType(CircularProgressIndicator),
      find.byType(CustomScrollView),
      const Offset(0, -800),
    );
    await tester.pumpAndSettle();
    expect(fonte.paginasPedidas.length, greaterThanOrEqualTo(2));
  });

  testWidgets('no celular mostra cartões em vez da tabela', (tester) async {
    final fonte = FonteMemoria(gerarAlunos(120));
    await abrirPainel(tester, fonte, tamanho: const Size(390, 844));

    expect(find.text('RISCO (IA)'), findsNothing);
    expect(find.text('Abrir ficha'), findsWidgets);
    expect(tester.takeException(), isNull); // nada estoura a largura da tela
  });

  testWidgets('filtro por nível e busca vão para a consulta', (tester) async {
    final fonte = FonteMemoria(gerarAlunos(300));
    await abrirPainel(tester, fonte);

    await tester.tap(find.byKey(const ValueKey('aba-alto')));
    await tester.pumpAndSettle();
    expect(fonte.paginasPedidas.last.nivel, NivelRisco.alto);

    await tester.enterText(find.byType(TextField), 'aluno 0004');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(fonte.paginasPedidas.last.busca, 'aluno 0004');
    expect(find.text('Aluno 0004 da Silva'), findsOneWidget);
  });

  testWidgets('mudar a situação atualiza o aluno sem recarregar a lista', (
    tester,
  ) async {
    final fonte = FonteMemoria(gerarAlunos(120));
    await abrirPainel(tester, fonte, tamanho: const Size(390, 844));
    final pedidosAntes = fonte.paginasPedidas.length;
    final primeiro = find.textContaining('Aluno ').first;
    final nome = (tester.widget<Text>(primeiro)).data!;

    await tester.tap(find.text('Alterar situação').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Evadido (abandonou)').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(fonte.situacoes.single, endsWith(':Evadido'));
    expect(find.text(nome), findsNothing); // saiu da lista de ativos
    expect(fonte.paginasPedidas.length, pedidosAntes); // sem nova consulta
  });
}
