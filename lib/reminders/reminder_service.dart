import 'dart:async';

import '../data/log_repository.dart';
import '../data/planner_repository.dart';
import '../domain/habits.dart';
import '../domain/log_type.dart';
import '../settings/app_settings.dart';
import 'reminder_actions.dart';
import 'reminder_scheduler.dart';

enum ReminderResult { on, off, denied }

/// Keeps the scheduled notifications in step with the settings, habits and
/// logs. Tracker reminders are scheduled as dated occurrences for the next
/// [windowDays] days and re-planned whenever something changes, so a reminder
/// can be skipped once the thing is logged. Everything is off until the user
/// turns it on. The wording is plain: no numbers, streaks or praise.
class ReminderService {
  ReminderService(this._settings, this._planner, this._scheduler, this._repo);
  final AppSettings _settings;
  final PlannerRepository _planner;
  final ReminderScheduler _scheduler;
  final LogRepository _repo;

  static const windowDays = 7;
  static const snoozeMinutes = 10;
  static const _idBase = 2000000000;

  /// The notification id of the test reminder.
  static const testId = _idBase + 99999;

  static const _text = {
    Reminder.weight: ('Weight', 'Time to log your weight.'),
    Reminder.water: ('Water', 'Time to log some water.'),
    Reminder.meals: ('Meals', 'Time to log a meal.'),
    Reminder.sleep: ('Sleep', "Time to log last night's sleep."),
    Reminder.mood: ('Mood', 'Time to log your mood.'),
  };

  static const _types = {
    Reminder.weight: LogType.weight,
    Reminder.water: LogType.water,
    Reminder.meals: LogType.food,
    Reminder.sleep: LogType.sleep,
    Reminder.mood: LogType.mood,
  };

  /// One notification channel per reminder type.
  static String channelFor(Reminder r) => 'reminders_${r.name}';

  /// The id of the [slot]th time on the day [dayOffset] days from today.
  static int occurrenceId(Reminder r, int slot, int dayOffset) =>
      _idBase + r.index * 1000 + slot * 100 + dayOffset;

  static int snoozeId(Reminder r) => _idBase + r.index * 1000 + 900;

  /// A stable id from the habit id (FNV-1a), never below 1000.
  static int habitNotificationId(String habitId) {
    var h = 0x811c9dc5;
    for (final c in habitId.codeUnits) {
      h = ((h ^ c) * 0x01000193) & 0x7fffffff;
    }
    return 1000 + h % 1000000000;
  }

  /// True when [minute] falls inside quiet hours from [start] to [end], which
  /// may cross midnight.
  static bool inQuiet(int minute, int start, int end) => start <= end
      ? minute >= start && minute < end
      : minute >= start || minute < end;

  /// Asks for notification permission without changing any reminder.
  Future<bool> requestPermission() => _scheduler.requestPermission();

  Iterable<int> _ids(Reminder r) => [
    for (var s = 0; s < ReminderPlan.maxTimes; s++)
      for (var d = 0; d < windowDays; d++) occurrenceId(r, s, d),
  ];

  /// The user's wall-clock time as a plain (non-UTC) DateTime, so it compares
  /// with the wall-clock times built from reminder settings.
  DateTime get _now {
    final n = _repo.nowLocal;
    return DateTime(n.year, n.month, n.day, n.hour, n.minute, n.second);
  }

  String _day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  List<ReminderAction> _actions(Reminder r) => switch (r) {
    Reminder.water => [
      ReminderAction(
        ReminderActions.logWater,
        'Log ${ReminderActions.waterServing(_settings)} ml',
      ),
      const ReminderAction(ReminderActions.snooze, 'Snooze'),
      const ReminderAction(ReminderActions.skipToday, 'Not today'),
    ],
    Reminder.mood => const [
      ReminderAction(ReminderActions.moodGood, 'Good'),
      ReminderAction(ReminderActions.moodOkay, 'Okay'),
      ReminderAction(ReminderActions.snooze, 'Snooze'),
    ],
    _ => const [
      ReminderAction(ReminderActions.snooze, 'Snooze'),
      ReminderAction(ReminderActions.skipToday, 'Not today'),
    ],
  };

  Future<Set<LogType>> _loggedToday(String day) async {
    final m = await _repo.watchActiveDays(day, day).first;
    return m[day] ?? const {};
  }

