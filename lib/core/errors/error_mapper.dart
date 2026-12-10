import 'package:firebase_auth/firebase_auth.dart';

import 'app_failure.dart';

AppFailure mapAuthError(Object error) {
  if (error is FirebaseAuthException) {
    final message = switch (error.code) {
      'invalid-email' => 'Enter a valid email address.',
      'user-disabled' => 'This account is disabled. Contact support.',
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' => 'Email or password is incorrect.',
      'email-already-in-use' => 'An account already uses this email. Try signing in or linking a provider.',
      'weak-password' => 'Choose a stronger password.',
      'requires-recent-login' =>
        'Sign in again to confirm this sensitive change.',
      'account-exists-with-different-credential' => 'This email uses another sign-in method. Sign in with it first to link accounts.',
      _ => 'Authentication failed. Try again or reset your password.',
    };
    return AuthenticationFailure(message, code: error.code);
  }
  return UnknownFailure(
    'Something went wrong. Try again.',
    code: error.runtimeType.toString(),
  );
}
