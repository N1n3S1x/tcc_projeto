import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

// AJUSTE ESTES IMPORTS CONFORME O SEU PROJETO
import 'package:sistema_tcc_final/service/Model/secretaria/secretaria.dart';
import 'package:sistema_tcc_final/telas/tela_login.dart';
import 'package:sistema_tcc_final/telas/usuarioScretaria/secretariaServices.dart';
import 'package:sistema_tcc_final/service/escola.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';
import 'package:sistema_tcc_final/widgets/buttons/bortaoSair.dart';
import 'package:sistema_tcc_final/widgets/navegador_telas.dart';

String colecaoFuncionarios = 'funcionarios';

// ============================================================================
// 1. ESTRUTURA PRINCIPAL (Com StreamBuilder)
// ============================================================================
class TelaSecretariaPrincipal extends StatefulWidget {
  const TelaSecretariaPrincipal({super.key});

  @override
  State<TelaSecretariaPrincipal> createState() =>
      _TelaSecretariaPrincipalState();
}

class _TelaSecretariaPrincipalState extends State<TelaSecretariaPrincipal> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // OBTÉM O UID LOGADO AUTOMATICAMENTE
  final String _uidLogado = FirebaseAuth.instance.currentUser!.uid;

  int _abaSelecionada = 0;
  bool _isSidebarExpanded = true;

  // Roteia para a tela correta da Secretaria
  Widget _getTelaAtual() {
    switch (_abaSelecionada) {
      case 0:
        return const TelaSecretaria(activeSection: 'matriculas');
      case 1:
        return const TelaSecretaria(activeSection: 'documentos-alunos');
      case 2:
        return const TelaSecretaria(activeSection: 'documentos-professores');
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    final larguraTela = MediaQuery.of(context).size.width;
    final bool isDesktop = larguraTela > 800;

    // STREAM BUILDER: Escuta o perfil da secretaria em tempo real
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection(colecaoFuncionarios)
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
              child: Text("Erro: Perfil da secretaria não encontrado."),
            ),
          );
        }

        Secretaria secretariaLogada;
        try {
          final data = snapshot.data!.data() as Map<String, dynamic>?;

          if (data == null) {
            return const Scaffold(
              body: Center(child: Text("Documento vazio no Firestore.")),
            );
          }

          secretariaLogada = Secretaria.fromMap(data, snapshot.data!.id);
        } catch (e) {
          return Scaffold(
            body: Center(
              child: Text(
                "Erro no Model Secretaria.fromMap:\n$e",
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
                  child: _construirSidebar(
                    isMobile: true,
                    sec: secretariaLogada,
                  ),
                ),
          body: Row(
            children: [
              if (isDesktop)
                _construirSidebar(isMobile: false, sec: secretariaLogada),
              Expanded(
                child: Column(
                  children: [
                    _construirTopBar(
                      isDesktop: isDesktop,
                      sec: secretariaLogada,
                    ),
                    Expanded(child: _getTelaAtual()),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // --- WIDGETS DA ESTRUTURA PRINCIPAL ---

  Widget _construirSidebar({required bool isMobile, required Secretaria sec}) {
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
                  ? _infoUsuarioExpandida(sec)
                  : _infoUsuarioRecolhida(sec),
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
            hoverColor: EstilosApp.primary.withAlpha(128),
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

  Widget _infoUsuarioExpandida(Secretaria sec) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Logado como",
          style: TextStyle(color: Colors.white54, fontSize: 12),
        ),
        const SizedBox(height: 4),
        Text(
          sec.nome ?? 'Nome não disponível',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          sec.email ?? 'Email não disponível',
          style: const TextStyle(color: Colors.white70, fontSize: 13),
        ),
        const SizedBox(height: 16),
        SizedBox(width: 228, child: BotaoSair1()),
      ],
    );
  }

  Widget _infoUsuarioRecolhida(Secretaria sec) {
    return Column(
      children: [
        CircleAvatar(
          backgroundColor: EstilosApp.primary,
          radius: 18,
          child: Text(
            sec.nome?.isNotEmpty == true ? sec.nome![0].toUpperCase() : "S",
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
          tooltip: "Sair do sistema",
        ),
      ],
    );
  }

  Widget _construirTopBar({required bool isDesktop, required Secretaria sec}) {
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
            [
              "Gestão de Matrículas",
              "Documentos de Alunos",
              "Documentos de Professores",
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
                      sec.nome ?? 'Secretaria',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: EstilosApp.textDark,
                      ),
                    ),
                    const Text(
                      "Administração",
                      style: TextStyle(
                        fontSize: 12,
                        color: EstilosApp.textDark,
                      ),
                    ),
                  ],
                ),
              if (isDesktop) const SizedBox(width: 12),
              CircleAvatar(
                backgroundColor: EstilosApp.primary,
                child: Text(
                  sec.nome?.isNotEmpty == true
                      ? sec.nome![0].toUpperCase()
                      : "S",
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
// 2. TELA DINÂMICA DA SECRETARIA
// ============================================================================
class TelaSecretaria extends StatefulWidget {
  final String activeSection;
  const TelaSecretaria({super.key, required this.activeSection});

  @override
  State<TelaSecretaria> createState() => _TelaSecretariaState();
}

class _TelaSecretariaState extends State<TelaSecretaria> {
  final SecretariaServices _secretariaService = SecretariaServices();

  // A CHAVE GLOBAL AGORA ESTÁ NO SÍTIO CERTO
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _studentNameController = TextEditingController();
  final TextEditingController _studentCPFController = TextEditingController();
  final TextEditingController _studentBirthDateController =
      TextEditingController();
  final TextEditingController _guardianNameController = TextEditingController();
  final TextEditingController _guardianPhoneController =
      TextEditingController();

  String? _studentClass;
  FaixaRenda? _faixaRenda; // null = família preferiu não informar
  bool _isSaving = false;
  final TextEditingController _searchTermController = TextEditingController();

  // Matrículas recentes: carrega 20 por vez (a escola pode ter milhares)
  static const int _passoMatriculas = 20;
  int _limiteMatriculas = _passoMatriculas;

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

  Future<void> _selecionarData(BuildContext context) async {
    final DateTime? dataSelecionada = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(
        const Duration(days: 365 * 6),
      ), // Inicia há 6 anos atrás (idade escolar típica)
      firstDate: DateTime(1900), // Data mínima
      lastDate: DateTime.now(), // Não permite selecionar datas futuras
      helpText: 'SELECIONE A DATA DE NASCIMENTO',
      cancelText: 'CANCELAR',
      confirmText: 'OK',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF5546FF), // Cor do cabeçalho e seleção
              onPrimary: Colors.white, // Cor do texto no cabeçalho
              onSurface: EstilosApp.textDark, // Cor do texto dos dias
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: const Color(
                  0xFF5546FF,
                ), // Cor dos botões Ok/Cancelar
              ),
            ),
          ),
          child: child!,
        );
      },
    );

    if (dataSelecionada != null) {
      // Formata a data para dd/mm/aaaa
      String dia = dataSelecionada.day.toString().padLeft(2, '0');
      String mes = dataSelecionada.month.toString().padLeft(2, '0');
      String ano = dataSelecionada.year.toString();

      setState(() {
        _studentBirthDateController.text = '$dia/$mes/$ano';
      });
    }
  }

  Future<void> _handleEnrollStudent() async {
    // DISPARA A VALIDAÇÃO: Verifica se todos os campos passaram nas regras
    if (!_formKey.currentState!.validate()) {
      _mostrarAviso(
        'Por favor, corrija os campos assinalados em vermelho.',
        Colors.redAccent,
      );
      return;
    }

    if (_studentClass == null) {
      _mostrarAviso('Por favor, selecione uma turma.', Colors.redAccent);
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
      faixaRenda: _faixaRenda,
    );

    setState(() => _isSaving = false);

    if (sucesso) {
      _mostrarAviso('Aluno matriculado com sucesso!', Colors.green);
      _studentNameController.clear();
      _studentCPFController.clear();
      _studentBirthDateController.clear();
      _guardianNameController.clear();
      _guardianPhoneController.clear();
      setState(() {
        _studentClass = null;
        _faixaRenda = null;
      });
    } else {
      _mostrarAviso(
        'Erro ao realizar matrícula. Tente novamente.',
        Colors.redAccent,
      );
    }
  }

  // Faixa de renda familiar: usada pela IA, mas opcional (LGPD: a família
  // pode não informar; a IA então considera a distribuição de renda da base).
  Widget _buildCampoFaixaRenda() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Faixa de renda familiar (opcional)",
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Color(0xFF334155),
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<FaixaRenda?>(
          value: _faixaRenda,
          decoration: InputDecoration(
            hintText: "Prefere não informar",
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          ),
          items: [
            const DropdownMenuItem<FaixaRenda?>(
              value: null,
              child: Text("Prefere não informar"),
            ),
            ...FaixaRenda.values.map(
              (faixa) => DropdownMenuItem<FaixaRenda?>(
                value: faixa,
                child: Text(faixa.descricao),
              ),
            ),
          ],
          onChanged: (valor) => setState(() => _faixaRenda = valor),
        ),
      ],
    );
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

  // ================= 1. MATRÍCULAS =================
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
            style: TextStyle(color: EstilosApp.textDark),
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

                // FORM APLICADO AQUI COM A CHAVE E OS VALIDATORS
                Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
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
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'O nome é obrigatório';
                                }
                                if (value.trim().split(' ').length < 2) {
                                  return 'Introduza o nome completo';
                                }
                                return null;
                              },
                            ),
                          ),
                          SizedBox(
                            width: 250,
                            child: _buildTextField(
                              "CPF",
                              "000.000.000-00",
                              _studentCPFController,
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'O CPF é obrigatório';
                                }
                                if (value.length < 11) return 'CPF inválido';
                                return null;
                              },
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
                            child: SizedBox(
                              width: 250,
                              child: _buildTextField(
                                "Data de Nascimento",
                                "dd/mm/aaaa",
                                _studentBirthDateController,
                                readOnly:
                                    true, // Impede que o teclado do celular abra
                                onTap: () => _selecionarData(
                                  context,
                                ), // Abre o calendário ao clicar
                                suffixIcon: const Icon(
                                  Icons.calendar_today_outlined,
                                  color: Color(0xFF5546FF),
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Data obrigatória';
                                  }
                                  return null;
                                },
                              ),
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
                                  items: turmasDaEscola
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
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Nome do responsável é obrigatório';
                                }
                                if (value.trim().split(' ').length < 2) {
                                  return 'Introduza o nome completo';
                                }
                                return null;
                              },
                            ),
                          ),
                          SizedBox(
                            width: 250,
                            child: _buildTextField(
                              "Telefone de Contato",
                              "(00) 00000-0000",
                              _guardianPhoneController,
                              keyboardType: TextInputType.phone,
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Telefone é obrigatório';
                                }
                                if (value.length < 10) {
                                  return 'Telefone inválido';
                                }
                                return null;
                              },
                            ),
                          ),
                          SizedBox(width: 350, child: _buildCampoFaixaRenda()),
                        ],
                      ),
                    ],
                  ),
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

          // TABELA DE MATRÍCULAS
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
                      .orderBy('data', descending: true)
                      .limit(_limiteMatriculas)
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
                          style: TextStyle(color: EstilosApp.textDark),
                        ),
                      );
                    }

                    var docs = snapshot.data!.docs;
                    final temMais = docs.length >= _limiteMatriculas;

                    final tabela = DataTable(
                      headingRowColor: WidgetStateProperty.all(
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

                        String nomeDoAluno =
                            data['nomeAluno'] ??
                            data['aluno'] ??
                            data['nome'] ??
                            'Não informado';
                        String turma = data['turma'] ?? 'Sem Turma';
                        String nomeDoResponsavel =
                            data['nomeResponsavel'] ??
                            data['responsavel'] ??
                            'Não informado';
                        String status = data['status'] ?? 'Confirmada';

                        return DataRow(
                          cells: [
                            DataCell(
                              Text(
                                nomeDoAluno,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            DataCell(Text(turma)),
                            DataCell(Text(nomeDoResponsavel)),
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
                    );

                    return Column(
                      children: [
                        // Ocupa toda a largura; em telas estreitas (Android)
                        // rola para o lado. Dentro da rolagem lateral a largura
                        // é infinita, então o mínimo vem do LayoutBuilder (um
                        // width: double.infinity aqui deixava a caixa sem tamanho
                        // e causava "Cannot hit test a render box with no size").
                        LayoutBuilder(
                          builder: (context, restricoes) =>
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minWidth: restricoes.maxWidth,
                                  ),
                                  child: tabela,
                                ),
                              ),
                        ),
                        if (temMais)
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: TextButton.icon(
                              onPressed: () => setState(
                                () => _limiteMatriculas += _passoMatriculas,
                              ),
                              icon: const Icon(Icons.expand_more),
                              label: const Text("Carregar mais matrículas"),
                            ),
                          ),
                      ],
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
            style: TextStyle(color: EstilosApp.textDark),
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
            style: TextStyle(color: EstilosApp.textDark),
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
    String? Function(String?)? validator,
    bool readOnly = false, // NOVA PROPRIEDADE
    VoidCallback? onTap, // NOVA PROPRIEDADE
    Widget? suffixIcon, // NOVA PROPRIEDADE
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
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          readOnly: readOnly, // APLICAÇÃO AQUI
          onTap: onTap, // APLICAÇÃO AQUI
          style: const TextStyle(color: EstilosApp.textDark),
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            suffixIcon: suffixIcon, // APLICAÇÃO AQUI
            hintStyle: TextStyle(color: Colors.grey.shade400),
            errorStyle: const TextStyle(
              color: Colors.redAccent,
              fontWeight: FontWeight.bold,
            ),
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
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Colors.redAccent),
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
                      color: EstilosApp.textDark,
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
