// Formatação de datas com mês e ano (Allyson, 2026-12-11).
//
// Em português e espanhol, o "de" entre o mês e o ano fica em
// minúscula: "Dezembro de 2026", "Diciembre de 2026" — nunca
// "Dezembro De 2026". O intl já devolve o "de" minúsculo, mas o
// título do mês é mostrado com a primeira letra maiúscula, então a
// capitalização é feita só na primeira letra do texto, sem tocar
// nas outras palavras. Nos demais idiomas, nada muda.

import 'package:intl/intl.dart';

bool _isPortugueseOrSpanish(String languageCode) =>
    languageCode == 'pt' || languageCode == 'es';

/// Garante o "de" minúsculo entre mês e ano em português e
/// espanhol, sem mudar os outros idiomas.
String lowercaseDeInMonthYear(String formatted, String languageCode) {
  if (!_isPortugueseOrSpanish(languageCode)) return formatted;
  return formatted.replaceAll(' De ', ' de ');
}

/// Título de mês e ano ("Dezembro de 2026", "Diciembre de 2026",
/// "December 2026"): em português e espanhol, só a primeira letra
/// fica maiúscula e o "de" fica minúsculo; nos demais idiomas, o
/// texto do intl é devolvido como está.
String monthYearLabel(DateTime date, String languageCode) {
  final formatted = lowercaseDeInMonthYear(
    DateFormat.yMMMM(languageCode).format(date),
    languageCode,
  );
  if (!_isPortugueseOrSpanish(languageCode) || formatted.isEmpty) {
    return formatted;
  }
  return formatted[0].toUpperCase() + formatted.substring(1);
}

/// Data completa do topo do Início, como na web: em português e
/// espanhol com os dois "de" ("sexta-feira, 11 de dezembro de
/// 2026", "viernes, 11 de diciembre de 2026"); nos demais
/// idiomas, o formato longo do intl para o locale.
String fullDateLabel(DateTime date, String languageCode) {
  if (_isPortugueseOrSpanish(languageCode)) {
    return lowercaseDeInMonthYear(
      DateFormat("EEEE, d 'de' MMMM 'de' yyyy", languageCode).format(date),
      languageCode,
    );
  }
  return DateFormat.yMMMMEEEEd(languageCode).format(date);
}
