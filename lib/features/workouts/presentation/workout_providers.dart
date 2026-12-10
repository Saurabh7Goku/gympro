import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../auth/presentation/auth_providers.dart';
import '../data/workout_repository.dart';

part 'workout_providers.g.dart';

@Riverpod(keepAlive: true)
WorkoutRepository workoutRepository(Ref ref) =>
    FirestoreWorkoutRepository(FirebaseFirestore.instance);

@riverpod
Stream<List<WorkoutEntry>> recentWorkouts(Ref ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(const []);
  return ref.watch(workoutRepositoryProvider).watchRecent(user.uid);
}

@riverpod
Stream<WorkoutEntry?> activeWorkout(Ref ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(null);
  return ref.watch(workoutRepositoryProvider).watchActive(user.uid);
}
