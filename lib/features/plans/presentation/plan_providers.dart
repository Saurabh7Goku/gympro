import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/exercise_catalogue_repository.dart';
import '../data/plan_generation_service.dart';
import '../data/plan_repository.dart';
import '../../auth/presentation/auth_providers.dart';

part 'plan_providers.g.dart';

@Riverpod(keepAlive: true)
PlanRepository planRepository(Ref ref) =>
    FirestorePlanRepository(FirebaseFirestore.instance);

@Riverpod(keepAlive: true)
ExerciseCatalogueRepository exerciseCatalogueRepository(Ref ref) =>
    ExerciseCatalogueRepository(FirebaseFirestore.instance);

@Riverpod(keepAlive: true)
PlanGenerationService planGenerationService(Ref ref) => PlanGenerationService(
  ref.watch(exerciseCatalogueRepositoryProvider),
  ref.watch(planRepositoryProvider),
);

@riverpod
Stream<List<PlanRecord>> currentPlans(Ref ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(const []);
  return ref.watch(planRepositoryProvider).watchPlans(user.uid);
}
