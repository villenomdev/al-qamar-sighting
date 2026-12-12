// Lua realista, como na versão web (MoonDisc): a MESMA foto de
// Lua cheia da web (assets/images/moon_texture.jpg, extraída do
// artefato web al-qamar-sighting), recortada em círculo e
// sombreada pela fase com a sombra elíptica desfocada
// rgba(3,7,18,0.93) da web, terminador suave e anel dourado fino.
//
// A foto viaja como texto base64 (moon_texture.jpg.b64), como a
// caligrafia e o ícone, e o workflow a decodifica antes de
// compilar. Se o asset decodificado não estiver presente
// (testes locais sem o JPG), cai para o desenho pintado antigo,
// para nunca quebrar a tela.
//
// ORIENTAÇÃO (correção de Allyson, 2026-12-11): o APK mostrava o
// crescente dourado do lado DIREITO, invertido. Como na web, para
// observador no hemisfério sul (latitude < 0, ex.: Recife) o disco
// é espelhado horizontalmente: a Lua crescente fica iluminada do
// lado ESQUERDO e a minguante do lado direito.

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

class MoonPainter extends CustomPainter {
  /// Fração da fase lunar, de 0 a 1 (0 = Lua nova, 0,5 = Lua cheia).
  final double phaseFraction;

  /// Latitude do observador: negativa (hemisfério sul) espelha o
  /// disco, como o `flip` da versão web.
  final double latitude;

  /// Anel externo dourado com brilho. Não é mais usado no
  /// Calendário nem no catálogo (Allyson, 2026-12-12: remover o
  /// envólucro dourado); mantido no pintor para uso futuro.
  final bool ring;

  /// Filete dourado fino no limbo do disco. Desligado no
  /// Calendário e no catálogo, junto com o anel; o Início e a
  /// folha do dia mantêm o filete da versão web.
  final bool rim;

  /// Foto de Lua cheia da versão web; nula enquanto carrega ou se
  /// o asset não estiver presente (usa o desenho pintado).
  final ui.Image? texture;

