// Al-Qamar Sighting — moon math service
//
// All calculations are done locally, with no network access.
//
// ACCURACY NOTES (please read before trusting a time to the minute):
// * Phase dates use the MEAN synodic month (29.530588853 days) counted from
//   the reference new moon of 2000-01-06 18:14 UTC. True (astronomical) phase
//   instants differ from the mean by up to about +/- 7 hours, because the
//   Moon's orbit is elliptical and perturbed by the Sun. For hilal sighting
//   purposes the dates shown are the MEAN dates; the true hilal is usually
//   seen on the evening of the mean new-moon day or the next evening.
// * "Conjunction" is the astronomical new moon (Sun and Moon at the same
//   ecliptic longitude). "Hilal" (the first visible crescent) is shown as
//   the first evening after conjunction, i.e. conjunction + ~1 day, and
//   "Urjoon Qadeem" (the old, waning crescent — Qur'an 36:39, "like an old
//   date stalk") is shown as the last morning before conjunction, i.e.
//   conjunction - ~1 day. Both are clearly labelled as estimates: real
//   visibility depends on the Moon's age, altitude and elongation at sunset,
//   the weather and the observer's eyesight.
// * Moonrise / moonset use the standard low-precision lunar position
//   algorithm (Meeus, "Astronomical Algorithms", ch. 47, truncated to the
//   main periodic terms) plus a 10-minute sampling of the Moon's altitude
//   over the day. Expected error is roughly +/- 30 minutes. This app does
//   NOT bundle an ephemeris library, so do not use these times for
//   religious rulings without confirming them against a local authority.

import 'dart:math' as math;

/// Mean synodic month, in days.
const double synodicMonth = 29.530588853;

/// Reference new moon: 2000-01-06 18:14 UTC.
final DateTime _referenceNewMoon = DateTime.utc(2000, 1, 6, 18, 14);

const double _degToRad = math.pi / 180.0;
const double _radToDeg = 180.0 / math.pi;

double _norm360(double deg) {
  var d = deg % 360.0;
  if (d < 0) d += 360.0;
  return d;
}

double _norm180(double deg) {
  var d = (deg + 180.0) % 360.0;
  if (d < 0) d += 360.0;
  return d - 180.0;
}

/// The eight principal phase names, as translation keys.
enum MoonPhaseName {
  newMoon,
  waxingCrescent,
  firstQuarter,
  waxingGibbous,
  fullMoon,
  waningGibbous,
  lastQuarter,
  waningCrescent,
}

/// Result of the phase computation for one instant.
class MoonPhase {
  /// Age of the Moon in days since the last (mean) new moon.
  final double ageDays;

  /// Fraction of the disc illuminated, 0.0 (new) .. 1.0 (full).
  final double illumination;

  /// 0.0 at new moon, 0.5 at full moon, 1.0 at the next new moon.
  final double phaseFraction;

  /// True while the illuminated part is growing (new -> full).
  final bool waxing;

  final MoonPhaseName name;

  const MoonPhase({
    required this.ageDays,
    required this.illumination,
    required this.phaseFraction,
    required this.waxing,
    required this.name,
  });
}

/// Key lunar events around a given date (all mean instants, UTC).
class MoonEvents {
  /// Astronomical conjunction (mean new moon) on or before [date].
  final DateTime previousNewMoon;

  /// Next mean new moon (conjunction) after [date].
  final DateTime nextNewMoon;

  /// First visible crescent: first evening after conjunction (estimate).
  final DateTime hilal;

  /// Last visible old crescent before conjunction (estimate).
  final DateTime urjoonQadeem;

  final DateTime firstQuarter;
  final DateTime fullMoon;
  final DateTime lastQuarter;

  const MoonEvents({
    required this.previousNewMoon,
    required this.nextNewMoon,
    required this.hilal,
    required this.urjoonQadeem,
    required this.firstQuarter,
    required this.fullMoon,
    required this.lastQuarter,
  });
}

