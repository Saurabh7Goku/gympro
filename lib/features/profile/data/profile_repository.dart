import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/user_profile.dart';

abstract interface class ProfileRepository {
  Future<void> createUser(
    String uid, {
    required String? displayName,
    required String? email,
  });
  Future<Map<String, dynamic>?> loadDraft(String uid);
  Stream<UserProfile?> watch(String uid);
  Future<void> saveOnboarding(String uid, UserProfile profile);
  Future<void> saveConsent(String uid, String consent, bool enabled);
  Future<void> saveDraft(String uid, Map<String, dynamic> draft);
  Future<void> saveReminderPreference(String uid, bool enabled);
  Future<void> saveThemePreference(String uid, String theme);
  Future<void> saveWeeklyReviewPreference(String uid, bool enabled);
  Stream<Map<String, dynamic>> watchPreferences(String uid);
}

class FirestoreProfileRepository implements ProfileRepository {
  FirestoreProfileRepository(this._firestore);
  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _user(String uid) =>
      _firestore.collection('users').doc(uid);

  @override
  Future<void> createUser(
    String uid, {
    required String? displayName,
    required String? email,
  }) => _user(uid).set({
    'schemaVersion': 1,
    'displayName': displayName ?? '',
    'email': email,
    'createdAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
    'onboardingComplete': false,
    'deletionState': 'active',
    'preferences': {'units': 'metric', 'theme': 'system'},
    'consents': {
      'analytics': false,
      'aiProcessing': false,
      'health': false,
      'location': false,
    },
  }, SetOptions(merge: true));

  @override
  Stream<UserProfile?> watch(String uid) =>
      _user(uid).snapshots().map((snapshot) {
        final data = snapshot.data()?['profile'];
        if (data is! Map<String, dynamic>) return null;
        return UserProfile.fromJson(data);
      });

  @override
  Future<Map<String, dynamic>?> loadDraft(String uid) async {
    final snapshot = await _user(uid).get();
    final value = snapshot.data()?['onboardingDraft'];
    return value is Map<String, dynamic> ? value : null;
  }

  @override
  Future<void> saveOnboarding(String uid, UserProfile profile) async {
    final readinessComplete = profile.readinessAcknowledged;
    await _user(uid).update({
      'displayName': profile.displayName,
      'profile': profile.toJson(),
      'onboardingComplete': readinessComplete,
      'consents.aiProcessing': profile.aiProcessingConsent,
      'consents.location': profile.locationConsent,
      'consents.health': profile.healthDataConsent,
      'updatedAt': FieldValue.serverTimestamp(),
      'onboardingDraft': FieldValue.delete(),
    });
  }

  @override
  Future<void> saveConsent(String uid, String consent, bool enabled) async {
    if (!{'analytics', 'aiProcessing', 'location', 'health'}.contains(consent))
      throw ArgumentError.value(consent, 'consent');
    await _user(uid).update({
      'consents.$consent': enabled,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> saveDraft(String uid, Map<String, dynamic> draft) => _user(uid)
      .set({
        'schemaVersion': 1,
        'onboardingDraft': draft,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

  @override
  Future<void> saveReminderPreference(String uid, bool enabled) => _user(uid)
      .update({
        'preferences.remindersEnabled': enabled,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  @override
  Future<void> saveThemePreference(String uid, String theme) {
    if (!{'system', 'light', 'dark'}.contains(theme))
      throw ArgumentError.value(theme, 'theme');
    return _user(uid).update({
      'preferences.theme': theme,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> saveWeeklyReviewPreference(String uid, bool enabled) =>
      _user(uid).update({
        'preferences.weeklyReviewEnabled': enabled,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  @override
  Stream<Map<String, dynamic>> watchPreferences(String uid) => _user(uid)
      .snapshots()
      .map(
        (snapshot) => Map<String, dynamic>.from(
          snapshot.data()?['preferences'] as Map? ?? const {},
        ),
      );
}
