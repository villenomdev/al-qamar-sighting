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
import 'package:flutter_test/flutter_test.dart';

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
    expect(find.byIcon(Icons.arrow_drop_down), findsNWidgets(2),
        reason: 'only the month and sighting-day fields are dropdowns');
  });
}
