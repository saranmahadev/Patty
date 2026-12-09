import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/log.dart';
import '../domain/log_type.dart';
import '../domain/summary.dart';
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

const _icons = {
  LogType.water: Icons.water_drop_outlined,
  LogType.weight: Icons.monitor_weight_outlined,
  LogType.measurement: Icons.straighten,
  LogType.mood: Icons.sentiment_satisfied_outlined,
  LogType.sleep: Icons.bedtime_outlined,
  LogType.workout: Icons.fitness_center,
  LogType.food: Icons.restaurant_outlined,
};

/// Quick logging: one tap per tracker, in the spec's order.
class QuickLogRow extends StatelessWidget {
  const QuickLogRow({super.key, required this.deps});
  final AppDeps deps;

  static const order = [
    LogType.weight,
    LogType.food,
    LogType.water,
    LogType.sleep,
    LogType.workout,
    LogType.mood,
  ];

  @override
  Widget build(BuildContext context) {
    final x = context.tokens;
    final shown = order.where(captures.containsKey).toList();
    return LayoutBuilder(
      builder: (context, c) {
        final w = (c.maxWidth - Space.s * 2) / 3;
        return Wrap(
          spacing: Space.s,
          runSpacing: Space.s,
          children: [
            for (final t in shown)
              SizedBox(
                width: w,
                child: Semantics(
                  button: true,
                  label: 'Log ${trackerLabel(t)}',
                  excludeSemantics: true,
                  onTap: () => captures[t]!(context, deps),
                  child: InkWell(
                    onTap: () => captures[t]!(context, deps),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      height: 72,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: x.hairline),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(_icons[t], color: x.primary),
                          const SizedBox(height: Space.xs),
                          Text(
                            trackerLabel(t),
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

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
