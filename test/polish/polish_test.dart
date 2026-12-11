import 'package:flutter/widgets.dart' show Brightness, Widget;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Offset, SafeArea, Scaffold;
import 'package:patty/app/deps.dart';
import 'package:patty/design/charts.dart';
import 'package:patty/goals/habits_screen.dart';
import 'package:patty/history/day_journal_screen.dart';
import 'package:patty/history/history_screen.dart';
import 'package:patty/lock/app_lock_screen.dart';
import 'package:patty/mood/mood_screen.dart';
import 'package:patty/nutrition/diary_screen.dart';
import 'package:patty/nutrition/food_library_screen.dart';
import 'package:patty/nutrition/nutrition_screen.dart';
import 'package:patty/backup/backup_screen.dart';
import 'package:patty/backup/trash_screen.dart';
import 'package:patty/progress/insights_screen.dart';
import 'package:patty/progress/progress_screen.dart';
import 'package:patty/settings/about_screen.dart';
import 'package:patty/settings/app_settings.dart' show ThemePref;
import 'package:patty/settings/dashboard_settings_screen.dart';
import 'package:patty/settings/profile_screen.dart';
import 'package:patty/settings/reminders_screen.dart';
import 'package:patty/settings/settings_screen.dart';
import 'package:patty/settings/targets_screen.dart';
import 'package:patty/sleep/sleep_screen.dart';
import 'package:patty/today/today_screen.dart';
import 'package:patty/water/water_screen.dart';
import 'package:patty/weight/body_screen.dart';
import 'package:patty/workout/exercise_library_screen.dart';
import 'package:patty/workout/workout_screen.dart';

import '../support/app_harness.dart';

/// Tabs are hosted by the shell's Scaffold; give them the same here.
Widget _tab(Widget w) => Scaffold(body: SafeArea(child: w));

final _screens = <String, Widget Function(AppDeps)>{
  'Today': (d) => _tab(TodayScreen(deps: d)),
  'Progress': (d) => _tab(ProgressScreen(deps: d)),
  'History': (d) => _tab(HistoryScreen(deps: d)),
  'Habits': (d) => _tab(HabitsScreen(deps: d)),
  'Settings': (d) => _tab(SettingsScreen(deps: d)),
  'Water': (d) => WaterScreen(deps: d),
  'Body': (d) => BodyScreen(deps: d),
  'Mood': (d) => MoodScreen(deps: d),
  'Sleep': (d) => SleepScreen(deps: d),
  'Workout': (d) => WorkoutScreen(deps: d),
  'Exercises': (d) => ExerciseLibraryScreen(deps: d),
  'Nutrition': (d) => NutritionScreen(deps: d),
  'Diary': (d) => DiaryScreen(deps: d),
  'Foods': (d) => FoodLibraryScreen(deps: d),
  'Insights': (d) => InsightsScreen(deps: d),
  'Journal': (d) => DayJournalScreen(deps: d, day: '2026-11-22'),
  'Backup': (d) => BackupScreen(deps: d),
  'Trash': (d) => TrashScreen(deps: d),
  'App lock': (d) => AppLockScreen(deps: d),
  'Targets': (d) => TargetsScreen(deps: d),
  'Dashboard': (d) => DashboardSettingsScreen(deps: d),
  'Profile': (d) => ProfileScreen(deps: d),
  'Reminders': (d) => RemindersScreen(deps: d),
  'About': (d) => const AboutScreen(),
};

Future<AppHarness> _withData(WidgetTester t) async {
  final h = AppHarness();
  await h.run(t, () async {
    final r = h.repoH.repo;
    await r.createWater(250, at: DateTime.utc(2026, 11, 22, 6));
    await r.createWeight(95, at: DateTime.utc(2026, 11, 22, 6));
    await r.createMood(4, at: DateTime.utc(2026, 11, 22, 6));
  });
  return h;
}

void main() {
  for (final b in Brightness.values) {
    testWidgets('POL-1 every screen builds in ${b.name}', (t) async {
      for (final e in _screens.entries) {
        final h = await _withData(t);
        await h.pumpScreen(t, e.value(h.deps), brightness: b);
        await h.run(t, () async {});
        expect(t.takeException(), isNull, reason: '${e.key} in ${b.name}');
        await h.close(t);
      }
    });
  }

  testWidgets('POL-1 the shell builds in dark', (t) async {
    final h = await _withData(t);
    await h.deps.settings.setTheme(ThemePref.dark);
    await h.pump(t);
    for (final tab in ['Progress', 'History', 'Habits', 'Settings', 'Today']) {
      await t.tap(find.text(tab));
      await t.pump(const Duration(milliseconds: 300));
      expect(t.takeException(), isNull, reason: tab);
    }
    await h.close(t);
  });

  for (final name in ['Today', 'Habits', 'Settings', 'History', 'Water']) {
    testWidgets('POL-2 $name meets tap target and label guidelines', (t) async {
      final h = await _withData(t);
      await h.pumpScreen(t, _screens[name]!(h.deps));
      await h.run(t, () async {});
      await expectLater(t, meetsGuideline(androidTapTargetGuideline));
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
      await h.close(t);
    });
  }

  for (final name in ['Today', 'Habits', 'Settings', 'Water', 'Body']) {
    testWidgets('POL-3 $name does not overflow at 1.5x text', (t) async {
      final h = await _withData(t);
      t.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await h.pumpScreen(t, _screens[name]!(h.deps));
      await h.run(t, () async {});
      expect(t.takeException(), isNull, reason: name);
      await h.close(t);
    });
  }

  test('POL-4 charts give a spoken summary', () {
    final s = lineSummary([
      const ChartSeries([Offset(0, 95), Offset(1, 94.2), Offset(2, 94.8)]),
    ], (v) => v.toString());
    expect(s, '3 points, latest 94.8, lowest 94.2, highest 95.0');
    expect(lineSummary(const [], (v) => '$v'), 'No data');
    expect(
      barSummary([1200, 1800, 900], ['Mon', 'Tue', 'Wed']),
      '3 bars, latest 900, highest 1800 on Tue',
    );
    expect(barSummary(const [], const []), 'No data');
  });

  testWidgets('POL-4 a rendered chart exposes its summary', (t) async {
    final h = await _withData(t);
    await h.run(t, () async {
      await h.repoH.repo.createWeight(94, at: DateTime.utc(2026, 11, 20, 6));
    });
    await h.pumpScreen(t, BodyScreen(deps: h.deps));
    await h.run(t, () async {});
    expect(
      find.bySemanticsLabel(RegExp(r'Weight over \d+ days')),
      findsOneWidget,
    );
    await h.close(t);
  });
}
