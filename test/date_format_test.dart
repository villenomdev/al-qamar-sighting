// Tests for Allyson's 2026-12-11 capitalization fix: in Portuguese
// and Spanish, the "de" between month and year is lowercase —
// "Dezembro de 2026", "Diciembre de 2026", never "Dezembro De
// 2026". The other languages are unchanged.
import 'package:al_qamar_sighting/l10n/date_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

void main() {
  setUpAll(() async {
    for (final locale in ['pt', 'es', 'en', 'de', 'fr']) {
      await initializeDateFormatting(locale);
    }
  });

  final december2026 = DateTime(2026, 12, 11);

  test('month and year in Portuguese: "Dezembro de 2026"', () {
    final label = monthYearLabel(december2026, 'pt');
    expect(label, 'Dezembro de 2026');
    expect(label, isNot(contains(' De ')));
  });

  test('month and year in Spanish: "Diciembre de 2026"', () {
    final label = monthYearLabel(december2026, 'es');
    expect(label, 'Diciembre de 2026');
    expect(label, isNot(contains(' De ')));
  });

  test('other languages are unchanged', () {
    expect(monthYearLabel(december2026, 'en'), 'December 2026');
    expect(monthYearLabel(december2026, 'de'), 'Dezember 2026');
    // Francês continua como o intl devolve, sem capitalizar.
    expect(monthYearLabel(december2026, 'fr'), 'décembre 2026');
    expect(
      lowercaseDeInMonthYear('Dezembro De 2026', 'en'),
      'Dezembro De 2026',
    );
  });

  test('full dates keep the lowercase "de" in Portuguese and Spanish', () {
    expect(
      lowercaseDeInMonthYear(
        DateFormat.yMMMMd('pt').format(december2026),
        'pt',
      ),
      '11 de dezembro de 2026',
    );
    expect(
      lowercaseDeInMonthYear(
        DateFormat.yMMMMd('es').format(december2026),
        'es',
      ),
      '11 de diciembre de 2026',
    );
    expect(
        lowercaseDeInMonthYear('Dezembro De 2026', 'pt'), 'Dezembro de 2026');
    expect(
        lowercaseDeInMonthYear('Diciembre De 2026', 'es'), 'Diciembre de 2026');
  });

  test('full date on Home matches the web, with both "de"', () {
    // Web: "sexta-feira, 11 de dezembro de 2026" (o app mostrava
    // "11 dezembro 2026", sem os "de").
    expect(fullDateLabel(december2026, 'pt'),
        'sexta-feira, 11 de dezembro de 2026');
    expect(
        fullDateLabel(december2026, 'es'), 'viernes, 11 de diciembre de 2026');
    expect(fullDateLabel(december2026, 'en'), 'Friday, December 11, 2026');
  });
}
