// Mapa de visibilidade do crescente — critério Odeh 2006.
//
// NÃO é um mapa dos locais de observação do usuário. É o mapa mundial
// de visibilidade do hilal numa noite de avistamento, no estilo do
// HilalMap (www.al-habib.info): as mesmas opções do print de
// referência (mês do calendário islâmico, ano Hijri, dia da
// conjunção ou dia seguinte, critério Odeh 2006, "Create Map!" e
// "Current Month"), harmonizadas com o tema azul-marinho e dourado
// do app e em todos os 8 idiomas.
//
// O mapa é uma grade colorida em projeção equiretangular (células de
// 5 graus) sobre um mapa-múndi claro, no estilo do PNG do HilalMap:
// oceano azul-claro, continentes em creme com contornos escuros e as
// zonas de visibilidade translúcidas por cima (verde, verde-claro e
// âmbar; cinza para Lua já posta e antes da conjunção; azul-claro
// para Lua acima do horizonte mas não visível). Só o estilo do
// mapa-múndi é claro; o resto do app continua azul-marinho e dourado.
// O cálculo vive em lib/services/odeh_visibility.dart
// e roda num isolate (compute), para não travar a interface. O botão
// "Download Map" exporta o mapa gerado como PNG (RepaintBoundary).
// O mapa aparece inteiro na tela, sem repetição horizontal do mundo:
// é um único desenho, e o zoom/arrastar do InteractiveViewer fica
// limitado às bordas do mapa-múndi (sem looping para o outro lado).
// Sobre o mapa há três botões redondos à direita: aproximar (+),
// afastar (−) e restaurar o enquadramento (setas diagonais). O botão
// de restaurar tira o mapa do zoom e volta ao enquadramento completo
// do mundo todo. Não há botão de tela cheia: a pedido de Allyson em
// 2026-12-10, a tela cheia foi removida do código (página, trava de
// orientação em paisagem e ícone de cantos em L), e o botão anterior
// voltou.
// A altura do quadro foi reduzida até a linha vermelha marcada por
// Allyson no print de 2026-12-10 (a linha passa a ~50°N, ou seja,
// a ~22% da altura do mapa): o mundo inteiro continua visível, sem
// cortar o Ártico nem nenhuma latitude — o mapa só é comprimido
// verticalmente para caber num quadro mais baixo.

import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import '../data/world_borders.dart';
import '../l10n/date_format.dart';
import '../l10n/strings.dart';
import '../models/location.dart';
import '../services/hijri_calendar.dart';
import '../services/odeh_visibility.dart';
import '../widgets/star_pattern_background.dart';

class MapScreen extends StatefulWidget {
  final String languageCode;
  final AppLocation location;
  final Color? calligraphyColor;

  /// Ajuste "Cálculo da Hégira" (-2..2 dias, padrão 0): desloca só
  /// o mês/ano Hijri padrão derivados da data atual (abertura e
  /// botão "Mês atual"); a conjunção e a visibilidade de Odeh do
  /// mês escolhido pelo usuário não mudam.
  final int hijriOffsetDays;

  const MapScreen({
    super.key,
    required this.languageCode,
    required this.location,
    this.calligraphyColor,
    this.hijriOffsetDays = kHijriOffsetDefault,
  });

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final GlobalKey _mapKey = GlobalKey();
  late final TextEditingController _yearController;

  int _month = 7; // Rajab (padrão inicial; ajustado em initState)
  int _year = 1448;
  int _sightingDay = 0; // 0 = dia da conjunção, 1 = dia seguinte
  bool _generating = false;
  List<int>? _zones;
  DateTime? _conjunctionUtc;
  DateTime? _eveningDate;

  @override
  void initState() {
    super.initState();
    final hijri =
        gregorianToHijri(DateTime.now(), offsetDays: widget.hijriOffsetDays);
    _month = hijri.month;
    _year = hijri.year;
    _yearController = TextEditingController(text: '$_year');
    _generate();
  }

