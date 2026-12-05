import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/service/Model/aluno/aluno.dart';
import 'package:sistema_tcc_final/service/escola.dart';
import 'package:sistema_tcc_final/telas/usuarioAluno/perfil_aluno_view.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';
import 'package:sistema_tcc_final/widgets/buttons/bortaoSair.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart'; // Quando for usar login real

import '../../utils/estilos_app.dart';
import '../../widgets/tabela.dart';

class TelaAlunoNotas extends StatefulWidget {
  const TelaAlunoNotas({super.key});

  @override
  State<TelaAlunoNotas> createState() => _TelaAlunoNotasState();
}

class _TelaAlunoNotasState extends State<TelaAlunoNotas> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // // ID simulado do usuário logado (depois você pega do FirebaseAuth.instance.currentUser!.uid)
  // final String alunoIdLogado = "id_do_joao";
  String get alunoIdLogado {
    return FirebaseAuth.instance.currentUser?.uid ?? '';
  }

  int _aba = abaBoletim;

  /// Troca de seção pelo menu (no celular, fecha a gaveta).
  void _irPara(int aba) {
    setState(() => _aba = aba);
    final tela = _scaffoldKey.currentState;
    if (tela?.isDrawerOpen ?? false) tela!.closeDrawer();
  }

  @override
  Widget build(BuildContext context) {
    final larguraTela = MediaQuery.of(context).size.width;
    final isMobile = larguraTela < 850;

    String idProcurado =
        FirebaseAuth.instance.currentUser?.uid ?? 'NENHUM_USUARIO';
    print("🔎 PROCURANDO DISCIPLINAS PARA O ALUNO COM UID: $idProcurado");

    return Scaffold(
      key: _scaffoldKey,
      drawer: isMobile
          ? Drawer(
              child: SidebarWidget(selecionada: _aba, aoSelecionar: _irPara),
            )
          : null,
      backgroundColor: EstilosApp.background,

      // Documento do aluno: diz quais disciplinas ele cursa hoje (a disciplina
      // que ele deixou continua no boletim, como "Encerrada") e traz os dados
      // que aparecem em "Meu perfil".
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('alunos')
            .doc(alunoIdLogado)
            .snapshots(),
        builder: (context, snapAluno) {
          final dadosAluno = snapAluno.data?.data();
          if (_aba == abaPerfilAluno) {
            return _pagina(
              isMobile,
              titulo: 'Meu perfil',
              subtitulo: 'Seu e-mail de acesso e a sua senha',
              conteudo: PerfilAlunoView(
                nome: '${dadosAluno?['nome'] ?? '—'}',
                matricula: '${dadosAluno?['matricula'] ?? '—'}',
                turma: '${dadosAluno?['turma'] ?? '—'}',
                emailAtual: FirebaseAuth.instance.currentUser?.email ?? '—',
              ),
            );
          }
          final cursaHoje = dadosAluno == null
              ? null
              : disciplinasDoAluno(dadosAluno['disciplinas']).toSet();
          return StreamBuilder<QuerySnapshot>(
            // Escuta a subcoleção 'disciplinas' do aluno logado em tempo real
            stream: FirebaseFirestore.instance
                .collection('alunos')
                .doc(alunoIdLogado)
                .collection('disciplinas')
                .snapshots(),
            builder: (context, snapshot) {
              // Toda situação mostra o cabeçalho: no celular é nele que fica o
              // botão do menu (e o caminho para "Meu perfil")
              Widget boletim(Widget conteudo) => _pagina(
                isMobile,
                titulo: 'Boletim Escolar',
                subtitulo: 'Confira suas notas e desempenho',
                conteudo: conteudo,
              );

              // 1. Tratamento de Carregamento e Erros
              if (snapshot.connectionState == ConnectionState.waiting) {
                return boletim(
                  const Center(
                    child: CircularProgressIndicator(color: EstilosApp.primary),
                  ),
                );
              }
              if (snapshot.hasError) {
                return boletim(const Text("Erro ao carregar notas."));
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return boletim(const Text("Nenhuma disciplina cadastrada."));
              }

              // 2. Transformando os dados do Firebase na nossa lista de objetos
              List<SubjectGrade> subjects = snapshot.data!.docs.map((doc) {
                Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

                String nome = data['nome'] ?? 'Desconhecida';
                final notas = notasDosBimestres(data['notas']);

                // Só as notas lançadas contam: bimestre sem nota não é zero
                return SubjectGrade(
                  nome,
                  notas,
                  mediaDasNotasLancadas(notas),
                  SituacaoDisciplina.de(notas),
                  encerrada: cursaHoje != null && !cursaHoje.contains(nome),
                );
              }).toList();

              // 3. Calculando os indicadores gerais para os Cards dinamicamente
              final mediaGeral = mediaDasNotasLancadas(
                subjects.map((s) => s.media).whereType<double>(),
              );
              final abaixoDaMedia = disciplinasAbaixoDaMedia(subjects);

              // 4. Retornando a Interface (agora com dados reais)
              return boletim(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Cartões de Resumo Dinâmicos
                    if (isMobile)
                      Column(
                        children: _construirCardsDeResumo(
                          context,
                          isMobile: true,
                          mediaGeral: mediaGeral,
                          totalDisciplinas: subjects.length,
                          abaixoDaMedia: abaixoDaMedia,
                        ),
                      )
                    else
                      Row(
                        children: _construirCardsDeResumo(
                          context,
                          isMobile: false,
                          mediaGeral: mediaGeral,
                          totalDisciplinas: subjects.length,
                          abaixoDaMedia: abaixoDaMedia,
                        ),
                      ),
                    const SizedBox(height: 32),

                    // Tabela de Notas conectada
                    GradeTableWidget(subjects: subjects),

                    const SizedBox(height: 32),
                    const ImportantInfoWidget(),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  /// Menu lateral (no computador), cabeçalho e conteúdo da seção escolhida.
  Widget _pagina(
    bool isMobile, {
    required String titulo,
    required String subtitulo,
    required Widget conteudo,
  }) {
    return Row(
      children: [
        if (!isMobile) SidebarWidget(selecionada: _aba, aoSelecionar: _irPara),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(isMobile ? 16 : 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _construirCabecalho(
                  isMobile,
                  titulo: titulo,
                  subtitulo: subtitulo,
                ),
                const SizedBox(height: 32),
                conteudo,
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Criei esse método apenas para limpar o build e isolar o seu código do Cabeçalho
  Widget _construirCabecalho(
    bool isMobile, {
    required String titulo,
    required String subtitulo,
  }) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      runSpacing: 16,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isMobile) ...[
              IconButton(
                icon: const Icon(Icons.menu, size: 28),
                color: EstilosApp.textDark,
                onPressed: () => _scaffoldKey.currentState?.openDrawer(),
              ),
              const SizedBox(width: 8),
            ],
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: EstilosApp.textDark,
                  ),
                ),
                Text(
                  subtitulo,
                  style: const TextStyle(
                    fontSize: 16,
                    color: EstilosApp.textoSecundario,
                  ),
                ),
              ],
            ),
          ],
        ),
        // ... (Seu código do InkWell do perfil do usuário continua aqui exatamente igual)
      ],
    );
  }

  // Agora esse método recebe os dados reais calculados
  List<Widget> _construirCardsDeResumo(
    BuildContext context, {
    required bool isMobile,
    required double? mediaGeral,
    required int totalDisciplinas,
    required int abaixoDaMedia,
  }) {
    // Define a cor e ícone da situação geral
    Color corSituacao = abaixoDaMedia > 0
        ? EstilosApp.avisoTexto
        : mediaGeral == null
        ? EstilosApp.textoSecundario
        : EstilosApp.sucesso;
    String txtSituacao = abaixoDaMedia > 0
        ? 'Atenção'
        : mediaGeral == null
        ? 'Aguardando'
        : 'Excelente';
    String descSituacao = abaixoDaMedia > 0
        ? '$abaixoDaMedia abaixo da média'
        : mediaGeral == null
        ? 'Nenhuma nota lançada'
        : 'Tudo em dia';
    final bomDesempenho = mediaGeral != null && mediaGeral >= mediaAprovacao;

    Widget card1 = OverviewCard(
      title: 'Média Geral',
      value: formatarNota(mediaGeral), // "8,2"
      icon: Icons.book,
      iconColor: EstilosApp.primary,
      indicator: mediaGeral == null
          ? 'Sem notas lançadas'
          : bomDesempenho
          ? 'Bom desempenho'
          : 'Precisa melhorar',
      indicatorColor: mediaGeral == null
          ? EstilosApp.textoSecundario
          : bomDesempenho
          ? EstilosApp.sucesso
          : EstilosApp.perigo,
      indicatorIcon: mediaGeral == null
          ? null
          : bomDesempenho
          ? Icons.arrow_upward
          : Icons.arrow_downward,
      onTap: () {},
    );

    Widget card2 = OverviewCard(
      title: 'Disciplinas',
      value: totalDisciplinas.toString(),
      icon: Icons.subject,
      iconColor: EstilosApp.info,
      indicator: 'Total cursado',
      indicatorColor: EstilosApp.textoSecundario,
      onTap: () {},
    );

    Widget card3 = OverviewCard(
      title: 'Situação',
      value: txtSituacao,
      icon: Icons.flash_on,
      iconColor: corSituacao,
      indicator: descSituacao,
      indicatorColor: corSituacao,
      onTap: () {},
    );

    // Frequência: vem do documento do próprio aluno (contadores do diário)
    Widget card4 = CartaoFrequencia(
      dados: FirebaseFirestore.instance
          .collection('alunos')
          .doc(alunoIdLogado)
          .snapshots()
          .map((doc) => doc.data()),
    );

    //Se for Celular
    if (isMobile) {
      return [
        card1,
        const SizedBox(height: 16),
        card2,
        const SizedBox(height: 16),
        card3,
        const SizedBox(height: 16),
        card4,
      ];
    } else {
      return [
        Expanded(child: card1),
        const SizedBox(width: 16),
        Expanded(child: card2),
        const SizedBox(width: 16),
        Expanded(child: card3),
        const SizedBox(width: 16),
        Expanded(child: card4),
      ];
    }
  }
}

