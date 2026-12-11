// Conversão para o calendário persa (Jalali / Solar Hijri), em
// camadas por era, como no calendário oficial iraniano:
//
// 1. Era Borji (1220–1303): antes da reforma de 1304, os meses eram
//    os signos do zodíaco e a duração de cada mês variava de 29 a 32
//    dias, conforme a passagem do Sol por cada signo. A tabela
//    [_borjiMonthLengths] guarda a duração de cada mês desses anos.
//    Os valores são fatos do calendário histórico: foram gerados
//    aqui a partir da longitude aparente do Sol (ingresso em cada
//    signo, com a regra do meio-dia no meridiano de Teerã, 52,5°E),
//    e conferidos pela continuidade do Nowruz e pelo padrão de anos
//    bissextos do período — nenhum código de terceiros foi copiado.
// 2. Era moderna (1304–1498): meses fixos (31×6, 30×5, Esfand 29/30)
//    e anos bissextos pela tabela oficial do Centro de Calendário
//    do Instituto de Geofísica da Universidade de Teerã
//    (KabiseShamsi1206-1498), em [_modernLeapYears].
// 3. Fora dessas eras: cálculo aritmético de reserva (ciclo de 33
//    anos, 8 bissextos por ciclo), sem travar ano nenhum — a época
//    persa é 622 e a conversão funciona para qualquer ano que o
//    DateTime represente, antes de 1220 e depois de 1498.
//
// Âncora absoluta: 1 Farvardin 1304 = 21 mar 1925 (primeiro Nowruz
// da era moderna). A soma dos anos Borji (1220–1303) e dos bissextos
// modernos fecha exatamente nessa âncora, então as três camadas são
// contínuas, sem salto nem dia repetido nas fronteiras.
//
// Calibration: verificado contra as âncoras 1 Farvardin 1403 =
// 20 mar 2024, 1 Farvardin 1404 = 21 mar 2025, 1 Farvardin 1405 =
// 21 mar 2026, 11 dez 2026 = 20 Azar 1405 e 1 jan 2026 = 11 Dey 1404
// (ver test/persian_calendar_test.dart).
//
// Como as traduções de meses islâmicos/lunares, os nomes dos meses
// persas devem ser revisados por um falante nativo antes de uma
// versão pública.

/// Uma data no calendário persa (Jalali).
class PersianDate {
  final int day;
  final int month; // 1 = Farvardin .. 12 = Esfand
  final int year;
  const PersianDate(this.day, this.month, this.year);

  @override
  bool operator ==(Object other) =>
      other is PersianDate &&
      other.day == day &&
      other.month == month &&
      other.year == year;

  @override
  int get hashCode => Object.hash(day, month, year);

  @override
  String toString() => '$day/$month/$year';
}

/// Nomes dos meses persas, como chaves de tradução em
/// lib/l10n/strings.dart.
const List<String> persianMonthKeys = [
  'persianFarvardin',
  'persianOrdibehesht',
  'persianKhordad',
  'persianTir',
  'persianMordad',
  'persianShahrivar',
  'persianMehr',
  'persianAban',
  'persianAzar',
  'persianDey',
  'persianBahman',
  'persianEsfand',
];

/// Primeiro e último ano da era Borji tabelada (meses zodiacais de
/// duração variável).
const int persianBorjiFirstYear = 1220;
const int persianBorjiLastYear = 1303;

/// Primeiro e último ano da era moderna coberta pela tabela oficial
/// de anos bissextos da Universidade de Teerã.
const int persianModernFirstYear = 1304;
const int persianModernLastYear = 1498;

