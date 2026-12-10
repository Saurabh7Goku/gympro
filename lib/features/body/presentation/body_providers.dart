import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../auth/presentation/auth_providers.dart';
import '../data/body_repository.dart';

part 'body_providers.g.dart';

@Riverpod(keepAlive: true)
BodyRepository bodyRepository(Ref ref) => FirestoreBodyRepository(
  FirebaseFirestore.instance,
  FirebaseStorage.instance,
);

@riverpod
Stream<List<BodyMetricEntry>> bodyMetrics(Ref ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(const []);
  return ref.watch(bodyRepositoryProvider).watchMetrics(user.uid);
}

@riverpod
Stream<List<ProgressPhoto>> progressPhotos(Ref ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(const []);
  return ref.watch(bodyRepositoryProvider).watchPhotos(user.uid);
}
