// Tests for the year-jump section on the Calendar screen (Allyson,
// 2026-12-11): the year arrows, "Ano" label, year field and "Hoje"
// button are hidden by default and only appear when the user taps
// the month-year title; the "1000-9999" range text must not appear
// anywhere. Typing the year, the year arrows and Hoje keep working
// in all three calendar types, respecting the navigation range
// (January 1800 to December 2200).
import 'package:al_qamar_sighting/l10n/date_format.dart';
import 'package:al_qamar_sighting/l10n/strings.dart';
import 'package:al_qamar_sighting/models/calendar_type.dart';
import 'package:al_qamar_sighting/screens/calendar_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpCalendar(
  WidgetTester tester, {
  required DateTime initialMonth,
  String calendarType = calendarGregorian,
}) async {
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(
    MaterialApp(
      home: CalendarScreen(
        key: ValueKey('$initialMonth-$calendarType'),
        languageCode: 'pt',
        calendarType: calendarType,
        initialMonth: initialMonth,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openYearSection(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('calendarMonthTitle')));
  await tester.pumpAndSettle();
}

String _yearFieldText(WidgetTester tester) {
  final field = tester.widget<TextField>(
    find.byKey(const Key('calendarYearField')),
  );
  return field.controller!.text;
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt');
  });

  testWidgets('year section is hidden until the title is tapped',
      (tester) async {
    await _pumpCalendar(tester, initialMonth: DateTime(2026, 12));
    expect(find.text('Dezembro de 2026'), findsNWidgets(2));

    // Escondida por padrão: nada da seção aparece.
    expect(find.byKey(const Key('calendarYearSection')), findsNothing);
    expect(find.byKey(const Key('calendarYearField')), findsNothing);
    expect(find.text('Ano'), findsNothing);
    expect(find.text('Hoje'), findsNothing);
    expect(find.textContaining('1000-9999'), findsNothing);

    // Tocar na data (título do mês) mostra a seção.
    await _openYearSection(tester);
    expect(find.byKey(const Key('calendarYearSection')), findsOneWidget);
    expect(find.text('Ano'), findsOneWidget);
    expect(find.text('Hoje'), findsOneWidget);
    expect(_yearFieldText(tester), '2026');
    expect(find.textContaining('1000-9999'), findsNothing);

    // Tocar de novo esconde, sem quebrar as setas de mês nem o
    // pulo de 10 anos ao segurar a seta.
    await _openYearSection(tester);
    expect(find.byKey(const Key('calendarYearSection')), findsNothing);
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    expect(find.text('Janeiro de 2027'), findsNWidgets(2));
    await tester.longPress(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();
    expect(find.text('Janeiro de 2017'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('typing the year, year arrows and Hoje navigate', (tester) async {
    await _pumpCalendar(tester, initialMonth: DateTime(2026, 12));
    await _openYearSection(tester);

    await tester.enterText(
      find.byKey(const Key('calendarYearField')),
      '2030',
    );
    await tester.pumpAndSettle();
    expect(find.text('Dezembro de 2030'), findsNWidgets(2));
    expect(_yearFieldText(tester), '2030');

    await tester.tap(find.byKey(const Key('calendarYearForward')));
    await tester.pumpAndSettle();
    expect(find.text('Dezembro de 2031'), findsNWidgets(2));
    expect(_yearFieldText(tester), '2031');

    await tester.tap(find.byKey(const Key('calendarYearBack')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('calendarYearBack')));
    await tester.pumpAndSettle();
    expect(find.text('Dezembro de 2029'), findsNWidgets(2));

    await tester.tap(find.byKey(const Key('calendarTodayButton')));
    await tester.pumpAndSettle();
    expect(find.text(monthYearLabel(DateTime.now(), 'pt')), findsNWidgets(2));
    expect(_yearFieldText(tester), '${DateTime.now().year}');
    expect(tester.takeException(), isNull);
  });

  testWidgets('typed year respects the navigation range', (tester) async {
    await _pumpCalendar(tester, initialMonth: DateTime(2026, 12));
    await _openYearSection(tester);

    await tester.enterText(
      find.byKey(const Key('calendarYearField')),
      '1000',
    );
    await tester.pumpAndSettle();
    expect(find.text('Janeiro de 1800'), findsNWidgets(2));
    expect(_yearFieldText(tester), '1800');

    await tester.enterText(
      find.byKey(const Key('calendarYearField')),
      '9999',
    );
    await tester.pumpAndSettle();
    expect(find.text('Dezembro de 2200'), findsNWidgets(2));
    expect(_yearFieldText(tester), '2200');
    expect(find.textContaining('1000-9999'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('year section works in Hijrah and Persa', (tester) async {
    await _pumpCalendar(
      tester,
      initialMonth: DateTime(2026, 12),
      calendarType: calendarHijri,
    );
    expect(find.byKey(const Key('calendarYearSection')), findsNothing);
    await _openYearSection(tester);
    expect(_yearFieldText(tester), '1448');
    expect(find.textContaining('1000-9999'), findsNothing);

    await tester.enterText(
      find.byKey(const Key('calendarYearField')),
      '1449',
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('1449'), findsWidgets);
    expect(_yearFieldText(tester), '1449');

    await _pumpCalendar(
      tester,
      initialMonth: DateTime(2026, 12),
      calendarType: calendarPersian,
    );
    expect(find.byKey(const Key('calendarYearSection')), findsNothing);
    await _openYearSection(tester);
    expect(_yearFieldText(tester), '1405');
    expect(find.textContaining('1000-9999'), findsNothing);

    await tester.tap(find.byKey(const Key('calendarYearForward')));
    await tester.pumpAndSettle();
    expect(find.textContaining('1406'), findsWidgets);
    expect(_yearFieldText(tester), '1406');
    expect(tester.takeException(), isNull);
  });

  test('year/today strings exist in all 15 languages, no range text', () {
    for (final code in supportedLanguageCodes) {
      expect(t('year', code), isNot('year'), reason: 'year missing in $code');
      expect(t('today', code), isNot('today'),
          reason: 'today missing in $code');
    }
    for (final byLanguage in appStrings.values) {
      for (final value in byLanguage.values) {
        expect(value, isNot(contains('1000-9999')));
      }
    }
  });
}
