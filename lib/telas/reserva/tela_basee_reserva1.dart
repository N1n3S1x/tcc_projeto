import 'package:flutter/material.dart';

// Importações originais do seu projeto
import 'package:sistema_tcc_final/telas/tela_login.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';
import 'package:sistema_tcc_final/widgets/buttons/botaosair.dart';
import 'package:sistema_tcc_final/widgets/navegador_telas.dart';

class TemplateDashboardBase1 extends StatefulWidget {
  final Widget corpo;
  final String appBarTitle;
  final List<Widget> telas;
  final List<String> titulosAbas;
  final Widget?
  itensMenu; // Adicionado para permitir itens de menu personalizados

  const TemplateDashboardBase1({
    super.key,
    required this.appBarTitle,
    required this.telas,
    required this.titulosAbas,
    required this.corpo,
    this.itensMenu,
  });

  @override
  State<TemplateDashboardBase1> createState() => _TemplateDashboardBase1State();
}

class _TemplateDashboardBase1State extends State<TemplateDashboardBase1> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _abaSelecionada = 0;
  bool _isSidebarExpanded = true;

  // ==========================================================================
  // TODO: [1] LISTA DE TELAS (O "miolo" do painel)
  // Coloque aqui as Views que vão aparecer no centro da tela.
  // ==========================================================================
  late final List<Widget> _telas = widget.telas;

  // [
  //   const Center(child: Text('Conteúdo da Tela 1')), // Ex: BoletimView()
  //   const Center(child: Text('Conteúdo da Tela 2')), // Ex: HorariosView()
  // ];

  // ==========================================================================
  // TODO: [2] TÍTULOS DAS TELAS (TopBar)
  // A ordem deve ser EXATAMENTE a mesma da lista de _telas acima.
  // ==========================================================================
  late final List<String> _titulosAbas = widget.titulosAbas;

  @override
  Widget build(BuildContext context) {
    final larguraTela = MediaQuery.of(context).size.width;
    final bool isDesktop = larguraTela > 800;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: EstilosApp.background, // Retornado para o seu estilo

      drawer: isDesktop
          ? null
          : Drawer(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [_construirSidebar(isMobile: true)],
              ),
            ),

      body: Row(
        children: [
          if (isDesktop) _construirSidebar(isMobile: false),
          Expanded(
            child: Column(
              children: [
                _construirTopBar(isDesktop: isDesktop),
                Expanded(child: _telas[_abaSelecionada]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _construirSidebar({required bool isMobile}) {
    final bool expandido = isMobile ? true : _isSidebarExpanded;
    final List<Widget> itensMenuu = widget.itensMenu != null
        ? [widget.itensMenu!]
        : [
            _construirItemMenu(
              icone: Icons.assignment_outlined,
              titulo: "Notas",
              index: 0,
              isMobile: isMobile,
            ),
            _construirItemMenu(
              icone: Icons.description_outlined,
              titulo: "Frequência",
              index: 1,
              isMobile: isMobile,
            ),
            _construirItemMenu(
              icone: Icons.schedule_outlined,
              titulo: "Atividades/Trabalhos",
              index: 2,
              isMobile: isMobile,
            ),
            _construirItemMenu(
              icone: Icons.dataset,
              titulo: "Horários",
              index: 3,
              isMobile: isMobile,
            ),
          ];

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      width: expandido ? 260 : 80,
      color: EstilosApp.sidebarBg, // Retornado para o seu estilo
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              vertical: 24.0,
              horizontal: 10.0,
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              child: Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF2D2D6A),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      children: [
                        Container(
                          decoration: const BoxDecoration(
                            color: EstilosApp.primaryPurple,
                            shape: BoxShape.circle,
                          ),
                          padding: const EdgeInsets.all(8),
                          child: const Icon(
                            Icons.school,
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
                                'Sistema Escolar',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: EstilosApp.textLight,
                                ),
                              ),
                              Text(
                                'Aluno',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  // if (expandido) ...[
                  //   const SizedBox(width: 12),
                  //   const Column(
                  //     crossAxisAlignment: CrossAxisAlignment.start,
                  //     children: [
                  //       // TODO: [4] Título do Sistema
                  //       Text(
                  //         "Sistema Escolar",
                  //         style: TextStyle(
                  //           color: Colors.white,
                  //           fontSize: 18,
                  //           fontWeight: FontWeight.bold,
                  //         ),
                  //       ),
                  //       // TODO: [5] Tipo de Usuário (ex: Aluno, Coordenador)
                  //       Text(
                  //         "Tipo de Usuário",
                  //         style: TextStyle(color: Colors.white70, fontSize: 14),
                  //       ),
                  //     ],
                  //   ),
                  // ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // ==================================================================
          // TODO: [6] ITENS DO MENU
          // Crie um _construirItemMenu para cada tela que você listou no passo [1].
          // ==================================================================
          itensMenuu.isNotEmpty
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: itensMenuu,
                )
              : const SizedBox.shrink(),

          const Spacer(),

          // TODO: [7.1] Info do Usuário e Botão Sair no rodapé
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(13),
            ), // Retornado para o seu estilo
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              child: expandido
                  ? _infoUsuarioExpandida()
                  : _infoUsuarioRecolhida(),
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
          color: selecionado
              ? EstilosApp.primary
              : Colors.transparent, // Retornado para o seu estilo
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: () {
              setState(() => _abaSelecionada = index);
              if (isMobile) {
                Navigator.pop(context);
              }
            },
            borderRadius: BorderRadius.circular(8),
            hoverColor: EstilosApp.primary.withAlpha(
              128,
            ), // Retornado para o seu estilo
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

  Widget _infoUsuarioExpandida() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Logado como",
          style: TextStyle(color: Colors.white54, fontSize: 12),
        ),
        const SizedBox(height: 4),
        // TODO: [7] Nome e e-mail do usuário logado (Menu expandido)
        const Text(
          "Nome do Usuário",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        const Text(
          "usuario@escola.com",
          style: TextStyle(color: Colors.white70, fontSize: 13),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: 228,
          // Botão original do seu código restaurado
          child: BotaoSair(
            pressionado: () =>
                NavegadorTelas().navegarSemRetorno(context, const TelaLogin()),
          ),
        ),
      ],
    );
  }

  Widget _infoUsuarioRecolhida() {
    return Column(
      children: [
        const CircleAvatar(
          backgroundColor: EstilosApp.primary,
          radius: 18,
          // TODO: [8] Letra inicial do usuário
          child: Text(
            "U",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 16),
        IconButton(
          onPressed: () =>
              NavegadorTelas().navegarSemRetorno(context, const TelaLogin()),
          icon: const Icon(Icons.exit_to_app, color: Colors.redAccent),
          tooltip: "Sair do sistema",
        ),
      ],
    );
  }

  Widget _construirTopBar({required bool isDesktop}) {
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: EstilosApp.border),
        ), // Retornado para o seu estilo
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Material(
            color: Colors.white,
            child: Center(
              child: Ink(
                decoration: const ShapeDecoration(
                  color: EstilosApp.cinzaClaro, // Retornado para o seu estilo
                  shape: CircleBorder(),
                ),
                child: IconButton(
                  icon: const Icon(
                    Icons.menu,
                    color: EstilosApp.primary,
                  ), // Retornado para o seu estilo
                  onPressed: () {
                    if (isDesktop) {
                      setState(() {
                        _isSidebarExpanded = !_isSidebarExpanded;
                      });
                    } else {
                      _scaffoldKey.currentState?.openDrawer();
                    }
                  },
                ),
              ),
            ),
          ),
          Text(
            _titulosAbas[_abaSelecionada],
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: EstilosApp.textDark, // Retornado para o seu estilo
            ),
          ),
          Row(
            children: [
              if (isDesktop)
                const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // TODO: [9] Nome e Perfil na TopBar
                    Text(
                      "Nome do Usuário",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color:
                            EstilosApp.textDark, // Retornado para o seu estilo
                      ),
                    ),
                    Text(
                      "Perfil do Usuário",
                      style: TextStyle(
                        fontSize: 12,
                        color:
                            EstilosApp.textLight, // Retornado para o seu estilo
                      ),
                    ),
                  ],
                ),
              if (isDesktop) const SizedBox(width: 12),
              const CircleAvatar(
                backgroundColor:
                    EstilosApp.primary, // Retornado para o seu estilo
                // TODO: [10] Inicial do usuário na TopBar
                child: Text("U", style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
