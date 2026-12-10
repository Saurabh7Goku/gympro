import '../../../core/units/fitness_calculations.dart';
import '../../profile/domain/user_profile.dart';

class NutritionTargets {
  const NutritionTargets({
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.warning,
  });
  final double? calories;
  final double? proteinG;
  final double? carbsG;
  final double? fatG;
  final String? warning;

  static NutritionTargets estimate(UserProfile profile) {
    final activityFactor = switch (profile.activityOutsideTraining) {
      'sedentary' => 1.2,
      'moderate' => 1.55,
      'high' => 1.725,
      _ => 1.375,
    };
    final estimate = FitnessCalculations.estimate(
      age: profile.age,
      heightCm: profile.heightCm,
      weightKg: profile.weightKg,
      formulaSex: profile.formulaSex,
      activityFactor: activityFactor,
    );
    if (estimate.tdeeKcal == null)
      return const NutritionTargets(
        calories: null,
        proteinG: null,
        carbsG: null,
        fatG: null,
        warning: 'A calorie and macro estimate is unavailable without the Mifflin–St Jeor coefficient input.',
      );
    final adjustment = switch (profile.goal) {
      'fat_loss' => -250.0,
      'hypertrophy' => 150.0,
      'recomposition' => -100.0,
      _ => 0.0,
    };
    final calories = estimate.tdeeKcal! + adjustment;
    if (calories < 1200)
      return const NutritionTargets(
        calories: null,
        proteinG: null,
        carbsG: null,
        fatG: null,
        warning: 'The estimated target is below the app’s supported range. Please use professional nutrition guidance.',
      );
    final bodyMass = profile.targetWeightKg ?? profile.weightKg;
    final protein = bodyMass * 1.6;
    final fat = bodyMass * 0.8;
    final carbs = ((calories - protein * 4 - fat * 9) / 4)
        .clamp(0, 800)
        .toDouble();
    return NutritionTargets(
      calories: calories,
      proteinG: protein,
      carbsG: carbs,
      fatG: fat,
      warning:
          'Estimates use ${activityFactor.toStringAsFixed(2)} activity factor, goal adjustment, 1.6 g/kg protein, and 0.8 g/kg fat. Edit with a qualified professional if you have specific needs.',
    );
  }
}
