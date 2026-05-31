# FTL — One-time setup

This app is built; you just need to wire it to Firebase and OpenAI. Do these once, then `flutter run`.

## 1. Firebase project

1. Go to https://console.firebase.google.com → **Add project**. Any name (e.g. `ftl-prod`).
2. **Upgrade to the Blaze plan.** Functions deploy is blocked on Spark.
3. Enable services:
   - Authentication → Sign-in method: enable **Anonymous**, **Google**, **Apple**.
   - Firestore → Create database (production mode, your region).
   - Cloud Messaging (no setup needed yet).

## 2. FlutterFire wiring

From inside `ftl/`:

```sh
dart pub global activate flutterfire_cli
flutter pub get
flutterfire configure
```

Select your Firebase project; tick iOS and Android. This overwrites `lib/firebase_options.dart` with real values and drops `ios/Runner/GoogleService-Info.plist` + `android/app/google-services.json`.

> The repo ships a placeholder `lib/firebase_options.dart` that throws at runtime. Until you run `flutterfire configure`, the app will compile but crash on launch with a clear message.

## 3. iOS — Push & sign-in capabilities

In Xcode (`ftl/ios/Runner.xcworkspace`):

1. Target Runner → **Signing & Capabilities** → add:
   - **Push Notifications**
   - **Background Modes → Remote notifications**
   - **Sign in with Apple**
2. Set the bundle identifier to something you own (default is `com.example.ftl`).
3. In Apple Developer portal: create an **APNs Auth Key (.p8)** and upload it in Firebase Console → Project Settings → Cloud Messaging.

`ios/Podfile` is already set to `platform :ios, '13.0'` and `AppDelegate.swift` wires `UNUserNotificationCenter`.

Then:

```sh
cd ios && pod install && cd ..
```

## 4. Android — Sign-in fingerprints

In `android/app/build.gradle.kts`, `minSdk = 23` is already set and the Google services plugin is wired.

For Google sign-in, add SHA-1 / SHA-256 fingerprints to Firebase Console → Project Settings → Your apps → Android → SHA certificate fingerprints:

```sh
cd android && ./gradlew signingReport
```

Use the `debug` variant's fingerprints during development; add `release` ones before publishing. Then re-download `google-services.json` and replace `android/app/google-services.json`.

## 5. Cloud Functions + OpenAI key

```sh
cd functions
npm install
firebase login
firebase use --add        # select your project, alias "default"
firebase functions:secrets:set OPENAI_API_KEY
# Paste the OpenAI API key (sk-...). It lives in Google Secret Manager —
# never in this repo, never in Firestore.

# Hermes agent integration (required for the chat tab):
firebase functions:secrets:set HERMES_API_URL
# Paste the Hermes API server URL (e.g. https://hermes.yourdomain.com)
firebase functions:secrets:set HERMES_API_KEY
# Paste the Hermes API server bearer token (API_SERVER_KEY from hermes/.env)
```

Optional: override model IDs without redeploying via:

```sh
firebase functions:config:set plan_model="gpt-5.4-nano" execute_model="gpt-5.4-mini" execute_model_complex="gpt-5.4"
```

(Defaults in `functions/src/config/models.ts` match the spec. If a configured model 404s, calls fall back to `gpt-4o-mini` / `gpt-4o`.)

## 6. Firestore rules + indexes

```sh
firebase deploy --only firestore:rules,firestore:indexes
```

## 7. Run the app

```sh
flutter run                                    # device or simulator
firebase emulators:start --only firestore,functions   # optional, for local function dev
firebase deploy --only functions               # ship the five functions
```

## What's where

- Flutter app: `ftl/lib/` — see `lib/features/{hermes,home,task,finance,archive,account}/`
- Cloud Functions: `functions/src/` — `generatePlan`, `executeTask`, `rebalanceTiers`, `dailySummary`, `hermesChatProxy`
- Hermes Agent: `hermes/` — config, skills, MCP server, deploy scripts
- Rules: `firestore.rules`; indexes: `firestore.indexes.json`
- Theme: `ftl/lib/theme/` — light + dark, warm cream palette + Fraunces/Inter
- Priority formula: `ftl/lib/services/priority.dart` (client) + `functions/src/rebalanceTiers.ts` (server-of-record for `tier`)

## Known caveats

- **Anonymous → Google/Apple upgrade does NOT migrate data** when the target account already exists. The user keeps their existing account; tasks created while anonymous on this device stay on the anonymous user. The Account sheet shows a snackbar telling them this.
- **iOS push only works on real devices.** Use Android emulator to smoke-test FCM-driven flows in development.
- **App Check** is on with debug providers in debug mode and `playIntegrity` / `deviceCheck` in release. For App Check to validate, register your debug token in the Firebase Console (it prints to the device log on first launch).
- **iOS scheduled local notifications cap at 64 pending.** `NotificationsService.syncDeadlineReminders` keeps us under by scheduling only the 20 nearest within 30 days.
