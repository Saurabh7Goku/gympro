import 'dart:math' as math;

import '../core/dates.dart';

/// Epley estimate. Above 12 reps the formula drifts, so it returns null.
double? estimatedMax(double kg, int reps) {
  if (kg <= 0 || reps < 1 || reps > 12) return null;
  return reps == 1 ? kg : kg * (1 + reps / 30);
}

/// Plates for one side of the bar, heaviest first. [left] is what the
/// available plates could not make up.
({List<double> plates, double left}) platesPerSide(double total, {double bar = 20}) {
  var side = (total - bar) / 2;
  final out = <double>[];
  if (side <= 0) return (plates: out, left: 0);
  for (final p in const [25.0, 20.0, 15.0, 10.0, 5.0, 2.5, 1.25]) {
    while (side >= p - 1e-9) {
      out.add(p);
      side -= p;
    }
  }
  return (plates: out, left: side < 1e-6 ? 0 : side);
}

enum Goal {
  lose('Lose fat'), maintain('Stay fit'), gain('Build muscle');

  const Goal(this.label);
  final String label;
  static Goal of(String? s) => values.firstWhere((g) => g.name == s, orElse: () => maintain);
}

enum Activity {
  light('Mostly sitting', 1.375), moderate('On my feet a lot', 1.55), high('Physical job', 1.725);

  const Activity(this.label, this.factor);
  final String label;
  final double factor;
  static Activity of(String? s) => values.firstWhere((g) => g.name == s, orElse: () => light);
}

class Targets {
  const Targets({required this.kcal, required this.protein, required this.carbs, required this.fat, required this.waterMl});
  final int kcal, protein, carbs, fat, waterMl;
  static const fallback = Targets(kcal: 2000, protein: 100, carbs: 250, fat: 65, waterMl: 2500);
}

/// Mifflin-St Jeor with an activity factor. The deficit is 15% and never goes
/// below 1200 kcal (1500 for men). Under 18s get no deficit.
Targets dailyTargets({required double weightKg, required double heightCm, required int age, required bool male, required Goal goal, required Activity activity}) {
  final rest = 10 * weightKg + 6.25 * heightCm - 5 * age + (male ? 5 : -161);
  final burn = rest * activity.factor;
  final wanted = switch (goal) {
    Goal.lose when age >= 18 => burn * .85,
    Goal.gain => burn * 1.1,
    _ => burn,
  };
  final kcal = math.max(wanted, male ? 1500.0 : 1200.0);
  // Extra body fat should not inflate the protein target.
  final refWeight = math.min(weightKg, 27 * math.pow(heightCm / 100, 2).toDouble());
  final protein = refWeight * (goal == Goal.maintain ? 1.4 : 1.8);
  final fat = kcal * .27 / 9;
  final carbs = math.max(0.0, (kcal - protein * 4 - fat * 9) / 4);
  int near(double v, int step) => (v / step).round() * step;
  return Targets(kcal: near(kcal, 10), protein: near(protein, 5), carbs: near(carbs, 5), fat: near(fat, 5),
      waterMl: near((weightKg * 35).clamp(1500, 4000).toDouble(), 250));
}

double bmi(double kg, double cm) => kg / math.pow(cm / 100, 2);

/// Consecutive weeks, ending this week or last, with at least [perWeek] days.
int weekStreak(Iterable<String> days, {int perWeek = 2, DateTime? now}) {
  final today = now ?? DateTime.now();
  final perMonday = <String, Set<String>>{};
  for (final d in days) {
    final date = parseDay(d);
    if (date != null) (perMonday[dayKey(mondayOf(date))] ??= {}).add(d);
  }
  var week = mondayOf(today);
  bool hit() => (perMonday[dayKey(week)]?.length ?? 0) >= perWeek;
  // The current week still has time, so it only counts once reached.
  if (!hit()) week = addDays(week, -7);
  var n = 0;
  while (hit()) {
    n++;
    week = addDays(week, -7);
  }
  return n;
}

/// Points reward turning up and finishing sets, with extra for a new best.
int workoutPoints({int sets = 0, int records = 0, int cardioMinutes = 0}) => 50 + sets * 5 + records * 25 + cardioMinutes.clamp(0, 90);

const pointsPerLevel = 400;
({int level, int into}) levelOf(int points) => (level: points ~/ pointsPerLevel + 1, into: points % pointsPerLevel);
