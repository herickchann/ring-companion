# Exact-ring acceptance worksheet

Status: **comprehensive acceptance not completed for version 0.2.0 (4)**. A limited Android battery/notification spot check is recorded in [validation](validation.md); the remaining worksheet is pending. Automated fixtures and Mac UI checks do not fill these fields. Target reported by owner: **RT09_V3.1 / RT09_3.10.22_260420**. Record the identifiers actually read before testing; do not reuse observations from another firmware.

See the [Gadgetbridge decoder benchmark](r09-decoder-benchmark.md) for source comparison, synthetic fixtures and the detailed capture replay command.

## Session record

| Field | Result |
|---|---|
| Date, phone/OS, app version | Pending |
| Observed hardware and firmware | Pending |
| Ring fit/finger, sensor settings | Pending |
| Local time zone, UTC offset, phone/ring clock difference | Pending |
| Capture filenames and comparison diary | Pending |

Enable Ring → Ring diagnostics only for the relevant sync/measurement window. Capture stops at 15 minutes or 1 MB; retain at most three captures. Export deliberately before retention removes an earlier file. Diagnostic files contain sensitive timestamps and sensor data despite identifier redaction. Keep shared fixtures minimal and anonymized. Do not reset, flash, or broadly probe the ring.

## Data contract, per stream

For heart rate, vendor HRV, vendor stress, oxygen ranges, skin temperature, sleep, activity and battery, fill a separate row below. Never infer cadence from a parser fixture or an empty successful transfer.

| Stream | Supported request/response | Cadence and publication lag | Retained days | Timestamp meaning/offset | Units/sentinels | Missing/known-zero behavior |
|---|---|---|---|---|---|---|
| Heart rate | Pending | Pending | Pending | Pending | Pending | Pending |
| Vendor HRV | Pending | Pending | Pending | Pending | Unverified scalar | Pending |
| Vendor stress | Pending | Pending | Pending | Pending | Unverified scalar | Pending |
| Oxygen min/max | Pending | Pending | Pending | Pending | Range, not point | Pending |
| Skin temperature | Pending | Pending | Pending | Pending | Pending | Pending |
| Sleep | Pending | Pending | Pending | Wake date pending | Vendor stages | Pending |
| Activity | Pending | Pending | Pending | Pending | Steps/distance/energy pending | Pending |
| Battery | Pending | Pending | N/A | Response observation time | Reported %/charging | Pending |

Current HR/HRV/temperature eligibility uses 60/60/30-minute coverage slots (HR uses hourly presence, not assumed sensor cadence). Verify before changing those defaults. Current V2 temperature routing is intentionally unchanged; adapt only with a bounded, reproducible exact-firmware capture and parser regression fixture.

## Short acceptance sessions

- [ ] Close QRing's BLE connection; pair RingBuddy and verify identity and sensor settings. Run the same sync twice; compare stored counts and sample times for idempotency.
- [ ] Interrupt a sync, reconnect, and repeat. Check completed/empty/failed stage outcomes separately. Check late published data is added without erasing corrections.
- [ ] Compare QRing sequentially against the same ring. Note counts, dates and range semantics. Agreement confirms interpretation of shared firmware output, not physiological accuracy.
- [ ] Start/stop each supported manual/live measurement; navigate away and background. Verify sensors stop and history requests do not overlap live sessions.
- [ ] Check out-of-range recovery, Bluetooth off/on, deny/regrant permissions, explicit pause across restart and intentional resume. Record clear errors and any duplicate prompts.
- [ ] Record labeled walking/running and a manual workout. Compare approximate boundaries, ensure correction/dismissal survives re-sync, and inspect overlap handling. Do not promote unsupported sport guesses.
- [ ] Observe a full charge and discharge. Compare raw level/charging with display and QRing; check 0%, stale age and reconnect. A plateau must stay reported, not be replaced by a fabricated estimate.

## Overnight and context diary

Wear for at least three nights. Record estimated bedtime, sleep onset, wake, awakenings, naps, fit, charging, shift work, travel and time-zone changes. Compare date mapping, unknown stages, gaps and publication lag. Edit a boundary across midnight, re-sync, restore original times, and verify both nights and following scores update. Confirm naps once and verify overlapping episodes do not double-count.

Collect at least seven usable nights for scores, then 14–28 calendar days with normal gaps/routine changes. Record whether each daily action was useful, irrelevant or confusing; check excessive prompts and score explanations. Personal feedback is not population validation. For experiments, fix the outcome before starting, keep a 14-day baseline and 14-day habit period, mark adherence and travel/unwell context, and require seven usable observations in each group.

| Night/date | Diary times/context | Ring/QRing comparison | Missing data or issue | Capture/result |
|---|---|---|---|---|
| 1 | Pending | Pending | Pending | Pending |
| 2 | Pending | Pending | Pending | Pending |
| 3 | Pending | Pending | Pending | Pending |

## Physical platform acceptance

- [ ] Android locked for 30 minutes and eight hours with foreground link; check recovery and power-management effects. Force-close/reopen separately; persistent BLE after force-close is not promised.
- [ ] iOS locked/background and restoration/resume, including permission revocation. Verify reconnect without a second competing QRing connection.
- [ ] Allow notifications deliberately. Check bedtime/caffeine OS delivery while locked, reboot, settings edits and time-zone/DST changes. The scheduling horizon is seven days and refresh requires app execution. Morning actions and battery alerts require fresh data while the app runs; test those separately from scheduled delivery.
- [ ] Test notification denial/regrant and repeated app starts. Verify stable reminder IDs, no duplicate delivery, snooze/dismiss and category cooldowns. Move reminders must remain unavailable.
- [ ] Enable/revoke Health sharing, repeat writes and delete this app's writes only. Verify vendor HRV and hourly oxygen ranges are not written as standard point HRV/SpO2. Android detailed sleep stages remain local.
- [ ] Export CSV plus context sidecar and JSON on each supported platform. Check edits, journal times, experiment definitions, score versions and missing values. Delete health data and restart; verify local history, captures and generated files are removed while pairing/preferences remain. Shared copies must be removed at their destination.
- [ ] Check VoiceOver/TalkBack, large text, reduced motion, light/dark themes, long errors and denied permissions on physical devices.

## Completion record

Attach observed outcomes and exact artifacts here. Any failed feature stays unavailable or explicitly uncertain until corrected and retested. Advanced raw-waveform, respiratory-rate, vascular age, AFib, fertility and clinical illness claims remain outside this release.

Result: **pending physical ring/phone sessions**.

Readiness v4 and strain v2 methodology, check-in evaluation and remaining reference-device validation are specified in [readiness validation](readiness-validation.md). Software checks do not complete physical acceptance.
