import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/painting.dart';
import 'package:patty/design/tokens.dart';

import '../../tool/check_manifest.dart';

String _manifest() =>
    File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

String _hex(Color c) =>
    '#${c.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()}';

Map<String, String> _colors(String path) => {
  for (final m in RegExp(
    r'<color name="([a-z_0-9]+)">(#[0-9A-Fa-f]{8})</color>',
  ).allMatches(File(path).readAsStringSync()))
    m.group(1)!: m.group(2)!.toUpperCase(),
};

void main() {
  test('WGT-13 four providers and a private action receiver', () {
    final xml = _manifest();
    for (final n in [
      'QuickLogWidget',
      'WaterWidget',
      'MoodWidget',
      'TodayWidget',
    ]) {
      expect(xml, contains('android:name=".$n"'), reason: n);
    }
    expect(
      RegExp('android.appwidget.action.APPWIDGET_UPDATE').allMatches(xml),
      hasLength(4),
    );
    expect(RegExp('android.appwidget.provider').allMatches(xml), hasLength(4));
    final action = RegExp(
      r'<receiver[^>]*android:name="\.WidgetActionReceiver"[^>]*>',
    ).firstMatch(xml)!.group(0)!;
    expect(action, contains('android:exported="false"'));
    for (final f in [
      'widget_quick_info',
      'widget_water_info',
      'widget_mood_info',
      'widget_today_info',
    ]) {
      expect(File('android/app/src/main/res/xml/$f.xml').existsSync(), isTrue);
    }
  });

  test('WGT-13 widgets add no permission and no network', () {
    final xml = _manifest();
    expect(findForbiddenPermissions(xml), isEmpty);
    expect(xml, isNot(contains('android.permission.INTERNET')));
    final declared = RegExp(r'<uses-permission[^>]*android:name="([^"]+)"')
        .allMatches(xml)
        .map((m) => m.group(1)!);
    expect(
      declared.toSet().difference(allowedPermissions.keys.toSet()),
      isEmpty,
    );
  });

  test('WGT-14 widget colours equal the light and dark tokens', () {
    for (final (path, t) in [
      (
        'android/app/src/main/res/values/widget_colors.xml',
        PattyTokens.standard,
      ),
      (
        'android/app/src/main/res/values-night/widget_colors.xml',
        PattyTokens.dark,
      ),
    ]) {
      final c = _colors(path);
      expect(c['widget_ground'], _hex(t.ground), reason: path);
      expect(c['widget_paper'], _hex(t.paper), reason: path);
      expect(c['widget_hairline'], _hex(t.hairline), reason: path);
      expect(c['widget_ink'], _hex(t.ink), reason: path);
      expect(c['widget_ink2'], _hex(t.ink2), reason: path);
      expect(c['widget_ink3'], _hex(t.ink3), reason: path);
      expect(c['widget_primary'], _hex(t.primary), reason: path);
      expect(c['widget_on_primary'], _hex(t.onPrimary), reason: path);
      expect(c['widget_sage'], _hex(t.sage), reason: path);
      expect(c['widget_sage_tint'], _hex(t.sageTint), reason: path);
    }
  });
}
