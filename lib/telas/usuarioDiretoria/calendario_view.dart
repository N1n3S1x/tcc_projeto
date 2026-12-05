import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/service/consultas_alunos.dart';
import 'package:sistema_tcc_final/service/texto.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

// ============================================================================
// CALENDÁRIO ESCOLAR
// ============================================================================
// Eventos gravados na coleção `eventos`; só o mês visível é buscado.

const _meses = [
  'Janeiro',
  'Fevereiro',
  'Março',
  'Abril',
  'Maio',
  'Junho',
  'Julho',
  'Agosto',
  'Setembro',
  'Outubro',
  'Novembro',
  'Dezembro',
];
const _diasDaSemana = ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'];
const _corSelecao = EstilosApp.primary;

class CalendarioView extends StatefulWidget {
  final FonteEventos fonte;

  /// Dia de hoje (fixado nos testes).
  final DateTime? hoje;

  const CalendarioView({super.key, required this.fonte, this.hoje});

  @override
  State<CalendarioView> createState() => _CalendarioViewState();
}

class _CalendarioViewState extends State<CalendarioView> {
  late final DateTime _hoje = widget.hoje ?? DateTime.now();
  late DateTime _mes = DateTime(_hoje.year, _hoje.month);
  int? _diaSelecionado;
  List<EventoEscolar> _eventos = [];
  bool _carregando = true;
  Object? _erro;
  int _geracao = 0;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    final geracao = ++_geracao;
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final eventos = await widget.fonte.listarEventos(
        _mes,
        DateTime(_mes.year, _mes.month + 1),
      );
      if (!mounted || geracao != _geracao) return;
      setState(() {
        _eventos = eventos;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted || geracao != _geracao) return;
      setState(() {
        _erro = e;
        _carregando = false;
      });
    }
  }

  void _mudarMes(int deslocamento) {
    _mes = DateTime(_mes.year, _mes.month + deslocamento);
    _diaSelecionado = null;
    _carregar();
  }

  void _avisarErro(String mensagem) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensagem), backgroundColor: EstilosApp.perigo),
    );
  }

  Future<void> _novoEvento() async {
    final sugestao = _diaSelecionado != null
        ? DateTime(_mes.year, _mes.month, _diaSelecionado!)
        : (_mes.year == _hoje.year && _mes.month == _hoje.month ? _hoje : _mes);
    final novo = await showDialog<_NovoEvento>(
      context: context,
      builder: (_) => _DialogoEvento(dataInicial: sugestao),
    );
    if (novo == null || !mounted) return;
    try {
      await widget.fonte.criarEvento(
        titulo: novo.titulo,
        data: novo.data,
        detalhes: novo.detalhes,
      );
    } catch (e) {
      if (mounted) _avisarErro("Não foi possível salvar o evento: $e");
      return;
    }
    if (!mounted) return;
    // Mostra o mês em que o evento caiu
    _mes = DateTime(novo.data.year, novo.data.month);
    _diaSelecionado = null;
    await _carregar();
  }

  Future<void> _remover(EventoEscolar evento) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: const Text("Remover evento"),
        content: Text("Remover \"${evento.titulo}\" do calendário?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(contexto, false),
            child: const Text("Cancelar"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(contexto, true),
            child: const Text("Remover"),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;
    try {
      await widget.fonte.removerEvento(evento.id);
      await _carregar();
    } catch (e) {
      if (mounted) _avisarErro("Não foi possível remover o evento: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, restricoes) {
        final largo = restricoes.maxWidth >= 900;
        final margem = restricoes.maxWidth < 600 ? 16.0 : 32.0;
        return SingleChildScrollView(
          padding: EdgeInsets.all(margem),
          child: Column(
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
                          "Calendário Escolar",
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: EstilosApp.textDark,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          "Gerencie eventos e datas importantes",
                          style: TextStyle(color: EstilosApp.textDark),
                        ),
                      ],
                    ),
                    ElevatedButton.icon(
                      onPressed: _novoEvento,
                      icon: const Icon(Icons.add),
                      label: const Text("Novo evento"),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              if (largo)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: _calendario(1.35)),
                    const SizedBox(width: 24),
                    Expanded(flex: 2, child: _listaEventos()),
                  ],
                )
              else ...[
                _calendario(1),
                const SizedBox(height: 16),
                _listaEventos(),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _caixa(Widget filho) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: EstilosApp.border),
      ),
      child: filho,
    );
  }

  Widget _calendario(double proporcaoDaCelula) {
    // DateTime.weekday: domingo = 7; a grade começa no domingo
    final vazios = _mes.weekday % 7;
    final dias = DateTime(_mes.year, _mes.month + 1, 0).day;
    final diasComEvento = {for (final evento in _eventos) evento.data.day};
    return _caixa(
      Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: "Mês anterior",
                icon: const Icon(Icons.chevron_left),
                onPressed: () => _mudarMes(-1),
              ),
              Expanded(
                child: Text(
                  "${_meses[_mes.month - 1]} ${_mes.year}",
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: EstilosApp.textDark,
                  ),
                ),
              ),
              IconButton(
                tooltip: "Próximo mês",
                icon: const Icon(Icons.chevron_right),
                onPressed: () => _mudarMes(1),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final dia in _diasDaSemana)
                Expanded(
                  child: Text(
                    dia,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: EstilosApp.textoSecundario,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
              childAspectRatio: proporcaoDaCelula,
            ),
            itemCount: vazios + dias,
            itemBuilder: (context, i) {
              if (i < vazios) return const SizedBox.shrink();
              final dia = i - vazios + 1;
              return _celulaDoDia(dia, diasComEvento.contains(dia));
            },
          ),
        ],
      ),
    );
  }

  Widget _celulaDoDia(int dia, bool temEvento) {
    final selecionado = dia == _diaSelecionado;
    final ehHoje =
        _mes.year == _hoje.year &&
        _mes.month == _hoje.month &&
        dia == _hoje.day;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => setState(
        () =>
            _diaSelecionado = selecionado ? null : dia, // toque de novo: limpa
      ),
      child: Container(
        decoration: BoxDecoration(
          color: selecionado ? _corSelecao : EstilosApp.superficieSuave,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selecionado || ehHoje ? _corSelecao : EstilosApp.border,
            width: ehHoje ? 2 : 1,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              "$dia",
              style: TextStyle(
                color: selecionado ? Colors.white : EstilosApp.textDark,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (temEvento)
              Positioned(
                bottom: 4,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: selecionado ? Colors.white : _corSelecao,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _listaEventos() {
    final dia = _diaSelecionado;
    final eventos = dia == null
        ? _eventos
        : _eventos.where((e) => e.data.day == dia).toList();
    return _caixa(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            dia == null
                ? "Eventos de ${_meses[_mes.month - 1]}"
                : "Eventos do dia $dia",
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: EstilosApp.textDark,
            ),
          ),
          const SizedBox(height: 12),
          if (_carregando)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(
                child: CircularProgressIndicator(color: EstilosApp.primary),
              ),
            )
          else if (_erro != null) ...[
            Text("Não foi possível carregar os eventos: $_erro"),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _carregar,
              child: const Text("Tentar de novo"),
            ),
          ] else if (eventos.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                "Nenhum evento neste período.",
                style: TextStyle(color: EstilosApp.textoSecundario),
              ),
            )
          else
            for (final evento in eventos) _cartaoEvento(evento),
        ],
      ),
    );
  }

  Widget _cartaoEvento(EventoEscolar evento) {
    const cor = _corSelecao;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
      decoration: BoxDecoration(
        color: cor.withAlpha(15),
        border: Border.all(color: cor.withAlpha(50)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  formatarData(evento.data),
                  style: const TextStyle(
                    color: cor,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  evento.titulo,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: EstilosApp.textDark,
                  ),
                ),
                if (evento.detalhes != null)
                  Text(
                    evento.detalhes!,
                    style: const TextStyle(
                      fontSize: 13,
                      color: EstilosApp.textoSecundario,
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: "Remover evento",
            icon: const Icon(Icons.delete_outline, size: 20),
            onPressed: () => _remover(evento),
          ),
        ],
      ),
    );
  }
}

