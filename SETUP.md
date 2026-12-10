# Setup and configuration

Flutter 3.47.7 stable / Dart 3.13.5 is installed at `C:\Users\Saurabh\develop\flutter`. Its Windows archive SHA-256 was verified as `c2c875da25a1a1448d18ee4e8f398b2f6fce888b4775d8f9130538e16d826cb4`. The Android SDK command-line tools, platforms 36 and 37.0, build-tools 36.0.0 and 37.0.0, CMake 3.22.1, and Microsoft OpenJDK 21 are installed under `C:\Users\Saurabh\develop`; Flutter is configured to use them. Android compiles against API 37 for `permission_handler_android`, targets API 36, and requires API 26 or later for `health`. Core library desugaring is enabled for `flutter_local_notifications`. Android, iOS, and web runner folders, `pubspec.lock`, generated Dart sources, and the Functions lockfile are present. Android Firebase client configuration is now installed locally, and Firebase startup has been smoke-tested on the connected phone; iOS and web configuration and Firebase service flows remain to be validated.

## Local tools and platform runners

- Flutter **3.47.7 stable** (Dart **3.13.5**) and the Android command-line SDK are installed locally. The app currently uses Node.js 24 for local Functions checks and declares Node.js 22 for deployed Functions. Add `C:\Users\Saurabh\develop\flutter\bin` to PATH in a new PowerShell session or call `flutter.bat` by its full path. iOS builds require macOS and Xcode.
- The Android, iOS, and web runners have already been generated. If you create a new checkout without them, run:

  ```powershell
  flutter create --platforms=android,ios,web --org com.fitforge .
  ```

- For Android wireless debugging, enable **Developer options → Wireless debugging** on the phone, pair once with `adb pair <phone-ip>:<pairing-port>`, then connect with `adb connect <phone-ip>:<connect-port>`. Use `flutter devices` to find the device ID and `flutter run -d <device-id>` to launch a hot-reload session. Press `r` for hot reload or `R` for hot restart in that session.

- The Android application ID is `com.fitforge.fitforge_ai`, and the supplied Android Firebase config matches it. The Google Services Gradle plugin is configured with Kotlin DSL in `android/settings.gradle.kts` and `android/app/build.gradle.kts`; keep `google-services.json` in `android/app/`. Android startup reads this native configuration automatically, including when `flutter run` is started without Dart defines.
- Resolve dependencies and Freezed/Riverpod/JSON/Drift sources:

  ```powershell
  flutter pub get
  dart run build_runner build
  ```

- A local, git-ignored `.env.json` can provide Firebase settings for web and optional explicit native configuration. Web requires Dart defines; iOS requires `GoogleService-Info.plist` or explicit Dart defines. For other platforms, register their Firebase apps and add the matching `FIREBASE_IOS_APP_ID` or `FIREBASE_WEB_APP_ID`; web also needs `FIREBASE_AUTH_DOMAIN`. Launch an explicitly defined build with `--dart-define-from-file=.env.json`. FlutterFire packages manage their native Firebase SDK dependencies, so do not add a separate Firebase BoM just for these Flutter packages. Firebase client identifiers are not server secrets. Do not put a Gemini key, service-account key, or App Check debug token in this file.

## Firebase project setup

1. Create separate development and production projects. Register Android, iOS, and web apps using the final application/bundle IDs.
2. Enable Email/Password and Google authentication. Configure Apple authentication for iOS with the required Services ID, key, and redirect configuration.
3. Create Cloud Firestore and Cloud Storage. Enable Firebase AI Logic with an approved Gemini provider/model, Analytics, Remote Config, Cloud Messaging, and Crashlytics where supported.
4. Generate platform options with FlutterFire CLI after Flutter has been installed:

   ```powershell
   dart pub global activate flutterfire_cli
   flutterfire configure --project=<development-project-id> --platforms=android,ios,web
   ```

5. Register App Check providers: Play Integrity for Android, App Attest/DeviceCheck for Apple, and reCAPTCHA v3 for web. Native debug builds use Firebase's debug provider. Firebase's AI Logic setup may enforce App Check automatically; register the debug token shown in the Android logcat output in Firebase Console > App Check before testing Gemini. Supply a development reCAPTCHA site key to exercise web App Check locally; release web startup requires `APP_CHECK_RECAPTCHA_SITE_KEY`.
6. AI features use `gemini-3.5-flash-lite` through Firebase AI Logic. For eligible free Gemini usage, keep the Firebase project on Spark without linked Cloud Billing. Linked billing makes Gemini calls pay-as-you-go; the app cannot enforce the cloud billing tier. Check the project's actual model request/token quotas in AI Studio. A separate API key for the same project does not add quota. No Gemini API key belongs in `.env.json` or client source. See `DESIGN.md` for the official pricing and quota references.
7. Configure Firebase emulator ports from `firebase.json`: Auth 9099, Functions 5001, Firestore 8080, Storage 9199, Emulator UI 4000. Install Java before starting emulators.

