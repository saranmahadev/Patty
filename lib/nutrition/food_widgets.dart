import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../data/database.dart';
import '../data/library_repository.dart';
import '../data/seed/foods.dart';
import '../design/tokens.dart';
import '../photos/photo_widgets.dart';
import '../design/widgets.dart';
import '../domain/calc.dart';
import '../domain/log.dart';
import '../domain/log_type.dart';
import '../domain/nutrition.dart';
import '../domain/summary.dart';
import '../domain/workout_stats.dart';

const nutrientOrder = ['kcal', 'protein', 'carbs', 'fat', 'fiber'];

String nutrientLabel(String k) => switch (k) {
  'kcal' => 'Calories',
  'protein' => 'Protein',
  'carbs' => 'Carbs',
  'fat' => 'Fat',
  _ => 'Fiber',
};

double nutrientValue(Nutrition n, String k) => switch (k) {
  'kcal' => n.kcal,
  'protein' => n.protein,
  'carbs' => n.carbs,
  'fat' => n.fat,
  _ => n.fiber,
};

String nutrientText(Nutrition n, String k) => k == 'kcal'
    ? '${n.kcal.round()} kcal'
    : '${nutrientValue(n, k).toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '')} g';

String oneLine(Nutrition n) =>
    '${n.kcal.round()} kcal · P ${n.protein.toStringAsFixed(1)} · C ${n.carbs.toStringAsFixed(1)} · F ${n.fat.toStringAsFixed(1)}';

/// When logging for a past day, put the entry at midday on that day.
DateTime? logTimeFor(AppDeps deps, String day) =>
    day == deps.today ? null : localToUtc(day, 12 * 60, deps.offsetMinutes);

/// Daily totals against targets, for the nutrients the user chose to show.
class MacroSummary extends StatelessWidget {
  const MacroSummary({super.key, required this.total, required this.deps});
  final Nutrition total;
  final AppDeps deps;

  @override
  Widget build(BuildContext context) {
    final st = deps.settings;
    final shown = nutrientOrder.where(st.nutrients.contains).toList();
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final k in shown)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.m),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Eyebrow(nutrientLabel(k))),
                    Text(
                      k == 'kcal'
                          ? '${total.kcal.round()} of ${st.kcalTarget.round()} kcal'
                          : k == 'protein'
                          ? '${total.protein.round()} of ${st.proteinTarget.round()} g'
                          : nutrientText(total, k),
                      style: t.bodyMedium,
                    ),
                  ],
                ),
                if (k == 'kcal' || k == 'protein') ...[
                  const SizedBox(height: Space.xs),
                  Meter(
                    Calc.quantityProgress(
                      nutrientValue(total, k),
                      k == 'kcal' ? st.kcalTarget : st.proteinTarget,
                    ),
                    semanticLabel: nutrientLabel(k),
                  ),
                ],
              ],
            ),
          ),
        Wrap(
          spacing: Space.s,
          children: [
            for (final k in nutrientOrder)
              QuickChip(
                nutrientLabel(k),
                selected: st.nutrients.contains(k),
                onTap: () {
                  final next = Set.of(st.nutrients);
                  next.contains(k) ? next.remove(k) : next.add(k);
                  st.setNutrients(next);
                },
              ),
          ],
        ),
      ],
    );
  }
}

/// Searchable list of foods: recents and favourites first when empty.
class FoodPicker extends StatefulWidget {
  const FoodPicker({
    super.key,
    required this.library,
    required this.onPick,
    this.trailing,
  });
  final LibraryRepository library;
  final void Function(FoodRow food) onPick;
  final Widget Function(FoodRow food)? trailing;
  @override
  State<FoodPicker> createState() => _FoodPickerState();
}

class _FoodPickerState extends State<FoodPicker> {
  String _q = '';
  String? _cat;
  bool _fav = false;

