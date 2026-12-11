// Tests for the "Crescente (avistamento)" row (renamed at Allyson's
// request, 2026-12-10, from "Crescente (hilal)"):
//  - the row is labelled "Crescente (avistamento)" (not
//    "Crescente (hilal)");
//  - its date is the TWO days after the conjunction of the current
//    month (9/10 de dez. for December 2026, conjunction 8/12 in
//    Recife), with NO weekday, only the date;
//  - the "Início do próximo mês (previsto)" date ("8/9 de jan.")
//    stays on ONE line: its Text widget has softWrap false, so it
//    can no longer break between "de" and "jan.".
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
      'crescent row is "Crescente (avistamento)" with the two days '
      'after the current month conjunction, and the month start date '
      'does not wrap', (tester) async {
    _phoneViewport(tester);
    await tester.pumpWidget(_testApp());
    await tester.pump();

    expect(find.text('Crescente (avistamento)'), findsOneWidget,
        reason: 'the row must be renamed to "Crescente (avistamento)"');
    expect(find.text('Crescente (hilal)'), findsNothing,
        reason: 'the old row label must be gone');

    // The two days after the December 2026 conjunction (8/12 in
    // Recife): only the date, no weekday prefix.
    expect(find.text('9/10 de dez.'), findsOneWidget,
        reason: 'the crescent date must be the two days after the '
            'current month conjunction');
    expect(find.textContaining('qua., 9/10'), findsNothing,
        reason: 'the crescent date must NOT show the weekday');

    // The month start date must be a single Text widget on one line:
    // softWrap false keeps "8/9 de jan." whole, instead of breaking
    // between "de" and "jan.".
    final monthStartDate = tester.widget<Text>(find.text('8/9 de jan.'));
    expect(monthStartDate.softWrap, isFalse,
        reason: 'the month start date must not wrap');
    final crescentDate = tester.widget<Text>(find.text('9/10 de dez.'));
    expect(crescentDate.softWrap, isFalse,
        reason: 'the crescent date must not wrap either');

    // No layout overflow from the event rows at phone width.
    expect(tester.takeException(), isNull);
  });
}
