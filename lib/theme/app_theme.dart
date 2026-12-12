// Temas de interface do Al-Qamar Sighting (Allyson, 2026-12-11):
// "Selecionar interface" em Configurações oferece quatro temas —
// Claro, Aqua, Alcorão Azul e Preto. Alcorão Azul é o estilo atual
// (azul-marinho e dourado) e continua sendo o padrão.
//
// A escolha fica salva em SharedPreferences na chave
// `interface_style` e muda o tema do app inteiro. Cada tema adapta
// fundo, superfícies (cartões, AppBar, barra inferior), texto e
// acentos para continuar legível.
//
// Regra da caligrafia (Allyson, 2026-12-11): nos temas claros
// (Claro e Aqua) a caligrafia do cabeçalho fica preta, para ler bem
// sobre o fundo claro; nos temas escuros (Alcorão Azul e Preto) ela mantém
// a cor dourada atual. O arquivo é um PNG transparente dourado, então
// a cor preta é aplicada com tint (Image color + BlendMode.srcIn),
// sem tocar no arquivo.

import 'package:flutter/material.dart';

/// Valores salvos em SharedPreferences (`interface_style`).
const String themeLight = 'light';
const String themeAqua = 'aqua';
const String themeDark = 'dark';
const String themeBlack = 'black';

/// Tema padrão: Alcorão Azul, o azul-marinho e dourado atual.
const String themeDefault = themeDark;

/// Todos os temas, na ordem em que aparecem no seletor.
const List<String> allInterfaceThemes = [
  themeLight,
  themeAqua,
  themeDark,
  themeBlack,
];

/// Chave de string (lib/l10n/strings.dart) com o nome de cada tema.
String interfaceThemeLabelKey(String theme) {
  switch (theme) {
    case themeLight:
      return 'themeLight';
    case themeAqua:
      return 'themeAqua';
    case themeBlack:
      return 'themeBlack';
    case themeDark:
    default:
      return 'themeDark';
  }
}

/// Escala global das fontes do app: todas as fontes são 2% maiores
/// que o padrão do Material (fator 1.02 aplicado a cada tamanho do
/// TextTheme). Nenhum widget usa `fontSize` explícito (verificado por
/// busca em lib/), então escalar o tema escala todo o texto do app —
/// início, calendário, mapa e configurações — mantendo cores e pesos.
const double kFontScale = 1.02;

/// Tamanho de fonte do app em pontos, ajustável em Configurações >
/// Interface > \"Fonte\" (Allyson, 2026-12-11): o controle deslizante
/// vai de [kFontSizeMin] até [kFontSizeMax] (limite 18) e o padrão
/// [kFontSizeDefault] é o tamanho base do corpo do Material (14 pt),
/// ou seja, com o padrão a escala é exatamente [kFontScale] e nada
/// muda em relação ao comportamento anterior.
const double kFontSizeDefault = 14.0;
const double kFontSizeMin = 12.0;
const double kFontSizeMax = 18.0;

/// Fator de escala do tema de texto para um tamanho de fonte em pontos.
double fontScaleForSize(double size) => (size / kFontSizeDefault) * kFontScale;

/// Limita um tamanho de fonte salvo (ou digitado) ao intervalo do
/// controle deslizante.
double clampFontSize(double size) => size.clamp(kFontSizeMin, kFontSizeMax);

/// Paleta de cores de um tema: fundo, superfícies, acento, texto e
/// cor da caligrafia do cabeçalho (null = manter o dourado do PNG).
class AppPalette {
  const AppPalette({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.accent,
    required this.accentBright,
    required this.accentDark,
    required this.surfaceAlt,
    required this.text,
    required this.textDim,
    required this.unselectedNav,
    required this.onAccent,
    required this.border,
    this.calligraphyColor,
  });

  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color accent;

  /// Dourado claro dos títulos e valores na versão web (#ECD27C).
  final Color accentBright;
  final Color accentDark;

  /// Superfície alternativa (cartões internos) da versão web.
  final Color surfaceAlt;
  final Color text;
  final Color textDim;
  final Color unselectedNav;
  final Color onAccent;

