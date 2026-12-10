import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/errors/app_failure.dart';
import '../../coach/data/coach_repository.dart';

abstract interface class AccountDeletionBackend {
  Future<void> reauthenticate(String? password);
  Future<void> beginDeletion();
  Future<void> deleteMedia();
  Future<void> deleteRecords();
  Future<void> deleteIdentity();
}

final accountDeletionBusy = ValueNotifier<bool>(false);
const pendingAccountDeletionKey = 'pendingAccountDeletionUid';

final accountDeletionProvider = Provider<AccountDeletionService>(
  (ref) => AccountDeletionService(
    FirebaseAccountDeletionBackend(
      FirebaseAuth.instance,
      FirebaseFirestore.instance,
      FirebaseStorage.instance,
    ),
  ),
);

/// The authentication record is removed only after account-data cleanup succeeds.
class AccountDeletionService {
  AccountDeletionService(this.backend);
  final AccountDeletionBackend backend;
  bool _running = false;

  Future<void> delete({
    required String confirmation,
    String? password,
    void Function(String message)? onProgress,
  }) async {
    if (confirmation != 'DELETE')
      throw const ValidationFailure('Type DELETE to confirm.');
    if (_running)
      throw const ConflictFailure('Account deletion is already in progress.');
    _running = true;
    accountDeletionBusy.value = true;
    try {
      onProgress?.call('Confirming your identity…');
      await backend.reauthenticate(password);
      await backend.beginDeletion();
      onProgress?.call('Removing private photos and routes…');
      await backend.deleteMedia();
      onProgress?.call('Removing account records…');
      await backend.deleteRecords();
      onProgress?.call('Finishing account deletion…');
      await backend.deleteIdentity();
    } finally {
      _running = false;
      accountDeletionBusy.value = false;
    }
  }
}

class FirebaseAccountDeletionBackend implements AccountDeletionBackend {
  FirebaseAccountDeletionBackend(this.auth, this.firestore, this.storage);
  final FirebaseAuth auth;
  final FirebaseFirestore firestore;
  final FirebaseStorage storage;
  String? _uid;

  static const collections = [
    'plans',
    'routines',
    'workouts',
    'activeSessions',
    'cardioSessions',
    'bodyMetrics',
    'photos',
    'nutritionLogs',
    'habitLogs',
    'habits',
    'customExercises',
    'favorites',
    'prs',
    'achievements',
    'insights',
    'aggregates',
    'devices',
    'jobs',
  ];

  User get _user {
    final user = auth.currentUser;
    if (user == null || (_uid != null && user.uid != _uid)) {
      throw const AuthenticationFailure(
        'Sign in to the account you want to delete.',
      );
    }
    return user;
  }

  DocumentReference<Map<String, dynamic>> get _account =>
      firestore.collection('users').doc(_uid!);

  @override
  Future<void> reauthenticate(String? password) async {
    final user = _user;
    _uid = user.uid;
    final providers = user.providerData
        .map((provider) => provider.providerId)
        .toSet();
    if (providers.contains('password')) {
      if (password == null || password.isEmpty || user.email == null) {
        throw const AuthenticationFailure(
          'Enter your password to confirm account deletion.',
        );
      }
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: user.email!, password: password),
      );
    } else {
      final AuthProvider provider = providers.contains('google.com')
          ? GoogleAuthProvider()
          : providers.contains('apple.com')
          ? AppleAuthProvider()
          : throw const AuthenticationFailure(
              'Sign in again with your account provider, then retry deletion.',
            );
      if (kIsWeb) {
        await user.reauthenticateWithPopup(provider);
      } else if (providers.contains('google.com')) {
        final signIn = GoogleSignIn.instance;
        await signIn.initialize();
        final account = await signIn.authenticate();
        final token = account.authentication.idToken;
        if (token == null)
          throw const AuthenticationFailure(
            'Google confirmation did not finish. Try again.',
          );
        await user.reauthenticateWithCredential(
          GoogleAuthProvider.credential(idToken: token),
        );
      } else {
        await user.reauthenticateWithProvider(provider);
      }
    }
    await user.getIdToken(true);
  }

  @override
  Future<void> beginDeletion() async {
    _user;
    // This durable marker blocks new writes and allows a failed cleanup to resume.
    final snapshot = await _account.get(
      const GetOptions(source: Source.server),
    );
    if (snapshot.exists) {
      await _account.update({
        'deletionState': 'deleting',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await (await SharedPreferences.getInstance()).setString(
      pendingAccountDeletionKey,
      _uid!,
    );
  }

  @override
  Future<void> deleteMedia() async {
    _user;
    final pending = [storage.ref('users/$_uid')];
    while (pending.isNotEmpty) {
      final directory = pending.removeLast();
      ListResult result;
      try {
        result = await directory.listAll();
      } on FirebaseException catch (error) {
        if (['bucket-not-found', 'object-not-found'].contains(error.code))
          return;
        rethrow;
      }
      pending.addAll(result.prefixes);
      for (final object in result.items) {
        if (!object.fullPath.startsWith('users/$_uid/'))
          throw StateError('Unexpected storage path.');
        await object.delete();
      }
    }
  }

  Future<void> _deleteCollection(
    CollectionReference<Map<String, dynamic>> collection,
  ) async {
    while (true) {
      final page = await collection
          .limit(200)
          .get(const GetOptions(source: Source.server));
      if (page.docs.isEmpty) return;
      final batch = firestore.batch();
      for (final doc in page.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
  }

  @override
  Future<void> deleteRecords() async {
    _user;
    // Coach messages can exist even when the parent chat document does not.
    final chats = await _account
        .collection('chats')
        .get(const GetOptions(source: Source.server));
    final ids = {CoachRepository.chatId, ...chats.docs.map((doc) => doc.id)};
    for (final id in ids) {
      await _deleteCollection(
        _account.collection('chats').doc(id).collection('messages'),
      );
    }
    await _deleteCollection(_account.collection('chats'));
    final prs = await _account
        .collection('prs')
        .get(const GetOptions(source: Source.server));
    for (final doc in prs.docs) {
      await _deleteCollection(doc.reference.collection('records'));
    }
    for (final name in collections) {
      await _deleteCollection(_account.collection(name));
    }
  }

  @override
  Future<void> deleteIdentity() async {
    final user = _user;
    // Data has been removed; retain the auth session if any cleanup step fails.
    await _account.delete();
    await user.delete();
    await (await SharedPreferences.getInstance()).remove(
      pendingAccountDeletionKey,
    );
  }
}
