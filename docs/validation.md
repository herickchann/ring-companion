# Validation record

## Daily suggestion and sleep-plan flow — October 20, 2026

- Today now presents one suggested next step and one visible action. Its options menu contains a plain-English explanation, hiding for two hours and hiding for today. Technical evidence remains stored locally without being shown as raw field names in the explanation.
- The sleep suggestion asks for setup until a wake target, custom bedtime or learned wake pattern is available. A configured plan names the bedtime, wake time and sleep goal; custom bedtimes are identified without claiming they provide the calculated sleep window.
- Sleep plan groups wake time, editable sleep goal and bedtime, with recorded patterns folded below. Goal changes persist to the existing preference, update the calculated bedtime and recompute scores; pending saves remain safe when leaving the screen.
- Analyzer clean; full regression suite **87 tests passed**. Four focused flow tests also passed after the final save-lifecycle refinement. Coverage includes setup/configured/custom copy, single-action navigation at 1.8x text, persisted goal changes, plain-English explanations and saved hide options. Phone previews in `test/goldens/suggestion_plan.png` and `sleep_plan_large_text.png` use test fixtures, not live readings.
- Release verification reproduced an Android update crash in `ScheduledNotificationBootReceiver`: Gson reported “Missing type parameter” while restoring saved reminders. Added the release ProGuard configuration required by the installed notification plugin, preserving TypeToken signatures/adapters and notification icon resources. See the [Gson guidance](https://google.github.io/gson/Troubleshooting.html#typetoken-raw). No reminder or health-data reset was used as a workaround.
- The final optimized Android APK builds and installs with `adb install -r` on Samsung SM-S918W. Launch reports `Status: ok`; the app process stays running after update restoration, with the foreground ring service active and no new crash in Android exit history. Version remains 0.2.0 (4); the original first-install timestamp and app-data inodes are unchanged. These checks verify update/startup, not overnight reliability or scheduled delivery. Existing physical ring acceptance limits below remain open.

## Core roadmap acceptance — October 20, 2026

- Version **0.2.0 (4)**; Flutter 3.44.9 / Dart 3.12.2. Phases 0–4 each passed analyzer and their full test suite before their own commit/push; see [implementation progress](implementation-progress.md).
- The final combined source, including Android connection-notification and background-polling work, passes **83 tests** in the isolated `r09-release-check` worktree. `flutter analyze --no-pub` is clean. This supersedes an earlier test run started while the background test was being edited, which timed out; the fixed combined snapshot passes.
- Added checks cover provenance/firmware isolation, migrations and preserved score snapshots, coverage gates, sleep edits and unknowns, nap overlap/day sleep, journal/caffeine timing, durable reminder planning, immutable experiment outcomes, adherence/context, exports/deletion, midnight rollover, concurrent preference writes, and Android notification/background semantics. New routine screens are covered at narrow width with large text.
- The offline replay CLI was run with a deliberately synthetic battery packet: one accepted frame and decoded battery reading, zero malformed records. It verifies decoder execution, not hardware capability.
- Mac runtime inspection covered onboarding/explore, Today without readings, sleep routine, journal, caffeine and the experiment empty state. No synthetic health readings were inserted into the running app. These flows were inspected before the final copy refinements; automated UI checks cover the final source.
- Final Android release APK, iOS simulator debug and macOS debug builds all pass. Packaged metadata confirms **0.2.0 (4)** on all three platforms; application identifiers are retained. Android still uses the existing development signing configuration. Nonfatal dependency warnings remain for Kotlin migration in `health` and Swift Package Manager support in `flutter_local_notifications`. No Android device is connected during this final pass, so the final artifact has not been reinstalled here. The earlier Android spot check below retains its own limits.
- Remaining: exact-firmware cadence/retention/temperature audit, real multi-night replay and diary comparison, physical reminder/reconnect/time-zone acceptance, health-store revocation/repeat sharing, full charge/discharge and a 14–28-day usefulness pilot. Use the [hardware worksheet](r09-hardware-acceptance.md); these cannot be inferred from parser tests or compilation.

## Battery and connection notification — October 19, 2026

- Android notification now displays connection state, reported battery, charging and the original battery reading time. Its Show / hide action and Ring → Connection visibility row open Android's channel settings; the background-link switch remains separate.
- Battery polling is 5 minutes in the foreground and 15 minutes in the background, skipped during history sync or firmware work. Background reconnects defer history downloads until resume. Adapter failures back off to 5 minutes in the background; OS-assisted reconnect remains in use. Live sensors stop on pause except during a recorded workout. The notification adds no wake lock, exact alarm, scanning loop or age-update timer.
- `flutter analyze --no-pub`: no issues. Full suite: 83 tests passed. Final notification/connection/interface checks: 18 tests passed. Virtual-time coverage verifies no battery request before 15 minutes and no request after the link drops; status tests cover 0%, unknown charge, preserved timestamps and connection loss without stale charging text.
- Release APK installed with `adb install -r` on Samsung SM-S918W without clearing storage. Android package metadata reports 0.2.0 (4). Notification permission was initially unrequested/disabled and enabled for this validation. Android's notification record reports an ongoing, low-importance connected-device service and the Show / hide action. A real ring reply `03 56 00 00 00 00 00 00 00 00 00 00 00 00 00 59` decoded to 86%, not charging; notification content matched “Ring connected” and “Battery: 86% · Last read”. The service and notification remained active after sending the app to the background.
- Not measured: sustained phone battery drain, overnight connection survival, physical out-of-range recovery, a complete charge/discharge cycle, or end-to-end interaction with Android's visibility controls. The phone was locked during these checks; notification content was verified through Android's system record, not visual inspection.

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
