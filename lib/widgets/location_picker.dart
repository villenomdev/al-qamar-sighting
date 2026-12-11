// Location picker: country first (all 196), then city.
//
// A two-step searchable dialog. The list of countries is searchable
// by name (English or Portuguese display name); after a country is
// picked, the city step is a type-to-search text field: the user
// types the city name and the list filters as they type, so they
// can find their city in the country's list without scrolling
// through up to 100 cities. Matching ignores accents, so typing
// "sao" finds "São Paulo" and "joao" finds "João Pessoa". A GPS
// button snaps the device position to the nearest city in the data,
// and a "custom location" button lets the user type their own place
// name and coordinates instead.

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../data/locations.dart';
import '../l10n/strings.dart';
import '../models/location.dart';
import '../services/location_store.dart';

/// Shows the picker and returns the chosen location, or null when
/// the dialog is dismissed.
Future<AppLocation?> showLocationPicker(
  BuildContext context,
  String languageCode,
) {
  return showDialog<AppLocation>(
    context: context,
    builder: (context) => _LocationPickerDialog(languageCode: languageCode),
  );
}

class _LocationPickerDialog extends StatefulWidget {
  final String languageCode;
  const _LocationPickerDialog({required this.languageCode});

  @override
  State<_LocationPickerDialog> createState() => _LocationPickerDialogState();
}

class _LocationPickerDialogState extends State<_LocationPickerDialog> {
  Country? _country;
  String _query = '';

  String _t(String key) => t(key, widget.languageCode);

  String _countryName(Country country) =>
      widget.languageCode == 'pt' ? country.namePt : country.name;

  static String _normalize(String value) => normalizeForSearch(value);

  static String _normalizeImpl(String value) {
    final lower = value.toLowerCase();
    final out = StringBuffer();
    for (var i = 0; i < lower.length; i++) {
      out.write(_diacritics[lower[i]] ?? lower[i]);
    }
    return out.toString();
  }

  static const _diacritics = <String, String>{
    'à': 'a',
    'á': 'a',
    'â': 'a',
    'ã': 'a',
    'ä': 'a',
    'å': 'a',
    'ā': 'a',
    'ă': 'a',
    'ą': 'a',
    'ǎ': 'a',
    'ȁ': 'a',
    'ȃ': 'a',
    'ạ': 'a',
    'ả': 'a',
    'ấ': 'a',
    'ầ': 'a',
    'ẩ': 'a',
    'ẫ': 'a',
    'ậ': 'a',
    'ắ': 'a',
    'ằ': 'a',
    'ẳ': 'a',
    'ẵ': 'a',
    'ặ': 'a',
    'ç': 'c',
    'ć': 'c',
    'ĉ': 'c',
    'ċ': 'c',
    'č': 'c',
    'ď': 'd',
    'đ': 'd',
    'ð': 'd',
    'è': 'e',
    'é': 'e',
    'ê': 'e',
    'ë': 'e',
    'ē': 'e',
    'ĕ': 'e',
    'ė': 'e',
    'ę': 'e',
    'ě': 'e',
    'ȅ': 'e',
    'ȇ': 'e',
    'ẹ': 'e',
    'ẻ': 'e',
    'ẽ': 'e',
    'ế': 'e',
    'ề': 'e',
    'ể': 'e',
    'ễ': 'e',
    'ệ': 'e',
    'ĝ': 'g',
    'ğ': 'g',
    'ġ': 'g',
    'ģ': 'g',
    'ĥ': 'h',
    'ħ': 'h',
    'ì': 'i',
    'í': 'i',
    'î': 'i',
    'ï': 'i',
    'ĩ': 'i',
    'ī': 'i',
    'ĭ': 'i',
    'į': 'i',
    'ı': 'i',
    'ĵ': 'j',
    'ķ': 'k',
    'ĺ': 'l',
    'ļ': 'l',
    'ľ': 'l',
    'ŀ': 'l',
    'ł': 'l',
    'ñ': 'n',
    'ń': 'n',
    'ņ': 'n',
    'ň': 'n',
    'ò': 'o',
    'ó': 'o',
    'ô': 'o',
    'õ': 'o',
    'ö': 'o',
    'ø': 'o',
    'ō': 'o',
    'ŏ': 'o',
    'ő': 'o',
    'ȍ': 'o',
    'ȏ': 'o',
    'ọ': 'o',
    'ỏ': 'o',
    'ố': 'o',
    'ồ': 'o',
    'ổ': 'o',
    'ỗ': 'o',
    'ộ': 'o',
    'ớ': 'o',
    'ờ': 'o',
    'ở': 'o',
    'ỡ': 'o',
    'ợ': 'o',
    'ŕ': 'r',
    'ŗ': 'r',
    'ř': 'r',
    'ś': 's',
    'ŝ': 's',
    'ş': 's',
    'š': 's',
    'ș': 's',
    'ţ': 't',
    'ť': 't',
    'ŧ': 't',
    'ț': 't',
    'ù': 'u',
    'ú': 'u',
    'û': 'u',
    'ü': 'u',
    'ũ': 'u',
    'ū': 'u',
    'ŭ': 'u',
    'ů': 'u',
    'ű': 'u',
    'ų': 'u',
    'ý': 'y',
    'ÿ': 'y',
    'ŵ': 'w',
    'ź': 'z',
    'ż': 'z',
    'ž': 'z',
    'æ': 'ae',
    'œ': 'oe',
    'ß': 'ss',
    'þ': 'th',
  };

