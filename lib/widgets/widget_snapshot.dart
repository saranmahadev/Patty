import 'package:intl/intl.dart';

import '../domain/calc.dart';
import '../domain/log.dart';
import '../domain/summary.dart';
import '../domain/units.dart';
import '../reminders/reminder_actions.dart';
import '../settings/app_settings.dart';

/// What the home screen widgets draw: today's totals as ready-made strings.
/// Every number comes from the logs and settings; Kotlin only shows them.
class WidgetSnapshot {
  const WidgetSnapshot._();

  static Map<String, Object?> of(
    List<Log> logs,
    AppSettings s, {
    required String day,
    required DateTime nowLocal,
  }) {
    final imp = s.imperial;
    final serving =
        '+ ${Units.waterText(ReminderActions.waterServing(s), imperial: imp)}';
    if (!s.widgetShowValues) {
      return {'v': 1, 'day': day, 'show': false, 'serving': serving};
    }
    final sum = DaySummary.of(logs);
    final water = _split(Units.waterText(sum.waterMl, imperial: imp));
    final moods = logs.whereType<MoodLog>().toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final last = moods.isEmpty ? null : moods.last;
    return {
      'v': 1,
      'day': day,
      'show': true,
      'serving': serving,
      'water': {
        'value': water.$1,
        'unit': water.$2,
        'of': 'of ${Units.waterText(s.waterTargetMl, imperial: imp)}',
        'progress': _pct(sum.waterMl.toDouble(), s.waterTargetMl.toDouble()),
      },
      'energy': {
        'value': NumberFormat.decimalPattern().format(
          sum.nutrition.kcal.round(),
        ),
        'unit': 'kcal',
        'progress': _pct(sum.nutrition.kcal, s.kcalTarget),
      },
      'sleep': {
        'value': sum.sleepMinutes == null
            ? '–'
            : Units.duration(sum.sleepMinutes!),
        'progress': sum.sleepMinutes == null
            ? 0
            : _pct(sum.sleepMinutes!.toDouble(), s.sleepTargetMin.toDouble()),
      },
      'active': {'value': '${sum.activeMinutes}', 'unit': 'min'},
      'mood': {
        'level': last?.level ?? 0,
        'last': last == null
            ? 'Not logged'
            : '${moodLabels[last.level - 1]} · '
                  '${DateFormat('h:mm a').format(last.createdAt.add(Duration(minutes: last.tzOffsetMinutes)))}',
      },
      'updated': DateFormat('h:mm a').format(nowLocal),
    };
  }

  static int _pct(double v, double target) =>
      (Calc.quantityProgress(v, target) * 100).round();

  static (String, String) _split(String text) {
    final i = text.indexOf(' ');
    return i < 0 ? (text, '') : (text.substring(0, i), text.substring(i + 1));
  }
}
