// Desenho realista da Lua com CustomPainter.
//
// O disco é desenhado com o terminador correto conforme a fração iluminada
// e o sentido crescente/minguante, mais uma textura leve de crateras
// (pontos pseudoaleatórios com seed fixa, para a Lua ser igual em toda
// renderização) e um brilho dourado suave.

import 'dart:math' as math;
import 'package:flutter/material.dart';

class MoonPainter extends CustomPainter {
  /// Fração da fase lunar, de 0 a 1 (0 = Lua nova, 0,5 = Lua cheia).
  final double phaseFraction;

  /// Cor base da parte iluminada (dourada por padrão, no tema do app).
  final Color litColor;

  /// Cor da parte escura do disco.
  final Color darkColor;

  const MoonPainter({
    required this.phaseFraction,
    this.litColor = const Color(0xFFD4AF37),
    this.darkColor = const Color(0xFF1B2A4A),
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2;

    // Brilho dourado suave ao redor do disco.
    final glow = Paint()
      ..color = litColor.withOpacity(0.18)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    canvas.drawCircle(center, r * 1.02, glow);

    // Disco escuro (base).
    canvas.drawCircle(
      center,
      r,
      Paint()..color = darkColor,
    );

    // Parte iluminada: semicírculo do lado iluminado + arco do terminador.
    final f = phaseFraction % 1.0;
    final waxing = f < 0.5;
    final c = math.cos(2 * math.pi * f);
    final rx = r * c.abs();

    final litPath = Path();
    if (waxing) {
      // Lado direito iluminado: do topo à base pelo limbo direito.
      litPath.moveTo(center.dx, center.dy - r);
      litPath.arcTo(
        Rect.fromCircle(center: center, radius: r),
        -math.pi / 2,
        math.pi,
        false,
      );
      // Volta pela elipse do terminador. Crescente (cos > 0): a elipse
      // acompanha o limbo direito; gibosa (cos < 0): abre para o lado escuro.
      litPath.arcTo(
        Rect.fromCenter(center: center, width: 2 * rx, height: 2 * r),
        math.pi / 2,
        c > 0 ? -math.pi : math.pi,
        false,
      );
    } else {
      // Lado esquerdo iluminado: do topo à base pelo limbo esquerdo.
      litPath.moveTo(center.dx, center.dy - r);
      litPath.arcTo(
        Rect.fromCircle(center: center, radius: r),
        -math.pi / 2,
        -math.pi,
        false,
      );
      // Volta pela elipse do terminador (sentido inverso ao crescente).
      litPath.arcTo(
        Rect.fromCenter(center: center, width: 2 * rx, height: 2 * r),
        math.pi / 2,
        c > 0 ? math.pi : -math.pi,
        false,
      );
    }
    litPath.close();

    // O caminho já cobre os extremos: em f = 0 (Lua nova) a área
    // iluminada é zero; em f = 0,5 (Lua cheia) cobre o disco inteiro.
    canvas.drawPath(litPath, Paint()..color = litColor);

    // Textura de crateras: pontos pseudoaleatórios com seed fixa.
    final random = math.Random(42);
    final craterPaint = Paint()..color = Colors.black.withOpacity(0.18);
    final craterLight = Paint()..color = Colors.white.withOpacity(0.10);
    for (var i = 0; i < 26; i++) {
      final angle = random.nextDouble() * 2 * math.pi;
      final dist = math.sqrt(random.nextDouble()) * r * 0.82;
      final cx = center.dx + math.cos(angle) * dist;
      final cy = center.dy + math.sin(angle) * dist;
      final craterR = r * (0.03 + random.nextDouble() * 0.07);
      canvas.drawCircle(Offset(cx, cy), craterR, craterPaint);
      canvas.drawCircle(
        Offset(cx - craterR * 0.2, cy - craterR * 0.2),
        craterR * 0.7,
        craterLight,
      );
    }

    // Contorno fino dourado.
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = litColor.withOpacity(0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant MoonPainter oldDelegate) =>
      oldDelegate.phaseFraction != phaseFraction ||
      oldDelegate.litColor != litColor ||
      oldDelegate.darkColor != darkColor;
}

/// Widget que desenha a Lua na fase de [date].
class MoonWidget extends StatelessWidget {
  final DateTime date;
  final double size;
  final Color litColor;
  final Color darkColor;

  const MoonWidget({
    super.key,
    required this.date,
    this.size = 220,
    this.litColor = const Color(0xFFD4AF37),
    this.darkColor = const Color(0xFF1B2A4A),
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: MoonPainter(
          phaseFraction: _phaseFraction(date),
          litColor: litColor,
          darkColor: darkColor,
        ),
      ),
    );
  }

  // Idade/fração calculadas aqui para o widget não depender do motor
  // astronômico diretamente; a tela inicial usa o motor completo.
  static double _phaseFraction(DateTime date) {
    const synodic = 29.530588853;
    final epoch = DateTime.utc(2000, 1, 6, 18, 14);
    final days = date.toUtc().difference(epoch).inMinutes / 1440.0;
    var age = days % synodic;
    if (age < 0) age += synodic;
    return age / synodic;
  }
}
