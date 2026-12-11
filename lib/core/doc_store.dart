import 'dart:async';

typedef Json = Map<String, dynamic>;

class Doc {
  const Doc(this.id, this.data);
  final String id;
  final Json data;
}

/// One small document API with two implementations: [LocalStore] keeps the
/// demo gym on this device, [CloudStore] syncs through Firestore.
abstract class DocStore {
  /// [where] holds equality filters. [from] is an inclusive lower bound on
  /// [orderBy]. Do not combine [where] with [orderBy]: Firestore would need a
  /// composite index. Filter by equality and sort in memory instead.
  Stream<List<Doc>> watch(
    String collection, {
    Map<String, Object?> where = const {},
    String? orderBy,
    bool descending = false,
    Object? from,
    int? limit,
  });
  Stream<Doc?> watchDoc(String path);
  Future<Doc?> read(String path);
  Future<void> put(String path, Json data, {bool merge = false});
  Future<void> remove(String path);

  /// Applies every write or none of them.
  Future<void> commit(List<Write> writes);
}

/// A merge of [data] into [path], or a delete when [data] is null.
class Write {
  const Write(this.path, this.data);
  const Write.delete(this.path) : data = null;
  final String path;
  final Json? data;
}

/// Typed reads that tolerate missing or differently encoded values.
extension JsonRead on Json {
  String str(String k, [String or = '']) => this[k] is String ? this[k] as String : or;
  String? strOrNull(String k) {
    final v = this[k];
    return v is String && v.isNotEmpty ? v : null;
  }

  int whole(String k, [int or = 0]) => this[k] is num ? (this[k] as num).round() : or;
  double real(String k, [double or = 0]) => this[k] is num ? (this[k] as num).toDouble() : or;
  bool flag(String k, [bool or = false]) => this[k] is bool ? this[k] as bool : or;
  DateTime? time(String k) => this[k] is String ? DateTime.tryParse(this[k] as String)?.toLocal() : null;
  Json sub(String k) => this[k] is Map ? Json.from(this[k] as Map) : {};
  List<Json> maps(String k) =>
      this[k] is List ? [for (final e in this[k] as List) if (e is Map) Json.from(e)] : [];
  List<String> strings(String k) =>
      this[k] is List ? [for (final e in this[k] as List) if (e is String) e] : [];
}
