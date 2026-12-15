# AGENTS.md (DayDone app)

Flutter + GetX app with live users. It shares its Firebase backend with the web app; web is the base and the app follows it. Read `README.md` for setup, build commands and the environment table.

## Rules

- `main` = production (`daydone-83ae0`), `testing` = staging (`daydone-testing`). The environment is committed in code.
- Branch new work from `main`. Merge the feature branch into `testing`, verify, then merge the same feature branch into `main`.
- **Never merge `testing` into `main`**, and never carry environment config between them (`lib/configure/api_config.dart`, `android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist`).
- Before building or installing, check the branch and say which environment the build talks to.
- Build with Flutter 3.41.9. Do not upgrade Flutter, Gradle or dependencies to make a build pass.
- Do not push. The app developer makes store releases.
- No regressions for existing or legacy users.

## Gotchas

- `lib/Model` is imported as `model`; Linux needs the local `lib/model` symlink (see README).
- On Android, Firebase is configured by `google-services.json` (`main.dart` passes no options). `lib/firebase_options.dart` is used by web and the background message handler, and its Android and iOS entries point at production on both branches.
- Push notifications and the SMS credits return URL point at production on both branches. This is accepted; leave it unless asked.
- `flutter run` can uninstall an existing app that was signed with a different key. Ask before doing that on a user's phone.
