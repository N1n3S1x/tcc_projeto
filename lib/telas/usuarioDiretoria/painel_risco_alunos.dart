import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/api/api_ia.dart';
import 'package:sistema_tcc_final/service/Model/aluno/aluno.dart';
import 'package:sistema_tcc_final/service/consultas_alunos.dart';
import 'package:sistema_tcc_final/service/perfis.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';
import 'package:sistema_tcc_final/telas/usuarioDiretoria/ficha_aluno.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';
import 'package:sistema_tcc_final/widgets/tabela.dart';

// ============================================================================
// ALUNOS E RISCO DE EVASÃO (núcleo do Sistema de Apoio à Decisão)
// ============================================================================
// Lista priorizada pelo risco calculado pela IA, com o motivo de cada caso.
// A IA apoia a decisão; quem decide e age é a equipe pedagógica.
//
// Escala: a lista vem do Firestore 50 alunos por vez, já ordenada por risco, e
// só as linhas visíveis são montadas (desktop, web e Android). As contagens por
// nível são `count()` no servidor, sem baixar documentos.
class PainelRiscoAlunos extends StatefulWidget {
  final FonteAlunos fonte;

  /// Consulta a API de IA (desligado nos testes de interface).
  final bool usarApi;

  /// Perfil de quem está logado: "Atualizar modelo" só aparece para a direção.
  final String? perfil;

  const PainelRiscoAlunos({
    super.key,
    required this.fonte,
    this.usarApi = true,
    this.perfil,
  });

  @override
  State<PainelRiscoAlunos> createState() => _PainelRiscoAlunosState();
}

class _PainelRiscoAlunosState extends State<PainelRiscoAlunos> {
  static const _ordemNivel = [
    NivelRisco.alto,
    NivelRisco.medio,
    NivelRisco.baixo,
    NivelRisco.naoCalculado,
  ];

  FiltroAlunos _filtro = const FiltroAlunos();
  final List<Aluno> _alunos = [];
  Object? _cursor;
  bool _temMais = false;
  bool _carregando = true;
  bool _carregandoMais = false;
  Object? _erro;
  int _geracao = 0; // descarta respostas de consultas de um filtro antigo

  ContagemRisco? _contagem;
  List<String> _turmas = [];
  Map<String, dynamic>? _infoModelo;

  bool _processando = false;
  String? _progresso;
  Timer? _atrasoBusca;
  final TextEditingController _campoBusca = TextEditingController();

  @override
  void initState() {
    super.initState();
    _recarregar();
    widget.fonte
        .listarTurmas()
        .then((t) {
          if (mounted) setState(() => _turmas = t);
        })
        .catchError((_) {});
    if (widget.usarApi) _carregarInfoModelo();
  }

  @override
  void dispose() {
    _atrasoBusca?.cancel();
    _campoBusca.dispose();
    super.dispose();
  }

  // ---------------- dados ----------------
  Future<void> _recarregar({bool recontar = true}) async {
    final geracao = ++_geracao;
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final pagina = await widget.fonte.buscarPagina(_filtro);
      if (!mounted || geracao != _geracao) return;
      setState(() {
        _alunos
          ..clear()
          ..addAll(pagina.alunos);
        _cursor = pagina.cursor;
        _temMais = pagina.temMais;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted || geracao != _geracao) return;
      setState(() {
        _erro = e;
        _carregando = false;
      });
    }
    if (recontar) _recontar();
  }

  Future<void> _recontar() async {
    try {
      final contagem = await widget.fonte.contarPorNivel(_filtro);
      if (mounted) setState(() => _contagem = contagem);
    } catch (_) {
      // As contagens são complementares: a lista continua utilizável
    }
  }