  /// Borda dos cartões e divisórias, nos valores da versão web
  /// (var(--border) de cada tema).
  final Color border;

  /// Cor aplicada por cima do PNG dourado da caligrafia; null mantém
  /// o dourado original. Preta nos temas claros, null nos escuros.
  final Color? calligraphyColor;
}

/// Paleta de cada tema; valor desconhecido cai no padrão (Alcorão Azul).
AppPalette appPaletteFor(String theme) {
  switch (theme) {
    case themeLight:
      // Claro: fundo papel quente, cartões brancos, texto azul-marinho
      // e acento dourado escuro (o dourado claro não leria sobre branco).
      return const AppPalette(
        brightness: Brightness.light,
        background: Color(0xFFEDF1F7),
        surface: Color(0xFFFFFFFF),
        surfaceAlt: Color(0xFFE6ECF5),
        accent: Color(0xFF9C7C1E),
        accentBright: Color(0xFF7D5F0E),
        accentDark: Color(0xFF755A18),
        text: Color(0xFF1B2A4A),
        textDim: Color(0xFF5D6F8F),
        unselectedNav: Color(0xFF5D6F8F),
        onAccent: Color(0xFFFFFFFF),
        border: Color.fromRGBO(27, 42, 74, 0.28),
        calligraphyColor: Colors.black,
      );
    case themeAqua:
      // Aqua: fundo verde-água claro, superfícies quase brancas,
      // texto verde-água bem escuro e acento verde-água escuro.
      return const AppPalette(
        brightness: Brightness.light,
        background: Color(0xFFD7F0EE),
        surface: Color(0xFFF2FBFA),
        surfaceAlt: Color(0xFFDCF2EF),
        accent: Color(0xFF0E7C86),
        accentBright: Color(0xFF075E66),
        accentDark: Color(0xFF004D40),
        text: Color(0xFF0C3038),
        textDim: Color(0xFF4A737C),
        unselectedNav: Color(0xFF4A737C),
        onAccent: Color(0xFFFFFFFF),
        border: Color.fromRGBO(10, 74, 84, 0.3),
        calligraphyColor: Colors.black,
      );
    case themeBlack:
      // Preto: fundo preto, superfícies cinza bem escuro, mesmo
      // dourado e mesmo texto creme do tema Alcorão Azul.
      return const AppPalette(
        brightness: Brightness.dark,
        background: Color(0xFF000000),
        surface: Color(0xFF121212),
        surfaceAlt: Color(0xFF0A0A0A),
        accent: Color(0xFFD4AF37),
        accentBright: Color(0xFFECD27C),
        accentDark: Color(0xFFC9A227),
        text: Color(0xFFF0E3B2),
        textDim: Color(0xFFA6A6A6),
        unselectedNav: Color(0xFFA6A6A6),
        onAccent: Color(0xFF0A1F44),
        border: Color.fromRGBO(212, 175, 55, 0.35),
      );
    case themeDark:
    default:
      // Alcorão Azul: azul-marinho profundo e dourado, nas cores da
      // versão web (fundo #071731, superfícies #0C2247, texto
      // secundário azul-acinzentado claro), para o app instalado
      // ficar igual à web que Allyson refinou (2026-12-11).
      return const AppPalette(
        brightness: Brightness.dark,
        background: Color(0xFF071631),
        surface: Color(0xFF0C2247),
        surfaceAlt: Color(0xFF0A1C3A),
        accent: Color(0xFFD4AF37),
        accentBright: Color(0xFFECD27C),
        accentDark: Color(0xFFC9A227),
        text: Color(0xFFF0E3B2),
        textDim: Color(0xFF9DB1D6),
        unselectedNav: Color(0xFF9DB1D6),
        onAccent: Color(0xFF231A02),
        border: Color.fromRGBO(212, 175, 55, 0.3),
      );
  }
}

