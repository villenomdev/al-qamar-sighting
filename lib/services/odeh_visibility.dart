// Crescent Moon visibility map — Odeh 2006 criterion.
//
// This is NOT a map of the user's observation places. It is a world
// map of crescent visibility on one sighting evening, in the style of
// the HilalMap (www.al-habib.info) print: for every place on Earth the
// map shows whether the young crescent can be seen at local sunset.
//
// ODEH 2006 (Mohammad Odeh, "New criterion for lunar crescent
// visibility", Experimental Astronomy 18, 2006, pp. 39-64):
//   * W'  = width of the illuminated crescent, in arc-minutes.
//   * ARCV = arc of vision = the Moon's altitude above the horizon
//     at sunset (the Sun is at altitude -0.833 deg then, so
//     ARCV = Moon altitude + 0.833 deg).
//   * V = ARCV - (7.1651 - 6.3226*W' + 0.7319*W'^2 - 0.1018*W'^3)
//     The polynomial is the best-fit limit curve of Odeh's 737
//     observations (it is Yallop's 1998 curve with the constant
//     revised from 11.8371 to 7.1651).
//   * Zones (Odeh 2006):
//       V >=  5.65 : easily visible by the naked eye
//       V >=  2.00 : visible by the naked eye under perfect
//                    conditions (may need optical aids)
//       V >= -0.96 : visible only with optical aids
//       V <  -0.96 : not visible (Moon above the horizon)
//   * Moon below the horizon at sunset: "Moon has set".
//   * Sunset before the conjunction instant: "Before conjunction".
//
// ACCURACY: W' and ARCV here come from the app's low-precision
// Meeus engine (lib/services/moon_calculator.dart, ~+-0.3 deg in
// position), so a zone boundary is uncertain by roughly +-1 deg in
// V. The true conjunction is solved from the same engine (see
// MoonCalculator.trueConjunctionNear, ~+-30 min). The map is
// therefore an approximation of Odeh 2006, good enough to plan a
// sighting evening, not a religious ruling. The UI says so.
//
// The map is drawn as a coloured grid on an equirectangular
// projection (5-degree cells, 72 x 36), with a simplified continents
// outline. No map tiles are used: the visibility zones ARE the map.

import 'package:flutter/material.dart';
import 'hijri_calendar.dart';
import 'moon_calculator.dart';

/// The six visibility zones of the map legend.
enum VisibilityZone {
  easy,
  mayNeed,
  opticalOnly,
  overHorizon,
  moonSet,
  beforeConjunction,
}

/// Translation key for a zone's legend label.
String zoneLabelKey(VisibilityZone zone) {
  switch (zone) {
    case VisibilityZone.easy:
      return 'zoneEasy';
    case VisibilityZone.mayNeed:
      return 'zoneMayNeed';
    case VisibilityZone.opticalOnly:
      return 'zoneOpticalOnly';
    case VisibilityZone.overHorizon:
      return 'zoneOverHorizon';
    case VisibilityZone.moonSet:
      return 'zoneMoonSet';
    case VisibilityZone.beforeConjunction:
      return 'zoneBeforeConjunction';
  }
}

/// Fill colour of a zone on the map.
Color zoneColor(VisibilityZone zone) {
  switch (zone) {
    case VisibilityZone.easy:
      return const Color(0xFF22C55E);
    case VisibilityZone.mayNeed:
      return const Color(0xFFA3E635);
    case VisibilityZone.opticalOnly:
      return const Color(0xFFF59E0B);
    case VisibilityZone.overHorizon:
      return const Color(0xFFBAE6FD);
    case VisibilityZone.moonSet:
      return const Color(0xFF9CA3AF);
    case VisibilityZone.beforeConjunction:
      return const Color(0xFF4B5563);
  }
}

/// Visibility result for one place on one sighting evening.
class OdehResult {
  final VisibilityZone zone;

  /// Moon altitude at local sunset, in degrees.
  final double moonAltitudeDeg;

  /// Arc of vision (ARCV) at sunset, in degrees.
  final double arcvDeg;

  /// Crescent width W' in arc-minutes.
  final double widthArcmin;

  /// Odeh visibility parameter V, in degrees.
  final double v;

  /// Local sunset instant (UTC), null on polar-night days.
  final DateTime? sunsetUtc;

  const OdehResult({
    required this.zone,
    required this.moonAltitudeDeg,
    required this.arcvDeg,
    required this.widthArcmin,
    required this.v,
    required this.sunsetUtc,
  });
}

/// Odeh 2006 limit curve: the minimum ARCV for visibility at a
/// given crescent width W' (arc-minutes).
double odehLimitArc(double widthArcmin) {
  final w = widthArcmin;
  return 7.1651 - 6.3226 * w + 0.7319 * w * w - 0.1018 * w * w * w;
}

