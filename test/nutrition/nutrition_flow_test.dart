import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patty/design/widgets.dart';
import 'package:patty/domain/log.dart';
import 'package:patty/domain/log_type.dart';
import 'package:patty/nutrition/add_food_screen.dart';
import 'package:patty/nutrition/diary_screen.dart';
import 'package:patty/nutrition/nutrition_screen.dart';
import 'package:patty/nutrition/recipe_builder_screen.dart';

import '../support/app_harness.dart';
import '../support/quick_log.dart';

Future<AppHarness> seeded(WidgetTester t) async {
  final h = AppHarness();
  await h.run(t, () => h.deps.library.seedIfEmpty());
  return h;
}

void main() {
  testWidgets('NUT-5 search the local database, pick a serving, log a meal', (
    t,
  ) async {
    final h = await seeded(t);
    await h.pumpScreen(
      t,
      AddFoodScreen(deps: h.deps, meal: MealType.breakfast),
    );
    await h.run(t, () async {});
    await t.enterText(find.byType(TextField), 'banana');
    await t.pump();
    await h.run(t, () async {});
    await h.run(t, () async {});
    await t.tap(find.text('Banana'));
    await h.run(t, () async {});
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('105 kcal'), findsOneWidget); // 118 g x 89 kcal / 100
    await t.tap(find.text('Log'));
    await h.run(t, () async {});
    await t.pump(const Duration(milliseconds: 400));
    final f = (await t.runAsync(() => h.repoH.repo.all()))!.single as FoodLog;
    expect([f.name, f.meal, f.grams], ['Banana', MealType.breakfast, 118.0]);
    expect(f.nutrition.kcal, closeTo(105.02, 0.01));
    await h.close(t);
  });

  testWidgets(
    'NUT-6 the diary shows totals against targets and meal sections',
    (t) async {
      final h = await seeded(t);
      await h.run(t, () async {
        await h.repoH.repo.createFood(
          meal: MealType.breakfast,
          name: 'Oats',
          grams: 40,
          nutrition: const Nutrition(kcal: 1450, protein: 50),
        );
      });
      await h.pumpScreen(t, DiaryScreen(deps: h.deps));
      await h.run(t, () async {});
      expect(find.text('1450 of 1800 kcal'), findsOneWidget);
      expect(find.text('50 of 100 g'), findsOneWidget);
      expect(find.text('Breakfast'.toUpperCase()), findsOneWidget);
      expect(find.text('Oats'), findsOneWidget);
      await h.close(t);
    },
  );

  testWidgets('MEAL-3 repeat previous breakfast in one tap', (t) async {
    final h = await seeded(t);
    await h.run(t, () async {
      final r = h.repoH.repo;
      await r.createFood(
        meal: MealType.breakfast,
        name: 'Oats',
        grams: 40,
        nutrition: const Nutrition(kcal: 150),
        at: DateTime.utc(2026, 11, 21, 7),
      );
      await r.createFood(
        meal: MealType.breakfast,
        name: 'Milk',
        grams: 200,
        nutrition: const Nutrition(kcal: 122),
        at: DateTime.utc(2026, 11, 21, 7, 5),
      );
    });
    await h.pumpScreen(t, DiaryScreen(deps: h.deps));
    await h.run(t, () async {});
    await t.tap(find.text('Repeat previous').first);
    await h.run(t, () async {});
    await h.run(t, () async {});
    expect(find.text('Oats'), findsOneWidget);
    expect(find.text('Milk'), findsOneWidget);
    expect(find.text('272 of 1800 kcal'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('NUT-7 choosing which nutrients to show is remembered', (
    t,
  ) async {
    final h = await seeded(t);
    await h.pumpScreen(t, DiaryScreen(deps: h.deps));
    await h.run(t, () async {});
    expect(find.text('FIBER'), findsNothing);
    await t.tap(find.widgetWithText(GestureDetector, 'Fiber'));
    await h.run(t, () async {});
    expect(h.deps.settings.nutrients.contains('fiber'), isTrue);
    expect(find.text('FIBER'), findsOneWidget);
    await h.close(t);
  });

  testWidgets(
    'REC-2 a recipe is built from ingredients and per-serving is calculated',
    (t) async {
      final h = await seeded(t);
      await h.pumpScreen(t, RecipeBuilderScreen(deps: h.deps));
      await h.run(t, () async {});
      await t.enterText(
        find.widgetWithText(TextField, 'Recipe name'),
        'Chicken rice',
      );
      await t.tap(find.text('Add ingredient'));
      await h.run(t, () async {});
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      await t.enterText(
        find.widgetWithText(TextField, 'Search foods'),
        'white rice',
      );
      await t.pump();
      await h.run(t, () async {});
      await h.run(t, () async {});
      await t.tap(find.text('White rice, cooked'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      await t.enterText(find.widgetWithText(TextField, 'Amount (g)'), '200');
      await t.tap(find.text('Add'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('Total: 260 kcal'), findsOneWidget);
      expect(find.textContaining('Per serving: 130 kcal'), findsOneWidget);
      await t.tap(find.text('Save recipe'));
      await h.run(t, () async {});
      final recipes = await t.runAsync(
        () => h.deps.library.watchRecipes().first,
      );
      expect(recipes!.single.name, 'Chicken rice');
      await h.close(t);
    },
  );

  testWidgets('NUT-8 Nutrition progress shows average intake and days logged', (
    t,
  ) async {
    final h = await seeded(t);
    await h.run(t, () async {
      final r = h.repoH.repo;
      await r.createFood(
        meal: MealType.lunch,
        name: 'A',
        grams: 1,
        nutrition: const Nutrition(kcal: 1800, protein: 100),
        at: DateTime.utc(2026, 11, 21, 12),
      );
      await r.createFood(
        meal: MealType.lunch,
        name: 'B',
        grams: 1,
        nutrition: const Nutrition(kcal: 1000, protein: 60),
        at: DateTime.utc(2026, 11, 22, 12),
      );
    });
    await h.pumpScreen(t, NutritionScreen(deps: h.deps));
    await h.run(t, () async {});
    expect(find.text('1400 kcal'), findsOneWidget); // mean of 1800 and 1000
    expect(find.text('DAYS LOGGED'), findsOneWidget);
    expect(find.text('1'), findsWidgets); // one day near target
    await h.close(t);
  });

  testWidgets('NUT-9 the quick-log row opens Add food from Today', (t) async {
    final h = await seeded(t);
    await h.pump(t);
    await openQuickLog(t, 'Food');
    await h.run(t, () async {});
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Add to breakfast'), findsOneWidget); // 08:00 clock
    expect(find.byType(PattyRow), findsWidgets);
    await h.close(t);
  });
}
