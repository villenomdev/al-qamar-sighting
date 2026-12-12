// Tests for the calendar type setting (Allyson, 2026-12-11):
// Configurações > Interface has a "Calendário" option (mini calendar
// icon, title "Calendário", subtitle "Tipo") below Fonte, with the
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

/// Rótulo do mês esperado no sistema [type] (Hijrah ou Persa) para o
/// mês corrente, calculado pelas mesmas conversões que a tela usa.
String _expectedMonthLabel(String type) {
  final now = DateTime.now();
  final first = DateTime(now.year, now.month, 1);
  final last = DateTime(now.year, now.month + 1, 0);
  final monthKeys = type == calendarHijri ? hijriMonthKeys : persianMonthKeys;
  final (int, int, int) convFirst;
  final (int, int, int) convLast;
  if (type == calendarHijri) {
    final f = gregorianToHijri(first);
    final l = gregorianToHijri(last);
    convFirst = (f.day, f.month, f.year);
    convLast = (l.day, l.month, l.year);
  } else {
    final f = gregorianToPersian(first);
    final l = gregorianToPersian(last);
    convFirst = (f.day, f.month, f.year);
    convLast = (l.day, l.month, l.year);
  }
  final firstName = t(monthKeys[convFirst.$2 - 1], 'pt');
  final lastName = t(monthKeys[convLast.$2 - 1], 'pt');
  if (convFirst.$2 == convLast.$2 && convFirst.$3 == convLast.$3) {
    return '$firstName ${convFirst.$3}';
  }
  if (convFirst.$3 == convLast.$3) {
    return '$firstName – $lastName ${convFirst.$3}';
  }
  return '$firstName ${convFirst.$3} – $lastName ${convLast.$3}';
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
      'Settings shows the Calendário option below Fonte with a mini '
      'calendar icon, title Calendário and subtitle Tipo', (tester) async {
    await _pumpApp(tester);
    await _openSettings(tester);

    final tile = find.byKey(const Key('calendarTypeTile'));
    expect(tile, findsOneWidget);
    expect(find.descendant(of: tile, matching: find.text('Calendário')),
        findsOneWidget);
    expect(
        find.descendant(of: tile, matching: find.text('Tipo')), findsOneWidget);
    expect(
        find.descendant(of: tile, matching: find.byIcon(Icons.calendar_month_outlined)),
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
