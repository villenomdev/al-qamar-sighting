// Tests for the navigation/settings change (Allyson, 2026-12-10):
//  - the bottom navigation has a 5th tab, "FAQ" (rub el hizb icon),
//    between Mapa and Configurações, opening the FAQ popup;
//  - the "?" button is gone from the home AppBar: the calligraphy
//    header stands alone at the top;
//  - the bottom navigation has "Configurações" (gear) as the 5th tab,
//    opening a Settings screen with an "Interface" divider and the
//    options "Selecionar interface" and "Idioma";
//  - "Idioma" opens the 8 agreed languages and switches the app
//    language; "Selecionar interface" switches the interface style.
import 'package:al_qamar_sighting/main.dart';
import 'package:al_qamar_sighting/widgets/rub_el_hizb.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(const AlQamarApp());
  await tester.pumpAndSettle();
}

Future<void> _openSettings(WidgetTester tester) async {
  await tester.tap(find.text('Configurações'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
      'bottom navigation has 5 tabs: Início, Calendário, Mapa, FAQ, '
      'Configurações; Configurações opens Settings with an Interface '
      'section', (tester) async {
    await _pumpApp(tester);

    expect(find.text('Início'), findsOneWidget);
    expect(find.text('Calendário'), findsOneWidget);
    expect(find.text('Mapa'), findsOneWidget);
    expect(find.text('FAQ'), findsOneWidget,
        reason: 'the FAQ tab must sit between Mapa and Configurações');
    expect(find.text('Configurações'), findsOneWidget,
        reason: 'the 5th bottom tab must be Configurações');
    expect(find.byType(RubElHizbIcon), findsOneWidget,
        reason: 'the FAQ tab icon must be the rub el hizb');

    await _openSettings(tester);

    expect(find.text('Interface'), findsWidgets,
        reason: 'the Settings screen must have an Interface divider');
    expect(find.text('Selecionar interface'), findsOneWidget);
    expect(find.text('Idioma'), findsOneWidget);
  });

  testWidgets(
      'the FAQ tab opens the FAQ popup; the "?" button is '
      'gone from the home AppBar', (tester) async {
    await _pumpApp(tester);

    // The "?" button left the home AppBar: no help button up there,
    // and no settings gear either (it lives in the 5th bottom tab).
    expect(find.byKey(const Key('faqButton')), findsNothing,
        reason: 'the "?" button must not be in the home AppBar anymore');
    expect(
        find.descendant(
            of: find.byType(AppBar),
            matching: find.byIcon(Icons.settings_outlined)),
        findsNothing,
        reason: 'the settings gear must not be in the home AppBar anymore');

    await tester.tap(find.text('FAQ'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('faqDialog')), findsOneWidget);
    expect(find.text('Ajuda'), findsWidgets);
    expect(find.text('As fases da Lua'), findsOneWidget);
    expect(find.text('O que é conjunção?'), findsOneWidget);
    expect(find.text('O que é o hilal (avistamento)?'), findsOneWidget);
    // Nova pergunta sobre o método de observação do Urjoon Al-Qadeem
    // (Allyson, 2026-12-11).
    expect(find.text('O que é o método de observação do Urjoon Al-Qadeem?'),
        findsOneWidget);
    await tester.ensureVisible(
        find.text('O que é o método de observação do Urjoon Al-Qadeem?'));
    await tester
        .tap(find.text('O que é o método de observação do Urjoon Al-Qadeem?'));
    await tester.pumpAndSettle();
    expect(
        find.text(
            'O Urjoon Al-Qadeem é a Lua velha: o último crescente minguante visível de manhã, no horizonte leste, antes do nascer do sol e da conjunção. Observá-lo nas últimas manhãs do mês ajuda a estimar quanto falta para a conjunção e, assim, indicar quando procurar o hilal e quando o mês seguinte deve começar. É um sinal de preparação: a confirmação continua sendo o avistamento do hilal ao pôr do sol.'),
        findsOneWidget);
    expect(find.text('Como funciona o mapa'), findsOneWidget);
    expect(find.text('O que é o critério Odeh 2006?'), findsOneWidget);
    expect(find.text('O calendário e as marcações'), findsOneWidget);
    // Nova pergunta sobre o criador do app (Allyson, 2026-12-11):
    // a resposta em português é o texto exato dele.
    expect(find.text('Quem é o criador do app?'), findsOneWidget);
    await tester.ensureVisible(find.text('Quem é o criador do app?'));
    await tester.tap(find.text('Quem é o criador do app?'));
    await tester.pumpAndSettle();
    expect(
        find.text(
            'Assalamu alaykum. Meu nome é Allyson, muçulmano brasileiro e convertido ao Islam desde 2021. Nascido e criado em Recife, Pernambuco. Sou grato ao Centro Islâmico do Recife por ter me acolhido e ajudado nessa jornada.'),
        findsOneWidget);
    // Novas perguntas (Allyson, 2026-12-11): a caligrafia do cabeçalho
    // e o objetivo do app.
    expect(find.text('O que está escrito na caligrafia no topo do app?'),
        findsOneWidget);
    await tester.ensureVisible(
        find.text('O que está escrito na caligrafia no topo do app?'));
    await tester
        .tap(find.text('O que está escrito na caligrafia no topo do app?'));
    await tester.pumpAndSettle();
    expect(
        find.text(
            'Na caligrafia está escrito رؤية القمر, que se lê Ru’yat al-Qamar e significa "o avistamento da Lua".'),
        findsOneWidget);
    expect(find.text('Qual objetivo do app?'), findsOneWidget);
    await tester.ensureVisible(find.text('Qual objetivo do app?'));
    await tester.tap(find.text('Qual objetivo do app?'));
    await tester.pumpAndSettle();
    expect(
        find.text(
            'O objetivo do app é auxiliar os muçulmanos que fazem avistamentos da Lua a catalogar suas observações: registrar quando a Lua foi vista, onde e como, para acompanhar o início dos meses do calendário islâmico.'),
        findsOneWidget);
    // A pergunta do objetivo do app deve estar no topo do FAQ
    // (Allyson, 2026-12-11): primeira seção, acima de todas as outras.
    expect(tester.getTopLeft(find.text('Qual objetivo do app?')).dy,
        lessThan(tester.getTopLeft(find.text('As fases da Lua')).dy),
        reason: 'the purpose question must be the first FAQ section');

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('faqDialog')), findsNothing);
    // The FAQ tab does not switch screens: we are still on Home.
    expect(find.byIcon(Icons.nightlight_round_outlined), findsWidgets);
    expect(find.text('Início'), findsOneWidget);
  });

  testWidgets('language switching from Settings changes the whole app',
      (tester) async {
    await _pumpApp(tester);
    await _openSettings(tester);

    await tester.tap(find.byKey(const Key('languageTile')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('languageDialog')), findsOneWidget);
    for (final name in [
      'Português',
      'Español',
      'Italiano',
      'English',
      'Français',
      'Deutsch',
      'العربية',
      'فارسی',
    ]) {
      // Scoped to the dialog: the Settings tile subtitle behind it
      // also shows the current language name.
      expect(
          find.descendant(
              of: find.byKey(const Key('languageDialog')),
              matching: find.text(name)),
          findsOneWidget,
          reason: 'the language list must contain $name');
    }

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('languageDialog')), findsNothing);
    expect(find.text('Settings'), findsOneWidget,
        reason: 'the Settings tab label must switch to English');
    expect(find.text('Home'), findsOneWidget,
        reason: 'the bottom navigation must switch to English too');
    expect(find.text('Interface'), findsWidgets);
  });

  testWidgets('the creator question is translated with the app language',
      (tester) async {
    await _pumpApp(tester);
    await _openSettings(tester);

    await tester.tap(find.byKey(const Key('languageTile')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('FAQ'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('faqDialog')), findsOneWidget);
    expect(find.text('Who is the creator of the app?'), findsOneWidget);
    expect(find.text('What is the Urjoon Al-Qadeem observation method?'),
        findsOneWidget);
    await tester.ensureVisible(
        find.text('What is the Urjoon Al-Qadeem observation method?'));
    await tester
        .tap(find.text('What is the Urjoon Al-Qadeem observation method?'));
    await tester.pumpAndSettle();
    expect(
        find.text(
            'Urjoon Al-Qadeem is the old Moon: the last waning crescent visible in the morning, on the eastern horizon, before sunrise and conjunction. Observing it on the last mornings of the month helps estimate how long remains until conjunction, indicating when to look for the hilal and when the next month should begin. It is a sign to prepare: confirmation still comes from sighting the hilal at sunset.'),
        findsOneWidget);
    await tester.ensureVisible(find.text('Who is the creator of the app?'));
    await tester.tap(find.text('Who is the creator of the app?'));
    await tester.pumpAndSettle();
    expect(
        find.text(
            'Assalamu alaykum. My name is Allyson, a Brazilian Muslim and a convert to Islam since 2021. Born and raised in Recife, Pernambuco. I am grateful to the Centro Islâmico do Recife for welcoming me and helping me on this journey.'),
        findsOneWidget);
    expect(
        find.text('What is written in the calligraphy at the top of the app?'),
        findsOneWidget);
    await tester.ensureVisible(
        find.text('What is written in the calligraphy at the top of the app?'));
    await tester.tap(
        find.text('What is written in the calligraphy at the top of the app?'));
    await tester.pumpAndSettle();
    expect(
        find.text(
            'The calligraphy reads رؤية القمر, pronounced Ru’yat al-Qamar, which means "the sighting of the Moon".'),
        findsOneWidget);
    expect(find.text('What is the purpose of the app?'), findsOneWidget);
    await tester.ensureVisible(find.text('What is the purpose of the app?'));
    await tester.tap(find.text('What is the purpose of the app?'));
    await tester.pumpAndSettle();
    expect(
        find.text(
            'The purpose of the app is to help Muslims who sight the Moon to catalog their observations: record when the Moon was seen, where and how, to follow the start of the months of the Islamic calendar.'),
        findsOneWidget);
  });

  testWidgets('selecting an interface changes the interface choice',
      (tester) async {
    await _pumpApp(tester);
    await _openSettings(tester);

    expect(find.text('Alcorão Azul'), findsOneWidget,
        reason: 'the default interface (Alcorão Azul, navy/gold) must be '
            'shown as current');

    await tester.tap(find.byKey(const Key('selectInterfaceTile')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('interfaceDialog')), findsOneWidget);

    // The dialog offers the four themes: Claro, Aqua, Alcorão Azul, Preto.
    expect(find.text('Claro'), findsOneWidget);
    expect(find.text('Aqua'), findsOneWidget);
    expect(find.text('Alcorão Azul'), findsWidgets);
    expect(find.text('Preto'), findsOneWidget);

    await tester.tap(find.text('Claro'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('interfaceDialog')), findsNothing);
    expect(find.text('Claro'), findsOneWidget,
        reason: 'the new interface choice must be shown as current');
  });
}
