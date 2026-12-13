// Tests for the day-sheet sighting buttons (Allyson, 2026-12-13):
// "Lua não visualizada" had its eye-off icon clipped at the button's
// left edge and its wrapped label left-aligned, while "Lua
// visualizada" sat centered on one line. Icon + label must now be
// centered as a group in BOTH buttons — icon fully inside the
// button, label lines centered when the label wraps — in all 15
// languages (RTL included) and at the largest font size (Fonte 18),
// without overflow.
import 'package:al_qamar_sighting/l10n/strings.dart';
import 'package:al_qamar_sighting/models/sighting.dart';
import 'package:al_qamar_sighting/screens/calendar_screen.dart';
import 'package:al_qamar_sighting/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _openDaySheet(
  WidgetTester tester, {
  required String languageCode,
  required double fontSize,
  double width = 390,
}) async {
  tester.view.physicalSize = Size(width * 3, 844 * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  // Dia 13 já marcado como visualizada: o botão selecionado (verde)
  // também tem de manter o conteúdo centrado.
  SharedPreferences.setMockInitialValues({
    'sightings_v1': Sighting.encodeList([
      Sighting(date: DateTime(2026, 12, 13), seen: true),
    ]),
  });
  await tester.pumpWidget(
    MaterialApp(
      key: ValueKey('app-$languageCode-$fontSize-$width'),
      theme: buildAppTheme(themeDefault, fontScale: fontScaleForSize(fontSize)),
      builder: (context, child) => Directionality(
        textDirection:
            isRtlLanguage(languageCode) ? TextDirection.rtl : TextDirection.ltr,
        child: child!,
      ),
      home: CalendarScreen(
        key: ValueKey('calendar-$languageCode-$fontSize-$width'),
        languageCode: languageCode,
        initialMonth: DateTime(2026, 12, 15),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('13').first);
  await tester.pumpAndSettle();
}

void _expectButtonCentered(
  WidgetTester tester, {
  required String label,
  required IconData icon,
  required String reason,
}) {
  final labelFinder = find.text(label);
  expect(labelFinder, findsOneWidget, reason: '$reason: label "$label"');
  expect(tester.widget<Text>(labelFinder).textAlign, TextAlign.center,
      reason: '$reason: wrapped label lines are centered');

  final buttonRect = tester.getRect(
    find.ancestor(
      of: labelFinder,
      matching: find.byWidgetPredicate((w) => w is OutlinedButton),
    ),
  );
  final iconRect = tester.getRect(find.byIcon(icon));
  final textRect = tester.getRect(labelFinder);

  // Ícone inteiro dentro do botão, com margem — nunca cortado na
  // borda (à esquerda no LTR, à direita no RTL).
  expect(iconRect.left, greaterThanOrEqualTo(buttonRect.left + 10),
      reason: '$reason: icon not clipped at the start edge');
  expect(iconRect.right, lessThanOrEqualTo(buttonRect.right - 10),
      reason: '$reason: icon not clipped at the end edge');
  expect(iconRect.top, greaterThanOrEqualTo(buttonRect.top),
      reason: '$reason: icon inside vertically');
  expect(iconRect.bottom, lessThanOrEqualTo(buttonRect.bottom),
      reason: '$reason: icon inside vertically');
  expect(textRect.left, greaterThanOrEqualTo(buttonRect.left + 8),
      reason: '$reason: label inside the button');
  expect(textRect.right, lessThanOrEqualTo(buttonRect.right - 8),
      reason: '$reason: label inside the button');

  // Ícone + texto centrados como um grupo no botão, na horizontal e
  // na vertical, quer o rótulo caiba numa linha ou quebre em duas.
  final groupLeft =
      iconRect.left < textRect.left ? iconRect.left : textRect.left;
  final groupRight =
      iconRect.right > textRect.right ? iconRect.right : textRect.right;
  expect((groupLeft + groupRight) / 2, closeTo(buttonRect.center.dx, 1.0),
      reason: '$reason: icon+label group centered horizontally');
  expect(iconRect.center.dy, closeTo(buttonRect.center.dy, 1.0),
      reason: '$reason: icon centered vertically');
}

void main() {
  setUpAll(() async {
    for (final code in supportedLanguageCodes) {
      await initializeDateFormatting(code);
    }
  });

  testWidgets(
      'sighting buttons center icon+label in all 15 languages at Fonte 18',
      (tester) async {
    for (final code in supportedLanguageCodes) {
      await _openDaySheet(tester, languageCode: code, fontSize: 18);
      _expectButtonCentered(
        tester,
        label: t('moonSighted', code),
        icon: Icons.visibility_outlined,
        reason: '$code moonSighted',
      );
      _expectButtonCentered(
        tester,
        label: t('moonNotSighted', code),
        icon: Icons.visibility_off_outlined,
        reason: '$code moonNotSighted',
      );
      expect(tester.takeException(), isNull,
          reason: '$code: no overflow at Fonte 18');
    }
  });

  testWidgets('sighting buttons stay centered at Fonte 12 (pt)',
      (tester) async {
    await _openDaySheet(tester, languageCode: 'pt', fontSize: 12);
    _expectButtonCentered(
      tester,
      label: 'Lua visualizada',
      icon: Icons.visibility_outlined,
      reason: 'pt Fonte 12 moonSighted',
    );
    _expectButtonCentered(
      tester,
      label: 'Lua não visualizada',
      icon: Icons.visibility_off_outlined,
      reason: 'pt Fonte 12 moonNotSighted',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('sighting buttons stay centered on a narrow screen at Fonte 18',
      (tester) async {
    await _openDaySheet(tester, languageCode: 'pt', fontSize: 18, width: 320);
    _expectButtonCentered(
      tester,
      label: 'Lua visualizada',
      icon: Icons.visibility_outlined,
      reason: 'pt 320px Fonte 18 moonSighted',
    );
    _expectButtonCentered(
      tester,
      label: 'Lua não visualizada',
      icon: Icons.visibility_off_outlined,
      reason: 'pt 320px Fonte 18 moonNotSighted',
    );
    expect(tester.takeException(), isNull);
  });
}
