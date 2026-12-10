import 'package:firebase_ai/firebase_ai.dart';

/// Converts Firebase AI Logic errors into useful, non-secret diagnostics.
String aiErrorMessage(Object error) {
  final message = error is FirebaseAIException
      ? error.message
      : error.toString();
  final normalized = message.toLowerCase();
  if (normalized.contains('app check') || normalized.contains('appcheck')) {
    return 'Firebase App Check rejected this request. Register this debug app token in Firebase Console > App Check, then retry. Details: $message';
  }
  if (normalized.contains('quota') ||
      normalized.contains('resource_exhausted')) {
    return 'The Gemini project quota was reached. Check the project’s Gemini quota and retry later. Details: $message';
  }
  if (normalized.contains('api_key_invalid') ||
      normalized.contains('api key not valid')) {
    return 'Firebase rejected the project API key. Check that Firebase AI Logic is enabled for this Firebase project. Details: $message';
  }
  return message;
}
