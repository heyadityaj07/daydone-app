# DayDone (mobile app)

Flutter + GetX app for DayDone. It shares its Firebase backend with the web app, which is the base: the app follows it.

## Branches and environments

The environment is **committed in the code**, so the branch decides which backend a build talks to.

| Branch | Environment | Firebase project | Web app |
|---|---|---|---|
| `main` | Production (live users) | `daydone-83ae0` | web.daydone.co.uk |
| `testing` | Staging | `daydone-testing` | daydonestaging.vercel.app |

Files that differ between the two:

- `lib/configure/api_config.dart`
- `android/app/google-services.json`
- `ios/Runner/GoogleService-Info.plist`

### Release flow

1. Create the feature branch from `main`.
2. Merge it into `testing`, build and verify.
3. Merge **the same feature branch** into `main`.

**Never merge `testing` into `main`.** It would point production at staging. Merging `main` into `testing` is fine.

### Still pointing at production, even on `testing`

- Push notifications (`lib/services/notification_service.dart`).
- The return URL after buying SMS credits (`lib/controller/profile/sms_credits_controller.dart`).

This is known and accepted. Do not use a staging build to test either.

## Building and running locally

### Requirements

- **Flutter 3.41.9** (Dart 3.11). Newer releases such as 3.50 fail: they need a newer Gradle than this project uses. Keep a separate SDK for this project rather than upgrading the project.
- JDK 21 and the Android SDK.
- About 5 GB of free RAM for a build.
- A phone with USB debugging enabled (on Xiaomi/POCO also allow "Install via USB").

### Linux only

The folder is `lib/Model` but imports use `model`. Windows and macOS ignore the difference; Linux does not. Add a local link once:

```bash
ln -s Model lib/model
echo '/lib/model' >> .git/info/exclude
```

### Commands

```bash
flutter pub get
flutter run                  # install on the phone; r = hot reload, R = restart, q = quit
flutter build apk --debug    # build/app/outputs/flutter-apk/app-debug.apk
```

After a build, check `git status`. Do not commit incidental changes to `pubspec.lock`, generated plugin files or `android/.kotlin`.

### Installing over another build

All builds use the application ID `com.daydone.app`, so only one can be installed at a time. A build signed with a different key (for example the Play Store app, or an APK from another machine) must be uninstalled first, which clears its local data.

## Releases

Store builds are made by the app developer, who holds the signing files. Bump `version:` in `pubspec.yaml`, and release an app change only after its backend is live on that environment.
