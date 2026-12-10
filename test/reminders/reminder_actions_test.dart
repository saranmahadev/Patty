import 'package:flutter_test/flutter_test.dart';
import 'package:patty/data/planner_repository.dart';
import 'package:patty/domain/log.dart';
import 'package:patty/domain/log_type.dart';
import 'package:patty/reminders/reminder_actions.dart';
import 'package:patty/reminders/reminder_service.dart';
import 'package:patty/settings/app_settings.dart';

import '../support/fake_scheduler.dart';
import '../support/repo_harness.dart';

void main() {
  late RepoHarness h;
  late AppSettings settings;
  late FakeScheduler sched;
  late ReminderService svc;
  late ReminderActions actions;

  setUp(() {
    h = RepoHarness();
    settings = AppSettings.inMemory(onboarded: true);
    sched = FakeScheduler();
    svc = ReminderService(settings, PlannerRepository(h.db), sched, h.repo);
    actions = ReminderActions(svc, h.repo, settings);
  });
  tearDown(() => h.close());

  test('REM-20 Log N ml logs the serving and re-plans', () async {
    await svc.enable(Reminder.water, 600);
    await actions.handle(ReminderActions.logWater, 'water');
    final l = await h.repo.latestOf(LogType.water);
    expect((l! as WaterLog).ml, 250);
    expect(
      sched.once.containsKey(
        ReminderService.occurrenceId(Reminder.water, 0, 0),
      ),
      isFalse,
      reason: 'today is skipped once water is logged',
    );
  });

  test('REM-20 mood actions log Good and Okay', () async {
    await actions.handle(ReminderActions.moodGood, 'mood');
    expect(((await h.repo.latestOf(LogType.mood))! as MoodLog).level, 4);
    await actions.handle(ReminderActions.moodOkay, 'mood');
    expect(((await h.repo.latestOf(LogType.mood))! as MoodLog).level, 3);
  });

  test('REM-18 REM-17 snooze and Not today go through the service', () async {
    await svc.enable(Reminder.water, 600);
    await actions.handle(ReminderActions.snooze, 'water');
    expect(
      sched.once.containsKey(ReminderService.snoozeId(Reminder.water)),
      isTrue,
    );
    await actions.handle(ReminderActions.skipToday, 'water');
    expect(settings.skippedDay[Reminder.water], '2026-11-22');
  });

  test('an unknown action or payload does nothing', () async {
    await actions.handle('nope', 'water');
    await actions.handle(ReminderActions.logWater, 'bogus');
    await actions.handle(null, null);
    expect(await h.repo.latestOf(LogType.water), isNull);
  });
}
