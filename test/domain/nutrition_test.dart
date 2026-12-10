import 'package:flutter_test/flutter_test.dart';
import 'package:patty/domain/log.dart';
import 'package:patty/domain/log_type.dart';
import 'package:patty/domain/nutrition.dart';

void main() {
  test('NUT-1 scaling from per-100 g values', () {
    final n = scalePer100(
      const Nutrition(kcal: 52, protein: 0.3, carbs: 14, fat: 0.2, fiber: 2.4),
      150,
    );
    expect(n.kcal, 78);
    expect(n.carbs, 21);
    expect(n.fiber, closeTo(3.6, 1e-9));
  });

  test('NUT-2 recipe totals and per-serving are calculated, not typed', () {
    final total = recipeTotals(const [
      Ingredient(Nutrition(kcal: 130, protein: 2.7, carbs: 28), 200), // rice
      Ingredient(Nutrition(kcal: 165, protein: 31, fat: 3.6), 150), // chicken
    ]);
    expect(total.kcal, closeTo(260 + 247.5, 1e-9));
    expect(total.protein, closeTo(5.4 + 46.5, 1e-9));
    final per = perServing(total, 3);
    expect(per.kcal, closeTo(507.5 / 3, 1e-9));
    expect(perServing(total, 0).kcal, 0);
  });

  test('NUT-3 default meal by time of day', () {
    expect(mealForHour(8), MealType.breakfast);
    expect(mealForHour(13), MealType.lunch);
    expect(mealForHour(19), MealType.dinner);
    expect(mealForHour(22), MealType.snack);
  });

  test('NUT-4 meal totals add only that meal', () {
    FoodLog f(MealType m, double kcal) => FoodLog(
      id: '$m$kcal',
      createdAt: DateTime.utc(2026),
      tzOffsetMinutes: 0,
      meal: m,
      name: 'x',
      grams: 1,
      nutrition: Nutrition(kcal: kcal),
    );
    final logs = [
      f(MealType.lunch, 300),
      f(MealType.lunch, 200),
      f(MealType.dinner, 500),
    ];
    expect(mealTotal(logs, MealType.lunch).kcal, 500);
    expect(mealTotal(logs, MealType.snack).kcal, 0);
  });
}
