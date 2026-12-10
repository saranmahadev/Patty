import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../data/database.dart';
import '../design/tokens.dart';
import '../domain/nutrition.dart';
import '../data/library_repository.dart';
import 'custom_food_screen.dart';
import 'food_widgets.dart';

/// Browse the whole food database: search, categories, favourites, your own.
class FoodLibraryScreen extends StatelessWidget {
  const FoodLibraryScreen({super.key, required this.deps});
  final AppDeps deps;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Food library'),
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
    ),
    body: SafeArea(
      child: FoodPicker(
        library: deps.library,
        onPick: (f) => _detail(context, f),
      ),
    ),
  );

  void _detail(BuildContext context, FoodRow f) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.tokens.ground,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Space.gutter),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(f.name, style: Theme.of(sheet).textTheme.titleLarge),
              Text(
                'Per 100 g: ${oneLine(foodPer100(f))} · fibre ${f.fiber.toStringAsFixed(1)} g',
                style: Theme.of(sheet).textTheme.bodySmall,
              ),
              const SizedBox(height: Space.m),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(f.favourite ? Icons.star : Icons.star_border),
                title: Text(f.favourite ? 'Remove favourite' : 'Favourite'),
                onTap: () async {
                  await deps.library.setFoodFavourite(f.id, !f.favourite);
                  if (sheet.mounted) Navigator.pop(sheet);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.restaurant_outlined),
                title: const Text('Log this food'),
                onTap: () {
                  Navigator.pop(sheet);
                  showLogFoodSheet(
                    context,
                    deps,
                    f,
                    meal: mealForHour(deps.nowLocal.hour),
                    day: deps.today,
                  );
                },
              ),
              if (f.custom)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.delete_outline),
                  title: const Text('Delete food'),
                  onTap: () async {
                    await deps.library.deleteFood(
                      f.id,
                      deps.repo.now.millisecondsSinceEpoch,
                    );
                    if (sheet.mounted) Navigator.pop(sheet);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
