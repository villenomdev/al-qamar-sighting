// Cartão da citação do Alcorão (Surah Al-Baqarah 189), com a
// mesma aparência de sempre: Card do tema, pequeno losango
// dourado no topo ao centro, texto serifado centrado e a
// referência em dourado abaixo. Ficava no fim do Calendário e
// Allyson pediu para mover para a parte de baixo do Início,
// abaixo do símbolo circular de atualizar/GPS (2026-12-11). O
// texto em português é exatamente o dele; os 15 idiomas e o
// versículo original em árabe continuam nas strings.

import 'package:flutter/material.dart';

import '../l10n/strings.dart';

class QuranQuoteCard extends StatelessWidget {
  final String languageCode;

  const QuranQuoteCard({super.key, required this.languageCode});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      key: const Key('quranQuote'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Transform.rotate(
              angle: 0.7853981633974483,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  border: Border.all(color: scheme.primary),
                  color: scheme.primary.withOpacity(0.25),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              t('calendarQuote', languageCode),
              style: const TextStyle(
                fontFamily: 'serif',
                fontSize: 18.36,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              '— ${t('calendarQuoteRef', languageCode)}',
              style: TextStyle(
                fontSize: 12.24,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.6,
                color: scheme.tertiary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
