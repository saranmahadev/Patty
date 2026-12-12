import 'package:flutter/widgets.dart' show Key;
import 'package:flutter_test/flutter_test.dart';
import 'package:patty/water/water_screen.dart';

import '../support/app_harness.dart';
import '../support/quick_log.dart';

void main() {
  testWidgets(
    'WAT-2 Water screen shows total, percent, remaining and history',
    (t) async {
      final h = AppHarness();
      await h.run(t, () async {
        final r = h.repoH.repo;
        await r.createWater(250, at: DateTime.utc(2026, 11, 22, 6));
        await r.createWater(500, at: DateTime.utc(2026, 11, 22, 7));
        await r.createWater(1050, at: DateTime.utc(2026, 11, 22, 7, 30));
      });
      await h.pumpScreen(t, WaterScreen(deps: h.deps));
      await h.run(t, () async {});
      expect(find.text('1.8 L'), findsWidgets);
      expect(find.textContaining('72% of 2.5 L'), findsOneWidget);
      expect(find.textContaining('700 ml remaining'), findsOneWidget);
      expect(find.text('Days on target'.toUpperCase()), findsOneWidget);
      await h.close(t);
    },
  );

  testWidgets('WAT-3 custom serving sizes come from settings', (t) async {
    final h = AppHarness();
    await h.deps.settings.setServingsMl([200, 330]);
    await h.pump(t);
    await openQuickLog(t, 'Water');
    expect(find.text('330 ml'), findsOneWidget);
    expect(find.text('500 ml'), findsNothing);
    await h.close(t);
  });

  testWidgets('PROG-1 Progress lists built trackers and opens one', (t) async {
    final h = AppHarness();
    await h.pump(t);
    await t.tap(find.text('Progress'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Body'), findsOneWidget);
    expect(find.text('Mood'), findsOneWidget);
    await t.tap(find.text('Water'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('water-custom')), findsOneWidget);
    await h.close(t);
  });
}
