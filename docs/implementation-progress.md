# R09 roadmap implementation

Branch: `codex/r09-insights`. Phases 0–4 were tested, committed and pushed individually. Phase 5 combines final acceptance safeguards with the Android background-connection changes explicitly requested for inclusion.

| Phase | Software | Validation |
|---|---|---|
| 0: diagnostics | Bounded opt-in JSONL captures, metadata, redaction, share/delete and validation screen | Analyzer clean; all 48 tests pass, including bounded capture/redaction/retention. Exact-ring multi-night capture pending. |
| 1: trustworthy data | Schema v12: provenance, sync outcomes, local documents and versioned score snapshots; HRV/oxygen semantics corrected; missing activity remains unknown; conservative strain gates | Analyzer clean; all 52 tests pass, including v11 migration, idempotent provenance, snapshot preservation and missing coverage. Fixed temperature routing remains unchanged pending physical evidence. |
| 2: sleep/recovery | Unknown-stage preservation, durable boundary corrections and nap confirmation, circular sleep/wake regularity, recorded shortfall and editable bedtime guidance, revised stage-independent score and recent HRV comparison | Analyzer clean; all 57 tests pass. Includes midnight, day sleep, overlap, missing days and correction/re-sync regression cases. |
| 3: habits/actions | Timed editable journal with dose/rating/period/day-type events; caffeine model with explicit assumptions; breathing timer; shared evidence-backed Today action and snooze/dismiss; one-week OS reminders and persistent cooldowns | Analyzer clean; all 64 tests pass, including new narrow/large-text UI, journal save, dose decay and reminder recreation. Notification delivery on hardware remains pending. |
| 4: movement/experiments | Rest mode and bounded daily goals with override; activity score emphasizes steps and confirmed sessions; coarse workout guesses restricted; immutable experiment outcomes with adherence and context exclusions; work/free-day timing comparison | Analyzer clean; all 69 tests pass, including goal/staleness limits, next-night experiment alignment, fixed outcomes and dismissed-workout re-sync. Physical workout accuracy remains pending. |
| 5: software acceptance | Firmware calibration boundaries; atomic settings patches; export/delete coverage for journals, experiments, provenance and captures; offline replay CLI; midnight refresh; restored sleep edits recompute following scores; final UI semantics; Android battery/connection notification with sparse background polling | Analyzer clean; all 83 tests pass in a fixed combined-source worktree. Platform build results are recorded in `validation.md`. Physical overnight studies and long-term usefulness remain pending. |

| Phase | Commit |
|---|---|
| 0 | `d751d79` |
| 1 | `7656329` |
| 2 | `afa095c` |
| 3 | `e5917bd` |
| 4 | `983e700` |
| 5 | Final commit titled “Phase 5: verify release builds and preserve health data provenance” |

## Delivery and remaining evidence

Version **0.2.0 (4)** contains the feasible core software work. The original research document remains the design record; this file records implementation status. Physical tasks in its phases 0, 4 and 5 are not marked complete by software tests.

The combined suite covers migrations and retained legacy scores, missing coverage, firmware changes, sleep corrections and unknown stages, naps and day sleep, caffeine assumptions, scheduled reminder state, fixed experiment outcomes/adherence, export/deletion, midnight rollover, Android notification semantics and background polling. New routine screens were tested at narrow widths with large text. The native Mac app was also opened and inspected through onboarding, Today, sleep routine, journal, caffeine and experiment screens without fabricated health readings.

The replay CLI was smoke-tested with an explicitly synthetic battery packet: one accepted frame, one decoded reading, zero malformed records. A separate Android battery/notification spot check is documented in `validation.md`; it does not establish cadence, full-charge behavior or overnight reliability.

Still required: exact-firmware repeated captures, verified cadence/units/retention and temperature routing, three-night comparisons, physical notification/reconnect/time-zone acceptance, and a 14–28-day owner pilot. Follow [the hardware worksheet](r09-hardware-acceptance.md). Store signing and public release review are separate from the development build.

No captures from other firmware are represented as observations from the owner's ring. Advanced waveform, respiratory and cardiovascular estimates remain gated research, as specified in the plan.
