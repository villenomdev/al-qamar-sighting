// Tests for the "Cálculo da Hégira" adjustment (Allyson,
// 2026-12-13): Configurações > Calendário (new divider between
// Interface and Lembrete) holds "Tipo" and, below it, "Cálculo da
// Hégira" with subtitle "Diminua ou aumente os dias" and a slider
// -2, -1, 0, 1, 2 (default 0). Positive advances the Hijri date
// shown, negative moves it back; month lengths stay 29/30 and
// marks/photos/today stay on absolute Gregorian dates.
import 'dart:convert';

import 'package:al_qamar_sighting/l10n/strings.dart';
import 'package:al_qamar_sighting/main.dart';
import 'package:al_qamar_sighting/models/calendar_type.dart';
import 'package:al_qamar_sighting/models/location.dart';
import 'package:al_qamar_sighting/screens/calendar_screen.dart';
import 'package:al_qamar_sighting/screens/settings_screen.dart';
import 'package:al_qamar_sighting/services/backup_service.dart';
import 'package:al_qamar_sighting/services/hijri_calendar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('hijri offset conversion', () {
    // 1 Rajab 1448 = 10 Dec 2026 (tabular anchor).
    final rajab1 = DateTime.utc(2026, 12, 10);

    test('offset 0 is the plain tabular calendar', () {
      final h = gregorianToHijri(rajab1, offsetDays: 0);
      expect((h.day, h.month, h.year), (1, 7, 1448));
      expect(hijriMonthStart(1448, 7, offsetDays: 0), rajab1);
    });

    test('positive offset advances the Hijri date, negative goes back', () {
      final plus = gregorianToHijri(rajab1, offsetDays: 1);
      expect((plus.day, plus.month, plus.year), (2, 7, 1448));
      final plus2 = gregorianToHijri(rajab1, offsetDays: 2);
      expect((plus2.day, plus2.month, plus2.year), (3, 7, 1448));
      // One day before 1 Rajab is 29 Jumada al-Akhirah (29-day month).
      final minus = gregorianToHijri(rajab1, offsetDays: -1);
      expect((minus.day, minus.month, minus.year), (29, 6, 1448));
      final minus2 = gregorianToHijri(rajab1, offsetDays: -2);
      expect((minus2.day, minus2.month, minus2.year), (28, 6, 1448));
    });

    test('month boundary: +1 reaches 1 Rajab a Gregorian day earlier', () {
      final dayBefore = DateTime.utc(2026, 12, 9);
      final shifted = gregorianToHijri(dayBefore, offsetDays: 1);
      expect((shifted.day, shifted.month, shifted.year), (1, 7, 1448));
      expect(hijriMonthStart(1448, 7, offsetDays: 1), dayBefore);
      expect(
          hijriMonthStart(1448, 7, offsetDays: -1), DateTime.utc(2026, 12, 11));
      // Month lengths do not change with the adjustment.
      expect(hijriMonthLength(1448, 7), 30);
      expect(hijriMonthLength(1448, 6), 29);
    });

    test('round trip Gregorian -> Hijri -> Gregorian for every offset', () {
      for (final offset in [-2, -1, 0, 1, 2]) {
        for (final date in [
          DateTime.utc(2026, 12, 9),
          DateTime.utc(2026, 12, 10),
          DateTime.utc(2027, 1, 8),
          DateTime.utc(2025, 6, 26),
        ]) {
          final h = gregorianToHijri(date, offsetDays: offset);
          final back =
              hijriToGregorian(h.year, h.month, h.day, offsetDays: offset);
          expect(back, date, reason: 'offset $offset, date $date');
          final start = hijriMonthStart(h.year, h.month, offsetDays: offset);
          final first = gregorianToHijri(start, offsetDays: offset);
          expect((first.day, first.month, first.year), (1, h.month, h.year));
        }
      }
    });

    test('offset is clamped to -2..2', () {
      expect(clampHijriOffset(5), 2);
      expect(clampHijriOffset(-5), -2);
      final h = gregorianToHijri(rajab1, offsetDays: 9);
      expect((h.day, h.month), (3, 7));
    });
  });

  test('new labels exist in all 15 languages', () {
    for (final key in ['hijriCalculation', 'hijriCalculationSubtitle']) {
      for (final code in supportedLanguageCodes) {
        expect(t(key, code), isNot(key), reason: 'missing $key in $code');
        expect(t(key, code).isNotEmpty, isTrue);
      }
    }
    expect(t('hijriCalculation', 'pt'), 'Cálculo da Hégira');
    expect(t('hijriCalculationSubtitle', 'pt'), 'Diminua ou aumente os dias');
    expect(t('calendar', 'pt'), 'Calendário');
    expect(t('type', 'pt'), 'Tipo');
  });

  group('backup', () {
    test('offset round-trips through backup export/import', () {
      const data = BackupData(
        version: kBackupFormatVersion,
        settings: BackupSettings(
          languageCode: 'pt',
          interfaceStyle: themeDefault,
          fontSize: 14,
          location: AppLocation.unknown,
          hijriOffsetDays: -2,
        ),
        sightings: [],
      );
      final parsed = BackupData.parse(data.encode());
      expect(parsed.settings.hijriOffsetDays, -2);
    });

    test('old backup without the offset imports as 0, invalid clamps', () {
      final old = BackupData.parse(jsonEncode({
        'version': 2,
        'settings': {'languageCode': 'pt', 'fontSize': 14},
        'sightings': [],
      }));
      expect(old.settings.hijriOffsetDays, 0);
      final wild = BackupData.parse(jsonEncode({
        'version': 2,
        'settings': {'hijriOffsetDays': 7},
        'sightings': [],
      }));
      expect(wild.settings.hijriOffsetDays, 2);
    });
  });

  testWidgets(
      'Settings: Calendário divider between Interface and Lembrete, '
      'Tipo above Cálculo da Hégira, slider -2..2 default 0', (tester) async {
    tester.view.physicalSize = const Size(390, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    int? changed;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(themeDefault),
        home: SettingsScreen(
          languageCode: 'pt',
          onLanguageChanged: (_) {},
          location: AppLocation.unknown,
          onLocationChanged: (_) {},
          interfaceStyle: themeDefault,
          onInterfaceChanged: (_) {},
          fontSize: kFontSizeDefault,
          onFontSizeChanged: (_) {},
          calendarType: calendarGregorian,
          onCalendarTypeChanged: (_) {},
          onHijriOffsetChanged: (value) => changed = value,
          onImportBackup: () {},
          onExportBackup: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    double dy(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(dy('Interface'), lessThan(dy('Calendário')));
    expect(dy('Calendário'), lessThan(dy('Tipo')));
    expect(dy('Tipo'), lessThan(dy('Cálculo da Hégira')));
    expect(dy('Cálculo da Hégira'), lessThan(dy('Lembrete')));
    expect(find.text('Diminua ou aumente os dias'), findsOneWidget);
    // The moved field shows only "Tipo" plus the current value.
    final tile = find.byKey(const Key('calendarTypeTile'));
    expect(
        find.descendant(of: tile, matching: find.text('Tipo')), findsOneWidget);
    expect(find.descendant(of: tile, matching: find.text('Gregoriano')),
        findsOneWidget);
    expect(find.descendant(of: tile, matching: find.text('Calendário')),
        findsNothing);

    final slider =
        tester.widget<Slider>(find.byKey(const Key('hijriOffsetSlider')));
    expect(slider.min, -2);
    expect(slider.max, 2);
    expect(slider.divisions, 4);
    expect(slider.value, 0);
    expect(find.text('0'), findsOneWidget);

    // Tapping the right end of the track selects +2.
    final rect = tester.getRect(find.byKey(const Key('hijriOffsetSlider')));
    await tester.tapAt(Offset(rect.right - 4, rect.center.dy));
    await tester.pump();
    expect(changed, 2);
  });

  testWidgets('saved offset persists and shifts the home Hijri line',
      (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'hijri_offset_days': 1});
    await tester.pumpWidget(const AlQamarApp());
    await tester.pumpAndSettle();

    final now = DateTime.now();
    final shifted = gregorianToHijri(
      DateTime(now.year, now.month, now.day),
      offsetDays: 1,
    );
    expect(
      find.text('${shifted.day} ${t(hijriMonthKeys[shifted.month - 1], 'pt')} '
          '${shifted.year} AH'),
      findsOneWidget,
    );

    await tester.tap(find.text('Configurações'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
        find.byKey(const Key('hijriOffsetSlider')), 100);
    final slider =
        tester.widget<Slider>(find.byKey(const Key('hijriOffsetSlider')));
    expect(slider.value, 1);
    expect(find.text('+1'), findsOneWidget);
  });

  testWidgets('Hijri calendar grid labeling shifts with the offset',
      (tester) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    // 9 Dec 2026 is 29 Jumada al-Akhirah tabular; with +1 it is
    // already 1 Rajab, so the grid shows Rajab 1448.
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(themeDefault),
        home: CalendarScreen(
          languageCode: 'pt',
          calendarType: calendarHijri,
          hijriOffsetDays: 1,
          initialMonth: DateTime(2026, 12, 9),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('${t('hijriRajab', 'pt')} 1448'), findsWidgets);
    expect(find.text('1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
