// Cartão "Datas das fases" idêntico ao da versão web (Allyson,
// 2026-12-11): mesmo cartão na tela inicial e no catálogo do
// Calendário — padding 20×16, raio 16, borda 1px, título serifado
// dourado de 18,36px, linhas com padding vertical de 10px, gap de
// 12px, divisória de 1px só entre as linhas, nome da fase em
// 15,3px à esquerda e data serifada dourada de 15,3px encostada à
// direita. Os tamanhos acompanham a Fonte das Configurações pela
// escala do tema (na Fonte padrão são os valores da web).
//
// Na tela inicial a data nunca quebra (nowrap, como na web) e os
// nomes que cabem numa linha na web ficam numa linha, encolhendo
// com FittedBox na Fonte máxima ou em tela estreita em vez de
// quebrar ou truncar; só o "Início do próximo mês (previsto)",
// que na web também quebra, pode ir para duas linhas. No
// Calendário cada linha tem o disco lunar de 36px à esquerda e a
// data pode quebrar dentro de 45% da largura, como na web.
// Nenhum dos dois cartões mostra descrição do Urjoon al-qadeem —
// só o nome e a data, como na web.

import 'package:flutter/material.dart';

/// Uma linha do cartão: nome da fase, data já formatada e, no
/// catálogo do Calendário, o disco lunar à esquerda.
class PhaseDateRowData {
  final String label;
  final String date;
  final Widget? leading;
  final Key? rowKey;

  /// Só o "Início do próximo mês (previsto)" da tela inicial pode
  /// quebrar em duas linhas, como na web; os demais nomes ficam
  /// numa linha, encolhendo se preciso.
  final bool allowLabelWrap;

  const PhaseDateRowData({
    required this.label,
    required this.date,
    this.leading,
    this.rowKey,
    this.allowLabelWrap = false,
  });
}

class PhaseDatesCard extends StatelessWidget {
  final String title;

  /// Mês exibido à direita do título, só no catálogo do
  /// Calendário, como na web.
  final String? monthLabel;
  final List<PhaseDateRowData> rows;

  /// Catálogo do Calendário: linhas centradas verticalmente e
  /// data podendo quebrar em até 45% da largura. Na tela inicial
  /// as linhas alinham pela linha de base e a data nunca quebra.
  final bool catalog;

  const PhaseDatesCard({
    super.key,
    required this.title,
    required this.rows,
    this.monthLabel,
    this.catalog = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Unidade da escala de fonte do tema: na Fonte padrão vale
    // 1,02 e os tamanhos abaixo são os da web (18,36 / 15,3 /
    // 14,28); na Fonte 18 crescem na mesma proporção da web.
    final unit = (theme.textTheme.bodyMedium?.fontSize ?? 14) / 14;
    final titleStyle = TextStyle(
      fontFamily: 'serif',
      fontSize: 18 * unit,
      height: 28.56 / 18.36,
      fontWeight: FontWeight.w700,
      color: theme.colorScheme.tertiary,
    );
    final monthStyle = TextStyle(
      fontFamily: 'serif',
      fontSize: 14 * unit,
      height: 20.4 / 14.28,
      fontWeight: FontWeight.w400,
      color: theme.colorScheme.onSurfaceVariant,
    );
    final labelStyle = TextStyle(
      fontSize: 15 * unit,
      height: 1.4,
      fontWeight: FontWeight.w400,
      color: theme.colorScheme.onSurface,
    );
    final dateStyle = TextStyle(
      fontFamily: 'serif',
      fontSize: 15 * unit,
      height: 1.4,
      fontWeight: FontWeight.w400,
      color: theme.colorScheme.tertiary,
    );

    Widget label(PhaseDateRowData row) {
      if (row.allowLabelWrap) {
        return Text(row.label, style: labelStyle, maxLines: 2);
      }
      // Uma linha só, como na web: encolhe para caber em vez de
      // quebrar ou truncar com reticências.
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            row.label,
            style: labelStyle,
            softWrap: false,
            maxLines: 1,
          ),
        ),
      );
    }

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final contentWidth = constraints.maxWidth;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (monthLabel == null)
                  Text(title, style: titleStyle)
                else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(child: Text(title, style: titleStyle)),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerEnd,
                            child: Text(
                              monthLabel!,
                              style: monthStyle,
                              softWrap: false,
                              maxLines: 1,
                              textAlign: TextAlign.right,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 8),
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      thickness: 1,
                      color: theme.dividerColor,
                    ),
                  Padding(
                    key: rows[i].rowKey,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      crossAxisAlignment: catalog
                          ? CrossAxisAlignment.center
                          : CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        if (rows[i].leading != null) ...[
                          rows[i].leading!,
                          const SizedBox(width: 12),
                        ],
                        Expanded(child: label(rows[i])),
                        const SizedBox(width: 12),
                        if (catalog)
                          ConstrainedBox(
                            constraints:
                                BoxConstraints(maxWidth: contentWidth * 0.45),
                            child: Text(
                              rows[i].date,
                              style: dateStyle,
                              textAlign: TextAlign.right,
                            ),
                          )
                        else
                          ConstrainedBox(
                            constraints:
                                BoxConstraints(maxWidth: contentWidth * 0.62),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerEnd,
                              child: Text(
                                rows[i].date,
                                style: dateStyle,
                                softWrap: false,
                                maxLines: 1,
                                textAlign: TextAlign.right,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
