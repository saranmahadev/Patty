import 'package:local_auth/local_auth.dart';

/// Fingerprint or face unlock, behind a seam so tests use a fake.
abstract class BiometricAuth {
  Future<bool> available();
  Future<bool> authenticate(String reason);
}

class LocalAuthBiometrics implements BiometricAuth {
  LocalAuthBiometrics([LocalAuthentication? a])
    : _a = a ?? LocalAuthentication();
  final LocalAuthentication _a;

  @override
  Future<bool> available() async {
    try {
      if (!await _a.canCheckBiometrics) return false;
      return (await _a.getAvailableBiometrics()).isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> authenticate(String reason) async {
    try {
      return await _a.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(biometricOnly: true),
      );
    } catch (_) {
      return false;
    }
  }
}
