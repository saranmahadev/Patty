import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../domain/log.dart';
import '../domain/log_type.dart';
import 'database.dart';

typedef Clock = DateTime Function();

/// The only way screens read and write tracker logs.
/// Time and ids are injected so tests are deterministic.
class LogRepository {
  LogRepository(
    this.db, {
    Clock? clock,
    String Function()? newId,
    Duration Function(DateTime utc)? offsetOf,
  }) : _clock = clock ?? (() => DateTime.now().toUtc()),
       _newId = newId ?? (() => const Uuid().v4()),
       _offsetOf = offsetOf ?? ((utc) => utc.toLocal().timeZoneOffset);

  final AppDatabase db;
  final Clock _clock;
  final String Function() _newId;
  final Duration Function(DateTime utc) _offsetOf;

  static const trashDays = 30;

  DateTime get now => _clock().toUtc();

  /// The wall-clock time the user sees now (as a UTC-flagged DateTime).
  DateTime get nowLocal => now.add(_offsetOf(now));

  /// The offset (minutes) the user's clock had at [utc].
  int offsetMinutesAt(DateTime utc) => _offsetOf(utc.toUtc()).inMinutes;

  // ---- create -------------------------------------------------------------

  Future<String> _insertBase(LogType type, DateTime? at) async {
    final id = _newId();
    final utc = (at ?? now).toUtc();
    final offset = _offsetOf(utc).inMinutes;
    final local = utc.add(Duration(minutes: offset));
    await db
        .into(db.logs)
        .insert(
          LogsCompanion.insert(
            id: id,
            type: type.name,
            createdAtMs: utc.millisecondsSinceEpoch,
            tzOffsetMinutes: offset,
            localDay: dayKey(local),
          ),
        );
    return id;
  }

  Future<String> createWater(int ml, {DateTime? at}) {
    if (ml <= 0) throw ArgumentError('ml must be positive');
    return db.transaction(() async {
      final id = await _insertBase(LogType.water, at);
      await db
          .into(db.waterLogs)
          .insert(WaterLogsCompanion.insert(logId: id, ml: ml));
      return id;
    });
  }

  Future<String> createWeight(
    double kg, {
    double? bodyFatPct,
    String? note,
    DateTime? at,
  }) {
    if (kg <= 0) throw ArgumentError('kg must be positive');
    return db.transaction(() async {
      final id = await _insertBase(LogType.weight, at);
      await db
          .into(db.weightLogs)
          .insert(
            WeightLogsCompanion.insert(
              logId: id,
              kg: kg,
              bodyFatPct: Value(bodyFatPct),
              note: Value(_blankToNull(note)),
            ),
          );
      return id;
    });
  }

  Future<String> createMeasurement(
    String site,
    double cm, {
    String? note,
    DateTime? at,
  }) {
    if (cm <= 0) throw ArgumentError('cm must be positive');
    return db.transaction(() async {
      final id = await _insertBase(LogType.measurement, at);
      await db
          .into(db.measurementLogs)
          .insert(
            MeasurementLogsCompanion.insert(
              logId: id,
              site: site,
              cm: cm,
              note: Value(_blankToNull(note)),
            ),
          );
      return id;
    });
  }

  Future<String> createMood(
    int level, {
    int? energy,
    int? stress,
    String? note,
    DateTime? at,
  }) {
    _range(level, 'level');
    if (energy != null) _range(energy, 'energy');
    if (stress != null) _range(stress, 'stress');
    return db.transaction(() async {
      final id = await _insertBase(LogType.mood, at);
      await db
          .into(db.moodLogs)
          .insert(
            MoodLogsCompanion.insert(
              logId: id,
              level: level,
              energy: Value(energy),
              stress: Value(stress),
              note: Value(_blankToNull(note)),
            ),
          );
      return id;
    });
  }

  /// [wake] is when the user woke up; the night is filed under that day.
  Future<String> createSleep({
    required int bedMinutes,
    required int wakeMinutes,
    required DateTime wake,
    int? quality,
    String? note,
  }) {
    if (quality != null) _range(quality, 'quality');
    return db.transaction(() async {
      final id = await _insertBase(LogType.sleep, wake);
      await db
          .into(db.sleepLogs)
          .insert(
            SleepLogsCompanion.insert(
              logId: id,
              bedMinutes: bedMinutes,
              wakeMinutes: wakeMinutes,
              quality: Value(quality),
              note: Value(_blankToNull(note)),
            ),
          );
      return id;
    });
  }

