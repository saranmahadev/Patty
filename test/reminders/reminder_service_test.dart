import 'package:flutter_test/flutter_test.dart';
import 'package:patty/data/planner_repository.dart';
import 'package:patty/reminders/reminder_service.dart';
import 'package:patty/settings/app_settings.dart';

import '../support/fake_scheduler.dart';
import '../support/repo_harness.dart';

// The fixed clock is Sunday 2026-11-22 08:00 (offset zero).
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
    settings = AppSettings.inMemory(onboarded: true);
    sched = FakeScheduler();
    svc = ReminderService(settings, planner, sched, h.repo);
  });
  tearDown(() => h.close());

  Iterable<Once> forReminder(Reminder r) => sched.once.entries
      .where(
        (e) =>
            e.key >= ReminderService.occurrenceId(r, 0, 0) &&
            e.key < ReminderService.occurrenceId(r, 0, 0) + 1000,
      )
      .map((e) => e.value);

  List<int> dayOffsets(Reminder r) => [
    for (final e in sched.once.entries)
      if (e.key >= ReminderService.occurrenceId(r, 0, 0) &&
          e.key < ReminderService.occurrenceId(r, 0, 0) + 1000)
        (e.key - ReminderService.occurrenceId(r, 0, 0)) % 100,
  ]..sort();

  test('REM-1 with nothing enabled nothing is scheduled', () async {
    await svc.syncAll();
    expect(sched.once, isEmpty);
    expect(sched.scheduled, isEmpty);
    expect(sched.permissionAsks, 0);
    expect(settings.reminders, isEmpty);
  });

  test('REM-2 enabling asks permission then schedules seven days', () async {
    final r = await svc.enable(Reminder.water, 10 * 60);
    expect(r, ReminderResult.on);
    expect(sched.permissionAsks, 1);
    expect(forReminder(Reminder.water), hasLength(7));
    expect(
      sched.once[ReminderService.occurrenceId(Reminder.water, 0, 0)]!.at,
      DateTime(2026, 11, 22, 10),
    );
    expect(
      sched.once[ReminderService.occurrenceId(Reminder.water, 0, 6)]!.at,
      DateTime(2026, 11, 28, 10),
    );
    expect(settings.reminders[Reminder.water], 600);
  });

  test('REM-2 a time that has passed today starts tomorrow', () async {
    await svc.enable(Reminder.weight, 7 * 60 + 30);
    expect(dayOffsets(Reminder.weight), [1, 2, 3, 4, 5, 6]);
  });

  test('REM-3 changing one reminder leaves the others alone', () async {
    await svc.enable(Reminder.water, 600);
    await svc.enable(Reminder.mood, 1260);
    await svc.setTime(Reminder.water, 660);
    expect(
      forReminder(Reminder.water)
          .every((o) => o.at.hour == 11 && o.at.minute == 0),
      isTrue,
    );
    expect(forReminder(Reminder.mood).every((o) => o.at.hour == 21), isTrue);
    expect(settings.reminders[Reminder.mood], 1260);
  });

  test('REM-4 turning one off cancels only that one', () async {
    await svc.enable(Reminder.water, 600);
    await svc.enable(Reminder.mood, 1260);
    await svc.disable(Reminder.water);
    expect(forReminder(Reminder.water), isEmpty);
    expect(forReminder(Reminder.mood), isNotEmpty);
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
        await svc.enable(r, 20 * 60);
      }
      final all = [for (final o in sched.once.values) '${o.title} ${o.body}'];
      expect(all, isNotEmpty);
      for (final raw in all) {
        final text = raw.toLowerCase();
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
    expect(sched.once, isEmpty);
  });

  test('REM-8 sync rebuilds schedules from settings and habits', () async {
    await settings.setReminder(Reminder.weight, 9 * 60);
    await planner.createHabit(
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
    expect(sched.scheduled.values.map((s) => s.minutes).toSet(), {1000});
    expect(forReminder(Reminder.weight), hasLength(7));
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
    final ids = {
      for (final r in Reminder.values)
        for (var s = 0; s < 3; s++)
          for (var d = 0; d < 7; d++) ReminderService.occurrenceId(r, s, d),
    };
    expect(ids, hasLength(Reminder.values.length * 21));
    expect(ids.every((i) => i > 1500000000), isTrue);
    expect(ids.every((i) => i < 2147483647), isTrue);
  });

  test('REM-11 up to three times a day; more are refused', () async {
    await svc.enable(Reminder.water, 600);
    await svc.setPlan(
      Reminder.water,
      ReminderPlan(times: [600, 900, 1200], days: ReminderPlan.allDays),
    );
    expect(forReminder(Reminder.water), hasLength(21));
    expect(
      () => settings.setReminderPlan(
        Reminder.water,
        ReminderPlan(times: [1, 2, 3, 4], days: ReminderPlan.allDays),
      ),
      throwsArgumentError,
    );
    expect(
      () => settings.setReminderPlan(
        Reminder.water,
        ReminderPlan(times: [], days: ReminderPlan.allDays),
      ),
      throwsArgumentError,
    );
  });

  test('REM-12 weekdays limit the days; at least one stays', () async {
    await svc.enable(Reminder.water, 600);
    await svc.setPlan(
      Reminder.water,
      ReminderPlan(times: [600], days: {1, 2, 3, 4, 5}),
    );
    expect(dayOffsets(Reminder.water), [1, 2, 3, 4, 5]);
    expect(
      () => settings.setReminderPlan(
        Reminder.water,
        ReminderPlan(times: [600], days: <int>{}),
      ),
      throwsArgumentError,
    );
  });

  test('REM-13 one-time settings become a single time on every day', () async {
    final s = AppSettings.inMemory();
    await s.restoreFrom({
      'reminders': {'water': 600},
    });
    final p = s.reminderPlans[Reminder.water]!;
    expect(p.times, [600]);
    expect(p.days, ReminderPlan.allDays);
    expect(s.reminders[Reminder.water], 600);
    final back = AppSettings.inMemory();
    await back.restoreFrom(s.toJson());
    expect(back.reminderPlans[Reminder.water]!.times, [600]);
  });

  test('REM-14 quiet hours silence occurrences inside them', () async {
    await settings.setQuietHours(22 * 60, 7 * 60);
    await svc.enable(Reminder.mood, 23 * 60);
    expect(forReminder(Reminder.mood), isEmpty);
    await svc.setTime(Reminder.mood, 20 * 60);
    expect(forReminder(Reminder.mood), hasLength(7));
    await settings.setQuietHours(12 * 60, 14 * 60);
    await svc.setTime(Reminder.mood, 13 * 60);
    expect(forReminder(Reminder.mood), isEmpty);
    await settings.setQuietHours(null, null);
    await svc.setTime(Reminder.mood, 13 * 60);
    expect(forReminder(Reminder.mood), hasLength(7));
    expect(ReminderService.inQuiet(23 * 60, 22 * 60, 7 * 60), isTrue);
    expect(ReminderService.inQuiet(3 * 60, 22 * 60, 7 * 60), isTrue);
    expect(ReminderService.inQuiet(8 * 60, 22 * 60, 7 * 60), isFalse);
  });

  test(
    'REM-15 an already logged tracker skips today, and it returns',
    () async {
      await svc.enable(Reminder.water, 600);
      expect(dayOffsets(Reminder.water).first, 0);
      final id = await h.repo.createWater(250);
      await svc.replan();
      expect(dayOffsets(Reminder.water).first, 1);
      await h.repo.softDelete(id);
      await svc.replan();
      expect(dayOffsets(Reminder.water).first, 0);
      await settings.setSkipIfLogged(false);
      await h.repo.createWater(250);
      await svc.replan();
      expect(dayOffsets(Reminder.water).first, 0);
    },
  );

  test('REM-16 adding a log re-plans by itself', () async {
    await svc.enable(Reminder.water, 600);
    await svc.start();
    await h.repo.createWater(250);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(dayOffsets(Reminder.water).first, 1);
    await svc.stop();
  });

  test('REM-17 Not today survives a re-plan; tomorrow is unaffected', () async {
    await svc.enable(Reminder.water, 600);
    await svc.skipToday(Reminder.water);
    expect(dayOffsets(Reminder.water).first, 1);
    await svc.replan();
    expect(dayOffsets(Reminder.water).first, 1);
    h.now = DateTime.utc(2026, 11, 23, 8);
    await svc.replan();
    expect(dayOffsets(Reminder.water).first, 0);
  });

  test(
    'REM-18 snooze schedules one extra notification ten minutes on',
    () async {
      await svc.enable(Reminder.water, 600);
      final before = sched.once.length;
      await svc.snooze(Reminder.water);
      expect(sched.once.length, before + 1);
      final s = sched.once[ReminderService.snoozeId(Reminder.water)]!;
      expect(s.at, DateTime(2026, 11, 22, 8, 10));
      expect(s.channel, ReminderService.channelFor(Reminder.water));
    },
  );

  test('REM-19 each tracker has its own channel', () {
    final ch = {for (final r in Reminder.values) ReminderService.channelFor(r)};
    expect(ch, hasLength(Reminder.values.length));
  });

  test('REM-20 notification actions depend on the tracker', () async {
    await svc.enable(Reminder.water, 600);
    await svc.enable(Reminder.mood, 1200);
    await svc.enable(Reminder.sleep, 1200);
    List<String> labels(Reminder r) =>
        forReminder(r).first.actions.map((a) => a.label).toList();
    expect(labels(Reminder.water), ['Log 250 ml', 'Snooze', 'Not today']);
    expect(labels(Reminder.mood), ['Good', 'Okay', 'Snooze']);
    expect(labels(Reminder.sleep), ['Snooze', 'Not today']);
    expect(forReminder(Reminder.water).first.payload, 'water');
  });

  test('REM-22 a test reminder is scheduled one minute from now', () async {
    await svc.sendTest();
    final t = sched.once[ReminderService.testId]!;
    expect(t.at, DateTime(2026, 11, 22, 8, 1));
    expect(sched.permissionAsks, 1);
  });
}
