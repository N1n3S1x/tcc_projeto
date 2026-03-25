import 'package:flutter/material.dart';

import '../../utils/estilos_app.dart';
import '../../widgets/calendario/calendario_widget.dart';

class EscolaListView extends StatefulWidget {
  final dynamic listaTabelaViewRetorno;

  const EscolaListView({super.key, required this.listaTabelaViewRetorno});

  @override
  State<EscolaListView> createState() => _EscolaListViewState();
}

class _EscolaListViewState extends State<EscolaListView> {
  // Variáveis de estado - inicializadas diretamente
  bool _anoLetivoChecked = false;
  bool _turmaChecked = false;
  bool _alunoChecked = false;
  int index = 10;

  //

  Future<void> _mostrarPopupOcorrencia({
    required BuildContext context,
    String? titulo,
    String? mensagem,
    String? textoBotaoPrincipal,
    String? textoBotaoSecundario,
    VoidCallback? onConfirmar,
    VoidCallback? onCancelar,
    Widget? conteudoPersonalizado,
  }) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Material(
          elevation: 10,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Cabeçalho
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      titulo ?? 'Atenção',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        Navigator.pop(context);
                        onCancelar?.call();
                      },
                    ),
                  ],
                ),

                const Divider(height: 20),

                // Conteúdo
                if (conteudoPersonalizado != null)
                  conteudoPersonalizado
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      mensagem ?? 'Confirma esta ação?',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),

                // Rodapé com ações
                OverflowBar(
                  alignment: MainAxisAlignment.spaceAround,
                  children: [
                    if (textoBotaoSecundario != null)
                      OutlinedButton(
                        onPressed: () {
                          Navigator.pop(context);
                          onCancelar?.call();
                        },
                        child: Text(textoBotaoSecundario),
                      ),

                    ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        onConfirmar?.call();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: EstilosApp.laranjaSuave,
                      ),
                      child: Text(textoBotaoPrincipal ?? 'Confirmar'),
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

  //
  List<DropdownMenuEntry<String>> entradasTurma = [
    const DropdownMenuEntry<String>(value: 'Escola 1', label: ('Escola 1')),
    const DropdownMenuEntry<String>(value: 'Escola 2', label: ('Escola 2')),
    const DropdownMenuEntry<String>(value: 'Escola 3', label: ('Escola 3')),
    const DropdownMenuEntry<String>(value: 'Escola 4', label: ('Escola 4')),
  ];
  List<DropdownMenuEntry<String>> entradasAnoLetivo = [
    const DropdownMenuEntry<String>(value: '2023', label: ('2023')),
    const DropdownMenuEntry<String>(value: '2024', label: ('2024')),
    const DropdownMenuEntry<String>(value: '2025', label: ('2025')),
  ];
  List<DropdownMenuEntry<String>> entradasAluno = [
    const DropdownMenuEntry<String>(value: 'Aluno 1', label: ('Aluno 1')),
    const DropdownMenuEntry<String>(value: 'Aluno 2', label: ('Aluno 2')),
    const DropdownMenuEntry<String>(value: 'Aluno 3', label: ('Aluno 3')),
    const DropdownMenuEntry<String>(value: 'Aluno 4', label: ('Aluno 4')),
  ];

  // Método initState para inicializações mais complexas (se necessário)
  @override
  void initState() {
    super.initState();
    // Exemplo de inicialização que poderia ser feita aqui:
    // _carregarDadosIniciais();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInfoEscola(),
        const SizedBox(height: 20),
        _buildTabelaOcorrencias(
          listaTabelaViewBuild: widget.listaTabelaViewRetorno,
        ),
        const SizedBox(height: 20),
        _buildBotoesAcao(),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildInfoEscola() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Escola:',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        _buildDropDownMenuRow(),
        const Divider(thickness: 2),
      ],
    );
  }

  Widget _buildDropDownMenuRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        _buildDropDownMenu(label: 'Ano Letivo', entradas: entradasAnoLetivo),
        const SizedBox(width: 20),
        _buildDropDownMenu(label: 'Turma', entradas: entradasTurma),
        const SizedBox(width: 20),
        _buildDropDownMenu(label: 'Aluno(a)', entradas: entradasAluno),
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

  // ignore: unused_element
  Widget _buildCheckboxRow() {
    return Row(
      children: [
        _buildCheckbox(
          value: _anoLetivoChecked,
          onChanged: (v) => setState(() => _anoLetivoChecked = v!),
          label: 'Ano Letivo:',
        ),
        const SizedBox(width: 20),
        _buildCheckbox(
          value: _turmaChecked,
          onChanged: (v) => setState(() => _turmaChecked = v!),
          label: 'Turma:',
        ),
        const SizedBox(width: 20),
        _buildCheckbox(
          value: _alunoChecked,
          onChanged: (v) => setState(() => _alunoChecked = v!),
          label: 'Aluno(a):',
        ),
      ],
    );
  }

  Widget _buildCheckbox({
    required bool value,
    required ValueChanged<bool?> onChanged,
    required String label,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Checkbox(value: value, onChanged: onChanged),
        Text(label),
      ],
    );
  }

  Widget _buildTabelaOcorrencias({required Widget listaTabelaViewBuild}) {
    return Container(
      decoration: BoxDecoration(border: Border.all(color: Colors.grey)),
      child: Column(
        children: [
          Table(
            border: TableBorder.all(),
            columnWidths: const {
              0: FlexColumnWidth(2),
              1: FlexColumnWidth(2),
              2: FlexColumnWidth(2),
              // 3: FlexColumnWidth(2),
              // 4: FlexColumnWidth(2),
            },
            children: [
              TableRow(
                decoration: BoxDecoration(color: Colors.grey[200]),
                children: [
                  CalendarioWidget(),

                  _buildCelulaTabela(
                    isHeader: true,
                    child: _buildDropDownMenu(
                      label: "Tipo",
                      entradas: entradasTurma,
                    ),
                  ),
                  // _buildCelulaTabela(isHeader: true),
                  // _buildCelulaTabela(
                  //   child: _buildDropDownMenu(
                  //     label: "label",
                  //     entradas: entradasTurma,
                  //   ),
                  // ),
                  // _buildCelulaTabela(isHeader: true),
                ],
              ),
            ],
          ),
          Container(
            height: 450,
            decoration: const BoxDecoration(
              border: Border(
                left: BorderSide(color: Colors.grey),
                right: BorderSide(color: Colors.grey),
                bottom: BorderSide(color: Colors.grey),
              ),
            ),
            child: listaTabelaViewBuild,
          ),
        ],
      ),
    );
  }

  Widget _buildCelulaTabela({bool isHeader = false, Widget? child}) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Row(children: [if (child != null) child]),
    );
  }

  Widget _buildBotoesAcao() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0),
          child: ElevatedButton(
            onPressed: () => abrirEditor(),
            style: ElevatedButton.styleFrom(minimumSize: const Size(120, 50)),
            child: const Text('Editor'),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0),
          child: ElevatedButton(
            onPressed: () => _confirmarExclusao(),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(120, 50),
              backgroundColor: Colors.red,
            ),
            child: const Text('Excluir'),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0),
          child: ElevatedButton(
            onPressed: () => _mostrarPopupOcorrencia(
              context: context,
              titulo: 'Nova Ocorrência',
              conteudoPersonalizado: Container(
                width: MediaQuery.of(context).size.width * 0.8,
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const TextField(
                      decoration: InputDecoration(
                        labelText: 'Aluno',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const TextField(
                      decoration: InputDecoration(
                        labelText: 'Título',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const TextField(
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Descrição',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const DropdownMenu(
                      label: Text('Tipo de Ocorrência'),
                      dropdownMenuEntries: [
                        DropdownMenuEntry(value: '1', label: 'Disciplinar'),
                        DropdownMenuEntry(value: '2', label: 'Acadêmica'),
                        DropdownMenuEntry(value: '3', label: 'Comportamental'),
                      ],
                    ),
                  ],
                ),
              ),
              textoBotaoPrincipal: 'Registrar',
              textoBotaoSecundario: 'Cancelar',
              onConfirmar: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Nova ocorrência registrada!')),
                );
              },
            ),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(120, 50),
              backgroundColor: EstilosApp.laranjaSuave,
            ),
            child: const Text('Nova Ocorrência'),
          ),
        ),
      ],
    );
  }

  void abrirEditor() {
    _mostrarPopupOcorrencia(
      context: context,
      titulo: 'Editor de Ocorrência',
      conteudoPersonalizado: Container(
        width: MediaQuery.of(context).size.width * 0.8,
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: InputDecoration(
                labelText: 'Título',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 16),
            TextField(
              maxLines: 4,
              decoration: InputDecoration(
                labelText: 'Descrição',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 16),
            DropdownMenu(
              label: Text('Tipo de Ocorrência'),
              dropdownMenuEntries: [
                DropdownMenuEntry(value: '1', label: 'Disciplinar'),
                DropdownMenuEntry(value: '2', label: 'Acadêmica'),
                DropdownMenuEntry(value: '3', label: 'Comportamental'),
              ],
            ),
          ],
        ),
      ),
      textoBotaoPrincipal: 'Salvar',
      textoBotaoSecundario: 'Cancelar',
      onConfirmar: () {
        // Lógica para salvar a ocorrência
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ocorrência salva com sucesso!')),
        );
      },
    );
  }

  void _confirmarExclusao() {
    _mostrarPopupOcorrencia(
      context: context,
      titulo: 'Confirmar Exclusão',
      mensagem:
          'Tem certeza que deseja excluir esta ocorrência?\nEsta ação não pode ser desfeita.',
      textoBotaoPrincipal: 'Excluir',
      textoBotaoSecundario: 'Cancelar',
      onConfirmar: () {
        // Lógica para excluir a ocorrência
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ocorrência excluída com sucesso!')),
        );
      },
    );
  }

  // Widget listaViewTabela() {
  //   return Material(
  //     type: MaterialType.transparency,
  //     borderRadius: BorderRadius.circular(10.0),
  //     clipBehavior: Clip.hardEdge,
  //     child: Container(
  //       height: 500,
  //       decoration: BoxDecoration(
  //         color: Colors.white,
  //         border: Border.all(color: Colors.grey[300]!, width: 1.0),
  //         borderRadius: BorderRadius.circular(10.0),
  //         boxShadow: [
  //           BoxShadow(
  //             color: Colors.grey.withOpacity(0.3),
  //             spreadRadius: 2,
  //             blurRadius: 5,
  //             offset: Offset(0, 2),
  //           ),
  //         ],
  //       ),
  //       child: Theme(
  //         data: Theme.of(context).copyWith(
  //           highlightColor: Colors.transparent,
  //           splashFactory: InkRipple.splashFactory,
  //         ),
  //         child: ListView.separated(
  //           itemCount: index,
  //           padding: EdgeInsets.all(10.0),
  //           itemBuilder: (context, index) {
  //             return Material(
  //               type: MaterialType.transparency,
  //               child: ListTile(
  //                 title: Text('Ocorrência $index'),
  //                 subtitle: Text('Descrição da ocorrência $index'),
  //                 onTap: () {
  //                   Navigator.push(context, newMethod(index));
  //                 },
  //                 hoverColor: Colors.blue[50],
  //                 focusColor: Colors.blue[100],
  //                 splashColor: Colors.blue.withOpacity(0.2),
  //                 shape: RoundedRectangleBorder(
  //                   borderRadius: BorderRadius.circular(8.0),
  //                 ),
  //               ),
  //             );
  //           },
  //           separatorBuilder: (context, index) =>
  //               Divider(color: Colors.grey[200], height: 1),
  //         ),
  //       ),
  //     ),
  //   );
  // }

  MaterialPageRoute<dynamic> newMethod(int ocorrencianum) {
    return MaterialPageRoute(
      builder: (context) => Scaffold(
        appBar: AppBar(title: Text('Detalhes da Ocorrência $ocorrencianum')),
        body: Center(
          child: ElevatedButton(
            onPressed: () {
              _mostrarPopupOcorrencia(
                context: context,
                titulo: 'Detalhes da Ocorrência',
                conteudoPersonalizado: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildInfoItem('Número:', '#$ocorrencianum'),
                      _buildInfoItem('Data:', '15/05/2023'),
                      _buildInfoItem('Tipo:', 'Disciplinar'),
                      _buildInfoItem('Aluno:', 'Aluno $ocorrencianum'),
                      const SizedBox(height: 16),
                      const Text(
                        'Descrição:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const Text(
                        'Descrição detalhada da ocorrência . '
                        'Lorem ipsum dolor sit amet, consectetur adipiscing elit.',
                      ),
                    ],
                  ),
                ),
                textoBotaoPrincipal: 'Fechar',
              );
            },
            child: const Text('Ver Detalhes Completo'),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