/// Moonrise / moonset for one civil day at one location (local times).
class MoonRiseSet {
  /// Null when the Moon does not rise on this day at this location.
  final DateTime? moonrise;

  /// Null when the Moon does not set on this day at this location.
  final DateTime? moonset;

  const MoonRiseSet({required this.moonrise, required this.moonset});
}

/// Position of the Moon in the sky for an observer.
class MoonPosition {
  /// Altitude above the horizon, in degrees (-90..90).
  final double altitudeDeg;

  /// Azimuth measured from true north, clockwise, in degrees (0..360).
  final double azimuthDeg;

  const MoonPosition({required this.altitudeDeg, required this.azimuthDeg});
}

/// Position of the Sun in the sky for an observer.
class SunPosition {
  final double altitudeDeg;
  final double azimuthDeg;

  const SunPosition({required this.altitudeDeg, required this.azimuthDeg});
}

class MoonCalculator {
  // ------------------------------------------------------------------
  // Phases
  // ------------------------------------------------------------------

  /// Phase of the Moon at [date] (any timezone; converted to UTC).
  static MoonPhase phaseAt(DateTime date) {
    final utc = date.toUtc();
    final days = utc.difference(_referenceNewMoon).inMilliseconds /
        Duration.millisecondsPerDay;
    final age = ((days % synodicMonth) + synodicMonth) % synodicMonth;
    final phaseFraction = age / synodicMonth;
    final illumination = (1 - math.cos(2 * math.pi * phaseFraction)) / 2;
    final waxing = phaseFraction < 0.5;
    return MoonPhase(
      ageDays: age,
      illumination: illumination,
      phaseFraction: phaseFraction,
      waxing: waxing,
      name: _phaseName(phaseFraction),
    );
  }

  static MoonPhaseName _phaseName(double fraction) {
    if (fraction < 0.0339 || fraction > 0.9661) return MoonPhaseName.newMoon;
    if (fraction < 0.2161) return MoonPhaseName.waxingCrescent;
    if (fraction < 0.2839) return MoonPhaseName.firstQuarter;
    if (fraction < 0.4661) return MoonPhaseName.waxingGibbous;
    if (fraction < 0.5339) return MoonPhaseName.fullMoon;
    if (fraction < 0.7161) return MoonPhaseName.waningGibbous;
    if (fraction < 0.7839) return MoonPhaseName.lastQuarter;
    return MoonPhaseName.waningCrescent;
  }

  /// Mean instant of a phase: [phase] is 0.0 (new), 0.25, 0.5 or 0.75.
  /// [cycleOffset] selects which lunation relative to [after] (0 = the
  /// first occurrence strictly after [after]).
  static DateTime _meanPhaseInstant(DateTime after, double phase,
      {int cycleOffset = 0}) {
    final utc = after.toUtc();
    final days = utc.difference(_referenceNewMoon).inMilliseconds /
        Duration.millisecondsPerDay;
    var cycles = (days / synodicMonth).floor() + cycleOffset;
    var instant = _referenceNewMoon.add(Duration(
        milliseconds:
            ((cycles + phase) * synodicMonth * Duration.millisecondsPerDay)
                .round()));
    if (!instant.isAfter(utc)) {
      cycles += 1;
      instant = _referenceNewMoon.add(Duration(
          milliseconds:
              ((cycles + phase) * synodicMonth * Duration.millisecondsPerDay)
                  .round()));
    }
    return instant;
  }

