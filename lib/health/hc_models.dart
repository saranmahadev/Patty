import '../domain/log.dart';
import '../domain/log_type.dart';

/// The kinds of data exchanged with Health Connect. Mood is not among them:
/// Health Connect has no equivalent, so mood stays on the phone.
enum HcType { weight, water, sleep, workout, food }

enum HcAvailability { available, notInstalled, unsupported }

/// One record on its way to or from Health Connect.
class HcRecord {
  const HcRecord({
    required this.type,
    required this.externalId,
    required this.origin,
    this.originName,
    required this.start,
    required this.end,
    this.version = 0,
    this.kg,
    this.bodyFatPct,
    this.ml,
    this.name,
    this.kind,
    this.distanceKm,
    this.meal,
    this.nutrition,
  });

  final HcType type;

  /// Patty's log id for records it wrote; Health Connect's id for the rest.
  final String externalId;

  /// The package that wrote the record, and a readable name for it.
  final String origin;
  final String? originName;
  final DateTime start, end; // UTC
  final int version;
  final double? kg, bodyFatPct, distanceKm;
  final int? ml;
  final String? name;
  final WorkoutKind? kind;
  final MealType? meal;
  final Nutrition? nutrition;

  Map<String, dynamic> toJson() => {
    'type': type.name,
    'id': externalId,
    'origin': origin,
    'originName': originName,
    'startMs': start.millisecondsSinceEpoch,
    'endMs': end.millisecondsSinceEpoch,
    'version': version,
    'kg': kg,
    'bodyFatPct': bodyFatPct,
    'ml': ml,
    'name': name,
    'kind': kind?.name,
    'distanceKm': distanceKm,
    'meal': meal?.name,
    if (nutrition != null)
      'nutrition': {
        'kcal': nutrition!.kcal,
        'protein': nutrition!.protein,
        'carbs': nutrition!.carbs,
        'fat': nutrition!.fat,
        'fiber': nutrition!.fiber,
      },
  };

  static HcRecord fromJson(Map<dynamic, dynamic> j) {
    double? d(String k) => (j[k] as num?)?.toDouble();
    final n = j['nutrition'] as Map?;
    double nd(String k) => (n?[k] as num?)?.toDouble() ?? 0;
    return HcRecord(
      type: HcType.values.firstWhere((t) => t.name == j['type']),
      externalId: j['id'] as String,
      origin: (j['origin'] as String?) ?? '',
      originName: j['originName'] as String?,
      start: DateTime.fromMillisecondsSinceEpoch(
        (j['startMs'] as num).toInt(),
        isUtc: true,
      ),
      end: DateTime.fromMillisecondsSinceEpoch(
        (j['endMs'] as num).toInt(),
        isUtc: true,
      ),
      version: (j['version'] as num?)?.toInt() ?? 0,
      kg: d('kg'),
      bodyFatPct: d('bodyFatPct'),
      ml: (j['ml'] as num?)?.toInt(),
      name: j['name'] as String?,
      kind: WorkoutKind.values.where((k) => k.name == j['kind']).firstOrNull,
      distanceKm: d('distanceKm'),
      meal: MealType.values.where((m) => m.name == j['meal']).firstOrNull,
      nutrition: n == null
          ? null
          : Nutrition(
              kcal: nd('kcal'),
              protein: nd('protein'),
              carbs: nd('carbs'),
              fat: nd('fat'),
              fiber: nd('fiber'),
            ),
    );
  }
}
