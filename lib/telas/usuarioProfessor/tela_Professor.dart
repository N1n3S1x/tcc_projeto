import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/telas/tela_login.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';
import 'package:sistema_tcc_final/widgets/buttons/botaosair.dart';
import 'package:sistema_tcc_final/widgets/navegador_telas.dart';

// ============================================================================
// ESTRUTURA PRINCIPAL (RESPONSIVA)
// ============================================================================

class TelaProfessor extends StatefulWidget {
  const TelaProfessor({super.key});

  @override
  State<TelaProfessor> createState() => _TelaProfessorState();
}

class _TelaProfessorState extends State<TelaProfessor> {
  // Chave global para controlar o Scaffold (necessário para abrir o Drawer no celular)
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // Controle de qual aba está selecionada
  int _abaSelecionada = 0;

  // Controle do estado do menu (Expandido ou Recolhido no Desktop)
  bool _isSidebarExpanded = true;

  // Lista de telas para o corpo principal
  final List<Widget> _telas = [
    const LancarNotasView(),
    const LancarAtividadesView(),
    const OcorrenciasView(),
  ];

  @override
  Widget build(BuildContext context) {
    // 1. Descobrir o tamanho da tela
    final larguraTela = MediaQuery.of(context).size.width;

    // 2. Definir o Breakpoint. Acima de 800px consideramos "Desktop/Web"
    final bool isDesktop = larguraTela > 800;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: EstilosApp.background,

      // 3. Se for Celular (!isDesktop), ativamos o Drawer.
      drawer: isDesktop
          ? null
          : Drawer(child: _construirSidebar(isMobile: true)),

      body: Row(
        children: [
          // 4. Se for Desktop, desenhamos a barra lateral diretamente na Row
          if (isDesktop) _construirSidebar(isMobile: false),

          // --- ÁREA PRINCIPAL ---
          Expanded(
            child: Column(
              children: [
                // TopBar com perfil do usuário e botão do menu
                _construirTopBar(isDesktop: isDesktop),

                // Conteúdo dinâmico (muda conforme o menu selecionado)
                Expanded(child: _telas[_abaSelecionada]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- WIDGETS DA ESTRUTURA PRINCIPAL ---

  Widget _construirSidebar({required bool isMobile}) {
    // No celular, dentro do Drawer, o menu deve estar SEMPRE expandido (largura total)
    final bool expandido = isMobile ? true : _isSidebarExpanded;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      width: expandido ? 260 : 80, // Largura dinâmica baseada no estado
      color: EstilosApp.sidebarBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Logo e Título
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
                      color: EstilosApp.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.school_outlined,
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
                          "Professor",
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

          // Itens de Menu
          _construirItemMenu(
            icone: Icons.assignment_outlined,
            titulo: "Lançar Notas",
            index: 0,
            isMobile: isMobile,
          ),
          _construirItemMenu(
            icone: Icons.description_outlined,
            titulo: "Lançar Atividades",
            index: 1,
            isMobile: isMobile,
          ),
          _construirItemMenu(
            icone: Icons.error_outline,
            titulo: "Ocorrências",
            index: 2,
            isMobile: isMobile,
          ),

          const Spacer(),

          // Info do Usuário e Botão Sair
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(13),
            ), // 0.05 * 255 = 13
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
          color: selecionado ? EstilosApp.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: () {
              setState(() => _abaSelecionada = index);
              // Fecha o Drawer automaticamente ao clicar no celular
              if (isMobile) {
                Navigator.pop(context);
              }
            },
            borderRadius: BorderRadius.circular(8),
            hoverColor: EstilosApp.primary.withAlpha(128), // 0.5 * 255 = 128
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

  // --- WIDGETS AUXILIARES DO MENU (EXPANDIDO/RECOLHIDO) ---

  Widget _infoUsuarioExpandida() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Logado como",
          style: TextStyle(color: Colors.white54, fontSize: 12),
        ),
        const SizedBox(height: 4),
        const Text(
          "Maria Santos",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        const Text(
          "maria@professor.com",
          style: TextStyle(color: Colors.white70, fontSize: 13),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: 228,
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
          child: Text(
            "M",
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

  // --- TOP BAR ---

  Widget _construirTopBar({required bool isDesktop}) {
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
          // Lógica responsiva do botão do menu
          Material(
            color: Colors.white,
            child: Center(
              child: Ink(
                decoration: const ShapeDecoration(
                  color: EstilosApp.cinzaClaro,
                  shape: CircleBorder(),
                ),
                child: IconButton(
                  icon: const Icon(Icons.menu, color: EstilosApp.primary),
                  onPressed: () {
                    if (isDesktop) {
                      // No desktop: recolhe/expande a barra lateral
                      setState(() {
                        _isSidebarExpanded = !_isSidebarExpanded;
                      });
                    } else {
                      // No celular: abre o Drawer deslizante
                      _scaffoldKey.currentState?.openDrawer();
                    }
                  },
                ),
              ),
            ),
          ),
          Text(
            [
              "Lançar Notas",
              "Lançar Atividades",
              "Ocorrências",
            ][_abaSelecionada], // Título dinâmico baseado na aba
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: EstilosApp.textDark,
            ),
          ),
          Row(
            children: [
              // Esconde o nome e profissão no celular para não quebrar o layout
              if (isDesktop)
                const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      "Maria Santos",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: EstilosApp.textDark,
                      ),
                    ),
                    Text(
                      "Professor",
                      style: TextStyle(
                        fontSize: 12,
                        color: EstilosApp.textLight,
                      ),
                    ),
                  ],
                ),
              if (isDesktop) const SizedBox(width: 12),
              const CircleAvatar(
                backgroundColor: EstilosApp.primary,
                child: Text("M", style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// TELA 1: LANÇAR NOTAS
// ============================================================================
class LancarNotasView extends StatelessWidget {
  const LancarNotasView({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Lançar Notas",
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: EstilosApp.textDark,
            ),
          ),
          const Text(
            "Registre as notas dos alunos por disciplina e bimestre",
            style: TextStyle(color: Color.fromARGB(255, 0, 0, 0)),
          ),
          const SizedBox(height: 24),

          // Filtros (Faz wrap automático no celular)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: EstilosApp.border),
            ),
            child: Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                SizedBox(
                  width: 200,
                  child: _construirDropdown("Turma", ["9º A", "9º B", "8º A"]),
                ),
                SizedBox(
                  width: 200,
                  child: _construirDropdown("Disciplina", [
                    "Matemática",
                    "Português",
                    "Ciências",
                  ]),
                ),
                SizedBox(
                  width: 200,
                  child: _construirDropdown("Bimestre", [
                    "1º Bimestre",
                    "2º Bimestre",
                    "3º Bimestre",
                    "4º Bimestre",
                  ]),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Tabela de Alunos
          Container(
            width: double.infinity,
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
                  "Alunos - 9º A",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: EstilosApp.textDark,
                  ),
                ),
                const SizedBox(height: 16),

                // SingleChildScrollView para rolar a tabela em telas pequenas (Celular)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowColor: WidgetStateProperty.all(
                      EstilosApp.background,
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
                        label: Text(
                          "Nota (0-10)",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                    rows: [
                      _construirLinhaAluno("João Silva", "9º A"),
                      _construirLinhaAluno("Maria Santos", "9º A"),
                      _construirLinhaAluno("Pedro Oliveira", "9º A"),
                      _construirLinhaAluno("Ana Costa", "9º A"),
                      _construirLinhaAluno("Lucas Ferreira", "9º A"),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.save, color: Colors.white),
                  label: const Text(
                    "Salvar Notas",
                    style: TextStyle(color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: EstilosApp.primary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  DataRow _construirLinhaAluno(String nome, String turma) {
    return DataRow(
      cells: [
        DataCell(Text(nome)),
        DataCell(Text(turma)),
        DataCell(
          SizedBox(
            width: 80,
            child: TextField(
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                hintText: "0.0",
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// TELA 2: LANÇAR ATIVIDADES
// ============================================================================
class LancarAtividadesView extends StatelessWidget {
  const LancarAtividadesView({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Lançar Atividades",
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: EstilosApp.textDark,
            ),
          ),
          const Text(
            "Crie e publique atividades para suas turmas",
            style: TextStyle(color: EstilosApp.textLight),
          ),
          const SizedBox(height: 24),

          // Formulário Nova Atividade
          Container(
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
                  "Nova Atividade",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    SizedBox(
                      width: 250,
                      child: _construirDropdown("Turma", ["9º A"]),
                    ),
                    SizedBox(
                      width: 250,
                      child: _construirDropdown("Disciplina", ["Matemática"]),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _construirCampoTexto(
                  "Título da Atividade",
                  "Ex: Exercícios sobre equações do 2º grau",
                ),
                const SizedBox(height: 16),
                _construirCampoTexto(
                  "Descrição",
                  "Descreva a atividade, instruções e critérios de avaliação...",
                  maxLines: 4,
                ),
                const SizedBox(height: 16),
                _construirCampoTexto("Data de Entrega", "dd/mm/aaaa"),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.add, color: Colors.white),
                  label: const Text(
                    "Publicar Atividade",
                    style: TextStyle(color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: EstilosApp.primary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Atividades Recentes
          Container(
            width: double.infinity,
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
                  "Atividades Recentes",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: EstilosApp.textDark,
                  ),
                ),
                const SizedBox(height: 16),
                _construirItemAtividade(
                  "Equações do 2º Grau",
                  "Resolva os exercícios das páginas 45 a 50 do livro didático.",
                  "Turma: 9º A   Entrega: 30/11/2025",
                ),
                const Divider(),
                _construirItemAtividade(
                  "Trabalho sobre Geometria",
                  "Criar maquetes utilizando formas geométricas planas e espaciais.",
                  "Turma: 9º A   Entrega: 05/12/2025",
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _construirItemAtividade(String titulo, String desc, String info) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: EstilosApp.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(desc, style: const TextStyle(color: EstilosApp.textDark)),
          const SizedBox(height: 8),
          Text(
            info,
            style: const TextStyle(fontSize: 12, color: EstilosApp.textLight),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// TELA 3: OCORRÊNCIAS
// ============================================================================
class OcorrenciasView extends StatelessWidget {
  const OcorrenciasView({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Registrar Ocorrências",
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: EstilosApp.textDark,
            ),
          ),
          const Text(
            "Registre ocorrências disciplinares ou pedagógicas",
            style: TextStyle(color: EstilosApp.textLight),
          ),
          const SizedBox(height: 24),

          // Formulário
          Container(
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
                  "Nova Ocorrência",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 16),
                _construirCampoTextoPesquisa(
                  "Buscar Aluno",
                  "Digite o nome do aluno...",
                ),
                const SizedBox(height: 16),
                _construirDropdown("Tipo de Ocorrência", [
                  "Disciplinar",
                  "Pedagógica",
                  "Atraso",
                ]),
                const SizedBox(height: 16),
                _construirCampoTexto(
                  "Descrição da Ocorrência",
                  "Descreva detalhadamente a ocorrência...",
                  maxLines: 4,
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.error_outline, color: Colors.white),
                  label: const Text(
                    "Registrar Ocorrência",
                    style: TextStyle(color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: EstilosApp.primary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Lista de Ocorrências
          Container(
            width: double.infinity,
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
                  "Ocorrências Recentes",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: EstilosApp.textDark,
                  ),
                ),
                const SizedBox(height: 16),
                _construirItemOcorrencia(
                  "João Silva - 9º A",
                  "Comportamento inadequado durante a aula.",
                  "25/11/2025",
                  isDisciplinar: true,
                ),
                const Divider(),
                _construirItemOcorrencia(
                  "Maria Santos - 9º A",
                  "Excelente participação no debate sobre o tema atual.",
                  "24/11/2025",
                  isDisciplinar: false,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _construirItemOcorrencia(
    String aluno,
    String desc,
    String data, {
    required bool isDisciplinar,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isDisciplinar ? Icons.error : Icons.check_circle,
            color: isDisciplinar ? EstilosApp.redSair : EstilosApp.successText,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Text(
                      aluno,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      data,
                      style: const TextStyle(
                        color: EstilosApp.textLight,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: isDisciplinar
                          ? EstilosApp.dangerBg
                          : EstilosApp.successBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      isDisciplinar ? "Disciplinar" : "Pedagógica",
                      style: TextStyle(
                        fontSize: 12,
                        color: isDisciplinar
                            ? EstilosApp.dangerText
                            : EstilosApp.successText,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(desc, style: const TextStyle(color: EstilosApp.textDark)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _construirCampoTextoPesquisa(String label, String hint) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 14, color: EstilosApp.textLight),
        ),
        const SizedBox(height: 8),
        TextField(
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: const Icon(Icons.search),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: EstilosApp.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: EstilosApp.border),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// WIDGETS REUTILIZÁVEIS GERAIS
// ============================================================================

Widget _construirDropdown(String label, List<String> itens) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(fontSize: 14, color: EstilosApp.textLight),
      ),
      const SizedBox(height: 8),
      DropdownButtonFormField<String>(
        value: itens.first,
        decoration: InputDecoration(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: EstilosApp.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: EstilosApp.border),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        items: itens
            .map((e) => DropdownMenuItem(value: e, child: Text(e)))
            .toList(),
        onChanged: (val) {},
      ),
    ],
  );
}

Widget _construirCampoTexto(String label, String hint, {int maxLines = 1}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(fontSize: 14, color: EstilosApp.textLight),
      ),
      const SizedBox(height: 8),
      TextField(
        maxLines: maxLines,
        decoration: InputDecoration(
          hintText: hint,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: EstilosApp.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: EstilosApp.border),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    ],
  );
}
