import 'log_type.dart';

/// Nutrition values for a quantity of food (already scaled).
class Nutrition {
  const Nutrition({
    this.kcal = 0,
    this.protein = 0,
    this.carbs = 0,
    this.fat = 0,
    this.fiber = 0,
  });

  final double kcal, protein, carbs, fat, fiber;

  static const zero = Nutrition();

  Nutrition operator +(Nutrition o) => Nutrition(
    kcal: kcal + o.kcal,
    protein: protein + o.protein,
    carbs: carbs + o.carbs,
    fat: fat + o.fat,
    fiber: fiber + o.fiber,
  );

  Nutrition scaled(double f) => Nutrition(
    kcal: kcal * f,
    protein: protein * f,
    carbs: carbs * f,
    fat: fat * f,
    fiber: fiber * f,
  );
}

/// One logged moment. Time is stored as UTC plus the offset it was made in,
/// so [localDay] never moves when the user travels.
sealed class Log {
  const Log({
    required this.id,
    required this.createdAt,
    required this.tzOffsetMinutes,
    this.editedAt,
    this.deletedAt,
  });

  final String id;
  final DateTime createdAt; // UTC
  final int tzOffsetMinutes;
  final DateTime? editedAt;
  final DateTime? deletedAt;

  LogType get type;

  /// The wall-clock time the user saw (as a UTC-flagged DateTime).
  DateTime get local => createdAt.add(Duration(minutes: tzOffsetMinutes));

  /// `yyyy-MM-dd` the user saw.
  String get localDay => dayKey(local);
}

String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime parseDay(String s) {
  final p = s.split('-').map(int.parse).toList();
  return DateTime.utc(p[0], p[1], p[2]);
}

class WaterLog extends Log {
  const WaterLog({
    required super.id,
    required super.createdAt,
    required super.tzOffsetMinutes,
    super.editedAt,
    super.deletedAt,
    required this.ml,
  });
  final int ml;
  @override
  LogType get type => LogType.water;
}

class WeightLog extends Log {
  const WeightLog({
    required super.id,
    required super.createdAt,
    required super.tzOffsetMinutes,
    super.editedAt,
    super.deletedAt,
    required this.kg,
    this.bodyFatPct,
    this.note,
  });
  final double kg;
  final double? bodyFatPct;
  final String? note;
  @override
  LogType get type => LogType.weight;
}

class MeasurementLog extends Log {
  const MeasurementLog({
    required super.id,
    required super.createdAt,
    required super.tzOffsetMinutes,
    super.editedAt,
    super.deletedAt,
    required this.site,
    required this.cm,
    this.note,
  });
  final String site; // waist, chest, hips, neck, shoulders, arm_l, ...
  final double cm;
  final String? note;
  @override
  LogType get type => LogType.measurement;
}

class MoodLog extends Log {
  const MoodLog({
    required super.id,
    required super.createdAt,
    required super.tzOffsetMinutes,
    super.editedAt,
    super.deletedAt,
    required this.level,
    this.energy,
    this.stress,
    this.note,
  });
  final int level; // 1..5
  final int? energy, stress; // 1..5
  final String? note;
  @override
  LogType get type => LogType.mood;
}

/// A night's sleep. [createdAt] is the wake-up time, so the night belongs
/// to the morning it was logged on.
class SleepLog extends Log {
  const SleepLog({
    required super.id,
    required super.createdAt,
    required super.tzOffsetMinutes,
    super.editedAt,
    super.deletedAt,
    required this.bedMinutes,
    required this.wakeMinutes,
    this.quality,
    this.note,
  });
  final int bedMinutes, wakeMinutes; // minutes since midnight
  final int? quality; // 1..5
  final String? note;
  @override
  LogType get type => LogType.sleep;
}

class WorkoutSet {
  const WorkoutSet({
    required this.exercise,
    required this.reps,
    required this.weightKg,
  });
  final String exercise;
  final int reps;
  final double weightKg;
}

class WorkoutLog extends Log {
  const WorkoutLog({
    required super.id,
    required super.createdAt,
    required super.tzOffsetMinutes,
    super.editedAt,
    super.deletedAt,
    required this.kind,
    this.name,
    required this.durationMin,
    this.distanceKm,
    this.note,
    this.sets = const [],
  });
  final WorkoutKind kind;
  final String? name;
  final int durationMin;
  final double? distanceKm;
  final String? note;
  final List<WorkoutSet> sets;
  @override
  LogType get type => LogType.workout;
}

class FoodLog extends Log {
  const FoodLog({
    required super.id,
    required super.createdAt,
    required super.tzOffsetMinutes,
    super.editedAt,
    super.deletedAt,
    required this.meal,
    required this.name,
    required this.grams,
    required this.nutrition,
    this.foodId,
  });
  final MealType meal;
  final String name;
  final double grams;
  final Nutrition nutrition; // snapshot of what was eaten
  final String? foodId;
  @override
  LogType get type => LogType.food;
}
