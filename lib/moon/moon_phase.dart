// Motor astronômico da Lua — sem dependência externa além do motor
// Meeus (lib/services/moon_calculator.dart) e do fuso estimado pela
// longitude (lib/models/location.dart).
//
// Baseado no mês sinódico médio (29,530588853 dias) e na época de Lua nova
// de 2000-01-06 18:14 UTC (valor astronômico de referência). Precisão
// suficiente para um app de catalogação de visualizações (erro típico de
// poucas horas nas datas dos eventos); não é efeméride de precisão.
//
// REGRA DO DIA DA CONJUNÇÃO (correção de Allyson, 2026-12-10, alinhada
// à versão web): Lua Nova vale SÓ no dia do calendário LOCAL do instante
// da conjunção, no fuso do local de observação; do dia local seguinte
// em diante, com o hilal já visível, a fase é Crescente (Hilal).
// A conjunção usada é a VERDADEIRA (elongação 0, resolvida pelo motor
// Meeus), não a média: a média pode estar ~10 h longe da verdadeira
// (dez/2026: média 9/12 10:42 UTC, verdadeira 9/12 00:52 UTC), o que
// mudaria o dia local — em Recife (-03) a verdadeira cai em 8/12 às
// 21h51, então 8/12 é Lua Nova e 9 e 10/12 já são Crescente.
// O fuso do local é o estimado pela longitude (ver timezoneOffsetHours
// em lib/models/location.dart): o app não tem banco de fusos horários.
// Sem longitude, as funções mantêm o comportamento antigo (idade média
// da Lua em UTC), para não quebrar os testes existentes.
//
// Os horários de nascer e pôr da Lua são APROXIMADOS: o cálculo usa a idade
// da Lua e uma estimativa simples do nascer/pôr do Sol para a latitude.
// Para horários exatos seria preciso um algoritmo completo de posição lunar
// (ex.: efeméride com nutação e refração). A interface deixa isso claro.

import 'dart:math' as math;

import '../models/location.dart';
import '../services/moon_calculator.dart';

/// Duração média de um ciclo lunar completo, em dias.
const double synodicMonth = 29.530588853;

/// Época de referência: Lua nova em 2000-01-06 18:14 UTC.
final DateTime _newMoonEpoch = DateTime.utc(2000, 1, 6, 18, 14);

/// Localização padrão (Recife, Brasil) usada quando o GPS não está disponível.
const double defaultLatitude = -8.05;
const double defaultLongitude = -34.90;

/// Idade da Lua em dias (0 = Lua nova, ~14,77 = Lua cheia).
double moonAge(DateTime date) {
  final diffDays = date.toUtc().difference(_newMoonEpoch).inMinutes / 1440.0;
  var age = diffDays % synodicMonth;
  if (age < 0) age += synodicMonth;
  return age;
}

/// Fração da fase lunar, de 0 a 1 (0 = Lua nova, 0,5 = Lua cheia).
double moonPhaseFraction(DateTime date) => moonAge(date) / synodicMonth;

/// Fração iluminada do disco lunar, de 0 a 1.
double moonIllumination(DateTime date) {
  final f = moonPhaseFraction(date);
  return (1 - math.cos(2 * math.pi * f)) / 2;
}

/// Verdadeiro quando a Lua está crescente (da Lua nova até a Lua cheia).
bool isWaxing(DateTime date) => moonPhaseFraction(date) < 0.5;

/// Nome da fase lunar (chave de tradução em lib/l10n/strings.dart).
/// Regra (correção de Allyson, 2026-12-10): Lua Nova só no dia da
/// conjunção (idade da Lua menor que ~1 dia); do dia seguinte em diante,
/// enquanto o crescente está visível e antes do primeiro quarto, a fase
/// é Crescente (Hilal), nunca Lua Nova. Antes: a Lua Nova cobria idades
/// até 1,85 dias, então em 10/12/2026 (idade ~1,5 dias, hilal já
/// visível) o app mostrava "Lua Nova" por engano.
/// Os intervalos seguem a convenção de 8 fases agrupadas nas 7 fases
/// nomeadas da interface; a Lua velha (urjoon) vai até a conjunção.
///
/// Com [longitude] (do local de observação), o dia da conjunção é o
/// dia do calendário LOCAL do instante da conjunção VERDADEIRA, igual
/// à versão web: perto da conjunção (elongação até 22,5°, o segmento
/// de 45° da Lua nova) o dia local decide — o dia local da conjunção
/// é Lua Nova, o dia local anterior ainda é Lua velha (urjoon) e o
/// dia local seguinte já é Crescente (Hilal). Sem [longitude], vale a
/// regra antiga por idade média em UTC. Os demais limites de fase
/// (primeiro quarto, cheia, último quarto) não mudam.
String moonPhaseNameKey(DateTime date,
    {double? longitude, String? countryCode}) {
  final age = moonAge(date);
  if (longitude != null) {
    final elongation = MoonCalculator.elongationDeg(date);
    if (elongation.abs() <= 22.5) {
      final conjunctionDay = _localCalendarDay(
          _trueConjunctionNearest(date), longitude,
          countryCode: countryCode);
      final day = _localCalendarDay(date, longitude, countryCode: countryCode);
      if (day == conjunctionDay) return 'newMoon';
      return elongation < 0 ? 'urjoon' : 'waxingCrescent';
    }
  }
  if (age < 1.0) return 'newMoon';
  if (age < synodicMonth * 0.25) return 'waxingCrescent';
  if (age < 9.22831) return 'firstQuarter';
  if (age < 16.61096) return 'fullMoon';
  if (age < 23.99361) return 'lastQuarter';
  return 'urjoon';
}

