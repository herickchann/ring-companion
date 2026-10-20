# RingBuddy: Oura / Ultrahuman research and COLMI R09 implementation plan

Research date: October 19, 2026. Target: COLMI R09, owner-supplied hardware `RT09_V3.1`, firmware `RT09_3.10.22_260420`.

Implementation update, October 20, 2026: the core software work has been implemented in version 0.2.0 (4). The checkboxes below preserve the original research plan; current delivery and validation status is tracked in [implementation progress](../implementation-progress.md). Exact-ring multi-night and long-term acceptance remain incomplete.

## Recommendation

Build a trustworthy sleep, recovery and habits companion around the R09's existing history. Prioritize reliable data, understandable changes from the wearer's normal, and one useful action at the right time. Most near-term value comes from improving those layers, rather than adding more headline measurements.

The app already contains sleep/readiness/activity scores, robust baselines, body-strain analysis, a weekly review, journal comparisons and workout tools. Extend and correct these systems. The largest practical additions are sleep consistency and sleep shortfall, adaptive bedtime guidance, caffeine logging and timing estimates, recovery-aware movement goals, a unified recommendation system, and structured personal experiments.

Do not promise competitor measurement accuracy, physiological stress classification, respiratory rate, cardiovascular age, fertility prediction or precise workout intensity from the current historical summaries. Some could become research projects with additional signals; several are poor investments for this hardware.

This is a research and implementation specification. No runtime behavior was changed during this task, and no new BLE session was captured. Current repository documentation records the owner's report that battery and other measurements work; it still leaves comprehensive device acceptance pending.

## 1. Evidence and comparison scope

The code audit covers the current working tree, including its existing uncommitted changes. The active name is **RingBuddy**, formerly Ring Rhythm; the old Colmi Portal checkout is no longer present at its former path. Existing local files and changes should be preserved during implementation.

The competitive comparison uses the current Oura app and official Ring 5 specifications, with Ring 4 as a useful sensing reference. Ultrahuman's current materials describe both AIR and PRO. Their shared software is more relevant than a single hardware generation; specific features can depend on region, platform, membership and rollout. [Oura Ring 5](https://support.ouraring.com/hc/en-us/articles/50997181300243-Discover-Oura-Ring-5), [Ultrahuman AIR / PRO](https://www.ultrahuman.com/blog/ultrahuman-ring-pro-vs-ring-air/).

Evidence labels used below:

- **Documented:** a vendor describes a feature or sensor. This establishes the product's claim, not its accuracy.
- **Implemented:** the current app has a code path. This does not establish exact-firmware support.
- **Observed elsewhere:** a developer reports direct observations on a different R09 firmware. Useful for hypotheses and test cases.
- **Proposed:** our own design, thresholds or release gates. These are not recovered competitor algorithms or established clinical standards.

Exact competitor weights, training datasets, artifact rejection and model parameters are not public in the sources reviewed. Their published inputs explain the approach, but do not let us reproduce their validated performance.

## 2. Why these products are useful and attractive

