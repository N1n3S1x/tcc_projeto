import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/telas/tela_login.dart';
import 'package:sistema_tcc_final/telas/usuarioScretaria/secretariaServices.dart';

// AJUSTE ESTES IMPORTS CONFORME O SEU PROJETO
import 'package:sistema_tcc_final/utils/estilos_app.dart';
import 'package:sistema_tcc_final/widgets/buttons/bortaoSair.dart';
import 'package:sistema_tcc_final/widgets/navegador_telas.dart';

// ============================================================================
// ESTRUTURA PRINCIPAL DA SECRETARIA (Com Menu Lateral / Sidebar)
// ============================================================================
class TelaSecretariaPrincipal extends StatefulWidget {
  const TelaSecretariaPrincipal({super.key});

  @override
  State<TelaSecretariaPrincipal> createState() =>
      _TelaSecretariaPrincipalState();
}

class _TelaSecretariaPrincipalState extends State<TelaSecretariaPrincipal> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  int _abaSelecionada = 0;
  bool _isSidebarExpanded = true;

  String _getActiveSection() {
    switch (_abaSelecionada) {
      case 0:
        return 'matriculas';
      case 1:
        return 'documentos-alunos';
      case 2:
        return 'documentos-professores';
      default:
        return 'matriculas';
    }
  }

  Widget _getTelaAtual() {
    String secao = _getActiveSection();
    return TelaSecretaria(activeSection: secao);
  }

  @override
  Widget build(BuildContext context) {
    final larguraTela = MediaQuery.of(context).size.width;
    final bool isDesktop = larguraTela > 800;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: EstilosApp.background,
      drawer: isDesktop
          ? null
          : Drawer(child: _construirSidebar(isMobile: true)),
      body: Row(
        children: [
          if (isDesktop) _construirSidebar(isMobile: false),
          Expanded(
            child: Column(
              children: [
                _construirTopBar(isDesktop: isDesktop),
                Expanded(child: _getTelaAtual()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- MENU LATERAL (SIDEBAR) ---
  Widget _construirSidebar({required bool isMobile}) {
    final bool expandido = isMobile ? true : _isSidebarExpanded;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      width: expandido ? 260 : 80,
      color: EstilosApp.sidebarBg,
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
                      color: EstilosApp.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.admin_panel_settings_outlined,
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
                          "Painel Secretaria",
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
            icone: Icons.person_add_outlined,
            titulo: "Matrículas",
            index: 0,
            isMobile: isMobile,
          ),
          _construirItemMenu(
            icone: Icons.folder_shared_outlined,
            titulo: "Docs. Alunos",
            index: 1,
            isMobile: isMobile,
          ),
          _construirItemMenu(
            icone: Icons.badge_outlined,
            titulo: "Docs. Professores",
            index: 2,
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
          "Secretaria",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        SizedBox(width: 228, child: BotaoSair1()),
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
            "S",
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
    String tituloAtual = [
      "Gestão de Matrículas",
      "Documentos de Alunos",
      "Documentos de Professores",
    ][_abaSelecionada];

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
                      setState(() => _isSidebarExpanded = !_isSidebarExpanded);
                    } else {
                      _scaffoldKey.currentState?.openDrawer();
                    }
                  },
                ),
              ),
            ),
          ),
          Text(
            tituloAtual,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: EstilosApp.textDark,
            ),
          ),
          const Row(
            children: [
              CircleAvatar(
                backgroundColor: EstilosApp.primary,
                child: Text("S", style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// TELA DINÂMICA DA SECRETARIA (Com integração Firestore)
// ============================================================================
class TelaSecretaria extends StatefulWidget {
  final String activeSection;

  const TelaSecretaria({super.key, required this.activeSection});

  @override
  State<TelaSecretaria> createState() => _TelaSecretariaState();
}

class _TelaSecretariaState extends State<TelaSecretaria> {
  final SecretariaServices _secretariaService = SecretariaServices();

  final TextEditingController _studentNameController = TextEditingController();
  final TextEditingController _studentCPFController = TextEditingController();
  final TextEditingController _studentBirthDateController =
      TextEditingController();
  final TextEditingController _guardianNameController = TextEditingController();
  final TextEditingController _guardianPhoneController =
      TextEditingController();

  String? _studentClass;
  bool _isSaving = false;
  final TextEditingController _searchTermController = TextEditingController();

  final List<String> _listaTurmas = [
    "1º Ano A",
    "1º Ano B",
    "2º Ano A",
    "2º Ano B",
    "3º Ano A",
    "3º Ano B",
    "4º Ano A",
    "5º Ano A",
    "6º Ano A",
    "7º Ano A",
    "8º Ano A",
    "8º Ano B",
    "9º Ano A",
    "9º Ano B",
  ];

  @override
  void dispose() {
    _studentNameController.dispose();
    _studentCPFController.dispose();
    _studentBirthDateController.dispose();
    _guardianNameController.dispose();
    _guardianPhoneController.dispose();
    _searchTermController.dispose();
    super.dispose();
  }

  Future<void> _handleEnrollStudent() async {
    if (_studentNameController.text.trim().isEmpty ||
        _studentCPFController.text.trim().isEmpty ||
        _studentBirthDateController.text.trim().isEmpty ||
        _studentClass == null ||
        _guardianNameController.text.trim().isEmpty ||
        _guardianPhoneController.text.trim().isEmpty) {
      _mostrarAviso('Por favor, preencha todos os campos', Colors.redAccent);
      return;
    }

    setState(() => _isSaving = true);

    bool sucesso = await _secretariaService.matricularAluno(
      nomeAluno: _studentNameController.text.trim(),
      cpf: _studentCPFController.text.trim(),
      dataNascimento: _studentBirthDateController.text.trim(),
      turma: _studentClass!,
      nomeResponsavel: _guardianNameController.text.trim(),
      telefoneResponsavel: _guardianPhoneController.text.trim(),
    );

    setState(() => _isSaving = false);

    if (sucesso) {
      _mostrarAviso('Aluno matriculado com sucesso!', Colors.green);
      _studentNameController.clear();
      _studentCPFController.clear();
      _studentBirthDateController.clear();
      _guardianNameController.clear();
      _guardianPhoneController.clear();
      setState(() => _studentClass = null);
    } else {
      _mostrarAviso(
        'Erro ao realizar matrícula. Tente novamente.',
        Colors.redAccent,
      );
    }
  }

  void _mostrarAviso(String msg, Color cor) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: cor));
  }

  @override
  Widget build(BuildContext context) {
    Widget conteudo;

    if (widget.activeSection == 'matriculas') {
      conteudo = _buildMatriculasView();
    } else if (widget.activeSection == 'documentos-alunos') {
      conteudo = _buildDocumentosAlunosView();
    } else if (widget.activeSection == 'documentos-professores') {
      conteudo = _buildDocumentosProfessoresView();
    } else {
      conteudo = const SizedBox.shrink();
    }

    return Material(color: EstilosApp.background, child: conteudo);
  }

  // ================= 1. MATRÍCULAS (Com StreamBuilder do Firestore) =================
  Widget _buildMatriculasView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Matrículas",
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: EstilosApp.textDark,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            "Registre novos alunos no sistema escolar",
            style: TextStyle(color: EstilosApp.textLight),
          ),
          const SizedBox(height: 24),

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
                  "Nova Matrícula",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: EstilosApp.textDark,
                  ),
                ),
                const SizedBox(height: 20),

                Wrap(
                  spacing: 24,
                  runSpacing: 16,
                  children: [
                    SizedBox(
                      width: 350,
                      child: _buildTextField(
                        "Nome Completo do Aluno",
                        "Ex: João da Silva Santos",
                        _studentNameController,
                      ),
                    ),
                    SizedBox(
                      width: 250,
                      child: _buildTextField(
                        "CPF",
                        "000.000.000-00",
                        _studentCPFController,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 24,
                  runSpacing: 16,
                  children: [
                    SizedBox(
                      width: 250,
                      child: _buildTextField(
                        "Data de Nascimento",
                        "dd/mm/aaaa",
                        _studentBirthDateController,
                      ),
                    ),
                    SizedBox(
                      width: 250,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Turma",
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF334155),
                            ),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            value: _studentClass,
                            decoration: InputDecoration(
                              hintText: "Selecione uma turma",
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: const BorderSide(
                                  color: Color(0xFF5546FF),
                                ),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                            ),
                            items: _listaTurmas
                                .map(
                                  (turma) => DropdownMenuItem(
                                    value: turma,
                                    child: Text(turma),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) =>
                                setState(() => _studentClass = val),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const Divider(height: 40, thickness: 1),
                const Text(
                  "Dados do Responsável",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: EstilosApp.textDark,
                  ),
                ),
                const SizedBox(height: 16),

                Wrap(
                  spacing: 24,
                  runSpacing: 16,
                  children: [
                    SizedBox(
                      width: 350,
                      child: _buildTextField(
                        "Nome do Responsável",
                        "Ex: Maria da Silva Santos",
                        _guardianNameController,
                      ),
                    ),
                    SizedBox(
                      width: 250,
                      child: _buildTextField(
                        "Telefone de Contato",
                        "(00) 00000-0000",
                        _guardianPhoneController,
                        keyboardType: TextInputType.phone,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 32),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : _handleEnrollStudent,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.add, color: Colors.white, size: 20),
                    label: Text(
                      _isSaving ? "A Matricular..." : "Confirmar Matrícula",
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5546FF),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 18,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),

          // TABELA DINÂMICA DE MATRÍCULAS RECENTES VIA FIRESTORE
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: EstilosApp.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.all(24.0),
                  child: Text(
                    "Matrículas Recentes",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: EstilosApp.textDark,
                    ),
                  ),
                ),
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('matriculas')
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(24.0),
                        child: Text(
                          "Nenhuma matrícula registada ainda.",
                          style: TextStyle(color: EstilosApp.textLight),
                        ),
                      );
                    }

                    var docs = snapshot.data!.docs;

                    return SizedBox(
                      width: double.infinity,
                      child: DataTable(
                        headingRowColor: MaterialStateProperty.all(
                          const Color(0xFFF8FAFC),
                        ),
                        dividerThickness: 1,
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
                              "Responsável",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              "Status",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                        rows: docs.map((doc) {
                          var data = doc.data() as Map<String, dynamic>;
                          String aluno = data['aluno'] ?? '';
                          String turma = data['turma'] ?? '';
                          String responsavel = data['responsavel'] ?? '';
                          String status = data['status'] ?? 'Confirmada';

                          return DataRow(
                            cells: [
                              DataCell(
                                Text(
                                  aluno,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              DataCell(Text(turma)),
                              DataCell(Text(responsavel)),
                              DataCell(
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.green.withAlpha(25),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    status,
                                    style: const TextStyle(
                                      color: Colors.green,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ================= 2. DOCUMENTOS DE ALUNOS =================
  Widget _buildDocumentosAlunosView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Documentos de Alunos",
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: EstilosApp.textDark,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            "Gerencie e visualize documentos dos alunos",
            style: TextStyle(color: EstilosApp.textLight),
          ),
          const SizedBox(height: 24),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: EstilosApp.border),
            ),
            child: TextField(
              controller: _searchTermController,
              decoration: const InputDecoration(
                hintText: "Buscar aluno por nome ou CPF...",
                prefixIcon: Icon(Icons.search, color: Colors.grey),
                border: InputBorder.none,
              ),
            ),
          ),
          const SizedBox(height: 24),

          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: EstilosApp.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.all(20.0),
                  child: Text(
                    "Documentos Cadastrados",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: EstilosApp.textDark,
                    ),
                  ),
                ),
                const Divider(height: 1),
                _buildDocItem(
                  "Certidão de Nascimento - João Silva",
                  "Enviado em 20/11/2025",
                  "Aprovado",
                  Colors.green,
                  Icons.check,
                ),
                const Divider(height: 1),
                _buildDocItem(
                  "Histórico Escolar - Maria Santos",
                  "Enviado em 19/11/2025",
                  "Pendente",
                  Colors.orange,
                  Icons.access_time,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ================= 3. DOCUMENTOS DE PROFESSORES =================
  Widget _buildDocumentosProfessoresView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Documentos de Professores",
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: EstilosApp.textDark,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            "Gerencie e visualize documentos dos professores",
            style: TextStyle(color: EstilosApp.textLight),
          ),
          const SizedBox(height: 24),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: EstilosApp.border),
            ),
            child: const TextField(
              decoration: InputDecoration(
                hintText: "Buscar professor por nome ou CPF...",
                prefixIcon: Icon(Icons.search, color: Colors.grey),
                border: InputBorder.none,
              ),
            ),
          ),
          const SizedBox(height: 24),

          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: EstilosApp.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.all(20.0),
                  child: Text(
                    "Documentos Cadastrados",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: EstilosApp.textDark,
                    ),
                  ),
                ),
                const Divider(height: 1),
                _buildDocItem(
                  "Diploma de Graduação - Maria Santos",
                  "Enviado em 15/11/2025",
                  "Aprovado",
                  Colors.green,
                  Icons.check,
                  isProf: true,
                ),
                const Divider(height: 1),
                _buildDocItem(
                  "Certificado de Pós-Graduação - Carlos Oliveira",
                  "Enviado em 14/11/2025",
                  "Aprovado",
                  Colors.green,
                  Icons.check,
                  isProf: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- MÉTODOS AUXILIARES ---
  Widget _buildTextField(
    String label,
    String hint,
    TextEditingController controller, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Color(0xFF334155),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          style: const TextStyle(color: EstilosApp.textDark),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.grey.shade400),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFF5546FF)),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDocItem(
    String titulo,
    String subtitulo,
    String status,
    Color corStatus,
    IconData iconeStatus, {
    bool isProf = false,
  }) {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isProf ? Colors.purple.shade50 : Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.description_outlined,
                  color: isProf ? Colors.purple : Colors.blue,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: EstilosApp.textDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitulo,
                    style: const TextStyle(
                      color: EstilosApp.textLight,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: corStatus.withAlpha(25),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(iconeStatus, size: 14, color: corStatus),
                    const SizedBox(width: 4),
                    Text(
                      status,
                      style: TextStyle(
                        color: corStatus,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.download_outlined, color: Colors.grey),
                tooltip: "Visualizar documento",
              ),
            ],
          ),
        ],
      ),
    );
  }
}
