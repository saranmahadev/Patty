import 'calc.dart';
import 'log.dart';
import 'log_type.dart';

/// Nutrition for [grams] of a food whose values are per 100 g.
Nutrition scalePer100(Nutrition per100, double grams) => Nutrition(
  kcal: Calc.scale(per100.kcal, grams),
  protein: Calc.scale(per100.protein, grams),
  carbs: Calc.scale(per100.carbs, grams),
  fat: Calc.scale(per100.fat, grams),
  fiber: Calc.scale(per100.fiber, grams),
);

/// One ingredient of a recipe: per-100 g values and the quantity used.
class Ingredient {
  const Ingredient(this.per100, this.grams);
  final Nutrition per100;
  final double grams;
}

/// Whole-recipe totals from its ingredients. The user never does this sum.
Nutrition recipeTotals(Iterable<Ingredient> items) =>
    items.fold(Nutrition.zero, (a, i) => a + scalePer100(i.per100, i.grams));

/// Per-serving values for a recipe with [servings] portions.
Nutrition perServing(Nutrition total, int servings) => servings <= 0
    ? Nutrition.zero
    : Nutrition(
        kcal: Calc.perServing(total.kcal, servings),
        protein: Calc.perServing(total.protein, servings),
        carbs: Calc.perServing(total.carbs, servings),
        fat: Calc.perServing(total.fat, servings),
        fiber: Calc.perServing(total.fiber, servings),
      );

/// Meal a food is likely to be for, by local hour (a default, never forced).
MealType mealForHour(int hour) {
  if (hour < 11) return MealType.breakfast;
  if (hour < 16) return MealType.lunch;
  if (hour < 21) return MealType.dinner;
  return MealType.snack;
}

/// Total of the nutrition in [logs] for one meal.
Nutrition mealTotal(Iterable<FoodLog> logs, MealType meal) => logs
    .where((l) => l.meal == meal)
    .fold(Nutrition.zero, (a, l) => a + l.nutrition);
