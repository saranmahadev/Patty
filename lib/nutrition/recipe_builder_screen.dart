import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../data/database.dart';
import '../data/library_repository.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/nutrition.dart';
import 'food_widgets.dart';

/// Build a recipe from ingredients. Totals and per-serving values are
/// calculated live; nobody does the sum by hand.
class RecipeBuilderScreen extends StatefulWidget {
  const RecipeBuilderScreen({super.key, required this.deps});
  final AppDeps deps;
  @override
  State<RecipeBuilderScreen> createState() => _RecipeBuilderScreenState();
}

class _RecipeBuilderScreenState extends State<RecipeBuilderScreen> {
  final _name = TextEditingController();
  final _servings = TextEditingController(text: '2');
  final List<({FoodRow food, double grams})> _items = [];

  @override
  void dispose() {
    _name.dispose();
    _servings.dispose();
    super.dispose();
  }

  int get _n => int.tryParse(_servings.text.trim()) ?? 0;

  Future<void> _addIngredient() async {
    final food = await showModalBottomSheet<FoodRow>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.tokens.ground,
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.8,
        child: FoodPicker(
          library: widget.deps.library,
          onPick: (f) => Navigator.pop(ctx, f),
        ),
      ),
    );
    if (food == null || !mounted) return;
    final g = TextEditingController(text: '${food.servingG.round()}');
    final grams = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(food.name),
        content: TextField(
          controller: g,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Amount (g)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              ctx,
              double.tryParse(g.text.trim().replaceAll(',', '.')),
            ),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    // Not disposed here: the dialog is still animating out and uses them.
    if (grams != null && grams > 0) {
      setState(() => _items.add((food: food, grams: grams)));
    }
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty || _n <= 0 || _items.isEmpty) return;
    await widget.deps.library.createRecipe(
      name: _name.text,
      servings: _n,
      nowMs: widget.deps.repo.now.millisecondsSinceEpoch,
      items: [for (final i in _items) (foodId: i.food.id, grams: i.grams)],
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final total = recipeTotals([
      for (final i in _items) Ingredient(foodPer100(i.food), i.grams),
    ]);
    final per = perServing(total, _n);
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('New recipe')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Space.gutter),
          children: [
            TextField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Recipe name'),
            ),
            const SizedBox(height: Space.m),
            TextField(
              controller: _servings,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(labelText: 'Servings'),
            ),
            const SectionTitle('Ingredients'),
            for (var i = 0; i < _items.length; i++)
              PattyRow(
                title: _items[i].food.name,
                subtitle: '${_items[i].grams.round()} g',
                trailing: IconButton(
                  tooltip: 'Remove ${_items[i].food.name}',
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() => _items.removeAt(i)),
                ),
              ),
            TextButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Add ingredient'),
              onPressed: _addIngredient,
            ),
            const SectionTitle('Nutrition'),
            Text('Total: ${oneLine(total)}', style: t.bodyMedium),
            const SizedBox(height: Space.xs),
            Text('Per serving: ${oneLine(per)}', style: t.titleMedium),
            const SizedBox(height: Space.l),
            FilledButton(onPressed: _save, child: const Text('Save recipe')),
          ],
        ),
      ),
    );
  }
}
