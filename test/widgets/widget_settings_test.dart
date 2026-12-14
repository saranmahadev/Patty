import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show SwitchListTile;
import 'package:patty/settings/app_settings.dart';

import '../support/app_harness.dart';

void main() {
  test('WGT-5 numbers on widgets default on, persist and reset', () async {
    final store = MemorySettingsStore();
    final a = AppSettings(store);
    expect(a.widgetShowValues, isTrue);
    await a.setWidgetShowValues(false);
    final b = AppSettings(store);
    await b.load();
    expect(b.widgetShowValues, isFalse);
    await b.reset();
    expect(b.widgetShowValues, isTrue);
  });

  testWidgets('WGT-5 Settings has the switch', (t) async {
    final h = AppHarness();
    await h.pump(t);
    await t.tap(find.text('Settings'));
    await t.pump(const Duration(milliseconds: 300));
    final row = find.text('Show numbers on widgets');
    await t.ensureVisible(row);
    expect(row, findsOneWidget);
    expect(h.deps.settings.widgetShowValues, isTrue);
    await t.tap(find.widgetWithText(SwitchListTile, 'Show numbers on widgets'));
    await t.pump(const Duration(milliseconds: 50));
    expect(h.deps.settings.widgetShowValues, isFalse);
    await h.close(t);
  });
}
