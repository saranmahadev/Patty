import 'package:drift/drift.dart';

@DataClassName('LogRow')
class Logs extends Table {
  @override
  String get tableName => 'log';
  TextColumn get id => text()();
  TextColumn get type => text()();
  IntColumn get createdAtMs => integer()();
  IntColumn get tzOffsetMinutes => integer()();
  TextColumn get localDay => text()();
  IntColumn get editedAtMs => integer().nullable()();
  IntColumn get deletedAtMs => integer().nullable()();

  /// 'patty' for logs made here, 'healthconnect' for accepted imports.
  TextColumn get source => text().withDefault(const Constant('patty'))();

  /// The Health Connect record id of an imported log, and the app it came from.
  TextColumn get externalId => text().nullable()();
  TextColumn get externalOrigin => text().nullable()();

  /// When this log was last written to Health Connect (null: never).
  IntColumn get hcWrittenMs => integer().nullable()();
  @override
  Set<Column> get primaryKey => {id};
}

/// Records seen in Health Connect that wait for the user's decision.
/// Nothing in here counts in any total until it is accepted.
@DataClassName('HcInboxRow')
class HcInbox extends Table {
  @override
  String get tableName => 'hc_inbox';
  TextColumn get id => text()();
  TextColumn get type => text()();
  TextColumn get externalId => text()();
  TextColumn get origin => text()();
  TextColumn get originName => text().nullable()();
  IntColumn get startMs => integer()();
  TextColumn get payload => text()();

  /// pending, accepted or skipped.
  TextColumn get state => text().withDefault(const Constant('pending'))();

  /// The existing log this record looks like, when there is one.
  TextColumn get duplicateOf => text().nullable()();
  IntColumn get receivedMs => integer()();
  @override
  Set<Column> get primaryKey => {id};
}