  @override
  void didUpdateWidget(MapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.hijriOffsetDays != widget.hijriOffsetDays) {
      // O ajuste mudou em Configurações: volta ao mês Hijri atual
      // já com o deslocamento novo, como o botão "Mês atual".
      _currentMonth();
    }
  }

  @override
  void dispose() {
    _yearController.dispose();
    super.dispose();
  }

  String _t(String key) => t(key, widget.languageCode);

  Future<void> _generate() async {
    setState(() => _generating = true);
    final conjunction = conjunctionForHijriMonth(_year, _month);
    final conjDate =
        DateTime.utc(conjunction.year, conjunction.month, conjunction.day);
    final evening = conjDate.add(Duration(days: _sightingDay));
    final params = <String, Object>{
      'year': evening.year,
      'month': evening.month,
      'day': evening.day,
      'conjunctionMs': conjunction.millisecondsSinceEpoch,
    };
    final zones = await compute(computeVisibilityGrid, params);
    if (!mounted) return;
    setState(() {
      _zones = zones;
      _conjunctionUtc = conjunction;
      _eveningDate = evening;
      _generating = false;
    });
  }

  void _createMap() {
    final parsed = int.tryParse(_yearController.text.trim());
    if (parsed != null && parsed >= 1300 && parsed <= 1600) {
      _year = parsed;
    } else {
      _yearController.text = '$_year';
    }
    _generate();
  }

  void _currentMonth() {
    final hijri =
        gregorianToHijri(DateTime.now(), offsetDays: widget.hijriOffsetDays);
    setState(() {
      _month = hijri.month;
      _year = hijri.year;
      _yearController.text = '$_year';
    });
    _generate();
  }

  /// "Baixar mapa" (Allyson, 2026-12-11/12): gera a imagem no
  /// formato idêntico ao da referência/web — fundo azul-marinho,
  /// título dourado, "Na noite de ...", linha da conjunção, mapa
  /// em largura total, legenda 3x2 e rodapé — e abre o diálogo do
  /// sistema para o usuário escolher onde salvar (file_picker
  /// saveFile com os bytes do PNG, via SAF no Android). O cabeçalho
  /// completo é só da imagem baixada: na tela continua só o título
  /// e a data centrada. Cancelar não mostra nada; salvar mostra só
  /// a confirmação curta, sem caminho.
  Future<void> _downloadMap() async {
    if (_zones == null || _conjunctionUtc == null || _eveningDate == null) {
      return;
    }
    try {
      final bytes = await _renderExportPng();
      if (bytes == null) return;
      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: _t('downloadMap'),
        fileName: 'al-qamar-visibility-map-$_year-$_month.png',
        type: FileType.custom,
        allowedExtensions: ['png'],
        bytes: bytes,
      );
      if (savedPath == null || !mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_t('mapDownloaded'))),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_t('mapDownloadFailed'))),
        );
      }
    }
  }

  /// Renderiza o cartão de exportação fora da tela em 1024x597 e
  /// captura em 2x: PNG final de 2048x1194, como a referência.
  Future<Uint8List?> _renderExportPng() async {
    final eveningFormat = DateFormat.yMMMMEEEEd(widget.languageCode);
    final conjunction = _conjunctionUtc!;
    final conjunctionLine = '${_t('conjunctionLabel')}: '
        '${DateFormat.EEEE(widget.languageCode).format(conjunction)}, '
        '${DateFormat('dd/MM/yyyy, HH:mm').format(conjunction)} UTC';
    final exportKey = GlobalKey();
    final entry = OverlayEntry(
      builder: (context) => Positioned(
        left: -4096,
        top: 0,
        child: Directionality(
          textDirection: Directionality.of(this.context),
          child: Material(
            type: MaterialType.transparency,
            child: RepaintBoundary(
              key: exportKey,
              child: MapExportCard(
                zones: _zones!,
                location: widget.location,
                title: _t('mapExportTitle')
                    .replaceAll('{month}', _t(hijriMonthKeys[_month - 1]))
                    .replaceAll('{year}', '$_year'),
                subtitle: '${_t('inTheEvening')} '
                    '${lowercaseDeInMonthYear(eveningFormat.format(_eveningDate!), widget.languageCode)}',
                conjunctionLine: conjunctionLine,
                legendLabels: [
                  for (final zone in VisibilityZone.values)
                    _t(zoneLabelKey(zone)),
                ],
                footer: 'Al-Qamar Sighting · '
                    '${_t('criterion')}: ${_t('criterionOdeh')}',
              ),
            ),
          ),
        ),
      ),
    );
    Overlay.of(context).insert(entry);
    try {
      WidgetsBinding.instance.scheduleFrame();
      await WidgetsBinding.instance.endOfFrame;
      final boundary = exportKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return null;
      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } finally {
      entry.remove();
    }
  }

  /// Rótulo do formulário do mapa, como na web: 14,28px na cor
  /// apagada do tema.
  Widget _formLabel(BuildContext context, String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 14.28,
        height: 20.4 / 14.28,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }

  BoxDecoration _boxedDecorationBox(BuildContext context) {
    final theme = Theme.of(context);
    return BoxDecoration(
      color: theme.scaffoldBackgroundColor,
      border: Border.all(color: theme.dividerColor),
      borderRadius: BorderRadius.circular(8),
    );
  }

  InputDecoration _boxedDecoration(BuildContext context) {
    final theme = Theme.of(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: theme.dividerColor),
    );
    return InputDecoration(
      isDense: true,
      filled: true,
      fillColor: theme.scaffoldBackgroundColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      border: border,
      enabledBorder: border,
      focusedBorder: border,
    );
  }

  /// Campo de escolha em caixa, como na web: fundo escuro, borda
  /// dourada fina, raio 8, texto de 16px e seta pequena.
  Widget _boxedDropdown<T>(
    BuildContext context, {
    required T value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: _boxedDecorationBox(context),
      child: DropdownButton<T>(
        value: value,
        isExpanded: true,
        isDense: true,
        underline: const SizedBox.shrink(),
        icon: Icon(Icons.keyboard_arrow_down,
            size: 18, color: theme.colorScheme.onSurfaceVariant),
        style: TextStyle(
          fontSize: 16,
          height: 1.5,
          color: theme.colorScheme.onSurface,
        ),
        dropdownColor: theme.scaffoldBackgroundColor,
        items: items,
        onChanged: onChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = _t('visibilityMapTitle')
        .replaceAll('{month}', _t(hijriMonthKeys[_month - 1]))
        .replaceAll('{year}', '$_year');
    final eveningFormat = DateFormat.yMMMMEEEEd(widget.languageCode);

    final theme = Theme.of(context);
    return Scaffold(
      body: StarPatternBackground(
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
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
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Título e subtítulo idênticos aos da web
                    // (Allyson, 2026-12-11).
                    Text(
                      _t('visTitle'),
                      style: TextStyle(
                        fontFamily: 'serif',
                        fontSize: 24.48,
                        height: 32.64 / 24.48,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.tertiary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _t('visIntro'),
                      style: TextStyle(
                        fontSize: 14.28,
                        height: 20.4 / 14.28,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ---- Controles (como no print do HilalMap) ----
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Card(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Formulário idêntico ao da web
                              // (Allyson, 2026-12-11): rótulos com
                              // dois-pontos, campos em caixa com
                              // fundo escuro e borda dourada.
                              _formLabel(context, '${_t('islamicMonth')}:'),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Expanded(
                                    child: _boxedDropdown<int>(
                                      context,
                                      value: _month,
                                      items: List.generate(
                                        12,
                                        (i) => DropdownMenuItem(
                                          value: i + 1,
                                          child: Text(_t(hijriMonthKeys[i])),
                                        ),
                                      ),
                                      onChanged: (value) {
                                        if (value != null) {
                                          setState(() => _month = value);
                                        }
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  _formLabel(context, '${_t('yearLabel')}:'),
                                  const SizedBox(width: 8),
                                  SizedBox(
                                    width: 96,
                                    child: TextField(
                                      controller: _yearController,
                                      keyboardType: TextInputType.number,
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: theme.colorScheme.onSurface,
                                      ),
                                      decoration: _boxedDecoration(context),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  _formLabel(context, _t('hijriWord')),
                                ],
                              ),
                              const SizedBox(height: 12),
                              _formLabel(context, '${_t('sightingOn')}:'),
                              const SizedBox(height: 4),
                              _boxedDropdown<int>(
                                context,
                                value: _sightingDay,
                                items: [
                                  DropdownMenuItem(
                                    value: 0,
                                    child: Text(_t('dayOfConjunction')),
                                  ),
                                  DropdownMenuItem(
                                    value: 1,
                                    child: Text(_t('dayAfterConjunction')),
                                  ),
                                  DropdownMenuItem(
                                    value: 2,
                                    child: Text(_t('twoDaysAfterConjunction')),
                                  ),
                                ],
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(() => _sightingDay = value);
                                  }
                                },
                              ),
                              const SizedBox(height: 12),
                              _formLabel(context, '${_t('criterion')}:'),
                              const SizedBox(height: 4),
                              // Só informativo, sem seta, como na web.
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                decoration: _boxedDecorationBox(context),
                                child: Text(
                                  _t('criterionOdeh'),
                                  style: TextStyle(
                                    fontSize: 16,
                                    height: 1.5,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Flexible(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment:
                                          AlignmentDirectional.centerStart,
                                      child: ElevatedButton(
                                        onPressed:
                                            _generating ? null : _createMap,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              theme.colorScheme.primary,
                                          foregroundColor:
                                              theme.colorScheme.onPrimary,
                                          shape: const StadiumBorder(),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 24, vertical: 10),
                                          textStyle: const TextStyle(
                                              fontFamily: 'serif',
                                              fontSize: 18.36,
                                              height: 28.56 / 18.36,
                                              fontWeight: FontWeight.bold),
                                        ),
                                        child: Text(_generating
                                            ? _t('computing')
                                            : _t('createMap')),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment:
                                          AlignmentDirectional.centerStart,
                                      child: OutlinedButton(
                                        onPressed:
                                            _generating ? null : _currentMonth,
                                        style: OutlinedButton.styleFrom(
                                          shape: const StadiumBorder(),
                                          side: BorderSide(
                                              color: theme.colorScheme.primary),
                                          foregroundColor:
                                              theme.colorScheme.tertiary,
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 20, vertical: 10),
                                          textStyle: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.normal),
                                        ),
                                        child: Text(_t('currentMonth')),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_generating)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 40, vertical: 24),
                        child: Column(
                          children: [
                            const CircularProgressIndicator(),
                            const SizedBox(height: 12),
                            Text(_t('generatingMap')),
                          ],
                        ),
                      )
                    else if (_zones != null &&
                        _conjunctionUtc != null &&
                        _eveningDate != null) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          children: [
                            Text(
                              title,
                              style: theme.textTheme.titleLarge
                                  ?.copyWith(fontSize: 20.4),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 4),
                            // Só a data, centrada (Allyson,
                            // 2026-12-11): sem "Na noite de:" e sem
                            // a linha da conjunção.
                            Text(
                              lowercaseDeInMonthYear(
                                  eveningFormat.format(_eveningDate!),
                                  widget.languageCode),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      // ---- O mapa (grade de visibilidade) ----
                      // Um único mapa-múndi, inteiro na tela e sem repetição
                      // horizontal: é um desenho equiretangular (não há cópias
                      // do mundo, como no flutter_map). O InteractiveViewer
                      // permite zoom e arrastar, mas com boundaryMargin zero
                      // e zoom mínimo 1: o mapa nunca sai do enquadramento
                      // nem dá a volta para o outro lado.
                      // Altura ajustada a pedido de Allyson em 2026-12-10:
                      // depois de reduzir até a linha vermelha do print
                      // (proporção 2.25, ~173 px de altura numa tela de
                      // 390 px), ele pediu +20% de altura (proporção
                      // 1.875, ~208 px), depois mais +30% (proporção
                      // 1.44, ~271 px), depois mais +60% (proporção
                      // 0.9, ~434 px) e depois mais +60% de novo
                      // (proporção 0.56, ~694 px). Em seguida pediu
                      // -60% de altura: o quadro passou a usar proporção
                      // 1.4, com ~278 px de altura na mesma tela. Depois
                      // pediu +40%: o quadro usou proporção 1.0, com
                      // ~390 px de altura na mesma tela. Mas proporção
                      // diferente de 2:1 ESTICA o mapa na vertical (1.0
                      // estica 2×) e distorce continentes e zonas. Por
                      // isso o quadro voltou à proporção natural do
                      // mapa-múndi equiretangular, 2:1 (~195 px de altura
                      // numa tela de 390 px): o mundo todo continua
                      // visível, sem distorção; quem quiser ver maior
                      // usa o zoom dos botões.
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 204),
                          child: _WorldMapView(
                            zones: _zones!,
                            location: widget.location,
                            aspectRatio: 2.0,
                            repaintBoundaryKey: _mapKey,
                            restoreTooltip: _t('restoreFraming'),
                            zoomInTooltip: _t('zoomIn'),
                            zoomOutTooltip: _t('zoomOut'),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      // ---- Legenda ----
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              _t('legend'),
                              style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant),
                            ),
                            const SizedBox(height: 6),
                            ...VisibilityZone.values.map(
                              (zone) => Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 2),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 14,
                                      height: 14,
                                      decoration: BoxDecoration(
                                        color: zoneColor(zone),
                                        borderRadius: BorderRadius.circular(3),
                                        border: Border.all(
                                            color: theme.colorScheme.outline),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _t(zoneLabelKey(zone)),
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            OutlinedButton.icon(
                              onPressed: _downloadMap,
                              icon: const Icon(Icons.download, size: 19),
                              label: Text(_t('downloadMap')),
                              style: OutlinedButton.styleFrom(
                                shape: const StadiumBorder(),
                                side: BorderSide(
                                    color: theme.colorScheme.primary),
                                foregroundColor: theme.colorScheme.tertiary,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                textStyle: const TextStyle(
                                    fontFamily: 'serif',
                                    fontSize: 18.36,
                                    fontWeight: FontWeight.bold),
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
          ],
        ),
      ),
    );
  }
}

/// O mapa-múndi com os três botões de controle à direita: aproximar
/// (+), afastar (−) e restaurar o enquadramento (setas diagonais,
/// [Icons.zoom_out_map]: uma apontando para cima e para a direita e
/// a outra para baixo e para a esquerda). O botão de restaurar tira
/// o mapa do zoom e volta ao enquadramento completo do mundo todo.
/// O zoom dos botões é centrado no meio do mapa, limitado a 1×–4×,
/// e o arrastar continua limitado às bordas, sem looping.
/// O RepaintBoundary com [repaintBoundaryKey] existe para o
/// "Download Map" exportar o PNG.
class _WorldMapView extends StatefulWidget {
  const _WorldMapView({
    required this.zones,
    required this.location,
    required this.aspectRatio,
    required this.restoreTooltip,
    required this.zoomInTooltip,
    required this.zoomOutTooltip,
    this.repaintBoundaryKey,
  });

  final List<int> zones;
  final AppLocation location;
  final double aspectRatio;
  final String restoreTooltip;
  final String zoomInTooltip;
  final String zoomOutTooltip;
  final Key? repaintBoundaryKey;

  @override
  State<_WorldMapView> createState() => _WorldMapViewState();
}

class _WorldMapViewState extends State<_WorldMapView> {
  final TransformationController _controller = TransformationController();
  final GlobalKey _viewKey = GlobalKey();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _zoom(double factor) {
    final size = _viewKey.currentContext?.size;
    if (size == null) return;
    final current = _controller.value.getMaxScaleOnAxis();
    final next = (current * factor).clamp(1.0, 4.0).toDouble();
    final center = Offset(size.width / 2, size.height / 2);
    _controller.value = Matrix4.identity()
      ..translate(center.dx, center.dy)
      ..scale(next)
      ..translate(-center.dx, -center.dy);
  }

  /// Tira o mapa do zoom e volta ao enquadramento completo do
  /// mundo todo: zera a transformação do InteractiveViewer.
  void _resetView() {
    _controller.value = Matrix4.identity();
  }

  Widget _controlButton({
    required Widget icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: const Color(0xF2EFE9D6),
        shape: CircleBorder(
          side: BorderSide(color: const Color(0xFF1E2942).withOpacity(0.4)),
        ),
        elevation: 2,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Center(child: icon),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: widget.aspectRatio,
      child: Stack(
        children: [
          // O InteractiveViewer preenche o quadro inteiro: sem isso
          // ele se dimensiona pelo filho, e o CustomPaint sem filho
          // tem tamanho zero — o mapa ficava invisível (4×4 px, só
          // a borda) e os gestos de zoom/arrastar não funcionavam.
          Positioned.fill(
            child: InteractiveViewer(
              transformationController: _controller,
              boundaryMargin: EdgeInsets.zero,
              minScale: 1.0,
              maxScale: 4.0,
              child: RepaintBoundary(
                key: widget.repaintBoundaryKey,
                child: Container(
                  key: _viewKey,
                  decoration: BoxDecoration(
                    color: const Color(0xFF8FB0D8),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  // Três camadas empilhadas, cada uma pintando só
                  // o que muda: a base (oceano, continentes, grade)
                  // é estática e é pintada uma só vez; as zonas
                  // Odeh só repintam quando a grade muda; as
                  // fronteiras e a estrela só repintam quando o
                  // local muda. O zoom e o arrastar só recompõem
                  // as camadas já rasterizadas, sem repintar nada
                  // — é isso que deixa o mapa fluido no celular.
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(
                      children: [
                        const Positioned.fill(
                          child: CustomPaint(
                            painter: _MapBasePainter(),
                            isComplex: true,
                            willChange: false,
                            child: SizedBox.expand(),
                          ),
                        ),
                        Positioned.fill(
                          child: CustomPaint(
                            painter: VisibilityMapPainter(
                              zones: widget.zones,
                            ),
                            isComplex: true,
                            willChange: false,
                            child: const SizedBox.expand(),
                          ),
                        ),
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _MapOverlayPainter(
                              location: widget.location,
                            ),
                            isComplex: true,
                            willChange: false,
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            right: 8,
            bottom: 8,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _controlButton(
                  icon: const Icon(Icons.add, color: Color(0xFF1E2942)),
                  tooltip: widget.zoomInTooltip,
                  onPressed: () => _zoom(1.5),
                ),
                const SizedBox(height: 8),
                _controlButton(
                  icon: const Icon(Icons.remove, color: Color(0xFF1E2942)),
                  tooltip: widget.zoomOutTooltip,
                  onPressed: () => _zoom(1 / 1.5),
                ),
                const SizedBox(height: 8),
                _controlButton(
                  icon: const Icon(
                    Icons.zoom_out_map,
                    color: Color(0xFF1E2942),
                  ),
                  tooltip: widget.restoreTooltip,
                  onPressed: _resetView,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Projeção equiretangular: latitude/longitude para um ponto do
/// quadro do mapa (o mapa-múndi é 2:1, como o Google Mapas).
Offset _projectPoint(double lat, double lon, Size size) => Offset(
      (lon + 180) / 360 * size.width,
      (90 - lat) / 180 * size.height,
    );

/// Camada base do mapa-múndi: oceano azul-claro, continentes em
/// creme e grade. É estática — não depende da grade de zonas nem do
/// local do usuário — então é pintada uma só vez e o Flutter
/// reaproveita a camada rasterizada (shouldRepaint sempre falso).
/// O zoom e o arrastar não repintam nada, só recompõem a camada.
class _MapBasePainter extends CustomPainter {
  const _MapBasePainter();

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Ocean: pale light blue, like the HilalMap print.
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF8FB0D8),
    );

    // 2. Land, filled in cream.
    final land = Path();
    for (final ring in countryBorders) {
      final points =
          ring.map((p) => _projectPoint(p.lat, p.lon, size)).toList();
      land.addPolygon(points, true);
    }
    canvas.drawPath(land, Paint()..color = const Color(0xFFEFE9D6));

    // 3. Graticule every 30 degrees, dark on the light map.
    final gridPaint = Paint()
      ..color = const Color(0xFFF0E3B2).withOpacity(0.14)
      ..strokeWidth = 1;
    for (var lon = -180; lon <= 180; lon += 30) {
      final x = (lon + 180) / 360 * size.width;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var lat = -60; lat <= 60; lat += 30) {
      final y = (90 - lat) / 180 * size.height;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _MapBasePainter oldDelegate) => false;
}

/// Painter of the visibility zones: the coloured 5-degree cells,
/// translucent, so the land underneath still shows through (green,
/// light green and amber; grey for Moon set / before conjunction;
/// pale blue for Moon above the horizon but not visible).
///
/// Performance: instead of one drawRect call per cell (2.592 calls),
/// the cells are grouped into one Path per zone — 6 draw calls.
/// Only repaints when the grid itself changes.
class VisibilityMapPainter extends CustomPainter {
  final List<int> zones;

  VisibilityMapPainter({required this.zones});

  @override
  void paint(Canvas canvas, Size size) {
    final cellWidth = size.width / visibilityGridColumns;
    final cellHeight = size.height / visibilityGridRows;

    final paths = List<Path>.generate(
      VisibilityZone.values.length,
      (_) => Path(),
    );
    for (var row = 0; row < visibilityGridRows; row++) {
      for (var col = 0; col < visibilityGridColumns; col++) {
        final zone =
            VisibilityZone.values[zones[row * visibilityGridColumns + col]];
        paths[zone.index].addRect(
          Rect.fromLTWH(
            col * cellWidth,
            row * cellHeight,
            cellWidth + 0.5,
            cellHeight + 0.5,
          ),
        );
      }
    }
    for (var i = 0; i < paths.length; i++) {
      final zone = VisibilityZone.values[i];
      canvas.drawPath(
        paths[i],
        Paint()..color = zoneColor(zone).withOpacity(0.55),
      );
    }
  }

  @override
  bool shouldRepaint(covariant VisibilityMapPainter oldDelegate) {
    return oldDelegate.zones != zones;
  }
}

/// Camada de cima do mapa: fronteiras dos países em cinza escuro,
/// por cima das zonas, e a estrela dourada marcando o local do
/// usuário. Só repinta quando o local muda.
class _MapOverlayPainter extends CustomPainter {
  _MapOverlayPainter({required this.location});

  final AppLocation location;

  @override
  void paint(Canvas canvas, Size size) {
    // Country borders in dark charcoal, on top of the zones.
    final borderPaint = Paint()
      ..color = const Color(0xFF1E2942).withOpacity(0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5;
    for (final ring in countryBorders) {
      final path = Path();
      for (var i = 0; i < ring.length; i++) {
        final point = _projectPoint(ring[i].lat, ring[i].lon, size);
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      path.close();
      canvas.drawPath(path, borderPaint);
    }

    if (location.isUnknown) return;

    // User location: gold dot with navy outline and outer ring,
    // como na web.
    final center = _projectPoint(location.latitude, location.longitude, size);
    canvas.drawCircle(
      center,
      3.4,
      Paint()
        ..color = const Color(0xFFD4AF37)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    canvas.drawCircle(center, 2, Paint()..color = const Color(0xFFD4AF37));
    canvas.drawCircle(
      center,
      2,
      Paint()
        ..color = const Color(0xFF071631)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
  }

  @override
  bool shouldRepaint(covariant _MapOverlayPainter oldDelegate) =>
      oldDelegate.location != location;
}

/// Cartão de exportação do "Baixar mapa": imagem idêntica à da
/// referência/web (Allyson, 2026-12-12). Fundo azul-marinho,
/// título serifado dourado centrado, "Na noite de ...", linha da
/// conjunção apagada, mapa Odeh em largura total, legenda em
/// 3 colunas x 2 linhas e rodapé à direita. Tamanho lógico
/// 1024x597; capturado em 2x gera PNG de 2048x1194.
/// O cabeçalho completo existe só aqui: na tela do Mapa continua
/// só o título e a data centrada.
class MapExportCard extends StatelessWidget {
  final List<int> zones;
  final AppLocation location;
  final String title;
  final String subtitle;
  final String conjunctionLine;
  final List<String> legendLabels;
  final String footer;

  const MapExportCard({
    super.key,
    required this.zones,
    required this.location,
    required this.title,
    required this.subtitle,
    required this.conjunctionLine,
    required this.legendLabels,
    required this.footer,
  });

  static const double exportWidth = 1024;
  static const double exportHeight = 597;

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF071631);
    const gold = Color(0xFFECD27C);
    const cream = Color(0xFFF0E3B2);
    const muted = Color(0xFF9DB1D6);
    return Container(
      width: exportWidth,
      height: exportHeight,
      color: navy,
      padding: const EdgeInsets.fromLTRB(25, 16, 25, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'serif',
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: gold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 17, color: cream),
          ),
          const SizedBox(height: 3),
          Text(
            conjunctionLine,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14.5, color: muted),
          ),
          const SizedBox(height: 12),
          // Mapa em largura total, mesma proporção da referência.
          SizedBox(
            height: 378,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF8FB0D8),
                border:
                    Border.all(color: const Color(0xFFD4AF37).withOpacity(0.4)),
              ),
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: CustomPaint(
                      painter: _MapBasePainter(),
                      isComplex: true,
                      willChange: false,
                      child: SizedBox.expand(),
                    ),
                  ),
                  Positioned.fill(
                    child: CustomPaint(
                      painter: VisibilityMapPainter(zones: zones),
                      isComplex: true,
                      willChange: false,
                      child: const SizedBox.expand(),
                    ),
                  ),
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _MapOverlayPainter(location: location),
                      isComplex: true,
                      willChange: false,
                      child: const SizedBox.expand(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          // Legenda 3 colunas x 2 linhas, como a referência.
          for (var row = 0; row < 2; row++) ...[
            Row(
              children: [
                for (var col = 0; col < 3; col++)
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          width: 13,
                          height: 13,
                          decoration: BoxDecoration(
                            color:
                                zoneColor(VisibilityZone.values[row * 3 + col]),
                            border: Border.all(
                                color:
                                    const Color(0xFF9DB1D6).withOpacity(0.5)),
                          ),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            '${legendLabels[row * 3 + col]}.',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                const TextStyle(fontSize: 14.5, color: cream),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            if (row == 0) const SizedBox(height: 10),
          ],
          const Spacer(),
          Text(
            footer,
            textAlign: TextAlign.end,
            style: const TextStyle(fontSize: 13, color: muted),
          ),
        ],
      ),
    );
  }
}
