import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/api/api_ia.dart';
import 'package:sistema_tcc_final/service/Model/aluno/aluno.dart';
import 'package:sistema_tcc_final/service/consultas_alunos.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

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

  const PainelRiscoAlunos({
    super.key,
    required this.fonte,
    this.usarApi = true,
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
        backgroundColor: erro ? Colors.redAccent : Colors.green,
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
              DropdownButton<String>(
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
                style: TextStyle(fontSize: 12, color: Colors.black54),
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

  Future<void> _mostrarDetalhes(Aluno aluno) async {
    String data(DateTime? d) => d == null
        ? '—'
        : '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} '
              '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    final recalcular = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(aluno.getNomeCompleto),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EtiquetaRisco(
                  nivel: aluno.nivelRisco,
                  risco: aluno.getRiscoEvasao,
                ),
                const SizedBox(height: 16),
                Text(
                  "Frequência ${formatarPercentual(aluno.getFrequencia)} "
                  "(${aluno.aulasRegistradas} aulas, ${aluno.getFaltas} faltas) · "
                  "Média ${formatarNota(aluno.mediaGeral)} · "
                  "Renda: ${FaixaRenda.de(aluno.faixaRenda)?.descricao ?? 'não informada'}",
                ),
                const SizedBox(height: 16),
                if (aluno.motivoRisco != null) ...[
                  Text(aluno.motivoRisco!),
                  const SizedBox(height: 16),
                ],
                if (aluno.fatoresRisco.isNotEmpty) ...[
                  const Text(
                    "Fatores de atenção",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  ...aluno.fatoresRisco.map(
                    (f) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text("• $f"),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (aluno.perfilRisco != null) ...[
                  const Text(
                    "Perfil aprendido pela IA",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(aluno.perfilRisco!),
                  const SizedBox(height: 12),
                ],
                Text(
                  "Atualizado em ${data(aluno.riscoAtualizadoEm)} · modelo ${aluno.versaoModelo ?? '—'}",
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
                const SizedBox(height: 8),
                const Text(
                  "O risco é um apoio à decisão: confirme com a equipe pedagógica antes de agir.",
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
            ),
          ),
        ),
        actions: [
          if (widget.usarApi)
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Recalcular agora"),
            ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Fechar"),
          ),
        ],
      ),
    );
    if (recalcular != true || aluno.id == null) return;
    setState(() => _processando = true);
    final resultado = await ApiIA.recalcularRiscoAluno(aluno.id!);
    _avisar(
      resultado == null
          ? 'Não foi possível recalcular: ${ApiIA.ultimoErro}'
          : 'Risco atual: ${resultado.classificacao}.',
      erro: resultado == null,
    );
    await _atualizarAluno(aluno.id!);
    if (mounted) setState(() => _processando = false);
  }

  // ---------------- interface ----------------
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, restricoes) {
        final largo = restricoes.maxWidth >= 900;
        final margem = restricoes.maxWidth < 600 ? 16.0 : 32.0;
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(margem, margem, margem, 16),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _cabecalho(),
                  const SizedBox(height: 16),
                  _resumoNiveis(),
                  const SizedBox(height: 16),
                  _filtros(),
                ]),
              ),
            ),
            ..._resultados(largo, margem),
          ],
        );
      },
    );
  }

  Widget _cabecalho() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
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
                    color: EstilosApp.textDark,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  "Ordenados pelo risco calculado pela IA. A decisão é sempre da equipe pedagógica.",
                  style: TextStyle(color: EstilosApp.textDark),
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
                  OutlinedButton.icon(
                    onPressed: _processando ? null : _retreinarModelo,
                    icon: const Icon(Icons.model_training),
                    label: const Text("Atualizar modelo"),
                  ),
                ],
              ),
          ],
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
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      ],
    );
  }

  Widget _resumoNiveis() {
    final contagem = _contagem;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final nivel in _ordemNivel)
              FilterChip(
                selected: _filtro.nivel == nivel,
                avatar: Icon(nivel.icone, color: nivel.cor, size: 18),
                label: Text(
                  "${nivel.rotulo}: ${contagem?.porNivel[nivel] ?? '…'}",
                ),
                onSelected: _filtro.busca.isNotEmpty
                    ? null
                    : (marcado) => _mudarFiltro(
                        _filtro.copiar(nivel: () => marcado ? nivel : null),
                        recontar: false,
                      ),
              ),
          ],
        ),
        if ((contagem?.semSituacao ?? 0) > 0) ...[
          const SizedBox(height: 8),
          Text(
            "${contagem!.semSituacao} aluno(s) sem situação de matrícula registrada (cadastros antigos) "
            "não aparecem nesta lista. Use \"Recalcular riscos\" para corrigi-los.",
            style: const TextStyle(fontSize: 12, color: Color(0xFFB45309)),
          ),
        ],
        if ((contagem?.semResultado ?? 0) > 0) ...[
          const SizedBox(height: 8),
          Text(
            "${contagem!.semResultado} aluno(s) ainda sem resultado da IA (cadastros antigos). "
            "Use \"Recalcular riscos\" para processá-los.",
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      ],
    );
  }

  Widget _filtros() {
    final turmas = ['Todas', ..._turmas];
    final turma = _filtro.turma ?? 'Todas';
    return Wrap(
      spacing: 16,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 300,
          child: TextField(
            controller: _campoBusca,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: "Buscar por nome ou matrícula",
              helperText: _filtro.busca.isEmpty
                  ? null
                  : "A busca procura em todas as turmas e níveis",
              border: const OutlineInputBorder(),
              isDense: true,
              suffixIcon: _campoBusca.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: "Limpar busca",
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _campoBusca.clear();
                        _atrasoBusca?.cancel();
                        _mudarFiltro(
                          _filtro.copiar(busca: ''),
                          recontar: false,
                        );
                      },
                    ),
            ),
            onChanged: _aoDigitarBusca,
          ),
        ),
        DropdownButton<String>(
          value: turmas.contains(turma) ? turma : 'Todas',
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
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Checkbox(
              value: !_filtro.somenteAtivos,
              onChanged: (v) =>
                  _mudarFiltro(_filtro.copiar(somenteAtivos: !(v ?? false))),
            ),
            // Flexible: o texto quebra a linha em telas estreitas (Android)
            const Flexible(
              child: Text("Mostrar evadidos, concluídos e transferidos"),
            ),
          ],
        ),
      ],
    );
  }

  List<Widget> _resultados(bool largo, double margem) {
    Widget caixa(Widget filho) => SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.fromLTRB(margem, 0, margem, margem),
        child: filho,
      ),
    );

    if (_carregando && _alunos.isEmpty) {
      return [
        caixa(
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(
              child: CircularProgressIndicator(color: EstilosApp.primary),
            ),
          ),
        ),
      ];
    }
    if (_erro != null) {
      final indice = '$_erro'.contains('failed-precondition');
      return [
        caixa(
          Column(
            children: [
              Text(
                indice
                    ? "O banco ainda está criando o índice desta consulta (leva alguns minutos "
                          "depois de publicar firestore.indexes.json). Tente de novo em instantes."
                    : "Não foi possível carregar os alunos: $_erro",
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _recarregar,
                child: const Text("Tentar de novo"),
              ),
            ],
          ),
        ),
      ];
    }
    if (_alunos.isEmpty) {
      return [
        caixa(
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(
              child: Text(
                "Nenhum aluno encontrado com esses filtros.",
                style: TextStyle(color: Colors.grey),
              ),
            ),
          ),
        ),
      ];
    }

    return [
      if (largo)
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: margem),
          sliver: const SliverToBoxAdapter(child: _CabecalhoTabela()),
        ),
      SliverPadding(
        padding: EdgeInsets.fromLTRB(margem, 0, margem, margem),
        sliver: SliverList.builder(
          itemCount: _alunos.length + 1,
          itemBuilder: (context, i) {
            if (i == _alunos.length) return _rodape();
            final aluno = _alunos[i];
            return largo
                ? _LinhaAluno(
                    aluno: aluno,
                    ocupado: _processando,
                    aoVerDetalhes: () => _mostrarDetalhes(aluno),
                    aoAlterarSituacao: () => _alterarSituacao(aluno),
                  )
                : _CartaoAluno(
                    aluno: aluno,
                    ocupado: _processando,
                    aoVerDetalhes: () => _mostrarDetalhes(aluno),
                    aoAlterarSituacao: () => _alterarSituacao(aluno),
                  );
          },
        ),
      ),
    ];
  }

  Widget _rodape() {
    if (_temMais && !_carregandoMais) {
      // Chegou ao fim do que está carregado: busca a próxima página
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _carregarMais();
      });
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: _temMais
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(
                "${_alunos.length} aluno(s) listado(s)",
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
      ),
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
// Linhas da lista: tabela em telas largas (desktop/web), cartões no celular
// ---------------------------------------------------------------------------
const _borda = BorderSide(color: EstilosApp.border);
const _estiloTitulo = TextStyle(
  fontWeight: FontWeight.bold,
  color: EstilosApp.textDark,
);

