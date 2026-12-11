import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the quick-log ring on Today and taps one tracker ("Water", "Mood").
Future<void> openQuickLog(WidgetTester t, String tracker) async {
  await t.tap(find.byKey(const Key('quick-log')));
  await t.pump();
  await t.pump(const Duration(milliseconds: 700));
  await t.tap(find.byKey(Key('quick-log-node-${tracker.toLowerCase()}')));
  await t.pump();
  await t.pump(const Duration(milliseconds: 700));
}
