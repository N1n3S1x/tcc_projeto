import "package:flutter/material.dart";

/// Paleta do projeto. Toda cor usada nas telas sai daqui.
///
/// - Uma cor de marca (índigo) para botões, links, foco e item ativo do menu.
/// - Uma escala de neutros (slate, levemente azulada) para texto, bordas e fundos.
/// - Quatro cores de estado (sucesso, aviso, perigo, informação), cada uma com
///   um fundo claro para etiquetas e caixas.
///
/// Contraste conferido (WCAG AA, 4,5:1): texto branco sobre [primary],
/// [sucesso], [perigo], [info] e [avisoTexto]; e essas mesmas cores, mais
/// [textoSecundario], como texto sobre branco. [aviso] é só para ícones, barras
/// e bordas (3:1); para texto em âmbar use [avisoTexto].
class EstilosApp {
  // ── Marca ──────────────────────────────────────────────────────────────
  /// Botões, links, foco e item ativo do menu.
  static const Color primary = Color(0xFF4F46E5);

  /// Texto índigo sobre fundo claro.
  static const Color primariaEscura = Color(0xFF4338CA);

  /// Fundo do que está selecionado e dos ícones de cartão.
  static const Color primariaSuave = Color(0xFFEEF2FF);

  /// Contorno do que está selecionado.
  static const Color primariaBorda = Color(0xFFC7D2FE);

  /// Linha de tabela sob o mouse.
  static const Color linhaEmFoco = Color(0xFFF5F7FF);

  // Barra lateral (igual em todos os perfis)
  static const Color sidebarBg = Color(0xFF1F1F4D);
  static const Color sidebarCartao = Color(0xFF2D2D6A);
  static const Color textLight = Colors.white;
  static const Color textLightSecundario = Colors.white70;

  // ── Neutros ────────────────────────────────────────────────────────────
  /// Títulos e números em destaque.
  static const Color tituloCartao = Color(0xFF0F172A);

  /// Texto principal.
  static const Color textDark = Color(0xFF1E293B);

  /// Rótulos de campo.
  static const Color rotuloCampo = Color(0xFF334155);

  /// Descrições, datas, cabeçalhos de tabela.
  static const Color textoSecundario = Color(0xFF475569);

  /// Dicas dos campos e ícones inativos.
  static const Color textoDica = Color(0xFF94A3B8);

  /// Contorno dos campos.
  static const Color bordaCampo = Color(0xFFCBD5E1);

  /// Bordas de cartões e divisórias.
  static const Color border = Color(0xFFE2E8F0);

  /// Cabeçalho de tabela e caixas internas.
  static const Color superficieSuave = Color(0xFFF8FAFC);

  /// Fundo das telas.
  static const Color background = Color(0xFFF1F5F9);
  static const Color cardBg = Colors.white;

  /// Sombra de 5%.
  static const Color cardShadow = Color(0x0D000000);

  // ── Estados ────────────────────────────────────────────────────────────
  static const Color sucesso = Color(0xFF15803D);
  static const Color sucessoFundo = Color(0xFFDCFCE7);
  static const Color aviso = Color(0xFFD97706);
  static const Color avisoTexto = Color(0xFFB45309);
  static const Color avisoFundo = Color(0xFFFEF3C7);
  static const Color perigo = Color(0xFFDC2626);
  static const Color perigoTexto = Color(0xFF991B1B);
  static const Color perigoFundo = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF2563EB);
  static const Color infoFundo = Color(0xFFDBEAFE);

  // ── Risco de evasão (painel, gráficos e etiquetas) ─────────────────────
  // Tons um pouco mais claros que os de estado: aparecem em barras e ícones,
  // sempre ao lado do nome do nível, e não como texto.
  static const Color riscoAlto = perigo;
  static const Color riscoMedio = aviso;
  static const Color riscoBaixo = Color(0xFF16A34A);
  static const Color riscoNaoCalculado = textoDica;

  /// Tema de todo o app (MaterialApp.theme). Sem ele, janelas, avisos e botões
  /// sem estilo próprio saem no roxo padrão do Flutter.
  static ThemeData temaDoApp() =>
      tema(ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: primary)));

  static ThemeData tema(ThemeData base) {
    const cor = primary;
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
        primaryContainer: primariaSuave,
        onPrimaryContainer: cor,
        secondaryContainer: primariaSuave,
        onSecondaryContainer: cor,
        surface: Colors.white,
        surfaceTint: Colors.transparent,
        // Cartões, menus e janelas em branco, sem o tom roxo do Material 3
        surfaceContainerLowest: Colors.white,
        surfaceContainerLow: Colors.white,
        surfaceContainer: Colors.white,
        surfaceContainerHigh: superficieSuave,
        surfaceContainerHighest: background,
        error: perigo,
        onError: Colors.white,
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
      // Mesmo formato dos botões acima (o padrão do Material 3 é em pílula)
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: cor,
          foregroundColor: Colors.white,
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
        border: contorno(bordaCampo),
        enabledBorder: contorno(bordaCampo),
        focusedBorder: contorno(cor),
        errorBorder: contorno(perigo),
        focusedErrorBorder: contorno(perigo, largura: 2),
        labelStyle: const TextStyle(color: rotuloCampo),
        hintStyle: const TextStyle(color: textoDica),
        errorStyle: const TextStyle(color: perigo, fontWeight: FontWeight.bold),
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
        selectedColor: primariaSuave,
        checkmarkColor: cor,
        side: const BorderSide(color: border),
        shape: forma,
        labelStyle: rotulo.copyWith(color: textDark),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: cor,
        unselectedLabelColor: textoSecundario,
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
  final Widget child;

  const TemaDoProjeto({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Theme(data: EstilosApp.tema(Theme.of(context)), child: child);
  }
}
