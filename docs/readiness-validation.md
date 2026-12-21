# Readiness v4: implementation and validation contract

Status: software implementation; physiological accuracy and prospective predictive performance remain unvalidated. Do not describe these changes as a demonstrated accuracy improvement. No new learned model or clinical probability is fitted.

## Scoring

The score uses overnight resting heart rate (35), vendor HRV (10), skin temperature (20), current sleep duration relative to the selected goal (25), and prior 14-day sleep balance (10). Weights sum to 100 and are provisional engineering choices. HRV's recent average, sampled heart-rate minimum timing and yesterday's activity are removed to reduce correlated inputs and unsupported penalties for rest. Sleep staging is not a separate readiness contributor. Sleep duration is still a firmware estimate unless corrected.

Resting heart rate and HRV use bounded deviations from the personal median. HRV above two robust spreads is no longer rewarded. Temperature has a provisional 0.3 °C deadband before deviation penalties; this is neither a fever threshold nor a measured sensor error bound. Temperature requires exact-device repeatability checks before calibration. The score needs usable sleep for the evaluated date and qualifying resting heart rate with a baseline; vendor HRV cannot replace it. Missing inputs are explicitly shown and remaining weights renormalized. At least 60 of 100 planned input weight is required. Completeness is not confidence, sensor accuracy or the probability of being well.

Baselines use the previous 28 calendar days, deduplicated by date, with nonfinite values excluded and seven observations required. Days tagged unwell or reported unwell in check-ins are excluded. Baselines with fewer than 21 usable days in any included body signal are labelled provisional; this threshold is an engineering maturity label, not a validated convergence guarantee. Median/MAD with existing spread floors limits outlier influence but cannot prevent a prolonged new state becoming usual.

Score evidence and revisions persist. Legacy contributor arrays remain readable; new rows have a version-compatible JSON envelope with evidence and items. Readiness is versioned independently as `readiness-v4`; sleep/activity keep their existing versions. Detail trends compare only the current algorithm. Historical scores are not silently reinterpreted as predictions from v4.

## Body signals

`strain-v2` uses calendar-aligned nights, current-day evidence, and independent-domain corroboration: temperature plus a cardiac change. Resting heart rate and temperature must both be readable. HRV is supplementary. Oxygen range midpoints do not participate in a verdict. Cycle-explained temperature is withheld, causing abstention rather than an unsupported substitute. This deliberately trades coverage/sensitivity for more conservative interpretation; superiority is not established.

Missing nights interrupt persistence, stale observations cannot move into today, and missing previously abnormal signals cannot establish recovery. Personal illness history never overrides corroboration, including after two episodes. Thresholds are hypotheses; ordinary confounders remain possible. Repeated readiness push notifications have a 48-hour cooldown, while passive detail remains available. No new diagnostic push channel is enabled.

## Check-ins and prospective records

Today offers optional fatigue (0–3), perceived stress (0–2), unwell (yes/no), symptoms and context before displaying readiness. Viewing the score remains optional and unrestricted; exposure is self-reported as yes/no/unknown, never claimed to be experimentally blinded. Check-ins do not directly alter the same-day readiness formula. Unwell days affect later baselines.

The assessment is captured when opening the form, before entering the response. It includes score version, calculation time, contributor values and evidence, sleep and resting-heart-rate comparators, and strain state/version. The saved day and UTC entry time remain fixed. Editing preserves the original assessment and stores an audit revision; corrected records are excluded from evaluation. Existing health-data deletion removes check-ins, audit records and scores. JSON and CSV context exports include them; sharing remains an explicit export action.

## Evaluation already available

The readiness detail screen and context export expose descriptive counts:

- Same-day moderate/high fatigue versus readiness <70, sleep >60 minutes below goal, and resting heart rate ≥3 bpm above baseline, all on the same eligible days.
- Same-day high perceived stress versus readiness <70 (export).
- Unwell within the next three calendar days, using only fully labelled future windows. Missing reports never mean healthy. Windows overlap and are not independent.
- New unwell onsets with three documented healthy prior days and eligible assessments, missed onsets, and earliest warning lead in calendar days. Lead time is relative to the first unwell check-in, not verified symptom onset or infection time.

Corrected entries, unknown/positive score exposure, incompatible score versions, invalid timing, missing predictors and unknown strain cause exclusions. Selective reporting and score exposure may bias the remaining sample. The counts are exploratory, not sensitivity/specificity estimates for a population. Thresholds must stay frozen during an evaluation period. There is no calibrated illness probability, so probability calibration must not be reported for the 0–100 readiness heuristic.

## Physical validation still required

Use [the exact-ring worksheet](r09-hardware-acceptance.md), recording the actual hardware, firmware, fit and cadence. Verify timestamp mapping, sensor publication lag, retention, duplicate syncs, firmware changes and overnight missingness. QRing agreement checks interpretation of shared outputs, not physiological validity.

For measurement comparisons, use time-aligned reference observations and record device/model and protocol. Compare resting HR against an appropriate validated reference at rest across multiple sessions; inspect bias, absolute errors and limits of agreement rather than correlation alone. Do not call the vendor HRV scalar RMSSD or compare its numeric units with ECG HRV. Compare sleep timing against a diary for usability; stage accuracy requires an appropriate sleep-study reference. Skin temperature repeatability under consistent conditions is not core-temperature/fever validation. No accuracy threshold is claimed until a reference protocol and intended use have been specified.

Start with 14–28 days to evaluate completeness and usability. This cannot guarantee enough illness episodes. Continue collecting natural events; never induce illness, sleep deprivation or medication changes. Record missingness and false-alert burden as well as apparent successes. Preserve an untouched prospective evaluation period after any tuning. For population claims, obtain an independently collected, representative cohort, participant-level separation, sufficient events, uncertainty intervals accounting for repeated observations, subgroup analysis and appropriate external validation. A single-owner pilot is not population validation.

Before changing defaults or claims, document: exact version, frozen rules, inclusion/exclusion counts, missingness, reference errors, paired comparator results, false alerts per observed healthy window, missed evaluable onsets, lead-day distribution, and limitations. Do not selectively report only successful warnings.

## Methodological references

- [BMJ: evaluation of clinical prediction models, external validation](https://www.bmj.com/content/384/bmj-2023-074820): evaluation population, performance measures and uncertainty. Our descriptive heuristic is not a clinically validated prediction model.
- [TRIPOD+AI scope](https://www.tripod-statement.org/scope/): transparent reporting of prediction model development and evaluation, irrespective of modelling technique.
- [Nature Medicine wearable warning study](https://www.nature.com/articles/s41591-021-01593-2): evidence of feasibility and non-infection triggers; its performance does not transfer to this device or algorithm.
