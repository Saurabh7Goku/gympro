import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/nutrition_estimate_service.dart';
import '../data/nutrition_repository.dart';
import '../../auth/presentation/auth_providers.dart';

part 'nutrition_providers.g.dart';

@Riverpod(keepAlive: true)
NutritionRepository nutritionRepository(Ref ref) =>
    FirestoreNutritionRepository(FirebaseFirestore.instance);

@Riverpod(keepAlive: true)
NutritionEstimateService nutritionEstimateService(Ref ref) =>
    NutritionEstimateService();

@riverpod
Stream<NutritionDay> nutritionDay(Ref ref, String localDate) {
  final user = ref.watch(authStateProvider).value;
  if (user == null)
    return Stream.value(
      NutritionDay(
        localDate: localDate,
        meals: const [],
        waterMl: 0,
        pending: false,
      ),
    );
  return ref.watch(nutritionRepositoryProvider).watchDay(user.uid, localDate);
}

@riverpod
Stream<List<NutritionDay>> recentNutritionDays(Ref ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(const []);
  return ref.watch(nutritionRepositoryProvider).watchRecentDays(user.uid);
}
