// Tabular (civil) Islamic calendar conversion.
//
// Uses the Kuwaiti algorithm (the standard tabular Islamic calendar,
// 30-year cycle with 11 leap years). It is the *tabular* calendar:
// real months begin with the sighted hilal, so a tabular date can
// differ by one day from the observed start of a month in any given
// country. The app labels Hijri dates as tabular where they are shown.
//
// Calibration: the Kuwaiti day-count below is used with (jd + 1),
// verified against the tabular anchors 1 Muharram 1447 = 26 Jun 2025,
// 1 Muharram 1448 = 16 Jun 2026 and 1 Rajab 1448 = 10 Dec 2026
// (see test/hijri_calendar_test.dart).
//
// Ajuste do usuário ("Cálculo da Hégira", Allyson, 2026-12-13):
// Configurações > Calendário tem uma barra de -2 a 2 (padrão 0)
// que desloca o calendário da Hégira inteiro. Sinal: positivo
// AVANÇA a data Hijri mostrada (com +1, hoje aparece um dia Hijri
// depois do tabular); negativo volta. Na prática,
// gregorianToHijri(data, offsetDays: n) converte (data + n dias) e
// hijriMonthStart(..., offsetDays: n) devolve o início tabular
// menos n dias, então ida e volta continuam consistentes e os
// comprimentos dos meses (29/30) não mudam — só a rotulagem Hijri
// das datas gregorianas absolutas se desloca.

/// A date in the Islamic (Hijri) calendar.
class HijriDate {
  final int day;
  final int month; // 1 = Muharram .. 12 = Dhul-Hijjah
  final int year;
  const HijriDate(this.day, this.month, this.year);

  @override
  String toString() => '$day/$month/$year AH';
}

/// Hijri month names, as translation keys in lib/l10n/strings.dart.
const List<String> hijriMonthKeys = [
  'hijriMuharram',
  'hijriSafar',
  'hijriRabiAwwal',
  'hijriRabiThani',
  'hijriJumadaUla',
  'hijriJumadaAkhirah',
  'hijriRajab',
  'hijriShaban',
  'hijriRamadan',
  'hijriShawwal',
  'hijriDhulQadah',
  'hijriDhulHijjah',
];

/// Length of a Hijri month in the tabular calendar (29 or 30 days).
int hijriMonthLength(int year, int month) {
  // Odd months have 30 days, even months 29, except Dhul-Hijjah
  // (month 12), which has 30 days in a leap year.
  if (month == 12) return _isHijriLeapYear(year) ? 30 : 29;
  return month.isOdd ? 30 : 29;
}

bool _isHijriLeapYear(int year) {
  // Leap years in the 30-year cycle: 2, 5, 7, 10, 13, 16, 18, 21, 24, 26, 29.
  const leapYears = {2, 5, 7, 10, 13, 16, 18, 21, 24, 26, 29};
  return leapYears.contains(year % 30);
}

/// Julian Day Number of a Gregorian civil date (day number starting
/// at noon UTC, Fliegel-Van Flandern formula).
int _gregorianToJd(int year, int month, int day) {
  final a = (14 - month) ~/ 12;
  final y = year + 4800 - a;
  final m = month + 12 * a - 3;
  return day +
      ((153 * m + 2) ~/ 5) +
      365 * y +
      y ~/ 4 -
      y ~/ 100 +
      y ~/ 400 -
      32045;
}

/// Gregorian civil date for a Julian Day Number.
DateTime _jdToGregorian(int jd) {
  var l = jd + 68569;
  final n = (4 * l) ~/ 146097;
  l = l - (146097 * n + 3) ~/ 4;
  final i = (4000 * (l + 1)) ~/ 1461001;
  l = l - (1461 * i) ~/ 4 + 31;
  final j = (80 * l) ~/ 2447;
  final day = l - (2447 * j) ~/ 80;
  l = j ~/ 11;
  final month = j + 2 - 12 * l;
  final year = 100 * (n - 49) + i + l;
  return DateTime.utc(year, month, day);
}

/// Limites do ajuste "Cálculo da Hégira" (dias).
const int kHijriOffsetMin = -2;
const int kHijriOffsetMax = 2;
const int kHijriOffsetDefault = 0;

/// Limita um ajuste qualquer ao intervalo -2..2 da barra.
int clampHijriOffset(int offsetDays) =>
    offsetDays.clamp(kHijriOffsetMin, kHijriOffsetMax);

/// Converts a Gregorian date to the tabular Hijri date, shifted by
/// the user's "Cálculo da Hégira" adjustment: positive
/// [offsetDays] advances the Hijri date shown (converts
/// date + offsetDays), negative moves it back. 0 is the plain
/// tabular calendar.
HijriDate gregorianToHijri(DateTime date, {int offsetDays = 0}) {
  final shifted = DateTime.utc(date.year, date.month, date.day)
      .add(Duration(days: clampHijriOffset(offsetDays)));
  // The Kuwaiti algorithm counts from the Julian day number; the +1
  // aligns it with the tabular anchors (see the file header).
  final jd = _gregorianToJd(shifted.year, shifted.month, shifted.day) + 1;
  var l = jd - 1948440 + 10632;
  final n = (l - 1) ~/ 10631;
  l = l - 10631 * n + 354;
  final j = ((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719) +
      (l ~/ 5670) * ((43 * l) ~/ 15238);
  l = l -
      ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) -
      (j ~/ 16) * ((15238 * j) ~/ 43) +
      29;
  final month = (24 * l) ~/ 709;
  final day = l - (709 * month) ~/ 24;
  final year = 30 * n + j - 30;
  return HijriDate(day, month, year);
}

/// Gregorian date of a Hijri date (tabular), inverse of
/// [gregorianToHijri] for the same [offsetDays]: with a positive
/// adjustment the Hijri month starts that many Gregorian days
/// earlier, so gregorianToHijri of the result gives the date back.
DateTime hijriToGregorian(
  int hijriYear,
  int hijriMonth,
  int hijriDay, {
  int offsetDays = 0,
}) {
  final jd = _hijriToJd(hijriYear, hijriMonth, hijriDay);
  return _jdToGregorian(jd)
      .subtract(Duration(days: clampHijriOffset(offsetDays)));
}

/// Gregorian date of the 1st day of a Hijri month (tabular),
/// shifted by the user's adjustment (see [hijriToGregorian]).
DateTime hijriMonthStart(
  int hijriYear,
  int hijriMonth, {
  int offsetDays = 0,
}) =>
    hijriToGregorian(hijriYear, hijriMonth, 1, offsetDays: offsetDays);

int _hijriToJd(int year, int month, int day) {
  // Ceiling of 29.5 * (month - 1) without floating point.
  final monthDays = (59 * (month - 1) + 1) ~/ 2;
  return day +
      monthDays +
      (year - 1) * 354 +
      (3 + 11 * year) ~/ 30 +
      1948439 -
      1;
}