/// Seções da tela do aluno (menu lateral).
const int abaBoletim = 0;
const int abaPerfilAluno = 1;

class SidebarWidget extends StatelessWidget {
  final int selecionada;
  final ValueChanged<int>? aoSelecionar;

  const SidebarWidget({
    super.key,
    this.selecionada = abaBoletim,
    this.aoSelecionar,
  });

  Widget _item(IconData icone, String texto, int aba) {
    final ativo = aba == selecionada;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: ativo ? EstilosApp.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => aoSelecionar?.call(aba),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(icone, color: EstilosApp.textLight, size: 20),
                const SizedBox(width: 12),
                Text(
                  texto,
                  style: TextStyle(
                    fontSize: 16,
                    color: EstilosApp.textLight,
                    fontWeight: ativo ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 250,
      color: EstilosApp.sidebarBg,
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Logo e informações superiores
          Container(
            decoration: BoxDecoration(
              color: EstilosApp.sidebarCartao,
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  decoration: const BoxDecoration(
                    color: EstilosApp.primary,
                    shape: BoxShape.circle,
                  ),
                  padding: const EdgeInsets.all(8),
                  child: const Icon(
                    Icons.school,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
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
                        color: EstilosApp.textLightSecundario,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),

          _item(Icons.book, 'Boletim Escolar', abaBoletim),
          _item(Icons.person_outline, 'Meu perfil', abaPerfilAluno),

          const Spacer(),

          // Informações do usuário logado
          // Informações do usuário logado (Dinâmicas)
          FutureBuilder<DocumentSnapshot>(
            // Busca o documento do aluno no Firestore baseado no UID logado
            future: FirebaseFirestore.instance
                .collection('alunos')
                .doc(FirebaseAuth.instance.currentUser?.uid)
                .get(),
            builder: (context, snapshot) {
              // Valores padrão caso ainda esteja carregando ou dê erro
              String nome = 'Carregando...';
              String email =
                  FirebaseAuth.instance.currentUser?.email ??
                  'aluno@escola.com';

              // Se a busca no banco deu certo, extrai o nome
              if (snapshot.connectionState == ConnectionState.done &&
                  snapshot.hasData) {
                var dados = snapshot.data!.data() as Map<String, dynamic>?;
                if (dados != null) {
                  nome = dados['nome'] ?? 'Aluno';
                }
              }

              return Container(
                decoration: BoxDecoration(
                  color: EstilosApp.sidebarCartao,
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Logado como',
                      style: TextStyle(
                        fontSize: 14,
                        color: EstilosApp.textLightSecundario,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      nome, // <-- Nome dinâmico vindo do Firestore
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: EstilosApp.textLight,
                      ),
                    ),
                    Text(
                      email, // <-- E-mail real vindo do Auth
                      style: const TextStyle(
                        fontSize: 14,
                        color: EstilosApp.textLightSecundario,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 16),

          // --- BOTÃO SAIR ---
          BotaoSair1(), // Chama a função que retorna o botão de sair
        ],
      ),
    );
  }
}

// [RESPONSIVIDADE] O Widget OverviewCard teve a propriedade 'Expanded'
// removida de sua raiz principal para que ele possa ser usado na Column do celular sem quebrar.
class OverviewCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color iconColor;
  final String indicator;
  final Color indicatorColor;
  final IconData? indicatorIcon;
  final VoidCallback onTap;

  const OverviewCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.iconColor,
    required this.indicator,
    required this.indicatorColor,
    this.indicatorIcon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity, // Força a ocupar a largura total disponível
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: EstilosApp.cardShadow,
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    color: EstilosApp.textoSecundario,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: EstilosApp.textDark,
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: iconColor.withAlpha(25),
                        shape: BoxShape.circle,
                      ),
                      padding: const EdgeInsets.all(10),
                      child: Icon(icon, color: iconColor, size: 24),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (indicatorIcon != null)
                      Icon(indicatorIcon, color: indicatorColor, size: 16),
                    if (indicatorIcon != null) const SizedBox(width: 4),
                    // Flexible: com quatro cartões lado a lado o texto quebra
                    // a linha em vez de estourar o cartão
                    Flexible(
                      child: Text(
                        indicator,
                        style: TextStyle(
                          fontSize: 14,
                          color: indicatorColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Cartão "Frequência" do boletim: percentual de presença e faltas, em tempo
/// real. Verde no mínimo da LDB (75%) ou acima; vermelho abaixo dele.
class CartaoFrequencia extends StatelessWidget {
  /// Dados do documento `alunos/{id}` (null se ele não existir).
  final Stream<Map<String, dynamic>?> dados;

  const CartaoFrequencia({super.key, required this.dados});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Map<String, dynamic>?>(
      stream: dados,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _cartao(
            '—',
            'Não foi possível carregar',
            EstilosApp.textoSecundario,
            null,
          );
        }
        if (!snapshot.hasData) {
          return _cartao(
            '—',
            'Carregando...',
            EstilosApp.textoSecundario,
            null,
          );
        }
        final aluno = Aluno.fromMap(snapshot.data!, '');
        final resumo = ResumoFrequencia(
          percentual: aluno.getFrequencia,
          faltas: aluno.getFaltas,
          aulas: aluno.aulasRegistradas,
        );
        if (resumo.semRegistro) {
          return _cartao(
            resumo.valor,
            resumo.detalhe,
            EstilosApp.textoSecundario,
            null,
          );
        }
        return resumo.abaixoDoMinimo
            ? _cartao(
                resumo.valor,
                resumo.detalhe,
                EstilosApp.perigo,
                Icons.warning_amber_rounded,
              )
            : _cartao(
                resumo.valor,
                resumo.detalhe,
                EstilosApp.sucesso,
                Icons.check_circle_outline,
              );
      },
    );
  }

  Widget _cartao(String valor, String detalhe, Color cor, IconData? icone) {
    return OverviewCard(
      title: 'Frequência',
      value: valor,
      icon: Icons.event_available,
      iconColor: EstilosApp.primary,
      indicator: detalhe,
      indicatorColor: cor,
      indicatorIcon: icone,
      onTap: () {},
    );
  }
}

/// Abaixo desta largura o boletim vira uma lista de cartões, um por disciplina:
/// a tabela de 7 colunas não cabe no celular e escondia a média e a situação.
const double larguraMinimaTabelaBoletim = 600;

/// Disciplinas com média abaixo de 7,0 (as em curso contam pela parcial).
int disciplinasAbaixoDaMedia(List<SubjectGrade> disciplinas) => disciplinas
    .where(
      (s) =>
          s.status == SituacaoDisciplina.recuperacao ||
          s.status == SituacaoDisciplina.reprovado ||
          (s.status == SituacaoDisciplina.cursando &&
              s.media! < mediaAprovacao),
    )
    .length;

class GradeTableWidget extends StatelessWidget {
  final List<SubjectGrade> subjects;

  const GradeTableWidget({super.key, required this.subjects});

  static const _colunas = [
    ColunaTabela('Disciplina', flex: 3),
    ColunaTabela('1º bim.', largura: 88, numerica: true),
    ColunaTabela('2º bim.', largura: 88, numerica: true),
    ColunaTabela('3º bim.', largura: 88, numerica: true),
    ColunaTabela('4º bim.', largura: 88, numerica: true),
    ColunaTabela('Média', largura: 96, numerica: true),
    ColunaTabela('Situação', largura: 150),
  ];

  /// Aprovado · Recuperação · Reprovado, com as faixas de nota.
  static Widget legenda() => Wrap(
    spacing: 16,
    runSpacing: 6,
    children: [
      PontoStatus(
        'Aprovado: ${formatarNota(mediaAprovacao)} ou mais',
        cor: EstilosApp.riscoBaixo,
      ),
      PontoStatus(
        'Recuperação: ${formatarNota(mediaRecuperacao)} a '
        '${formatarNota(mediaAprovacao - 0.1)}',
        cor: EstilosApp.aviso,
      ),
      PontoStatus(
        'Reprovado: abaixo de ${formatarNota(mediaRecuperacao)}',
        cor: EstilosApp.perigo,
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) =>
          constraints.maxWidth < larguraMinimaTabelaBoletim
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Notas por disciplina',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: EstilosApp.tituloCartao,
                  ),
                ),
                const SizedBox(height: 8),
                legenda(),
                const SizedBox(height: 16),
                for (final subject in subjects)
                  _CartaoDisciplina(subject: subject),
              ],
            )
          : _tabela(),
    );
  }

