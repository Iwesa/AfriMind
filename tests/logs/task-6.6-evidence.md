# Task 6.6 evidence: shipped-bank example tests

Test-only task. No production file was changed (`scripts/puzzle_bank.gd`, `scripts/round_builder.gd`, `scripts/main.gd`, `main.tscn`, `project.godot`). Only `tests/run_tests.gd` was edited, by addition only (189 lines added, 0 removed). Tasks 6.7, 6.8, Gate 2 and reviews 15.1 to 15.3 were not started. No task checkbox was changed. Nothing was staged or committed.

Project root used (user-approved substitution for `C:\Development\AfriMind`): `C:\Users\ProH\Desktop\Projects\AfriMind`.

## Source references

- tasks.md 6.6: `validate_bank()` returns no errors; 75 puzzles, 15 per level; `rubric_rating(terms, rule)` equals `d` for every puzzle; the 6.5 step 3 bank checks (bounds, distribution, progression) and the round-order check (real `RoundBuilder.build_round`, output not sorted) are part of the normal required run; `lint_hints` returns no warnings with no allow-list; the ten existing puzzles appear in the levels the final rubric gives; worked examples and tier-order tests use the final constants. Amended: assert against the v2 rubric and bank.
- tasks.md 6.5 step 3: every rating 1 to 20 and inside its band; at least 3 distinct `d` per level; no `d` above 60 percent of a level; level means rise strictly; Intermediate, Advanced and Expert use at least 2 rule ids; rounds from the real `build_round` are non-decreasing, `TOTAL_QUESTIONS` long, with no repeats.
- design.md "Constants for task 6.11" (18 v2 constants), "Classification of the existing ten puzzles (provisional)" v2 table and final-bank note, "Difficulty calibration checks", the Progression row of "Rubric and progression tests".
- tests/logs/task-6.5-revision-v2-evidence.md, v2 calibration report table (per-level d counts, rule ids, means).

## Acceptance criteria and how each is tested

| Criterion | Test (normal run) | New or existing |
|---|---|---|
| `validate_bank()` returns no errors | `test_v2_near_duplicates`, `test_v2_validator_fixes`, `test_v2_hint_lint_policy` ("shipped bank has zero validation errors") | existing, not duplicated |
| 75 puzzles, 15 per level | `test_v2_shipped_bank_rubric` ("exactly 15 puzzles in each of the 5 levels") | existing |
| `rubric_rating == d` for every puzzle | `test_v2_shipped_bank_rubric` (production function, test-local reference `_rv_rating` and stored `d` all agree) | existing |
| `lint_hints` zero warnings, no allow-list | `test_v2_hint_lint_policy` (each puzzle linted with its own level, count must be 75) | existing |
| Final v2 constants | `Shipped calibration: the 18 v2 rubric constants equal the design.md values` | new |
| Bands and level order | `LEVELS is beginner, easy, intermediate, advanced, expert in that order`; `RATING_BANDS are 1-4, 5-8, 9-12, 13-16, 17-20, contiguous and rising`; `tier bases rise strictly and each equals the lowest d of its level band`; `every d of a level is above every d of the level before it` | new |
| Representative rubric examples on shipped puzzles | 13 checks `Shipped calibration example <level>[<index>] <rule> gives d = <d>` | new |
| Ten existing puzzles in their v2 levels | `the existing puzzles are in their v2 levels with their v2 d (design.md table)`; `the replaced near-duplicate [2, 3, 5, 8, 12] is not in the bank` | new |
| Final calibrated distribution | per level: d counts, rule-id counts, sum of d (15 checks) | new |
| 6.5 step 3 bank checks in the normal run | `_cal_bank_checks` now also called from the normal run: 15 band/distinct/share checks, 4 strict-mean checks, 3 rule-id checks | new in normal run (reused helper) |
| Round order with the real `build_round`, unsorted | `_cal_round_checks` now also called from the normal run: 200 fixed seeds per level (`CAL_SEED_BASE` 6500000), `TOTAL_QUESTIONS` read from main.gd | new in normal run (reused helper) |
| Worked examples and tier-order tests use final constants | `test_rubric_examples` (20 worked examples, 24 tier rows, tier order); constants pinned by the new constant check | existing plus new constant check |

## Tests added

In `tests/run_tests.gd`:

- Lines 5777 to 5963: section comment, constants `SB_LEVELS`, `SB_BANDS`, `SB_RUBRIC_CONSTANTS`, `SB_TIER_NAMES`, helpers `_sb_representative_rows`, `_sb_existing_rows`, `_sb_distribution`, `_sb_same_rule` (key-order-independent rule comparison), `_sb_find_terms`, and `test_v2_shipped_bank_calibration()`.
- Line 102: registration after `test_v2_option_quality()`.
- Reused without change: `_rv_literal_problem`, `_rv_rating`, `_cal_level_stats`, `_cal_sorted_counts_text`, `_cal_bank_checks`, `_cal_round_checks`, `_non_decreasing_d_error`, `_total_questions`. Calibrate mode is unchanged.
- 62 new checks: 35 from the new function body, 22 bank checks, 5 round checks. The bank and round checks also print the per-level REPORT lines in the normal run.

