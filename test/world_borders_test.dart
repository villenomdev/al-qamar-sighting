import 'package:al_qamar_sighting/data/world_borders.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('world borders: rings cover the globe', () {
    expect(countryBorders, isNotEmpty);
    var points = 0;
    for (final ring in countryBorders) {
      expect(ring.length, greaterThanOrEqualTo(4));
      // Closed ring: first point == last point.
      expect(ring.first.lat, ring.last.lat);
      expect(ring.first.lon, ring.last.lon);
      for (final point in ring) {
        expect(point.lat, inInclusiveRange(-90, 90));
        expect(point.lon, inInclusiveRange(-180, 180));
        points++;
      }
    }
    expect(points, greaterThan(1000));
  });
}
