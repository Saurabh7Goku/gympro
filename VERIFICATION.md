# Verification evidence

Updated: 2026-10-20.

## Current source update (2026-10-20)

- Android Firebase startup now uses the native Gradle configuration when `flutter run` has no Dart defines. The local `google-services.json` contains the matching project (`fitforge-ai-587da`) and package (`com.fitforge.fitforge_ai`). The web runner still needs its Dart-defined Firebase options.
- The user is running Flutter and requested hot reload only, so no APK build, app install, or run command was issued for this source update. The startup change takes effect after a hot restart (`R`) because Firebase initialization runs in `main()`.
- `flutter analyze --no-pub --no-fatal-infos`: passed; existing informational style and deprecation notices remain.
- The preceding full source verification run passed 52 Flutter tests. The latest change only adjusts Firebase startup configuration and has not been built or runtime-tested in this update.
- Account deletion's old HTTP endpoint returned 404. The new client-side cleanup and Firestore/Storage rules are staged, but the rules have not been deployed; account deletion will remain blocked until a Firebase administrator publishes them.

## Mobile hierarchy refinement (2026-10-20)

- Replaced the shared mobile header split with full-width titles/descriptions and a separate wrapping action row. Applies to all `AppPage` routes.
- Registered explicit Inter 400/500/600/700 and Manrope 600/700/800 font instances. Shared titles, field labels, values, list subtitles, expansion panels, and buttons use distinct weights.
- Rebuilt all four profile stages with grouped panels, a compact progress header, answer cards, a schedule summary, labelled facts, separate estimate metrics, and individual heart-rate zone rows. Progress, nutrition, and health use the same metric component.
- `dart analyze --format machine`: exit 0, no errors or warnings; informational notices remain.
- `flutter test --no-pub --dart-define=DESIGN_PREVIEWS=true --reporter expanded`: 38 tests passed. All 21 routes fit 320/390/800/1440 logical-pixel widths and all routes support 1.5x text in dark mode. Additional checks exercise every profile stage, the full-width mobile heading with actions, and coefficient/readiness/consent states. After final screen-description changes, the design suite passed again (14 tests).
- Actual Flutter previews for all four profile stages in light/dark themes are in `build/design-previews/profile-step-*.png`.
- `flutter build apk --debug --no-pub --dart-define-from-file=.env.json`: passed; Gradle completed in 52.6 seconds. Local Android SDK and JDK environment paths were supplied to the build process. Existing non-fatal SDK/Kotlin notices remain.
- Updated `release/FitForge-premium-debug.apk`, installed successfully over wireless ADB on device CPH2707 at `192.168.31.177:46837`, and launched `com.fitforge.fitforge_ai/.MainActivity`. The process was running and the actual phone render was inspected in `build/design-previews/phone-after.png`. No profile was submitted and no consent choices were enabled during this validation.

## Premium redesign verification (2026-10-20)

- `dart analyze --format machine`: exit 0; no errors or warnings (existing informational style/deprecation notices remain).
- `flutter test --dart-define=DESIGN_PREVIEWS=true --reporter expanded`: all 33 tests passed. The design suite checks 21 routes at 320, 390, 800, and 1440 logical pixels, scrolling, 1.5x text, dark mode, populated progress/active sessions, sign-in validation, password visibility, and the registration CTA.
- Actual Flutter widget renders were reviewed in `build/design-previews/` for landing, sign-in, and dashboard, including mobile and dark variants. Test-only fixtures are not production data.
- `flutter build apk --debug --no-pub --dart-define-from-file=.env.json`: passed in 167.8 seconds. Current universal APK: `release/FitForge-premium-debug.apk` (also in the standard `build/app/outputs/flutter-apk/app-debug.apk` path). Existing Android Firebase client configuration is included. The SDK printed a non-fatal Kotlin Gradle Plugin compatibility notice.
- Runtime login, Gemini calls, the cloud billing tier, and account-specific quotas were not verified by these checks. No Gemini key was embedded and cloud billing was not changed. On-device validation of this redesigned build remains separate from the earlier startup smoke test.

## Toolchain and dependencies

