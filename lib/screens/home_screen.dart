// Tela inicial: Lua grande na fase atual, próximos eventos lunares e
// horários de nascer e pôr da Lua para a localidade escolhida.
//
// A localidade vem do estado do app (main.dart) e é persistida em
// SharedPreferences. Todos os horários são calculados para essa
// localidade com o motor Meeus (lib/services/moon_calculator.dart):
// nascer/pôr em UTC, convertidos para o horário local da cidade com
// o fuso estimado pela longitude (ver lib/models/location.dart).
// O botão de atualizar usa o GPS e ajusta a localidade para a cidade
// mais próxima do banco de dados.

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import '../data/locations.dart';
import '../l10n/date_format.dart';
import '../l10n/strings.dart';
import '../models/calendar_type.dart';
import '../models/location.dart';
import '../moon/moon_phase.dart';
import '../services/hijri_calendar.dart';
import '../services/location_store.dart';
import '../services/moon_calculator.dart';
import '../services/persian_calendar.dart';
import '../widgets/location_picker.dart';
import '../widgets/moon_painter.dart';

class HomeScreen extends StatefulWidget {
  final String languageCode;
  final ValueChanged<String> onLanguageChanged;
  final AppLocation location;
  final ValueChanged<AppLocation> onLocationChanged;

  /// Cor aplicada por cima do PNG dourado da caligrafia (tint com
  /// BlendMode.srcIn). Null mantém o dourado original; nos temas
  /// claros (Claro e Aqua) vem preta, para ler sobre o fundo claro
  /// (Allyson, 2026-12-11).
  final Color? calligraphyColor;

  /// Sistema de calendário das datas da seção "Datas das fases"
  /// (Configurações > Interface > Calendário, Allyson, 2026-12-11):
  /// Gregoriano, Hijrah ou Persa. No Gregoriano, as datas ficam
  /// como antes; no Hijrah e no Persa, a data de cada linha passa a
  /// ser do sistema escolhido (mesma conversão da tela do
  /// Calendário, lib/screens/calendar_screen.dart). As linhas
  /// mostram só a data, sem o horário e sem o dia da semana
  /// (Allyson, 2026-12-11). O padrão é Gregoriano.
  final String calendarType;