  List<Country> get _filteredCountries {
    final q = _normalize(_query.trim());
    if (q.isEmpty) return allCountries;
    return allCountries.where((c) {
      return _normalize(c.name).contains(q) ||
          _normalize(c.namePt).contains(q) ||
          c.code.toLowerCase() == q;
    }).toList();
  }

  List<City> get _filteredCities {
    final q = _normalize(_query.trim());
    final cities = _country?.cities ?? const <City>[];
    if (q.isEmpty) return cities;
    return cities.where((c) => _normalize(c.name).contains(q)).toList();
  }

  Future<void> _useGps() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      final nearest = LocationStore.nearestCity(
        position.latitude,
        position.longitude,
      );
      if (mounted) Navigator.of(context).pop(nearest);
    } catch (_) {
      // GPS unavailable: stay in the dialog.
    }
  }

  Future<void> _enterCustomLocation() async {
    final custom = await showDialog<AppLocation>(
      context: context,
      builder: (context) =>
          _CustomLocationDialog(languageCode: widget.languageCode),
    );
    if (custom != null && mounted) {
      Navigator.of(context).pop(custom);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gold = Theme.of(context).colorScheme.secondary;
    final isCountryStep = _country == null;
    final items = isCountryStep ? _filteredCountries : _filteredCities;
    final emptyLabel = isCountryStep ? _t('noCountryFound') : _t('noCityFound');

    return AlertDialog(
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: Theme.of(context).colorScheme.outline),
      ),
      title: Text(
        isCountryStep ? _t('chooseCountry') : _t('chooseCity'),
        style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 20.4),
      ),
      content: SizedBox(
        width: double.maxFinite,
        height: 420,
        child: Column(
          children: [
            TextField(
              autofocus: true,
              decoration: InputDecoration(
                hintText: isCountryStep ? _t('search') : _t('searchCity'),
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
            const SizedBox(height: 8),
            if (!isCountryStep)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => setState(() {
                    _country = null;
                    _query = '';
                  }),
                  icon: const Icon(Icons.arrow_back),
                  label: Text(_countryName(_country!)),
                ),
              ),
            if (isCountryStep)
              Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 8,
                  children: [
                    TextButton.icon(
                      onPressed: _useGps,
                      icon: const Icon(Icons.my_location),
                      label: Text(_t('useGps')),
                    ),
                    TextButton.icon(
                      onPressed: _enterCustomLocation,
                      icon: const Icon(Icons.edit_location_alt),
                      label: Text(_t('enterCoordinates')),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: items.isEmpty
                  ? Center(child: Text(emptyLabel))
                  : ListView.builder(
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final item = items[index];
                        if (isCountryStep) {
                          final country = item as Country;
                          return ListTile(
                            title: Text(_countryName(country)),
                            subtitle: Text(country.code),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => setState(() {
                              _country = country;
                              _query = '';
                            }),
                          );
                        }
                        final city = item as City;
                        return ListTile(
                          title: Text(city.name),
                          trailing: Icon(Icons.place, color: gold),
                          onTap: () {
                            Navigator.of(context).pop(
                              AppLocation(
                                countryCode: _country!.code,
                                countryName: _country!.name,
                                cityName: city.name,
                                latitude: city.latitude,
                                longitude: city.longitude,
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(_t('close')),
        ),
      ],
    );
  }
}

/// Dialog for a custom location: the user types a place name and its
/// latitude/longitude. The result is an [AppLocation.custom]; it is
/// saved by LocationStore like any city and drives all Moon data.
class _CustomLocationDialog extends StatefulWidget {
  final String languageCode;
  const _CustomLocationDialog({required this.languageCode});

  @override
  State<_CustomLocationDialog> createState() => _CustomLocationDialogState();
}

class _CustomLocationDialogState extends State<_CustomLocationDialog> {
  final _nameController = TextEditingController();
  final _latController = TextEditingController();
  final _lonController = TextEditingController();
  String? _error;

  String _t(String key) => t(key, widget.languageCode);

  @override
  void dispose() {
    _nameController.dispose();
    _latController.dispose();
    _lonController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    // Accept both "." and "," as decimal separator.
    final lat =
        double.tryParse(_latController.text.trim().replaceAll(',', '.'));
    final lon =
        double.tryParse(_lonController.text.trim().replaceAll(',', '.'));
    if (name.isEmpty ||
        lat == null ||
        lon == null ||
        lat < -90 ||
        lat > 90 ||
        lon < -180 ||
        lon > 180) {
      setState(() => _error = _t('invalidCoordinates'));
      return;
    }
    Navigator.of(context).pop(
      AppLocation.custom(name: name, latitude: lat, longitude: lon),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: Theme.of(context).colorScheme.outline),
      ),
      title: Text(
        _t('customLocation'),
        style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 20.4),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _t('customLocationHint'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: _t('locationName'),
                border: const OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _latController,
                    keyboardType: const TextInputType.numberWithOptions(
                      signed: true,
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: _t('latitude'),
                      hintText: '-8.05',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _lonController,
                    keyboardType: const TextInputType.numberWithOptions(
                      signed: true,
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: _t('longitude'),
                      hintText: '-34.90',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: const TextStyle(color: Color(0xFFD4704F)),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(_t('close')),
        ),
        ElevatedButton(
          onPressed: _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Theme.of(context).colorScheme.onPrimary,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: Text(_t('save')),
        ),
      ],
    );
  }
}

/// Lowercases [value] and strips Latin accents, so a typed search
/// matches city names with or without diacritics ("sao" finds
/// "São Paulo", "joao" finds "João Pessoa"). Shared by the picker
/// dialog and the home observation-location card.
String normalizeForSearch(String value) =>
    _LocationPickerDialogState._normalizeImpl(value);
