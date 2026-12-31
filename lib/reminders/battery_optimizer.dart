import 'package:flutter/services.dart';

/// Whether Android lets Patty run in the background, behind a seam so tests
/// use a fake. Patty can only open the phone's settings; the user decides.
abstract class BatteryOptimizer {
  /// True when Patty is already exempt from battery optimisation.
  Future<bool> isExempt();

  /// Opens the phone's battery optimisation list. Call [isExempt] when the
  /// app comes back for the outcome.
  Future<void> openBatterySettings();

  /// Opens Patty's page in the phone's settings, where maker-specific
  /// background and auto-start lists can be reached.
  Future<void> openAppSettings();
}

class SystemBatteryOptimizer implements BatteryOptimizer {
  static const _channel = MethodChannel('patty/battery');

  @override
  Future<bool> isExempt() async {
    try {
      return await _channel.invokeMethod<bool>('isExempt') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> openBatterySettings() async {
    try {
      await _channel.invokeMethod<void>('openBatterySettings');
    } on PlatformException {
      // Nothing to open; the status row still says so.
    } on MissingPluginException {
      // Not running on Android.
    }
  }

  @override
  Future<void> openAppSettings() async {
    try {
      await _channel.invokeMethod<void>('openAppSettings');
    } on PlatformException {
      // Nothing to open.
    } on MissingPluginException {
      // Not running on Android.
    }
  }
}
