import 'dart:math' as math;

/// Pure, deterministic calculations. No Flutter, no I/O.
/// Each function is specified in specs/04-calculations.md.
class Calc {
  Calc._();

  /// BMI = kg / m². Null when inputs are not positive.
  static double? bmi({required double weightKg, required double heightCm}) {
    if (weightKg <= 0 || heightCm <= 0) return null;
    final m = heightCm / 100;
    return weightKg / (m * m);
  }

  /// Trailing moving average; first [window]-1 points average what exists.
  static List<double> movingAverage(List<double> v, {int window = 7}) {
    final out = <double>[];
    for (var i = 0; i < v.length; i++) {
      final from = math.max(0, i - window + 1);
      final s = v.sublist(from, i + 1);
      out.add(s.reduce((a, b) => a + b) / s.length);
    }
    return out;
  }

  /// Minutes slept, crossing midnight. [bed] and [wake] are minutes since
  /// midnight (0..1439). Equal times mean 0.
  static int sleepMinutes(int bed, int wake) => (wake - bed) % 1440;

  /// Progress 0..1 toward a target from a baseline (works up or down).
  static double targetProgress({
    required double start,
    required double current,
    required double target,
  }) {
    if (start == target) return current == target ? 1 : 0;
    return ((current - start) / (target - start)).clamp(0.0, 1.0);
  }

  /// Progress 0..1 for a quantity goal such as 1.8 of 2.5 L.
  static double quantityProgress(double value, double target) =>
      target <= 0 ? 0 : (value / target).clamp(0.0, 1.0);

  /// Pace in min/km, null without distance.
  static double? paceMinPerKm(double minutes, double km) =>
      km <= 0 ? null : minutes / km;

  /// Strength volume = sum(reps × weight).
  static double volume(Iterable<({int reps, double weight})> sets) =>
      sets.fold(0.0, (a, s) => a + s.reps * s.weight);

  static double? mean(List<double> v) =>
      v.isEmpty ? null : v.reduce((a, b) => a + b) / v.length;

  /// Population standard deviation.
  static double stdDev(List<double> v) {
    if (v.length < 2) return 0;
    final m = mean(v)!;
    return math.sqrt(
      v.map((x) => (x - m) * (x - m)).reduce((a, b) => a + b) / v.length,
    );
  }

  /// Nutrition scaled from a per-100g basis to [grams].
  static double scale(double per100, double grams) => per100 * grams / 100;

  /// Per-serving value for a recipe total.
  static double perServing(double total, int servings) =>
      servings <= 0 ? 0 : total / servings;

  /// Habit streaks over day indices (any monotonic integer day number).
  /// [done] counted, [skipped] neither extend nor break, an unfinished
  /// [today] does not break the current streak.
  static ({int current, int longest}) streak(
    Set<int> done,
    Set<int> skipped,
    int today,
  ) {
    if (done.isEmpty) return (current: 0, longest: 0);
    final first = done.reduce(math.min);
    var run = 0, longest = 0;
    for (var d = first; d <= today; d++) {
      if (done.contains(d)) {
        run++;
        longest = math.max(longest, run);
      } else if (skipped.contains(d) || d == today) {
        // neutral
      } else {
        run = 0;
      }
    }
    return (current: run, longest: longest);
  }

  /// Completion rate 0..1 over scheduled (non-skipped) days.
  static double completionRate(int completed, int scheduled, int skipped) {
    final d = scheduled - skipped;
    return d <= 0 ? 0 : (completed / d).clamp(0.0, 1.0);
  }

  /// Pearson correlation; null with fewer than 3 pairs or no variance.
  static double? correlation(List<double> a, List<double> b) {
    if (a.length != b.length || a.length < 3) return null;
    final ma = mean(a)!, mb = mean(b)!;
    var n = 0.0, da = 0.0, db = 0.0;
    for (var i = 0; i < a.length; i++) {
      n += (a[i] - ma) * (b[i] - mb);
      da += (a[i] - ma) * (a[i] - ma);
      db += (b[i] - mb) * (b[i] - mb);
    }
    if (da == 0 || db == 0) return null;
    return n / math.sqrt(da * db);
  }

  /// Spread of bedtimes in minutes (population std dev). Times before noon
  /// are treated as after midnight so 23:30 and 00:30 are one hour apart.
  static double bedtimeSpreadMinutes(List<int> bedMinutes) =>
      stdDev([for (final m in bedMinutes) (m < 720 ? m + 1440 : m).toDouble()]);

  /// Bedtime on a continuous axis (after-midnight times continue past 1440).
  static int bedtimeAxis(int minutes) =>
      minutes < 720 ? minutes + 1440 : minutes;
}
