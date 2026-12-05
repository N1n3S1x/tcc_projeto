import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/service/Model/professor/atividade.dart';
import 'package:sistema_tcc_final/service/texto.dart';
import 'package:sistema_tcc_final/telas/usuarioProfessor/entregas_atividade_view.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

// ============================================================================
// ATIVIDADES PUBLICADAS PELO PROFESSOR (filtros de período, turma e disciplina)
// ============================================================================
// Recebe as atividades do próprio professor e filtra na tela: são poucas por
// pessoa, então os filtros respondem na hora e não exigem índice no Firestore.

const Color _corDestaque = EstilosApp.primary;
const int _passoDaLista = 20;
const Color _corDoTextoDoFiltro = EstilosApp.tituloCartao;

/// Aparência dos seletores de período da seção de atividades.
Widget temaDoSeletorDePeriodo(BuildContext context, Widget? child) {
  return Theme(
    data: ThemeData.light().copyWith(
      // Cor principal dos botões, seleções e círculos das datas
      colorScheme: const ColorScheme.light(
        primary: _corDestaque, // O nosso tom Índigo/Roxo padrão
        onPrimary: Colors.white,
        surface: Colors.white,
        onSurface: EstilosApp.tituloCartao, // Texto escuro profissional
        secondary: _corDestaque,
      ),
      // Estilização global dos textos e botões do pop-up do calendário
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor:
              _corDestaque, // Cor dos botões de Ação (Confirmar/Cancelar)
          textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            16,
          ), // Bordas bem arredondadas estilo Material 3
        ),
      ),
    ),
    child: Dialog(
      backgroundColor: Colors.transparent,
      elevation: 8,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 450, maxHeight: 600),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: EstilosApp.cardShadow,
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: child!,
        ),
      ),
    ),
  );
}

Future<DateTimeRange?> _seletor(
  BuildContext context,
  DateTimeRange? atual,
  String titulo,
  String confirmar,
) {
  final hoje = DateTime.now();
  final primeiro = DateTime(hoje.year - 5);
  final ultimo = DateTime(hoje.year + 2, 12, 31);
  final valido =
      atual != null &&
      !atual.start.isBefore(primeiro) &&
      !atual.end.isAfter(ultimo);
  return showDateRangePicker(
    context: context,
    initialDateRange: valido ? atual : null,
    firstDate: primeiro,
    lastDate: ultimo,
    helpText: titulo,
    cancelText: 'CANCELAR',
    confirmText: 'CONFIRMAR',
    saveText: confirmar,
    builder: temaDoSeletorDePeriodo,
  );
}

Future<DateTimeRange?> _abrirSeletorDePeriodo(
  BuildContext context,
  DateTimeRange? atual,
) => _seletor(context, atual, 'FILTRAR POR PERÍODO', 'FILTRAR');

Future<DateTimeRange?> _abrirSeletorDePrazo(
  BuildContext context,
  DateTimeRange? atual,
) => _seletor(context, atual, 'ALTERAR O PRAZO DA ATIVIDADE', 'SALVAR');

class AtividadesPublicadasView extends StatefulWidget {
  final Stream<List<AtividadePublicada>> atividades;
  final List<String> turmas;
  final List<String> disciplinas;
  final Future<DateTimeRange?> Function(BuildContext, DateTimeRange?)
  escolherPeriodo;
  final Future<DateTimeRange?> Function(BuildContext, DateTimeRange?)
  escolherPrazo;
  final AcoesAtividades acoes;

  /// Data de hoje, para mostrar se o prazo já passou (fixada nos testes).
  final DateTime Function() hoje;

  const AtividadesPublicadasView({
    super.key,
    required this.atividades,
    required this.turmas,
    required this.disciplinas,
    required this.acoes,
    this.escolherPeriodo = _abrirSeletorDePeriodo,
    this.escolherPrazo = _abrirSeletorDePrazo,
    this.hoje = DateTime.now,
  });

  @override
  State<AtividadesPublicadasView> createState() =>
      _AtividadesPublicadasViewState();
}

class _AtividadesPublicadasViewState extends State<AtividadesPublicadasView> {
  DateTimeRange? _periodo;
  String? _turma;
  String? _disciplina;
  int _limite = _passoDaLista;
  final Set<String> _salvando = {}; // atividades com alteração em andamento

