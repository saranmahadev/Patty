import 'package:flutter_test/flutter_test.dart';
import 'package:patty/data/planner_repository.dart';
import 'package:patty/reminders/reminder_service.dart';
import 'package:patty/settings/app_settings.dart';

import '../support/fake_scheduler.dart';
import '../support/repo_harness.dart';

void main() {
  late RepoHarness h;
  late PlannerRepository planner;
  late AppSettings settings;
  late FakeScheduler sched;
  late ReminderService svc;

  setUp(() {
    h = RepoHarness();
    var n = 0;
    planner = PlannerRepository(h.db, newId: () => 'habit-${++n}');
    settings = AppSettings.inMemory();
    sched = FakeScheduler();
    svc = ReminderService(settings, planner, sched);
  });
  tearDown(() => h.close());

  test('REM-1 with nothing enabled nothing is scheduled', () async {
    await svc.syncAll();
    expect(sched.scheduled, isEmpty);
    expect(sched.permissionAsks, 0);
    expect(settings.reminders, isEmpty);
  });

  test('REM-2 enabling asks permission then schedules daily', () async {
    final r = await svc.enable(Reminder.water, 9 * 60 + 30);
    expect(r, ReminderResult.on);
    expect(sched.permissionAsks, 1);
    expect(sched.scheduled, hasLength(1));
    expect(sched.scheduled.values.single.minutes, 570);
    expect(settings.reminders[Reminder.water], 570);
  });

  test(
    'REM-3 each reminder has its own time; changing one leaves others',
    () async {
      await svc.enable(Reminder.water, 600);
      await svc.enable(Reminder.mood, 1260);
      final before = Map.of(sched.scheduled);
      await svc.setTime(Reminder.water, 660);
      final water = sched.scheduled.entries.firstWhere(
        (e) => before[e.key]?.minutes == 600,
      );
      expect(water.value.minutes, 660);
      expect(
        sched.scheduled.values.where((s) => s.minutes == 1260),
        hasLength(1),
      );
      expect(settings.reminders[Reminder.mood], 1260);
    },
  );

  test('REM-4 turning one off cancels only that one', () async {
    await svc.enable(Reminder.water, 600);
    await svc.enable(Reminder.mood, 1260);
    await svc.disable(Reminder.water);
    expect(sched.scheduled, hasLength(1));
    expect(sched.scheduled.values.single.minutes, 1260);
    expect(settings.reminders.containsKey(Reminder.water), isFalse);
  });

  test('REM-5 a habit reminder schedules; archive cancels', () async {
    final id = await planner.createHabit(
      name: 'Walk',
      icon: 'walk',
      category: 'workout',
      startDate: '2026-11-01',
    );
    expect(await svc.setHabitReminder(id, 7 * 60), ReminderResult.on);
    expect(sched.scheduled, hasLength(1));
    expect(sched.scheduled.values.single.body, 'Walk');
    await planner.archiveHabit(id);
    await svc.syncHabit(id);
    expect(sched.scheduled, isEmpty);
    await planner.archiveHabit(id, archived: false);
    await svc.syncHabit(id);
    expect(sched.scheduled, hasLength(1));
    expect(await svc.setHabitReminder(id, null), ReminderResult.off);
    expect(sched.scheduled, isEmpty);
    expect((await planner.habits()).single.reminderMinutes, isNull);
  });

  test(
    'REM-6 notification text is plain: no numbers, streaks or praise',
    () async {
      for (final r in Reminder.values) {
        await svc.enable(r, 600);
      }
      final id = await planner.createHabit(
        name: 'Walk',
        icon: 'walk',
        category: 'workout',
        startDate: '2026-11-01',
      );
      await svc.setHabitReminder(id, 700);
      expect(sched.scheduled, hasLength(Reminder.values.length + 1));
      for (final s in sched.scheduled.values) {
        final text = '${s.title} ${s.body}'.toLowerCase();
        expect(text, isNot(matches(RegExp(r'\d'))), reason: text);
        for (final bad in [
          'streak',
          'great',
          'keep it up',
          'amazing',
          'goal',
          'achiev',
        ]) {
          expect(text, isNot(contains(bad)), reason: text);
        }
      }
    },
  );

  test('REM-7 refused permission leaves the reminder off', () async {
    sched.allow = false;
    final r = await svc.enable(Reminder.sleep, 600);
    expect(r, ReminderResult.denied);
    expect(settings.reminders, isEmpty);
    expect(sched.scheduled, isEmpty);
  });

  test('REM-8 sync rebuilds schedules from settings and habits', () async {
    await settings.setReminder(Reminder.weight, 480);
    final id = await planner.createHabit(
      name: 'Walk',
      icon: 'walk',
      category: 'workout',
      startDate: '2026-11-01',
      reminderMinutes: 1000,
    );
    final stale = await planner.createHabit(
      name: 'Old',
      icon: 'check',
      category: 'mood',
      startDate: '2026-11-01',
      reminderMinutes: 900,
    );
    await planner.archiveHabit(stale);
    await sched.scheduleDaily(999, 'x', 'y', 1);
    await svc.syncAll();
    expect(sched.scheduled.values.map((s) => s.minutes).toSet(), {480, 1000});
    expect(id, isNotEmpty);
  });

  test('ids are stable and distinct', () {
    expect(
      ReminderService.habitNotificationId('habit-1'),
      ReminderService.habitNotificationId('habit-1'),
    );
    expect(
      ReminderService.habitNotificationId('habit-1'),
      isNot(ReminderService.habitNotificationId('habit-2')),
    );
    expect(
      ReminderService.habitNotificationId('habit-1'),
      greaterThanOrEqualTo(1000),
    );
  });
}
