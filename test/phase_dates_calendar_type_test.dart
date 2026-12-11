// Tests for the "Datas das fases" rows on the home screen following
// the calendar type chosen in Settings > Interface > Calendário
// (Allyson, 2026-12-11):
//  - in Hijrah, every row date is the tabular Hijri date
//    ("7 Rajab 1448", "29 Jumada al-Akhirah 1448 / 1 Rajab
//    1448"), date only, without the time or weekday
//    (Allyson, 2026-12-11);
//  - in Persa, every row date is the Jalali date
//    ("25 Azar 1405", "18/19 Azar 1405");
//  - in Gregoriano (explicit or default), the rows keep the
//    Gregorian dates ("9/10 de dez.", "16 de dez.");
//  - Urjoon al-qadeem always shows the two days before the
//    conjunction, as a range like the crescent and month-start
//    rows (conjunction 7 Jan -> "5/6 de jan.");
//  - the two-day rows keep softWrap false, so the converted range
//    never breaks across lines either.
//
// The expected dates come from the app's own converters
// (lib/services/hijri_calendar.dart and persian_calendar.dart)
// applied to the events shown in December 2026 in Recife, and were
// checked against the Gregorian rows rendered by the app itself
// ("16 de dez.", "24 de dez.", "31 de dez.", "5/6 de jan.",
// "7 de jan."). Like the other
// phase-date tests, these run against the current month, so they
// are written for December 2026.
import 'package:al_qamar_sighting/models/calendar_type.dart';
import 'package:al_qamar_sighting/models/location.dart';
import 'package:al_qamar_sighting/screens/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _testApp({
  String calendarType = calendarGregorian,
  String languageCode = 'pt',
  bool passCalendarType = true,
}) =>
    MaterialApp(
      locale: Locale(languageCode),
      supportedLocales: const [Locale('pt'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: passCalendarType
          ? HomeScreen(
              languageCode: languageCode,
              onLanguageChanged: (_) {},
              location: AppLocation.defaultLocation,
              onLocationChanged: (_) {},
              calendarType: calendarType,
            )
          : HomeScreen(
              languageCode: languageCode,
              onLanguageChanged: (_) {},
              location: AppLocation.defaultLocation,
              onLocationChanged: (_) {},
            ),
    );

/// A phone-sized viewport (390x844 logical), like Allyson's phone.
void _phoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('phase dates follow the Hijri calendar type', (tester) async {
    _phoneViewport(tester);
    await tester.pumpWidget(_testApp(calendarType: calendarHijri));
    await tester.pump();

    // Two-day rows: the crescent straddles the Hijri month start
    // (9 Dec 2026 = 29 Jumada al-Akhirah, 10 Dec = 1 Rajab) and the
    // month start straddles Shaban (8 Jan 2027 = 30 Rajab,
    // 9 Jan = 1 Shaban).
    expect(
        find.text('29 Jumada al-Akhirah 1448 / 1 Rajab 1448'), findsOneWidget,
        reason: 'the crescent range must be the two converted days');
    expect(find.text('30 Rajab 1448 / 1 Shaban 1448'), findsOneWidget,
        reason: 'the month start range must be the two converted days');
    // The converted month-start range must not wrap either.
    final monthStartDate =
        tester.widget<Text>(find.text('30 Rajab 1448 / 1 Shaban 1448'));
    expect(monthStartDate.softWrap, isFalse,
        reason: 'the converted month start date must not wrap');

    // Single-date rows: converted date only, without the time.
    expect(find.text('7 Rajab 1448'), findsOneWidget,
        reason: 'first quarter must be the Hijri date, without the time');
    expect(find.text('15 Rajab 1448'), findsOneWidget,
        reason: 'full moon must be the Hijri date, without the time');
    expect(find.text('22 Rajab 1448'), findsOneWidget,
        reason: 'last quarter must be the Hijri date, without the time');
    expect(find.text('27/28 Rajab 1448'), findsOneWidget,
        reason: 'urjoon must be the two Hijri days before the '
            'conjunction, without the time or weekday');
    // Conjunction: exact date text, which also proves no time is
    // shown (the solver's minute wobbles between runs, but the day
    // is stable and the time is no longer displayed).
    expect(find.text('29 Rajab 1448'), findsOneWidget,
        reason: 'conjunction must be the Hijri date');

    // No Gregorian dates left in the phase-dates list.
    expect(find.text('9/10 de dez.'), findsNothing);
    expect(find.text('8/9 de jan.'), findsNothing);
    expect(find.textContaining('16 de dez.'), findsNothing);
    expect(find.textContaining('qui.'), findsNothing);
    expect(find.textContaining('qua.'), findsNothing);
    expect(find.textContaining('ter.'), findsNothing);

    expect(tester.takeException(), isNull);
  });

  testWidgets('phase dates follow the Persian calendar type', (tester) async {
    _phoneViewport(tester);
    await tester.pumpWidget(_testApp(calendarType: calendarPersian));
    await tester.pump();

    // Two-day rows inside one Jalali month.
    expect(find.text('18/19 Azar 1405'), findsOneWidget,
        reason: 'the crescent range must be the two converted days');
    expect(find.text('18/19 Dey 1405'), findsOneWidget,
        reason: 'the month start range must be the two converted days');
    final monthStartDate = tester.widget<Text>(find.text('18/19 Dey 1405'));
    expect(monthStartDate.softWrap, isFalse,
        reason: 'the converted month start date must not wrap');

    // Single-date rows: converted date only, without the time.
    expect(find.text('25 Azar 1405'), findsOneWidget,
        reason: 'first quarter must be the Jalali date, without the time');
    expect(find.text('3 Dey 1405'), findsOneWidget,
        reason: 'full moon must be the Jalali date, without the time');
    expect(find.text('10 Dey 1405'), findsOneWidget,
        reason: 'last quarter must be the Jalali date, without the time');
    expect(find.text('15/16 Dey 1405'), findsOneWidget,
        reason: 'urjoon must be the two Jalali days before the '
            'conjunction, without the time or weekday');
    // Conjunction: exact date text, without the time (see the
    // Hijri test above).
    expect(find.text('17 Dey 1405'), findsOneWidget,
        reason: 'conjunction must be the Jalali date');

    // No Gregorian dates left in the phase-dates list.
    expect(find.text('9/10 de dez.'), findsNothing);
    expect(find.text('8/9 de jan.'), findsNothing);
    expect(find.textContaining('16 de dez.'), findsNothing);
    expect(find.textContaining('qui.'), findsNothing);
    expect(find.textContaining('qua.'), findsNothing);
    expect(find.textContaining('ter.'), findsNothing);

    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'phase dates stay Gregorian with the Gregorian type and by '
      'default', (tester) async {
    _phoneViewport(tester);
    await tester.pumpWidget(_testApp(calendarType: calendarGregorian));
    await tester.pump();

    expect(find.text('9/10 de dez.'), findsOneWidget);
    expect(find.text('8/9 de jan.'), findsOneWidget);
    expect(find.text('16 de dez.'), findsOneWidget);
    expect(find.text('24 de dez.'), findsOneWidget);
    expect(find.text('31 de dez.'), findsOneWidget);
    // Urjoon: the two days before the 7 Jan conjunction.
    expect(find.text('5/6 de jan.'), findsOneWidget);
    expect(find.text('7 de jan.'), findsOneWidget);
    // No weekday on any row.
    expect(find.textContaining('qui.'), findsNothing);
    expect(find.textContaining('qua.'), findsNothing);
    expect(find.textContaining('ter.'), findsNothing);
    // The header still shows the Hijri date of today ("2 Rajab
    // 1448 AH"), but no converted event date may appear.
    expect(find.text('7 Rajab 1448'), findsNothing);
    expect(find.textContaining('Jumada al-Akhirah 1448 /'), findsNothing);

    // Without the parameter, HomeScreen defaults to Gregorian too.
    await tester.pumpWidget(_testApp(passCalendarType: false));
    await tester.pump();
    expect(find.text('9/10 de dez.'), findsOneWidget);
    expect(find.text('16 de dez.'), findsOneWidget);
    expect(find.text('5/6 de jan.'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('phase dates follow the Hijri type in English too',
      (tester) async {
    _phoneViewport(tester);
    await tester
        .pumpWidget(_testApp(calendarType: calendarHijri, languageCode: 'en'));
    await tester.pump();

    expect(find.text('7 Rajab 1448'), findsOneWidget,
        reason: 'the converted date must use the translated month name');
    expect(
        find.text('29 Jumada al-Akhirah 1448 / 1 Rajab 1448'), findsOneWidget);
    expect(find.text('27/28 Rajab 1448'), findsOneWidget,
        reason: 'the urjoon range must use the translated month name');
    expect(find.text('9/10 de dez.'), findsNothing);

    expect(tester.takeException(), isNull);
  });
}
