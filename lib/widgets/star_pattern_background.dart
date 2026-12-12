// Fundo com o padrão de estrelas da versão web do Al-Qamar
// Sighting: ladrilho de 72×72 px repetido, estrela alongada de
// oito pontas (quatro pontas longas nos eixos) com círculo central,
// só o contorno dourado a 5,5% de opacidade sobre o azul-marinho.
// No APK o fundo era azul liso, uma das divergências que Allyson
// apontou ao comparar o app instalado com a web (2026-12-11).
//
// Desenhado com CustomPainter (sem asset de imagem), atrás do
// conteúdo de todas as telas, como na web. Nos temas claros o
// contorno usa a cor de acento do tema com a mesma opacidade baixa.

import 'package:flutter/material.dart';

/// Envolve [child] com o fundo padrão do app: cor de fundo do tema
/// mais o ladrilho tênue de estrelas da versão web.
class StarPatternBackground extends StatelessWidget {
  final Widget child;

  const StarPatternBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(color: theme.scaffoldBackgroundColor),
      child: Stack(
        children: [
          // Camada própria: o padrão é pintado uma vez e a rolagem
          // do conteúdo não o repinta (fluidez, Allyson, 2026-12-11).
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _StarPatternPainter(
                  lineColor: theme.colorScheme.primary.withOpacity(0.055),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _StarPatternPainter extends CustomPainter {
  final Color lineColor;

  const _StarPatternPainter({required this.lineColor});

  @override
  void paint(Canvas canvas, Size size) {
    // Mesmo ladrilho SVG da web: 72×72, estrela
    // M36 6 L44 28 L66 36 L44 44 L36 66 L28 44 L6 36 L28 28 Z
    // com círculo central de raio 7.
    const tile = 72.0;
    final paint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    const points = [
      Offset(36, 6),
      Offset(44, 28),
      Offset(66, 36),
      Offset(44, 44),
      Offset(36, 66),
      Offset(28, 44),
      Offset(6, 36),
      Offset(28, 28),
    ];
    for (var y = 0.0; y < size.height + tile; y += tile) {
      for (var x = 0.0; x < size.width + tile; x += tile) {
        final path = Path();
        for (var i = 0; i < points.length; i++) {
          final p = points[i] + Offset(x, y);
          if (i == 0) {
            path.moveTo(p.dx, p.dy);
          } else {
            path.lineTo(p.dx, p.dy);
          }
        }
        path.close();
        canvas.drawPath(path, paint);
        canvas.drawCircle(Offset(x + 36, y + 36), 7, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _StarPatternPainter oldDelegate) =>
      oldDelegate.lineColor != lineColor;
}
