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
import '../widgets/moon_painter.dart';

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

  /// Sistema de calendário das datas mostradas (Allyson, 2026-12-11):
  /// Gregoriano, Hijrah ou Persa. Muda o número de cada dia, o nome
  /// do mês e a data do dia no bottom sheet; a grade continua sendo
  /// do mês gregoriano e os registros continuam atrelados à data
  /// gregoriana do dia.
  final String calendarType;

  /// Mês gregoriano mostrado ao abrir (padrão: mês atual), sempre
  /// limitado ao intervalo navegável [minMonth]–[maxMonth].
  final DateTime? initialMonth;

  /// Longitude do local de observação: define o dia local das
  /// fases do catálogo do mês, como na lista "Datas das fases" da
  /// tela inicial. O padrão é Recife, como no resto do app.
  final double longitude;

  const CalendarScreen({
    super.key,
    required this.languageCode,
    this.calligraphyColor,
    this.sightingsVersion = 0,
    this.calendarType = calendarGregorian,
    this.initialMonth,
    this.longitude = defaultLongitude,
  });

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _shownMonth;
  bool _yearSectionVisible = false;
  final TextEditingController _yearController = TextEditingController();
  Map<String, Sighting> _sightings = {};
  final SightingStore _store = SightingStore();
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final initial = widget.initialMonth ?? DateTime.now();
    _shownMonth = _clampMonth(DateTime(initial.year, initial.month));
    _syncYearField();
    _reload();
  }

  /// Limita um mês ao intervalo navegável da tela.
  DateTime _clampMonth(DateTime month) {
    if (month.isBefore(CalendarScreen.minMonth)) {
      return CalendarScreen.minMonth;
    }
    if (month.isAfter(CalendarScreen.maxMonth)) {
      return CalendarScreen.maxMonth;
    }
    return month;
  }

  @override
  void didUpdateWidget(CalendarScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sightingsVersion != widget.sightingsVersion) {
      _reload();
    }
    if (oldWidget.calendarType != widget.calendarType) {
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
      final h = gregorianToHijri(day);
      return (h.day, h.month, h.year);
    }
    final p = gregorianToPersian(day);
    return (p.day, p.month, p.year);
  }

  /// Número do dia mostrado no bloco, no sistema escolhido
  /// (Allyson, 2026-12-11): o dia gregoriano no Gregoriano, o dia
  /// Hijri no Hijrah e o dia Jalali no Persa.
  int _displayDayNumber(DateTime day) {
    if (widget.calendarType == calendarGregorian) return day.day;
    return _convertedDate(day).$1;
  }

  /// Nome do mês mostrado no topo, no sistema escolhido. No
  /// Gregoriano é o mês gregoriano; no Hijrah e no Persa, o mês (ou
  /// os dois meses, quando o mês gregoriano mostrado cruza dois
  /// meses do outro calendário) com o ano.
  String _monthLabel() {
    if (widget.calendarType == calendarGregorian) {
      // "Dezembro de 2026" / "Diciembre de 2026": em português e
      // espanhol o "de" fica minúsculo (Allyson, 2026-12-11).
      return monthYearLabel(_shownMonth, widget.languageCode);
    }
    final monthKeys = widget.calendarType == calendarHijri
        ? hijriMonthKeys
        : persianMonthKeys;
    final first = DateTime(_shownMonth.year, _shownMonth.month, 1);
    final last = DateTime(_shownMonth.year, _shownMonth.month + 1, 0);
    // O dia não entra no rótulo, só mês e ano.
    final (_, firstMonth, firstYear) = _convertedDate(first);
    final (_, lastMonth, lastYear) = _convertedDate(last);
    final firstName = _t(monthKeys[firstMonth - 1]);
    final lastName = _t(monthKeys[lastMonth - 1]);
    if (firstMonth == lastMonth && firstYear == lastYear) {
      return '$firstName $firstYear';
    }
    if (firstYear == lastYear) {
      return '$firstName – $lastName $firstYear';
    }
    return '$firstName $firstYear – $lastName $lastYear';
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
    final local = utcToLocalWallClock(utc, widget.longitude);
    if (widget.calendarType == calendarGregorian) {
      return DateFormat.MMMd(widget.languageCode).format(local);
    }
    final monthKeys = widget.calendarType == calendarHijri
        ? hijriMonthKeys
        : persianMonthKeys;
    final (d, m, y) = _convertedDate(local);
    return '$d ${_t(monthKeys[m - 1])} $y';
  }

  /// Intervalo de dois dias de uma fase do catálogo (Crescente e
  /// Urjoon), no mesmo formato da tela inicial: "9/10 de dez.",
  /// "27/28 Rajab 1448", cruzando mês ou ano quando preciso.
  String _formatPhaseDateRange(DateTime startUtc, DateTime endUtc) {
    final start = utcToLocalWallClock(startUtc, widget.longitude);
    final end = utcToLocalWallClock(endUtc, widget.longitude);
    if (widget.calendarType != calendarGregorian) {
      final monthKeys = widget.calendarType == calendarHijri
          ? hijriMonthKeys
          : persianMonthKeys;
      final (sDay, sMonth, sYear) = _convertedDate(start);
      final (eDay, eMonth, eYear) = _convertedDate(end);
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

  /// Catálogo das principais fases da Lua do mês mostrado
  /// (Allyson, 2026-12-11), entre a grade e a citação do Alcorão:
  /// um Card do tema, como os outros blocos do app, com uma linha
  /// por fase — Lua da fase, nome traduzido e data no sistema
  /// escolhido — incluindo o Urjoon Al-Qadeem.
  Widget _phaseCatalog(BuildContext context, List<LunarEvent> events) {
    final gold = Theme.of(context).colorScheme.secondary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
      child: Card(
        key: const Key('calendarPhaseCatalog'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _t('monthMoonPhases'),
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(color: gold),
              ),
              const SizedBox(height: 8),
              for (var i = 0; i < events.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                Padding(
                  key: Key(
                      'calendarPhase-${events[i].key}-${events[i].date.toIso8601String()}'),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      MoonWidget(date: events[i].date, size: 40),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _t(events[i].key),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (events[i].key == 'urjoon')
                              Text(
                                _t('urjoonDescription'),
                                style: Theme.of(context).textTheme.bodySmall,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            events[i].endDate == null
                                ? _formatPhaseDate(events[i].date)
                                : _formatPhaseDateRange(
                                    events[i].date, events[i].endDate!),
                            style: Theme.of(context).textTheme.bodyMedium,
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
    );
  }

  bool get _canGoBack => _shownMonth.isAfter(CalendarScreen.minMonth);

  bool get _canGoForward => _shownMonth.isBefore(CalendarScreen.maxMonth);

  void _previousMonth() {
    if (!_canGoBack) return;
    setState(() {
      _shownMonth =
          _clampMonth(DateTime(_shownMonth.year, _shownMonth.month - 1));
      _syncYearField();
    });
  }

  void _nextMonth() {
    if (!_canGoForward) return;
    setState(() {
      _shownMonth =
          _clampMonth(DateTime(_shownMonth.year, _shownMonth.month + 1));
      _syncYearField();
    });
  }

  /// Segurar a seta pula 10 anos (Allyson, 2026-12-11): com o
  /// intervalo de 1800 a 2200, mudar só de mês em mês levaria
  /// centenas de toques para atravessar os séculos.
  void _jumpYears(int years) {
    setState(() {
      _shownMonth =
          _clampMonth(DateTime(_shownMonth.year + years, _shownMonth.month));
      _syncYearField();
    });
  }

  /// Ano mostrado no campo da seção do ano, no sistema escolhido:
  /// o ano gregoriano no Gregoriano e o ano do primeiro dia do mês
  /// gregoriano mostrado no Hijrah e no Persa (o título pode cruzar
  /// dois anos; o campo segue o ano em que o mês começa).
  int get _displayYear {
    if (widget.calendarType == calendarGregorian) return _shownMonth.year;
    return _convertedDate(
      DateTime(_shownMonth.year, _shownMonth.month, 1),
    ).$3;
  }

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
  /// atual desse sistema e respeitando o intervalo navegável
  /// (janeiro de 1800 a dezembro de 2200 gregorianos): ano fora do
  /// intervalo cai na ponta mais próxima, sem texto de intervalo
  /// na tela.
  void _goToYear(int year) {
    final DateTime targetMonth;
    if (widget.calendarType == calendarGregorian) {
      targetMonth = DateTime(year, _shownMonth.month);
    } else {
      final (_, month, _) = _convertedDate(
        DateTime(_shownMonth.year, _shownMonth.month, 1),
      );
      final firstDay = widget.calendarType == calendarHijri
          ? hijriMonthStart(year, month)
          : persianToGregorian(year, month, 1);
      targetMonth = DateTime(firstDay.year, firstDay.month);
    }
    setState(() {
      _shownMonth = _clampMonth(targetMonth);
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
    final now = DateTime.now();
    setState(() {
      _shownMonth = _clampMonth(DateTime(now.year, now.month));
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
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _formatDay(day),
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            if (sighting?.photoPath != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(
                  File(sighting!.photoPath!),
                  height: 160,
                  fit: BoxFit.cover,
                ),
              ),
            const SizedBox(height: 8),
            Text(
              _t('sightingOptions'),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            ListTile(
              leading: const Icon(Icons.check_circle, color: Colors.green),
              title: Text(_t('moonSighted')),
              onTap: () {
                Navigator.of(context).pop();
                _markDay(day, true);
              },
            ),
            ListTile(
              leading: const Icon(Icons.cancel, color: Colors.red),
              title: Text(_t('moonNotSighted')),
              onTap: () {
                Navigator.of(context).pop();
                _markDay(day, false);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: Text(_t('takePhoto')),
              onTap: () {
                Navigator.of(context).pop();
                _pickPhoto(day, ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: Text(_t('fromGallery')),
              onTap: () {
                Navigator.of(context).pop();
                _pickPhoto(day, ImageSource.gallery);
              },
            ),
            if (sighting != null)
              ListTile(
                leading: const Icon(Icons.delete),
                title: Text(_t('removeMark')),
                onTap: () {
                  Navigator.of(context).pop();
                  _removeMark(day);
                },
              ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(_t('close')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gold = Theme.of(context).colorScheme.secondary;
    final monthLabel = _monthLabel();
    final firstDay = DateTime(_shownMonth.year, _shownMonth.month, 1);
    final daysInMonth =
        DateTime(_shownMonth.year, _shownMonth.month + 1, 0).day;
    // Segunda-feira como primeiro dia da semana.
    final leadingBlanks = (firstDay.weekday - 1) % 7;
    final weekdayLabels = _weekdayLabels();
    // Fases do mês mostrado para o catálogo entre a grade e a
    // citação, no dia local do local de observação.
    final phaseEvents =
        lunarEventsInMonth(_shownMonth, longitude: widget.longitude);

    // Altura do conteúdo abaixo do cabeçalho, estimada a partir da
    // largura da tela (a altura das células da grade depende dela):
    // navegação do mês (48 + 8 de padding) + dias da semana (~24) +
    // grade (fileiras × altura da célula + espaçamentos + 24 de padding) +
    // catálogo de fases (título + uma linha por fase).
    double contentBelowHeader(double width) {
      final gridWidth = width - 24; // padding do SliverPadding
      final cellWidth = (gridWidth - 6 * 10) / 7;
      final cellHeight = cellWidth / 0.68;
      final rows = ((leadingBlanks + daysInMonth) / 7).ceil();
      final gridHeight = rows * cellHeight + (rows - 1) * 10 + 24;
      // Catálogo: padding (4 + 16) + Card (12 + título ~28 + 8 +
      // linhas de ~57, a do Urjoon mais alta pela descrição, +
      // divisores + 12).
      final catalogHeight = 20 +
          12 +
          28 +
          8 +
          phaseEvents.length * 57 +
          (phaseEvents.any((e) => e.key == 'urjoon') ? 36 : 0) +
          (phaseEvents.isEmpty ? 0 : phaseEvents.length - 1) +
          12;
      // Com a seção do ano aberta, ela soma a própria altura
      // (~56) acima dos dias da semana.
      return 56 +
          (_yearSectionVisible ? 56 : 0) +
          24 +
          gridHeight +
          catalogHeight;
    }

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          // Espaço extra no fim (Allyson, 2026-12-11): o mês inteiro
          // cabe na tela, então sem ele não haveria rolagem nenhuma e
          // o cabeçalho nunca sumiria — foi o que o vídeo dele
          // mostrou. O espaço garante rolagem suficiente para o
          // cabeçalho (116 px) sumir por completo, em qualquer altura
          // de tela; os 24 px a mais são folga para a estimativa.
          final bottomSpace =
              (constraints.maxHeight - contentBelowHeader(constraints.maxWidth))
                      .clamp(0.0, double.infinity) +
                  24;
          return CustomScrollView(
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
                            child: IconButton(
                              icon: const Icon(Icons.chevron_left),
                              color: gold,
                              onPressed: _canGoBack ? _previousMonth : null,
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
                                style: Theme.of(context).textTheme.titleMedium,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onLongPress:
                                _canGoForward ? () => _jumpYears(10) : null,
                            child: IconButton(
                              icon: const Icon(Icons.chevron_right),
                              color: gold,
                              onPressed: _canGoForward ? _nextMonth : null,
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
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton(
                              key: const Key('calendarYearBack'),
                              icon:
                                  const Icon(Icons.keyboard_double_arrow_left),
                              color: gold,
                              visualDensity: VisualDensity.compact,
                              onPressed: _canGoBack
                                  ? () => _goToYear(_displayYear - 1)
                                  : null,
                            ),
                            Flexible(
                              child: Text(
                                _t('year'),
                                style: Theme.of(context).textTheme.bodyMedium,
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
                                  contentPadding: const EdgeInsets.symmetric(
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
                              icon:
                                  const Icon(Icons.keyboard_double_arrow_right),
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
                    Row(
                      children: weekdayLabels
                          .map(
                            (label) => Expanded(
                              child: Center(
                                child: Text(
                                  label,
                                  style: Theme.of(context).textTheme.bodySmall,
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
                padding: const EdgeInsets.all(12),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    // Blocos de tamanho médio: mais altos que largos, para a
                    // Lua caber maior com o número abaixo e o mês inteiro
                    // (6 fileiras) continuar cabendo na tela.
                    childAspectRatio: 0.68,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      if (index < leadingBlanks) {
                        return const SizedBox.shrink();
                      }
                      final dayNumber = index - leadingBlanks + 1;
                      final day = DateTime(
                        _shownMonth.year,
                        _shownMonth.month,
                        dayNumber,
                      );
                      final sighting = _sightings[_dayKey(day)];
                      final isToday = _dayKey(day) == _dayKey(DateTime.now());
                      return GestureDetector(
                        onTap: () => _openDaySheet(day),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            // Lua do tamanho do bloco: cresce em telas largas
                            // e encolhe nas estreitas, sem estourar o bloco.
                            final moonSize =
                                (constraints.maxWidth - 10).clamp(28.0, 40.0);
                            return Container(
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: isToday
                                      ? gold
                                      : Theme.of(context).colorScheme.outline,
                                  width: isToday ? 2 : 1,
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      // Bloco dourado em volta da Lua do dia.
                                      Container(
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF0A1F44),
                                          border:
                                              Border.all(color: gold, width: 2),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        padding: const EdgeInsets.all(3),
                                        child: MoonWidget(
                                            date: day, size: moonSize),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${_displayDayNumber(day)}',
                                        // Altura de linha 1.0: o número do dia
                                        // é uma só linha e a altura de linha
                                        // padrão (~20 px na fonte de teste)
                                        // fazia a coluna do bloco estourar
                                        // 1,4 px para fora da célula.
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(height: 1.0),
                                      ),
                                    ],
                                  ),
                                  // Miniatura da foto, se houver, sem cobrir a Lua.
                                  if (sighting?.photoPath != null)
                                    Positioned(
                                      left: 2,
                                      bottom: 2,
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(4),
                                        child: Image.file(
                                          File(sighting!.photoPath!),
                                          width: 18,
                                          height: 18,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                  // Sinal pequeno no canto, sem atrapalhar a Lua.
                                  if (sighting != null)
                                    Positioned(
                                      right: 2,
                                      top: 2,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: sighting.seen
                                              ? Colors.green
                                              : Colors.red,
                                          shape: BoxShape.circle,
                                        ),
                                        padding: const EdgeInsets.all(2),
                                        child: Icon(
                                          sighting.seen
                                              ? Icons.check
                                              : Icons.close,
                                          size: 12,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                      );
                    },
                    childCount: leadingBlanks + daysInMonth,
                  ),
                ),
              ),
              // Catálogo das principais fases da Lua do mês
              // mostrado (Allyson, 2026-12-11), no espaço entre a
              // grade do calendário e a citação do Alcorão,
              // incluindo o Urjoon Al-Qadeem.
              SliverToBoxAdapter(
                child: _phaseCatalog(context, phaseEvents),
              ),
              SliverToBoxAdapter(
                // Citação do Alcorão no fim do calendário (Allyson,
                // 2026-12-11): abaixo do catálogo de fases, no
                // mesmo estilo dos outros blocos
                // do app — o Card do tema, como as linhas de "Datas
                // das fases" da tela inicial e as opções de
                // Configurações: mesma cor de superfície, mesmo raio
                // de canto e margem do CardTheme, mesmo padding
                // (16 na horizontal) e mesmas fontes do tema
                // (bodyMedium para a citação, bodySmall em dourado
                // para a referência). A altura mínima de 160 px
                // garante que a citação caiba e que a rolagem
                // continue suficiente para o cabeçalho sumir.
                child: Container(
                  // Altura mínima, não fixa: com o catálogo acima, o
                  // espaço calculado pode cair no mínimo de 160 px e
                  // a citação precisa poder crescer em vez de
                  // estourar o bloco.
                  constraints: BoxConstraints(
                    minHeight: bottomSpace.clamp(160.0, double.infinity),
                  ),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Card(
                    key: const Key('calendarQuote'),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _t('calendarQuote'),
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(fontStyle: FontStyle.italic),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '— ${_t('calendarQuoteRef')}',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: gold),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<String> _weekdayLabels() {
    // Iniciais dos dias da semana (segunda a domingo) por idioma.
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
    return labels[widget.languageCode] ?? labels['pt']!;
  }
}
