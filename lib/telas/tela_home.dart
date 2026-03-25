import 'package:flutter/material.dart';
import '../widgets/buttons/botoes_home.dart';
import '../widgets/navegador_telas.dart';
import 'base/tela_base.dart';
import 'frequencia/tela_frequencia.dart';
import 'notas/tela_notas.dart';
import 'ocorrencia/tela_ocorrencia.dart';

class TelaHome extends StatelessWidget {
  const TelaHome({super.key});

  @override
  Widget build(BuildContext context) {
    return TelaBase(
      appBarTitle: "Home",
      corpo: Column(
        spacing: 20,
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Text(
            "Olá, Usuário!",
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          Divider(thickness: 2, color: Colors.grey[300]),
          Row(
            spacing: 20,
            mainAxisAlignment: MainAxisAlignment.start,
            textBaseline: TextBaseline.alphabetic,
            textDirection: TextDirection.ltr,
            children: [
              BototesHome(
                texto: "Frequência",
                onPressed: () =>
                    NavegadorTelas().navegarParaTela(context, TelaFrequencia()),
              ),
              BototesHome(
                texto: "Ocorrência",
                onPressed: () =>
                    NavegadorTelas().navegarParaTela(context, TelaOcorrencia()),
              ),
              BototesHome(
                texto: "Notas",
                onPressed: () =>
                    NavegadorTelas().navegarParaTela(context, TelaNotas()),
              ),
            ],
          ),
          Row(
            spacing: 20,
            children: [
              BototesHome(texto: "Conteúdos", onPressed: () => {}),

              BototesHome(texto: "Relatório", onPressed: () => {}),
            ],
          ),
        ],
      ),
    );
  }
}
