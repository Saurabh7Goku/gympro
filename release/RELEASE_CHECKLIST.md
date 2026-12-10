# Release checklist

Current release state: **not ready**. Source is incomplete and no build, emulator, or device checks have been run.

## Source and data

- [ ] Complete the missing product behavior listed in `REQUIREMENTS.md`; do not remove scope to clear a phase.
- [ ] Resolve `pubspec.lock` and `functions/package-lock.json` with the chosen toolchain.
- [ ] Generate and review Android/iOS/web runners and add native Firebase, HealthKit, Health Connect, GPS, notification, sign-in, and maps configuration.
- [ ] Obtain and review rights-cleared exercise data: at least 300 genuine records and 150 reviewed core records, with per-record provenance, license, attribution, instruction quality, and validated references.
- [ ] Add icons, splash art, original/licensed exercise media, privacy manifest, and localized disclosures.

## Security and operations

- [ ] Deploy and emulator-test Firestore/Storage rules and indexes, including unauthenticated denial, cross-user denial, malformed/oversized writes, catalogue write denial, and private media boundaries.
- [ ] Test account export contents and deletion across nested Firestore records, private Storage, FCM tokens, Auth, retries, and partial failures.
- [ ] Configure separate dev/prod Firebase projects, Auth providers, App Check, Gemini model allowlist/quotas/budget alerts, Remote Config, FCM/APNs, Scheduler, backups, logging, and alerts.
- [ ] Review AI data boundaries, prompt-injection handling, cost caps, retry bounds, model validation, and medical/readiness escalation copy.
- [ ] Exercise schema migrations, backup restore, account deletion recovery, function retry/idempotency, and deployment rollback.

## Verification and product review

- [ ] Run the commands in `SETUP.md` separately and record exact results in `VERIFICATION.md`.
- [ ] Run meaningful unit, widget, repository, emulator/security, AI-contract, backend, and end-to-end tests.
- [ ] Build Android and web; build iOS on macOS. Record each build independently.
- [ ] Physically test Android/iOS sign-in, health permissions and revocation, GPS foreground/background limits, session interruption/offline recovery, notifications/DST/deep links, and photo handling.
- [ ] Review screen readers, semantics, 48dp touch targets, contrast, text scaling, reduced motion, small screens, tablets, keyboard obstruction, and chart accessibility.
- [ ] Confirm no unsynced data is promised to survive uninstall and that online records survive reinstall.

## Store preparation

- [ ] Set Android application ID, signing key, Play declarations, target SDK, and Health Connect data-access declarations.
- [ ] Set iOS bundle ID, signing, HealthKit and notification capabilities, Health usage descriptions, privacy disclosures, and TestFlight validation.
- [ ] Complete data-safety/privacy forms, permission rationale, age rating, store screenshots, customer support and deletion instructions; obtain legal review where appropriate.
- [ ] Review billing plans, Maps tile terms/capacity, Gemini usage limits, and Firebase operational cost projections.
- [ ] Publish only after required acceptance gates have evidence and the release report lists all remaining limitations.
