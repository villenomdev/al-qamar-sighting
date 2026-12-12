// Pop-up de ajuda em estilo FAQ, alinhado à versão web: painel
// ancorado embaixo (cantos superiores arredondados), título serifado
// dourado, botão fechar circular e acordeão com divisórias — uma
// pergunta aberta por vez, a primeira aberta ao abrir. Conteúdo nos
// 15 idiomas (lib/l10n/strings.dart, chaves faq*).

import 'package:flutter/material.dart';
import '../l10n/strings.dart';

/// Abre o pop-up de ajuda (FAQ) no idioma [languageCode].
Future<void> showFaqDialog(BuildContext context, String languageCode) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _FaqSheet(languageCode: languageCode),
  );
}

class _FaqSheet extends StatefulWidget {
  final String languageCode;
  const _FaqSheet({required this.languageCode});

  @override
  State<_FaqSheet> createState() => _FaqSheetState();
}

class _FaqSheetState extends State<_FaqSheet> {
  int _openIndex = 0;

  static const _sections = [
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    String tKey(String key) => t(key, widget.languageCode);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.92,
        ),
        child: Padding(
          key: const Key('faqDialog'),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      tKey('faqTitle'),
                      style:
                          theme.textTheme.titleLarge?.copyWith(fontSize: 20.4),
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
                      tooltip: tKey('close'),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < _sections.length; i++) ...[
                        if (i > 0) Divider(height: 1, color: scheme.outline),
                        InkWell(
                          onTap: () => setState(
                              () => _openIndex = _openIndex == i ? -1 : i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    tKey(_sections[i].$1),
                                    style: TextStyle(
                                      fontSize: 15.3,
                                      fontWeight: _openIndex == i
                                          ? FontWeight.w600
                                          : FontWeight.normal,
                                      color: _openIndex == i
                                          ? scheme.tertiary
                                          : scheme.onSurface,
                                    ),
                                  ),
                                ),
                                AnimatedRotation(
                                  turns: _openIndex == i ? 0.5 : 0,
                                  duration: const Duration(milliseconds: 200),
                                  child: Icon(Icons.keyboard_arrow_down,
                                      size: 17, color: scheme.primary),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_openIndex == i)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Text(
                              tKey(_sections[i].$2),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                                height: 1.5,
                              ),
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
      ),
    );
  }
}
