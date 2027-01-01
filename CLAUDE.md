# CLAUDE.md

Guidance for working in this repository. It holds two separate apps, both named Dev Settings: `android/`, and
`ios/` with only the function Keep screen on. Nothing is shared but the root files and the version. `README.md`
describes the apps for users; `docs/PROMPT.md` is the original specification of the Android app.

## Workflow

- `master` is protected. Every change reaches it through a pull request, and the `test` CI check must pass on
  the latest commit. Force pushes and deletion are blocked, and the rules also apply to administrators.
- Work on a feature branch. Merge pull requests with a merge commit (not squash) and delete the branch.
- A change users would notice adds a fragment in `changelog.d/` (see its README); never edit `CHANGELOG.md`
  directly. Other pull requests add none; CI never fails for a missing fragment.
- Releases are tags, not commits. Push `vX.Y.Z` from `master`; `.github/workflows/release.yml` builds the signed
  APK and the unsigned `.ipa` and publishes a GitHub release. The version name and code come from the tag, so do
  not edit them in `android/app/build.gradle.kts` or `ios/project.yml`.

## Android

### Commands

```bash
cd android
./gradlew testDebugUnitTest lintDebug assembleDebug   # what CI runs
./gradlew assembleRelease -PappVersion=1.2.3          # release build; debug-signed without SIGNING_* variables
```

- Lint treats warnings as errors. Fix the warning, or suppress it in code with a comment that says why.
- Run lint with network access before pushing. CI is online, and some lint checks only run online.

### Pinned versions

AGP 8.13.2, Kotlin 2.2.21, Gradle 8.14.3, `compileSdk` and `targetSdk` 36, `minSdk` 30. Newer library
versions need `compileSdk` 37, so lint's version checks are disabled in `android/app/build.gradle.kts`. Do not raise
versions as a side effect of other work.

### Code layout

Package `com.rangelreale.devsettings` under `android/app/src/main/java/`:

- `data/`: `SettingsStore` (interface over `Settings.Global`), `AndroidSettingsStore`, `DevSettingsRepository`
  (read and write logic), `DevSetting` (setting keys and "on" values), `WirelessDebugInfo` (IP address and
  adb port lookup).
- `keepon/`: keep-screen-on durations, state and the foreground service that holds the wake lock.
- `tiles/`: Quick Settings tiles. `BaseTileService` handles the permission check, observers and opening the app.
- `ui/`: Compose theme and the main screen.

### Conventions

- Read settings from the system every time. Do not cache them; the UI refreshes on resume and through a
  `ContentObserver`.
- Keep setting logic in `data/` free of Android framework calls, so it runs in plain JVM unit tests. Use literal
  setting keys rather than `Settings.Global` constants. Tests use `FakeSettingsStore`.
- Add a unit test for every change to read or write logic.
- User-facing text goes in `res/values/strings.xml`.

### Testing on a device or emulator

```bash
adb install -r android/app/build/outputs/apk/debug/app-debug.apk
adb shell pm grant com.rangelreale.devsettings android.permission.WRITE_SECURE_SETTINGS
adb shell cmd statusbar add-tile com.rangelreale.devsettings/.tiles.StayAwakeTileService
adb shell cmd statusbar click-tile com.rangelreale.devsettings/.tiles.StayAwakeTileService
adb shell settings get global stay_on_while_plugged_in
```

Turning on wireless debugging the first time on a network opens a system dialog. The setting stays 0 until
the user allows the network.

## iOS

```bash
ios/build.sh                          # what CI runs: simulator build and unit tests
SIMULATOR=<simulator ID> ios/build.sh # the same in a simulator you have, which is faster
VERSION=1.2.3 ios/package.sh          # unsigned .ipa, what a release attaches
```

- XcodeGen writes `DevSettings.xcodeproj` from `ios/project.yml`. Edit `project.yml`, never the project.
- iOS 17 or later, Swift 6, SwiftUI, no dependencies. CI uses the runner image `xcode-27`.
- `KeepScreenOnDuration.swift` holds the durations and the time format, and `KeepScreenOnModel.swift` the session. Both
  are free of UIKit: tests pass their own clock. Add a unit test for every change there.
- Keep the durations the same as in Android's `keepon/KeepScreenOnDuration.kt`.
- The app icon is `ios/AppIcon.svg`. Render it to `icon-1024.png` (1024 px, no alpha channel) after a change.
- The simulator never turns its screen off. To check that a session takes effect, look for `idleTimerDisabled` from
  `SpringBoard` in `xcrun simctl spawn <simulator ID> log show --info --debug`.
