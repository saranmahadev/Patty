import 'package:flutter_test/flutter_test.dart';
import 'package:patty/domain/units.dart';

void main() {
  test('UNIT-1 metric and imperial conversions round-trip', () {
    expect(Units.kgToDisplay(100, imperial: true), closeTo(220.46, 0.01));
    expect(
      Units.displayToKg(Units.kgToDisplay(80, imperial: true), imperial: true),
      closeTo(80, 1e-9),
    );
    expect(Units.cmToDisplay(2.54, imperial: true), closeTo(1, 1e-9));
    expect(Units.kgToDisplay(80, imperial: false), 80);
  });

  test('UNIT-2 text helpers', () {
    expect(Units.num1(95.0), '95');
    expect(Units.num1(95.24), '95.2');
    expect(Units.waterText(1800, imperial: false), '1.8 L');
    expect(Units.waterText(250, imperial: false), '250 ml');
    expect(Units.duration(440), '7h 20m');
    expect(Units.duration(60), '1h');
    expect(Units.duration(35), '35m');
  });
}
