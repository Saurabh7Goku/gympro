import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

class NutritionMeal {
  const NutritionMeal({
    required this.id,
    required this.name,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.loggedAt,
    this.assumptions = const [],
    this.uncertainty,
    this.sourceMealId,
  });
  final String id;
  final String name;
  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final DateTime loggedAt;
  final List<String> assumptions;
  final String? uncertainty;
  final String? sourceMealId;
  factory NutritionMeal.fromMap(Map<String, dynamic> map) => NutritionMeal(
    id: map['id'] as String,
    name: map['name'] as String? ?? 'Meal',
    calories: (map['calories'] as num? ?? 0).toDouble(),
    proteinG: (map['proteinG'] as num? ?? 0).toDouble(),
    carbsG: (map['carbsG'] as num? ?? 0).toDouble(),
    fatG: (map['fatG'] as num? ?? 0).toDouble(),
    loggedAt:
        DateTime.tryParse(map['loggedAt'] as String? ?? '') ?? DateTime.now(),
    assumptions: List<String>.from(map['assumptions'] as List? ?? const []),
    uncertainty: map['uncertainty'] as String?,
    sourceMealId: map['sourceMealId'] as String?,
  );
  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'calories': calories,
    'proteinG': proteinG,
    'carbsG': carbsG,
    'fatG': fatG,
    'loggedAt': loggedAt.toUtc().toIso8601String(),
    'assumptions': assumptions,
    'uncertainty': uncertainty,
    if (sourceMealId != null) 'sourceMealId': sourceMealId,
  };
}

class NutritionDay {
  const NutritionDay({
    required this.localDate,
    required this.meals,
    required this.waterMl,
    required this.pending,
  });
  final String localDate;
  final List<NutritionMeal> meals;
  final int waterMl;
  final bool pending;
  double get calories => meals.fold(0, (sum, meal) => sum + meal.calories);
  double get proteinG => meals.fold(0, (sum, meal) => sum + meal.proteinG);
  double get carbsG => meals.fold(0, (sum, meal) => sum + meal.carbsG);
  double get fatG => meals.fold(0, (sum, meal) => sum + meal.fatG);
}

abstract interface class NutritionRepository {
  Stream<NutritionDay> watchDay(String uid, String localDate);
  Stream<List<NutritionDay>> watchRecentDays(String uid);
  Future<void> addMeal(String uid, String localDate, NutritionMeal meal);
  Future<void> editMeal(String uid, String localDate, NutritionMeal meal);
  Future<void> deleteMeal(String uid, String localDate, String mealId);
  Future<void> addWater(String uid, String localDate, int amountMl);
  Future<void> repeatYesterday(
    String uid,
    String yesterdayDate,
    String todayDate,
  );
}

class FirestoreNutritionRepository implements NutritionRepository {
  FirestoreNutritionRepository(this._firestore);
  final FirebaseFirestore _firestore;
  static const _uuid = Uuid();
  DocumentReference<Map<String, dynamic>> _day(String uid, String date) =>
      _firestore
          .collection('users')
          .doc(uid)
          .collection('nutritionLogs')
          .doc(date);

  NutritionDay _decodeDay(
    String localDate,
    Map<String, dynamic>? raw,
    bool pending,
  ) {
    final payload = raw?['payload'] as Map? ?? const {};
    return NutritionDay(
      localDate: localDate,
      meals: (payload['meals'] as List? ?? const [])
          .whereType<Map>()
          .map((item) => NutritionMeal.fromMap(Map<String, dynamic>.from(item)))
          .toList(growable: false),
      waterMl: (payload['waterMl'] as num? ?? 0).toInt(),
      pending: pending,
    );
  }

  @override
  Stream<NutritionDay> watchDay(String uid, String localDate) =>
      _day(uid, localDate)
          .snapshots(includeMetadataChanges: true)
          .map(
            (snapshot) => _decodeDay(
              localDate,
              snapshot.data(),
              snapshot.metadata.hasPendingWrites,
            ),
          );

  @override
  Stream<List<NutritionDay>> watchRecentDays(String uid) => _firestore
      .collection('users')
      .doc(uid)
      .collection('nutritionLogs')
      .orderBy('createdAt', descending: true)
      .limit(90)
      .snapshots(includeMetadataChanges: true)
      .map(
        (snapshot) => snapshot.docs
            .map(
              (doc) =>
                  _decodeDay(doc.id, doc.data(), doc.metadata.hasPendingWrites),
            )
            .toList(growable: false),
      );