  /// All key events for the lunation containing [date].
  static MoonEvents eventsAround(DateTime date) {
    final utc = date.toUtc();
    final nextNew = _meanPhaseInstant(utc, 0.0);
    final prevNew = nextNew.subtract(Duration(
        milliseconds: (synodicMonth * Duration.millisecondsPerDay).round()));
    final firstQuarter = _meanPhaseInstant(prevNew, 0.25);
    final fullMoon = _meanPhaseInstant(prevNew, 0.5);
    final lastQuarter = _meanPhaseInstant(prevNew, 0.75);
    return MoonEvents(
      previousNewMoon: prevNew,
      nextNewMoon: nextNew,
      // Hilal: first evening after conjunction. The crescent is normally
      // first seen on the evening of the conjunction day or the next
      // evening; we show conjunction + 1 day as the estimated hilal date
      // and label it as an estimate in the UI.
      hilal: nextNew.add(const Duration(days: 1)),
      // Urjoon Qadeem: the old crescent, last seen on the morning before
      // conjunction.
      urjoonQadeem: nextNew.subtract(const Duration(days: 1)),
      firstQuarter: firstQuarter,
      fullMoon: fullMoon,
      lastQuarter: lastQuarter,
    );
  }

  // ------------------------------------------------------------------
  // Low-precision lunar position (Meeus ch. 47, main terms only)
  // ------------------------------------------------------------------

  /// Julian centuries since J2000 for [utc].
  static double _julianCenturies(DateTime utc) {
    final jd =
        utc.millisecondsSinceEpoch / Duration.millisecondsPerDay + 2440587.5;
    return (jd - 2451545.0) / 36525.0;
  }

  /// Geocentric ecliptic longitude and latitude of the Moon, in degrees.
  static ({double longitude, double latitude}) _moonEcliptic(DateTime utc) {
    final t = _julianCenturies(utc);
    final lPrime = _norm360(
        218.316 + 13.176396 * (t * 36525.0)); // mean longitude of the Moon
    final m = _norm360(134.963 + 13.064993 * (t * 36525.0)); // mean anomaly
    final mPrime =
        _norm360(357.529 + 0.98560028 * (t * 36525.0)); // Sun mean anomaly
    final d = _norm360(297.850 + 12.190749 * (t * 36525.0)); // mean elongation
    final f =
        _norm360(93.272 + 13.229350 * (t * 36525.0)); // argument of latitude

    // Main periodic terms (degrees) — truncated series, good to ~0.3 deg.
    final lon = lPrime +
        6.289 * math.sin(m * _degToRad) +
        1.274 * math.sin((2 * d - m) * _degToRad) +
        0.658 * math.sin(2 * d * _degToRad) +
        0.214 * math.sin(2 * m * _degToRad) -
        0.186 * math.sin(mPrime * _degToRad) -
        0.114 * math.sin(2 * f * _degToRad) +
        0.214 * math.sin((2 * d - mPrime) * _degToRad) -
        0.110 * math.sin(d * _degToRad);
    final lat = 5.128 * math.sin(f * _degToRad) +
        0.281 * math.sin((m + f) * _degToRad) +
        0.278 * math.sin((m - f) * _degToRad) +
        0.173 * math.sin((2 * d - f) * _degToRad);
    return (longitude: _norm360(lon), latitude: lat);
  }

  /// Geocentric ecliptic longitude of the Sun, in degrees.
  static double _sunEclipticLongitude(DateTime utc) {
    final t = _julianCenturies(utc);
    final days = t * 36525.0;
    final m = _norm360(357.529 + 0.98560028 * days);
    final l0 = _norm360(280.46646 + 0.98564736 * days);
    return _norm360(l0 +
        1.915 * math.sin(m * _degToRad) +
        0.020 * math.sin(2 * m * _degToRad));
  }

  static double _obliquity(DateTime utc) {
    final t = _julianCenturies(utc);
    return 23.4393 - 0.0130042 * t;
  }

