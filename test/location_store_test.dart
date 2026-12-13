import 'package:al_qamar_sighting/models/location.dart';
import 'package:al_qamar_sighting/services/location_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('custom location round-trips through SharedPreferences', () async {
    SharedPreferences.setMockInitialValues({});
    final store = LocationStore();
    const custom = AppLocation(
      countryCode: 'CUSTOM',
      countryName: '',
      cityName: 'Sítio da Serra',
      latitude: -8.12,
      longitude: -35.22,
      isCustom: true,
    );
    await store.save(custom);
    final loaded = await store.load();
    expect(loaded.isCustom, isTrue);
    expect(loaded.cityName, 'Sítio da Serra');
    expect(loaded.latitude, -8.12);
    expect(loaded.longitude, -35.22);
    expect(loaded.label, 'Sítio da Serra');
  });

  test('AppLocation.custom factory', () {
    final custom = AppLocation.custom(
      name: 'Fazenda Lua',
      latitude: 12.5,
      longitude: -45.0,
    );
    expect(custom.isCustom, isTrue);
    expect(custom.countryCode, 'CUSTOM');
    expect(custom.label, 'Fazenda Lua');
  });

  test('city location round-trips and replaces a custom one', () async {
    SharedPreferences.setMockInitialValues({});
    final store = LocationStore();
    await store.save(
      AppLocation.custom(name: 'Lugar X', latitude: 0, longitude: 0),
    );
    expect((await store.load()).isCustom, isTrue);
    await store.save(AppLocation.defaultLocation);
    final loaded = await store.load();
    expect(loaded.isCustom, isFalse);
    expect(loaded.cityName, 'Recife');
    expect(loaded.countryCode, 'BR');
  });

  test('no saved location loads unknown, not Recife', () async {
    SharedPreferences.setMockInitialValues({});
    final loaded = await LocationStore().load();
    expect(loaded, AppLocation.unknown);
    expect(loaded.isUnknown, isTrue);
  });
}
