import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/session.dart';
import 'models/models.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Draw behind the clock and the navigation buttons on every Android version.
  if (!kIsWeb) unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  final prefs = await SharedPreferences.getInstance();
  final scope = ProviderContainer(
    overrides: [
      prefsProvider.overrideWithValue(prefs),
      cloudReadyProvider.overrideWithValue(await _connect()),
    ],
  );
  // The front page of the website links straight to either side of the sample gym.
  final side = kIsWeb ? Uri.base.queryParameters['as'] : null;
  if (side == 'owner' || side == 'member') await scope.read(sessionProvider.notifier).openDemo(Role.of(side));
  runApp(UncontrolledProviderScope(container: scope, child: const GymProApp()));
}

/// Android and iOS read their Firebase settings from the native project. The
/// website takes them when it is built (see SETUP.md). Without them it opens
/// with the sample gym only.
const _web = FirebaseOptions(
  apiKey: String.fromEnvironment('FIREBASE_API_KEY'), appId: String.fromEnvironment('FIREBASE_WEB_APP_ID'), projectId: String.fromEnvironment('FIREBASE_PROJECT_ID'),
  messagingSenderId: String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID'), authDomain: String.fromEnvironment('FIREBASE_AUTH_DOMAIN'),
);

Future<bool> _connect() async {
  if (kIsWeb && _web.appId.isEmpty) return false;
  try {
    await Firebase.initializeApp(options: kIsWeb ? _web : null);
    return true;
  } catch (e) {
    debugPrint('Firebase is not set up for this build: $e');
    return false;
  }
}