/// TextTheme do app: tamanhos padrão do Material 3 multiplicados por
/// [fontScale] (padrão [kFontScale], ex.: bodyMedium 14 -> 14.28),
/// com as cores da paleta do tema. Sem argumentos, devolve o tema de
/// texto do Alcorão Azul (azul-marinho e dourado), como antes.
TextTheme buildAppTextTheme({
  double fontScale = kFontScale,
  Color textColor = const Color(0xFFF5E9C8),
  Color textDimColor = const Color(0xFFD8CBA0),
  Color accentColor = const Color(0xFFECD27C),
}) {
  TextStyle scaled(double size, Color color, [FontWeight? weight]) =>
      TextStyle(fontSize: size * fontScale, color: color, fontWeight: weight);
  // Títulos serifados, como na versão web (data, nome da fase,
  // horários e títulos de cartão em serifada dourada). 'serif' é a
  // família genérica do sistema (Noto Serif no Android), então não
  // precisa embutir arquivo de fonte no app.
  TextStyle serif(double size, Color color, [FontWeight? weight]) => TextStyle(
        fontSize: size * fontScale,
        color: color,
        fontWeight: weight,
        fontFamily: 'serif',
      );
  return TextTheme(
    displayLarge: serif(57, textColor),
    displayMedium: serif(45, textColor),
    displaySmall: serif(36, textColor),
    headlineLarge: serif(32, textColor),
    headlineMedium: serif(28, textColor),
    headlineSmall: serif(24, textColor),
    titleLarge: serif(22, accentColor, FontWeight.bold),
    titleMedium: serif(16, accentColor, FontWeight.bold),
    titleSmall: scaled(14, textColor),
    bodyLarge: scaled(16, textColor),
    bodyMedium: scaled(14, textColor),
    bodySmall: scaled(12, textDimColor),
    labelLarge: scaled(14, textColor),
    labelMedium: scaled(12, textColor),
    labelSmall: scaled(11, textColor),
  );
}

/// ThemeData completo de um tema, a partir da sua paleta.
ThemeData buildAppTheme(String theme, {double fontScale = kFontScale}) {
  final palette = appPaletteFor(theme);
  final isDark = palette.brightness == Brightness.dark;
  return ThemeData(
    brightness: palette.brightness,
    scaffoldBackgroundColor: palette.background,
    colorScheme: ColorScheme(
      brightness: palette.brightness,
      primary: palette.accent,
      onPrimary: palette.onAccent,
      secondary: palette.accentDark,
      onSecondary: palette.onAccent,
      surface: palette.surface,
      onSurface: palette.text,
      tertiary: palette.accentBright,
      onSurfaceVariant: palette.textDim,
      surfaceContainerHighest: palette.surfaceAlt,
      outline: palette.accent.withOpacity(0.30),
      error: isDark ? const Color(0xFFFF8A80) : const Color(0xFFB3261E),
      onError: isDark ? const Color(0xFF000000) : const Color(0xFFFFFFFF),
    ),
    appBarTheme: AppBarTheme(
      // Na web o cabeçalho tem a mesma cor do fundo da tela, sem a
      // faixa mais clara que o APK mostrava (2026-12-11).
      backgroundColor: palette.background,
      foregroundColor: palette.accent,
      centerTitle: true,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: palette.surface,
      selectedItemColor: palette.accentBright,
      unselectedItemColor: palette.unselectedNav,
    ),
    cardTheme: CardTheme(
      color: palette.surface,
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 0),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: palette.border),
      ),
    ),
    dividerTheme: DividerThemeData(color: palette.border, thickness: 1),
    dialogTheme: DialogTheme(
      backgroundColor: palette.surface,
      titleTextStyle: TextStyle(
        fontSize: 20 * fontScale,
        fontWeight: FontWeight.bold,
        color: palette.text,
      ),
    ),
    textTheme: buildAppTextTheme(
      fontScale: fontScale,
      textColor: palette.text,
      textDimColor: palette.textDim,
      accentColor: palette.accentBright,
    ),
    iconTheme: IconThemeData(color: palette.accent),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: palette.accent,
      foregroundColor: palette.onAccent,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? palette.accent : null,
      ),
    ),
    useMaterial3: true,
  );
}
