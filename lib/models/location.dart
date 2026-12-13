// Location model for the Al-Qamar Sighting location picker.
//
// The user picks a country (196 in lib/data/locations.dart) and then a
// city of that country, or enters a custom location of their own
// (name + latitude/longitude). The choice is persisted by
// LocationStore and drives every Moon calculation in the app (home
// rise/set times, the map's "you are here" marker, and the local
// time shown for events).

/// A city with approximate centre coordinates.
class City {
  final String name;
  final double latitude;
  final double longitude;
  const City(this.name, this.latitude, this.longitude);
}

/// A country with its main cities. The first city is the capital.
class Country {
  final String name;
  final String code;
  final String namePt;
  final List<City> cities;
  const Country(this.name, this.code, this.namePt, this.cities);
}

/// The user's selected observation location: either a city of one of
/// the 196 countries, or a custom location typed by the user.
class AppLocation {
  final String countryCode;
  final String countryName;
  final String cityName;
  final double latitude;
  final double longitude;

  /// True when the user typed the name and coordinates themselves
  /// (countryCode is then 'CUSTOM' and [cityName] is the typed name).
  final bool isCustom;

  /// True until the user defines a location. The coordinates are a
  /// neutral calculation fallback only and must never be displayed
  /// as a real place or marked on the map.
  final bool isUnknown;

  /// Explicit UTC offset chosen by the user for a custom location
  /// (the "Fuso horário" field of the web location card). Null means
  /// derive it from country/longitude.
  final double? utcOffsetHours;

  const AppLocation({
    required this.countryCode,
    required this.countryName,
    required this.cityName,
    required this.latitude,
    required this.longitude,
    this.isCustom = false,
    this.isUnknown = false,
    this.utcOffsetHours,
  });

  /// A location typed by the user: [name] and coordinates, with no
  /// country attached. All Moon data is computed for these
  /// coordinates, exactly like for a city.
  factory AppLocation.custom({
    required String name,
    required double latitude,
    required double longitude,
    double? utcOffsetHours,
  }) {
    return AppLocation(
      countryCode: 'CUSTOM',
      countryName: '',
      cityName: name,
      latitude: latitude,
      longitude: longitude,
      isCustom: true,
      utcOffsetHours: utcOffsetHours,
    );
  }

  /// No location defined yet (first open). Displayed as the
  /// localized "Desconhecido"/"Unknown", never as a place.
  static const AppLocation unknown = AppLocation(
    countryCode: '',
    countryName: '',
    cityName: '',
    latitude: 0,
    longitude: 0,
    isUnknown: true,
    utcOffsetHours: 0,
  );

  bool get isDefined => !isUnknown;

  /// Recife, Brazil. Kept as an explicit reference location for
  /// tests/calculations; it is no longer the first-open default.
  static const AppLocation defaultLocation = AppLocation(
    countryCode: 'BR',
    countryName: 'Brazil',
    cityName: 'Recife',
    latitude: -8.05,
    longitude: -34.90,
  );

  /// Display label, e.g. "Recife, Brazil". A custom location shows
  /// only the name the user typed.
  String get label => isCustom ? cityName : '$cityName, $countryName';

  /// Display label in Portuguese, e.g. "Recife, Brasil".
  String labelPt(String countryNamePt) =>
      isCustom ? cityName : '$cityName, $countryNamePt';

  @override
  bool operator ==(Object other) =>
      other is AppLocation &&
      other.countryCode == countryCode &&
      other.cityName == cityName &&
      other.latitude == latitude &&
      other.longitude == longitude &&
      other.isUnknown == isUnknown &&
      other.utcOffsetHours == utcOffsetHours;

  @override
  int get hashCode => Object.hash(
      countryCode, cityName, latitude, longitude, isUnknown, utcOffsetHours);
}

