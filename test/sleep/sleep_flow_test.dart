import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patty/domain/log.dart';
import 'package:patty/sleep/sleep_screen.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('SLP-3 log last night in one entry; Today shows the duration', (
    t,
  ) async {
    final h = AppHarness();
    await h.pump(t);
    await t.tap(find.widgetWithText(InkWell, 'Sleep'));
    await h.run(t, () async {});
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('23:00'), findsOneWidget);
    expect(find.text('07:00'), findsOneWidget);
    expect(find.text('8h asleep'), findsOneWidget);
    await t.tap(find.text('4'));
    await t.tap(find.text('Save'));
    await h.run(t, () async {});
    await t.pump(const Duration(milliseconds: 400));
    final s = (await t.runAsync(() => h.repoH.repo.all()))!.single as SleepLog;
    expect([s.bedMinutes, s.wakeMinutes, s.quality], [23 * 60, 7 * 60, 4]);
    expect(s.localDay, '2026-11-22'); // filed under the morning it was logged
    expect(find.text('8h'), findsWidgets);
    await h.close(t);
  });

  testWidgets('SLP-4 Sleep screen shows average, consistency and quality', (
    t,
  ) async {
    final h = AppHarness();
    await h.run(t, () async {
      final r = h.repoH.repo;
      await r.createSleep(
        bedMinutes: 23 * 60,
        wakeMinutes: 7 * 60,
        wake: DateTime.utc(2026, 11, 21, 7),
        quality: 4,
      );
      await r.createSleep(
        bedMinutes: 23 * 60 + 40,
        wakeMinutes: 6 * 60 + 20,
        wake: DateTime.utc(2026, 11, 22, 6, 20),
        quality: 2,
      );
    });
    await h.pumpScreen(t, SleepScreen(deps: h.deps));
    await h.run(t, () async {});
    expect(find.text('7h 20m'), findsWidgets); // mean of 8h and 6h40
    expect(find.text('±20m'), findsOneWidget); // bedtime spread
    expect(find.text('3.0'), findsOneWidget);
    await h.close(t);
  });
}