  @override
  Widget build(BuildContext context) {
    final lib = widget.library;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.gutter,
            Space.s,
            Space.gutter,
            Space.s,
          ),
          child: TextField(
            decoration: const InputDecoration(
              labelText: 'Search foods',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => setState(() => _q = v),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
          child: Row(
            children: [
              QuickChip(
                'All',
                selected: _cat == null && !_fav,
                onTap: () => setState(() {
                  _cat = null;
                  _fav = false;
                }),
              ),
              const SizedBox(width: Space.s),
              QuickChip(
                'Favourites',
                selected: _fav,
                onTap: () => setState(() {
                  _fav = true;
                  _cat = null;
                }),
              ),
              for (final c in foodCategories) ...[
                const SizedBox(width: Space.s),
                QuickChip(
                  c,
                  selected: _cat == c,
                  onTap: () => setState(() {
                    _cat = c;
                    _fav = false;
                  }),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<FoodRow>>(
            stream: lib.watchFoods(
              query: _q,
              category: _cat,
              favouritesOnly: _fav,
            ),
            builder: (context, snap) {
              final foods = snap.data ?? const <FoodRow>[];
              return StreamBuilder<List<FoodRow>>(
                stream: lib.watchFoods(recentOnly: true, limit: 6),
                builder: (context, rs) {
                  final recents = (_q.isEmpty && _cat == null && !_fav)
                      ? (rs.data ?? const <FoodRow>[])
                      : const <FoodRow>[];
                  return ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.gutter,
                    ),
                    children: [
                      if (recents.isNotEmpty) ...[
                        const SectionTitle('Recently used'),
                        for (final f in recents) _row(f),
                        const SectionTitle('All foods'),
                      ],
                      if (foods.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(Space.l),
                          child: Text(
                            'No foods found.',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                      for (final f in foods) _row(f),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _row(FoodRow f) => PattyRow(
    title: f.name,
    subtitle:
        '${f.kcal.round()} kcal per 100 g · ${f.category}${f.custom ? ' · yours' : ''}',
    trailing:
        widget.trailing?.call(f) ??
        (f.favourite
            ? Icon(Icons.star, color: context.tokens.primary, size: 18)
            : null),
    onTap: () => widget.onPick(f),
  );
}

/// Unit choices for a food: grams, plus its typical serving when known.
Future<void> showLogFoodSheet(
  BuildContext context,
  AppDeps deps,
  FoodRow food, {
  required MealType meal,
  required String day,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.tokens.ground,
    builder: (sheet) => Padding(
      padding: EdgeInsets.fromLTRB(
        Space.gutter,
        Space.l,
        Space.gutter,
        Space.l + MediaQuery.of(sheet).viewInsets.bottom,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          child: _LogFood(deps: deps, food: food, meal: meal, day: day),
        ),
      ),
    ),
  );
}

class _LogFood extends StatefulWidget {
  const _LogFood({
    required this.deps,
    required this.food,
    required this.meal,
    required this.day,
  });
  final AppDeps deps;
  final FoodRow food;
  final MealType meal;
  final String day;
  @override
  State<_LogFood> createState() => _LogFoodState();
}

class _LogFoodState extends State<_LogFood> {
  late MealType _meal = widget.meal;
  late bool _perServing = widget.food.servingLabel != null;
  late final _qty = TextEditingController(
    text: _perServing ? '1' : '${widget.food.servingG.round()}',
  );
  final _photos = PhotoController();

  @override
  void dispose() {
    _qty.dispose();
    _photos.dispose();
    super.dispose();
  }

  double get _grams {
    final q = double.tryParse(_qty.text.trim().replaceAll(',', '.')) ?? 0;
    return _perServing ? q * widget.food.servingG : q;
  }

  Future<void> _log() async {
    if (_grams <= 0) return;
    final n = scalePer100(foodPer100(widget.food), _grams);
    final id = await widget.deps.repo.createFood(
      meal: _meal,
      name: widget.food.name,
      grams: _grams,
      nutrition: n,
      foodId: widget.food.id,
      at: logTimeFor(widget.deps, widget.day),
    );
    await _photos.attachTo(widget.deps.photos, id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.food;
    final n = scalePer100(foodPer100(f), _grams);
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(f.name, style: t.titleLarge)),
            IconButton(
              tooltip: f.favourite
                  ? 'Remove from favourites'
                  : 'Add to favourites',
              icon: Icon(f.favourite ? Icons.star : Icons.star_border),
              onPressed: () async {
                await widget.deps.library.setFoodFavourite(f.id, !f.favourite);
                if (context.mounted) Navigator.pop(context);
              },
            ),
          ],
        ),
        const SizedBox(height: Space.s),
        Wrap(
          spacing: Space.s,
          runSpacing: Space.s,
          children: [
            QuickChip(
              'Grams',
              selected: !_perServing,
              onTap: () => setState(() {
                _perServing = false;
                _qty.text = '${f.servingG.round()}';
              }),
            ),
            if (f.servingLabel != null)
              QuickChip(
                '${f.servingLabel} (${f.servingG.round()} g)',
                selected: _perServing,
                onTap: () => setState(() {
                  _perServing = true;
                  _qty.text = '1';
                }),
              ),
          ],
        ),
        const SizedBox(height: Space.s),
        TextField(
          controller: _qty,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: _perServing ? 'Servings' : 'Amount (g)',
          ),
        ),
        const SizedBox(height: Space.m),
        BigNumber('${n.kcal.round()}', unit: 'kcal', small: true),
        Text(oneLine(n), style: t.bodySmall),
        const SizedBox(height: Space.m),
        Wrap(
          spacing: Space.s,
          runSpacing: Space.s,
          children: [
            for (final m in MealType.values)
              QuickChip(
                mealLabel(m),
                selected: _meal == m,
                onTap: () => setState(() => _meal = m),
              ),
          ],
        ),
        const SizedBox(height: Space.m),
        PhotoField(deps: widget.deps, controller: _photos),
        const SizedBox(height: Space.m),
        FilledButton(onPressed: _log, child: const Text('Log')),
      ],
    );
  }
}