  /// Converts ecliptic (lon, lat) to equatorial RA/Dec, in degrees.
  static ({double ra, double dec}) _eclipticToEquatorial(
      double lonDeg, double latDeg, DateTime utc) {
    final eps = _obliquity(utc) * _degToRad;
    final lon = lonDeg * _degToRad;
    final lat = latDeg * _degToRad;
    final ra = math.atan2(
        math.sin(lon) * math.cos(eps) - math.tan(lat) * math.sin(eps),
        math.cos(lon));
    final dec = math.asin(math.sin(lat) * math.cos(eps) +
        math.cos(lat) * math.sin(eps) * math.sin(lon));
    return (ra: _norm360(ra * _radToDeg), dec: dec * _radToDeg);
  }

  /// Greenwich Mean Sidereal Time, in degrees.
  static double _gmst(DateTime utc) {
    final jd =
        utc.millisecondsSinceEpoch / Duration.millisecondsPerDay + 2440587.5;
    final t = (jd - 2451545.0) / 36525.0;
    var gmst = 280.46061837 +
        360.98564736629 * (jd - 2451545.0) +
        0.000387933 * t * t -
        (t * t * t) / 38710000.0;
    return _norm360(gmst);
  }

  static MoonPosition _positionFromRaDec(
      double raDeg, double decDeg, DateTime utc, double latDeg, double lonDeg) {
    final lst = _norm360(_gmst(utc) + lonDeg);
    final ha = _norm180(lst - raDeg);
    final lat = latDeg * _degToRad;
    final dec = decDeg * _degToRad;
    final h = ha * _degToRad;
    final alt = math.asin(math.sin(lat) * math.sin(dec) +
        math.cos(lat) * math.cos(dec) * math.cos(h));
    var az = math.atan2(math.sin(h),
        math.cos(h) * math.sin(lat) - math.tan(dec) * math.cos(lat));
    az = _norm360(az * _radToDeg + 180.0);
    return MoonPosition(altitudeDeg: alt * _radToDeg, azimuthDeg: az);
  }

  /// Moon altitude/azimuth for an observer at [latitudeDeg]/[longitudeDeg].
  static MoonPosition moonPosition(
      DateTime date, double latitudeDeg, double longitudeDeg) {
    final utc = date.toUtc();
    final ecl = _moonEcliptic(utc);
    final eq = _eclipticToEquatorial(ecl.longitude, ecl.latitude, utc);
    return _positionFromRaDec(eq.ra, eq.dec, utc, latitudeDeg, longitudeDeg);
  }

  /// Sun altitude/azimuth for an observer at [latitudeDeg]/[longitudeDeg].
  static SunPosition sunPosition(
      DateTime date, double latitudeDeg, double longitudeDeg) {
    final utc = date.toUtc();
    final lon = _sunEclipticLongitude(utc);
    final eq = _eclipticToEquatorial(lon, 0.0, utc);
    final pos =
        _positionFromRaDec(eq.ra, eq.dec, utc, latitudeDeg, longitudeDeg);
    return SunPosition(
        altitudeDeg: pos.altitudeDeg, azimuthDeg: pos.azimuthDeg);
  }

  /// Local sunset on [date] (civil day in the observer's timezone) at the
  /// given location. Returns null near the poles on days without sunset.
  static DateTime? sunsetOn(
      DateTime date, double latitudeDeg, double longitudeDeg) {
    // Sample the Sun's altitude every 10 minutes over the local day.
    final localMidnight = DateTime(date.year, date.month, date.day);
    final offset = date.timeZoneOffset;
    DateTime? sunset;
    double prevAlt =
        sunPosition(localMidnight.subtract(offset), latitudeDeg, longitudeDeg)
            .altitudeDeg;
    for (var minutes = 10; minutes <= 24 * 60; minutes += 10) {
      final instant =
          localMidnight.add(Duration(minutes: minutes)).subtract(offset);
      final alt = sunPosition(instant, latitudeDeg, longitudeDeg).altitudeDeg;
      if (prevAlt >= 0 && alt < 0) {
        // Linear interpolation of the crossing.
        final frac = prevAlt / (prevAlt - alt);
        sunset = localMidnight
            .add(Duration(minutes: minutes - 10))
            .add(Duration(milliseconds: (frac * 10 * 60 * 1000).round()));
        break;
      }
      prevAlt = alt;
    }
    return sunset;
  }

