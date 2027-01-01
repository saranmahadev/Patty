import 'package:patty/health/hc_models.dart';
import 'package:patty/health/health_store.dart';

class FakeHealthStore implements HealthStore {
  HcAvailability avail = HcAvailability.available;
  bool grant = true;
  int permissionAsks = 0;
  Set<HcType> askedRead = {}, askedWrite = {};
  final records = <HcRecord>[];
  final written = <HcRecord>[];
  final deleted = <String>[];

  @override
  String get ownPackage => 'in.saranmahadev.patty';

  @override
  Future<HcAvailability> availability() async => avail;

  @override
  Future<bool> requestPermissions(Set<HcType> read, Set<HcType> write) async {
    permissionAsks++;
    askedRead = read;
    askedWrite = write;
    return grant;
  }

  @override
  Future<List<HcRecord>> read(
    HcType type,
    DateTime from,
    DateTime to,
  ) async => [
    for (final r in records)
      if (r.type == type && !r.start.isBefore(from) && !r.start.isAfter(to)) r,
  ];

  @override
  Future<void> write(List<HcRecord> rs) async {
    for (final r in rs) {
      records.removeWhere((e) => e.externalId == r.externalId);
      records.add(r);
      written.add(r);
    }
  }

  @override
  Future<void> delete(HcType type, List<String> clientIds) async {
    for (final id in clientIds) {
      records.removeWhere((e) => e.externalId == id);
      deleted.add(id);
    }
  }
}

HcRecord foreignWeight(
  String id,
  DateTime at,
  double kg, {
  String origin = 'com.scale.app',
  double? fat,
}) => HcRecord(
  type: HcType.weight,
  externalId: id,
  origin: origin,
  originName: 'Scale app',
  start: at,
  end: at,
  kg: kg,
  bodyFatPct: fat,
);
