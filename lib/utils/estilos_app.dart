import "package:flutter/material.dart";

class EstilosApp {
  static const Color corPrimaria = Color(0xFF1A237E);
  static const Color corSecundaria = Color(0xFF303F9F);
  static const Color corTerciaria = Color(0xFF3949AB);
  static const Color corQuaternaria = Color(0xFF5C6BC0);
  static const Color corQuintaria = Color(0xFF7986CB);
  static const Color white = Colors.white;
  // Cores Principais
  static const Color azulRoyale = Color(0xFF3366CC);
  static const Color verdeEsmeralda = Color(0xFF2ECC71);
  static const Color laranjaSuave = Color(0xFFFFA726);
  static const Color amareloOuro = Color(0xFFFFEB3B);
  static const Color roxoLavanda = Color(0xFF9575CD);

  // Cores do novo tema (idealmente, mova-as para o seu estilos_app.dart)
  static const Color corFundoApp = Color(0xFFF0F2F5); // Cinza muito claro
  static const Color corPrimariaEscura = Color(
    0xFF1F1F4D,
  ); // Roxo/Marinho da Sidebar
  static const Color corDestaque = Color(0xFF6F42C1); // Roxo Vibrante
  static const Color corSair = Color(0xFFDC3545); // Vermelho

  // Cores de Apoio
  static const Color cinzaClaro = Color(0xFFF5F5F5);
  static const Color cinzaMedio = Color(0xFFBDBDBD);
  static const Color brancoPuro = Color(0xFFFFFFFF);
  static const Color azulCeu = Color(0xFF4FC3F7);
  static const Color verdeMenta = Color.fromARGB(255, 80, 189, 83);
  // Cores de Alerta
  static const Color vermelhoAlerta = Color(0xFFE53935);
  static const Color amareloAlerta = Color(0xFFFDD835);
  static const Color verdeConfirmado = Color(0xFF43A047);
  // Cores de Destaque
  static const Color azulPetroleo = Color(0xFF00695C);
  static const Color rosaCoral = Color(0xFFF06292);

  // Cores Tela Aluno
  static const Color sidebarBg = Color(
    0xFF1F1F4D,
  ); // Roxo escuro da barra lateral
  static const Color primaryPurple = Color(
    0xFF6F42C1,
  ); // Roxo vibrante dos ícones
  static const Color textLight = Colors.white; // Texto claro na barra lateral
  static const Color textDark = Color(
    0xFF333333,
  ); // Texto escuro no painel principal
  static const Color primaryGreen = Color(
    0xFF28A745,
  ); // Verde para "Bom desempenho"
  static const Color primaryYellow = Color(
    0xFFFFA000,
  ); // Amarelo/Laranja para "Atenção"
  static const Color primaryRed = Color(
    0xFFDC3545,
  ); // Vermelho para o botão Sair
  static const Color lightBlueBg = Color(
    0xFFE6F7FF,
  ); // Azul claro para a caixa de informações
  static const Color cardShadow = Color(
    0x20000000,
  ); // Sombra suave para cartões

  static const TextStyle tituloEstilo = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.bold,
    color: Colors.white,
  );

  static const TextStyle subtituloEstilo = TextStyle(
    fontSize: 18,
    color: EstilosApp.corTerciaria,
  );

  //============= Tela Professor =============//

  static const Color primary = Color(
    0xFF4F46E5,
  ); // Roxo vibrante (Botões e Menu ativo)
  static const Color background = Color(0xFFF4F6F8); // Fundo cinza claro
  static const Color redSair = Color(0xFFDC2626); // Vermelho do botão Sair
  static const Color cardBg = Colors.white;
  static const Color border = Color(0xFFE5E7EB);
  static const Color dangerBg = Color(0xFFFEE2E2);
  static const Color dangerText = Color(0xFF991B1B);
  static const Color successBg = Color(0xFFDCFCE7);
  static const Color successText = Color(0xFF166534);
}
