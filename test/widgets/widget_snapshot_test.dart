import 'package:flutter_test/flutter_test.dart';
import 'package:patty/domain/log.dart';
import 'package:patty/domain/log_type.dart';
import 'package:patty/settings/app_settings.dart';
import 'package:patty/widgets/widget_snapshot.dart';

import '../support/repo_harness.dart';

Future<Map<String, Object?>> _snap(RepoHarness h, AppSettings s) async {
  final logs = await h.repo.between('2026-11-22', '2026-11-22');
  return WidgetSnapshot.of(
    logs,
    s,
    day: '2026-11-22',
    nowLocal: DateTime.utc(2026, 11, 22, 8),
  );
}

void main() {
  late RepoHarness h;
  late AppSettings s;
  setUp(() {
    h = RepoHarness();
    s = AppSettings.inMemory(onboarded: true);
  });
  tearDown(() => h.close());

  test('WGT-1 totals come from today logs with the user units', () async {
    await h.repo.createWater(500);
    await h.repo.createWater(250);
    await h.repo.createFood(
      meal: MealType.breakfast,
      name: 'Oats',
      grams: 100,
      nutrition: const Nutrition(kcal: 1450),
    );
    await h.repo.createWorkout(kind: WorkoutKind.walking, durationMin: 35);
    await h.repo.createSleep(
      bedMinutes: 23 * 60,
      wakeMinutes: 6 * 60 + 20,
      wake: h.now,
    );
    var m = await _snap(h, s);
    expect(m['day'], '2026-11-22');
    expect((m['water']! as Map)['value'], '750');
    expect((m['water']! as Map)['unit'], 'ml');
    expect((m['energy']! as Map)['value'], '1,450');
    expect((m['active']! as Map)['value'], '35');
    expect((m['sleep']! as Map)['value'], '7h 20m');
    await s.setImperial(true);
    m = await _snap(h, s);
    expect((m['water']! as Map)['unit'], 'fl oz');
  });

  test('WGT-1 an empty day shows zero and dashes, never invented', () async {
    final m = await _snap(h, s);
    expect((m['water']! as Map)['value'], '0');
    expect((m['sleep']! as Map)['value'], '–');
    expect((m['energy']! as Map)['progress'], 0);
  });

  test('WGT-2 progress and the serving label follow the settings', () async {
    await h.repo.createWater(1250);
    await s.setWaterTargetMl(2500);
    await s.setServingsMl([150, 300, 500]);
    final m = await _snap(h, s);
    final w = m['water']! as Map;
    expect(w['progress'], 50);
    expect(w['of'], 'of 2.5 L');
    expect(m['serving'], '+ 300 ml');
  });

  test('WGT-3 mood names the latest mood of today and its time', () async {
    var m = await _snap(h, s);
    expect((m['mood']! as Map)['last'], 'Not logged');
    expect((m['mood']! as Map)['level'], 0);
    await h.repo.createMood(2);
    h.now = h.now.add(const Duration(minutes: 15));
    await h.repo.createMood(4);
    m = await _snap(h, s);
    expect((m['mood']! as Map)['last'], 'Good · 8:15 AM');
    expect((m['mood']! as Map)['level'], 4);
  });

  test('WGT-4 with numbers off no health value is carried', () async {
    await h.repo.createWater(500);
    await h.repo.createMood(5);
    await s.setWidgetShowValues(false);
    final m = await _snap(h, s);
    expect(m['show'], false);
    expect(m.containsKey('water'), isFalse);
    expect(m.containsKey('energy'), isFalse);
    expect(m.containsKey('sleep'), isFalse);
    expect(m.containsKey('active'), isFalse);
    expect(m.containsKey('mood'), isFalse);
    expect(m['serving'], '+ 250 ml');
    expect(m['day'], '2026-11-22');
  });
}
