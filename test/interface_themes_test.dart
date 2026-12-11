// Tests for the four interface themes (Allyson, 2026-12-11):
// Configurações > "Selecionar interface" offers Claro, Aqua, Alcorão Azul
// and Preto. Alcorão Azul (navy/gold) is the default. The choice changes
// the whole app theme and is saved in SharedPreferences
// (`interface_style`). Calligraphy rule: in the light themes (Claro
// and Aqua) the header calligraphy is black, so it reads on a light
// background; in the dark themes (Alcorão Azul and Preto) it keeps its
// gold colour (Image color is null).
import 'package:al_qamar_sighting/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpApp(
  WidgetTester tester, {
  Map<String, Object> prefs = const {},
}) async {
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues(prefs);
  await tester.pumpWidget(const AlQamarApp());
  await tester.pumpAndSettle();
}

Color _scaffoldBackground(WidgetTester tester) {
  final context = tester.element(find.byKey(const Key('bottomNav')));
  return Theme.of(context).scaffoldBackgroundColor;
}

Color? _calligraphyColor(WidgetTester tester) {
  final image =
      tester.widget<Image>(find.byKey(const Key('calligraphyHeader')));
  return image.color;
}

void main() {
  test(
      'theme palettes: light and aqua use a black calligraphy, '
      'dark and black keep the gold one', () {
    expect(appPaletteFor(themeLight).calligraphyColor, Colors.black);
    expect(appPaletteFor(themeAqua).calligraphyColor, Colors.black);
    expect(appPaletteFor(themeDark).calligraphyColor, isNull);
    expect(appPaletteFor(themeBlack).calligraphyColor, isNull);
    // Unknown saved value falls back to the default (Alcorão Azul).
    expect(appPaletteFor('nonsense').background,
        appPaletteFor(themeDark).background);
    expect(themeDefault, themeDark);
  });

  testWidgets('no saved theme: the app starts in Alcorão Azul (navy/gold)',
      (tester) async {
    await _pumpApp(tester);

    expect(_scaffoldBackground(tester), const Color(0xFF0A1F44));
    expect(_calligraphyColor(tester), isNull,
        reason: 'in Alcorão Azul the calligraphy keeps its gold colour');
  });

  testWidgets('saved Claro theme: light background, black calligraphy',
      (tester) async {
    await _pumpApp(tester, prefs: {'interface_style': themeLight});

    expect(_scaffoldBackground(tester), const Color(0xFFFAF6EC));
    expect(_calligraphyColor(tester), Colors.black,
        reason: 'in Claro the calligraphy must be black to read on '
            'the light background');
    // Light theme text is dark navy, not cream.
    final context = tester.element(find.text('Início'));
    expect(
        Theme.of(context).textTheme.bodyMedium!.color, const Color(0xFF0A1F44));
  });

  testWidgets('saved Aqua theme: aqua background, black calligraphy',
      (tester) async {
    await _pumpApp(tester, prefs: {'interface_style': themeAqua});

    expect(_scaffoldBackground(tester), const Color(0xFFCDEAE6));
    expect(_calligraphyColor(tester), Colors.black);
  });

  testWidgets('saved Preto theme: black background, gold calligraphy',
      (tester) async {
    await _pumpApp(tester, prefs: {'interface_style': themeBlack});

    expect(_scaffoldBackground(tester), const Color(0xFF000000));
    expect(_calligraphyColor(tester), isNull,
        reason: 'in Preto the calligraphy keeps its gold colour');
  });

  testWidgets('choosing Preto in Settings applies it and saves it',
      (tester) async {
    await _pumpApp(tester);
    expect(_scaffoldBackground(tester), const Color(0xFF0A1F44),
        reason: 'starts in the default Alcorão Azul theme');

    await tester.tap(find.text('Configurações'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('selectInterfaceTile')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Preto'));
    await tester.pumpAndSettle();

    expect(find.text('Preto'), findsOneWidget,
        reason: 'the new theme must be shown as current in Settings');
    expect(_scaffoldBackground(tester), const Color(0xFF000000),
        reason: 'the whole app theme must change at once');

    // The calligraphy lives on the home screen: go back to Início.
    await tester.tap(find.text('Início'));
    await tester.pumpAndSettle();
    expect(_calligraphyColor(tester), isNull);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('interface_style'), themeBlack,
        reason: 'the theme choice must be saved');
  });

  testWidgets('choosing Claro in Settings turns the calligraphy black',
      (tester) async {
    await _pumpApp(tester);

    await tester.tap(find.text('Configurações'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('selectInterfaceTile')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Claro'));
    await tester.pumpAndSettle();

    // The calligraphy lives on the home screen: go back to Início.
    await tester.tap(find.text('Início'));
    await tester.pumpAndSettle();
    expect(_calligraphyColor(tester), Colors.black);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('interface_style'), themeLight);
  });
}
