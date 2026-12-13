// Persistence of the user's selected observation location.

import 'dart:math' as math;
import 'package:shared_preferences/shared_preferences.dart';
import '../data/locations.dart';
import '../models/location.dart';

class LocationStore {
  static const String _countryKey = 'location_country_code';
  static const String _cityKey = 'location_city_name';
  static const String _customKey = 'location_custom';
  static const String _latKey = 'location_latitude';
  static const String _lonKey = 'location_longitude';
  static const String _utcOffsetKey = 'location_utc_offset';

  /// Loads the saved location, or unknown when none was defined.
  Future<AppLocation> load() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_customKey) == true) {
      final name = prefs.getString(_cityKey);
      final lat = prefs.getDouble(_latKey);
      final lon = prefs.getDouble(_lonKey);
      if (name != null &&
          name.isNotEmpty &&
          lat != null &&
          lon != null &&
          lat >= -90 &&
          lat <= 90 &&
          lon >= -180 &&
          lon <= 180) {
        return AppLocation.custom(
          name: name,
          latitude: lat,
          longitude: lon,
          utcOffsetHours: prefs.getDouble(_utcOffsetKey),
        );
      }
      return AppLocation.unknown;
    }
    final code = prefs.getString(_countryKey);
    final cityName = prefs.getString(_cityKey);
    if (code != null && cityName != null) {
      final found = findLocation(code, cityName);
      if (found != null) return found;
    }
    return AppLocation.unknown;
  }

  /// Saves the selected location (a city, or a custom location typed
  /// by the user).
  Future<void> save(AppLocation location) async {
    final prefs = await SharedPreferences.getInstance();
    if (location.isUnknown) {
      await prefs.remove(_customKey);
      await prefs.remove(_countryKey);
      await prefs.remove(_cityKey);
      await prefs.remove(_latKey);
      await prefs.remove(_lonKey);
      await prefs.remove(_utcOffsetKey);
    } else if (location.isCustom) {
      await prefs.setBool(_customKey, true);
      await prefs.setString(_cityKey, location.cityName);
      await prefs.setDouble(_latKey, location.latitude);
      await prefs.setDouble(_lonKey, location.longitude);
      if (location.utcOffsetHours != null) {
        await prefs.setDouble(_utcOffsetKey, location.utcOffsetHours!);
      } else {
        await prefs.remove(_utcOffsetKey);
      }
      await prefs.remove(_countryKey);
    } else {
      await prefs.setBool(_customKey, false);
      await prefs.setString(_countryKey, location.countryCode);
      await prefs.setString(_cityKey, location.cityName);
      await prefs.remove(_latKey);
      await prefs.remove(_lonKey);
      await prefs.remove(_utcOffsetKey);
    }
  }

  /// Finds a saved (country code, city name) pair in the data.
  static AppLocation? findLocation(String countryCode, String cityName) {
    for (final country in allCountries) {
      if (country.code != countryCode) continue;
      for (final city in country.cities) {
        if (city.name == cityName) {
          return AppLocation(
            countryCode: country.code,
            countryName: country.name,
            cityName: city.name,
            latitude: city.latitude,
            longitude: city.longitude,
          );
        }
      }
    }
    return null;
  }

  /// The nearest city in the data to [latitude]/[longitude]
  /// (great-circle distance). Used after a GPS fix to snap the
  /// position to a named city instead of showing bare coordinates.
  static AppLocation nearestCity(double latitude, double longitude) {
    AppLocation? best;
    var bestDistance = double.infinity;
    for (final country in allCountries) {
      for (final city in country.cities) {
        final d = _haversineKm(
          latitude,
          longitude,
          city.latitude,
          city.longitude,
        );
        if (d < bestDistance) {
          bestDistance = d;
          best = AppLocation(
            countryCode: country.code,
            countryName: country.name,
            cityName: city.name,
            latitude: city.latitude,
            longitude: city.longitude,
          );
        }
      }
    }
    return best ?? AppLocation.unknown;
  }

  static double _haversineKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const r = 6371.0;
    final dLat = (lat2 - lat1) * math.pi / 180.0;
    final dLon = (lon2 - lon1) * math.pi / 180.0;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180.0) *
            math.cos(lat2 * math.pi / 180.0) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    return 2 * r * math.asin(math.sqrt(a));
  }
}
