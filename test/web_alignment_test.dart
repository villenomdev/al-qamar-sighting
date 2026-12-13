// Alinhamento do app Flutter com a versão web (Allyson,
// 2026-12-11): tela inicial na ordem da web, sem o título "Fase
// atual da Lua" nem o aviso de horários aproximados, cartão
// "Datas das fases", sem seção "Local de observação" no Início
// (Allyson, 2026-12-11) e Configurações na ordem Interface,
// Lembrete, Localização, Backup; fuso de
// Recife UTC-3 (a estimativa antiga por longitude dava UTC-2:30
// e o nascer/pôr saía ~30 min atrasado em relação à web); quartos
// e Lua cheia nos instantes VERDADEIROS, como na web, em vez dos
// médios (que davam 16/24/31 dez. em vez de 17/23/30 em Recife).

import 'package:al_qamar_sighting/models/location.dart';
import 'package:al_qamar_sighting/moon/moon_phase.dart';
import 'package:al_qamar_sighting/screens/calendar_screen.dart';
import 'package:al_qamar_sighting/screens/home_screen.dart';
import 'package:al_qamar_sighting/screens/settings_screen.dart';
import 'package:al_qamar_sighting/services/moon_calculator.dart';
import 'package:al_qamar_sighting/theme/app_theme.dart';
import 'package:al_qamar_sighting/widgets/moon_painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
      nextFullMoon(from).difference(DateTime.utc(2026, 12, 24, 1, 28)).abs(),
      lessThan(const Duration(hours: 1)),
      reason: 'full Moon was ${nextFullMoon(from)}',
    );
    expect(
      nextLastQuarter(from).difference(DateTime.utc(2026, 12, 30, 19, 0)).abs(),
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

    // Sem seção "Local de observação" no Início (Allyson,
    // 2026-12-11): rola até o fim (botão de GPS) e ela não existe;
    // a linha do local e o botão de atualizar continuam.
    await tester.scrollUntilVisible(
      find.byIcon(Icons.refresh),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Local de observação'), findsNothing);
    expect(find.text('Escolher da lista'), findsNothing);
    expect(find.text('Local personalizado'), findsNothing);
    expect(find.byIcon(Icons.refresh), findsOneWidget,
        reason: 'the GPS refresh button stays on Home');
    expect(tester.takeException(), isNull);
  });

  testWidgets('moonrise/moonset times stay on one line like the web',
      (tester) async {
    // Allyson, 2026-12-11: no app os horários embaixo das setas
    // quebravam em duas linhas ("06:5" / "2"); na web ficam em
    // uma linha só ("06:53", "19:43"), mesmo com a Fonte no
    // máximo (18) e tela estreita.
    tester.view.physicalSize = const Size(360, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(themeDefault),
        home: MediaQuery(
          data: const MediaQueryData(
            textScaler: TextScaler.linear(1.31),
          ),
          child: HomeScreen(
            languageCode: 'pt',
            onLanguageChanged: (_) {},
            location: AppLocation.defaultLocation,
            onLocationChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final timePattern = RegExp(r'^\d{2}:\d{2}$');
    final times = find.byWidgetPredicate(
      (w) => w is Text && w.data != null && timePattern.hasMatch(w.data!),
    );
    expect(times, findsNWidgets(2));
    for (final element in times.evaluate()) {
      final text = element.widget as Text;
      expect(text.softWrap, isFalse);
      expect(text.maxLines, 1);
      // Uma linha só: altura de uma linha do tamanho da fonte,
      // nunca o dobro.
      expect(tester.getSize(find.byWidget(text)).height, lessThan(40));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('Moon uses the realistic web photo texture', (tester) async {
    MoonWidget.debugResetMoonTextureCache();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MoonWidget(date: DateTime.utc(2026, 12, 11), size: 216),
        ),
      ),
    );
    // A foto carrega do asset de forma assíncrona.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 2)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // A Lua é pré-renderizada (foto realista) e composta como
    // imagem em cache, para rolar sem repintar.
    final raw = tester.widget<RawImage>(
      find.descendant(
        of: find.byType(MoonWidget),
        matching: find.byType(RawImage),
      ),
    );
    expect(raw.image, isNotNull,
        reason: 'a Lua deve usar a foto realista da web, '
            'não o desenho de crateras');
    expect(tester.takeException(), isNull);
  });

  testWidgets('phase dates card matches the web card layout', (tester) async {
    // Allyson, 2026-12-11: no app "Crescente (avistamento)"
    // quebrava em duas linhas, as datas começavam no meio do
    // cartão e o Urjoon tinha uma descrição truncada; na web os
    // nomes ficam numa linha, as datas encostam à direita e não
    // há descrição. Só o "Início do próximo mês (previsto)"
    // quebra, como na web.
    for (final (width, fontSize) in [
      (390.0, kFontSizeDefault),
      (360.0, 18.0)
    ]) {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(themeDefault,
              fontScale: fontScaleForSize(fontSize)),
          home: HomeScreen(
            languageCode: 'pt',
            onLanguageChanged: (_) {},
            location: AppLocation.defaultLocation,
            onLocationChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Datas das fases'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      final card = find.ancestor(
        of: find.text('Datas das fases'),
        matching: find.byType(Card),
      );
      final cardRect = tester.getRect(card);
      for (final label in [
        'Crescente (avistamento)',
        'Primeiro quarto',
        'Urjoon al-qadeem',
      ]) {
        final text = tester.widget<Text>(find.text(label));
        expect(text.softWrap, isFalse, reason: '$label must not wrap');
        expect(text.maxLines, 1);
        expect(tester.getSize(find.text(label)).height, lessThan(34),
            reason: '$label must stay on one line at width $width, '
                'font $fontSize');
      }
      for (final date in ['9/10 de dez.', '8/9 de jan.']) {
        final rect = tester.getRect(find.text(date));
        expect(cardRect.right - rect.right, closeTo(20, 2),
            reason: '$date must be right-aligned at the card padding');
        expect(rect.height, lessThan(34),
            reason: '$date must stay on one line');
      }
      expect(find.textContaining('Lua velha'), findsNothing,
          reason: 'the web card shows no Urjoon description');
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
      'Settings sections are Interface, Calendário, Lembrete, '
      'Localização, Backup', (tester) async {
    // Allyson, 2026-12-11: mover a seção Localização para entre
    // Lembrete e Backup (antes ficava no fim, depois do Backup).
    // Allyson, 2026-12-13: novo divisor Calendário entre Interface
    // e Lembrete, com Tipo e Cálculo da Hégira.
    tester.view.physicalSize = const Size(390, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(themeDefault),
        home: SettingsScreen(
          languageCode: 'pt',
          onLanguageChanged: (_) {},
          location: AppLocation.defaultLocation,
          onLocationChanged: (_) {},
          interfaceStyle: themeDefault,
          onInterfaceChanged: (_) {},
          fontSize: kFontSizeDefault,
          onFontSizeChanged: (_) {},
          calendarType: 'gregorian',
          onCalendarTypeChanged: (_) {},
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
    expect(dy('Lembrete'), lessThan(dy('Localização')));
    expect(dy('Localização'), lessThan(dy('Backup')));
    // Conteúdo da seção Localização intacto.
    expect(find.text('Recife, Brasil'), findsOneWidget);
    expect(find.text('Escolher localização'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'calendar cells match the web: number on top, realistic '
      'Moon below', (tester) async {
    // Allyson, 2026-12-11: no app a Lua pintada ficava em cima e o
    // número embaixo; na web o número fica no topo da célula e a
    // Lua realista (foto) embaixo, com anel dourado.
    MoonWidget.debugResetMoonTextureCache();
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(themeDefault),
        home: CalendarScreen(
          languageCode: 'pt',
          initialMonth: DateTime(2026, 12),
        ),
      ),
    );
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 2)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final numberRect = tester.getRect(find.text('11').first);
    // Lua da célula do dia 11: a MoonWidget cuja área contém o
    // centro horizontal do número e fica abaixo dele.
    final moons = find.byType(MoonWidget);
    var foundBelow = false;
    var textured = 0;
    for (var i = 0; i < moons.evaluate().length; i++) {
      final rect = tester.getRect(moons.at(i));
      if ((rect.center.dx - numberRect.center.dx).abs() < 2 &&
          rect.top > numberRect.bottom) {
        foundBelow = true;
      }
      final raw =
          find.descendant(of: moons.at(i), matching: find.byType(RawImage));
      if (raw.evaluate().isNotEmpty &&
          tester.widget<RawImage>(raw).image != null) {
        textured++;
      }
    }
    expect(foundBelow, isTrue,
        reason: 'day number must sit above the Moon in its cell');
    expect(textured, greaterThan(20),
        reason: 'calendar cells must use the realistic photo texture');
    expect(tester.takeException(), isNull);
  });

  testWidgets('identical moons reuse one cached image', (tester) async {
    // Fluidez do Calendário (Allyson, 2026-12-11): Luas iguais
    // compartilham a imagem pré-renderizada; nada repinta na
    // rolagem.
    MoonWidget.debugResetMoonTextureCache();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              MoonWidget(
                  date: DateTime.utc(2026, 12, 11), size: 36, ring: true),
              MoonWidget(
                  date: DateTime.utc(2026, 12, 11), size: 36, ring: true),
              MoonWidget(
                  date: DateTime.utc(2026, 12, 23), size: 36, ring: true),
            ],
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 2)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(MoonWidget.debugMoonImageCacheSize, 2,
        reason: 'two identical moons + one different = 2 cached images');
    final images = tester
        .widgetList<RawImage>(find.byType(RawImage))
        .map((w) => w.image)
        .toList();
    expect(images.length, 3);
    expect(identical(images[0], images[1]), isTrue);
    expect(identical(images[0], images[2]), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'calendar moons match web size and position, without gold envelope',
      (tester) async {
    // Allyson, 2026-12-12: Luas do Calendário descentradas e
    // cortadas, foto pouco nítida e envólucro dourado; blocos
    // maiores para a Lua caber melhor.
    MoonWidget.debugResetMoonTextureCache();
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(themeDefault),
        home: CalendarScreen(
          languageCode: 'pt',
          initialMonth: DateTime(2026, 12),
        ),
      ),
    );
    await tester.pump();

    expect(MoonWidget.cacheScale, 4.0,
        reason: 'cached moons render at 4x for sharpness');
    final numberRect = tester.getRect(find.text('12').first);
    final moons = find.byType(MoonWidget);
    var checked = 0;
    for (var i = 0; i < moons.evaluate().length; i++) {
      final widget = tester.widget<MoonWidget>(moons.at(i));
      expect(widget.ring, isFalse,
          reason: 'no gold envelope in calendar/catalog moons');
      expect(widget.rim, isFalse,
          reason: 'no gold rim in calendar/catalog moons');
      final rect = tester.getRect(moons.at(i));
      if ((rect.center.dx - numberRect.center.dx).abs() < 30 &&
          rect.top > numberRect.bottom &&
          rect.top < numberRect.bottom + 80) {
        // Moon of the day-12 cell: centered under the number and
        // larger than before (blocks enlarged, spacing reduced).
        expect((rect.center.dx - numberRect.center.dx).abs(), lessThan(1.5),
            reason: 'moon centered horizontally in its cell');
        expect(rect.width, inInclusiveRange(32, 37),
            reason: 'web-sized moon, about 72% of the cell width');
        expect(rect.top - numberRect.bottom, greaterThan(6),
            reason: 'balanced space below the day number, as on web');
        checked++;
      }
    }
    expect(checked, 1, reason: 'day-12 moon found below its number');
    expect(tester.takeException(), isNull);
  });
}
