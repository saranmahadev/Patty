import '../data/log_repository.dart';
import '../settings/app_settings.dart';
import 'reminder_service.dart';

/// What happens when a notification button is tapped. It never opens the
/// app: it logs or snoozes, then re-plans.
class ReminderActions {
  ReminderActions(this._service, this._repo, this._settings);
  final ReminderService _service;
  final LogRepository _repo;
  final AppSettings _settings;

  static const logWater = 'log_water';
  static const moodGood = 'mood_good';
  static const moodOkay = 'mood_okay';
  static const snooze = 'snooze';
  static const skipToday = 'skip_today';

  /// The serving a "Log N ml" button adds: the second serving size if the
  /// user has more than one, else the first.
  static int waterServing(AppSettings s) {
    final l = s.servingsMl;
    return l.length > 1 ? l[1] : l.first;
  }

  Future<void> handle(String? actionId, String? payload) async {
    final r = Reminder.values.where((r) => r.name == payload).firstOrNull;
    if (actionId == null || r == null) return;
    switch (actionId) {
      case logWater when r == Reminder.water:
        await _repo.createWater(waterServing(_settings));
      case moodGood when r == Reminder.mood:
        await _repo.createMood(4);
      case moodOkay when r == Reminder.mood:
        await _repo.createMood(3);
      case snooze:
        await _service.snooze(r);
      case skipToday:
        await _service.skipToday(r);
      default:
        return;
    }
    await _service.replan();
  }
}