The explanations of appeal below are product-design inferences from the documented experience, not a causal study of purchase or retention. Oura reported more than 5.5 million rings sold in a March 2026 company announcement, which is evidence of adoption rather than evidence that any single feature caused it. [Oura announcement](https://ouraring.com/blog/oura-acquires-doublepoint/).

| Product pattern | Why it helps | What RingBuddy should do |
|---|---|---|
| Comfortable, passive wear | A ring can collect nights without starting a session; consistent wear makes trends possible. | Make charging, fit, missing data and reconnection easy to understand. Software cannot change the R09's physical comfort. |
| A few understandable summaries | People can answer “How did I sleep?” and “How much should I take on?” quickly. | Keep Sleep, Readiness and Activity; explain the biggest contributor and data sufficiency. |
| Comparison with the wearer | A change from one's normal is often more useful than comparison with other people. | Preserve personal baselines; improve eligibility, recent-history requirements and context handling. |
| Practical timing | Guidance becomes useful at bedtime, before another coffee or after a sedentary stretch. | Add a personal daily schedule and reliable, restrained reminders. |
| Context and feedback | Tags and experiments help connect routines with subsequent nights. | Extend existing journals into timed events and guided experiments. |
| Long-term story | Weekly changes make accumulated data useful beyond a daily score. | Improve the existing weekly review with coverage and one next experiment. |
| Optional depth | Interested users can inspect contributors, graphs and explanations. | Let every recommendation open its actual evidence. |

Oura combines detailed summaries with tags, reports, experiments and Advisor. Ultrahuman emphasizes actionable timing and modular PowerPlugs; its core features do not require a subscription, although some partner PowerPlugs cost extra. These are different product propositions, rather than proof that one scoring system is superior. [Oura app](https://support.ouraring.com/hc/en-us/articles/360058599753-How-to-Use-the-Oura-App), [Ultrahuman feature overview](https://www.ultrahuman.com/global/how-it-works/).

For RingBuddy, a credible differentiator is transparent, local analysis for an affordable ring: explain what was measured, what changed, what is uncertain, and what the wearer can try. Avoid competing on the number of medical-sounding metrics.

## 3. Sensors: similar categories, different information

| Capability | Oura | Ultrahuman | COLMI R09 | Consequence for RingBuddy |
|---|---|---|---|---|
| Optical pulse sensing | Ring 5: red/green/infrared LEDs and photodetectors | AIR: infrared PPG plus red/green/infrared LEDs; PRO has a redesigned PPG system | COLMI lists a Vcare VC30F heart-rate sensor | HR and oxygen paths exist in our app; equal sensor categories do not establish equal optics, sampling or accuracy. |
| Motion | Accelerometer | Six-axis motion sensing | COLMI lists STK8321; Sensortek identifies it as a three-axis, 12-bit accelerometer | Do not assume a gyroscope. Steps, movement patterns and experimental live gestures are plausible. |
| Temperature | Digital temperature sensor | Skin-temperature sensor | Manufacturer explicitly advertises temperature sensing; exact sensor part unspecified | Personal skin-temperature deviations are plausible after retrieval and coverage are validated. |
| Raw signals accessible to us | Manufacturer controls its own sensing and firmware | Manufacturer controls its own sensing and firmware | Our current app decodes processed history and live acceleration, not a validated PPG waveform | Proprietary analysis cannot be recreated from sparse summaries alone. |
| GPS, glucose, EEG, ambient light | Not established by the ring sensor lists | Not established by the ring sensor lists | No support established | Routes need phone GPS; glucose needs another sensor; sleep stages are inferred; daylight exposure is not measured. |

Sensor sources: [Oura Ring 5 specifications](https://ouraring.com/store/rings/oura-ring-5), [Ultrahuman AIR specifications](https://www.ultrahuman.com/au/ring/buy/?color=RAW_TITANIUM), [COLMI R09 specifications](https://www.colmi.info/products/colmi-r09-smart-ring), [Sensortek STK8321](https://www.sensortek.com.tw/index.php/en/products/mems-sensor/).

Oura's engineering material illustrates why sensor count alone is misleading: Ring 4 used 18 optical paths; Ring 5 uses 12 redesigned paths, with changes to geometry, skin contact and LEDs. We cannot reproduce those hardware improvements in an app. [Ring 4 sensing](https://ouraring.com/blog/smart-sensing/), [Ring 5 sensing](https://ouraring.com/blog/inside-the-ring-oura-ring-5/).

### What the app currently receives

These are the current parser contracts, not a guarantee of delivery or correctness on every R09:

| Stream | Current transport / representation | Information available | Important limitation |
|---|---|---|---|
| Heart rate | `0x15` historical log; `0x1E` / `0x69` live paths | Timestamped whole BPM | Does not preserve individual pulse intervals. Cadence must be measured. |
| HRV | `0x39`, `HalfHourLogParser` | Single-byte vendor value per slot | Code calls it milliseconds, but the statistic and unit mapping are not verified. |
| Stress | `0x37` | Vendor score per slot | A derived output, not a separate stress sensor. |
| Sleep | V2 `0xBC`, type `0x27` | Session boundaries and stage-duration pairs | Already classified by firmware; not raw signals or measured brain activity. |
| Oxygen | V2 type `0x2A` | Hourly minimum and maximum | Their midpoint is not a time-weighted mean; events cannot be reconstructed. |
| Temperature | V2 type `0x25` | Decoder assumes half-hour samples, `(byte / 10) + 20 °C` | Fixed response routing and date assignment need exact-firmware verification. |
| Activity | `0x43` | Steps, energy, distance in time buckets | Verify actual bucket length, units, zero suppression and completion. |
| Live acceleration | `0xA1` | Three signed axes | Useful while streaming; not a historical motion trace. |
| Battery | `0x03` plus notifications | Reported percentage / charging | An observation made by the app, not an on-ring battery history. |

Source code: [history parsers](/Volumes/Enclosure/Workspace/ring-companion/lib/data/colmi/parsers/history_parsers.dart), [V2 parsers](/Volumes/Enclosure/Workspace/ring-companion/lib/data/colmi/parsers/big_data_parsers.dart), [live parsers](/Volumes/Enclosure/Workspace/ring-companion/lib/data/colmi/parsers/live_parsers.dart), [commands](/Volumes/Enclosure/Workspace/ring-companion/lib/data/colmi/colmi_commands.dart). The [community protocol](https://colmi.puxtril.com/commands/) is reverse-engineered and includes commands for a broader device family; a command's presence is not proof of R09 hardware support.

**Separate-firmware observations:** a developer's `RT09_3.10.21_251107` / `RT09_V3.1` log reports approximately 15-minute HR, hourly HRV, hourly oxygen bounds, and delayed completed-day temperature with rotating V2 request slots. HRV is a composite, not RR intervals. Raw PPG and acceleration are reported as live-only, with substantial streaming battery cost; HRV retention was shorter than other logs. Treat these as test hypotheses for our newer firmware, not its confirmed specification. [R09 observations](https://github.com/stansz/smart-ring/blob/main/docs/RING_BEHAVIOR.md).

## 4. Feature comparison and feasibility

Competitor feature descriptions in this table are supported by the feature-specific sources in section 5 and the product/app sources above. “Existing” means implemented, not comprehensively validated on the owner's ring.

| Feature / user benefit | Oura / Ultrahuman approach | RingBuddy today | R09 decision |
|---|---|---|---|
| Nightly sleep summary | Duration, timing, interruptions, stages and contributors | Existing timeline, naps and seven-component score | Improve: prioritize reliable duration and timing. |
| Readiness / recovery | Personal sleep and physiological trends | Existing seven-contributor heuristic | Improve eligibility, trend windows, coverage and explanations. |
| Sleep shortfall | Recent sleep compared with need / baseline | Seven-night average contributor; no explicit shortfall model | Build a transparent sleep-goal shortfall estimate. |
| Sleep consistency | Bed/wake regularity and longer-term patterns | Bedtime drift; weekly bedtime spread | Add wake time, midpoint and workday/free-day comparisons. |
| Bedtime guidance | Learns from sleep patterns | Fixed user bedtime and reminder | Build an editable recommended window. |
| Caffeine timing | Logged dose plus estimated clearance and sleep timing | Caffeine day tag only | Build; requires no new ring sensor. |
| Circadian guidance | Sleep, activity and temperature patterns | No dedicated schedule feature | Build schedule guidance; avoid claiming measured biological phase. |
| Activity / movement | Daily amount, distribution and training consistency | Steps, goals, active-minute estimate, inactivity, score | Improve evidence of inactivity and time-bucket semantics first. |
| Adaptive goals / rest mode | Goals respond to recovery and rest needs | Fixed goals; unwell tag | Build gentle, bounded adjustments and explicit rest mode. |
| Body strain | Multiple biometrics diverge from baseline | Existing StrainWatch, tags and body screen | Harden; show unusual signals, not predicted illness. |
| Weekly recovery | Multi-day stress/recovery story | Existing BodyWeek and weekly review | Improve existing review before adding another score. |
| Daytime stress / recovery | Contextual HR, HRV, motion and temperature | Vendor stress plus basic trends | Conditional: first show reported stress; derive a new model only with sufficient aligned data. |
| Dynamic recovery | Ultrahuman updates recovery during the day | Mainly nightly readiness | Conditional: show new evidence separately; no automatic boost for opening a breathing timer. |
| Personal experiments | Habit logging and outcome comparison | Existing correlations and tag comparisons | Build structured experiments on top. |
| Workout detection | Motion recognition, HR, manual corrections | Existing manual/live/detected workouts and training | Validate walking first; coarse history cannot identify every sport. |
| Guided recovery sessions | Breathing / relaxation with optional physiology | No dedicated guided session | Build a simple timer; measure a response only when supported. |
| Cycle tracking | Temperature plus cycle history / partner models | Experimental temperature-threshold phase guess | Replace with logging and descriptive trends first. |
| Respiratory rate | Derived from pulse timing / waveform | No supported historical stream | Research only; cannot compute from sparse BPM or HRV summaries. |
| Breathing disturbances | Higher-resolution overnight analysis | Hourly oxygen bounds and “dip” heuristic | Reframe as oxygen ranges; no ODI/AHI/apnea result. |
| Cardiovascular age | Oura estimates from PPG morphology / PWV | None | Defer; no validated waveform/model or reference study. |
| VO₂ max / fitness testing | Modeled fitness with extra inputs / tests | No validated capacity estimate | Future phone-assisted test or import, separately validated. |
| Glucose / blood markers | Separate glucose and laboratory products | None | External integration only; not derivable from this ring. |
| AI advisor | Grounded explanation of measured data | Deterministic DayBrief and summaries | Improve local rules first; optional AI explanation later. |
| Data ownership / integrations | Connected ecosystems | Local SQLite, export, optional one-way Health sharing | Preserve; add imports only with clear provenance and deduplication. |

## 5. How the useful features are produced

### 5.1 Sleep: signals, classification, then interpretation

The general pipeline is optical pulse + motion + temperature → signal processing → inferred sleep/wake and stages → duration/timing summaries → score and guidance. Ultrahuman documents this multimodal process. Neither ring measures EEG. [Ultrahuman sleep-duration methodology](https://www.ultrahuman.com/science/explainers/sleep-duration/).

Oura publishes seven sleep contributors: total sleep, efficiency, restfulness, REM, deep sleep, latency and timing. Ultrahuman publishes five broader dimensions: duration, restfulness, restorative sleep, timing and overnight vitals. Their public descriptions do not disclose complete weighting functions. [Oura sleep contributors](https://support.ouraring.com/hc/en-us/articles/360057792293-Sleep-Contributors), [Ultrahuman Sleep Index](https://www.ultrahuman.com/science/explainers/sleep-index/).

Validation depends on model, population and outcome. A 96-participant Gen3 study compared Oura with polysomnography; it disclosed Oura funding. Ultrahuman's current stage page reports approximately 62% four-stage agreement over 23 paired nights against a home EEG test and says its benchmark is not peer-reviewed. These are different protocols and cannot be ranked by comparing headline percentages. Neither validates COLMI's staging. [Oura study](https://pubmed.ncbi.nlm.nih.gov/38382312/), [Ultrahuman benchmark](https://www.ultrahuman.com/science/accuracy/sleep-stages/).

**Our implementation:** retain firmware stages as estimates. Validate segment totals against session duration; preserve unknown segments rather than converting them to sleep or wake. Separate detected sleep onset from actual time the wearer got into bed. If the ring does not report pre-sleep time, latency is unknown rather than zero. Let the wearer correct boundaries, with the original record retained. Do not manufacture deep/REM from HR summaries.

Proposed score revision: duration 45%, efficiency 20%, regularity 20%, fragmentation 15%; stages remain descriptive until we have stronger evidence. If a contributor is unavailable, first apply minimum coverage requirements, then reweight. These weights are a starting product heuristic requiring replay and user-feedback evaluation, not a validated sleep-quality scale.

### 5.2 Readiness: comparison over several timescales

Oura documents nine contributors, mixing overnight physiology with sleep/activity history. Its balance contributors use recent weighted windows compared with longer references. The documentation is not completely uniform: the general readiness article describes two-month references, while the HRV-specific contributor describes a three-month reference. We should choose and version our own method rather than claim an exact copy. [Oura contributors](https://support.ouraring.com/hc/en-us/articles/360057791533-Readiness-Contributors), [Oura readiness overview](https://support.ouraring.com/hc/en-us/articles/360025589793-An-Introduction-to-Your-Readiness-Score).

Ultrahuman describes sleep, resting HR, HRV, temperature and stress rhythm as recovery contributors. Its current explanation says overnight inputs settle by waking and daytime stress rhythm can adjust the result by up to ten points either way. This describes intended behavior, not a public formula. [Dynamic Recovery](https://www.ultrahuman.com/science/explainers/recovery-score/). Its AIR / PRO comparison also says AIR's default Chill Mode disables Stress Rhythm and affects those real-time adjustments: headline battery life and full daytime analysis are not the same operating condition. [Power-mode differences](https://www.ultrahuman.com/blog/ultrahuman-ring-pro-vs-ring-air/).

**Our implementation:** keep the existing median/MAD reference initially. Compare a qualifying current night with the prior 28 calendar days; add recent 7/14-day trends once enough valid days exist. Introduce a 60-day secondary reference only after collecting enough history and evaluating baseline drift. Require current sleep plus qualified cardiovascular data and sufficient per-contributor history. Expose the reference period and coverage.

Do not count the same underlying change several times at full weight through RHR, vendor stress, HRV and a new strain score. Do not treat ever-higher HRV or ever-lower HR as universally better. Add bounded departures and context, with conservative interpretation of unusually extreme values.

### 5.3 HRV: what we can and cannot calculate

Pulse timing variability requires individual pulse intervals. Ultrahuman documents overnight PPG-derived HRV and personal comparisons; Oura describes five-minute samples averaged over sleep. A proprietary scalar called HRV does not tell us which variability statistic produced it. [Ultrahuman HRV](https://www.ultrahuman.com/science/explainers/heart-rate-variability/), [Oura HRV](https://support.ouraring.com/hc/en-us/articles/360025441974-Heart-Rate-Variability).

**Our implementation:** label the R09 field “Ring HRV” with unverified vendor units; use it only for comparisons within the same compatible firmware and device. Preserve existing values during migration. Store a metric-definition identifier so a later verified RMSSD stream cannot silently replace this series. Continue excluding it from SDNN/RMSSD exports.

If a short research capture establishes sufficiently precise pulse timestamps, we can investigate pulse-rate variability. A PPG-derived result is not automatically ECG-equivalent HRV; peak timing, motion rejection, dropped samples and comparison with a reference are essential. Do not infer interval variability from `60,000 / BPM` values taken minutes apart.

### 5.4 Body strain and daytime stress

Oura's daytime stress uses HR, HRV, motion and temperature, comparing relatively inactive waking periods with personal norms. Its Resilience summarizes daytime stress, daytime recovery and nighttime recovery over 14 days. Symptom Radar monitors several deviations and exposes insufficient-data states. [Daytime Stress](https://support.ouraring.com/hc/articles/21205822135315-Daytime-Stress), [Resilience](https://support.ouraring.com/hc/en-us/articles/25358829055251-Resilience), [Symptom Radar](https://support.ouraring.com/hc/en-us/articles/35593651188115-Symptom-Radar).

**Our implementation:** build on StrainWatch. Require two qualified independent signals, preserve calendar gaps, and explain possible associations with logged events. Remove the rule allowing a single signal learned from just two unwell episodes to trigger a strong conclusion; retain that history descriptively. Temperature alone should not imply illness or cycle phase. A missing morning temperature must remain missing even if yesterday's arrives later.

Display vendor stress as “ring-reported stress.” Its score must not be used as independent confirmation of the same HRV signal if its inputs are unknown. A new daytime physiological model should wait until we can align sufficiently frequent HR, motion and relevant physiology. Overnight strain and emotional stress are different questions.

### 5.5 Sleep shortfall, regularity and a useful schedule

Oura distinguishes a recent-pattern bedtime recommendation from a longer-term chronotype estimate. Its chronotype requirements include at least 30 long sleeps within 90 days, plus activity and temperature history. Ultrahuman also provides circadian timing guidance. These are estimated models rather than direct melatonin measurements. [Oura Body Clock](https://support.ouraring.com/hc/en-us/articles/14594974129555-Body-Clock-and-Chronotype), [Oura bedtime guidance](https://support.ouraring.com/hc/articles/360025445154-Bedtime-Guidance), [Ultrahuman circadian alignment](https://www.ultrahuman.com/science/explainers/circadian-alignment/).

**Our first version:** use sleep timing and user intent, without claiming a biological chronotype.

Oura also has a dedicated Sleep Debt feature: it compares all sleep against estimated personal need over two weeks, weighting recent days more; its need estimate uses typical patterns over 90 days. Our initial goal-shortfall calculation below is deliberately simpler and should have its own name and definition. [Oura Sleep Debt](https://support.ouraring.com/hc/en-us/articles/46233324892691-Sleep-Debt).

- Record desired wake time and work/free/shift days. Anchor primary sleep by episode and wake date, including daytime sleep.
- Compute circular bedtime, wake-time and midpoint deviations; midnight must not create a 23-hour difference.
- Display a seven-day **sleep-goal shortfall**: sum `max(0, goalMinutes - confirmedSleepMinutes)` for known days, with “5 of 7 days recorded.” Missing days are unknown. Include confirmed naps without overlap. This is not a physiological sleep-debt measurement, and extra sleep does not automatically erase it.
- Recommend a bedtime window from intended wake time minus sleep goal and, only when available, typical reported latency. Start with a 30–60-minute window, user override, and bounded changes.
- Show workday/free-day midpoint differences only with enough examples of both. Call it a schedule difference, not a diagnosis.
- Add optional general daylight/wind-down prompts. We do not measure light exposure, melatonin, cortisol or vitamin D.

### 5.6 Caffeine: a strong software-only opportunity

Ultrahuman explicitly says it estimates caffeine from logged drinks rather than sensing caffeine in blood. It combines those logs with sleep timing. [Caffeine Window](https://www.ultrahuman.com/science/explainers/caffeine-window/).

**Our model:** for each logged dose, estimate remaining caffeine at time `t` as `doseMg × 2^(-elapsedHours / halfLifeHours)` and sum doses. Start with a visibly editable assumption, such as a five-hour half-life, and a range rather than a lab-like precise result. Show assumptions and dose uncertainty; never estimate an individual's metabolism from the ring score. A suggested cutoff should be an editable planning choice tied to target bedtime, not a guarantee of unaffected sleep. Do not copy a universal “wait 90 minutes after waking” rule as established necessity.

Add drink presets, custom amount, timestamp editing, caffeine-free entries and an optional cutoff reminder. Compare logged timing with subsequent sleep after adequate data. Extend to meal timing later using the same event model; the ring does not detect meal contents.

### 5.7 Movement and workouts

Ultrahuman's Movement Index includes step count, active/inactive hours and trailing workout frequency. Oura combines motion-based activity with workout type, duration and intensity. [Ultrahuman movement](https://www.ultrahuman.com/science/explainers/movement-index/), [Oura activity methodology](https://support.ouraring.com/hc/en-us/articles/360025576833-How-Oura-Measures-Steps-Activity).

**Our implementation:** use steps and confirmed workouts as the strongest available inputs; label energy and active minutes as estimates. Do not equate an hourly bucket's average step rate with continuous moderate exercise. Infer inactivity only when a stream's completed interval and wear evidence support a zero; otherwise show unknown. Avoid borrowing precise motion timing from sparse HR.

Keep manual workout correction and dismissal. Evaluate walking/running detection before expanding sports labels. Phone GPS is an optional separate source for routes and distance. Imported watch/chest-strap sessions can provide better workout physiology, but need origin labels and overlap resolution.

For recovery-aware goals, propose a small, bounded change from the user's normal target, with an explanation and override. If readiness is unavailable, keep the user's chosen goal. Rest mode suppresses goal-pressure and move prompts while retaining tracking.

### 5.8 Experiments and optional AI

Oura Experiments tests a single habit over a limited period and produces an outcome report. Advisor combines its analytical inputs with a language model; it is not an additional ring sensor. [Oura Experiments](https://support.ouraring.com/hc/en-us/articles/19663280975379-Oura-Experiments), [Oura Advisor](https://support.ouraring.com/hc/en-us/articles/39512345699219-Oura-Advisor).

**Our implementation:** upgrade existing tag comparisons into guided experiments: define a question and one primary outcome, collect adherence, compare sufficiently observed days, and show uncertainty and confounders. Begin with an earlier caffeine cutoff or a regular wake time. Avoid selecting whichever metric improved most after the experiment.

Use deterministic local recommendations first. An optional AI explainer can later receive a small, typed evidence bundle containing actual values, dates, coverage, definitions and permitted conclusions. It must not invent metrics or choose scoring weights. A cloud version changes our current privacy model and needs explicit opt-in, deletion behavior and a secure service; never embed a service secret in the Flutter app.

### 5.9 Features to defer or reframe

Oura derives respiratory rate from interbeat patterns, and cardiovascular age from estimated PWV / PPG shape. Sparse BPM, composite HRV and hourly oxygen bounds do not preserve that information. [Oura respiratory rate](https://support.ouraring.com/hc/en-us/articles/360025443174-Respiratory-Rate), [Oura cardiovascular age](https://support.ouraring.com/hc/en-us/articles/28451491040019-Cardiovascular-Age).

The R09 plan should therefore exclude apnea indices, clinical desaturation counts, cardiovascular age, glucose estimation and blood-pressure estimation. A plausible-looking equation does not restore missing signal information. A guided breathing timer and a conservative schedule planner remain useful without those measurements. Cycle support should start with user-entered periods and temperature charts, with no ovulation/fertile-window or contraception claim.

## 6. Current implementation gaps that should precede new scores

These are static-code findings, not newly reproduced hardware failures.

| Priority | Finding | Required change |
|---|---|---|
| P0 | HRV models, database and display paths use `milliseconds` / `ms` without verified semantics. | Preserve values; introduce vendor metric definitions and correct copy/exports. |
| P0 | `_inactiveHours` fills missing hours with zero; move reminders also sum an empty interval as zero. | Add sync-completeness / wear / unknown state. Suppress inactivity claims and prompts on unknown data. |
| P0 | Temperature sync requests and dispatches fixed type `0x25`. | Capture exact firmware, validate payload signatures and dates; add compatible routing only when supported by captures. Do not blindly scan unknown commands. |
| P0 | Oxygen midpoint becomes `averageSpO2`; low hourly minima become `spO2Dips`. | Rename to range midpoint and low-range hours, or remove the count; never imply event frequency or time-weighted saturation. |
| P1 | REM and deep each carry 12 points in the sleep score. Latency defaults to the stage sequence's first awake minutes. | De-emphasize stages; model unknown latency and invalid/truncated sessions. |
| P1 | Readiness recovery timing chooses a single lowest HR sample after only a count gate. | Use quality-filtered, temporally covered sustained windows; give a broad timing band or omit. |
| P1 | Current “HRV balance” is one night compared with a baseline; sleep balance uses seven available observations. | Distinguish nightly deviation from recent balance; select calendar windows and show completeness. |
| P1 | The global seven-night gate can coexist with only three observations for a specific baseline. | Add per-metric calibration, recency and coverage requirements rather than treating all contributors as equally mature. |
| P1 | Cycle smoothing uses neighboring observations, not necessarily consecutive dates, and always assigns one of two phases when calibrated. | Retain gaps/unknown states; replace inferred phases with descriptive temperature shifts and optional logs. |
| P1 | Strain streaks skip unreadable nights; two past episodes can enable a single-signal personal warning. | Break or qualify streaks across gaps; keep learned illness patterns exploratory. |
| P1 | Reminders depend on an in-process timer and mostly in-memory deduplication. | Persist notification state; schedule time-based reminders through the OS; make data-dependent prompts contingent on fresh data. |
| P2 | Stored scores lack algorithm version / data revision / quality provenance. | Version inputs, snapshots and recomputation so a software update does not silently rewrite the historical story. |

Implementation anchors: [metrics aggregation](/Volumes/Enclosure/Workspace/ring-companion/lib/data/repositories/metrics_repository.dart), [score engine](/Volumes/Enclosure/Workspace/ring-companion/lib/domain/services/score_engine.dart), [baseline engine](/Volumes/Enclosure/Workspace/ring-companion/lib/domain/services/baseline_engine.dart), [HR quality](/Volumes/Enclosure/Workspace/ring-companion/lib/domain/services/heart_rate_quality.dart), [cycle insights](/Volumes/Enclosure/Workspace/ring-companion/lib/domain/services/cycle_insights.dart), [strain watch](/Volumes/Enclosure/Workspace/ring-companion/lib/domain/services/strain_watch.dart), [reminders](/Volumes/Enclosure/Workspace/ring-companion/lib/domain/services/reminder_scheduler.dart).

Also correct comments that present another device's sensor range as a universal physiological truth, identify rejected points as definitively caused by fit, or describe our RHR estimator as an exact Oura method. Quality filtering can mark a value as unusable without knowing its cause.

## 7. Proposed implementation architecture

Extend the current Flutter / Riverpod / Drift structure; no cloud service is needed for the core roadmap.

1. **Observation layer:** retain sample value, metric definition, device/firmware, source, timestamp, observed-at time, and quality flags. Preserve bounded diagnostic packet captures separately from ordinary health history. Unknown legacy provenance stays unknown.
2. **Coverage layer:** per stream and calendar interval, record request completion, expected cadence, observed slots, publication delay and whether missing slots can mean zero. Separate sync completion from actual wearing coverage. Missing HR alone does not prove the ring was off-finger.
3. **Derived-feature layer:** produce typed nightly metrics, sleep windows, regularity, shortfall, recent balance, caffeine estimates and goal suggestions. Each includes evidence dates and data sufficiency.
4. **Insight layer:** one shared `Insight` model with rule ID, evidence references, priority, confidence category, suggested action, expiry and dismissal. Use it for Today, the weekly review and notifications so they cannot contradict each other.
5. **Presentation layer:** lead with one actionable insight and at most two supporting observations. Show “learning,” “partial,” “delayed” and “unavailable” with a useful reason. Detailed screens expose provenance and missing inputs.

Proposed schema additions, finalized after the capability audit:

| Entity | Core fields / purpose |
|---|---|
| `DeviceCapabilities` | Device + firmware, stream, support state, cadence, retention, publication delay, evidence date |
| `MetricDefinitions` / sample metadata | Vendor scalar vs RMSSD/SDNN, unit state, source and definition version |
| `StreamCoverage` | Local interval plus time-zone context, completion, observed slots, unknown/zero semantics |
| `SleepEdits` | Original session reference, corrected boundaries, nap confirmation, revision |
| `JournalEvents` | Timestamped caffeine/meal/period/self-report event, amount/unit, edit provenance |
| `InsightEvents` | Rule/version, evidence references, suggested action, user feedback, expiry |
| Score metadata | Algorithm version, calculation time, input revision and contributor coverage |
| `ExperimentRuns` / entries | Hypothesis, primary outcome, schedule, adherence, exclusions and result |
| Notification ledger | Stable notification ID, intended local time, delivered/dismissed state, cooldown |

Migration requirements: preserve old rows and stable app/database IDs; do not relabel a legacy HRV number as verified RMSSD. Export metadata with units and definitions. Keep legacy scores explicitly versioned if retained; let revised calculations be inspected without losing their origins. Do not broaden into multi-ring support merely to implement provenance.

Suggested new services are `DataQualityService`, `SleepScheduleService`, `CaffeineService`, `InsightEngine` and `ExperimentService` under the existing domain layer. Keep platform scheduling in the existing notification/platform layers. These names describe proposed files, not files already created.

## 8. Delivery plan and acceptance gates

Effort estimates assume one developer familiar with this Flutter app and access to the owner's ring and Android phone, plus an iPhone for iOS acceptance. Estimates include focused tests and integration work. They exclude obtaining hardware, clinical studies, public-store approval and optional AI infrastructure. Physical data collection starts in Phase 0 and continues alongside development; blocked hardware paths do not block software-only schedule or journal work.

| Phase | Work packages | Effort | Dependencies | Reviewable outcome / exit gate |
|---|---|---|---|---|
| 0 — Establish the data contract | 0.1 diagnostics; 0.2 capability capture; 0.3 reference protocol | 3–5 developer days | Ring access | Firmware-specific capability report and replayable captures; unknowns explicitly recorded. |
| 1 — Make insights trustworthy | 1.1 provenance/coverage; 1.2 semantic fixes; 1.3 score versioning | 5–8 days | Phase 0 for hardware-specific routing | Missing data cannot create positive or negative health conclusions; migrations preserve history. |
| 2 — Sleep and recovery improvements | 2.1 sleep edits; 2.2 schedule/shortfall; 2.3 readiness revision | 6–9 days | Phase 1 | Nightly score and next bedtime explain their inputs and work with naps, shifts and gaps. |
| 3 — Caffeine and daily actions | 3.1 timed journal; 3.2 caffeine; 3.3 insight/scheduling integration | 5–7 days | Phase 1; schedule work from Phase 2 | A useful Today action, editable caffeine estimate and persistent reminders. |
| 4 — Movement and experiments | 4.1 adaptive goals/rest; 4.2 workout refinement; 4.3 experiment reports | 6–9 days | Phases 1–3 | Goals respond conservatively; experiments show observed outcomes and limitations. |
| 5 — Device acceptance and release | 5.1 replay review; 5.2 platform/UX tests; 5.3 documentation/export | 5–7 days | Core phases; accumulated wear data | Signed acceptance record, validated supported streams and clear unsupported states. |

**Core total: approximately 30–45 developer days**, with an 8–12-week planning window for one developer including wear-data review and iteration. This is a planning estimate, not a release commitment. First useful milestone: Phases 0–2, roughly 14–22 developer days. Schedule/caffeine prototypes can be prepared while exact-ring collection runs, but production health conclusions wait for their data gates.

### Phase 0 work packages

- [ ] **0.1 Add bounded diagnostics.** Extend DebugTrace with an explicit recording session, firmware/OS/sensor settings, RX/TX timestamps and parser outcome. Redact identifiers from shared fixtures. Export only by user action. Avoid automatic factory resets, firmware updates or broad probing.
- [ ] **0.2 Measure capability, rather than assuming it.** Capture two repeat syncs, reconnect, manual/live sessions, midnight rollover and at least three nights. For every stream record actual cadence, retention, timestamp meaning, sentinel values, no-data behavior and publication lag. Verify temperature retrieval and activity/energy units. Stop a failing experiment cleanly.
- [ ] **0.3 Start the comparison diary.** Use the same ring with QRing sequentially; never require simultaneous BLE access. Note bedtime, estimated sleep onset, wake time, naps, workouts, fit and charging. QRing agreement verifies interpretation of the same firmware output, not physiological accuracy.

Exit: a capability matrix for this exact firmware and anonymized fixtures covering successful, empty, incomplete and delayed responses. Unsupported streams can pass the audit by being correctly identified and hidden.

### Phase 1 work packages

- [ ] **1.1 Add coverage and provenance.** Extend sample/derived models and Drift migrations. Keep unsupported, not-yet-published, partial, stale and known-zero distinct. Add stream-specific freshness; a successful empty sync must not mean “everything measured normally.”
- [ ] **1.2 Fix semantics.** Update HRV units throughout UI/export, oxygen naming, inactivity inference and reminder eligibility. Add capture-backed temperature routing if required. Keep old records and mark unverified definitions.
- [ ] **1.3 Version the score contract.** Add algorithm/input metadata and minimum coverage gates. Break strain runs across unknown nights. Prevent an extreme scalar or one learned episode pattern from becoming a confident illness inference.

Suggested starting release gates, to adjust after cadence measurement: at least seven qualified nights within the prior 14 for an initial nightly composite; at least seven valid prior observations for a contributing baseline, growing confidence through 14/28; stream coverage of about 70% of expected sleep slots with no unexplained multi-hour gap. These are engineering defaults, not medical validation. Show raw supported metrics before scores become available.

Exit: replay missing, delayed, sparse, off-ring and repeated-sync fixtures. Confirm no fabricated zero activity, no copied-forward current temperature, no unsupported HRV exports and no score from insufficient contributors.

### Phase 2 work packages

- [ ] **2.1 Make sleep episodes editable.** Validate stage/session consistency, preserve unknown periods, confirm naps, handle overlap, record edits separately and propagate revisions to scores/exports.
- [ ] **2.2 Add schedule analysis.** Implement circular timing statistics, wake regularity, seven-day recorded shortfall, schedule categories and target bedtime windows. Include daytime primary sleep, DST changes and travel context. Avoid penalizing a night worker simply for sleeping in daylight.
- [ ] **2.3 Revise readiness and summaries.** Introduce actual recent balance contributors, quality-aware RHR timing, conservative stage use and a short explanation of the largest eligible change. Keep current-night and daytime changes distinguishable.

Exit: deterministic scenarios cover midnight, split sleep, naps, missing days, boundary edits, travel and late-arriving temperature. Every displayed score and bedtime recommendation opens its actual evidence. Evaluate score changes on captured nights before replacing the default algorithm.

### Phase 3 work packages

- [ ] **3.1 Extend journal events.** Add caffeine dose/time presets and editing; retain existing day tags. Add optional energy/rested self-reports with separate timestamps. Do not silently backfill exact times from historical day tags.
- [ ] **3.2 Add caffeine estimates.** Implement dose decay, configurable assumptions, range display, target-bedtime projection and optional cutoff. Presets and assumptions remain editable. No claims that the ring measures clearance.
- [ ] **3.3 Share one insight pipeline.** Integrate DayBrief, StrainWatch, BodyWeek and schedule/caffeine findings. Prioritize missing-data recovery when data is unusable; otherwise show one practical action with reasons. Add snooze/dismiss and persistent cooldowns.
- [ ] **3.4 Make reminders durable.** Schedule bedtime/caffeine notifications through the OS and reconcile time-zone/settings changes. Data-dependent movement/strain prompts require fresh qualifying data. Do not promise background BLE work after force-close. Show when the last successful sync occurred.

Exit: notifications do not repeat after relaunch; changed bedtime updates pending notifications; disabled permissions fail gracefully. Expired evidence cannot generate a fresh health nudge. Caffeine calculations pass dose-addition, timestamp-edit and time-zone tests.

### Phase 4 work packages

- [ ] **4.1 Add rest mode and bounded goals.** Let the wearer start/stop rest mode, preserve data, and suppress goal pressure. Recovery-aware suggestions use supported data and allow override; uncertain readiness falls back to the chosen goal.
- [ ] **4.2 Refine workout confidence.** Retain existing corrections/dismissals, expose approximate boundaries, and validate walking/running with labeled sessions. Use a manual session when history cannot identify a sport. Keep calorie-source labels and avoid counting manual/imported/detected overlap twice.
- [ ] **4.3 Add structured experiments.** Choose one habit and primary outcome in advance. Suggested first design: a baseline period followed by a 14-day habit period, with adherence and context logging. Require at least seven usable observations per comparison period for the default report; otherwise say insufficient data. This is an exploratory personal comparison, not proof of causation.
- [ ] **4.4 Extend the weekly review.** Add coverage, progress against the user's selected routine and one next experiment. Preserve a quiet week when nothing meaningful changed. Report sample size and effect size; avoid searching dozens of outcomes for a flattering result.

Exit: rest mode suppresses relevant prompts; low-coverage days cannot lower activity scores as zero; dismissed workouts stay dismissed after sync; experiments with sparse data or changing context cannot claim success.

### Phase 5 work packages

- [ ] Replay the real packet fixtures and compare displayed dates, counts and values with the capture audit. Cover repeated syncs, interrupted writes, reconnects and late data.
- [ ] Review at least 14–28 calendar days from the owner, including gaps and normal routine changes. Assess nuisance prompts, useful insights and confusing scores alongside diary feedback; do not treat one wearer as population validation.
- [ ] Run the existing analyzer/test suite, adding focused coverage for migrations, quality eligibility, timing, revised algorithms and notification state. Rebuild Android/iOS/macOS where affected.
- [ ] Test Android locked/background operation and iOS restore/resume on physical devices. Scheduled reminders and BLE recovery are separate acceptance cases. macOS should support local insights; health sharing remains platform-specific.
- [ ] Verify exports, deletion, health-store revocation/repeat sharing, accessibility and large text. No vendor HRV relabeling or sleep-stage overclaim should survive in exported files or explanatory copy.
- [ ] Update capabilities and validation records with exact hardware, firmware, OS and dates. Publish only what passed; feature gates must fail gracefully when firmware changes.

## 9. Conditional research after the core work

| Research track | Initial timebox | Go / no-go evidence | Product decision |
|---|---|---|---|
| Live PPG access | 2–3 days, plus a short physical capture | Verified command, waveform sample timing, sequence continuity, channel meaning, power cost and safe stop behavior | If unavailable or unstable, stop; no dependency for the core roadmap. |
| Pulse variability / respiration | Separate 5–10-day prototype only after a successful PPG gate | Reference comparisons, artifact rejection and usable coverage across repeat sessions | At most an experimental session metric until broader validation; no overnight promise. |
| Daytime physiology | 3–5-day prototype after coverage work | Aligned waking HR/motion/physiology; separation of workouts from quiet periods; diary comparison | Otherwise keep vendor stress descriptive. |
| Cycle tools | 3–5 days for logs and descriptive views; physiological claims require a separate study | Period entries, contiguous temperature, confounders and unknown-state handling | Ship logs/trends; do not ship fertility prediction from the current phase heuristic. |
| Health-store workout imports / phone GPS | Separate 5–8-day integration | Permissions, provenance, no feedback loops, overlap handling and device tests | Useful optional enhancement when ring workout data is insufficient. |
| AI explanation | Separate 5–8-day prototype plus service/privacy work if cloud-based | Responses trace to evidence, preserve missingness and never invent measurements | Optional after local insight quality is established. |

No core milestone depends on a successful waveform experiment. Do not plan continuous raw streaming as a workaround for missing history until its battery, phone-background and signal-quality costs are measured.

## 10. Practical validation and success criteria

Use several references for different questions, rather than one universal “accuracy” comparison:

| Question | Appropriate evidence |
|---|---|
| Did we decode what this firmware sent? | Raw captures, repeat sync and sequential QRing comparison |
| Did sleep timing roughly match the wearer? | Bed/wake/nap diary and boundary corrections; this cannot validate stage accuracy |
| Are resting / live HR readings plausible and repeatable? | Time-aligned stationary comparison with a suitable reference, recording usable coverage and failures |
| Did activity detection identify the intended session? | Labeled walks/runs and ordinary non-workout hand activity, with false positives recorded |
| Are HRV or waveform-derived metrics accurate? | Compatible ECG / beat-interval reference and declared processing; scalar comparisons with another brand are insufficient |
| Are stage or respiratory claims valid? | A separate appropriately designed reference study; do not infer this from parser tests |
| Are recommendations useful? | Wearer feedback, dismissal reasons, adherence and observed subsequent outcomes, with uncertainty |

Proposed product release gates:

- No duplicate health records after repeat sync; raw supported history survives migrations and edits.
- No current conclusion formed from yesterday's delayed stream or an unobserved interval.
- Every score/action has an inspectable data period, metric definition and missing-data explanation.
- At most one routine proactive action notification a day by default, plus separately enabled scheduled reminders and device alerts; use stable IDs and cooldowns.
- A 14-day owner pilot records false or annoying prompts and whether each recommendation was understandable. Tune thresholds before broad rollout; do not label this clinical validation.
- Existing exports/deletion/privacy behavior remains usable. Core insights run locally and without a new account.

**Recommended implementation order:** capability audit → provenance/coverage and semantic corrections → sleep schedule and readiness → caffeine and unified daily actions → adaptive movement and experiments → physical acceptance. Keep waveform, fertility and advanced cardiovascular modeling as separately justified research.
