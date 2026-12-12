// Tests for Allyson's 2026-12-11 requests on the Calendar screen:
//  - in the Hijrah calendar, the month title is only the Islamic
//    month name and the year, without the AH abbreviation (the web
//    screenshot showed "Rajab 1448 AH");
//  - between the calendar grid and the Quran quote there is the
//    "Datas das fases" catalog identical to the web (Allyson,
//    2026-12-11): one lunation in fixed order (Crescente,
//    Primeiro quarto, Lua cheia, Último quarto, Urjoon,
//    Conjunção), anchored on the hilal closest to day 1, dates
//    allowed outside the displayed month, no Urjoon description.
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

  test('lunarEventsInMonth matches the web lunation for December 2026', () {
    final events = lunarEventsInMonth(
      DateTime(2026, 12),
      longitude: -34.90,
    );

    // Uma lunação só, ordem fixa da web: a conjunção de abertura
    // (8 de dez.) não é linha; Urjoon e Conjunção são os do ciclo
    // seguinte e caem em janeiro.
    expect(
      events.map((e) => e.key).toList(),
      [
        'crescentSighting',
        'firstQuarter',
        'fullMoon',
        'lastQuarter',
        'urjoon',
        'conjunction',
      ],
    );
    (int, int) localMonthDay(DateTime utc) {
      final local = utcToLocalWallClock(utc, -34.90);
      return (local.month, local.day);
    }

    expect(localMonthDay(events[0].date), (12, 9));
    expect(localMonthDay(events[0].endDate!), (12, 10));
    expect(localMonthDay(events[1].date), (12, 17));
    expect(localMonthDay(events[2].date), (12, 23));
    expect(localMonthDay(events[3].date), (12, 30));
    expect(localMonthDay(events[4].date), (1, 5));
    expect(localMonthDay(events[4].endDate!), (1, 6));
    expect(localMonthDay(events[5].date), (1, 7));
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
    // Título do mês e mês à direita do título do catálogo, como na web.
    expect(find.text('Jumada al-Akhirah – Rajab 1448'), findsNWidgets(2));
    expect(find.textContaining(' AH'), findsNothing,
        reason: 'the Hijrah title must not show the AH abbreviation');
    expect(tester.takeException(), isNull);
  });

  testWidgets('catalog of the month phases sits between the grid and the quote',
      (tester) async {
    await _pumpCalendar(tester, initialMonth: DateTime(2026, 12));
    expect(find.text('Dezembro de 2026'), findsNWidgets(2));

    await _showCatalog(tester);

    final catalog = find.byKey(const Key('calendarPhaseCatalog'));
    expect(catalog, findsOneWidget);
    expect(
      find.descendant(of: catalog, matching: find.byType(Card)),
      findsOneWidget,
      reason: 'the catalog must be a theme Card, like the other blocks',
    );
    // Mês exibido à direita do título e nenhuma descrição do
    // Urjoon, como na web.
    expect(
      find.descendant(of: catalog, matching: find.text('Dezembro de 2026')),
      findsOneWidget,
    );
    expect(
      find.descendant(
          of: catalog, matching: find.textContaining('Lua velha')),
      findsNothing,
      reason: 'the web catalog shows no Urjoon description',
    );
    expect(find.text('Datas das fases'), findsOneWidget);

    // As seis linhas da web para dezembro de 2026, só com as datas.
    for (final text in [
      'Crescente (avistamento)',
      '9/10 de dez.',
      'Primeiro quarto',
      '17 de dez.',
      'Lua cheia',
      '23 de dez.',
      'Último quarto',
      '30 de dez.',
      'Urjoon al-qadeem',
      '5/6 de jan.',
      'Conjunção',
      '7 de jan.',
    ]) {
      expect(
        find.descendant(of: catalog, matching: find.text(text)),
        findsOneWidget,
        reason: 'catalog row missing: $text',
      );
    }

    // Nada do ciclo anterior: sem Último quarto de 1 de dez., sem
    // Urjoon 6/7 e sem a conjunção de abertura de 8 de dez.
    for (final text in ['1 de dez.', '6/7 de dez.', '8 de dez.']) {
      expect(
        find.descendant(of: catalog, matching: find.text(text)),
        findsNothing,
        reason: 'previous cycle must not appear: $text',
      );
    }
    // Ordem fixa da web, de cima para baixo.
    double dy(String text) => tester
        .getTopLeft(
            find.descendant(of: catalog, matching: find.text(text)))
        .dy;
    expect(dy('Crescente (avistamento)'), lessThan(dy('Primeiro quarto')));
    expect(dy('Primeiro quarto'), lessThan(dy('Lua cheia')));
    expect(dy('Lua cheia'), lessThan(dy('Último quarto')));
    expect(dy('Último quarto'), lessThan(dy('Urjoon al-qadeem')));
    expect(dy('Urjoon al-qadeem'), lessThan(dy('Conjunção')));

    // A citação do Alcorão saiu do Calendário para o Início
    // (Allyson, 2026-12-11); o catálogo fica.
    expect(find.byKey(const Key('quranQuote')), findsNothing);
    expect(
      find.textContaining('Perguntam-te pelas luas crescentes'),
      findsNothing,
      reason: 'the Quran quote moved to Home',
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
    // Mesmas seis linhas, datas Hijri sem ano, como na web.
    for (final text in [
      '29 Jumada al-Akhirah / 1 Rajab',
      '8 Rajab',
      '14 Rajab',
      '21 Rajab',
      '27/28 Rajab',
      '29 Rajab',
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
    expect(find.text('Janeiro de 2027'), findsNWidgets(2));

    await _showCatalog(tester);
    final catalog = find.byKey(const Key('calendarPhaseCatalog'));
    // Janeiro de 2027 ancora no hilal de 8/9 de janeiro: o
    // Crescente abre o catálogo e o Urjoon/Conjunção de dezembro
    // (5/6 e 7 de jan.) não aparecem.
    expect(
      find.descendant(of: catalog, matching: find.text('8/9 de jan.')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: catalog, matching: find.text('5/6 de jan.')),
      findsNothing,
    );
    expect(
      find.descendant(of: catalog, matching: find.text('7 de jan.')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });
}