  // ------------------------------------------------------------------
  // Moonrise / moonset
  // ------------------------------------------------------------------

  /// Moonrise and moonset on the civil day of [date] at the given
  /// location. The day is sampled every 10 minutes and crossings of
  /// altitude 0.125 deg (upper limb, corrected for refraction and
  /// parallax) are interpolated. Times are returned in local time.
  static MoonRiseSet moonRiseSet(
      DateTime date, double latitudeDeg, double longitudeDeg) {
    const double horizon = 0.125;
    final localMidnight = DateTime(date.year, date.month, date.day);
    final offset = date.timeZoneOffset;
    DateTime? rise;
    DateTime? set;
    double prevAlt =
        moonPosition(localMidnight.subtract(offset), latitudeDeg, longitudeDeg)
            .altitudeDeg;
    for (var minutes = 10; minutes <= 24 * 60; minutes += 10) {
      final instant =
          localMidnight.add(Duration(minutes: minutes)).subtract(offset);
      final alt = moonPosition(instant, latitudeDeg, longitudeDeg).altitudeDeg;
      final frac = (prevAlt - horizon) / (prevAlt - alt);
      if (prevAlt < horizon && alt >= horizon && rise == null) {
        rise = localMidnight
            .add(Duration(minutes: minutes - 10))
            .add(Duration(milliseconds: (frac * 10 * 60 * 1000).round()));
      } else if (prevAlt >= horizon && alt < horizon && set == null) {
        set = localMidnight
            .add(Duration(minutes: minutes - 10))
            .add(Duration(milliseconds: (frac * 10 * 60 * 1000).round()));
      }
      prevAlt = alt;
      if (rise != null && set != null) break;
    }
    return MoonRiseSet(moonrise: rise, moonset: set);
  }

  /// Sighting-visibility score of the Moon at sunset on [date] at the
  /// given location: 0 = not visible, 1 = maybe visible, 2 = likely
  /// visible. Based on the Moon's age and its altitude at local sunset
  /// (a simplified Danjon-style criterion).
  static int visibilityAtSunset(
      DateTime date, double latitudeDeg, double longitudeDeg) {
    final sunset = sunsetOn(date, latitudeDeg, longitudeDeg);
    if (sunset == null) return 0;
    final phase = phaseAt(sunset);
    final pos = moonPosition(sunset, latitudeDeg, longitudeDeg);
    final ageHours = phase.ageDays * 24.0;
    if (pos.altitudeDeg < 0) return 0;
    if (ageHours > 20 && pos.altitudeDeg > 5) return 2;
    if (ageHours > 15 && pos.altitudeDeg > 2) return 1;
    return 0;
  }

  // ------------------------------------------------------------------
  // Elongation, crescent width and true conjunction
  // ------------------------------------------------------------------

  /// Geocentric elongation of the Moon from the Sun, in degrees,
  /// normalised to (-180, 180]. 0 at conjunction (new Moon), ~180 at
  /// full Moon. Negative just before conjunction, positive just after.
  static double elongationDeg(DateTime date) {
    final utc = date.toUtc();
    final moonLon = _moonEcliptic(utc).longitude;
    final sunLon = _sunEclipticLongitude(utc);
    return _norm180(moonLon - sunLon);
  }

  /// Width of the illuminated crescent in arc-minutes, from the
  /// elongation: W' = d * (1 - cos(elongation)) / 2 with a mean
  /// apparent lunar diameter d = 31 arc-min. (The true diameter
  /// varies between ~29.3 and ~34.1 arc-min with the Moon's distance;
  /// using the mean keeps the Odeh parameter within ~0.1 arc-min of
  /// the true value for a young crescent.)
  static double crescentWidthArcmin(DateTime date) {
    final elong = elongationDeg(date) * _degToRad;
    return 31.0 * (1 - math.cos(elong)) / 2.0;
  }

