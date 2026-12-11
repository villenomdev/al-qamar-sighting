// Regra de nome da fase (correção de Allyson, 2026-12-10):
// Lua Nova só no dia da conjunção (idade < ~1 dia); do dia seguinte
// em diante, com o hilal já visível, a fase é Crescente (Hilal).
// Em 10/12/2026 o app mostrava "Lua Nova" por engano (idade ~1,5 dias).

import 'package:al_qamar_sighting/models/location.dart';
import 'package:al_qamar_sighting/moon/moon_phase.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('9 Dec 2026 (conjunction day) is New Moon', () {
    // Conjunção em 09/12/2026 ~00:51 UTC; ao meio-dia a idade é ~0,5 dias.
    expect(moonPhaseNameKey(DateTime.utc(2026, 12, 9, 12)), 'newMoon');
  });

  test('10 Dec 2026 (hilal visible) is Waxing Crescent, not New Moon', () {
    expect(moonPhaseNameKey(DateTime.utc(2026, 12, 10, 12)), 'waxingCrescent');
    // Noite de 10/12 em Recife (~22:00 UTC): hilal visível após o pôr do Sol.
    expect(moonPhaseNameKey(DateTime.utc(2026, 12, 10, 22)), 'waxingCrescent');
  });

  test('crescent stays Waxing Crescent until first quarter', () {
    expect(moonPhaseNameKey(DateTime.utc(2026, 12, 15, 12)), 'waxingCrescent');
    // Primeiro quarto verdadeiro cai em 17/12 05:43 UTC: ao
    // meio-dia UTC do dia 16 o crescente ainda vale; no dia 17 já é quarto.
    expect(moonPhaseNameKey(DateTime.utc(2026, 12, 16, 12)), 'waxingCrescent');
    expect(moonPhaseNameKey(DateTime.utc(2026, 12, 17, 12)), 'firstQuarter');
  });

  test('quarter and full moon dates are the true instants', () {
    // Instantes verdadeiros de dez/2026 (UTC): primeiro quarto
    // 17/12 05:43, Lua cheia 24/12 01:28, último quarto 30/12 19:00.
    // Antes eram os médios (16/12, 24/12, 31/12 em UTC).
    final from = DateTime.utc(2026, 12, 9);
    expect(nextFirstQuarter(from).day, 17);
    expect(nextFullMoon(from).day, 24);
    expect(nextLastQuarter(from).day, 30);
    expect(nextNewMoon(from).day, 9);
  });

  test(
      'phase list: Crescente (avistamento) is the current month hilal, '
      'not next month, as the two days after its conjunction', () {
    // Regra de Allyson, 2026-12-10: a linha "Crescente (avistamento)"
    // mostra sempre o hilal do mês lunar atual, o mais recente, que
    // abriu o mês em curso — não o hilal do próximo mês — e a data
    // são os DOIS dias seguintes à conjunção do mês atual (9/10 de
    // dezembro), sem dia da semana, só a data. Em 10/12/2026 o mês
    // atual começou na conjunção de 8/12 em Recife (09/12 00:51 UTC),
    // então o crescente é 9/10 de dezembro, enquanto a Conjunção (a
    // próxima) continua 7 de janeiro e o Início do mês previsto 8/9
    // de janeiro.
    final from = DateTime.utc(2026, 12, 10, 12);
    final events = upcomingLunarEvents(from, longitude: -34.90);
    final keys = events.map((e) => e.key).toList();
    expect(keys.contains('newMoon'), isFalse);
    expect(keys.contains('crescentSighting'), isTrue);
    expect(keys.contains('waxingCrescent'), isFalse);
    final crescent = events.firstWhere((e) => e.key == 'crescentSighting');
    final conjunction = events.firstWhere((e) => e.key == 'conjunction');
    // Datas no fuso de Recife (longitude -34,90).
    final crescentLocal = utcToLocalWallClock(crescent.date, -34.90);
    final crescentEndLocal = utcToLocalWallClock(crescent.endDate!, -34.90);
    final conjunctionLocal = utcToLocalWallClock(conjunction.date, -34.90);
    expect(crescentLocal.day, 9);
    expect(crescentLocal.month, 12);
    expect(crescentEndLocal.day, 10);
    expect(crescentEndLocal.month, 12);
    expect(
        crescent.endDate!.difference(crescent.date), const Duration(days: 1));
    expect(conjunctionLocal.day, 7);
    expect(conjunctionLocal.month, 1);
    // O crescente do mês atual é anterior à conjunção seguinte.
    expect(crescent.date.isBefore(conjunction.date), isTrue);
    // O Início do mês (previsto) continua sendo o da próxima conjunção.
    final monthStart = events.firstWhere((e) => e.key == 'monthStart');
    expect(utcToLocalWallClock(monthStart.date, -34.90).day, 8);
    expect(utcToLocalWallClock(monthStart.endDate!, -34.90).day, 9);
    expect(events.indexOf(monthStart) > events.indexOf(conjunction), isTrue);
  });

  test('currentHilal is the current month hilal; nextHilal the next', () {
    final from = DateTime.utc(2026, 12, 10, 12);
    final current =
        utcToLocalWallClock(currentHilal(from, longitude: -34.90), -34.90);
    expect(current.day, 9);
    expect(current.month, 12);
    final next =
        utcToLocalWallClock(nextHilal(from, longitude: -34.90), -34.90);
    expect(next.day, 8);
    expect(next.month, 1);
  });

  test('phase list: month start is the two days after conjunction', () {
    // Conjunção de janeiro de 2027: 07/01 20:23 UTC (17:23 em Recife).
    // O início do mês previsto são os dois dias seguintes, 8 e 9 de
    // janeiro, e a linha fica abaixo da linha da Conjunção na lista.
    final from = DateTime.utc(2026, 12, 10, 12);
    final events = upcomingLunarEvents(from);
    final monthStart = events.firstWhere((e) => e.key == 'monthStart');
    final conjunction = events.firstWhere((e) => e.key == 'conjunction');
    final urjoon = events.firstWhere((e) => e.key == 'urjoon');
    final startLocal = utcToLocalWallClock(monthStart.date, -34.90);
    final endLocal = utcToLocalWallClock(monthStart.endDate!, -34.90);
    final urjoonLocal = utcToLocalWallClock(urjoon.date, -34.90);
    final urjoonEndLocal = utcToLocalWallClock(urjoon.endDate!, -34.90);
    // Urjoon: always the two days before the conjunction shown
    // (7 Jan conjunction -> 5/6 Jan).
    expect(urjoonLocal.day, 5);
    expect(urjoonLocal.month, 1);
    expect(urjoonEndLocal.day, 6);
    expect(urjoonEndLocal.month, 1);
    expect(conjunction.date.difference(urjoon.date), const Duration(days: 2));
    expect(startLocal.day, 8);
    expect(startLocal.month, 1);
    expect(endLocal.day, 9);
    expect(endLocal.month, 1);
    expect(
        monthStart.date.difference(conjunction.date), const Duration(days: 1));
    expect(monthStart.endDate!.difference(conjunction.date),
        const Duration(days: 2));
    expect(events.indexOf(monthStart) > events.indexOf(conjunction), isTrue);
  });

  // Regra do dia LOCAL da conjunção (2026-12-10, alinhada à versão
  // web): em Recife a conjunção verdadeira de dezembro de 2026 foi
  // em 8/12 às 21h51 locais (9/12 00:51 UTC), então 8/12 é Lua Nova
  // e 9 e 10/12 já são Crescente (Hilal). Sem a longitude, o dia 9
  // aparecia como Lua Nova (idade média < 1 dia em UTC).
  const recifeLongitude = -34.90;

  test('8 Dec 2026 local (conjunction day in Recife) is New Moon', () {
    // Meio-dia local de 8/12 (antes da conjunção, 21h51) e 23h
    // locais (depois da conjunção): o dia local inteiro é Lua Nova.
    expect(
      moonPhaseNameKey(DateTime.utc(2026, 12, 8, 15),
          longitude: recifeLongitude),
      'newMoon',
    );
    expect(
      moonPhaseNameKey(DateTime.utc(2026, 12, 9, 2),
          longitude: recifeLongitude),
      'newMoon',
    );
  });

  test(
      '9 and 10 Dec 2026 local (hilal visible in Recife) are '
      'Waxing Crescent', () {
    expect(
      moonPhaseNameKey(DateTime.utc(2026, 12, 9, 3, 30),
          longitude: recifeLongitude),
      'waxingCrescent',
    );
    expect(
      moonPhaseNameKey(DateTime.utc(2026, 12, 9, 15),
          longitude: recifeLongitude),
      'waxingCrescent',
    );
    expect(
      moonPhaseNameKey(DateTime.utc(2026, 12, 10, 15),
          longitude: recifeLongitude),
      'waxingCrescent',
    );
  });

  test(
      '7 Dec 2026 local (day before conjunction in Recife) is '
      'still Urjoon', () {
    expect(
      moonPhaseNameKey(DateTime.utc(2026, 12, 7, 15),
          longitude: recifeLongitude),
      'urjoon',
    );
  });

  test('January 2027 in Recife: New Moon on 7 Jan, Crescent on 8 Jan', () {
    // Conjunção verdadeira de janeiro: 7/1 20:26 UTC (17:56 em Recife).
    expect(
      moonPhaseNameKey(DateTime.utc(2027, 1, 7, 15),
          longitude: recifeLongitude),
      'newMoon',
    );
    expect(
      moonPhaseNameKey(DateTime.utc(2027, 1, 8, 3, 30),
          longitude: recifeLongitude),
      'waxingCrescent',
    );
    expect(
      moonPhaseNameKey(DateTime.utc(2027, 1, 8, 15),
          longitude: recifeLongitude),
      'waxingCrescent',
    );
  });

  test(
      'phase list with location: December conjunction is 8 Dec local '
      'in Recife', () {
    // A Conjunção é a PRÓXIMA (dezembro, 8/12 local); o Crescente
    // (avistamento) é o do mês lunar EM CURSO, o mais recente — a partir
    // de 1/12 é o hilal de novembro (conjunção de 9/11 em Recife),
    // 10/11 de novembro local. O Início do mês (previsto) é o da
    // próxima conjunção, 9/10 de dezembro.
    final from = DateTime.utc(2026, 12, 1);
    final events = upcomingLunarEvents(from, longitude: recifeLongitude);
    final conjunction = events.firstWhere((e) => e.key == 'conjunction');
    final crescent = events.firstWhere((e) => e.key == 'crescentSighting');
    final urjoon = events.firstWhere((e) => e.key == 'urjoon');
    final monthStart = events.firstWhere((e) => e.key == 'monthStart');
    expect(utcToLocalWallClock(conjunction.date, recifeLongitude).day, 8);
    expect(utcToLocalWallClock(conjunction.date, recifeLongitude).month, 12);
    expect(utcToLocalWallClock(crescent.date, recifeLongitude).day, 10);
    expect(utcToLocalWallClock(crescent.date, recifeLongitude).month, 11);
    expect(utcToLocalWallClock(crescent.endDate!, recifeLongitude).day, 11);
    expect(utcToLocalWallClock(crescent.endDate!, recifeLongitude).month, 11);
    expect(utcToLocalWallClock(monthStart.date, recifeLongitude).day, 9);
    expect(utcToLocalWallClock(monthStart.endDate!, recifeLongitude).day, 10);
    // Urjoon: always the two days before the conjunction shown
    // (8 Dec conjunction -> 6/7 Dec).
    expect(utcToLocalWallClock(urjoon.date, recifeLongitude).day, 6);
    expect(utcToLocalWallClock(urjoon.date, recifeLongitude).month, 12);
    expect(utcToLocalWallClock(urjoon.endDate!, recifeLongitude).day, 7);
    expect(utcToLocalWallClock(urjoon.endDate!, recifeLongitude).month, 12);
    expect(conjunction.date.difference(urjoon.date), const Duration(days: 2));
    expect(urjoon.endDate!.difference(urjoon.date), const Duration(days: 1));
    expect(crescent.date.isBefore(conjunction.date), isTrue);
  });

  test(
      'phase list with location: January 2027 conjunction 7 Jan, '
      'current hilal 9 Dec, month start 8/9 Jan in Recife', () {
    // A Conjunção e o Início do mês (previsto) são os da PRÓXIMA
    // conjunção (7/1, 8/9 de jan.); o Crescente (avistamento) é o do mês
    // lunar EM CURSO, o mais recente — a partir de 10/12 é o hilal
    // de dezembro, 9/10 de dezembro local.
    final from = DateTime.utc(2026, 12, 10, 12);
    final events = upcomingLunarEvents(from, longitude: recifeLongitude);
    final conjunction = events.firstWhere((e) => e.key == 'conjunction');
    final crescent = events.firstWhere((e) => e.key == 'crescentSighting');
    final urjoon = events.firstWhere((e) => e.key == 'urjoon');
    final monthStart = events.firstWhere((e) => e.key == 'monthStart');
    final conjLocal = utcToLocalWallClock(conjunction.date, recifeLongitude);
    final crescentLocal = utcToLocalWallClock(crescent.date, recifeLongitude);
    final crescentEndLocal =
        utcToLocalWallClock(crescent.endDate!, recifeLongitude);
    final urjoonLocal = utcToLocalWallClock(urjoon.date, recifeLongitude);
    final urjoonEndLocal =
        utcToLocalWallClock(urjoon.endDate!, recifeLongitude);
    final startLocal = utcToLocalWallClock(monthStart.date, recifeLongitude);
    final endLocal = utcToLocalWallClock(monthStart.endDate!, recifeLongitude);
    expect(conjLocal.day, 7);
    expect(conjLocal.month, 1);
    expect(crescentLocal.day, 9);
    expect(crescentLocal.month, 12);
    expect(crescentEndLocal.day, 10);
    expect(crescentEndLocal.month, 12);
    // Urjoon: always the two days before the conjunction shown
    // (7 Jan conjunction -> 5/6 Jan).
    expect(urjoonLocal.day, 5);
    expect(urjoonLocal.month, 1);
    expect(urjoonEndLocal.day, 6);
    expect(urjoonEndLocal.month, 1);
    expect(conjunction.date.difference(urjoon.date), const Duration(days: 2));
    expect(urjoon.endDate!.difference(urjoon.date), const Duration(days: 1));
    expect(startLocal.day, 8);
    expect(startLocal.month, 1);
    expect(endLocal.day, 9);
    expect(endLocal.month, 1);
    expect(crescent.date.isBefore(conjunction.date), isTrue);
    expect(monthStart.endDate!.difference(conjunction.date),
        const Duration(days: 2));
    expect(events.indexOf(monthStart) > events.indexOf(conjunction), isTrue);
  });
}
