# TrainLog load review

**Status: released in 0.4.0** after peer review (see "0.4.0 review" at the end). The phase notes below are the development record.

Branch feature/load-integrity starts at 86e016e. Review in isolation. Do not publish the preview matrix or replace the released 0.3.0 snapshot.

## Scope and sequence

1. Unify the exporter and Progress bodyweight fractions. Check all 259 rows.
2. Reconcile assisted sets, tempo, pauses and unknown effort. Preserve raw journals and label estimated values.
3. Add movement families and a support-force comparison. Keep actual strength records exercise-specific.
4. Later review lever geometry, personal effort calibration, muscle volume, tendon exposure and website copy separately. No injury predictions or growth thresholds.

## Baseline

Progress used four seconds per rep even with tempo, while journal estimates use three by default. Negative assistance became zero. Fourteen exported fractions disagreed with Progress in the release snapshot. See scripts/log_body.gd, scripts/log_parse.gd and tools/export_load_matrix.gd.

## Calculation pass

Progress now uses journal timing (3 seconds when unspecified, explicit tempo plus separately logged pause). A pause already included in tempo should not be entered twice. RPE is preferred, then 10 minus RIR for reps (floor 1), then flagged RPE 7. Missing body mass uses a marked 70 kg estimate. Working sets are fractional participation outside warm-ups, not guaranteed hard sets.

Subtract known constant assistance only from ordinary supported loads with known body mass. Band, unsupported lever assistance and nonpositive net loads keep time and participation but omit points. Trends may undercount weeks with omitted bouts. Machine stack semantics and implicit assistance in exercise names still need review. Existing weekly snapshots are retained, so compare new live totals separately.

Fresh export matches 259 rows and changes 14 fractions. Keep history/0.3.0.json frozen. Before publishing, bump version, generate a fresh snapshot and change log, then verify live site.

## Comparison pilot

Six families cover 103 catalog entries. Remaining 156 have no family yet. Family tags are for navigation and comparison only. On the best-set card an exact Pistol Squat with known weight and a nonnegative single load gets a static support example. At 80 kg and +28 kg, 108 kg per supporting leg matches evenly shared standing mass with 136 kg added. Never substitute this into a max, program percentage, joint force or tendon score. The comparison assumes no assistance, equal bilateral distribution and zero acceleration. Check phone wrapping and failed-only session handling before release.

## Peer review checklist

- Inspect numerical assistance on mixed sets and implicit assistance. Flag gaps in both current and historical tendon windows before interpreting changes.
- Check t3-1-1 with an extra pause and /side, plus 30-second isometrics. Compare estimated times against raw logs.
- Verify exercises with RIR, missing effort and custom profiles. Check working-set terminology throughout help and exports.
- Review exercise classifications, especially angled presses and multi-stage ring skills. Keep force, stability, effort and duration separate.
- Run tests in isolated user data. The fixture scripts set root_override themselves, so avoid overriding their roots with command-line flags.

## Verification

Godot 4.7.2 headless, isolated Windows PowerShell equivalents of tools/run_tests.sh. 19 passed in the isolated run. The remaining update notice fixture assumed 0.2.0. Updated that test alone to expect installed 0.3.0 and simulated 0.4.0, then reran it successfully. Phone test passed with headless keyboard and cleanup warnings. No interactive device review, release build, sync, or deployment.

For transfer from an existing TrainLog clone containing 86e016e, fetch C:/workspace/TrainLog-review.bundle with refspec feature/load-integrity:feature/load-integrity and inspect git diff 86e016e...feature/load-integrity. No merge needed to review.

## Phase 2 checkpoint (supersedes pilot counts)

- TrainLog-phase2.json contains 259 exercises across 46 descriptive families. The 15 unmapped skills still have no tissue estimates. Multi-stage moves inherit one primary profile. Review these labels before aggregating volume.
- Progress and newly generated weekly summaries now break down timed, profiled bouts. t3-1-2-1 means three seconds eccentric, one paused, two concentric and one more paused. Add separately written holds only for extra time. Two reps with a separate 4 s hold each total 22 s (6 eccentric, 4 concentric, 12 paused). Without usable tempo, show estimated motion separately. Timed holds are static. No rep phase multipliers have been added to tissue scores.
- Eight canonical static holds use rounded combined shoulder coefficients from docs/audit/lever_model.json and tools/lever_model.py. Four planches (tuck, advanced tuck, half-lay, full) and crosses at 45, 60, 75 and 90 degrees. Example 80 kg x 4.05 Nm/kg = 324 Nm across both shoulders in a reference full planche. Standard geometry only. No weighted, explicitly assisted or unknown mass values. No inference about tendon force, PRs or safe training loads. Unlogged assistance cannot be detected. Check exact-name matching and synchronize coefficients if model changes.
- All 20 Godot smoke scripts passed in isolated headless runs. Added full cross reference after that run and reran load_integrity successfully. Still needs a phone layout review with lengthy mixed-phase summaries. No deployment.
- Next implement a personal intensity baseline using prior successful sets with comparable range, pause, load mode and assistance. Keep effort and mechanical demand separate. Check failed-only histories, default mass, and missing data before any trend changes.

