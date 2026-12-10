import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../../core/errors/error_mapper.dart';
import '../../../core/errors/app_failure.dart';
import '../../profile/data/profile_repository.dart';

abstract interface class AuthRepository {
  Stream<User?> get authStateChanges;
  User? get currentUser;
  Future<void> createAccount(String displayName, String email, String password);
  Future<void> signIn(String email, String password);
  Future<void> signInWithGoogle();
  Future<void> signInWithApple();
  Future<void> sendPasswordReset(String email);
  Future<void> resendVerification();
  Future<void> reloadUser();
  Future<void> signOut();
}

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth, this._profileRepository);
  final FirebaseAuth _auth;
  final ProfileRepository _profileRepository;

  @override
  Stream<User?> get authStateChanges => _auth.authStateChanges();
  @override
  User? get currentUser => _auth.currentUser;

  Future<void> _ensureUserDocument(User user, {String? displayName}) async {
    await _profileRepository.createUser(
      user.uid,
      displayName: displayName ?? user.displayName,
      email: user.email,
    );
    if (displayName != null && displayName.isNotEmpty) {
      await user.updateDisplayName(displayName);
    }
  }

  @override
  Future<void> createAccount(
    String displayName,
    String email,
    String password,
  ) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null)
        throw const AuthenticationFailure(
          'Account creation did not return a user.',
        );
      await user.updateDisplayName(displayName.trim());
      await user.sendEmailVerification();
      await _ensureUserDocument(user, displayName: displayName.trim());
    } catch (error) {
      throw mapAuthError(error);
    }
  }

  @override
  Future<void> signIn(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } catch (error) {
      throw mapAuthError(error);
    }
  }

  @override
  Future<void> signInWithGoogle() async {
    try {
      UserCredential credential;
      if (kIsWeb) {
        credential = await _auth.signInWithPopup(GoogleAuthProvider());
      } else {
        final signIn = GoogleSignIn.instance;
        await signIn.initialize();
        if (!signIn.supportsAuthenticate())
          throw const AuthenticationFailure(
            'Google sign-in is unavailable on this platform.',
          );
        final account = await signIn.authenticate();
        final token = account.authentication.idToken;
        if (token == null)
          throw const AuthenticationFailure(
            'Google sign-in did not return an ID token.',
          );
        credential = await _auth.signInWithCredential(
          GoogleAuthProvider.credential(idToken: token),
        );
      }
      final user = credential.user;
      if (user != null && credential.additionalUserInfo?.isNewUser == true) {
        await _ensureUserDocument(user, displayName: user.displayName);
      }
    } catch (error) {
      if (error is AppFailure) rethrow;
      throw mapAuthError(error);
    }
  }

  @override
  Future<void> signInWithApple() async {
    try {
      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );
      final identityToken = appleCredential.identityToken;
      if (identityToken == null)
        throw const AuthenticationFailure(
          'Apple sign-in did not return an identity token.',
        );
      final credential = OAuthProvider('apple.com')
          .credential(idToken: identityToken);
      final result = await _auth.signInWithCredential(credential);
      final user = result.user;
      if (user != null && result.additionalUserInfo?.isNewUser == true) {
        final name = [
          appleCredential.givenName,
          appleCredential.familyName,
        ].whereType<String>().join(' ').trim();
        await _ensureUserDocument(
          user,
          displayName: name.isEmpty ? null : name,
        );
      }
    } on SignInWithAppleAuthorizationException catch (error) {
      if (error.code == AuthorizationErrorCode.canceled) return;
      throw const AuthenticationFailure(
        'Apple sign-in could not be completed. Try again.',
      );
    } catch (error) {
      if (error is AppFailure) rethrow;
      throw mapAuthError(error);
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } catch (error) {
      throw mapAuthError(error);
    }
  }

  @override
  Future<void> resendVerification() async {
    try {
      final user = _auth.currentUser;
      if (user == null)
        throw const AuthenticationFailure(
          'Sign in first to verify your email.',
        );
      await user.sendEmailVerification();
    } catch (error) {
      if (error is AppFailure) rethrow;
      throw mapAuthError(error);
    }
  }

  @override
  Future<void> reloadUser() async {
    try {
      await _auth.currentUser?.reload();
    } catch (error) {
      throw mapAuthError(error);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (error) {
      throw mapAuthError(error);
    }
  }
}
