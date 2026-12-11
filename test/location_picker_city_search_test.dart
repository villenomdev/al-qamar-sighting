// Tests for the searchable city field in the location picker
// (Allyson's request, 2026-12-10): in the city step, the user types
// the city name in a text field and the list filters as they type,
// so they can find their city in the country's list without
// scrolling through up to 100 cities. Matching ignores accents
// ("sao" finds "São Paulo", "joao" finds "João Pessoa").
// The country step, custom location and GPS are untouched, and the
// picked city still drives all Moon data (coordinates returned).
import 'package:al_qamar_sighting/models/location.dart';
import 'package:al_qamar_sighting/widgets/location_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('city step filters as the user types, accent-insensitive',
      (tester) async {
    AppLocation? chosen;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        supportedLocales: const [Locale('pt'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                chosen = await showLocationPicker(context, 'pt');
              },
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    // Country step: type to find Brazil, then pick it.
    expect(find.text('Escolher país'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'brasil');
    await tester.pump();
    expect(find.text('Brasil'), findsOneWidget);
    await tester.tap(find.text('Brasil'));
    await tester.pumpAndSettle();

    // City step: the search field is a text field labelled for cities.
    expect(find.text('Escolher cidade'), findsOneWidget);
    expect(
      find.byWidgetPredicate((widget) =>
          widget is TextField &&
          widget.decoration?.hintText == 'Pesquisar cidade'),
      findsOneWidget,
      reason: 'the city step must have a type-to-search text field',
    );

    // Typing "oli" narrows the list: Olinda shows, Recife does not.
    await tester.enterText(find.byType(TextField), 'oli');
    await tester.pump();
    expect(find.text('Olinda'), findsOneWidget);
    expect(find.text('Recife'), findsNothing);

    // Accent-insensitive: "sao" (no accent) finds "São Paulo".
    await tester.enterText(find.byType(TextField), 'sao');
    await tester.pump();
    expect(find.text('São Paulo'), findsOneWidget);

    // No match shows the empty message.
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();
    expect(find.text('Nenhuma cidade encontrada'), findsOneWidget);

    // Picking a city closes the dialog and returns its coordinates.
    await tester.enterText(find.byType(TextField), 'recife');
    await tester.pump();
    await tester.tap(find.text('Recife'));
    await tester.pumpAndSettle();
    expect(chosen, isNotNull, reason: 'picking a city must return a location');
    expect(chosen!.cityName, 'Recife');
    expect(chosen!.countryCode, 'BR');
    expect(chosen!.latitude, -8.05);
    expect(chosen!.longitude, -34.88);
  });
}
