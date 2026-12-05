import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/api/api_ia.dart';
import 'package:sistema_tcc_final/service/Model/DataBase/bancoDados.dart';
import 'package:sistema_tcc_final/telas/tela_login.dart';
import 'package:sistema_tcc_final/telas/usuarioProfessor/atividades_publicadas_view.dart';
import 'package:sistema_tcc_final/telas/usuarioProfessor/frequencia_view.dart';
import 'package:sistema_tcc_final/telas/usuarioProfessor/listas_celular.dart';
import 'package:sistema_tcc_final/telas/usuarioProfessor/perfil_professor_view.dart';

// AJUSTE ESTES IMPORTS CONFORME O SEU PROJETO
import 'package:sistema_tcc_final/service/Model/professor/atividade.dart';
import 'package:sistema_tcc_final/service/Model/professor/professor.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';
import 'package:sistema_tcc_final/telas/usuarioProfessor/acoes/professorServices.dart';
// import 'package:sistema_tcc_final/service/professor_service.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';
import 'package:sistema_tcc_final/widgets/buttons/bortaoSair.dart';
import 'package:sistema_tcc_final/widgets/navegador_telas.dart';
import 'package:sistema_tcc_final/widgets/tabela.dart';

// ============================================================================
// ESTRUTURA PRINCIPAL (Com StreamBuilder - Padrão TCC)
// ============================================================================
class TelaProfessor extends StatefulWidget {
  const TelaProfessor({super.key});

  @override
  State<TelaProfessor> createState() => _TelaProfessorState();
}

