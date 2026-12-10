import 'calc.dart';
import 'log.dart';
import 'log_type.dart';
import 'units.dart';

/// What a day's logs add up to. Pure; every number comes from the logs.
class DaySummary {
  const DaySummary({
    this.waterMl = 0,
    this.nutrition = Nutrition.zero,
    this.sleepMinutes,
    this.sleepQuality,
    this.activeMinutes = 0,
    this.distanceKm = 0,
    this.weightKg,
    this.moodLevel,
    this.entries = 0,
  });

  final int waterMl;
  final Nutrition nutrition;
  final int? sleepMinutes;
  final int? sleepQuality;
  final int activeMinutes;
  final double distanceKm;
  final double? weightKg; // latest of the day
  final double? moodLevel; // average of the day
  final int entries;

  factory DaySummary.of(Iterable<Log> logs) {
    var water = 0, active = 0, entries = 0;
    var dist = 0.0;
    var nutrition = Nutrition.zero;
    int? sleep, quality;
    double? weight;
    DateTime? weightAt;
    final moods = <int>[];
    for (final l in logs) {
      entries++;
      switch (l) {
        case WaterLog():
          water += l.ml;
        case FoodLog():
          nutrition = nutrition + l.nutrition;
        case SleepLog():
          sleep = (sleep ?? 0) + Calc.sleepMinutes(l.bedMinutes, l.wakeMinutes);
          quality = l.quality ?? quality;
        case WorkoutLog():
          active += l.durationMin;
          dist += l.distanceKm ?? 0;
        case WeightLog():
          if (weightAt == null || l.createdAt.isAfter(weightAt)) {
            weight = l.kg;
            weightAt = l.createdAt;
          }
        case MoodLog():
          moods.add(l.level);
        case MeasurementLog():
          break;
      }
    }
    return DaySummary(
      waterMl: water,
      nutrition: nutrition,
      sleepMinutes: sleep,
      sleepQuality: quality,
      activeMinutes: active,
      distanceKm: dist,
      weightKg: weight,
      moodLevel: moods.isEmpty
          ? null
          : Calc.mean(moods.map((e) => e.toDouble()).toList()),
      entries: entries,
    );
  }
}

/// A one-line description of a log, shared by Today, History and exports.
({String title, String detail}) describeLog(Log l, {bool imperial = false}) {
  switch (l) {
    case WaterLog():
      return (
        title: 'Water',
        detail: Units.waterText(l.ml, imperial: imperial),
      );
    case WeightLog():
      final v = Units.kgToDisplay(l.kg, imperial: imperial);
      return (
        title: 'Weight',
        detail: '${Units.num1(v)} ${Units.weightUnit(imperial)}',
      );
    case MeasurementLog():
      final v = Units.cmToDisplay(l.cm, imperial: imperial);
      return (
        title: siteLabel(l.site),
        detail: '${Units.num1(v)} ${Units.lengthUnit(imperial)}',
      );
    case MoodLog():
      return (title: 'Mood', detail: moodLabels[l.level - 1]);
    case SleepLog():
      return (
        title: 'Sleep',
        detail: Units.duration(Calc.sleepMinutes(l.bedMinutes, l.wakeMinutes)),
      );
    case WorkoutLog():
      final name = l.name ?? workoutLabel(l.kind);
      final extra = l.distanceKm == null
          ? ''
          : ' · ${Units.num1(l.distanceKm!)} km';
      return (title: name, detail: '${l.durationMin} min$extra');
    case FoodLog():
      return (
        title: l.name,
        detail: '${l.nutrition.kcal.round()} kcal · ${mealLabel(l.meal)}',
      );
  }
}

const moodLabels = ['Very low', 'Low', 'Okay', 'Good', 'Great'];

String mealLabel(MealType m) => switch (m) {
  MealType.breakfast => 'Breakfast',
  MealType.lunch => 'Lunch',
  MealType.dinner => 'Dinner',
  MealType.snack => 'Snacks',
};

String workoutLabel(WorkoutKind k) => switch (k) {
  WorkoutKind.strength => 'Strength training',
  WorkoutKind.walking => 'Walking',
  WorkoutKind.running => 'Running',
  WorkoutKind.cycling => 'Cycling',
  WorkoutKind.swimming => 'Swimming',
  WorkoutKind.yoga => 'Yoga',
  WorkoutKind.stretching => 'Stretching',
  WorkoutKind.other => 'Workout',
};

const measurementSites = [
  'waist',
  'chest',
  'hips',
  'neck',
  'shoulders',
  'arm_l',
  'arm_r',
  'thigh_l',
  'thigh_r',
  'calf_l',
  'calf_r',
];

String siteLabel(String s) => switch (s) {
  'arm_l' => 'Left arm',
  'arm_r' => 'Right arm',
  'thigh_l' => 'Left thigh',
  'thigh_r' => 'Right thigh',
  'calf_l' => 'Left calf',
  'calf_r' => 'Right calf',
  _ => s[0].toUpperCase() + s.substring(1),
};

String trackerLabel(LogType t) => switch (t) {
  LogType.water => 'Water',
  LogType.weight => 'Weight',
  LogType.measurement => 'Measure',
  LogType.mood => 'Mood',
  LogType.sleep => 'Sleep',
  LogType.workout => 'Workout',
  LogType.food => 'Food',
};
