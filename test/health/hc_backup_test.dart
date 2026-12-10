import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:patty/backup/backup_service.dart';
import 'package:patty/domain/log.dart';
import 'package:patty/domain/log_type.dart';
import 'package:patty/health/hc_models.dart';
import 'package:patty/health/health_sync.dart';
import 'package:patty/settings/app_settings.dart';

import '../support/fake_health.dart';
import '../support/repo_harness.dart';

BackupService svc(RepoHarness h) =>
    BackupService(h.db, h.repo, clock: () => DateTime.utc(2026, 11, 22, 9));

void main() {
  late RepoHarness a, b;
  setUp(() {
    a = RepoHarness();
    b = RepoHarness();
  });
  tearDown(() async {
    await a.close();
    await b.close();
  });

  test(
    'HC-17 sources and the inbox travel in a backup and delete clears them',
    () async {
      final settings = AppSettings.inMemory();
      await settings.setHcRead({HcType.weight});
      final store = FakeHealthStore()
        ..records.addAll([
          foreignWeight('x', DateTime.utc(2026, 11, 20, 7), 82),
          foreignWeight('y', DateTime.utc(2026, 11, 19, 7), 83),
        ]);
      final sync = HealthSync(a.db, a.repo, settings, store);
      await sync.syncNow();
      await sync.accept((await sync.incoming()).first.id);
      final json = await svc(a).exportJson();
      await svc(b).restoreBytes(utf8.encode(json));
      final logs = await b.db
          .customSelect("SELECT * FROM log WHERE source = 'healthconnect'")
          .get();
      expect(logs, hasLength(1));
      expect(logs.single.data['external_origin'], 'Scale app');
      final inbox = await b.db.customSelect('SELECT * FROM hc_inbox').get();
      expect(inbox, hasLength(2));
      await svc(b).deleteAll();
      expect(await b.db.customSelect('SELECT * FROM hc_inbox').get(), isEmpty);
      expect(await b.db.customSelect('SELECT * FROM log').get(), isEmpty);
    },
  );

  test('HC-17 a backup made before schema 3 still restores', () async {
    await a.repo.createWater(250);
    final j = jsonDecode(await svc(a).exportJson()) as Map<String, dynamic>;
    final data = j['data'] as Map<String, dynamic>;
    data.remove('hc_inbox');
    for (final r in data['log'] as List) {
      (r as Map)
        ..remove('source')
        ..remove('external_id')
        ..remove('external_origin')
        ..remove('hc_written_ms');
    }
    j['schemaVersion'] = 2;
    j['sha256'] = BackupService.checksum(data, j['settings']);
    await svc(b).restoreBytes(utf8.encode(jsonEncode(j)));
    final all = await b.repo.all(types: {LogType.water});
    expect((all.single as WaterLog).ml, 250);
    final row = await b.db.customSelect('SELECT * FROM log').get();
    expect(row.single.data['source'], 'patty');
  });
}
