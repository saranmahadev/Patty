import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/log.dart';
import '../domain/log_type.dart';
import '../domain/nutrition.dart';
import '../domain/range.dart';
import '../domain/summary.dart';
import '../photos/photo_service.dart';
import '../photos/photo_widgets.dart';
import '../today/log_actions.dart';
import 'add_food_screen.dart';
import 'food_widgets.dart';

/// The daily nutrition diary: totals against targets and meals.
class DiaryScreen extends StatefulWidget {
  const DiaryScreen({super.key, required this.deps, this.day});
  final AppDeps deps;
  final String? day;
  @override
  State<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends State<DiaryScreen> {
  late String _day = widget.day ?? widget.deps.today;

  Future<void> _repeat(MealType meal) async {
    final deps = widget.deps;
    final past = await deps.repo.between(
      addDays(_day, -30),
      addDays(_day, -1),
      types: {LogType.food},
    );
    final days =
        past
            .whereType<FoodLog>()
            .where((l) => l.meal == meal)
            .map((l) => l.localDay)
            .toList()
          ..sort();
    if (!mounted) return;
    if (days.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'No earlier ${mealLabel(meal).toLowerCase()} to repeat',
          ),
        ),
      );
      return;
    }
    await deps.repo.repeatMeal(days.last, meal, at: logTimeFor(deps, _day));
  }

  @override
  Widget build(BuildContext context) {
    final deps = widget.deps;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _day == deps.today
              ? 'Today'
              : DateFormat('EEE d MMM').format(parseDay(_day)),
        ),
        actions: [
          IconButton(
            tooltip: 'Previous day',
            icon: const Icon(Icons.chevron_left),
            onPressed: () => setState(() => _day = addDays(_day, -1)),
          ),
          IconButton(
            tooltip: 'Next day',
            icon: const Icon(Icons.chevron_right),
            onPressed: _day == deps.today
                ? null
                : () => setState(() => _day = addDays(_day, 1)),
          ),
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: deps.settings,
          builder: (context, _) => StreamBuilder<List<Attachment>>(
            stream: deps.photos.watchByDay(_day),
            builder: (context, photoSnap) => StreamBuilder<List<Log>>(
              stream: deps.repo.watchDay(_day, types: {LogType.food}),
              builder: (context, snap) {
                final byLog = <String, Attachment>{
                  for (final a
                      in (photoSnap.data ?? const <Attachment>[]).reversed)
                    a.logId: a,
                };
                final foods = (snap.data ?? const <Log>[])
                    .whereType<FoodLog>()
                    .toList();
                final total = foods.fold(
                  Nutrition.zero,
                  (a, l) => a + l.nutrition,
                );
                return ListView(
                  padding: const EdgeInsets.fromLTRB(
                    Space.gutter,
                    Space.s,
                    Space.gutter,
                    Space.xxl,
                  ),
                  children: [
                    MacroSummary(total: total, deps: deps),
                    for (final m in MealType.values) ...[
                      SectionTitle(
                        mealLabel(m),
                        trailing: Text(
                          '${mealTotal(foods, m).kcal.round()} kcal',
                          style: t.bodySmall,
                        ),
                      ),
                      for (final l in foods.where((f) => f.meal == m))
                        PattyRow(
                          leading: byLog[l.id] == null
                              ? null
                              : PhotoThumb(
                                  key: Key('meal-photo-${l.id}'),
                                  deps: deps,
                                  attachment: byLog[l.id]!,
                                  size: 44,
                                  label: 'Photo of ${l.name}',
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => PhotoViewerScreen(
                                        deps: deps,
                                        attachment: byLog[l.id]!,
                                        caption: l.name,
                                      ),
                                    ),
                                  ),
                                ),
                          title: l.name,
                          subtitle:
                              '${l.grams.round()} g · ${l.nutrition.kcal.round()} kcal',
                          onTap: () => openLogActions(context, deps, l),
                        ),
                      Row(
                        children: [
                          TextButton.icon(
                            icon: const Icon(Icons.add),
                            label: const Text('Add'),
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => AddFoodScreen(
                                  deps: deps,
                                  meal: m,
                                  day: _day,
                                ),
                              ),
                            ),
                          ),
                          if (foods.every((f) => f.meal != m))
                            TextButton.icon(
                              icon: const Icon(Icons.replay),
                              label: const Text('Repeat previous'),
                              onPressed: () => _repeat(m),
                            ),
                        ],
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