## Expected values and their independent basis

All expected values are literals. None is read from production output.

Constants (design.md "Constants for task 6.11"): TIER 1, 5, 9, 13, 17; ADD_SUB_MAX_STEP 10; ROUND 10; ADD_SUB_MAX_ROUND_STEP 50; ADD_SUB_MAX_TERM 500; MUL_DIV_SPLIT 4; MUL_INTERMEDIATE_MAX_NEXT 500; MUL_ADD_ADVANCED_M 2; MUL_ADD_ADVANCED_MAX_N 9; ALT_ADD_SMALL_MAX 9; GROWING_ADD_ADVANCED_MAX_DELTA 4; MESSY_MIN 6; LARGE_ANSWER_MIN 100; NON_ROUND_MIN 20. Bands from requirements/design: 1-4, 5-8, 9-12, 13-16, 17-20.

Representative shipped puzzles, worked by hand with the v2 rubric (tier base + Messy (a parameter at least 6 and not a multiple of 10) + Large (abs(next) at least 100) + Non-round (abs(next) at least 20 and not a multiple of 10)). The row parts must add up to `d`, and each row also checks that the bank entry at that index has these terms, rule and answer.

| Puzzle | Terms, rule | Next | Working | d |
|---|---|---|---|---|
| beginner[2] | [100, 90, 80, 70], sub 10 | 60 | 1 (small step, terms up to 500) + 0 + 0 + 0 | 1 |
| beginner[13] | [150, 159, 168, 177], add 9 | 186 | 1 + 1 (9) + 1 + 1 | 4 |
| easy[1] | [64, 32, 16, 8], div 2 | 4 | 5 + 0 + 0 + 0 | 5 |
| easy[10] | [110 .. 210], add 25 | 235 | 5 (step above 10, not round) + 1 + 1 + 1 | 8 |
| intermediate[1] | [1250, 250, 50, 10], div 5 | 2 | 9 (div n at least 4) + 0 + 0 + 0 | 9 |
| intermediate[0] | [1, 4, 16, 64], mul 4 | 256 | 9 (answer up to 500) + 0 + 1 + 1 | 11 |
| intermediate[14] | [40, 49, 54, 63, 68], alt_add 9, 5 | 77 | 9 (both steps up to 9) + 1 (9) + 0 + 1 | 11 |
| advanced[5] | [3, 5, 9, 15, 23, 33], growing_add 2, 2 | 45 | 13 + 0 + 0 + 1 | 14 |
| advanced[3] | [125, 216, 343, 512], cube | 729 | 13 (start above 1) + 0 + 1 + 1 | 15 |
| advanced[2] | [3, 18, 108, 648], mul 6 | 3888 | 13 (answer above 500) + 1 (6) + 1 + 1 | 16 |
| expert[12] | [10, 20, 40, 50, 70], alt_add 10, 20 | 80 | 17 (both steps 10 or more) + 0 + 0 + 0 | 17 |
| expert[9] | [2, 16, 58, 184, 562], mul_add 3, 10 | 1696 | 17 (m at least 3) + 0 (3 below 6, 10 round) + 1 + 1 | 19 |
| expert[5] | [70, 79, 96, 121, 154], growing_add 9, 8 | 195 | 17 (delta 5 or more) + 1 + 1 + 1 | 20 |

These cover the lowest and highest `d` of every level and every rule family in the bank except `fibonacci` and `square`, which the existing-puzzle table pins.

Existing puzzles (design.md v2 table and final-bank note): [2, 4, 6, 8] add 2 d 1, [5, 10, 15, 20] add 5 d 2, [2, 5, 8, 11] add 3 d 1, [7, 14, 21, 28] add 7 d 3, [100, 90, 80, 70] sub 10 d 1, all Beginner; [64, 32, 16, 8] div 2 d 5, [3, 6, 12, 24] mul 2 d 6, [1, 1, 2, 3, 5] fibonacci d 5, [1, 4, 9, 16] square d 6, all Easy; replacement [3, 4, 6, 9, 13] growing_add 1, 1 d 9 Intermediate. [2, 3, 5, 8, 12] must be absent. Each listed puzzle must occur exactly once in the whole bank.

Distribution (task 6.5 v2 calibration report): beginner {1:5, 2:5, 3:4, 4:1}, add 9, sub 6, sum 31; easy {5:2, 6:3, 7:7, 8:3}, add 4, div 1, fibonacci 1, mul 5, square 1, sub 3, sum 101; intermediate {9:4, 10:6, 11:5}, alt_add 5, cube 1, div 2, fibonacci 2, growing_add 1, mul 1, square 3, sum 151; advanced {14:3, 15:7, 16:5}, alt_add 3, cube 2, growing_add 3, mul 3, mul_add 4, sum 227; expert {17:2, 18:5, 19:6, 20:2}, alt_add 3, growing_add 6, mul_add 6, sum 278. The sums equal the recorded means times 15 (2.067, 6.733, 10.067, 15.133, 18.533).

