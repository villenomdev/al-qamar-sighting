// Tests for the map screen (after the fullscreen feature was removed
// at Allyson's request, 2026-12-10):
//  - the map keeps the natural equirectangular proportion of the world
//    map (2:1, like Google Maps) — never stretched vertically to fill
//    the screen — and the map drawing actually fills its frame (not a
//    0x0 canvas);
//  - the zoom buttons work without breaking the map;
//  - the third button (diagonal arrows, "Reset view") takes the map
//    out of zoom and returns it to the full framing of the whole
//    world, and it does NOT open any fullscreen page;
//  - there is no fullscreen button, page or orientation lock left;
//  - the "Criterion: Odeh, 2006" field is plain informative text,
//    with no dropdown arrow (there is no other criterion to pick).
import 'package:al_qamar_sighting/models/location.dart';
import 'package:al_qamar_sighting/screens/map_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

Widget _testApp() => const MaterialApp(
      locale: Locale('en'),
      supportedLocales: [Locale('en')],
      localizationsDelegates: [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: MapScreen(
        languageCode: 'en',
        location: AppLocation.defaultLocation,
      ),
    );

/// A phone-sized viewport (390x844 logical), like Allyson's phone.
void _phoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _waitForMap(WidgetTester tester) async {
  // The grid is computed in an isolate (compute). Under the test
  // binding's fake async clock the isolate result never arrives, so
  // let real time pass once, then pump the finished frame in.
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(seconds: 5));
  });
  await tester.pump();
  expect(find.byTooltip('Reset view'), findsOneWidget,
      reason: 'the map did not finish generating');
}

/// The rendered size of the world map drawing itself.
Size _mapSize(WidgetTester tester) {
  final finder = find.byWidgetPredicate(
    (widget) => widget is CustomPaint && widget.painter is VisibilityMapPainter,
  );
  expect(finder, findsOneWidget);
  final size = tester.getSize(finder);
  expect(size.width, greaterThan(0),
      reason: 'the map drawing must actually fill its frame');
  expect(size.height, greaterThan(0),
      reason: 'the map drawing must actually fill its frame');
  return size;
}

void _expectNaturalProportion(Size size) {
  final ratio = size.width / size.height;
  expect(ratio, closeTo(2.0, 0.05),
      reason: 'the map must keep its natural 2:1 proportion '
          '(was ${ratio.toStringAsFixed(2)} for a ${size.width} x '
          '${size.height} box): stretching it distorts the world');
}

/// Current zoom level of the map's InteractiveViewer.
double _mapScale(WidgetTester tester) {
  final viewer =
      tester.widget<InteractiveViewer>(find.byType(InteractiveViewer));
  return viewer.transformationController!.value.getMaxScaleOnAxis();
}

Future<void> _tapControl(WidgetTester tester, String tooltip) async {
  final button = find.byTooltip(tooltip);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pump();
}


/// FilePicker falso: registra o diálogo de salvar (nome e bytes)
/// sem abrir diálogo de verdade.
class _FakeFilePicker extends FilePicker {
  String? savedFileName;
  Uint8List? savedBytes;
  String? result = '/escolhido/pelo/usuario/mapa.png';

  @override
  Future<String?> saveFile({
    String? dialogTitle,
    String? fileName,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Uint8List? bytes,
    bool lockParentWindow = false,
  }) async {
    savedFileName = fileName;
    savedBytes = bytes;
    return result;
  }
}