  Widget _tabela() {
    final media = mediaDasNotasLancadas(
      subjects.map((s) => s.media).whereType<double>(),
    );
    final abaixo = disciplinasAbaixoDaMedia(subjects);
    return TabelaDoSistema(
      colunas: _colunas,
      larguraMinima: 760,
      barra: BarraDaTabela(titulo: 'Notas por disciplina', acoes: [legenda()]),
      linhas: [
        for (final subject in subjects)
          LinhaDaTabela([
            _NomeDisciplina(subject: subject),
            for (var i = 0; i < bimestresDoAno; i++)
              TextoNota(subject.notaOuNada(i)),
            TextoNota(subject.media, tamanho: 15, peso: FontWeight.w700),
            _EtiquetaSituacao(subject: subject),
          ]),
      ],
      rodape: RodapeDaTabela(
        texto:
            '$abaixo de ${subjects.length} disciplina(s) abaixo de '
            '${formatarNota(mediaAprovacao)}',
        acao: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            const Text(
              'Média geral  ',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: EstilosApp.tituloCartao,
              ),
            ),
            TextoNota(media, tamanho: 17, peso: FontWeight.w700),
          ],
        ),
      ),
    );
  }
}

class _NomeDisciplina extends StatelessWidget {
  final SubjectGrade subject;

