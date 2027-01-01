import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('STORE-10 the app ID', () {
    expect(
      File('android/app/build.gradle.kts').readAsStringSync(),
      contains('applicationId = "in.saranmahadev.patty"'),
    );
    for (final path in [
      'lib/health/hc_mapper.dart',
      'lib/health/health_store.dart',
    ]) {
      expect(
        File(path).readAsStringSync(),
        contains("'in.saranmahadev.patty'"),
        reason: path,
      );
    }
  });
}
