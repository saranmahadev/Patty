import 'package:flutter_test/flutter_test.dart';
import 'package:patty/domain/habits.dart';

Habit habit({int perWeek = 7, String start = '2026-11-01'}) => Habit(
  id: 'h',
  name: 'Walk',
  icon: 'walk',
  category: 'workout',
  startDate: start,
  timesPerWeek: perWeek,
);

Map<String, HabitState> done(List<String> days) => {
  for (final d in days) d: HabitState.done,
};

void main() {
  const today = '2026-11-22'; // Sunday

  test('HAB-3 daily streak counts consecutive days', () {
    final s = habitStats(
      habit(),
      done(['2026-11-20', '2026-11-21', today]),
      today,
    );
    expect(s.current, 3);
    expect(s.unit, 'days');
  });

  test('HAB-3 today unfinished does not break the streak', () {
    final s = habitStats(habit(), done(['2026-11-20', '2026-11-21']), today);
    expect(s.current, 2);
  });

  test('HAB-2 a skipped day neither extends nor breaks', () {
    final days = {
      ...done(['2026-11-19', '2026-11-21', today]),
      '2026-11-20': HabitState.skipped,
    };
    final s = habitStats(habit(), days, today);
    expect(s.current, 3);
  });

  test('HAB-5 longest and total survive a break', () {
    final s = habitStats(
      habit(),
      done(['2026-11-05', '2026-11-06', '2026-11-07', '2026-11-08', today]),
      today,
    );
    expect(s.longest, 4);
    expect(s.current, 1);
    expect(s.totalDone, 5);
  });

  test('HAB-6 weekly rate ignores skipped days', () {
    // Monday 16th .. Sunday 22nd = 7 days; 3 done, 1 skipped -> 3 / 6.
    final days = {
      ...done(['2026-11-16', '2026-11-17', '2026-11-18']),
      '2026-11-19': HabitState.skipped,
    };
    final s = habitStats(habit(), days, today);
    expect(s.weekRate, closeTo(0.5, 1e-9));
  });

  test('HAB-6 monthly consistency only counts days since the start', () {
    final s = habitStats(
      habit(start: '2026-11-19'),
      done(['2026-11-19', '2026-11-20']),
      today,
    );
    // 4 days since the start, 2 done.
    expect(s.monthRate, closeTo(0.5, 1e-9));
  });

  test('HAB-4 weekly habit streaks in weeks that reached N', () {
    final h = habit(perWeek: 2);
    final days = done([
      '2026-11-02', '2026-11-04', // week of 2nd: 2
      '2026-11-09', '2026-11-11', // week of 9th: 2
      '2026-11-16', // this week: 1, unfinished
    ]);
    final s = habitStats(h, days, today);
    expect(s.unit, 'weeks');
    expect(s.current, 2);
    expect(s.weekRate, 0.5);
  });

  test('HAB-4 a missed past week breaks the weekly streak', () {
    final h = habit(perWeek: 2);
    final days = done([
      '2026-11-02', '2026-11-04',
      '2026-11-09', // only 1
      '2026-11-16', '2026-11-18',
    ]);
    final s = habitStats(h, days, today);
    expect(s.current, 1);
    expect(s.longest, 1);
  });

  test('HAB-7 calendar cells', () {
    final h = habit(start: '2026-11-10');
    expect(cellFor(h, '2026-11-05', today, null), CalendarCell.beforeStart);
    expect(cellFor(h, '2026-11-12', today, HabitState.done), CalendarCell.done);
    expect(
      cellFor(h, '2026-11-13', today, HabitState.skipped),
      CalendarCell.skipped,
    );
    expect(cellFor(h, '2026-11-14', today, null), CalendarCell.missed);
    expect(cellFor(h, today, today, null), CalendarCell.pending);
    expect(cellFor(h, '2026-11-25', today, null), CalendarCell.pending);
  });
}
