import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../domain/goals.dart';
import '../domain/habit_grid.dart';
import '../domain/habits.dart';
import 'database.dart';

/// Goals and habits. Progress is never stored: it is computed from the logs
/// (goals) and from the day records (habits).
class PlannerRepository {
  PlannerRepository(this.db, {String Function()? newId})
    : _newId = newId ?? (() => const Uuid().v4());
  final AppDatabase db;
  final String Function() _newId;

  // ---- goals --------------------------------------------------------------

  Future<String> createGoal({
    required String name,
    required String category,
    required GoalKind kind,
    required GoalMetric metric,
    required double target,
    required String startDate,
    double? baseline,
    String? targetDate,
  }) async {
    final id = _newId();
    await db
        .into(db.goals)
        .insert(
          GoalsCompanion.insert(
            id: id,
            name: name,
            category: category,
            kind: kind.name,
            metric: metric.name,
            target: target,
            unit: metric.unit,
            startDate: startDate,
            baseline: Value(baseline),
            targetDate: Value(targetDate),
          ),
        );
    return id;
  }

  Goal _goal(GoalRow r) => Goal(
    id: r.id,
    name: r.name,
    category: r.category,
    kind: GoalKind.values.byName(r.kind),
    metric: GoalMetric.values.byName(r.metric),
    target: r.target,
    unit: r.unit,
    startDate: r.startDate,
    baseline: r.baseline,
    targetDate: r.targetDate,
    status: GoalStatus.values.byName(r.status),
    completedDate: r.completedDate,
  );

  SimpleSelectStatement<$GoalsTable, GoalRow> get _goalQuery =>
      db.select(db.goals)..orderBy([(g) => OrderingTerm.asc(g.startDate)]);

  Future<List<Goal>> goals() async =>
      (await _goalQuery.get()).map(_goal).toList();

  Stream<List<Goal>> watchGoals() =>
      _goalQuery.watch().map((rs) => rs.map(_goal).toList());

  Future<void> updateGoal(
    String id, {
    String? name,
    double? target,
    String? targetDate,
  }) => (db.update(db.goals)..where((g) => g.id.equals(id))).write(
    GoalsCompanion(
      name: name == null ? const Value.absent() : Value(name),
      target: target == null ? const Value.absent() : Value(target),
      targetDate: targetDate == null ? const Value.absent() : Value(targetDate),
    ),
  );

  /// Moves a goal between active, paused and completed. [today] stamps the
  /// completion date; leaving completed clears it.
  Future<void> setGoalStatus(String id, GoalStatus s, {String? today}) =>
      (db.update(db.goals)..where((g) => g.id.equals(id))).write(
        GoalsCompanion(
          status: Value(s.name),
          completedDate: Value(s == GoalStatus.completed ? today : null),
        ),
      );

  Future<void> deleteGoal(String id) =>
      (db.delete(db.goals)..where((g) => g.id.equals(id))).go();

  // ---- habits -------------------------------------------------------------

  Future<String> createHabit({
    required String name,
    required String icon,
    required String category,
    required String startDate,
    int timesPerWeek = 7,
    int? reminderMinutes,
  }) async {
    final id = _newId();
    await db
        .into(db.habits)
        .insert(
          HabitsCompanion.insert(
            id: id,
            name: name,
            icon: icon,
            category: category,
            startDate: startDate,
            timesPerWeek: Value(timesPerWeek),
            reminderMinutes: Value(reminderMinutes),
          ),
        );
    return id;
  }

  Habit _habit(HabitRow r) => Habit(
    id: r.id,
    name: r.name,
    icon: r.icon,
    category: r.category,
    startDate: r.startDate,
    timesPerWeek: r.timesPerWeek,
    reminderMinutes: r.reminderMinutes,
    archived: r.archivedAtMs != null,
  );

