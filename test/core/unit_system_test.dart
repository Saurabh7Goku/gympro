import 'package:flutter_test/flutter_test.dart';
import 'package:fitforge_ai/core/units/unit_system.dart';

void main() {
  test('unit conversions round trip without changing canonical precision', () {
    expect(Units.poundsToKg(150), closeTo(68.0388555, 0.000001));
    expect(Units.kgToPounds(Units.poundsToKg(150)), closeTo(150, 0.000001));
    expect(Units.inchesToCm(70), 177.8);
    expect(Units.cmToInches(Units.inchesToCm(70)), closeTo(70, 0.000001));
    expect(Units.milesToKm(5), closeTo(8.04672, 0.000001));
  });
}
