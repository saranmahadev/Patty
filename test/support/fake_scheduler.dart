import 'package:patty/reminders/reminder_scheduler.dart';

class Scheduled {
  const Scheduled(this.title, this.body, this.minutes);
  final String title, body;
  final int minutes;
}

class FakeScheduler implements ReminderScheduler {
  FakeScheduler({this.allow = true});
  bool allow;
  int permissionAsks = 0;
  final scheduled = <int, Scheduled>{};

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
  Future<void> cancel(int id) async => scheduled.remove(id);

  @override
  Future<void> cancelAll() async => scheduled.clear();
}
