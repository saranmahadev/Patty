import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../app/bootstrap.dart';
import 'reminder_actions.dart';

/// Runs in its own isolate when a notification button is tapped and the app
/// is closed: it opens the database, logs or snoozes, and closes it again.
@pragma('vm:entry-point')
Future<void> reminderBackgroundEntry(NotificationResponse response) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  final deps = await openDeps(housekeeping: false);
  try {
    await ReminderActions(
      deps.reminders,
      deps.repo,
      deps.settings,
    ).handle(response.actionId, response.payload);
  } finally {
    await deps.db.close();
  }
}
