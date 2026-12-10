# Decisions

Record date: 2026-10-20 (Asia/Calcutta)

| Decision | Reason |
| --- | --- |
| Flutter 3.47.7 stable and Dart 3.13.5 | The official Windows SDK archive was downloaded and SHA-256 verified (`c2c875da25a1a1448d18ee4e8f398b2f6fce888b4775d8f9130538e16d826cb4`). |
| Compatible Riverpod 3.4 family | `flutter_riverpod` 3.4.3, `riverpod_annotation` 4.0.7, and `riverpod_generator` 4.0.9 resolve together with the current analyzer/build toolchain. Riverpod 3's `AsyncValue.value` replaces the former `.valueOrNull` API. |
| Android local build toolchain | Microsoft OpenJDK 21 and Android SDK command-line packages are installed outside the repository. The SDK archive hashes were checked against Microsoft and Android developer sources. Compile SDK 37 satisfies `permission_handler_android`; target SDK stays 36 until Android 17 behavior is reviewed, and minimum SDK 26 satisfies `health`. Core library desugaring is enabled for local notifications. The debug APK has compiled successfully. |
| Firebase Android registration | Google Services is applied through Kotlin DSL, and the local `google-services.json` package matches `com.fitforge.fitforge_ai`. Firebase client options are loaded from a git-ignored `.env.json`; startup has been confirmed on the connected phone. |
| Feature-first layers with repository contracts | Keeps UI independent of Firebase and allows deterministic domain rules. |
| Firebase is mandatory for the signed-in product | Missing options produce an actionable configuration state; there is no fake production repository. |
| Firebase app IDs are configured separately for Android, iOS, and web | Firebase registers a distinct application per platform. The shared project identifiers remain common, while each `FirebaseOptions` uses its matching app ID. |
| Firestore records are user-scoped; global catalogue is client read-only | Avoids cross-account leakage and prevents clients from changing catalogue data. |
| Session events have stable client IDs and are written as bounded documents | Supports idempotent retries and Firestore's offline queue. Larger route payloads belong in private Storage objects. |
| Keep one active session at `activeSessions/current`, with a separate UUID for the finished workout | Prevents two devices from silently creating parallel active sessions and keeps historical workout IDs stable. The start currently uses a Firestore transaction, so first-time start still needs connectivity; offline recovery needs additional local-store work. |
| Canonical storage units are kg, cm, km, and seconds | Conversion occurs at input/output boundaries only. |
| Week starts Monday; training day uses the IANA timezone and local date captured when a session starts | Travel does not rewrite historical local grouping. Instants are stored in UTC. |
| No exercise entries are fabricated to satisfy the requested count | Redistribution rights and individual attribution must be verified before importing third-party content. |
| Exercise technique is rendered as reviewed vector poses with one cue per movement phase | This avoids unlicensed copied video and supports slow playback, accessibility labels, and reduced motion. A clip is shown only when its exact exercise variation has qualified human movement review and explicit redistribution rights; code validation cannot certify form. The catalogue remains empty until those per-exercise reviews exist. |
| The default map provider is `flutter_map` with an environment-configured tile endpoint | OSM attribution and the provider's capacity and terms must be configured before production use. |
| Health integrations are opt-in, read-only, and on-device for the current implementation | Request only steps, heart rate, and workouts (plus Apple exercise minutes); do not persist or send samples to Firebase. Android/iOS declarations are configured; device checks remain. |
| Estimated 1RM uses Epley only on weighted working sets from 1–15 reps | Warm-ups, bodyweight-only sets, and high-repetition sets do not establish a weighted strength record. The result remains labeled as an estimate, not a tested maximum. |
| Weekday numbering is Monday-first and training weeks start Monday | User-facing schedules and stored `dayOfWeek` values use the same convention. Local dates are preserved with IANA timezone metadata. |

## Package/API verification

Official Flutter release metadata and pub.dev package metadata were queried on 2026-10-20. The resolved package versions are recorded in `pubspec.lock`. Firebase AI Logic uses the documented `FirebaseAI.googleAI().generativeModel(model: ...)` entry point and model configuration is centralized. The `health` package is pinned at 13.3.2; Android and iOS read permissions are configured, while device validation remains outstanding. `firebase-functions` is 7.4.0 because this release permits the selected `firebase-admin` 14.5.0 peer dependency. Dependency resolution, code generation, tests, analysis, and web compilation have been run; see `VERIFICATION.md`.
