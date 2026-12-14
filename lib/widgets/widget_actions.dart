import '../data/log_repository.dart';
import '../reminders/reminder_actions.dart';
import '../settings/app_settings.dart';

/// What a widget button does without opening the app: add one log.
class WidgetActions {
  WidgetActions(this._repo, this._settings);
  final LogRepository _repo;
  final AppSettings _settings;

  static const water = 'water';
  static const mood = 'mood';

  /// True when something was logged.
  Future<bool> handle(String? action, String? value) async {
    switch (action) {
      case water:
        await _repo.createWater(ReminderActions.waterServing(_settings));
        return true;
      case mood:
        final level = int.tryParse(value ?? '');
        if (level == null || level < 1 || level > 5) return false;
        await _repo.createMood(level);
        return true;
    }
    return false;
  }
}