Calibration thresholds: `CAL_MIN_DISTINCT_D` 3, `CAL_MAX_SHARE_PERCENT` 60, `CAL_MIN_RULE_IDS` 2, `CAL_ROUND_SEEDS` 200 (tasks.md 6.5 step 3 and design.md).

## Results

Godot: `C:\Users\ProH\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe` (v4.8.stable.official.6b1d9928d). Runs were started from the project root with `Start-Process -Wait`, stdout and stderr to separate files. A foreground tool call ended Godot partway through the suite (only 43 output lines, no Summary), so those partial runs were discarded and every run below was done as a background process that waited for Godot to exit.

| Run | Command | Exit code | stderr | Result |
|---|---|---|---|---|
| Baseline (unchanged `run_tests.gd`, SHA-256 669245F3...CAB5D2) | `--headless --path . --script res://tests/run_tests.gd` | 0 | 0 bytes | `Summary: passed 764, failed 0, skipped 1`, 784 stdout lines |
| Full suite after the change | same | 0 | 0 bytes | `Summary: passed 826, failed 0, skipped 1`, 859 stdout lines, 133 s. Runner completed (Summary line present). The skip is `release checks: not requested (use -- --release)` |
| Calibrate mode | `... --script res://tests/run_tests.gd -- --calibrate` | 0 | 0 bytes | `Summary: passed 29, failed 0, skipped 0` (unchanged from v2 record) |
| Load check | `--headless --path . --quit` | 0 | 0 bytes | stdout only the version banner |

826 = 764 + 62 new checks. No pre-existing failure and no new failure.

## Regression detection (mutation check on a copy)

Method: `%TEMP%\t66mut\run.ps1` copied the project (without `.git`) to `%TEMP%\t66mut\copy<N>`, changed one exact text in the copy's `scripts/puzzle_bank.gd` (exactly 1 match each), and ran the full suite in the copy. The real project was never modified. Real `puzzle_bank.gd` SHA-256 after all runs: 86FEC7678086CF072EFE3E06B8C916E7F1E0DCC18DE9F449F9CCCD0B695812C6 (unchanged).

| Mutation | Exit | Summary | New checks that failed |
|---|---|---|---|
| beginner[13] stored `d` 4 to 3 | 1 | passed 822, failed 4 | example beginner[13] (stored d 3, expected 4); beginner d counts (got {1:5, 2:5, 3:5}); beginner sum (got 30) |
| `RUBRIC_NON_ROUND_MIN` 20 to 30 | 1 | passed 806, failed 20 | 18 v2 rubric constants (RUBRIC_NON_ROUND_MIN is 30, expected 20) |
| `LEVELS` order advanced and expert swapped | 1 | passed 817, failed 9 | LEVELS order; Bank mean d rises strictly from expert to advanced |

## Limitations

- The Godot editor, the main scene and the manual UI and language checklist were not run. This task changes no UI or gameplay code, so they were not affected.
- The `d` values stay provisional until the human difficulty review (task 15.2). These tests prove agreement with the v2 rubric and the recorded calibration, not that learners find the levels right.
- The distribution literals deliberately pin the final v2 bank. Any approved later content change must update `_sb_distribution`, `_sb_representative_rows` or `_sb_existing_rows` together with the content.
- The known control-character issue in design.md was not touched.

## SHA-256 of files

| File | Status | SHA-256 |
|---|---|---|
| tests/run_tests.gd | modified by this task | 2BB41E22E1ABA9ABFE75096F15F60D7945C90815A495AADB7E39791BFF35F0B4 |
| scripts/puzzle_bank.gd | unchanged | 86FEC7678086CF072EFE3E06B8C916E7F1E0DCC18DE9F449F9CCCD0B695812C6 |
| scripts/round_builder.gd | unchanged | 28C60F3039714B1FCD0E220F1398AE989818599B2BDC5D51F66C8CBB2B4D6E39 |
| scripts/main.gd | unchanged | B06772B2D8E8B50FB15A3A15A9DCCAC31CCC3E0A3104BEDDCBE3BDA786142BF0 |
| main.tscn | unchanged | 3D4EB7C4DA2C2796E9C9D0E8930BD6FF0AE464328BFE23626D8AF5549FC040A7 |
| project.godot | unchanged | 8020D23F44EBAD64450801A6904142A336D76E96287E77D6F6B3E47D442C1F0A |
| tests/logs/task-6.6-evidence.md | new (this file) | not listed: the file cannot contain its own hash |

Git status at the end: ` M .kiro/specs/.../tasks.md` and ` M .kiro/specs/.../tasks.meta.json` (both pre-existing, not touched by this task), ` M tests/run_tests.gd`, `?? tests/logs/task-6.6-evidence.md`. Nothing staged (`git diff --cached` empty), nothing committed.
