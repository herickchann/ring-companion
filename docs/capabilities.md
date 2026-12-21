# Capabilities and evidence

Target supplied by the owner: RT09_V3.1 / RT09_3.10.22_260420. On October 19, 2026, the owner reported battery and other measurements working. Core pipeline tests use synthetic fixtures; a separate Android battery/notification spot check is documented in [validation](validation.md). Neither establishes every command, cadence or overnight accuracy. Version 0.2.0 (4) adds the software described below. See the [implementation record](implementation-progress.md) and [uncompleted hardware worksheet](r09-hardware-acceptance.md).

| Feature | Implementation | Device validation still needed |
|---|---|---|
| Pairing and reconnect | GATT discovery, command and notification validation, remembered device, OS auto-connect, single setup attempt, explicit pause | iOS restoration, Android vendor power management, QRing contention |
| Battery | V1 battery parsing, accepts true 0%, rejects >100%, persistent observation time, charging/history, 5-minute polling when idle | Compare raw response and QRing across full discharge/charge; firmware percentage may be noisy or plateau |
| Heart rate | Historical and live readings; sampled overnight resting estimate with source/coverage gating and specific exclusion reasons | Sampling cadence, live stop, valid packet subtype on this firmware; sparse history may yield no resting estimate |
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
| Health sharing | Optional Apple Health / Health Connect sharing and explicit 30-day workout import | Real-device authorization, repeated sync, revocation and deletion behavior. Imports deduplicate by source record and session overlap |
| Firmware | Installed version and hardware details | Update tooling deliberately excluded from normal builds |

## Insight rules

- No sleep/readiness composite before seven qualifying recent nights within 14 calendar days; a current readiness score also needs usable current sleep and a cardiovascular signal with a qualifying personal reference.
- Overnight heart rate requires periodic log readings during recorded sleep, compatible with the current firmware/reference. At least three distinct hourly windows and 70% hourly presence are required, with no gap over two hours including window edges. Multiple readings within one hour cannot replace missing hours. This is hourly presence coverage, not a claim about the fraction of scheduled measurements captured.
- The resting estimate is the lowest sampled mean supported by at least three readings spanning ten minutes or more, with consecutive gaps no longer than an hour. This supports 5–60-minute logs; hourly observations never imply continuous ten-minute measurement. The Heart page shows usable counts, covered windows and the actual exclusion reason. Health-store resting exports use these same gates.
- The app's 30–210 BPM input bounds are engineering limits, not verified R09 sensor limits or a healthy range. There is no additional 35–120 BPM cutoff for overnight estimates. Activity peaks remain in the general trace; optional isolated-outlier rejection is restricted to resting samples with nearby observations of the same source. BPM alone cannot establish a sensor artifact or distinguish sleep, activity and awake rest.
- A waking reference for overnight dip requires low-movement activity buckets, excludes recorded sleep and confirmed workouts, and uses compatible periodic logs. Missing activity is unknown. Low movement is a proxy for awake rest, not a controlled measurement. Workout effort still uses its explicitly inferred awake-reference adjustment; it is not a measured daytime resting rate.
- Sleep duration can use ring-classified time plus explicitly logged manual extensions, with at least 90% accounted for. Stage-dependent efficiency/restfulness and stage-share baselines still require 90% ring-classified coverage. A corrected duration can count toward recorded nights without manufacturing sleep stages or claiming the unobserved time had no wake-ups.
- HRV/temperature eligibility uses occupied 60/30-minute windows respectively, at least three windows, 70% coverage and no gap over two hours. These are software policies pending exact-ring captures, not clinical or manufacturer accuracy thresholds.
- A personal reference uses the prior 28 calendar days, excluding days tagged unwell. Missing observations do not become zero-valued activity days.
- Schema v12 retains sample provenance, transfer outcomes, edits and prior score snapshots. Existing scores retain their algorithm label; recomputed scores use `r09-v3`. Transfer success alone does not establish wear or complete sensor coverage. Firmware/device changes quarantine incompatible history from current physiological calibration without deleting raw records.
- Correlations join by calendar date and lag, reject duplicate/nonfinite values and flat series, and are exploratory associations, not causal or diagnostic conclusions.
- Every score can expose its contributing measurements. These algorithms do not reproduce the proprietary Oura or Ultrahuman models.
- Skin temperature is labelled as skin temperature, not core body temperature. Proprietary HRV stays local because an SDNN/RMSSD mapping would misrepresent the data. Hourly oxygen min/max values are ranges; their midpoint is not a time-weighted mean and low-range hours are not discrete respiratory events. Neither is mirrored into a point oxygen reading in a health store.

## References

- [American Heart Association: heart rate](https://www.heart.org/en/health-topics/high-blood-pressure/the-facts-about-high-blood-pressure/all-about-heart-rate-pulse): most calm awake adults are 60–100 BPM; lower rates can occur during sleep or in athletes. These are interpretation ranges, not data-rejection thresholds.
- [American Heart Association: target heart rates](https://www.heart.org/en/healthy-living/exercise-and-physical-activity/fitness-basics/target-heart-rates): exercise targets depend on age and intensity; population estimates are general guides.
- [COLMI R09 product information](https://www.colmi.info/products/colmi-r09-smart-ring): manufacturer product context, not a public protocol contract.
- [Community command reference](https://colmi.puxtril.com/commands/): V1 command layout and battery data.
- [R02 client](https://github.com/tahnok/colmi_r02_client): independently implemented QRing-family protocol.
- [R09 observations](https://github.com/stansz/smart-ring/blob/main/docs/RING_BEHAVIOR.md): empirical behavior on another firmware; cannot establish support for the owner's newer build.
- [Apple Core Bluetooth background processing](https://developer.apple.com/library/archive/documentation/NetworkingInternetWeb/Conceptual/CoreBluetooth_concepts/CoreBluetoothBackgroundProcessingForIOSApps/PerformingTasksWhileYourAppIsInTheBackground.html): background modes and state restoration boundaries.
- [Android BLE background guidance](https://developer.android.com/develop/connectivity/bluetooth/ble/background): platform-managed background connection constraints.
