import 'package:flutter/material.dart';

class NavegadorTelas extends StatelessWidget {
  /// Navegador de telas para facilitar a navegação entre diferentes telas do aplicativo.
  /// Este widget pode ser usado para encapsular a lógica de navegação e evitar a repetição de código em cada tela.
  /// /// Exemplo de uso:
  /// ```dart
  /// NavegadorTelas().navegarParaTela(context, TelaHome());
  const NavegadorTelas({super.key});

  @override
  Widget build(BuildContext context) {
    return const Placeholder();
  }

  void navegarParaTela(BuildContext context, tela) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => tela));
  }

  void navegarSemRetorno(BuildContext context, Widget tela) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => tela),
    );
  }
}
