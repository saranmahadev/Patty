import 'dart:ui';

import 'package:flutter/widgets.dart';

import '../app/bootstrap.dart';
import '../app/deps.dart';
import 'widget_actions.dart';
import 'widget_publisher.dart';

/// Runs in a short-lived engine when a widget button is tapped and the app is
/// closed: open the database, add the log, publish, close, say "done".
@pragma('vm:entry-point')
Future<void> widgetBackgroundEntry(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  AppDeps? deps;
  try {
    deps = await openDeps(housekeeping: false);
    await WidgetActions(deps.repo, deps.settings).handle(
      args.isNotEmpty ? args[0] : null,
      args.length > 1 ? args[1] : null,
    );
    final d = deps;
    await WidgetPublisher(
      repo: d.repo,
      settings: d.settings,
      host: d.widgets,
      today: () => d.today,
      nowLocal: () => d.nowLocal,
    ).publishNow();
  } catch (_) {
    // Nothing to show from a background tap.
  } finally {
    await deps?.db.close();
    await deps?.widgets.done();
  }
}
