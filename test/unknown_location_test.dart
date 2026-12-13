import 'dart:convert';

import 'package:al_qamar_sighting/l10n/strings.dart';
import 'package:al_qamar_sighting/models/location.dart';
import 'package:al_qamar_sighting/screens/home_screen.dart';
import 'package:al_qamar_sighting/screens/settings_screen.dart';
import 'package:al_qamar_sighting/services/backup_service.dart';
import 'package:al_qamar_sighting/services/location_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting('pt');
  });

  test('unknown label exists in all 15 languages', () {
    for (final code in supportedLanguageCodes) {
      expect(t('unknownLocation', code), isNotEmpty, reason: code);
      expect(t('setLocationHint', code), isNotEmpty, reason: code);
    }
    expect(t('unknownLocation', 'pt'), 'Desconhecido');
    expect(t('unknownLocation', 'en'), 'Unknown');
  });

  test('saving unknown clears a previously saved location', () async {
    SharedPreferences.setMockInitialValues({});
    final store = LocationStore();
    await store.save(AppLocation.defaultLocation);
    expect((await store.load()).cityName, 'Recife');
    await store.save(AppLocation.unknown);
    expect(await store.load(), AppLocation.unknown);
  });

  test('backup exports unknown as null and imports it as unknown', () {
    const settings = BackupSettings(
      languageCode: 'pt',
      interfaceStyle: 'dark',
      fontSize: 14,
      location: AppLocation.unknown,
    );
    final json = settings.toJson();
    expect(json['location'], isNull);
    expect(BackupSettings.fromJson(json).location, AppLocation.unknown);
    expect(
      BackupSettings.fromJson(const {'location': null}).location,
      AppLocation.unknown,
    );
  });

  test('old backup explicitly containing Recife still restores Recife', () {
    final parsed = BackupSettings.fromJson({
      'location': {
        'countryCode': 'BR',
        'countryName': 'Brazil',
        'cityName': 'Recife',
        'latitude': -8.05,
        'longitude': -34.90,
        'isCustom': false,
      },
    });
    expect(parsed.location.cityName, 'Recife');
    expect(parsed.location.isUnknown, isFalse);
    expect(jsonEncode(parsed.toJson()), contains('Recife'));
  });

  testWidgets('fresh Home and Settings show Desconhecido, not Recife',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          languageCode: 'pt',
          onLanguageChanged: (_) {},
          location: AppLocation.unknown,
          onLocationChanged: (_) {},
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Desconhecido'), findsOneWidget);
    expect(find.text('Recife, Brasil'), findsNothing);
    expect(find.text('—'), findsNWidgets(2));

    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          languageCode: 'pt',
          onLanguageChanged: (_) {},
          location: AppLocation.unknown,
          onLocationChanged: (_) {},
          interfaceStyle: 'dark',
          onInterfaceChanged: (_) {},
          fontSize: 14,
          onFontSizeChanged: (_) {},
          calendarType: 'gregorian',
          onCalendarTypeChanged: (_) {},
          onImportBackup: () {},
          onExportBackup: () {},
        ),
      ),
    );
    await tester.pump();
    await tester.scrollUntilVisible(find.text('Desconhecido'), 300);
    expect(find.text('Desconhecido'), findsOneWidget);
    expect(find.text('Recife, Brasil'), findsNothing);
  });
}
