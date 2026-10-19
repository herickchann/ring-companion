# Colmi Portal consolidation

Audit date: October 19, 2026. Ring Companion, branded Ring Rhythm, is the continuing application.

Later on October 19, the app was renamed **RingBuddy**, with the tagline “Your ring. Your data. Your buddy.” The audit below records the earlier consolidation under the former name. The rebrand preserves the `ring_companion` package, native application identifiers and database name.

## Comparison

Compared the clean Colmi Portal `workout-learning` checkout (`9feea26`), its GitHub `main` (`813ad06`), and its Cursor `main` (`8850c9e`) against Ring Companion. Every one of the 111 Dart source files in Colmi Portal has a counterpart here. Package renaming and Dart formatting were normalized before reviewing functional differences. The workout-learning commit is already part of this app's source and is preserved in its Git ancestry.

| Capability from Colmi Portal | Result in Ring Companion |
|---|---|
| Pairing, remembered ring, automatic reconnect, Android background link | Already present, with persisted manual pause and stronger connection checks |
| Battery refresh, charging, history and export | Already present; retain Ring Companion's corrected packet offsets, zero-percent handling and observation timestamps |
| Activity, heart rate, HRV, stress, SpO₂, sleep and temperature history | Already present, with serialized sync and storage/error handling |
| Live heart rate and SpO₂ measurements | Already present |
| Sleep/readiness/activity scores, personal baselines, correlations and journal tags | Already present, with missing-data and sample-count gates |
| Manual and detected workouts, corrections, personal classifier, training profile, feature exports | Already present, including the old workout-learning branch |
| Gesture training, cycle insights, strain and body trends | Already present; experimental status retained |
| CSV/JSON export, deletion controls and one-way health sharing | Already present; Apple Health on iOS and Health Connect on Android |
| Goals, wearer profile, sensor scheduling and phone reminders | Already present |
| macOS application | Restored here with Ring Rhythm identity, current icons and Bluetooth entitlements; fixed macOS reminder permission requests |

## Deliberate exclusions

The old UI offered ring vibration/find, vibrating alarms, display notifications and unrestricted firmware flashing. These controls were already excluded from Ring Rhythm's normal UI because support on the target R09 has not been established. Their inherited protocol/model code remains available in this repository. Firmware information remains visible; experimental flashing requires `ENABLE_EXPERIMENTAL_OTA`.

Proprietary HRV stays in the local history and exports rather than being labelled as verified RMSSD or SDNN in a platform health store. macOS has no Apple Health sharing integration. None of these are gaps that copying the old UI would resolve.

## Repository and workspace

The private GitHub repository was renamed to `herickchann/ring-companion`, retaining the original Git history and release tags. Ring Companion's `main` includes the full workout-learning history and the continuing app. After pushing and verifying consolidation commit `95a10fc`, the obsolete Cursor repository `anotherbyte-official/colmi-portal` and local `/Volumes/Enclosure/Workspace/colmi-portal` checkout were deleted. The merged workout-learning branch and obsolete local remote references were removed. Only the new GitHub origin remains configured.

The old checkout's nested protocol-reference clone has no local changes; upstream attribution and links remain in the main README. It is not required to build the app. No duplicate Colmi Portal application classes remain in the Android source tree.

## Data and validation boundaries

This is a source/features consolidation. Ring Rhythm's mobile identifiers, database name and existing app data remain unchanged. It does not uninstall the separate Colmi Portal phone app or import its sandboxed database. Keep any old app data until deliberately exported or otherwise migrated. The restored Mac target uses Ring Rhythm's own identifier and data store.

The owner reports battery and other measurements working as of the audit date. Automated regression coverage and native compilation do not independently prove every sensor, background behavior or health-sharing permission path on the physical ring. See [validation](validation.md).
