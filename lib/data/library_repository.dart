import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'database.dart';
import '../domain/log.dart';
import '../domain/nutrition.dart';
import 'seed/exercises.dart';
import 'seed/foods.dart';

/// Catalogues that live beside the logs: exercises and workout templates.
class LibraryRepository {
  LibraryRepository(this.db, {String Function()? newId})
    : _newId = newId ?? (() => const Uuid().v4());
  final AppDatabase db;
  final String Function() _newId;

  /// Inserts the built-in exercises and foods once.
  Future<void> seedIfEmpty() async {
    await _seedFoods();
    await _seedExercises();
  }

  Future<void> _seedFoods() async {
    final n = await (db.selectOnly(db.foods)..addColumns([db.foods.id.count()]))
        .map((r) => r.read(db.foods.id.count()))
        .getSingle();
    if ((n ?? 0) > 0) return;
    await db.batch((b) {
      b.insertAll(db.foods, [
        for (final (i, f) in seedFoods.indexed)
          FoodsCompanion.insert(
            id: 'food-$i',
            name: f.$1,
            category: f.$2,
            kcal: f.$3,
            protein: f.$4,
            carbs: f.$5,
            fat: f.$6,
            fiber: f.$7,
            servingG: Value(f.$8),
            servingLabel: Value(f.$9),
          ),
      ]);
    });
  }

  Future<void> _seedExercises() async {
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

  // ---- foods ----------------------------------------------------------------

  Stream<List<FoodRow>> watchFoods({
    String query = '',
    String? category,
    bool favouritesOnly = false,
    bool recentOnly = false,
    int? limit,
  }) {
    final q = db.select(db.foods)
      ..where((f) {
        Expression<bool> w = f.deletedAtMs.isNull();
        if (query.trim().isNotEmpty) {
          w = w & f.name.like('%${query.trim().replaceAll('%', '')}%');
        }
        if (category != null) w = w & f.category.equals(category);
        if (favouritesOnly) w = w & f.favourite.equals(true);
        if (recentOnly) w = w & f.lastUsedMs.isNotNull();
        return w;
      })
      ..orderBy([
        if (recentOnly)
          (f) => OrderingTerm.desc(f.lastUsedMs)
        else
          (f) => OrderingTerm.asc(f.name),
      ]);
    if (limit != null) q.limit(limit);
    return q.watch();
  }

  Future<FoodRow?> food(String id) =>
      (db.select(db.foods)..where((f) => f.id.equals(id))).getSingleOrNull();

  Future<String> createFood({
    required String name,
    required Nutrition per100,
    double servingG = 100,
    String? servingLabel,
    String category = 'Custom',
  }) async {
    if (name.trim().isEmpty) throw ArgumentError('name');
    if (per100.kcal < 0 || servingG <= 0) throw ArgumentError('values');
    final id = _newId();
    await db
        .into(db.foods)
        .insert(
          FoodsCompanion.insert(
            id: id,
            name: name.trim(),
            category: category,
            kcal: per100.kcal,
            protein: per100.protein,
            carbs: per100.carbs,
            fat: per100.fat,
            fiber: per100.fiber,
            servingG: Value(servingG),
            servingLabel: Value(servingLabel),
            custom: const Value(true),
          ),
        );
    return id;
  }

  Future<void> setFoodFavourite(String id, bool v) => (db.update(
    db.foods,
  )..where((f) => f.id.equals(id))).write(FoodsCompanion(favourite: Value(v)));

  /// Only the user's own foods can be removed (soft delete keeps old logs).
  Future<void> deleteFood(String id, int nowMs) =>
      (db.update(db.foods)
            ..where((f) => f.id.equals(id) & f.custom.equals(true)))
          .write(FoodsCompanion(deletedAtMs: Value(nowMs)));

  // ---- recipes --------------------------------------------------------------

  Stream<List<RecipeRow>> watchRecipes() =>
      (db.select(db.recipes)
            ..where((r) => r.deletedAtMs.isNull())
            ..orderBy([
              (r) => OrderingTerm.desc(r.favourite),
              (r) => OrderingTerm.asc(r.name),
            ]))
          .watch();

  Future<String> createRecipe({
    required String name,
    required int servings,
    required List<({String foodId, double grams})> items,
    required int nowMs,
  }) async {
    if (name.trim().isEmpty) throw ArgumentError('name');
    if (servings <= 0) throw ArgumentError('servings');
    if (items.isEmpty) throw ArgumentError('items');
    final id = _newId();
    await db.transaction(() async {
      await db
          .into(db.recipes)
          .insert(
            RecipesCompanion.insert(
              id: id,
              name: name.trim(),
              servings: servings,
              createdAtMs: nowMs,
            ),
          );
      for (final i in items) {
        await db
            .into(db.recipeItems)
            .insert(
              RecipeItemsCompanion.insert(
                recipeId: id,
                foodId: i.foodId,
                grams: i.grams,
              ),
            );
      }
    });
    return id;
  }

  Future<void> setRecipeFavourite(String id, bool v) =>
      (db.update(db.recipes)..where((r) => r.id.equals(id))).write(
        RecipesCompanion(favourite: Value(v)),
      );

  Future<void> deleteRecipe(String id, int nowMs) =>
      (db.update(db.recipes)..where((r) => r.id.equals(id))).write(
        RecipesCompanion(deletedAtMs: Value(nowMs)),
      );

  /// Ingredients of a recipe with their per-100 g values.
  Future<List<({FoodRow food, double grams})>> recipeIngredients(
    String id,
  ) async {
    final items = await (db.select(
      db.recipeItems,
    )..where((i) => i.recipeId.equals(id))).get();
    final out = <({FoodRow food, double grams})>[];
    for (final i in items) {
      final f = await food(i.foodId);
      if (f != null) out.add((food: f, grams: i.grams));
    }
    return out;
  }

  /// Whole-recipe nutrition, calculated from its ingredients.
  Future<Nutrition> recipeTotal(String id) async => recipeTotals([
    for (final i in await recipeIngredients(id))
      Ingredient(foodPer100(i.food), i.grams),
  ]);

  /// Total grams in the recipe.
  Future<double> recipeGrams(String id) async =>
      (await recipeIngredients(id)).fold<double>(0.0, (a, i) => a + i.grams);
}

Nutrition foodPer100(FoodRow f) => Nutrition(
  kcal: f.kcal,
  protein: f.protein,
  carbs: f.carbs,
  fat: f.fat,
  fiber: f.fiber,
);