class _TelaProfessorState extends State<TelaProfessor> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final String _uidLogado = FirebaseAuth.instance.currentUser!.uid;

  int _abaSelecionada = 0;
  bool _isSidebarExpanded = true;

  // Roteia para a tela correta passando os dados reais do professor
  Widget _getTelaAtual(Professor professorData) {
    switch (_abaSelecionada) {
      case 0:
        return LancarNotasView(professor: professorData);
      case 1:
        return LancarAtividadesView(professor: professorData);
      case 2:
        return OcorrenciasView(professor: professorData);
      case 3:
        return TemaDoProjeto(child: FrequenciaView(professor: professorData));
      case 4:
        return TemaDoProjeto(
          child: PerfilProfessorView(professor: professorData),
        );
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    final larguraTela = MediaQuery.of(context).size.width;
    final bool isDesktop = larguraTela > 800;

    // STREAM BUILDER: Escuta o perfil do professor em tempo real
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('professores')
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
              child: Text("Erro: Perfil do professor não encontrado."),
            ),
          );
        }

        // Converte os dados do Firestore para o modelo Professor
        Professor professorLogado = Professor.fromMap(
          snapshot.data!.data() as Map<String, dynamic>,
          snapshot.data!.id,
        );

        // Se a lista vier vazia, garante ao menos um item de aviso
        if (professorLogado.disciplinas.isEmpty) {
          professorLogado.disciplinas = ["Nenhuma disciplina vinculada"];
        }
        if (professorLogado.turmas.isEmpty) {
          professorLogado.turmas = ["Nenhuma turma vinculada"];
        }

        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: EstilosApp.background,
          drawer: isDesktop
              ? null
              : Drawer(
                  child: _construirSidebar(
                    isMobile: true,
                    prof: professorLogado,
                  ),
                ),
          body: Row(
            children: [
              if (isDesktop)
                _construirSidebar(isMobile: false, prof: professorLogado),
              Expanded(
                child: Column(
                  children: [
                    _construirTopBar(
                      isDesktop: isDesktop,
                      prof: professorLogado,
                    ),
                    Expanded(child: _getTelaAtual(professorLogado)),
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

  Widget _construirSidebar({required bool isMobile, required Professor prof}) {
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
                          "Painel Docente",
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
          _construirItemMenu(
            icone: Icons.fact_check_outlined,
            titulo: "Frequência",
            index: 3,
            isMobile: isMobile,
          ),
          _construirItemMenu(
            icone: Icons.person_outline,
            titulo: "Meu perfil",
            index: 4,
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
                  ? _infoUsuarioExpandida(prof)
                  : _infoUsuarioRecolhida(prof),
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

  Widget _infoUsuarioExpandida(Professor prof) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Logado como",
          style: TextStyle(color: EstilosApp.textLightSecundario, fontSize: 12),
        ),
        const SizedBox(height: 4),
        Text(
          prof.nome ?? 'Nome não disponível',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          prof.email ?? 'Email não disponível',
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

  Widget _infoUsuarioRecolhida(Professor prof) {
    return Column(
      children: [
        CircleAvatar(
          backgroundColor: EstilosApp.primary,
          radius: 18,
          child: Text(
            prof.nome?.isNotEmpty == true ? prof.nome![0].toUpperCase() : "P",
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

  Widget _construirTopBar({required bool isDesktop, required Professor prof}) {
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
              "Lançar Notas",
              "Lançar Atividades",
              "Ocorrências",
              "Frequência",
              "Meu perfil",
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
                      prof.nome ?? 'P',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: EstilosApp.textDark,
                      ),
                    ),
                    const Text(
                      "Professor",
                      style: TextStyle(
                        fontSize: 12,
                        color: EstilosApp.textDark,
                      ),
                    ),
                  ],
                ),
              if (isDesktop) const SizedBox(width: 12),
              // O avatar também leva ao "Meu perfil"
              Tooltip(
                message: "Meu perfil",
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => setState(() => _abaSelecionada = 4),
                  child: CircleAvatar(
                    backgroundColor: EstilosApp.primary,
                    child: Text(
                      prof.nome?.isNotEmpty == true
                          ? prof.nome![0].toUpperCase()
                          : "P",
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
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
// TELA 1: LANÇAR NOTAS (Dinâmica e com Tabela Moderna)
// ============================================================================
class LancarNotasView extends StatefulWidget {
  final Professor professor;

  const LancarNotasView({super.key, required this.professor});

  @override
  State<LancarNotasView> createState() => _LancarNotasViewState();
}

class _LancarNotasViewState extends State<LancarNotasView> {
  final ProfessorService _professorService = ProfessorService();

  String? _disciplinaSelecionada;
  String? _turmaSelecionada;
  String _bimestreSelecionado = "1º Bimestre";

  bool _isLoadingTabela = false;
  List<Map<String, dynamic>> _alunosCarregados = [];

  final Map<String, TextEditingController> _controladoresNotas = {};

  @override
  void initState() {
    super.initState();
    if (widget.professor.disciplinas.isNotEmpty) {
      _disciplinaSelecionada = widget.professor.disciplinas.first;
    }
    if (widget.professor.turmas.isNotEmpty) {
      _turmaSelecionada = widget.professor.turmas.first;
    } else {
      _turmaSelecionada = "Nenhuma turma vinculada";
    }

    if (widget.professor.turmas.isNotEmpty &&
        widget.professor.disciplinas.isNotEmpty) {
      _carregarAlunos();
    }
  }

  @override
  void dispose() {
    for (var controller in _controladoresNotas.values) {
      controller.dispose();
    }
    super.dispose();
  }

  int getIndexBimestre() {
    switch (_bimestreSelecionado) {
      case "1º Bimestre":
        return 0;
      case "2º Bimestre":
        return 1;
      case "3º Bimestre":
        return 2;
      case "4º Bimestre":
        return 3;
      default:
        return 0;
    }
  }

  Future<void> _carregarAlunos() async {
    if (_disciplinaSelecionada == null ||
        _turmaSelecionada == null ||
        _turmaSelecionada == "Nenhuma turma vinculada") {
      return;
    }

    setState(() => _isLoadingTabela = true);

    var alunos = await _professorService.buscarAlunosComNotas(
      _turmaSelecionada!,
      _disciplinaSelecionada!,
    );

    int indexBim = getIndexBimestre();
    final antigos = _controladoresNotas.values.toList();
    _controladoresNotas.clear();
    // Os campos da tabela antiga ainda usam estes até a próxima montagem
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final c in antigos) {
        c.dispose();
      }
    });

    for (var aluno in alunos) {
      double notaAtual = aluno['notas'][indexBim];
      _controladoresNotas[aluno['uid']] = TextEditingController(
        // "7,5" como no resto do app (lerNota aceita vírgula e ponto)
        text: notaAtual > 0 ? formatarNota(notaAtual) : '',
      );
    }

    if (mounted) {
      setState(() {
        _alunosCarregados = alunos;
        _isLoadingTabela = false;
      });
    }
  }

  Future<void> _salvarTodasNotas() async {
    if (_disciplinaSelecionada == null ||
        _turmaSelecionada == "Nenhuma turma vinculada") {
      return;
    }
    FocusScope.of(context).unfocus();

    // Confere todas as notas antes de gravar qualquer uma: uma nota fora de
    // 0 a 10 tiraria o aluno do cálculo de risco
    final invalidos = [
      for (final aluno in _alunosCarregados)
        if (_controladoresNotas[aluno['uid']]!.text.trim().isNotEmpty &&
            lerNota(_controladoresNotas[aluno['uid']]!.text) == null)
          '${aluno['nome']}',
    ];
    if (invalidos.isNotEmpty) {
      final nomes = invalidos.length <= 3
          ? invalidos.join(', ')
          : '${invalidos.take(3).join(', ')} e mais ${invalidos.length - 3}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Nota inválida para $nomes. Use um número de 0 a 10. Nenhuma nota foi salva.',
          ),
          backgroundColor: EstilosApp.perigo,
        ),
      );
      return;
    }

    setState(() => _isLoadingTabela = true);
    int indexBim = getIndexBimestre();
    final banco = BancoDados();

    // Grava a nota e recalcula a média de cada aluno alterado, todos em
    // paralelo (antes era um por vez: segundos de espera numa turma cheia)
    Future<bool?> salvar(Map<String, dynamic> aluno) async {
      String uidAluno = aluno['uid'];
      String textoNota = _controladoresNotas[uidAluno]!.text.trim();
      if (textoNota.isEmpty) return null;

      double novaNota = lerNota(textoNota)!; // já conferida acima
      List<double> arrayDeNotasAtual = List<double>.from(aluno['notas']);
      if (novaNota == arrayDeNotasAtual[indexBim]) return null;

      final salvo = await _professorService.atualizarNotaBimestre(
        uidAluno: uidAluno,
        disciplina: _disciplinaSelecionada!,
        indexBimestre: indexBim,
        novaNota: novaNota,
        notasAtuais: arrayDeNotasAtual,
      );
      if (salvo) await banco.recalcularMediaGeral(uidAluno);
      return salvo;
    }

    final resultados = await Future.wait(_alunosCarregados.map(salvar));
    final bool sucessoGeral = !resultados.contains(false);
    final List<String> alterados = [
      for (var i = 0; i < resultados.length; i++)
        if (resultados[i] == true) _alunosCarregados[i]['uid'] as String,
    ];

    // Nota mudou: pede à API o recálculo do risco (uma chamada para a turma)
    String avisoIA = '';
    if (alterados.isNotEmpty) {
      final resumo = await ApiIA.recalcularRiscos(alunoIds: alterados);
      avisoIA = resumo == null
          ? ' O risco será recalculado quando a API de IA responder.'
          : ' Risco recalculado para ${resumo['processados']} aluno(s).';
    }

    await _carregarAlunos();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            sucessoGeral
                ? 'Todas as notas foram salvas com sucesso!$avisoIA'
                : 'Erro ao salvar algumas notas.$avisoIA',
          ),
          backgroundColor: sucessoGeral
              ? EstilosApp.sucesso
              : EstilosApp.perigo,
        ),
      );
    }
  }

  /// Notas alteradas e inválidas, para o aviso e o botão "Salvar notas".
  (int, int) _contarMudancas() {
    final bimestre = getIndexBimestre();
    var alteradas = 0, invalidas = 0;
    for (final aluno in _alunosCarregados) {
      final controlador = _controladoresNotas[aluno['uid']];
      if (controlador == null) continue;
      switch (estadoDaNota(
        controlador.text,
        notaSalvaDoAluno(aluno, bimestre),
      )) {
        case EstadoNota.alterada:
          alteradas++;
        case EstadoNota.invalida:
          invalidas++;
        case EstadoNota.salva || EstadoNota.semNota:
          break;
      }
    }
    return (alteradas, invalidas);
  }

  /// Reconstrói só o aviso e o botão quando uma nota muda.
  Widget _aoMudarNotas(Widget Function(int alteradas, int invalidas) montar) {
    return ListenableBuilder(
      listenable: Listenable.merge(_controladoresNotas.values.toList()),
      builder: (context, _) {
        final (alteradas, invalidas) = _contarMudancas();
        return montar(alteradas, invalidas);
      },
    );
  }

  String _avisoDasNotas(int alteradas, int invalidas, {bool curto = false}) {
    if (invalidas > 0) {
      final n = invalidas == 1
          ? '1 nota inválida'
          : '$invalidas notas inválidas';
      return curto ? n : '$n: corrija antes de salvar';
    }
    if (alteradas > 0) {
      if (curto) {
        return alteradas == 1
            ? '1 nota não salva'
            : '$alteradas notas não salvas';
      }
      return alteradas == 1
          ? '1 nota alterada, ainda não salva'
          : '$alteradas notas alteradas, ainda não salvas';
    }
    return curto ? 'Nenhuma alteração' : '';
  }

  Color _corDoAviso(int alteradas, int invalidas) => invalidas > 0
      ? EstilosApp.perigoTexto
      : alteradas > 0
      ? EstilosApp.avisoTexto
      : EstilosApp.textoSecundario;

  Widget _botaoSalvar(int alteradas, int invalidas, {bool alto = false}) {
    return ElevatedButton.icon(
      onPressed: _isLoadingTabela || alteradas == 0 || invalidas > 0
          ? null
          : _salvarTodasNotas,
      icon: const Icon(Icons.save_outlined, size: 20),
      label: const Text("Salvar notas"),
      style: alto
          ? ElevatedButton.styleFrom(minimumSize: const Size(0, 48))
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Celular: filtros na largura toda, a lista no lugar da tabela e o botão
    // de salvar numa barra fixa embaixo
    final estreito =
        MediaQuery.sizeOf(context).width < larguraMinimaTabelaProfessor;
    final temAlunos = !_isLoadingTabela && _alunosCarregados.isNotEmpty;
    final conteudo = SingleChildScrollView(
      padding: EdgeInsets.all(margemDaTela(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Lançar Notas",
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: EstilosApp.tituloCartao,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            "Registre as notas dos alunos por disciplina e bimestre. As notas vão de 0 a 10.",
            style: TextStyle(color: EstilosApp.textoSecundario),
          ),
          const SizedBox(height: 24),

          // FILTROS
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              SizedBox(
                width: estreito ? double.infinity : 200,
                child: _construirDropdownStateful(
                  "Turma",
                  widget.professor.turmas.isEmpty
                      ? ["Nenhuma turma vinculada"]
                      : widget.professor.turmas,
                  _turmaSelecionada,
                  (val) {
                    _turmaSelecionada = val!;
                    _carregarAlunos();
                  },
                ),
              ),
              SizedBox(
                width: estreito ? double.infinity : 200,
                child: _construirDropdownStateful(
                  "Disciplina",
                  widget.professor.disciplinas,
                  _disciplinaSelecionada,
                  (val) {
                    _disciplinaSelecionada = val;
                    _carregarAlunos();
                  },
                ),
              ),
              SizedBox(
                width: estreito ? double.infinity : 200,
                child: _construirDropdownStateful(
                  "Bimestre",
                  ["1º Bimestre", "2º Bimestre", "3º Bimestre", "4º Bimestre"],
                  _bimestreSelecionado,
                  (val) {
                    _bimestreSelecionado = val!;
                    _carregarAlunos();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          estreito ? _cartaoCelular() : _tabelaDeNotas(),
        ],
      ),
    );
    if (!estreito || !temAlunos) return conteudo;
    return Column(
      children: [
        Expanded(child: conteudo),
        // Barra fixa: o aviso e o botão ficam à vista enquanto a lista rola
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: EstilosApp.border)),
          ),
          child: _aoMudarNotas(
            (alteradas, invalidas) => Row(
              children: [
                Expanded(
                  child: Text(
                    _avisoDasNotas(alteradas, invalidas, curto: true),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: _corDoAviso(alteradas, invalidas),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                _botaoSalvar(alteradas, invalidas, alto: true),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String get _detalheDaTurma =>
      "${_alunosCarregados.length} aluno(s) · "
      "${_disciplinaSelecionada ?? ''} · ${_bimestreSelecionado.toLowerCase()}";

  Widget _tabelaDeNotas() {
    final bimestre = getIndexBimestre();
    const colunas = [
      ColunaTabela("Aluno", flex: 3),
      ColunaTabela("Turma", flex: 1),
      ColunaTabela("Nota (0 a 10)", largura: 140),
      ColunaTabela("Estado", largura: 230),
    ];
    final barra = BarraDaTabela(
      titulo: "Alunos · ${_turmaSelecionada ?? ''}",
      detalhe: _alunosCarregados.isEmpty ? null : _detalheDaTurma,
      acoes: [
        if (_alunosCarregados.isNotEmpty)
          _aoMudarNotas(
            (alteradas, invalidas) => Wrap(
              spacing: 16,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  _avisoDasNotas(alteradas, invalidas),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: _corDoAviso(alteradas, invalidas),
                  ),
                ),
                _botaoSalvar(alteradas, invalidas),
              ],
            ),
          ),
      ],
    );
    if (_isLoadingTabela) {
      return CartaoDaTabela(
        child: Column(
          children: [
            barra,
            const Divider(height: 1, color: EstilosApp.border),
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
        ),
      );
    }
    return TabelaDoSistema(
      colunas: colunas,
      larguraMinima: 640,
      barra: barra,
      vazio: const AvisoDaTabela("Nenhum aluno encontrado nesta turma."),
      linhas: [
        for (final aluno in _alunosCarregados)
          LinhaDaTabela([
            CelulaPessoa(
              nome: '${aluno['nome']}',
              detalhe: 'Matrícula ${aluno['matricula']}',
            ),
            Text(
              _turmaSelecionada ?? '',
              style: const TextStyle(color: EstilosApp.rotuloCampo),
            ),
            CampoNota(
              alunoId: '${aluno['uid']}',
              nomeAluno: '${aluno['nome']}',
              controlador: _controladoresNotas[aluno['uid']]!,
              notaSalva: notaSalvaDoAluno(aluno, bimestre),
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _controladoresNotas[aluno['uid']]!,
              builder: (context, valor, _) => IndicadorEstadoNota(
                estadoDaNota(valor.text, notaSalvaDoAluno(aluno, bimestre)),
              ),
            ),
          ]),
      ],
    );
  }

  /// Celular: o mesmo cartão, com uma linha por aluno no lugar da tabela.
  Widget _cartaoCelular() {
    return CartaoDaTabela(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: EstilosApp.superficieSuave,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 2,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                Text(
                  "Alunos · ${_turmaSelecionada ?? ''}",
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: EstilosApp.tituloCartao,
                  ),
                ),
                if (_alunosCarregados.isNotEmpty)
                  Text(
                    "${_alunosCarregados.length} aluno(s) · nota de 0 a 10",
                    style: const TextStyle(
                      fontSize: 12,
                      color: EstilosApp.textoSecundario,
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, color: EstilosApp.border),
          if (_isLoadingTabela)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_alunosCarregados.isEmpty)
            const AvisoDaTabela("Nenhum aluno encontrado nesta turma.")
          else
            ListaNotasCelular(
              alunos: _alunosCarregados,
              controladores: _controladoresNotas,
              bimestre: getIndexBimestre(),
            ),
        ],
      ),
    );
  }

  Widget _construirDropdownStateful(
    String label,
    List<String> itens,
    String? valorAtual,
    ValueChanged<String?> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 14, color: EstilosApp.textDark),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: itens.contains(valorAtual)
              ? valorAtual
              : (itens.isNotEmpty ? itens.first : null),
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
          onChanged: onChanged,
        ),
      ],
    );
  }
}

// ============================================================================
// TELA 2: LANÇAR ATIVIDADES (Dinâmica com Turmas e Disciplinas do Professor)
// ============================================================================

class LancarAtividadesView extends StatefulWidget {
  final Professor professor;

  const LancarAtividadesView({super.key, required this.professor});

  @override
  State<LancarAtividadesView> createState() => _LancarAtividadesViewState();
}

class _LancarAtividadesViewState extends State<LancarAtividadesView> {
  final ProfessorService _professorService = ProfessorService();

  // Criado uma vez só: reconstruir a tela não pode refazer a consulta
  late final Stream<List<AtividadePublicada>> _atividadesPublicadas =
      _professorService.observarAtividadesPublicadas(
        FirebaseAuth.instance.currentUser!.uid,
      );

  String? _disciplinaSelecionada;
  String? _turmaSelecionada;

  // Controladores de texto para os campos
  final TextEditingController _tituloController = TextEditingController();
  final TextEditingController _descricaoController = TextEditingController();

  // Variáveis para guardar o intervalo de datas
  DateTime? _dataInicio;
  DateTime? _dataFim;

  bool _isPublishing = false;

  @override
  void initState() {
    super.initState();
    if (widget.professor.disciplinas.isNotEmpty) {
      _disciplinaSelecionada = widget.professor.disciplinas.first;
    }
    if (widget.professor.turmas.isNotEmpty) {
      _turmaSelecionada = widget.professor.turmas.first;
    } else {
      _turmaSelecionada = "Nenhuma turma vinculada";
    }
  }

  @override
  void dispose() {
    _tituloController.dispose();
    _descricaoController.dispose();
    super.dispose();
  }

  // Função nativa do Flutter para selecionar um intervalo de datas
  Future<void> _selecionarPeriodo(BuildContext context) async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime(DateTime.now().year + 1),
      helpText: 'SELECIONE O PERÍODO DA ATIVIDADE',
      cancelText: 'CANCELAR',
      confirmText: 'CONFIRMAR',
      saveText: 'SALVAR',
      builder: temaDoSeletorDePeriodo,
    );

    if (picked != null) {
      setState(() {
        _dataInicio = picked.start;
        _dataFim = picked.end;
      });
    }
  }

  // Função formatadora simples (dd/mm/aaaa) para não necessitar de pacotes extras
  String _formatarData(DateTime data) {
    return "${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')}/${data.year}";
  }

  Future<void> _publicar() async {
    // Validações básicas
    if (_turmaSelecionada == null ||
        _turmaSelecionada == "Nenhuma turma vinculada") {
      _mostrarAviso('Selecione uma turma válida.');
      return;
    }
    if (_disciplinaSelecionada == null) {
      _mostrarAviso('Selecione uma disciplina.');
      return;
    }
    if (_tituloController.text.trim().isEmpty) {
      _mostrarAviso('O título da atividade é obrigatório.');
      return;
    }
    if (_dataInicio == null || _dataFim == null) {
      _mostrarAviso('Selecione o período de entrega da atividade.');
      return;
    }

    setState(() => _isPublishing = true);

    // Chama o serviço para gravar no Firestore
    bool sucesso = await _professorService.publicarAtividade(
      turma: _turmaSelecionada!,
      disciplina: _disciplinaSelecionada!,
      titulo: _tituloController.text.trim(),
      descricao: _descricaoController.text.trim(),
      dataInicio: _dataInicio!,
      dataFim: _dataFim!,
      professorUid: FirebaseAuth.instance.currentUser!.uid,
    );

    setState(() => _isPublishing = false);

    if (sucesso) {
      // Limpa os campos após o sucesso
      _tituloController.clear();
      _descricaoController.clear();
      setState(() {
        _dataInicio = null;
        _dataFim = null;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Atividade publicada com sucesso!'),
            backgroundColor: EstilosApp.sucesso,
          ),
        );
      }
    } else {
      _mostrarAviso('Erro ao publicar atividade. Tente novamente.');
    }
  }

  void _mostrarAviso(String mensagem) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(mensagem), backgroundColor: EstilosApp.perigo),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // String dinâmica para mostrar no campo de data
    String textoData = (_dataInicio != null && _dataFim != null)
        ? "${_formatarData(_dataInicio!)} até ${_formatarData(_dataFim!)}"
        : "Clique para selecionar o período";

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
            "Crie e publique atividades para as suas turmas neste semestre",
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
                  "Nova Atividade",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: EstilosApp.tituloCartao,
                  ),
                ),
                const SizedBox(height: 24),

                Wrap(
                  spacing: 24,
                  runSpacing: 16,
                  children: [
                    SizedBox(
                      width: 250,
                      child: _construirDropdown(
                        "Turma Alvo",
                        widget.professor.turmas.isEmpty
                            ? ["Nenhuma turma vinculada"]
                            : widget.professor.turmas,
                        _turmaSelecionada,
                        (val) => setState(() => _turmaSelecionada = val),
                      ),
                    ),
                    SizedBox(
                      width: 250,
                      child: _construirDropdown(
                        "Disciplina",
                        widget.professor.disciplinas,
                        _disciplinaSelecionada,
                        (val) => setState(() => _disciplinaSelecionada = val),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),
                _construirCampoTexto(
                  "Título da Atividade",
                  "Ex: Exercícios sobre equações do 2º grau",
                  controller: _tituloController,
                ),

                const SizedBox(height: 24),
                _construirCampoTexto(
                  "Descrição e Instruções",
                  "Descreva a atividade, os critérios de avaliação e os recursos necessários...",
                  maxLines: 4,
                  controller: _descricaoController,
                ),

                const SizedBox(height: 24),

                // Campo de Data com DateRangePicker
                const SizedBox(height: 24),

                // --- CAMPO DE PERÍODO PROFISSIONAL (DUPLO) ---
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Período de Disponibilidade da Atividade",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: EstilosApp.tituloCartao,
                      ),
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () => _selecionarPeriodo(context),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(
                            0xFFF8FAFC,
                          ), // Fundo cinza/azulado bem suave (estilo Dashboard moderno)
                          border: Border.all(color: EstilosApp.bordaCampo),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: EstilosApp.primariaSuave,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.date_range_rounded,
                                color: EstilosApp.primary,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    (_dataInicio != null && _dataFim != null)
                                        ? "Período Selecionado"
                                        : "Clique para definir as datas",
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: (_dataInicio != null)
                                          ? EstilosApp.primary
                                          : EstilosApp.textoSecundario,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    textoData,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w500,
                                      color: (_dataInicio == null)
                                          ? EstilosApp.textoDica
                                          : EstilosApp.textDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.arrow_forward_ios_rounded,
                              color: EstilosApp.textoSecundario,
                              size: 16,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 32),

                // Botão de Publicar
                Align(
                  alignment: Alignment.centerLeft,
                  child: ElevatedButton.icon(
                    onPressed: _isPublishing ? null : _publicar,
                    icon: _isPublishing
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.send_rounded, color: Colors.white),
                    label: Text(
                      _isPublishing ? "A Publicar..." : "Publicar Atividade",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: EstilosApp.primary,
                      padding: const EdgeInsets.symmetric(
                        vertical: 18,
                        horizontal: 32,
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

          const SizedBox(height: 24),
          TemaDoProjeto(
            child: AtividadesPublicadasView(
              atividades: _atividadesPublicadas,
              acoes: _professorService,
              turmas: widget.professor.turmas,
              disciplinas: widget.professor.disciplinas,
            ),
          ),
        ],
      ),
    );
  }

  // Widgets auxiliares ajustados para receberem controllers
  Widget _construirDropdown(
    String label,
    List<String> itens,
    String? valorAtual,
    ValueChanged<String?> onChanged,
  ) {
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
        DropdownButtonFormField<String>(
          value: itens.contains(valorAtual)
              ? valorAtual
              : (itens.isNotEmpty ? itens.first : null),
          decoration: InputDecoration(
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
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          ),
          items: itens
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _construirCampoTexto(
    String label,
    String hint, {
    int maxLines = 1,
    required TextEditingController controller,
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
        TextField(
          controller: controller,
          maxLines: maxLines,
          style: const TextStyle(color: EstilosApp.rotuloCampo),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: EstilosApp.textoDica),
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

// ============================================================================
// TELA 3: OCORRÊNCIAS (Dinâmica e Integrada ao Firestore)
// ============================================================================
class OcorrenciasView extends StatefulWidget {
  final Professor professor;

  const OcorrenciasView({super.key, required this.professor});

  @override
  State<OcorrenciasView> createState() => _OcorrenciasViewState();
}

class _OcorrenciasViewState extends State<OcorrenciasView> {
  final ProfessorService _professorService = ProfessorService();

  String? _turmaSelecionada;
  Map<String, dynamic>? _alunoSelecionado;
  String _tipoOcorrenciaSelecionada = "Disciplinar";

  final TextEditingController _descricaoController = TextEditingController();

  bool _isLoadingAlunos = false;
  bool _isSaving = false;
  List<Map<String, dynamic>> _alunosDaTurma = [];

  @override
  void initState() {
    super.initState();
    if (widget.professor.turmas.isNotEmpty) {
      _turmaSelecionada = widget.professor.turmas.first;
      _carregarAlunosDaTurma(_turmaSelecionada!);
    }
  }

  @override
  void dispose() {
    _descricaoController.dispose();
    super.dispose();
  }

  Future<void> _carregarAlunosDaTurma(String turma) async {
    setState(() {
      _isLoadingAlunos = true;
      _alunoSelecionado = null;
      _alunosDaTurma = [];
    });

    var alunos = await _professorService.buscarAlunosPorTurma(turma);

    if (mounted) {
      setState(() {
        _alunosDaTurma = alunos;
        if (alunos.isNotEmpty) {
          _alunoSelecionado = alunos.first;
        }
        _isLoadingAlunos = false;
      });
    }
  }

  Future<void> _registrarOcorrencia() async {
    if (_turmaSelecionada == null || _alunoSelecionado == null) {
      _mostrarAviso("Selecione uma turma e um aluno válidos.");
      return;
    }
    if (_descricaoController.text.trim().isEmpty) {
      _mostrarAviso("A descrição da ocorrência é obrigatória.");
      return;
    }

    setState(() => _isSaving = true);

    bool sucesso = await _professorService.registrarOcorrencia(
      alunoUid: _alunoSelecionado!['uid'],
      alunoNome: _alunoSelecionado!['nome'],
      turma: _turmaSelecionada!,
      tipo: _tipoOcorrenciaSelecionada,
      descricao: _descricaoController.text.trim(),
      professorUid: FirebaseAuth.instance.currentUser!.uid,
    );

    setState(() => _isSaving = false);

    if (sucesso) {
      _descricaoController.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Ocorrência registada com sucesso!"),
            backgroundColor: EstilosApp.sucesso,
          ),
        );
      }
    } else {
      _mostrarAviso("Erro ao registar ocorrência. Tente novamente.");
    }
  }

  void _mostrarAviso(String msg) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: EstilosApp.perigo),
      );
    }
  }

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
            "Registe ocorrências disciplinares ou pedagógicas para apoiar o acompanhamento académico",
            style: TextStyle(color: EstilosApp.textDark),
          ),
          const SizedBox(height: 24),

          // CARTÃO DE FORMULÁRIO DE NOVA OCORRÊNCIA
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
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: EstilosApp.tituloCartao,
                  ),
                ),
                const SizedBox(height: 24),

                // FILTROS: Turma e Aluno
                Wrap(
                  spacing: 24,
                  runSpacing: 16,
                  children: [
                    // Dropdown de Turmas do Professor
                    SizedBox(
                      width: 250,
                      child: _construirDropdownGenerico(
                        "Turma",
                        widget.professor.turmas.isEmpty
                            ? ["Nenhuma turma vinculada"]
                            : widget.professor.turmas,
                        _turmaSelecionada,
                        (val) {
                          setState(() => _turmaSelecionada = val);
                          if (val != null) _carregarAlunosDaTurma(val);
                        },
                      ),
                    ),

                    // Dropdown de Alunos filtrados pela turma selecionada
                    SizedBox(
                      width: 300,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Aluno",
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: EstilosApp.rotuloCampo,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _isLoadingAlunos
                              ? const LinearProgressIndicator(
                                  color: EstilosApp.primary,
                                )
                              : DropdownButtonFormField<Map<String, dynamic>>(
                                  value: _alunoSelecionado,
                                  decoration: InputDecoration(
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
                                  items: _alunosDaTurma.map((aluno) {
                                    return DropdownMenuItem<
                                      Map<String, dynamic>
                                    >(
                                      value: aluno,
                                      child: Text(
                                        "${aluno['matricula']} - ${aluno['nome']}",
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (val) =>
                                      setState(() => _alunoSelecionado = val),
                                ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Tipo de Ocorrência
                SizedBox(
                  width: 250,
                  child: _construirDropdownGenerico(
                    "Tipo de Ocorrência",
                    ["Disciplinar", "Pedagógica", "Atraso", "Elogio/Destaque"],
                    _tipoOcorrenciaSelecionada,
                    (val) => setState(() => _tipoOcorrenciaSelecionada = val!),
                  ),
                ),

                const SizedBox(height: 24),

                // Descrição detalhada
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Descrição Detalhada",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: EstilosApp.rotuloCampo,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _descricaoController,
                      maxLines: 4,
                      style: const TextStyle(color: EstilosApp.rotuloCampo),
                      decoration: InputDecoration(
                        hintText: "Descreva detalhadamente o ocorrido...",
                        hintStyle: TextStyle(color: EstilosApp.textoDica),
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
                          borderSide: const BorderSide(
                            color: EstilosApp.primary,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 32),

                // Botão dinâmico alinhado à direita
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : _registrarOcorrencia,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.error_outline, color: Colors.white),
                    label: Text(
                      _isSaving ? "A Registrar..." : "Registar Ocorrência",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: EstilosApp.primary,
                      padding: const EdgeInsets.symmetric(
                        vertical: 18,
                        horizontal: 32,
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

          // SEÇÃO DE OCORRÊNCIAS RECENTES (Via StreamBuilder do Firestore)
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
                  "Ocorrências Recentes Registadas",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: EstilosApp.tituloCartao,
                  ),
                ),
                const SizedBox(height: 16),

                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('ocorrencias')
                      .where(
                        'professorUid',
                        isEqualTo: FirebaseAuth.instance.currentUser!.uid,
                      )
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
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          "Nenhuma ocorrência registada recentemente.",
                          style: TextStyle(color: EstilosApp.textDark),
                        ),
                      );
                    }

                    var docs = snapshot.data!.docs;

                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: docs.length,
                      separatorBuilder: (context, index) =>
                          const Divider(height: 24),
                      itemBuilder: (context, index) {
                        var data = docs[index].data() as Map<String, dynamic>;
                        String aluno = data['alunoNome'] ?? 'Aluno';
                        String turma = data['turma'] ?? '';
                        String tipo = data['tipo'] ?? 'Disciplinar';
                        String desc = data['descricao'] ?? '';

                        bool isDisciplinar =
                            tipo == 'Disciplinar' || tipo == 'Atraso';

                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              isDisciplinar
                                  ? Icons.error_outline
                                  : Icons.check_circle_outline,
                              color: isDisciplinar
                                  ? EstilosApp.perigo
                                  : EstilosApp.sucesso,
                              size: 24,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        "$aluno - $turma",
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                          color: EstilosApp.tituloCartao,
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isDisciplinar
                                              ? EstilosApp.perigoFundo
                                              : EstilosApp.sucessoFundo,
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                        child: Text(
                                          tipo,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: isDisciplinar
                                                ? EstilosApp.perigoTexto
                                                : EstilosApp.sucesso,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    desc,
                                    style: const TextStyle(
                                      color: EstilosApp.textoSecundario,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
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

  Widget _construirDropdownGenerico(
    String label,
    List<String> itens,
    String? valorAtual,
    ValueChanged<String?> onChanged,
  ) {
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
        DropdownButtonFormField<String>(
          value: itens.contains(valorAtual)
              ? valorAtual
              : (itens.isNotEmpty ? itens.first : null),
          decoration: InputDecoration(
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
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          ),
          items: itens
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }
}
