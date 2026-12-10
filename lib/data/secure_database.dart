import 'dart:io';

import 'package:drift/native.dart';

/// Opens the database file at [path], encrypted with [key] (64 hex
/// characters) via SQLite3 Multiple Ciphers.
///
/// Throws a [StateError] if no cipher is active, so a build without
/// encryption support fails loudly instead of storing plain text.
NativeDatabase openEncryptedDatabase(String path, String key) {
  return NativeDatabase(
    File(path),
    setup: (rawDb) {
      rawDb.execute("PRAGMA key = '$key'");
      if (rawDb.select('PRAGMA cipher').isEmpty) {
        throw StateError(
          'sqlite3 reports no active cipher: the sqlite3mc build is not in '
          'use, so the database would be stored unencrypted.',
        );
      }
    },
  );
}
