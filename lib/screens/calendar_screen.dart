// Calendário lunar de janeiro de 1800 a dezembro de 2200
// (Allyson, 2026-12-11): antes a navegação travava em janeiro de
// 2026 para trás; agora alcança a era Borji persa (1220–1303, de
// 1841 a 1925), a era moderna tabelada (1304–1498, até 2120) e um
// trecho da reserva aritmética dos dois lados. As setas mudam de
// mês; segurar a seta pula 10 anos, para atravessar séculos sem
// centenas de toques.
//
// Grade mensal com a Lua realista de cada dia, cada Lua dentro de um
// bloco dourado. Ao tocar num dia, abre um bottom sheet com:
// "Lua visualizada" (pequeno ✓ verde no canto do bloco),
// "Lua não visualizada" (pequeno ✗ vermelho no canto) e upload de imagem
// (câmera ou galeria). Tudo é persistido localmente.
//
// Cabeçalho igual ao da tela inicial (Allyson, 2026-12-11): a
// caligrafia "رؤية القمر" num SliverAppBar sem pinned e sem floating,
// que rola junto com o conteúdo e some quando o usuário arrasta para
// baixo, só reaparecendo quando ele arrasta para cima e chega ao topo.
// Como o mês inteiro cabe na tela, sem espaço extra no fim não haveria
// rolagem nenhuma e o cabeçalho nunca sumiria — foi o que o vídeo
// dele mostrou — por isso há um espaço no fim calculado para dar
// rolagem suficiente para o cabeçalho sumir por completo, em qualquer
// altura de tela. Entre a grade e a citação do Alcorão
// (Surah Al-Baqarah 189) há um espaço com o catálogo das principais
// fases da Lua do mês mostrado, incluindo o Urjoon Al-Qadeem
// (Allyson, 2026-12-11), e a citação fica abaixo dele, num Card do
// tema igual aos outros blocos do app. No Hijrah, o título do mês
// é só o nome do mês islâmico e o ano, sem a sigla AH (Allyson,
// 2026-12-11).
//
// Seção do ano (Allyson, 2026-12-11): as setas de ano, o rótulo
// "Ano", o campo para escrever o ano e o botão "Hoje" ficam
// escondidos por padrão e só aparecem ao tocar no título do mês
// (ex.: "Dezembro de 2026"); tocar de novo esconde. Sem texto de
// intervalo ao lado do campo.

import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../l10n/date_format.dart';
import '../l10n/strings.dart';
import '../models/calendar_type.dart';
import '../models/location.dart';
import '../models/sighting.dart';
import '../moon/moon_phase.dart';
import '../services/hijri_calendar.dart';
import '../services/persian_calendar.dart';
import '../services/sighting_store.dart';
import '../services/moon_calculator.dart';
import '../widgets/moon_painter.dart';
import '../widgets/phase_dates_card.dart';
import '../widgets/star_pattern_background.dart';

class CalendarScreen extends StatefulWidget {
  /// Primeiro e último mês gregoriano alcançável na navegação
  /// (Allyson, 2026-12-11): janeiro de 1800 a dezembro de 2200, o
  /// que cobre a era Borji persa (1220–1303), a era moderna
  /// tabelada (1304–1498) e a reserva aritmética dos dois lados,
  /// nos três tipos de calendário.
  static final DateTime minMonth = DateTime(1800, 1);
  static final DateTime maxMonth = DateTime(2200, 12);

  final String languageCode;

  /// Cor aplicada por cima do PNG dourado da caligrafia (tint com
  /// BlendMode.srcIn). Null mantém o dourado original; nos temas
  /// claros (Claro e Aqua) vem preta, para ler sobre o fundo claro
  /// (Allyson, 2026-12-11).
  final Color? calligraphyColor;

  /// Versão dos registros: muda quando os registros são substituídos
  /// por fora (ex.: importação de backup) e a tela recarrega.
  final int sightingsVersion;

  /// Sistema de calendário das datas mostradas (Allyson, 2026-12-11;
  /// grade no sistema escolhido, 2026-12-12): Gregoriano, Hijrah ou
  /// Persa. A grade é o mês do sistema escolhido — no Hijrah, os
  /// 29/30 dias lunares do mês islâmico; no Persa, os dias do mês
  /// persa, com as abreviações da semana em persa — e os registros
  /// continuam atrelados à data gregoriana absoluta de cada dia.
  final String calendarType;

  /// Ajuste "Cálculo da Hégira" (-2..2 dias, padrão 0; Allyson,
  /// 2026-12-13): desloca só a rotulagem Hijri — o mês Hijri
  /// mostrado começa esse tanto de dias gregorianos antes/depois,
  /// com os mesmos 29/30 dias, e marcas/fotos/hoje continuam na
  /// data gregoriana absoluta de cada célula.
  final int hijriOffsetDays;

  /// Mês gregoriano mostrado ao abrir (padrão: mês atual), sempre
  /// limitado ao intervalo navegável [minMonth]–[maxMonth].
  final DateTime? initialMonth;

