import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'database.dart';
import 'seed/exercises.dart';

/// Catalogues that live beside the logs: exercises and workout templates.
class LibraryRepository {
  LibraryRepository(this.db, {String Function()? newId})
    : _newId = newId ?? (() => const Uuid().v4());
  final AppDatabase db;
  final String Function() _newId;

  /// Inserts the built-in exercises once.
  Future<void> seedIfEmpty() async {
    final n =
        await (db.selectOnly(db.exercises)
              ..addColumns([db.exercises.id.count()]))
            .map((r) => r.read(db.exercises.id.count()))
            .getSingle();
    if ((n ?? 0) > 0) return;
    await db.batch((b) {
      b.insertAll(db.exercises, [
        for (final (i, e) in seedExercises.indexed)
          ExercisesCompanion.insert(
            id: 'seed-$i',
            name: e.$1,
            category: e.$2,
            equipment: Value(e.$3),
          ),
      ]);
    });
  }

  Stream<List<ExerciseRow>> watchExercises({
    String query = '',
    String? category,
  }) {
    final q = db.select(db.exercises)
      ..where((e) {
        Expression<bool> w = const Constant(true);
        if (query.trim().isNotEmpty) {
          w = w & e.name.like('%${query.trim().replaceAll('%', '')}%');
        }
        if (category != null) w = w & e.category.equals(category);
        return w;
      })
      ..orderBy([(e) => OrderingTerm.asc(e.name)]);
    return q.watch();
  }

  Future<String> createExercise(
    String name,
    String category, {
    String? equipment,
    String? instructions,
  }) async {
    if (name.trim().isEmpty) throw ArgumentError('name');
    final id = _newId();
    await db
        .into(db.exercises)
        .insert(
          ExercisesCompanion.insert(
            id: id,
            name: name.trim(),
            category: category,
            equipment: Value(equipment),
            instructions: Value(instructions),
            custom: const Value(true),
          ),
        );
    return id;
  }

  Future<void> deleteExercise(String id) => (db.delete(
    db.exercises,
  )..where((e) => e.id.equals(id) & e.custom.equals(true))).go();

  Future<List<String>> exerciseNames() async =>
      (await (db.select(
            db.exercises,
          )..orderBy([(e) => OrderingTerm.asc(e.name)])).get())
          .map((e) => e.name)
          .toList();

  // ---- workout templates ----------------------------------------------------

  Stream<List<TemplateRow>> watchTemplates() =>
      (db.select(db.workoutTemplates)..orderBy([
            (t) => OrderingTerm.desc(t.favourite),
            (t) => OrderingTerm.asc(t.name),
          ]))
          .watch();

  Future<String> saveTemplate({
    required String name,
    required String kind,
    required int durationMin,
    double? distanceKm,
    String setsJson = '[]',
  }) async {
    if (name.trim().isEmpty) throw ArgumentError('name');
    final id = _newId();
    await db
        .into(db.workoutTemplates)
        .insert(
          WorkoutTemplatesCompanion.insert(
            id: id,
            name: name.trim(),
            kind: kind,
            durationMin: durationMin,
            distanceKm: Value(distanceKm),
            setsJson: Value(setsJson),
          ),
        );
    return id;
  }

  Future<void> setTemplateFavourite(String id, bool v) =>
      (db.update(db.workoutTemplates)..where((t) => t.id.equals(id))).write(
        WorkoutTemplatesCompanion(favourite: Value(v)),
      );

  Future<void> deleteTemplate(String id) =>
      (db.delete(db.workoutTemplates)..where((t) => t.id.equals(id))).go();
}
