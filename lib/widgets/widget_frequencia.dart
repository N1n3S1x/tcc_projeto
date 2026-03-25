import 'package:flutter/material.dart';

enum StatusFrequencia { presente, falta, faltaJustificada, nenhum }

// PASSO 2: Crie uma classe para organizar os dados de cada aluno.
class FrequenciaAluno {
  final String id;
  final String nome;
  final String data;
  StatusFrequencia status; // Cada aluno terá seu próprio status

  FrequenciaAluno({
    required this.id,
    required this.nome,
    required this.data,
    this.status = StatusFrequencia.nenhum, // Estado inicial
  });
}

class WidgetFrequencia extends StatefulWidget {
  const WidgetFrequencia({super.key});

  @override
  State<WidgetFrequencia> createState() => _WidgetFrequenciaState();
}

// PASSO 1: Crie um `enum` para representar os estados possíveis da frequência.
// Isso garante que apenas um estado seja possível por vez (evita bugs).

class _WidgetFrequenciaState extends State<WidgetFrequencia> {
  // PASSO 3: Substitua as variáveis antigas pela nova lista de dados.
  // As 3 variáveis booleanas foram removidas.

  // Lista de alunos com seus respectivos estados de frequência
  // ignore: prefer_final_fields
  List<FrequenciaAluno> _dadosFrequencia = List.generate(
    20,
    (index) => FrequenciaAluno(
      id: (index + 1).toString().padLeft(3, '0'),
      nome: 'Aluno Sobrenome ${index + 1}',
      data: '21/08/2025',
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Column(children: [_buildTabelaOcorrencias()]);
  }

  /// Constrói a estrutura principal da tabela: Cabeçalho + Corpo rolável
  Widget _buildTabelaOcorrencias() {
    return Container(
      height: 500, // Altura total da tabela
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade400),
      ),
      child: Column(
        children: [
          _buildCabecalho(),
          Expanded(child: _buildListaTabelaView()),
        ],
      ),
    );
  }

  /// Widget do Cabeçalho
  Widget _buildCabecalho() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[200],
        border: Border(bottom: BorderSide(color: Colors.grey.shade400)),
      ),
      child: Row(
        children: [
          _buildCelulaTabela(isHeader: true, flex: 1, child: Text("ID")),
          _buildCelulaTabela(
            isHeader: true,
            flex: 3,
            child: Text("Nome do Aluno"),
          ),
          _buildCelulaTabela(isHeader: true, flex: 2, child: Text("Data")),
          _buildCelulaTabela(
            isHeader: true,
            flex: 10,
            // Substituímos o Text por uma Row com o título e os botões
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                const Text("Frequência"),
                SizedBox(width: 20), // Espaçamento entre o título e os botões
                Row(
                  children: [
                    TextButton(
                      child: const Text(
                        "P",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      onPressed: () =>
                          _marcarTodosComo(StatusFrequencia.presente),
                    ),
                    TextButton(
                      child: const Text(
                        "F",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      onPressed: () => _marcarTodosComo(StatusFrequencia.falta),
                    ),
                    TextButton(
                      child: const Text(
                        "FJ",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      onPressed: () =>
                          _marcarTodosComo(StatusFrequencia.faltaJustificada),
                    ),
                    // Botão para limpar todas as seleções
                    IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () =>
                          _marcarTodosComo(StatusFrequencia.nenhum),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Widget do Corpo da Tabela (A lista rolável)
  Widget _buildListaTabelaView() {
    return ListView.separated(
      itemCount: _dadosFrequencia.length,
      separatorBuilder: (context, index) =>
          Divider(color: Colors.grey[300], height: 1, thickness: 1),
      itemBuilder: (context, index) {
        final item = _dadosFrequencia[index];
        return Row(
          children: [
            _buildCelulaTabela(flex: 1, child: Text(item.id)),
            _buildCelulaTabela(flex: 3, child: Text(item.nome)),
            _buildCelulaTabela(flex: 2, child: Text(item.data)),
            _buildCelulaTabela(
              flex: 10,
              // PASSO 4: Passe o `index` para a função que constrói os radios.
              // Isso é crucial para saber qual aluno deve ser atualizado.
              child: _buildRadioRow(index),
            ),
          ],
        );
      },
    );
  }

  // PASSO 5: Refatore `_buildCheckBoxRow` para `_buildRadioRow`
  Widget _buildRadioRow(int index) {
    // Pega o aluno específico desta linha
    final aluno = _dadosFrequencia[index];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildRadioOption(
          title: "Presente",
          value: StatusFrequencia.presente,
          groupValue:
              aluno.status, // O valor atual do grupo é o status DO ALUNO
          onChanged: (novoStatus) {
            setState(() {
              // Atualiza o status APENAS do aluno desta linha
              aluno.status = novoStatus!;
            });
          },
        ),
        _buildRadioOption(
          title: "Falta",
          value: StatusFrequencia.falta,
          groupValue: aluno.status,
          onChanged: (novoStatus) {
            setState(() {
              aluno.status = novoStatus!;
            });
          },
        ),
        _buildRadioOption(
          title: "Falta Justificada",
          value: StatusFrequencia.faltaJustificada,
          groupValue: aluno.status,
          onChanged: (novoStatus) {
            setState(() {
              aluno.status = novoStatus!;
            });
          },
        ),
      ],
    );
  }

  // PASSO 6: Crie um construtor para os Radios, em vez dos Checkboxes
  Widget _buildRadioOption({
    required String title,
    required StatusFrequencia value,
    required StatusFrequencia groupValue,
    required ValueChanged<StatusFrequencia?> onChanged,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Radio<StatusFrequencia>(
          value: value,
          groupValue: groupValue,
          onChanged: onChanged,
        ),
        Text(title),
      ],
    );
  }

  // NOVO MÉTODO: Altera o status de todos os alunos na lista
  void _marcarTodosComo(StatusFrequencia status) {
    setState(() {
      for (var aluno in _dadosFrequencia) {
        aluno.status = status;
      }
    });
  }

  /// Célula da Tabela (sem alterações)
  Widget _buildCelulaTabela({
    bool isHeader = false,
    Widget? child,
    required int flex,
  }) {
    return Expanded(
      flex: flex,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(color: Colors.grey.shade300, width: 1),
          ),
        ),
        padding: const EdgeInsets.all(8.0),
        child: DefaultTextStyle(
          style: TextStyle(
            fontWeight: isHeader ? FontWeight.bold : FontWeight.normal,
            color: Colors.black,
          ),
          child: child ?? const SizedBox(),
        ),
      ),
    );
  }
}