class _NovoEvento {
  final String titulo;
  final DateTime data;
  final String? detalhes;

  const _NovoEvento(this.titulo, this.data, this.detalhes);
}

class _DialogoEvento extends StatefulWidget {
  final DateTime dataInicial;

  const _DialogoEvento({required this.dataInicial});

  @override
  State<_DialogoEvento> createState() => _DialogoEventoState();
}

class _DialogoEventoState extends State<_DialogoEvento> {
  final _formulario = GlobalKey<FormState>();
  final _titulo = TextEditingController();
  final _detalhes = TextEditingController();
  late DateTime _data = DateUtils.dateOnly(widget.dataInicial);

  @override
  void dispose() {
    _titulo.dispose();
    _detalhes.dispose();
    super.dispose();
  }

  Future<void> _escolherData() async {
    final escolhida = await showDatePicker(
      context: context,
      initialDate: _data,
      // Abre em qualquer mês que estiver na tela
      firstDate: DateTime(_data.year - 1),
      lastDate: DateTime(_data.year + 3, 12, 31),
    );
    if (escolhida != null) setState(() => _data = escolhida);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Novo evento"),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formulario,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _titulo,
                maxLength: 120,
                decoration: const InputDecoration(labelText: "Título"),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? "Informe o título" : null,
              ),
              TextFormField(
                controller: _detalhes,
                maxLength: 200,
                decoration: const InputDecoration(
                  labelText: "Horário e local (opcional)",
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _escolherData,
                icon: const Icon(Icons.calendar_today_outlined, size: 18),
                label: Text(formatarData(_data)),
              ),
            ],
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
            final detalhes = _detalhes.text.trim();
            Navigator.pop(
              context,
              _NovoEvento(
                _titulo.text.trim(),
                _data,
                detalhes.isEmpty ? null : detalhes,
              ),
            );
          },
          child: const Text("Salvar"),
        ),
      ],
    );
  }
}
