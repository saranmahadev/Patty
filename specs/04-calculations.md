# Calculations

All in `lib/domain/calc.dart`; pure and deterministic. Tests in `test/calc_test.dart`.

| ID | Function | Rule | Example |
|---|---|---|---|
| CALC-1 | bmi | kg / m²; null if inputs ≤ 0 | 70 kg, 175 cm → 22.86 |
| CALC-2 | movingAverage | trailing window; early points use what exists | [1,2,3,4], 3 → [1,1.5,2,3] |
| CALC-3 | sleepMinutes | (wake − bed) mod 1440 | 23:10 → 06:30 = 440 |
| CALC-4 | targetProgress | (current − start)/(target − start), clamped 0..1 | 114 → 95 of 80 = 55.9% |
| CALC-5 | quantityProgress | value/target clamped | 1.8 of 2.5 = 72% |
| CALC-6 | pace, volume | min/km; Σ reps × weight | 35 min, 3.5 km = 10 min/km |
| CALC-7 | mean, stdDev | population | [2,4,4,4,5,5,7,9] → σ 2 |
| CALC-8 | scale, perServing | per100 × g / 100; total / servings | 52 per 100 g, 150 g = 78 |
| CALC-9 | streak | done extends; skipped neutral; pending today does not break | {1,2,4,5}, skip 3 → 4 |
| CALC-10 | completionRate | done / (scheduled − skipped) | 5 of 7, 2 skipped = 100% |
| CALC-11 | correlation | Pearson; null under 3 pairs or no variance | |
