import 'package:patty/reminders/reminder_scheduler.dart';

class Scheduled {
  const Scheduled(this.title, this.body, this.minutes);
  final String title, body;
  final int minutes;
}

class Once {
  const Once(
    this.title,
    this.body,
    this.at,
    this.channel,
    this.payload,
    this.actions,
  );
  final String title, body, channel;
  final String? payload;
  final DateTime at;
  final List<ReminderAction> actions;
}

class FakeScheduler implements ReminderScheduler {
  FakeScheduler({this.allow = true});
  bool allow;
  int permissionAsks = 0;

  /// Repeating daily notifications (habits).
  final scheduled = <int, Scheduled>{};

  /// One-off notifications at a wall-clock time (tracker reminders).
  final once = <int, Once>{};

  @override
  Future<bool> requestPermission() async {
    permissionAsks++;
    return allow;
  }

  @override
  Future<void> scheduleDaily(
    int id,
    String title,
    String body,
    int minutes,
  ) async => scheduled[id] = Scheduled(title, body, minutes);

  @override
  Future<void> scheduleAt(
    int id,
    String title,
    String body,
    DateTime at, {
    required String channel,
    String? payload,
    List<ReminderAction> actions = const [],
  }) async => once[id] = Once(title, body, at, channel, payload, actions);

  @override
  Future<void> cancel(int id) async {
    scheduled.remove(id);
    once.remove(id);
  }

  @override
  Future<void> cancelMany(Iterable<int> ids) async {
    for (final id in ids) {
      await cancel(id);
    }
  }

  @override
  Future<void> cancelAll() async {
    scheduled.clear();
    once.clear();
  }
}
