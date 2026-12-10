import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:patty/data/database.dart';
import 'package:patty/data/key_store.dart';
import 'package:patty/data/secure_database.dart';
import 'package:patty/data/log_repository.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('patty_db'));
  tearDown(() => dir.deleteSync(recursive: true));

  Future<void> writeSomething(String path, String key) async {
    final db = AppDatabase(openEncryptedDatabase(path, key));
    await LogRepository(db).createWater(250);
    await db.close();
  }

  test('SEC-1 a database file cannot be read without the key', () async {
    final path = '${dir.path}/j.db';
    final key = KeyStore.generateKey();
    await writeSomething(path, key);
    final plain = sqlite3.open(path);
    addTearDown(plain.close);
    expect(
      () => plain.select('SELECT * FROM log'),
      throwsA(isA<SqliteException>()),
    );
  });

  test('SEC-2 a wrong key fails to open', () async {
    final path = '${dir.path}/j.db';
    await writeSomething(path, KeyStore.generateKey());
    final db = AppDatabase(openEncryptedDatabase(path, KeyStore.generateKey()));
    addTearDown(db.close);
    await expectLater(LogRepository(db).all(), throwsA(anything));
  });

  test('SEC-3 the right key reopens the data', () async {
    final path = '${dir.path}/j.db';
    final key = KeyStore.generateKey();
    await writeSomething(path, key);
    final db = AppDatabase(openEncryptedDatabase(path, key));
    addTearDown(db.close);
    expect(await LogRepository(db).all(), hasLength(1));
  });

  test('SEC-4 key store creates once, keeps it, keys are unique', () async {
    final s = MemoryKeyStore();
    final a = await s.getOrCreateKey();
    expect(a, hasLength(64));
    expect(await s.getOrCreateKey(), a);
    expect(KeyStore.generateKey(), isNot(KeyStore.generateKey()));
  });
}