class _CabecalhoTabela extends StatelessWidget {
  const _CabecalhoTabela();

  @override
  Widget build(BuildContext context) {
    Widget celula(String texto, int flex, {bool direita = false}) => Expanded(
      flex: flex,
      child: Text(
        texto,
        style: _estiloTitulo,
        textAlign: direita ? TextAlign.right : TextAlign.left,
      ),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        border: Border.fromBorderSide(_borda),
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
      child: Row(
        children: [
          celula("Aluno", 3),
          celula("Turma", 2),
          celula("Frequência", 1, direita: true),
          celula("Média", 1, direita: true),
          const SizedBox(width: 24),
          celula("Risco (IA)", 2),
          celula("Situação", 1),
          const SizedBox(width: 96, child: Text("Ações", style: _estiloTitulo)),
        ],
      ),
    );
  }
}

class _LinhaAluno extends StatelessWidget {
  final Aluno aluno;
  final bool ocupado;
  final VoidCallback aoVerDetalhes;
  final VoidCallback aoAlterarSituacao;

  const _LinhaAluno({
    required this.aluno,
    required this.ocupado,
    required this.aoVerDetalhes,
    required this.aoAlterarSituacao,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: ocupado ? null : aoVerDetalhes,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: const BoxDecoration(
            border: Border(left: _borda, right: _borda, bottom: _borda),
          ),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      aluno.getNomeCompleto,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                    Text(
                      "Matrícula ${aluno.getMatricula}",
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(aluno.turma, overflow: TextOverflow.ellipsis),
              ),
              Expanded(
                flex: 1,
                child: Text(
                  formatarPercentual(aluno.getFrequencia),
                  textAlign: TextAlign.right,
                ),
              ),
              Expanded(
                flex: 1,
                child: Text(
                  formatarNota(aluno.mediaGeral),
                  textAlign: TextAlign.right,
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                flex: 2,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: EtiquetaRisco(
                    nivel: aluno.nivelRisco,
                    risco: aluno.getRiscoEvasao,
                  ),
                ),
              ),
              Expanded(flex: 1, child: Text(aluno.statusMatricula)),
              SizedBox(
                width: 96,
                child: Row(
                  children: [
                    IconButton(
                      tooltip: "Ver motivo do risco",
                      icon: const Icon(Icons.info_outline),
                      onPressed: ocupado ? null : aoVerDetalhes,
                    ),
                    IconButton(
                      tooltip: "Alterar situação",
                      icon: const Icon(Icons.edit_note),
                      onPressed: ocupado ? null : aoAlterarSituacao,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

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
    const estiloInfo = TextStyle(fontSize: 13, color: EstilosApp.textDark);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: _borda,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: ocupado ? null : aoVerDetalhes,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 4, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          aluno.getNomeCompleto,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          "Matrícula ${aluno.getMatricula} · ${aluno.turma}",
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: EtiquetaRisco(
                      nivel: aluno.nivelRisco,
                      risco: aluno.getRiscoEvasao,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 16,
                runSpacing: 4,
                children: [
                  Text(
                    "Frequência ${formatarPercentual(aluno.getFrequencia)}",
                    style: estiloInfo,
                  ),
                  Text(
                    "Média ${formatarNota(aluno.mediaGeral)}",
                    style: estiloInfo,
                  ),
                  Text(aluno.statusMatricula, style: estiloInfo),
                ],
              ),
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  children: [
                    TextButton.icon(
                      onPressed: ocupado ? null : aoVerDetalhes,
                      icon: const Icon(Icons.info_outline, size: 18),
                      label: const Text("Motivo"),
                    ),
                    TextButton.icon(
                      onPressed: ocupado ? null : aoAlterarSituacao,
                      icon: const Icon(Icons.edit_note, size: 18),
                      label: const Text("Situação"),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