/// Dia do calendário local (ano/mês/dia, sem hora) do instante [utc]
/// no fuso estimado pela [longitude] do local de observação.
DateTime _localCalendarDay(DateTime utc, double longitude,
    {String? countryCode}) {
  final local =
      utcToLocalWallClock(utc.toUtc(), longitude, countryCode: countryCode);
  return DateTime(local.year, local.month, local.day);
}

/// Conjunção verdadeira (astronômica) mais próxima de [date].
/// A conjunção média mais próxima no tempo é resolvida para a
/// conjunção verdadeira (elongação 0) pelo motor Meeus. É preciso
/// olhar as duas candidatas médias (anterior e posterior): a média
/// pode estar ~10 h depois da verdadeira, então a conjunção
/// verdadeira pode já ter acontecido mesmo quando a média seguinte
/// ainda está no futuro (dez/2026: às 05:00 UTC do dia 9 a média
/// seguinte é 10:42 UTC, mas a verdadeira já foi às 00:52 UTC).
DateTime _trueConjunctionNearest(DateTime date) {
  final meanAfter = nextNewMoon(date);
  final meanBefore = meanAfter.subtract(
    Duration(minutes: (synodicMonth * 1440).round()),
  );
  final meanNearest =
      date.difference(meanBefore).abs() < meanAfter.difference(date).abs()
          ? meanBefore
          : meanAfter;
  return MoonCalculator.trueConjunctionNear(meanNearest);
}

/// Data/hora da próxima ocorrência de uma idade lunar alvo [targetAge]
/// (em dias) a partir de [from].
DateTime _nextAgeDate(DateTime from, double targetAge) {
  final age = moonAge(from);
  var delta = targetAge - age;
  if (delta <= 0) delta += synodicMonth;
  return from.add(Duration(minutes: (delta * 1440).round()));
}

/// Próxima Lua nova (conjunção média): idade 0.
DateTime nextNewMoon(DateTime from) => _nextAgeDate(from, 0);

/// Próxima conjunção — mesmo evento da Lua nova (Sol e Lua na mesma
/// longitude eclíptica). Mantido separado por clareza na interface.
/// Sem [longitude], é a conjunção média; com [longitude], resolve
/// para a conjunção VERDADEIRA (elongação 0) pelo motor Meeus, para
/// o dia local da conjunção bater com a conjunção astronômica no
/// fuso do local de observação.
DateTime nextConjunction(DateTime from,
    {double? longitude, String? countryCode}) {
  final mean = nextNewMoon(from);
  if (longitude == null) return mean;
  return MoonCalculator.trueConjunctionNear(mean);
}

/// Conjunção mais recente ANTES de [from]: a conjunção que abriu o mês
/// lunar em curso. É a conjunção média anterior resolvida para a
/// conjunção verdadeira quando há [longitude], como em [nextConjunction].
/// Se a conjunção verdadeira resolvida cair depois de [from] (possível
/// nas horas logo após a conjunção média, quando a verdadeira ainda não
/// aconteceu), volta mais um mês sinódico, para a conjunção anterior.
DateTime previousConjunction(DateTime from,
    {double? longitude, String? countryCode}) {
  final synodicMinutes = (synodicMonth * 1440).round();
  var mean = nextNewMoon(from).subtract(Duration(minutes: synodicMinutes));
  var conj =
      longitude == null ? mean : MoonCalculator.trueConjunctionNear(mean);
  if (conj.isAfter(from)) {
    mean = mean.subtract(Duration(minutes: synodicMinutes));
    conj = longitude == null ? mean : MoonCalculator.trueConjunctionNear(mean);
  }
  return conj;
}