  FiltroAtividades get _filtro => FiltroAtividades(
    inicio: _periodo?.start,
    fim: _periodo?.end,
    turma: _turma,
    disciplina: _disciplina,
  );

  /// Mudou o filtro: a lista volta para o começo.
  void _filtrar(VoidCallback mudanca) {
    setState(() {
      mudanca();
      _limite = _passoDaLista;
    });
  }

  Future<void> _escolherPeriodo() async {
    final periodo = await widget.escolherPeriodo(context, _periodo);
    if (periodo != null && mounted) _filtrar(() => _periodo = periodo);
  }

  Future<void> _salvar(
    AtividadePublicada atividade,
    Future<void> Function() acao,
  ) async {
    setState(() => _salvando.add(atividade.id));
    try {
      await acao();
    } catch (erro) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Não foi possível salvar: $erro"),
            backgroundColor: EstilosApp.perigo,
          ),
        );
      }
    }
    if (mounted) setState(() => _salvando.remove(atividade.id));
  }

  Future<void> _editar(AtividadePublicada atividade) async {
    final novos = await showDialog<_TextosAtividade>(
      context: context,
      builder: (_) => _DialogoEditarAtividade(atividade),
    );
    if (novos == null || !mounted) return;
    await _salvar(
      atividade,
      () => widget.acoes.editarAtividade(
        atividade.id,
        titulo: novos.titulo,
        descricao: novos.descricao,
      ),
    );
  }

  Future<void> _mudarPrazo(AtividadePublicada atividade) async {
    final inicio = atividade.dataInicio;
    final termino = atividade.dataFim;
    final prazo = await widget.escolherPrazo(
      context,
      inicio != null && termino != null && !inicio.isAfter(termino)
          ? DateTimeRange(start: inicio, end: termino)
          : null,
    );
    if (prazo == null || !mounted) return;
    await _salvar(
      atividade,
      () => widget.acoes.alterarPrazo(atividade.id, prazo.start, prazo.end),
    );
  }

  void _verQuemFez(AtividadePublicada atividade) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TemaDoProjeto(
          child: TelaEntregasAtividade(
            atividade: atividade,
            acoes: widget.acoes,
          ),
        ),
      ),
    );
  }

  /// O que o professor leciona hoje mais o que já publicou: quem saiu de uma turma
  /// continua conseguindo achar as atividades antigas dela. A tela do professor
  /// usa textos como "Nenhuma turma vinculada" quando a lista está vazia.
  List<String> _opcoes(
    List<String> doProfessor,
    Iterable<String> publicadas,
    String? selecionada,
  ) {
    return {
      ...doProfessor.where((v) => !v.startsWith('Nenhuma')),
      ...publicadas.where((v) => v.isNotEmpty),
      ?selecionada,
    }.toList()..sort();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: EstilosApp.border),
      ),
      child: StreamBuilder<List<AtividadePublicada>>(
        stream: widget.atividades,
        builder: (context, estado) {
          final atividades = estado.data ?? const <AtividadePublicada>[];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Atividades Publicadas",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: EstilosApp.tituloCartao,
                ),
              ),
              const SizedBox(height: 16),
              _filtros(atividades),
              const SizedBox(height: 16),
              _resultado(estado, atividades),
            ],
          );
        },
      ),
    );
  }

  Widget _filtros(List<AtividadePublicada> atividades) {
    final turmas = _opcoes(
      widget.turmas,
      atividades.map((a) => a.turma),
      _turma,
    );
    final disciplinas = _opcoes(
      widget.disciplinas,
      atividades.map((a) => a.disciplina),
      _disciplina,
    );
    return Wrap(
      spacing: 16,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _campoPeriodo(),
        _lista(
          "Turma",
          "Todas as turmas",
          turmas,
          _turma,
          (v) => _filtrar(() => _turma = v),
        ),
        if (disciplinas.length > 1)
          _lista(
            "Matéria",
            "Todas as matérias",
            disciplinas,
            _disciplina,
            (v) => _filtrar(() => _disciplina = v),
          ),
        if (_filtro.ativo)
          TextButton.icon(
            onPressed: () => _filtrar(() {
              _periodo = null;
              _turma = null;
              _disciplina = null;
            }),
            icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
            label: const Text("Limpar filtros"),
          ),
      ],
    );
  }

  InputDecoration _decoracao(String rotulo, {Widget? sufixo}) {
    return InputDecoration(
      labelText: rotulo,
      isDense: true,
      suffixIcon: sufixo,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: EstilosApp.bordaCampo),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    );
  }

  Widget _campoPeriodo() {
    final periodo = _periodo;
    return SizedBox(
      width: 300,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: _escolherPeriodo,
        child: InputDecorator(
          decoration: _decoracao(
            "Período",
            sufixo: periodo == null
                ? const Icon(Icons.date_range_rounded, color: _corDestaque)
                : IconButton(
                    tooltip: "Limpar período",
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => _filtrar(() => _periodo = null),
                  ),
          ),
          child: Text(
            periodo == null
                ? "Todas as datas"
                : "${formatarData(periodo.start)} até ${formatarData(periodo.end)}",
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, color: _corDoTextoDoFiltro),
          ),
        ),
      ),
    );
  }

  Widget _lista(
    String rotulo,
    String todas,
    List<String> opcoes,
    String? valor,
    ValueChanged<String?> aoMudar,
  ) {
    return SizedBox(
      width: 220,
      child: DropdownButtonFormField<String?>(
        value: valor,
        isExpanded: true,
        // A lista troca o estilo inteiro: partir do tema mantém a fonte do app
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontSize: 14,
          color: _corDoTextoDoFiltro,
        ),
        decoration: _decoracao(rotulo),
        items: [
          DropdownMenuItem<String?>(value: null, child: Text(todas)),
          for (final opcao in opcoes)
            DropdownMenuItem<String?>(
              value: opcao,
              child: Text(opcao, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: aoMudar,
      ),
    );
  }

  Widget _aviso(String texto) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Text(
          texto,
          textAlign: TextAlign.center,
          style: const TextStyle(color: EstilosApp.textoSecundario),
        ),
      ),
    );
  }

  Widget _resultado(
    AsyncSnapshot<List<AtividadePublicada>> estado,
    List<AtividadePublicada> atividades,
  ) {
    if (estado.hasError) {
      return _aviso("Não foi possível carregar as atividades: ${estado.error}");
    }
    if (!estado.hasData) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator(color: _corDestaque)),
      );
    }
    if (atividades.isEmpty) {
      return _aviso("Você ainda não publicou nenhuma atividade.");
    }
    final filtro = _filtro;
    final encontradas = atividades.where(filtro.aceita).toList()
      ..sort(AtividadePublicada.maisRecentePrimeiro);
    if (encontradas.isEmpty) {
      return _aviso("Nenhuma atividade encontrada com esses filtros.");
    }
    final visiveis = encontradas.take(_limite);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          encontradas.length == 1
              ? "1 atividade"
              : "${encontradas.length} atividades",
          style: const TextStyle(
            fontSize: 12,
            color: EstilosApp.textoSecundario,
          ),
        ),
        const SizedBox(height: 8),
        for (final atividade in visiveis)
          _CartaoAtividade(
            atividade,
            situacao: atividade.situacao(widget.hoje()),
            ocupado: _salvando.contains(atividade.id),
            aoEditar: () => _editar(atividade),
            aoMudarPrazo: () => _mudarPrazo(atividade),
            aoAbrirOuFechar: () => _salvar(
              atividade,
              () => widget.acoes.definirAberta(atividade.id, atividade.fechada),
            ),
            aoVerQuemFez: () => _verQuemFez(atividade),
          ),
        if (encontradas.length > _limite)
          Center(
            child: TextButton.icon(
              onPressed: () => setState(() => _limite += _passoDaLista),
              icon: const Icon(Icons.expand_more),
              label: const Text("Mostrar mais"),
            ),
          ),
      ],
    );
  }
}

