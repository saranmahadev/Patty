import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patty/domain/habits.dart';
import 'package:patty/goals/habit_month_view.dart';

import '../support/app_harness.dart';

Future<AppHarness> _open(WidgetTester t) async {
  final h = AppHarness();
  await h.run(t, () async {
    final p = h.deps.planner;
    final a = await p.createHabit(
      name: 'Weigh-in',
      icon: 'scale',
      category: 'weight',
      startDate: '2026-10-20',
    );
    final b = await p.createHabit(
      name: 'Walk',
      icon: 'walk',
      category: 'workout',
      startDate: '2026-10-20',
    );
    for (final d in ['2026-11-19', '2026-11-20', '2026-11-22']) {
      await p.setHabitDay(a, d, HabitState.done);
    }
    await p.setHabitDay(b, '2026-11-20', HabitState.done);
    await p.setHabitDay(b, '2026-11-21', HabitState.skipped);
  });
  await h.pump(t);
  await t.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Habits'),
    ),
  );
  await t.pump(const Duration(milliseconds: 300));
  await h.run(t, () async {});
  await t.ensureVisible(find.byKey(const Key('month-title')));
  await t.pump();
  return h;
}

String _title(WidgetTester t) =>
    t.widget<Text>(find.byKey(const Key('month-title'))).data!;

void main() {
  testWidgets('YEAR-1 the month calendar shows each day and moves by month', (
    t,
  ) async {
    final h = await _open(t);
    expect(_title(t), 'November 2026');
    expect(find.byType(HabitMonthView), findsOneWidget);
    for (final d in ['01', '19', '20', '21', '22']) {
      expect(find.byKey(Key('month-day-2026-11-$d')), findsOneWidget);
    }
    expect(find.byKey(const Key('month-day-2026-11-23')), findsOneWidget);
    // Next is disabled on the current month.
    expect(
      t.widget<IconButton>(find.byKey(const Key('month-next'))).onPressed,
      isNull,
    );
    await t.tap(find.byKey(const Key('month-prev')));
    await t.pump();
    expect(_title(t), 'October 2026');
    expect(find.byKey(const Key('month-day-2026-10-31')), findsOneWidget);
    await t.tap(find.byKey(const Key('month-next')));
    await t.pump();
    expect(_title(t), 'November 2026');
    await h.close(t);
  });

  testWidgets(
    'YEAR-1 days say whether they were done, partly, skipped or not',
    (t) async {
      final sem = t.ensureSemantics();
      final h = await _open(t);
      String label(String d) =>
          t.getSemantics(find.byKey(Key('month-day-2026-11-$d'))).label;
      expect(label('20'), 'Nov 20: all done');
      expect(label('19'), 'Nov 19: partly done');
      expect(label('21'), 'Nov 21: not done');
      expect(label('10'), 'Nov 10: not done');
      await t.tap(find.byKey(const Key('pick-all')));
      sem.dispose();
      await h.close(t);
    },
  );

  testWidgets('YEAR-2 YEAR-3 the grid stays and habits are one scrolling row', (
    t,
  ) async {
    final h = await _open(t);
    expect(find.byKey(const Key('habit-grid')), findsOneWidget);
    expect(find.text('LAST 52 WEEKS'), findsOneWidget);
    final all = t.getSize(find.byKey(const Key('pick-all')));
    expect(all.height, lessThan(64), reason: 'a compact chip, not a bar');
    expect(all.width, lessThan(200));
    await h.close(t);
  });
}
