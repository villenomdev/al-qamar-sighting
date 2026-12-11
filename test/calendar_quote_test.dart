// Tests for Allyson's 2026-12-11 request: the empty space at the
// bottom of the Calendar screen (the scroll space that lets the
// header disappear) holds a Quran quote — Surah Al-Baqarah 189 —
// in a Card styled like the other blocks of the app (the theme Card,
// same as the "Datas das fases" rows on the home screen and the
// Settings options), with the quote in the app's 8 languages.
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

Future<void> _openCalendar(WidgetTester tester) async {
  await _pumpApp(tester);
  await tester.tap(find.text('Calendário'));
  await tester.pumpAndSettle();
  // Rola até o fim: a citação fica no espaço ao fundo do calendário.
  await tester.drag(find.byType(CustomScrollView), const Offset(0, -800));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('calendar shows the Quran quote at the bottom, in a Card',
      (tester) async {
    await _openCalendar(tester);

    // Texto em português exatamente como o Allyson escreveu.
    expect(
      find.textContaining('Perguntam-te pelas luas crescentes'),
      findsOneWidget,
      reason: 'the calendar bottom must show the Al-Baqarah 189 quote',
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

    expect(tester.takeException(), isNull);
  });

  testWidgets('calendar quote is translated when the language changes',
      (tester) async {
    SharedPreferences.setMockInitialValues({'language_code': 'en'});
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const AlQamarApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -800));
    await tester.pumpAndSettle();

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