  const _NomeDisciplina({required this.subject});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          subject.name,
          style: TextStyle(
            fontWeight: FontWeight.w500,
            color: subject.encerrada
                ? EstilosApp.textoSecundario
                : EstilosApp.tituloCartao,
          ),
        ),
        if (subject.encerrada)
          const Text(
            'Saiu da disciplina; as notas continuam valendo',
            style: TextStyle(fontSize: 12, color: EstilosApp.textoSecundario),
          ),
      ],
    );
  }
}

class _EtiquetaSituacao extends StatelessWidget {
  final SubjectGrade subject;

  const _EtiquetaSituacao({required this.subject});

  @override
  Widget build(BuildContext context) {
    final texto = subject.rotuloSituacao;
    if (subject.encerrada) return EtiquetaStatus.neutra(texto);
    return switch (subject.status) {
      SituacaoDisciplina.aprovado => EtiquetaStatus.sucesso(texto),
      SituacaoDisciplina.recuperacao => EtiquetaStatus.aviso(texto),
      SituacaoDisciplina.reprovado => EtiquetaStatus.perigo(texto),
      SituacaoDisciplina.cursando => EtiquetaStatus.info(texto),
      SituacaoDisciplina.semNotas => EtiquetaStatus.neutra(texto),
    };
  }
}

