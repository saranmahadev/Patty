import 'package:flutter_test/flutter_test.dart';
import 'package:patty/lock/biometric_auth.dart';
import 'package:patty/lock/lock_service.dart';
import 'package:patty/lock/secret_store.dart';

class FakeBio implements BiometricAuth {
  FakeBio({this.has = true, this.pass = true});
  bool has, pass;
  @override
  Future<bool> available() async => has;
  @override
  Future<bool> authenticate(String reason) async => pass;
}

void main() {
  late MemorySecretStore store;
  late FakeBio bio;
  late DateTime now;
  LockService make() => LockService(
    store,
    bio,
    clock: () => now,
    iterations: 1000,
  );

  setUp(() {
    store = MemorySecretStore();
    bio = FakeBio();
    now = DateTime.utc(2026, 11, 22, 9);
  });

  test('LOCK-1 only 4 to 8 digits are a valid PIN', () async {
    for (final bad in ['123', '123456789', '12a4', '', '12 4']) {
      expect(LockService.isValidPin(bad), isFalse, reason: bad);
    }
    for (final ok in ['1234', '12345678', '0000']) {
      expect(LockService.isValidPin(ok), isTrue, reason: ok);
    }
    final s = make();
    await s.load();
    await expectLater(s.setPin('12'), throwsArgumentError);
    expect(s.enabled, isFalse);
  });

  test('LOCK-2 the PIN is stored as a salted hash, never as itself', () async {
    final a = make();
    await a.setPin('4821');
    final raw = await store.read(LockService.storageKey);
    expect(raw, isNot(contains('4821')));
    final other = MemorySecretStore();
    final b = LockService(other, bio, clock: () => now, iterations: 1000);
    await b.setPin('4821');
    expect(await other.read(LockService.storageKey), isNot(raw));
  });

  test('LOCK-3 the right PIN unlocks, the wrong one does not', () async {
    final s = make();
    await s.setPin('4821');
    s.lock();
    expect(s.locked, isTrue);
    expect((await s.unlock('0000')).ok, isFalse);
    expect(s.locked, isTrue);
    expect((await s.unlock('4821')).ok, isTrue);
    expect(s.locked, isFalse);
  });

  test('LOCK-4 five wrong PINs start a growing wait, capped at 15 minutes', () async {
    final s = make();
    await s.setPin('4821');
    s.lock();
    for (var i = 0; i < 4; i++) {
      expect((await s.unlock('0000')).waitSeconds, 0);
    }
    expect((await s.unlock('0000')).waitSeconds, 30);
    // During the wait even the right PIN is refused.
    final during = await s.unlock('4821');
    expect(during.ok, isFalse);
    expect(during.waitSeconds, 30);
    now = now.add(const Duration(seconds: 31));
    expect((await s.unlock('0000')).waitSeconds, 60);
    now = now.add(const Duration(seconds: 61));
    expect((await s.unlock('0000')).waitSeconds, 120);
    for (var i = 0; i < 10; i++) {
      now = now.add(const Duration(minutes: 20));
      await s.unlock('0000');
    }
    now = now.add(const Duration(minutes: 20));
    expect((await s.unlock('0000')).waitSeconds, 900);
    now = now.add(const Duration(minutes: 16));
    expect((await s.unlock('4821')).ok, isTrue);
    // A right PIN resets the count.
    s.lock();
    expect((await s.unlock('0000')).waitSeconds, 0);
  });

  test('LOCK-4 restarting the app does not reset the wait', () async {
    final s = make();
    await s.setPin('4821');
    for (var i = 0; i < 5; i++) {
      await s.unlock('0000');
    }
    final again = make();
    await again.load();
    expect((await again.unlock('4821')).waitSeconds, 30);
  });

  test('LOCK-5 opens locked when on, straight in when off', () async {
    final s = make();
    await s.load();
    expect(s.locked, isFalse);
    await s.setPin('4821');
    final next = make();
    await next.load();
    expect(next.enabled, isTrue);
    expect(next.locked, isTrue);
  });

  test('LOCK-6 a long trip to the background locks, a short one does not', () async {
    final s = make();
    await s.setPin('4821');
    await s.unlock('4821');
    await s.setDelay(30);
    s.backgrounded();
    now = now.add(const Duration(seconds: 10));
    s.resumed();
    expect(s.locked, isFalse);
    s.backgrounded();
    now = now.add(const Duration(seconds: 40));
    s.resumed();
    expect(s.locked, isTrue);
    await s.unlock('4821');
    await s.setDelay(0);
    s.backgrounded();
    s.resumed();
    expect(s.locked, isTrue);
  });

  test('LOCK-6 with the lock off nothing locks', () async {
    final s = make();
    await s.load();
    s.backgrounded();
    now = now.add(const Duration(hours: 1));
    s.resumed();
    expect(s.locked, isFalse);
  });

  test('LOCK-7 biometrics need support and fall back to the PIN', () async {
    final s = make();
    await s.setPin('4821');
    bio.has = false;
    expect(await s.enableBiometrics(), isFalse);
    expect(s.biometricsEnabled, isFalse);
    bio.has = true;
    expect(await s.enableBiometrics(), isTrue);
    s.lock();
    bio.pass = false;
    expect(await s.unlockWithBiometrics(), isFalse);
    expect(s.locked, isTrue);
    expect((await s.unlock('4821')).ok, isTrue);
    s.lock();
    bio.pass = true;
    expect(await s.unlockWithBiometrics(), isTrue);
    expect(s.locked, isFalse);
  });

  test('LOCK-7 biometrics do nothing when not enabled', () async {
    final s = make();
    await s.setPin('4821');
    s.lock();
    expect(await s.unlockWithBiometrics(), isFalse);
    expect(s.locked, isTrue);
  });

  test('LOCK-8 turning off or changing the PIN needs the current PIN', () async {
    final s = make();
    await s.setPin('4821');
    expect(await s.disable('0000'), isFalse);
    expect(s.enabled, isTrue);
    expect(await s.changePin('0000', '5555'), isFalse);
    expect(await s.changePin('4821', '5555'), isTrue);
    s.lock();
    expect((await s.unlock('4821')).ok, isFalse);
    expect((await s.unlock('5555')).ok, isTrue);
    expect(await s.disable('5555'), isTrue);
    expect(s.enabled, isFalse);
    expect(s.locked, isFalse);
    expect(await store.read(LockService.storageKey), isNull);
  });
}