  Future<String> createWorkout({
    required WorkoutKind kind,
    String? name,
    required int durationMin,
    double? distanceKm,
    String? note,
    List<WorkoutSet> sets = const [],
    DateTime? at,
  }) {
    if (durationMin < 0) throw ArgumentError('duration');
    return db.transaction(() async {
      final id = await _insertBase(LogType.workout, at);
      await db
          .into(db.workoutLogs)
          .insert(
            WorkoutLogsCompanion.insert(
              logId: id,
              kind: kind.name,
              name: Value(_blankToNull(name)),
              durationMin: durationMin,
              distanceKm: Value(distanceKm),
              note: Value(_blankToNull(note)),
            ),
          );
      await _writeSets(id, sets);
      return id;
    });
  }

  Future<void> _writeSets(String id, List<WorkoutSet> sets) async {
    await (db.delete(db.workoutSets)..where((s) => s.logId.equals(id))).go();
    for (var i = 0; i < sets.length; i++) {
      await db
          .into(db.workoutSets)
          .insert(
            WorkoutSetsCompanion.insert(
              logId: id,
              position: i,
              exercise: sets[i].exercise,
              reps: sets[i].reps,
              weightKg: sets[i].weightKg,
            ),
          );
    }
  }

  Future<String> createFood({
    required MealType meal,
    required String name,
    required double grams,
    required Nutrition nutrition,
    String? foodId,
    DateTime? at,
  }) {
    if (name.trim().isEmpty) throw ArgumentError('name');
    if (grams <= 0) throw ArgumentError('grams');
    return db.transaction(() async {
      final id = await _insertBase(LogType.food, at);
      await db
          .into(db.foodLogs)
          .insert(
            FoodLogsCompanion.insert(
              logId: id,
              meal: meal.name,
              name: name.trim(),
              grams: grams,
              kcal: nutrition.kcal,
              protein: nutrition.protein,
              carbs: nutrition.carbs,
              fat: nutrition.fat,
              fiber: nutrition.fiber,
              foodId: Value(foodId),
            ),
          );
      if (foodId != null) {
        await (db.update(db.foods)..where((f) => f.id.equals(foodId))).write(
          FoodsCompanion(lastUsedMs: Value(now.millisecondsSinceEpoch)),
        );
      }
      return id;
    });
  }

  /// Logs again every food of [meal] eaten on [fromDay], at [at] (now).
  /// Returns how many entries were copied.
  Future<int> repeatMeal(
    String fromDay,
    MealType meal, {
    MealType? as,
    DateTime? at,
  }) async {
    final src = (await between(
      fromDay,
      fromDay,
      types: {LogType.food},
    )).whereType<FoodLog>().where((l) => l.meal == meal).toList();
    for (final l in src.reversed) {
      await createFood(
        meal: as ?? meal,
        name: l.name,
        grams: l.grams,
        nutrition: l.nutrition,
        foodId: l.foodId,
        at: at,
      );
    }
    return src.length;
  }

  /// Changes the quantity of a food log, scaling its nutrition to match.
  Future<void> updateFoodGrams(String id, double grams) async {
    if (grams <= 0) throw ArgumentError('grams');
    final row = await (db.select(
      db.foodLogs,
    )..where((r) => r.logId.equals(id))).getSingle();
    final f = grams / row.grams;
    await db.transaction(() async {
      await (db.update(db.foodLogs)..where((r) => r.logId.equals(id))).write(
        FoodLogsCompanion(
          grams: Value(grams),
          kcal: Value(row.kcal * f),
          protein: Value(row.protein * f),
          carbs: Value(row.carbs * f),
          fat: Value(row.fat * f),
          fiber: Value(row.fiber * f),
        ),
      );
      await _touch(id);
    });
  }

  // ---- update -------------------------------------------------------------

  Future<void> _touch(String id) =>
      (db.update(db.logs)..where((l) => l.id.equals(id))).write(
        LogsCompanion(editedAtMs: Value(now.millisecondsSinceEpoch)),
      );