  Future<void> _carregarMais() async {
    if (_carregandoMais || !_temMais || _carregando) return;
    final geracao = _geracao;
    setState(() => _carregandoMais = true);
    try {
      final pagina = await widget.fonte.buscarPagina(
        _filtro,
        depoisDe: _cursor,
      );
      if (!mounted || geracao != _geracao) return;
      setState(() {
        _alunos.addAll(pagina.alunos);
        _cursor = pagina.cursor ?? _cursor;
        _temMais = pagina.temMais;
        _carregandoMais = false;
      });
    } catch (e) {
      if (!mounted || geracao != _geracao) return;
      setState(() {
        _carregandoMais = false;
        _temMais = false;
      });
      _avisar('Não foi possível carregar mais alunos: $e', erro: true);
    }
  }

  /// Atualiza um aluno no lugar (sem recarregar a lista inteira).
  Future<void> _atualizarAluno(String id) async {
    final novo = await widget.fonte.buscarAluno(id);
    if (!mounted) return;
    setState(() {
      final i = _alunos.indexWhere((a) => a.id == id);
      if (i < 0) return;
      if (novo == null || (_filtro.somenteAtivos && !novo.estaAtivo)) {
        _alunos.removeAt(i);
      } else {
        _alunos[i] = novo;
      }
    });
    _recontar();
  }

  void _mudarFiltro(FiltroAlunos novo, {bool recontar = true}) {
    _filtro = novo;
    _recarregar(recontar: recontar);
  }

  void _aoDigitarBusca(String texto) {
    _atrasoBusca?.cancel();
    _atrasoBusca = Timer(const Duration(milliseconds: 400), () {
      _mudarFiltro(_filtro.copiar(busca: texto), recontar: false);
    });
  }

  Future<void> _carregarInfoModelo() async {
    final info = await ApiIA.infoModelo();
    if (mounted) setState(() => _infoModelo = info);
  }