  Map<String, dynamic> _envelope(
    Map<String, dynamic> payload, {
    Object? createdAt,
    Object revision = 0,
  }) => {
    'schemaVersion': 1,
    'createdAt': createdAt ?? FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
    'clientUpdatedAt': Timestamp.now(),
    'revision': revision,
    'payload': payload,
  };

  @override
  Future<void> addMeal(String uid, String localDate, NutritionMeal meal) async {
    final ref = _day(uid, localDate);
    final snapshot = await ref.get();
    await ref.set(
      _envelope(
        {
          'meals': FieldValue.arrayUnion([meal.toMap()]),
        },
        createdAt: snapshot.data()?['createdAt'],
        revision: FieldValue.increment(1),
      ),
      SetOptions(merge: true),
    );
  }

  @override
  Future<void> editMeal(
    String uid,
    String localDate,
    NutritionMeal meal,
  ) async {
    final ref = _day(uid, localDate);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      final raw = snapshot.data();
      final payload = Map<String, dynamic>.from(
        raw?['payload'] as Map? ?? const {},
      );
      final meals = List<Map<String, dynamic>>.from(
        (payload['meals'] as List? ?? const []).map(
          (item) => Map<String, dynamic>.from(item as Map),
        ),
      );
      final index = meals.indexWhere((item) => item['id'] == meal.id);
      if (index < 0)
        throw StateError('This meal was removed or changed on another device.');
      meals[index] = meal.toMap();
      payload['meals'] = meals;
      transaction.set(
        ref,
        _envelope(
          payload,
          createdAt: raw?['createdAt'],
          revision: (raw?['revision'] as int? ?? 0) + 1,
        ),
        SetOptions(merge: true),
      );
    });
  }

  @override
  Future<void> deleteMeal(String uid, String localDate, String mealId) async {
    final ref = _day(uid, localDate);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      final raw = snapshot.data();
      final payload = Map<String, dynamic>.from(
        raw?['payload'] as Map? ?? const {},
      );
      final meals = List<Map<String, dynamic>>.from(
        (payload['meals'] as List? ?? const []).map(
          (item) => Map<String, dynamic>.from(item as Map),
        ),
      );
      payload['meals'] = meals.where((meal) => meal['id'] != mealId).toList();
      transaction.set(
        ref,
        _envelope(
          payload,
          createdAt: raw?['createdAt'],
          revision: (raw?['revision'] as int? ?? 0) + 1,
        ),
        SetOptions(merge: true),
      );
    });
  }

  @override
  Future<void> addWater(String uid, String localDate, int amountMl) async {
    if (amountMl < 1 || amountMl > 2000)
      throw ArgumentError('Water entry must be 1–2000 ml.');
    final ref = _day(uid, localDate);
    final snapshot = await ref.get();
    await ref.set(
      _envelope(
        {'waterMl': FieldValue.increment(amountMl)},
        createdAt: snapshot.data()?['createdAt'],
        revision: FieldValue.increment(1),
      ),
      SetOptions(merge: true),
    );
  }

  @override
  Future<void> repeatYesterday(
    String uid,
    String yesterdayDate,
    String todayDate,
  ) async {
    final source = await _day(uid, yesterdayDate).get();
    final meals = (source.data()?['payload']?['meals'] as List? ?? const [])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
    if (meals.isEmpty) return;
    final target = _day(uid, todayDate);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(target);
      final raw = snapshot.data();
      final payload = Map<String, dynamic>.from(
        raw?['payload'] as Map? ?? const {},
      );
      final current = List<Map<String, dynamic>>.from(
        (payload['meals'] as List? ?? const []).map(
          (item) => Map<String, dynamic>.from(item as Map),
        ),
      );
      final copied = <Map<String, dynamic>>[];
      for (final sourceMeal in meals) {
        final sourceId = sourceMeal['id'] as String?;
        if (sourceId == null ||
            current.any((meal) => meal['sourceMealId'] == sourceId))
          continue;
        copied.add({
          ...sourceMeal,
          'id': _uuid.v4(),
          'sourceMealId': sourceId,
          'loggedAt': DateTime.now().toUtc().toIso8601String(),
        });
      }
      payload['meals'] = [...current, ...copied];
      transaction.set(
        target,
        _envelope(
          payload,
          createdAt: raw?['createdAt'],
          revision: (raw?['revision'] as int? ?? 0) + 1,
        ),
        SetOptions(merge: true),
      );
    });
  }
}
