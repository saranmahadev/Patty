import 'package:flutter/services.dart';

/// Whether Android lets Patty run in the background, behind a seam so tests
/// use a fake. Asking opens the system dialog directly; the user decides.
abstract class BatteryOptimizer {
  /// True when Patty is already exempt from battery optimisation.
  Future<bool> isExempt();

  /// Opens the system dialog. Call [isExempt] afterwards for the outcome.
  Future<void> requestExemption();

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
  Future<void> requestExemption() async {
    try {
      await _channel.invokeMethod<void>('requestExemption');
    } on PlatformException {
      // The system dialog was unavailable; the status row says so.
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
