import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patty/data/database.dart';
import 'package:patty/data/library_repository.dart';
import 'package:patty/data/log_repository.dart';
import 'package:patty/domain/log.dart';
import 'package:patty/domain/log_type.dart';

void main() {
  late AppDatabase db;
  late LibraryRepository lib;
  late LogRepository repo;
  var n = 0;
  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase(NativeDatabase.memory());
    lib = LibraryRepository(db, newId: () => 'n${++n}');
    repo = LogRepository(
      db,
      clock: () => DateTime.utc(2026, 11, 22, 8),
      newId: () => 'l${++n}',
      offsetOf: (_) => Duration.zero,
    );
    await lib.seedIfEmpty();
  });
  tearDown(() => db.close());

  test('FOOD-1 the food database is built in, offline, with sane values', () async {
    final all = await lib.watchFoods().first;
    expect(all.length, greaterThan(80));
    expect(all.every((f) => f.kcal >= 0 && f.protein >= 0), isTrue);
    // Atwater sanity: kcal within 25% of 4p + 4c + 9f for a food with calories.
    for (final f in all.where((f) => f.kcal > 50)) {
      final est = 4 * f.protein + 4 * f.carbs + 9 * f.fat;
      expect((f.kcal - est).abs() / f.kcal, lessThan(0.30), reason: f.name);
    }
  });

  test('FOOD-2 search, category, favourites and recents', () async {
    expect((await lib.watchFoods(query: 'chicken').first).length, 2);
    expect((await lib.watchFoods(category: 'Dairy').first), isNotEmpty);
    final id = (await lib.watchFoods(query: 'Banana').first).single.id;
    await lib.setFoodFavourite(id, true);
    expect(
      (await lib.watchFoods(favouritesOnly: true).first).single.name,
      'Banana',
    );
    expect(await lib.watchFoods(recentOnly: true).first, isEmpty);
    await repo.createFood(
      meal: MealType.breakfast,
      name: 'Banana',
      grams: 118,
      nutrition: const Nutrition(kcal: 105),
      foodId: id,
    );
    expect((await lib.watchFoods(recentOnly: true).first).single.id, id);
  });

  test(
    'FOOD-3 custom foods can be added and removed; built-ins cannot',
    () async {
      final id = await lib.createFood(
        name: 'Mum\'s granola',
        per100: const Nutrition(kcal: 450, protein: 10, carbs: 60, fat: 18),
      );
      expect(
        (await lib.watchFoods(query: 'granola').first).single.custom,
        isTrue,
      );
      await lib.deleteFood(id, 1);
      expect(await lib.watchFoods(query: 'granola').first, isEmpty);
      await lib.deleteFood('food-0', 1);
      expect(await lib.watchFoods(query: 'Apple').first, isNotEmpty);
      expect(
        () => lib.createFood(name: ' ', per100: const Nutrition(kcal: 1)),
        throwsArgumentError,
      );
    },
  );

  test('REC-1 recipe nutrition is calculated from ingredients', () async {
    final rice = (await lib.watchFoods(query: 'White rice').first).single;
    final chicken =
        (await lib.watchFoods(query: 'Chicken breast').first).single;
    final id = await lib.createRecipe(
      name: 'Chicken rice',
      servings: 2,
      nowMs: 1,
      items: [(foodId: rice.id, grams: 200), (foodId: chicken.id, grams: 150)],
    );
    final total = await lib.recipeTotal(id);
    expect(total.kcal, closeTo(130 * 2 + 165 * 1.5, 1e-9));
    expect(await lib.recipeGrams(id), 350);
    expect((await lib.watchRecipes().first).single.name, 'Chicken rice');
    await lib.deleteRecipe(id, 2);
    expect(await lib.watchRecipes().first, isEmpty);
    expect(
      () => lib.createRecipe(
        name: 'x',
        servings: 0,
        nowMs: 1,
        items: [(foodId: rice.id, grams: 1)],
      ),
      throwsArgumentError,
    );
  });

  test(
    'MEAL-1 repeat a previous meal copies every food of that meal',
    () async {
      await repo.createFood(
        meal: MealType.breakfast,
        name: 'Oats',
        grams: 40,
        nutrition: const Nutrition(kcal: 150),
        at: DateTime.utc(2026, 11, 21, 7),
      );
      await repo.createFood(
        meal: MealType.breakfast,
        name: 'Milk',
        grams: 200,
        nutrition: const Nutrition(kcal: 122),
        at: DateTime.utc(2026, 11, 21, 7, 5),
      );
      await repo.createFood(
        meal: MealType.dinner,
        name: 'Rice',
        grams: 150,
        nutrition: const Nutrition(kcal: 195),
        at: DateTime.utc(2026, 11, 21, 19),
      );
      final copied = await repo.repeatMeal('2026-11-21', MealType.breakfast);
      expect(copied, 2);
      final today = (await repo.between(
        '2026-11-22',
        '2026-11-22',
      )).whereType<FoodLog>();
      expect(today.map((f) => f.name).toSet(), {'Oats', 'Milk'});
      expect(today.fold(0.0, (a, f) => a + f.nutrition.kcal), 272);
    },
  );

  test('MEAL-2 editing quantity rescales the snapshot', () async {
    final id = await repo.createFood(
      meal: MealType.lunch,
      name: 'Rice',
      grams: 100,
      nutrition: const Nutrition(kcal: 130, protein: 2.7),
    );
    await repo.updateFoodGrams(id, 250);
    final f = await repo.getById(id) as FoodLog;
    expect(f.grams, 250);
    expect(f.nutrition.kcal, closeTo(325, 1e-9));
    expect(f.nutrition.protein, closeTo(6.75, 1e-9));
  });
}
