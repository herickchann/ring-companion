# Capabilities and evidence

Target supplied by the owner: RT09_V3.1 / RT09_3.10.22_260420. On October 19, 2026, the owner reported battery and other measurements working. Core pipeline tests use synthetic fixtures; a separate Android battery/notification spot check is documented in [validation](validation.md). Neither establishes every command, cadence or overnight accuracy. Version 0.2.0 (4) adds the software described below. See the [implementation record](implementation-progress.md) and [uncompleted hardware worksheet](r09-hardware-acceptance.md).

| Feature | Implementation | Device validation still needed |
|---|---|---|
| Pairing and reconnect | GATT discovery, command and notification validation, remembered device, OS auto-connect, single setup attempt, explicit pause | iOS restoration, Android vendor power management, QRing contention |
| Battery | V1 battery parsing, accepts true 0%, rejects >100%, persistent observation time, charging/history, 5-minute polling when idle | Compare raw response and QRing across full discharge/charge; firmware percentage may be noisy or plateau |
| Heart rate | Historical and live readings; sustained low-rate overnight windows with coverage gating | Sampling cadence, live stop, valid packet subtype on this firmware; sparse history may yield no resting estimate |
| HRV and stress | Local history and personal trends | Composite HRV semantics; not equivalent to verified RMSSD or SDNN |
| SpO2 | Historical min/max and spot measurement paths | Exact command/response behavior and sampling availability |
| Sleep | Stage timeline including unknowns, duration, editable bounds preserved across re-sync, confirmed naps and revised stage-independent score | Compare at least three nights and wake-date assignment with QRing; stages remain vendor estimates |
| Temperature | V2 history decoder and baseline deviation | Some R09 firmware rotates V2 response types; current fixed-type path may need packet-guided adaptation |
| Activity | Steps, distance, energy, daily graphs, bounded recovery-aware goals, override and rest mode | Counter units/cadence; missing intervals stay unknown and cannot trigger move reminders |
| Readiness | Sleep plus current cardiovascular data, baseline gate, contributor breakdown | Heuristic usefulness; no claim of clinical or competitor equivalence |
| Trends | 28-day robust baselines, day-aligned correlations, journal comparisons | At least 14 paired days for correlations; at least 5 tagged and 5 untagged for comparisons |
| Workouts | Manual recording, detected sessions, correction/training tools | Ring motion availability, classification quality, calorie estimates |
| Sleep routine | Circular timing spread, work/free-day comparison, recorded seven-day shortfall, editable target wake/bedtime | Day types need manual logging; shortfall is against the chosen goal, not measured biological need |
| Habits/caffeine | Timed editable events with original time-zone offset, dose decay/range/bedtime projection and breathing timer | Estimates use editable half-life assumptions; the ring measures neither caffeine clearance nor breathing benefit |
| Daily action/reminders | Prioritized evidence, snooze/dismiss and persistent cooldowns; OS bedtime/caffeine reminders | Phone notification permission, restart, locked delivery and time-zone changes require physical acceptance; rolling horizon is seven days |
| Experiments | Fixed habit and outcome; 14-day baseline and habit periods; adherence, travel/unwell exclusions and mean difference | At least seven usable baseline and seven adherent outcome days, completed period; observational association only |
| Gestures/cycle | Gesture tools remain experimental; descriptive temperature trends and period journal; automatic cycle phase unknown | Hardware stream and scientific validation are incomplete; no fertility, ovulation or contraception feature |
| Diagnostics | Opt-in 15-minute/1-MB capture, three-file retention, redaction, parser counts and replay CLI | Real captures and per-stream cadence/retention audit still needed; no automatic probing or temperature routing change |
| Health sharing | Optional one-way Apple Health / Health Connect | Real-device authorization, repeated sync, revocation and deletion behavior |
| Firmware | Installed version and hardware details | Update tooling deliberately excluded from normal builds |

## Insight rules

- No sleep/readiness composite before seven qualifying recent nights within 14 calendar days; a current readiness score also needs usable current sleep and a cardiovascular signal with a qualifying personal reference.
- Engineering eligibility defaults require at least three readings, 70% expected slots and no gap over two hours. Assumed HR/HRV/temperature cadence is 30/60/30 minutes respectively; these are conservative software defaults pending exact-ring captures, not measured hardware facts.
- A personal reference uses the prior 28 calendar days, excluding days tagged unwell. Missing observations do not become zero-valued activity days.
- Schema v12 retains sample provenance, transfer outcomes, edits and prior score snapshots. Legacy scores retain their algorithm label; new scores use `r09-v2`. Transfer success alone does not establish wear or complete sensor coverage. Firmware/device changes quarantine incompatible history from current physiological calibration without deleting raw records.
- Correlations join by calendar date and lag, reject duplicate/nonfinite values and flat series, and are exploratory associations, not causal or diagnostic conclusions.
- Every score can expose its contributing measurements. These algorithms do not reproduce the proprietary Oura or Ultrahuman models.
- Skin temperature is labelled as skin temperature, not core body temperature. Proprietary HRV stays local because an SDNN/RMSSD mapping would misrepresent the data. Hourly oxygen min/max values are ranges; their midpoint is not a time-weighted mean and low-range hours are not discrete respiratory events. Neither is mirrored into a point oxygen reading in a health store.

## References

- [COLMI R09 product information](https://www.colmi.info/products/colmi-r09-smart-ring): manufacturer product context, not a public protocol contract.
- [Community command reference](https://colmi.puxtril.com/commands/): V1 command layout and battery data.
- [R02 client](https://github.com/tahnok/colmi_r02_client): independently implemented QRing-family protocol.
- [R09 observations](https://github.com/stansz/smart-ring/blob/main/docs/RING_BEHAVIOR.md): empirical behavior on another firmware; cannot establish support for the owner's newer build.
- [Apple Core Bluetooth background processing](https://developer.apple.com/library/archive/documentation/NetworkingInternetWeb/Conceptual/CoreBluetooth_concepts/CoreBluetoothBackgroundProcessingForIOSApps/PerformingTasksWhileYourAppIsInTheBackground.html): background modes and state restoration boundaries.
- [Android BLE background guidance](https://developer.android.com/develop/connectivity/bluetooth/ble/background): platform-managed background connection constraints.