/// Hilal do mês lunar em curso: o primeiro crescente após a conjunção
/// mais recente, ou seja, a conjunção que abriu o mês atual mais um
/// dia, quando o hilal já é visível.
/// Regra (correção de Allyson, 2026-12-10): na lista "Datas das fases",
/// a linha "Crescente (avistamento)" mostra sempre este hilal, o do mês
/// atual, e não o hilal do próximo mês — em dezembro de 2026 é
/// 9 de dezembro (dia seguinte à conjunção de 8/12 em Recife),
/// não 8 de janeiro. A Conjunção e o Início do próximo mês (previsto)
/// continuam usando a PRÓXIMA conjunção.
/// A linha mostra os DOIS dias seguintes à conjunção (este hilal e o
/// dia seguinte, ex.: 9/10 de dez.), que são os dias possíveis para o
/// avistamento: ver [upcomingLunarEvents], que usa este hilal como
/// início do intervalo.
DateTime currentHilal(DateTime from,
        {double? longitude, String? countryCode}) =>
    previousConjunction(from, longitude: longitude, countryCode: countryCode)
        .add(const Duration(days: 1));

/// Data do primeiro crescente (hilal) após a conjunção: a conjunção
/// mais um dia, quando o hilal já é visível.
/// Correção de Allyson, 2026-12-10: na lista "Datas das fases", a linha
/// "Lua nova (hilal)" mostrava a mesma data da "Conjunção", mas são
/// coisas diferentes — a linha agora é "Crescente (avistamento)" com
/// os dois dias seguintes à conjunção, e a Conjunção continua com a
/// data da conjunção em si.
/// Com [longitude], a conjunção é a verdadeira no fuso do local de
/// observação (ver [nextConjunction]); sem, a média, como antes.
DateTime nextHilal(DateTime from, {double? longitude, String? countryCode}) =>
    nextConjunction(from, longitude: longitude, countryCode: countryCode)
        .add(const Duration(days: 1));

/// Próxima ocorrência VERDADEIRA da fase em [targetDeg] (90/180/270)
/// depois de [from]: parte do instante médio de idade alvo e resolve
/// para a elongação verdadeira no motor Meeus, como a conjunção e
/// como a versão web (findPhaseEvent em moon.ts). O instante médio
/// pode cair no dia local errado (dez/2026: primeiro quarto médio
/// em 16/12 em Recife, verdadeiro em 17/12 02:43 locais), então os
/// quartos e a Lua cheia usam o instante verdadeiro. Se o verdadeiro
/// já passou (a média ainda está no futuro), vale o do ciclo seguinte.
DateTime _nextTruePhase(DateTime from, double targetAge, double targetDeg) {
  final mean = _nextAgeDate(from, targetAge);
  final candidate = MoonCalculator.truePhaseNear(mean, targetDeg);
  if (candidate.isAfter(from)) return candidate;
  final nextMean = mean
      .add(Duration(minutes: (synodicMonth * 1440).round()));
  return MoonCalculator.truePhaseNear(nextMean, targetDeg);
}

/// Próximo primeiro quarto verdadeiro: ciclo 90°, idade ~7,38 dias.
DateTime nextFirstQuarter(DateTime from) =>
    _nextTruePhase(from, synodicMonth * 0.25, 90);

/// Próxima Lua cheia verdadeira: ciclo 180°, idade ~14,77 dias.
DateTime nextFullMoon(DateTime from) =>
    _nextTruePhase(from, synodicMonth * 0.5, 180);

/// Próximo último quarto verdadeiro: ciclo 270°, idade ~22,15 dias.
DateTime nextLastQuarter(DateTime from) =>
    _nextTruePhase(from, synodicMonth * 0.75, 270);

/// Próximo urjoon al-qadeem (Lua velha): o último crescente visível antes
/// da conjunção, com idade em torno de 27,5 dias.
DateTime nextUrjoonAlQadeem(DateTime from) => _nextAgeDate(from, 27.5);

/// Evento lunar com data e chave de tradução. [endDate] é usado pelas
/// linhas que mostram um intervalo de dois dias: Crescente
/// (avistamento), Urjoon al-qadeem e Início do próximo mês (previsto).
class LunarEvent {
  final String key;
  final DateTime date;
  final DateTime? endDate;
  const LunarEvent(this.key, this.date, [this.endDate]);
}

