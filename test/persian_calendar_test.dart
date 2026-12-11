// Tests for the Persian (Jalali) calendar conversion
// (lib/services/persian_calendar.dart), the arithmetic Jalali calendar
// (jalaali-js algorithm).
import 'package:al_qamar_sighting/services/persian_calendar.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('gregorianToPersian matches the Nowruz anchors', () {
    // Nowruz: 1 Farvardin 1403 = 20 mar 2024, 1404 = 21 mar 2025
    // (1403 é bissexto) e 1405 = 21 mar 2026.
    expect(gregorianToPersian(DateTime.utc(2024, 3, 20)),
        const PersianDate(1, 1, 1403));
    expect(gregorianToPersian(DateTime.utc(2025, 3, 21)),
        const PersianDate(1, 1, 1404));
    expect(gregorianToPersian(DateTime.utc(2026, 3, 21)),
        const PersianDate(1, 1, 1405));
    expect(gregorianToPersian(DateTime.utc(2027, 3, 21)),
        const PersianDate(1, 1, 1406));
  });

  test('gregorianToPersian matches dates inside the year', () {
    // 11 dez 2026 = 20 Azar 1405; 1 jan 2026 = 11 Dey 1404;
    // 22 jun 2026 = 1 Tir 1405; 22 dez 2025 = 1 Dey 1404.
    final d = gregorianToPersian(DateTime.utc(2026, 12, 11));
    expect((d.day, d.month, d.year), (20, 9, 1405));
    final j = gregorianToPersian(DateTime.utc(2026, 1, 1));
    expect((j.day, j.month, j.year), (11, 10, 1404));
    final t = gregorianToPersian(DateTime.utc(2026, 6, 22));
    expect((t.day, t.month, t.year), (1, 4, 1405));
    final e = gregorianToPersian(DateTime.utc(2025, 12, 22));
    expect((e.day, e.month, e.year), (1, 10, 1404));
  });

  test('persianToGregorian round-trips every day of 2024-2027', () {
    var day = DateTime.utc(2024, 1, 1);
    var count = 0;
    while (day.isBefore(DateTime.utc(2028, 1, 1))) {
      final p = gregorianToPersian(day);
      expect(persianToGregorian(p.year, p.month, p.day), day,
          reason: 'round trip failed on $day');
      count++;
      day = day.add(const Duration(days: 1));
    }
    expect(count, 1461);
  });

  test('persian month lengths add up to 365 or 366', () {
    for (var year = 1403; year <= 1406; year++) {
      var sum = 0;
      for (var month = 1; month <= 12; month++) {
        sum += persianMonthLength(year, month);
      }
      expect(sum, isPersianLeapYear(year) ? 366 : 365);
    }
    // 1403 é bissexto (Esfand com 30 dias); 1404-1406 não são.
    expect(isPersianLeapYear(1403), isTrue);
    expect(persianMonthLength(1403, 12), 30);
    expect(isPersianLeapYear(1404), isFalse);
    expect(persianMonthLength(1404, 12), 29);
    // Os 6 primeiros meses têm 31 dias, os 5 seguintes têm 30.
    for (var month = 1; month <= 6; month++) {
      expect(persianMonthLength(1404, month), 31);
    }
    for (var month = 7; month <= 11; month++) {
      expect(persianMonthLength(1404, month), 30);
    }
  });

  test('persianMonthKeys has the 12 months in order', () {
    expect(persianMonthKeys.length, 12);
    expect(persianMonthKeys.first, 'persianFarvardin');
    expect(persianMonthKeys.last, 'persianEsfand');
  });

  // Era Borji (1220–1303): meses zodiacais de duração variável.
  test('Borji era month lengths vary from 29 to 32 days', () {
    // 1220: Hamal 30, Jawza 32, Asad 32, Sunbula 30, Qaws 29.
    expect(
      [for (var m = 1; m <= 12; m++) persianMonthLength(1220, m)],
      [30, 31, 32, 31, 32, 30, 31, 30, 29, 30, 29, 30],
    );
    // Todos os anos Borji somam 365 ou 366, conforme o bissexto.
    for (var year = 1220; year <= 1303; year++) {
      var sum = 0;
      for (var month = 1; month <= 12; month++) {
        final length = persianMonthLength(year, month);
        expect(length, inInclusiveRange(29, 32),
            reason: 'Borji month $month of $year');
        sum += length;
      }
      expect(sum, isPersianLeapYear(year) ? 366 : 365, reason: 'year $year');
    }
    expect(isPersianLeapYear(1300), isTrue);
    expect(isPersianLeapYear(1303), isFalse);
  });

  test('Borji era conversion anchors', () {
    expect(persianToGregorian(1220, 1, 1), DateTime.utc(1841, 3, 21));
    expect(gregorianToPersian(DateTime.utc(1841, 3, 21)),
        const PersianDate(1, 1, 1220));
    // 32 de Mordad só existe na era Borji: 23 ago 1841.
    expect(gregorianToPersian(DateTime.utc(1841, 8, 23)),
        const PersianDate(32, 5, 1220));
    expect(persianToGregorian(1220, 5, 32), DateTime.utc(1841, 8, 23));
    // Último dia Borji: 30 Esfand 1303 = 20 mar 1925, véspera do
    // primeiro Nowruz moderno.
    expect(persianToGregorian(1303, 12, 30), DateTime.utc(1925, 3, 20));
    expect(persianToGregorian(1304, 1, 1), DateTime.utc(1925, 3, 21));
  });

  // Era moderna tabelada (1304–1498): bissextos oficiais de Teerã.
  test('modern era leap years follow the official table', () {
    for (final year in [1304, 1309, 1342, 1375, 1403, 1408, 1498]) {
      expect(isPersianLeapYear(year), isTrue, reason: '$year is leap');
      expect(persianMonthLength(year, 12), 30);
    }
    for (final year in [1305, 1404, 1407, 1497]) {
      expect(isPersianLeapYear(year), isFalse, reason: '$year is common');
      expect(persianMonthLength(year, 12), 29);
    }
    // Fim da tabela: 30 Esfand 1498 = 20 mar 2120.
    expect(persianToGregorian(1498, 12, 30), DateTime.utc(2120, 3, 20));
    expect(gregorianToPersian(DateTime.utc(2120, 3, 20)),
        const PersianDate(30, 12, 1498));
  });

  // Reserva aritmética fora das tabelas, sem travar ano nenhum.
  test('fallback outside 1220-1498 has no year lock', () {
    // Antes da era Borji.
    expect(persianToGregorian(1219, 1, 1), DateTime.utc(1840, 3, 21));
    expect(gregorianToPersian(DateTime.utc(1841, 3, 20)),
        const PersianDate(29, 12, 1219));
    // Depois da tabela moderna.
    expect(persianToGregorian(1499, 1, 1), DateTime.utc(2120, 3, 21));
    expect(gregorianToPersian(DateTime.utc(2121, 3, 21)),
        const PersianDate(1, 1, 1500));
    // Muito antes e muito depois: a conversão antiga lançava
    // ArgumentError fora de -61..3177; agora não trava.
    expect(persianToGregorian(1, 1, 1), DateTime.utc(622, 3, 21));
    expect(gregorianToPersian(DateTime.utc(4621, 3, 21)),
        const PersianDate(1, 1, 4000));
    final farFuture = persianToGregorian(4000, 12, 29);
    expect(gregorianToPersian(farFuture), const PersianDate(29, 12, 4000));
  });

  test('era boundaries are continuous, with no skipped day', () {
    for (final year in [1219, 1303, 1498]) {
      final lastDay =
          persianToGregorian(year, 12, persianMonthLength(year, 12));
      final nextYearStart = persianToGregorian(year + 1, 1, 1);
      expect(nextYearStart.difference(lastDay).inDays, 1,
          reason: 'boundary $year -> ${year + 1}');
    }
  });

  test('round trip every day of boundary years', () {
    for (final year in [1219, 1220, 1303, 1304, 1498, 1499]) {
      for (var month = 1; month <= 12; month++) {
        for (var day = 1; day <= persianMonthLength(year, month); day++) {
          final gregorian = persianToGregorian(year, month, day);
          expect(gregorianToPersian(gregorian), PersianDate(day, month, year),
              reason: 'round trip failed on $day/$month/$year');
        }
      }
    }
  });
}
