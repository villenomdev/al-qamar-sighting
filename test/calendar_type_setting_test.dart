// Tests for the calendar type setting (Allyson, 2026-12-11;
// divisor próprio em 2026-12-13): Configurações > Calendário has
// a "Tipo" option (mini calendar icon, title only "Tipo") below
// the Calendário divider, with the
// choices Gregoriano, Hijrah and Persa. Selecting one changes the
// dates shown on the Calendar screen to the chosen system and the
// choice is saved in SharedPreferences (`calendar_type`).
import 'package:al_qamar_sighting/l10n/strings.dart';
import 'package:al_qamar_sighting/main.dart';
import 'package:al_qamar_sighting/models/calendar_type.dart';
import 'package:al_qamar_sighting/services/hijri_calendar.dart';
import 'package:al_qamar_sighting/services/persian_calendar.dart';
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

Future<void> _openCalendar(WidgetTester tester) async {
  // A aba "Calendário" da barra inferior: na tela de Configurações
  // há outro "Calendário" (o cartão da opção), então o toque é
  // restrito à barra inferior.
  await tester.tap(find.descendant(
    of: find.byKey(const Key('bottomNav')),
    matching: find.text('Calendário'),
  ));
  await tester.pumpAndSettle();
}

/// Rótulo do mês esperado no sistema [type] (Hijrah ou Persa): o
/// mês desse sistema que contém hoje, um mês só — a grade é a dele
/// (Allyson, 2026-12-12).
String _expectedMonthLabel(String type) {
  final now = DateTime.now();
  final monthKeys = type == calendarHijri ? hijriMonthKeys : persianMonthKeys;
  final (int, int) monthYear;
  if (type == calendarHijri) {
    final h = gregorianToHijri(now);
    monthYear = (h.month, h.year);
  } else {
    final p = gregorianToPersian(now);
    monthYear = (p.month, p.year);
  }
  return '${t(monthKeys[monthYear.$1 - 1], 'pt')} ${monthYear.$2}';
}

