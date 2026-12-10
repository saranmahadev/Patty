import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../domain/log.dart';

/// Add a custom food. Values are per 100 g.
class CustomFoodScreen extends StatefulWidget {
  const CustomFoodScreen({super.key, required this.deps});
  final AppDeps deps;
  @override
  State<CustomFoodScreen> createState() => _CustomFoodScreenState();
}

class _CustomFoodScreenState extends State<CustomFoodScreen> {
  final _c = {
    for (final k in [
      'name',
      'kcal',
      'protein',
      'carbs',
      'fat',
      'fiber',
      'serving',
    ])
      k: TextEditingController(),
  };

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  double _n(String k) =>
      double.tryParse(_c[k]!.text.trim().replaceAll(',', '.')) ?? 0;

  Future<void> _save() async {
    if (_c['name']!.text.trim().isEmpty || _n('kcal') <= 0) return;
    await widget.deps.library.createFood(
      name: _c['name']!.text,
      per100: Nutrition(
        kcal: _n('kcal'),
        protein: _n('protein'),
        carbs: _n('carbs'),
        fat: _n('fat'),
        fiber: _n('fiber'),
      ),
      servingG: _n('serving') > 0 ? _n('serving') : 100,
      servingLabel: _n('serving') > 0 ? '1 serving' : null,
    );
    if (mounted) Navigator.pop(context);
  }

  Widget _f(String k, String label, {bool text = false}) => Padding(
    padding: const EdgeInsets.only(bottom: Space.m),
    child: TextField(
      controller: _c[k],
      keyboardType: text
          ? TextInputType.text
          : const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Custom food')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(Space.gutter),
        children: [
          _f('name', 'Name', text: true),
          _f('kcal', 'Calories per 100 g'),
          _f('protein', 'Protein per 100 g (g)'),
          _f('carbs', 'Carbohydrates per 100 g (g)'),
          _f('fat', 'Fat per 100 g (g)'),
          _f('fiber', 'Fibre per 100 g (g)'),
          _f('serving', 'Typical serving (g, optional)'),
          FilledButton(onPressed: _save, child: const Text('Save food')),
        ],
      ),
    ),
  );
}
