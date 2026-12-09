/// Unit conversions and display. Data is always stored in metric.
class Units {
  Units._();

  static const kgPerLb = 0.45359237;
  static const cmPerIn = 2.54;
  static const mlPerFlOz = 29.5735;

  static double kgToDisplay(double kg, {required bool imperial}) =>
      imperial ? kg / kgPerLb : kg;
  static double displayToKg(double v, {required bool imperial}) =>
      imperial ? v * kgPerLb : v;
  static double cmToDisplay(double cm, {required bool imperial}) =>
      imperial ? cm / cmPerIn : cm;
  static double displayToCm(double v, {required bool imperial}) =>
      imperial ? v * cmPerIn : v;
  static double mlToDisplay(double ml, {required bool imperial}) =>
      imperial ? ml / mlPerFlOz : ml;
  static double displayToMl(double v, {required bool imperial}) =>
      imperial ? v * mlPerFlOz : v;

  static String weightUnit(bool imperial) => imperial ? 'lb' : 'kg';
  static String lengthUnit(bool imperial) => imperial ? 'in' : 'cm';
  static String waterUnit(bool imperial) => imperial ? 'fl oz' : 'ml';

  /// 1 decimal, dropping a trailing .0.
  static String num1(double v) {
    final s = v.toStringAsFixed(1);
    return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
  }

  /// Water as litres when metric and >= 1000 ml, else the base unit.
  static String waterText(num ml, {required bool imperial}) {
    if (imperial) {
      return '${num1(mlToDisplay(ml.toDouble(), imperial: true))} fl oz';
    }
    if (ml >= 1000) return '${num1(ml / 1000)} L';
    return '${ml.round()} ml';
  }

  static String duration(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    if (h == 0) return '${m}m';
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
  }
}
