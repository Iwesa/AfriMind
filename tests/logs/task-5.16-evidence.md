# Task 5.16 evidence: Property 15, effect of the number of displayed terms

## Objective and requirement

Task 5.16 (`.kiro/specs/number-challenge-difficulty-system/tasks.md`): test Property 15 separately from monotonicity. For equal rule, parameters and `max_term`, 4 terms score exactly 1 more than 5 to 8 terms, and 5, 6, 7 and 8 terms score the same. Validates Requirements 2.10. Task 5.17 was not implemented.

Property 15 in my words (design.md, "Property 15"): take any rule with any allowed parameters, and any well-formed 4-term array. Append 1, 2, 3 or 4 terms whose absolute values are at most `max_term` (the largest absolute displayed term). `max_term`, and so every threshold, stays the same. The rating of the longer array is exactly 1 lower than the rating of the 4-term array. Arrays of 5, 6, 7 and 8 terms with the same rule, parameters and `max_term` all get the same rating. `terms.size()` is read only by the Length modifier. The tier base and the Size and Parameter modifiers must not change with the term count.

- Constant: rule id, every rule parameter (`rule.n`, `rule.m`, `rule.x`, `rule.y`, `rule.first`, `rule.delta` are parameters, never term counts) and `max_term`.
- Varied: only `terms.size()` (4 versus 5 to 8), by appending terms with absolute value at most `max_term`.
- Expected: `rating(5..8 terms) == rating(4 terms) - 1`, and the ratings for 5, 6, 7 and 8 terms are equal.

The spec and `rubric_rating` agreed. No ambiguity was found, so nothing was stopped or reported.

## Files inspected

`.kiro/specs/number-challenge-difficulty-system/design.md` (Property 15, rubric notation), `scripts/puzzle_bank.gd` (lines 496-570: `RUBRIC_*` constants, `rubric_rating`, `_rubric_tier_base`; rule table and `MAX_PARAM`), `tests/run_tests.gd` (runner, `_run_all_tests`, Property 13 and 14 helpers, `P3_*` tables).

## Test function and registration

- `test_property_15_displayed_terms` in `tests/run_tests.gd`, registered once in `_run_all_tests()` immediately after `test_property_14_rubric_monotonicity()`.
- Helpers use the `_p15_` prefix, constants use `P15_`. Deterministic RNG seed `TEST_SEED + 15` (repeatability uses `TEST_SEED + 1500`). Typed GDScript, 4-space indentation.
- Reused without modification: `_p13_ref_tier`, `_p13_ref_modifier_total`, `_p13_max_term`, `_p13_terms`, `_p13_make_rule`, `_p13_pick_max_term`, `_p13_note`, `_p14_combos`, `P3_PARAM_MINIMUMS`, `P3_RULE_IDS`, `P13_GRID_STEPS`, `P13_GRID_MAX_TERMS`.

## Design, coverage, boundaries, case counts

- Expected values: the Property 13 reference rubric (written from the design tables, not from production), plus 25 hand-computed literal cases that were also checked against that reference.
- Sweep per rule: every combination of parameter values crossed with 14 `max_term` values. Parameter values: fixed picks 1, 2, 3, 4, 5, 6, 9, 10, 11, 50, 500, 1000 plus the `RUBRIC_*` parameter thresholds with neighbours and `MAX_PARAM`, clamped to each parameter minimum. `max_term` values: 0, 1, 2, 99, 100, 101, 498 to 502, 1000, 999999, 1000000 plus `RUBRIC_ADD_SUB_MAX_TERM` and `RUBRIC_SIZE_MIN_TERM` with neighbours and `MAX_ABS_VALUE`.
- Each group: one 4-term base (largest absolute value exactly `max_term`) and four appended terms with absolute value at most `max_term`. Appended kinds cycle through all `max_term`, all `-max_term`, all 0, a mix, and random (includes equal to `max_term`, negative and zero). Terms do not follow the rule.
- Counts 1, 2, 3 and 4 appended terms are each compared against the 4-term rating, and the 6 pairs among the 5, 6, 7 and 8-term ratings are compared for equality.
- Random phase: 300 random rules and `max_term` values per rule, plus independent arrays of 4, 5, 6, 7 and 8 terms (each with largest absolute value exactly `max_term`).
- Generator invariants asserted: the base has 4 terms and the given `max_term`, appended terms never exceed `max_term`, the longer array has the base as its first 4 terms, its size is 4 plus the append count, its `max_term` is unchanged, and the rule is the same object (`rule.n` and other parameters never depend on size).
- Add/sub interaction family (770 cases): `add` and `sub` over `P13_GRID_STEPS` x `P13_GRID_MAX_TERMS`, sizes 4 to 8, with expected ratings written inline (tier, Size, Parameter, Length). It requires that the tier flips both through `rule.n` alone and through `max_term` alone were seen.
- Other checks: arguments unchanged (`var_to_str` before and after), repeated calls equal, seeded generation repeats (300 groups), and non-vacuity (minimum 300 comparisons per append count per rule, at least 1200 differences of exactly 1 per rule, pairs, independent-array groups, more than one 4-term rating, and the expected tier bases seen per rule; total differences of exactly 1 at least 40000).
- Observed counts: 52376 comparisons, all 52376 showed a difference of exactly 1; 13094 comparisons per append count (1, 2, 3, 4). Comparisons per rule: add 2040, sub 2040, mul 1984, div 1984, square 1256, cube 1256, fibonacci 1256, growing_add 13800, mul_add 12960, alt_add 13800. Property 15 elapsed about 4.4 to 6.0 s.

