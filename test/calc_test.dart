import 'package:flutter_test/flutter_test.dart';
import 'package:patty/domain/calc.dart';

void main() {
  test('CALC-1 bmi', () {
    expect(Calc.bmi(weightKg: 70, heightCm: 175)!, closeTo(22.86, 0.01));
    expect(Calc.bmi(weightKg: 0, heightCm: 175), isNull);
  });

  test('CALC-2 moving average uses available points at the start', () {
    final r = Calc.movingAverage([1, 2, 3, 4], window: 3);
    expect(r, [1, 1.5, 2, 3]);
  });

  test('CALC-3 sleep crosses midnight', () {
    expect(Calc.sleepMinutes(23 * 60 + 10, 6 * 60 + 30), 440); // 7h20m
    expect(Calc.sleepMinutes(60, 60), 0);
  });

  test('CALC-4 target progress up and down', () {
    expect(
      Calc.targetProgress(start: 114, current: 95, target: 80),
      closeTo(0.559, 0.001),
    );
    expect(Calc.targetProgress(start: 60, current: 70, target: 80), 0.5);
    expect(Calc.targetProgress(start: 114, current: 120, target: 80), 0);
  });

  test('CALC-5 quantity progress', () {
    expect(Calc.quantityProgress(1.8, 2.5), closeTo(0.72, 1e-9));
    expect(Calc.quantityProgress(3, 2.5), 1);
    expect(Calc.quantityProgress(1, 0), 0);
  });

  test('CALC-6 pace and volume', () {
    expect(Calc.paceMinPerKm(35, 3.5), 10);
    expect(Calc.paceMinPerKm(35, 0), isNull);
    expect(
      Calc.volume([(reps: 5, weight: 60), (reps: 5, weight: 62.5)]),
      612.5,
    );
  });

  test('CALC-7 std dev and mean', () {
    expect(Calc.mean([]), isNull);
    expect(Calc.stdDev([2, 4, 4, 4, 5, 5, 7, 9]), 2);
  });

  test('CALC-8 nutrition scaling and recipe per serving', () {
    expect(Calc.scale(52, 150), 78);
    expect(Calc.perServing(900, 3), 300);
    expect(Calc.perServing(900, 0), 0);
  });

  test('CALC-9 streak ignores today pending and skipped days', () {
    expect(Calc.streak({1, 2, 3}, {}, 4), (current: 3, longest: 3));
    expect(Calc.streak({1, 2, 4, 5}, {3}, 5), (current: 4, longest: 4));
    expect(Calc.streak({1, 2, 3, 5}, {}, 5), (current: 1, longest: 3));
    expect(Calc.streak({}, {}, 5), (current: 0, longest: 0));
  });

  test('CALC-10 completion rate excludes skipped', () {
    expect(Calc.completionRate(5, 7, 2), 1);
    expect(Calc.completionRate(3, 7, 0), closeTo(3 / 7, 1e-9));
    expect(Calc.completionRate(0, 2, 2), 0);
  });

  test('CALC-11 correlation', () {
    expect(Calc.correlation([1, 2, 3, 4], [2, 4, 6, 8])!, closeTo(1, 1e-9));
    expect(Calc.correlation([1, 2, 3], [3, 2, 1])!, closeTo(-1, 1e-9));
    expect(Calc.correlation([1, 1, 1], [1, 2, 3]), isNull);
    expect(Calc.correlation([1, 2], [1, 2]), isNull);
  });
}
