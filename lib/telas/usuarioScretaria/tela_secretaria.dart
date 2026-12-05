import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

// AJUSTE ESTES IMPORTS CONFORME O SEU PROJETO
import 'package:sistema_tcc_final/service/Model/DataBase/bancoDados.dart';
import 'package:sistema_tcc_final/service/Model/secretaria/secretaria.dart';
import 'package:sistema_tcc_final/telas/tela_login.dart';
import 'package:sistema_tcc_final/telas/usuarioScretaria/acessos_view.dart';
import 'package:sistema_tcc_final/telas/usuarioScretaria/secretariaServices.dart';
import 'package:sistema_tcc_final/service/escola.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';
import 'package:sistema_tcc_final/widgets/buttons/bortaoSair.dart';
import 'package:sistema_tcc_final/widgets/navegador_telas.dart';
import 'package:sistema_tcc_final/widgets/tabela.dart';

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
        return const TelaSecretaria(activeSection: 'acesso-alunos');
      case 2:
        return const TelaSecretaria(activeSection: 'professores');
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
                style: const TextStyle(color: EstilosApp.perigo, fontSize: 16),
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
                          style: TextStyle(
                            color: EstilosApp.textLightSecundario,
                            fontSize: 14,
                          ),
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
            icone: Icons.vpn_key_outlined,
            titulo: "Acesso Alunos",
            index: 1,
            isMobile: isMobile,
          ),
          _construirItemMenu(
            icone: Icons.badge_outlined,
            titulo: "Professores",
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
          style: TextStyle(color: EstilosApp.textLightSecundario, fontSize: 12),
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
          style: const TextStyle(
            color: EstilosApp.textLightSecundario,
            fontSize: 13,
          ),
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
          icon: const Icon(Icons.exit_to_app, color: EstilosApp.perigo),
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
                  color: EstilosApp.superficieSuave,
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
              "Acesso dos Alunos",
              "Professores",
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
  final TextEditingController _studentEmailController = TextEditingController();
  final TextEditingController _studentBirthDateController =
      TextEditingController();
  final TextEditingController _guardianNameController = TextEditingController();
  final TextEditingController _guardianPhoneController =
      TextEditingController();

  String? _studentClass;
  FaixaRenda? _faixaRenda; // null = família preferiu não informar
  bool _isSaving = false;
  final BancoDados _banco = BancoDados();

  // Matrículas recentes: carrega 20 por vez (a escola pode ter milhares)
  static const int _passoMatriculas = 20;
  int _limiteMatriculas = _passoMatriculas;

  @override
  void dispose() {
    _studentNameController.dispose();
    _studentCPFController.dispose();
    _studentEmailController.dispose();
    _studentBirthDateController.dispose();
    _guardianNameController.dispose();
    _guardianPhoneController.dispose();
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
              primary: EstilosApp.primary, // Cor do cabeçalho e seleção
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
        EstilosApp.perigo,
      );
      return;
    }

    if (_studentClass == null) {
      _mostrarAviso('Por favor, selecione uma turma.', EstilosApp.perigo);
      return;
    }

    setState(() => _isSaving = true);

    bool sucesso = await _secretariaService.matricularAluno(
      nomeAluno: _studentNameController.text.trim(),
      cpf: _studentCPFController.text.trim(),
      email: _studentEmailController.text.trim(),
      dataNascimento: _studentBirthDateController.text.trim(),
      turma: _studentClass!,
      nomeResponsavel: _guardianNameController.text.trim(),
      telefoneResponsavel: _guardianPhoneController.text.trim(),
      faixaRenda: _faixaRenda,
    );

    setState(() => _isSaving = false);

    if (sucesso) {
      _mostrarAviso('Aluno matriculado com sucesso!', EstilosApp.sucesso);
      _studentNameController.clear();
      _studentCPFController.clear();
      _studentEmailController.clear();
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
        EstilosApp.perigo,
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
            color: EstilosApp.rotuloCampo,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<FaixaRenda?>(
          value: _faixaRenda,
          decoration: InputDecoration(
            hintText: "Prefere não informar",
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: EstilosApp.bordaCampo),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: EstilosApp.bordaCampo),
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
    } else if (widget.activeSection == 'acesso-alunos') {
      conteudo = TemaDoProjeto(child: AcessoAlunosView(fonte: _banco));
    } else if (widget.activeSection == 'professores') {
      conteudo = TemaDoProjeto(child: ProfessoresView(fonte: _banco));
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
                          // Opcional: nem todo aluno tem e-mail. Fica nos dados
                          // privados e já vem preenchido ao gerar o acesso dele.
                          SizedBox(
                            width: 350,
                            child: _buildTextField(
                              "E-mail do Aluno (opcional)",
                              "Ex: joao.silva@email.com",
                              _studentEmailController,
                              keyboardType: TextInputType.emailAddress,
                              validator: (value) {
                                final email = value?.trim() ?? '';
                                if (email.isEmpty || emailValido(email)) {
                                  return null;
                                }
                                return 'E-mail inválido';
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
                                  color: EstilosApp.primary,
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
                                    color: EstilosApp.rotuloCampo,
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
                                        color: EstilosApp.bordaCampo,
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(
                                        color: EstilosApp.bordaCampo,
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: const BorderSide(
                                        color: EstilosApp.primary,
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
                      backgroundColor: EstilosApp.primary,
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
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('matriculas')
                .orderBy('data', descending: true)
                .limit(_limiteMatriculas)
                .snapshots(),
            builder: (context, snapshot) {
              const barra = BarraDaTabela(titulo: "Matrículas recentes");
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const CartaoDaTabela(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      barra,
                      Divider(height: 1, color: EstilosApp.border),
                      Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    ],
                  ),
                );
              }
              final docs = snapshot.data?.docs ?? const [];
              final temMais = docs.length >= _limiteMatriculas;
              final matriculas = [
                for (final doc in docs)
                  _Matricula.de(doc.data() as Map<String, dynamic>),
              ];
              final carregarMais = temMais
                  ? RodapeDaTabela(
                      texto: "Mostrando as ${docs.length} mais recentes",
                      acao: OutlinedButton.icon(
                        onPressed: () => setState(
                          () => _limiteMatriculas += _passoMatriculas,
                        ),
                        icon: const Icon(Icons.expand_more),
                        label: const Text("Carregar mais matrículas"),
                      ),
                    )
                  : null;
              return LayoutBuilder(
                builder: (context, limites) {
                  // Celular: um cartão por matrícula
                  if (limites.maxWidth < 600) {
                    return CartaoDaTabela(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          barra,
                          const Divider(height: 1, color: EstilosApp.border),
                          if (matriculas.isEmpty)
                            const AvisoDaTabela(
                              "Nenhuma matrícula registrada ainda.",
                            ),
                          for (final (i, m) in matriculas.indexed) ...[
                            if (i > 0)
                              const Divider(
                                height: 1,
                                color: EstilosApp.border,
                              ),
                            Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: CelulaPessoa(
                                      nome: m.aluno,
                                      detalhe:
                                          "${m.turma} · Responsável: ${m.responsavel}",
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  m.etiqueta(),
                                ],
                              ),
                            ),
                          ],
                          if (carregarMais != null) ...[
                            const Divider(height: 1, color: EstilosApp.border),
                            carregarMais,
                          ],
                        ],
                      ),
                    );
                  }
                  return TabelaDoSistema(
                    larguraMinima: 640,
                    barra: barra,
                    colunas: const [
                      ColunaTabela("Aluno", flex: 3),
                      ColunaTabela("Turma", flex: 2),
                      ColunaTabela("Responsável", flex: 3),
                      ColunaTabela("Status", largura: 150),
                    ],
                    vazio: const AvisoDaTabela(
                      "Nenhuma matrícula registrada ainda.",
                    ),
                    linhas: [
                      for (final m in matriculas)
                        LinhaDaTabela([
                          CelulaPessoa(nome: m.aluno),
                          Text(
                            m.turma,
                            style: const TextStyle(
                              color: EstilosApp.rotuloCampo,
                            ),
                          ),
                          Text(
                            m.responsavel,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: EstilosApp.rotuloCampo,
                            ),
                          ),
                          m.etiqueta(),
                        ]),
                    ],
                    rodape: carregarMais,
                  );
                },
              );
            },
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
            color: EstilosApp.rotuloCampo,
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
            hintStyle: TextStyle(color: EstilosApp.textoDica),
            errorStyle: const TextStyle(
              color: EstilosApp.perigo,
              fontWeight: FontWeight.bold,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: EstilosApp.bordaCampo),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: EstilosApp.bordaCampo),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: EstilosApp.primary),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: EstilosApp.perigo),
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
}

/// Uma linha de "Matrículas recentes" (os nomes dos campos mudaram com o tempo).
class _Matricula {
  final String aluno;
  final String turma;
  final String responsavel;
  final String status;

  const _Matricula(this.aluno, this.turma, this.responsavel, this.status);

  factory _Matricula.de(Map<String, dynamic> dados) => _Matricula(
    dados['nomeAluno'] ?? dados['aluno'] ?? dados['nome'] ?? 'Não informado',
    dados['turma'] ?? 'Sem turma',
    dados['nomeResponsavel'] ?? dados['responsavel'] ?? 'Não informado',
    dados['status'] ?? 'Confirmada',
  );

  /// Confirmada em verde; qualquer outra situação em cinza.
  Widget etiqueta() => status.toLowerCase().startsWith('confirm')
      ? EtiquetaStatus.sucesso(status)
      : EtiquetaStatus.neutra(status);
}
