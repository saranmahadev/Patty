import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../domain/log_type.dart';
import '../mood/mood_screen.dart';
import '../nutrition/nutrition_screen.dart';
import '../sleep/sleep_screen.dart';
import '../water/water_screen.dart';
import '../workout/workout_screen.dart';
import '../weight/body_screen.dart';

/// A tracker's progress screen. A tracker appears here once it is built.
typedef TrackerScreenBuilder = Widget Function(AppDeps deps);

class TrackerEntry {
  const TrackerEntry(this.title, this.icon, this.screen);
  final String title;
  final IconData icon;
  final TrackerScreenBuilder screen;
}

/// In the spec's order: Body, Nutrition, Water, Sleep, Workout, Mood.
final Map<String, TrackerEntry> trackerScreens = {
  'body': TrackerEntry(
    'Body',
    Icons.monitor_weight_outlined,
    (d) => BodyScreen(deps: d),
  ),
  'nutrition': TrackerEntry(
    'Nutrition',
    Icons.restaurant_outlined,
    (d) => NutritionScreen(deps: d),
  ),
  'water': TrackerEntry(
    'Water',
    Icons.water_drop_outlined,
    (d) => WaterScreen(deps: d),
  ),
  'sleep': TrackerEntry(
    'Sleep',
    Icons.bedtime_outlined,
    (d) => SleepScreen(deps: d),
  ),
  'workout': TrackerEntry(
    'Workout',
    Icons.fitness_center,
    (d) => WorkoutScreen(deps: d),
  ),
  'mood': TrackerEntry(
    'Mood',
    Icons.sentiment_satisfied_outlined,
    (d) => MoodScreen(deps: d),
  ),
};

/// Which tracker screen a log type belongs to.
String trackerKeyFor(LogType t) => switch (t) {
  LogType.weight || LogType.measurement => 'body',
  LogType.water => 'water',
  LogType.mood => 'mood',
  LogType.sleep => 'sleep',
  LogType.workout => 'workout',
  LogType.food => 'nutrition',
};
