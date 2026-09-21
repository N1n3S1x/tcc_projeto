import 'package:flutter/material.dart';
// import 'package:sistema_tcc_final/telas/base/tela_base.dart';
// import 'package:sistema_tcc_final/telas/reserva/tela_basee.dart';
import 'package:sistema_tcc_final/telas/reserva/tela_basee_reserva1.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/services.dart';
import 'package:sistema_tcc_final/widgets/calendario/calendario_widget.dart';

class TelaProfessorReserva11 extends StatefulWidget {
  const TelaProfessorReserva11({super.key});

  @override
  State<TelaProfessorReserva11> createState() => _TelaProfessorReserva11State();
}

class _TelaProfessorReserva11State extends State<TelaProfessorReserva11> {
  @override
  Widget build(BuildContext context) {
    return const TemplateDashboardBase1(
      appBarTitle: "Tela Professorasdasdaasdasdss",
      telas: [
        LancarNotasDesignView(),
        Center(
          child: Text(
            "Conteúdo da Tela Professor - Reserva adasdasdasasaasad1",
          ),
        ),
        Column(
          children: [
            Center(child: Text("Conteúdo da Tela Professor - Reserva 2")),
            CalendarioWidget(),
          ],
        ),
        Center(child: Text("Conteúdo da Tela Professor - Reserva 2")),
      ],
      titulosAbas: ['Notas', 'Frequência', 'Atividades', "Horários"],
      corpo: Center(child: Text("Conteúdo da Tela Professor - Reserva 1")),
    );
  }
}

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

// ==========================================
// TELA PRINCIPAL (Agora com Estado e Lógica de Filtro)
// ==========================================
class LancarNotasDesignView extends StatefulWidget {
  const LancarNotasDesignView({super.key});

  @override
  State<LancarNotasDesignView> createState() => _LancarNotasDesignViewState();
}

class _LancarNotasDesignViewState extends State<LancarNotasDesignView> {
  // 1. Variáveis de Estado (Memória da tela)
  String turmaSelecionada = "9º A";
  String disciplinaSelecionada = "Matemática";
  String bimestreSelecionado = "1º Bimestre";

  // 2. Simulação de um banco de dados de alunos do sistema
  final List<Map<String, String>> bancoDeAlunos = [
    {"nome": "João Silva", "turma": "9º A"},
    {"nome": "Maria Santos", "turma": "9º A"},
    {"nome": "Pedro Oliveira", "turma": "9º A"},
    {"nome": "Ana Costa", "turma": "9º A"},
    {"nome": "Carlos Souza", "turma": "9º B"},
    {"nome": "Carla Dias", "turma": "9º B"},
    {"nome": "Marcos Paulo", "turma": "8º A"},
    {"nome": "Beatriz Lima", "turma": "8º A"},
    {"nome": "Juliana Alves", "turma": "7º A"},
  ];

  @override
  Widget build(BuildContext context) {
    // 3. A MÁGICA DO FILTRO: Pega apenas os alunos da turma selecionada!
    final alunosFiltrados = bancoDeAlunos
        .where((aluno) => aluno["turma"] == turmaSelecionada)
        .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 4. Passamos os valores atuais e as funções para atualizar os filtros
          CardFiltrosWidget(
            turmaAtual: turmaSelecionada,
            disciplinaAtual: disciplinaSelecionada,
            bimestreAtual: bimestreSelecionado,
            onTurmaChanged: (novaTurma) {
              setState(() => turmaSelecionada = novaTurma!);
            },
            onDisciplinaChanged: (novaDisciplina) {
              setState(() => disciplinaSelecionada = novaDisciplina!);
            },
            onBimestreChanged: (novoBimestre) {
              setState(() => bimestreSelecionado = novoBimestre!);
            },
          ),
          const SizedBox(height: 32),

          // 5. Passamos a lista JÁ FILTRADA para a tabela desenhar
          CardTabelaAlunosWidget(
            turmaNome: turmaSelecionada,
            alunos: alunosFiltrados,
          ),
        ],
      ),
    );
  }
}

// ==========================================
// 1. WIDGET: CARD DE FILTROS
// ==========================================
class CardFiltrosWidget extends StatelessWidget {
  final String turmaAtual;
  final String disciplinaAtual;
  final String bimestreAtual;
  final ValueChanged<String?> onTurmaChanged;
  final ValueChanged<String?> onDisciplinaChanged;
  final ValueChanged<String?> onBimestreChanged;

