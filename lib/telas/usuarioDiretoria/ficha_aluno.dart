import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/api/api_ia.dart';
import 'package:sistema_tcc_final/service/Model/aluno/aluno.dart';
import 'package:sistema_tcc_final/service/consultas_alunos.dart';
import 'package:sistema_tcc_final/service/escola.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';
import 'package:sistema_tcc_final/service/texto.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

// ============================================================================
// FICHA DO ALUNO (gestão)
// ============================================================================
// Reúne o motivo do risco, o que a escola já fez, como o risco mudou com o tempo,
// as ocorrências, as disciplinas que o aluno cursa e os dados pessoais. Cada aba só busca o seu conteúdo quando é
// aberta. Janela no desktop e na web, tela cheia no celular.

/// Abre a ficha. Devolve true se algo mudou e a lista precisa atualizar o aluno.
Future<bool> abrirFichaAluno(
  BuildContext context, {
  required Aluno aluno,
  required FonteAlunos fonte,
  bool usarApi = true,
}) async {
  var mudou = false;
  final tela = MediaQuery.sizeOf(context);
  final ficha = FichaAluno(
    aluno: aluno,
    fonte: fonte,
    usarApi: usarApi,
    aoMudar: () => mudou = true,
  );
  await showDialog<void>(
    context: context,
    builder: (_) => tela.width < 700
        ? Dialog.fullscreen(child: ficha)
        : Dialog(
            clipBehavior: Clip.antiAlias,
            child: SizedBox(
              width: 760,
              height: math.min(680, tela.height - 80),
              child: ficha,
            ),
          ),
  );
  return mudou;
}

class FichaAluno extends StatefulWidget {
  final Aluno aluno;
  final FonteAlunos fonte;
  final bool usarApi;
  final VoidCallback aoMudar;

  const FichaAluno({
    super.key,
    required this.aluno,
    required this.fonte,
    required this.aoMudar,
    this.usarApi = true,
  });

  @override
  State<FichaAluno> createState() => _FichaAlunoState();
}

class _FichaAlunoState extends State<FichaAluno> {
  late Aluno _aluno = widget.aluno;
  bool _recalculando = false;

  String get _id => widget.aluno.id!;

