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
    expect(find.text('Perguntas frequentes'), findsWidgets);
    expect(find.text('Quais são as fases da Lua?'), findsOneWidget);
    expect(find.text('O que é conjunção?'), findsOneWidget);
    expect(find.text('O que é o hilal, o Crescente (avistamento)?'),
        findsOneWidget);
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
            'Urjoon al-qadeem é o último crescente minguante, bem fino e curvo como um ramo velho de tamareira, visível de manhã no horizonte leste, antes do nascer do sol, nos últimos dias do mês lunar. No método de observação, acompanha-se esse crescente manhã após manhã: quando ele deixa de ser visto, sabe-se que a conjunção está próxima; depois dela, procura-se o novo hilal ao pôr do sol, no horizonte oeste. Assim, o urjoon serve como sinal antecipado do fim do mês e ajuda a preparar a observação do hilal, que marca o início do mês seguinte.'),
        findsOneWidget);
    expect(find.text('Como funciona o mapa de visibilidade?'), findsOneWidget);
    expect(find.text('O que é o critério de Odeh (2006)?'), findsOneWidget);
    expect(find.text('Como registro os meus avistamentos?'), findsOneWidget);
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
            'Na caligrafia no topo do app está escrito, em árabe, رؤية القمر, que se lê Ru\'yat al-Qamar e significa "o avistamento da Lua". É o nome do app em árabe, escrito em caligrafia ornamental dourada.'),
        findsOneWidget);
    expect(find.text('Qual objetivo do app?'), findsOneWidget);
    await tester.ensureVisible(find.text('Qual objetivo do app?'));
    await tester.tap(find.text('Qual objetivo do app?'));
    await tester.pumpAndSettle();
    expect(
        find.text(
            'O objetivo do app é auxiliar muçulmanos que fazem avistamentos da Lua a catalogar suas observações. Nele você pode acompanhar as fases da Lua, as datas do hilal e da conjunção, os horários de nascer e pôr da Lua, consultar o mapa de visibilidade do crescente e registrar no calendário os dias em que a Lua foi ou não foi visualizada, com fotos.'),
        findsOneWidget);
    // A pergunta do objetivo do app deve estar no topo do FAQ
    // (Allyson, 2026-12-11): primeira seção, acima de todas as outras.
    expect(tester.getTopLeft(find.text('Qual objetivo do app?')).dy,
        lessThan(tester.getTopLeft(find.text('Quais são as fases da Lua?')).dy),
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
    expect(find.text('Frequently asked questions'), findsWidgets);
    expect(find.text('What are the phases of the Moon?'), findsOneWidget);
    expect(find.text('What is conjunction?'), findsOneWidget);
    expect(find.text('How does the visibility map work?'), findsOneWidget);
    expect(find.text('What is the Odeh (2006) criterion?'), findsOneWidget);
    expect(find.text('How do I record my sightings?'), findsOneWidget);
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
            'Urjoon al-qadeem is the last waning crescent, very thin and curved like an old palm stalk, visible in the morning on the eastern horizon, before sunrise, in the last days of the lunar month. In this observation method, that crescent is followed morning after morning: when it can no longer be seen, conjunction is known to be near; after it, the new hilal is sought at sunset, on the western horizon. The urjoon thus serves as an early sign of the month\'s end and helps prepare for observing the hilal, which marks the start of the next month.'),
        findsOneWidget);
    await tester.ensureVisible(find.text('Who is the creator of the app?'));
    await tester.tap(find.text('Who is the creator of the app?'));
    await tester.pumpAndSettle();
    expect(
        find.text(
            'Assalamu alaykum. My name is Allyson, a Brazilian Muslim and a convert to Islam since 2021. Born and raised in Recife, Pernambuco. I am grateful to the Islamic Center of Recife for welcoming me and helping me on this journey.'),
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
            'The calligraphy at the top of the app reads, in Arabic, رؤية القمر, which is read as Ru\'yat al-Qamar and means "the sighting of the Moon". It is the app\'s name in Arabic, written in ornate golden calligraphy.'),
        findsOneWidget);
    expect(find.text('What is the purpose of the app?'), findsOneWidget);
    await tester.ensureVisible(find.text('What is the purpose of the app?'));
    await tester.tap(find.text('What is the purpose of the app?'));
    await tester.pumpAndSettle();
    expect(
        find.text(
            'The purpose of the app is to help Muslims who sight the Moon to catalog their observations. With it you can follow the Moon\'s phases, the hilal and conjunction dates, moonrise and moonset times, check the crescent visibility map, and record in the calendar the days when the Moon was sighted or not sighted, with photos.'),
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