class _CartaoAtividade extends StatelessWidget {
  final AtividadePublicada atividade;
  final SituacaoAtividade situacao;
  final bool ocupado;
  final VoidCallback aoEditar;
  final VoidCallback aoMudarPrazo;
  final VoidCallback aoAbrirOuFechar;
  final VoidCallback aoVerQuemFez;

  const _CartaoAtividade(
    this.atividade, {
    required this.situacao,
    required this.ocupado,
    required this.aoEditar,
    required this.aoMudarPrazo,
    required this.aoAbrirOuFechar,
    required this.aoVerQuemFez,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
      decoration: BoxDecoration(
        color: EstilosApp.superficieSuave,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: EstilosApp.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                atividade.titulo,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: EstilosApp.tituloCartao,
                ),
              ),
              _EtiquetaSituacao(situacao),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            "${atividade.turma} · ${atividade.disciplina}",
            style: const TextStyle(fontSize: 13, color: _corDestaque),
          ),
          const SizedBox(height: 2),
          Text(
            "Período: ${atividade.periodo}",
            style: const TextStyle(
              fontSize: 12,
              color: EstilosApp.textoSecundario,
            ),
          ),
          if (atividade.descricao.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              atividade.descricao,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                color: EstilosApp.rotuloCampo,
              ),
            ),
          ],
          const SizedBox(height: 4),
          Wrap(
            spacing: 4,
            children: [
              TextButton.icon(
                onPressed: ocupado ? null : aoVerQuemFez,
                icon: const Icon(Icons.checklist_rounded, size: 18),
                label: const Text("Quem fez"),
              ),
              TextButton.icon(
                onPressed: ocupado ? null : aoEditar,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text("Editar"),
              ),
              TextButton.icon(
                onPressed: ocupado ? null : aoMudarPrazo,
                icon: const Icon(Icons.event_outlined, size: 18),
                label: const Text("Mudar prazo"),
              ),
              TextButton.icon(
                onPressed: ocupado ? null : aoAbrirOuFechar,
                icon: Icon(
                  atividade.fechada
                      ? Icons.lock_open_outlined
                      : Icons.lock_outline,
                  size: 18,
                ),
                label: Text(atividade.fechada ? "Reabrir" : "Fechar"),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EtiquetaSituacao extends StatelessWidget {
  final SituacaoAtividade situacao;

  const _EtiquetaSituacao(this.situacao);

  @override
  Widget build(BuildContext context) {
    final (cor, icone) = switch (situacao) {
      SituacaoAtividade.aberta => (EstilosApp.sucesso, Icons.lock_open),
      SituacaoAtividade.prazoEncerrado => (
        EstilosApp.avisoTexto,
        Icons.schedule,
      ),
      SituacaoAtividade.fechada => (EstilosApp.textoSecundario, Icons.lock),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: cor.withAlpha(25),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, size: 12, color: cor),
          const SizedBox(width: 4),
          Text(
            situacao.rotulo,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: cor,
            ),
          ),
        ],
      ),
    );
  }
}

