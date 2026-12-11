import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'doc_store.dart';

/// Keeps documents in memory and saves them to this device. Used by the demo
/// gym and by tests (pass no [prefs] to skip saving).
class LocalStore implements DocStore {
  LocalStore({this.prefs, Map<String, Json>? seed}) : _docs = {...?seed};

  static const _key = 'gympro.demo.v1';
  final SharedPreferences? prefs;
  final Map<String, Json> _docs;
  final _changes = StreamController<String>.broadcast();
  Timer? _save;

  static LocalStore? restore(SharedPreferences prefs) {
    final raw = prefs.getString(_key);
    if (raw == null) return null;
    try {
      final docs = jsonDecode(raw) as Map;
      return LocalStore(
        prefs: prefs,
        seed: {for (final e in docs.entries) e.key as String: Json.from(e.value as Map)},
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> wipe(SharedPreferences prefs) => prefs.remove(_key);

  void _changed(String path) {
    _changes.add(path);
    if (prefs == null) return;
    _save?.cancel();
    _save = Timer(const Duration(milliseconds: 250), flush);
  }

  Future<void> flush() async => prefs?.setString(_key, jsonEncode(_docs));

  static String _parent(String path) => path.substring(0, path.lastIndexOf('/'));
  static String _id(String path) => path.substring(path.lastIndexOf('/') + 1);
  static Json _copy(Json j) => Json.from(jsonDecode(jsonEncode(j)) as Map);

  List<Doc> _query(String col, Map<String, Object?> where, String? orderBy, bool desc, Object? from, int? limit) {
    var out = <Doc>[
      for (final e in _docs.entries)
        if (_parent(e.key) == col &&
            where.entries.every((w) => e.value[w.key] == w.value) &&
            (orderBy == null || e.value[orderBy] != null) &&
            (from == null || (e.value[orderBy] as Comparable).compareTo(from) >= 0))
          Doc(_id(e.key), _copy(e.value)),
    ];
    if (orderBy != null) {
      out.sort((a, b) => (a.data[orderBy] as Comparable).compareTo(b.data[orderBy]) * (desc ? -1 : 1));
    }
    if (limit != null && out.length > limit) out = out.sublist(0, limit);
    return out;
  }

  Stream<T> _live<T>(bool Function(String path) touches, T Function() read) {
    late StreamController<T> c;
    StreamSubscription<String>? sub;
    c = StreamController<T>(
      onListen: () {
        c.add(read());
        sub = _changes.stream.where(touches).listen((_) => c.add(read()));
      },
      onCancel: () => sub?.cancel(),
    );
    return c.stream;
  }

  @override
  Stream<List<Doc>> watch(String collection,
          {Map<String, Object?> where = const {}, String? orderBy, bool descending = false, Object? from, int? limit}) =>
      _live((p) => _parent(p) == collection, () => _query(collection, where, orderBy, descending, from, limit));

  @override
  Stream<Doc?> watchDoc(String path) => _live((p) => p == path, () => _readNow(path));

  Doc? _readNow(String path) {
    final d = _docs[path];
    return d == null ? null : Doc(_id(path), _copy(d));
  }

  @override
  Future<Doc?> read(String path) async => _readNow(path);

  @override
  Future<void> put(String path, Json data, {bool merge = false}) async {
    _docs[path] = _copy(merge ? {...?_docs[path], ...data} : data);
    _changed(path);
  }

  @override
  Future<void> remove(String path) async {
    if (_docs.remove(path) != null) _changed(path);
  }

  @override
  Future<void> commit(List<Write> writes) async {
    for (final w in writes) {
      w.data == null ? await remove(w.path) : await put(w.path, w.data!, merge: true);
    }
  }
}
