import 'dart:ui' show SemanticsAction;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patty/domain/goals.dart';
import 'package:patty/domain/habits.dart';

import '../support/app_harness.dart';

Future<void> _openTab(AppHarness h, WidgetTester t) async {
  await h.pump(t);
  await t.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Habits'),
    ),
  );
  await t.pump(const Duration(milliseconds: 300));
  await h.run(t, () async {});
}

String? _label(WidgetTester t, Finder f) => t.getSemantics(f).label;

void main() {
  testWidgets('NAV-1 the fourth tab is Habits and Goals is no tab', (t) async {
    final h = AppHarness();
    await h.pump(t);
    final nav = find.byType(NavigationBar);
    for (final l in ['Today', 'Progress', 'History', 'Habits', 'Settings']) {
      expect(find.descendant(of: nav, matching: find.text(l)), findsOneWidget);
    }
    expect(
      find.descendant(of: nav, matching: find.text('Goals')),
      findsNothing,
    );
    await h.close(t);
  });

  testWidgets('NAV-1 it opens on Habits with a switch to Goals', (t) async {
    final h = AppHarness();
    await h.run(t, () async {
      await h.deps.planner.createGoal(
        name: 'Drink 2.5 L',
        category: 'water',
        kind: GoalKind.daily,
        metric: GoalMetric.water,
        target: 2500,
        startDate: '2026-11-01',
      );
    });
    await _openTab(h, t);
    expect(find.byKey(const Key('habits-view')), findsOneWidget);
    expect(find.text('Drink 2.5 L'), findsNothing);
    await t.tap(find.byKey(const Key('seg-goals')));
    await t.pump(const Duration(milliseconds: 100));
    await h.run(t, () async {});
    expect(find.text('Drink 2.5 L'), findsOneWidget);
    expect(find.byKey(const Key('habits-view')), findsNothing);
    await t.tap(find.byKey(const Key('seg-habits')));
    await t.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('habits-view')), findsOneWidget);
    await h.close(t);
  });

  testWidgets('GRID-6 with no habits the tab explains and shows no grid', (
    t,
  ) async {
    final h = AppHarness();
    await _openTab(h, t);
    expect(find.textContaining('A habit is a repeated action'), findsOneWidget);
    expect(find.byKey(const Key('habit-grid')), findsNothing);
    expect(find.byKey(const Key('stat-current')), findsNothing);
    await h.close(t);
  });

  testWidgets('GRID-5 GRID-6 the figures come from the stored days', (t) async {
    final h = AppHarness();
    late String walk;
    await h.run(t, () async {
      final p = h.deps.planner;
      walk = await p.createHabit(
        name: 'Walk',
        icon: 'walk',
        category: 'workout',
        startDate: '2026-11-01',
      );
      for (final d in ['2026-11-20', '2026-11-21', '2026-11-22']) {
        await p.setHabitDay(walk, d, HabitState.done);
      }
    });
    await _openTab(h, t);
    expect(find.byKey(const Key('habit-grid')), findsOneWidget);
    expect(t.widget<Text>(find.byKey(const Key('stat-current'))).data, '3');
    expect(t.widget<Text>(find.byKey(const Key('stat-longest'))).data, '3');
    expect(t.widget<Text>(find.byKey(const Key('stat-full'))).data, '3');
    expect(find.byKey(const Key('stat-rate')), findsOneWidget);
    await h.close(t);
  });

  testWidgets('GRID-4 GRID-7 picking a habit changes the grid summary', (
    t,
  ) async {
    final h = AppHarness();
    late String a;
    await h.run(t, () async {
      final p = h.deps.planner;
      a = await p.createHabit(
        name: 'Walk',
        icon: 'walk',
        category: 'workout',
        startDate: '2026-11-01',
      );
      await p.createHabit(
        name: 'Water',
        icon: 'water',
        category: 'water',
        startDate: '2026-11-01',
      );
      await p.setHabitDay(a, '2026-11-21', HabitState.done);
    });
    await _openTab(h, t);
    expect(
      _label(t, find.byKey(const Key('habit-grid'))),
      contains('Every habit'),
    );
    await t.ensureVisible(find.byKey(Key('pick-$a')));
    await t.tap(find.byKey(Key('pick-$a')));
    await t.pump(const Duration(milliseconds: 100));
    await h.run(t, () async {});
    expect(_label(t, find.byKey(const Key('habit-grid'))), contains('Walk'));
    expect(t.widget<Text>(find.byKey(const Key('stat-current'))).data, '1');
    await h.close(t);
  });

  testWidgets('NAV-2 Today has no habits but still shows the goal', (t) async {
    final h = AppHarness();
    await h.run(t, () async {
      final p = h.deps.planner;
      await p.createHabit(
        name: 'Walk',
        icon: 'walk',
        category: 'workout',
        startDate: '2026-11-01',
      );
      await p.createGoal(
        name: 'Drink 2.5 L',
        category: 'water',
        kind: GoalKind.daily,
        metric: GoalMetric.water,
        target: 2500,
        startDate: '2026-11-01',
      );
    });
    await h.pump(t);
    await h.run(t, () async {});
    expect(find.text('Walk'), findsNothing);
    expect(find.text("TODAY'S HABITS"), findsNothing);
    expect(find.text('Drink 2.5 L'), findsOneWidget);
    await h.close(t);
  });

  group('check ring', () {
    Future<(AppHarness, String)> withHabit(WidgetTester t) async {
      final h = AppHarness();
      late String id;
      await h.run(t, () async {
        id = await h.deps.planner.createHabit(
          name: 'Morning weigh-in',
          icon: 'scale',
          category: 'weight',
          startDate: '2026-11-01',
        );
      });
      await _openTab(h, t);
      return (h, id);
    }

    testWidgets(
      'HAB-10 HS-1 due, done and skipped read as rings, never Pending',
      (t) async {
        final (h, id) = await withHabit(t);
        final ring = find.byKey(Key('ring-$id'));
        expect(ring, findsOneWidget);
        expect(find.text('Pending'), findsNothing);
        expect(_label(t, ring), contains('Morning weigh-in'));
        expect(_label(t, ring), contains('due'));
        await t.tap(ring);
        await h.run(t, () async {});
        expect(_label(t, ring), contains('done'));
        expect(await h.deps.planner.habitDays(id), {
          '2026-11-22': HabitState.done,
        });
        await t.longPress(ring);
        await h.run(t, () async {});
        expect(_label(t, ring), contains('skipped'));
        expect(find.text('Pending'), findsNothing);
        await h.close(t);
      },
    );

    testWidgets('HS-2 tap undoes done; long press unskips', (t) async {
      final (h, id) = await withHabit(t);
      final ring = find.byKey(Key('ring-$id'));
      await t.tap(ring);
      await h.run(t, () async {});
      await t.tap(ring);
      await h.run(t, () async {});
      expect(await h.deps.planner.habitDays(id), isEmpty);
      await t.longPress(ring);
      await h.run(t, () async {});
      expect(await h.deps.planner.habitDays(id), {
        '2026-11-22': HabitState.skipped,
      });
      await t.longPress(ring);
      await h.run(t, () async {});
      expect(await h.deps.planner.habitDays(id), isEmpty);
      await h.close(t);
    });

    testWidgets('HS-2 the ring offers both actions to screen readers', (
      t,
    ) async {
      final (h, id) = await withHabit(t);
      final sem = t
          .getSemantics(find.byKey(Key('ring-$id')))
          .getSemanticsData();
      expect(sem.hasAction(SemanticsAction.tap), isTrue);
      expect(sem.hasAction(SemanticsAction.longPress), isTrue);
      await h.close(t);
    });
  });
}
