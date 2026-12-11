import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patty/domain/log.dart';
import 'package:patty/domain/log_type.dart';
import 'package:patty/workout/exercise_library_screen.dart';
import 'package:patty/workout/workout_screen.dart';

import '../support/app_harness.dart';
import '../support/quick_log.dart';

Future<void> openSheet(WidgetTester t, AppHarness h) async {
  await openQuickLog(t, 'Workout');
  await h.run(t, () async {});
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('WRK-4 a 30-minute walk is two taps: open, Save', (t) async {
    final h = AppHarness();
    await h.pump(t);
    await openSheet(t, h);
    await t.tap(find.text('Save'));
    await h.run(t, () async {});
    await t.pump(const Duration(milliseconds: 400));
    final w =
        (await t.runAsync(() => h.repoH.repo.all()))!.single as WorkoutLog;
    expect([w.kind, w.durationMin], [WorkoutKind.walking, 30]);
    await h.close(t);
  });

  testWidgets('WRK-5 cardio distance shows the calculated pace', (t) async {
    final h = AppHarness();
    await h.pump(t);
    await openSheet(t, h);
    await t.enterText(
      find.widgetWithText(TextField, 'Distance (km, optional)'),
      '3.5',
    );
    await t.pump();
    expect(find.text('Pace 8:34 /km'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('WRK-6 strength sets are saved with exercise, reps and weight', (
    t,
  ) async {
    final h = AppHarness();
    await h.pump(t);
    await openSheet(t, h);
    await t.tap(find.text('Strength'));
    await t.pump();
    await t.tap(find.text('Add set'));
    await t.pump();
    await t.enterText(find.widgetWithText(TextField, 'Exercise'), 'Squat');
    await t.enterText(find.widgetWithText(TextField, 'Reps'), '5');
    await t.enterText(find.widgetWithText(TextField, 'kg'), '60');
    await t.tap(find.text('Save'));
    await h.run(t, () async {});
    await t.pump(const Duration(milliseconds: 400));
    final w =
        (await t.runAsync(() => h.repoH.repo.all()))!.single as WorkoutLog;
    expect(w.kind, WorkoutKind.strength);
    expect(
      [w.sets.single.exercise, w.sets.single.reps, w.sets.single.weightKg],
      ['Squat', 5, 60.0],
    );
    await h.close(t);
  });

  testWidgets('WRK-7 repeat last workout logs it again in one tap', (t) async {
    final h = AppHarness();
    await h.run(t, () async {
      await h.repoH.repo.createWorkout(
        kind: WorkoutKind.running,
        durationMin: 40,
        distanceKm: 6,
        at: DateTime.utc(2026, 11, 20, 7),
      );
    });
    await h.pump(t);
    await openSheet(t, h);
    await t.tap(find.text('Repeat: Running 40 min'));
    await h.run(t, () async {});
    await t.pump(const Duration(milliseconds: 400));
    final all = (await t.runAsync(() => h.repoH.repo.all()))!;
    expect(all.length, 2);
    expect(all.whereType<WorkoutLog>().every((w) => w.distanceKm == 6), isTrue);
    await h.close(t);
  });

  testWidgets('WRK-8 save as template, then it appears in the next sheet', (
    t,
  ) async {
    final h = AppHarness();
    await h.pump(t);
    await openSheet(t, h);
    await t.tap(find.byType(Switch));
    await t.pump();
    await t.enterText(
      find.widgetWithText(TextField, 'Template name'),
      'Lunch walk',
    );
    await t.tap(find.text('Save'));
    await h.run(t, () async {});
    await t.pump(const Duration(milliseconds: 400));
    await openSheet(t, h);
    await t.pump(const Duration(milliseconds: 100));
    expect(find.text('Lunch walk'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('WRK-9 Workout screen shows frequency, minutes and history', (
    t,
  ) async {
    final h = AppHarness();
    await h.run(t, () async {
      final r = h.repoH.repo;
      await r.createWorkout(
        kind: WorkoutKind.walking,
        durationMin: 35,
        distanceKm: 3.5,
        at: DateTime.utc(2026, 11, 22, 7),
      );
      await r.createWorkout(
        kind: WorkoutKind.strength,
        durationMin: 50,
        at: DateTime.utc(2026, 11, 20, 7),
        sets: const [WorkoutSet(exercise: 'Squat', reps: 5, weightKg: 60)],
      );
    });
    await h.pumpScreen(t, WorkoutScreen(deps: h.deps));
    await h.run(t, () async {});
    expect(find.text('ACTIVE DAYS'), findsOneWidget);
    expect(find.textContaining('10:00 /km'), findsOneWidget);
    expect(find.textContaining('1 sets'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('EXL-4 the library lists exercises, searches and adds your own', (
    t,
  ) async {
    final h = AppHarness();
    await h.run(t, () => h.deps.library.seedIfEmpty());
    await h.pumpScreen(t, ExerciseLibraryScreen(deps: h.deps));
    await h.run(t, () async {});
    expect(find.text('Squat'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'pull');
    await t.pump();
    await h.run(t, () async {});
    await h.run(t, () async {});
    expect(find.text('Pull-up'), findsOneWidget);
    expect(find.text('Squat'), findsNothing);
    await h.close(t);
  });
}
