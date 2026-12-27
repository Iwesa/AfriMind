# Task 6.5 evidence

## Scope and acceptance criteria assessed
Task 6.5, "Validate, calibrate and prepare the difficulty review for the complete bank", steps 1 to 8. Requirements 2.1, 2.5, 2.7, 2.8, 2.10, 2.11, 2.12, 14.1, 14.7. This was a controlled assessment, not a difficulty redesign. Not started: 6.6, 6.7, 6.8, task 7 (gate 2), 9.1, any UI work. **Gate 2 is not claimed.** `tasks.md` checkboxes were not touched. Nothing was staged or committed. No `git checkout`, `reset` or `clean` was used.

## Baseline (before any edit)
- `git status --short`: M tasks.md, tasks.meta.json, scripts/main.gd, scripts/puzzle_bank.gd, tests/run_tests.gd; ?? tests/logs/task-6.2, 6.3, 6.4, 8.1, 8.2, 8.3 evidence files.
- SHA-256 matched every expected value: puzzle_bank.gd AA7132B1..., round_builder.gd 28C60F30..., main.gd D2587AFC..., run_tests.gd E42BB759..., project.godot 8020D23F.... requirements.md E3701E04..., design.md 27DFC1D8..., tasks.md 1CBDE670..., tasks.meta.json 0307FEC2... (recorded).
- 75 puzzles, 15 per level. No Godot or mutate process was running.
- Full suite: exit 0, stderr 0 bytes, 100 s, `Summary: passed 595, failed 0, skipped 1`. `--path . --headless --quit`: exit 0, stderr 0 bytes, banner only.
- One earlier baseline attempt captured only the Godot banner (truncated run). It was discarded and rerun after confirming no Godot process remained.

## Step 1 and 2: validate and rate (no puzzle data edit was needed)
Independent check with a temporary script outside the project (`%TEMP%\t65\bankcheck.gd`, deleted afterwards), exit 0, stderr 0 bytes:
```
level beginner count 15
level easy count 15
level intermediate count 15
level advanced count 15
level expert count 15
TOTAL 75 validate_puzzle_bad 0 lint_warnings 0 rating_agree 75 in_band 75 q_mismatch 0 validate_bank_errors 0
```
`validate_bank()` returned 0 errors. `rubric_rating(terms, rule) == d` for 75 of 75, so no `d` was changed. Per-puzzle `validate_puzzle`: 0 failures in 75. Whole-bank `lint_hints`: 0 warnings. `d` inside the level band: 75 of 75. `q == format_question(terms)`: 75 of 75. The `--calibrate` run repeats the first two checks as preconditions.

