import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/habit_repository.dart';

final habitRepositoryProvider = Provider<HabitRepository>(
  (ref) => HabitRepository(FirebaseFirestore.instance),
);
final habitGoalsProvider = StreamProvider.family<List<HabitGoal>, String>(
  (ref, uid) => ref.watch(habitRepositoryProvider).watchGoals(uid),
);
final habitCheckInsProvider = StreamProvider.family<List<HabitCheckIn>, String>(
  (ref, uid) => ref.watch(habitRepositoryProvider).watchRecentCheckIns(uid),
);