- Flutter 3.47.7 stable and Dart 3.13.5 are installed under `C:\Users\Saurabh\develop\flutter`. The official Windows archive SHA-256 was verified: `c2c875da25a1a1448d18ee4e8f398b2f6fce888b4775d8f9130538e16d826cb4`.
- Microsoft OpenJDK 21.0.12.1 and Android SDK command-line tools are installed outside the repository. Their archive hashes matched the Microsoft and Android developer download pages. Android SDK platforms 36 and 37.0, build-tools 36.0.0 and 37.0.0, and CMake 3.22.1 are installed; `flutter doctor -v` recognizes the toolchain and reports accepted Android SDK licenses. Android uses compile SDK 37, target SDK 36, and minimum SDK 26.
- The Android Gradle 9.3.1 binary distribution SHA-256 matched Gradle's published checksum. `gradlew --version` starts successfully with JDK 21.
- `flutter create --platforms=android,ios,web --org com.fitforge .` generated the three platform runners. Android Health Connect declarations and privacy-help routing, plus iOS HealthKit descriptions, entitlement, and deployment target, are configured in those runners.
- `flutter pub get` succeeded and produced `pubspec.lock`. `dart run build_runner build` succeeded and wrote 36 generated outputs.
- `npm --prefix functions install` succeeded and produced `functions/package-lock.json`. `npm --prefix functions audit --omit=dev` found 0 vulnerabilities. Local Node is 24.20.0; the deployed Functions runtime remains pinned to Node 22.

## Checks

| Check | Result |
| --- | --- |
| `dart format --output=none --set-exit-if-changed lib test` | Passed; 95 Dart files were already formatted. |
| `flutter analyze --no-fatal-infos` | Passed with exit code 0. The current Flutter SDK reports informational style and deprecation notices; there are no analyzer errors or warnings. |
| `flutter test` | Passed; 24 tests across 8 files, including parser, playback, reduced-motion, and missing-animation fallback coverage. |
| `flutter build web` | Passed; output written to `build/web`. |
| `node --check functions/index.mjs` | Passed. |
| `node --check functions/scripts/seed_exercises.mjs` | Passed. |
| Android manifest, iOS `Info.plist`, and HealthKit entitlement XML parsing | Passed. |
| `flutter build apk --debug` | Passed; universal APK written to `build/app/outputs/flutter-apk/app-debug.apk` (186.9 MB). First native compile took 327 seconds after Android dependencies and CMake were installed. |
| `flutter build apk --debug --split-per-abi` | Passed; arm64-v8a (113.6 MB), armeabi-v7a (93.6 MB), and x86_64 (100.3 MB) APKs were generated. SHA-256 values are in `build/app/outputs/flutter-apk/APK_SHA256SUMS.txt`. |
| Wireless Android launch smoke test | Passed on a OnePlus Nord 5: ADB pairing/connection succeeded, `flutter run --dart-define-from-file=.env.json` installed and launched the Firebase-configured app, Firebase initialization succeeded, and `MainActivity` remained active. Fixed a nullable default-route crash discovered during the first launch. Flutter hot reload is active in the attached run session. |
| `flutter build ios --no-codesign` | Not available on this Windows host; run on macOS with Xcode. |

## Product and runtime limits

- Android Firebase client configuration is supplied in local ignored files. A debug build using `--dart-define-from-file=.env.json` compiled and launched over wireless ADB; Firebase initialization, Crashlytics startup, and App Check debug-provider activation were observed. The generated App Check debug token must be registered in the Firebase Console if App Check enforcement is enabled. iOS/web Firebase app settings, OAuth credentials, Gemini enablement, FCM/APNs configuration, and signing credentials remain unconfigured.
- HealthKit/Health Connect permissions and data flows are not device-tested. GPS background behavior, Firebase authentication, Firestore/Storage/AI flows, emulator rules/functions, export/deletion recovery, and release signing still need their own runtime checks.
- The exercise catalogue intentionally has zero records. The vector technique player is available in exercise details and active workout plans, but it displays an explicit fallback until an exact exercise variation has both qualified movement review and redistribution-cleared animation rights. Shape validation alone cannot verify proper technique or reviewer credentials. See `assets/exercises/animation_review_checklist.md`.