  Future<void> _recalcular(BuildContext contexto) async {
    final mensageiro = ScaffoldMessenger.of(contexto);
    setState(() => _recalculando = true);
    final resultado = await ApiIA.recalcularRiscoAluno(_id);
    final novo = await widget.fonte.buscarAluno(_id);
    if (!mounted) return;
    setState(() {
      _recalculando = false;
      if (novo != null) _aluno = novo;
    });
    widget.aoMudar();
    mensageiro.showSnackBar(
      SnackBar(
        content: Text(
          resultado == null
              ? 'Não foi possível recalcular: ${ApiIA.ultimoErro}'
              : 'Risco atual: ${resultado.classificacao}.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Mensageiro próprio: os avisos aparecem na ficha, e não atrás dela
    return ScaffoldMessenger(
      child: Scaffold(
        backgroundColor: Colors.white,
        body: DefaultTabController(
          length: 6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _aluno.getNomeCompleto,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: EstilosApp.textDark,
                            ),
                          ),
                          Text(
                            "Matrícula ${_aluno.getMatricula} · ${_aluno.turma} · ${_aluno.statusMatricula}",
                            style: const TextStyle(
                              fontSize: 13,
                              color: EstilosApp.textoSecundario,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: "Fechar",
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              const TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: [
                  Tab(text: "Risco"),
                  Tab(text: "Intervenções"),
                  Tab(text: "Histórico"),
                  Tab(text: "Ocorrências"),
                  Tab(text: "Disciplinas"),
                  Tab(text: "Dados"),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _AbaRisco(
                      aluno: _aluno,
                      fonte: widget.fonte,
                      usarApi: widget.usarApi,
                      recalculando: _recalculando,
                      aoRecalcular: _recalcular,
                    ),
                    _AbaIntervencoes(
                      aluno: _aluno,
                      fonte: widget.fonte,
                      aoMudar: widget.aoMudar,
                    ),
                    _AbaHistorico(id: _id, fonte: widget.fonte),
                    _AbaOcorrencias(id: _id, fonte: widget.fonte),
                    _AbaDisciplinas(
                      aluno: _aluno,
                      fonte: widget.fonte,
                      aoSalvar: (disciplinas) {
                        setState(() => _aluno.disciplinas = disciplinas);
                        widget.aoMudar();
                      },
                    ),
                    _AbaDados(id: _id, fonte: widget.fonte),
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

// ---------------------------------------------------------------------------
// Peças comuns das abas
// ---------------------------------------------------------------------------
const _margemAba = EdgeInsets.all(20);
const _estiloSecao = TextStyle(
  fontWeight: FontWeight.bold,
  color: EstilosApp.textDark,
);
const _estiloDiscreto = TextStyle(
  fontSize: 12,
  color: EstilosApp.textoSecundario,
);

/// Busca os dados ao aparecer e mostra carregando, erro ou o conteúdo.
class _Carga<T> extends StatefulWidget {
  final Future<T> Function() carregar;
  final Widget Function(BuildContext, T, VoidCallback recarregar) construir;

  const _Carga({required this.carregar, required this.construir});

  @override
  State<_Carga<T>> createState() => _CargaState<T>();
}

class _CargaState<T> extends State<_Carga<T>> {
  late Future<T> _futuro = widget.carregar();

  void _recarregar() {
    final futuro = widget.carregar();
    setState(() {
      _futuro = futuro;
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: _futuro,
      builder: (context, estado) {
        if (estado.connectionState != ConnectionState.done) {
          return const Center(
            child: CircularProgressIndicator(color: EstilosApp.primary),
          );
        }
        if (estado.hasError) {
          final indice = '${estado.error}'.contains('failed-precondition');
          return Center(
            child: Padding(
              padding: _margemAba,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    indice
                        ? "O banco ainda está criando o índice desta consulta. Tente de novo em alguns minutos."
                        : "Não foi possível carregar: ${estado.error}",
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
          );
        }
        return widget.construir(context, estado.data as T, _recarregar);
      },
    );
  }
}

class _Vazio extends StatelessWidget {
  final String texto;

  const _Vazio(this.texto);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Center(
        child: Text(
          texto,
          textAlign: TextAlign.center,
          style: const TextStyle(color: EstilosApp.textoSecundario),
        ),
      ),
    );
  }
}

class _Cartao extends StatelessWidget {
  final Widget child;

  const _Cartao({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: EstilosApp.border),
      ),
      child: child,
    );
  }
}

// ---------------------------------------------------------------------------
// Aba: motivo do risco
// ---------------------------------------------------------------------------
class _AbaRisco extends StatelessWidget {
  final Aluno aluno;
  final FonteAlunos fonte;
  final bool usarApi;
  final bool recalculando;
  final Future<void> Function(BuildContext) aoRecalcular;

  const _AbaRisco({
    required this.aluno,
    required this.fonte,
    required this.usarApi,
    required this.recalculando,
    required this.aoRecalcular,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: _margemAba,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: EtiquetaRisco(
            nivel: aluno.nivelRisco,
            risco: aluno.getRiscoEvasao,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          "Frequência ${formatarPercentual(aluno.getFrequencia)} "
          "(${aluno.aulasRegistradas} aulas, ${aluno.getFaltas} faltas) · "
          "Média ${formatarNota(aluno.mediaGeral)}",
        ),
        const SizedBox(height: 6),
        _Carga<DadosPrivados?>(
          carregar: () => fonte.buscarDadosPrivados(aluno.id!),
          construir: (_, dados, _) {
            // aluno.faixaRenda: cadastro antigo, ainda não migrado para `privado`
            final faixa = FaixaRenda.de(dados?.faixaRenda ?? aluno.faixaRenda);
            return Text(
              faixa == null
                  ? "Renda não informada: o cálculo considerou a distribuição de renda da base."
                  : "Renda familiar: ${faixa.descricao}.",
            );
          },
        ),
        const SizedBox(height: 16),
        if (aluno.motivoRisco != null) ...[
          Text(aluno.motivoRisco!),
          const SizedBox(height: 16),
        ],
        if (aluno.fatoresRisco.isNotEmpty) ...[
          const Text("Fatores de atenção", style: _estiloSecao),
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
          const Text("Perfil aprendido pela IA", style: _estiloSecao),
          const SizedBox(height: 6),
          Text(aluno.perfilRisco!),
          const SizedBox(height: 12),
        ],
        Text(
          "Atualizado em ${formatarDataHora(aluno.riscoAtualizadoEm)} · modelo ${aluno.versaoModelo ?? '—'}",
          style: _estiloDiscreto,
        ),
        const SizedBox(height: 8),
        const Text(
          "O risco é um apoio à decisão: confirme com a equipe pedagógica antes de agir.",
          style: _estiloDiscreto,
        ),
        if (usarApi) ...[
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: recalculando ? null : () => aoRecalcular(context),
              icon: const Icon(Icons.refresh),
              label: Text(
                recalculando ? "Recalculando..." : "Recalcular agora",
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Aba: o que a escola fez
// ---------------------------------------------------------------------------
class _AbaIntervencoes extends StatelessWidget {
  final Aluno aluno;
  final FonteAlunos fonte;
  final VoidCallback aoMudar;

  const _AbaIntervencoes({
    required this.aluno,
    required this.fonte,
    required this.aoMudar,
  });

  Future<void> _salvar(
    BuildContext context,
    VoidCallback recarregar,
    Future<void> Function() acao,
  ) async {
    final mensageiro = ScaffoldMessenger.of(context);
    try {
      await acao();
      aoMudar();
      recarregar();
    } catch (e) {
      mensageiro.showSnackBar(
        SnackBar(
          content: Text("Não foi possível salvar: $e"),
          backgroundColor: EstilosApp.perigo,
        ),
      );
    }
  }

  Future<void> _registrar(BuildContext context, VoidCallback recarregar) async {
    final nova = await showDialog<_TextoDoDialogo>(
      context: context,
      builder: (_) => const _DialogoIntervencao(
        titulo: "Registrar intervenção",
        rotulo: "O que foi feito ou combinado",
        acao: "Registrar",
        tipos: tiposDeIntervencao,
      ),
    );
    if (nova == null || !context.mounted) return;
    await _salvar(
      context,
      recarregar,
      () => fonte.registrarIntervencao(
        aluno.id!,
        tipo: nova.tipo!,
        descricao: nova.texto,
        riscoNaEpoca: aluno.nivelRisco.rotulo,
      ),
    );
  }

  Future<void> _concluir(
    BuildContext context,
    Intervencao intervencao,
    VoidCallback recarregar,
  ) async {
    final resposta = await showDialog<_TextoDoDialogo>(
      context: context,
      builder: (_) => const _DialogoIntervencao(
        titulo: "Registrar resultado",
        rotulo: "Qual foi o resultado",
        acao: "Concluir",
      ),
    );
    if (resposta == null || !context.mounted) return;
    await _salvar(
      context,
      recarregar,
      () =>
          fonte.concluirIntervencao(aluno.id!, intervencao.id, resposta.texto),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _Carga<List<Intervencao>>(
      carregar: () => fonte.listarIntervencoes(aluno.id!),
      construir: (context, lista, recarregar) => ListView(
        padding: _margemAba,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: ElevatedButton.icon(
              onPressed: () => _registrar(context, recarregar),
              icon: const Icon(Icons.add),
              label: const Text("Registrar intervenção"),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "Aluno com intervenção registrada não entra no treino da IA, tenha concluído "
            "ou evadido: o desfecho pode ter sido influenciado pela ação da escola.",
            style: _estiloDiscreto,
          ),
          const SizedBox(height: 16),
          if (lista.isEmpty)
            const _Vazio("Nenhuma intervenção registrada para este aluno.")
          else
            for (final item in lista)
              _CartaoIntervencao(
                intervencao: item,
                aoConcluir: () => _concluir(context, item, recarregar),
              ),
        ],
      ),
    );
  }
}

class _CartaoIntervencao extends StatelessWidget {
  final Intervencao intervencao;
  final VoidCallback aoConcluir;

  const _CartaoIntervencao({
    required this.intervencao,
    required this.aoConcluir,
  });

  @override
  Widget build(BuildContext context) {
    return _Cartao(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(intervencao.tipo, style: _estiloSecao),
          const SizedBox(height: 2),
          Text(
            [
              formatarData(intervencao.data),
              intervencao.responsavelNome,
              if (intervencao.riscoNaEpoca != null)
                "risco na época: ${intervencao.riscoNaEpoca}",
            ].join(" · "),
            style: _estiloDiscreto,
          ),
          const SizedBox(height: 8),
          Text(intervencao.descricao),
          const SizedBox(height: 8),
          if (intervencao.aberta)
            Wrap(
              spacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  Intervencao.emAndamento,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: EstilosApp.avisoTexto,
                  ),
                ),
                TextButton(
                  onPressed: aoConcluir,
                  child: const Text("Registrar resultado"),
                ),
              ],
            )
          else
            Text(
              "Resultado (${formatarData(intervencao.concluidaEm)}): ${intervencao.resultado ?? '—'}",
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
        ],
      ),
    );
  }
}

class _TextoDoDialogo {
  final String? tipo;
  final String texto;

  const _TextoDoDialogo(this.tipo, this.texto);
}

class _DialogoIntervencao extends StatefulWidget {
  final String titulo;
  final String rotulo;
  final String acao;
  final List<String>? tipos;

  const _DialogoIntervencao({
    required this.titulo,
    required this.rotulo,
    required this.acao,
    this.tipos,
  });

  @override
  State<_DialogoIntervencao> createState() => _DialogoIntervencaoState();
}

class _DialogoIntervencaoState extends State<_DialogoIntervencao> {
  final _formulario = GlobalKey<FormState>();
  final _texto = TextEditingController();
  late String? _tipo = widget.tipos?.first;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.titulo),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _formulario,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.tipos != null) ...[
                DropdownButtonFormField<String>(
                  value: _tipo,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: "Tipo"),
                  items: widget.tipos!
                      .map(
                        (t) => DropdownMenuItem(
                          value: t,
                          child: Text(t, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _tipo = v),
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _texto,
                minLines: 2,
                maxLines: 5,
                maxLength: 1000,
                decoration: InputDecoration(labelText: widget.rotulo),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? "Descreva em poucas palavras"
                    : null,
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
            Navigator.pop(context, _TextoDoDialogo(_tipo, _texto.text.trim()));
          },
          child: Text(widget.acao),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Aba: como o risco mudou
// ---------------------------------------------------------------------------
class _AbaHistorico extends StatelessWidget {
  final String id;
  final FonteAlunos fonte;

  const _AbaHistorico({required this.id, required this.fonte});

  @override
  Widget build(BuildContext context) {
    return _Carga<List<RegistroHistorico>>(
      carregar: () => fonte.listarHistoricoRisco(id),
      construir: (_, lista, _) => ListView(
        padding: _margemAba,
        children: [
          const Text(
            "Cada linha é uma mudança de nível de risco, com os valores usados no cálculo.",
            style: _estiloDiscreto,
          ),
          const SizedBox(height: 16),
          if (lista.isEmpty)
            const _Vazio("O nível de risco deste aluno ainda não mudou.")
          else
            for (final item in lista)
              _Cartao(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      NivelRisco.de(item.para).icone,
                      color: NivelRisco.de(item.para).cor,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "${item.de ?? 'Sem registro'} → ${item.para}",
                            style: _estiloSecao,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            formatarDataHora(item.em),
                            style: _estiloDiscreto,
                          ),
                          if (item.frequencia != null || item.notaMedia != null)
                            Text(
                              "Frequência ${formatarPercentual(item.frequencia)} · "
                              "Média ${formatarNota(item.notaMedia)}",
                            ),
                          if (item.versaoModelo != null)
                            Text(
                              "Modelo ${item.versaoModelo}",
                              style: _estiloDiscreto,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Aba: ocorrências registradas pelos professores
// ---------------------------------------------------------------------------
class _AbaOcorrencias extends StatelessWidget {
  final String id;
  final FonteAlunos fonte;

  const _AbaOcorrencias({required this.id, required this.fonte});

  @override
  Widget build(BuildContext context) {
    return _Carga<List<RegistroOcorrencia>>(
      carregar: () => fonte.listarOcorrencias(id),
      construir: (_, lista, _) => ListView(
        padding: _margemAba,
        children: [
          if (lista.isEmpty)
            const _Vazio("Nenhuma ocorrência registrada para este aluno.")
          else
            for (final item in lista)
              _Cartao(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.tipo, style: _estiloSecao),
                    Text(formatarData(item.data), style: _estiloDiscreto),
                    if (item.descricao.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(item.descricao),
                    ],
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Aba: dados pessoais (subcoleção privada, que professores não leem)
// ---------------------------------------------------------------------------
class _AbaDados extends StatelessWidget {
  final String id;
  final FonteAlunos fonte;

  const _AbaDados({required this.id, required this.fonte});

  @override
  Widget build(BuildContext context) {
    Widget linha(String rotulo, String? valor) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(rotulo, style: _estiloDiscreto),
          SelectableText(valor ?? 'Não informado'),
        ],
      ),
    );
    return _Carga<DadosPrivados?>(
      carregar: () => fonte.buscarDadosPrivados(id),
      construir: (_, dados, _) => ListView(
        padding: _margemAba,
        children: [
          const Text(
            "Visível só para a gestão e para o próprio aluno.",
            style: _estiloDiscreto,
          ),
          const SizedBox(height: 16),
          if (dados == null)
            const _Vazio("Sem dados pessoais cadastrados para este aluno.")
          else ...[
            linha("Responsável", dados.nomeResponsavel),
            linha("Telefone do responsável", dados.telefoneResponsavel),
            linha("Telefone do aluno", dados.telefone),
            linha("E-mail de acesso", dados.email),
            linha("Data de nascimento", dados.dataNascimento),
            linha("CPF", dados.cpf),
            linha(
              "Faixa de renda familiar",
              FaixaRenda.de(dados.faixaRenda)?.descricao,
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Aba: disciplinas que o aluno cursa
// ---------------------------------------------------------------------------
// O aluno só entra na chamada, no lançamento de notas e nas atividades das
// disciplinas marcadas. Quem sai de uma disciplina não perde as notas já
// lançadas: elas continuam no boletim ("Encerrada") e na média geral.
class _AbaDisciplinas extends StatelessWidget {
  final Aluno aluno;
  final FonteAlunos fonte;
  final ValueChanged<List<String>> aoSalvar;

  const _AbaDisciplinas({
    required this.aluno,
    required this.fonte,
    required this.aoSalvar,
  });

  @override
  Widget build(BuildContext context) {
    return _Carga<Set<String>>(
      carregar: () => fonte.disciplinasComNota(aluno.id!),
      construir: (_, comNota, _) => _EditorDisciplinas(
        // Depois de salvar, o editor recomeça a partir das disciplinas novas
        key: ValueKey(aluno.disciplinas.join('|')),
        aluno: aluno,
        fonte: fonte,
        comNota: comNota,
        aoSalvar: aoSalvar,
      ),
    );
  }
}

class _EditorDisciplinas extends StatefulWidget {
  final Aluno aluno;
  final FonteAlunos fonte;
  final Set<String> comNota;
  final ValueChanged<List<String>> aoSalvar;

  const _EditorDisciplinas({
    super.key,
    required this.aluno,
    required this.fonte,
    required this.comNota,
    required this.aoSalvar,
  });

  @override
  State<_EditorDisciplinas> createState() => _EditorDisciplinasState();
}

class _EditorDisciplinasState extends State<_EditorDisciplinas> {
  late final Set<String> _marcadas = widget.aluno.disciplinas.toSet();
  bool _salvando = false;

  Set<String> get _atuais => widget.aluno.disciplinas.toSet();

  bool get _mudou =>
      _marcadas.length != _atuais.length || !_marcadas.containsAll(_atuais);

  static String _emLista(Iterable<String> itens) {
    final lista = ordenarDisciplinas(itens);
    if (lista.length == 1) return lista.single;
    return '${lista.sublist(0, lista.length - 1).join(', ')} e ${lista.last}';
  }

  String? _legenda(String disciplina) {
    final cursa = _atuais.contains(disciplina);
    final marcada = _marcadas.contains(disciplina);
    final temNota = widget.comNota.contains(disciplina);
    if (marcada && !cursa) return "Entra ao salvar";
    if (!marcada && cursa) {
      return temNota
          ? "Sai ao salvar; as notas ficam no boletim"
          : "Sai ao salvar";
    }
    if (!marcada && temNota) return "Encerrada: as notas ficam no boletim";
    return null;
  }

  Future<void> _salvar(BuildContext contexto) async {
    final mensageiro = ScaffoldMessenger.of(contexto);
    final novas = ordenarDisciplinas(_marcadas);
    setState(() => _salvando = true);
    try {
      await widget.fonte.atualizarDisciplinasAluno(widget.aluno.id!, novas);
      if (!mounted) return;
      widget.aoSalvar(novas);
      mensageiro.showSnackBar(
        const SnackBar(content: Text('Disciplinas atualizadas.')),
      );
    } catch (erro) {
      if (!mounted) return;
      setState(() => _salvando = false);
      mensageiro.showSnackBar(
        SnackBar(content: Text('Não foi possível salvar: $erro')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final opcoes = ordenarDisciplinas({
      ...disciplinasDaEscola,
      ..._atuais,
      ...widget.comNota,
    });
    final saemComNota = _atuais
        .difference(_marcadas)
        .intersection(widget.comNota);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: _margemAba,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  "Disciplinas que o aluno cursa. Ele só aparece na chamada, no "
                  "lançamento de notas e nas atividades das disciplinas marcadas.",
                  style: _estiloDiscreto,
                ),
                const SizedBox(height: 8),
                for (final disciplina in opcoes)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _marcadas.contains(disciplina),
                    title: Text(disciplina),
                    subtitle: _legenda(disciplina) == null
                        ? null
                        : Text(_legenda(disciplina)!, style: _estiloDiscreto),
                    onChanged: _salvando
                        ? null
                        : (marcada) => setState(
                            () => marcada == true
                                ? _marcadas.add(disciplina)
                                : _marcadas.remove(disciplina),
                          ),
                  ),
              ],
            ),
          ),
        ),
        // Rodapé fixo: com as 12 disciplinas do ensino médio a lista passa da
        // altura da tela, e o aviso e o botão de salvar continuam à vista.
        DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: EstilosApp.border)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_marcadas.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text(
                      "Marque pelo menos uma disciplina.",
                      style: TextStyle(fontSize: 12, color: EstilosApp.perigo),
                    ),
                  ),
                if (saemComNota.isNotEmpty)
                  _Cartao(
                    child: Text(
                      "As notas já lançadas em ${_emLista(saemComNota)} "
                      "continuam no boletim, como “Encerrada”, e contam na "
                      "média geral.",
                    ),
                  ),
                ElevatedButton.icon(
                  onPressed: !_mudou || _marcadas.isEmpty || _salvando
                      ? null
                      : () => _salvar(context),
                  icon: _salvando
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: const Text("Salvar disciplinas"),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
