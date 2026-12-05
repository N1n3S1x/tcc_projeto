import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Mantém todas as telas fora da barra de status (relógio, bateria, câmera) e
/// da barra de navegação do celular.
///
/// As telas do app desenham a própria barra superior (não usam AppBar, que já
/// faria isso), e no Android o Flutter desenha por baixo dessas barras. Sem esta
/// área segura, o menu, o título e o avatar ficariam cobertos pelo relógio e
/// pela câmera, e o botão "Sair" do menu lateral, pela barra de navegação.
/// Aplicada na raiz (MaterialApp.builder), vale também para menus laterais,
/// janelas e a ficha do aluno em tela cheia. No computador e na web as margens
/// são zero e nada muda.
class AreaSeguraDoApp extends StatelessWidget {
  final Widget child;

  const AreaSeguraDoApp({super.key, required this.child});

  /// Faixas brancas com ícones escuros: o relógio e a bateria continuam legíveis.
  static const estiloDasBarras = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark, // Android
    statusBarBrightness: Brightness.light, // iOS
    systemNavigationBarColor: Colors.white,
    systemNavigationBarIconBrightness: Brightness.dark,
  );

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: estiloDasBarras,
      child: ColoredBox(
        color: Colors.white,
        child: SafeArea(child: child),
      ),
    );
  }
}