  Future<void> updateWater(String id, int ml) async {
    if (ml <= 0) throw ArgumentError('ml');
    await db.transaction(() async {
      await (db.update(db.waterLogs)..where((r) => r.logId.equals(id))).write(
        WaterLogsCompanion(ml: Value(ml)),
      );
      await _touch(id);
    });
  }

  Future<void> updateWeight(
    String id,
    double kg, {
    double? bodyFatPct,
    String? note,
  }) async {
    if (kg <= 0) throw ArgumentError('kg');
    await db.transaction(() async {
      await (db.update(db.weightLogs)..where((r) => r.logId.equals(id))).write(
        WeightLogsCompanion(
          kg: Value(kg),
          bodyFatPct: Value(bodyFatPct),
          note: Value(_blankToNull(note)),
        ),
      );
      await _touch(id);
    });
  }

  Future<void> updateMood(
    String id,
    int level, {
    int? energy,
    int? stress,
    String? note,
  }) async {
    _range(level, 'level');
    await db.transaction(() async {
      await (db.update(db.moodLogs)..where((r) => r.logId.equals(id))).write(
        MoodLogsCompanion(
          level: Value(level),
          energy: Value(energy),
          stress: Value(stress),
          note: Value(_blankToNull(note)),
        ),
      );
      await _touch(id);
    });
  }

  Future<void> updateSleep(
    String id, {
    required int bedMinutes,
    required int wakeMinutes,
    int? quality,
    String? note,
  }) async {
    await db.transaction(() async {
      await (db.update(db.sleepLogs)..where((r) => r.logId.equals(id))).write(
        SleepLogsCompanion(
          bedMinutes: Value(bedMinutes),
          wakeMinutes: Value(wakeMinutes),
          quality: Value(quality),
          note: Value(_blankToNull(note)),
        ),
      );
      await _touch(id);
    });
  }

  Future<void> updateWorkout(
    String id, {
    required WorkoutKind kind,
    String? name,
    required int durationMin,
    double? distanceKm,
    String? note,
    List<WorkoutSet> sets = const [],
  }) async {
    await db.transaction(() async {
      await (db.update(db.workoutLogs)..where((r) => r.logId.equals(id))).write(
        WorkoutLogsCompanion(
          kind: Value(kind.name),
          name: Value(_blankToNull(name)),
          durationMin: Value(durationMin),
          distanceKm: Value(distanceKm),
          note: Value(_blankToNull(note)),
        ),
      );
      await _writeSets(id, sets);
      await _touch(id);
    });
  }

  /// Moves a log to another moment (backdating), keeping its offset rule.
  Future<void> setCreatedAt(String id, DateTime at) async {
    final utc = at.toUtc();
    final offset = _offsetOf(utc).inMinutes;
    await (db.update(db.logs)..where((l) => l.id.equals(id))).write(
      LogsCompanion(
        createdAtMs: Value(utc.millisecondsSinceEpoch),
        tzOffsetMinutes: Value(offset),
        localDay: Value(dayKey(utc.add(Duration(minutes: offset)))),
        editedAtMs: Value(now.millisecondsSinceEpoch),
      ),
    );
  }

  // ---- delete / trash -----------------------------------------------------

  Future<void> softDelete(String id) =>
      (db.update(db.logs)..where((l) => l.id.equals(id))).write(
        LogsCompanion(deletedAtMs: Value(now.millisecondsSinceEpoch)),
      );

  Future<void> restore(String id) =>
      (db.update(db.logs)..where((l) => l.id.equals(id))).write(
        const LogsCompanion(deletedAtMs: Value(null)),
      );

  Future<int> purgeExpired() {
    final cutoff = now
        .subtract(const Duration(days: trashDays))
        .millisecondsSinceEpoch;
    return (db.delete(db.logs)..where(
          (l) =>
              l.deletedAtMs.isNotNull() &
              l.deletedAtMs.isSmallerThanValue(cutoff),
        ))
        .go();
  }

  Future<void> deletePermanently(String id) =>
      (db.delete(db.logs)..where((l) => l.id.equals(id))).go();

