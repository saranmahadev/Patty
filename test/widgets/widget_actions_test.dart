import 'package:flutter_test/flutter_test.dart';
import 'package:patty/domain/log.dart';
import 'package:patty/domain/log_type.dart';
import 'package:patty/settings/app_settings.dart';
import 'package:patty/widgets/widget_actions.dart';

import '../support/repo_harness.dart';

void main() {
  late RepoHarness h;
  late AppSettings s;
  late WidgetActions a;
  setUp(() {
    h = RepoHarness();
    s = AppSettings.inMemory(onboarded: true);
    a = WidgetActions(h.repo, s);
  });
  tearDown(() => h.close());

  test('WGT-6 water logs one serving of the usual size', () async {
    expect(await a.handle('water', null), isTrue);
    final l = await h.repo.latestOf(LogType.water);
    expect((l! as WaterLog).ml, 250);
    await s.setServingsMl([200, 330]);
    await a.handle('water', null);
    final all = await h.repo.between('2026-11-22', '2026-11-22');
    expect(all.whereType<WaterLog>().map((e) => e.ml).toSet(), {250, 330});
  });

  test('WGT-7 mood logs levels 1 to 5 and nothing else', () async {
    for (final v in ['1', '3', '5']) {
      expect(await a.handle('mood', v), isTrue);
    }
    for (final v in ['0', '6', '-1', 'x', '', null]) {
      expect(await a.handle('mood', v), isFalse, reason: '$v');
    }
    final moods = (await h.repo.between(
      '2026-11-22',
      '2026-11-22',
    )).whereType<MoodLog>().map((e) => e.level).toList()..sort();
    expect(moods, [1, 3, 5]);
  });

  test('WGT-8 an unknown action logs nothing', () async {
    expect(await a.handle('weight', '80'), isFalse);
    expect(await a.handle(null, null), isFalse);
    expect(await h.repo.between('2026-11-22', '2026-11-22'), isEmpty);
  });
}
