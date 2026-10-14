import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

// IMPORTS DO SEU PROJETO
import 'package:sistema_tcc_final/service/Model/DataBase/bancoDados.dart';
import 'package:sistema_tcc_final/service/Model/diretoria/diretoria.dart';

import 'package:sistema_tcc_final/service/risco_evasao.dart';
import 'package:sistema_tcc_final/telas/tela_login.dart';
import 'package:sistema_tcc_final/telas/usuarioDiretoria/painel_risco_alunos.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';
import 'package:sistema_tcc_final/widgets/buttons/bortaoSair.dart';
import 'package:sistema_tcc_final/widgets/navegador_telas.dart';

// ============================================================================
// 1. ESTRUTURA PRINCIPAL (Menu Lateral e TopBar)
// ============================================================================
class TelaDiretoriaPrincipal extends StatefulWidget {
  const TelaDiretoriaPrincipal({super.key});

  @override
  State<TelaDiretoriaPrincipal> createState() => _TelaDiretoriaPrincipalState();
}

class _TelaDiretoriaPrincipalState extends State<TelaDiretoriaPrincipal> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final String _uidLogado = FirebaseAuth.instance.currentUser!.uid;
  final BancoDados _bancoDados = BancoDados();

  int _abaSelecionada = 0;
  bool _isSidebarExpanded = true;

  final List<String> _secoes = [
    'visao-geral',
    'alunos',
    'professores',
    'calendario',
  ];

  @override
  Widget build(BuildContext context) {
    final larguraTela = MediaQuery.of(context).size.width;
    final bool isDesktop = larguraTela > 800;

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection(BancoDados.colecaoFuncionarios)
          .doc(_uidLogado)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: EstilosApp.background,
            body: Center(
              child: CircularProgressIndicator(color: EstilosApp.primary),
            ),
          );
        }

        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const Scaffold(
            body: Center(
              child: Text("Erro: Perfil da diretoria não encontrado."),
            ),
          );
        }

        Diretoria diretorLogado;
        try {
          final data = snapshot.data!.data() as Map<String, dynamic>?;
          if (data == null) {
            return const Scaffold(
              body: Center(child: Text("Documento vazio no Firestore.")),
            );
          }
          diretorLogado = Diretoria.fromMap(data, snapshot.data!.id);
        } catch (e) {
          return Scaffold(
            body: Center(
              child: Text(
                "Erro no Model Diretoria.fromMap:\n$e",
                style: const TextStyle(color: Colors.red, fontSize: 16),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: EstilosApp.background,
          drawer: isDesktop
              ? null
              : Drawer(
                  child: _construirSidebar(isMobile: true, dir: diretorLogado),
                ),
          body: Row(
            children: [
              if (isDesktop)
                _construirSidebar(isMobile: false, dir: diretorLogado),
              Expanded(
                child: Column(
                  children: [
                    _construirTopBar(isDesktop: isDesktop, dir: diretorLogado),
                    Expanded(
                      child: TelaDiretoria(
                        activeSection: _secoes[_abaSelecionada],
                        bancoDados: _bancoDados,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _construirSidebar({required bool isMobile, required Diretoria dir}) {
    final bool expandido = isMobile ? true : _isSidebarExpanded;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      width: expandido ? 260 : 80,
      color: const Color(0xFF1E293B),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              vertical: 24.0,
              horizontal: 16.0,
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      color: Color(0xFF3B82F6),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.admin_panel_settings,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  if (expandido) ...[
                    const SizedBox(width: 12),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Sistema Escolar",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          "Painel Diretoria",
                          style: TextStyle(color: Colors.white70, fontSize: 14),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          _construirItemMenu(
            icone: Icons.dashboard_outlined,
            titulo: "Visão Geral",
            index: 0,
            isMobile: isMobile,
          ),
          _construirItemMenu(
            icone: Icons.school_outlined,
            titulo: "Alunos",
            index: 1,
            isMobile: isMobile,
          ),
          _construirItemMenu(
            icone: Icons.people_outline,
            titulo: "Professores",
            index: 2,
            isMobile: isMobile,
          ),
          _construirItemMenu(
            icone: Icons.calendar_month_outlined,
            titulo: "Calendário",
            index: 3,
            isMobile: isMobile,
          ),

          const Spacer(),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white.withAlpha(13)),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              child: expandido
                  ? _infoUsuarioExpandida(dir)
                  : _infoUsuarioRecolhida(dir),
            ),
          ),
        ],
      ),
    );
  }

  Widget _construirItemMenu({
    required IconData icone,
    required String titulo,
    required int index,
    required bool isMobile,
  }) {
    final bool selecionado = _abaSelecionada == index;
    final bool expandido = isMobile ? true : _isSidebarExpanded;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
      child: Tooltip(
        message: expandido ? "" : titulo,
        child: Material(
          color: selecionado ? const Color(0xFF3B82F6) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: () {
              setState(() => _abaSelecionada = index);
              if (isMobile) Navigator.pop(context);
            },
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 14.0,
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const NeverScrollableScrollPhysics(),
                child: Row(
                  children: [
                    Icon(icone, color: Colors.white, size: 24),
                    if (expandido) ...[
                      const SizedBox(width: 12),
                      Text(
                        titulo,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoUsuarioExpandida(Diretoria dir) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Diretor(a)",
          style: TextStyle(color: Colors.white54, fontSize: 12),
        ),
        const SizedBox(height: 4),
        Text(
          dir.nome ?? 'Sem nome',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          dir.email ?? '',
          style: const TextStyle(color: Colors.white70, fontSize: 13),
        ),
        const SizedBox(height: 16),
        SizedBox(width: 228, child: BotaoSair1()),
      ],
    );
  }

  Widget _infoUsuarioRecolhida(Diretoria dir) {
    return Column(
      children: [
        CircleAvatar(
          backgroundColor: const Color(0xFF3B82F6),
          child: Text(
            dir.nome?.isNotEmpty == true ? dir.nome![0].toUpperCase() : "D",
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 16),
        IconButton(
          onPressed: () =>
              NavegadorTelas().navegarSemRetorno(context, const TelaLogin()),
          icon: const Icon(Icons.exit_to_app, color: Colors.redAccent),
        ),
      ],
    );
  }

  Widget _construirTopBar({required bool isDesktop, required Diretoria dir}) {
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: EstilosApp.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Material(
            color: Colors.white,
            child: IconButton(
              icon: const Icon(Icons.menu, color: Color(0xFF1E293B)),
              onPressed: () {
                if (isDesktop) {
                  setState(() => _isSidebarExpanded = !_isSidebarExpanded);
                } else {
                  _scaffoldKey.currentState?.openDrawer();
                }
              },
            ),
          ),
          Text(
            [
              "Visão Geral do Sistema",
              "Gerenciamento de Alunos",
              "Gerenciamento de Professores",
              "Calendário Escolar",
            ][_abaSelecionada],
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: EstilosApp.textDark,
            ),
          ),
          Row(
            children: [
              if (isDesktop)
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      dir.nome ?? 'Diretor(a)',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: EstilosApp.textDark,
                      ),
                    ),
                    const Text(
                      "Direção",
                      style: TextStyle(
                        fontSize: 12,
                        color: EstilosApp.textDark,
                      ),
                    ),
                  ],
                ),
              if (isDesktop) const SizedBox(width: 12),
              CircleAvatar(
                backgroundColor: const Color(0xFF6366F1),
                child: Text(
                  dir.nome?.isNotEmpty == true
                      ? dir.nome![0].toUpperCase()
                      : "D",
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// 2. TELA DINÂMICA DA DIRETORIA (INTEGRADA COM BANCO DADOS)
// ============================================================================
class TelaDiretoria extends StatefulWidget {
  final String activeSection;
  final BancoDados bancoDados;

  const TelaDiretoria({
    super.key,
    required this.activeSection,
    required this.bancoDados,
  });

  @override
  State<TelaDiretoria> createState() => _TelaDiretoriaState();
}

class _TelaDiretoriaState extends State<TelaDiretoria> {
  // Consultas guardadas: reconstruir a tela (abrir o menu, redimensionar a
  // janela) não refaz as leituras no banco. O botão "Atualizar" refaz.
  Future<IndicadoresPainel>? _indicadores;
  Future<List<Map<String, dynamic>>>? _equipe;

  // Largura dos cartões: 570 em telas largas, a largura disponível no celular
  double _larguraCard = 570;

  @override
  Widget build(BuildContext context) {
    final secao = widget.activeSection;
    if (secao == 'visao-geral' || secao == 'inicio') {
      return _buildVisaoGeralView();
    } else if (secao == 'alunos') {
      return PainelRiscoAlunos(fonte: widget.bancoDados);
    } else if (secao == 'professores') {
      return _buildProfessoresView();
    } else if (secao == 'calendario') {
      return _buildCalendarioView();
    } else {
      return _buildFallbackView(secao);
    }
  }

  // ================= 1. VISÃO GERAL COM DADOS REAIS =================
  Widget _buildVisaoGeralView() {
    // Contagens no servidor (count) e resumo por turma calculado pela API:
    // umas 20 leituras, qualquer que seja o número de alunos.
    _indicadores ??= widget.bancoDados.carregarIndicadoresPainel(
      DateTime.now().year,
    );
    return FutureBuilder<IndicadoresPainel>(
      future: _indicadores,
      builder: (context, snapshotFuturo) {
        bool isLoading =
            snapshotFuturo.connectionState == ConnectionState.waiting;
        if (snapshotFuturo.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "Não foi possível carregar os indicadores: ${snapshotFuturo.error}",
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => setState(() => _indicadores = null),
                    child: const Text("Tentar de novo"),
                  ),
                ],
              ),
            ),
          );
        }
        final indicadores = snapshotFuturo.data;

        Map<String, double> desempenhoTurmas = indicadores?.mediaPorTurma ?? {};
        int totalProfessores = indicadores?.professores ?? 0;
        int totalOcorrencias = indicadores?.ocorrencias ?? 0;
        List<int> evolucaoMatriculas = indicadores?.matriculasPorMes ?? [];
        int totalAlunos = indicadores?.risco.total ?? 0;
        final semSituacao = indicadores?.risco.semSituacao ?? 0;
        final Map<NivelRisco, int> alunosPorNivel = {
          ...?indicadores?.risco.porNivel,
          // Alunos ainda sem resultado da IA contam como "Não calculado"
          NivelRisco.naoCalculado:
              (indicadores?.risco.porNivel[NivelRisco.naoCalculado] ?? 0) +
              (indicadores?.risco.semResultado ?? 0),
        };
        double mediaEscola = indicadores?.mediaGeral ?? 0.0;

        return LayoutBuilder(
          builder: (context, restricoes) {
            final margem = restricoes.maxWidth < 600 ? 16.0 : 32.0;
            _larguraCard = math.min(570, restricoes.maxWidth - 2 * margem);
            return _conteudoVisaoGeral(
              margem: margem,
              isLoading: isLoading,
              totalAlunos: totalAlunos,
              totalProfessores: totalProfessores,
              mediaEscola: mediaEscola,
              totalOcorrencias: totalOcorrencias,
              desempenhoTurmas: desempenhoTurmas,
              evolucaoMatriculas: evolucaoMatriculas,
              alunosPorNivel: alunosPorNivel,
              semSituacao: semSituacao,
            );
          },
        );
      },
    );
  }

  Widget _conteudoVisaoGeral({
    required double margem,
    required bool isLoading,
    required int totalAlunos,
    required int totalProfessores,
    required double mediaEscola,
    required int totalOcorrencias,
    required Map<String, double> desempenhoTurmas,
    required List<int> evolucaoMatriculas,
    required Map<NivelRisco, int> alunosPorNivel,
    required int semSituacao,
  }) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(margem),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  "Visão Geral do Sistema",
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: EstilosApp.textDark,
                  ),
                ),
              ),
              IconButton(
                tooltip: "Atualizar indicadores",
                icon: const Icon(Icons.refresh),
                onPressed: isLoading
                    ? null
                    : () => setState(() => _indicadores = null),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            "Indicadores extraídos em tempo real do banco de dados",
            style: TextStyle(color: EstilosApp.textDark, fontSize: 15),
          ),
          const SizedBox(height: 24),

          // TODOS OS 4 CARDS COM AS VARIÁVEIS NOS LUGARES CORRETOS 👇
          Wrap(
            spacing: 24,
            runSpacing: 24,
            children: [
              _buildStatCard(
                "Total de Alunos",
                isLoading ? "..." : "$totalAlunos",
                Icons.people,
                Colors.blue,
                Colors.blue.shade50,
                semSituacao > 0
                    ? "Ativos · $semSituacao sem situação registrada"
                    : "Ativos",
                isTrend: true,
              ),
              _buildStatCard(
                "Professores",
                isLoading
                    ? "..."
                    : "$totalProfessores", // Variável correta no escopo
                Icons.person_outline,
                Colors.purple,
                Colors.purple.shade50,
                "Ativos",
                isTrend: false,
              ),
              _buildStatCard(
                "Média Geral",
                isLoading
                    ? "..."
                    : mediaEscola.toStringAsFixed(1).replaceAll('.', ','),
                Icons.book,
                Colors.green,
                Colors.green.shade50,
                "Média da instituição",
                isTrend: true,
              ),
              _buildStatCard(
                "Ocorrências",
                isLoading ? "..." : "$totalOcorrencias",
                Icons.warning_amber_rounded,
                Colors.amber.shade700,
                Colors.amber.shade50,
                "Total registrado",
                isTrend: false,
              ),
            ],
          ),
          const SizedBox(height: 32),

          Wrap(
            spacing: 24,
            runSpacing: 24,
            children: [
              _buildBarChartCard(desempenhoTurmas),
              _buildLineChartCard(evolucaoMatriculas),
            ],
          ),
          const SizedBox(height: 32),

          Wrap(
            spacing: 24,
            runSpacing: 24,
            children: [
              _buildRiscoCard(alunosPorNivel, totalAlunos),
              _buildDetailedStatsCard(totalAlunos),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBarChartCard(Map<String, double> desempenho) {
    if (desempenho.isEmpty) {
      return Container(
        width: _larguraCard,
        height: 300,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: EstilosApp.border),
        ),
        child: const Center(
          child: Text(
            // O resumo (coleção estatisticas_turmas) é criado pela API, não pelo app
            "Resumo por turma ainda não gerado. Ele é criado pela API ao recalcular "
            "os riscos (seção Alunos > \"Recalcular riscos\") e após lançar notas ou chamadas.",
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    return Container(
      width: _larguraCard,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: EstilosApp.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Desempenho por Turma",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: EstilosApp.textDark,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 220,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      "10",
                      style: TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                    Text(
                      "6",
                      style: TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                    Text(
                      "3",
                      style: TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                    Text(
                      "0",
                      style: TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Stack(
                    children: [
                      Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(4, (index) {
                          return Container(
                            height: 1,
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  color: const Color.fromARGB(
                                    59,
                                    224,
                                    224,
                                    224,
                                  ),
                                  width: 1,
                                  style: BorderStyle.solid,
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4.0),
                        // Rolagem lateral quando as turmas não cabem no cartão
                        child: LayoutBuilder(
                          builder: (context, restricoes) =>
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minWidth: restricoes.maxWidth,
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceAround,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: desempenho.entries.map((entry) {
                                      String turma = entry.key;
                                      double media = entry.value;

                                      double alturaPercentual = (media / 10.0)
                                          .clamp(0.0, 1.0);

                                      return SizedBox(
                                        width: 64,
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.end,
                                          children: [
                                            Text(
                                              media.toStringAsFixed(1),
                                              style: const TextStyle(
                                                fontSize: 10,
                                                color: Colors.grey,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Container(
                                              width: 32,
                                              height: 140 * alturaPercentual,
                                              decoration: const BoxDecoration(
                                                color: Color(0xFF6366F1),
                                                borderRadius:
                                                    BorderRadius.vertical(
                                                      top: Radius.circular(4),
                                                    ),
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              turma,
                                              textAlign: TextAlign.center,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500,
                                                color: EstilosApp.textDark,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                              ),
                        ),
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

  Widget _buildLineChartCard(List<int> valoresMensais) {
    final meses = [
      'Jan',
      'Fev',
      'Mar',
      'Abr',
      'Mai',
      'Jun',
      'Jul',
      'Ago',
      'Set',
      'Out',
      'Nov',
      'Dez',
    ];

    int maxValor = valoresMensais.isEmpty
        ? 10
        : valoresMensais.reduce((a, b) => a > b ? a : b);
    if (maxValor < 50) maxValor = 50;

    return Container(
      width: _larguraCard,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: EstilosApp.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Evolução de Matrículas",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: EstilosApp.textDark,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 220,
            child: Column(
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: valoresMensais.asMap().entries.map((entry) {
                      int val = entry.value;
                      double alt = val / maxValor;
                      return Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (val > 0)
                            Text(
                              "$val",
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.grey,
                              ),
                            ),
                          const SizedBox(height: 2),
                          Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              color: Color(0xFF10B981),
                              shape: BoxShape.circle,
                            ),
                          ),
                          Container(
                            width: 3,
                            height: (120 * alt),
                            color: const Color(0xFF10B981),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
                const Divider(height: 20),
                Row(
                  children: meses
                      .map(
                        (mes) => Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              mes,
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.grey,
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color iconColor,
    Color bgIconColor,
    String footerText, {
    required bool isTrend,
  }) {
    return Container(
      width: math.min(270, _larguraCard),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: EstilosApp.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        color: EstilosApp.textDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: EstilosApp.textDark,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: bgIconColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            footerText,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: EstilosApp.textDark,
            ),
          ),
        ],
      ),
    );
  }

  // Alunos ativos por nível de risco: barra empilhada (parte do todo) e
  // legenda com ícone, rótulo e valor — a cor nunca carrega o sentido sozinha.
  Widget _buildRiscoCard(Map<NivelRisco, int> porNivel, int total) {
    const ordem = [
      NivelRisco.alto,
      NivelRisco.medio,
      NivelRisco.baixo,
      NivelRisco.naoCalculado,
    ];
    final presentes = ordem.where((n) => (porNivel[n] ?? 0) > 0).toList();
    String percentual(int n) =>
        total == 0 ? '0%' : '${(n * 100 / total).toStringAsFixed(1)}%';

    return Container(
      width: _larguraCard,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: EstilosApp.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Previsão de Evasão Escolar (IA)",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: EstilosApp.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "$total alunos ativos por nível de risco",
            style: const TextStyle(fontSize: 13, color: EstilosApp.textDark),
          ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 14,
              child: total == 0
                  ? Container(color: Colors.grey.shade100)
                  : Row(
                      children: [
                        for (var i = 0; i < presentes.length; i++) ...[
                          if (i > 0) const SizedBox(width: 2),
                          Expanded(
                            flex: porNivel[presentes[i]]!,
                            child: Container(color: presentes[i].cor),
                          ),
                        ],
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 20),
          for (final nivel in ordem)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Icon(nivel.icone, size: 18, color: nivel.cor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      nivel.rotulo,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: EstilosApp.textDark,
                      ),
                    ),
                  ),
                  Text(
                    "${porNivel[nivel] ?? 0} (${percentual(porNivel[nivel] ?? 0)})",
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: EstilosApp.textDark,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDetailedStatsCard(int totalAlunos) {
    return Container(
      width: _larguraCard,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: EstilosApp.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Estatísticas Detalhadas",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: EstilosApp.textDark,
            ),
          ),
          const SizedBox(height: 16),
          _buildDetailRow(
            "Total Registrado",
            "$totalAlunos alunos",
            "100%",
            const Color(0xFF10B981),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(
    String label,
    String count,
    String percentage,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      color: EstilosApp.textDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                count,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: EstilosApp.textDark,
                ),
              ),
              Text(
                percentage,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ================= 3. PROFESSORES / FUNCIONÁRIOS =================
  Widget _buildProfessoresView() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _equipe ??= widget.bancoDados.listarTodosFuncionariosCompletos(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: EstilosApp.primary),
          );
        }

        List<Map<String, dynamic>> funcionarios = snapshot.data ?? [];

        return SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Gerenciamento de Funcionários e Professores",
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: EstilosApp.textDark,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        "Dados consolidados da coleção geral e específicas do Firebase",
                        style: TextStyle(color: EstilosApp.textDark),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.add, color: Colors.white),
                    label: const Text(
                      "Novo Funcionário",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6366F1),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: EstilosApp.border),
                ),
                child: funcionarios.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(32.0),
                        child: Center(
                          child: Text(
                            "Nenhum funcionário encontrado na base de dados.",
                            style: TextStyle(color: Colors.grey),
                          ),
                        ),
                      )
                    : DataTable(
                        headingRowColor: WidgetStateProperty.all(
                          const Color(0xFFF8FAFC),
                        ),
                        columns: const [
                          DataColumn(
                            label: Text(
                              "Nome",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              "Perfil / Cargo",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              "E-mail",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              "Telefone",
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
                        rows: funcionarios.map((func) {
                          return DataRow(
                            cells: [
                              DataCell(
                                Text(
                                  func['nome'] ?? 'Sem Nome',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              DataCell(
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.withAlpha(25),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    func['perfil'] ?? 'Funcionário',
                                    style: const TextStyle(
                                      color: Colors.blue,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                              DataCell(Text(func['email'] ?? '')),
                              DataCell(
                                Text(func['telefone'] ?? 'Não informado'),
                              ),
                              DataCell(
                                TextButton(
                                  onPressed: () {},
                                  child: const Text(
                                    "Ver Detalhes",
                                    style: TextStyle(color: Color(0xFF6366F1)),
                                  ),
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ================= 4. CALENDÁRIO =================
  Widget _buildCalendarioView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Calendário Escolar",
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: EstilosApp.textDark,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            "Gerencie eventos e datas importantes",
            style: TextStyle(color: EstilosApp.textDark),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 24,
            runSpacing: 24,
            children: [
              SizedBox(
                width: 500,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: EstilosApp.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Novembro 2025",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: EstilosApp.textDark,
                        ),
                      ),
                      const SizedBox(height: 16),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 7,
                              mainAxisSpacing: 8,
                              crossAxisSpacing: 8,
                            ),
                        itemCount: 30,
                        itemBuilder: (context, index) {
                          int day = index + 1;
                          bool isSelected = day == 26;
                          return Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFF6366F1)
                                  : Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSelected
                                    ? const Color(0xFF6366F1)
                                    : EstilosApp.border,
                              ),
                            ),
                            child: Text(
                              "$day",
                              style: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : EstilosApp.textDark,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: 350,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: EstilosApp.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Próximos Eventos",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: EstilosApp.textDark,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildEventCard(
                        "28/11/2025",
                        "Reunião de Pais",
                        "19:00 - Auditório",
                        Colors.blue,
                      ),
                      const SizedBox(height: 12),
                      _buildEventCard(
                        "01/12/2025",
                        "Conselho de Classe",
                        "14:00 - Sala de Reuniões",
                        Colors.green,
                      ),
                      const SizedBox(height: 12),
                      _buildEventCard(
                        "15/12/2025",
                        "Encerramento do Ano",
                        "Todo o dia",
                        Colors.purple,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEventCard(
    String date,
    String title,
    String subtitle,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withAlpha(15),
        border: Border.all(color: color.withAlpha(50)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.calendar_today, size: 16, color: color),
              const SizedBox(width: 8),
              Text(
                date,
                style: TextStyle(color: color, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(fontSize: 13, color: color.withAlpha(200)),
          ),
        ],
      ),
    );
  }

  Widget _buildFallbackView(String section) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.settings, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              "Seção: $section",
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: EstilosApp.textDark,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              "Esta funcionalidade estará disponível em breve.",
              style: TextStyle(color: EstilosApp.textDark),
            ),
          ],
        ),
      ),
    );
  }
}
