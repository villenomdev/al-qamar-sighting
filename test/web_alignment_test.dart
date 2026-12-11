// Alinhamento do app Flutter com a versão web (Allyson,
// 2026-12-11): tela inicial na ordem da web, sem o título "Fase
// atual da Lua" nem o aviso de horários aproximados, cartão
// "Datas das fases" e cartão "Local de observação"; fuso de
// Recife UTC-3 (a estimativa antiga por longitude dava UTC-2:30
// e o nascer/pôr saía ~30 min atrasado em relação à web); quartos
// e Lua cheia nos instantes VERDADEIROS, como na web, em vez dos
// médios (que davam 16/24/31 dez. em vez de 17/23/30 em Recife).

import 'package:al_qamar_sighting/models/location.dart';
import 'package:al_qamar_sighting/moon/moon_phase.dart';
import 'package:al_qamar_sighting/screens/home_screen.dart';
import 'package:al_qamar_sighting/services/moon_calculator.dart';
import 'package:al_qamar_sighting/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt');
  });

  test('Recife timezone is UTC-3, not the longitude estimate', () {
    expect(timezoneOffsetHours(-34.90, countryCode: 'BR'), -3.0);
    expect(
      utcToLocationWallClock(
        DateTime.utc(2026, 12, 11, 12),
        AppLocation.defaultLocation,
      ),
      DateTime.utc(2026, 12, 11, 9),
    );
  });

  test('moonrise/moonset Recife 11 Dec 2026 match the web values', () {
    // Web: nascer 06:53, pôr 19:43 (hora local, UTC-3).
    final riseSet = MoonCalculator.moonRiseSetUtc(
      DateTime.utc(2026, 12, 11),
      -8.05,
      -34.90,
    );
    expect(riseSet.riseUtc, isNotNull);
    expect(riseSet.setUtc, isNotNull);
    final riseLocal =
        utcToLocationWallClock(riseSet.riseUtc!, AppLocation.defaultLocation);
    final setLocal =
        utcToLocationWallClock(riseSet.setUtc!, AppLocation.defaultLocation);
    expect(
      riseLocal.difference(DateTime.utc(2026, 12, 11, 6, 53)).abs(),
      lessThan(const Duration(minutes: 15)),
      reason: 'moonrise was $riseLocal, web shows 06:53',
    );
    expect(
      setLocal.difference(DateTime.utc(2026, 12, 11, 19, 43)).abs(),
      lessThan(const Duration(minutes: 15)),
      reason: 'moonset was $setLocal, web shows 19:43',
    );
  });

  test('true quarter/full instants match Dec 2026 astronomical values', () {
    // Valores astronômicos (UTC): primeiro quarto 17/12 05:43,
    // Lua cheia 24/12 01:28, último quarto 30/12 19:00. O modelo
    // local de baixa precisão fica a ~30 min, então a tolerância
    // é de 1 h; o dia local em Recife é o que importa (17, 23, 30).
    final from = DateTime.utc(2026, 12, 9);
    expect(
      nextFirstQuarter(from)
          .difference(DateTime.utc(2026, 12, 17, 5, 43))
          .abs(),
      lessThan(const Duration(hours: 1)),
      reason: 'first quarter was ${nextFirstQuarter(from)}',
    );
    expect(
      nextFullMoon(from)
          .difference(DateTime.utc(2026, 12, 24, 1, 28))
          .abs(),
      lessThan(const Duration(hours: 1)),
      reason: 'full Moon was ${nextFullMoon(from)}',
    );
    expect(
      nextLastQuarter(from)
          .difference(DateTime.utc(2026, 12, 30, 19, 0))
          .abs(),
      lessThan(const Duration(hours: 1)),
      reason: 'last quarter was ${nextLastQuarter(from)}',
    );
    // Depois do instante verdadeiro, o próximo é o do ciclo seguinte.
    expect(nextFirstQuarter(DateTime.utc(2026, 12, 17, 12)).month, 1);
    expect(nextFullMoon(DateTime.utc(2026, 12, 24, 12)).month, 1);
  });

  test('Alcorão Azul palette matches the web theme', () {
    final palette = appPaletteFor(themeDefault);
    expect(palette.background, const Color(0xFF071631));
    expect(palette.surface, const Color(0xFF0C2247));
    expect(palette.accent, const Color(0xFFD4AF37));
    expect(palette.accentBright, const Color(0xFFECD27C));
    expect(palette.text, const Color(0xFFF0E3B2));
    expect(palette.textDim, const Color(0xFF9DB1D6));
  });

  testWidgets('home follows the web order and cards', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(themeDefault),
        home: HomeScreen(
          languageCode: 'pt',
          onLanguageChanged: (_) {},
          location: AppLocation.defaultLocation,
          onLocationChanged: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Fase atual da Lua'), findsNothing);
    expect(find.text('Próximos eventos lunares'), findsNothing);
    expect(find.textContaining('aproximad'), findsNothing);
    expect(find.text('Datas das fases'), findsOneWidget);
    expect(find.text('Recife, Brasil'), findsWidgets);
    expect(find.textContaining('Iluminação'), findsOneWidget);
    expect(find.textContaining('Idade da Lua'), findsOneWidget);

    // Cartão de local abaixo das datas, como na web.
    await tester.scrollUntilVisible(
      find.text('Local de observação'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Local de observação'), findsOneWidget);
    expect(find.text('Escolher da lista'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
