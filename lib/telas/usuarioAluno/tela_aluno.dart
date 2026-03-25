import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/telas/tela_login.dart';
import 'package:sistema_tcc_final/widgets/navegador_telas.dart';

import '../../utils/estilos_app.dart';

class TelaAlunoNotas extends StatelessWidget {
  const TelaAlunoNotas({super.key});

  @override
  Widget build(BuildContext context) {
    // Lista de disciplinas com dados simulados
    final subjects = [
      SubjectGrade('Matemática', [7.5, 8.0, 7.0, 8.5], 7.75, 'Aprovado'),
      SubjectGrade('Português', [9.0, 8.5, 9.0, 9.5], 9.0, 'Aprovado'),
      SubjectGrade('História', [8.0, 7.5, 8.5, 9.0], 8.0, 'Aprovado'),
      SubjectGrade('Geografia', [7.0, 7.5, 7.0, 7.5], 7.25, 'Aprovado'),
      SubjectGrade('Ciências', [6.5, 6.0, 6.5, 6.0], 6.25, 'Recuperação'),
      SubjectGrade('Educação Física', [9.5, 10.0, 9.5, 10.0], 9.75, 'Aprovado'),
      SubjectGrade('Inglês', [8.5, 8.0, 8.5, 9.0], 8.5, 'Aprovado'),
      SubjectGrade('Artes', [9.0, 8.5, 9.0, 8.5], 8.75, 'Aprovado'),
    ];

    return Scaffold(
      body: Row(
        children: [
          // Barra lateral esquerda
          const SidebarWidget(),
          // Painel principal direito
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Cabeçalho do painel principal
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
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
                            'Confira suas notas e desempenho acadêmico',
                            style: TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                        ],
                      ),

                      // --- PERFIL DO USUÁRIO INTERATIVO ---
                      InkWell(
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Abrindo menu de perfil do usuário...',
                              ),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(50),
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Row(
                            children: [
                              Container(
                                decoration: const BoxDecoration(
                                  color: EstilosApp.primaryPurple,
                                  shape: BoxShape.circle,
                                ),
                                padding: const EdgeInsets.all(12),
                                child: const Text(
                                  'J',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'João Silva',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: EstilosApp.textDark,
                                    ),
                                  ),
                                  Text(
                                    'Aluno',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Cartões de visão geral (AGORA INTERATIVOS)
                  Row(
                    children: [
                      OverviewCard(
                        title: 'Média Geral',
                        value: '8.16',
                        icon: Icons.book,
                        iconColor: EstilosApp.primaryPurple,
                        indicator: 'Bom desempenho',
                        indicatorColor: EstilosApp.primaryGreen,
                        indicatorIcon: Icons.arrow_upward,
                        onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Exibindo detalhes da Média Geral'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      OverviewCard(
                        title: 'Disciplinas',
                        value: '8',
                        icon: Icons.book,
                        iconColor: EstilosApp.primaryGreen,
                        indicator: 'Total de matérias',
                        indicatorColor: Colors.grey,
                        onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Acessando lista de Disciplinas'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      OverviewCard(
                        title: 'Situação',
                        value: 'Atenção',
                        icon: Icons.flash_on,
                        iconColor: EstilosApp.primaryYellow,
                        indicator: '1 em recuperação',
                        indicatorColor: EstilosApp.primaryYellow,
                        onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Exibindo matérias em Recuperação'),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  // Tabela de notas
                  GradeTableWidget(subjects: subjects),
                  const SizedBox(height: 32),
                  // Seção de informações importantes
                  const ImportantInfoWidget(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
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

          // --- ITEM DE MENU INTERATIVO ---
          Material(
            color: EstilosApp.primaryPurple.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Navegando para o Boletim...')),
                );
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: const [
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
          Container(
            decoration: BoxDecoration(
              color: Colors.white12,
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.all(16),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Logado como',
                  style: TextStyle(fontSize: 14, color: Colors.white70),
                ),
                SizedBox(height: 4),
                Text(
                  'João Silva',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: EstilosApp.textLight,
                  ),
                ),
                Text(
                  'joao@aluno.com',
                  style: TextStyle(fontSize: 14, color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // --- BOTÃO SAIR INTERATIVO ---
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                NavegadorTelas().navegarSemRetorno(context, const TelaLogin());
                // Aqui você coloca sua lógica real de logout, ex: Navigator.pop()
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Realizando Logout...')),
                );
              },
              icon: const Icon(
                Icons.exit_to_app,
                color: Colors.white,
                size: 20,
              ),
              label: const Text(
                'Sair',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: EstilosApp.primaryRed,
                foregroundColor: Colors
                    .white, // Garante que o ripple effect fique legal no vermelho
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Widget personalizado atualizado para suportar cliques (InkWell)
class OverviewCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color iconColor;
  final String indicator;
  final Color indicatorColor;
  final IconData? indicatorIcon;
  final VoidCallback onTap; // Recebe a função de clique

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
    return Expanded(
      child: Container(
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
        // Adicionando o Material e InkWell para dar feedback visual na caixa inteira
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
                          color: iconColor.withOpacity(0.1),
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
                      Text(
                        indicator,
                        style: TextStyle(
                          fontSize: 14,
                          color: indicatorColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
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
          width: double.infinity, // Ocupar toda a largura disponível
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
            // Usado o inkwell interno no datarow (padrão do flutter) deixando a tabela interativa
            rows: subjects.map((subject) {
              return DataRow(
                onSelectChanged: (selected) {
                  if (selected == true) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Detalhes da disciplina: ${subject.name}',
                        ),
                      ),
                    );
                  }
                },
                cells: [
                  DataCell(Text(subject.name)),
                  DataCell(Text(subject.grades[0].toStringAsFixed(1))),
                  DataCell(Text(subject.grades[1].toStringAsFixed(1))),
                  DataCell(Text(subject.grades[2].toStringAsFixed(1))),
                  DataCell(Text(subject.grades[3].toStringAsFixed(1))),
                  DataCell(Text(subject.media.toStringAsFixed(2))),
                  DataCell(
                    Container(
                      decoration: BoxDecoration(
                        color: subject.status == 'Aprovado'
                            ? EstilosApp.primaryGreen.withOpacity(0.1)
                            : EstilosApp.primaryYellow.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Text(
                        subject.status,
                        style: TextStyle(
                          fontSize: 14,
                          color: subject.status == 'Aprovado'
                              ? EstilosApp.primaryGreen
                              : EstilosApp.primaryYellow,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Informações Importantes',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: EstilosApp.textDark,
            ),
          ),
          const SizedBox(height: 12),
          const BulletPoint(text: 'Média mínima para aprovação: 7.0'),
          const BulletPoint(
            text: 'Alunos com média entre 5.0 e 6.9 farão recuperação',
          ),
          const BulletPoint(
            text: 'As notas são atualizadas ao final de cada bimestre',
          ),
          const BulletPoint(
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
    return Row(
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
    );
  }
}

class SubjectGrade {
  final String name;
  final List<double> grades;
  final double media;
  final String status;

  SubjectGrade(this.name, this.grades, this.media, this.status);
}
