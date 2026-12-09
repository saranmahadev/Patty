import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';

import 'biometric_auth.dart';
import 'secret_store.dart';

class UnlockResult {
  const UnlockResult({required this.ok, this.waitSeconds = 0});
  final bool ok;

  /// Seconds before another try is allowed (0 if none).
  final int waitSeconds;
}

/// The optional app lock. The PIN is never stored: only a random salt and a
/// PBKDF2 hash, in the Keystore-backed store. Failed tries and the wait they
/// cause survive a restart.
class LockService extends ChangeNotifier {
  LockService(
    this._store,
    this._bio, {
    DateTime Function()? clock,
    this.iterations = 50000,
  }) : _clock = clock ?? (() => DateTime.now().toUtc());

  static const storageKey = 'patty.lock';
  static const freeTries = 5;
  static const baseWait = 30;
  static const maxWait = 900;

  final SecretStore _store;
  final BiometricAuth _bio;
  final DateTime Function() _clock;
  final int iterations;

  String? _salt, _hash;
  bool _biometrics = false;
  int _delay = 30, _failures = 0;
  DateTime? _until, _hiddenAt;
  bool _locked = false;

  bool get enabled => _hash != null;
  bool get locked => _locked;
  bool get biometricsEnabled => _biometrics;
  int get delaySeconds => _delay;

  static bool isValidPin(String pin) => RegExp(r'^\d{4,8}$').hasMatch(pin);

  Future<void> load() async {
    final raw = await _store.read(storageKey);
    if (raw == null) return;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      _salt = j['salt'] as String;
      _hash = j['hash'] as String;
      _biometrics = j['biometrics'] as bool? ?? false;
      _delay = (j['delay'] as num?)?.toInt() ?? 30;
      _failures = (j['failures'] as num?)?.toInt() ?? 0;
      final u = j['until'] as String?;
      _until = u == null ? null : DateTime.parse(u);
      _locked = true; // opens locked
      notifyListeners();
    } catch (_) {
      // A damaged lock record must not lock the user out of nothing.
      _salt = _hash = null;
    }
  }

  Future<void> _save() async {
    if (_hash == null) {
      await _store.delete(storageKey);
      return;
    }
    await _store.write(
      storageKey,
      jsonEncode({
        'salt': _salt,
        'hash': _hash,
        'iterations': iterations,
        'biometrics': _biometrics,
        'delay': _delay,
        'failures': _failures,
        'until': _until?.toIso8601String(),
      }),
    );
  }

  Future<String> _digest(String pin, String salt) async {
    final its = iterations;
    final bytes = await Isolate.run(() async {
      final k = await Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: its,
        bits: 256,
      ).deriveKeyFromPassword(password: pin, nonce: base64.decode(salt));
      return k.extractBytes();
    });
    return base64.encode(bytes);
  }

  Future<void> setPin(String pin) async {
    if (!isValidPin(pin)) {
      throw ArgumentError('A PIN is 4 to 8 digits.');
    }
    final r = Random.secure();
    _salt = base64.encode(List<int>.generate(16, (_) => r.nextInt(256)));
    _hash = await _digest(pin, _salt!);
    _failures = 0;
    _until = null;
    _locked = false;
    await _save();
    notifyListeners();
  }

  int _waitFor(int failures) => failures < freeTries
      ? 0
      : min(maxWait, baseWait * pow(2, failures - freeTries).toInt());

  int _remaining() {
    final u = _until;
    if (u == null) return 0;
    final s = u.difference(_clock()).inSeconds;
    return s > 0 ? s : 0;
  }

  Future<bool> _check(String pin) async =>
      _hash != null && await _digest(pin, _salt!) == _hash;

  /// Tries [pin]. During a wait nothing is checked.
  Future<UnlockResult> unlock(String pin) async {
    if (!enabled) {
      _locked = false;
      return const UnlockResult(ok: true);
    }
    final wait = _remaining();
    if (wait > 0) return UnlockResult(ok: false, waitSeconds: wait);
    if (await _check(pin)) {
      _failures = 0;
      _until = null;
      _locked = false;
      await _save();
      notifyListeners();
      return const UnlockResult(ok: true);
    }
    _failures++;
    final w = _waitFor(_failures);
    _until = w == 0 ? null : _clock().add(Duration(seconds: w));
    await _save();
    return UnlockResult(ok: false, waitSeconds: w);
  }

  Future<bool> unlockWithBiometrics() async {
    if (!enabled || !_biometrics || !_locked) return false;
    if (!await _bio.authenticate('Unlock Patty')) return false;
    _locked = false;
    notifyListeners();
    return true;
  }

  Future<bool> enableBiometrics() async {
    if (!enabled || !await _bio.available()) return false;
    _biometrics = true;
    await _save();
    notifyListeners();
    return true;
  }

  Future<void> disableBiometrics() async {
    _biometrics = false;
    await _save();
    notifyListeners();
  }

  Future<void> setDelay(int seconds) async {
    _delay = seconds < 0 ? 0 : seconds;
    await _save();
    notifyListeners();
  }

  Future<bool> changePin(String current, String next) async {
    if (!isValidPin(next) || !await _check(current)) return false;
    final keepBio = _biometrics;
    await setPin(next);
    _biometrics = keepBio;
    await _save();
    return true;
  }

  Future<bool> disable(String pin) async {
    if (!await _check(pin)) return false;
    _salt = _hash = null;
    _biometrics = false;
    _failures = 0;
    _until = null;
    _locked = false;
    await _save();
    notifyListeners();
    return true;
  }

  void lock() {
    if (!enabled) return;
    _locked = true;
    notifyListeners();
  }

  void backgrounded() => _hiddenAt = _clock();

  void resumed() {
    final at = _hiddenAt;
    _hiddenAt = null;
    if (!enabled || at == null || _locked) return;
    if (_clock().difference(at).inSeconds >= _delay) lock();
  }
}
