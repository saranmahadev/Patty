import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/check_manifest.dart';

void main() {
  test('PRIV-1 the internet permission is forbidden', () {
    const xml =
        '<manifest><uses-permission android:name="android.permission.INTERNET"/></manifest>';
    expect(findForbiddenPermissions(xml), ['android.permission.INTERNET']);
  });

  test('PRIV-2 allowed permissions pass', () {
    const xml =
        '<manifest><uses-permission android:name="android.permission.USE_BIOMETRIC"/></manifest>';
    expect(findForbiddenPermissions(xml), isEmpty);
  });

  test('PRIV-3 the app manifest declares no forbidden permission', () {
    final xml = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(findForbiddenPermissions(xml), isEmpty);
  });
}