The cumulative bundle for this checkpoint is TrainLog-phase2.bundle, requiring base 86e016e. Fetch feature/load-integrity into a separate review branch. Use git diff 86e016e...FETCH_HEAD after fetching.

## Phase 3 - Personal comparison

The exercise detail card compares the top eligible working set on the most recent logged working day through today with the best earlier match. A 90 kg five against an earlier 100 kg five shows 90% of prior matched best. This is historical performance, not percent of 1RM. It can exceed 100%. RPE or RIR stays separate and is never filled in on this card.

- Use individual completed lines rather than merged sessions. Exclude warm-ups, failed attempts, planned lines, percentage prescriptions, assisted catalog names, negative loads, noncatalog exercises and skill entries. A latest day with no eligible working set suppresses the card. A first eligible set shows no earlier match.
- Rank by total external kg then repetitions or duration. Match canonical movement, units, pair and side mode, written tempo and separate pause. For reps require identical counts. Compare external load for external lifts, otherwise estimated resistance (body mass times Progress share plus added weight). Constant bodyweight can yield 100% even as effort improves.
- For timed holds compare duration at equal added load and body mass rounded to 0.01 kg. Conservative matching can leave few results. Bodyweight uses dated entries then profile fallback. Missing mass suppresses bodyweight comparisons.
- This comparison never changes workout prescriptions, records or tissue points. Actual depth, leverage, ring setup, momentum and undocumented assistance are not inferred. Untagged tempo matches untagged tempo only. Profile fallback may not reflect past mass. Different implements on machines can invalidate comparisons.
- Peer review priorities: verify appearance on phone, conflicting same-day weigh-ins, ties across journals, mixed failed and assisted lines and whether to allow a mass tolerance on holds. Next add explicit range-of-motion and assistance metadata before using any benchmark in tissue modeling.
Verification: 21/21 isolated Godot headless smoke scripts passed including personal_comparison_smoke_test.gd. The cumulative TrainLog-phase3.bundle uses the same base 86e016e. No release build or deployment.

## Phase 4 - Exercise time by tissue and incomplete comparisons

Progress > Exercise Time expands into muscle and tendon tables for the selected window. Newly generated weekly pages carry the same breakdown. Existing snapshots remain untouched.

- Every positive tissue coefficient includes the whole bout once for that row. These are overlapping exercise times including warm-ups, not seconds of tissue strain or measures of hypertrophy. Do not sum rows. A secondary stabilizer and prime mover can show the same time. Existing load points still use anatomical weights.
- Explicit motion combines eccentric and concentric time. Default duration stays separate as estimated motion. Pauses include written tempo pauses and extra holds. Static exercises report hold time. Both sides count toward duration. Distinct dates count once per tissue. Effort coverage counts working bouts with explicit RPE or rep RIR. Chains are individual bouts, not extra working sets.
- Unknown bands and assisted catalog variants without usable negative assistance retain exercise time. Positive machine stack entries on assisted machines are conservatively withheld. A plus suffix indicates a scored subtotal and two dashes indicate no scored load available. No imputation for omitted assistance.
- Any assistance gap affecting a tendon in the current seven days or prior 28 days suppresses that tendon comparison and caution, leaving unrelated tendons independent. This specifically addresses assistance. Unmapped movements, missing weight defaults and incomplete journals remain separate sources of uncertainty.
- Review next: validate small phone layout, whether to filter minor stabilizers, compound-chain semantics, machine counterweights and custom aliases. Consider a per-exercise drill-down for gaps. Distinct dates are context only. No recovery forecast, minimum growth dose or adaptation coefficient introduced.
Verification: 21/21 isolated headless Godot tests passed. Coverage includes both expandable panels, assignment after layout changes, current and prior gaps, unaffected knee comparison, implicit assistance and weekly reporting. TrainLog-phase4.bundle is cumulative from 86e016e.

## 0.4.0 review

Reviewed against base 86e016e (tip ef4ac64), squash-merged as one commit. Fixed before release, each with a regression case in `tests/review_fix_smoke_test.gd`:

- **Weekly summary crash.** `week_text` read `muscle_time[id]` for muscles trained only the week before, so the summary failed in an ordinary week. It now falls back to no gaps.
- **Tendon caution vs. unscored sets.** Any unscored bout in the current week or the 4 before hid the caution, so one band set masked a 6x spike. Now only working bouts count as gaps; gaps in the 4 weeks before withhold the comparison (the average is too low); gaps only in the current week make its total a minimum, so a caution it already reaches still shows ("at least +N%"), otherwise it's withheld.
- **Holds under 2 s.** Progress timing counted 1 s holds and pauses that the page and rep-equivalents treat as invalid. They now add no time or load.
- **Removed:** the pistol "static support per leg" example. Correct statics, but easy to misread as a squat max and silent on knee torque.

Kept as developed: journal timing, effort and assistance handling, the exporter alignment, movement families, the matched personal comparison, the planche / cross reference torques and the exercise-time tables (collapsed by default).
