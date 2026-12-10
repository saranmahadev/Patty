import 'package:flutter_test/flutter_test.dart';
import 'package:patty/domain/log.dart';
import 'package:patty/domain/range.dart';
import 'package:patty/domain/series.dart';

DateTime d(int day, [int h = 8]) => DateTime.utc(2026, 11, day, h);

WeightLog w(int day, double kg, [int h = 8]) =>
    WeightLog(id: 'w$day$h', createdAt: d(day, h), tzOffsetMinutes: 0, kg: kg);

void main() {
  test('RANGE-1 filters resolve to inclusive ranges ending today', () {
    expect(
      rangeFor(TimeFilter.d7, '2026-11-22'),
      const DayRange('2026-11-16', '2026-11-22'),
    );
    expect(rangeFor(TimeFilter.d30, '2026-11-22').length, 30);
    expect(rangeFor(TimeFilter.d90, '2026-11-22').length, 90);
    expect(rangeFor(TimeFilter.m6, '2026-11-22').length, 182);
    expect(rangeFor(TimeFilter.y1, '2026-11-22').length, 365);
    expect(
      rangeFor(TimeFilter.all, '2026-11-22', earliest: '2026-01-01').from,
      '2026-01-01',
    );
    expect(
      rangeFor(
        TimeFilter.custom,
        '2026-11-22',
        custom: const DayRange('2026-10-01', '2026-10-10'),
      ).length,
      10,
    );
  });

  test('RANGE-2 week starts on Monday and days cross month ends', () {
    expect(weekStart('2026-11-22'), '2026-11-16'); // a Sunday
    expect(const DayRange('2026-11-29', '2026-12-02').days, [
      '2026-11-29',
      '2026-11-30',
      '2026-12-01',
      '2026-12-02',
    ]);
  });

  test('SER-1 weight by day keeps the latest of the day', () {
    final m = weightByDay([w(20, 96, 7), w(20, 95.5, 20), w(21, 95.0)]);
    expect(m['2026-11-20'], 95.5);
    expect(m['2026-11-21'], 95.0);
  });

  test('SER-2 rolling mean uses the previous 7 calendar days', () {
    final m = rollingMean({
      '2026-11-10': 100.0,
      '2026-11-12': 98.0,
      '2026-11-20': 96.0,
    });
    expect(m['2026-11-12'], 99); // mean of 100 and 98
    expect(m['2026-11-20'], 96); // earlier days out of window
  });

  test('SER-3 water totals, goal days, mood distribution', () {
    final logs = <Log>[
      WaterLog(id: 'a', createdAt: d(20), tzOffsetMinutes: 0, ml: 1500),
      WaterLog(id: 'b', createdAt: d(20, 12), tzOffsetMinutes: 0, ml: 1000),
      WaterLog(id: 'c', createdAt: d(21), tzOffsetMinutes: 0, ml: 800),
      MoodLog(id: 'm1', createdAt: d(20), tzOffsetMinutes: 0, level: 4),
      MoodLog(id: 'm2', createdAt: d(21), tzOffsetMinutes: 0, level: 4),
      MoodLog(id: 'm3', createdAt: d(22), tzOffsetMinutes: 0, level: 1),
    ];
    final t = waterByDay(logs);
    expect(t['2026-11-20'], 2500);
    expect(daysMeeting(t, 2500, const DayRange('2026-11-20', '2026-11-22')), 1);
    expect(moodDistribution(logs), [1, 0, 0, 2, 0]);
  });

  test('SER-4 change over a range needs two days of data', () {
    expect(changeOver({'2026-11-20': 96.0}), isNull);
    expect(changeOver({'2026-11-20': 96.0, '2026-11-22': 95.0}), -1);
  });

  test('SER-5 measurement trends give latest and change', () {
    final logs = <Log>[
      MeasurementLog(
        id: 'a',
        createdAt: d(1),
        tzOffsetMinutes: 0,
        site: 'waist',
        cm: 98,
      ),
      MeasurementLog(
        id: 'b',
        createdAt: d(20),
        tzOffsetMinutes: 0,
        site: 'waist',
        cm: 96.5,
      ),
      MeasurementLog(
        id: 'c',
        createdAt: d(20),
        tzOffsetMinutes: 0,
        site: 'hips',
        cm: 100,
      ),
    ];
    final t = measurementTrends(logs);
    final waist = t.firstWhere((x) => x.site == 'waist');
    expect(waist.latest, 96.5);
    expect(waist.change, -1.5);
    expect(t.firstWhere((x) => x.site == 'hips').change, isNull);
  });
}
