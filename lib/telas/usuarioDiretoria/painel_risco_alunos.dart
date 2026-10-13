import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/api/api_ia.dart';
import 'package:sistema_tcc_final/service/Model/DataBase/bancoDados.dart';
import 'package:sistema_tcc_final/service/Model/aluno/aluno.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

// ============================================================================
// ALUNOS E RISCO DE EVASÃO (núcleo do Sistema de Apoio à Decisão)
// ============================================================================
// Lista priorizada pelo risco calculado pela IA, com o motivo de cada caso.
// A IA apoia a decisão; quem decide e age é a equipe pedagógica.
class PainelRiscoAlunos extends StatefulWidget {
  final BancoDados bancoDados;

  const PainelRiscoAlunos({super.key, required this.bancoDados});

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

  List<Aluno> _alunos = [];
  bool _carregando = true;
  bool _processando = false;
  String _turma = 'Todas';
  NivelRisco? _nivel; // null = todos
  bool _incluirInativos = false;
  String _busca = '';
  Map<String, dynamic>? _infoModelo;

  @override
  void initState() {
    super.initState();
    _carregar();
    _carregarInfoModelo();
  }

  Future<void> _carregar({bool forcar = false}) async {
    setState(() => _carregando = true);
    final alunos = await widget.bancoDados.listarAlunos(
      forcarAtualizacao: forcar,
    );
    if (!mounted) return;
    setState(() {
      _alunos = alunos;
      _carregando = false;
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

  List<Aluno> get _visiveis {
    final termo = _busca.trim().toLowerCase();
    final lista = _alunos.where((a) {
      if (!_incluirInativos && !a.estaAtivo) return false;
      if (_turma != 'Todas' && a.turma != _turma) return false;
      if (_nivel != null && a.nivelRisco != _nivel) return false;
      return termo.isEmpty ||
          a.getNomeCompleto.toLowerCase().contains(termo) ||
          a.getMatricula.toString().contains(termo);
    }).toList();
    lista.sort((a, b) {
      final porNivel = _ordemNivel
          .indexOf(a.nivelRisco)
          .compareTo(_ordemNivel.indexOf(b.nivelRisco));
      if (porNivel != 0) return porNivel;
      final porRisco = (b.getRiscoEvasao ?? -1).compareTo(
        a.getRiscoEvasao ?? -1,
      );
      if (porRisco != 0) return porRisco;
      return a.getNomeCompleto.compareTo(b.getNomeCompleto);
    });
    return lista;
  }

  // ---------------- ações ----------------
  Future<void> _recalcularTodos() async {
    setState(() => _processando = true);
    final resumo = await ApiIA.recalcularRiscos();
    _avisar(
      resumo == null
          ? 'Não foi possível recalcular: ${ApiIA.ultimoErro}'
          : 'Risco recalculado para ${resumo['processados']} aluno(s).',
      erro: resumo == null,
    );
    await _carregar(forcar: true);
    if (mounted) setState(() => _processando = false);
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

    setState(() => _processando = true);
    final iniciado = await ApiIA.retreinarModelo();
    if (iniciado == null) {
      _avisar('Não foi possível iniciar: ${ApiIA.ultimoErro}', erro: true);
      if (mounted) setState(() => _processando = false);
      return;
    }

    // O re-treino roda em segundo plano na API: acompanha até terminar
    Map<String, dynamic>? retreino;
    for (var tentativa = 0; tentativa < 60; tentativa++) {
      await Future.delayed(const Duration(seconds: 3));
      final info = await ApiIA.infoModelo();
      retreino = info?['retreino'] as Map<String, dynamic>?;
      if (retreino != null && retreino['estado'] != 'executando') {
        if (mounted) setState(() => _infoModelo = info);
        break;
      }
    }
    if (mounted) setState(() => _processando = false);
    if (!mounted) return;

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
      await widget.bancoDados.atualizarSituacaoAluno(aluno.id!, novo);
      final resposta = await ApiIA.registrarDesfecho(aluno.id!);
      _avisar(
        resposta == null
            ? 'Situação salva. A IA será atualizada quando a API responder (${ApiIA.ultimoErro}).'
            : 'Situação salva. ${resposta['mensagem'] ?? ''}',
      );
    } catch (e) {
      _avisar('Erro ao salvar a situação: $e', erro: true);
    }
    await _carregar(forcar: true);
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
          : 'Risco atualizado: ${resultado.classificacao}.',
      erro: resultado == null,
    );
    await _carregar(forcar: true);
    if (mounted) setState(() => _processando = false);
  }

  // ---------------- interface ----------------
  @override
  Widget build(BuildContext context) {
    if (_carregando && _alunos.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: EstilosApp.primary),
      );
    }
    final ativos = _alunos.where((a) => a.estaAtivo).toList();
    final turmas = [
      'Todas',
      ...{for (final a in _alunos) a.turma}.toList()..sort(),
    ];
    final visiveis = _visiveis;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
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
              Wrap(
                spacing: 12,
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
          ],
          if (_infoModelo != null) ...[
            const SizedBox(height: 12),
            Text(
              _descricaoModelo(_infoModelo!),
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
          const SizedBox(height: 20),

          // Resumo por nível (clicável para filtrar)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final nivel in _ordemNivel)
                FilterChip(
                  selected: _nivel == nivel,
                  avatar: Icon(nivel.icone, color: nivel.cor, size: 18),
                  label: Text(
                    "${nivel.rotulo}: ${ativos.where((a) => a.nivelRisco == nivel).length}",
                  ),
                  onSelected: (marcado) =>
                      setState(() => _nivel = marcado ? nivel : null),
                ),
            ],
          ),
          const SizedBox(height: 16),