/// Duração dos meses de cada ano Borji, de 1220 a 1303. Cada texto
/// tem 12 dígitos, um por mês, e o dígito é a duração menos 29
/// (0 = 29 dias, 1 = 30, 2 = 31, 3 = 32).
const List<String> _borjiMonthLengths = [
  '123231210101', // 1220
  '222232110101', // 1221
  '222322111011', // 1222
  '123222111011', // 1223
  '123222210101', // 1224
  '222232110101', // 1225
  '222322111011', // 1226
  '122322111011', // 1227
  '123222210011', // 1228
  '222232110101', // 1229
  '222322111011', // 1230
  '122322111011', // 1231
  '123222201011', // 1232
  '222232110101', // 1233
  '222322111011', // 1234
  '122322111011', // 1235
  '123222201011', // 1236
  '222231210101', // 1237
  '222322110111', // 1238
  '122322111011', // 1239
  '123222201011', // 1240
  '222231210101', // 1241
  '222322110101', // 1242
  '222322111011', // 1243
  '123222201011', // 1244
  '123231210101', // 1245
  '222322110101', // 1246
  '222322111011', // 1247
  '123222201011', // 1248
  '123231210101', // 1249
  '222322110101', // 1250
  '222322111011', // 1251
  '123222111011', // 1252
  '123231210101', // 1253
  '222232110101', // 1254
  '222322111011', // 1255
  '122322111011', // 1256
  '123222210101', // 1257
  '222232110101', // 1258
  '222322111011', // 1259
  '122322111011', // 1260
  '123222210101', // 1261
  '222232110101', // 1262
  '222322111011', // 1263
  '122322111011', // 1264
  '123222201011', // 1265
  '222232110101', // 1266
  '222322111011', // 1267
  '122322111011', // 1268
  '123222201011', // 1269
  '222231210101', // 1270
  '222322110111', // 1271
  '122322111011', // 1272
  '123222201011', // 1273
  '123231210101', // 1274
  '222322110110', // 1275
  '222322111011', // 1276
  '123222201011', // 1277
  '123231210101', // 1278
  '222322110101', // 1279
  '222322111011', // 1280
  '123222201011', // 1281
  '123231210101', // 1282
  '222232110101', // 1283
  '222322111011', // 1284
  '123222111011', // 1285
  '123222210101', // 1286
  '222232110101', // 1287
  '222322111011', // 1288
  '122322111011', // 1289
  '123222210101', // 1290
  '222232110101', // 1291
  '222322111011', // 1292
  '122322111011', // 1293
  '123222210101', // 1294
  '222232110101', // 1295
  '222322111011', // 1296
  '122322111011', // 1297
  '123222201011', // 1298
  '222231210101', // 1299
  '222322111011', // 1300
  '122322111011', // 1301
  '123222201011', // 1302
  '222231210101', // 1303
];

/// Anos bissextos da era moderna, 1304–1498, pela tabela oficial do
/// Centro de Calendário da Universidade de Teerã
/// (KabiseShamsi1206-1498).
const Set<int> _modernLeapYears = {
  1304, 1309, 1313, 1317, 1321, 1325, 1329, 1333, 1337, 1342, //
  1346, 1350, 1354, 1358, 1362, 1366, 1370, 1375, 1379, 1383, //
  1387, 1391, 1395, 1399, 1403, 1408, 1412, 1416, 1420, 1424, //
  1428, 1432, 1436, 1441, 1445, 1449, 1453, 1457, 1461, 1465, //
  1469, 1474, 1478, 1482, 1486, 1490, 1494, 1498,
};

/// Divisão com piso (para valores negativos também), ao contrário
/// do `~/` do Dart, que trunca para zero.
int _floorDiv(int a, int b) {
  final q = a ~/ b;
  return (a % b != 0 && (a < 0) != (b < 0)) ? q - 1 : q;
}

/// Dias desde 1970-01-01 de uma data gregoriana civil (algoritmo
/// civil de Howard Hinnant, aritmética inteira com piso).
int _daysFromCivil(int y, int m, int d) {
  final yy = m <= 2 ? y - 1 : y;
  final era = _floorDiv(yy, 400);
  final yoe = yy - era * 400; // [0, 399]
  final mp = (m + 9) % 12; // mar=0 .. fev=11
  final doy = (153 * mp + 2) ~/ 5 + d - 1;
  final doe = yoe * 365 + yoe ~/ 4 - yoe ~/ 100 + doy;
  return era * 146097 + doe - 719468;
}

/// Data gregoriana civil de um número de dias desde 1970-01-01
/// (inverso de [_daysFromCivil]).
DateTime _civilFromDays(int z) {
  final zz = z + 719468;
  final era = _floorDiv(zz, 146097);
  final doe = zz - era * 146097; // [0, 146096]
  final yoe =
      (doe - doe ~/ 1460 + doe ~/ 36524 - doe ~/ 146096) ~/ 365; // [0, 399]
  final y = yoe + era * 400;
  final doy = doe - (365 * yoe + yoe ~/ 4 - yoe ~/ 100);
  final mp = (5 * doy + 2) ~/ 153; // mar=0 .. fev=11
  final d = doy - (153 * mp + 2) ~/ 5 + 1;
  final m = mp < 10 ? mp + 3 : mp - 9;
  return DateTime.utc(m <= 2 ? y + 1 : y, m, d);
}

/// Bissexto pela regra aritmética de reserva (ciclo de 33 anos):
/// usada só fora das eras tabeladas. Ela coincide com todos os
/// bissextos tabelados de 1220 a 1498, então a fronteira entre a
/// tabela e a reserva não tem salto.
bool _arithmeticLeapYear(int jy) => (25 * jy + 11) % 33 < 8;