## Rules, indexes, and functions

Use an explicit Firebase CLI project alias before deployment. Review `firebase/firestore.rules`, `firebase/storage.rules`, and `firebase/firestore.indexes.json`, then deploy:

```powershell
firebase use <development-alias>
firebase emulators:start --only auth,functions,firestore,storage
firebase deploy --only firestore:rules,firestore:indexes,storage
```

Cloud Functions use Node 22 and the source entrypoint `functions/index.mjs`. Install dependencies and deploy from the repository root:

```powershell
npm --prefix functions install
firebase deploy --only functions
```

Scheduled deletion and weekly-review jobs use Cloud Scheduler and require a Firebase/Google Cloud billing plan that supports scheduled functions. Configure FCM/APNs before opting in to push delivery. The deletion callable requires a recent sign-in and a typed confirmation; test queue retries and partial failure against emulators before deployment.

The exercise seed script is administrator-only and rejects bundles below 300 reviewed records, records without attribution/licensing, broken alternative IDs, or exercises without an approved, rights-cleared technique animation and qualified-review record. The schema and structural gate cannot prove biomechanics, reviewer credentials, or ownership; perform the human checks in `assets/exercises/animation_review_checklist.md` for every record. Do not seed `catalogue.v1.json` while it is empty. Once the catalogue is reviewed, authenticate an administrator through Application Default Credentials and run:

```powershell
node functions/scripts/seed_exercises.mjs --input assets/exercises/catalogue.v1.json
```

The optional wger importer writes unreviewed candidates and downloads data, so it is deliberately omitted from this source-only workflow. It does not publish candidates directly.

## Android and iOS permissions

- **Apple Health and Health Connect:** the required read permissions, declarations, permission-help route, HealthKit entitlement, usage descriptions, and iOS 15.0 deployment target are configured. Current app reads only; no write-back is enabled. Verify grants, revocation, and partial access on physical devices. Health Connect normally limits reads to the preceding 30 days; FitForge requests a 7-day range.
- Health permissions are requested from the health screen only after the user enables health consent in FitForge. A denied connection leaves manual cardio logging available. The feature reads sample data on demand and does not copy those samples into Firebase.
- **GPS:** request foreground location only when the user starts a GPS session and has enabled route storage consent. The current screen records while foregrounded. Background service declarations, iOS background location modes, buffering, and physical-device validation are still incomplete; do not advertise reliable background tracking.
- **Notifications:** configure Android notification channels/runtime permission and iOS APNs capability and credentials. Local workout reminders may be delivered inexactly by Android. Verify DST, timezone, denied-permission, tap-routing, and reinstall behavior on device.
- **Google Sign-In and Apple Sign-In:** register SHA fingerprints, OAuth client IDs, URL schemes, Apple capabilities, and provider credentials for each Firebase app.

Maps use `flutter_map`. Set `MAP_TILE_URL` to a compliant, licensed HTTPS tile provider with the required attribution and production usage capacity. Do not assume the public OpenStreetMap tile endpoint permits unrestricted traffic. Google Maps is a documented alternative and requires its own keys and billing.

## Run and record separate checks

Run each command separately and record exact output in `VERIFICATION.md`:

```powershell
flutter --version
flutter pub get
dart run build_runner build
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-fatal-infos
flutter test
flutter build apk --debug
flutter build web
```

The dependency resolution, code generation, formatter, analyzer, tests, web build, debug APK builds, and a wireless Android launch smoke test have passed. Run `flutter build ios --no-codesign` on macOS. Health permission, Firebase, and broader device checks remain separate from builds. See `VERIFICATION.md` for exact results and blockers.

## Release and recovery

Complete every item in `release/RELEASE_CHECKLIST.md`. Back up and restore Firestore/Storage, exercise deletion retry and rollback, review privacy disclosures and platform-store forms, and validate performance/accessibility. Do not describe FitForge as production-ready until the required gates and device checks have evidence.