          Wrap(
            spacing: 16,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 280,
                child: TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: "Buscar por nome ou matrícula",
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _busca = v),
                ),
              ),
              DropdownButton<String>(
                value: turmas.contains(_turma) ? _turma : 'Todas',
                items: turmas
                    .map(
                      (t) => DropdownMenuItem(
                        value: t,
                        child: Text(t == 'Todas' ? 'Todas as turmas' : t),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _turma = v ?? 'Todas'),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Checkbox(
                    value: _incluirInativos,
                    onChanged: (v) =>
                        setState(() => _incluirInativos = v ?? false),
                  ),
                  const Text("Mostrar evadidos, concluídos e transferidos"),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: EstilosApp.border),
            ),
            child: visiveis.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(
                      child: Text(
                        "Nenhum aluno encontrado com esses filtros.",
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowColor: WidgetStateProperty.all(
                        const Color(0xFFF8FAFC),
                      ),
                      columns: const [
                        DataColumn(
                          label: Text(
                            "Aluno",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        DataColumn(
                          label: Text(
                            "Turma",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        DataColumn(
                          numeric: true,
                          label: Text(
                            "Frequência",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        DataColumn(
                          numeric: true,
                          label: Text(
                            "Média",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        DataColumn(
                          label: Text(
                            "Risco (IA)",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        DataColumn(
                          label: Text(
                            "Situação",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        DataColumn(
                          label: Text(
                            "Ações",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                      rows: visiveis.map((aluno) {
                        return DataRow(
                          cells: [
                            DataCell(
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    aluno.getNomeCompleto,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w500,
                                    ),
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
                            DataCell(Text(aluno.turma)),
                            DataCell(
                              Text(formatarPercentual(aluno.getFrequencia)),
                            ),
                            DataCell(Text(formatarNota(aluno.mediaGeral))),
                            DataCell(
                              EtiquetaRisco(
                                nivel: aluno.nivelRisco,
                                risco: aluno.getRiscoEvasao,
                              ),
                              onTap: () => _mostrarDetalhes(aluno),
                            ),
                            DataCell(Text(aluno.statusMatricula)),
                            DataCell(
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: "Ver motivo do risco",
                                    icon: const Icon(Icons.info_outline),
                                    onPressed: _processando
                                        ? null
                                        : () => _mostrarDetalhes(aluno),
                                  ),
                                  IconButton(
                                    tooltip: "Alterar situação",
                                    icon: const Icon(Icons.edit_note),
                                    onPressed: _processando
                                        ? null
                                        : () => _alterarSituacao(aluno),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
          ),
        ],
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
