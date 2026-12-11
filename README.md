# GymPro

One app for a gym and its members. The owner runs the gym with it and gives it to members, who train with it.

**Owners and trainers** look after members, plans, fees by UPI, cash or card, expenses, check-ins by QR code, renewals, enquiries, notices, classes, challenges, training programs and diet plans.

**Members** get their gym's program, 353 exercises for every body part with step-by-step instructions and a moving guide, a workout log with rest timer and plate calculator, food and water tracking, body measurements, personal bests and progress.

The sample gym opens without an account, so you can look around both sides straight away.

## What is in this folder

| Folder | What it is |
| --- | --- |
| `lib/` | The app. One Flutter codebase for Android, iOS and the browser |
| `lib/web/` | The computer layout the app uses in a browser |
| `site/` | The public front page: a 3D athlete that changes lift as you scroll |
| `firebase/` | Database rules and their tests |
| `tool/` | Scripts that build the website and the exercise library |

The front page and the app are published together. The front page is at `/` and its buttons open the app at `/app/`.

## Run it

You need Flutter 3.47.7. The front page also needs Node.js 22 or later.

```powershell
flutter pub get
flutter run
```

Build the website into `build/web` (run this in Git Bash):

```bash
bash tool/build_web.sh
```

Build the Android app for sharing:

```powershell
flutter build apk --release --split-per-abi
```

Check it:

```powershell
dart analyze
flutter test
```

Accounts and shared data need a free Firebase project. [SETUP.md](SETUP.md) has the steps, and none of them need a card. [DESIGN.md](DESIGN.md) explains the look of the app and the website.

## Credits

- Exercise text and photos come from free-exercise-db. Its licence is public domain, but the original photographer is not confirmed. Check this, or replace the photos, before you sell the app.
- The 67 filmed clips are by Goulart on wger.de, CC BY-SA 4.0, trimmed and resized. Keep the credit that the app shows.
- Fonts are under the SIL Open Font Licence. The texts are in `assets/type/licences/`.
- Exercise and food information is general guidance, not medical advice.
