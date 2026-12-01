import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/service/Model/aluno/aluno.dart';
import 'package:sistema_tcc_final/service/escola.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';
import 'package:sistema_tcc_final/widgets/buttons/bortaoSair.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart'; // Quando for usar login real

import '../../utils/estilos_app.dart';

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

  @override
  Widget build(BuildContext context) {
    final larguraTela = MediaQuery.of(context).size.width;
    final isMobile = larguraTela < 850;

    String idProcurado =
        FirebaseAuth.instance.currentUser?.uid ?? 'NENHUM_USUARIO';
    print("🔎 PROCURANDO DISCIPLINAS PARA O ALUNO COM UID: $idProcurado");

    return Scaffold(
      key: _scaffoldKey,
      drawer: isMobile ? const Drawer(child: SidebarWidget()) : null,
      backgroundColor: EstilosApp.background,

      // IMPLEMENTAÇÃO DO BANCO DE DADOS AQUI
      // Documento do aluno: diz quais disciplinas ele cursa hoje. A disciplina
      // que ele deixou continua no boletim, marcada como "Encerrada".
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('alunos')
            .doc(alunoIdLogado)
            .snapshots(),
        builder: (context, snapAluno) {
          final dadosAluno = snapAluno.data?.data();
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
              // 1. Tratamento de Carregamento e Erros
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: EstilosApp.primaryPurple,
                  ),
                );
              }
              if (snapshot.hasError) {
                return const Center(child: Text("Erro ao carregar notas."));
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(
                  child: Text("Nenhuma disciplina cadastrada."),
                );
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
              final abaixoDaMedia = subjects
                  .where(
                    (s) =>
                        s.status == SituacaoDisciplina.recuperacao ||
                        s.status == SituacaoDisciplina.reprovado ||
                        (s.status == SituacaoDisciplina.cursando &&
                            s.media! < mediaAprovacao),
                  )
                  .length;

              // 4. Retornando a Interface (agora com dados reais)
              return Row(
                children: [
                  if (!isMobile) const SidebarWidget(),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Cabeçalho (Pode manter o seu Wrap aqui)
                          _construirCabecalho(isMobile),
                          const SizedBox(height: 32),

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
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  // Criei esse método apenas para limpar o build e isolar o seu código do Cabeçalho
  Widget _construirCabecalho(bool isMobile) {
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
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Boletim Escolar',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: EstilosApp.textDark,
                  ),
                ),
                Text(
                  'Confira suas notas e desempenho',
                  style: TextStyle(fontSize: 16, color: Colors.grey),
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
        ? EstilosApp.primaryYellow
        : mediaGeral == null
        ? Colors.grey
        : EstilosApp.primaryGreen;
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
      value: mediaGeral?.toStringAsFixed(1) ?? '—', // Mostra "8.2"
      icon: Icons.book,
      iconColor: EstilosApp.primaryPurple,
      indicator: mediaGeral == null
          ? 'Sem notas lançadas'
          : bomDesempenho
          ? 'Bom desempenho'
          : 'Precisa melhorar',
      indicatorColor: mediaGeral == null
          ? Colors.grey
          : bomDesempenho
          ? EstilosApp.primaryGreen
          : EstilosApp.primaryRed,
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
      iconColor: Colors.blue,
      indicator: 'Total cursado',
      indicatorColor: Colors.grey,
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

class SidebarWidget extends StatelessWidget {
  const SidebarWidget({super.key});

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
              color: const Color(0xFF2D2D6A),
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.all(16),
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
                      style: TextStyle(fontSize: 14, color: Colors.white70),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),

          Material(
            color: EstilosApp.primaryPurple.withAlpha(25),
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Navegando...')));
              },
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Icon(Icons.book, color: EstilosApp.textLight, size: 20),
                    SizedBox(width: 12),
                    Text(
                      'Boletim Escolar',
                      style: TextStyle(
                        fontSize: 16,
                        color: EstilosApp.textLight,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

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
                  color: Colors.white12,
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Logado como',
                      style: TextStyle(fontSize: 14, color: Colors.white70),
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
                        color: Colors.white70,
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
                  style: const TextStyle(fontSize: 16, color: Colors.grey),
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
          return _cartao('—', 'Não foi possível carregar', Colors.grey, null);
        }
        if (!snapshot.hasData) {
          return _cartao('—', 'Carregando...', Colors.grey, null);
        }
        final aluno = Aluno.fromMap(snapshot.data!, '');
        final resumo = ResumoFrequencia(
          percentual: aluno.getFrequencia,
          faltas: aluno.getFaltas,
          aulas: aluno.aulasRegistradas,
        );
        if (resumo.semRegistro) {
          return _cartao(resumo.valor, resumo.detalhe, Colors.grey, null);
        }
        return resumo.abaixoDoMinimo
            ? _cartao(
                resumo.valor,
                resumo.detalhe,
                EstilosApp.primaryRed,
                Icons.warning_amber_rounded,
              )
            : _cartao(
                resumo.valor,
                resumo.detalhe,
                EstilosApp.primaryGreen,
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
      iconColor: Colors.teal,
      indicator: detalhe,
      indicatorColor: cor,
      indicatorIcon: icone,
      onTap: () {},
    );
  }
}

class GradeTableWidget extends StatelessWidget {
  final List<SubjectGrade> subjects;

  const GradeTableWidget({super.key, required this.subjects});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Notas por Disciplina',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: EstilosApp.textDark,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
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
          // ========================================================
          // A SOLUÇÃO: LayoutBuilder + ConstrainedBox
          // ========================================================
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  // Força a tabela a ter, no mínimo, a largura do container pai!
                  constraints: BoxConstraints(minWidth: constraints.maxWidth),
                  child: DataTable(
                    horizontalMargin: 24,
                    columnSpacing: 16,
                    columns: const [
                      DataColumn(label: Text('Disciplina')),
                      DataColumn(label: Text('1º Bimestre'), numeric: true),
                      DataColumn(label: Text('2º Bimestre'), numeric: true),
                      DataColumn(label: Text('3º Bimestre'), numeric: true),
                      DataColumn(label: Text('4º Bimestre'), numeric: true),
                      DataColumn(label: Text('Média'), numeric: true),
                      DataColumn(label: Text('Situação')),
                    ],
                    rows: subjects.map((subject) {
                      return DataRow(
                        onSelectChanged: (selected) {
                          if (selected == true) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Detalhes: ${subject.name}'),
                              ),
                            );
                          }
                        },
                        cells: [
                          DataCell(Text(subject.name)),
                          for (var i = 0; i < bimestresDoAno; i++)
                            DataCell(Text(subject.notaDoBimestre(i))),
                          DataCell(
                            Text(subject.media?.toStringAsFixed(2) ?? '—'),
                          ),
                          DataCell(
                            Container(
                              decoration: BoxDecoration(
                                color: subject.corSituacao.withAlpha(25),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              child: Text(
                                subject.rotuloSituacao,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: subject.corSituacao,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class ImportantInfoWidget extends StatelessWidget {
  const ImportantInfoWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: EstilosApp.lightBlueBg,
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
          const Text('• ', style: TextStyle(fontSize: 16, color: Colors.blue)),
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

  /// "—" quando o bimestre ainda não tem nota (0,0 no banco).
  String notaDoBimestre(int indice) =>
      indice < grades.length && grades[indice] > 0
      ? grades[indice].toStringAsFixed(1)
      : '—';

  Color get corSituacao => encerrada
      ? Colors.grey
      : switch (status) {
          SituacaoDisciplina.aprovado => EstilosApp.primaryGreen,
          SituacaoDisciplina.recuperacao => EstilosApp.primaryYellow,
          SituacaoDisciplina.reprovado => EstilosApp.primaryRed,
          SituacaoDisciplina.cursando ||
          SituacaoDisciplina.semNotas => Colors.grey,
        };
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