  const HomeScreen({
    super.key,
    required this.languageCode,
    required this.onLanguageChanged,
    required this.location,
    required this.onLocationChanged,
    this.calligraphyColor,
    this.calendarType = calendarGregorian,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _t(String key) => t(key, widget.languageCode);

  String _locationLabel() {
    if (widget.languageCode == 'pt') {
      final country = _countryPt(widget.location.countryCode);
      return widget.location.labelPt(country);
    }
    return widget.location.label;
  }

  String _countryPt(String code) {
    for (final country in allCountries) {
      if (country.code == code) return country.namePt;
    }
    return widget.location.countryName;
  }

  Future<void> _pickLocation() async {
    final chosen = await showLocationPicker(context, widget.languageCode);
    if (chosen != null) widget.onLocationChanged(chosen);
  }

  Future<void> _refreshFromGps() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      final nearest = LocationStore.nearestCity(
        position.latitude,
        position.longitude,
      );
      widget.onLocationChanged(nearest);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_t('gpsLocationFound'))),
        );
      }
    } catch (_) {
      // Sem GPS: mantém a localidade escolhida.
    }
  }

  @override
  Widget build(BuildContext context) {
    final nowUtc = DateTime.now().toUtc();
    final location = widget.location;
    // Data/hora "agora" no fuso da cidade escolhida.
    final localNow = utcToLocalWallClock(nowUtc, location.longitude);
    final localDate = DateTime(localNow.year, localNow.month, localNow.day);
    final gold = Theme.of(context).colorScheme.secondary;
    // Eventos e nome da fase no fuso do local de observação: a Lua
    // Nova vale só no dia local da conjunção verdadeira (ver
    // lib/moon/moon_phase.dart); sem a longitude, 9/12/2026 em Recife
    // apareceria como Lua Nova por engano (a conjunção foi 8/12 21h51
    // no horário local).
    final events = upcomingLunarEvents(nowUtc, longitude: location.longitude);
    final riseSet = MoonCalculator.moonRiseSetUtc(
      localDate,
      location.latitude,
      location.longitude,
    );
    final hijri = gregorianToHijri(localDate);
    final timeFormat = DateFormat.Hm(widget.languageCode);
    final dateFormat = DateFormat.yMMMMd(widget.languageCode);
    // Só a data, sem o horário e sem o dia da semana, nas linhas de
    // "Datas das fases" (Allyson, 2026-12-11): no Gregoriano, dia +
    // mês abreviado no idioma escolhido ("17 de dez."), no mesmo
    // estilo dos intervalos ("9/10 de dez.", "5/6 de jan.").
    final eventDateFormat = DateFormat.MMMd(widget.languageCode);

    String formatLocalTime(DateTime? utc) {
      if (utc == null) return '—';
      return timeFormat.format(
        utcToLocalWallClock(utc, location.longitude),
      );
    }

    // Data de um dia no sistema de calendário escolhido, como
    // (dia, mês, ano): Hijri no Hijrah, Jalali no Persa — mesma
    // conversão da tela do Calendário.
    (int, int, int) convertedDate(DateTime local) {
      if (widget.calendarType == calendarHijri) {
        final h = gregorianToHijri(local);
        return (h.day, h.month, h.year);
      }
      final p = gregorianToPersian(local);
      return (p.day, p.month, p.year);
    }

    // Chaves de tradução dos nomes dos meses no sistema escolhido.
    final monthKeys = widget.calendarType == calendarHijri
        ? hijriMonthKeys
        : persianMonthKeys;

    String formatLocalDate(DateTime utc) {
      final local = utcToLocalWallClock(utc, location.longitude);
      if (widget.calendarType == calendarGregorian) {
        return eventDateFormat.format(local);
      }
      // No Hijrah e no Persa, a data é do sistema escolhido (dia +
      // nome do mês traduzido + ano), sem o horário
      // ("7 Rajab 1448", "25 Azar 1405").
      final (d, m, y) = convertedDate(local);
      return '$d ${_t(monthKeys[m - 1])} $y';
    }

    // Intervalo de dois dias ("9/10 de dez.", "5/6 de jan.",
    // "8/9 de jan.") para Crescente (avistamento), Urjoon
    // al-qadeem e Início do próximo mês (previsto). Como nas outras
    // linhas, a data NÃO mostra o dia da semana, só a data.
    String formatLocalDateRange(DateTime startUtc, DateTime endUtc) {
      final start = utcToLocalWallClock(startUtc, location.longitude);
      final end = utcToLocalWallClock(endUtc, location.longitude);
      if (widget.calendarType != calendarGregorian) {
        // No Hijrah e no Persa, o intervalo usa as datas convertidas:
        // mesmo mês e ano ("18/19 Azar 1405"), meses diferentes no
        // mesmo ano ("30 Rajab 1448 / 1 Shaban 1448") ou anos
        // diferentes ("30 Esfand 1405 / 1 Farvardin 1406").
        final (sDay, sMonth, sYear) = convertedDate(start);
        final (eDay, eMonth, eYear) = convertedDate(end);
        if (sMonth == eMonth && sYear == eYear) {
          return '$sDay/$eDay ${_t(monthKeys[eMonth - 1])} $eYear';
        }
        if (sYear == eYear) {
          return '$sDay ${_t(monthKeys[sMonth - 1])} $sYear / '
              '$eDay ${_t(monthKeys[eMonth - 1])} $eYear';
        }
        return '$sDay ${_t(monthKeys[sMonth - 1])} $sYear / '
            '$eDay ${_t(monthKeys[eMonth - 1])} $eYear';
      }
      final monthDayFormat = DateFormat.MMMd(widget.languageCode);
      final dayFormat = DateFormat.d(widget.languageCode);
      if (start.month == end.month && start.year == end.year) {
        final endText = monthDayFormat.format(end);
        final endDay = dayFormat.format(end);
        final startDay = dayFormat.format(start);
        return endText.replaceFirst(endDay, '$startDay/$endDay');
      }
      return '${monthDayFormat.format(start)} / '
          '${monthDayFormat.format(end)}';
    }

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            // Cabeçalho aprovado por Allyson (2026-12-10): a caligrafia
            // árabe "رؤية القمر" em dourado, centralizada no topo,
            // sozinha. Desde 2026-12-11 a imagem é um PNG de fundo
            // transparente (1417×534, proporção ~2,65:1), então o
            // azul-marinho da AppBar aparece atrás da caligrafia dourada.
            // Ela é exibida grande, como um logotipo (100 px de altura),
            // por isso a AppBar é mais alta (116 px). O botão de ajuda
            // "?" (rub el hizb) saiu do topo em 2026-12-11 e foi para a
            // aba FAQ da navegação inferior, entre Mapa e Configurações
            // (ver lib/main.dart).
            //
            // Cabeçalho que some ao rolar (Allyson, 2026-12-10): sem
            // pinned e sem floating, a AppBar rola junto com o conteúdo
            // e some quando o usuário arrasta para baixo; só reaparece
            // quando ele arrasta para cima e chega ao topo.
            toolbarHeight: 116,
            centerTitle: true,
            pinned: false,
            floating: false,
            snap: false,
            title: Image.asset(
              'assets/images/calligraphy_header.png',
              key: const Key('calligraphyHeader'),
              height: 100,
              fit: BoxFit.contain,
              // Tint preta nos temas claros; null mantém o dourado.
              color: widget.calligraphyColor,
              colorBlendMode: BlendMode.srcIn,
              semanticLabel: 'رؤية القمر — Al-Qamar Sighting',
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    _t('currentPhase'),
                    style: Theme.of(context).textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  // Lua ao centro, com o nascer à esquerda e o pôr à direita,
                  // na mesma altura. As duas colunas laterais têm altura fixa
                  // idêntica (círculo + hora + rótulo), por isso os círculos
                  // das setas ficam exatamente no mesmo nível vertical.
                  LayoutBuilder(
                    builder: (context, constraints) {
                      const sideWidth = 84.0;
                      const gapWidth = 8.0;
                      final moonSize =
                          (constraints.maxWidth - 2 * sideWidth - 2 * gapWidth)
                              .clamp(120.0, 220.0);
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          _RiseSetColumn(
                            icon: Icons.arrow_upward,
                            label: _t('moonrise'),
                            time: formatLocalTime(riseSet.riseUtc),
                          ),
                          const SizedBox(width: gapWidth),
                          MoonWidget(date: nowUtc, size: moonSize),
                          const SizedBox(width: gapWidth),
                          _RiseSetColumn(
                            icon: Icons.arrow_downward,
                            label: _t('moonset'),
                            time: formatLocalTime(riseSet.setUtc),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _t(moonPhaseNameKey(nowUtc, longitude: location.longitude)),
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(color: gold),
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    '${_t('moonAge')}: ${moonAge(nowUtc).toStringAsFixed(1)} ${_t('days')}'
                    ' • ${_t('illumination')}: '
                    '${(moonIllumination(nowUtc) * 100).toStringAsFixed(0)}%',
                    style: Theme.of(context).textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    lowercaseDeInMonthYear(
                      dateFormat.format(localNow),
                      widget.languageCode,
                    ),
                    style: Theme.of(context).textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    '${hijri.day} ${_t(hijriMonthKeys[hijri.month - 1])} '
                    '${hijri.year} AH',
                    style: Theme.of(context).textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  // Localidade: "Recife, Brasil" + botão de atualizar (GPS),
                  // logo abaixo da data Hijri (que fica abaixo da data
                  // gregoriana): data gregoriana, data Hijri, localidade.
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.place,
                          color: Theme.of(context).colorScheme.primary),
                      const SizedBox(width: 4),
                      Flexible(
                        child: TextButton(
                          onPressed: _pickLocation,
                          child: Text(
                            _locationLabel(),
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                    color: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.color),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh),
                        color: gold,
                        tooltip: _t('useGps'),
                        onPressed: _refreshFromGps,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const SizedBox(height: 4),
                  Text(
                    '${_t('approximateTimes')} — ${_locationLabel()}',
                    style: Theme.of(context).textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    _t('locationApproximateNote'),
                    style: Theme.of(context).textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _t('upcomingEvents'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Linhas de eventos: Row em vez de ListTile, para a coluna
                  // da data ter sempre a largura intrínseca do texto e a
                  // data NUNCA quebrar de linha (correção de Allyson,
                  // 2026-12-10: "8/9 de jan." quebrava entre "de" e "jan.").
                  // O título fica com o espaço restante (Expanded) e a data,
                  // com softWrap false, fica inteira numa só linha.
                  ...events.map(
                    (e) => Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            MoonWidget(date: e.date, size: 40),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _t(e.key),
                                    // Com a fonte maior (até 18 pt,
                                    // Configurações > Fonte), a data à
                                    // direita ocupa mais largura e sobra
                                    // pouco para o título: ele pode
                                    // quebrar em até 2 linhas e, se ainda
                                    // não couber, usa reticências, para a
                                    // linha nunca estourar. A data continua
                                    // com softWrap false (regra de Allyson,
                                    // 2026-12-10: \"8/9 de jan.\" não pode
                                    // quebrar).
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (e.key == 'urjoon')
                                    Text(
                                      _t('urjoonDescription'),
                                      style:
                                          Theme.of(context).textTheme.bodySmall,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            // A data fica inteira numa só linha (regra de
                            // Allyson, 2026-12-10) e, com a fonte maior
                            // (até 18 pt), encolhe o suficiente para caber
                            // em vez de estourar a linha.
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Text(
                                  e.endDate == null
                                      ? formatLocalDate(e.date)
                                      : formatLocalDateRange(
                                          e.date, e.endDate!),
                                  style: Theme.of(context).textTheme.bodyMedium,
                                  softWrap: false,
                                  textAlign: TextAlign.right,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RiseSetColumn extends StatelessWidget {
  final IconData icon;
  final String label;
  final String time;

  const _RiseSetColumn({
    required this.icon,
    required this.label,
    required this.time,
  });

  @override
  Widget build(BuildContext context) {
    final gold = Theme.of(context).colorScheme.secondary;
    // Coluna de altura fixa (64 + 8 + 30 + 42): nascer e pôr têm
    // exatamente a mesma altura, então o Row centraliza as duas
    // juntas e os círculos das setas ficam no mesmo nível vertical,
    // com as horas e os rótulos alinhados abaixo deles.
    // (30/42 em vez de 28/40: folga para as fontes 2% maiores.)
    return SizedBox(
      width: 84,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: gold, width: 1.5),
            ),
            child: Icon(icon, size: 32, color: gold),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 30,
            child: Center(
              child: Text(
                time,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(color: gold),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          SizedBox(
            height: 42,
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
