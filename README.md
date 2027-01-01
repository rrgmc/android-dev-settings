# Android Dev Settings

An Android app that toggles the developer settings I use most, without opening Developer options:

- USB debugging
- Wireless debugging
- Stay awake while charging (AC, USB and wireless)
- Keep screen on for a chosen time, charging or not

The app is for my own phones and Meta Quest headset. It is not published on the Play Store. It needs Android 11 (API 30) or later.

There is also an [iOS app](#ios-app) with only the last function: iOS lets no app change the others.

| Folder | Content |
| --- | --- |
| `android/` | The Android app |
| `ios/` | The iOS app |

Everything up to the section [iOS app](#ios-app) is about the Android app.

## Build

Requirements: JDK 17 or later, and the Android SDK with platform 36. Put the SDK path in
`android/local.properties` (`sdk.dir=...`) or in the `ANDROID_HOME` environment variable.

```bash
cd android
./gradlew assembleDebug
```

The commands below run from `android/` too. The APK is `app/build/outputs/apk/debug/app-debug.apk`. Install it with:

```bash
adb install -r app/build/outputs/apk/debug/app-debug.apk
```

Run the unit tests and lint with:

```bash
./gradlew testDebugUnitTest lintDebug
```

## Grant the permission

Changing these settings needs `android.permission.WRITE_SECURE_SETTINGS`. Only a computer can grant it, and
only once per installation:

1. Turn on USB debugging in Developer options and connect the phone to the computer.
2. Run:

   ```bash
   adb shell pm grant com.rangelreale.devsettings android.permission.WRITE_SECURE_SETTINGS
   ```

Until the permission is granted, the main screen shows a setup card with this command and a copy button, and every
switch stays disabled. The app notices the grant within a few seconds. It needs neither root nor Shizuku.

Developer options must be on for the settings to have effect. When they are off, the main screen explains how to
turn them on: open About phone and tap Build number seven times.

## Main screen

Each row shows the setting, its current value and a switch. Values come from the system on every resume and
through a content observer, so changes made in system Settings appear at once.

- Turning off USB or wireless debugging asks for confirmation, because a connected computer loses its connection.
- When wireless debugging is on, the screen shows the phone's address and port for `adb connect`, with a copy
  button. The port is found through the `service.adb.tls.port` property or, failing that, mDNS.
- The first time wireless debugging is turned on for a Wi-Fi network, Android asks whether to allow that network.
- "Open wireless debugging (pairing)" opens Developer options with the wireless debugging row highlighted. Tap the
  row title to reach pairing. Android has no public intent for the pairing screen itself.
- "Open Developer options" opens the system Developer options screen.

## Quick Settings tiles

Add the tiles from the Quick Settings edit screen. Every tile shows the real system state, and a long press opens
the app. Without the permission, a tile shows "Setup needed" and a tap opens the app on the setup card. (Android
does not deliver taps to tiles in the unavailable state, so these tiles stay inactive instead.)

| Tile | Tap |
| --- | --- |
| USB debugging | Turns USB debugging on or off. On a locked phone, it asks to unlock first. |
| Wireless debugging | Turns wireless debugging on or off. On a locked phone, it asks to unlock first. |
| Stay awake | Turns stay awake while charging on (AC, USB and wireless) or off. |
| Keep screen on | Moves to the next step: 5 min, 15 min, 30 min, 1 hour, until stopped, off. Each step restarts the countdown. The subtitle shows the time left. |

Tiles do not ask for confirmation.

## Keep screen on

A foreground service holds a screen wake lock. Its ongoing notification counts down the time left and has a Stop
action. On Android 13 and later, the app asks for notification permission the first time; without it, the screen
still stays on but the notification is hidden. The power button still turns the screen off.

Some phones ignore the wake lock while another app is in front. Samsung's One UI lets the screen time out anyway.
To prevent that, allow the app to display over other apps; the main screen has a button for it. While keep screen on
runs, the app then also shows an invisible overlay that keeps the screen on, whichever app is in front. From a
computer: `adb shell appops set com.rangelreale.devsettings SYSTEM_ALERT_WINDOW allow`.

## Meta Quest

The app also runs on Meta Quest headsets. It was tested on a Quest 3 with Horizon OS on Android 14.

### Set up a Quest

1. Turn on developer mode. This needs a Meta developer account. In the Meta Horizon app on your phone, open the
   headset's settings and turn on Developer mode. Restart the headset.
2. Connect the headset to the computer with a USB cable. Put the headset on and allow USB debugging for this
   computer.
3. Install the app and grant the permission:

   ```bash
   adb install -r app/build/outputs/apk/debug/app-debug.apk
   adb shell pm grant com.rangelreale.devsettings android.permission.WRITE_SECURE_SETTINGS
   ```

4. In the headset, open the Library, filter it by Unknown sources, and open Dev Settings. It opens as a flat panel.

To use adb without the cable, run `adb tcpip 5555` while the cable is connected. Then disconnect it and run
`adb connect <headset IP>:5555`. You can also turn on wireless debugging from the app: it shows the address for
`adb connect`. That address only accepts a computer that is already paired.

### Differences on a Quest

The app recognises a Quest by the `oculus.hardware.standalone_vr` system feature and changes as follows:

- USB debugging and wireless debugging work. Turning on wireless debugging opens the Quest's own dialog asking to
  allow the network, and the app shows the address for `adb connect`.
- The proximity sensor puts the headset to sleep about 20 seconds after it is taken off. Neither Stay awake nor a
  screen wake lock prevents that, so Stay awake is hidden.
- Keep screen on becomes "Keep headset awake". Besides the wake lock, it sends the
  `com.oculus.vrpowermanager.prox_close` broadcast, which makes the headset act as if it is worn. This is the
  same override that the Proximity Sensor switch in Meta Quest Developer Hub uses, and it needs no permission. The
  app sends it again every minute, and sends `com.oculus.vrpowermanager.automation_disable` when the time runs out
  or you stop it. The headset uses more battery while the sensor is overridden. If Android kills the app first, the
  override stays on until it lapses or the headset restarts.
- The warning that Developer options are off is hidden. The Quest does not set `development_settings_enabled`;
  developer mode is turned on in the Meta Horizon app instead.
- Quick Settings tiles are not available, because Horizon OS has no Quick Settings panel for them.

## iOS app

The iOS app, also named Dev Settings, holds the screen of an iPhone or iPad on for 5, 15 or 30 minutes,
1 hour, or until stopped, charging or not. It needs iOS 17 or later.

iOS allows this only while the app is in front. When you switch to another app or lock the device, the screen turns off
as usual and the countdown goes on. When you come back before the time is over, the app holds the screen on again, even
if iOS ended the app meanwhile. Picking another duration while it runs restarts the countdown.

### Build the iOS app

Requirements: a Mac with Xcode 27 and [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`).
This builds the app for the simulator and runs the unit tests:

```bash
ios/build.sh
```

### Install it on a device

A device accepts only a signed app. To sign it with your own Apple account:

1. Create `ios/Local.xcconfig` with the line `DEVELOPMENT_TEAM = <your team ID>`. Git ignores this file.
2. Run `xcodegen generate` in `ios/` and open `ios/DevSettings.xcodeproj`.
3. Choose your device and press Run.

Releases have an unsigned `.ipa`, which a sideloading tool can sign and install. `VERSION=1.2.0 ios/package.sh` builds
the same file in `ios/build/`.

## Releases

CI runs on every pull request and every push to `master` (`.github/workflows/ci.yml`). It builds and tests each app
whose folder changed, and runs lint for Android.

Pushing a tag such as `v1.2.0` runs `.github/workflows/release.yml`. It tests both apps, builds an APK signed with the
release key and an unsigned `.ipa`, and publishes them as a GitHub release. Both apps take their version from the tag.
The version name is `1.2.0`, and the Android version code and the iOS build number are
`major * 10000 + minor * 100 + patch`. Tag only commits on `master`. A tag such as `v1.2.0-rc.1` is published as a
prerelease. The release notes are the version's section of `CHANGELOG.md`.

```bash
git tag v1.2.0
git push origin v1.2.0
```

The release workflow needs two repository secrets:

| Secret | Value |
| --- | --- |
| `RELEASE_KEYSTORE_BASE64` | The keystore file, base64-encoded. |
| `RELEASE_KEYSTORE_PASSWORD` | The keystore password. It is also used as the key password. |

The key alias defaults to `rrgmc`. Set the repository variable `RELEASE_KEY_ALIAS` to use another one.

To build a signed Android release locally, set `SIGNING_STORE_FILE`, `SIGNING_STORE_PASSWORD`, `SIGNING_KEY_ALIAS` and
`SIGNING_KEY_PASSWORD`, then run in `android/`: `./gradlew assembleRelease -PappVersion=1.2.0`. Without these variables, release
builds are signed with the debug key.

## Author

Rangel Reale <realerangel@gmail.com>
