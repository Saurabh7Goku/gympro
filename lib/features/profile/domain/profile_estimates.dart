import '../../../core/units/fitness_calculations.dart';

class ProfileEstimates {
  static FitnessEstimate calculate({
    required int age,
    required double heightCm,
    required double weightKg,
    required FormulaSex formulaSex,
    int? restingHeartRate,
    double activityFactor = 1.2,
  }) => FitnessCalculations.estimate(
    age: age,
    heightCm: heightCm,
    weightKg: weightKg,
    formulaSex: formulaSex,
    restingHeartRate: restingHeartRate,
    activityFactor: activityFactor,
  );
}