class _TextosAtividade {
  final String titulo;
  final String descricao;

  const _TextosAtividade(this.titulo, this.descricao);
}

/// Turma e disciplina não mudam aqui: as entregas marcadas valem para aquela turma.
class _DialogoEditarAtividade extends StatefulWidget {
  final AtividadePublicada atividade;

  const _DialogoEditarAtividade(this.atividade);

  @override
  State<_DialogoEditarAtividade> createState() =>
      _DialogoEditarAtividadeState();
}

class _DialogoEditarAtividadeState extends State<_DialogoEditarAtividade> {
  final _formulario = GlobalKey<FormState>();
  late final _titulo = TextEditingController(text: widget.atividade.titulo);
  late final _descricao = TextEditingController(
    text: widget.atividade.descricao,
  );

  @override
  void dispose() {
    _titulo.dispose();
    _descricao.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Editar atividade"),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Form(
            key: _formulario,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _titulo,
                  decoration: const InputDecoration(
                    labelText: "Título da Atividade",
                  ),
                  validator: (v) => (v ?? '').trim().isEmpty
                      ? "O título da atividade é obrigatório"
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descricao,
                  minLines: 3,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    labelText: "Descrição e Instruções",
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancelar"),
        ),
        ElevatedButton(
          onPressed: () {
            if (!_formulario.currentState!.validate()) return;
            Navigator.pop(
              context,
              _TextosAtividade(_titulo.text.trim(), _descricao.text.trim()),
            );
          },
          child: const Text("Salvar"),
        ),
      ],
    );
  }
}