/// Próximos eventos lunares a partir de [from], na ordem cronológica.
/// Com [longitude] (do local de observação), a Conjunção, o Crescente
/// (avistamento) e o Início do próximo mês (previsto) usam a conjunção
/// VERDADEIRA,
/// então as datas exibidas no fuso do local batem com o dia local da
/// conjunção. O Crescente (avistamento) é o hilal do mês lunar EM
/// CURSO, o mais recente (ver [currentHilal]): a partir de 10/12/2026
/// em Recife é 9/12, não o hilal do próximo mês — e a linha mostra os
/// dois dias seguintes à conjunção do mês atual (9/10 de dez.), sem
/// o dia da semana, só a data. A Conjunção e o Início do mês
/// (previsto) usam a PRÓXIMA conjunção: a partir de 10/12/2026 são
/// 7/1 e 8/9 de jan. O Urjoon al-qadeem também é ancorado nessa
/// conjunção e mostra sempre os dois dias anteriores a ela
/// (correção de Allyson, 2026-12-11): conjunção em 7 de jan. →
/// Urjoon em 5/6 de jan. Sem [longitude], usam a conjunção média,
/// como antes. Os quartos e a Lua cheia são os instantes
/// VERDADEIROS nos dois casos (ver [_nextTruePhase]), como na web.
List<LunarEvent> upcomingLunarEvents(DateTime from,
    {double? longitude, String? countryCode}) {
  final conjunction =
      nextConjunction(from, longitude: longitude, countryCode: countryCode);
  final hilal = conjunction.add(const Duration(days: 1));
  final current =
      currentHilal(from, longitude: longitude, countryCode: countryCode);
  final urjoonStart = conjunction.subtract(const Duration(days: 2));
  final events = <LunarEvent>[
    // Crescente (avistamento): os dois dias seguintes à conjunção
    // do mês atual (o hilal e o dia seguinte), sem dia da semana —
    // a data é renderizada como intervalo, como o Início do mês.
    LunarEvent(
        'crescentSighting', current, current.add(const Duration(days: 1))),
    LunarEvent('firstQuarter', nextFirstQuarter(from)),
    LunarEvent('fullMoon', nextFullMoon(from)),
    LunarEvent('lastQuarter', nextLastQuarter(from)),
    // Urjoon al-qadeem: sempre os dois dias antes da conjunção
    // exibida na linha seguinte, no mesmo formato de intervalo do
    // Crescente e do Início do próximo mês.
    LunarEvent('urjoon', urjoonStart, urjoonStart.add(const Duration(days: 1))),
    LunarEvent('conjunction', conjunction),
    // Início do próximo mês (previsto): os dois dias seguintes à conjunção
    // (correção de Allyson, 2026-12-10) — os dias possíveis para o
    // início do mês lunar, quando o hilal é avistado. Ex.: conjunção
    // em 7 de jan. → início previsto em 8/9 de jan.
    LunarEvent('monthStart', hilal, hilal.add(const Duration(days: 1))),
  ];
  events.sort((a, b) => a.date.compareTo(b.date));
  return events;
}