  void _avisar(String mensagem, {bool erro = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensagem),
        backgroundColor: erro ? EstilosApp.perigo : EstilosApp.sucesso,
      ),
    );
  }

  // ---------------- ações ----------------
  Future<void> _recalcularTodos() async {
    setState(() {
      _processando = true;
      _progresso = 'Iniciando o recálculo...';
    });
    Map<String, dynamic>? estado = await ApiIA.recalcularTodos();
    if (estado == null) {
      _avisar('Não foi possível iniciar: ${ApiIA.ultimoErro}', erro: true);
      if (mounted) setState(() => _processando = false);
      return;
    }
    // A API trabalha em segundo plano; o app só acompanha o progresso
    final limite = DateTime.now().add(const Duration(minutes: 20));
    while (mounted &&
        estado?['estado'] == 'executando' &&
        DateTime.now().isBefore(limite)) {
      await Future.delayed(const Duration(seconds: 2));
      estado = await ApiIA.estadoRecalculoGeral() ?? estado;
      final total = estado?['total'];
      if (mounted) {
        setState(
          () => _progresso = total == null
              ? 'Lendo os alunos...'
              : 'Recalculando: ${estado?['processados'] ?? 0} de $total alunos',
        );
      }
    }
    if (!mounted) return;
    setState(() {
      _processando = false;
      _progresso = null;
    });
    switch (estado?['estado']) {
      case 'concluido':
        _avisar(
          'Risco recalculado para ${estado?['processados']} aluno(s); '
          '${estado?['alterados']} tiveram alteração.',
        );
        _recarregar();
      case 'executando':
        _avisar('O recálculo continua na API; atualize a lista mais tarde.');
      default:
        _avisar(
          'Falha no recálculo: ${estado?['mensagem'] ?? 'erro desconhecido'}',
          erro: true,
        );
    }
  }

  Future<void> _retreinarModelo() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Atualizar o modelo de IA"),
        content: const Text(
          "O modelo será re-treinado com a base inicial mais os desfechos confirmados "
          "pela escola (alunos marcados como Evadido ou Concluído). O modelo novo só é "
          "publicado se atingir o critério mínimo de qualidade; caso contrário, o atual é mantido.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancelar"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Re-treinar"),
          ),
        ],
      ),
    );
    if (confirmar != true) return;

    setState(() {
      _processando = true;
      _progresso = 'Re-treinando o modelo...';
    });
    final iniciado = await ApiIA.retreinarModelo();
    if (iniciado == null) {
      _avisar('Não foi possível iniciar: ${ApiIA.ultimoErro}', erro: true);
      if (mounted) setState(() => _processando = false);
      return;
    }

    Map<String, dynamic>? retreino;
    for (var tentativa = 0; tentativa < 100 && mounted; tentativa++) {
      await Future.delayed(const Duration(seconds: 3));
      final info = await ApiIA.infoModelo();
      retreino = info?['retreino'] as Map<String, dynamic>?;
      if (retreino != null && retreino['estado'] != 'executando') {
        if (mounted) setState(() => _infoModelo = info);
        break;
      }
    }
    if (!mounted) return;
    setState(() {
      _processando = false;
      _progresso = null;
    });

    final metricas = retreino?['metricas'] as Map<String, dynamic>?;
    final origem = retreino?['origemDados'] as Map<String, dynamic>?;
    String pct(Object? v) =>
        v is num ? '${(v * 100).toStringAsFixed(1)}%' : '—';
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(switch (retreino?['estado']) {
          'concluido' => 'Modelo atualizado',
          'rejeitado' => 'Modelo atual mantido',
          'erro' => 'Falha no re-treino',
          _ => 'Re-treino em andamento',
        }),
        content: Text(
          [
            retreino?['mensagem']?.toString() ??
                'Ainda em andamento; consulte novamente em instantes.',
            if (metricas != null)
              '\nValidação cruzada: acurácia ${pct(metricas['acuracia'])}, '
                  'recall ${pct(metricas['recall'])}, F1 ${pct(metricas['f1'])}.',
            if (origem != null)
              'Dados: ${origem['base_sintetica']} da base inicial + '
                  '${origem['casos_reais']} desfecho(s) confirmado(s) da escola.',
          ].join('\n'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  Future<void> _alterarSituacao(Aluno aluno) async {
    String selecionado = StatusMatricula.todos.contains(aluno.statusMatricula)
        ? aluno.statusMatricula
        : StatusMatricula.ativo;
    final novo = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialogo) => AlertDialog(
          title: Text("Situação de ${aluno.getNomeCompleto}"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<String>(
                value: selecionado,
                isExpanded: true,
                items: const [
                  DropdownMenuItem(
                    value: StatusMatricula.ativo,
                    child: Text("Ativo (estudando)"),
                  ),
                  DropdownMenuItem(
                    value: StatusMatricula.concluido,
                    child: Text("Concluído (terminou o ano/etapa)"),
                  ),
                  DropdownMenuItem(
                    value: StatusMatricula.transferido,
                    child: Text("Transferido (outra escola)"),
                  ),
                  DropdownMenuItem(
                    value: StatusMatricula.evadido,
                    child: Text("Evadido (abandonou)"),
                  ),
                ],
                onChanged: (v) => setStateDialogo(() => selecionado = v!),
              ),
              const SizedBox(height: 12),
              const Text(
                "Evadido e Concluído são desfechos conhecidos: a IA aprende com eles. "
                "Transferido não é evasão e não entra no treino.",
                style: TextStyle(
                  fontSize: 12,
                  color: EstilosApp.textoSecundario,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancelar"),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, selecionado),
              child: const Text("Salvar"),
            ),
          ],
        ),
      ),
    );
    if (novo == null || novo == aluno.statusMatricula || aluno.id == null) {
      return;
    }

    setState(() => _processando = true);
    try {
      await widget.fonte.atualizarSituacaoAluno(aluno.id!, novo);
      final resposta = widget.usarApi
          ? await ApiIA.registrarDesfecho(aluno.id!)
          : null;
      _avisar(
        resposta == null
            ? 'Situação salva. A IA será atualizada quando a API responder.'
            : 'Situação salva. ${resposta['mensagem'] ?? ''}',
      );
    } catch (e) {
      _avisar('Erro ao salvar a situação: $e', erro: true);
    }
    await _atualizarAluno(aluno.id!);
    if (mounted) setState(() => _processando = false);
  }

  Future<void> _abrirFicha(Aluno aluno) async {
    final mudou = await abrirFichaAluno(
      context,
      aluno: aluno,
      fonte: widget.fonte,
      usarApi: widget.usarApi,
    );
    if (mudou && aluno.id != null) await _atualizarAluno(aluno.id!);
  }

  // ---------------- interface ----------------
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, restricoes) {
        // Tabela a partir de 900 px; abaixo disso, um cartão por aluno
        final largo = restricoes.maxWidth >= 900;
        final comTurma = restricoes.maxWidth >= 1150;
        final margem = restricoes.maxWidth < 600 ? 16.0 : 32.0;
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(margem, margem, margem, 16),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _cabecalho(),
                  ..._avisosDaContagem(),
                  if (!largo) ...[
                    const SizedBox(height: 16),
                    _filtrosCelular(),
                  ],
                ]),
              ),
            ),
            ..._resultados(largo, comTurma, margem),
          ],
        );
      },
    );
  }

  Widget _cabecalho() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Alunos e risco de evasão",
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: EstilosApp.tituloCartao,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    "Ordenados pelo risco calculado pela IA. A decisão é sempre da equipe pedagógica.",
                    style: TextStyle(color: EstilosApp.textoSecundario),
                  ),
                ],
              ),
              if (widget.usarApi)
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _processando ? null : _recalcularTodos,
                      icon: const Icon(Icons.refresh),
                      label: const Text("Recalcular riscos"),
                    ),
                    if (podeAtualizarModelo(widget.perfil))
                      OutlinedButton.icon(
                        onPressed: _processando ? null : _retreinarModelo,
                        icon: const Icon(Icons.model_training),
                        label: const Text("Atualizar modelo"),
                      ),
                  ],
                ),
            ],
          ),
        ),
        if (_processando) ...[
          const SizedBox(height: 12),
          const LinearProgressIndicator(),
          if (_progresso != null) ...[
            const SizedBox(height: 4),
            Text(_progresso!, style: const TextStyle(fontSize: 12)),
          ],
        ],
        if (_infoModelo != null) ...[
          const SizedBox(height: 12),
          Text(
            _descricaoModelo(_infoModelo!),
            style: const TextStyle(
              fontSize: 12,
              color: EstilosApp.textoSecundario,
            ),
          ),
        ],
      ],
    );
  }

  /// Todos · Alto · Médio · Baixo · Não calculado, com a contagem do servidor.
  Widget _abasDeRisco({bool deslizar = false}) {
    final contagem = _contagem;
    // Com busca ativa, a busca vale para todos os níveis
    final travadas = _filtro.busca.isNotEmpty;
    void escolher(NivelRisco? nivel) =>
        _mudarFiltro(_filtro.copiar(nivel: () => nivel), recontar: false);
    return AbasDeFiltro(
      deslizar: deslizar,
      abas: [
        AbaDeFiltro(
          chave: const ValueKey('aba-todos'),
          rotulo: "Todos",
          contagem: '${contagem?.total ?? '…'}',
          selecionada: _filtro.nivel == null,
          aoTocar: travadas ? null : () => escolher(null),
        ),
        for (final nivel in _ordemNivel)
          AbaDeFiltro(
            chave: ValueKey('aba-${nivel.name}'),
            rotulo: nivel.rotulo,
            ponto: nivel.cor,
            contagem: '${contagem?.porNivel[nivel] ?? '…'}',
            selecionada: _filtro.nivel == nivel,
            aoTocar: travadas ? null : () => escolher(nivel),
          ),
      ],
    );
  }

  List<Widget> _avisosDaContagem() {
    final contagem = _contagem;
    return [
      if ((contagem?.semSituacao ?? 0) > 0) ...[
        const SizedBox(height: 12),
        Text(
          "${contagem!.semSituacao} aluno(s) sem situação de matrícula registrada (cadastros antigos) "
          "não aparecem nesta lista. Use \"Recalcular riscos\" para corrigi-los.",
          style: const TextStyle(fontSize: 12, color: EstilosApp.avisoTexto),
        ),
      ],
      if ((contagem?.semResultado ?? 0) > 0) ...[
        const SizedBox(height: 8),
        Text(
          "${contagem!.semResultado} aluno(s) ainda sem resultado da IA (cadastros antigos). "
          "Use \"Recalcular riscos\" para processá-los.",
          style: const TextStyle(
            fontSize: 12,
            color: EstilosApp.textoSecundario,
          ),
        ),
      ],
    ];
  }

  Widget _campoBuscaWidget() {
    return TextField(
      controller: _campoBusca,
      decoration: InputDecoration(
        prefixIcon: const Icon(Icons.search, size: 20),
        hintText: "Buscar por nome ou matrícula",
        helperText: _filtro.busca.isEmpty
            ? null
            : "A busca procura em todas as turmas e níveis",
        isDense: true,
        suffixIcon: _campoBusca.text.isEmpty
            ? null
            : IconButton(
                tooltip: "Limpar busca",
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _campoBusca.clear();
                  _atrasoBusca?.cancel();
                  _mudarFiltro(_filtro.copiar(busca: ''), recontar: false);
                },
              ),
      ),
      onChanged: _aoDigitarBusca,
    );
  }

  Widget _campoTurma() {
    final turmas = ['Todas', ..._turmas];
    final turma = _filtro.turma ?? 'Todas';
    return DropdownButtonFormField<String>(
      value: turmas.contains(turma) ? turma : 'Todas',
      isExpanded: true,
      decoration: const InputDecoration(labelText: "Turma", isDense: true),
      items: turmas
          .map(
            (t) => DropdownMenuItem(
              value: t,
              child: Text(t == 'Todas' ? 'Todas as turmas' : t),
            ),
          )
          .toList(),
      onChanged: (v) => _mudarFiltro(
        _filtro.copiar(turma: () => v == null || v == 'Todas' ? null : v),
      ),
    );
  }

  Widget _caixaInativos() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Checkbox(
          value: !_filtro.somenteAtivos,
          onChanged: (v) =>
              _mudarFiltro(_filtro.copiar(somenteAtivos: !(v ?? false))),
        ),
        // Flexible: o texto quebra a linha em telas estreitas (Android)
        const Flexible(
          child: Text(
            "Mostrar evadidos, concluídos e transferidos",
            style: TextStyle(fontSize: 13, color: EstilosApp.rotuloCampo),
          ),
        ),
      ],
    );
  }

  /// Barra de cima do cartão da tabela: abas à esquerda, filtros à direita.
  Widget _barraDaTabela() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _abasDeRisco(),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(width: 280, child: _campoBuscaWidget()),
              SizedBox(width: 200, child: _campoTurma()),
              _caixaInativos(),
            ],
          ),
        ],
      ),
    );
  }

  /// Celular: busca, abas que deslizam e a turma, um abaixo do outro.
  Widget _filtrosCelular() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _campoBuscaWidget(),
        const SizedBox(height: 12),
        _abasDeRisco(deslizar: true),
        const SizedBox(height: 12),
        _campoTurma(),
        const SizedBox(height: 4),
        _caixaInativos(),
      ],
    );
  }

  List<Widget> _resultados(bool largo, bool comTurma, double margem) {
    final colunas = _colunasDaTabela(comTurma);

    // Pedaço do cartão da tabela (desktop) ou bloco solto (celular)
    Widget pedaco(Widget filho, {bool topo = false, bool base = false}) => largo
        ? DecoratedBox(
            decoration: decoracaoPedacoDaTabela(topo: topo, base: base),
            child: filho,
          )
        : filho;
    Widget caixa(Widget filho, {bool topo = false, bool base = false}) =>
        SliverPadding(
          padding: EdgeInsets.fromLTRB(margem, 0, margem, base ? margem : 0),
          sliver: SliverToBoxAdapter(
            child: pedaco(filho, topo: topo, base: base),
          ),
        );

    final topoDaTabela = [
      if (largo)
        caixa(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _barraDaTabela(),
              const Divider(height: 1, thickness: 1, color: EstilosApp.border),
              if (_alunos.isNotEmpty && _erro == null)
                CabecalhoTabela(colunas: colunas),
            ],
          ),
          topo: true,
        ),
    ];

    Widget? aviso;
    if (_carregando && _alunos.isEmpty) {
      aviso = const Padding(
        padding: EdgeInsets.all(32),
        child: Center(
          child: CircularProgressIndicator(color: EstilosApp.primary),
        ),
      );
    } else if (_erro != null) {
      final indice = '$_erro'.contains('failed-precondition');
      aviso = AvisoDaTabela(
        indice
            ? "O banco ainda está criando o índice desta consulta (leva alguns minutos "
                  "depois de publicar firestore.indexes.json). Tente de novo em instantes."
            : "Não foi possível carregar os alunos: $_erro",
        acao: OutlinedButton(
          onPressed: _recarregar,
          child: const Text("Tentar de novo"),
        ),
      );
    } else if (_alunos.isEmpty) {
      aviso = const AvisoDaTabela("Nenhum aluno encontrado com esses filtros.");
    }
    if (aviso != null) {
      return [...topoDaTabela, caixa(aviso, base: true)];
    }

    return [
      ...topoDaTabela,
      SliverPadding(
        padding: EdgeInsets.fromLTRB(margem, 0, margem, margem),
        sliver: SliverList.builder(
          itemCount: _alunos.length + 1,
          itemBuilder: (context, i) {
            if (i == _alunos.length) return pedaco(_rodape(), base: true);
            final aluno = _alunos[i];
            return largo
                ? _linhaAluno(aluno, colunas, comTurma)
                : _CartaoAluno(
                    aluno: aluno,
                    ocupado: _processando,
                    aoVerDetalhes: () => _abrirFicha(aluno),
                    aoAlterarSituacao: () => _alterarSituacao(aluno),
                  );
          },
        ),
      ),
    ];
  }

  List<ColunaTabela> _colunasDaTabela(bool comTurma) => [
    const ColunaTabela("Aluno", flex: 4),
    if (comTurma) const ColunaTabela("Turma", flex: 2),
    const ColunaTabela("Frequência", flex: 3),
    const ColunaTabela("Média", largura: 80, numerica: true),
    const ColunaTabela("Risco (IA)", flex: 4),
    const ColunaTabela("Situação", flex: 2),
    const ColunaTabela("Ações", largura: 112, numerica: true),
  ];

  Widget _linhaAluno(Aluno aluno, List<ColunaTabela> colunas, bool comTurma) {
    final ocupado = _processando;
    final detalhe = [
      "Matrícula ${aluno.getMatricula}",
      if (!comTurma) aluno.turma,
    ].join(' · ');
    return LinhaTabela(
      colunas: colunas,
      bordasLaterais: true,
      aoTocar: ocupado ? null : () => _abrirFicha(aluno),
      celulas: [
        CelulaPessoa(
          nome: aluno.getNomeCompleto,
          detalhe: '$detalhe${_textoIntervencoes(aluno)}',
        ),
        if (comTurma)
          Text(
            aluno.turma,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: EstilosApp.rotuloCampo),
          ),
        BarraFrequencia(aluno.getFrequencia),
        TextoNota(aluno.mediaGeral, peso: FontWeight.w600),
        EtiquetaRisco(nivel: aluno.nivelRisco, risco: aluno.getRiscoEvasao),
        PontoStatus.matricula(aluno.statusMatricula),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AcaoDaLinha(
              icone: Icons.description_outlined,
              dica: "Abrir ficha do aluno",
              aoTocar: ocupado ? null : () => _abrirFicha(aluno),
            ),
            AcaoDaLinha(
              icone: Icons.edit_outlined,
              dica: "Alterar situação",
              aoTocar: ocupado ? null : () => _alterarSituacao(aluno),
            ),
          ],
        ),
      ],
    );
  }

  Widget _rodape() {
    if (_temMais && !_carregandoMais) {
      // Chegou ao fim do que está carregado: busca a próxima página
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _carregarMais();
      });
    }
    final total = _filtro.nivel == null
        ? _contagem?.total
        : _contagem?.porNivel[_filtro.nivel];
    return _temMais
        ? const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          )
        : RodapeDaTabela(
            texto: total != null && _filtro.busca.isEmpty
                ? "Mostrando ${_alunos.length} de $total aluno(s)"
                : "${_alunos.length} aluno(s) listado(s)",
          );
  }

  String _descricaoModelo(Map<String, dynamic> info) {
    final metricas = info['metricasValidacao'] as Map<String, dynamic>?;
    final recall = metricas?['recall'];
    final origem = info['origemDados'] as Map<String, dynamic>?;
    return [
      "Modelo ${info['versao'] ?? '—'}",
      if (recall is num)
        "recall na validação ${(recall * 100).toStringAsFixed(0)}%",
      if (origem != null)
        "${origem['casos_reais'] ?? 0} desfecho(s) reais no treino",
      if ((info['casosIncrementais'] ?? 0) > 0)
        "${info['casosIncrementais']} aprendido(s) incrementalmente",
    ].join(" · ");
  }
}