/// Quantidade de bissextos aritméticos em [0, n), para qualquer n.
int _arithmeticLeapsBefore(int n) {
  final cycles = _floorDiv(n, 33);
  final rest = n - cycles * 33; // [0, 32]
  var count = cycles * 8;
  for (var r = 0; r < rest; r++) {
    if (_arithmeticLeapYear(r)) count++;
  }
  return count;
}

/// Verdadeiro quando o ano persa [jy] é bissexto (366 dias): pela
/// tabela Borji em 1220–1303, pela tabela oficial em 1304–1498 e
/// pela regra aritmética fora dessas eras.
bool isPersianLeapYear(int jy) {
  if (jy >= persianBorjiFirstYear && jy <= persianBorjiLastYear) {
    return _borjiYearLength(jy) == 366;
  }
  if (jy >= persianModernFirstYear && jy <= persianModernLastYear) {
    return _modernLeapYears.contains(jy);
  }
  return _arithmeticLeapYear(jy);
}

int _borjiYearLength(int jy) {
  final row = _borjiMonthLengths[jy - persianBorjiFirstYear];
  var sum = 0;
  for (var i = 0; i < 12; i++) {
    sum += 29 + (row.codeUnitAt(i) - 0x30);
  }
  return sum;
}

/// Comprimento de um mês persa. Na era Borji varia de 29 a 32 dias;
/// fora dela, 31 dias nos 6 primeiros meses, 30 nos 5 seguintes e
/// 29/30 em Esfand.
int persianMonthLength(int year, int month) {
  if (year >= persianBorjiFirstYear && year <= persianBorjiLastYear) {
    final row = _borjiMonthLengths[year - persianBorjiFirstYear];
    return 29 + (row.codeUnitAt(month - 1) - 0x30);
  }
  if (month <= 6) return 31;
  if (month <= 11) return 30;
  return isPersianLeapYear(year) ? 30 : 29;
}

/// Bissextos no intervalo [a, b) de anos persas (a <= b), somando
/// cada era pela sua própria regra.
int _leapsInRange(int a, int b) {
  var count = 0;
  // Era Borji.
  final borjiA = a < persianBorjiFirstYear ? persianBorjiFirstYear : a;
  final borjiB = b > persianBorjiLastYear + 1 ? persianBorjiLastYear + 1 : b;
  for (var y = borjiA; y < borjiB; y++) {
    if (_borjiYearLength(y) == 366) count++;
  }
  // Era moderna tabelada.
  final modernA = a < persianModernFirstYear ? persianModernFirstYear : a;
  final modernB = b > persianModernLastYear + 1 ? persianModernLastYear + 1 : b;
  for (var y = modernA; y < modernB; y++) {
    if (_modernLeapYears.contains(y)) count++;
  }
  // Reserva aritmética: o que sobra antes de 1220 e depois de 1498.
  if (a < persianBorjiFirstYear) {
    final end = b < persianBorjiFirstYear ? b : persianBorjiFirstYear;
    count += _arithmeticLeapsBefore(end) - _arithmeticLeapsBefore(a);
  }
  if (b > persianModernLastYear + 1) {
    final start = a > persianModernLastYear + 1 ? a : persianModernLastYear + 1;
    count += _arithmeticLeapsBefore(b) - _arithmeticLeapsBefore(start);
  }
  return count;
}

/// Número de dias (desde 1970-01-01) de 1 Farvardin do ano [jy],
/// ancorado em 1 Farvardin 1304 = 21 mar 1925.
int _yearStartDay(int jy) {
  final anchor = _daysFromCivil(1925, 3, 21);
  if (jy >= persianModernFirstYear) {
    return anchor +
        365 * (jy - persianModernFirstYear) +
        _leapsInRange(persianModernFirstYear, jy);
  }
  return anchor -
      365 * (persianModernFirstYear - jy) -
      _leapsInRange(jy, persianModernFirstYear);
}

/// Converte uma data gregoriana para a data persa (Jalali).
PersianDate gregorianToPersian(DateTime date) {
  final day = _daysFromCivil(date.year, date.month, date.day);
  var jy = date.year - 621;
  while (day < _yearStartDay(jy)) {
    jy--;
  }
  while (day >= _yearStartDay(jy + 1)) {
    jy++;
  }
  var dayOfYear = day - _yearStartDay(jy); // 0 = 1 Farvardin
  var jm = 1;
  while (dayOfYear >= persianMonthLength(jy, jm)) {
    dayOfYear -= persianMonthLength(jy, jm);
    jm++;
  }
  return PersianDate(dayOfYear + 1, jm, jy);
}

/// Converte uma data persa (Jalali) para a data gregoriana.
DateTime persianToGregorian(int jy, int jm, int jd) {
  var day = _yearStartDay(jy) + jd - 1;
  for (var m = 1; m < jm; m++) {
    day += persianMonthLength(jy, m);
  }
  return _civilFromDays(day);
}
