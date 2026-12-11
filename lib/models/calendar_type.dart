// Tipo de calendário das datas no Calendário (Allyson, 2026-12-11):
// Gregoriano, Hijrah ou Persa (Jalali). A escolha fica em
// Configurações > Interface > "Calendário" (subtítulo "Tipo") e é
// salva em SharedPreferences na chave `calendar_type`. Ela muda só
// as datas mostradas no Calendário: o número de cada dia e o nome
// do mês passam a ser do sistema escolhido, mas a grade continua
// sendo do mês gregoriano e os registros (visualizada/não
// visualizada e fotos) continuam atrelados à data gregoriana do dia.

/// Valores salvos em SharedPreferences (`calendar_type`).
const String calendarGregorian = 'gregorian';
const String calendarHijri = 'hijri';
const String calendarPersian = 'persian';

/// Tipo padrão: Gregoriano.
const String calendarTypeDefault = calendarGregorian;

/// Todos os tipos, na ordem em que aparecem no seletor.
const List<String> allCalendarTypes = [
  calendarGregorian,
  calendarHijri,
  calendarPersian,
];

/// Chave de string (lib/l10n/strings.dart) com o nome de cada tipo.
String calendarTypeLabelKey(String type) {
  switch (type) {
    case calendarHijri:
      return 'calendarHijri';
    case calendarPersian:
      return 'calendarPersian';
    case calendarGregorian:
    default:
      return 'calendarGregorian';
  }
}

/// Verdadeiro quando [type] é um tipo de calendário válido.
bool isValidCalendarType(String type) => allCalendarTypes.contains(type);
