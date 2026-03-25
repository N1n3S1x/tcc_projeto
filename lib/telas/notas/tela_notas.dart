import 'package:flutter/material.dart';

import '../../widgets/notas_widget.dart';
import '../../widgets/widgetInfoEscola.dart';
import '../base/tela_base.dart';

class TelaNotas extends StatefulWidget {
  const TelaNotas({super.key});

  @override
  State<TelaNotas> createState() => _TelaNotasState();
}

class _TelaNotasState extends State<TelaNotas> {
  @override
  Widget build(BuildContext context) {
    return TelaBase(
      appBarTitle: "Notas",
      corpo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Aqui você pode adicionar widgets específicos para a tela de notas
          WidgetInfoescola(dropAluno: false),
          NotasWidget(),
          // Outros widgets podem ser adicionados aqui
        ],
      ),
    );
  }
}
