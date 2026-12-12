import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart'
    show Key, Switch, SwitchListTile, TextField;
import 'package:patty/app/version.dart';
import 'package:patty/settings/app_settings.dart';
import 'package:patty/domain/age.dart';
import 'package:patty/settings/reminders_screen.dart';

import '../support/app_harness.dart';

Future<void> _go(WidgetTester t, String title) async {
  await t.ensureVisible(find.text(title));
  await t.tap(find.text(title));
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
}

Future<void> _settings(AppHarness h, WidgetTester t) async {
  await h.pump(t);
  await t.tap(find.text('Settings'));
  await t.pump(const Duration(milliseconds: 300));
}

Future<void> _dialog(WidgetTester t, String text) async {
  await t.enterText(find.byType(TextField).last, text);
  await t.tap(find.text('Save'));
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('SETUI-1 Settings has every group', (t) async {
    final h = AppHarness();
    await _settings(h, t);
    for (final s in [
      'TRACKING',
      'APPEARANCE',
      'PRIVACY AND SECURITY',
      'DATA',
      'CONNECTIONS',
      'SETUP AND ABOUT',
    ]) {
      await t.ensureVisible(find.text(s));
      expect(find.text(s), findsOneWidget, reason: s);
    }
    for (final r in ['Targets', 'Dashboard', 'Reminders', 'App lock']) {
      expect(find.text(r), findsOneWidget, reason: r);
    }
    await h.close(t);
  });

  testWidgets(
    'SETUI-2 imperial changes the units shown and back loses nothing',
    (t) async {
      final h = AppHarness();
      await h.run(t, () async {
        await h.repoH.repo.createWeight(100, at: DateTime.utc(2026, 11, 22, 6));
      });
      await _settings(h, t);
      await t.tap(find.byType(Switch).first);
      await h.run(t, () async {});
      expect(h.deps.settings.imperial, isTrue);
      await t.tap(find.text('Today'));
      await t.pump(const Duration(milliseconds: 300));
      await h.run(t, () async {});
      expect(find.textContaining('220.5'), findsWidgets);
      await t.tap(find.text('Settings'));
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(find.byType(Switch).first);
      await h.run(t, () async {});
      expect(h.deps.settings.imperial, isFalse);
      final w = await t.runAsync(
        () => h.repoH.db.customSelect('SELECT kg FROM weight_log').get(),
      );
      expect(w!.single.data['kg'], 100);
      await h.close(t);
    },
  );

  testWidgets('SETUI-3 the theme applies at once', (t) async {
    final h = AppHarness();
    await _settings(h, t);
    await t.tap(find.text('Dark'));
    await t.pump(const Duration(milliseconds: 300));
    expect(h.deps.settings.theme, ThemePref.dark);
    await t.tap(find.text('Light'));
    await t.pump(const Duration(milliseconds: 300));
    expect(h.deps.settings.theme, ThemePref.light);
    await h.close(t);
  });

  testWidgets('SETUI-4 targets are set in the user units and kept in metric', (
    t,
  ) async {
    final h = AppHarness();
    await h.deps.settings.setImperial(true);
    await _settings(h, t);
    await _go(t, 'Targets');
    await _go(t, 'Weight');
    await _dialog(t, '176.4');
    expect(h.deps.settings.weightTargetKg, closeTo(80.0, 0.05));
    await _go(t, 'Calories');
    await _dialog(t, '2100');
    expect(h.deps.settings.kcalTarget, 2100);
    await _go(t, 'Sleep');
    await _dialog(t, '7.5');
    expect(h.deps.settings.sleepTargetMin, 450);
    await _go(t, 'Protein');
    await _dialog(t, '120');
    expect(h.deps.settings.proteinTarget, 120);
    await _go(t, 'Water');
    await _dialog(t, '84.5');
    expect(h.deps.settings.waterTargetMl, closeTo(2499, 2));
    await h.close(t);
  });

  testWidgets('SETUI-4 a zero or negative target is refused', (t) async {
    final h = AppHarness();
    await _settings(h, t);
    await _go(t, 'Targets');
    await _go(t, 'Calories');
    await _dialog(t, '0');
    expect(h.deps.settings.kcalTarget, 1800);
    await _go(t, 'Calories');
    await _dialog(t, '-5');
    expect(h.deps.settings.kcalTarget, 1800);
    await h.close(t);
  });

  testWidgets('SETUI-5 height is saved and a bad birth date is refused', (
    t,
  ) async {
    final h = AppHarness();
    await _settings(h, t);
    await _go(t, 'Edit profile');
    await _go(t, 'Height');
    await _dialog(t, '178');
    expect(h.deps.settings.heightCm, 178);
    await _go(t, 'Height');
    await _dialog(t, '5');
    expect(h.deps.settings.heightCm, 178);
    expect(h.deps.settings.birthDate, isNull);
    await _go(t, 'Date of birth');
    await t.tap(find.byKey(const Key('dob-done')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(h.deps.settings.birthDate, isNotNull);
    expect(validBirthDate('2030-01-01', '2026-11-22'), isFalse);
    await h.close(t);
  });

  testWidgets('SETUI-6 dashboard tiles toggle and one always stays on', (
    t,
  ) async {
    final h = AppHarness();
    await h.deps.settings.setDashboard([DashboardMetric.water]);
    await _settings(h, t);
    await _go(t, 'Dashboard');
    // Turn the last remaining tile off: refused.
    await t.tap(find.widgetWithText(SwitchListTile, 'Water'));
    await t.pump();
    expect(h.deps.settings.dashboard, [DashboardMetric.water]);
    // Turn Mood on.
    await t.tap(find.widgetWithText(SwitchListTile, 'Mood'));
    await t.pump();
    expect(h.deps.settings.dashboard, contains(DashboardMetric.mood));
    await t.tap(find.widgetWithText(SwitchListTile, 'Water'));
    await t.pump();
    expect(h.deps.settings.dashboard, [DashboardMetric.mood]);
    await h.close(t);
  });

  testWidgets('SETUI-7 serving sizes are edited, one to six positive amounts', (
    t,
  ) async {
    final h = AppHarness();
    await _settings(h, t);
    await _go(t, 'Targets');
    await _go(t, 'Serving sizes');
    await _dialog(t, '100, 200, 300');
    expect(h.deps.settings.servingsMl, [100, 200, 300]);
    await _go(t, 'Serving sizes');
    await _dialog(t, '1,2,3,4,5,6,7');
    expect(h.deps.settings.servingsMl, [100, 200, 300]);
    await _go(t, 'Serving sizes');
    await _dialog(t, '100, -3');
    expect(h.deps.settings.servingsMl, [100, 200, 300]);
    await h.close(t);
  });

  testWidgets('SETUI-8 grace days are 0 to 3', (t) async {
    final h = AppHarness();
    await _settings(h, t);
    await _go(t, 'Targets');
    await t.ensureVisible(find.text('3'));
    await t.tap(find.text('3'));
    await t.pump();
    expect(h.deps.settings.graceDays, 3);
    expect(find.text('4'), findsNothing);
    await h.close(t);
  });

  testWidgets('SETUI-9 Health Connect opens its own screen, all off', (
    t,
  ) async {
    final h = AppHarness();
    await _settings(h, t);
    await _go(t, 'Health Connect');
    expect(
      find.textContaining('nothing is saved from Health Connect'),
      findsOneWidget,
    );
    expect(h.deps.settings.hcRead, isEmpty);
    await h.close(t);
  });

  testWidgets('SETUI-10 About states the privacy facts and the version', (
    t,
  ) async {
    final h = AppHarness();
    await _settings(h, t);
    await _go(t, 'About Patty');
    expect(find.textContaining('no network permission'), findsOneWidget);
    expect(find.text(appVersion), findsOneWidget);
    await h.close(t);
  });

  test('SETUI-10 the version matches pubspec', () {
    final pub = File('pubspec.yaml').readAsStringSync();
    final v = RegExp(
      r'^version:\s*([\d.]+)',
      multiLine: true,
    ).firstMatch(pub)!.group(1);
    expect(v, appVersion);
  });

  testWidgets('REM-9 the Reminders screen starts with everything off', (
    t,
  ) async {
    final h = AppHarness();
    await h.run(t, () async {
      await h.deps.planner.createHabit(
        name: 'Walk',
        icon: 'walk',
        category: 'workout',
        startDate: '2026-11-01',
      );
    });
    await _settings(h, t);
    await _go(t, 'Reminders');
    await h.run(t, () async {});
    for (final n in ['Morning weight', 'Water', 'Meals', 'Sleep', 'Mood']) {
      expect(find.text(n), findsOneWidget);
    }
    for (final n in ['Morning weight', 'Water', 'Meals', 'Sleep', 'Mood']) {
      expect(
        t.widget<SwitchListTile>(find.widgetWithText(SwitchListTile, n)).value,
        isFalse,
      );
    }
    expect(find.text('Walk'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(RemindersScreen),
        matching: find.text('Off'),
      ),
      findsOneWidget,
    );
    expect(h.scheduler.once, isEmpty);
    expect(h.scheduler.scheduled, isEmpty);
    await h.close(t);
  });

  testWidgets('REM-2 and REM-3 turning one on picks a time and schedules it', (
    t,
  ) async {
    final h = AppHarness();
    await _settings(h, t);
    await _go(t, 'Reminders');
    await t.tap(find.widgetWithText(SwitchListTile, 'Water'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.text('OK'));
    await t.pump();
    await h.run(t, () async {});
    expect(h.scheduler.once, hasLength(7));
    expect(h.deps.settings.reminders[Reminder.water], 600);
    expect(find.text('10:00'), findsOneWidget);
    await t.tap(find.widgetWithText(SwitchListTile, 'Water'));
    await t.pump();
    await h.run(t, () async {});
    expect(h.scheduler.once, isEmpty);
    await h.close(t);
  });

  testWidgets('REM-7 a refused permission keeps it off and says why', (
    t,
  ) async {
    final h = AppHarness();
    h.scheduler.allow = false;
    await _settings(h, t);
    await _go(t, 'Reminders');
    await t.tap(find.widgetWithText(SwitchListTile, 'Mood'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.text('OK'));
    await t.pump();
    await h.run(t, () async {});
    expect(h.deps.settings.reminders, isEmpty);
    expect(
      find.textContaining('Notifications are not allowed'),
      findsOneWidget,
    );
    await h.close(t);
  });

  testWidgets('REM-5 a habit reminder is set from the Reminders screen', (
    t,
  ) async {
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
    await _settings(h, t);
    await _go(t, 'Reminders');
    await h.run(t, () async {});
    await t.tap(find.text('Walk'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.text('OK'));
    await t.pump();
    await h.run(t, () async {});
    await h.run(t, () async {});
    expect(h.scheduler.scheduled.values.single.body, 'Walk');
    expect(
      await h.deps.planner.habits().then((l) => l.single.reminderMinutes),
      8 * 60,
    );
    expect(id, isNotEmpty);
    await t.tap(find.byTooltip('Turn off reminder for Walk'));
    await t.pump();
    await h.run(t, () async {});
    expect(h.scheduler.scheduled, isEmpty);
    await h.close(t);
  });

  testWidgets(
    'REM-8 delete all data rebuilds schedules from the reset settings',
    (t) async {
      final h = AppHarness();
      await h.run(t, () async {
        await h.deps.reminders.enable(Reminder.water, 600);
      });
      expect(h.scheduler.once, isNotEmpty);
      await h.run(t, () async {
        await h.deps.backup.deleteAll();
        await h.deps.settings.reset();
        await h.deps.reminders.syncAll();
      });
      expect(h.scheduler.once, isEmpty);
      await h.close(t);
    },
  );
}
