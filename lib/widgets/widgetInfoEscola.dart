import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/widgets/calendario/calendario_widget.dart';

class WidgetInfoescola extends StatelessWidget {
  final bool dropAluno;
  final bool dropData;
  final bool bimestre;

  const WidgetInfoescola({
    super.key,
    this.dropAluno = true,
    this.dropData = true,
    this.bimestre = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoEscola(
            dropAluno: dropAluno,
            dropData: dropData,
            bimestre: bimestre,
          ),
        ],
      ),
    );
  }
}

Widget _buildInfoEscola({bool? dropAluno, bool? dropData, bool? bimestre}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Escola:',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 10),
      _buildDropDownMenuRow(
        dropAluno: dropAluno,
        dropData: dropData,
        bimestre: bimestre,
      ),
      const Divider(thickness: 2),
    ],
  );
}

Widget _buildDropDownMenuRow({
  bool? dropAluno,
  bool? dropData,
  bool? bimestre,
}) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.start,
    children: [
      _buildDropDownMenu(label: 'Ano Letivo', entradas: const []),
      const SizedBox(width: 20),
      _buildDropDownMenu(label: 'Turma', entradas: const []),
      const SizedBox(width: 20),
      if (dropAluno == null || dropAluno == true)
        _buildDropDownMenu(label: 'Aluno(a)', entradas: const []),

      if (dropData == null || dropData == true) ...[CalendarioWidget()],

      const SizedBox(width: 20),
    ],
  );
}

Widget _buildDropDownMenu({
  required String? label,
  required List<DropdownMenuEntry<String>>? entradas,
}) {
  String? selectedEscola = 'Escola 1';
  final dropValue = ValueNotifier<String?>(selectedEscola);
  return ValueListenableBuilder<String?>(
    valueListenable: dropValue,
    builder: (BuildContext context, String? value, _) {
      return DropdownMenu(
        // initialSelection: value,
        width: 200,
        dropdownMenuEntries: entradas!,
        onSelected: (String? newValue) {
          dropValue.value = newValue;
        },
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        ),
        label: Text('$label'),
        textStyle: TextStyle(color: Colors.black, fontSize: 16),
        enableFilter: true,
      );
    },
  );
}
