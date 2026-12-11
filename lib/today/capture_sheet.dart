import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/log.dart';
import '../domain/log_type.dart';
import '../mood/mood_sheet.dart';
import '../nutrition/add_food_screen.dart';
import '../nutrition/food_edit.dart';
import '../sleep/sleep_sheet.dart';
import '../water/water_sheet.dart';
import '../workout/workout_sheet.dart';
import '../weight/measurement_sheet.dart';
import '../weight/weight_sheet.dart';

typedef Capture = Future<void> Function(BuildContext, AppDeps);
typedef Editor = Future<void> Function(BuildContext, AppDeps, Log);

/// Trackers that can be logged from Today. A type joins this map only once
/// its screen, tests and backup exist.
Future<void> openFood(BuildContext context, AppDeps deps) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => AddFoodScreen(deps: deps)));

final Map<LogType, Capture> captures = {
  LogType.weight: openWeightSheet,
  LogType.water: openWaterSheet,
  LogType.food: openFood,
  LogType.sleep: openSleepSheet,
  LogType.workout: openWorkoutSheet,
  LogType.mood: openMoodSheet,
};

final Map<LogType, Editor> editors = {
  LogType.weight: editWeight,
  LogType.measurement: editMeasurement,
  LogType.water: editWater,
  LogType.food: editFood,
  LogType.sleep: editSleep,
  LogType.workout: editWorkout,
  LogType.mood: editMood,
};

const trackerIcons = {
  LogType.water: Icons.water_drop_outlined,
  LogType.weight: Icons.monitor_weight_outlined,
  LogType.measurement: Icons.straighten,
  LogType.mood: Icons.sentiment_satisfied_outlined,
  LogType.sleep: Icons.bedtime_outlined,
  LogType.workout: Icons.fitness_center,
  LogType.food: Icons.restaurant_outlined,
};

/// Shared shell for capture bottom sheets.
Future<T?> showCaptureSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.tokens.ground,
    builder: (sheet) => Padding(
      padding: EdgeInsets.fromLTRB(
        Space.gutter,
        Space.l,
        Space.gutter,
        Space.l + MediaQuery.of(sheet).viewInsets.bottom,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Eyebrow(title),
              const SizedBox(height: Space.m),
              builder(sheet),
            ],
          ),
        ),
      ),
    ),
  );
}
