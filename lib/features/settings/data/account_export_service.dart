import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:csv/csv.dart';

/// Produces a portable archive containing the signed-in user's records and
/// private media. The caller supplies the UID from Firebase Authentication.
class AccountExportService {
  AccountExportService(this._firestore, this._storage);

  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  static const _pageSize = 250;
  static const _collections = <String>[
    'activeSessions',
    'achievements',
    'aggregates',
    'bodyMetrics',
    'cardioSessions',
    'customExercises',
    'devices',
    'favorites',
    'habitLogs',
    'insights',
    'jobs',
    'nutritionLogs',
    'photos',
    'plans',
    'prs',
    'routines',
    'workouts',
  ];

  Future<Uint8List> buildArchive(String uid) async {
    final archive = Archive();
    final userRef = _firestore.collection('users').doc(uid);
    final user = await userRef.get();
    if (!user.exists)
      throw StateError('The signed-in account profile is unavailable.');

    final records = <String, dynamic>{
      'schemaVersion': 1,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'account': _encode(user.data()),
      'collections': <String, dynamic>{},
      'nestedCollections': <String, dynamic>{},
      'mediaArchivePath': 'media/',
    };
    final collectionData = records['collections'] as Map<String, dynamic>;
    for (final name in _collections) {
      collectionData[name] = await _readCollection(userRef.collection(name));
    }

    final nested = records['nestedCollections'] as Map<String, dynamic>;
    final chats = await _readCollection(userRef.collection('chats'));
    nested['chats'] = <String, dynamic>{};
    for (final chat in chats) {
      final chatId = chat['id'] as String;
      (nested['chats'] as Map<String, dynamic>)[chatId] = await _readCollection(
        userRef.collection('chats').doc(chatId).collection('messages'),
      );
    }
    final prs = collectionData['prs'] as List<Map<String, dynamic>>;
    nested['personalRecords'] = <String, dynamic>{};
    for (final pr in prs) {
      final exerciseId = pr['id'] as String;
      (nested['personalRecords']
          as Map<String, dynamic>)[exerciseId] = await _readCollection(
        userRef.collection('prs').doc(exerciseId).collection('records'),
      );
    }

    final jsonBytes = utf8.encode(
      const JsonEncoder.withIndent('  ').convert(records),
    );
    archive.addFile(ArchiveFile('records.json', jsonBytes.length, jsonBytes));
    for (final file in _csvFiles(collectionData)) {
      archive.addFile(ArchiveFile(file.$1, file.$2.length, file.$2));
    }
    archive.addFile(
      ArchiveFile('README.txt', _readme.length, utf8.encode(_readme)),
    );
    await _addPrivateStorageObjects(uid, archive);

    final encoded = ZipEncoder().encode(archive);
    if (encoded.isEmpty)
      throw StateError('The export archive could not be created.');
    return Uint8List.fromList(encoded);
  }

  Future<List<Map<String, dynamic>>> _readCollection(
    CollectionReference<Map<String, dynamic>> collection,
  ) async {
    final results = <Map<String, dynamic>>[];
    DocumentSnapshot<Map<String, dynamic>>? cursor;
    while (true) {
      Query<Map<String, dynamic>> query = collection
          .orderBy(FieldPath.documentId)
          .limit(_pageSize);
      if (cursor != null) query = query.startAfterDocument(cursor);
      final page = await query.get();
      if (page.docs.isEmpty) break;
      results.addAll(
        page.docs.map(
          (doc) => <String, dynamic>{
            'id': doc.id,
            'data': Map<String, dynamic>.from(_encode(doc.data()) as Map),
          },
        ),
      );
      cursor = page.docs.last;
      if (page.docs.length < _pageSize) break;
    }
    return results;
  }

