import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../domain/log.dart';

/// Edit a food entry's quantity; nutrition rescales with it.
Future<void> editFood(BuildContext context, AppDeps deps, Log l) async {
  final food = l as FoodLog;
  final c = TextEditingController(text: '${food.grams.round()}');
  final g = await showDialog<double>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(food.name),
      content: TextField(
        controller: c,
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
            double.tryParse(c.text.trim().replaceAll(',', '.')),
          ),
          child: const Text('Save'),
        ),
      ],
    ),
  );
  // Not disposed here: the dialog is still animating out and uses it.
  if (g != null && g > 0) await deps.repo.updateFoodGrams(food.id, g);
}
