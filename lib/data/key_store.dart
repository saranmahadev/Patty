import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Holds the database key: 32 random bytes as 64 hex characters, created on
/// first launch and kept in the Android Keystore.
abstract class KeyStore {
  Future<String?> read();
  Future<void> write(String key);

  Future<String> getOrCreateKey() async {
    final existing = await read();
    if (existing != null) {
      // Replacing a damaged key would make the database unreadable for good.
      if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(existing)) {
        throw StateError('stored database key is damaged');
      }
      return existing;
    }
    final key = generateKey();
    await write(key);
    return key;
  }

  static String generateKey([Random? random]) {
    final r = random ?? Random.secure();
    return List.generate(
      32,
      (_) => r.nextInt(256),
    ).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }
}

class SecureKeyStore extends KeyStore {
  SecureKeyStore([FlutterSecureStorage? storage])
    : _s = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _s;
  static const _name = 'patty.db.key';

  @override
  Future<String?> read() => _s.read(key: _name);

  @override
  Future<void> write(String key) => _s.write(key: _name, value: key);
}

class MemoryKeyStore extends KeyStore {
  String? _k;
  @override
  Future<String?> read() async => _k;
  @override
  Future<void> write(String key) async => _k = key;
}
