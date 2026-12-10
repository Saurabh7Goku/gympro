import 'package:cloud_firestore/cloud_firestore.dart';

class WeeklyReview {
  const WeeklyReview({
    required this.id,
    required this.weekStart,
    required this.weekEnd,
    required this.wins,
    required this.concerns,
    required this.nextWeekFocus,
    required this.tips,
    required this.stats,
    required this.pending,
  });
  final String id;
  final String weekStart;
  final String weekEnd;
  final List<String> wins;
  final List<String> concerns;
  final String nextWeekFocus;
  final List<String> tips;
  final Map<String, dynamic> stats;
  final bool pending;

  factory WeeklyReview.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final payload = doc.data()['payload'] as Map? ?? const {};
    return WeeklyReview(
      id: doc.id,
      weekStart: payload['weekStart'] as String? ?? '',
      weekEnd: payload['weekEnd'] as String? ?? '',
      wins: List<String>.from(payload['wins'] as List? ?? const []),
      concerns: List<String>.from(payload['concerns'] as List? ?? const []),
      nextWeekFocus: payload['nextWeekFocus'] as String? ?? '',
      tips: List<String>.from(payload['tips'] as List? ?? const []),
      stats: Map<String, dynamic>.from(payload['stats'] as Map? ?? const {}),
      pending: doc.metadata.hasPendingWrites,
    );
  }
}

class InsightsRepository {
  InsightsRepository(this._firestore);
  final FirebaseFirestore _firestore;

  Stream<List<WeeklyReview>> watchReviews(String uid) => _firestore
      .collection('users')
      .doc(uid)
      .collection('insights')
      .orderBy('createdAt', descending: true)
      .limit(20)
      .snapshots(includeMetadataChanges: true)
      .map(
        (snapshot) => snapshot.docs
            .map(WeeklyReview.fromDoc)
            .where((review) => review.id.startsWith('weekly_'))
            .toList(growable: false),
      );
}
