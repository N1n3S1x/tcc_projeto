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

  //============= Tema do projeto =============//
  // As telas originais definem cor e forma widget a widget. Este tema reúne esse
  // mesmo padrão para as telas que usam os widgets sem estilo próprio.

  static const Color destaque = Color(
    0xFF5546FF,
  ); // Botões de Professor e Secretaria
  static const Color destaqueDiretoria = Color(0xFF6366F1);
  static const Color destaqueSuave = Color(0xFFEEF2FF);
  static const Color rotuloCampo = Color(0xFF334155);
  static const Color tituloCartao = Color(0xFF0F172A);

  static ThemeData tema(ThemeData base, {Color cor = destaque}) {
    final raio = BorderRadius.circular(8);
    final forma = RoundedRectangleBorder(borderRadius: raio);
    const padding = EdgeInsets.symmetric(horizontal: 20, vertical: 14);
    // Estes estilos substituem o texto inteiro: partir do tema mantém a fonte do app
    final titulo = base.textTheme.titleLarge!.copyWith(
      fontWeight: FontWeight.bold,
    );
    final rotulo = base.textTheme.labelLarge!;
    OutlineInputBorder contorno(Color cor, {double largura = 1}) =>
        OutlineInputBorder(
          borderRadius: raio,
          borderSide: BorderSide(color: cor, width: largura),
        );

    return base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        primary: cor,
        onPrimary: Colors.white,
        secondary: cor,
        onSecondary: Colors.white,
        primaryContainer: destaqueSuave,
        onPrimaryContainer: cor,
        secondaryContainer: destaqueSuave,
        onSecondaryContainer: cor,
        surface: Colors.white,
        surfaceTint: Colors.transparent,
        onSurface: textDark,
        outline: border,
        outlineVariant: border,
      ),
      scaffoldBackgroundColor: background,
      canvasColor: Colors.white,
      dividerColor: border,
      textTheme: base.textTheme.apply(
        bodyColor: textDark,
        displayColor: textDark,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: textDark,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: const Border(bottom: BorderSide(color: border)),
        iconTheme: const IconThemeData(color: primary),
        titleTextStyle: titulo.copyWith(fontSize: 20, color: textDark),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: cor,
          foregroundColor: Colors.white,
          iconColor: Colors.white,
          elevation: 0,
          padding: padding,
          shape: forma,
          textStyle: rotulo.copyWith(fontWeight: FontWeight.bold),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: cor,
          iconColor: cor,
          side: BorderSide(color: cor),
          padding: padding,
          shape: forma,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: cor,
          iconColor: cor,
          shape: forma,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: contorno(Colors.grey.shade300),
        enabledBorder: contorno(Colors.grey.shade300),
        focusedBorder: contorno(cor),
        errorBorder: contorno(Colors.redAccent),
        focusedErrorBorder: contorno(Colors.redAccent, largura: 2),
        labelStyle: const TextStyle(color: rotuloCampo),
        hintStyle: TextStyle(color: Colors.grey.shade400),
        errorStyle: const TextStyle(
          color: Colors.redAccent,
          fontWeight: FontWeight.bold,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        titleTextStyle: titulo.copyWith(fontSize: 18, color: tituloCartao),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: Colors.white,
        selectedColor: destaqueSuave,
        checkmarkColor: cor,
        side: const BorderSide(color: border),
        shape: forma,
        labelStyle: rotulo.copyWith(color: textDark),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: cor,
        unselectedLabelColor: const Color(0xFF6B7280),
        indicatorColor: cor,
        dividerColor: border,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: cor),
    );
  }
}

/// Aplica o tema do projeto às telas abaixo dele. Como as janelas herdam o tema de
/// quem as abre, deve ficar acima da tela, e não dentro do `build` dela.
class TemaDoProjeto extends StatelessWidget {
  final Color destaque;
  final Widget child;

  const TemaDoProjeto({
    super.key,
    this.destaque = EstilosApp.destaque,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: EstilosApp.tema(Theme.of(context), cor: destaque),
      child: child,
    );
  }
}
