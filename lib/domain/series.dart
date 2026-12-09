import 'calc.dart';
import 'log.dart';
import 'range.dart';

/// Pure aggregations that turn logs into chart-ready numbers.

Map<String, double> waterByDay(Iterable<Log> logs) {
  final m = <String, double>{};
  for (final l in logs.whereType<WaterLog>()) {
    m[l.localDay] = (m[l.localDay] ?? 0) + l.ml;
  }
  return m;
}

/// Latest weight of each day.
Map<String, double> weightByDay(Iterable<Log> logs) {
  final latest = <String, WeightLog>{};
  for (final l in logs.whereType<WeightLog>()) {
    final cur = latest[l.localDay];
    if (cur == null || l.createdAt.isAfter(cur.createdAt)) {
      latest[l.localDay] = l;
    }
  }
  return {for (final e in latest.entries) e.key: e.value.kg};
}

/// Average mood of each day.
Map<String, double> moodByDay(Iterable<Log> logs) {
  final sums = <String, List<int>>{};
  for (final l in logs.whereType<MoodLog>()) {
    (sums[l.localDay] ??= []).add(l.level);
  }
  return {
    for (final e in sums.entries)
      e.key: e.value.reduce((a, b) => a + b) / e.value.length,
  };
}

/// Calendar-based rolling mean: for each day with data, the mean of values
/// in the previous [window] days including that day.
Map<String, double> rollingMean(Map<String, double> byDay, {int window = 7}) {
  final out = <String, double>{};
  for (final day in byDay.keys) {
    final vals = <double>[];
    for (var i = 0; i < window; i++) {
      final v = byDay[addDays(day, -i)];
      if (v != null) vals.add(v);
    }
    out[day] = Calc.mean(vals)!;
  }
  return out;
}

/// Days in [range] where [totals] reached [target].
int daysMeeting(Map<String, double> totals, double target, DayRange range) =>
    range.days.where((d) => (totals[d] ?? 0) >= target).length;

/// Mood counts for levels 1..5.
List<int> moodDistribution(Iterable<Log> logs) {
  final c = List.filled(5, 0);
  for (final l in logs.whereType<MoodLog>()) {
    c[l.level - 1]++;
  }
  return c;
}

/// Change between the first and last value in date order, or null with
/// fewer than two days of data.
double? changeOver(Map<String, double> byDay) {
  if (byDay.length < 2) return null;
  final days = byDay.keys.toList()..sort();
  return byDay[days.last]! - byDay[days.first]!;
}

/// Latest measurement per site, plus change since the first one.
class MeasurementTrend {
  const MeasurementTrend(this.site, this.latest, this.change);
  final String site;
  final double latest;
  final double? change;
}

List<MeasurementTrend> measurementTrends(Iterable<Log> logs) {
  final bySite = <String, List<MeasurementLog>>{};
  for (final l in logs.whereType<MeasurementLog>()) {
    (bySite[l.site] ??= []).add(l);
  }
  return [
    for (final e in bySite.entries)
      () {
        final s = e.value..sort((a, b) => a.createdAt.compareTo(b.createdAt));
        return MeasurementTrend(
          e.key,
          s.last.cm,
          s.length < 2 ? null : s.last.cm - s.first.cm,
        );
      }(),
  ];
}
