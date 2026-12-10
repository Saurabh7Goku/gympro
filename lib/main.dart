import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'bootstrap.dart';
import 'core/config/firebase_options_config.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Native builds can read the Firebase app registered by Gradle (Android)
  // or GoogleService-Info.plist (iOS). Those values are not available through
  // String.fromEnvironment unless the app was launched with --dart-define.
  final nativeFirebaseConfigAvailable =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  if (!DefaultFirebaseOptions.isConfigured && !nativeFirebaseConfigAvailable) {
    runApp(
      const ProviderScope(
        child: BootstrapFailureApp(
          message: 'Firebase is not configured. Copy .env.example.json to .env.json, fill the Firebase client values, and follow SETUP.md.',
        ),
      ),
    );
    return;
  }

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.isConfigured
          ? DefaultFirebaseOptions.currentPlatform
          : null,
    );
    if (kIsWeb) {
      final siteKey = FirebaseOptionsConfig.appCheckWebSiteKey;
      if (siteKey.isEmpty && kReleaseMode)
        throw StateError(
          'Set APP_CHECK_RECAPTCHA_SITE_KEY before building a release web app.',
        );
      if (siteKey.isNotEmpty) {
        await FirebaseAppCheck.instance.activate(
          providerWeb: ReCaptchaV3Provider(siteKey),
        );
      }
    } else {
      await FirebaseAppCheck.instance.activate(
        providerAndroid: kReleaseMode
            ? const AndroidPlayIntegrityProvider()
            : const AndroidDebugProvider(),
        providerApple: kReleaseMode
            ? const AppleAppAttestWithDeviceCheckFallbackProvider()
            : const AppleDebugProvider(),
      );
      FlutterError.onError =
          FirebaseCrashlytics.instance.recordFlutterFatalError;
      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };
    }
    await initializeAppServices();
    runApp(const ProviderScope(child: FitForgeApp()));
  } catch (error, stack) {
    if (!kIsWeb && Firebase.apps.isNotEmpty) {
      await FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    }
    runApp(
      ProviderScope(
        child: BootstrapFailureApp(
          message: 'FitForge could not start Firebase services: $error',
        ),
      ),
    );
  }
}

class FitForgeApp extends StatelessWidget {
  const FitForgeApp({super.key});

  @override
  Widget build(BuildContext context) => const FitForgeRoot();
}
