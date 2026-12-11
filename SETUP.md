# Setting up GymPro

Everything here uses Firebase's free Spark plan. It does not ask for a card. If a page offers to upgrade to Blaze, you do not need it.

Until you finish these steps, the app works with the sample gym only.

## 1. Turn on accounts

In the [Firebase console](https://console.firebase.google.com), open your project, then Authentication, then Sign-in method. Turn on **Email/Password**.

## 2. Create the database and publish its rules

1. Open Firestore Database and create a database. Choose production mode and a region near your gym. The region cannot be changed later.
2. Open the Rules tab, replace what is there with the contents of `firebase/firestore.rules`, and choose Publish.

You can also publish the rules and indexes from this folder:

```powershell
npx firebase-tools deploy --only firestore
```

The rules keep each gym's records private to that gym. Do not go live with test-mode rules.

## 3. Android

The app is registered in Firebase as `com.fitforge.fitforge_ai`, its original name. Keep `android/app/google-services.json` where it is. People see the name GymPro.

## 4. The website

1. In Firebase, open Project settings and add a **web app**. It is free.
2. Copy its `appId` and `authDomain` into `.env.json` as `FIREBASE_WEB_APP_ID` and `FIREBASE_AUTH_DOMAIN`.
3. Build it with `bash tool/build_web.sh`.
4. Publish it on free Firebase Hosting:

```powershell
npx firebase-tools deploy --only hosting
```

The site also runs on Vercel. After building, publish it from this folder:

```powershell
npx vercel deploy build/web --prod
```

Vercel's free Hobby plan is for personal, non-commercial use. Use Firebase Hosting once the gym earns money from the site.

In Firebase, open Authentication, then Settings, then Authorized domains, and add the address people will use.

`.env.json` and `google-services.json` stay out of git.

## 5. iPhone

This needs a Mac with Xcode. Add an iOS app in Firebase with the bundle ID `com.fitforge.fitforgeAi`, put `GoogleService-Info.plist` in `ios/Runner`, then run `flutter build ios`. Apple charges a yearly fee to publish on the App Store. The iPhone version has not been built or tested.

## 6. Before Google Play

- Release builds are signed with a debug key so you can share them for testing. Create your own upload key and set it in `android/app/build.gradle.kts`.
- Google charges a one-time fee for a Play developer account. Sharing the APK yourself is free.
- Confirm the rights to the exercise photos (see Credits in the README).

## Free plan limits

Spark allows 50,000 database reads and 20,000 writes a day. That suits a typical gym. If the limit is reached, the database pauses until the next day and nothing is charged.

## Test the database rules

This needs Java and Node.js:

```powershell
npm --prefix firebase/tests install
npm --prefix firebase/tests test
```
