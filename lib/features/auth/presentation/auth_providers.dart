import 'package:firebase_auth/firebase_auth.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../profile/presentation/profile_providers.dart';
import '../data/auth_repository.dart';

part 'auth_providers.g.dart';

@Riverpod(keepAlive: true)
AuthRepository authRepository(Ref ref) => FirebaseAuthRepository(
  FirebaseAuth.instance,
  ref.watch(profileRepositoryProvider),
);

@Riverpod(keepAlive: true)
Stream<User?> authState(Ref ref) =>
    ref.watch(authRepositoryProvider).authStateChanges;
