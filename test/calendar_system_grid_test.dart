// Tests for the calendar grid following the chosen calendar system
// (Allyson, 2026-12-12): with Hijrah selected the grid is the Islamic
// month itself, with its 29/30 lunar days; with Persa selected it is
// the Persian month, with Persian weekday abbreviations. Before this
// the grid was always the Gregorian month with converted day numbers.
import 'package:al_qamar_sighting/models/calendar_type.dart';
import 'package:al_qamar_sighting/models/sighting.dart';
import 'package:al_qamar_sighting/screens/calendar_screen.dart';
import 'package:al_qamar_sighting/services/hijri_calendar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpCalendar(
  WidgetTester tester, {
  required DateTime initialMonth,
  required String calendarType,
  Map<String, Object> prefs = const {},
}) async {
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues(prefs);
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

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt');
  });

  testWidgets('Hijrah grid is the Islamic month with 30 lunar days',
      (tester) async {
    // 15 dez 2026 está em Rajab 1448 (1 Rajab = 10 dez 2026), mês
    // ímpar de 30 dias.
    await _pumpCalendar(
      tester,
      initialMonth: DateTime(2026, 12, 15),
      calendarType: calendarHijri,
    );
    expect(find.text('Rajab 1448'), findsNWidgets(2));
    for (var day = 1; day <= 30; day++) {
      expect(find.text('$day'), findsOneWidget, reason: 'day $day of Rajab');
    }
    expect(find.text('31'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Hijrah grid shows 29 days in an even month', (tester) async {
    // Safar 1448 (mês par, 29 dias) começa em 16 jul 2026.
    await _pumpCalendar(
      tester,
      initialMonth: DateTime(2026, 7, 20),
      calendarType: calendarHijri,
    );
    expect(find.text('Safar 1448'), findsNWidgets(2));
    expect(find.text('29'), findsOneWidget);
    expect(find.text('30'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Hijrah navigation moves by Islamic months across years',
      (tester) async {
    await _pumpCalendar(
      tester,
      initialMonth: DateTime(2026, 12, 15),
      calendarType: calendarHijri,
    );
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    // Shaban 1448, mês par de 29 dias.
    expect(find.text("Shaban 1448"), findsNWidgets(2));
    expect(find.text('30'), findsNothing);

    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();
    expect(find.text('Jumada al-Akhirah 1448'), findsNWidgets(2));

    // Segurar a seta pula 10 anos Hijri.
    await tester.longPress(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    expect(find.text('Jumada al-Akhirah 1458'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Persian grid is the Persian month, weekday names in UI language',
      (tester) async {
    // Farvardin 1405 começa em 21 mar 2026 e tem 31 dias.
    await _pumpCalendar(
      tester,
      initialMonth: DateTime(2026, 3, 25),
      calendarType: calendarPersian,
    );
    expect(find.text('Farvardin 1405'), findsNWidgets(2));
    expect(find.text('31'), findsOneWidget);
    // Abreviações da semana no idioma da interface (português),
    // como sempre foi — sem letras persas fixas.
    for (final label in ['ش', 'ی', 'چ', 'پ', 'ج']) {
      expect(find.text(label), findsNothing, reason: 'weekday $label');
    }
    // A semana persa começa no sábado: 1 Farvardin 1405 foi um
    // sábado, então o dia 1 fica na primeira coluna, alinhado ao
    // rótulo mais à esquerda do cabeçalho (sábado, "S").
    final headerXs = [
      for (final label in ['S', 'D', 'T', 'Q'])
        for (final element in find.text(label).evaluate())
          tester.getCenter(find.byWidget(element.widget)).dx,
    ];
    final firstColumnX = headerXs.reduce((a, b) => a < b ? a : b);
    final dayOneX = tester.getCenter(find.text('1')).dx;
    expect((dayOneX - firstColumnX).abs(), lessThan(6));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Persian month lengths 30 and 29, navigation across years',
      (tester) async {
    // Mehr 1405 tem 30 dias (começa em 23 set 2026).
    await _pumpCalendar(
      tester,
      initialMonth: DateTime(2026, 10, 5),
      calendarType: calendarPersian,
    );
    expect(find.text('Mehr 1405'), findsNWidgets(2));
    expect(find.text('30'), findsOneWidget);
    expect(find.text('31'), findsNothing);

    // Esfand 1404 tem 29 dias (1404 não é bissexto); o mês seguinte
    // já é Farvardin 1405, com 31.
    await _pumpCalendar(
      tester,
      initialMonth: DateTime(2026, 3, 10),
      calendarType: calendarPersian,
    );
    expect(find.text('Esfand 1404'), findsNWidgets(2));
    expect(find.text('29'), findsOneWidget);
    expect(find.text('30'), findsNothing);

    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    expect(find.text('Farvardin 1405'), findsNWidgets(2));
    expect(find.text('31'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('marks stay on the absolute Gregorian date in Hijrah',
      (tester) async {
    // Marca em 12 dez 2026 = 3 Rajab 1448, com foto.
    final encoded = Sighting.encodeList([
      Sighting(
        date: DateTime(2026, 12, 12),
        seen: true,
        photoPath: '/tmp/foto.jpg',
      ),
    ]);
    await _pumpCalendar(
      tester,
      initialMonth: DateTime(2026, 12, 15),
      calendarType: calendarHijri,
      prefs: {'sightings_v1': encoded},
    );
    expect(find.byIcon(Icons.check), findsOneWidget);

    // Tocar no dia 3 abre a folha de 3 Rajab 1448 já marcada.
    await tester.tap(find.text('3'));
    await tester.pumpAndSettle();
    expect(find.text('3 Rajab 1448'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sighting badges are check (seen) and X (not seen)',
      (tester) async {
    // Allyson, 2026-12-13: o selo verde mostra ✓ e o vermelho, um X
    // (ícones vetoriais Icons.check/Icons.close, não emoji; antes
    // eram + e −). Cores, tamanho e posição do selo não mudam.
    final encoded = Sighting.encodeList([
      Sighting(date: DateTime(2026, 12, 10), seen: true),
      Sighting(date: DateTime(2026, 12, 11), seen: false),
    ]);
    await _pumpCalendar(
      tester,
      initialMonth: DateTime(2026, 12, 15),
      calendarType: calendarGregorian,
      prefs: {'sightings_v1': encoded},
    );
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.byIcon(Icons.close), findsOneWidget);
    expect(find.byIcon(Icons.add), findsNothing);
    expect(find.byIcon(Icons.remove), findsNothing);
    // Selo continua um círculo de 16 px: verde 0xFF059669 para
    // visualizada, vermelho 0xFFB0492F para não visualizada.
    for (final entry in {
      Icons.check: const Color(0xFF059669),
      Icons.close: const Color(0xFFB0492F),
    }.entries) {
      final badge = tester.widget<Container>(
        find
            .ancestor(
              of: find.byIcon(entry.key),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(badge.constraints?.maxWidth, 16);
      expect(badge.constraints?.maxHeight, 16);
      final decoration = badge.decoration as BoxDecoration;
      expect(decoration.shape, BoxShape.circle);
      expect(decoration.color, entry.value);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('today is highlighted in the Hijrah grid', (tester) async {
    await _pumpCalendar(
      tester,
      initialMonth: DateTime.now(),
      calendarType: calendarHijri,
    );
    final hijriToday = gregorianToHijri(DateTime.now());
    final todayText = tester.widget<Text>(find.text('${hijriToday.day}'));
    expect(todayText.style?.fontWeight, FontWeight.bold);
    expect(tester.takeException(), isNull);
  });

  testWidgets('year section navigates in Hijri years', (tester) async {
    await _pumpCalendar(
      tester,
      initialMonth: DateTime(2026, 12, 15),
      calendarType: calendarHijri,
    );
    await tester.tap(find.byKey(const Key('calendarMonthTitle')).first);
    await tester.pumpAndSettle();
    final field = find.byKey(const Key('calendarYearField'));
    expect(field, findsOneWidget);
    expect(tester.widget<TextField>(field).controller?.text, '1448');

    await tester.enterText(field, '1449');
    await tester.pumpAndSettle();
    expect(find.text('Rajab 1449'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
