import 'package:flutter_test/flutter_test.dart';
import 'package:patty/settings/app_settings.dart';

void main() {
  test('SET-1 defaults: reminders off, targets from the spec', () {
    final s = AppSettings.inMemory();
    expect(s.reminders, isEmpty);
    expect(s.waterTargetMl, 2500);
    expect(s.servingsMl, [150, 250, 500]);
    expect(s.imperial, isFalse);
  });

  test('SET-2 settings persist and reload', () async {
    final store = MemorySettingsStore();
    final a = AppSettings(store);
    await a.setImperial(true);
    await a.setWaterTargetMl(3000);
    await a.setReminder(Reminder.water, 9 * 60);
    final b = AppSettings(store);
    await b.load();
    expect(b.imperial, isTrue);
    expect(b.waterTargetMl, 3000);
    expect(b.reminders[Reminder.water], 540);
    await b.setReminder(Reminder.water, null);
    expect(b.reminders, isEmpty);
  });

  test('SET-3 a damaged file falls back to defaults', () async {
    final store = MemorySettingsStore()..value = '{not json';
    final s = AppSettings(store);
    await s.load();
    expect(s.waterTargetMl, 2500);
  });

  test(
    'SET-4 dashboard must keep at least one metric; grace is clamped',
    () async {
      final s = AppSettings.inMemory();
      await s.setDashboard([]);
      expect(s.dashboard, isNotEmpty);
      await s.setGraceDays(9);
      expect(s.graceDays, 3);
    },
  );

  test('SET-5 reset restores defaults', () async {
    final s = AppSettings.inMemory();
    await s.setImperial(true);
    await s.setReminder(Reminder.mood, 600);
    await s.reset();
    expect(s.imperial, isFalse);
    expect(s.reminders, isEmpty);
  });
}
