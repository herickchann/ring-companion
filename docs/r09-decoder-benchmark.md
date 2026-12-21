# R09 temperature and sleep decoder benchmark

Source comparison against Gadgetbridge commit [929352727e6e](https://codeberg.org/Freeyourgadget/Gadgetbridge/src/commit/929352727e6edf2e423eaabf3e395f3387cd6256/app/src/main/java/nodomain/freeyourgadget/gadgetbridge/devices/yawell/ring/YawellRingPacketHandler.java), functions `historicalTemperature` and `historicalSleep`, and the [sleep timeline sanitizer](https://codeberg.org/Freeyourgadget/Gadgetbridge/src/commit/929352727e6edf2e423eaabf3e395f3387cd6256/app/src/main/java/nodomain/freeyourgadget/gadgetbridge/devices/SleepSessionProvider.kt). Reviewed the source and tested RingBuddy with synthetic packets whose expected values were derived from that source. No exact-firmware capture or Gadgetbridge device export was available for this pass.

| Case | Findings |
|---|---|
| Temperature on ordinary dates | Both request the fixed temperature type `0x25`, skip the byte after the relative day, read 48 unsigned half-hour slots, omit zero and decode the rest as `20 + raw / 10` °C. The fixture matches slot, date and value across two days. |
| Sleep on ordinary dates | Both read the session day and little-endian start/end minutes. Both assign a start greater than the end to the previous evening and ignore zero-length stages. The benchmark covers an overnight session and a same-day nap. |
| Sleep with overlong stages | Gadgetbridge warns and saves the original span, then bounds the final stage at wake time when building its timeline. RingBuddy clips at decode time. Compare raw stored samples separately from the app timeline. |
| Sleep stages stop short of wake time | Gadgetbridge’s timeline extends the final stage to the reported wake time. RingBuddy marks the remaining minutes unknown. The fixture checks a 35-minute deep stage followed by 25 unknown minutes where Gadgetbridge would show 60 minutes of deep sleep. |
| Sleep bytes above 127 | Source-only observation. Gadgetbridge reads the stage duration and session byte count from signed Java bytes. RingBuddy reads unsigned bytes. An exact-firmware capture is needed to establish whether the ring sends values in this range. |
| Clock change | Gadgetbridge sets temperature clock hours and sleep's end time using calendar fields. RingBuddy adds elapsed time to local midnight. They can assign different displayed times after a daylight-saving transition. The fixture is on an ordinary date. Test a transition against a real capture before deciding which timestamp matches this firmware. |
| Temperature delivery | Both inspected implementations request a fixed response type. Matching packet layouts does not establish what the owner's firmware actually sends or how often it samples. |

## Paired device comparison

Use the hardware acceptance worksheet for the reported RT09_V3.1 / RT09_3.10.22_260420. RingBuddy and Gadgetbridge should connect sequentially to the same ring. Record device clock, phone time zone, sync times and firmware. On at least three nights, compare the same ring's temperature timestamps and values, sleep starts and ends, and stage durations. A diary can check the usability of sleep timing. Decoder agreement measures interpretation of the firmware's output.

Export a RingBuddy diagnostic capture and run the production decoders offline. The extra output contains private timestamps, temperatures and sleep stages.

```sh
dart run bin/replay_capture.dart --sleep-temperature /path/to/capture.jsonl
```

Match temperature using date and slot, compare both sides' missing slots, and report value differences in °C. For sleep compare start and wake time in minutes, then match contiguous stages within the same bounds. Replay uses the capture's recorded offset to reconstruct the request date and the host's local clock rules to decode it. Use the phone's time zone on the replay host for a clock-change comparison. Keep the capture and comparison output local.