## Step 3: `-- --calibrate` mode (the only change to `tests/run_tests.gd`)
Added to `tests/run_tests.gd` (additive, 190 lines added in total: the calibration block appended at the end, a `calibrate_mode` variable, a header comment line, and a rewritten `_init`; re-indenting three existing `_init` lines into an `else:` branch is the only edit to existing lines). Mode behaviour:
- `-- --calibrate` runs only the calibration checks and prints a header, PASS/FAIL per check, a per-level report and the usual `Summary:` line. Exit code is 1 on any failure.
- A normal run (and `-- --release`) is unchanged: it does not call the calibration code, prints no calibration line, and adds no PASS, FAIL or SKIP line. Counts stay at 595 / 0 / 1.
- Checks: preconditions (`validate_bank` clean with 15 per level, `rubric_rating == d` for every puzzle, with `validate_bank` and a mismatch list printed on failure); per level, every `d` is 1 to 20 and inside the band, at least 3 distinct `d`, no `d` over 60 percent (integer test `count * 100 <= 60 * size`); mean `d` strictly rising for each adjacent level pair; Intermediate, Advanced and Expert each use at least 2 rule ids.
- Round check: for each level, 200 deterministic seeds (`6500000 + level_index * 1000 + i`), `RoundBuilder.build_round(level, TOTAL_QUESTIONS, rng)` called as in production (`TOTAL_QUESTIONS` is read from `main.gd`'s constant map, not hardcoded). The returned array is read in the order given (existing helper `_non_decreasing_d_error`): size equals `TOTAL_QUESTIONS`, `d` never falls, no repeated puzzle (by `terms`). The report does not sort, copy or reorder, and does not compute the order. A failure is printed as "RoundBuilder fault (not a bank fault)".
- If a precondition fails, the bank checks are not run ("do not calibrate invalid data") and the round check still runs.

### Method for each metric
- min, max: smallest and largest stored `d` in the level. mean: sum of `d` divided by 15. distinct: number of different `d` values. largest single-d share: the highest count of one `d` divided by 15. rule ids: counts of `rule.id` per level.

### `--calibrate` output, verbatim (exit 0, stderr 0 bytes)
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org

=== AfriMind difficulty calibration (task 6.5) ===
Mode: --calibrate. Only the calibration checks run. The normal test suite is not run.
PASS Calibration precondition: validate_bank returns no errors (15 per level)
PASS Calibration precondition: stored d equals rubric_rating for every puzzle (75 puzzles)
--- Per-level calibration report ---
REPORT beginner: count=15 min=1 max=4 mean=2.200 distinct_d=4 largest_single_d_share=40.0% (d=2 x6)
REPORT beginner: d counts {1:4, 2:6, 3:3, 4:2}; rule ids {add 9, sub 6}
REPORT easy: count=15 min=5 max=8 mean=6.467 distinct_d=4 largest_single_d_share=33.3% (d=6 x5)
REPORT easy: d counts {5:3, 6:5, 7:4, 8:3}; rule ids {add 4, div 3, mul 5, sub 3}
REPORT intermediate: count=15 min=9 max=12 mean=10.267 distinct_d=4 largest_single_d_share=33.3% (d=10 x5)
REPORT intermediate: d counts {9:4, 10:5, 11:4, 12:2}; rule ids {div 3, fibonacci 4, mul 4, square 4}
REPORT advanced: count=15 min=13 max=16 mean=14.200 distinct_d=4 largest_single_d_share=33.3% (d=13 x5)
REPORT advanced: d counts {13:5, 14:4, 15:4, 16:2}; rule ids {alt_add 6, cube 3, mul_add 6}
REPORT expert: count=15 min=17 max=20 mean=18.533 distinct_d=4 largest_single_d_share=33.3% (d=19 x5)
REPORT expert: d counts {17:3, 18:4, 19:5, 20:3}; rule ids {alt_add 4, growing_add 7, mul_add 4}
--- Bank checks ---
PASS Bank beginner: every d is 1 to 20 and inside the band 1 to 4
PASS Bank beginner: at least 3 distinct d values
PASS Bank beginner: no single d covers more than 60 percent
PASS Bank easy: every d is 1 to 20 and inside the band 5 to 8
PASS Bank easy: at least 3 distinct d values
PASS Bank easy: no single d covers more than 60 percent
PASS Bank intermediate: every d is 1 to 20 and inside the band 9 to 12
PASS Bank intermediate: at least 3 distinct d values
PASS Bank intermediate: no single d covers more than 60 percent
PASS Bank advanced: every d is 1 to 20 and inside the band 13 to 16
PASS Bank advanced: at least 3 distinct d values
PASS Bank advanced: no single d covers more than 60 percent
PASS Bank expert: every d is 1 to 20 and inside the band 17 to 20
PASS Bank expert: at least 3 distinct d values
PASS Bank expert: no single d covers more than 60 percent
PASS Bank mean d rises strictly from beginner to easy
PASS Bank mean d rises strictly from easy to intermediate
PASS Bank mean d rises strictly from intermediate to advanced
PASS Bank mean d rises strictly from advanced to expert
PASS Bank intermediate: at least 2 rule ids used
PASS Bank advanced: at least 2 rule ids used
PASS Bank expert: at least 2 rule ids used
--- Round check (real RoundBuilder.build_round, output read in the order returned) ---
PASS Round beginner: 200 seeded rounds of 10, d non-decreasing, no repeats
PASS Round easy: 200 seeded rounds of 10, d non-decreasing, no repeats
PASS Round intermediate: 200 seeded rounds of 10, d non-decreasing, no repeats
PASS Round advanced: 200 seeded rounds of 10, d non-decreasing, no repeats
PASS Round expert: 200 seeded rounds of 10, d non-decreasing, no repeats
Summary: passed 29, failed 0, skipped 0
```

### Per-level calibration table
| Level | count | distinct d | d distribution | min | max | mean | max share | rule ids |
|---|---|---|---|---|---|---|---|---|
| beginner | 15 | 4 | 1:4, 2:6, 3:3, 4:2 | 1 | 4 | 2.200 | 40.0% (d=2) | add 9, sub 6 |
| easy | 15 | 4 | 5:3, 6:5, 7:4, 8:3 | 5 | 8 | 6.467 | 33.3% (d=6) | add 4, div 3, mul 5, sub 3 |
| intermediate | 15 | 4 | 9:4, 10:5, 11:4, 12:2 | 9 | 12 | 10.267 | 33.3% (d=10) | div 3, fibonacci 4, mul 4, square 4 |
| advanced | 15 | 4 | 13:5, 14:4, 15:4, 16:2 | 13 | 16 | 14.200 | 33.3% (d=13) | alt_add 6, cube 3, mul_add 6 |
| expert | 15 | 4 | 17:3, 18:4, 19:5, 20:3 | 17 | 20 | 18.533 | 33.3% (d=19) | alt_add 4, growing_add 7, mul_add 4 |

Means rise strictly: 2.200, 6.467, 10.267, 14.200, 18.533. All bank checks passed, and the round check passed for all five levels (200 seeded rounds each, 1000 rounds in total, 0 violations).

### Mutation sanity of the calibrate mode
Done on temporary copies of the project under `%TEMP%\t65\proj_*` (project.godot, main.tscn, scripts, tests/run_tests.gd copied; mutated copies only; deleted afterwards). For the bank mutations M1 to M4 the temp `run_tests.gd` forced the precondition function to return true so the bank checks themselves ran (the precondition FAIL lines are still printed and counted). Every mutation exited 1 with stderr 0 bytes. The original files in the project were not mutated.

| Mutation | Result (FAIL lines) |
|---|---|
| M1: all 15 beginner `d` set to 2 | `Bank beginner: at least 3 distinct d values: 1 distinct`; `no single d covers more than 60 percent: d=2 covers 15 of 15`; precondition rating agreement (9 puzzles). 26 passed, 3 failed |
| M2: all expert `d` set to 13 | `Bank mean d rises strictly from advanced to expert: 14.200 then 13.000`; also band, distinct, share, preconditions. 23 passed, 6 failed. Note: bands are disjoint, so a falling mean cannot occur without a band violation, so this check is a second line of defence |
| M3: every intermediate rule id set to `square` | `Bank intermediate: at least 2 rule ids used: 1 rule id(s)`; preconditions (48 validate errors, 2 rating mismatches). 26 passed, 3 failed |
| M4: one beginner `d` = 0, one easy `d` = 21 | `Bank beginner: every d is 1 to 20 and inside the band 1 to 4: beginner[0] d=0`; `Bank easy: ... easy[0] d=21`. 25 passed, 4 failed |
| P1: one easy `d` changed from 6 to 7 without a rubric change | `Calibration precondition: stored d equals rubric_rating ...: easy[0] d=7 rubric_rating=6` and `Calibration not run: ...`. 6 passed, 1 failed |
| R1: `RoundBuilder` sort removed | All five round checks FAIL, e.g. `RoundBuilder fault (not a bank fault), seed 6500000: d falls from 4 to 1 at position 3`. 24 passed, 5 failed |
| R2: comparison reversed | All five round checks FAIL, e.g. `d falls from 4 to 3 at position 2` |
| R3: second puzzle replaced by a copy of the first | All five round checks FAIL, e.g. `puzzle repeated: terms [3, 7, 11, 15, 19]` |
| R4: returns `count - 1` puzzles | All five round checks FAIL, `round has 9 puzzles, expected 10` |

## Step 4: rubric adjustment
**Not used.** Every bank calibration check passed on the unchanged constants, so no adjustment was made or proposed. The rubric constants, `RATING_BANDS`, rule table, modifiers and validators are unchanged (`puzzle_bank.gd` SHA-256 unchanged). Per `tasks.md`, the constants are frozen now and an unused adjustment is not carried forward.

## Step 5
Not triggered: all checks passed and every level has 15 valid puzzles.

## Step 6: human review sample
25 puzzles, 5 per level, in `docs/difficulty-review.md`. Method (deterministic, also written in the record): (1) the lowest-rated and highest-rated puzzle of each level, lowest index on a tie; (2) rule coverage, with rule ids taken alphabetically, and any uncovered id taken (lowest index) from the level with the fewest sampled puzzles so far; (3) each level filled to 5 with draws from a seeded `System.Random` (seed 6500 plus level position, Beginner first). All 10 rule ids (add, alt_add, cube, div, fibonacci, growing_add, mul, mul_add, square, sub) appear. The sampled `d` range includes each level's minimum and maximum.

| id | d | rule | reason | author |
|---|---|---|---|---|
| beginner-00 | 2 | add n=2 | random | not recorded |
| beginner-02 | 4 | sub n=10 | highest in level | not recorded |
| beginner-05 | 1 | add n=4 | lowest in level | Kiro AI |
| beginner-07 | 1 | sub n=2 | random | Kiro AI |
| beginner-14 | 4 | add n=9 | random | Kiro AI |
| easy-00 | 6 | mul n=2 | random | not recorded |
| easy-02 | 5 | mul n=3 | lowest in level | Kiro AI |
| easy-04 | 5 | mul n=2 | random | Kiro AI |
| easy-12 | 8 | add n=20 | highest in level | Kiro AI |
| easy-13 | 8 | sub n=15 | random | Kiro AI |
| intermediate-00 | 9 | fibonacci | lowest in level | not recorded |
| intermediate-01 | 10 | square | rule coverage | not recorded |
| intermediate-04 | 12 | mul n=6 | highest in level | Kiro AI |
| intermediate-06 | 11 | div n=4 | rule coverage | Kiro AI |
| intermediate-08 | 12 | div n=6 | random | Kiro AI |
| advanced-00 | 14 | cube | rule coverage | Kiro AI |
| advanced-03 | 13 | mul_add m=2 n=1 | lowest in level | Kiro AI |
| advanced-04 | 13 | mul_add m=2 n=3 | random | Kiro AI |
| advanced-08 | 16 | mul_add m=2 n=9 | highest in level | Kiro AI |
| advanced-13 | 16 | alt_add x=6 y=4 | random | Kiro AI |
| expert-00 | 17 | growing_add first=1 delta=1 | lowest in level | not recorded |
| expert-03 | 18 | growing_add first=3 delta=7 | random | Kiro AI |
| expert-06 | 20 | growing_add first=9 delta=8 | highest in level | Kiro AI |
| expert-08 | 20 | mul_add m=3 n=10 | random | Kiro AI |
| expert-11 | 18 | alt_add x=12 y=5 | rule coverage | Kiro AI |

## Step 7: review record
`docs/difficulty-review.md` created (new file, 70 lines, UTF-8 no BOM, CRLF like `docs/design-system.md`, ASCII only). Columns follow `design.md` ("Difficulty review record"): id, level, index, puzzle_terms, rule, d, rubric_rating, sample_reason, author, reviewer, verdict, order_comment, review_status, review_date, comments. Every `review_status` is `not_reviewed`, every `reviewer` is `not assigned`, and `verdict`, `order_comment`, `review_date` and `comments` are empty. `author` is `Kiro AI` for puzzles from tasks 6.2 to 6.4 and `not recorded` for the ten existing puzzles (no earlier record names their author). The per-level summary table has empty `misplaced` and `decision` cells. `rubric_rating` is filled with the value verified equal to `d` (an automated fact, not a review).

## Step 8: provisional classification
The provisional label was found in: `scripts/puzzle_bank.gd` (comment above `BANK`: "The classification is provisional until the complete bank is authored and reviewed."), `design.md` ("Classification of the existing ten puzzles (provisional)", the rubric constants "provisional until task 6.5 and the difficulty review" and the summary bullet), and requirement 2.7 in `requirements.md`. All are still present (puzzle_bank.gd, design.md and requirements.md are byte-identical to the baseline). Nothing was removed. The new record adds an explicit "Provisional status" section: every `d` and the classification of the ten existing puzzles stay provisional until task 15.2 has recorded a real review.

## Final verification
- Full suite: exit 0, stderr 0 bytes, 101 s, `Summary: passed 595, failed 0, skipped 1`, identical to the baseline. Compared with the baseline output, the only differing lines are three timing lines (`Property 13 elapsed ... ms`, and the Property 14 and 15 lines, which include timing). The remaining SKIP is `release checks: not requested (use -- --release)`.
- `--calibrate`: exit 0, stderr 0 bytes, `Summary: passed 29, failed 0, skipped 0` (the verbatim output above is from the final run).
- `--path . --headless --quit`: exit 0, stderr 0 bytes, banner only.
- Two earlier runs in a batch were truncated to the banner by the shell session; their output was discarded and each run was repeated alone.

## Final SHA-256 and changes
| File | SHA-256 | Status |
|---|---|---|
| scripts/puzzle_bank.gd | AA7132B1DC0820B664D4F1B07E7E6F7B012FD7C43B8B94B973480A774FE1528F | unchanged |
| scripts/round_builder.gd | 28C60F3039714B1FCD0E220F1398AE989818599B2BDC5D51F66C8CBB2B4D6E39 | unchanged |
| scripts/main.gd | D2587AFCB3CADA75533CC5383CDB84E732818FC7F19E8C3540232BE11F7E8AC7 | unchanged |
| project.godot | 8020D23F44EBAD64450801A6904142A336D76E96287E77D6F6B3E47D442C1F0A | unchanged |
| tests/run_tests.gd | D1D6B6E611A58E160263EAFF269B2E2B27842A5D226B8730E72A7BB7098C8FB1 | changed (calibrate mode, was E42BB759...) |
| docs/difficulty-review.md | 0A8819AC9C5D222C47B1CF6DE136EB2A4D24930F1A0B851234B7044C970B94AA | new |
| requirements.md, design.md, tasks.md, tasks.meta.json | E3701E04..., 27DFC1D8..., 1CBDE670..., 0307FEC2... | unchanged |

Hygiene of `tests/run_tests.gd`: no BOM, CRLF only (5410 lines, 0 LF-only), 0 tab lines, 0 trailing-whitespace lines, 0 non-ASCII bytes, added block uses 4-space indentation (0 lines off a multiple of 4). Existing tests were not modified, removed or skipped. The original `run_tests.gd` was saved (outside the project) and a line comparison shows the only removed lines are the three `_init` lines that moved into the `else:` branch. `git status --short` shows the pre-existing approved changes plus `docs/difficulty-review.md` and this file; `git diff --cached` is empty. No Godot process remains, and the temporary files under `%TEMP%\t65` were deleted. No temp files exist in the project.

## Automated evidence versus human review
Automated, run and observed: bank validity, formula agreement, band, spread, progression, rule-id variety and round ordering through the real `RoundBuilder`. **No human difficulty review, English hint review or Kiswahili review has happened.** The record `docs/difficulty-review.md` is a blank template. Formula agreement and a passing calibration are not proof that the ratings match how hard real learners find the puzzles.

## Limitations
- The checks use the thresholds in the spec (3 distinct `d`, 60 percent, 2 rule ids). They are low bars. Each level has only 4 distinct `d` values, and the largest single-d share is 33 to 40 percent.
- The mean-rising check cannot fail alone while the band check passes, because the bands are disjoint.
- The "random" sample picks depend on the .NET seeded generator, but the chosen rows are recorded in the table, so the selection can be audited without rerunning it.
- Tie-breaking within equal `d` in a round follows the shuffle (by design, requirement 2.3).
- Not run: any UI, device, emulator or play-through (not in scope for this task).

## Next task
6.6 (shipped-bank example tests in the normal run) is next in the plan. It is not started.
