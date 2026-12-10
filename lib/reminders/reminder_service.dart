import '../data/planner_repository.dart';
import '../domain/habits.dart';
import '../settings/app_settings.dart';
import 'reminder_scheduler.dart';

enum ReminderResult { on, off, denied }

/// Keeps the scheduled notifications in step with the settings and habits.
/// Everything is off until the user turns it on. The wording is plain: no
/// numbers, streaks or praise.
class ReminderService {
  ReminderService(this._settings, this._planner, this._scheduler);
  final AppSettings _settings;
  final PlannerRepository _planner;
  final ReminderScheduler _scheduler;

  static const _text = {
    Reminder.weight: ('Weight', 'Time to log your weight.'),
    Reminder.water: ('Water', 'Time to log some water.'),
    Reminder.meals: ('Meals', 'Time to log a meal.'),
    Reminder.sleep: ('Sleep', "Time to log last night's sleep."),
    Reminder.mood: ('Mood', 'Time to log your mood.'),
  };

  /// Asks for notification permission without changing any reminder.
  Future<bool> requestPermission() => _scheduler.requestPermission();

  static int notificationId(Reminder r) => 100 + r.index;

  /// A stable id from the habit id (FNV-1a), never below 1000.
  static int habitNotificationId(String habitId) {
    var h = 0x811c9dc5;
    for (final c in habitId.codeUnits) {
      h = ((h ^ c) * 0x01000193) & 0x7fffffff;
    }
    return 1000 + h % 1000000000;
  }

  Future<void> _schedule(Reminder r, int minutes) {
    final (title, body) = _text[r]!;
    return _scheduler.scheduleDaily(notificationId(r), title, body, minutes);
  }

  Future<ReminderResult> enable(Reminder r, int minutes) async {
    if (!await _scheduler.requestPermission()) return ReminderResult.denied;
    await _settings.setReminder(r, minutes);
    await _schedule(r, minutes);
    return ReminderResult.on;
  }

  Future<void> setTime(Reminder r, int minutes) async {
    if (!_settings.reminders.containsKey(r)) return;
    await _settings.setReminder(r, minutes);
    await _schedule(r, minutes);
  }

  Future<void> disable(Reminder r) async {
    await _settings.setReminder(r, null);
    await _scheduler.cancel(notificationId(r));
  }

  Future<ReminderResult> setHabitReminder(String habitId, int? minutes) async {
    if (minutes != null && !await _scheduler.requestPermission()) {
      return ReminderResult.denied;
    }
    await _planner.setHabitReminder(habitId, minutes);
    await syncHabit(habitId);
    return minutes == null ? ReminderResult.off : ReminderResult.on;
  }

  Future<void> _syncHabit(Habit h) async {
    final id = habitNotificationId(h.id);
    final m = h.reminderMinutes;
    if (m == null || h.archived) {
      await _scheduler.cancel(id);
    } else {
      await _scheduler.scheduleDaily(id, 'Habit', h.name, m);
    }
  }

  /// Re-reads one habit (after an edit, archive or delete) and updates it.
  Future<void> syncHabit(String habitId) async {
    final hs = await _planner.habits(includeArchived: true);
    final h = hs.where((h) => h.id == habitId).firstOrNull;
    if (h == null) {
      await _scheduler.cancel(habitNotificationId(habitId));
    } else {
      await _syncHabit(h);
    }
  }

  /// Rebuilds every schedule from the settings and habits (after restore,
  /// delete-all, or a reboot).
  Future<void> syncAll() async {
    await _scheduler.cancelAll();
    for (final e in _settings.reminders.entries) {
      await _schedule(e.key, e.value);
    }
    for (final h in await _planner.habits()) {
      if (h.reminderMinutes != null) await _syncHabit(h);
    }
  }
}
