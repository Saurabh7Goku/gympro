import 'package:flutter_test/flutter_test.dart';
import 'package:fitforge_ai/core/units/fitness_calculations.dart';

void main() {
  group('FitnessCalculations', () {
    test(
      'computes BMI, Mifflin–St Jeor BMR, and Tanaka maximum heart rate',
      () {
        final estimate = FitnessCalculations.estimate(
          age: 30,
          heightCm: 175,
          weightKg: 70,
          formulaSex: FormulaSex.male,
          activityFactor: 1.55,
        );
        expect(estimate.bmi, closeTo(22.857, 0.001));
        expect(estimate.bmrKcal, closeTo(1648.75, 0.001));
        expect(estimate.tdeeKcal, closeTo(2555.5625, 0.001));
        expect(estimate.maxHeartRate, 187);
        expect(estimate.heartRateZones, hasLength(5));
      },
    );

    test('uses Karvonen reserve when resting heart rate is supplied', () {
      final estimate = FitnessCalculations.estimate(
        age: 30,
        heightCm: 175,
        weightKg: 70,
        formulaSex: FormulaSex.notProvided,
        restingHeartRate: 60,
      );
      expect(estimate.bmrKcal, isNull);
      expect(estimate.heartRateZones[1].lowerBpm, 136);
      expect(estimate.heartRateZones[1].upperBpm, 149);
      expect(estimate.zone2Bpm, estimate.heartRateZones[1].lowerBpm);
    });

    test('rejects unsupported age and invalid resting heart rate', () {
      expect(
        () => FitnessCalculations.estimate(
          age: 17,
          heightCm: 175,
          weightKg: 70,
          formulaSex: FormulaSex.notProvided,
        ),
        throwsArgumentError,
      );
      expect(
        () => FitnessCalculations.estimate(
          age: 30,
          heightCm: 175,
          weightKg: 70,
          restingHeartRate: 121,
          formulaSex: FormulaSex.notProvided,
        ),
        throwsArgumentError,
      );
    });
  });
}