/// Celular: uma disciplina por cartão, com a média e a situação sempre à vista.
class _CartaoDisciplina extends StatelessWidget {
  final SubjectGrade subject;

  const _CartaoDisciplina({required this.subject});

  @override
  Widget build(BuildContext context) {
    return CartaoDaLista(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _NomeDisciplina(subject: subject)),
              const SizedBox(width: 8),
              _EtiquetaSituacao(subject: subject),
            ],
          ),
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 76,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: EstilosApp.superficieSuave,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const RotuloPequeno('Média'),
                      TextoNota(
                        subject.media,
                        tamanho: 22,
                        peso: FontWeight.w700,
                      ),
                    ],
                  ),
                ),
                for (var i = 0; i < bimestresDoAno; i++) ...[
                  const SizedBox(width: 4),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        border: Border.all(color: EstilosApp.border),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '${i + 1}º bim.',
                              style: const TextStyle(
                                fontSize: 11,
                                color: EstilosApp.textoSecundario,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: TextoNota(
                              subject.notaOuNada(i),
                              tamanho: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ImportantInfoWidget extends StatelessWidget {
  const ImportantInfoWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: EstilosApp.infoFundo,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(20.0),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Informações Importantes',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: EstilosApp.textDark,
            ),
          ),
          SizedBox(height: 12),
          BulletPoint(text: 'Média mínima para aprovação: 7.0'),
          BulletPoint(
            text: 'Alunos com média entre 5.0 e 6.9 farão recuperação',
          ),
          BulletPoint(
            text: 'As notas são atualizadas ao final de cada bimestre',
          ),
          BulletPoint(
            text: 'Em caso de dúvidas, procure a coordenação pedagógica',
          ),
        ],
      ),
    );
  }
}

