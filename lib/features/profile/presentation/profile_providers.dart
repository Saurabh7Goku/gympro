import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/profile_repository.dart';
import '../domain/user_profile.dart';
import '../../auth/presentation/auth_providers.dart';

part 'profile_providers.g.dart';

@Riverpod(keepAlive: true)
ProfileRepository profileRepository(Ref ref) =>
    FirestoreProfileRepository(FirebaseFirestore.instance);

@riverpod
Stream<UserProfile?> currentProfile(Ref ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(null);
  return ref.watch(profileRepositoryProvider).watch(user.uid);
}

@riverpod
Stream<Map<String, dynamic>> currentConsents(Ref ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(const {});
  return FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid)
      .snapshots()
      .map(
        (snapshot) => Map<String, dynamic>.from(
          snapshot.data()?['consents'] as Map? ?? const {},
        ),
      );
}

@riverpod
Stream<Map<String, dynamic>> currentPreferences(Ref ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(const {});
  return ref.watch(profileRepositoryProvider).watchPreferences(user.uid);
}
