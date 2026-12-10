import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/units/unit_system.dart';
import '../../../core/units/fitness_calculations.dart';

part 'user_profile.freezed.dart';
part 'user_profile.g.dart';

@freezed
abstract class UserProfile with _$UserProfile {
  const factory UserProfile({
    required int schemaVersion,
    required String displayName,
    required int age,
    required double heightCm,
    required double weightKg,
    required UnitSystem units,
    required String goal,
    required String experience,
    required int trainingMonths,
    required int currentFrequency,
    required int trainingDays,
    required List<int> preferredWeekdays,
    required int sessionMinutes,
    required String preferredReminderTime,
    @Default('Etc/UTC') String timezoneId,
    required List<String> equipment,
    required List<String> cardioPreferences,
    required int? continuousJogMinutes,
    required List<String> priorityMuscles,
    required FormulaSex formulaSex,
    required bool readinessAcknowledged,
    required bool readinessFlag,
    required String limitations,
    required bool aiProcessingConsent,
    required bool locationConsent,
    required bool healthDataConsent,
    double? targetWeightKg,
    String? dietPreference,
    double? restingHeartRate,
    double? bodyFatPercent,
    String? targetDate,
    double? sleepAverageHours,
    String? activityOutsideTraining,
    Map<String, double>? baselineMeasurements,
  }) = _UserProfile;

  factory UserProfile.fromJson(Map<String, dynamic> json) =>
      _$UserProfileFromJson(json);
}
