import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_providers.dart';
import '../data/insights_repository.dart';

final insightsRepositoryProvider = Provider<InsightsRepository>(
  (ref) => InsightsRepository(FirebaseFirestore.instance),
);
final weeklyReviewsProvider = StreamProvider.family<List<WeeklyReview>, String>(
  (ref, uid) => ref.watch(insightsRepositoryProvider).watchReviews(uid),
);
final signedInUidProvider = Provider<String?>(
  (ref) => ref.watch(authStateProvider).value?.uid,
);
