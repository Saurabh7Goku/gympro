enum FormulaSex { male, female, notProvided }

class FitnessEstimate {
  const FitnessEstimate({
    this.bmi,
    this.bmrKcal,
    this.tdeeKcal,
    this.maxHeartRate,
    this.zone2Bpm,
    this.heartRateZones = const [],
  });
  final double? bmi;
  final double? bmrKcal;
  final double? tdeeKcal;
  final int? maxHeartRate;
  final int? zone2Bpm;
  final List<HeartRateZone> heartRateZones;
}

class HeartRateZone {
  const HeartRateZone({
    required this.zone,
    required this.lowerBpm,
    required this.upperBpm,
  });
  final int zone;
  final int lowerBpm;
  final int upperBpm;
}

class FitnessCalculations {
  static FitnessEstimate estimate({
    required int age,
    required double heightCm,
    required double weightKg,
    required FormulaSex formulaSex,
    double activityFactor = 1.2,
    int? restingHeartRate,
  }) {
    if (age < 18 || age > 80)
      throw ArgumentError.value(age, 'age', 'Supported adult range is 18–80.');
    if (!heightCm.isFinite ||
        !weightKg.isFinite ||
        heightCm <= 0 ||
        weightKg <= 0)
      throw ArgumentError('Height and weight must be positive finite values.');
    if (!activityFactor.isFinite)
      throw ArgumentError.value(
        activityFactor,
        'activityFactor',
        'Must be finite.',
      );
    final bmi = weightKg / ((heightCm / 100) * (heightCm / 100));
    final coefficient = switch (formulaSex) {
      FormulaSex.male => 5.0,
      FormulaSex.female => -161.0,
      FormulaSex.notProvided => null,
    };
    final double? bmr = coefficient == null
        ? null
        : (10.0 * weightKg + 6.25 * heightCm - 5.0 * age + coefficient)
              .toDouble();
    final double? tdee = bmr == null
        ? null
        : (bmr * activityFactor.clamp(1.2, 1.9)).toDouble();
    final maxHr = (208 - (0.7 * age)).round(); // Tanaka estimate
    if (restingHeartRate != null &&
        (restingHeartRate < 30 ||
            restingHeartRate > 120 ||
            restingHeartRate >= maxHr)) {
      throw ArgumentError.value(
        restingHeartRate,
        'restingHeartRate',
        'Use a resting heart rate from 30 bpm up to the estimated maximum heart rate.',
      );
    }
    final reserve = restingHeartRate == null
        ? maxHr.toDouble()
        : (maxHr - restingHeartRate).toDouble();
    final lowerFractions = [0.5, 0.6, 0.7, 0.8, 0.9];
    final upperFractions = [0.6, 0.7, 0.8, 0.9, 1.0];
    int bpm(double fraction) =>
        (restingHeartRate == null
                ? reserve * fraction
                : restingHeartRate + reserve * fraction)
            .round();
    final zones = [
      for (var index = 0; index < lowerFractions.length; index++)
        HeartRateZone(
          zone: index + 1,
          lowerBpm: bpm(lowerFractions[index]),
          upperBpm: bpm(upperFractions[index]),
        ),
    ];
    return FitnessEstimate(
      bmi: bmi,
      bmrKcal: bmr,
      tdeeKcal: tdee,
      maxHeartRate: maxHr,
      zone2Bpm: zones[1].lowerBpm,
      heartRateZones: zones,
    );
  }
}
