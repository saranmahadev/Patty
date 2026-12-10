import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patty/backup/backup_service.dart';
import 'package:patty/domain/log.dart';

import '../support/app_harness.dart';
import '../support/fake_photos.dart';

void main() {
  late AppHarness h;
  setUp(() => h = AppHarness());
  tearDown(() async => h.repoH.close());

  Future<String> weightWithPhoto() async {
    final w = await h.deps.repo.createWeight(80);
    await h.deps.photos.add(w, testJpeg());
    return w;
  }

  test('PHO-13 the ZIP backup holds the photos and restores them', () async {
    final w = await weightWithPhoto();
    final zip = await h.deps.backup.exportZip(settings: {'a': 1});
    final names = ZipDecoder().decodeBytes(zip).files.map((f) => f.name);
    expect(names.where((n) => n.startsWith('photos/')), hasLength(1));

    await h.deps.backup.deleteAll();
    expect(h.vault.files, isEmpty);
    expect(await h.deps.photos.forLog(w), isEmpty);

    await h.deps.backup.restoreBytes(zip);
    final back = await h.deps.photos.forLog(w);
    expect(back, hasLength(1));
    expect(await h.deps.photos.read(back.single.id), isNotNull);
    expect(await h.deps.photos.read(back.single.id, thumb: true), isNotNull);
  });

  test('PHO-13 JSON and encrypted backups carry no photos', () async {
    await weightWithPhoto();
    final json = jsonDecode(await h.deps.backup.exportJson());
    expect((json['data']['attachment'] as List), isEmpty);
    final enc = await h.deps.backup.exportEncrypted('pw', iterations: 1000);
    final r = await h.deps.backup.restoreBytes(enc, passphrase: 'pw');
    expect(r.rows, greaterThan(0));
    expect(h.vault.files, isEmpty, reason: 'restore replaced the photos');
  });

  test('PHO-13 a backup from before photos still restores', () async {
    await h.deps.repo.createWater(250);
    final env =
        jsonDecode(await h.deps.backup.exportJson()) as Map<String, dynamic>;
    final data = Map<String, dynamic>.from(env['data'] as Map)
      ..remove('attachment');
    env['data'] = data;
    env['schemaVersion'] = 1;
    env['sha256'] = BackupService.checksum(data, env['settings']);
    await h.deps.backup.deleteAll();
    final r = await h.deps.backup.restoreBytes(utf8.encode(jsonEncode(env)));
    expect(r.rows, greaterThan(0));
    expect((await h.deps.repo.all()).whereType<WaterLog>(), hasLength(1));
  });

  test('PHO-14 CSV lists each photo with its date, tracker and file', () async {
    await weightWithPhoto();
    final csv = (await h.deps.backup.exportCsv())['photos.csv']!;
    final lines = csv.trim().split('\n');
    expect(lines.first, 'date,tracker,file');
    expect(lines, hasLength(2));
    expect(lines.last, contains('weight'));
    expect(lines.last, contains('photos/'));
  });

  test('PHO-15 Delete all data removes every photo file', () async {
    await weightWithPhoto();
    await weightWithPhoto();
    expect(h.vault.files, hasLength(2));
    await h.deps.backup.deleteAll();
    expect(h.vault.files, isEmpty);
  });
}
