import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Small named secrets kept in the Android Keystore-backed store.
abstract class SecretStore {
  Future<String?> read(String name);
  Future<void> write(String name, String value);
  Future<void> delete(String name);
}

class MemorySecretStore implements SecretStore {
  final _m = <String, String>{};
  @override
  Future<String?> read(String name) async => _m[name];
  @override
  Future<void> write(String name, String value) async => _m[name] = value;
  @override
  Future<void> delete(String name) async => _m.remove(name);
}

class SecureSecretStore implements SecretStore {
  SecureSecretStore([FlutterSecureStorage? s])
    : _s = s ?? const FlutterSecureStorage();
  final FlutterSecureStorage _s;
  @override
  Future<String?> read(String name) => _s.read(key: name);
  @override
  Future<void> write(String name, String value) =>
      _s.write(key: name, value: value);
  @override
  Future<void> delete(String name) => _s.delete(key: name);
}
