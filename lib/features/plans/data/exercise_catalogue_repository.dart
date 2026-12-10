import 'package:cloud_firestore/cloud_firestore.dart';

import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/equipment_access.dart';

class ExerciseCatalogueRepository {
  ExerciseCatalogueRepository(this._firestore);
  final FirebaseFirestore _firestore;

  Future<List<Map<String, dynamic>>> browse({
    required String uid,
    String search = '',
    String? muscle,
    String? equipment,
    String? difficulty,
  }) async {
    final globalItems = await _globalExercises();
    final customItems = await _customExercises(uid);
    final normalized = search.trim().toLowerCase();
    return [...globalItems, ...customItems]
        .where((item) {
          if (item['source'] != 'user_custom' && !_usable(item)) return false;
          if (normalized.isNotEmpty &&
              !('${item['name']} ${(item['aliases'] as List? ?? const []).join(' ')}'
                  .toLowerCase()
                  .contains(normalized)))
            return false;
          if (muscle != null &&
              item['primaryMuscle'] != muscle &&
              !(item['secondaryMuscles'] as List? ?? const []).contains(muscle))
            return false;
          final required = item['equipment'] as List? ?? const [];
          if (equipment == 'bodyweight' &&
              required.isNotEmpty &&
              !required.contains('bodyweight'))
            return false;
          if (equipment != null &&
              equipment != 'bodyweight' &&
              !required.contains(equipment))
            return false;
          if (difficulty != null && item['difficulty'] != difficulty)
            return false;
          return true;
        })
        .toList(growable: false)
      ..sort(
        (a, b) =>
            (a['name'] as String? ?? '').compareTo(b['name'] as String? ?? ''),
      );
  }

  Future<Map<String, dynamic>?> exerciseById({
    required String uid,
    required String exerciseId,
  }) async {
    final reference = await _references;
    for (final exercise in reference) {
      if (exercise['id'] == exerciseId) return exercise;
    }
    final customRef = _firestore
        .collection('users')
        .doc(uid)
        .collection('customExercises')
        .doc(exerciseId);
    final custom = await customRef.get();
    if (custom.exists)
      return {
        ...Map<String, dynamic>.from(
          custom.data()?['payload'] as Map? ?? const {},
        ),
        'id': custom.id,
        'source': 'user_custom',
      };
    final global = await _firestore
        .collection('exercises')
        .doc(exerciseId)
        .get();
    if (!global.exists) return null;
    final data = {...global.data()!, 'id': global.id};
    if (!_usable(data)) return null;
    return data;
  }

  Future<Set<String>> favorites(String uid) async {
    final snapshot = await _firestore
        .collection('users')
        .doc(uid)
        .collection('favorites')
        .get();
    return snapshot.docs.map((doc) => doc.id).toSet();
  }

  Future<void> toggleFavorite(
    String uid,
    String exerciseId,
    bool favorited,
  ) async {
    final ref = _firestore
        .collection('users')
        .doc(uid)
        .collection('favorites')
        .doc(exerciseId);
    if (favorited) {
      await ref.set({
        'schemaVersion': 1,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'clientUpdatedAt': Timestamp.now(),
        'revision': 0,
        'payload': {'exerciseId': exerciseId},
      });
    } else {
      await ref.delete();
    }
  }

  Future<void> saveCustom(String uid, Map<String, dynamic> exercise) async {
    final id = exercise['id'] as String;
    final ref = _firestore
        .collection('users')
        .doc(uid)
        .collection('customExercises')
        .doc(id);
    final existing = await ref.get();
    final revision = (existing.data()?['revision'] as int? ?? -1) + 1;
    await ref.set({
      'schemaVersion': 1,
      'createdAt':
          existing.data()?['createdAt'] ?? FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'clientUpdatedAt': Timestamp.now(),
      'revision': revision,
      'payload': {
        ...exercise,
        'ownerUid': uid,
        'source': 'user_custom',
        'license': 'user-authored',
        'attribution': uid,
      },
    }, SetOptions(merge: true));
  }

  Future<void> deleteCustom(String uid, String exerciseId) => _firestore
      .collection('users')
      .doc(uid)
      .collection('customExercises')
      .doc(exerciseId)
      .delete();

  Future<List<Map<String, dynamic>>> permittedFor(
    String uid,
    List<String> equipment,
  ) async {
    final exercises = await browse(uid: uid);
    final available = EquipmentAccess.expand(equipment);
    return exercises
        .where((exercise) {
          final instructions = exercise['instructions'] as List? ?? const [];
          final required = List<String>.from(
            exercise['equipment'] as List? ?? const [],
          );
          return instructions.length >= 2 && required.every(available.contains);
        })
        .map(
          (exercise) => {
            ...exercise,
            'permittedEquipment': List<String>.from(
              exercise['equipment'] as List? ?? const [],
            ),
          },
        )
        .toList(growable: false);
  }

  static final Future<List<Map<String, dynamic>>> _references = rootBundle
      .loadString('assets/exercises/catalogue.v1.json')
      .then(
        (text) => List<Map<String, dynamic>>.from(
          (jsonDecode(text) as Map<String, dynamic>)['exercises'] as List,
        ),
      );

  static bool _usable(Map<String, dynamic> item) =>
      (item['source'] as String? ?? '').isNotEmpty &&
      (item['license'] as String? ?? '').isNotEmpty &&
      (item['attribution'] as String? ?? '').isNotEmpty &&
      (item['instructions'] as List? ?? const []).length >= 2;

  Future<List<Map<String, dynamic>>> _customExercises(String uid) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(uid)
          .collection('customExercises')
          .limit(100)
          .get()
          .timeout(const Duration(seconds: 5));
      return snapshot.docs
          .map(
            (doc) => <String, dynamic>{
              ...Map<String, dynamic>.from(
                doc.data()['payload'] as Map? ?? const {},
              ),
              'id': doc.id,
              'source': 'user_custom',
            },
          )
          .toList();
    } on FirebaseException catch (error) {
      if (![
        'unavailable',
        'permission-denied',
        'not-found',
      ].contains(error.code))
        rethrow;
      return [];
    } on TimeoutException {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> _globalExercises() async {
    final items = {
      for (final item in await _references) item['id'] as String: item,
    };
    try {
      final snapshot = await _firestore
          .collection('exercises')
          .limit(300)
          .get()
          .timeout(const Duration(seconds: 5));
      for (final doc in snapshot.docs) {
        if (_usable(doc.data())) items[doc.id] = {...doc.data(), 'id': doc.id};
      }
    } on FirebaseException catch (error) {
      if (![
        'unavailable',
        'permission-denied',
        'not-found',
      ].contains(error.code))
        rethrow;
    } on TimeoutException {
      // The bundled reference library remains available without a catalogue server.
    }
    return items.values.toList(growable: false);
  }
}
