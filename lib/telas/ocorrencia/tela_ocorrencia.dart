import 'package:flutter/material.dart';

import '../../utils/estilos_app.dart';
import '../base/tela_base.dart';
import 'widget_ocorrencia.dart';

var index = 50;

class TelaOcorrencia extends StatefulWidget {
  const TelaOcorrencia({super.key});

  @override
  State<TelaOcorrencia> createState() => _TelaOcorrenciaState();
}

class _TelaOcorrenciaState extends State<TelaOcorrencia> {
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
                        // Navigator.pop(context);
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

  @override
  Widget build(BuildContext context) {
    return TelaBase(
      appBarTitle: 'Ocorrencia',
      corpo: Column(
        children: [
          EscolaListView(listaTabelaViewRetorno: listaViewTabela()),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // Widget listaViewTabela() {
  //   return Container(
  //     height: 500,
  //     decoration: BoxDecoration(
  //       color: Colors.white,
  //       border: Border.all(color: Colors.grey[300]!, width: 1.0),
  //       borderRadius: BorderRadius.circular(10.0),
  //       boxShadow: [
  //         BoxShadow(
  //           color: Colors.grey.withOpacity(0.3),
  //           spreadRadius: 2,
  //           blurRadius: 5,
  //           offset: Offset(0, 2),
  //         ),
  //       ],
  //     ),
  //     child: Theme(
  //       data: Theme.of(context).copyWith(
  //         highlightColor: Colors.transparent,
  //         splashFactory: InkRipple.splashFactory,
  //       ),
  //       child: ListView.separated(
  //         shrinkWrap: true,
  //         itemCount: 15, // Usando um número fixo para o exemplo
  //         physics: const ClampingScrollPhysics(),
  //         padding:
  //             EdgeInsets.zero, // Removido o padding para melhor alinhamento
  //         itemBuilder: (context, index) {
  //           // AQUI ESTÁ A MUDANÇA: Substituímos ListTile por InkWell + Row
  //           return InkWell(
  //             onTap: () {
  //               abrirEditor(index);
  //             },
  //             hoverColor: Colors.blue[50],
  //             focusColor: Colors.blue[100],
  //             splashColor: Colors.blue.withOpacity(0.2),
  //             child: Padding(
  //               padding: const EdgeInsets.symmetric(
  //                 horizontal: 16.0,
  //                 vertical: 12.0,
  //               ),
  //               child: Row(
  //                 children: [
  //                   // Coluna 1
  //                   Expanded(
  //                     flex: 1, // Ocupa o dobro do espaço da coluna 2
  //                     child: Text('Ocorrência $index'),
  //                   ),
  //                   // Coluna 2
  //                   Expanded(
  //                     flex: 1, // Ocupa o triplo do espaço
  //                     child: Text('Descrição da ocorrência $index'),
  //                   ),
  //                   // Coluna 3 (Exemplo: um Ícone)
  //                   Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
  //                 ],
  //               ),
  //             ),
  //           );
  //         },
  //         separatorBuilder: (context, index) =>
  //             Divider(color: Colors.grey[200], height: 1),
  //       ),
  //     ),
  //   );
  // }

  Widget listaViewTabela() {
    return Container(
      height: 500,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey[300]!, width: 1.0),
        borderRadius: BorderRadius.circular(10.0),
        boxShadow: [
          BoxShadow(
            // ignore: deprecated_member_use
            color: Colors.grey.withOpacity(0.3),
            spreadRadius: 2,
            blurRadius: 5,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          highlightColor: Colors.transparent,
          splashFactory: InkRipple.splashFactory,
        ),
        child: ListView.separated(
          // Use o ListView.builder para criar uma lista dinâmica
          shrinkWrap: true,
          itemCount: index, // Número de ocorrências
          physics: const ClampingScrollPhysics(),
          padding: EdgeInsets.all(10.0),
          itemBuilder: (context, index) {
            return Material(
              type: MaterialType.transparency,
              child: ListTile(
                title: Text('Ocorrência $index'),
                subtitle: Text('Descrição da ocorrência $index'),
                onTap: () {
                  abrirEditor(index);
                },
                hoverColor: Colors.blue[50],
                focusColor: Colors.blue[100],
                // ignore: deprecated_member_use
                splashColor: Colors.blue.withOpacity(0.2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.0),
                ),
              ),
            );
          },
          separatorBuilder: (context, index) =>
              Divider(color: Colors.grey[200], height: 1),
        ),
      ),
    );
  }

  void abrirEditor(int index) {
    String? tituloTitulo;
    String? titulo;
    _mostrarPopupOcorrencia(
      context: context,
      titulo: 'Editor de Ocorrência $index',
      conteudoPersonalizado: Container(
        width: MediaQuery.of(context).size.width * 0.8,
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: InputDecoration(
                labelText: 'Título $tituloTitulo',
                border: OutlineInputBorder(),
              ),
              onChanged: (texto) {
                // Lógica para atualizar o título da ocorrência
                titulo = texto;

                // ignore: avoid_print
                print('Título atualizado: $titulo');
              },
            ),
            const SizedBox(height: 16),
            const TextField(
              maxLines: 4,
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
}
