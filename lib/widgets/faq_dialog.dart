// Pop-up de ajuda em estilo FAQ: primeiro qual é o objetivo do app,
// depois as fases lunares, a conjunção, o hilal, o método de
// observação do Urjoon Al-Qadeem, o mapa de visibilidade, o critério
// Odeh 2006, o calendário de marcações, quem é o criador do app e o
// que diz a caligrafia do cabeçalho. O conteúdo existe nos 15 idiomas
// (ver lib/l10n/strings.dart, chaves faq*).

import 'package:flutter/material.dart';
import '../l10n/strings.dart';

/// Abre o pop-up de ajuda (FAQ) no idioma [languageCode].
Future<void> showFaqDialog(BuildContext context, String languageCode) {
  String tKey(String key) => t(key, languageCode);
  final sections = [
    ('faqPurposeTitle', 'faqPurposeBody'),
    ('faqPhasesTitle', 'faqPhasesBody'),
    ('faqConjunctionTitle', 'faqConjunctionBody'),
    ('faqHilalTitle', 'faqHilalBody'),
    ('faqUrjoonTitle', 'faqUrjoonBody'),
    ('faqMapTitle', 'faqMapBody'),
    ('faqOdehTitle', 'faqOdehBody'),
    ('faqCalendarTitle', 'faqCalendarBody'),
    ('faqCreatorTitle', 'faqCreatorBody'),
    ('faqCalligraphyTitle', 'faqCalligraphyBody'),
  ];
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      key: const Key('faqDialog'),
      title: Text(tKey('help')),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (titleKey, bodyKey) in sections) ...[
              Text(
                tKey(titleKey),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(tKey(bodyKey)),
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(tKey('close')),
        ),
      ],
    ),
  );
}
