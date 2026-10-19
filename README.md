# RingBuddy

**Your ring. Your data. Your buddy.**

A Flutter app for **iOS, Android and macOS** with direct COLMI BLE access, a private local health history, and personal insights. Target ring: **RT09_V3.1**, firmware **RT09_3.10.22_260420**, as supplied by the owner.

RingBuddy is the continuing app, formerly Ring Rhythm. It incorporates the former Colmi Portal's feature set and Git history. See the [consolidation audit](docs/consolidation.md) for the feature comparison and retirement record. The `ring_companion` package name, bundle IDs and database name are retained so existing installations keep their data.

## What is included

- A light/dark interface with Today, Trends and Ring tabs, detailed sleep, heart, activity, live measurements, and battery history.
- Pairing and remembered devices, OS-assisted reconnect, foreground recovery, manual connection pause, and explicit progress/error states.
- Android connected-device foreground service and iOS Bluetooth central background mode/state restoration configuration. Background operation remains subject to the operating system; force-closing can stop reconnection until the app is reopened.
- Local SQLite history, repeatable sync, daily aggregates, 28-day personal baselines, and explainable sleep/readiness/activity scores.
- Journal tags, calendar-aligned correlations, workout recording/detection and experimental gesture/cycle tools.
- CSV/JSON exports, deletion controls, and optional sharing to Apple Health or Health Connect.
- Battery readings displayed exactly as reported, with reading age, charging status and history. No invented remaining-life estimate.

Scores are this app's transparent wellness heuristics, not Oura or Ultrahuman algorithms. Hardware capabilities, sensor quality and available history limit feature parity. The owner reports battery and other measurements working on the ring as of October 19, 2026. Comprehensive hardware acceptance remains pending; see [capabilities](docs/capabilities.md) and [validation](docs/validation.md).

## Run

Validated with **Flutter 3.44.9 / Dart 3.12.2**. Minimum Android API 26; iOS 15; macOS 11. Use a real device for Bluetooth testing.

```sh
flutter pub get
flutter devices
flutter run -d <device-id>
```

For Mac, use `flutter run -d macos`. Grant Bluetooth access when prompted. macOS supports local tracking, reminders and exports; Apple Health sharing is available on iOS, and the Android foreground service is specific to Android. Close the phone app's ring connection before connecting from the Mac.

For iPhone, open `ios/Runner.xcworkspace`, choose your Apple signing team, and enable HealthKit in the associated App ID if using Apple Health. Bluetooth background mode and the HealthKit entitlement are included. No signing account or distribution profile is embedded in this project.

On first use, grant Bluetooth access, close QRing's connection, then select your ring. Rings generally allow only one active central connection. If it is not found, wake it on the charger and retry. You can explore the interface without connecting; no fabricated readings are inserted.

## Verify and build

```sh
flutter analyze
flutter test
flutter build apk --debug
flutter build ios --simulator --debug
flutter build macos --debug
```

The Android debug APK is for local testing. Store distribution still needs release signing and platform review. The iOS simulator build checks compilation; simulators cannot verify the ring connection.

Regenerate the database only after schema edits:

```sh
dart run build_runner build --delete-conflicting-outputs
```

Capture UI previews from the test-only synthetic dataset:

```sh
flutter test test/ui_test.dart --update-goldens --dart-define=CAPTURE_PREVIEWS=true
```

## Structure

| Directory | Responsibility |
|---|---|
| `lib/data/colmi` | BLE discovery, V1/V2 codecs, parsers, serialized sync |
| `lib/data/local` | Drift schema, migrations and persistence |
| `lib/data/repositories` | Connection lifecycle, measurements and metrics |
| `lib/domain/services` | Baselines, scores, correlations, exports and health sharing |
| `lib/features` | Screens and workflows |
| `lib/core` | Theme, navigation, platform permissions and lifecycle |
| `test` | Protocol, connection, sync, data, analytics and interface tests |

## Data and scope

Data stays in the app's local store unless the user exports it or enables health sharing. No account, subscription, analytics backend or multi-user aggregation service is included. Aggregation means the wearer's own daily/history analysis. The SQLite database uses OS app sandbox protection; it is not separately encrypted. Android automatic backup is disabled; iOS backup follows the user's device settings. Exported files are sensitive and remain in app documents until removed with app storage.

One active ring and one wearer are supported. Optional Health sharing does not export the ring's proprietary HRV value as RMSSD/SDNN. Android sleep sharing is a whole session; detailed stages remain in RingBuddy.

Firmware details are read-only in normal builds. The inherited experimental flashing tool is hidden behind `ENABLE_EXPERIMENTAL_OTA`; it has not been validated for this hardware and is excluded from the supported feature set. Ring vibration, ring alarms and display notifications are not presented as supported R09 features.

## Provenance

The existing `colmi-portal` source credits [KpG782/colmi-ring-webapp](https://github.com/KpG782/colmi-ring-webapp), [tahnok/colmi_r02_client](https://github.com/tahnok/colmi_r02_client), and the [community COLMI protocol documentation](https://colmi.puxtril.com/commands/). That attribution is retained here. Additional R09 behavior research: [stansz/smart-ring](https://github.com/stansz/smart-ring). These are community reverse-engineering references, not a manufacturer guarantee for this firmware.

Review the original source and dependency license obligations before public redistribution. No new open-source license is assigned to the owner's application in this change.
