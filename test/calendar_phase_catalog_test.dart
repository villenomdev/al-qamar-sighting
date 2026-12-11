// Tests for Allyson's 2026-12-11 requests on the Calendar screen:
//  - in the Hijrah calendar, the month title is only the Islamic
//    month name and the year, without the AH abbreviation (the web
//    screenshot showed "Rajab 1448 AH");
//  - between the calendar grid and the Quran quote there is a
//    catalog of the main Moon phases of the month being shown,
//    including Urjoon Al-Qadeem, in the app style and translated
//    into the 15 languages.
import 'package:al_qamar_sighting/l10n/strings.dart';
import 'package:al_qamar_sighting/models/calendar_type.dart';
import 'package:al_qamar_sighting/models/location.dart';
import 'package:al_qamar_sighting/moon/moon_phase.dart';
import 'package:al_qamar_sighting/screens/calendar_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpCalendar(
  WidgetTester tester, {
  required DateTime initialMonth,
  String calendarType = calendarGregorian,
  String languageCode = 'pt',
}) async {
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(
    MaterialApp(
      home: CalendarScreen(
        key: ValueKey('$initialMonth-$calendarType-$languageCode'),
        languageCode: languageCode,
        calendarType: calendarType,
        initialMonth: initialMonth,
        longitude: -34.90, // Recife, como nos prints dele.
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _showCatalog(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.byKey(const Key('calendarPhaseCatalog')),
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt');
    await initializeDateFormatting('en');
  });

  test('lunarEventsInMonth lists the main phases of December 2026', () {
    final events = lunarEventsInMonth(
      DateTime(2026, 12),
      longitude: -34.90,
    );

    expect(
      events.map((e) => e.key).toList(),
      [
        // Dezembro de 2026 tem dois últimos quartos (1 e 30), e os
        // dois entram no catálogo.
        'lastQuarter',
        'urjoon',
        'conjunction',
        'crescentSighting',
        'firstQuarter',
        'fullMoon',
        'lastQuarter',
      ],
      reason: 'the catalog must include Urjoon Al-Qadeem and the '
          'other main phases of the month, in chronological order',
    );

    int localDay(DateTime utc) => utcToLocalWallClock(utc, -34.90).day;
    expect(localDay(events.first.date), 1);
    final byKey = {for (final e in events) e.key: e};
    // Urjoon: os dois dias antes da conjunção de 8 de dezembro.
    expect(localDay(byKey['urjoon']!.date), 6);
    expect(localDay(byKey['urjoon']!.endDate!), 7);
    expect(localDay(byKey['conjunction']!.date), 8);
    // Crescente (avistamento): os dois dias seguintes à conjunção.
    expect(localDay(byKey['crescentSighting']!.date), 9);
    expect(localDay(byKey['crescentSighting']!.endDate!), 10);
    expect(localDay(byKey['firstQuarter']!.date), 16);
    expect(localDay(byKey['fullMoon']!.date), 24);
    expect(localDay(byKey['lastQuarter']!.date), 31);
  });

  test('month phase catalog strings exist in all 15 languages', () {
    for (final key in [
      'monthMoonPhases',
      'crescentSighting',
      'firstQuarter',
      'fullMoon',
      'lastQuarter',
      'urjoon',
      'conjunction',
    ]) {
      for (final code in supportedLanguageCodes) {
        expect(t(key, code), isNot(key), reason: 'missing $key in $code');
        expect(t(key, code).isNotEmpty, isTrue);
      }
    }
    expect(t('monthMoonPhases', 'pt'), 'Fases da Lua do mês');
  });

  testWidgets('Hijrah month title has no AH abbreviation, only month and year',
      (tester) async {
    await _pumpCalendar(
      tester,
      initialMonth: DateTime(2026, 12),
      calendarType: calendarHijri,
    );

    // Dezembro de 2026 cruza Jumada al-Akhirah e Rajab de 1448; o
    // título é só mês e ano, sem a sigla AH do print da web.
    expect(find.text('Jumada al-Akhirah – Rajab 1448'), findsOneWidget);
    expect(find.textContaining(' AH'), findsNothing,
        reason: 'the Hijrah title must not show the AH abbreviation');
    expect(tester.takeException(), isNull);
  });

  testWidgets('catalog of the month phases sits between the grid and the quote',
      (tester) async {
    await _pumpCalendar(tester, initialMonth: DateTime(2026, 12));
    expect(find.text('Dezembro de 2026'), findsOneWidget);

    await _showCatalog(tester);

    final catalog = find.byKey(const Key('calendarPhaseCatalog'));
    expect(catalog, findsOneWidget);
    expect(
      find.descendant(of: catalog, matching: find.byType(Card)),
      findsNothing,
      reason: 'the catalog itself is the theme Card',
    );
    expect(
      tester.widget(catalog),
      isA<Card>(),
      reason: 'the catalog must be a theme Card, like the other blocks',
    );
    expect(find.text('Fases da Lua do mês'), findsOneWidget);

    // As principais fases de dezembro de 2026, só com as datas.
    for (final text in [
      'Urjoon al-qadeem',
      '6/7 de dez.',
      'Conjunção',
      '8 de dez.',
      'Crescente (avistamento)',
      '9/10 de dez.',
      'Primeiro quarto',
      '16 de dez.',
      'Lua cheia',
      '24 de dez.',
      '1 de dez.',
      '31 de dez.',
    ]) {
      expect(
        find.descendant(of: catalog, matching: find.text(text)),
        findsOneWidget,
        reason: 'catalog row missing: $text',
      );
    }

    // Dezembro de 2026 tem dois últimos quartos (1 e 31 de dez.).
    expect(
      find.descendant(of: catalog, matching: find.text('Último quarto')),
      findsNWidgets(2),
    );

    // A citação continua abaixo do catálogo.
    await tester.scrollUntilVisible(
      find.byKey(const Key('calendarQuote')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Perguntam-te pelas luas crescentes'),
      findsOneWidget,
      reason: 'the Quran quote must remain below the catalog',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('catalog dates follow the Hijrah calendar without AH',
      (tester) async {
    await _pumpCalendar(
      tester,
      initialMonth: DateTime(2026, 12),
      calendarType: calendarHijri,
    );
    await _showCatalog(tester);

    final catalog = find.byKey(const Key('calendarPhaseCatalog'));
    for (final text in [
      '26/27 Jumada al-Akhirah 1448',
      '28 Jumada al-Akhirah 1448',
      '29 Jumada al-Akhirah 1448 / 1 Rajab 1448',
      '7 Rajab 1448',
      '15 Rajab 1448',
      '22 Rajab 1448',
    ]) {
      expect(
        find.descendant(of: catalog, matching: find.text(text)),
        findsOneWidget,
        reason: 'Hijrah catalog row missing: $text',
      );
    }
    expect(
      find.descendant(of: catalog, matching: find.textContaining(' AH')),
      findsNothing,
      reason: 'catalog dates must not show the AH abbreviation either',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('catalog updates when navigating to the next month',
      (tester) async {
    await _pumpCalendar(tester, initialMonth: DateTime(2026, 12));
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    expect(find.text('Janeiro de 2027'), findsOneWidget);

    await _showCatalog(tester);
    final catalog = find.byKey(const Key('calendarPhaseCatalog'));
    // Janeiro de 2027: Urjoon nos dois dias antes da conjunção
    // de 7 de janeiro, como na lista da tela inicial.
    expect(
      find.descendant(of: catalog, matching: find.text('5/6 de jan.')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: catalog, matching: find.text('7 de jan.')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: catalog, matching: find.text('8/9 de jan.')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
