// Lua realista, como na versão web (MoonDisc): disco escuro com
// textura de mares/crateras, parte iluminada em tom prateado-creme
// (não dourado), terminador suave e anel dourado fino.
//
// Na web é uma foto de Lua cheia recortada em círculo com uma
// sombra elíptica desfocada por cima; aqui o mesmo efeito é
// desenhado com CustomPainter (sem asset binário): textura
// pseudoaleatória com seed fixa sobre o disco escuro e sobre a
// parte iluminada, para a Lua ser igual em toda renderização.
//
// ORIENTAÇÃO (correção de Allyson, 2026-12-11): o APK mostrava o
// crescente dourado do lado DIREITO, invertido. Como na web, para
// observador no hemisfério sul (latitude < 0, ex.: Recife) o disco
// é espelhado horizontalmente: a Lua crescente fica iluminada do
// lado ESQUERDO e a minguante do lado direito.

import 'dart:math' as math;
import 'package:flutter/material.dart';

class MoonPainter extends CustomPainter {
  /// Fração da fase lunar, de 0 a 1 (0 = Lua nova, 0,5 = Lua cheia).
  final double phaseFraction;

  /// Latitude do observador: negativa (hemisfério sul) espelha o
  /// disco, como o `flip` da versão web.
  final double latitude;

  /// Anel externo dourado com brilho, usado nas Luas pequenas
  /// (calendário e catálogo), como o box-shadow da web.
  final bool ring;

  const MoonPainter({
    required this.phaseFraction,
    this.latitude = -8.05,
    this.ring = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2;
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

    // Disco escuro de base, quase preto azulado como a sombra da web
    // (rgba(3,7,18,0.93) sobre a foto).
    canvas.drawCircle(center, r, Paint()..color = const Color(0xFF0A0E16));

    // Textura do disco escuro: manchas suaves de mares e crateras,
    // seed fixa.
    _texture(canvas, center, r, dark: true);

    // Parte iluminada: semicírculo do lado iluminado + elipse do
    // terminador, em tom prateado-creme com gradiente (limbo mais
    // claro), como a foto da web.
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

    // Anel dourado fino do disco (web: rgba(212,175,55,0.4)).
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
      oldDelegate.ring != ring;
}

/// Widget que desenha a Lua na fase de [date], com a orientação do
/// hemisfério de [latitude] (padrão Recife, hemisfério sul).
class MoonWidget extends StatelessWidget {
  final DateTime date;
  final double size;
  final double latitude;
  final bool ring;

  const MoonWidget({
    super.key,
    required this.date,
    this.size = 220,
    this.latitude = -8.05,
    this.ring = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: MoonPainter(
          phaseFraction: _phaseFraction(date),
          latitude: latitude,
          ring: ring,
        ),
      ),
    );
  }

  static double _phaseFraction(DateTime date) {
    const synodic = 29.530588853;
    final epoch = DateTime.utc(2000, 1, 6, 18, 14);
    final days = date.toUtc().difference(epoch).inMinutes / 1440.0;
    var age = days % synodic;
    if (age < 0) age += synodic;
    return age / synodic;
  }
}
