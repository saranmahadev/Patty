import 'package:flutter/services.dart';

import 'hc_models.dart';

/// The only door to Health Connect. The real one talks to a small Kotlin
/// layer; tests use a fake, so every rule can be checked without a phone.
abstract class HealthStore {
  /// Records written by this app carry this origin; reads skip them.
  String get ownPackage;

  Future<HcAvailability> availability();

  /// Asks the system for read access to [read] and write access to [write].
  /// True only when everything asked for was granted.
  Future<bool> requestPermissions(Set<HcType> read, Set<HcType> write);

  Future<List<HcRecord>> read(HcType type, DateTime from, DateTime to);

  /// Inserts or replaces by record id (idempotent).
  Future<void> write(List<HcRecord> records);

  Future<void> delete(HcType type, List<String> clientIds);
}

class ChannelHealthStore implements HealthStore {
  ChannelHealthStore([MethodChannel? channel])
    : _c = channel ?? const MethodChannel('patty/health');
  final MethodChannel _c;

  @override
  String get ownPackage => 'in.saranmahadev.patty';

  @override
  Future<HcAvailability> availability() async {
    try {
      final r = await _c.invokeMethod<String>('availability');
      return HcAvailability.values.firstWhere(
        (a) => a.name == r,
        orElse: () => HcAvailability.unsupported,
      );
    } on PlatformException {
      return HcAvailability.unsupported;
    } on MissingPluginException {
      return HcAvailability.unsupported;
    }
  }

  @override
  Future<bool> requestPermissions(Set<HcType> read, Set<HcType> write) async {
    try {
      return await _c.invokeMethod<bool>('requestPermissions', {
            'read': [for (final t in read) t.name],
            'write': [for (final t in write) t.name],
          }) ??
          false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<List<HcRecord>> read(HcType type, DateTime from, DateTime to) async {
    final r = await _c.invokeMethod<List<dynamic>>('read', {
      'type': type.name,
      'fromMs': from.millisecondsSinceEpoch,
      'toMs': to.millisecondsSinceEpoch,
    });
    return [for (final e in r ?? const []) HcRecord.fromJson(e as Map)];
  }

  @override
  Future<void> write(List<HcRecord> records) => _c.invokeMethod('write', {
    'records': [for (final r in records) r.toJson()],
  });

  @override
  Future<void> delete(HcType type, List<String> clientIds) =>
      _c.invokeMethod('delete', {'type': type.name, 'ids': clientIds});
}
