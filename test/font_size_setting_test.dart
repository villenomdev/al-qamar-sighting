// Tests for the font size setting (Allyson, 2026-12-11):
// Configurações > Interface has a "Fonte" option (Aa icon, title
// "Fonte", subtitle "tamanho") with a slider from 12 up to the limit
// of 18. The chosen size is saved in SharedPreferences (`font_size`)
// and applied to the app's font size app-wide through the theme.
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

Future<void> _openSettings(WidgetTester tester) async {
  await tester.tap(find.text('Configurações'));
  await tester.pumpAndSettle();
}

void main() {
  test('font size scale: default 14 keeps the 1.02 scale, 18 is the max', () {
    expect(kFontSizeDefault, 14.0);
    expect(kFontSizeMin, 12.0);
    expect(kFontSizeMax, 18.0);
    // Com o tamanho padrão nada muda em relação ao comportamento
    // anterior: a escala continua 1.02.
    expect(fontScaleForSize(kFontSizeDefault), kFontScale);
    expect(fontScaleForSize(18), greaterThan(fontScaleForSize(14)));
    expect(fontScaleForSize(12), lessThan(fontScaleForSize(14)));
    // O tema com tamanho 18 deixa o corpo (14 pt) com ~18.4 pt.
    final theme = buildAppTheme(themeDark, fontScale: fontScaleForSize(18));
    expect(theme.textTheme.bodyMedium!.fontSize,
        closeTo(14 * 1.02 * 18 / 14, 0.01));
    // Valores fora do intervalo são limitados a 12..18.
    expect(clampFontSize(19), 18.0);
    expect(clampFontSize(20), 18.0);
    expect(clampFontSize(100), 18.0);
    expect(clampFontSize(10), 12.0);
    expect(clampFontSize(0), 12.0);
  });

  testWidgets(
      'Settings shows the Fonte option with Aa icon and a '
      'slider from 12 to 18', (tester) async {
    await _pumpApp(tester);
    await _openSettings(tester);

    final fontTile = find.byKey(const Key('fontTile'));
    expect(fontTile, findsOneWidget);
    expect(find.descendant(of: fontTile, matching: find.text('Fonte')),
        findsOneWidget);
    expect(find.descendant(of: fontTile, matching: find.text('tamanho')),
        findsOneWidget);
    expect(find.descendant(of: fontTile, matching: find.text('Aa')),
        findsOneWidget);

    final slider =
        tester.widget<Slider>(find.byKey(const Key('fontSizeSlider')));
    expect(slider.min, 12.0);
    expect(slider.max, 18.0, reason: 'the slider limit is 18');
    expect(slider.value, 14.0, reason: 'default font size is 14');
  });

  testWidgets(
      'dragging the slider saves the size and grows the app '
      'fonts app-wide', (tester) async {
    await _pumpApp(tester);
    await _openSettings(tester);

    final sliderFinder = find.byKey(const Key('fontSizeSlider'));
    // Arrasta para a direita: o valor sobe.
    await tester.drag(sliderFinder, const Offset(120, 0));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getDouble('font_size');
    expect(saved, isNotNull);
    expect(saved!, greaterThan(14.0));
    expect(saved, lessThanOrEqualTo(18.0),
        reason: 'the saved size never passes the limit of 18');

    // A fonte do app inteiro cresce junto com o valor salvo.
    final context = tester.element(find.byKey(const Key('bottomNav')));
    final bodySize = Theme.of(context).textTheme.bodyMedium!.fontSize!;
    expect(bodySize, closeTo(14 * 1.02 * saved / 14, 0.01));
  });

  testWidgets('a saved size of 18 is loaded and applied on start',
      (tester) async {
    await _pumpApp(tester, prefs: {'font_size': 18.0});

    final context = tester.element(find.byKey(const Key('bottomNav')));
    expect(Theme.of(context).textTheme.bodyMedium!.fontSize,
        closeTo(14 * 1.02 * 18 / 14, 0.01));

    await _openSettings(tester);
    final slider =
        tester.widget<Slider>(find.byKey(const Key('fontSizeSlider')));
    expect(slider.value, 18.0);
  });
}