/// Odeh 2006 visibility parameter V for a crescent of width [widthArcmin]
/// seen at an arc of vision [arcvDeg].
double odehParameter(double arcvDeg, double widthArcmin) =>
    arcvDeg - odehLimitArc(widthArcmin);

/// Classifies the visibility at [latitude]/[longitude] on the
/// sighting evening of [localEveningDate] (civil date), given the
/// true [conjunctionUtc] instant of the Hijri month.
OdehResult classifyVisibility({
  required DateTime localEveningDate,
  required DateTime conjunctionUtc,
  required double latitude,
  required double longitude,
}) {
  final sunset = MoonCalculator.sunsetUtcForLocalDate(
    localEveningDate,
    latitude,
    longitude,
  );
  if (sunset == null) {
    // Polar night: no sunset on this day.
    return const OdehResult(
      zone: VisibilityZone.beforeConjunction,
      moonAltitudeDeg: -90,
      arcvDeg: -90,
      widthArcmin: 0,
      v: -99,
      sunsetUtc: null,
    );
  }
  if (sunset.isBefore(conjunctionUtc)) {
    return OdehResult(
      zone: VisibilityZone.beforeConjunction,
      moonAltitudeDeg: -90,
      arcvDeg: -90,
      widthArcmin: 0,
      v: -99,
      sunsetUtc: sunset,
    );
  }
  final moonPos = MoonCalculator.moonPosition(sunset, latitude, longitude);
  final moonAlt = moonPos.altitudeDeg;
  if (moonAlt < 0) {
    return OdehResult(
      zone: VisibilityZone.moonSet,
      moonAltitudeDeg: moonAlt,
      arcvDeg: moonAlt + 0.833,
      widthArcmin: MoonCalculator.crescentWidthArcmin(sunset),
      v: -99,
      sunsetUtc: sunset,
    );
  }
  final arcv = moonAlt + 0.833;
  final width = MoonCalculator.crescentWidthArcmin(sunset);
  final v = odehParameter(arcv, width);
  final VisibilityZone zone;
  if (v >= 5.65) {
    zone = VisibilityZone.easy;
  } else if (v >= 2.0) {
    zone = VisibilityZone.mayNeed;
  } else if (v >= -0.96) {
    zone = VisibilityZone.opticalOnly;
  } else {
    zone = VisibilityZone.overHorizon;
  }
  return OdehResult(
    zone: zone,
    moonAltitudeDeg: moonAlt,
    arcvDeg: arcv,
    widthArcmin: width,
    v: v,
    sunsetUtc: sunset,
  );
}

/// True conjunction instant that opens a Hijri month: the new Moon
/// closest to the 1st day of the month (tabular start), solved with
/// the true-conjunction solver (see MoonCalculator).
DateTime conjunctionForHijriMonth(int hijriYear, int hijriMonth) {
  final monthStart = hijriMonthStart(hijriYear, hijriMonth);
  final meanAfter = MoonCalculator.meanConjunctionOnOrAfter(
    monthStart.subtract(const Duration(days: 3)),
  );
  final meanBefore = MoonCalculator.meanConjunctionBefore(
    monthStart.add(const Duration(days: 3)),
  );
  final mean = meanAfter.difference(monthStart).abs() <=
          meanBefore.difference(monthStart).abs()
      ? meanAfter
      : meanBefore;
  return MoonCalculator.trueConjunctionNear(mean);
}

// ------------------------------------------------------------------
// World grid (computed in an isolate via compute())
// ------------------------------------------------------------------

/// Grid resolution: 5-degree cells, 72 columns x 36 rows.
const int visibilityGridColumns = 72;
const int visibilityGridRows = 36;

/// Parameters for [computeVisibilityGrid]: all plain values so the
/// function can run in an isolate with compute().
/// Keys: 'year', 'month', 'day' (Gregorian civil evening date),
/// 'conjunctionMs' (true conjunction, ms since epoch, UTC).
List<int> computeVisibilityGrid(Map<String, Object> params) {
  final year = params['year'] as int;
  final month = params['month'] as int;
  final day = params['day'] as int;
  final conjunction = DateTime.fromMillisecondsSinceEpoch(
      params['conjunctionMs'] as int,
      isUtc: true);
  final evening = DateTime.utc(year, month, day);
  final zones = List<int>.filled(visibilityGridColumns * visibilityGridRows,
      VisibilityZone.beforeConjunction.index);
  for (var row = 0; row < visibilityGridRows; row++) {
    final latitude = 87.5 - row * 5.0;
    for (var col = 0; col < visibilityGridColumns; col++) {
      final longitude = -177.5 + col * 5.0;
      final result = classifyVisibility(
        localEveningDate: evening,
        conjunctionUtc: conjunction,
        latitude: latitude,
        longitude: longitude,
      );
      zones[row * visibilityGridColumns + col] = result.zone.index;
    }
  }
  return zones;
}
