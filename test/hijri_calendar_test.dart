import 'package:al_qamar_sighting/services/hijri_calendar.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('tabular Hijri anchors', () {
    // 1 Muharram 1447 = 26 Jun 2025 (tabular).
    final m1447 = gregorianToHijri(DateTime.utc(2025, 6, 26));
    expect(m1447.day, 1);
    expect(m1447.month, 1);
    expect(m1447.year, 1447);
    // 1 Muharram 1448 = 16 Jun 2026 (tabular).
    final m1448 = gregorianToHijri(DateTime.utc(2026, 6, 16));
    expect(m1448.day, 1);
    expect(m1448.month, 1);
    expect(m1448.year, 1448);
    // 1 Rajab 1448 = 10 Dec 2026 (tabular) — the month of the
    // HilalMap screenshot in the project brief.
    final rajab = gregorianToHijri(DateTime.utc(2026, 12, 10));
    expect(rajab.day, 1);
    expect(rajab.month, 7);
    expect(rajab.year, 1448);
  });

  test('hijri month start round-trips', () {
    final start = hijriMonthStart(1448, 7);
    expect(start, DateTime.utc(2026, 12, 10));
    final back = gregorianToHijri(start);
    expect(back.day, 1);
    expect(back.month, 7);
    expect(back.year, 1448);
  });

  test('hijri month lengths', () {
    expect(hijriMonthLength(1448, 1), 30);
    expect(hijriMonthLength(1448, 2), 29);
    // 1447 is a leap year in the 30-year cycle (1447 % 30 == 7).
    expect(hijriMonthLength(1447, 12), 30);
    expect(hijriMonthLength(1448, 12), 29);
  });
}
