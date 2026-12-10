import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patty/design/widgets.dart';
import 'package:patty/domain/log.dart';
import 'package:patty/mood/mood_screen.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('MOOD-1 one tap on a face logs the mood', (t) async {
    final h = AppHarness();
    await h.pump(t);
    await t.tap(find.widgetWithText(InkWell, 'Mood'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.text('Good'));
    await h.run(t, () async {});
    await t.pump(const Duration(milliseconds: 400));
    final logs = await t.runAsync(() => h.repoH.repo.all());
    expect((logs!.single as MoodLog).level, 4);
    expect(
      find.descendant(of: find.byType(PattyRow), matching: find.text('Good')),
      findsOneWidget,
    );
    await h.close(t);
  });

  testWidgets('MOOD-2 details: energy, stress and a note are kept', (t) async {
    final h = AppHarness();
    await h.pump(t);
    await t.tap(find.widgetWithText(InkWell, 'Mood'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.text('Add details'));
    await t.pump();
    await t.tap(find.text('Great'));
    await t.pump();
    await t.tap(find.text('3').first); // energy 3
    await t.tap(find.text('2').last); // stress 2
    await t.enterText(find.byType(TextField), 'slept well');
    await t.tap(find.text('Save'));
    await h.run(t, () async {});
    final m = (await t.runAsync(() => h.repoH.repo.all()))!.single as MoodLog;
    expect([m.level, m.energy, m.stress, m.note], [5, 3, 2, 'slept well']);
    await h.close(t);
  });

  testWidgets('MOOD-3 the Mood screen shows average and distribution', (
    t,
  ) async {
    final h = AppHarness();
    await h.run(t, () async {
      final r = h.repoH.repo;
      await r.createMood(4, at: DateTime.utc(2026, 11, 20, 9));
      await r.createMood(2, at: DateTime.utc(2026, 11, 21, 9));
      await r.createMood(3, at: DateTime.utc(2026, 11, 22, 9));
    });
    await h.pumpScreen(t, MoodScreen(deps: h.deps));
    await h.run(t, () async {});
    expect(find.text('3'), findsWidgets); // average 3.0 -> "3.0"
    expect(find.text('3.0'), findsOneWidget);
    expect(find.text('Entries'.toUpperCase()), findsOneWidget);
    await h.close(t);
  });
}
