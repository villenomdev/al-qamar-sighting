// Ícone de ajuda "?" dentro de um rub el hizb — a estrela islâmica
// de oito pontas formada por dois quadrados sobrepostos (um deles
// girado 45°). Desenho em dourado sobre azul-marinho, no estilo do app.
//
// Desde 2026-12-11 o "?" não é mais um caractere de texto: ele é
// desenhado à mão (gancho curvo + ponto), com um halo suave atrás e
// um círculo fino emoldurando-o dentro da estrela, para ficar bonito
// e bem centralizado em qualquer tamanho — inclusive como ícone da
// aba FAQ na navegação inferior (24 px).

import 'dart:math' as math;

import 'package:flutter/material.dart';

/// O rub el hizb com o "?" dentro, como ícone (sem botão).
/// Usado na aba FAQ da navegação inferior; o tamanho padrão é 24 px,
/// igual aos outros ícones da barra.
class RubElHizbIcon extends StatelessWidget {
  final double size;
  final Color? color;

  const RubElHizbIcon({
    super.key,
    this.size = 24,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        size: Size(size, size),
        painter: _RubElHizbPainter(
          // Sem cor explícita, segue o IconTheme do contexto — é ele
          // que a navegação inferior usa para pintar a aba ativa de
          // dourado e as inativas de bege-acinzentado. Antes, o
          // padrão era sempre o dourado do tema, por isso o ícone do
          // FAQ ficava dourado mesmo com a aba inativa (2026-12-10).
          color: color ??
              IconTheme.of(context).color ??
              Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}

/// Botão redondo com "?" dentro de um rub el hizb dourado.
class RubElHizbHelpButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String tooltip;

  const RubElHizbHelpButton({
    super.key,
    required this.onPressed,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: const Key('faqButton'),
      tooltip: tooltip,
      onPressed: onPressed,
      icon: const RubElHizbIcon(size: 40),
    );
  }
}

/// Desenha o rub el hizb: dois quadrados concêntricos, um girado 45°,
/// só com o contorno dourado, mais um círculo fino emoldurando o "?"
/// e o "?" desenhado à mão (gancho curvo + ponto) no centro.
class _RubElHizbPainter extends CustomPainter {
  final Color color;

  _RubElHizbPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final center = Offset(size.width / 2, size.height / 2);

    // Estrela: dois quadrados concêntricos, um girado 45°.
    final starPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.05
      ..strokeJoin = StrokeJoin.round;
    // Metade do lado do quadrado: a estrela cabe no círculo de raio
    // ~19 px (num ícone de 40 px), com os cantos do quadrado girado
    // tocando a borda.
    final halfSide = s / 2 * 0.68;
    Path square(double rotation) {
      final path = Path();
      for (var i = 0; i < 4; i++) {
        final angle = rotation + i * math.pi / 2;
        final point = center +
            Offset(math.cos(angle), math.sin(angle)) * halfSide * math.sqrt2;
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      path.close();
      return path;
    }

    canvas.drawPath(square(math.pi / 4), starPaint);
    canvas.drawPath(square(0), starPaint);

    // Círculo fino emoldurando o "?" dentro da estrela.
    final circlePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.03;
    canvas.drawCircle(center, s * 0.30, circlePaint);

    // "?": gancho curvo + ponto, desenhados numa caixa de 24×24
    // (como um ícone Material) e escalados para caber dentro do
    // círculo, com o centro do desenho alinhado ao centro da estrela.
    // O gancho vai de (9.2, 9.2) até a ponta (12.5, 16.2); o ponto
    // fica em (12.5, 19.3). Centro do desenho: ~(13.1, 12.7).
    final qScale = s * 0.58 / 24;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(qScale);
    canvas.translate(-13.1, -12.7);
    final hook = Path()
      ..moveTo(9.2, 9.2)
      ..cubicTo(9.2, 6.2, 11.4, 4.6, 13.4, 4.9)
      ..cubicTo(15.8, 5.3, 17.1, 7.1, 17.0, 9.3)
      ..cubicTo(16.9, 11.3, 15.3, 12.3, 14.0, 13.3)
      ..cubicTo(13.0, 14.1, 12.5, 14.9, 12.5, 16.2);
    // Halo suave atrás do gancho, para o "?" ler bem sobre o azul.
    final haloPaint = Paint()
      ..color = color.withOpacity(0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4 * 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(hook, haloPaint);
    final qPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(hook, qPaint);
    final dotPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    canvas.drawCircle(const Offset(12.5, 19.3), 1.5, dotPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RubElHizbPainter oldDelegate) =>
      oldDelegate.color != color;
}