  SimpleSelectStatement<$HabitsTable, HabitRow> _habitQuery(
    bool includeArchived,
  ) {
    final q = db.select(db.habits);
    if (!includeArchived) q.where((h) => h.archivedAtMs.isNull());
    return q..orderBy([(h) => OrderingTerm.asc(h.startDate)]);
  }

  Future<List<Habit>> habits({bool includeArchived = false}) async =>
      (await _habitQuery(includeArchived).get()).map(_habit).toList();

  Stream<List<Habit>> watchHabits({bool includeArchived = false}) =>
      _habitQuery(includeArchived).watch().map((r) => r.map(_habit).toList());

  Future<void> updateHabit(
    String id, {
    String? name,
    String? icon,
    int? timesPerWeek,
    int? reminderMinutes,
  }) => (db.update(db.habits)..where((h) => h.id.equals(id))).write(
    HabitsCompanion(
      name: name == null ? const Value.absent() : Value(name),
      icon: icon == null ? const Value.absent() : Value(icon),
      timesPerWeek: timesPerWeek == null
          ? const Value.absent()
          : Value(timesPerWeek),
      reminderMinutes: reminderMinutes == null
          ? const Value.absent()
          : Value(reminderMinutes),
    ),
  );

  /// Sets or clears (null) a habit's daily reminder time.
  Future<void> setHabitReminder(String id, int? minutes) =>
      (db.update(db.habits)..where((h) => h.id.equals(id))).write(
        HabitsCompanion(reminderMinutes: Value(minutes)),
      );

  Future<void> archiveHabit(String id, {bool archived = true}) =>
      (db.update(db.habits)..where((h) => h.id.equals(id))).write(
        HabitsCompanion(
          archivedAtMs: Value(
            archived ? DateTime.now().millisecondsSinceEpoch : null,
          ),
        ),
      );

  /// Sets a day to done or skipped; `null` removes the record (undo).
  Future<void> setHabitDay(String habitId, String day, HabitState? s) async {
    if (s == null) {
      await (db.delete(
        db.habitDays,
      )..where((d) => d.habitId.equals(habitId) & d.day.equals(day))).go();
      return;
    }
    await db
        .into(db.habitDays)
        .insertOnConflictUpdate(
          HabitDaysCompanion.insert(habitId: habitId, day: day, state: s.name),
        );
  }

  SimpleSelectStatement<$HabitDaysTable, HabitDayRow> _dayQuery(
    String? habitId,
    String? from,
    String? to,
  ) {
    final q = db.select(db.habitDays);
    if (habitId != null) q.where((d) => d.habitId.equals(habitId));
    if (from != null) q.where((d) => d.day.isBiggerOrEqualValue(from));
    if (to != null) q.where((d) => d.day.isSmallerOrEqualValue(to));
    return q;
  }

  Map<String, HabitState> _days(List<HabitDayRow> rows) => {
    for (final r in rows) r.day: HabitState.values.byName(r.state),
  };

  Future<Map<String, HabitState>> habitDays(
    String habitId, {
    String? from,
    String? to,
  }) async => _days(await _dayQuery(habitId, from, to).get());

  Stream<Map<String, HabitState>> watchHabitDays(
    String habitId, {
    String? from,
    String? to,
  }) => _dayQuery(habitId, from, to).watch().map(_days);

  /// Every habit's record for one day, keyed by habit id (for the journal).
  Stream<Map<String, HabitState>> watchHabitsOn(String day) =>
      (db.select(db.habitDays)..where((d) => d.day.equals(day))).watch().map(
        (rows) => {
          for (final r in rows) r.habitId: HabitState.values.byName(r.state),
        },
      );

  /// Every habit's days from [from] on (the year grid reads one window).
  Stream<HabitDaysById> watchAllHabitDays({required String from}) =>
      _dayQuery(null, from, null).watch().map((rows) {
        final out = <String, Map<String, HabitState>>{};
        for (final r in rows) {
          (out[r.habitId] ??= {})[r.day] = HabitState.values.byName(r.state);
        }
        return out;
      });
}
