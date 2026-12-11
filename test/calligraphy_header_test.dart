// Tests for the calligraphy header approved by Allyson (2026-12-10):
// the gold Arabic calligraphy "رؤية القمر" is shown big, like a logo
// (100 px high), centered at the top of the home screen (AppBar),
// alone: since 2026-12-11 the "?" FAQ button (rub el hizb) is no
// longer in the AppBar — it moved to the FAQ tab in the bottom
// navigation, between Mapa and Configurações. Since 2026-12-11 the
// image is a transparent-background PNG, so the navy AppBar shows
// through behind the gold calligraphy. The old text title is gone.
import 'package:al_qamar_sighting/models/location.dart';
import 'package:al_qamar_sighting/screens/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _testApp() => MaterialApp(
      locale: const Locale('pt'),
      supportedLocales: const [Locale('pt'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: HomeScreen(
        languageCode: 'pt',
        onLanguageChanged: (_) {},
        location: AppLocation.defaultLocation,
        onLocationChanged: (_) {},
      ),
    );

/// A phone-sized viewport (390x844 logical), like Allyson's phone.
void _phoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets(
      'calligraphy header is centered at the top, alone, with no FAQ '
      'button in the AppBar', (tester) async {
    _phoneViewport(tester);
    await tester.pumpWidget(_testApp());
    await tester.pump();

    // The calligraphy image is the AppBar title.
    final header = find.byKey(const Key('calligraphyHeader'));
    expect(header, findsOneWidget,
        reason: 'the calligraphy header image must be shown');
    final image = tester.widget<Image>(header);
    expect(image.image, isA<AssetImage>());
    expect((image.image as AssetImage).assetName,
        'assets/images/calligraphy_header.png');
    // Big and clearly visible, like a logo: larger than the 80 px
    // before, and transparent, so the navy AppBar shows through.
    expect(image.height, 100.0,
        reason: 'the calligraphy must be shown large, like a logo');

    // The old text title is gone from the AppBar.
    expect(find.text('Al-Qamar Sighting'), findsNothing,
        reason: 'the text title must be replaced by the calligraphy');

    // The "?" FAQ button (rub el hizb) left the AppBar: it now lives
    // in the FAQ tab of the bottom navigation.
    expect(find.byKey(const Key('faqButton')), findsNothing,
        reason: 'the FAQ button must not be in the home AppBar anymore');

    // The calligraphy is centered on the screen, alone at the top.
    final headerRect = tester.getRect(header);
    final screenWidth =
        tester.view.physicalSize.width / tester.view.devicePixelRatio;
    expect(headerRect.center.dx, closeTo(screenWidth / 2, 8.0),
        reason: 'the calligraphy must be centered at the top');

    // No layout overflow at phone width.
    expect(tester.takeException(), isNull);
  });
}
