// Tela inicial, alinhada à versão web (Allyson, 2026-12-11):
// caligrafia no topo, data completa serifada dourada, data Hijri,
// local, Lua realista grande flanqueada por nascer/pôr, nome da
// fase, iluminação/idade, cartão "Datas das fases", botão de
// atualizar à direita e cartão "Local de observação".
//
// A localidade vem do estado do app (main.dart) e é persistida em
// SharedPreferences. Nascer/pôr são calculados com o motor Meeus
// (lib/services/moon_calculator.dart) em UTC e exibidos no fuso do
// local (tabela por país em lib/models/location.dart — Recife é
// UTC-3; a estimativa antiga por longitude dava UTC-2:30 e os
// horários saíam ~30 min atrasados em relação à web).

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
import '../widgets/moon_painter.dart';
import '../widgets/observation_location_card.dart';
import '../widgets/star_pattern_background.dart';

class HomeScreen extends StatefulWidget {
  final String languageCode;
  final ValueChanged<String> onLanguageChanged;
  final AppLocation location;
  final ValueChanged<AppLocation> onLocationChanged;

  /// Cor aplicada por cima do PNG dourado da caligrafia (tint com
  /// BlendMode.srcIn). Null mantém o dourado original; nos temas
  /// claros (Claro e Aqua) vem preta.
  final Color? calligraphyColor;

  /// Sistema de calendário das datas da seção "Datas das fases":
  /// Gregoriano, Hijrah ou Persa.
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

