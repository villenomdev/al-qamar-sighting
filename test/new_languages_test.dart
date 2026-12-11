// Tests for the 7 new languages (Allyson, 2026-12-11): Urdu, Hindi,
// Bengali, Pashto, Bahasa Indonesia, Turkish and Russian join the 8
// existing languages, for 15 in total. Urdu and Pashto are RTL like
// Arabic and Persian.
import 'package:al_qamar_sighting/l10n/strings.dart';
import 'package:al_qamar_sighting/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _newLanguageCodes = ['ur', 'hi', 'bn', 'ps', 'id', 'tr', 'ru'];

Future<void> _pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(const AlQamarApp());
  await tester.pumpAndSettle();
}

Future<void> _switchLanguage(WidgetTester tester, String displayName) async {
  await tester.tap(find.text('Configurações'));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('languageTile')));
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('languageDialog')), findsOneWidget);
  // A lista de 15 idiomas rola: garante que a opção esteja visível
  // antes de tocar nela (o último item fica fora da tela).
  await tester.ensureVisible(find.text(displayName));
  await tester.pumpAndSettle();
  await tester.tap(find.text(displayName));
  await tester.pumpAndSettle();
}

void main() {
  test('the app supports 15 languages, including the 7 new ones', () {
    expect(supportedLanguageCodes.length, 15);
    for (final code in _newLanguageCodes) {
      expect(supportedLanguageCodes, contains(code),
          reason: '$code must be a supported language');
    }
  });

  test('every supported language has a display name', () {
    for (final code in supportedLanguageCodes) {
      expect(languageDisplayNames[code], isNotNull,
          reason: '$code must have a display name');
      expect(languageDisplayNames[code]!.isNotEmpty, isTrue);
    }
  });

  test('every string key is translated into all 15 languages', () {
    expect(appStrings, isNotEmpty);
    for (final entry in appStrings.entries) {
      for (final code in supportedLanguageCodes) {
        expect(entry.value[code], isNotNull,
            reason: 'key ${entry.key} must have a $code translation');
        expect(entry.value[code]!.isNotEmpty, isTrue,
            reason: 'key ${entry.key} must not be empty in $code');
      }
    }
  });

  test('Urdu and Pashto are RTL like Arabic and Persian', () {
    for (final code in ['ar', 'fa', 'ur', 'ps']) {
      expect(isRtlLanguage(code), isTrue, reason: '$code must be RTL');
    }
    for (final code in [
      'pt',
      'es',
      'it',
      'en',
      'fr',
      'de',
      'hi',
      'bn',
      'id',
      'tr',
      'ru'
    ]) {
      expect(isRtlLanguage(code), isFalse, reason: '$code must be LTR');
    }
  });

  testWidgets('the language list shows all 15 languages', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.text('Configurações'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('languageTile')));
    await tester.pumpAndSettle();
    for (final code in supportedLanguageCodes) {
      expect(find.text(languageDisplayNames[code]!), findsWidgets,
          reason: '${languageDisplayNames[code]} must be in the list');
    }
  });

  testWidgets('switching to Urdu translates the app and uses RTL',
      (tester) async {
    await _pumpApp(tester);
    await _switchLanguage(tester, 'اردو');

    expect(find.text(t('home', 'ur')), findsWidgets,
        reason: 'the bottom navigation must switch to Urdu');
    expect(find.text(t('settings', 'ur')), findsWidgets,
        reason: 'the Settings title must switch to Urdu');
    final directionality =
        tester.widget<Directionality>(find.byType(Directionality).first);
    expect(directionality.textDirection, TextDirection.rtl,
        reason: 'Urdu must lay the app out right-to-left');
  });

  testWidgets('switching to Pashto translates the app and uses RTL',
      (tester) async {
    await _pumpApp(tester);
    await _switchLanguage(tester, 'پښتو');

    // O delegate de localização do Flutter não tem pashto: ele avisa
    // que o locale não é suportado por todos os delegates e usa o
    // inglês só para os widgets do sistema. O aviso é esperado e
    // não é um erro do app, então ele é consumido aqui.
    expect(tester.takeException(), isNotNull);
    expect(find.text(t('home', 'ps')), findsWidgets,
        reason: 'the bottom navigation must switch to Pashto');
    final directionality =
        tester.widget<Directionality>(find.byType(Directionality).first);
    expect(directionality.textDirection, TextDirection.rtl,
        reason: 'Pashto must lay the app out right-to-left');
  });

  testWidgets('switching to Russian translates the app and stays LTR',
      (tester) async {
    await _pumpApp(tester);
    await _switchLanguage(tester, 'Русский');

    expect(find.text(t('home', 'ru')), findsWidgets,
        reason: 'the bottom navigation must switch to Russian');
    expect(find.text(t('settings', 'ru')), findsWidgets,
        reason: 'the Settings title must switch to Russian');
    final directionality =
        tester.widget<Directionality>(find.byType(Directionality).first);
    expect(directionality.textDirection, TextDirection.ltr,
        reason: 'Russian must lay the app out left-to-right');
  });
}
