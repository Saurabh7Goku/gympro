import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';

class BodyMetricEntry {
  const BodyMetricEntry({
    required this.id,
    required this.localDate,
    required this.weightKg,
    required this.measurementsCm,
    required this.bodyFatPercent,
    required this.note,
    required this.pending,
  });
  final String id;
  final String localDate;
  final double? weightKg;
  final Map<String, double> measurementsCm;
  final double? bodyFatPercent;
  final String? note;
  final bool pending;
  factory BodyMetricEntry.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final payload = doc.data()['payload'] as Map? ?? const {};
    return BodyMetricEntry(
      id: doc.id,
      localDate: payload['localDate'] as String? ?? '',
      weightKg: (payload['weightKg'] as num?)?.toDouble(),
      measurementsCm: Map<String, double>.from(
        (payload['measurementsCm'] as Map? ?? const {}).map(
          (key, value) => MapEntry(key.toString(), (value as num).toDouble()),
        ),
      ),
      bodyFatPercent: (payload['bodyFatPercent'] as num?)?.toDouble(),
      note: payload['note'] as String?,
      pending: doc.metadata.hasPendingWrites,
    );
  }
}

class ProgressPhoto {
  const ProgressPhoto({
    required this.id,
    required this.localDate,
    required this.view,
    required this.storagePath,
    required this.pending,
  });
  final String id;
  final String localDate;
  final String view;
  final String storagePath;
  final bool pending;
  factory ProgressPhoto.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final payload = doc.data()['payload'] as Map? ?? const {};
    return ProgressPhoto(
      id: doc.id,
      localDate: payload['localDate'] as String? ?? '',
      view: payload['view'] as String? ?? 'front',
      storagePath: payload['storagePath'] as String? ?? '',
      pending: doc.metadata.hasPendingWrites,
    );
  }
}

abstract interface class BodyRepository {
  Stream<List<BodyMetricEntry>> watchMetrics(String uid);
  Stream<List<ProgressPhoto>> watchPhotos(String uid);
  Future<void> saveMetric(
    String uid, {
    String? id,
    required String localDate,
    double? weightKg,
    required Map<String, double> measurementsCm,
    double? bodyFatPercent,
    String? note,
  });
  Future<void> deleteMetric(String uid, String id);
  Future<void> savePhoto(
    String uid, {
    required String localDate,
    required String view,
    required Uint8List jpegBytes,
  });
  Future<void> deletePhoto(String uid, String id, String storagePath);
  Future<String> photoUrl(String storagePath);
}

class FirestoreBodyRepository implements BodyRepository {
  FirestoreBodyRepository(this._firestore, this._storage);
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  static const _uuid = Uuid();
  CollectionReference<Map<String, dynamic>> _collection(
    String uid,
    String name,
  ) => _firestore.collection('users').doc(uid).collection(name);

  @override
  Stream<List<BodyMetricEntry>> watchMetrics(String uid) =>
      _collection(uid, 'bodyMetrics')
          .orderBy('createdAt', descending: true)
          .limit(365)
          .snapshots(includeMetadataChanges: true)
          .map(
            (snapshot) => snapshot.docs
                .map(BodyMetricEntry.fromDoc)
                .toList(growable: false),
          );
  @override
  Stream<List<ProgressPhoto>> watchPhotos(String uid) =>
      _collection(uid, 'photos')
          .orderBy('createdAt', descending: true)
          .limit(300)
          .snapshots(includeMetadataChanges: true)
          .map(
            (snapshot) => snapshot.docs
                .map(ProgressPhoto.fromDoc)
                .toList(growable: false),
          );

  Map<String, dynamic> _envelope(
    Map<String, dynamic> payload, {
    required DateTime now,
    Object? createdAt,
    int revision = 0,
  }) => {
    'schemaVersion': 1,
    'createdAt': createdAt ?? FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
    'clientUpdatedAt': Timestamp.fromDate(now.toUtc()),
    'revision': revision,
    'payload': payload,
  };

  @override
  Future<void> saveMetric(
    String uid, {
    String? id,
    required String localDate,
    double? weightKg,
    required Map<String, double> measurementsCm,
    double? bodyFatPercent,
    String? note,
  }) async {
    if (weightKg != null &&
        (!weightKg.isFinite || weightKg < 25 || weightKg > 350))
      throw ArgumentError('Weight must be between 25 and 350 kg.');
    if (measurementsCm.values.any((v) => !v.isFinite || v < 1 || v > 300))
      throw ArgumentError('Measurements must be valid centimeters.');
    if (bodyFatPercent != null &&
        (!bodyFatPercent.isFinite || bodyFatPercent < 2 || bodyFatPercent > 75))
      throw ArgumentError('Body fat percentage must be from 2 to 75.');
    if (weightKg == null && measurementsCm.isEmpty && bodyFatPercent == null)
      throw ArgumentError('Add at least one measurement.');
    final ref = _collection(uid, 'bodyMetrics').doc(id ?? _uuid.v4());
    final previous = await ref.get();
    final now = DateTime.now();
    final payload = <String, dynamic>{
      'localDate': localDate,
      'weightKg': weightKg,
      'measurementsCm': measurementsCm,
      'bodyFatPercent': bodyFatPercent,
      'note': note?.trim(),
    };
    await ref.set(
      _envelope(
        payload,
        now: now,
        createdAt: previous.data()?['createdAt'],
        revision: (previous.data()?['revision'] as int? ?? -1) + 1,
      ),
      SetOptions(merge: true),
    );
  }

  @override
  Future<void> deleteMetric(String uid, String id) =>
      _collection(uid, 'bodyMetrics').doc(id).delete();

  @override
  Future<void> savePhoto(
    String uid, {
    required String localDate,
    required String view,
    required Uint8List jpegBytes,
  }) async {
    if (!{'front', 'side', 'back'}.contains(view))
      throw ArgumentError.value(view, 'view');
    if (jpegBytes.isEmpty || jpegBytes.length > 12 * 1024 * 1024)
      throw ArgumentError('Compressed image must be under 12 MB.');
    final id = _uuid.v4();
    final path = 'users/$uid/photos/$id/$view.jpg';
    final fileRef = _storage.ref(path);
    try {
      await fileRef.putData(
        jpegBytes,
        SettableMetadata(
          contentType: 'image/jpeg',
          customMetadata: {'view': view},
        ),
      );
      final now = DateTime.now();
      await _collection(uid, 'photos')
          .doc(id)
          .set(
            _envelope({
              'localDate': localDate,
              'view': view,
              'storagePath': path,
              'contentType': 'image/jpeg',
              'byteLength': jpegBytes.length,
            }, now: now),
          );
    } catch (_) {
      try {
        await fileRef.delete();
      } catch (_) {
        /* a retryable orphan-cleanup job handles partial failures */
      }
      rethrow;
    }
  }

  @override
  Future<void> deletePhoto(String uid, String id, String storagePath) async {
    await _storage.ref(storagePath).delete();
    await _collection(uid, 'photos').doc(id).delete();
  }

  @override
  Future<String> photoUrl(String storagePath) =>
      _storage.ref(storagePath).getDownloadURL();
}
