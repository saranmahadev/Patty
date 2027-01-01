import 'package:patty/reminders/battery_optimizer.dart';

class FakeBattery implements BatteryOptimizer {
  FakeBattery({this.exempt = false, this.grantsOnRequest = true});
  bool exempt;
  bool grantsOnRequest;
  int requests = 0;
  int settingsOpened = 0;

  @override
  Future<bool> isExempt() async => exempt;

  @override
  Future<void> openAppSettings() async => settingsOpened++;

  @override
  Future<void> openBatterySettings() async {
    requests++;
    if (grantsOnRequest) exempt = true;
  }
}
