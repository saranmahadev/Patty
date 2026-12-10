import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// A button on a notification. Tapping it never opens the app.
class ReminderAction {
  const ReminderAction(this.id, this.label);
  final String id, label;
}

/// Called with a tapped notification button (action id) and its payload.
typedef ReminderResponse = Future<void> Function(
  String? actionId,
  String? payload,
);

/// Notifications, behind a seam so tests use a fake. Delivery uses inexact
/// alarms: no exact-alarm permission is needed or requested.
abstract class ReminderScheduler {
  /// Asks for notification permission; true if granted.
  Future<bool> requestPermission();

  /// A notification every day at [minutes] after midnight, local time.
  Future<void> scheduleDaily(int id, String title, String body, int minutes);

  /// One notification at the local wall-clock time [at].
  Future<void> scheduleAt(
    int id,
    String title,
    String body,
    DateTime at, {
    required String channel,
    String? payload,
    List<ReminderAction> actions = const [],
  });

  Future<void> cancel(int id);
  Future<void> cancelMany(Iterable<int> ids);
  Future<void> cancelAll();
}

/// Set by the app so a tapped notification button reaches the code that
/// handles it while the app is running.
ReminderResponse? foregroundReminderResponse;

class LocalNotificationsScheduler implements ReminderScheduler {
  /// [onBackground] must be a top-level function marked as an entry point:
  /// it runs in its own isolate when a button is tapped and the app is closed.
  LocalNotificationsScheduler({this.onBackground});
  final DidReceiveBackgroundNotificationResponseCallback? onBackground;
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _channelNames = {
    'reminders': 'Reminders',
    'reminders_weight': 'Weight reminders',
    'reminders_water': 'Water reminders',
    'reminders_meals': 'Meal reminders',
    'reminders_sleep': 'Sleep reminders',
    'reminders_mood': 'Mood reminders',
    'reminders_habit': 'Habit reminders',
  };

  Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      // Fall back to UTC rather than fail to schedule.
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_stat_patty'),
      ),
      onDidReceiveNotificationResponse: (r) async {
        await foregroundReminderResponse?.call(r.actionId, r.payload);
      },
      onDidReceiveBackgroundNotificationResponse: onBackground,
    );
    _ready = true;
  }

  @override
  Future<bool> requestPermission() async {
    await _init();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return await android?.requestNotificationsPermission() ?? false;
  }

  NotificationDetails _details(String channel, List<ReminderAction> actions) =>
      NotificationDetails(
        android: AndroidNotificationDetails(
          channel,
          _channelNames[channel] ?? 'Reminders',
          channelDescription: 'Optional reminders to log',
          actions: [
            for (final a in actions)
              AndroidNotificationAction(
                a.id,
                a.label,
                showsUserInterface: false,
                cancelNotification: true,
              ),
          ],
        ),
      );

  @override
  Future<void> scheduleDaily(
    int id,
    String title,
    String body,
    int minutes,
  ) async {
    await _init();
    final now = tz.TZDateTime.now(tz.local);
    var at = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      minutes ~/ 60,
      minutes % 60,
    );
    if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      id: id,
      scheduledDate: at,
      notificationDetails: _details('reminders_habit', const []),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      title: title,
      body: body,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  @override
  Future<void> scheduleAt(
    int id,
    String title,
    String body,
    DateTime at, {
    required String channel,
    String? payload,
    List<ReminderAction> actions = const [],
  }) async {
    await _init();
    final when = tz.TZDateTime(
      tz.local,
      at.year,
      at.month,
      at.day,
      at.hour,
      at.minute,
    );
    await _plugin.zonedSchedule(
      id: id,
      scheduledDate: when,
      notificationDetails: _details(channel, actions),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      title: title,
      body: body,
      payload: payload,
    );
  }

  @override
  Future<void> cancel(int id) async {
    await _init();
    await _plugin.cancel(id: id);
  }

  @override
  Future<void> cancelMany(Iterable<int> ids) async {
    await _init();
    for (final id in ids) {
      await _plugin.cancel(id: id);
    }
  }

  @override
  Future<void> cancelAll() async {
    await _init();
    await _plugin.cancelAll();
  }
}
