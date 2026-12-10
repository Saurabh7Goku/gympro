import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/coach_repository.dart';
import '../data/coach_service.dart';

final coachRepositoryProvider = Provider<CoachRepository>(
  (ref) => CoachRepository(FirebaseFirestore.instance),
);
final coachServiceProvider = Provider<CoachService>(
  (ref) => CoachService(ref.watch(coachRepositoryProvider)),
);
final coachMessagesProvider = StreamProvider.family<List<CoachMessage>, String>(
  (ref, uid) => ref.watch(coachRepositoryProvider).watchMessages(uid),
);
