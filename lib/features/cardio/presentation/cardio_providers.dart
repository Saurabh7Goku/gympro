import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/cardio_repository.dart';
import '../../auth/presentation/auth_providers.dart';

part 'cardio_providers.g.dart';

@Riverpod(keepAlive: true)
CardioRepository cardioRepository(Ref ref) => FirestoreCardioRepository(
  FirebaseFirestore.instance,
  FirebaseStorage.instance,
);

@riverpod
Stream<List<CardioEntry>> recentCardioEntries(Ref ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(const []);
  return ref.watch(cardioRepositoryProvider).watchRecent(user.uid);
}
