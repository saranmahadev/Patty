import 'package:flutter_test/flutter_test.dart';
import 'package:patty/domain/habit_week.dart';
import 'package:patty/domain/habits.dart';

// 2026-11-22 is a Sunday; the week is Mon 16 to Sun 22.
const today = '2026-11-22';

Habit daily(String id, {String start = '2026-11-01'}) => Habit(
  id: id,
  name: id,
  icon: 'check',
  category: 'x',
  startDate: start,
);

Habit weekly(String id, int n) => Habit(
  id: id,
  name: id,
  icon: 'check',
  category: 'x',
  startDate: '2026-11-01',
  timesPerWeek: n,
);

void main() {
  test('HW-2 the seven dots read done, skipped, missed, today and future', () {
    final w = weekSummary(
      habits: [daily('a')],
      days: {
        'a': {
          '2026-11-16': HabitState.done,
          '2026-11-18': HabitState.skipped,
          '2026-11-19': HabitState.done,
        },
      },
      today: '2026-11-20',
    );
    expect(w.habits.single.dots, [
      DotKind.done,
      DotKind.missed,
      DotKind.skipped,
      DotKind.done,
      DotKind.today,
      DotKind.future,
      DotKind.future,
    ]);
  });

  test('HW-2 a done or skipped today shows that, not the open dot', () {
    DotKind todayDot(HabitState s) =>
        weekSummary(
          habits: [daily('a')],
          days: {
            'a': {today: s},
          },
          today: today,
        ).habits.single.dots[6];
    expect(todayDot(HabitState.done), DotKind.done);
    expect(todayDot(HabitState.skipped), DotKind.skipped);
  });

  test('HW-2 days before the habit began are faint, not missed', () {
    final w = weekSummary(
      habits: [daily('a', start: '2026-11-19')],
      days: const {},
      today: today,
    );
    expect(w.habits.single.dots.take(3), everyElement(DotKind.future));
    expect(w.habits.single.dots[3], DotKind.missed);
  });

  test('HW-3 a daily plan is the days since it began minus skipped days', () {
    final w = weekSummary(
      habits: [daily('a')],
      days: {
        'a': {
          '2026-11-16': HabitState.done,
          '2026-11-17': HabitState.done,
          '2026-11-18': HabitState.skipped,
        },
      },
      today: today,
    );
    expect(w.habits.single.planned, 6);
    expect(w.habits.single.done, 2);
  });

  test('HW-3 a habit that began mid-week plans only from its start', () {
    final w = weekSummary(
      habits: [daily('a', start: '2026-11-20')],
      days: const {},
      today: today,
    );
    expect(w.habits.single.planned, 3);
  });

  test('HW-3 a weekly habit plans its times a week and caps what is done', () {
    final w = weekSummary(
      habits: [weekly('w', 2)],
      days: {
        'w': {
          '2026-11-16': HabitState.done,
          '2026-11-17': HabitState.done,
          '2026-11-18': HabitState.done,
        },
      },
      today: today,
    );
    expect(w.habits.single.planned, 2);
    expect(w.habits.single.done, 2);
  });

  test('HW-3 the week percentage is done over planned across habits', () {
    final w = weekSummary(
      habits: [daily('a'), weekly('w', 4)],
      days: {
        'a': {
          for (final d in ['16', '17', '18', '19', '20', '21'])
            '2026-11-$d': HabitState.done,
        },
        'w': {'2026-11-16': HabitState.done, '2026-11-18': HabitState.done},
      },
      today: today,
    );
    expect(w.planned, 11);
    expect(w.done, 8);
    expect(w.toGo, 3);
    expect(w.percent, 73);
  });

  test('HW-1 today counts done over due and leaves skipped habits out', () {
    final w = weekSummary(
      habits: [daily('a'), daily('b'), daily('c'), daily('d')],
      days: {
        'a': {today: HabitState.done},
        'b': {today: HabitState.skipped},
        'c': {today: HabitState.done},
      },
      today: today,
    );
    expect(w.doneToday, 2);
    expect(w.dueToday, 3);
  });

  test('HW-3 archived habits and habits starting next week are left out', () {
    final w = weekSummary(
      habits: [
        daily('a'),
        const Habit(
          id: 'old',
          name: 'old',
          icon: 'x',
          category: 'x',
          startDate: '2026-01-01',
          archived: true,
        ),
        daily('later', start: '2026-11-30'),
      ],
      days: const {},
      today: today,
    );
    expect(w.habits.map((h) => h.habit.id), ['a']);
  });

  test('HW-1 with nothing planned the percentage is 0, not a division', () {
    final w = weekSummary(habits: const [], days: const {}, today: today);
    expect(w.percent, 0);
    expect(w.toGo, 0);
  });

  test('HW-2 the streak comes from the habit stats', () {
    final w = weekSummary(
      habits: [daily('a')],
      days: {
        'a': {
          for (final d in ['20', '21', '22']) '2026-11-$d': HabitState.done,
        },
      },
      today: today,
    );
    expect(w.habits.single.streak, 3);
  });
}