  /// Longitude do local de observação: define o dia local das
  /// fases do catálogo do mês, como na lista "Datas das fases" da
  /// tela inicial. Sem local definido, usa-se o meridiano do fuso do aparelho.
  final double longitude;

  /// Latitude e país do local: orientação da Lua (hemisfério) e
  /// fuso horário das datas do catálogo.
  final double latitude;
  final String? countryCode;

  const CalendarScreen({
    super.key,
    required this.languageCode,
    this.calligraphyColor,
    this.sightingsVersion = 0,
    this.calendarType = calendarGregorian,
    this.hijriOffsetDays = kHijriOffsetDefault,
    this.initialMonth,
    this.longitude = 0,
    this.latitude = 0,
    this.countryCode,
  });

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  /// Ano e mês mostrados, no sistema de calendário escolhido
  /// (Allyson, 2026-12-12): no Hijrah, um mês islâmico de 29/30 dias
  /// lunares; no Persa, um mês persa; no Gregoriano, o mês
  /// gregoriano. Cada célula é convertida para a sua data
  /// gregoriana absoluta, à qual marcas e fotos ficam atreladas.
  late int _shownYear;
  late int _shownMonthNum;
  bool _yearSectionVisible = false;
  final TextEditingController _yearController = TextEditingController();
  Map<String, Sighting> _sightings = {};
  final SightingStore _store = SightingStore();
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final initial = widget.initialMonth ?? DateTime.now();
    final (y, m) = _systemMonthOf(initial);
    _shownYear = y;
    _shownMonthNum = m;
    _clampShownMonth();
    _syncYearField();
    _reload();
  }

  /// Mês (ano, mês) do sistema escolhido que contém a data
  /// gregoriana [date].
  (int, int) _systemMonthOf(DateTime date) {
    if (widget.calendarType == calendarHijri) {
      final h = gregorianToHijri(date, offsetDays: widget.hijriOffsetDays);
      return (h.year, h.month);
    }
    if (widget.calendarType == calendarPersian) {
      final p = gregorianToPersian(date);
      return (p.year, p.month);
    }
    return (date.year, date.month);
  }

  /// Primeiro e último mês navegável no sistema escolhido, como na
  /// web: os meses desse sistema inteiramente dentro do intervalo
  /// gregoriano da tela (janeiro de 1800 a dezembro de 2200).
  (int, int) get _minSystemMonth {
    final date = DateTime(
        CalendarScreen.minMonth.year, CalendarScreen.minMonth.month, 1);
    final (y, m) = _systemMonthOf(date);
    final firstDay = _systemFirstDay(y, m);
    // Se o mês do sistema começou antes do intervalo, o primeiro
    // alcançável é o mês seguinte.
    return firstDay.isBefore(date) ? _addMonths(y, m, 1) : (y, m);
  }

  (int, int) get _maxSystemMonth {
    final date = DateTime(
        CalendarScreen.maxMonth.year, CalendarScreen.maxMonth.month, 31);
    final (y, m) = _systemMonthOf(date);
    final lastDay =
        _systemFirstDay(y, m).add(Duration(days: _systemMonthLength(y, m) - 1));
    return lastDay.isAfter(date) ? _addMonths(y, m, -1) : (y, m);
  }

  static (int, int) _addMonths(int year, int month, int delta) {
    final total = year * 12 + (month - 1) + delta;
    return (total ~/ 12, total % 12 + 1);
  }

  DateTime _systemFirstDay(int year, int month) {
    final DateTime utc;
    if (widget.calendarType == calendarHijri) {
      utc = hijriMonthStart(year, month, offsetDays: widget.hijriOffsetDays);
    } else if (widget.calendarType == calendarPersian) {
      utc = persianToGregorian(year, month, 1);
    } else {
      return DateTime(year, month, 1);
    }
    return DateTime(utc.year, utc.month, utc.day);
  }

  int _systemMonthLength(int year, int month) {
    if (widget.calendarType == calendarHijri) {
      return hijriMonthLength(year, month);
    }
    if (widget.calendarType == calendarPersian) {
      return persianMonthLength(year, month);
    }
    return DateTime(year, month + 1, 0).day;
  }

  static int _compareMonth((int, int) a, (int, int) b) =>
      a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2);

  /// Limita o mês mostrado ao intervalo navegável do sistema.
  void _clampShownMonth() {
    final shown = (_shownYear, _shownMonthNum);
    if (_compareMonth(shown, _minSystemMonth) < 0) {
      final min = _minSystemMonth;
      _shownYear = min.$1;
      _shownMonthNum = min.$2;
    } else if (_compareMonth(shown, _maxSystemMonth) > 0) {
      final max = _maxSystemMonth;
      _shownYear = max.$1;
      _shownMonthNum = max.$2;
    }
  }

  /// Data gregoriana do dia 1 do mês mostrado.
  DateTime get _shownMonthFirstDay =>
      _systemFirstDay(_shownYear, _shownMonthNum);

  /// Quantidade de dias do mês mostrado, no sistema escolhido:
  /// 29/30 no Hijrah, 31/30/29 (29–32 na era Borji) no Persa.
  int get _shownMonthLength => _systemMonthLength(_shownYear, _shownMonthNum);

  @override
  void didUpdateWidget(CalendarScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sightingsVersion != widget.sightingsVersion) {
      _reload();
    }
    if (oldWidget.calendarType != widget.calendarType ||
        oldWidget.hijriOffsetDays != widget.hijriOffsetDays) {
      // Mantém o mesmo período absoluto: o novo sistema (ou o novo
      // ajuste da Hégira) mostra o mês dele que contém o primeiro
      // dia do mês antes mostrado. O primeiro dia é calculado com o
      // tipo e o ajuste antigos, por isso a conversão é feita aqui
      // e não em _shownMonthFirstDay (que já usaria os novos).
      final DateTime firstDay;
      if (oldWidget.calendarType == calendarHijri) {
        final utc = hijriMonthStart(
          _shownYear,
          _shownMonthNum,
          offsetDays: oldWidget.hijriOffsetDays,
        );
        firstDay = DateTime(utc.year, utc.month, utc.day);
      } else if (oldWidget.calendarType == calendarPersian) {
        final utc = persianToGregorian(_shownYear, _shownMonthNum, 1);
        firstDay = DateTime(utc.year, utc.month, utc.day);
      } else {
        firstDay = DateTime(_shownYear, _shownMonthNum, 1);
      }
      final (y, m) = _systemMonthOf(firstDay);
      _shownYear = y;
      _shownMonthNum = m;
      _clampShownMonth();
      _syncYearField();
    }
  }

  @override
  void dispose() {
    _yearController.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final all = await _store.loadAll();
    if (mounted) {
      setState(() {
        _sightings = {for (final s in all) s.dayKey: s};
      });
    }
  }

  String _t(String key) => t(key, widget.languageCode);

  /// Data do dia no sistema de calendário escolhido, como (dia, mês,
  /// ano): Hijri no Hijrah, Jalali no Persa.
  (int, int, int) _convertedDate(DateTime day) {
    if (widget.calendarType == calendarHijri) {
      final h = gregorianToHijri(day, offsetDays: widget.hijriOffsetDays);
      return (h.day, h.month, h.year);
    }
    final p = gregorianToPersian(day);
    return (p.day, p.month, p.year);
  }

  /// Nome do mês mostrado no topo, no sistema escolhido: o mês
  /// gregoriano no Gregoriano, o mês islâmico (sem AH) no Hijrah e
  /// o mês persa no Persa, sempre um mês só — a grade é a desse mês.
  String _monthLabel() {
    if (widget.calendarType == calendarGregorian) {
      // "Dezembro de 2026" / "Diciembre de 2026": em português e
      // espanhol o "de" fica minúsculo (Allyson, 2026-12-11).
      return monthYearLabel(
          DateTime(_shownYear, _shownMonthNum), widget.languageCode);
    }
    final monthKeys = widget.calendarType == calendarHijri
        ? hijriMonthKeys
        : persianMonthKeys;
    return '${_t(monthKeys[_shownMonthNum - 1])} $_shownYear';
  }

  /// Data do dia no bottom sheet, no sistema escolhido.
  String _formatDay(DateTime day) {
    if (widget.calendarType == calendarGregorian) {
      return lowercaseDeInMonthYear(
        DateFormat.yMMMMd(widget.languageCode).format(day),
        widget.languageCode,
      );
    }
    final monthKeys = widget.calendarType == calendarHijri
        ? hijriMonthKeys
        : persianMonthKeys;
    final (d, m, y) = _convertedDate(day);
    return '$d ${_t(monthKeys[m - 1])} $y';
  }

  /// Data de uma fase do catálogo do mês, no sistema escolhido e
  /// no dia local do local de observação, só a data, sem horário e
  /// sem dia da semana — mesmo formato da lista "Datas das fases"
  /// da tela inicial.
  String _formatPhaseDate(DateTime utc) {
    final local = utcToLocalWallClock(utc, widget.longitude,
        countryCode: widget.countryCode);
    if (widget.calendarType == calendarGregorian) {
      return DateFormat.MMMd(widget.languageCode).format(local);
    }
    final monthKeys = widget.calendarType == calendarHijri
        ? hijriMonthKeys
        : persianMonthKeys;
    final (d, m, _) = _convertedDate(local);
    // Sem ano, como na web ("8 Rajab").
    return '$d ${_t(monthKeys[m - 1])}';
  }

  /// Intervalo de dois dias de uma fase do catálogo (Crescente e
  /// Urjoon), como na web: "9/10 de dez.", "27/28 Rajab", sem ano,
  /// cruzando mês ou ano quando preciso.
  String _formatPhaseDateRange(DateTime startUtc, DateTime endUtc) {
    final start = utcToLocalWallClock(startUtc, widget.longitude,
        countryCode: widget.countryCode);
    final end = utcToLocalWallClock(endUtc, widget.longitude,
        countryCode: widget.countryCode);
    if (widget.calendarType != calendarGregorian) {
      final monthKeys = widget.calendarType == calendarHijri
          ? hijriMonthKeys
          : persianMonthKeys;
      final (sDay, sMonth, sYear) = _convertedDate(start);
      final (eDay, eMonth, eYear) = _convertedDate(end);
      if (sMonth == eMonth && sYear == eYear) {
        return '$sDay/$eDay ${_t(monthKeys[eMonth - 1])}';
      }
      return '$sDay ${_t(monthKeys[sMonth - 1])} / '
          '$eDay ${_t(monthKeys[eMonth - 1])}';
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

  /// Catálogo das principais fases da Lua do mês mostrado
  /// (Allyson, 2026-12-11), entre a grade e a citação do Alcorão:
  /// um Card do tema, como os outros blocos do app, com uma linha
  /// por fase — Lua da fase, nome traduzido e data no sistema
  /// escolhido — incluindo o Urjoon Al-Qadeem.
  Widget _phaseCatalog(BuildContext context, List<LunarEvent> events) {
    // Mesmo cartão "Datas das fases" da tela inicial e da web, com
    // o mês exibido à direita do título, disco lunar de 36px por
    // linha e sem descrição do Urjoon (Allyson, 2026-12-11).
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: PhaseDatesCard(
        key: const Key('calendarPhaseCatalog'),
        title: _t('phaseDates'),
        monthLabel: _monthLabel(),
        catalog: true,
        rows: [
          for (final event in events)
            PhaseDateRowData(
              rowKey: Key(
                  'calendarPhase-${event.key}-${event.date.toIso8601String()}'),
              label: _t(event.key),
              // No catálogo o "Crescente (avistamento)" quebra em
              // duas linhas, como na web; os demais nomes ficam
              // numa linha, encolhendo se preciso.
              allowLabelWrap: event.key == 'crescentSighting',
              date: event.endDate == null
                  ? _formatPhaseDate(event.date)
                  : _formatPhaseDateRange(event.date, event.endDate!),
              leading: MoonWidget(
                date: event.date,
                size: 40,
                latitude: widget.latitude,
                rim: false,
              ),
            ),
        ],
      ),
    );
  }

  bool get _canGoBack =>
      _compareMonth((_shownYear, _shownMonthNum), _minSystemMonth) > 0;

  bool get _canGoForward =>
      _compareMonth((_shownYear, _shownMonthNum), _maxSystemMonth) < 0;

  void _moveMonths(int delta) {
    setState(() {
      final (y, m) = _addMonths(_shownYear, _shownMonthNum, delta);
      _shownYear = y;
      _shownMonthNum = m;
      _clampShownMonth();
      _syncYearField();
    });
  }

  void _previousMonth() {
    if (_canGoBack) _moveMonths(-1);
  }

  void _nextMonth() {
    if (_canGoForward) _moveMonths(1);
  }

  /// Segurar a seta pula 10 anos no sistema escolhido (Allyson,
  /// 2026-12-11): com o intervalo de 1800 a 2200, mudar só de mês
  /// em mês levaria centenas de toques para atravessar os séculos.
  void _jumpYears(int years) => _moveMonths(years * 12);

  /// Ano mostrado no campo da seção do ano, no sistema escolhido.
  int get _displayYear => _shownYear;

  /// Mantém o campo do ano igual ao ano mostrado, com o cursor no
  /// fim. Chamado a cada navegação; digitar não chama isto, então
  /// não atrapalha quem está escrevendo.
  void _syncYearField() {
    final text = '$_displayYear';
    if (_yearController.text != text) {
      _yearController.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
  }

  /// Vai para o ano [year] no sistema escolhido, mantendo o mês
  /// atual desse sistema e respeitando o intervalo navegável: ano
  /// fora do intervalo cai na ponta mais próxima, sem texto de
  /// intervalo na tela.
  void _goToYear(int year) {
    setState(() {
      _shownYear = year;
      _clampShownMonth();
      _syncYearField();
    });
  }

  /// Campo do ano: com 4 dígitos escritos, já navega; enviar com
  /// menos dígitos também navega, e campo vazio ou inválido volta
  /// para o ano mostrado.
  void _onYearChanged(String value) {
    if (value.length == 4) {
      final year = int.tryParse(value);
      if (year != null) _goToYear(year);
    }
  }

  void _onYearSubmitted(String value) {
    final year = int.tryParse(value);
    if (year == null) {
      _syncYearField();
    } else {
      _goToYear(year);
    }
  }

  /// Botão "Hoje" da seção do ano: volta ao mês atual.
  void _goToToday() {
    setState(() {
      final (y, m) = _systemMonthOf(DateTime.now());
      _shownYear = y;
      _shownMonthNum = m;
      _clampShownMonth();
      _syncYearField();
    });
  }

  /// Tocar no título do mês mostra/esconde a seção do ano
  /// (Allyson, 2026-12-11).
  void _toggleYearSection() {
    setState(() {
      _yearSectionVisible = !_yearSectionVisible;
      if (_yearSectionVisible) _syncYearField();
    });
  }

  Future<void> _markDay(DateTime day, bool seen) async {
    final existing = _sightings[_dayKey(day)];
    await _store.upsert(
      Sighting(
        date: day,
        seen: seen,
        photoPath: existing?.photoPath,
        latitude: existing?.latitude,
        longitude: existing?.longitude,
      ),
    );
    await _reload();
  }

  Future<void> _removeMark(DateTime day) async {
    await _store.removeForDay(day);
    await _reload();
  }

  Future<void> _pickPhoto(DateTime day, ImageSource source) async {
    final picked = await _picker.pickImage(source: source);
    if (picked == null) return;
    final existing = _sightings[_dayKey(day)];
    await _store.upsert(
      Sighting(
        date: day,
        // Sem marcação prévia, o upload conta como visualizada.
        seen: existing?.seen ?? true,
        photoPath: picked.path,
        latitude: existing?.latitude,
        longitude: existing?.longitude,
      ),
    );
    await _reload();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_t('photoSaved'))),
      );
    }
  }

  String _dayKey(DateTime day) => '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  void _openDaySheet(DateTime day) {
    final sighting = _sightings[_dayKey(day)];
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final riseSet =
        MoonCalculator.moonRiseSetUtc(day, widget.latitude, widget.longitude);
    final timeFormat = DateFormat.Hm(widget.languageCode);
    String fmt(DateTime? utc) => utc == null
        ? '—'
        : timeFormat.format(utcToLocalWallClock(utc, widget.longitude,
            countryCode: widget.countryCode));
    final phaseKey = moonPhaseNameKey(day.toUtc(),
        longitude: widget.longitude, countryCode: widget.countryCode);
    final phaseName = phaseKey == 'waxingCrescent'
        ? _t('crescentPhase')
        : phaseKey == 'newMoon'
            ? _t('newMoonPhase')
            : _t(phaseKey);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: scheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _formatDay(day),
                          style: theme.textTheme.titleLarge
                              ?.copyWith(fontSize: 20.4),
                        ),
                        Text(
                          _t('sightingOptions'),
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: scheme.outline),
                    ),
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      icon: Icon(Icons.close, size: 18, color: scheme.primary),
                      tooltip: _t('close'),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Center(
                child:
                    MoonWidget(date: day, size: 118, latitude: widget.latitude),
              ),
              const SizedBox(height: 8),
              Text(
                phaseName,
                style: theme.textTheme.titleLarge?.copyWith(fontSize: 20.4),
                textAlign: TextAlign.center,
              ),
              Text(
                '${_t('illumination')} '
                '${(moonIllumination(day.toUtc()) * 100).toStringAsFixed(0)}% · '
                '${_t('moonrise')} ${fmt(riseSet.riseUtc)} · '
                '${_t('moonset')} ${fmt(riseSet.setUtc)}',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              // Botões de marcação (Allyson, 2026-12-13): ícone e
              // texto centrados como um grupo nos dois botões. O
              // padding horizontal mantém o ícone inteiro dentro do
              // botão quando o rótulo quebra em duas linhas (ex.:
              // "Lua não visualizada" — sem ele, o padding só
              // vertical deixava o ícone cortado na borda esquerda)
              // e o textAlign.center centra cada linha do rótulo
              // quebrado, em qualquer idioma (RTL incluído), fonte
              // (12–18) e estado selecionado. Tamanho, cores e
              // comportamento dos botões não mudam.
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        side: BorderSide(
                            color: sighting?.seen == true
                                ? const Color(0xFF10B981)
                                : scheme.outline),
                        backgroundColor: sighting?.seen == true
                            ? const Color(0xFF10B981).withOpacity(0.15)
                            : null,
                        foregroundColor: scheme.onSurface,
                      ),
                      icon: const Icon(Icons.visibility_outlined, size: 19),
                      label:
                          Text(_t('moonSighted'), textAlign: TextAlign.center),
                      onPressed: () {
                        Navigator.of(context).pop();
                        _markDay(day, true);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        side: BorderSide(
                            color: sighting?.seen == false
                                ? const Color(0xFFD4704F)
                                : scheme.outline),
                        backgroundColor: sighting?.seen == false
                            ? const Color(0xFFB0492F).withOpacity(0.15)
                            : null,
                        foregroundColor: scheme.onSurface,
                      ),
                      icon: const Icon(Icons.visibility_off_outlined, size: 19),
                      label: Text(_t('moonNotSighted'),
                          textAlign: TextAlign.center),
                      onPressed: () {
                        Navigator.of(context).pop();
                        _markDay(day, false);
                      },
                    ),
                  ),
                ],
              ),
              if (sighting != null) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: Text(_t('removeMark')),
                  onPressed: () {
                    Navigator.of(context).pop();
                    _removeMark(day);
                  },
                ),
              ],
              const SizedBox(height: 12),
              if (sighting?.photoPath != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(
                    File(sighting!.photoPath!),
                    height: 256,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: scheme.primary,
                        foregroundColor: scheme.onPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.photo_camera_outlined, size: 19),
                      label: Text(_t('takePhoto')),
                      onPressed: () {
                        Navigator.of(context).pop();
                        _pickPhoto(day, ImageSource.camera);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        side: BorderSide(color: scheme.outline),
                        foregroundColor: scheme.onSurface,
                      ),
                      icon: const Icon(Icons.photo_library_outlined, size: 19),
                      label: Text(_t('fromGallery')),
                      onPressed: () {
                        Navigator.of(context).pop();
                        _pickPhoto(day, ImageSource.gallery);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gold = Theme.of(context).colorScheme.secondary;
    final monthLabel = _monthLabel();
    final firstDay = _shownMonthFirstDay;
    final daysInMonth = _shownMonthLength;
    // Primeiro dia da semana: sábado no calendário persa (a semana
    // persa começa no sábado, شنبه), segunda nos demais, como a
    // grade sempre foi.
    final firstWeekday = widget.calendarType == calendarPersian
        ? DateTime.saturday
        : DateTime.monday;
    final leadingBlanks = (firstDay.weekday - firstWeekday) % 7;
    final weekdayLabels = _weekdayLabels();
    // Fases do mês mostrado para o catálogo entre a grade e a
    // citação, ancoradas no primeiro dia gregoriano do mês do
    // sistema escolhido, no dia local do local de observação.
    final phaseEvents = lunarEventsInMonth(firstDay,
        longitude: widget.longitude, countryCode: widget.countryCode);

    // Altura do conteúdo abaixo do cabeçalho, estimada a partir da
    // largura da tela (a altura das células da grade depende dela):
    // navegação do mês (48 + 8 de padding) + dias da semana (~24) +
    // grade (fileiras × altura da célula + espaçamentos + 24 de padding) +
    // catálogo de fases (título + uma linha por fase).
    double contentBelowHeader(double width) {
      final gridWidth = width - 24; // padding do SliverPadding
      final cellWidth = (gridWidth - 6 * 6) / 7;
      final cellHeight = cellWidth / 0.62;
      final rows = ((leadingBlanks + daysInMonth) / 7).ceil();
      final gridHeight = rows * cellHeight + (rows - 1) * 6 + 24;
      // Catálogo: padding (4 + 16) + cartão (16 + título ~29 + 8 +
      // linhas de 56, disco de 36 + padding de 20, + divisores +
      // 16), sem descrição do Urjoon, como na web.
      final catalogHeight = 20 +
          16 +
          29 +
          8 +
          phaseEvents.length * 56 +
          (phaseEvents.isEmpty ? 0 : phaseEvents.length - 1) +
          16;
      // Com a seção do ano aberta, ela soma a própria altura
      // (~56) acima dos dias da semana.
      return 56 +
          (_yearSectionVisible ? 56 : 0) +
          24 +
          gridHeight +
          catalogHeight;
    }

    return Scaffold(
      body: StarPatternBackground(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Espaço extra no fim (Allyson, 2026-12-11): o mês inteiro
            // cabe na tela, então sem ele não haveria rolagem nenhuma e
            // o cabeçalho nunca sumiria — foi o que o vídeo dele
            // mostrou. O espaço garante rolagem suficiente para o
            // cabeçalho (116 px) sumir por completo, em qualquer altura
            // de tela; os 24 px a mais são folga para a estimativa.
            final bottomSpace = (constraints.maxHeight -
                        contentBelowHeader(constraints.maxWidth))
                    .clamp(0.0, double.infinity) +
                24;
            return CustomScrollView(
              // Pré-constrói o que está logo abaixo da dobra
              // (catálogo) para a rolagem não travar construindo
              // no meio do gesto.
              cacheExtent: 600,
              slivers: [
                SliverAppBar(
                  // Mesmo cabeçalho da tela inicial: caligrafia árabe
                  // "رؤية القمر" em dourado, centralizada no topo,
                  // sozinha, com 100 px de altura e AppBar de 116 px.
                  // Sem pinned e sem floating, ela rola junto com o
                  // conteúdo e some ao arrastar para baixo; só
                  // reaparece ao arrastar para cima e chegar ao topo.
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
                  bottom: PreferredSize(
                    preferredSize: const Size.fromHeight(1),
                    child: Divider(
                        height: 1,
                        color: Theme.of(context).colorScheme.outline),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Toque muda de mês; segurar pula 10 anos.
                            GestureDetector(
                              onLongPress:
                                  _canGoBack ? () => _jumpYears(-10) : null,
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .outline),
                                ),
                                child: IconButton(
                                  padding: EdgeInsets.zero,
                                  icon:
                                      const Icon(Icons.chevron_left, size: 20),
                                  color: Theme.of(context).colorScheme.primary,
                                  onPressed: _canGoBack ? _previousMonth : null,
                                ),
                              ),
                            ),
                            // O rótulo do mês pode ser longo no Hijrah e
                            // no Persa ("Jumada al-Akhirah 1447 – Rajab
                            // 1448"): ele ocupa o espaço entre as setas
                            // e quebra em até 2 linhas, em vez de
                            // estourar a linha.
                            Expanded(
                              // Tocar na data (título do mês) mostra a
                              // seção do ano; tocar de novo esconde
                              // (Allyson, 2026-12-11).
                              child: GestureDetector(
                                key: const Key('calendarMonthTitle'),
                                behavior: HitTestBehavior.opaque,
                                onTap: _toggleYearSection,
                                child: Text(
                                  monthLabel,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(fontSize: 20.4),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                ),
                              ),
                            ),
                            GestureDetector(
                              onLongPress:
                                  _canGoForward ? () => _jumpYears(10) : null,
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .outline),
                                ),
                                child: IconButton(
                                  padding: EdgeInsets.zero,
                                  icon:
                                      const Icon(Icons.chevron_right, size: 20),
                                  color: Theme.of(context).colorScheme.primary,
                                  onPressed: _canGoForward ? _nextMonth : null,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Seção do ano (Allyson, 2026-12-11): escondida
                      // por padrão; só aparece ao tocar no título do
                      // mês. Setas mudam de ano, o campo aceita o ano
                      // escrito no sistema escolhido e "Hoje" volta
                      // ao mês atual. Sem texto de intervalo.
                      if (_yearSectionVisible)
                        Padding(
                          key: const Key('calendarYearSection'),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                IconButton(
                                  key: const Key('calendarYearBack'),
                                  icon: const Icon(
                                      Icons.keyboard_double_arrow_left),
                                  color: gold,
                                  visualDensity: VisualDensity.compact,
                                  onPressed: _canGoBack
                                      ? () => _goToYear(_displayYear - 1)
                                      : null,
                                ),
                                Flexible(
                                  child: Text(
                                    _t('year'),
                                    style:
                                        Theme.of(context).textTheme.bodyMedium,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SizedBox(
                                  width: 76,
                                  child: TextField(
                                    key: const Key('calendarYearField'),
                                    controller: _yearController,
                                    keyboardType: TextInputType.number,
                                    textAlign: TextAlign.center,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(4),
                                    ],
                                    decoration: InputDecoration(
                                      isDense: true,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 8),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    onChanged: _onYearChanged,
                                    onSubmitted: _onYearSubmitted,
                                  ),
                                ),
                                IconButton(
                                  key: const Key('calendarYearForward'),
                                  icon: const Icon(
                                      Icons.keyboard_double_arrow_right),
                                  color: gold,
                                  visualDensity: VisualDensity.compact,
                                  onPressed: _canGoForward
                                      ? () => _goToYear(_displayYear + 1)
                                      : null,
                                ),
                                Flexible(
                                  child: TextButton(
                                    key: const Key('calendarTodayButton'),
                                    onPressed: _goToToday,
                                    child: Text(
                                      _t('today'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      Row(
                        children: weekdayLabels
                            .map(
                              (label) => Expanded(
                                child: Center(
                                  child: Text(
                                    label,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          fontSize: 13.26,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 4),
                    ],
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(2, 12, 2, 12),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      mainAxisSpacing: 6,
                      crossAxisSpacing: 6,
                      // Blocos maiores para a Lua caber melhor
                      // (Allyson, 2026-12-12): espaçamento menor e
                      // blocos mais altos, número do dia no topo e
                      // a Lua realista centrada abaixo dele.
                      childAspectRatio: 0.62,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        if (index < leadingBlanks) {
                          return const SizedBox.shrink();
                        }
                        final dayNumber = index - leadingBlanks + 1;
                        // Data gregoriana absoluta da célula: marcas
                        // e fotos ficam atreladas a ela em qualquer
                        // sistema de calendário.
                        final day = DateTime(firstDay.year, firstDay.month,
                            firstDay.day + dayNumber - 1);
                        final sighting = _sightings[_dayKey(day)];
                        final isToday = _dayKey(day) == _dayKey(DateTime.now());
                        // Cada célula na sua camada: rolar compõe as
                        // células prontas sem repintar Lua, anel e
                        // sombras a cada quadro.
                        return RepaintBoundary(
                          child: GestureDetector(
                            onTap: () => _openDaySheet(day),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                // Formatação da web (Allyson, 2026-12-13):
                                // Lua menor, cerca de 72% da largura da
                                // célula, com respiro claro dos dois
                                // lados, em vez de quase encostar nas
                                // bordas como estava no app.
                                final moonSize = (constraints.maxWidth * 0.72)
                                    .clamp(26.0, 40.0);
                                final scheme = Theme.of(context).colorScheme;
                                return Container(
                                  decoration: BoxDecoration(
                                    // Hoje como na web: só contorno e
                                    // brilho dourados, sem preenchimento.
                                    color: scheme.surface,
                                    border: Border.all(
                                      color: isToday
                                          ? scheme.tertiary
                                          : scheme.primary.withOpacity(0.55),
                                      width: isToday ? 2 : 1,
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.18),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                      if (isToday)
                                        BoxShadow(
                                          color:
                                              scheme.primary.withOpacity(0.45),
                                          blurRadius: 10,
                                        ),
                                    ],
                                  ),
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.start,
                                        children: [
                                          const SizedBox(height: 6),
                                          Text(
                                            '$dayNumber',
                                            // Altura de linha 1.0: o número do dia
                                            // é uma só linha e a altura de linha
                                            // padrão (~20 px na fonte de teste)
                                            // fazia a coluna do bloco estourar
                                            // 1,4 px para fora da célula.
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(
                                                  height: 1.0,
                                                  fontSize: 13.26,
                                                  fontWeight: isToday
                                                      ? FontWeight.bold
                                                      : FontWeight.normal,
                                                  color: isToday
                                                      ? scheme.tertiary
                                                      : scheme.onSurfaceVariant,
                                                ),
                                          ),
                                          // Lua realista (foto da web),
                                          // centrada no espaço abaixo do
                                          // número, com respiro equilibrado
                                          // em cima e embaixo, como na web
                                          // (Allyson, 2026-12-13), e sem o
                                          // envólucro dourado.
                                          Expanded(
                                            child: Center(
                                              child: MoonWidget(
                                                date: day,
                                                size: moonSize,
                                                latitude: widget.latitude,
                                                rim: false,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      // Miniatura da foto, se houver, sem cobrir a Lua.
                                      if (sighting?.photoPath != null)
                                        PositionedDirectional(
                                          start: 4,
                                          bottom: 4,
                                          child: Container(
                                            width: 6,
                                            height: 6,
                                            decoration: BoxDecoration(
                                              color: scheme.primary,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        ),
                                      // Sinal pequeno no canto, sem atrapalhar a Lua.
                                      if (sighting != null)
                                        PositionedDirectional(
                                          end: 2,
                                          top: 2,
                                          child: Container(
                                            width: 16,
                                            height: 16,
                                            decoration: BoxDecoration(
                                              color: sighting.seen
                                                  ? const Color(0xFF059669)
                                                  : const Color(0xFFB0492F),
                                              shape: BoxShape.circle,
                                            ),
                                            // ✓ verde = visualizada,
                                            // ✗ vermelho = não visualizada
                                            // (Allyson, 2026-12-13; antes
                                            // eram + e −). Ícones vetoriais,
                                            // não emoji.
                                            child: Icon(
                                              sighting.seen
                                                  ? Icons.check
                                                  : Icons.close,
                                              size: 11,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                        );
                      },
                      childCount: leadingBlanks + daysInMonth,
                    ),
                  ),
                ),
                // Catálogo das principais fases da Lua do mês
                // mostrado (Allyson, 2026-12-11), abaixo da grade do
                // calendário, incluindo o Urjoon Al-Qadeem.
                SliverToBoxAdapter(
                  child: RepaintBoundary(
                    child: _phaseCatalog(context, phaseEvents),
                  ),
                ),
                // Espaço no fim para a rolagem esconder o cabeçalho.
                // A citação do Alcorão que ficava aqui foi para a
                // parte de baixo do Início (Allyson, 2026-12-11).
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: bottomSpace.clamp(160.0, double.infinity),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  List<String> _weekdayLabels() {
    // Iniciais dos dias da semana (segunda a domingo) por idioma
    // da interface, como sempre foi e como na web — inclusive no
    // calendário persa (correção de Allyson, 2026-12-12: sem
    // abreviações fixas em persa).
    const labels = {
      'pt': ['S', 'T', 'Q', 'Q', 'S', 'S', 'D'],
      'es': ['L', 'M', 'X', 'J', 'V', 'S', 'D'],
      'it': ['L', 'M', 'M', 'G', 'V', 'S', 'D'],
      'en': ['M', 'T', 'W', 'T', 'F', 'S', 'S'],
      'fr': ['L', 'M', 'M', 'J', 'V', 'S', 'D'],
      'de': ['M', 'D', 'M', 'D', 'F', 'S', 'S'],
      'ar': ['ا', 'ث', 'أ', 'خ', 'ج', 'س', 'ح'],
      'fa': ['د', 'س', 'چ', 'پ', 'ج', 'ش', 'ی'],
    };
    final week = labels[widget.languageCode] ?? labels['pt']!;
    if (widget.calendarType == calendarPersian) {
      // A grade persa começa no sábado; gira os rótulos do idioma
      // para o sábado ficar na primeira coluna.
      return [...week.sublist(5), ...week.sublist(0, 5)];
    }
    return week;
  }
}
