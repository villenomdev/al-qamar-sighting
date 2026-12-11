// Smoke test for the Al-Qamar Sighting app.
//
// This file intentionally replaces the default Flutter counter test that
// `flutter create` generates in CI when the Android scaffold is created:
// the app has no counter and no MyApp class, so the generated test would
// fail `flutter analyze` and block the APK build.

import 'package:al_qamar_sighting/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AlQamarApp widget can be constructed', () {
    const app = AlQamarApp();
    expect(app, isNotNull);
  });
}