## Results

All runs used the Godot console executable `C:\Users\ProH\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe`, from the project root, foreground, stdout and stderr captured to separate files. Command shape:

`Godot_v4.8-stable_win64_console.exe --path <project> --headless --script res://tests/run_tests.gd` (via `powershell -NoProfile -File %TEMP%\afri516\run.ps1`)

| Run | Exit | PASS | FAIL | SKIP | stderr | Runtime |
|---|---|---|---|---|---|---|
| Baseline, before edits | 0 | 406 | 0 | 11 | empty | 100.1 s |
| Property 15 only (temp copy of runner, other registrations removed; `%TEMP%\afri516\run_p15_only.gd`) | 0 | 69 | 0 | 1 | empty | 8.1 s |
| Final full suite, after all mutation restores | 0 | 474 | 0 | 11 | empty | 71.8 s |
| `--path . --headless --quit` | 0 | not applicable | not applicable | not applicable | empty | 1 s |

474 = 406 + 68 new Property 15 checks. SKIP counts are skips, not passes. The Property 15 only run has 1 SKIP (release checks) and 1 runner self-check. Wall-clock runtimes vary between runs (final run 28 s faster than baseline); the Property 15 test itself adds about 4 to 6 s.

## Mutation checks

Run with PowerShell script files under `%TEMP%\afri516` (`mut_prod.ps1`, `mut_test.ps1`), foreground and sequential. Production mutants edit `scripts/puzzle_bank.gd`, run the Property 15 only runner, restore the original bytes in `finally`, and check the SHA-256 against the baseline `D2972D059FC3931A1B74030121B57034330E764C0E8C8B4D1C59104A3317CE0D`. Every mutant was confirmed applied (hash changed) and restored (hash equal to baseline) after each run and at the end. No mutant produced a Godot script error or any stderr output.

### Production mutants (34 run)

| ID | Mutation | Verdict |
|---|---|---|
| P01 | Length reversed (`!=`) | KILLED (assertion) |
| P02 | Length sign flipped (4 terms get -1) | KILLED |
| P03 | Length removed | KILLED |
| P04 | Length boundary `==` to `<=` | SURVIVED (equivalent, see below) |
| P05 | `<= RUBRIC_LENGTH_TERMS + 1` | KILLED |
| P06 | `>= RUBRIC_LENGTH_TERMS + 1` | KILLED |
| P07 | `>= RUBRIC_LENGTH_TERMS` | KILLED |
| P08 | `< RUBRIC_LENGTH_TERMS` | KILLED |
| P09 | `RUBRIC_LENGTH_TERMS` 4 to 5 | KILLED |
| P10 | `RUBRIC_LENGTH_TERMS` 4 to 3 | KILLED |
| P11 | Length also for 8 terms | KILLED |
| P12 | Size modifier reads `terms.size()` (not for 8 terms) | KILLED |
| P13 | Parameter modifier reads `terms.size()` (not for 6 terms) | KILLED |
| P14 | Tier base input `max_term` replaced by `maxi(max_term, size * 120)` (add/sub tier reads size) | KILLED |
| P15 | Tier base reads size: `rule.n` replaced by 11 for 7 or 8 terms | KILLED |
| P16 | Length skipped when `rule.n == 11` | KILLED |
| P17 | Length skipped when `rule.n == 7` | KILLED |
| P18 | +1 for 6 terms (5-vs-6 special case) | KILLED |
| P19 | -1 for 8 terms (8-term special case) | KILLED |
| P20 | Constant rating 7 | KILLED |
| P21 | Length also for 5 terms when `max_term >= 1000` | KILLED |
| P22 | Length gives +2 at 4 terms | KILLED |
| P23 | Length only for add and sub | KILLED |
| P24 | Length boundary moves with `max_term` | KILLED |
| P25 to P34 | Length skipped for one rule each: add, sub, mul, div, square, cube, fibonacci, growing_add, mul_add, alt_add | KILLED (all 10) |