  /// Mean conjunction (new Moon) strictly after [after].
  static DateTime meanConjunctionOnOrAfter(DateTime after) =>
      _meanPhaseInstant(after, 0.0);

  /// Mean conjunction (new Moon) strictly before [after].
  static DateTime meanConjunctionBefore(DateTime after) =>
      _meanPhaseInstant(after, 0.0).subtract(Duration(
          milliseconds: (synodicMonth * Duration.millisecondsPerDay).round()));

  /// True (astronomical) conjunction nearest [meanInstant].
  ///
  /// The mean instant from the synodic month can be ~10 hours away
  /// from the true conjunction (e.g. Dec 2026: mean 10:42 UTC,
  /// true 00:52 UTC on 9 Dec). This solves for the instant where the
  /// Moon's ecliptic longitude equals the Sun's (elongation 0) by
  /// bisection over a +-14 h window around the mean instant.
  /// Accuracy is limited by the low-precision position model
  /// (~+-0.3 deg in longitude, i.e. roughly +-30 min in time).
  static DateTime trueConjunctionNear(DateTime meanInstant) {
    var lo = meanInstant.subtract(const Duration(hours: 14));
    var hi = meanInstant.add(const Duration(hours: 14));
    // Elongation is negative before conjunction and positive after.
    for (var i = 0; i < 50; i++) {
      final mid =
          lo.add(Duration(milliseconds: hi.difference(lo).inMilliseconds ~/ 2));
      if (elongationDeg(mid) < 0) {
        lo = mid;
      } else {
        hi = mid;
      }
      if (hi.difference(lo).inMinutes < 1) break;
    }
    return lo
        .add(Duration(milliseconds: hi.difference(lo).inMilliseconds ~/ 2));
  }

  /// Cycle angle in [0, 360): 0 at conjunction, 90 at first quarter,
  /// 180 at full Moon, 270 at last quarter. This is the same angle
  /// the web version solves on (cycleDeg in moon.ts), so the true
  /// quarter/full instants below land on the web's local days.
  static double cycleDeg(DateTime date) {
    final e = elongationDeg(date);
    return e < 0 ? e + 360 : e;
  }

  /// True instant of the phase at [targetDeg] (90/180/270) nearest
  /// the mean instant [meanInstant]. The mean instant can be many
  /// hours away from the true phase (Dec 2026 first quarter: mean
  /// falls on 16 Dec local, true is 17 Dec 05:43 UTC), so this scans
  /// a +-36 h window for the cycle crossing and bisects on the
  /// unwrapped cycle value, like the web's findPhaseEvent. Falls
  /// back to [meanInstant] if no crossing is found in the window.
  static DateTime truePhaseNear(DateTime meanInstant, double targetDeg) {
    final meanCycle = cycleDeg(meanInstant);
    final targetU = meanCycle + _norm180(targetDeg - meanCycle);
    double u(DateTime t) => meanCycle + _norm180(cycleDeg(t) - meanCycle);
    var prevT = meanInstant.subtract(const Duration(hours: 36));
    var prevV = u(prevT) - targetU;
    for (var h = -35; h <= 36; h++) {
      final t = meanInstant.add(Duration(hours: h));
      final v = u(t) - targetU;
      if (prevV <= 0 && v >= 0) {
        var lo = prevT;
        var hi = t;
        for (var i = 0; i < 48; i++) {
          final mid = lo.add(
              Duration(milliseconds: hi.difference(lo).inMilliseconds ~/ 2));
          if (u(mid) - targetU < 0) {
            lo = mid;
          } else {
            hi = mid;
          }
        }
        return lo.add(
            Duration(milliseconds: hi.difference(lo).inMilliseconds ~/ 2));
      }
      prevT = t;
      prevV = v;
    }
    return meanInstant;
  }