  const MoonPainter({
    required this.phaseFraction,
    this.latitude = -8.05,
    this.ring = false,
    this.rim = true,
    this.texture,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    // Margem de 1px: o disco inteiro cabe no widget, sem corte
    // nas bordas (Allyson, 2026-12-12: Luas cortadas/descentradas).
    final r = math.min(size.width, size.height) / 2 - 1;
    final discRect = Rect.fromCircle(center: center, radius: r);

    // Anel externo das Luas pequenas (web: 0 0 0 2px dourado 70% +
    // brilho 8px dourado 35%).
    if (ring) {
      canvas.drawCircle(
        center,
        r + 1,
        Paint()
          ..color = const Color(0xFFD4AF37).withOpacity(0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawCircle(
        center,
        r + 1,
        Paint()
          ..color = const Color(0xFFD4AF37).withOpacity(0.70)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }

    canvas.save();
    // Hemisfério sul: espelha o disco (crescente à esquerda).
    if (latitude < 0) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    canvas.clipPath(Path()..addOval(discRect));

    // Parte iluminada: semicírculo do lado iluminado + elipse do
    // terminador. A sombra da fase é o complementar dela.
    final f = phaseFraction % 1.0;
    final waxing = f < 0.5;
    final c = math.cos(2 * math.pi * f);
    final rx = r * c.abs();
    final litPath = Path();
    if (waxing) {
      litPath.moveTo(center.dx, center.dy - r);
      litPath.arcTo(discRect, -math.pi / 2, math.pi, false);
      litPath.arcTo(
        Rect.fromCenter(center: center, width: 2 * rx, height: 2 * r),
        math.pi / 2,
        c > 0 ? -math.pi : math.pi,
        false,
      );
    } else {
      litPath.moveTo(center.dx, center.dy - r);
      litPath.arcTo(discRect, -math.pi / 2, -math.pi, false);
      litPath.arcTo(
        Rect.fromCenter(center: center, width: 2 * rx, height: 2 * r),
        math.pi / 2,
        c > 0 ? math.pi : -math.pi,
        false,
      );
    }
    litPath.close();

    if (texture != null) {
      _paintPhoto(canvas, center, r, discRect, litPath);
      canvas.restore();
      if (rim) _paintRim(canvas, center, r);
      return;
    }

    // Fallback sem a foto: disco escuro pintado, como antes.
    canvas.drawCircle(center, r, Paint()..color = const Color(0xFF0A0E16));
    _texture(canvas, center, r, dark: true);

    final litPaint = Paint()
      ..shader = RadialGradient(
        center: Alignment(waxing ? 0.55 : -0.55, -0.25),
        radius: 1.15,
        colors: const [
          Color(0xFFF2EEE2),
          Color(0xFFD8D2C2),
          Color(0xFFA9A48F),
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(discRect);
    canvas.drawPath(litPath, litPaint);

    // Textura também sobre a parte iluminada, recortada nela.
    canvas.save();
    canvas.clipPath(litPath);
    _texture(canvas, center, r, dark: false);
    canvas.restore();

    // Terminador suave: borrão escuro ao longo da elipse, como o
    // blur gaussiano da sombra na web.
    if (f > 0.01 && f < 0.99) {
      final terminator = Path()
        ..addOval(
            Rect.fromCenter(center: center, width: 2 * rx, height: 2 * r));
      canvas.drawPath(
        terminator,
        Paint()
          ..color = const Color(0xFF030712).withOpacity(0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.045
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.03),
      );
    }

    canvas.restore();
    if (rim) _paintRim(canvas, center, r);
  }

  /// Foto realista da web sombreada pela fase: imagem recortada
  /// no disco (slice centrado, saturação 0,85 e contraste 1,03
  /// como o filtro CSS da web) e sombra rgba(3,7,18,0.93)
  /// desfocada sobre a parte escura, com o terminador elíptico.
  void _paintPhoto(
    Canvas canvas,
    Offset center,
    double r,
    Rect discRect,
    Path litPath,
  ) {
    final tex = texture!;
    // O disco na foto NÃO está centrado no quadro: medido na
    // textura 1188x1200, o centro do disco fica em ~(608, 602) e
    // o diâmetro é ~1180px, encostando na borda direita. Recortar
    // o quadrado central do quadro deslocava a Lua dentro do
    // círculo e cortava um lado (prints de Allyson, 2026-12-12).
    // O recorte é o próprio disco medido, então o limbo da foto
    // coincide com o círculo desenhado, centrado.
    final src = Rect.fromCenter(
      center: Offset(tex.width * 0.512, tex.height * 0.501),
      width: tex.height * 0.983,
      height: tex.height * 0.983,
    );
    canvas.drawImageRect(
      tex,
      src,
      discRect,
      Paint()
        ..filterQuality = FilterQuality.high
        ..colorFilter = const ColorFilter.matrix(<double>[
          0.9083, 0.1105, 0.0112, 0, -3.825, //
          0.0328, 0.9860, 0.0112, 0, -3.825, //
          0.0328, 0.1105, 0.8867, 0, -3.825, //
          0, 0, 0, 1, 0,
        ]),
    );
    final shadow = Path.combine(
      PathOperation.difference,
      Path()..addOval(discRect),
      litPath,
    );
    canvas.drawPath(
      shadow,
      Paint()
        ..color = const Color(0xED030712)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.023),
    );
  }

  /// Anel dourado fino do disco (web: rgba(212,175,55,0.4)).
  void _paintRim(Canvas canvas, Offset center, double r) {
    canvas.drawCircle(
      center,
      r - 0.5,
      Paint()
        ..color = const Color(0xFFD4AF37).withOpacity(0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.8, r * 0.016),
    );
  }

  /// Manchas pseudoaleatórias de mares/crateras com seed fixa.
  void _texture(Canvas canvas, Offset center, double r, {required bool dark}) {
    final random = math.Random(42);
    // Mares: manchas grandes e suaves.
    for (var i = 0; i < 14; i++) {
      final angle = random.nextDouble() * 2 * math.pi;
      final dist = math.sqrt(random.nextDouble()) * r * 0.62;
      final pos = center + Offset(math.cos(angle), math.sin(angle)) * dist;
      final blobR = r * (0.14 + random.nextDouble() * 0.22);
      canvas.drawCircle(
        pos,
        blobR,
        Paint()
          ..color = (dark ? const Color(0xFF1C2635) : const Color(0xFF8E8875))
              .withOpacity(dark ? 0.55 : 0.28)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, blobR * 0.55),
      );
    }
    // Crateras: pontos pequenos com sombra e brilho.
    for (var i = 0; i < 46; i++) {
      final angle = random.nextDouble() * 2 * math.pi;
      final dist = math.sqrt(random.nextDouble()) * r * 0.86;
      final pos = center + Offset(math.cos(angle), math.sin(angle)) * dist;
      final craterR = r * (0.015 + random.nextDouble() * 0.05);
      canvas.drawCircle(
        pos,
        craterR,
        Paint()..color = Colors.black.withOpacity(dark ? 0.30 : 0.16),
      );
      canvas.drawCircle(
        pos + Offset(-craterR * 0.25, -craterR * 0.25),
        craterR * 0.65,
        Paint()..color = Colors.white.withOpacity(dark ? 0.05 : 0.14),
      );
    }
  }

  @override
  bool shouldRepaint(covariant MoonPainter oldDelegate) =>
      oldDelegate.phaseFraction != phaseFraction ||
      oldDelegate.latitude != latitude ||
      oldDelegate.ring != ring ||
      oldDelegate.rim != rim ||
      oldDelegate.texture != texture;
}

/// Widget que desenha a Lua na fase de [date], com a orientação do
/// hemisfério de [latitude] (padrão Recife, hemisfério sul).
///
/// Fluidez (Allyson, 2026-12-11): cada Lua é pré-renderizada uma
/// única vez para uma imagem em cache (fase + tamanho + anel +
/// hemisfério) e depois só composta como imagem pronta. Antes,
/// cada célula do Calendário repintava a foto de 1188px com
/// filtro de cor e sombras desfocadas a cada quadro da rolagem,
/// o que causava a lentidão e o "fantasma" no vídeo dele. A
/// aparência é a mesma: a imagem em cache é o próprio
/// [MoonPainter] desenhado fora da tela em 4x.
class MoonWidget extends StatefulWidget {
  final DateTime date;
  final double size;
  final double latitude;
  final bool ring;
  final bool rim;

  const MoonWidget({
    super.key,
    required this.date,
    this.size = 220,
    this.latitude = -8.05,
    this.ring = false,
    this.rim = true,
  });

  /// Foto da Lua da versão web, carregada uma vez e compartilhada
  /// por todas as Luas (Início, Calendário, catálogo). Se o asset
  /// decodificado não existir, resolve nula e o pintor usa o
  /// desenho antigo.
  static Future<ui.Image?>? _textureFuture;

  /// Imagens de Lua pré-renderizadas, por fase/tamanho/anel/
  /// hemisfério. Compartilhadas entre Início, Calendário e
  /// catálogo; rolar a tela não repinta nenhuma.
  static final Map<String, Future<ui.Image>> _imageCache = {};

  /// Limpa os caches (testes: cada teste roda na sua zona).
  @visibleForTesting
  static void debugResetMoonTextureCache() {
    _textureFuture = null;
    _imageCache.clear();
  }

  @visibleForTesting
  static int get debugMoonImageCacheSize => _imageCache.length;

  /// Escala de pré-renderização do cache (nitidez em telas densas).
  static const double cacheScale = 4.0;

  static Future<ui.Image?> _loadTexture() {
    return _textureFuture ??= () async {
      try {
        final data = await rootBundle.load('assets/images/moon_texture.jpg');
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        final frame = await codec.getNextFrame();
        return frame.image;
      } catch (_) {
        // Não guarda a falha: a próxima Lua tenta carregar de novo.
        _textureFuture = null;
        return null;
      }
    }();
  }

  static double _phaseFraction(DateTime date) {
    const synodic = 29.530588853;
    final epoch = DateTime.utc(2000, 1, 6, 18, 14);
    final days = date.toUtc().difference(epoch).inMinutes / 1440.0;
    var age = days % synodic;
    if (age < 0) age += synodic;
    return age / synodic;
  }

  @override
  State<MoonWidget> createState() => _MoonWidgetState();
}

class _MoonWidgetState extends State<MoonWidget> {
  ui.Image? _image;

  String get _cacheKey {
    final phase = MoonWidget._phaseFraction(widget.date);
    // Fase quantizada em 1/720 do ciclo (~1h): Luas iguais entre
    // telas reaproveitam a mesma imagem.
    final phaseKey = (phase * 720).round();
    return '$phaseKey-${widget.size.round()}-'
        '${widget.latitude < 0 ? 's' : 'n'}-${widget.ring}-${widget.rim}';
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(MoonWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.date != widget.date ||
        oldWidget.size != widget.size ||
        oldWidget.latitude != widget.latitude ||
        oldWidget.ring != widget.ring ||
        oldWidget.rim != widget.rim) {
      _image = null;
      _load();
    }
  }

  Future<void> _load() async {
    final key = _cacheKey;
    final future = MoonWidget._imageCache.putIfAbsent(key, () async {
      final texture = await MoonWidget._loadTexture();
      return _render(texture);
    });
    final image = await future;
    if (mounted && key == _cacheKey) {
      setState(() => _image = image);
    }
  }

  /// Desenha o [MoonPainter] fora da tela em 4x e devolve a
  /// imagem pronta para compor sem repintar. 4x (antes 3x) deixa
  /// a foto nítida em telas de alta densidade sem custo de
  /// rolagem: a imagem continua pronta em cache, só composta.
  Future<ui.Image> _render(ui.Image? texture) async {
    const scale = MoonWidget.cacheScale;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.scale(scale);
    MoonPainter(
      phaseFraction: MoonWidget._phaseFraction(widget.date),
      latitude: widget.latitude,
      ring: widget.ring,
      rim: widget.rim,
      texture: texture,
    ).paint(canvas, Size(widget.size, widget.size));
    final picture = recorder.endRecording();
    final side = (widget.size * scale).ceil().clamp(1, 1408);
    return picture.toImage(side, side);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: _image == null
          ? const SizedBox.shrink()
          : RawImage(
              image: _image,
              width: widget.size,
              height: widget.size,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
            ),
    );
  }
}