  const CardFiltrosWidget({
    super.key,
    required this.turmaAtual,
    required this.disciplinaAtual,
    required this.bimestreAtual,
    required this.onTurmaChanged,
    required this.onDisciplinaChanged,
    required this.onBimestreChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300, width: 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: DropdownCustomizadoWidget(
              label: "Turma",
              itens: const ["9º A", "9º B", "8º A", "7º A"],
              valorAtual: turmaAtual, // Recebe do Pai
              onChanged: onTurmaChanged, // Avisa o Pai quando mudar
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            child: DropdownCustomizadoWidget(
              label: "Disciplina",
              itens: const ["Matemática", "Português", "Ciências"],
              valorAtual: disciplinaAtual,
              onChanged: onDisciplinaChanged,
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            child: DropdownCustomizadoWidget(
              label: "Bimestre",
              itens: const [
                "1º Bimestre",
                "2º Bimestre",
                "3º Bimestre",
                "4º Bimestre",
              ],
              valorAtual: bimestreAtual,
              onChanged: onBimestreChanged,
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// 2. WIDGET: CARD DA TABELA DE ALUNOS
// ==========================================
class CardTabelaAlunosWidget extends StatelessWidget {
  final String turmaNome;
  final List<Map<String, String>> alunos;

  const CardTabelaAlunosWidget({
    super.key,
    required this.turmaNome,
    required this.alunos,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300, width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Text(
                "Alunos - $turmaNome", // Título dinâmico baseado no filtro!
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                ),
              ),
            ),
            Divider(height: 1, color: Colors.grey.shade200, thickness: 1),
            SizedBox(
              width: double.infinity,
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(Colors.transparent),
                dividerThickness: 1,
                headingTextStyle: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                  fontSize: 15,
                ),
                dataTextStyle: TextStyle(
                  color: Colors.grey.shade800,
                  fontSize: 14,
                ),
                columns: const [
                  DataColumn(label: Text("Aluno")),
                  DataColumn(label: Text("Turma")),
                  DataColumn(label: Text("Nota (0-10)")),
                ],
                // Geramos as linhas da tabela automaticamente com base na lista filtrada
                rows: alunos.map((aluno) {
                  return _construirLinha(aluno["nome"]!, aluno["turma"]!);
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  DataRow _construirLinha(String nome, String turma) {
    return DataRow(
      cells: [
        DataCell(Text(nome)),
        DataCell(Text(turma)),
        const DataCell(InputNotaWidget()),
      ],
    );
  }
}

// ==========================================
// 3. WIDGET COMPONENTIZADO: DROPDOWN
// (Pode ser usado em qualquer lugar do app!)
// ==========================================

// 1. Mudamos para StatefulWidget
// ==========================================
// 3. WIDGET COMPONENTIZADO: DROPDOWN
// (Agora ele é Stateless e conversa com o Pai perfeitamente!)
// ==========================================
class DropdownCustomizadoWidget extends StatelessWidget {
  final String label;
  final List<String> itens;
  final String valorAtual;
  final ValueChanged<String?> onChanged;

  const DropdownCustomizadoWidget({
    super.key,
    required this.label,
    required this.itens,
    required this.valorAtual,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 44,
          child: DropdownButtonFormField2<String>(
            // 1. Recebe o valor exato que o Pai mandou
            valueListenable: ValueNotifier(valorAtual),

            isExpanded: true,
            dropdownStyleData: DropdownStyleData(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: Colors.white,
              ),
              elevation: 3,
              offset: const Offset(0, -4),
            ),
            iconStyleData: IconStyleData(
              icon: Icon(
                Icons.keyboard_arrow_down,
                color: Colors.grey.shade600,
              ),
            ),
            style: const TextStyle(
              color: Color(0xFF1E293B),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.grey.shade50,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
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
                borderSide: const BorderSide(color: Colors.blueAccent),
              ),
            ),
            items: itens.toSet().toList().map((String e) {
              return DropdownItem<String>(
                value: e,
                child: Text(
                  e,
                  style: const TextStyle(
                    color: Color(0xFF1E293B),
                    fontSize: 14,
                    fontWeight: FontWeight.normal,
                  ),
                ),
              );
            }).toList(),

            // 2. A MÁGICA: Quando alguém clica, ele grita pro Pai avisando!
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
// ==========================================
// 4. WIDGET COMPONENTIZADO: INPUT DE NOTA
// ==========================================

class InputNotaWidget extends StatelessWidget {
  const InputNotaWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 90,
      height: 40,
      alignment: Alignment.centerLeft,
      child: TextField(
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.grey.shade700),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),

        // ==========================================
        // ADICIONAMOS O NOSSO FORMATADOR CUSTOMIZADO
        // ==========================================
        inputFormatters: [
          FilteringTextInputFormatter.allow(
            RegExp(r'[0-9.,]'),
          ), // Continua bloqueando letras
          NotaInputFormatter(), // O nosso limitador de 0 a 10
        ],

        // ====================
        // ESTILIZAÇÃO DO CAMPO DE TEXTO
        // ====================
        decoration: InputDecoration(
          hintText: "0.0",
          hintStyle: TextStyle(color: Colors.grey.shade400),
          contentPadding: EdgeInsets.zero,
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
            borderSide: const BorderSide(color: Colors.blueAccent),
          ),
        ),
      ),
    );
  }
}

// ========================================================
// A CLASSE QUE VERIFICA SE A NOTA É VÁLIDA
// - Permite apenas números de 0 a 10, com no máximo uma casa decimal
// - Se o usuário tentar digitar algo inválido, o campo simplesmente ignora
// ========================================================

class NotaInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // 1. Se o campo estiver vazio, deixa passar
    if (newValue.text.isEmpty) {
      return newValue;
    }

    // 2. Padroniza o texto: troca vírgula por ponto e remove letras/símbolos
    String texto = newValue.text.replaceAll(',', '.');
    texto = texto.replaceAll(RegExp(r'[^0-9.]'), '');

    // 3. Impede que o usuário coloque mais de um ponto (ex: 8..5)
    if ('.'.allMatches(texto).length > 1) {
      return oldValue;
    }

    // 4. Se a primeira coisa digitada for um ponto, converte para "0."
    if (texto.startsWith('.')) {
      texto = '0$texto';
    }

    // ========================================================
    // 5. MÁGICA 3 (A NOVIDADE): Bloqueia o ponto depois do 10
    // Se o professor digitar "10.", apagamos o ponto na mesma hora.
    // ========================================================
    if (texto.startsWith('10.')) {
      return const TextEditingValue(
        text: '10',
        selection: TextSelection.collapsed(
          offset: 2,
        ), // Mantém o cursor travado logo após o zero
      );
    }

    // 6. MÁGICA 1: Auto-Ponto
    // Se o texto tem 2 números e ainda não tem ponto
    if (!texto.contains('.') && texto.length >= 2) {
      // Se NÃO começar com '1' (pois '1' pode ser '10')
      if (texto[0] != '1') {
        texto = '${texto[0]}.${texto.substring(1)}';
      }
    }

    // 7. Transforma o texto em um número matemático (double) para checar o limite
    double? nota = double.tryParse(texto);

    if (nota != null) {
      // 8. MÁGICA 2: Limite Teto de 10
      // Se a pessoa digitar 11, 15, ou colar 99, trava em 10!
      if (nota > 10.0) {
        return const TextEditingValue(
          text: '10',
          selection: TextSelection.collapsed(offset: 2),
        );
      }

      // 9. Limita as casas decimais (impede digitar 9.55)
      if (texto.contains('.')) {
        List<String> partes = texto.split('.');
        if (partes[1].length > 1) {
          return oldValue; // Rejeita a segunda casa decimal
        }
      }

      // 10. Se o nosso código modificou o texto (colocando ponto automático),
      // retornamos o texto modificado e ajustamos o cursor
      if (texto != newValue.text) {
        return TextEditingValue(
          text: texto,
          selection: TextSelection.collapsed(offset: texto.length),
        );
      }

      // Se passou por todas as regras e não precisou de ajuste, deixa passar normal
      return newValue;
    }

    // Caso de falha de conversão
    return oldValue;
  }
}


// ==============================
// 5: widget itens menu personalizado (EXEMPLO DE USO DO NOVO PARÂMETRO 'itensMenu' NA TEMPLATE DASHBOARD)
// ==============================

