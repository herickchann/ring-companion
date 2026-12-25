<div align="center">
  <img src="docs/images/icon.png" width="112" alt="RingBuddy app icon">
  <h1>RingBuddy</h1>
  <p><strong>Your ring. Your data. Your buddy.</strong></p>
  <p>A private companion app for the COLMI R09 smart ring, on Android, iOS and macOS.</p>
</div>

RingBuddy talks to the ring directly over Bluetooth and keeps everything on your device. There is no account, subscription or cloud.

## Screenshots

| Today | Vitals | Trends |
|:---:|:---:|:---:|
| <img src="docs/images/today.png" width="240" alt="Today: sleep, heart rate, activity and the week so far"> | <img src="docs/images/vitals.png" width="240" alt="Vitals: sleep and heart readings against your usual"> | <img src="docs/images/trends.png" width="240" alt="Trends: HRV, resting heart rate and a map of recent nights"> |
| **Sleep** | **Ring** | **Guidance** |
| <img src="docs/images/sleep.png" width="240" alt="Sleep: time asleep, sleep score and stages through the night"> | <img src="docs/images/ring.png" width="240" alt="Ring: connection, sync, live tools and maintenance"> | <img src="docs/images/guidance.png" width="240" alt="Guidance: readiness score, next step and routines"> |

<sub>Screens show sample data.</sub>

## What it does

- **Tracks** sleep, heart rate, HRV, blood oxygen, stress, skin temperature, steps and workouts.
- **Scores** sleep, readiness and activity against your own baseline, and shows what went into each score.
- **Guides** with a sleep plan, a caffeine log, reminders, movement goals and 14-day habit experiments.
- **Shares only when you ask**, through CSV or JSON export, Apple Health or Health Connect.

## How it works

```mermaid
flowchart TB
    Ring[COLMI ring] <-->|Bluetooth LE| Client[BLE client and sync]
    Client --> Parsers[Packet parsers]
    Parsers --> DB[(SQLite on device)]
    DB --> Engines[Baselines, scores and insights]
    Engines --> UI[Flutter screens]
    DB -.->|optional| Out[Apple Health, Health Connect, CSV, JSON]
```

1. **Connect.** The app speaks the ring's two Bluetooth services: one with fixed 16-byte commands, and one with larger packets for sleep, oxygen and temperature history.
2. **Store.** Decoded readings go into a local database, along with where each one came from.
3. **Compare.** Your baseline is the median of the past 28 days, so a few bad nights don't shift it. Sleep and readiness scores wait for at least seven nights of data.
4. **Show.** Missing data stays missing. It is never filled in with a guess.

### Tech

| Part | Built with |
|---|---|
| App | [Flutter](https://flutter.dev) and Dart |
| State | [Riverpod](https://riverpod.dev) |
| Navigation | [go_router](https://pub.dev/packages/go_router) |
| Bluetooth | [flutter_blue_plus](https://pub.dev/packages/flutter_blue_plus), with a custom COLMI protocol layer |
| Database | SQLite through [Drift](https://drift.simonbinder.eu) |
| Health sharing | [health](https://pub.dev/packages/health) for Apple Health and Health Connect |
| Reminders | [flutter_local_notifications](https://pub.dev/packages/flutter_local_notifications) |
| Background link | Kotlin foreground service on Android, Bluetooth background mode on iOS |
| Charts and ring art | Drawn in-app with Flutter's `CustomPaint` |
| Type | [Geist and Geist Mono](https://vercel.com/font) |

### Code layout

| Folder | What's inside |
|---|---|
| `lib/data/colmi` | Bluetooth client, commands, parsers and sync |
| `lib/data/local` | Database tables and migrations |
| `lib/data/repositories` | Connection, measurements, workouts and journal |
| `lib/domain` | Models, baselines, scores and insights |
| `lib/features` | Screens |
| `lib/core` | Theme, navigation, shared widgets and platform code |

## Run it

You need Flutter 3.44.9 and a real device, since simulators can't reach the ring. Minimum versions are Android 8 (API 26), iOS 15 and macOS 11.

```sh
flutter pub get
flutter run
```

For iPhone, first open `ios/Runner.xcworkspace` and choose your signing team.

The ring talks to one app at a time, so disconnect it from QRing before pairing. If it doesn't show up, put it on its charger for a moment to wake it.

### Check and build

```sh
flutter analyze
flutter test
flutter build apk --release
flutter build ipa --release
```

The Android build is signed with a debug key, so it is for testing and not for Google Play.

## Privacy

Your readings stay on your device unless you export them or turn on health sharing. The app makes no network requests, and the Android release doesn't ask for internet access. The database relies on your phone's app sandbox and isn't separately encrypted. On iPhone, it may be included in your device backups.

## Good to know

- Version **0.3.0 (5)**. Built for ring hardware `RT09_V3.1` with firmware `RT09_3.10.22_260420`; other COLMI rings may not work fully.
- The scores are wellness estimates, not medical advice, and sleep stages are the ring's own best guess.
- Testing on the ring itself is still in progress. See [capabilities](docs/capabilities.md), [validation](docs/validation.md) and the [hardware worksheet](docs/r09-hardware-acceptance.md).

## Credits

COLMI doesn't publish its protocol. This app builds on community work by [KpG782/colmi-ring-webapp](https://github.com/KpG782/colmi-ring-webapp), [tahnok/colmi_r02_client](https://github.com/tahnok/colmi_r02_client), [Gadgetbridge](https://gadgetbridge.org), [stansz/smart-ring](https://github.com/stansz/smart-ring) and the [COLMI command reference](https://colmi.puxtril.com/commands/).

RingBuddy is not affiliated with COLMI. No open-source license has been assigned.
