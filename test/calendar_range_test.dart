// Tests for the expanded Calendar navigation range (Allyson,
// 2026-12-11): the Calendar screen used to lock backwards at
// January 2026; now it reaches January 1800 to December 2200 —
// covering the Persian Borji era (1220–1303), the modern tabulated
// era (1304–1498) and the arithmetic fallback on both sides — in
// all three calendar types. Month arrows move one month; holding
// an arrow jumps 10 years.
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
        // Chave por mês/tipo: sem ela, um segundo pumpWidget no
        // mesmo teste reaproveitaria o State anterior.
        key: ValueKey('$initialMonth-$calendarType'),
        languageCode: 'pt',
        calendarType: calendarType,
        initialMonth: initialMonth,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt');
  });

  testWidgets('navigation goes back before January 2026', (tester) async {
    await _pumpCalendar(tester, initialMonth: DateTime(2026, 1));
    expect(find.text('Janeiro de 2026'), findsNWidgets(2));

    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();

    // Antes da expansão, a seta para trás travava em janeiro de 2026.
    expect(find.text('Dezembro de 2025'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('holding an arrow jumps 10 years', (tester) async {
    await _pumpCalendar(tester, initialMonth: DateTime(2026, 12));
    expect(find.text('Dezembro de 2026'), findsNWidgets(2));

    await tester.longPress(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();
    expect(find.text('Dezembro de 2016'), findsNWidgets(2));

    await tester.longPress(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    await tester.longPress(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    expect(find.text('Dezembro de 2036'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('navigation stops at January 1800 and December 2200',
      (tester) async {
    await _pumpCalendar(tester, initialMonth: DateTime(1800, 1));
    expect(find.text('Janeiro de 1800'), findsNWidgets(2));
    final back = tester.widget<IconButton>(
      find.ancestor(
        of: find.byIcon(Icons.chevron_left),
        matching: find.byType(IconButton),
      ),
    );
    expect(back.onPressed, isNull,
        reason: 'back arrow must be disabled at the minimum month');

    await _pumpCalendar(tester, initialMonth: DateTime(2200, 12));
    expect(find.text('Dezembro de 2200'), findsNWidgets(2));
    final forward = tester.widget<IconButton>(
      find.ancestor(
        of: find.byIcon(Icons.chevron_right),
        matching: find.byType(IconButton),
      ),
    );
    expect(forward.onPressed, isNull,
        reason: 'forward arrow must be disabled at the maximum month');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Persian type reaches the Borji era and past 1498',
      (tester) async {
    // Abril de 1841 está em Farvardin 1220 (desde 21 mar 1841),
    // primeiro mês da era Borji tabelada; a grade é a do mês persa.
    await _pumpCalendar(
      tester,
      initialMonth: DateTime(1841, 4),
      calendarType: calendarPersian,
    );
    expect(find.textContaining('1220'), findsWidgets);
    expect(tester.takeException(), isNull);

    // Março de 2120 está em Esfand 1498, último mês da tabela
    // moderna; abril já está em Farvardin 1499, na reserva
    // aritmética.
    await _pumpCalendar(
      tester,
      initialMonth: DateTime(2120, 3),
      calendarType: calendarPersian,
    );
    expect(find.textContaining('1498'), findsWidgets);
    await _pumpCalendar(
      tester,
      initialMonth: DateTime(2120, 4),
      calendarType: calendarPersian,
    );
    expect(find.textContaining('1499'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Hijri type works at both ends of the range', (tester) async {
    await _pumpCalendar(
      tester,
      initialMonth: DateTime(1800, 1),
      calendarType: calendarHijri,
    );
    // Janeiro de 1800 é Sha'ban/Ramadan de 1214 AH (tabular).
    expect(find.textContaining('1214'), findsWidgets);
    expect(tester.takeException(), isNull);

    await _pumpCalendar(
      tester,
      initialMonth: DateTime(2200, 12),
      calendarType: calendarHijri,
    );
    expect(find.textContaining('1627'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