/// Approximate timezone offset of a location, in hours.
///
/// The app has no timezone database, so the offset comes from a
/// small table of standard-time offsets by country (no daylight
/// saving), with longitude bands for the large multi-zone countries
/// and a longitude estimate as fallback. Estimating from longitude
/// alone was wrong for Recife: longitude -34.90 rounds to UTC-2:30,
/// but Recife is UTC-3, so moonrise/moonset showed ~30 minutes late
/// compared with the web version (Allyson, 2026-12-11: web 06:53 /
/// 19:43, app 07:22 / 20:16). The offset is only used to display
/// Moon times in the selected city's local time; all astronomy is
/// computed in UTC. Near borders and during daylight-saving periods
/// the displayed times can still be off by up to ~1 hour.
double timezoneOffsetHours(double longitude, {String? countryCode}) {
  final code = countryCode?.toUpperCase();
  if (code != null) {
    final fixed = _countryUtcOffsets[code];
    if (fixed != null) return fixed;
    switch (code) {
      case 'BR':
        // Brazil: Fernando de Noronha -2, east/central-east -3,
        // Amazonas/Mato Grosso -4, Acre -5 (approximate by longitude).
        if (longitude > -33) return -2;
        if (longitude > -52.5) return -3;
        if (longitude > -67.5) return -4;
        return -5;
      case 'US':
      case 'CA':
      case 'MX':
        return (longitude / 15).round().toDouble().clamp(-10, -3);
      case 'RU':
        return (longitude / 15).round().toDouble().clamp(2, 12);
      case 'AU':
        if (longitude < 129) return 8;
        if (longitude < 141) return 9.5;
        return 10;
      case 'ID':
        if (longitude < 107.5) return 7;
        if (longitude < 120) return 8;
        return 9;
      case 'KZ':
        return longitude < 60 ? 5 : 6;
      case 'CL':
        return -4;
      case 'EC':
        return longitude < -85 ? -6 : -5;
      case 'ES':
        return longitude < -9 ? 0 : 1;
      case 'PT':
        return longitude < -20 ? -1 : 0;
      case 'FR':
        return 1;
      case 'NZ':
        return 12;
    }
  }
  // Fallback: longitude estimate rounded to the nearest half hour
  // (covers the half-hour zones when the country is unknown, e.g.
  // custom locations).
  return (longitude / 15.0 * 2).round() / 2.0;
}

