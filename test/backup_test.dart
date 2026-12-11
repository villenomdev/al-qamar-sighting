// Tests for the Backup section (Allyson, 2026-12-11):
//  - Settings has a "Backup" divider with "Importar backup"
//    (download icon) and "Exportar backup" (upload icon);
//  - the backup is a versioned JSON with the interface settings and
//    the calendar sightings, each photo embedded in base64 in its
//    own day's entry;
//  - export/import round trip restores the photo on its date;
//  - unknown versions and malformed files are refused;
//  - invalid settings values fall back to the app defaults.
import 'dart:convert';
import 'dart:io';

import 'package:al_qamar_sighting/main.dart';
import 'package:al_qamar_sighting/models/location.dart';
import 'package:al_qamar_sighting/models/sighting.dart';
import 'package:al_qamar_sighting/screens/settings_screen.dart';
import 'package:al_qamar_sighting/services/backup_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

BackupSettings _settings() => const BackupSettings(
      languageCode: 'pt',
      interfaceStyle: themeDark,
      fontSize: 16,
      location: AppLocation.defaultLocation,
    );

void main() {
  group('BackupData format', () {
    test('round trip keeps settings and sightings', () {
      final data = BackupData(
        version: kBackupFormatVersion,
        settings: _settings(),
        sightings: [
          BackupSighting(
            date: DateTime(2026, 12, 9),
            seen: true,
            photoBase64: base64Encode([1, 2, 3]),
            photoExt: 'png',
          ),
          BackupSighting(date: DateTime(2026, 12, 10), seen: false),
        ],
      );
      final parsed = BackupData.parse(data.encode());
      expect(parsed.version, kBackupFormatVersion);
      expect(parsed.settings.languageCode, 'pt');
      expect(parsed.settings.interfaceStyle, themeDark);
      expect(parsed.settings.fontSize, 16);
      expect(parsed.settings.location.cityName, 'Recife');
      expect(parsed.sightings.length, 2);
      expect(parsed.sightings[0].date, DateTime(2026, 12, 9));
      expect(parsed.sightings[0].seen, isTrue);
      expect(parsed.sightings[0].photoBase64, base64Encode([1, 2, 3]));
      expect(parsed.sightings[0].photoExt, 'png');
      expect(parsed.sightings[1].photoBase64, isNull);
    });

    test('unknown version and malformed files are refused', () {
      expect(
        () => BackupData.parse(
          jsonEncode({'version': 999, 'settings': {}, 'sightings': []}),
        ),
        throwsFormatException,
        reason: 'a future format version must be refused, not guessed',
      );
      expect(
        () => BackupData.parse(jsonEncode({'settings': {}, 'sightings': []})),
        throwsFormatException,
        reason: 'a backup without a version must be refused',
      );
      expect(() => BackupData.parse('not json at all'), throwsFormatException);
      expect(() => BackupData.parse('[1, 2, 3]'), throwsFormatException);
    });

    test('invalid settings values fall back to the app defaults', () {
      final parsed = BackupData.parse(jsonEncode({
        'version': 1,
        'settings': {
          'languageCode': 'xx',
          'interfaceStyle': 'neon',
          'fontSize': 99,
          'location': {'cityName': '', 'latitude': 500, 'longitude': 0},
        },
        'sightings': [],
      }));
      expect(parsed.settings.languageCode, 'pt');
      expect(parsed.settings.interfaceStyle, themeDefault);
      expect(parsed.settings.fontSize, kFontSizeMax,
          reason: 'a font size above the limit is clamped to 18');
      expect(parsed.settings.location, AppLocation.defaultLocation);
    });
  });

  group('BackupService photos', () {
    late Directory sourceDir;
    late Directory restoreDir;

    setUp(() {
      sourceDir = Directory.systemTemp.createTempSync('backup_src');
      restoreDir = Directory.systemTemp.createTempSync('backup_dst');
    });

    tearDown(() {
      sourceDir.deleteSync(recursive: true);
      restoreDir.deleteSync(recursive: true);
    });

    test('export/import round trip restores the photo on its date', () async {
      final photoFile = File('${sourceDir.path}/moon.jpg')
        ..writeAsBytesSync([10, 20, 30, 40, 50]);
      final service = BackupService();
      final json = await service.buildBackup(
        settings: _settings(),
        sightings: [
          Sighting(
            date: DateTime(2026, 12, 9),
            seen: true,
            photoPath: photoFile.path,
          ),
          Sighting(date: DateTime(2026, 12, 10), seen: false),
        ],
      );
      final restored = await service.restorePhotos(
        BackupData.parse(json),
        restoreDir,
      );
      expect(restored.length, 2);
      expect(restored[0].date, DateTime(2026, 12, 9));
      expect(restored[0].seen, isTrue);
      expect(restored[0].photoPath, isNotNull);
      expect(
        restored[0].photoPath,
        '${restoreDir.path}/2026-12-09.jpg',
        reason: 'the photo file is named after its day, so it lands '
            'on the right calendar block',
      );
      expect(
          File(restored[0].photoPath!).readAsBytesSync(), [10, 20, 30, 40, 50]);
      expect(restored[1].photoPath, isNull);
    });

    test('a photo whose file is gone does not fail the backup', () async {
      final service = BackupService();
      final json = await service.buildBackup(
        settings: _settings(),
        sightings: [
          Sighting(
            date: DateTime(2026, 12, 9),
            seen: true,
            photoPath: '${sourceDir.path}/gone.jpg',
          ),
        ],
      );
      final data = BackupData.parse(json);
      expect(data.sightings.length, 1);
      expect(data.sightings.single.photoBase64, isNull,
          reason: 'the entry is kept without a photo');
      final restored = await service.restorePhotos(data, restoreDir);
      expect(restored.single.photoPath, isNull);
    });

    test('invalid photo base64 is discarded on import', () async {
      final data = BackupData(
        version: kBackupFormatVersion,
        settings: _settings(),
        sightings: [
          BackupSighting(
            date: DateTime(2026, 12, 9),
            seen: true,
            photoBase64: '!!!not-base64!!!',
            photoExt: 'jpg',
          ),
        ],
      );
      final restored = await BackupService().restorePhotos(data, restoreDir);
      expect(restored.single.photoPath, isNull);
      expect(restored.single.seen, isTrue,
          reason: 'the mark itself is kept even without the photo');
    });
  });

  testWidgets(
      'Settings has a Backup divider with Importar and Exportar '
      'backup', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});

    var importTapped = false;
    var exportTapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          languageCode: 'pt',
          onLanguageChanged: (_) {},
          location: AppLocation.defaultLocation,
          onLocationChanged: (_) {},
          interfaceStyle: themeDark,
          onInterfaceChanged: (_) {},
          fontSize: 14,
          onFontSizeChanged: (_) {},
          calendarType: 'gregorian',
          onCalendarTypeChanged: (_) {},
          onImportBackup: () => importTapped = true,
          onExportBackup: () => exportTapped = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // A seção Lembrete entrou entre Interface e Backup: rola até o
    // divisor Backup antes de conferir as opções.
    await tester.scrollUntilVisible(
      find.text('Backup'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Backup'), findsOneWidget);
    expect(find.text('Importar backup'), findsOneWidget);
    expect(find.text('Exportar backup'), findsOneWidget);
    expect(find.byIcon(Icons.download_outlined), findsOneWidget,
        reason: 'import uses the down-arrow-into-tray icon');
    expect(find.byIcon(Icons.upload_outlined), findsOneWidget,
        reason: 'export uses the up-arrow-out-of-the-box icon');

    await tester.tap(find.byKey(const Key('importBackupTile')));
    await tester.pump();
    expect(importTapped, isTrue);
    await tester.tap(find.byKey(const Key('exportBackupTile')));
    await tester.pump();
    expect(exportTapped, isTrue);
  });

  testWidgets('Backup section is reachable from the app Settings tab',
      (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const AlQamarApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Configurações'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Backup'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Backup'), findsOneWidget);
    expect(find.text('Importar backup'), findsOneWidget);
    expect(find.text('Exportar backup'), findsOneWidget);
  });
}
