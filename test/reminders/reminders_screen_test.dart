import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patty/reminders/reminder_service.dart';
import 'package:patty/settings/app_settings.dart';
import 'package:patty/settings/reminders_screen.dart';

import '../support/app_harness.dart';

Future<AppHarness> open(WidgetTester t, {bool exempt = false}) async {
  final h = AppHarness();
  h.battery.exempt = exempt;
  await h.run(t, () => h.deps.reminders.enable(Reminder.water, 10 * 60));
  await h.pumpScreen(t, RemindersScreen(deps: h.deps));
  await h.run(t, () async {});
  return h;
}

void main() {
  testWidgets('REM-23 times and weekdays are edited on the screen', (t) async {
    final h = await open(t);
    expect(find.text('10:00'), findsOneWidget);
    await t.tap(find.byKey(const Key('day-water-6')));
    await t.pump();
    await h.run(t, () async {});
    expect(h.deps.settings.reminderPlans[Reminder.water]!.days, {
      1,
      2,
      3,
      4,
      5,
      7,
    });
    await t.tap(find.text('+ Add time'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.text('OK'));
    await t.pump();
    await h.run(t, () async {});
    expect(h.deps.settings.reminderPlans[Reminder.water]!.times, hasLength(2));
    await h.close(t);
  });

  testWidgets('REM-23 the last weekday cannot be removed', (t) async {
    final h = await open(t);
    await h.run(t, () async {
      await h.deps.settings.setReminderPlan(
        Reminder.water,
        ReminderPlan(times: [600], days: {3}),
      );
    });
    await t.tap(find.byKey(const Key('day-water-3')));
    await t.pump();
    await h.run(t, () async {});
    expect(h.deps.settings.reminderPlans[Reminder.water]!.days, {3});
    await h.close(t);
  });

  testWidgets('REM-23 quiet hours and skip-when-logged', (t) async {
    final h = await open(t);
    expect(find.text('Quiet hours'), findsOneWidget);
    expect(find.text('Not set'), findsOneWidget);
    await h.run(t, () async {
      await h.deps.settings.setQuietHours(9 * 60, 11 * 60);
      await h.deps.reminders.replan();
    });
    expect(find.textContaining('Silenced by quiet hours'), findsOneWidget);
    final sw = find.widgetWithText(SwitchListTile, 'Skip when already logged');
    expect(t.widget<SwitchListTile>(sw).value, isTrue);
    await t.tap(sw);
    await t.pump();
    await h.run(t, () async {});
    expect(h.deps.settings.skipIfLogged, isFalse);
    await h.close(t);
  });

  testWidgets('REM-21 reliability: status, battery list, phone settings, '
      'banner', (t) async {
    final h = await open(t);
    expect(find.text('Keep reminders reliable'), findsOneWidget);
    expect(find.textContaining('may be late'), findsOneWidget);
    await t.tap(find.text('Open settings'));
    await t.pump();
    await h.run(t, () async {});
    expect(h.battery.requests, 1);
    expect(find.textContaining('may be late'), findsNothing);
    await t.tap(find.text("Open Patty's phone settings"));
    await t.pump();
    expect(h.battery.settingsOpened, 1);
    await h.close(t);
  });

  testWidgets('REM-21 no banner when no reminder is on', (t) async {
    final h = AppHarness();
    await h.pumpScreen(t, RemindersScreen(deps: h.deps));
    await h.run(t, () async {});
    expect(find.textContaining('may be late'), findsNothing);
    await h.close(t);
  });

  testWidgets('REM-22 the test reminder is announced', (t) async {
    final h = await open(t, exempt: true);
    await t.tap(find.text('Send a test reminder'));
    await t.pump();
    await h.run(t, () async {});
    expect(h.scheduler.once.containsKey(ReminderService.testId), isTrue);
    expect(find.textContaining('in a minute'), findsOneWidget);
    await h.close(t);
  });
}
