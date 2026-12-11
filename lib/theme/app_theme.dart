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
    required this.accentDark,
    required this.text,
    required this.textDim,
    required this.unselectedNav,
    required this.onAccent,
    this.calligraphyColor,
  });

  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color accent;
  final Color accentDark;
  final Color text;
  final Color textDim;
  final Color unselectedNav;
  final Color onAccent;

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
        background: Color(0xFFFAF6EC),
        surface: Color(0xFFFFFFFF),
        accent: Color(0xFF8C6D1F),
        accentDark: Color(0xFF755A18),
        text: Color(0xFF0A1F44),
        textDim: Color(0xFF4A5568),
        unselectedNav: Color(0xFF8A7B45),
        onAccent: Color(0xFFFFFFFF),
        calligraphyColor: Colors.black,
      );
    case themeAqua:
      // Aqua: fundo verde-água claro, superfícies quase brancas,
      // texto verde-água bem escuro e acento verde-água escuro.
      return const AppPalette(
        brightness: Brightness.light,
        background: Color(0xFFCDEAE6),
        surface: Color(0xFFF2FAF8),
        accent: Color(0xFF00695C),
        accentDark: Color(0xFF004D40),
        text: Color(0xFF07332E),
        textDim: Color(0xFF47635E),
        unselectedNav: Color(0xFF5F8A83),
        onAccent: Color(0xFFFFFFFF),
        calligraphyColor: Colors.black,
      );
    case themeBlack:
      // Preto: fundo preto, superfícies cinza bem escuro, mesmo
      // dourado e mesmo texto creme do tema Alcorão Azul.
      return const AppPalette(
        brightness: Brightness.dark,
        background: Color(0xFF000000),
        surface: Color(0xFF161616),
        accent: Color(0xFFD4AF37),
        accentDark: Color(0xFFC9A227),
        text: Color(0xFFF5E9C8),
        textDim: Color(0xFFBFBFBF),
        unselectedNav: Color(0xFF9A8B5A),
        onAccent: Color(0xFF0A1F44),
      );
    case themeDark:
    default:
      // Alcorão Azul: o tema atual, azul-marinho e dourado.
      return const AppPalette(
        brightness: Brightness.dark,
        background: Color(0xFF0A1F44),
        surface: Color(0xFF0B2447),
        accent: Color(0xFFD4AF37),
        accentDark: Color(0xFFC9A227),
        text: Color(0xFFF5E9C8),
        textDim: Color(0xFFD8CBA0),
        unselectedNav: Color(0xFF9A8B5A),
        onAccent: Color(0xFF0A1F44),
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
  Color accentColor = const Color(0xFFD4AF37),
}) {
  TextStyle scaled(double size, Color color, [FontWeight? weight]) =>
      TextStyle(fontSize: size * fontScale, color: color, fontWeight: weight);
  return TextTheme(
    displayLarge: scaled(57, textColor),
    displayMedium: scaled(45, textColor),
    displaySmall: scaled(36, textColor),
    headlineLarge: scaled(32, textColor),
    headlineMedium: scaled(28, textColor),
    headlineSmall: scaled(24, textColor),
    titleLarge: scaled(22, accentColor, FontWeight.bold),
    titleMedium: scaled(16, accentColor, FontWeight.bold),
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
      error: isDark ? const Color(0xFFFF8A80) : const Color(0xFFB3261E),
      onError: isDark ? const Color(0xFF000000) : const Color(0xFFFFFFFF),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: palette.surface,
      foregroundColor: palette.accent,
      centerTitle: true,
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: palette.surface,
      selectedItemColor: palette.accent,
      unselectedItemColor: palette.unselectedNav,
    ),
    cardTheme: CardTheme(
      color: palette.surface,
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 0),
    ),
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
      accentColor: palette.accent,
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
