import 'package:flutter/widgets.dart';

import 'app/bootstrap.dart';
import 'app/patty_app.dart';
import 'reminders/reminder_actions.dart';
import 'reminders/reminder_background.dart';
import 'reminders/reminder_scheduler.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final deps = await openDeps(onBackground: reminderBackgroundEntry);
  final actions = ReminderActions(deps.reminders, deps.repo, deps.settings);
  foregroundReminderResponse = actions.handle;
  await deps.reminders.start();
  deps.health.start();
  deps.health.syncNow().catchError((Object _) {});
  AppLifecycleListener(
    onResume: () {
      deps.reminders.resume();
      deps.health.syncNow().catchError((Object _) {});
    },
  );
  runApp(PattyApp(deps: deps));
}
