// Tests for the "Início do próximo mês (previsto)" row (renamed at
// Allyson's request, 2026-12-10):
//  - the row is labelled "Início do próximo mês (previsto)" (not
//    "Início do mês (previsto)");
//  - like every phase row, its date shows NO weekday, only the
//    date ("8/9 de jan.", not "sex., 8/9 de jan.").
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
      'month start row is "Início do próximo mês (previsto)" '
      'and its date has no weekday', (tester) async {
    _phoneViewport(tester);
    await tester.pumpWidget(_testApp());
    await tester.pump();

    expect(find.text('Início do próximo mês (previsto)'), findsOneWidget,
        reason: 'the row must be renamed to "Início do próximo mês '
            '(previsto)"');
    expect(find.text('Início do mês (previsto)'), findsNothing,
        reason: 'the old label must be gone');

    // The date range for the next month start (8/9 Jan 2027, from
    // the 7 Jan conjunction): only the date, no weekday prefix.
    expect(find.text('8/9 de jan.'), findsOneWidget,
        reason: 'the month start date must show only the date');
    expect(find.textContaining('sex.'), findsNothing,
        reason: 'the month start date must NOT show the weekday');
    expect(find.textContaining('8/9 de jan.'), findsOneWidget);
  });
}