  Future<void> _plan(Reminder r, Set<LogType> logged) async {
    await _scheduler.cancelMany(_ids(r));
    final plan = _settings.reminderPlans[r];
    if (plan == null) return;
    final now = _now;
    final today = DateTime(now.year, now.month, now.day);
    final skipped = _settings.skippedDay[r] == _day(today);
    final qs = _settings.quietStart, qe = _settings.quietEnd;
    final (title, body) = _text[r]!;
    for (var d = 0; d < windowDays; d++) {
      final date = DateTime(today.year, today.month, today.day + d);
      if (!plan.days.contains(date.weekday)) continue;
      if (d == 0 && skipped) continue;
      if (d == 0 && _settings.skipIfLogged && logged.contains(_types[r])) {
        continue;
      }
      for (var s = 0; s < plan.times.length; s++) {
        final m = plan.times[s];
        if (qs != null && qe != null && inQuiet(m, qs, qe)) continue;
        final at = DateTime(date.year, date.month, date.day, m ~/ 60, m % 60);
        if (!at.isAfter(now)) continue;
        await _scheduler.scheduleAt(
          occurrenceId(r, s, d),
          title,
          body,
          at,
          channel: channelFor(r),
          payload: r.name,
          actions: _actions(r),
        );
      }
    }
  }

  /// Rebuilds the dated occurrences of every tracker reminder.
  Future<void> replan() async {
    final logged = await _loggedToday(_day(_now));
    for (final r in Reminder.values) {
      await _plan(r, logged);
    }
  }

  Future<void> _replanOne(Reminder r) async =>
      _plan(r, await _loggedToday(_day(_now)));

  StreamSubscription<Map<String, Set<LogType>>>? _sub;
  String? _watchedDay;

  /// Plans now and re-plans whenever today's logs change.
  Future<void> start() async {
    await replan();
    await _watch();
  }

  /// Call when the app comes back to the foreground (new day, new window).
  Future<void> resume() async {
    await replan();
    if (_watchedDay != _day(_now)) await _watch();
  }

  Future<void> _watch() async {
    await _sub?.cancel();
    final day = _day(_now);
    _watchedDay = day;
    var first = true;
    _sub = _repo.watchActiveDays(day, day).listen((_) {
      if (first) {
        first = false;
        return;
      }
      unawaited(replan());
    });
  }

  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
  }

  Future<ReminderResult> enable(Reminder r, int minutes) async {
    if (!await _scheduler.requestPermission()) return ReminderResult.denied;
    await _settings.setReminder(r, minutes);
    await _replanOne(r);
    return ReminderResult.on;
  }

  Future<void> setTime(Reminder r, int minutes) async {
    if (!_settings.reminderPlans.containsKey(r)) return;
    await _settings.setReminder(r, minutes);
    await _replanOne(r);
  }

  /// Replaces every time and weekday of an enabled reminder.
  Future<void> setPlan(Reminder r, ReminderPlan plan) async {
    await _settings.setReminderPlan(r, plan);
    await _replanOne(r);
  }

  Future<void> disable(Reminder r) async {
    await _settings.setReminder(r, null);
    await _scheduler.cancelMany([..._ids(r), snoozeId(r)]);
  }

  /// "Not today": the rest of today is silent for [r]; tomorrow is normal.
  Future<void> skipToday(Reminder r) async {
    await _settings.setSkippedDay(r, _day(_now));
    await _scheduler.cancel(snoozeId(r));
    await _replanOne(r);
  }

  /// One extra notification [snoozeMinutes] from now.
  Future<void> snooze(Reminder r) async {
    final (title, body) = _text[r]!;
    await _scheduler.scheduleAt(
      snoozeId(r),
      title,
      body,
      _now.add(const Duration(minutes: snoozeMinutes)),
      channel: channelFor(r),
      payload: r.name,
      actions: _actions(r),
    );
  }

  /// Schedules one notification a minute from now, so the user can check
  /// that reminders arrive on this phone. False if permission is refused.
  Future<bool> sendTest() async {
    if (!await _scheduler.requestPermission()) return false;
    await _scheduler.scheduleAt(
      testId,
      'Test reminder',
      'Reminders are working on this phone.',
      _now.add(const Duration(minutes: 1)),
      channel: 'reminders',
    );
    return true;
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
    await replan();
    for (final h in await _planner.habits()) {
      if (h.reminderMinutes != null) await _syncHabit(h);
    }
  }
}
