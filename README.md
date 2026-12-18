# Al-Qamar Sighting — رؤية القمر

**Al-Qamar Sighting** (رؤية القمر, *Ru'yat al-Qamar* — "the sighting of
the Moon") is an Android app, built with Flutter, for Muslims who
observe the Moon to **catalog their sightings (hilal)**: record when
the Moon was seen, where and how, and follow the start of the months
of the Islamic calendar. The visual theme is Islamic navy blue and
gold, in the "Blue Quran" style, with the Arabic calligraphy رؤية القمر
as the header. All Moon data is calculated on the device, with no
internet needed.

## Download

Download the latest APK from the [Releases page](https://github.com/villenomdev/al-qamar-sighting/releases). As this is an install outside the store, Android may ask for permission to install from unknown sources the first time.

## Features

- **Home:** a realistic Moon in its current phase, moonrise and
  moonset times, and the "Phase dates" list of the cycle: Crescent
  (sighting), First quarter, Full Moon, Last quarter, Urjoon
  al-qadeem, Conjunction and Start of next month (expected). The New
  Moon is shown only on the conjunction day; from the next day the
  phase is the Crescent (Hilal). A quote from Surah Al-Baqarah 189
  closes the screen. Everything is computed for the observation
  location and its timezone.
- **Observation location:** pick from 196 countries and their cities
  (15,242 cities in total) with accent-insensitive city search, use
  GPS, or add a custom location with name, coordinates and timezone.
  On a fresh install the location starts as "Unknown" — nothing is
  invented until you set it.
- **Calendar:** a monthly grid with a realistic Moon for each day,
  from January 1800 to December 2200, with today highlighted. Tap a
  day to mark "Moon sighted" or "Moon not sighted" and attach a photo
  from the camera or gallery; each photo stays tied to its day, with
  a gold dot marking days that have one. Below the grid, a catalog
  lists the main phases of the displayed month.
- **Three calendar systems:** Gregorian, Hijri (tabular Islamic) and
  Persian (Jalali, with layered conversion: Borji era 1220–1303,
  modern official leap-year table 1304–1498, and a fallback
  calculation outside that range). The grid, the phase dates and the
  day sheet follow the chosen system, while sighting marks and photos
  always stay on their real dates. A "Hijri calculation" setting
  shifts the displayed Hijri date by −2 to +2 days, so it can match
  your local sighting announcement.
- **Crescent visibility map (Odeh, 2006):** a world map with the six
  visibility zones for the chosen Hijri month and sighting night, in
  the style of HilalMap, with legend and zoom. The map can be
  downloaded as a PNG image with title, sighting night, conjunction
  instant and legend.
- **Reminders:** alerts for the main Moon phases (up to Urjoon
  al-qadeem) and your own reminders with date, time and free text,
  delivered as local notifications on the device. A settings line
  takes you to the manufacturer's autostart option, so reminders
  also ring with the app closed on phones that restrict background
  apps, such as Xiaomi.
- **Backup:** export and import a JSON file with the interface
  settings, calendar type, Hijri adjustment, location, phase alerts,
  reminders, sighting marks and calendar photos, each photo tied to
  its date.
- **FAQ:** frequently asked questions about the phases, conjunction,
  hilal, the Urjoon al-qadeem observation method, the map, the Odeh
  (2006) criterion and the purpose of the app.
- **Interface:** 15 languages (Portuguese, Spanish, Italian, English,
  French, German, Arabic, Persian, Urdu, Hindi, Bengali, Pashto,
  Bahasa Indonesia, Turkish and Russian, with right-to-left layout
  for Arabic-script languages), four themes (Light, Aqua, Blue Quran
  and Black) and adjustable font size.

## Moon calculations

- Lunar position after Meeus (chapter 47), moonrise and moonset,
  sunset, and the true conjunction refined by bisection. Quarter and
  full Moon dates use the true instants at 90°, 180° and 270°
  elongation. The Urjoon al-qadeem is always the two days before the
  conjunction.
- Odeh (2006) crescent visibility criterion, in six zones: easy for
  naked-eye sighting; may need optical aids; only visible using
  optical aids; Moon over the horizon, not visible; Moon has set;
  before conjunction. It is an approximation (±~1° on the zone
  boundaries).
- Tabular (Kuwaiti) Islamic calendar: the observed month start can
  differ by a day, which is what the Hijri adjustment setting is for.

## Build the APK

```bash
flutter pub get
flutter analyze
flutter build apk --release
```

The GitHub Actions workflow (`.github/workflows/build-apk.yml`) builds
automatically on every push to `main` and publishes the APK as an
artifact named **`al-qamar-sighting.apk`**; a manually dispatched run
can also publish it as a GitHub Release. No secrets or API keys are
needed. The repository holds text files only: the Android scaffold is
generated in CI and the images (calligraphy, Moon texture and icon)
are stored base64-encoded (`.b64`) and decoded before building.