/// A photo attached to a weigh-in or a meal. The image itself lives
/// encrypted in the photo vault; this row says which log it belongs to.
@DataClassName('AttachmentRow')
class Attachments extends Table {
  @override
  String get tableName => 'attachment';
  TextColumn get id => text()();
  TextColumn get logId =>
      text().references(Logs, #id, onDelete: KeyAction.cascade)();
  IntColumn get width => integer()();
  IntColumn get height => integer()();
  IntColumn get createdAtMs => integer()();
  @override
  Set<Column> get primaryKey => {id};
}

mixin _LogRef on Table {
  TextColumn get logId =>
      text().references(Logs, #id, onDelete: KeyAction.cascade)();
  @override
  Set<Column> get primaryKey => {logId};
}

@DataClassName('WaterRow')
class WaterLogs extends Table with _LogRef {
  @override
  String get tableName => 'water_log';
  IntColumn get ml => integer()();
}

@DataClassName('WeightRow')
class WeightLogs extends Table with _LogRef {
  @override
  String get tableName => 'weight_log';
  RealColumn get kg => real()();
  RealColumn get bodyFatPct => real().nullable()();
  TextColumn get note => text().nullable()();
}

@DataClassName('MeasurementRow')
class MeasurementLogs extends Table with _LogRef {
  @override
  String get tableName => 'measurement_log';
  TextColumn get site => text()();
  RealColumn get cm => real()();
  TextColumn get note => text().nullable()();
}

@DataClassName('MoodRow')
class MoodLogs extends Table with _LogRef {
  @override
  String get tableName => 'mood_log';
  IntColumn get level => integer()();
  IntColumn get energy => integer().nullable()();
  IntColumn get stress => integer().nullable()();
  TextColumn get note => text().nullable()();
}

@DataClassName('SleepRow')
class SleepLogs extends Table with _LogRef {
  @override
  String get tableName => 'sleep_log';
  IntColumn get bedMinutes => integer()();
  IntColumn get wakeMinutes => integer()();
  IntColumn get quality => integer().nullable()();
  TextColumn get note => text().nullable()();
}

@DataClassName('WorkoutRow')
class WorkoutLogs extends Table with _LogRef {
  @override
  String get tableName => 'workout_log';
  TextColumn get kind => text()();
  TextColumn get name => text().nullable()();
  IntColumn get durationMin => integer()();
  RealColumn get distanceKm => real().nullable()();
  TextColumn get note => text().nullable()();
}

@DataClassName('WorkoutSetRow')
class WorkoutSets extends Table {
  @override
  String get tableName => 'workout_set';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get logId =>
      text().references(Logs, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  TextColumn get exercise => text()();
  IntColumn get reps => integer()();
  RealColumn get weightKg => real()();
}

@DataClassName('FoodLogRow')
class FoodLogs extends Table with _LogRef {
  @override
  String get tableName => 'food_log';
  TextColumn get meal => text()();
  TextColumn get name => text()();
  RealColumn get grams => real()();
  RealColumn get kcal => real()();
  RealColumn get protein => real()();
  RealColumn get carbs => real()();
  RealColumn get fat => real()();
  RealColumn get fiber => real()();
  TextColumn get foodId => text().nullable()();
}

/// Food catalogue. Nutrition is per 100 g.
@DataClassName('FoodRow')
class Foods extends Table {
  @override
  String get tableName => 'food';
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get category => text()();
  RealColumn get kcal => real()();
  RealColumn get protein => real()();
  RealColumn get carbs => real()();
  RealColumn get fat => real()();
  RealColumn get fiber => real()();
  RealColumn get servingG => real().withDefault(const Constant(100))();
  TextColumn get servingLabel => text().nullable()();
  BoolColumn get custom => boolean().withDefault(const Constant(false))();
  BoolColumn get favourite => boolean().withDefault(const Constant(false))();
  IntColumn get lastUsedMs => integer().nullable()();
  IntColumn get deletedAtMs => integer().nullable()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('RecipeRow')
class Recipes extends Table {
  @override
  String get tableName => 'recipe';
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get servings => integer()();
  BoolColumn get favourite => boolean().withDefault(const Constant(false))();
  IntColumn get createdAtMs => integer()();
  IntColumn get deletedAtMs => integer().nullable()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('RecipeItemRow')
class RecipeItems extends Table {
  @override
  String get tableName => 'recipe_item';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get recipeId =>
      text().references(Recipes, #id, onDelete: KeyAction.cascade)();
  TextColumn get foodId => text().references(Foods, #id)();
  RealColumn get grams => real()();
}

@DataClassName('ExerciseRow')
class Exercises extends Table {
  @override
  String get tableName => 'exercise';
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get category => text()();
  TextColumn get equipment => text().nullable()();
  TextColumn get instructions => text().nullable()();
  BoolColumn get custom => boolean().withDefault(const Constant(false))();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('TemplateRow')
class WorkoutTemplates extends Table {
  @override
  String get tableName => 'workout_template';
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get kind => text()();
  IntColumn get durationMin => integer()();
  RealColumn get distanceKm => real().nullable()();
  TextColumn get setsJson => text().withDefault(const Constant('[]'))();
  BoolColumn get favourite => boolean().withDefault(const Constant(false))();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('GoalRow')
class Goals extends Table {
  @override
  String get tableName => 'goal';
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get category =>
      text()(); // weight|body|nutrition|water|sleep|workout|mood
  TextColumn get kind => text()(); // target|daily|weekly|consistency
  TextColumn get metric => text()(); // what is measured, see GoalMetric
  RealColumn get target => real()();
  TextColumn get unit => text()();
  RealColumn get baseline =>
      real().nullable()(); // start value for target goals
  TextColumn get startDate => text()();
  TextColumn get targetDate => text().nullable()();
  TextColumn get status => text().withDefault(const Constant('active'))();
  TextColumn get completedDate => text().nullable()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('HabitRow')
class Habits extends Table {
  @override
  String get tableName => 'habit';
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get icon => text()();
  TextColumn get category => text()();
  IntColumn get timesPerWeek => integer().withDefault(const Constant(7))();
  IntColumn get reminderMinutes => integer().nullable()();
  TextColumn get startDate => text()();
  IntColumn get archivedAtMs => integer().nullable()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('HabitDayRow')
class HabitDays extends Table {
  @override
  String get tableName => 'habit_day';
  TextColumn get habitId =>
      text().references(Habits, #id, onDelete: KeyAction.cascade)();
  TextColumn get day => text()();
  TextColumn get state => text()(); // done | skipped
  @override
  Set<Column> get primaryKey => {habitId, day};
}