// ---------------------------------------------------------------------------
// Celular: um cartão por aluno
// ---------------------------------------------------------------------------
/// Mostra na lista quem já recebeu alguma ação da escola.
String _textoIntervencoes(Aluno aluno) => switch (aluno.totalIntervencoes) {
  0 => '',
  1 => ' · 1 intervenção',
  final n => ' · $n intervenções',
};

class _CartaoAluno extends StatelessWidget {
  final Aluno aluno;
  final bool ocupado;
  final VoidCallback aoVerDetalhes;
  final VoidCallback aoAlterarSituacao;

  const _CartaoAluno({
    required this.aluno,
    required this.ocupado,
    required this.aoVerDetalhes,
    required this.aoAlterarSituacao,
  });

  @override
  Widget build(BuildContext context) {
    return CartaoDaLista(
      aoTocar: ocupado ? null : aoVerDetalhes,
      espaco: const EdgeInsets.fromLTRB(14, 14, 14, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AvatarIniciais(aluno.getNomeCompleto, tamanho: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      aluno.getNomeCompleto,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: EstilosApp.tituloCartao,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Matrícula ${aluno.getMatricula} · ${aluno.turma}${_textoIntervencoes(aluno)}",
                      style: const TextStyle(
                        fontSize: 12,
                        color: EstilosApp.textoSecundario,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              EtiquetaRisco(
                nivel: aluno.nivelRisco,
                risco: aluno.getRiscoEvasao,
                votosAbaixo: true,
              ),
            ],
          ),
          const SizedBox(height: 12),
          FaixaDeDados([
            ("Frequência", FrequenciaEmBloco(aluno.getFrequencia)),
            (
              "Média",
              TextoNota(aluno.mediaGeral, tamanho: 15, peso: FontWeight.w600),
            ),
            ("Situação", PontoStatus.matricula(aluno.statusMatricula)),
          ]),
          const SizedBox(height: 8),
          const Divider(height: 1, thickness: 1, color: EstilosApp.border),
          // Wrap: com letra grande o segundo botão desce para a linha de baixo
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: ocupado ? null : aoVerDetalhes,
                child: const Text("Abrir ficha"),
              ),
              TextButton(
                onPressed: ocupado ? null : aoAlterarSituacao,
                style: TextButton.styleFrom(
                  foregroundColor: EstilosApp.rotuloCampo,
                ),
                child: const Text("Alterar situação"),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
