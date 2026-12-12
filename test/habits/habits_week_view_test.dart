import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patty/domain/habits.dart';

import '../support/app_harness.dart';

Future<void> _openTab(AppHarness h, WidgetTester t) async {
  await h.pump(t);
  await t.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Habits'),
    ),
  );
  await t.pump(const Duration(milliseconds: 300));
  await h.run(t, () async {});
}

String _text(WidgetTester t, String key) =>
    t.widget<Text>(find.byKey(Key(key))).data!;

Future<(AppHarness, String, String)> _two(WidgetTester t) async {
  final h = AppHarness();
  late String a, b;
  await h.run(t, () async {
    final p = h.deps.planner;
    a = await p.createHabit(
      name: 'Morning weigh-in',
      icon: 'scale',
      category: 'weight',
      startDate: '2026-11-01',
    );
    b = await p.createHabit(
      name: 'Walk',
      icon: 'walk',
      category: 'workout',
      startDate: '2026-11-01',
    );
    for (final d in ['2026-11-19', '2026-11-20', '2026-11-21']) {
      await p.setHabitDay(a, d, HabitState.done);
    }
    await p.setHabitDay(b, '2026-11-22', HabitState.done);
  });
  await _openTab(h, t);
  return (h, a, b);
}

void main() {
  testWidgets('HW-1 the top ring says how many are done today', (t) async {
    final (h, _, _) = await _two(t);
    expect(_text(t, 'week-today'), '1 of 2 done today');
    expect(find.textContaining('This week:'), findsOneWidget);
    expect(find.textContaining('% of your plan'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('HW-2 each row shows its count, its streak and its week', (
    t,
  ) async {
    final (h, a, b) = await _two(t);
    expect(_text(t, 'week-count-$a'), '3/7');
    expect(_text(t, 'week-streak-$a'), '3 day streak');
    expect(_text(t, 'week-count-$b'), '1/7');
    expect(_text(t, 'week-streak-$b'), '1 day streak');
    expect(find.byKey(Key('week-dots-$a')), findsOneWidget);
    final sem = t.getSemantics(find.byKey(Key('week-dots-$a')));
    expect(sem.label, contains('3 of 7'));
    await h.close(t);
  });

  testWidgets('HW-4 marking a ring done updates the counts at once', (t) async {
    final (h, a, _) = await _two(t);
    await t.tap(find.byKey(Key('ring-$a')));
    await h.run(t, () async {});
    expect(_text(t, 'week-today'), '2 of 2 done today');
    expect(_text(t, 'week-count-$a'), '4/7');
    expect(_text(t, 'week-streak-$a'), '4 day streak');
    await h.close(t);
  });

  testWidgets('HW-5 the year sits under its own heading in plain words', (
    t,
  ) async {
    final (h, _, _) = await _two(t);
    expect(find.text('Year'), findsOneWidget);
    expect(find.text('Best streak'), findsOneWidget);
    expect(find.text('Days in full'), findsOneWidget);
    expect(find.text('Last 30 days'), findsOneWidget);
    expect(find.text('Longest'), findsNothing);
    expect(find.text('Full days'), findsNothing);
    expect(find.byKey(const Key('habit-grid')), findsOneWidget);
    await h.close(t);
  });

  testWidgets('HW-6 with no habits there is no ring and no week', (t) async {
    final h = AppHarness();
    await _openTab(h, t);
    expect(find.byKey(const Key('week-today')), findsNothing);
    expect(find.text('Year'), findsNothing);
    expect(find.textContaining('A habit is a repeated action'), findsOneWidget);
    await h.close(t);
  });
}
