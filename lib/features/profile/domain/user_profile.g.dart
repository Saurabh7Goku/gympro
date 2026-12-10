// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_profile.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_UserProfile _$UserProfileFromJson(Map<String, dynamic> json) => _UserProfile(
  schemaVersion: (json['schemaVersion'] as num).toInt(),
  displayName: json['displayName'] as String,
  age: (json['age'] as num).toInt(),
  heightCm: (json['heightCm'] as num).toDouble(),
  weightKg: (json['weightKg'] as num).toDouble(),
  units: $enumDecode(_$UnitSystemEnumMap, json['units']),
  goal: json['goal'] as String,
  experience: json['experience'] as String,
  trainingMonths: (json['trainingMonths'] as num).toInt(),
  currentFrequency: (json['currentFrequency'] as num).toInt(),
  trainingDays: (json['trainingDays'] as num).toInt(),
  preferredWeekdays: (json['preferredWeekdays'] as List<dynamic>)
      .map((e) => (e as num).toInt())
      .toList(),
  sessionMinutes: (json['sessionMinutes'] as num).toInt(),
  preferredReminderTime: json['preferredReminderTime'] as String,
  timezoneId: json['timezoneId'] as String? ?? 'Etc/UTC',
  equipment: (json['equipment'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
  cardioPreferences: (json['cardioPreferences'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
  continuousJogMinutes: (json['continuousJogMinutes'] as num?)?.toInt(),
  priorityMuscles: (json['priorityMuscles'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
  formulaSex: $enumDecode(_$FormulaSexEnumMap, json['formulaSex']),
  readinessAcknowledged: json['readinessAcknowledged'] as bool,
  readinessFlag: json['readinessFlag'] as bool,
  limitations: json['limitations'] as String,
  aiProcessingConsent: json['aiProcessingConsent'] as bool,
  locationConsent: json['locationConsent'] as bool,
  healthDataConsent: json['healthDataConsent'] as bool,
  targetWeightKg: (json['targetWeightKg'] as num?)?.toDouble(),
  dietPreference: json['dietPreference'] as String?,
  restingHeartRate: (json['restingHeartRate'] as num?)?.toDouble(),
  bodyFatPercent: (json['bodyFatPercent'] as num?)?.toDouble(),
  targetDate: json['targetDate'] as String?,
  sleepAverageHours: (json['sleepAverageHours'] as num?)?.toDouble(),
  activityOutsideTraining: json['activityOutsideTraining'] as String?,
  baselineMeasurements: (json['baselineMeasurements'] as Map<String, dynamic>?)
      ?.map((k, e) => MapEntry(k, (e as num).toDouble())),
);

Map<String, dynamic> _$UserProfileToJson(_UserProfile instance) =>
    <String, dynamic>{
      'schemaVersion': instance.schemaVersion,
      'displayName': instance.displayName,
      'age': instance.age,
      'heightCm': instance.heightCm,
      'weightKg': instance.weightKg,
      'units': _$UnitSystemEnumMap[instance.units]!,
      'goal': instance.goal,
      'experience': instance.experience,
      'trainingMonths': instance.trainingMonths,
      'currentFrequency': instance.currentFrequency,
      'trainingDays': instance.trainingDays,
      'preferredWeekdays': instance.preferredWeekdays,
      'sessionMinutes': instance.sessionMinutes,
      'preferredReminderTime': instance.preferredReminderTime,
      'timezoneId': instance.timezoneId,
      'equipment': instance.equipment,
      'cardioPreferences': instance.cardioPreferences,
      'continuousJogMinutes': instance.continuousJogMinutes,
      'priorityMuscles': instance.priorityMuscles,
      'formulaSex': _$FormulaSexEnumMap[instance.formulaSex]!,
      'readinessAcknowledged': instance.readinessAcknowledged,
      'readinessFlag': instance.readinessFlag,
      'limitations': instance.limitations,
      'aiProcessingConsent': instance.aiProcessingConsent,
      'locationConsent': instance.locationConsent,
      'healthDataConsent': instance.healthDataConsent,
      'targetWeightKg': instance.targetWeightKg,
      'dietPreference': instance.dietPreference,
      'restingHeartRate': instance.restingHeartRate,
      'bodyFatPercent': instance.bodyFatPercent,
      'targetDate': instance.targetDate,
      'sleepAverageHours': instance.sleepAverageHours,
      'activityOutsideTraining': instance.activityOutsideTraining,
      'baselineMeasurements': instance.baselineMeasurements,
    };

const _$UnitSystemEnumMap = {
  UnitSystem.metric: 'metric',
  UnitSystem.imperial: 'imperial',
};

const _$FormulaSexEnumMap = {
  FormulaSex.male: 'male',
  FormulaSex.female: 'female',
  FormulaSex.notProvided: 'notProvided',
};
