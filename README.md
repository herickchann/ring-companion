# RingBuddy

**Your ring. Your data. Your buddy.**

A Flutter app for **iOS, Android and macOS** with direct COLMI BLE access, a private local health history, and personal insights. Target ring: **RT09_V3.1**, firmware **RT09_3.10.22_260420**, as supplied by the owner.

RingBuddy is the continuing app, formerly Ring Rhythm. It incorporates the former Colmi Portal's feature set and Git history. See the [consolidation audit](docs/consolidation.md) for the feature comparison and retirement record. The `ring_companion` package name, bundle IDs and database name are retained so existing installations keep their data.

## What is included

- A light/dark interface with Today, Vitals, Trends and Guidance tabs, detailed sleep, heart, activity, live measurements, and battery history.
- Pairing and remembered devices, OS-assisted reconnect, foreground recovery, manual connection pause, and explicit progress/error states.
- Android connected-device foreground service and iOS Bluetooth central background mode/state restoration configuration. Background operation remains subject to the operating system; force-closing can stop reconnection until the app is reopened.
- Android's silent ongoing notification shows connection state, reported battery percentage, charging and the last reading time. Ring → Connection → Show or hide ring notification opens its Android visibility settings without switching off the link. Battery polling slows from 5 to 15 minutes in the background, allows device sleep, and skips sync/firmware transfers. Reconnect history downloads wait until foreground use; live sensors stop on backgrounding except during a recorded workout. No wake lock or exact alarm is used for the connection.
- Local SQLite history, repeatable sync, sample provenance, coverage gates, 28-day personal baselines and versioned, explainable sleep/readiness/activity scores.
- Editable sleep boundaries, unknown-stage preservation, confirmed naps, sleep-goal shortfall, and bedtime/wake guidance for regular, flexible and shift schedules.
- Timed journals, editable caffeine assumptions and estimates, a breathing timer, and one daily action with evidence, snooze and dismissal.
- Rest mode, recovery-aware movement goals with overrides, corrected workouts, and 14-day habit experiments with a fixed primary outcome, adherence and context exclusions.
- Calendar-aligned correlations and weekly reviews. Cycle temperature remains descriptive; period starts are manually logged.
- Opt-in bounded BLE diagnostics and offline packet replay for exact-firmware capability validation.
- CSV/JSON exports, deletion controls, and optional sharing to Apple Health or Health Connect. Settings also offers a manual import of the last 30 days of workouts.
- Battery readings displayed exactly as reported, with reading age, charging status and history. No invented remaining-life estimate.

Version **0.2.0 (4)** implements the core software roadmap. Open Ring → Sleep plan, Habits or Ring diagnostics; Today also links to its recommended action. Bedtime and caffeine reminders use OS scheduling for a rolling seven-day horizon, refreshed when the app runs. Morning summaries require the app to run with qualifying data. Move reminders are unavailable until motion coverage is verified.

Today shows one suggested next step with one action. Sleep guidance offers setup until a wake target, custom bedtime or learned wake pattern is available; afterward it names the planned bedtime and its inputs. The Sleep plan groups wake time, sleep goal and bedtime, with recorded patterns below. Explanations and temporary hiding are in the suggestion's options menu.

Scores are this app's transparent wellness heuristics, not Oura or Ultrahuman algorithms. Hardware capabilities, sensor quality and available history limit feature parity. The owner reports battery and other measurements working on the ring as of October 19, 2026. Comprehensive hardware acceptance remains pending; see [implementation progress](docs/implementation-progress.md), [capabilities](docs/capabilities.md) and [validation](docs/validation.md).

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
flutter build apk --release
flutter build ios --simulator --debug
flutter build macos --debug
```

The Android release APK still uses the project's development signing configuration and is for local testing. Store distribution needs release signing and platform review. The iOS simulator build checks compilation; simulators cannot verify the ring connection.

Record an optional capture in Ring → Ring diagnostics, sync, then stop and export it deliberately. Captures stop at 45 minutes or 1 MB, retain at most three files, and redact identifiers/profile writes. The data remains sensitive. Replay accepted RX records through the production decoders:

```sh
dart run bin/replay_capture.dart /path/to/capture.jsonl
```

Replay checks decoding, not the physical accuracy of the ring. Follow the [hardware acceptance worksheet](docs/r09-hardware-acceptance.md) for cadence, timestamps, overnight use and phone background behavior.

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

Data stays in the app's local store unless the user exports it or enables health sharing. No account, subscription, analytics backend or multi-user aggregation service is included. Aggregation means the wearer's own daily/history analysis. The SQLite database uses OS app sandbox protection; it is not separately encrypted. Android automatic backup is disabled; iOS backup follows the user's device settings. Exports include journals, experiments, sleep edits, provenance and score snapshots (a JSON sidecar accompanies CSV). Delete health data removes those records, captures and generated exports in app documents; copies already shared elsewhere must be removed there.

One active ring and one wearer are supported. Optional Health sharing does not export the ring's proprietary HRV value as RMSSD/SDNN or an hourly oxygen range as a point saturation. Android sleep sharing is a whole session; detailed stages remain in RingBuddy. A device/firmware change starts a new calibration window while retaining raw history.

Firmware details are read-only in normal builds. The inherited experimental flashing tool is hidden behind `ENABLE_EXPERIMENTAL_OTA`; it has not been validated for this hardware and is excluded from the supported feature set. Ring vibration, ring alarms and display notifications are not presented as supported R09 features.

## Provenance

The existing `colmi-portal` source credits [KpG782/colmi-ring-webapp](https://github.com/KpG782/colmi-ring-webapp), [tahnok/colmi_r02_client](https://github.com/tahnok/colmi_r02_client), and the [community COLMI protocol documentation](https://colmi.puxtril.com/commands/). That attribution is retained here. Additional R09 behavior research: [stansz/smart-ring](https://github.com/stansz/smart-ring). These are community reverse-engineering references, not a manufacturer guarantee for this firmware.

Review the original source and dependency license obligations before public redistribution. No new open-source license is assigned to the owner's application in this change.
