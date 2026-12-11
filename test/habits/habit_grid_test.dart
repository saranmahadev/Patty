import 'package:flutter_test/flutter_test.dart';
import 'package:patty/domain/habit_grid.dart';
import 'package:patty/domain/habits.dart';

const today = '2026-11-22'; // a Sunday

Habit habit(String id, {String start = '2026-01-01', int perWeek = 7}) => Habit(
  id: id,
  name: id,
  icon: 'check',
  category: 'x',
  startDate: start,
  timesPerWeek: perWeek,
);

GridCell cell(HabitGrid g, String day) =>
    g.weeks.expand((w) => w).firstWhere((c) => c.day == day);

void main() {
  group('layout', () {
    test('GRID-1 52 weeks, Monday first, ending with the current week', () {
      final g = buildGrid(habits: [habit('a')], days: const {}, today: today);
      expect(g.weeks, hasLength(52));
      expect(g.weeks.every((w) => w.length == 7), isTrue);
      expect(g.weeks.last.first.day, '2026-11-16');
      expect(g.weeks.last.last.day, '2026-11-22');
      expect(g.weeks.first.first.day, '2025-11-24');
    });

    test('GRID-1 days after today and before a habit starts are empty', () {
      final g = buildGrid(
        habits: [habit('a', start: '2026-11-10')],
        days: const {},
        today: '2026-11-18',
      );
      expect(cell(g, '2026-11-19').kind, CellKind.none);
      expect(cell(g, '2026-11-09').kind, CellKind.none);
      expect(cell(g, '2026-11-10').kind, CellKind.level);
      expect(cell(g, '2026-11-10').level, 0);
      expect(cell(g, '2026-11-18').isToday, isTrue);
    });
  });

  group('all habits', () {
    final hs = [habit('a'), habit('b'), habit('c'), habit('d')];
    Map<String, Map<String, HabitState>> done(
      int n, [
      String d = '2026-11-20',
    ]) => {
      for (var i = 0; i < n; i++) hs[i].id: {d: HabitState.done},
    };

    test('GRID-2 the level is the share of scheduled habits done', () {
      for (final (n, level) in [(0, 0), (1, 1), (2, 2), (3, 3), (4, 4)]) {
        final g = buildGrid(habits: hs, days: done(n), today: today);
        expect(cell(g, '2026-11-20').level, level, reason: '$n of 4');
      }
    });

    test('GRID-2 under 40 percent is 1, under 70 is 2, under 100 is 3', () {
      final five = [for (final i in 'abcde'.split('')) habit(i)];
      Map<String, Map<String, HabitState>> d(int n) => {
        for (var i = 0; i < n; i++) five[i].id: {'2026-11-20': HabitState.done},
      };
      expect(
        cell(
          buildGrid(habits: five, days: d(2), today: today),
          '2026-11-20',
        ).level,
        1,
      ); // 40% is not under 40
      expect(
        cell(
          buildGrid(habits: five, days: d(1), today: today),
          '2026-11-20',
        ).level,
        1,
      );
      expect(
        cell(
          buildGrid(habits: five, days: d(3), today: today),
          '2026-11-20',
        ).level,
        2,
      );
      expect(
        cell(
          buildGrid(habits: five, days: d(4), today: today),
          '2026-11-20',
        ).level,
        3,
      );
    });

    test(
      'GRID-2 skipped habits leave the day, all skipped is a skipped cell',
      () {
        final days = {
          'a': {'2026-11-20': HabitState.done},
          'b': {'2026-11-20': HabitState.skipped},
          'c': {'2026-11-20': HabitState.skipped},
          'd': {'2026-11-20': HabitState.skipped},
        };
        final g = buildGrid(habits: hs, days: days, today: today);
        expect(cell(g, '2026-11-20').level, 4, reason: '1 of 1 scheduled');
        final all = {
          for (final h in hs) h.id: {'2026-11-21': HabitState.skipped},
        };
        final s = cell(
          buildGrid(habits: hs, days: all, today: today),
          '2026-11-21',
        );
        expect(s.kind, CellKind.skipped);
      },
    );

    test(
      'GRID-3 a weekly habit counts only on days it was done or skipped',
      () {
        final hs2 = [habit('daily'), habit('weekly', perWeek: 3)];
        final g = buildGrid(
          habits: hs2,
          days: {
            'daily': {'2026-11-20': HabitState.done},
          },
          today: today,
        );
        expect(cell(g, '2026-11-20').level, 4, reason: 'weekly not scheduled');
        final g2 = buildGrid(
          habits: hs2,
          days: {
            'daily': {'2026-11-20': HabitState.done},
            'weekly': {'2026-11-20': HabitState.done},
          },
          today: today,
        );
        expect(cell(g2, '2026-11-20').level, 4);
        final g3 = buildGrid(
          habits: hs2,
          days: {
            'weekly': {'2026-11-21': HabitState.done},
          },
          today: today,
        );
        expect(cell(g3, '2026-11-21').level, 2, reason: '1 of 2');
      },
    );

    test('archived habits are left out', () {
      final arch = Habit(
        id: 'z',
        name: 'z',
        icon: 'check',
        category: 'x',
        startDate: '2026-01-01',
        archived: true,
      );
      final g = buildGrid(
        habits: [habit('a'), arch],
        days: {
          'a': {'2026-11-20': HabitState.done},
        },
        today: today,
      );
      expect(cell(g, '2026-11-20').level, 4);
    });
  });

  group('one habit', () {
    test('GRID-4 done is level 4, skipped is skipped, the rest is missed', () {
      final g = buildGrid(
        habits: [habit('a')],
        days: {
          'a': {
            '2026-11-20': HabitState.done,
            '2026-11-21': HabitState.skipped,
          },
        },
        today: today,
        selected: 'a',
      );
      expect(cell(g, '2026-11-20').level, 4);
      expect(cell(g, '2026-11-21').kind, CellKind.skipped);
      expect(cell(g, '2026-11-19').kind, CellKind.level);
      expect(cell(g, '2026-11-19').level, 0);
    });

    test('GRID-4 other habits are ignored when one is selected', () {
      final g = buildGrid(
        habits: [habit('a'), habit('b')],
        days: {
          'b': {'2026-11-20': HabitState.done},
        },
        today: today,
        selected: 'a',
      );
      expect(cell(g, '2026-11-20').level, 0);
    });
  });

  group('stats', () {
    test(
      'GRID-5 All: a kept day is 70 percent or more, an open today waits',
      () {
        final hs = [habit('a'), habit('b')];
        final days = {
          for (final h in hs)
            h.id: {
              '2026-11-19': HabitState.done,
              '2026-11-20': HabitState.done,
              '2026-11-21': HabitState.done,
            },
        };
        final s = gridStats(habits: hs, days: days, today: today);
        expect(s.current, 3, reason: 'today is open, so it is not counted');
        expect(s.longest, 3);
        expect(s.fullDays, 3);
      },
    );

    test('GRID-5 All: a skipped day does not break the streak', () {
      final hs = [habit('a')];
      final s = gridStats(
        habits: hs,
        days: {
          'a': {
            '2026-11-19': HabitState.done,
            '2026-11-20': HabitState.skipped,
            '2026-11-21': HabitState.done,
            '2026-11-22': HabitState.done,
          },
        },
        today: today,
      );
      expect(s.current, 4);
    });

    test('GRID-5 All: a missed day breaks it but the longest is kept', () {
      final hs = [habit('a')];
      final s = gridStats(
        habits: hs,
        days: {
          'a': {
            '2026-11-15': HabitState.done,
            '2026-11-16': HabitState.done,
            '2026-11-17': HabitState.done,
            '2026-11-18': HabitState.done,
            '2026-11-21': HabitState.done,
          },
        },
        today: today,
      );
      expect(s.current, 1);
      expect(s.longest, 4);
    });

    test('GRID-5 one habit uses its own streak and totals', () {
      final h = habit('a');
      final days = {
        '2026-11-20': HabitState.done,
        '2026-11-21': HabitState.done,
      };
      final s = gridStats(
        habits: [h],
        days: {'a': days},
        today: today,
        selected: 'a',
      );
      final own = habitStats(h, days, today);
      expect(
        [s.current, s.longest, s.fullDays],
        [own.current, own.longest, own.totalDone],
      );
    });

    test('GRID-5 the last-30-days rate counts kept days', () {
      final h = habit('a', start: '2026-11-13');
      final s = gridStats(
        habits: [h],
        days: {
          'a': {
            '2026-11-13': HabitState.done,
            '2026-11-14': HabitState.done,
            '2026-11-15': HabitState.done,
            '2026-11-16': HabitState.done,
            '2026-11-17': HabitState.done,
          },
        },
        today: today,
      );
      // 13th to 21st is 9 elapsed days (today is open), 5 kept.
      expect(s.rate, closeTo(5 / 9, 1e-9));
    });

    test('GRID-6 with no habits there are no numbers', () {
      final s = gridStats(habits: const [], days: const {}, today: today);
      expect([s.current, s.longest, s.fullDays, s.rate], [0, 0, 0, 0]);
      final g = buildGrid(habits: const [], days: const {}, today: today);
      expect(
        g.weeks.expand((w) => w).every((c) => c.kind == CellKind.none),
        isTrue,
      );
    });
  });

  test('GRID-7 the spoken summary names the view and the figures', () {
    final hs = [habit('a')];
    final s = gridStats(
      habits: hs,
      days: {
        'a': {'2026-11-21': HabitState.done},
      },
      today: today,
    );
    final text = gridSummary(name: 'Every habit', stats: s);
    expect(text, contains('Every habit'));
    expect(text, contains('1 day streak'));
  });
}
