import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../data/database.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/log_type.dart';
import '../domain/nutrition.dart';
import '../domain/summary.dart';
import 'custom_food_screen.dart';
import 'food_widgets.dart';
import 'recipe_builder_screen.dart';

/// Add food: search the local database, pick a quantity and meal, log.
/// The Recipes tab logs a recipe straight as a meal.
class AddFoodScreen extends StatelessWidget {
  const AddFoodScreen({super.key, required this.deps, this.meal, this.day});
  final AppDeps deps;
  final MealType? meal;
  final String? day;

  MealType get _meal => meal ?? mealForHour(deps.nowLocal.hour);
  String get _day => day ?? deps.today;

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      appBar: AppBar(
        title: Text('Add to ${mealLabel(_meal).toLowerCase()}'),
        actions: [
          IconButton(
            tooltip: 'Custom food',
            icon: const Icon(Icons.add),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => CustomFoodScreen(deps: deps),
              ),
            ),
          ),
        ],
        bottom: const TabBar(
          tabs: [
            Tab(text: 'Foods'),
            Tab(text: 'Recipes'),
          ],
        ),
      ),
      body: SafeArea(
        child: TabBarView(
          children: [
            FoodPicker(
              library: deps.library,
              onPick: (f) =>
                  showLogFoodSheet(context, deps, f, meal: _meal, day: _day),
            ),
            _Recipes(deps: deps, meal: _meal, day: _day),
          ],
        ),
      ),
    ),
  );
}

class _Recipes extends StatelessWidget {
  const _Recipes({required this.deps, required this.meal, required this.day});
  final AppDeps deps;
  final MealType meal;
  final String day;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<RecipeRow>>(
    stream: deps.library.watchRecipes(),
    builder: (context, snap) {
      final list = snap.data ?? const <RecipeRow>[];
      return ListView(
        padding: const EdgeInsets.all(Space.gutter),
        children: [
          OutlinedButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('New recipe'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => RecipeBuilderScreen(deps: deps),
              ),
            ),
          ),
          const SizedBox(height: Space.m),
          if (list.isEmpty)
            Text(
              'No recipes yet. Build one and reuse it.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          for (final r in list)
            PattyRow(
              title: r.name,
              subtitle: '${r.servings} servings',
              trailing: r.favourite
                  ? Icon(Icons.star, size: 18, color: context.tokens.primary)
                  : null,
              onTap: () =>
                  showRecipeSheet(context, deps, r, meal: meal, day: day),
            ),
        ],
      );
    },
  );
}

/// Log a recipe by portions, or favourite/delete it.
Future<void> showRecipeSheet(
  BuildContext context,
  AppDeps deps,
  RecipeRow r, {
  required MealType meal,
  required String day,
}) async {
  final total = await deps.library.recipeTotal(r.id);
  final grams = await deps.library.recipeGrams(r.id);
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: context.tokens.ground,
    builder: (sheet) {
      final per = perServing(total, r.servings);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Space.gutter),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(r.name, style: Theme.of(sheet).textTheme.titleLarge),
              Text(
                'Per serving: ${oneLine(per)}',
                style: Theme.of(sheet).textTheme.bodySmall,
              ),
              const SizedBox(height: Space.m),
              FilledButton(
                onPressed: () async {
                  await deps.repo.createFood(
                    meal: meal,
                    name: r.name,
                    grams: grams / r.servings,
                    nutrition: per,
                    at: logTimeFor(deps, day),
                  );
                  if (sheet.mounted) Navigator.pop(sheet);
                },
                child: const Text('Log 1 serving'),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(r.favourite ? Icons.star : Icons.star_border),
                title: Text(r.favourite ? 'Remove favourite' : 'Favourite'),
                onTap: () async {
                  await deps.library.setRecipeFavourite(r.id, !r.favourite);
                  if (sheet.mounted) Navigator.pop(sheet);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.delete_outline),
                title: const Text('Delete recipe'),
                onTap: () async {
                  await deps.library.deleteRecipe(
                    r.id,
                    deps.repo.now.millisecondsSinceEpoch,
                  );
                  if (sheet.mounted) Navigator.pop(sheet);
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}
