import 'dart:async';

import 'package:flutter/widgets.dart';

import 'goals/habit_auto.dart';
import 'app/bootstrap.dart';
import 'app/deps.dart';
import 'app/licences.dart';
import 'app/open_failed.dart';
import 'app/patty_app.dart';
import 'reminders/reminder_actions.dart';
import 'reminders/reminder_background.dart';
import 'reminders/reminder_scheduler.dart';
import 'widgets/widget_publisher.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerAppLicences();
  final AppDeps deps;
  try {
    deps = await openDeps(onBackground: reminderBackgroundEntry);
  } catch (_) {
    // The error may name paths or keys, so it is not shown.
    runApp(const OpenFailed());
    return;
  }
  // Nothing optional may stop the first screen: reminders and Health Connect
  // start after it, and a failure there is ignored.
  runApp(PattyApp(deps: deps));
  unawaited(_startOptional(deps));
}

Future<void> _startOptional(AppDeps deps) async {
  try {
    final actions = ReminderActions(deps.reminders, deps.repo, deps.settings);
    foregroundReminderResponse = actions.handle;
    await deps.reminders.start();
  } catch (_) {}
  try {
    deps.health.start();
    await deps.health.syncNow();
  } catch (_) {}
  final auto = HabitAutoComplete(
    deps.db,
    deps.repo,
    deps.planner,
    today: () => deps.today,
  );
  try {
    auto.start();
  } catch (_) {}
  final widgets = WidgetPublisher(
    repo: deps.repo,
    settings: deps.settings,
    host: deps.widgets,
    today: () => deps.today,
    nowLocal: () => deps.nowLocal,
  );
  try {
    widgets.start();
  } catch (_) {}
  AppLifecycleListener(
    onResume: () async {
      try {
        await widgets.publishNow();
        await auto.syncDay(deps.today);
        await deps.reminders.resume();
        await deps.health.syncNow();
      } catch (_) {}
    },
  );
}
