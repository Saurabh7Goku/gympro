import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/cloud_store.dart';
import '../core/dates.dart';
import '../core/doc_store.dart';
import '../core/local_store.dart';
import '../models/models.dart';
import 'demo_gym.dart';

final prefsProvider = Provider<SharedPreferences>((_) => throw UnimplementedError('Overridden in main'));

/// False on builds without Firebase settings, where only the demo is offered.
final cloudReadyProvider = Provider<bool>((_) => false);

enum Stage { loading, welcome, chooseGym, waiting, ready }

class Session {
  const Session({required this.stage, this.uid = '', this.name = '', this.email = '', this.gymId = '', this.memberId, this.role = Role.member, this.demo = false, this.error});
  final Stage stage;
  final String uid, name, email, gymId;
  final String? memberId, error;
  final Role role;
  final bool demo;
  bool get isStaff => role != Role.member;
  bool get isOwner => role == Role.owner;

  Session at(Stage stage, {String? gymId, String? memberId, Role? role, String? error}) => Session(
      stage: stage, uid: uid, name: name, email: email, gymId: gymId ?? this.gymId, memberId: memberId, role: role ?? this.role, demo: demo, error: error);

  @override
  bool operator ==(Object other) =>
      other is Session &&
      (other.stage, other.uid, other.name, other.gymId, other.memberId, other.role, other.demo, other.error) == (stage, uid, name, gymId, memberId, role, demo, error);
  @override
  int get hashCode => Object.hash(stage, uid, name, gymId, memberId, role, demo, error);
}

final sessionProvider = NotifierProvider<SessionController, Session>(SessionController.new);
final storeProvider = Provider<DocStore>((ref) {
  ref.watch(sessionProvider.select((s) => (s.uid, s.demo)));
  return ref.read(sessionProvider.notifier).store;
});

/// A message the person can act on. Anything else is shown as a generic error.
class Problem implements Exception {
  const Problem(this.message);
  final String message;
  @override
  String toString() => message;
}

class SessionController extends Notifier<Session> {
  DocStore _store = LocalStore();
  DocStore get store => _store;
  final _subs = <StreamSubscription<Object?>>[];
  StreamSubscription<Object?>? _access;
  SharedPreferences get _prefs => ref.read(prefsProvider);
  static const _demoKey = 'gympro.demo.role';

  @override
  Session build() {
    ref.onDispose(_stop);
    final demo = _prefs.getString(_demoKey);
    if (demo != null) {
      final saved = LocalStore.restore(_prefs);
      if (saved != null) {
        _store = saved;
        return _demoSession(Role.of(demo));
      }
    }
    if (!ref.read(cloudReadyProvider)) return const Session(stage: Stage.welcome);
    scheduleMicrotask(_listenToAccount);
    return const Session(stage: Stage.loading);
  }

