import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:patty/data/database.dart';
import 'package:patty/domain/log.dart';
import 'package:patty/domain/log_type.dart';
import 'package:patty/photos/photo_processor.dart';
import 'package:patty/photos/photo_vault.dart';
import 'package:patty/photos/photo_service.dart';
import 'package:sqlite3/sqlite3.dart' as sql;

import '../support/fake_photos.dart';
import '../support/repo_harness.dart';

void main() {
  group('processor', () {
    test('PHO-2 resizes, thumbnails and removes EXIF', () async {
      final raw = testJpeg(w: 3200, h: 2400, exif: true);
      expect(String.fromCharCodes(raw).contains('TestCam'), isTrue);
      final p = await ImagePhotoProcessor(inIsolate: false).process(raw);
      final full = img.decodeJpg(p.full)!;
      final thumb = img.decodeJpg(p.thumb)!;
      expect(full.width > full.height ? full.width : full.height, 1600);
      expect(thumb.width > thumb.height ? thumb.width : thumb.height, 320);
      expect(String.fromCharCodes(p.full).contains('TestCam'), isFalse);
      expect(full.exif.isEmpty, isTrue);
      expect(p.width, 1600);
      expect(p.height, 1200);
    });

    test('PHO-2 a small photo is not enlarged', () async {
      final p = await ImagePhotoProcessor(inIsolate: false)
          .process(testJpeg(w: 300, h: 200));
      expect(img.decodeJpg(p.full)!.width, 300);
    });

    test('PHO-2 a file that is not an image is refused', () async {
      expect(
        () =>
            ImagePhotoProcessor(inIsolate: false)
                .process(Uint8List.fromList([1, 2, 3])),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('vault', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('patty-vault'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('PHO-3 files are encrypted and round-trip', () async {
      final key = List<int>.generate(32, (i) => i);
      final v = FilePhotoVault(dir, key);
      final jpg = testJpeg();
      await v.put('a', jpg, jpg.sublist(0, 100));
      final onDisk = dir.listSync().whereType<File>().toList();
      expect(onDisk, hasLength(2));
      for (final f in onDisk) {
        final b = f.readAsBytesSync();
        expect(b.length > 30, isTrue);
        expect(b[0] == 0xff && b[1] == 0xd8, isFalse, reason: 'not a JPEG');
      }
      expect(await v.read('a'), jpg);
      expect(await v.read('a', thumb: true), jpg.sublist(0, 100));
      expect(await v.ids(), {'a'});
      expect(await v.read('missing'), isNull);
    });

    test('PHO-3 a wrong key cannot read a photo', () async {
      final jpg = testJpeg();
      await FilePhotoVault(dir, List.filled(32, 1)).put('a', jpg, jpg);
      final other = FilePhotoVault(dir, List.filled(32, 2));
      expect(await other.read('a'), isNull);
    });

    test('delete removes both files', () async {
      final v = FilePhotoVault(dir, List.filled(32, 1));
      await v.put('a', testJpeg(), testJpeg());
      await v.delete('a');
      expect(dir.listSync(), isEmpty);
      expect(await v.ids(), isEmpty);
    });
  });

  group('service', () {
    late RepoHarness h;
    late MemoryPhotoVault vault;
    late PhotoService photos;
    var n = 0;

    setUp(() {
      h = RepoHarness();
      vault = MemoryPhotoVault();
      photos = PhotoService(
        h.db,
        vault,
        ImagePhotoProcessor(inIsolate: false),
        newId: () => 'ph${++n}',
      );
    });
    tearDown(() => h.close());

    test('PHO-1 version 1 data survives the upgrade to schema 2', () async {
      expect(AppDatabase.currentSchemaVersion, greaterThanOrEqualTo(2));
      final dir = Directory.systemTemp.createTempSync('patty-mig');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/p.db');
      final first = AppDatabase(NativeDatabase(file));
      await first.customStatement(
        "INSERT INTO log (id, type, created_at_ms, tz_offset_minutes, "
        "local_day) VALUES ('old', 'water', 1, 0, '2026-01-01')",
      );
      await first.customStatement(
        "INSERT INTO water_log (log_id, ml) VALUES ('old', 250)",
      );
      await first.close();
      final raw = sql.sqlite3.open(file.path);
      raw.execute('DROP TABLE attachment');
      raw.execute('PRAGMA user_version = 1');
      raw.close();
      final upgraded = AppDatabase(NativeDatabase(file));
      final rows = await upgraded.customSelect('SELECT * FROM water_log').get();
      expect(rows.single.data['ml'], 250);
      final t = await upgraded
          .customSelect(
            "SELECT name FROM sqlite_master WHERE name = 'attachment'",
          )
          .get();
      expect(t, hasLength(1));
      await upgraded.close();
    });

    test(
      'PHO-4 photos attach to weight and food logs only, up to four',
      () async {
        final w = await h.repo.createWeight(80);
        final id = await photos.add(w, testJpeg());
        expect((await photos.forLog(w)).single.id, id);
        expect(vault.files.keys, contains(id));
        final water = await h.repo.createWater(250);
        expect(() => photos.add(water, testJpeg()), throwsArgumentError);
        expect(() => photos.add('nope', testJpeg()), throwsStateError);
        for (var i = 0; i < 3; i++) {
          await photos.add(w, testJpeg());
        }
        expect(() => photos.add(w, testJpeg()), throwsArgumentError);
        expect(await photos.forLog(w), hasLength(4));
      },
    );

    test('PHO-5 a photo can be removed', () async {
      final w = await h.repo.createWeight(80);
      final id = await photos.add(w, testJpeg());
      await photos.remove(id);
      expect(await photos.forLog(w), isEmpty);
      expect(vault.files, isEmpty);
    });

    test('PHO-6 Trash hides photos, restore brings them back, delete removes '
        'them', () async {
      final w = await h.repo.createWeight(80);
      await photos.add(w, testJpeg());
      await h.repo.softDelete(w);
      expect(await photos.forLog(w), isEmpty);
      expect(await photos.progressPhotos(), isEmpty);
      await h.repo.restore(w);
      expect(await photos.forLog(w), hasLength(1));
      await h.repo.softDelete(w);
      await h.repo.deletePermanently(w);
      expect(await photos.sweep(), 1);
      expect(vault.files, isEmpty);
    });

    test(
      'PHO-7 progress photos are newest first with date and weight',
      () async {
        final a = await h.repo.createWeight(
          82,
          at: DateTime.utc(2026, 11, 1, 8),
        );
        final b = await h.repo.createWeight(
          80,
          at: DateTime.utc(2026, 11, 15, 8),
        );
        await h.repo.createWeight(79, at: DateTime.utc(2026, 11, 20, 8));
        await photos.add(a, testJpeg());
        await photos.add(b, testJpeg());
        final list = await photos.progressPhotos();
        expect(list.map((p) => p.kg), [80, 82]);
        expect(list.first.localDay, '2026-11-15');
        expect(await photos.progressPhotos(limit: 1), hasLength(1));
        final food = await h.repo.createFood(
          meal: MealType.lunch,
          name: 'x',
          grams: 1,
          nutrition: Nutrition.zero,
        );
        await photos.add(food, testJpeg());
        expect(
          await photos.progressPhotos(),
          hasLength(2),
          reason: 'meal photos are not progress photos',
        );
      },
    );

    test('PHO-16 files with no row are swept', () async {
      await vault.put('stray', testJpeg(), testJpeg());
      final w = await h.repo.createWeight(80);
      final keep = await photos.add(w, testJpeg());
      expect(await photos.sweep(), 1);
      expect(vault.files.keys, [keep]);
    });

    test('reading returns the thumbnail or the full photo', () async {
      final w = await h.repo.createWeight(80);
      final id = await photos.add(w, testJpeg(w: 900, h: 600));
      final thumb = await photos.read(id, thumb: true);
      final full = await photos.read(id);
      expect(thumb!.length < full!.length, isTrue);
      expect(await photos.read('missing'), isNull);
    });

    test('logs of the type food are known by name', () {
      expect(LogType.food.name, 'food');
    });
  });
}
