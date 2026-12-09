import 'package:patty/lock/biometric_auth.dart';

class FakeBio implements BiometricAuth {
  FakeBio({this.has = true, this.pass = true});
  bool has, pass;
  @override
  Future<bool> available() async => has;
  @override
  Future<bool> authenticate(String reason) async => pass;
}
