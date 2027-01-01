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

  test('ONB-19 onboarding adds no network or camera permission', () {
    final xml = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(xml, isNot(contains('android.permission.INTERNET')));
    expect(xml, isNot(contains('android.permission.CAMERA')));
    // Google Play refuses the direct request from an app like this one.
    expect(xml, isNot(contains('REQUEST_IGNORE_BATTERY_OPTIMIZATIONS')));
    expect(
      findForbiddenPermissions(
        '<uses-permission android:name="android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS"/>',
      ),
      hasLength(1),
    );
  });

  test('PHO-17 photos add no network or camera permission', () {
    final xml = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(findForbiddenPermissions(xml), isEmpty);
    expect(xml, isNot(contains('android.permission.CAMERA')));
    expect(xml, isNot(contains('READ_MEDIA')));
    expect(xml, isNot(contains('READ_EXTERNAL_STORAGE')));
  });

  test('HC-3 only the listed health permissions, no network, no extras', () {
    final xml = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(declaredHealthPermissions(xml), healthPermissions);
    expect(healthPermissions, hasLength(14));
    expect(xml, isNot(contains('android.permission.INTERNET')));
    expect(xml, isNot(contains('READ_HEALTH_DATA_IN_BACKGROUND')));
    expect(xml, isNot(contains('READ_HEALTH_DATA_HISTORY')));
    expect(xml, contains('androidx.health.ACTION_SHOW_PERMISSIONS_RATIONALE'));
    expect(xml, contains('android.intent.action.VIEW_PERMISSION_USAGE'));
  });

  test('HC-3 an unlisted health permission is reported', () {
    const xml =
        '<manifest><uses-permission android:name="android.permission.health.READ_HEART_RATE"/></manifest>';
    expect(declaredHealthPermissions(xml).difference(healthPermissions), {
      'android.permission.health.READ_HEART_RATE',
    });
  });

  test('POL-7 resources used only by name survive release shrinking', () {
    final keep = File('android/app/src/main/res/raw/keep.xml')
        .readAsStringSync();
    expect(keep, contains('@drawable/ic_stat_patty'));
    expect(
      File('android/app/src/main/res/drawable/ic_stat_patty.xml').existsSync(),
      isTrue,
    );
  });
}