  /// Nome curto da fase como na web ("Crescente", "Lua nova").
  String _phaseName(String key) {
    switch (key) {
      case 'waxingCrescent':
        return _t('crescentPhase');
      case 'newMoon':
        return _t('newMoonPhase');
      default:
        return _t(key);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nowUtc = DateTime.now().toUtc();
    final location = widget.location;
    final localNow = utcToLocationWallClock(nowUtc, location);
    final localDate = DateTime(localNow.year, localNow.month, localNow.day);
    final accent = theme.colorScheme.primary;
    final accentBright = theme.colorScheme.tertiary;
    final dim = theme.colorScheme.onSurfaceVariant;

    final events = upcomingLunarEvents(
      nowUtc,
      longitude: location.longitude,
      countryCode: location.countryCode,
    );
    final riseSet = MoonCalculator.moonRiseSetUtc(
      localDate,
      location.latitude,
      location.longitude,
    );
    final hijri = gregorianToHijri(localDate);
    final timeFormat = DateFormat.Hm(widget.languageCode);
    final eventDateFormat = DateFormat.MMMd(widget.languageCode);

    String formatLocalTime(DateTime? utc) {
      if (utc == null) return '—';
      return timeFormat.format(utcToLocationWallClock(utc, location));
    }

    (int, int, int) convertedDate(DateTime local) {
      if (widget.calendarType == calendarHijri) {
        final h = gregorianToHijri(local);
        return (h.day, h.month, h.year);
      }
      final p = gregorianToPersian(local);
      return (p.day, p.month, p.year);
    }

    final monthKeys = widget.calendarType == calendarHijri
        ? hijriMonthKeys
        : persianMonthKeys;

    String formatLocalDate(DateTime utc) {
      final local = utcToLocationWallClock(utc, location);
      if (widget.calendarType == calendarGregorian) {
        return eventDateFormat.format(local);
      }
      final (d, m, y) = convertedDate(local);
      return '$d ${_t(monthKeys[m - 1])} $y';
    }

    String formatLocalDateRange(DateTime startUtc, DateTime endUtc) {
      final start = utcToLocationWallClock(startUtc, location);
      final end = utcToLocationWallClock(endUtc, location);
      if (widget.calendarType != calendarGregorian) {
        final (sDay, sMonth, sYear) = convertedDate(start);
        final (eDay, eMonth, eYear) = convertedDate(end);
        if (sMonth == eMonth && sYear == eYear) {
          return '$sDay/$eDay ${_t(monthKeys[eMonth - 1])} $eYear';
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

    // Data completa como na web: "sexta-feira, 11 de dezembro de 2026".
    final fullDate = lowercaseDeInMonthYear(
      DateFormat('EEEE, d MMMM yyyy', widget.languageCode).format(localNow),
      widget.languageCode,
    );
    final ageDays = moonAge(nowUtc);
    final illumination = moonIllumination(nowUtc);
    final ageText = NumberFormat('0.0', widget.languageCode).format(ageDays);

    return Scaffold(
      body: StarPatternBackground(
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              // Caligrafia centralizada, sozinha, rolando com o
              // conteúdo (some ao descer, volta no topo), como na web.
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
                color: widget.calligraphyColor,
                colorBlendMode: BlendMode.srcIn,
                semanticLabel: 'رؤية القمر — Al-Qamar Sighting',
              ),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: Divider(height: 1, color: theme.colorScheme.outline),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      fullDate,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontSize: 20.4,
                        color: accentBright,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${hijri.day} ${_t(hijriMonthKeys[hijri.month - 1])} '
                      '${hijri.year} AH',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(fontSize: 14.28, color: dim),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.place_outlined, size: 15, color: accent),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            _locationLabel(),
                            style: theme.textTheme.bodySmall
                                ?.copyWith(fontSize: 14.28, color: dim),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Lua 216px ao centro, nascer à esquerda e pôr à
                    // direita (grade 1fr auto 1fr da web).
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 86),
                            child: _RiseSetColumn(
                              icon: Icons.arrow_upward,
                              label: _t('moonrise'),
                              time: formatLocalTime(riseSet.riseUtc),
                            ),
                          ),
                        ),
                        MoonWidget(
                          date: nowUtc,
                          size: 216,
                          latitude: location.latitude,
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 86),
                            child: _RiseSetColumn(
                              icon: Icons.arrow_downward,
                              label: _t('moonset'),
                              time: formatLocalTime(riseSet.setUtc),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _phaseName(moonPhaseNameKey(
                        nowUtc,
                        longitude: location.longitude,
                        countryCode: location.countryCode,
                      )),
                      style: theme.textTheme.displaySmall?.copyWith(
                        fontSize: 30.6,
                        fontWeight: FontWeight.bold,
                        color: accentBright,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_t('illumination')} '
                      '${(illumination * 100).toStringAsFixed(0)}% · '
                      '${_t('moonAge')} $ageText ${_t('days')}',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(fontSize: 14.28, color: dim),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    // Cartão "Datas das fases": título serifado e
                    // linhas divididas, nome à esquerda e data
                    // serifada dourada à direita, como na web.
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              _t('phaseDates'),
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(fontSize: 18.36),
                            ),
                            const SizedBox(height: 8),
                            for (var i = 0; i < events.length; i++) ...[
                              if (i > 0)
                                Divider(
                                    height: 1,
                                    color: theme.colorScheme.outline),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            _t(events[i].key),
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(fontSize: 15.3),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          if (events[i].key == 'urjoon')
                                            Text(
                                              _t('urjoonDescription'),
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(color: dim),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerRight,
                                        child: Text(
                                          events[i].endDate == null
                                              ? formatLocalDate(events[i].date)
                                              : formatLocalDateRange(
                                                  events[i].date,
                                                  events[i].endDate!),
                                          style: TextStyle(
                                            fontFamily: 'serif',
                                            fontSize: 15.3,
                                            color: accentBright,
                                          ),
                                          softWrap: false,
                                          textAlign: TextAlign.right,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Botão atualizar (GPS) sozinho à direita, como na web.
                    Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: theme.colorScheme.outline),
                        ),
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          icon: Icon(Icons.refresh, size: 17, color: accent),
                          tooltip: _t('useGps'),
                          onPressed: _refreshFromGps,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ObservationLocationCard(
                      languageCode: widget.languageCode,
                      location: location,
                      onLocationChanged: widget.onLocationChanged,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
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
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: accent),
          ),
          child: Icon(icon, size: 20, color: accent),
        ),
        const SizedBox(height: 4),
        Text(
          time,
          style: TextStyle(
            fontFamily: 'serif',
            fontSize: 24.48,
            height: 1.0,
            color: theme.colorScheme.onSurface,
          ),
          textAlign: TextAlign.center,
        ),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: 12.24,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
