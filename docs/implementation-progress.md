# R09 roadmap implementation

Branch: `codex/r09-insights`. Each phase receives its own tested commit and push.

| Phase | Software | Validation |
|---|---|---|
| 0: diagnostics | Bounded opt-in JSONL captures, metadata, redaction, share/delete and validation screen | Analyzer clean; all 48 tests pass, including bounded capture/redaction/retention. Exact-ring multi-night capture pending. |
| 1: trustworthy data | Schema v12: provenance, sync outcomes, local documents and versioned score snapshots; HRV/oxygen semantics corrected; missing activity remains unknown; conservative strain gates | Analyzer clean; all 52 tests pass, including v11 migration, idempotent provenance, snapshot preservation and missing coverage. Fixed temperature routing remains unchanged pending physical evidence. |
| 2: sleep/recovery | Unknown-stage preservation, durable boundary corrections and nap confirmation, circular sleep/wake regularity, recorded shortfall and editable bedtime guidance, revised stage-independent score and recent HRV comparison | Analyzer clean; all 57 tests pass. Includes midnight, day sleep, overlap, missing days and correction/re-sync regression cases. |
| 3: habits/actions | Timed editable journal with dose/rating/period/day-type events; caffeine model with explicit assumptions; breathing timer; shared evidence-backed Today action and snooze/dismiss; one-week OS reminders and persistent cooldowns | Analyzer clean; all 64 tests pass, including new narrow/large-text UI, journal save, dose decay and reminder recreation. Notification delivery on hardware remains pending. |
| 4: movement/experiments | Rest mode and bounded daily goals with override; activity score emphasizes steps and confirmed sessions; coarse workout guesses restricted; immutable experiment outcomes with adherence and context exclusions; work/free-day timing comparison | Analyzer clean; all 69 tests pass, including goal/staleness limits, next-night experiment alignment, fixed outcomes and dismissed-workout re-sync. Physical workout accuracy remains pending. |
| 5: acceptance | Pending | Physical ring and overnight studies cannot be replaced by automated tests. |

No captures from other firmware are represented as observations from the owner's ring. Advanced waveform, respiratory and cardiovascular estimates remain gated research, as specified in the plan.