/// Principais fases que ocorrem no mês civil [month] (ano/mês),
/// para o catálogo entre a grade e a citação na tela do Calendário
/// (Allyson, 2026-12-11): Crescente (avistamento), Primeiro quarto,
/// Lua cheia, Último quarto, Urjoon al-qadeem e Conjunção.
///
/// As ocorrências são as que caem no mês mostrado; os intervalos de
/// dois dias (Crescente e Urjoon) entram também quando só um dos
/// dias cai no mês, para o catálogo não perder a fase na virada.
/// Com [longitude], o mês é o mês do calendário local do local de
/// observação e a conjunção é a verdadeira, como na lista "Datas
/// das fases"; sem ela, vale o mês em UTC e a conjunção média.
/// Um mês de 31 dias pode ter duas ocorrências da mesma fase, e
/// as duas aparecem, em ordem cronológica.
List<LunarEvent> lunarEventsInMonth(DateTime month,
    {double? longitude, String? countryCode}) {
  final offset = longitude == null
      ? Duration.zero
      : Duration(
          minutes:
              (timezoneOffsetHours(longitude, countryCode: countryCode) * 60)
                  .round());
  // Limites do mês como relógio de parede local, guardados em UTC
  // para comparar com os campos locais de cada evento.
  final localStart = DateTime.utc(month.year, month.month, 1);
  final localEnd = DateTime.utc(month.year, month.month + 1, 1);
  final startUtc = localStart.subtract(offset);
  final endUtc = localEnd.subtract(offset);

  bool inMonth(DateTime utc) {
    final local = longitude == null
        ? utc.toUtc()
        : utcToLocalWallClock(utc, longitude, countryCode: countryCode);
    return !local.isBefore(localStart) && local.isBefore(localEnd);
  }

  bool overlapsMonth(LunarEvent event) =>
      inMonth(event.date) || (event.endDate != null && inMonth(event.endDate!));

  final events = <LunarEvent>[];

  // Ciclos de conjunção ao redor do mês: deles saem o Urjoon (dois
  // dias antes), a Conjunção e o Crescente (avistamento, dois dias
  // depois), com as mesmas regras da lista "Datas das fases".
  var cursor = startUtc.subtract(const Duration(days: 4));
  while (true) {
    var conjunction =
        nextConjunction(cursor, longitude: longitude, countryCode: countryCode);
    // Logo depois da conjunção verdadeira e antes da média, o
    // resolvedor devolve a mesma conjunção (já passada): avança um
    // ciclo para pegar a seguinte, senão o laço não anda.
    while (!conjunction.isAfter(cursor)) {
      conjunction = nextConjunction(
        conjunction.add(Duration(minutes: (synodicMonth * 1440).round())),
        longitude: longitude,
        countryCode: countryCode,
      );
    }
    if (conjunction.isAfter(endUtc.add(const Duration(days: 4)))) break;
    final urjoonStart = conjunction.subtract(const Duration(days: 2));
    final crescentStart = conjunction.add(const Duration(days: 1));
    for (final event in [
      LunarEvent(
          'urjoon', urjoonStart, urjoonStart.add(const Duration(days: 1))),
      LunarEvent('conjunction', conjunction),
      LunarEvent('crescentSighting', crescentStart,
          crescentStart.add(const Duration(days: 1))),
    ]) {
      if (overlapsMonth(event)) events.add(event);
    }
    cursor = conjunction.add(const Duration(minutes: 1));
  }

  // Quartos e Lua cheia verdadeiros (como na tela inicial): todas
  // as ocorrências dentro do mês.
  for (final (key, next) in [
    ('firstQuarter', nextFirstQuarter),
    ('fullMoon', nextFullMoon),
    ('lastQuarter', nextLastQuarter),
  ]) {
    var quarterCursor = startUtc.subtract(const Duration(days: 2));
    while (true) {
      final date = next(quarterCursor);
      if (date.isAfter(endUtc.add(const Duration(days: 2)))) break;
      final event = LunarEvent(key, date);
      if (overlapsMonth(event)) events.add(event);
      quarterCursor = date.add(const Duration(minutes: 1));
    }
  }

  events.sort((a, b) => a.date.compareTo(b.date));
  return events;
}

/// Horários aproximados de nascer e pôr da Lua.
///
/// Modelo aproximado, documentado como tal:
/// - o nascer do Sol é estimado pela latitude e pelo dia do ano
///   (fórmula simples de declinação solar, sem equação do tempo);
/// - a Lua nova nasce junto com o Sol e a cada dia nasce cerca de
///   50 minutos mais tarde (atraso diário médio = 24h50m / 29,53 dias);
/// - o pôr da Lua é estimado ~12h25m depois do nascer (tempo médio
///   acima do horizonte).
/// Erro esperado: até ~1 hora. Não usar para fins de precisão ritual.
class MoonRiseSet {
  final DateTime rise;
  final DateTime set;
  const MoonRiseSet(this.rise, this.set);
}

MoonRiseSet approximateMoonRiseSet(DateTime date, double latitude) {
  // Declinação solar aproximada (em radianos).
  final dayOfYear = date.difference(DateTime(date.year, 1, 1)).inDays + 1;
  final decl = -23.44 *
      math.cos(2 * math.pi * (dayOfYear + 10) / 365.0) *
      math.pi /
      180.0;
  final latRad = latitude * math.pi / 180.0;
  // Ângulo horário do nascer do Sol.
  final cosH = -math.tan(latRad) * math.tan(decl);
  final clamped = cosH.clamp(-1.0, 1.0);
  final h = math.acos(clamped) * 180.0 / math.pi / 15.0; // em horas
  final sunriseHour = 12.0 - h;

  // Atraso do nascer da Lua em relação ao nascer do Sol.
  final age = moonAge(date);
  final delayMinutes = age * (24.0 * 60.0 + 50.0) / synodicMonth;

  final base = DateTime(date.year, date.month, date.day);
  var rise = base.add(Duration(
    minutes: (sunriseHour * 60 + delayMinutes).round(),
  ));
  // Se o nascer calculado já passou hoje, ele vale para o dia seguinte
  // em relação à data pedida; mantemos o valor do dia civil da data.
  if (rise.isBefore(base)) {
    rise = rise.add(const Duration(days: 1));
  }
  final set = rise.add(const Duration(hours: 12, minutes: 25));
  return MoonRiseSet(rise, set);
}
