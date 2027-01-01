import '../domain/log.dart';
import '../domain/log_type.dart';
import 'hc_models.dart';

/// Pure conversion between Patty logs and Health Connect records.
class HcMapper {
  static const package = 'in.saranmahadev.patty';

  /// The Health Connect type a log type is exchanged as (null: not exchanged).
  static HcType? typeOf(LogType t) => switch (t) {
    LogType.weight => HcType.weight,
    LogType.water => HcType.water,
    LogType.sleep => HcType.sleep,
    LogType.workout => HcType.workout,
    LogType.food => HcType.food,
    _ => null,
  };

  /// The record for [log] at [version], or null for logs that are not sent
  /// (mood, measurements).
  static HcRecord? fromLog(Log log, int version) {
    final at = log.createdAt;
    switch (log) {
      case WeightLog l:
        return HcRecord(
          type: HcType.weight,
          externalId: l.id,
          origin: package,
          start: at,
          end: at,
          version: version,
          kg: l.kg,
          bodyFatPct: l.bodyFatPct,
        );
      case WaterLog l:
        return HcRecord(
          type: HcType.water,
          externalId: l.id,
          origin: package,
          start: at,
          end: at.add(const Duration(minutes: 1)),
          version: version,
          ml: l.ml,
        );
      case SleepLog l:
        final span = (l.wakeMinutes - l.bedMinutes + 1440) % 1440;
        return HcRecord(
          type: HcType.sleep,
          externalId: l.id,
          origin: package,
          start: at.subtract(Duration(minutes: span)),
          end: at,
          version: version,
        );
      case WorkoutLog l:
        return HcRecord(
          type: HcType.workout,
          externalId: l.id,
          origin: package,
          start: at,
          end: at.add(Duration(minutes: l.durationMin)),
          version: version,
          kind: l.kind,
          name: l.name,
          distanceKm: l.distanceKm,
        );
      case FoodLog l:
        return HcRecord(
          type: HcType.food,
          externalId: l.id,
          origin: package,
          start: at,
          end: at.add(const Duration(minutes: 1)),
          version: version,
          name: l.name,
          meal: l.meal,
          nutrition: l.nutrition,
        );
      default:
        return null;
    }
  }
}
