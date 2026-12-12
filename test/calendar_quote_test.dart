// Tests for Allyson's 2026-12-11 request: the Quran quote card
// (Surah Al-Baqarah 189) moved from the bottom of the Calendar to
// the bottom of Home, below the circular refresh/GPS symbol, with
// the same appearance (theme Card, gold diamond, centered serif
// text, gold reference) and all language versions. It must no
// longer appear on the Calendar.
import 'package:al_qamar_sighting/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpApp(WidgetTester tester, {String language = 'pt'}) async {
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues({'language_code': language});
  await tester.pumpWidget(const AlQamarApp());
  await tester.pumpAndSettle();
}

Future<void> _showQuoteOnHome(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.byKey(const Key('quranQuote')),
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('home shows the Quran quote below the refresh symbol',
      (tester) async {
    await _pumpApp(tester);
    await _showQuoteOnHome(tester);

    // Texto em português exatamente como o Allyson escreveu.
    expect(
      find.textContaining('Perguntam-te pelas luas crescentes'),
      findsOneWidget,
      reason: 'the home bottom must show the Al-Baqarah 189 quote',
    );
    expect(
      find.text('— Surah Al-Baqarah 189'),
      findsOneWidget,
      reason: 'the quote reference must be shown below the quote',
    );

    // O bloco da citação é um Card do tema, como os outros blocos
    // do app (linhas de "Datas das fases", opções de Configurações).
    final card = find.ancestor(
      of: find.textContaining('Perguntam-te pelas luas crescentes'),
      matching: find.byType(Card),
    );
    expect(card, findsOneWidget,
        reason: 'the quote must be inside a theme Card');

    // Abaixo do símbolo circular de atualizar/GPS.
    expect(
      tester.getTopLeft(find.byKey(const Key('quranQuote'))).dy,
      greaterThan(tester.getTopLeft(find.byIcon(Icons.refresh)).dy),
      reason: 'the quote must sit below the refresh/GPS symbol',
    );

    // E não aparece mais no Calendário.
    await tester.tap(find.text('Calendário'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -1200));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('quranQuote')), findsNothing,
        reason: 'the quote must be gone from the Calendar');
    expect(
      find.textContaining('Perguntam-te pelas luas crescentes'),
      findsNothing,
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('home quote is translated when the language changes',
      (tester) async {
    SharedPreferences.setMockInitialValues({'language_code': 'en'});
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const AlQamarApp());
    await tester.pumpAndSettle();
    await _showQuoteOnHome(tester);

    expect(
      find.textContaining('They ask you about the crescent moons'),
      findsOneWidget,
      reason: 'the quote must be translated to English',
    );
    expect(
      find.text('— Surah Al-Baqarah 189'),
      findsOneWidget,
      reason: 'the reference must be shown in English too',
    );

    expect(tester.takeException(), isNull);
  });
}
