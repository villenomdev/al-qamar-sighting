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

  const AppLocation({
    required this.countryCode,
    required this.countryName,
    required this.cityName,
    required this.latitude,
    required this.longitude,
    this.isCustom = false,
  });

  /// A location typed by the user: [name] and coordinates, with no
  /// country attached. All Moon data is computed for these
  /// coordinates, exactly like for a city.
  factory AppLocation.custom({
    required String name,
    required double latitude,
    required double longitude,
  }) {
    return AppLocation(
      countryCode: 'CUSTOM',
      countryName: '',
      cityName: name,
      latitude: latitude,
      longitude: longitude,
      isCustom: true,
    );
  }

  /// Default location: Recife, Brazil.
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
      other.longitude == longitude;

  @override
  int get hashCode => Object.hash(countryCode, cityName, latitude, longitude);
}

/// Approximate timezone offset of a longitude, in hours.
///
/// The app has no timezone database, so the offset is estimated from
/// longitude: UTC offset = longitude / 15, rounded to the nearest half
/// hour (this covers the half-hour zones of India, Iran, Myanmar,
/// Afghanistan, Nepal and parts of Australia). It is an approximation:
/// real civil timezones follow political borders and daylight saving,
/// so the displayed local times can be off by up to ~1 hour near
/// borders and during daylight-saving periods. The offset is only used
/// to display Moon times in the selected city's local time; all
/// astronomy is computed in UTC.
double timezoneOffsetHours(double longitude) {
  return (longitude / 15.0 * 2).round() / 2.0;
}

/// Converts a UTC instant to the wall-clock time at [longitude],
/// returned as a UTC DateTime whose fields are the local fields
/// (so it can be formatted directly with intl DateFormat).
DateTime utcToLocalWallClock(DateTime utc, double longitude) {
  final offsetMinutes = (timezoneOffsetHours(longitude) * 60).round();
  return utc.add(Duration(minutes: offsetMinutes));
}
