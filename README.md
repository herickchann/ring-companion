# Colmi Portal

Oura-style companion app for **Colmi R02/R09** smart rings. Flutter app for **Android and macOS** with direct BLE connection, local history, and baseline-aware readiness/sleep scores.

Protocol layer ported from [KpG782/colmi-ring-webapp](https://github.com/KpG782/colmi-ring-webapp) (MIT License), aligned with [colmi_r02_client](https://github.com/tahnok/colmi_r02_client) and the [Colmi BLE API](https://colmi.puxtril.com/commands/).

## Repository

- **Browse:** https://cursor.com/codebase/anotherbyte-official/colmi-portal
- **Visibility:** Private (change in repo settings)

### Clone

```bash
# Install the Origin CLI
curl -fsSL https://downloads.cursor.com/origin/install.sh | sh

# Sign in (also sets up git credentials)
origin auth login

# Clone the repository
origin repo clone anotherbyte-official/colmi-portal
```

If `origin` is not found after install:

```bash
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.zshrc
source ~/.zshrc
```

**Origin CLI docs:** https://cursor.com/docs/origin/cli

## Requirements

- Flutter 3.22+ (SDK ^3.12)
- **Android:** device with Bluetooth LE (API 26+)
- **macOS:** Mac with Bluetooth (macOS 11+), Xcode for building
- Colmi R09 or R02 ring
- Unbind ring from QRing before pairing

## Setup

```bash
cd colmi-portal
flutter pub get
dart run build_runner build --delete-conflicting-outputs
```

### Android

```bash
flutter run -d android
```

### macOS

```bash
flutter run -d macos
```

On first scan, macOS shows a system Bluetooth permission dialog (configured in `macos/Runner/Info.plist`). Ensure Bluetooth is enabled in **System Settings → Bluetooth**.

## Project structure

```
lib/
├── data/colmi/          # BLE protocol (V1 + V2 big-data)
├── data/local/          # Drift SQLite database
├── data/repositories/   # RingRepository
├── domain/              # Models + score/baseline engines
├── features/            # Onboarding, pairing, home, sleep, activity, vitals, gestures
└── core/                # Theme, routing, providers, widgets, lifecycle
```

## Features

- Onboarding + Bluetooth permissions
- Scan and pair R09/R02 rings (auto-sync after pairing)
- Full history sync: activity, heart rate, stress, SpO₂, sleep stages, HRV, temperature
- Home dashboard with readiness / sleep / activity scores
- Live vitals: heart rate (`0x69` data-request path) and SpO₂ spot checks
- Gesture trainer with raw accelerometer matching
- Auto-detected workouts (persisted after sync)
- Trends, correlations, cycle insights, export
- Foreground resume reconnect + quick sync
- Local persistence (Drift)
- Optional one-way sharing into Health Connect (Android) / Apple Health (iOS),
  which is also the only supported route into Samsung Health

## Known limitations

- **iOS** project exists but is not configured for release
- **macOS** requires Bluetooth permission on first scan; ring must be unbound from QRing
- **No background sync** while app is killed (foreground resume sync is supported)
- **Single ring** connection at a time
- **Samsung Health ignores third-party step data** (its policy since 2020), so
  steps reach Health Connect but stop there; sleep, heart rate, blood oxygen
  and workouts carry through
- **Sleep stages are not shared on Android**: Health Connect's plugin wraps each
  stage in its own session, so a night is shared as one session and the stage
  breakdown stays in this app
- **Apple Health** sharing needs the HealthKit capability enabled on the Runner
  target in Xcode

## Manual test checklist

1. Unbind ring in QRing on phone
2. Launch app → complete onboarding → grant Bluetooth
3. Scan → select `R09_XXXX` → connect → wait for initial sync
4. Home shows battery and steps after sync
5. Vitals → Start measuring → see BPM update within ~20s
6. Ring → Gesture trainer → record and match a gesture
7. Activity tab shows step chart and detected workouts after sync
8. Kill and reopen app → history persists; resume triggers a quick sync

## Reference web dashboard

The Next.js reference app lives at [KpG782/colmi-ring-webapp](https://github.com/KpG782/colmi-ring-webapp) for protocol documentation and browser testing (Chrome/Edge Web Bluetooth only).

## License

App code: your project license.

Colmi protocol reference: MIT — see the webapp repository.
