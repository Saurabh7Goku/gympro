import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:timezone/timezone.dart' as timezone;
import 'package:uuid/uuid.dart';

class CardioEntry {
  const CardioEntry({
    required this.id,
    required this.localDate,
    required this.modality,
    required this.durationSeconds,
    required this.distanceKm,
    required this.estimatedCalories,
    required this.source,
    required this.pending,
  });
  final String id;
  final String localDate;
  final String modality;
  final int durationSeconds;
  final double? distanceKm;
  final double? estimatedCalories;
  final String source;
  final bool pending;

  factory CardioEntry.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final payload = doc.data()['payload'] as Map? ?? const {};
    return CardioEntry(
      id: doc.id,
      localDate: payload['localDate'] as String? ?? '',
      modality: payload['modality'] as String? ?? 'activity',
      durationSeconds: (payload['durationSeconds'] as num? ?? 0).toInt(),
      distanceKm: (payload['distanceKm'] as num?)?.toDouble(),
      estimatedCalories: (payload['estimatedCalories'] as num?)?.toDouble(),
      source: payload['source'] as String? ?? 'manual',
      pending: doc.metadata.hasPendingWrites,
    );
  }
}

abstract interface class CardioRepository {
  Stream<List<CardioEntry>> watchRecent(String uid);
  Future<String> saveManual(
    String uid, {
    required String modality,
    required int durationSeconds,
    double? distanceKm,
    double? averageHeartRate,
    double? maxHeartRate,
    double? incline,
    double? resistance,
    required double weightKg,
    int effort = 3,
  });
  Future<String> saveOutdoor(
    String uid, {
    required String modality,
    required int durationSeconds,
    required double distanceKm,
    required List<Map<String, dynamic>> route,
    required double weightKg,
    required int effort,
  });
}

class FirestoreCardioRepository implements CardioRepository {
  FirestoreCardioRepository(this._firestore, this._storage);
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  static const _uuid = Uuid();

  double _met(String modality) => switch (modality) {
    'running' => 8.3,
    'cycling' => 6.8,
    'swimming' => 6.0,
    'rowing' => 7.0,
    'elliptical' => 5.0,
    'treadmill' => 5.0,
    'walking' => 3.5,
    _ => 4.0,
  };
  double _calories(String modality, double weightKg, int durationSeconds) =>
      _met(modality) * 3.5 * weightKg / 200 * (durationSeconds / 60);
  CollectionReference<Map<String, dynamic>> _records(String uid) =>
      _firestore.collection('users').doc(uid).collection('cardioSessions');

  @override
  Stream<List<CardioEntry>> watchRecent(String uid) => _records(uid)
      .orderBy('createdAt', descending: true)
      .limit(120)
      .snapshots(includeMetadataChanges: true)
      .map(
        (snapshot) =>
            snapshot.docs.map(CardioEntry.fromDoc).toList(growable: false),
      );

  @override
  Future<String> saveManual(
    String uid, {
    required String modality,
    required int durationSeconds,
    double? distanceKm,
    double? averageHeartRate,
    double? maxHeartRate,
    double? incline,
    double? resistance,
    required double weightKg,
    int effort = 3,
  }) async {
    if (durationSeconds < 60 || durationSeconds > 86400)
      throw ArgumentError('Duration must be between one minute and one day.');
    if (distanceKm != null &&
        (!distanceKm.isFinite || distanceKm < 0 || distanceKm > 1000))
      throw ArgumentError('Distance is out of range.');
    if (effort < 1 || effort > 5)
      throw ArgumentError('Effort must be from 1 to 5.');
    final id = _uuid.v4();
    final now = DateTime.now();
    final calories = _calories(modality, weightKg, durationSeconds);
    await _records(uid).doc(id).set({
      'schemaVersion': 1,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'clientUpdatedAt': Timestamp.fromDate(now.toUtc()),
      'revision': 0,
      'payload': {
        'id': id,
        'source': 'manual',
        'modality': modality,
        'startedAt': now
            .toUtc()
            .subtract(Duration(seconds: durationSeconds))
            .toIso8601String(),
        'finishedAt': now.toUtc().toIso8601String(),
        'localDate': _localDate(now),
        'timezone': timezone.local.name,
        'durationSeconds': durationSeconds,
        'distanceKm': distanceKm,
        'averageHeartRate': averageHeartRate,
        'maxHeartRate': maxHeartRate,
        'incline': incline,
        'resistance': resistance,
        'effort': effort,
        'estimatedCalories': calories,
        'calorieMethod': 'MET estimate',
      },
    });
    return id;
  }

  @override
  Future<String> saveOutdoor(
    String uid, {
    required String modality,
    required int durationSeconds,
    required double distanceKm,
    required List<Map<String, dynamic>> route,
    required double weightKg,
    required int effort,
  }) async {
    if (!{'running', 'walking', 'cycling'}.contains(modality))
      throw ArgumentError(
        'Outdoor GPS supports running, walking, and cycling.',
      );
    if (route.length < 2 || route.length > 10000)
      throw ArgumentError('Route point count is invalid.');
    final id = _uuid.v4();
    final routeRef = _storage.ref('users/$uid/routes/$id/route.json');
    await routeRef.putData(
      utf8.encode(jsonEncode(route)),
      SettableMetadata(contentType: 'application/json'),
    );
    final now = DateTime.now();
    final pace = distanceKm > 0 ? durationSeconds / distanceKm : null;
    await _records(uid).doc(id).set({
      'schemaVersion': 1,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'clientUpdatedAt': Timestamp.fromDate(now.toUtc()),
      'revision': 0,
      'payload': {
        'id': id,
        'source': 'gps',
        'modality': modality,
        'startedAt': now
            .toUtc()
            .subtract(Duration(seconds: durationSeconds))
            .toIso8601String(),
        'finishedAt': now.toUtc().toIso8601String(),
        'localDate': _localDate(now),
        'timezone': timezone.local.name,
        'durationSeconds': durationSeconds,
        'distanceKm': distanceKm,
        'averagePaceSecondsPerKm': pace,
        'estimatedCalories': _calories(modality, weightKg, durationSeconds),
        'calorieMethod': 'MET estimate',
        'routeObject': 'users/$uid/routes/$id/route.json',
        'routePointCount': route.length,
        'routeProvider': 'device GPS',
        'effort': effort,
      },
    });
    return id;
  }

  String _localDate(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
}
