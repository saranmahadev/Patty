@Tags(['shots'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patty/app/patty_app.dart';
import 'package:patty/domain/goals.dart';
import 'package:patty/domain/habits.dart';
import 'package:patty/domain/log.dart';
import 'package:patty/domain/log_type.dart';
import 'package:patty/settings/app_settings.dart';

import '../support/app_harness.dart';

/// Draws the real app with made-up logs, for the store and the site, to the
/// folder in SHOTS: 1080 x 1920 for the store, 780 x 1688 for the site.
void main() {
  final out = Platform.environment['SHOTS'] ?? 'build/shots';

  setUpAll(() async {
    Future<void> load(String family, String path) => (FontLoader(
      family,
    )..addFont(File(path).readAsBytes().then(ByteData.sublistView))).load();
    await load('Manrope', 'assets/fonts/manrope.ttf');
    await load('Inter', 'assets/fonts/inter.ttf');
    final root = Platform.environment['FLUTTER_ROOT'];
    await load(
      'MaterialIcons',
      '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
  });

  for (final (kind, size, ratio) in [
    ('store', const Size(405, 720), 1080 / 405),
    ('site', const Size(390, 844), 2.0),
  ]) {
    for (final theme in [ThemePref.light, ThemePref.dark]) {
      testWidgets('$kind ${theme.name}', (t) async {
        debugDisableShadows = false;
        final h = AppHarness(start: _now);
        const edge = Key('edge');
        t.view.physicalSize = size * ratio;
        t.view.devicePixelRatio = ratio;
        addTearDown(t.view.reset);
        await t.runAsync(() async {
          await h.deps.settings.setTheme(theme);
          await _fill(h);
        });
        await t.pumpWidget(
          RepaintBoundary(
            key: edge,
            child: PattyApp(deps: h.deps),
          ),
        );

        Future<void> settle() async {
          for (var i = 0; i < 4; i++) {
            await h.run(t, () async {});
            await t.pump(const Duration(milliseconds: 600));
          }
        }

        Future<void> shot(String name) async {
          await settle();
          final box = t.renderObject<RenderRepaintBoundary>(find.byKey(edge));
          await t.runAsync(() async {
            final image = await box.toImage(pixelRatio: ratio);
            final data = await image.toByteData(format: ui.ImageByteFormat.png);
            File('$out/$kind/${name}_${theme.name}.png')
              ..createSync(recursive: true)
              ..writeAsBytesSync(data!.buffer.asUint8List());
          });
        }

        await shot('today');
        for (final tab in ['History', 'Habits', 'Progress']) {
          await t.tap(find.text(tab).last);
          await shot(tab.toLowerCase());
        }
        for (final tracker in ['Body', 'Water', 'Sleep', 'Mood', 'Nutrition']) {
          await t.tap(find.text(tracker).first);
          await shot(tracker.toLowerCase());
          await t.pageBack();
          await settle();
        }
        debugDisableShadows = true;
        await h.close(t);
      });
    }
  }
}

/// A Sunday evening.
final _now = DateTime.utc(2026, 11, 22, 18, 30);

Future<void> _fill(AppHarness h) async {
  final s = h.deps.settings, r = h.deps.repo, p = h.deps.planner;
  await s.setName('Asha');
  await s.setHeightCm(165);
  await s.setWeightTargetKg(62);
  await s.setWaterTargetMl(2000);
  await p.createGoal(
    name: 'Reach 62 kg',
    category: 'body',
    kind: GoalKind.target,
    metric: GoalMetric.weight,
    target: 62,
    startDate: '2026-10-01',
    baseline: 67.4,
  );
  final habits = <String>[
    await p.createHabit(
      name: 'Morning walk',
      icon: 'walk',
      category: 'workout',
      startDate: '2026-10-20',
    ),
    await p.createHabit(
      name: 'Eight glasses',
      icon: 'water',
      category: 'water',
      startDate: '2026-10-20',
    ),
    await p.createHabit(
      name: 'Lights out by eleven',
      icon: 'moon',
      category: 'sleep',
      startDate: '2026-10-20',
    ),
  ];
  DateTime at(int ago, int hour, [int minute = 0]) =>
      DateTime.utc(2026, 11, 22 - ago, hour, minute);
  for (var d = 33; d >= 0; d--) {
    // A gentle, uneven path, the same on every run.
    final wave = [0.0, 0.3, -0.2, 0.1, 0.4, -0.1, -0.3][d % 7];
    if (d % 2 == 0) {
      await r.createWeight(
        ((63.9 + d * 0.1 + wave) * 10).round() / 10,
        at: at(d, 7, 10),
      );
    }
    for (final (i, hour) in [8, 11, 14, 17].indexed) {
      if (d % 5 == 3 && i == 3) continue;
      await r.createWater(i == 1 ? 500 : 350, at: at(d, hour, 5));
    }
    await r.createSleep(
      bedMinutes: 22 * 60 + 40 + (d % 4) * 12,
      wakeMinutes: 6 * 60 + 20 + (d % 3) * 10,
      wake: at(d, 6, 20 + (d % 3) * 10),
      quality: 3 + d % 3,
    );
    await r.createMood(
      [4, 4, 5, 3, 4, 5, 3][d % 7],
      energy: 3 + d % 3,
      stress: 1 + d % 3,
      at: at(d, 9, 15),
    );
    if (d % 3 != 2) {
      await r.createWorkout(
        kind: WorkoutKind.walking,
        durationMin: 32 + d % 4 * 4,
        distanceKm: 2.8 + d % 4 * 0.3,
        at: at(d, 6, 50),
      );
    }
    for (final (meal, name, grams, kcal, protein, hour) in [
      (MealType.breakfast, 'Oats with banana', 260.0, 340.0, 11.0, 8),
      (MealType.lunch, 'Rice, dal and beans', 420.0, 560.0, 22.0, 13),
      (MealType.snack, 'Yoghurt and nuts', 160.0, 210.0, 12.0, 16),
    ]) {
      await r.createFood(
        meal: meal,
        name: name,
        grams: grams,
        nutrition: Nutrition(
          kcal: kcal,
          protein: protein,
          carbs: kcal / 8,
          fat: kcal / 36,
          fiber: 6,
        ),
        at: at(d, hour, 20),
      );
    }
    final day = dayKey(at(d, 12));
    for (final (i, id) in habits.indexed) {
      if ((d + i * 2) % 6 != 5) await p.setHabitDay(id, day, HabitState.done);
    }
  }
}