  void _stop() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _access?.cancel();
    _access = null;
  }

  // Demo gym: everything stays on this device.

  Session _demoSession(Role role) => role == Role.owner
      ? const Session(stage: Stage.ready, uid: DemoGym.ownerUid, name: DemoGym.ownerName, gymId: DemoGym.gymId, role: Role.owner, demo: true)
      : const Session(stage: Stage.ready, uid: DemoGym.memberUid, name: DemoGym.memberName, gymId: DemoGym.gymId, memberId: DemoGym.memberId, demo: true);

  Future<void> openDemo(Role role) async {
    _stop();
    if (_store is! LocalStore || !state.demo) {
      _store = LocalStore.restore(_prefs) ?? LocalStore(prefs: _prefs, seed: DemoGym.build());
      await (_store as LocalStore).flush();
    }
    await _prefs.setString(_demoKey, role.name);
    state = _demoSession(role);
  }

  Future<void> resetDemo() async {
    final role = state.role;
    await LocalStore.wipe(_prefs);
    state = const Session(stage: Stage.loading);
    await openDemo(role);
  }

  Future<void> leaveDemo() async {
    await _prefs.remove(_demoKey);
    _store = LocalStore();
    if (ref.read(cloudReadyProvider)) {
      state = const Session(stage: Stage.loading);
      _listenToAccount();
    } else {
      state = const Session(stage: Stage.welcome);
    }
  }

  // Cloud accounts.

  void _listenToAccount() {
    _stop();
    _subs.add(FirebaseAuth.instance.authStateChanges().listen((user) {
      while (_subs.length > 1) {
        _subs.removeLast().cancel();
      }
      _access?.cancel();
      _access = null;
      if (user == null) {
        _store = LocalStore();
        state = const Session(stage: Stage.welcome);
        return;
      }
      _store = CloudStore(FirebaseFirestore.instance);
      state = Session(stage: Stage.loading, uid: user.uid, email: user.email ?? '', name: user.displayName ?? '');
      _subs.add(_store.watchDoc('users/${user.uid}').listen((doc) => _onUser(user, doc), onError: _onError));
    }));
  }

  String? _watchedGym;
  void _onUser(User user, Doc? doc) {
    final gymId = doc?.data.strOrNull('gymId');
    final base = Session(stage: state.stage, uid: user.uid, email: user.email ?? '', name: doc?.data.strOrNull('name') ?? user.displayName ?? '',
        gymId: gymId ?? '', memberId: state.memberId, role: state.role);
    if (gymId == null) {
      _access?.cancel();
      _access = null;
      state = base.at(Stage.chooseGym, role: Role.member);
      return;
    }
    state = base;
    if (_access != null && _watchedGym == gymId) return;
    _watchedGym = gymId;
    _access?.cancel();
    _access = _store.watchDoc('gyms/$gymId/access/${user.uid}').listen((a) {
      state = a == null
          ? state.at(Stage.waiting, role: Role.member)
          : state.at(Stage.ready, role: Role.of(a.data.str('role')), memberId: a.data.strOrNull('memberId'));
    }, onError: _onError);
  }

  void _onError(Object e) => state = state.at(state.stage, memberId: state.memberId, error: explain(e));

  Future<void> signIn(String email, String password) async =>
      _auth(() => FirebaseAuth.instance.signInWithEmailAndPassword(email: email.trim(), password: password));

  Future<void> signUp(String name, String email, String password) => _auth(() async {
        final r = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email.trim(), password: password);
        await r.user!.updateDisplayName(name.trim());
        await CloudStore(FirebaseFirestore.instance).put('users/${r.user!.uid}',
            {'name': name.trim(), 'email': email.trim(), 'share': true, 'createdAt': DateTime.now().toUtc().toIso8601String()}, merge: true);
      });

  Future<void> resetPassword(String email) => _auth(() => FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim()));

  Future<void> _auth(Future<void> Function() run) async {
    try {
      await run();
    } catch (e) {
      throw Problem(explain(e));
    }
  }

  Future<void> signOut() async => state.demo ? leaveDemo() : FirebaseAuth.instance.signOut();

  /// Letters and digits that are hard to confuse when read aloud.
  static String newCode([Random? r]) {
    const set = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
    final rand = r ?? Random.secure();
    return List.generate(6, (_) => set[rand.nextInt(set.length)]).join();
  }

  Future<void> createGym({required String name, required String phone}) => _auth(() async {
        final uid = state.uid;
        var code = newCode();
        while (await _store.read('gymCodes/$code') != null) {
          code = newCode();
        }
        final now = DateTime.now().toUtc().toIso8601String();
        // Security rules check the gym's owner, so the gym document goes first.
        await _store.put('gyms/$uid', {'name': name.trim(), 'phone': phone.trim(), 'ownerUid': uid, 'code': code, 'createdAt': now});
        await _store.commit([
          Write('gymCodes/$code', {'gymId': uid, 'name': name.trim()}),
          Write('gyms/$uid/access/$uid', {'role': Role.owner.name, 'name': state.name}),
          for (final p in const [('Monthly', 1, 1000), ('Quarterly', 3, 2700), ('Yearly', 12, 9000)])
            Write('gyms/$uid/plans/${p.$1.toLowerCase()}', {'name': p.$1, 'months': p.$2, 'price': p.$3}),
        ]);
        await _store.put('users/$uid', {'name': state.name, 'email': state.email, 'gymId': uid}, merge: true);
      });

  Future<void> joinGym({required String code, required String phone}) => _auth(() async {
        final found = await _store.read('gymCodes/${code.trim().toUpperCase()}');
        if (found == null) throw const Problem('No gym uses that code. Check it with the front desk.');
        final gymId = found.data.str('gymId');
        await _store.put('gyms/$gymId/requests/${state.uid}',
            {'name': state.name, 'email': state.email, 'phone': phone.trim(), 'date': dayKey(DateTime.now())});
        await _store.put('users/${state.uid}', {'name': state.name, 'email': state.email, 'phone': phone.trim(), 'gymId': gymId}, merge: true);
      });

  Future<void> cancelJoin() => _auth(() async {
        await _store.remove('gyms/${state.gymId}/requests/${state.uid}');
        await _store.put('users/${state.uid}', {'gymId': null}, merge: true);
      });

  /// Erases this person's account and everything they recorded. An owner's gym
  /// goes with them. Asks for the password because it cannot be undone.
  Future<void> deleteAccount(String password) => _auth(() async {
        final user = FirebaseAuth.instance.currentUser!, db = FirebaseFirestore.instance, uid = user.uid, gymId = state.gymId;
        await user.reauthenticateWithCredential(EmailAuthProvider.credential(email: user.email!, password: password));
        // The server's copy is the full list, not only what this phone has seen.
        final gym = gymId == uid ? await db.doc('gyms/$uid').get(const GetOptions(source: Source.server)) : null;
        _stop();
        state = const Session(stage: Stage.loading);
        try {
          Future<void> empty(String path) async {
            while (true) {
              final page = await db.collection(path).limit(300).get(const GetOptions(source: Source.server));
              if (page.docs.isEmpty) return;
              final batch = db.batch();
              for (final d in page.docs) {
                batch.delete(d.reference);
              }
              await batch.commit();
            }
          }

          if (gym != null && gym.exists) {
            for (final c in const ['requests', 'members', 'payments', 'expenses', 'attendance', 'plans', 'programs', 'diets', 'notices', 'classes', 'bookings', 'challenges', 'scores', 'clips', 'leads', 'access']) {
              await empty('gyms/$uid/$c');
            }
            final code = gym.data()?['code'];
            if (code is String) await db.doc('gymCodes/$code').delete();
            await gym.reference.delete();
          } else if (gymId.isNotEmpty) {
            await db.doc('gyms/$gymId/requests/$uid').delete();
            await db.doc('gyms/$gymId/access/$uid').delete();
          }
          for (final c in const ['workouts', 'meals', 'days', 'body', 'programs', 'foods']) {
            await empty('users/$uid/$c');
          }
          await db.doc('users/$uid').delete();
          await user.delete();
        } finally {
          _listenToAccount();
        }
      });

  static String explain(Object e) {
    if (e is Problem) return e.message;
    if (e is FirebaseException) {
      return switch (e.code) {
        'invalid-credential' || 'wrong-password' || 'user-not-found' => 'That email and password do not match an account.',
        'email-already-in-use' => 'An account already uses this email. Sign in instead.',
        'invalid-email' => 'Enter a valid email address.',
        'weak-password' => 'Use at least 8 characters for the password.',
        'network-request-failed' || 'unavailable' => 'No connection. Check the internet and try again.',
        'too-many-requests' => 'Too many tries. Wait a few minutes, then try again.',
        'operation-not-allowed' || 'configuration-not-found' => 'Email sign-in is not switched on for this gym app yet. See SETUP.md.',
        'permission-denied' => 'The gym database refused this. Its security rules may not be published yet. See SETUP.md.',
        _ => 'Something went wrong (${e.code}). Try again.',
      };
    }
    return 'Something went wrong. Try again.';
  }
}
