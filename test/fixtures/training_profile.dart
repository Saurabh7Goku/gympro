import 'package:fitforge_ai/core/units/unit_system.dart';
import 'package:fitforge_ai/core/units/fitness_calculations.dart';
import 'package:fitforge_ai/features/profile/domain/user_profile.dart';

const profile = UserProfile(
  schemaVersion: 1,
  displayName: 'Alex Morgan',
  age: 30,
  heightCm: 175,
  weightKg: 75,
  units: UnitSystem.metric,
  goal: 'general_fitness',
  experience: 'beginner',
  trainingMonths: 3,
  currentFrequency: 2,
  trainingDays: 3,
  preferredWeekdays: [1, 3, 5],
  sessionMinutes: 45,
  preferredReminderTime: '18:00',
  equipment: ['bodyweight'],
  cardioPreferences: ['walking'],
  continuousJogMinutes: 10,
  priorityMuscles: [],
  formulaSex: FormulaSex.notProvided,
  readinessAcknowledged: true,
  readinessFlag: false,
  limitations: '',
  aiProcessingConsent: true,
  locationConsent: false,
  healthDataConsent: false,
);