  // ------------------------------------------------------------------
  // Sunset and Moonrise/Moonset in UTC for a local civil day
  // ------------------------------------------------------------------

  /// Sunset (upper limb, Sun altitude -0.833 deg) in UTC on the
  /// civil day [localDate] at the given location, or null near the
  /// poles on days without a sunset (polar night) or without a
  /// sunrise. Computed analytically (solar transit from GMST +
  /// hour angle), so it is fast enough to call once per map cell.
  /// Verified against the sampling-based [sunsetOn] (see
  /// test/moon_calculator_test.dart).
  static DateTime? sunsetUtcForLocalDate(
      DateTime localDate, double latitudeDeg, double longitudeDeg) {
    // Approximate solar noon in UTC: 12:00 minus longitude/15 hours.
    final approxNoon =
        DateTime.utc(localDate.year, localDate.month, localDate.day, 12)
            .subtract(Duration(minutes: (longitudeDeg * 4).round()));
    final sunLon = _sunEclipticLongitude(approxNoon);
    final eq = _eclipticToEquatorial(sunLon, 0.0, approxNoon);
    final latRad = latitudeDeg * _degToRad;
    final decRad = eq.dec * _degToRad;
    final cosH =
        (math.sin(-0.833 * _degToRad) - math.sin(latRad) * math.sin(decRad)) /
            (math.cos(latRad) * math.cos(decRad));
    if (cosH < -1.0 || cosH > 1.0) return null;
    final hHours = math.acos(cosH) * _radToDeg / 15.0;
    // Transit: GMST(t) + longitude = RA. GMST grows 360.9856 deg/day.
    final gmstNoon = _gmst(approxNoon);
    final deltaDeg = _norm180(eq.ra - longitudeDeg - gmstNoon);
    final transit = approxNoon.add(Duration(
        milliseconds: (deltaDeg / 360.98564736629 * 86400000).round()));
    return transit.add(Duration(milliseconds: (hHours * 3600000).round()));
  }

  /// Moonrise and Moonset in UTC on the civil day [localDate] at the
  /// given location (the local day is taken in the location's own
  /// longitude-based timezone, not the device timezone). Either value
  /// is null when the Moon does not rise/set on that local day.
  /// 10-minute sampling with linear interpolation of the 0.125 deg
  /// horizon crossing; expected error roughly +-30 min.
  static ({DateTime? riseUtc, DateTime? setUtc}) moonRiseSetUtc(
      DateTime localDate, double latitudeDeg, double longitudeDeg) {
    const double horizon = 0.125;
    final startUtc =
        DateTime.utc(localDate.year, localDate.month, localDate.day)
            .subtract(Duration(minutes: (longitudeDeg * 4).round()));
    DateTime? rise;
    DateTime? set;
    double prevAlt =
        moonPosition(startUtc, latitudeDeg, longitudeDeg).altitudeDeg;
    for (var minutes = 10; minutes <= 24 * 60; minutes += 10) {
      final instant = startUtc.add(Duration(minutes: minutes));
      final alt = moonPosition(instant, latitudeDeg, longitudeDeg).altitudeDeg;
      final frac = (prevAlt - horizon) / (prevAlt - alt);
      if (prevAlt < horizon && alt >= horizon && rise == null) {
        rise = startUtc
            .add(Duration(minutes: minutes - 10))
            .add(Duration(milliseconds: (frac * 10 * 60 * 1000).round()));
      } else if (prevAlt >= horizon && alt < horizon && set == null) {
        set = startUtc
            .add(Duration(minutes: minutes - 10))
            .add(Duration(milliseconds: (frac * 10 * 60 * 1000).round()));
      }
      prevAlt = alt;
      if (rise != null && set != null) break;
    }
    return (riseUtc: rise, setUtc: set);
  }
}
