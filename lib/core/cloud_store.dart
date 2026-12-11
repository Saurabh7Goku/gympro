import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'doc_store.dart';

/// Firestore keeps its own offline cache, so reads work without a connection
/// and writes are queued until the phone is back online.
class CloudStore implements DocStore {
  CloudStore(this._db);
  final FirebaseFirestore _db;

  /// Failures that arrive after a write has already been treated as queued.
  static final lateErrors = StreamController<Object>.broadcast();

  @override
  Stream<List<Doc>> watch(String collection,
      {Map<String, Object?> where = const {}, String? orderBy, bool descending = false, Object? from, int? limit}) {
    assert(where.isEmpty || orderBy == null, 'Would need a composite index');
    Query<Json> q = _db.collection(collection);
    for (final w in where.entries) {
      q = q.where(w.key, isEqualTo: w.value);
    }
    if (orderBy != null) q = q.orderBy(orderBy, descending: descending);
    if (from != null) q = q.where(orderBy!, isGreaterThanOrEqualTo: from);
    if (limit != null) q = q.limit(limit);
    return q.snapshots().map((s) => [for (final d in s.docs) Doc(d.id, d.data())]);
  }

  @override
  Stream<Doc?> watchDoc(String path) =>
      _db.doc(path).snapshots().map((d) => d.exists ? Doc(d.id, d.data()!) : null);

  @override
  Future<Doc?> read(String path) async {
    final d = await _db.doc(path).get();
    return d.exists ? Doc(d.id, d.data()!) : null;
  }

  @override
  Future<void> put(String path, Json data, {bool merge = false}) =>
      _queued(_db.doc(path).set(data, SetOptions(merge: merge)));

  @override
  Future<void> remove(String path) => _queued(_db.doc(path).delete());

  @override
  Future<void> commit(List<Write> writes) {
    final batch = _db.batch();
    for (final w in writes) {
      final ref = _db.doc(w.path);
      w.data == null ? batch.delete(ref) : batch.set(ref, w.data!, SetOptions(merge: true));
    }
    return _queued(batch.commit());
  }

  /// Firestore only completes a write once the server confirms it, which never
  /// happens offline. Wait briefly so refusals still surface, then move on.
  Future<void> _queued(Future<void> write) {
    final done = Completer<void>();
    final patience = Timer(const Duration(seconds: 4), () {
      if (!done.isCompleted) done.complete();
    });
    write.then((_) {
      patience.cancel();
      if (!done.isCompleted) done.complete();
    }, onError: (Object e, StackTrace s) {
      patience.cancel();
      done.isCompleted ? lateErrors.add(e) : done.completeError(e, s);
    });
    return done.future;
  }
}