void main() {
  testWidgets('map keeps its natural 2:1 proportion', (tester) async {
    _phoneViewport(tester);
    await tester.pumpWidget(_testApp());
    await _waitForMap(tester);
    _expectNaturalProportion(_mapSize(tester));
  });

  testWidgets('zoom buttons work and keep the map visible', (tester) async {
    _phoneViewport(tester);
    await tester.pumpWidget(_testApp());
    await _waitForMap(tester);
    expect(_mapScale(tester), 1.0);
    await _tapControl(tester, 'Zoom in');
    expect(_mapScale(tester), greaterThan(1.0),
        reason: 'tapping Zoom in must zoom the map');
    _expectNaturalProportion(_mapSize(tester));
    await _tapControl(tester, 'Zoom out');
    expect(_mapScale(tester), 1.0,
        reason: 'zooming back out must return to 1x');
  });

  testWidgets(
      'restore button takes the map out of zoom and back to '
      'the full world framing', (tester) async {
    _phoneViewport(tester);
    await tester.pumpWidget(_testApp());
    await _waitForMap(tester);
    // Zoom in twice, then restore: the map must be back at 1x,
    // i.e. the whole world framed, with no page opened.
    await _tapControl(tester, 'Zoom in');
    await _tapControl(tester, 'Zoom in');
    expect(_mapScale(tester), greaterThan(1.0));
    await _tapControl(tester, 'Reset view');
    expect(_mapScale(tester), 1.0,
        reason: 'the restore button must take the map out of zoom');
    expect(find.byTooltip('Reset view'), findsOneWidget);
    expect(find.byTooltip('Zoom in'), findsOneWidget);
    _expectNaturalProportion(_mapSize(tester));
  });

  testWidgets('there is no fullscreen button or page left', (tester) async {
    _phoneViewport(tester);
    await tester.pumpWidget(_testApp());
    await _waitForMap(tester);
    expect(find.byTooltip('Fullscreen'), findsNothing);
    expect(find.byTooltip('Exit fullscreen'), findsNothing);
    expect(find.byIcon(Icons.zoom_out_map), findsOneWidget,
        reason: 'the third button must be the diagonal-arrows '
            'restore button');
    // Tapping it must not push a new route (no AppBar close button
    // appears, the map screen stays in place).
    await _tapControl(tester, 'Reset view');
    expect(find.byIcon(Icons.close), findsNothing);
    expect(find.byTooltip('Reset view'), findsOneWidget);
  });

  testWidgets('criterion Odeh, 2006 is static text with no dropdown arrow',
      (tester) async {
    _phoneViewport(tester);
    await tester.pumpWidget(_testApp());
    await _waitForMap(tester);
    // The criterion is shown as information only: the text is there,
    // but it is not a dropdown (no other criterion exists to pick).
    expect(find.text('Odeh, 2006'), findsOneWidget);
    expect(find.byType(DropdownButton<String>), findsNothing,
        reason: 'the criterion must not be a dropdown');
    // Only the month and sighting-day dropdowns keep their arrows.
    expect(find.byIcon(Icons.keyboard_arrow_down), findsNWidgets(2),
        reason: 'only the month and sighting-day fields are dropdowns');
  });

  testWidgets('map form matches the web texts and layout in Portuguese',
      (tester) async {
    // Allyson, 2026-12-11: copiar a formatação exata da web,
    // inclusive os subtítulos.
    _phoneViewport(tester);
    await initializeDateFormatting('pt');
    await tester.pumpWidget(
      const MaterialApp(
        home: MapScreen(
          languageCode: 'pt',
          location: AppLocation.defaultLocation,
        ),
      ),
    );
    await tester.pump();
    // Espera o mapa gerar: durante o cálculo o botão diz
    // "Calculando…", como na web.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 5)),
    );
    await tester.pump();
    for (final text in [
      'Mapa de visibilidade do crescente',
      'Escolha o mês islâmico, o ano hijri e a noite da observação '
          'para gerar o mapa mundial de visibilidade do hilal.',
      'Mês do calendário islâmico:',
      'Ano:',
      'Hijri',
      'Observação da Lua em:',
      'Dia da conjunção',
      'Critério:',
      'Odeh, 2006',
      'Criar mapa',
      'Mês atual',
    ]) {
      expect(find.text(text), findsOneWidget, reason: 'missing: $text');
    }
    expect(find.text('Criar mapa!'), findsNothing);
    expect(find.text('Mapa de visualização'), findsNothing);
    // Botões lado a lado, como na web.
    final create = tester.getRect(find.text('Criar mapa'));
    final current = tester.getRect(find.text('Mês atual'));
    expect((create.center.dy - current.center.dy).abs(), lessThan(4),
        reason: 'buttons must sit side by side');
    expect(current.left, greaterThan(create.right));
    expect(tester.takeException(), isNull);
  });

  testWidgets('result header shows only the centered date; download '
      'opens the save dialog', (tester) async {
    // Allyson, 2026-12-11: remover "Na noite de:" e a linha da
    // conjunção, deixando só a data centrada; "Baixar mapa" deixa
    // o usuário escolher onde salvar.
    _phoneViewport(tester);
    await initializeDateFormatting('pt');
    final fake = _FakeFilePicker();
    FilePicker.platform = fake;
    await tester.pumpWidget(
      const MaterialApp(
        home: MapScreen(
          languageCode: 'pt',
          location: AppLocation.defaultLocation,
        ),
      ),
    );
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 5)),
    );
    await tester.pump();
    await tester.scrollUntilVisible(
      find.textContaining('para Rajab 1448 AH'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Na noite de'), findsNothing);
    expect(find.textContaining('UTC'), findsNothing,
        reason: 'the conjunction line must be gone');
    final date = find.textContaining('de dezembro de 2026');
    expect(date, findsWidgets);
    expect(tester.widget<Text>(date.first).textAlign, TextAlign.center);

    await tester.scrollUntilVisible(
      find.text('Baixar mapa'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Baixar mapa'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 1)),
    );
    await tester.pump();
    expect(fake.savedFileName, 'al-qamar-visibility-map-1448-7.png');
    expect(fake.savedBytes, isNotNull);
    // Assinatura PNG.
    expect(fake.savedBytes!.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);
    // Formato idêntico ao da referência (Allyson, 2026-12-12):
    // PNG de 2048x1194 com cabeçalho, legenda e rodapé, não só o
    // mapa. Dimensões ficam no IHDR (bytes 16-24, big-endian).
    int be32(int offset) =>
        (fake.savedBytes![offset] << 24) |
        (fake.savedBytes![offset + 1] << 16) |
        (fake.savedBytes![offset + 2] << 8) |
        fake.savedBytes![offset + 3];
    expect(be32(16), 2048, reason: 'export PNG width');
    expect(be32(20), 1194, reason: 'export PNG height');
    expect(find.textContaining('/data/user'), findsNothing,
        reason: 'no raw private path in the confirmation');
    expect(tester.takeException(), isNull);
  });

  testWidgets('export card matches the reference composition',
      (tester) async {
    // Allyson, 2026-12-12: ao clicar em Baixar mapa, a imagem
    // salva deve ter o formato idêntico ao da referência.
    tester.view.physicalSize = const Size(1024, 597);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MapExportCard(
            zones: List.filled(72 * 36, 0),
            location: AppLocation.defaultLocation,
            title:
                'Mapa de visibilidade do crescente lunar Rajab 1448 AH',
            subtitle: 'Na noite de quarta-feira, 9 de dezembro de 2026',
            conjunctionLine:
                'Conjunção: quarta-feira, 09/12/2026, 00:50 UTC',
            legendLabels: const [
              'Fácil de ver a olho nu',
              'Pode precisar de auxílio óptico',
              'Visível apenas com auxílio óptico',
              'Lua acima do horizonte, não visível',
              'A Lua já se pôs',
              'Antes da conjunção',
            ],
            footer: 'Al-Qamar Sighting · Critério: Odeh, 2006',
          ),
        ),
      ),
    );
    expect(find.textContaining('crescente lunar Rajab 1448 AH'),
        findsOneWidget);
    expect(find.textContaining('Na noite de quarta-feira'),
        findsOneWidget);
    expect(find.textContaining('Conjunção: quarta-feira, 09/12/2026'),
        findsOneWidget);
    for (final label in [
      'Fácil de ver a olho nu.',
      'Pode precisar de auxílio óptico.',
      'Visível apenas com auxílio óptico.',
      'Lua acima do horizonte, não visível.',
      'A Lua já se pôs.',
      'Antes da conjunção.',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.text('Al-Qamar Sighting · Critério: Odeh, 2006'),
        findsOneWidget);
    final size = tester.getSize(find.byType(MapExportCard));
    expect(size, const Size(1024, 597));
  });
}
