import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart' show Key, ValueKey;
import 'package:patty/domain/habits.dart';
import 'package:patty/history/day_journal_screen.dart';

import '../support/app_harness.dart';

Future<void> _openHistory(AppHarness h, WidgetTester t) async {
  await h.pump(t);
  await t.tap(find.text('History'));
  await t.pump(const Duration(milliseconds: 300));
  await h.run(t, () async {});
}

void main() {
  testWidgets('HIS-1 days with logs are marked, readable to a screen reader', (
    t,
  ) async {
    final h = AppHarness();
    await h.run(t, () async {
      final r = h.repoH.repo;
      await r.createWater(250, at: DateTime.utc(2026, 11, 20, 6));
      await r.createMood(4, at: DateTime.utc(2026, 11, 20, 20));
    });
    await _openHistory(h, t);
    expect(find.bySemanticsLabel('Day 20, mood, water'), findsOneWidget);
    expect(find.bySemanticsLabel('Day 19, no entries'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('HIS-2 months navigate and later days cannot be opened', (
    t,
  ) async {
    final h = AppHarness();
    await _openHistory(h, t);
    expect(find.text('November 2026'), findsOneWidget);
    await t.tap(find.byTooltip('Previous month'));
    await t.pump();
    expect(find.text('October 2026'), findsOneWidget);
    await t.tap(find.byTooltip('Next month'));
    await t.tap(find.byTooltip('Next month'));
    await t.pump();
    expect(find.text('December 2026'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('day-2026-12-05')));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Nothing was logged on this day.'), findsNothing);
    expect(find.text('Journal'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('HIS-3 a day opens as a journal with summary and logs', (
    t,
  ) async {
    final h = AppHarness();
    await h.run(t, () async {
      final r = h.repoH.repo;
      await r.createWater(500, at: DateTime.utc(2026, 11, 20, 6));
      await r.createMood(4, at: DateTime.utc(2026, 11, 20, 20));
    });
    await _openHistory(h, t);
    await t.tap(find.byKey(const ValueKey('day-2026-11-20')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await h.run(t, () async {});
    expect(find.text('Friday, November 20'), findsOneWidget);
    expect(find.text('500 ml'), findsWidgets);
    expect(find.text('4.0 / 5'), findsOneWidget);
    expect(find.text('LOGGED'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('HIS-4 a journal log can be deleted', (t) async {
    final h = AppHarness();
    await h.run(t, () async {
      await h.repoH.repo.createWater(500, at: DateTime.utc(2026, 11, 20, 6));
    });
    await h.pumpScreen(t, DayJournalScreen(deps: h.deps, day: '2026-11-20'));
    await h.run(t, () async {});
    await t.tap(find.text('Water').last);
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.text('Delete'));
    await t.pump();
    await h.run(t, () async {});
    expect(find.text('Nothing was logged on this day.'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('HIS-5 the journal lists habits done that day', (t) async {
    final h = AppHarness();
    await h.run(t, () async {
      final p = h.deps.planner;
      final id = await p.createHabit(
        name: 'Stretch',
        icon: 'check',
        category: 'workout',
        startDate: '2026-11-01',
      );
      await p.setHabitDay(id, '2026-11-20', HabitState.done);
    });
    await h.pumpScreen(t, DayJournalScreen(deps: h.deps, day: '2026-11-20'));
    await h.run(t, () async {});
    await h.run(t, () async {});
    expect(find.text('HABITS'), findsOneWidget);
    expect(find.text('Stretch'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('HIS-6 a month shows only that month', (t) async {
    final h = AppHarness();
    await h.run(t, () async {
      await h.repoH.repo.createWater(250, at: DateTime.utc(2026, 10, 30, 6));
    });
    await _openHistory(h, t);
    expect(find.bySemanticsLabel('Day 30, no entries'), findsOneWidget);
    await t.tap(find.byTooltip('Previous month'));
    await t.pump();
    await h.run(t, () async {});
    expect(find.bySemanticsLabel('Day 30, water'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('HIS-7 an empty day invents no numbers', (t) async {
    final h = AppHarness();
    await h.pumpScreen(t, DayJournalScreen(deps: h.deps, day: '2026-11-18'));
    await h.run(t, () async {});
    expect(find.text('Nothing was logged on this day.'), findsOneWidget);
    expect(find.text('Water'), findsNothing);
    expect(find.text('LOGGED'), findsNothing);
    await h.close(t);
  });

  testWidgets('INS-8 Insights opens from Progress with 30 and 90 days', (
    t,
  ) async {
    final h = AppHarness();
    await h.pump(t);
    await t.tap(find.text('Progress'));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byKey(const Key('insights-button')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await h.run(t, () async {});
    expect(find.text('30 days'), findsOneWidget);
    expect(find.text('SLEEP AND MOOD'), findsOneWidget);
    expect(find.textContaining('Needs 7 days'), findsOneWidget);
    await t.tap(find.text('90 days'));
    await t.pump();
    expect(find.textContaining('not '), findsWidgets);
    await h.close(t);
  });
}