  Future<void> _addPrivateStorageObjects(String uid, Archive archive) async {
    final root = _storage.ref('users/$uid');
    final pending = <Reference>[root];
    while (pending.isNotEmpty) {
      final directory = pending.removeLast();
      final result = await directory.listAll();
      pending.addAll(result.prefixes);
      for (final file in result.items) {
        final bytes = await file.getData(16 * 1024 * 1024);
        if (bytes == null)
          throw StateError(
            'A private media object could not be downloaded for export.',
          );
        final relativePath = file.fullPath
            .substring(root.fullPath.length)
            .replaceFirst(RegExp(r'^/'), '')
            .split('/')
            .map((part) => part.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_'))
            .where((part) => part.isNotEmpty && part != '.' && part != '..')
            .join('/');
        archive.addFile(
          ArchiveFile('media/$relativePath', bytes.length, bytes),
        );
      }
    }
  }

  Object? _encode(Object? value) {
    if (value == null || value is String || value is bool || value is num)
      return value;
    if (value is Timestamp)
      return {
        '_type': 'timestamp',
        'value': value.toDate().toUtc().toIso8601String(),
      };
    if (value is GeoPoint)
      return {
        '_type': 'geoPoint',
        'latitude': value.latitude,
        'longitude': value.longitude,
      };
    if (value is DocumentReference)
      return {'_type': 'documentReference', 'path': value.path};
    if (value is Blob)
      return {'_type': 'bytesBase64', 'value': base64Encode(value.bytes)};
    if (value is Map)
      return <String, Object?>{
        for (final entry in value.entries)
          entry.key.toString(): _encode(entry.value),
      };
    if (value is Iterable) return value.map(_encode).toList(growable: false);
    return value.toString();
  }

  List<(String, List<int>)> _csvFiles(Map<String, dynamic> collections) {
    final files = <(String, List<int>)>[];
    List<Map<String, dynamic>> rows(String name) =>
        List<Map<String, dynamic>>.from(collections[name] as List? ?? const []);
    Map<String, dynamic> payload(Map<String, dynamic> row) =>
        Map<String, dynamic>.from(
          (row['data'] as Map)['payload'] as Map? ?? const {},
        );
    String csv(String name, List<List<Object?>> values) =>
        const CsvEncoder().convert(values);
    void add(String path, List<List<Object?>> values) =>
        files.add((path, utf8.encode(csv(path, values))));

    final workoutRows = <List<Object?>>[
      [
        'workoutId',
        'localDate',
        'startedAtUtc',
        'finishedAtUtc',
        'mode',
        'exerciseName',
        'reps',
        'loadKg',
        'completedAtUtc',
      ],
    ];
    for (final row in rows('workouts')) {
      final value = payload(row);
      final sets = value['sets'] as List? ?? const [];
      if (sets.isEmpty)
        workoutRows.add([
          row['id'],
          value['localDate'],
          value['startedAt'],
          value['finishedAt'],
          value['mode'],
          null,
          null,
          null,
          null,
        ]);
      for (final rawSet in sets.whereType<Map>()) {
        workoutRows.add([
          row['id'],
          value['localDate'],
          value['startedAt'],
          value['finishedAt'],
          value['mode'],
          rawSet['exerciseName'],
          rawSet['reps'],
          rawSet['loadKg'],
          rawSet['completedAt'],
        ]);
      }
    }
    add('workouts.csv', workoutRows);

    add('cardio.csv', [
      [
        'activityId',
        'localDate',
        'startedAtUtc',
        'finishedAtUtc',
        'modality',
        'durationSeconds',
        'distanceKm',
        'averageHeartRateBpm',
        'maxHeartRateBpm',
        'estimatedCalories',
        'source',
      ],
      for (final row in rows('cardioSessions'))
        [
          row['id'],
          payload(row)['localDate'],
          payload(row)['startedAt'],
          payload(row)['finishedAt'],
          payload(row)['modality'],
          payload(row)['durationSeconds'],
          payload(row)['distanceKm'],
          payload(row)['averageHeartRate'],
          payload(row)['maxHeartRate'],
          payload(row)['estimatedCalories'],
          payload(row)['source'],
        ],
    ]);

    add('body_metrics.csv', [
      [
        'entryId',
        'localDate',
        'weightKg',
        'bodyFatPercent',
        'measurementsCmJson',
        'note',
      ],
      for (final row in rows('bodyMetrics'))
        [
          row['id'],
          payload(row)['localDate'],
          payload(row)['weightKg'],
          payload(row)['bodyFatPercent'],
          jsonEncode(payload(row)['measurementsCm'] ?? const {}),
          payload(row)['note'],
        ],
    ]);

    final nutritionRows = <List<Object?>>[
      [
        'localDate',
        'recordType',
        'mealId',
        'name',
        'loggedAtUtc',
        'caloriesKcal',
        'proteinG',
        'carbsG',
        'fatG',
        'waterMl',
        'assumptionsJson',
        'uncertainty',
      ],
    ];
    for (final row in rows('nutritionLogs')) {
      final value = payload(row);
      final meals = value['meals'] as List? ?? const [];
      if (meals.isEmpty)
        nutritionRows.add([
          row['id'],
          'hydration',
          null,
          null,
          null,
          null,
          null,
          null,
          null,
          value['waterMl'] ?? 0,
          null,
          null,
        ]);
      for (final meal in meals.whereType<Map>()) {
        nutritionRows.add([
          row['id'],
          'meal',
          meal['id'],
          meal['name'],
          meal['loggedAt'],
          meal['calories'],
          meal['proteinG'],
          meal['carbsG'],
          meal['fatG'],
          value['waterMl'] ?? 0,
          jsonEncode(meal['assumptions'] ?? const []),
          meal['uncertainty'],
        ]);
      }
    }
    add('nutrition.csv', nutritionRows);

    add('habit_checkins.csv', [
      ['checkInId', 'habitId', 'localDate'],
      for (final row in rows('habitLogs'))
        [row['id'], payload(row)['habitId'], payload(row)['localDate']],
    ]);

    add('insights.csv', [
      ['insightId', 'type', 'localDate', 'title', 'summary', 'payloadJson'],
      for (final row in rows('insights'))
        [
          row['id'],
          payload(row)['type'],
          payload(row)['localDate'],
          payload(row)['title'],
          payload(row)['summary'],
          jsonEncode(payload(row)),
        ],
    ]);
    return files;
  }

  static const _readme = '''FitForge AI account export

records.json contains the account profile and Firestore records as they existed
when this archive was created. Timestamp and GeoPoint values have explicit
_type markers. Files stored privately for this account are included under
media/ using their account-relative paths. Keep this archive in a private place.
''';
}
