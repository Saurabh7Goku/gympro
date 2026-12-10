# Implementation status

Updated: 2026-10-20. Flutter dependencies, code generation, tests, web build, native runner setup, and earlier Android debug builds are recorded below. The current source changes are being hot-reloaded by the user; no APK build was run for this update. iOS device builds require macOS/Xcode.

## Phase checkpoints

| Phase | Source status | Current result and remaining work |
| --- | --- | --- |
| 1. Foundation | Partial | Flutter source structure, Firebase initialization, routing/session guard, themes, shared errors, configuration templates, Firestore/Storage rules, indexes, emulator configuration, Android/iOS/web runners, generated sources, and lockfiles exist. Analysis and unit/widget tests pass; emulator and Firebase runtime tests remain. |
| 2. Profile and onboarding | Partial | Profile/onboarding fields, consent storage, unit preference, readiness restrictions, five estimated heart-rate zones, profile editing, and a fresh-plan handoff exist. Draft recovery, comprehensive validation review, and special-population policy remain. |
| 3. Exercise catalogue and routines | Partial; reference data is not movement-reviewed | Browser/search, favourites, user-owned custom exercises, saved routines, and a bundled set of 861 attributed public-domain reference records exist. Records carry instructions and provenance but are not described as professionally reviewed; approved technique animations remain gated. |
| 4. AI plans | Partial | Free deterministic local plan templates work without AI consent or an AI call; optional Gemini generation requires consent. Both paths validate and save proposals for review before acceptance. Direct exercise-prescription edits, month navigation, sickness/travel changes, workout-session revalidation, and action previews remain. |
| 5. Strength workouts | Partial | Planned/routine/freestyle start, Firestore-backed active session, set type/RPE/notes, transactional active set edit/removal, pause accounting, deadline-based rest timer, finish/discard, history deletion, volume and estimated 1RM calculations exist. Session start and set edits require connectivity; ordinary set logging queues a Firestore write. Historical workout editing, last-session prefill, supersets/circuits/timed movements, notifications/haptics settings, durable local recovery, conflict handling, and complete PR recomputation remain. |
| 6. Cardio and health | Partial | Manual cardio, foreground GPS route capture, pause/resume, and a read-only Apple Health/Health Connect summary screen exist. Android/iOS permission declarations and the Android privacy-intent route are configured; device testing, background GPS, interval timers, splits/elevation, route recovery, health write-back/deduplication, and measured zone-time remain. |
| 7. Dashboards and body | Partial | Home shows active-plan focus, and progress summarizes saved workout/cardio/body/nutrition/habit records. Body metrics and private photos exist. Date filters, detailed charts, moving averages, muscle heatmap, history repair, photo comparison, and reconciled achievements remain. |
| 8. Intelligence | Partial | A streaming, persistent AI coach and deterministic weekly review jobs exist. Typed coach actions, plan preview/apply, richer evidence-based recommendation rules, snooze/dismiss and automatic-progression consent remain. |
| 9. Nutrition, settings, and reminders | Partial | Dated manual meal/water logs, edit/delete/repeat, reviewable text/photo estimates, theme, workout reminder, weekly-review opt-in, and account export exist. Account deletion now reauthenticates and removes Storage and Firestore records before deleting the identity; the new Firestore/Storage rules must still be deployed by a Firebase administrator before this flow can succeed in production. |
| 10. Release hardening | In progress | Flutter analysis, tests, web and Android debug APK builds have passed. iOS compilation, device validation, accessibility review, signing, store assets, Firebase emulator coverage, and operational recovery exercises remain. |

## Implemented service paths still needing runtime verification

- Email/password, Google and Apple sign-in source, password reset, email verification, onboarding routing, and deletion-pending routing.
- Firebase AI Logic prompts and schemas for plans, coaching, and nutrition estimates; all requests now use the shared `gemini-3.5-flash-lite` setting, with no Remote Config model substitution. Free eligibility depends on the cloud project's Spark/billing status and quotas.
- User-scoped repositories for plans, workouts, routines, cardio, body metrics/photos, nutrition, habits, insights, and coach messages.
- Scheduled/on-demand weekly review Functions with stable jobs and optional FCM delivery. The previously configured account-deletion HTTP endpoint returned 404; the replacement client cleanup flow is staged with updated Firestore/Storage rules and requires administrator deployment.
- Firestore/Storage owner rules, schema guards, indexes, App Check bootstrap hooks, and export of Firestore JSON/CSV plus private Storage objects.
- Unit/widget tests for unit conversion, fitness estimates and heart-rate zones, readiness gates, plan validation, Epley and strength records, and the review-gated technique player; all eight test files pass locally (24 tests).

## Current external blockers and open source work

- Flutter/Dart packages and Cloud Functions dependencies are resolved, generated Dart code is present, and Android/iOS/web runners exist. `flutter analyze --no-fatal-infos`, tests, web build, and Android debug APK build pass. Local Node is 24 while Cloud Functions are configured for Node 22.
- Android Firebase app configuration is supplied locally and Firebase startup succeeds on the phone. The Android App Check debug token still needs registration if App Check enforcement is enabled. iOS/web Firebase app settings, OAuth provider credentials, Gemini enablement/quotas, Apple developer environment, and signing credentials remain unconfigured.
- The exercise bundle contains 861 attributed public-domain reference entries. They are not qualified human reviews and do not have approved animations; the in-app player continues to show a clear fallback. The source, license, and normalization script are retained with the project.
- Android Health Connect and iOS HealthKit native declarations are configured but not tested on devices. Firebase authentication, Firestore/Storage/AI flows, OAuth providers, Gemini setup/quotas, APNs/FCM registration, App Check enforcement, and signing credentials are not yet validated.
- Direct plan exercise edits and typed coach actions; full workout editing/local transaction recovery; background GPS and interval tracking; broader analytics/achievements; write-back/deduplication; notification coverage; emulator and integration tests remain open.

## Next work

Register the Android App Check debug token if enforcement is enabled, configure Firebase apps for iOS/web, and exercise authenticated Firebase flows. Obtain qualified exercise review and media redistribution rights before publishing animation records. Run iOS builds and health permission checks on macOS and physical devices.
