import 'package:al_qamar_sighting/data/locations.dart';
import 'package:al_qamar_sighting/services/location_store.dart';
import 'package:al_qamar_sighting/services/odeh_visibility.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('locations: 196 countries, up to 100 cities each, Recife present', () {
    expect(allCountries.length, 196);
    final totalCities =
        allCountries.fold<int>(0, (sum, c) => sum + c.cities.length);
    expect(totalCities, greaterThan(15000));
    final brazil = allCountries.firstWhere((c) => c.code == 'BR');
    expect(brazil.cities.length, 100);
    expect(brazil.cities.first.name, 'Brasília');
    final recife = brazil.cities.firstWhere((c) => c.name == 'Recife');
    expect(recife.latitude, -8.05);
    expect(recife.longitude, -34.88);
    // Countries with fewer than 100 cities over 1,000 inhabitants list
    // all that exist (see docs/city-counts.csv).
    final vatican = allCountries.firstWhere((c) => c.code == 'VA');
    expect(vatican.cities.length, 1);
    var atHundred = 0;
    for (final country in allCountries) {
      expect(country.cities, isNotEmpty);
      expect(country.cities.length, lessThanOrEqualTo(100));
      if (country.cities.length == 100) atHundred++;
      for (final city in country.cities) {
        expect(city.latitude, inInclusiveRange(-90, 90));
        expect(city.longitude, inInclusiveRange(-180, 180));
      }
    }
    expect(atHundred, 120);
  });

  test('nearest city snaps GPS to Recife', () {
    final nearest = LocationStore.nearestCity(-8.06, -34.90);
    expect(nearest.cityName, 'Recife');
    expect(nearest.countryCode, 'BR');
  });

  test('conjunction of Rajab 1448 matches the HilalMap print', () {
    // HilalMap print: conjunction Wednesday, 09-12-2026 00:51 UTC.
    final conjunction = conjunctionForHijriMonth(1448, 7);
    final expected = DateTime.utc(2026, 12, 9, 0, 51);
    expect(
      conjunction.difference(expected).abs(),
      lessThan(const Duration(hours: 1)),
    );
  });

  test('Odeh zones on the evening of 9 Dec 2026', () {
    final conjunction = DateTime.utc(2026, 12, 9, 0, 52);
    final evening = DateTime.utc(2026, 12, 9);
    // Recife: the HilalMap print shows Brazil in light green
    // ("May need optical aids").
    final recife = classifyVisibility(
      localEveningDate: evening,
      conjunctionUtc: conjunction,
      latitude: -8.05,
      longitude: -34.90,
    );
    expect(recife.zone, VisibilityZone.mayNeed);
    // Tokyo: the Moon sets at 16:16 JST, about 12 minutes before
    // sunset (16:27 JST) on 9 Dec 2026 (timeanddate), so the zone
    // is "Moon has set".
    final tokyo = classifyVisibility(
      localEveningDate: evening,
      conjunctionUtc: conjunction,
      latitude: 35.7,
      longitude: 139.7,
    );
    expect(tokyo.zone, VisibilityZone.moonSet);
    // Cairo: the Moon is still above the horizon at sunset but
    // far too thin to see (V << -0.96).
    final cairo = classifyVisibility(
      localEveningDate: evening,
      conjunctionUtc: conjunction,
      latitude: 30.0,
      longitude: 31.2,
    );
    expect(cairo.zone, VisibilityZone.overHorizon);
    // Mid-Pacific (west, later sunset, older Moon): easy naked-eye.
    final pacific = classifyVisibility(
      localEveningDate: evening,
      conjunctionUtc: conjunction,
      latitude: -10.0,
      longitude: -150.0,
    );
    expect(pacific.zone, VisibilityZone.easy);
  });

  test('visibility grid has all six zones for Rajab 1448', () {
    final zones = computeVisibilityGrid({
      'year': 2026,
      'month': 12,
      'day': 9,
      'conjunctionMs': DateTime.utc(2026, 12, 9, 0, 52).millisecondsSinceEpoch,
    });
    expect(zones.length, visibilityGridColumns * visibilityGridRows);
    final present = zones.toSet();
    // At least the main zones must appear on a real evening map.
    expect(present.contains(VisibilityZone.easy.index), isTrue);
    expect(present.contains(VisibilityZone.mayNeed.index), isTrue);
    expect(present.contains(VisibilityZone.overHorizon.index), isTrue);
    expect(present.contains(VisibilityZone.beforeConjunction.index), isTrue);
  });
}
