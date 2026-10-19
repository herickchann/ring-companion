# Capabilities and evidence

Target supplied by the owner: RT09_V3.1 / RT09_3.10.22_260420. On October 19, 2026, the owner reported battery and other measurements working. The consolidation work did not capture a new BLE session; protocol fixtures prove decoding behavior, not that the hardware implements every command.

| Feature | Implementation | Device validation still needed |
|---|---|---|
| Pairing and reconnect | GATT discovery, command and notification validation, remembered device, OS auto-connect, single setup attempt, explicit pause | iOS restoration, Android vendor power management, QRing contention |
| Battery | V1 battery parsing, accepts true 0%, rejects >100%, persistent observation time, charging/history, 5-minute polling when idle | Compare raw response and QRing across full discharge/charge; firmware percentage may be noisy or plateau |
| Heart rate | Historical and live readings; overnight resting estimate | Sampling cadence, live stop, valid packet subtype on this firmware |
| HRV and stress | Local history and personal trends | Composite HRV semantics; not equivalent to verified RMSSD or SDNN |
| SpO2 | Historical min/max and spot measurement paths | Exact command/response behavior and sampling availability |
| Sleep | Stage timeline, duration, timing, nightly score and naps | Compare at least three nights and wake-date assignment with QRing |
| Temperature | V2 history decoder and baseline deviation | Some R09 firmware rotates V2 response types; current fixed-type path may need packet-guided adaptation |
| Activity | Steps, distance, energy, daily graphs and goals | Counter units/cadence and missing-vs-zero behavior |
| Readiness | Sleep plus current cardiovascular data, baseline gate, contributor breakdown | Heuristic usefulness; no claim of clinical or competitor equivalence |
| Trends | 28-day robust baselines, day-aligned correlations, journal comparisons | At least 14 paired days for correlations; at least 5 tagged and 5 untagged for comparisons |
| Workouts | Manual recording, detected sessions, correction/training tools | Ring motion availability, classification quality, calorie estimates |
| Gestures/cycle | Existing experimental tools retained | Hardware stream and scientific validation are incomplete; cycle estimates are not contraception |
| Health sharing | Optional one-way Apple Health / Health Connect | Real-device authorization, repeated sync, revocation and deletion behavior |
| Firmware | Installed version and hardware details | Update tooling deliberately excluded from normal builds |

## Insight rules

- No sleep/readiness composite before seven recorded nights; a current readiness score also needs current sleep and at least one current cardiovascular signal.
- A personal reference uses the prior 28 calendar days, excluding days tagged unwell. Missing observations do not become zero-valued activity days.
- Correlations join by calendar date and lag, reject duplicate/nonfinite values and flat series, and are exploratory associations, not causal or diagnostic conclusions.
- Every score can expose its contributing measurements. These algorithms do not reproduce the proprietary Oura or Ultrahuman models.
- Skin temperature is labelled as skin temperature, not core body temperature. Proprietary HRV stays local because an SDNN/RMSSD mapping would misrepresent the data.

## References

- [COLMI R09 product information](https://www.colmi.info/products/colmi-r09-smart-ring): manufacturer product context, not a public protocol contract.
- [Community command reference](https://colmi.puxtril.com/commands/): V1 command layout and battery data.
- [R02 client](https://github.com/tahnok/colmi_r02_client): independently implemented QRing-family protocol.
- [R09 observations](https://github.com/stansz/smart-ring/blob/main/docs/RING_BEHAVIOR.md): empirical behavior on another firmware; cannot establish support for the owner's newer build.
- [Apple Core Bluetooth background processing](https://developer.apple.com/library/archive/documentation/NetworkingInternetWeb/Conceptual/CoreBluetooth_concepts/CoreBluetoothBackgroundProcessingForIOSApps/PerformingTasksWhileYourAppIsInTheBackground.html): background modes and state restoration boundaries.
- [Android BLE background guidance](https://developer.android.com/develop/connectivity/bluetooth/ble/background): platform-managed background connection constraints.
