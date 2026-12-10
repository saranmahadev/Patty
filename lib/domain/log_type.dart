/// The kinds of thing Patty logs. Each has its own table and screens.
enum LogType {
  water,
  weight,
  measurement,
  mood,
  sleep,
  workout,
  food;

  static LogType parse(String s) =>
      LogType.values.firstWhere((t) => t.name == s);
}

enum MealType { breakfast, lunch, dinner, snack }

enum WorkoutKind {
  strength,
  walking,
  running,
  cycling,
  swimming,
  yoga,
  stretching,
  other;

  bool get isCardio =>
      this == walking || this == running || this == cycling || this == swimming;
}