  Future<void> emptyTrash() =>
      (db.delete(db.logs)..where((l) => l.deletedAtMs.isNotNull())).go();

  // ---- read ---------------------------------------------------------------

  SimpleSelectStatement<$LogsTable, LogRow> _query({
    String? fromDay,
    String? toDay,
    Set<LogType>? types,
    bool trash = false,
  }) {
    final q = db.select(db.logs)
      ..where((l) {
        Expression<bool> w = trash
            ? l.deletedAtMs.isNotNull()
            : l.deletedAtMs.isNull();
        if (fromDay != null) {
          w = w & l.localDay.isBiggerOrEqualValue(fromDay);
        }
        if (toDay != null) w = w & l.localDay.isSmallerOrEqualValue(toDay);
        if (types != null) {
          w = w & l.type.isIn(types.map((t) => t.name));
        }
        return w;
      })
      ..orderBy([
        (l) => OrderingTerm.desc(l.createdAtMs),
        (l) => OrderingTerm.desc(l.id),
      ]);
    return q;
  }

  /// Live logs between two local days (inclusive), newest first.
  Stream<List<Log>> watchBetween(
    String fromDay,
    String toDay, {
    Set<LogType>? types,
  }) => _query(
    fromDay: fromDay,
    toDay: toDay,
    types: types,
  ).watch().asyncMap(_hydrate);

  Stream<List<Log>> watchDay(String day, {Set<LogType>? types}) =>
      watchBetween(day, day, types: types);

  Stream<List<Log>> watchAll({Set<LogType>? types}) =>
      _query(types: types).watch().asyncMap(_hydrate);

  Stream<List<Log>> watchTrash() =>
      _query(trash: true).watch().asyncMap(_hydrate);

  Future<List<Log>> between(
    String fromDay,
    String toDay, {
    Set<LogType>? types,
  }) async => _hydrate(
    await _query(fromDay: fromDay, toDay: toDay, types: types).get(),
  );

  Future<List<Log>> all({Set<LogType>? types}) async =>
      _hydrate(await _query(types: types).get());

  /// The most recent live log of [type], or null.
  Future<Log?> latestOf(LogType type) async {
    final rows = await (_query(types: {type})..limit(1)).get();
    final list = await _hydrate(rows);
    return list.isEmpty ? null : list.first;
  }

  Future<Log?> getById(String id) async {
    final rows = await (db.select(
      db.logs,
    )..where((l) => l.id.equals(id))).get();
    final list = await _hydrate(rows);
    return list.isEmpty ? null : list.first;
  }

  /// Local days that have any live log (for the calendar).
  Stream<Map<String, Set<LogType>>> watchActiveDays(
    String fromDay,
    String toDay,
  ) {
    return _query(fromDay: fromDay, toDay: toDay).watch().map((rows) {
      final m = <String, Set<LogType>>{};
      for (final r in rows) {
        (m[r.localDay] ??= {}).add(LogType.parse(r.type));
      }
      return m;
    });
  }

  // ---- hydration ----------------------------------------------------------

