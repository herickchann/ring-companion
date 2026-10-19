# Validation record

## RingBuddy rebrand — October 19, 2026

- Version 0.1.1 (build 3) adopts RingBuddy across onboarding, app labels, connection notifications, permission descriptions and exports. Tagline: “Your ring. Your data. Your buddy.”
- `flutter analyze`: no issues. All 46 existing tests pass, including onboarding at compact/landscape sizes and enlarged text.
- Android release, iOS simulator debug and macOS debug builds pass. Packaged Android/iOS/macOS metadata uses RingBuddy; existing application identifiers and the `ring_companion` database name are unchanged.
- The Android APK is installed with `adb install -r` on Samsung SM-S918W; package metadata confirms version 0.1.1 (build 3), label RingBuddy and the original first-install timestamp. No app-storage clearing or uninstall is performed. A live launch is blocked by Samsung Work mode: the existing package is suspended by `com.samsung.android.app.routines` and Android opens `SuspendedAppActivity`. The device's mode settings were left unchanged.
- This is a branding update; the ring protocol, battery parsing and data schema are unchanged. Earlier records below retain the previous name.

## Consolidation checks — October 19, 2026

- `flutter analyze`: no issues.
- `flutter test`: all 46 tests pass, including battery parsing/persistence, reconnect, database migration, sync and UI coverage.
- Android release APK, iOS debug simulator and macOS debug builds pass.
- Android release installed with `adb install -r` on Samsung SM-S918W without clearing app storage. Activity launch succeeded; package metadata remains `com.anotherbyte.ring_companion`, version 0.1.0 (build 2). This consolidation does not change the version number or signing configuration.
- Restored Mac app launches and its onboarding screen renders with Ring Rhythm branding. The broader desktop hardware/permission flows still require manual testing.
- All 111 original Colmi Portal Dart source paths are represented in Ring Companion; functional differences were reviewed after normalizing imports and formatting.
- The owner reports battery and other measurements now working on their ring. No new raw BLE session was captured during this consolidation.

## Earlier build record — October 13, 2026

Date: 2026-10-13. Flutter 3.44.9, Dart 3.12.2. This is a development build, not a claim of a bug-free or clinically validated product.

## Automated coverage

46 tests passed in the completed suite before final packaging:

- V1 checksum/command validation, zero/full/invalid battery, firmware packet offsets, short live frames.
- V2 CRC vector, all fragmentation boundaries, coalesced/corrupt packets and reconnect reset.
- Sync waits for storage, storage errors surface, unrelated replies do not advance stages, concurrent sync is serialized, disconnect cancels pending work.
- Deliberate connection pause persists; resume respects it; reconnect requests coalesce; disconnect during Bluetooth setup prevents a late connection; late subscribers receive stored battery state.
- Repeat sync is idempotent; battery timestamp survives reconnect; v10→v11 migration preserves history; sleep belongs to wake date; battery log avoids redundant samples.
- Missing-data and readiness gates, calendar-aligned correlations, duplicates/nonfinite values, minimum comparison groups.
- Onboarding at compact, normal and landscape sizes with 1.8× text; readiness at narrow width with 2× text; Today/Trends/Ring rendered in light and dark themes and at 1.8× text against a synthetic local database.

Native compilation was verified for Android debug APK and iOS debug simulator. Simulator runtime execution was unavailable on this host; Ring Rhythm 0.1.0 (build 2) was subsequently installed successfully via ADB on the owner’s Samsung SM-S918W. Android reported a successful activity launch and the app process stayed running with no matching launch errors in its process logs. The phone was locked, so physical-screen verification awaits unlocking. No BLE session was performed. UI preview screenshots use **synthetic data**, loaded only by tests.

## Hardware acceptance checklist — pending

Use RT09_V3.1 / RT09_3.10.22_260420 and record phone model/OS alongside each result.

1. Close QRing's connection. Scan, grant permission, pair, verify the device identity, raw battery and installed firmware.
2. Complete initial sync. Compare supported metrics and timestamps to QRing without running both BLE connections together. Document missing/unsupported streams; do not fill gaps with synthetic values.
3. Walk out of range for 5 minutes and return. Toggle Bluetooth; deny/regrant permission. Check clear status and recovery without duplicate records or repeated dialogs.
4. Background with the screen locked for 30 minutes, then 8 hours. Test Android with its foreground link enabled and iOS with Bluetooth permissions. Deliberately force-close, reopen, and verify catch-up. Force-close persistence is not promised.
5. Tap Disconnect, restart the app, and verify it stays paused. Tap Connect and confirm recovery. Forget the ring and check saved health history remains.
6. Compare battery packet level/charging/age to the display during a full charge/discharge cycle. Verify low battery on the first reading, 0%, and a stale value after restart. A constant firmware-reported level must stay labelled as reported, not replaced by a fabricated estimate.
7. Start/stop each live measurement. Navigate away and background the app; verify sensors stop unless an intentional workout is recording. Confirm history sync does not overlap a live capture.
8. Wear overnight for three nights. Check stage timing, wake dates, gaps, time-zone changes and daylight-saving transitions. Accumulate at least seven nights for composite scores and 14 paired days for correlations.
9. Disable a sensor, re-enable it, sync twice, interrupt a sync, and reconnect. Confirm idempotency and visible partial failures.
10. Authorize/revoke Apple Health or Health Connect. Repeat sharing; verify no duplicate records and removal affects only this app's writes. HRV must not be exported as SDNN/RMSSD.
11. Export CSV/JSON on Android, iPhone and iPad. Check missing values, date units and popover placement. Delete health data, relaunch, and verify it is gone while pairing remains.
12. Test VoiceOver/TalkBack, large text, reduced motion, both themes and long error text on real devices.

## Release requirements

Choose release signing identities; test physical devices; verify source/dependency licenses; complete privacy and health-permission declarations; publish a privacy policy; resolve exact-firmware command differences found above. No cloud account or population-level analytics backend is included.
