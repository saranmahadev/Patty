import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show TextField;
import 'package:patty/domain/goals.dart';
import 'package:patty/domain/habits.dart';
import 'package:patty/goals/goal_detail_screen.dart';
import 'package:patty/goals/habit_detail_screen.dart';

import '../support/app_harness.dart';

Future<void> _openGoalsTab(AppHarness h, WidgetTester t) async {
  await h.pump(t);
  await t.tap(find.text('Goals'));
  await t.pump(const Duration(milliseconds: 300));
}

Future<String> _waterGoal(AppHarness h, WidgetTester t) async {
  late String id;
  await h.run(t, () async {
    id = await h.deps.planner.createGoal(
      name: 'Drink 2.5 L',
      category: 'water',
      kind: GoalKind.daily,
      metric: GoalMetric.water,
      target: 2500,
      startDate: '2026-11-01',
    );
  });
  return id;
}

void main() {
  testWidgets('GOAL-9 the Goals tab lists goals by status', (t) async {
    final h = AppHarness();
    late String paused, done;
    await h.run(t, () async {
      final p = h.deps.planner;
      await p.createGoal(
        name: 'Active one',
        category: 'water',
        kind: GoalKind.daily,
        metric: GoalMetric.water,
        target: 2500,
        startDate: '2026-11-01',
      );
      paused = await p.createGoal(
        name: 'Paused one',
        category: 'sleep',
        kind: GoalKind.daily,
        metric: GoalMetric.sleep,
        target: 8,
        startDate: '2026-11-01',
      );
      done = await p.createGoal(
        name: 'Done one',
        category: 'mood',
        kind: GoalKind.consistency,
        metric: GoalMetric.days,
        target: 3,
        startDate: '2026-11-01',
      );
      await p.setGoalStatus(paused, GoalStatus.paused);
      await p.setGoalStatus(done, GoalStatus.completed, today: '2026-11-20');
    });
    await _openGoalsTab(h, t);
    await h.run(t, () async {});
    expect(find.text('ACTIVE'), findsOneWidget);
    expect(find.text('PAUSED'), findsOneWidget);
    expect(find.text('HISTORY'), findsOneWidget);
    expect(find.text('Active one'), findsOneWidget);
    expect(find.text('Done one'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('GOAL-5 progress follows the logs with no manual step', (
    t,
  ) async {
    final h = AppHarness();
    final id = await _waterGoal(h, t);
    await h.pumpScreen(t, GoalDetailScreen(deps: h.deps, goalId: id));
    await h.run(t, () async {});
    expect(find.text('0% progress'), findsOneWidget);
    await h.run(t, () async {
      await h.repoH.repo.createWater(1800, at: DateTime.utc(2026, 11, 22, 6));
    });
    expect(find.text('72% progress'), findsOneWidget);
    expect(find.textContaining('1.8 L of 2.5 L today'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('GOAL-6 pause then resume from the detail screen', (t) async {
    final h = AppHarness();
    final id = await _waterGoal(h, t);
    await h.pumpScreen(t, GoalDetailScreen(deps: h.deps, goalId: id));
    await h.run(t, () async {});
    await t.tap(find.text('Pause'));
    await h.run(t, () async {});
    expect(find.text('Resume'), findsOneWidget);
    await t.tap(find.text('Resume'));
    await h.run(t, () async {});
    expect(find.text('Pause'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('GOAL-8 a reached goal is offered for completion', (t) async {
    final h = AppHarness();
    final id = await _waterGoal(h, t);
    await h.run(t, () async {
      await h.repoH.repo.createWater(2600, at: DateTime.utc(2026, 11, 22, 6));
    });
    await h.pumpScreen(t, GoalDetailScreen(deps: h.deps, goalId: id));
    await h.run(t, () async {});
    expect(find.text('Mark as completed'), findsOneWidget);
    expect((await h.deps.planner.goals()).single.status, GoalStatus.active);
    await t.tap(find.text('Mark as completed'));
    await h.run(t, () async {});
    final g = (await h.deps.planner.goals()).single;
    expect(g.status, GoalStatus.completed);
    expect(g.completedDate, '2026-11-22');
    await h.close(t);
  });

  testWidgets('GOAL-10 the new-goal flow offers metrics for the kind', (
    t,
  ) async {
    final h = AppHarness();
    await _openGoalsTab(h, t);
    await t.tap(find.byTooltip('New goal'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Body weight'), findsOneWidget);
    expect(find.text('Sleep'), findsNothing);
    await t.tap(find.text('Daily'));
    await t.pump();
    expect(find.text('Sleep'), findsOneWidget);
    expect(find.text('Body weight'), findsNothing);
    await h.close(t);
  });

  testWidgets('GOAL-1 creating a target goal stores the starting value', (
    t,
  ) async {
    final h = AppHarness();
    await h.run(t, () async {
      await h.repoH.repo.createWeight(95, at: DateTime.utc(2026, 11, 20, 6));
    });
    await _openGoalsTab(h, t);
    await t.tap(find.byTooltip('New goal'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await h.run(t, () async {});
    await t.enterText(find.widgetWithText(TextField, 'Target (kg)'), '80');
    await t.tap(find.text('Create goal'));
    await h.run(t, () async {});
    final g = (await h.deps.planner.goals()).single;
    expect(g.baseline, 95);
    expect(g.target, 80);
    expect(g.name, 'Reach 80 kg');
    await h.close(t);
  });

  testWidgets('GOAL-12 Today shows the first active goal', (t) async {
    final h = AppHarness();
    await _waterGoal(h, t);
    await h.pump(t);
    await h.run(t, () async {});
    expect(find.text('ACTIVE GOAL'), findsOneWidget);
    expect(find.text('Drink 2.5 L'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('HAB-10 Today lists habits and toggles Done', (t) async {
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
    await h.pump(t);
    await h.run(t, () async {});
    expect(find.text("TODAY'S HABITS"), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    await t.tap(find.text('Pending'));
    await h.run(t, () async {});
    expect(find.text('Done'), findsOneWidget);
    expect(await h.deps.planner.habitDays(id), {'2026-11-22': HabitState.done});
    await t.tap(find.text('Done'));
    await h.run(t, () async {});
    expect(find.text('Pending'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('HAB-11 the Habits section shows the streak', (t) async {
    final h = AppHarness();
    await h.run(t, () async {
      final p = h.deps.planner;
      final id = await p.createHabit(
        name: 'Walk',
        icon: 'walk',
        category: 'workout',
        startDate: '2026-11-01',
      );
      for (final d in ['2026-11-20', '2026-11-21', '2026-11-22']) {
        await p.setHabitDay(id, d, HabitState.done);
      }
    });
    await _openGoalsTab(h, t);
    await t.tap(find.text('Habits'));
    await t.pump(const Duration(milliseconds: 100));
    await h.run(t, () async {});
    await h.run(t, () async {});
    expect(find.textContaining('3 days streak'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('HAB-7 calendar cycles done, skipped, clear on tap', (t) async {
    final h = AppHarness();
    late String id;
    await h.run(t, () async {
      id = await h.deps.planner.createHabit(
        name: 'Walk',
        icon: 'walk',
        category: 'workout',
        startDate: '2026-11-01',
      );
    });
    final habit = (await t.runAsync(() => h.deps.planner.habits()))!.single;
    await h.pumpScreen(t, HabitDetailScreen(deps: h.deps, habit: habit));
    await h.run(t, () async {});
    final cell = find.bySemanticsLabel(RegExp('Day 10, '));
    expect(cell, findsOneWidget);
    await t.tap(cell);
    await h.run(t, () async {});
    expect((await h.deps.planner.habitDays(id))['2026-11-10'], HabitState.done);
    await t.tap(find.bySemanticsLabel(RegExp('Day 10, ')));
    await h.run(t, () async {});
    expect(
      (await h.deps.planner.habitDays(id))['2026-11-10'],
      HabitState.skipped,
    );
    await t.tap(find.bySemanticsLabel(RegExp('Day 10, ')));
    await h.run(t, () async {});
    expect(await h.deps.planner.habitDays(id), isEmpty);
    // Before the start date a day cannot be marked.
    await h.close(t);
  });

  testWidgets('HAB-9 archived habits leave the list', (t) async {
    final h = AppHarness();
    late String id;
    await h.run(t, () async {
      id = await h.deps.planner.createHabit(
        name: 'Stretch',
        icon: 'check',
        category: 'workout',
        startDate: '2026-11-01',
      );
    });
    await _openGoalsTab(h, t);
    await t.tap(find.text('Habits'));
    await t.pump(const Duration(milliseconds: 100));
    await h.run(t, () async {});
    expect(find.text('Stretch'), findsOneWidget);
    await h.run(t, () => h.deps.planner.archiveHabit(id));
    expect(find.text('Stretch'), findsNothing);
    await h.close(t);
  });
}
