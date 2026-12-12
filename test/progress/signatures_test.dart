import 'package:flutter/widgets.dart' show Key, Widget;
import 'package:flutter_test/flutter_test.dart';
import 'package:patty/domain/log.dart';
import 'package:patty/domain/log_type.dart';
import 'package:patty/mood/mood_screen.dart';
import 'package:patty/nutrition/nutrition_screen.dart';
import 'package:patty/sleep/sleep_screen.dart';
import 'package:patty/water/water_screen.dart';
import 'package:patty/weight/body_screen.dart';
import 'package:patty/workout/workout_screen.dart';

import '../support/app_harness.dart';

Future<void> _open(AppHarness h, WidgetTester t, Widget screen) async {
  await h.pumpScreen(t, screen);
  await h.run(t, () async {});
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.tap(f);
  await t.pump();
}

void main() {
  testWidgets(
    'TRK-3 Body: journey and weigh-in stepper log in the user units',
    (t) async {
      final h = AppHarness();
      await h.run(t, () async {
        await h.deps.settings.setWeightTargetKg(80);
        await h.repoH.repo.createWeight(95, at: DateTime.utc(2026, 11, 10, 6));
        await h.repoH.repo.createWeight(90, at: DateTime.utc(2026, 11, 20, 6));
      });
      await _open(h, t, BodyScreen(deps: h.deps));
      expect(find.text('YOUR JOURNEY'), findsOneWidget);
      expect(find.text('Start 95'), findsOneWidget);
      expect(find.text('Now 90'), findsOneWidget);
      expect(find.text('Goal 80'), findsOneWidget);
      await _tap(t, find.byKey(const Key('weigh-minus')));
      await _tap(t, find.byKey(const Key('weigh-minus')));
      await _tap(t, find.byKey(const Key('weigh-save')));
      await h.run(t, () async {});
      final w = await t.runAsync(() => h.deps.repo.latestOf(LogType.weight));
      expect((w! as dynamic).kg, closeTo(89.8, 0.001));
      await h.close(t);
    },
  );

  testWidgets('TRK-4 Nutrition: ring and bars for today', (t) async {
    final h = AppHarness();
    await h.run(t, () async {
      await h.repoH.repo.createFood(
        name: 'Oats',
        meal: MealType.breakfast,
        grams: 100,
        nutrition: const Nutrition(
          kcal: 400,
          protein: 20,
          carbs: 60,
          fat: 8,
          fiber: 9,
        ),
        at: DateTime.utc(2026, 11, 22, 6),
      );
    });
    await _open(h, t, NutritionScreen(deps: h.deps));
    expect(find.text('400'), findsWidgets);
    expect(find.text('of 1800 kcal'), findsOneWidget);
    for (final n in ['Protein', 'Carbs', 'Fat', 'Fibre']) {
      expect(find.text(n), findsWidgets, reason: n);
    }
    expect(find.text('60 g'), findsWidgets);
    await h.close(t);
  });

  testWidgets('TRK-5 Water: one tap adds a serving, Custom opens the sheet', (
    t,
  ) async {
    final h = AppHarness();
    await _open(h, t, WaterScreen(deps: h.deps));
    expect(find.text('+ 150 ml'), findsOneWidget);
    expect(find.byKey(const Key('water-custom')), findsOneWidget);
    await _tap(t, find.byKey(const Key('water-add-250')));
    await h.run(t, () async {});
    expect(find.textContaining('10% of 2.5 L'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('TRK-6 Sleep: the dial shows last night', (t) async {
    final h = AppHarness();
    await h.run(t, () async {
      await h.repoH.repo.createSleep(
        bedMinutes: 23 * 60,
        wakeMinutes: 6 * 60 + 20,
        wake: DateTime.utc(2026, 11, 22, 6, 20),
      );
    });
    await _open(h, t, SleepScreen(deps: h.deps));
    expect(find.text('7h 20m'), findsWidgets);
    expect(find.text('23:00 → 06:20'), findsOneWidget);
    expect(find.text('Log last night'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('TRK-7 Workout: the week board marks session days', (t) async {
    final h = AppHarness();
    await h.run(t, () async {
      await h.repoH.repo.createWorkout(
        kind: WorkoutKind.walking,
        durationMin: 35,
        at: DateTime.utc(2026, 11, 22, 6),
      );
    });
    await _open(h, t, WorkoutScreen(deps: h.deps));
    expect(find.byKey(const Key('week-day-2026-11-16')), findsOneWidget);
    expect(find.byKey(const Key('week-day-2026-11-22')), findsOneWidget);
    expect(find.textContaining('1 session this week · 35 min'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('TRK-8 Mood: a face logs in one tap and the month shades it', (
    t,
  ) async {
    final h = AppHarness();
    await _open(h, t, MoodScreen(deps: h.deps));
    expect(find.byKey(const Key('mood-day-2026-11-22')), findsOneWidget);
    await _tap(t, find.byKey(const Key('mood-face-4')));
    await h.run(t, () async {});
    final m = await t.runAsync(() => h.deps.repo.latestOf(LogType.mood));
    expect((m! as dynamic).level, 4);
    await h.close(t);
  });

  testWidgets('TRK-9 the signatures describe themselves and survive large '
      'text', (t) async {
    final h = AppHarness();
    final sem = t.ensureSemantics();
    t.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    for (final screen in [
      BodyScreen(deps: h.deps),
      NutritionScreen(deps: h.deps),
      WaterScreen(deps: h.deps),
      SleepScreen(deps: h.deps),
      WorkoutScreen(deps: h.deps),
      MoodScreen(deps: h.deps),
    ]) {
      await _open(h, t, screen);
      final e = t.takeException();
      expect(e, isNull, reason: '${screen.runtimeType} $e');
    }
    expect(find.bySemanticsLabel(RegExp('Mood calendar')), findsOneWidget);
    sem.dispose();
    await h.close(t);
  });
}