33 killed by assertion failures, 1 survivor. Each kill failed between 8 and 47 checks (for example P01 failed 37 of 69). P17 was not caught by the hand-computed cases and was caught by the sweep and random checks.

### Test mutants (13 run, against clean production)

| ID | Mutation of the test | Verdict |
|---|---|---|
| T01 | Relation flipped (`base_actual + 1`) | KILLED |
| T02 | Append-count loop removed (zero iterations) | KILLED |
| T03 | Random appended terms may exceed `max_term` by 1 | KILLED |
| T04 | Fixed mixed appended kind exceeds `max_term` by 1 | KILLED |
| T05 | Size not varied (nothing appended) | KILLED |
| T06 | Pairwise 5..8 equality assertion disabled | SURVIVED (redundant, see below) |
| T07 | Reference assertion in `_p15_check_group` disabled | SURVIVED (redundant, see below) |
| T08 | Random cases per rule set to 0 (vacuity guard) | KILLED |
| T09 | `rule.n` drifts with size | KILLED |
| T10 | Hand-computed literal altered (18 to 17) | KILLED |
| T11 | Independent-array check disabled | KILLED (by vacuity guard) |
| T12 | Add/sub grid expectation without the Length term | KILLED |
| T13 | Append counts limited to 1 and 2 | KILLED (by vacuity guard) |

11 killed, 2 survivors. These are mutants of the test file, classified separately from the production mutants.

### Survivors and equivalent mutants

- P04 (`== 4` to `<= 4`): equivalent. `rubric_rating` returns -1 earlier for any array with fewer than `MIN_TERMS` (4) terms, so `size <= 4` and `size == 4` select the same inputs. No test can tell them apart.
- T06 (pairwise equality disabled): redundant against correct production. In each group every 5 to 8-term rating is already required to equal `base - 1`, so equality of the 5 to 8-term ratings follows from the relation. The pairwise check reports equality as a named failure. Against a production mutant that breaks only equality it would fire, but any such mutant also breaks the relation, so the relation check kills it first (P18 and P19 show this).
- T07 (reference assertion disabled in `_p15_check_group`): redundant for the same reason. A rating that is consistently wrong for both sizes would still be caught by the hand-computed literals (T10 shows these are live), the add/sub inline table (T12), and the reference check in `_p15_check_fresh`. I did not run a combined mutant to prove this, so it is a reasoned claim, not an observed result.

## Load check

`godot --path . --headless --quit`: exit 0, stderr empty, only the engine banner on stdout. The Godot Output and Debugger panels, `main.tscn` gameplay flows and both languages were not run: this task changes only the test runner.

## Files changed and diff summary

- `tests/run_tests.gd`: added the Property 15 block (404 lines, constants `P15_*`, helpers `_p15_*`, `test_property_15_displayed_terms`) before `_run_release_checks`, and one registration line after `test_property_14_rubric_monotonicity()`. The file's CRLF line count rose from 4253 to 4660 = 4253 + 404 + 2 blank lines + 1 registration line, so nothing else changed. Properties 1 to 14 and their helpers were not edited, and all their checks still pass in the final run.
- `tests/logs/task-5.16-evidence.md`: this file.
- Not changed by me: `scripts/*`, `project.godot`, rubric constants, `tasks.md`. Nothing staged or committed.
- Format of `tests/run_tests.gd`: UTF-8 without BOM, CRLF only, no tabs, no trailing whitespace, indentation a multiple of 4, two blank lines between top-level functions.

## Whitespace-hint change

`scripts/puzzle_bank.gd` still has the approved uncommitted change (`git diff --stat`: 3 insertions, 2 deletions). SHA-256 is `D2972D059FC3931A1B74030121B57034330E764C0E8C8B4D1C59104A3317CE0D` before the work, after each mutation and at the end.

## Checks not run

- Mutations that combine a test mutant with a production mutant.
- Godot editor, main scene, English and Kiswahili flows, touch and mouse input, layout and aspect ratios, save/load and Android export checks (not affected by this change).
- Release mode (`-- --release`); it is a placeholder (task 6.8).
- Gate 2 remains open while the puzzle bank is incomplete.
