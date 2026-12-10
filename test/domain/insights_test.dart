import 'package:flutter_test/flutter_test.dart';
import 'package:patty/domain/insights.dart';
import 'package:patty/domain/log.dart';
import 'package:patty/domain/log_type.dart';
import 'package:patty/domain/range.dart';

int _n = 0;
DateTime _at(String day, [int h = 8]) {
  final d = parseDay(day);
  return DateTime.utc(d.year, d.month, d.day, h);
}

MoodLog mood(String day, int level) => MoodLog(
  id: 'm${++_n}',
  createdAt: _at(day, 20),
  tzOffsetMinutes: 0,
  level: level,
);
SleepLog sleep(String day, int hours) => SleepLog(
  id: 's${++_n}',
  createdAt: _at(day, 7),
  tzOffsetMinutes: 0,
  bedMinutes: (7 * 60 - hours * 60) % 1440,
  wakeMinutes: 7 * 60,
);
WorkoutLog run(String day) => WorkoutLog(
  id: 'r${++_n}',
  createdAt: _at(day, 12),
  tzOffsetMinutes: 0,
  kind: WorkoutKind.running,
  durationMin: 30,
);
FoodLog food(String day, double kcal) => FoodLog(
  id: 'f${++_n}',
  createdAt: _at(day, 12),
  tzOffsetMinutes: 0,
  meal: MealType.lunch,
  name: 'x',
  grams: 100,
  nutrition: Nutrition(kcal: kcal),
);
WeightLog weight(String day, double kg) => WeightLog(
  id: 'w${++_n}',
  createdAt: _at(day, 7),
  tzOffsetMinutes: 0,
  kg: kg,
);

String d(int i) => addDays('2026-11-01', i);

Insight pick(List<Insight> l, InsightId id) => l.firstWhere((i) => i.id == id);

void main() {
  final range = DayRange('2026-11-01', '2026-11-30');

  test('INS-1 more sleep with higher mood reads as a positive pattern', () {
    final logs = <Log>[
      for (var i = 0; i < 10; i++) ...[
        sleep(d(i), 5 + i % 4),
        mood(d(i), 2 + i % 4),
      ],
    ];
    final i = pick(
      buildInsights(logs, range, kcalTarget: 1800),
      InsightId.sleepMood,
    );
    expect(i.ready, isTrue);
    expect(i.text, contains('mood tended to be higher'));
    expect(i.text, contains('10 days'));
  });

  test('INS-1 and INS-7 not enough paired days gives a need, no number', () {
    final logs = <Log>[
      for (var i = 0; i < 3; i++) ...[sleep(d(i), 7), mood(d(i), 3)],
    ];
    final i = pick(
      buildInsights(logs, range, kcalTarget: 1800),
      InsightId.sleepMood,
    );
    expect(i.ready, isFalse);
    expect(i.text, contains('7 days'));
    expect(i.text, contains('3 so far'));
    expect(i.text, isNot(contains('r =')));
  });

  test('INS-2 mood on workout days against other days', () {
    final logs = <Log>[
      for (var i = 0; i < 6; i++) ...[
        if (i.isEven) run(d(i)),
        mood(d(i), i.isEven ? 5 : 3),
      ],
    ];
    final i = pick(
      buildInsights(logs, range, kcalTarget: 1800),
      InsightId.workoutMood,
    );
    expect(i.ready, isTrue);
    expect(i.text, contains('5.0 on workout days'));
    expect(i.text, contains('3.0 on other days'));
  });

  test('INS-2 needs three days of each', () {
    final logs = <Log>[run(d(0)), mood(d(0), 4), mood(d(1), 3)];
    final i = pick(
      buildInsights(logs, range, kcalTarget: 1800),
      InsightId.workoutMood,
    );
    expect(i.ready, isFalse);
  });

  test('INS-3 bedtime spread across nights', () {
    final bedtimes = [22 * 60, 23 * 60, 22 * 60, 23 * 60, 22 * 60, 23 * 60];
    final logs = <Log>[
      for (var k = 0; k < bedtimes.length; k++)
        SleepLog(
          id: 'b$k',
          createdAt: _at(d(k), 7),
          tzOffsetMinutes: 0,
          bedMinutes: bedtimes[k],
          wakeMinutes: 7 * 60,
        ),
    ];
    final i = pick(
      buildInsights(logs, range, kcalTarget: 1800),
      InsightId.sleepConsistency,
    );
    expect(i.ready, isTrue);
    expect(i.text, contains('30 minutes'));
    expect(i.text, contains('6 nights'));
  });

  test('INS-4 days within 10 percent of the calorie target', () {
    final logs = <Log>[
      food(d(0), 1800),
      food(d(1), 1700),
      food(d(2), 2300),
      food(d(3), 1000),
      food(d(4), 1850),
      food(d(5), 1790),
    ];
    final i = pick(
      buildInsights(logs, range, kcalTarget: 1800),
      InsightId.nutritionConsistency,
    );
    expect(i.ready, isTrue);
    expect(i.text, contains('4 of 6'));
    expect(i.text, contains('1,800 kcal'));
  });

  test('INS-5 weekly weight change against sessions', () {
    // Weeks starting Mon 2 Nov: 2, 9, 16, 23, 30.
    final sessions = [0, 1, 2, 3, 4];
    final logs = <Log>[
      for (var w = 0; w < 5; w++) ...[
        weight(addDays('2026-11-02', w * 7 + 1), 90 - w * 0.5 * w),
        for (var s = 0; s < sessions[w]; s++)
          run(addDays('2026-11-02', w * 7 + s)),
      ],
    ];
    final i = pick(
      buildInsights(
        logs,
        DayRange('2026-11-02', '2026-12-06'),
        kcalTarget: 1800,
      ),
      InsightId.weightActivity,
    );
    expect(i.ready, isTrue);
    expect(i.text, contains('weeks'));
  });

  test('INS-6 wording never claims a cause', () {
    final logs = <Log>[
      for (var i = 0; i < 12; i++) ...[
        sleep(d(i), 5 + i % 4),
        mood(d(i), 2 + i % 4),
        if (i.isEven) run(d(i)),
        food(d(i), 1800),
      ],
    ];
    for (final i in buildInsights(logs, range, kcalTarget: 1800)) {
      final t = i.text.toLowerCase();
      expect(t, isNot(contains('because')));
      expect(t, isNot(contains('causes')));
      expect(t, isNot(contains('score')));
    }
  });

  test('INS-7 an empty range has five cards, none ready', () {
    final all = buildInsights(const [], range, kcalTarget: 1800);
    expect(all.map((i) => i.id).toSet(), InsightId.values.toSet());
    expect(all.every((i) => !i.ready), isTrue);
  });

  test('strength words', () {
    expect(strengthWord(0.1), 'little');
    expect(strengthWord(-0.35), 'weak');
    expect(strengthWord(0.5), 'moderate');
    expect(strengthWord(0.8), 'strong');
  });
}
