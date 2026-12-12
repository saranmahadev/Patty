import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/charts.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/calc.dart';
import '../domain/log.dart';
import '../domain/log_type.dart';
import '../progress/signatures.dart';
import '../progress/tracker_scaffold.dart';
import 'add_food_screen.dart';
import 'diary_screen.dart';
import 'food_library_screen.dart';
import 'food_widgets.dart';

/// Nutrition progress: intake trends, plus the diary, library and recipes.
class NutritionScreen extends StatelessWidget {
  const NutritionScreen({super.key, required this.deps});
  final AppDeps deps;

  void _push(BuildContext c, Widget w) =>
      Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => w));

  @override
  Widget build(BuildContext context) => TrackerScaffold(
    deps: deps,
    title: 'Nutrition',
    types: const {LogType.food},
    action: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          FilledButton(
            onPressed: () => _push(context, DiaryScreen(deps: deps)),
            child: const Text("Today's diary"),
          ),
          const SizedBox(width: Space.s),
          OutlinedButton(
            onPressed: () => _push(context, AddFoodScreen(deps: deps)),
            child: const Text('Add food'),
          ),
          const SizedBox(width: Space.s),
          OutlinedButton(
            onPressed: () => _push(context, FoodLibraryScreen(deps: deps)),
            child: const Text('Library'),
          ),
        ],
      ),
    ),
    body: (context, logs, range) {
      final foods = logs.whereType<FoodLog>().toList();
      final byDay = <String, Nutrition>{};
      for (final l in foods) {
        byDay[l.localDay] = (byDay[l.localDay] ?? Nutrition.zero) + l.nutrition;
      }
      final logged = byDay.length;
      Nutrition avg = Nutrition.zero;
      for (final n in byDay.values) {
        avg = avg + n;
      }
      if (logged > 0) avg = avg.scaled(1 / logged);
      final st = deps.settings;
      final days = range.days;
      final near = byDay.values
          .where(
            (n) =>
                n.kcal > 0 &&
                (n.kcal - st.kcalTarget).abs() <= st.kcalTarget * 0.1,
          )
          .length;
      final todayFood = [
        for (final l in foods)
          if (l.localDay == deps.today) l.nutrition,
      ].fold(Nutrition.zero, (a, b) => a + b);
      return [
        NutritionSignature(
          today: todayFood,
          kcalTarget: st.kcalTarget,
          proteinTarget: st.proteinTarget,
        ),
        const SizedBox(height: Space.m),
        StatRow([
          Stat(
            'Avg calories',
            logged == 0 ? '–' : '${avg.kcal.round()}',
            unit: 'kcal',
            sub: 'per logged day',
          ),
          Stat(
            'Avg protein',
            logged == 0 ? '–' : '${avg.protein.round()}',
            unit: 'g',
            sub: 'target ${st.proteinTarget.round()} g',
          ),
          Stat('Days logged', '$logged', sub: 'of ${days.length}'),
          Stat('Near target', '$near', sub: 'within 10% of calories'),
        ]),
        const SectionTitle('Calories per day'),
        if (logged == 0)
          Text(
            'No food logged in this period.',
            style: Theme.of(context).textTheme.bodyMedium,
          )
        else if (days.length <= 31)
          PattyBarChart(
            semanticLabel: 'Calories per day',
            target: st.kcalTarget,
            values: [for (final d in days) byDay[d]?.kcal ?? 0],
            labels: [
              for (final d in days)
                DateFormat('E').format(parseDay(d)).substring(0, 1),
            ],
          )
        else
          PattyLineChart(
            semanticLabel: 'Calories per day',
            target: st.kcalTarget,
            series: [
              ChartSeries([
                for (var i = 0; i < days.length; i++)
                  if (byDay[days[i]] != null)
                    Offset(i.toDouble(), byDay[days[i]]!.kcal),
              ]),
            ],
          ),
        if (logged > 0) ...[
          const SectionTitle('Average day'),
          for (final k in nutrientOrder.skip(1))
            PattyRow(
              title: nutrientLabel(k),
              trailing: Text(
                nutrientText(avg, k),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(top: Space.s),
            child: Text(
              'Average per logged day: ${Calc.mean([for (final n in byDay.values) n.kcal])!.round()} kcal.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ];
    },
  );
}