void main() {
  test('calendar type constants and label keys', () {
    expect(calendarTypeDefault, calendarGregorian);
    expect(
        allCalendarTypes, [calendarGregorian, calendarHijri, calendarPersian]);
    expect(calendarTypeLabelKey(calendarGregorian), 'calendarGregorian');
    expect(calendarTypeLabelKey(calendarHijri), 'calendarHijri');
    expect(calendarTypeLabelKey(calendarPersian), 'calendarPersian');
    expect(calendarTypeLabelKey('bogus'), 'calendarGregorian');
    expect(isValidCalendarType('gregorian'), isTrue);
    expect(isValidCalendarType('hijri'), isTrue);
    expect(isValidCalendarType('persian'), isTrue);
    expect(isValidCalendarType('bogus'), isFalse);
    expect(isValidCalendarType(''), isFalse);
  });

  test('calendar type strings exist in all 15 languages', () {
    for (final key in [
      'calendarType',
      'type',
      'calendarGregorian',
      'calendarHijri',
      'calendarPersian',
      ...persianMonthKeys,
    ]) {
      for (final code in supportedLanguageCodes) {
        expect(t(key, code), isNot(key), reason: 'missing $key in $code');
        expect(t(key, code).isNotEmpty, isTrue);
      }
    }
    expect(t('calendarType', 'pt'), 'Calendário');
    expect(t('type', 'pt'), 'Tipo');
    expect(t('calendarGregorian', 'pt'), 'Gregoriano');
    expect(t('calendarHijri', 'pt'), 'Hijrah');
    expect(t('calendarPersian', 'pt'), 'Persa');
  });

  testWidgets(
      'Settings shows the Tipo option in the Calendário divider with '
      'a mini calendar icon and title only Tipo', (tester) async {
    await _pumpApp(tester);
    await _openSettings(tester);

    final tile = find.byKey(const Key('calendarTypeTile'));
    await tester.scrollUntilVisible(tile, 100);
    expect(tile, findsOneWidget);
    // Allyson, 2026-12-13: o campo saiu de Interface para o divisor
    // Calendário e perdeu o texto "Calendário" e o subtítulo:
    // dentro do cartão fica só "Tipo".
    expect(find.descendant(of: tile, matching: find.text('Calendário')),
        findsNothing);
    expect(
        find.descendant(of: tile, matching: find.text('Tipo')), findsOneWidget);
    expect(
        find.descendant(
            of: tile, matching: find.byIcon(Icons.calendar_month_outlined)),
        findsOneWidget);
    // O valor atual (Gregoriano) aparece no lado direito do cartão.
    expect(find.descendant(of: tile, matching: find.text('Gregoriano')),
        findsOneWidget);
  });

  testWidgets(
      'choosing Persa in the dialog saves it and the calendar shows '
      'Persian dates', (tester) async {
    await _pumpApp(tester);
    await _openSettings(tester);

    await tester.scrollUntilVisible(
        find.byKey(const Key('calendarTypeTile')), 100);
    await tester.tap(find.byKey(const Key('calendarTypeTile')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('calendarTypeDialog')), findsOneWidget);
    expect(find.text('Gregoriano'), findsWidgets);
    expect(find.text('Hijrah'), findsOneWidget);
    expect(find.text('Persa'), findsOneWidget);

    await tester.tap(find.text('Persa'));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('calendar_type'), 'persian');

    await _openCalendar(tester);
    // O mês e o dia de hoje em persa, calculados pela conversão.
    final now = DateTime.now();
    final persianToday = gregorianToPersian(now);
    expect(find.text(_expectedMonthLabel(calendarPersian)), findsNWidgets(2));
    expect(find.text('${persianToday.day}'), findsOneWidget);
    // O rótulo do mês Hijri não aparece no modo Persa.
    expect(find.text(_expectedMonthLabel(calendarHijri)), findsNothing);
  });

  testWidgets('calendar with a saved Hijri type shows Hijri dates',
      (tester) async {
    await _pumpApp(tester, prefs: {'calendar_type': 'hijri'});
    await _openCalendar(tester);

    final now = DateTime.now();
    final hijriToday = gregorianToHijri(now);
    expect(find.text(_expectedMonthLabel(calendarHijri)), findsNWidgets(2));
    expect(find.text('${hijriToday.day}'), findsOneWidget);
  });

  testWidgets('calendar with a saved Persian type shows Persian dates',
      (tester) async {
    await _pumpApp(tester, prefs: {'calendar_type': 'persian'});
    await _openCalendar(tester);

    final now = DateTime.now();
    final persianToday = gregorianToPersian(now);
    expect(find.text(_expectedMonthLabel(calendarPersian)), findsNWidgets(2));
    expect(find.text('${persianToday.day}'), findsOneWidget);
  });

  testWidgets('an invalid saved calendar type falls back to Gregorian dates',
      (tester) async {
    await _pumpApp(tester, prefs: {'calendar_type': 'bogus'});
    await _openCalendar(tester);

    // O mês gregoriano corrente (com o ano) e o dia gregoriano de
    // hoje, em vez das datas Hijri ou persas.
    final now = DateTime.now();
    expect(find.textContaining('${now.year}'), findsWidgets);
    expect(find.text('${now.day}'), findsOneWidget);
    expect(find.text(_expectedMonthLabel(calendarHijri)), findsNothing);
    expect(find.text(_expectedMonthLabel(calendarPersian)), findsNothing);
  });

  testWidgets('the day sheet shows the date in the chosen system',
      (tester) async {
    await _pumpApp(tester, prefs: {'calendar_type': 'persian'});
    await _openCalendar(tester);

    final now = DateTime.now();
    final persianToday = gregorianToPersian(now);
    final monthName = t(persianMonthKeys[persianToday.month - 1], 'pt');
    await tester.tap(find.text('${persianToday.day}').first);
    await tester.pumpAndSettle();

    expect(
      find.text('${persianToday.day} $monthName ${persianToday.year}'),
      findsOneWidget,
      reason: 'the day sheet must show the Persian date',
    );
  });
}