class BulletPoint extends StatelessWidget {
  final String text;

  const BulletPoint({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '• ',
            style: TextStyle(fontSize: 16, color: EstilosApp.info),
          ),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 16, color: EstilosApp.textDark),
            ),
          ),
        ],
      ),
    );
  }
}

class SubjectGrade {
  final String name;
  final List<double> grades;
  final double? media; // null = nenhuma nota lançada
  final SituacaoDisciplina status;
  // O aluno saiu da disciplina: as notas ficam no boletim e na média geral
  final bool encerrada;

  SubjectGrade(
    this.name,
    this.grades,
    this.media,
    this.status, {
    this.encerrada = false,
  });

  String get rotuloSituacao => encerrada ? 'Encerrada' : status.rotulo;

  /// Nota do bimestre, ou null quando ainda não há (0,0 no banco).
  double? notaOuNada(int indice) =>
      indice < grades.length && grades[indice] > 0 ? grades[indice] : null;

  /// "—" quando o bimestre ainda não tem nota.
  String notaDoBimestre(int indice) => formatarNota(notaOuNada(indice));
}

// class SubjectGrades {

//   late Map<String, List<double>> gradesMap;

//   SubjectGrades() {
//     gradesMap = {
//       'Matemática': [7.5, 8.0, 7.0, 8.5],
//       'Português': [9.0, 8.5, 9.0, 9.5],
//       'História': [8.0, 7.5, 8.5, 9.0],
//       'Geografia': [7.0, 7.5, 7.0, 7.5],
//       'Ciências': [6.5, 6.0, 6.5, 6.0],
//       'Educação Física': [9.5, 10.0, 9.5, 10.0],
//       'Inglês': [8.5, 8.0, 8.5, 9.0],
//       'Artes': [9.0, 8.5, 9.0, 8.5],
//     };
//   }
// }
