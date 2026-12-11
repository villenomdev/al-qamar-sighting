import 'package:al_qamar_sighting/services/moon_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('true conjunction December 2026 matches the astronomical value', () {
    // True new Moon: 9 Dec 2026, 00:52 UTC (astronomical tables;
    // the mean engine alone gives 10:42 UTC, ~10 h off).
    final mean = MoonCalculator.meanConjunctionOnOrAfter(
      DateTime.utc(2026, 12, 1),
    );
    final solved = MoonCalculator.trueConjunctionNear(mean);
    final expected = DateTime.utc(2026, 12, 9, 0, 52);
    expect(
      solved.difference(expected).abs(),
      lessThan(const Duration(hours: 1)),
    );
  });

  test('analytic sunset matches the sampling sunset in Recife', () {
    final analytic = MoonCalculator.sunsetUtcForLocalDate(
      DateTime.utc(2026, 12, 9),
      -8.05,
      -34.90,
    );
    expect(analytic, isNotNull);
    // Recife sunset on 9 Dec 2026 is about 20:29 UTC (17:29 local).
    final expected = DateTime.utc(2026, 12, 9, 20, 29);
    expect(
      analytic!.difference(expected).abs(),
      lessThan(const Duration(minutes: 20)),
    );
  });

  test('moonrise/moonset in Recife on 10 Dec 2026', () {
    final riseSet = MoonCalculator.moonRiseSetUtc(
      DateTime.utc(2026, 12, 10),
      -8.05,
      -34.90,
    );
    // About 06:00 local rise (09:00 UTC) and 18:59 local set (21:59 UTC).
    expect(riseSet.riseUtc, isNotNull);
    expect(riseSet.setUtc, isNotNull);
    expect(
      riseSet.riseUtc!.difference(DateTime.utc(2026, 12, 10, 9, 0)).abs(),
      lessThan(const Duration(minutes: 40)),
    );
    expect(
      riseSet.setUtc!.difference(DateTime.utc(2026, 12, 10, 21, 59)).abs(),
      lessThan(const Duration(minutes: 40)),
    );
  });

  test('full Moon December 2026 is 24 December', () {
    final full = MoonCalculator.eventsAround(DateTime.utc(2026, 12, 10));
    expect(full.fullMoon.day, 24);
    expect(full.fullMoon.month, 12);
  });
}