/// Standard-time UTC offsets (hours, no daylight saving) for
/// single-zone countries, keyed by ISO country code.
const Map<String, double> _countryUtcOffsets = {
  'AD': 1,
  'AE': 4,
  'AF': 4.5,
  'AG': -4,
  'AL': 1,
  'AM': 4,
  'AO': 1,
  'AR': -3,
  'AT': 1,
  'AZ': 4,
  'BA': 1,
  'BB': -4,
  'BD': 6,
  'BE': 1,
  'BF': 0,
  'BG': 2,
  'BH': 3,
  'BI': 2,
  'BJ': 1,
  'BN': 8,
  'BO': -4,
  'BS': -5,
  'BT': 6,
  'BW': 2,
  'BY': 3,
  'BZ': -6,
  'CD': 1,
  'CF': 1,
  'CG': 1,
  'CH': 1,
  'CI': 0,
  'CM': 1,
  'CN': 8,
  'CO': -5,
  'CR': -6,
  'CU': -5,
  'CV': -1,
  'CY': 2,
  'CZ': 1,
  'DE': 1,
  'DJ': 3,
  'DK': 1,
  'DO': -4,
  'DZ': 1,
  'EE': 2,
  'EG': 2,
  'ER': 3,
  'ET': 3,
  'FI': 2,
  'FJ': 12,
  'GA': 1,
  'GB': 0,
  'GE': 4,
  'GH': 0,
  'GM': 0,
  'GN': 0,
  'GQ': 1,
  'GR': 2,
  'GT': -6,
  'GW': 0,
  'GY': -4,
  'HN': -6,
  'HR': 1,
  'HT': -5,
  'HU': 1,
  'IE': 0,
  'IL': 2,
  'IN': 5.5,
  'IQ': 3,
  'IR': 3.5,
  'IS': 0,
  'IT': 1,
  'JM': -5,
  'JO': 3,
  'JP': 9,
  'KE': 3,
  'KG': 6,
  'KH': 7,
  'KM': 3,
  'KP': 8.5,
  'KR': 9,
  'KW': 3,
  'LA': 7,
  'LB': 2,
  'LK': 5.5,
  'LR': 0,
  'LS': 2,
  'LT': 2,
  'LU': 1,
  'LV': 2,
  'LY': 2,
  'MA': 1,
  'MC': 1,
  'MD': 2,
  'ME': 1,
  'MG': 3,
  'MK': 1,
  'ML': 0,
  'MM': 6.5,
  'MN': 8,
  'MR': 0,
  'MT': 1,
  'MU': 4,
  'MV': 5,
  'MW': 2,
  'MY': 8,
  'MZ': 2,
  'NA': 2,
  'NE': 1,
  'NG': 1,
  'NI': -6,
  'NL': 1,
  'NO': 1,
  'NP': 5.75,
  'OM': 4,
  'PA': -5,
  'PE': -5,
  'PG': 10,
  'PH': 8,
  'PK': 5,
  'PL': 1,
  'PS': 2,
  'PY': -3,
  'QA': 3,
  'RO': 2,
  'RS': 1,
  'RW': 2,
  'SA': 3,
  'SB': 11,
  'SC': 4,
  'SD': 2,
  'SE': 1,
  'SG': 8,
  'SI': 1,
  'SK': 1,
  'SL': 0,
  'SM': 1,
  'SN': 0,
  'SO': 3,
  'SR': -3,
  'SS': 2,
  'SV': -6,
  'SY': 3,
  'SZ': 2,
  'TD': 1,
  'TG': 0,
  'TH': 7,
  'TJ': 5,
  'TL': 9,
  'TM': 5,
  'TN': 1,
  'TO': 13,
  'TR': 3,
  'TT': -4,
  'TW': 8,
  'TZ': 3,
  'UA': 2,
  'UG': 3,
  'UY': -3,
  'UZ': 5,
  'VA': 1,
  'VE': -4,
  'VN': 7,
  'VU': 11,
  'WS': 13,
  'YE': 3,
  'ZA': 2,
  'ZM': 2,
  'ZW': 2,
};

/// Converts a UTC instant to the wall-clock time at [longitude]
/// (and [countryCode], when known), returned as a UTC DateTime
/// whose fields are the local fields (so it can be formatted
/// directly with intl DateFormat).
DateTime utcToLocalWallClock(DateTime utc, double longitude,
    {String? countryCode}) {
  final offsetMinutes =
      (timezoneOffsetHours(longitude, countryCode: countryCode) * 60).round();
  return utc.add(Duration(minutes: offsetMinutes));
}

/// UTC offset (hours) that applies to [location]: the explicit
/// offset of a custom location when chosen, otherwise the country
/// table / longitude estimate.
double locationUtcOffsetHours(AppLocation location) =>
    location.utcOffsetHours ??
    timezoneOffsetHours(location.longitude, countryCode: location.countryCode);

/// Longitude used only to anchor phase dates before a location is
/// defined: the device timezone's meridian. This is not a place and
/// is never displayed or marked on the map.
double calculationLongitude(AppLocation location) => location.isUnknown
    ? DateTime.now().timeZoneOffset.inMinutes / 4.0
    : location.longitude;

/// Converts a UTC instant to the wall-clock time at [location].
/// While unknown, the device local wall clock is used.
DateTime utcToLocationWallClock(DateTime utc, AppLocation location) {
  if (location.isUnknown) {
    final local = utc.toLocal();
    return DateTime(local.year, local.month, local.day, local.hour,
        local.minute, local.second);
  }
  final offsetMinutes = (locationUtcOffsetHours(location) * 60).round();
  return utc.add(Duration(minutes: offsetMinutes));
}