  Future<List<Log>> _hydrate(List<LogRow> rows) async {
    if (rows.isEmpty) return const [];
    final ids = rows.map((r) => r.id).toList();
    Future<Map<String, T>> byId<T, Tbl extends Table>(
      TableInfo<Tbl, T> t,
      Expression<String> Function(Tbl) col,
      String Function(T) idOf,
    ) async {
      final list = await (db.select(t)..where((r) => col(r).isIn(ids))).get();
      return {for (final r in list) idOf(r): r};
    }

    final water = await byId(db.waterLogs, (t) => t.logId, (r) => r.logId);
    final weight = await byId(db.weightLogs, (t) => t.logId, (r) => r.logId);
    final meas = await byId(db.measurementLogs, (t) => t.logId, (r) => r.logId);
    final mood = await byId(db.moodLogs, (t) => t.logId, (r) => r.logId);
    final sleep = await byId(db.sleepLogs, (t) => t.logId, (r) => r.logId);
    final work = await byId(db.workoutLogs, (t) => t.logId, (r) => r.logId);
    final food = await byId(db.foodLogs, (t) => t.logId, (r) => r.logId);
    final setRows =
        await (db.select(db.workoutSets)
              ..where((s) => s.logId.isIn(ids))
              ..orderBy([(s) => OrderingTerm.asc(s.position)]))
            .get();
    final sets = <String, List<WorkoutSet>>{};
    for (final s in setRows) {
      (sets[s.logId] ??= []).add(
        WorkoutSet(exercise: s.exercise, reps: s.reps, weightKg: s.weightKg),
      );
    }

    final out = <Log>[];
    for (final r in rows) {
      final created = DateTime.fromMillisecondsSinceEpoch(
        r.createdAtMs,
        isUtc: true,
      );
      final edited = r.editedAtMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(r.editedAtMs!, isUtc: true);
      final deleted = r.deletedAtMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(r.deletedAtMs!, isUtc: true);
      switch (LogType.parse(r.type)) {
        case LogType.water:
          final d = water[r.id];
          if (d != null) {
            out.add(
              WaterLog(
                id: r.id,
                createdAt: created,
                tzOffsetMinutes: r.tzOffsetMinutes,
                editedAt: edited,
                deletedAt: deleted,
                ml: d.ml,
              ),
            );
          }
        case LogType.weight:
          final d = weight[r.id];
          if (d != null) {
            out.add(
              WeightLog(
                id: r.id,
                createdAt: created,
                tzOffsetMinutes: r.tzOffsetMinutes,
                editedAt: edited,
                deletedAt: deleted,
                kg: d.kg,
                bodyFatPct: d.bodyFatPct,
                note: d.note,
              ),
            );
          }
        case LogType.measurement:
          final d = meas[r.id];
          if (d != null) {
            out.add(
              MeasurementLog(
                id: r.id,
                createdAt: created,
                tzOffsetMinutes: r.tzOffsetMinutes,
                editedAt: edited,
                deletedAt: deleted,
                site: d.site,
                cm: d.cm,
                note: d.note,
              ),
            );
          }
        case LogType.mood:
          final d = mood[r.id];
          if (d != null) {
            out.add(
              MoodLog(
                id: r.id,
                createdAt: created,
                tzOffsetMinutes: r.tzOffsetMinutes,
                editedAt: edited,
                deletedAt: deleted,
                level: d.level,
                energy: d.energy,
                stress: d.stress,
                note: d.note,
              ),
            );
          }
        case LogType.sleep:
          final d = sleep[r.id];
          if (d != null) {
            out.add(
              SleepLog(
                id: r.id,
                createdAt: created,
                tzOffsetMinutes: r.tzOffsetMinutes,
                editedAt: edited,
                deletedAt: deleted,
                bedMinutes: d.bedMinutes,
                wakeMinutes: d.wakeMinutes,
                quality: d.quality,
                note: d.note,
              ),
            );
          }
        case LogType.workout:
          final d = work[r.id];
          if (d != null) {
            out.add(
              WorkoutLog(
                id: r.id,
                createdAt: created,
                tzOffsetMinutes: r.tzOffsetMinutes,
                editedAt: edited,
                deletedAt: deleted,
                kind: WorkoutKind.values.firstWhere((k) => k.name == d.kind),
                name: d.name,
                durationMin: d.durationMin,
                distanceKm: d.distanceKm,
                note: d.note,
                sets: sets[r.id] ?? const [],
              ),
            );
          }
        case LogType.food:
          final d = food[r.id];
          if (d != null) {
            out.add(
              FoodLog(
                id: r.id,
                createdAt: created,
                tzOffsetMinutes: r.tzOffsetMinutes,
                editedAt: edited,
                deletedAt: deleted,
                meal: MealType.values.firstWhere((m) => m.name == d.meal),
                name: d.name,
                grams: d.grams,
                foodId: d.foodId,
                nutrition: Nutrition(
                  kcal: d.kcal,
                  protein: d.protein,
                  carbs: d.carbs,
                  fat: d.fat,
                  fiber: d.fiber,
                ),
              ),
            );
          }
      }
    }
    return out;
  }

  static void _range(int v, String name) {
    if (v < 1 || v > 5) throw ArgumentError('$name must be 1 to 5');
  }

  static String? _blankToNull(String? s) =>
      (s == null || s.trim().isEmpty) ? null : s.trim();
}
