# FitForge AI

FitForge AI is a Flutter fitness app source project for training plans, strength and cardio logs, nutrition, body progress, habits, and AI coaching. It is built around user-owned Firebase data and explicit consent for AI, health, location, and analytics features.

## Source available today

The project contains email and federated authentication flows, onboarding and profile persistence, safety-aware plan generation and acceptance, exercise browsing and saved routines, active workout logging, manual cardio and foreground GPS recording, read-only health-data summaries, body metrics and private photos, nutrition logs and reviewable AI estimates, a streaming coach conversation, habits, weekly insights, reminders, export, account deletion, Firestore and Storage rules, and Cloud Functions for deletion and weekly reviews.

Several requested product areas are still partial. The bundled exercise reference catalogue contains 861 public-domain records with attribution and instructions. These records have not received qualified movement review, and no technique animations are claimed as approved. The vector player, animation format, and review checklist are in `assets/schemas/exercise_technique_animation.v1.json` and `assets/exercises/animation_review_checklist.md`. Plans support free local template generation, optional consent-gated Gemini generation, a week calendar, and skip/move/swap revisions; direct exercise prescription edits, illness/travel adjustments, and typed coach actions remain unfinished. Full workout editing and process-death recovery, background GPS, interval timers, detailed history charts and muscle heatmaps, achievement reconciliation, health write-back and deduplication, and broader notification settings also remain open. Android, iOS, and web runners plus generated model/provider files and dependency lockfiles are present. Android can initialize Firebase from its native Gradle configuration without Dart defines; authenticated service flows still need runtime validation. See [IMPLEMENTATION_STATUS.md](IMPLEMENTATION_STATUS.md) and [VERIFICATION.md](VERIFICATION.md) for current results and remaining gates.

## Architecture

The interface uses a responsive deep purple, neon purple, and aqua mint design system, bundled Manrope and Inter typography, a public welcome page, adaptive navigation, and shared feature layouts. See [DESIGN.md](DESIGN.md) for design tokens, visual checks, and the free-tier AI configuration. AI features consistently use `gemini-3.5-flash-lite` through Firebase AI Logic; they do not embed a Gemini API key.

`lib/features/<feature>/{data,domain,presentation}` organizes repositories and service adapters, domain rules, Riverpod providers, and screens. `lib/core` holds configuration, routing, themes, time and unit calculations, and shared errors. Firebase security rules and indexes live in `firebase/`; trusted account and scheduled operations live in `functions/`; versioned AI prompts, schemas, and exercise-catalogue provenance live in `assets/`.

## Local build

1. Use Flutter **3.47.7 stable / Dart 3.13.5** and follow [SETUP.md](SETUP.md).
2. Android reads Firebase configuration from the local `google-services.json`. Web still requires Dart defines; iOS requires its Firebase plist. Follow [SETUP.md](SETUP.md) to configure those platforms.
3. Resolve dependencies and generated code, then run analysis, tests, and platform builds as separate checks.
4. Record results in [VERIFICATION.md](VERIFICATION.md); it distinguishes compiled targets from runtime and device-validation gates.

The app does not create demo accounts, fake health records, or sample analytics. Missing Firebase configuration produces a setup error instead of a mock production service. Web compilation and Flutter tests have passed, and Android Firebase startup now succeeds on the connected phone. Firebase authentication and data flows, iOS compilation, health permissions, signing, and release checks still need validation; the app is not ready for release.
