# Task 5.4 evidence (Property 3: Validator accepts exactly the valid puzzles)
Godot: C:\Users\Admin\Downloads\Compressed\godot\godot.exe (v4.8.stable). Each command ran via Start-Process -PassThru -NoNewWindow with redirected stdout/stderr, handle read before WaitForExit, 120 s timeout. No godot process remained afterwards (checked, 0 processes).

Acceptance criteria (design.md Property 3, as read): "For any generated puzzle, `validate_puzzle` returns no errors if and only if the puzzle has exactly the eight keys with the right types, `terms` is well formed, `rule` passes the Rule_Spec check and its next term equals `a`, `o` has four distinct integers and contains `a` once, `d` is an integer inside the level's band, both hints are non-empty strings, and `q` equals `format_question(terms)`. Each generated single mutation (remove or add a key, malform `terms`, duplicate an option, remove the answer from `o`, move `d` out of band, empty a hint, change `q`) is rejected with the matching error code." Validates: Requirements 3.1, 3.2, 3.3, 3.11, 3.12, 3.13. Binding decisions (tasks.md Notes): non-string/empty/whitespace hint = BAD_HINT only; answer absent or repeated in `o` = ANSWER_NOT_IN_OPTIONS and a repeated answer also BAD_OPTIONS; non-Array terms = MALFORMED_TERMS only; non-Dictionary rule = WRONG_TYPE; arithmetic skipped for invalid types.

## Note on the aborted previous run
An earlier run of this task was aborted mid-way. On resume I found tests/run_tests.gd (36907 bytes, 3:07 PM) already containing a complete `test_property_3_validator()` (registered after Property 2) and its helpers (`P3_*` constants, `_p3_ref_next`, `_p3_pick_param`, `_p3_try_build`, `_p3_make_puzzle`, `_p3_codes`, `_p3_format_issues`, `_p3_validate`, `_p3_case`, `_p3_case_problem`, `_p3_mutations`). No tests/logs/task-5.4-evidence.md existed. A pre-5.4 backup at %TEMP%\t54\run_tests.gd.bak (13043 bytes, 2:56 PM, outside the project) was verified as trustworthy: `git diff --no-index` against it shows only two hunks, one added registration line (line 71) and one added block of 492 lines (after the Property 2 test, lines 290 to 781), with 0 lines removed. The 5.3 baseline therefore matches (PASS 16, FAIL 0, SKIP 11).
I reviewed the existing Property 3 code against the required list (reference generator for all ten rule ids that does not call production `compute_next_term`, `check_terms_follow_rule` or `rubric_rating`; q built in the test and compared with `format_question`; parameters in [minimum, MAX_PARAM]; 4 to 8 terms; all levels; d inside band with exact edges valid; one positive check per rule id; twelve mutation families with exact expected code sets; deep copies with originals asserted unchanged; read-only and deterministic check; aggregate checks; failure details with seed, mutation and observed codes). Nothing was missing, so I made NO edit to tests/run_tests.gd in this run. The only file I created is this evidence file.

## What the test checks
- Reference tables (bands and parameter minimums) are test-local copies, checked equal to `RATING_BANDS` and `RULES` (2 checks).
- Positive direction: per rule id, ITERATIONS (100) seeded puzzles at random levels. Each must give no errors with its level and with level "" (10 checks). Plus a check that the test-built q equals `format_question(terms)` and a coverage check (4 to 8 terms, all five levels, minimum and MAX_PARAM parameters all seen).
- Only-if direction: 100 seeded base puzzles (rule id rotates through all ten). Each yields 84 single-mutation cases (8400 total, 10400 validate_puzzle calls, each call run twice) in 12 families, one aggregate check per family, each with at least 100 cases: missing key, unknown key, wrong type, terms not an Array (MALFORMED_TERMS only), terms malformed, options shape, answer in options, rating band (min-1, max+1, and edges valid), level argument (UNKNOWN_LEVEL, "" skips band), hints (BAD_HINT only), q text (Q_MISMATCH), answer mismatch (ANSWER_MISMATCH).
- Mutations are applied on deep copies and the originals are asserted unchanged. validate_puzzle is asserted read-only and deterministic.

## (a) godot.exe --path c:\Development\AfriMind --headless --script res://tests/run_tests.gd
exit code: 0
stderr: (empty, 0 bytes)
stdout:
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org

AfriMind tests. seed=20261216 iterations=100 release=false
PASS runner loads PuzzleBank and RoundBuilder
SKIP Property 1 real bank beginner: bank has 5 puzzles, needs TOTAL_QUESTIONS (task 6)
SKIP Property 1 real bank easy: bank has 2 puzzles, needs TOTAL_QUESTIONS (task 6)
SKIP Property 1 real bank intermediate: bank has 2 puzzles, needs TOTAL_QUESTIONS (task 6)
SKIP Property 1 real bank advanced: bank has 0 puzzles, needs TOTAL_QUESTIONS (task 6)
SKIP Property 1 real bank expert: bank has 1 puzzles, needs TOTAL_QUESTIONS (task 6)
PASS Property 1 synthetic pool beginner
PASS Property 1 synthetic pool easy
PASS Property 1 synthetic pool intermediate
PASS Property 1 synthetic pool advanced
PASS Property 1 synthetic pool expert
SKIP Property 2 real bank beginner: bank has 5 puzzles, needs TOTAL_QUESTIONS (task 6)
SKIP Property 2 real bank easy: bank has 2 puzzles, needs TOTAL_QUESTIONS (task 6)
SKIP Property 2 real bank intermediate: bank has 2 puzzles, needs TOTAL_QUESTIONS (task 6)
SKIP Property 2 real bank advanced: bank has 0 puzzles, needs TOTAL_QUESTIONS (task 6)
SKIP Property 2 real bank expert: bank has 1 puzzles, needs TOTAL_QUESTIONS (task 6)
PASS Property 2 synthetic pool beginner
PASS Property 2 synthetic pool beginner is not vacuous (sort had work, ties present)
PASS Property 2 synthetic pool easy
PASS Property 2 synthetic pool easy is not vacuous (sort had work, ties present)
PASS Property 2 synthetic pool intermediate
PASS Property 2 synthetic pool intermediate is not vacuous (sort had work, ties present)
PASS Property 2 synthetic pool advanced
PASS Property 2 synthetic pool advanced is not vacuous (sort had work, ties present)
PASS Property 2 synthetic pool expert
PASS Property 2 synthetic pool expert is not vacuous (sort had work, ties present)
PASS Property 3 reference bands equal RATING_BANDS
PASS Property 3 reference parameter minimums equal RULES
PASS Property 3 valid puzzles accepted: add
PASS Property 3 valid puzzles accepted: sub
PASS Property 3 valid puzzles accepted: mul
PASS Property 3 valid puzzles accepted: div
PASS Property 3 valid puzzles accepted: square
PASS Property 3 valid puzzles accepted: cube
PASS Property 3 valid puzzles accepted: fibonacci
PASS Property 3 valid puzzles accepted: growing_add
PASS Property 3 valid puzzles accepted: mul_add
PASS Property 3 valid puzzles accepted: alt_add
PASS Property 3 test-built q equals format_question(terms)
PASS Property 3 generator coverage (4 to 8 terms, all levels, min and MAX_PARAM parameters)
PASS Property 3 mutation family: missing key
PASS Property 3 mutation family: unknown key
PASS Property 3 mutation family: wrong type
PASS Property 3 mutation family: terms not an Array
PASS Property 3 mutation family: terms malformed
PASS Property 3 mutation family: options shape
PASS Property 3 mutation family: answer in options
PASS Property 3 mutation family: rating band
PASS Property 3 mutation family: level argument
PASS Property 3 mutation family: hints
PASS Property 3 mutation family: q text
PASS Property 3 mutation family: answer mismatch
PASS Property 3 mutations were applied to copies (originals unchanged)
PASS Property 3 validate_puzzle is read-only and deterministic
Property 3: 8400 mutation cases, 10400 validate_puzzle calls (each call run twice)
SKIP release checks: not requested (use -- --release)
Summary: passed 44, failed 0, skipped 11

```
Counts: PASS 44, FAIL 0, SKIP 11. Baseline before 5.4 was PASS 16, FAIL 0, SKIP 11; Property 3 adds 28 PASS (2 reference, 10 rule ids, 1 q, 1 coverage, 12 families, 1 copies, 1 read-only) and 0 SKIP. Property 1 and 2 lines are identical to the task 5.3 run (all 10 real-bank checks still SKIP because the bank is under-filled, so they are NOT verified against the shipped bank).

## (b) godot.exe --path c:\Development\AfriMind --headless --quit
exit code: 0
stdout: Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
stderr: (empty)

## (c) Mutation checks of the test
Scratch project copies in %TEMP%\t54s\M1..M4 (project.godot, scripts/*.gd, tests/run_tests.gd copied, then scratch scripts/puzzle_bank.gd mutated). Outside the project. The real project run above passes.
- M1, validator ignores Q_MISMATCH (`if shown != expected:` -> `if false:`): exit code 1, stderr empty, PASS 43, FAIL 1. Detected by "Property 3 mutation family: q text" ("q: append a character: expected [Q_MISMATCH], got []").
- M2, validator misses a duplicated option (`has_duplicate = true` -> `false`): exit code 1, stderr empty, PASS 42, FAIL 2. Detected by "options shape" and "answer in options" (repeated answer lost BAD_OPTIONS).
- M3, validator rejects a valid band edge (`rating > band[1]` -> `>=`): exit code 1, stderr empty, PASS 23, FAIL 21. Detected by every positive rule-id check, the rating-band family and others.
- M4, validator also reports WRONG_TYPE for non-Array terms (extra error appended next to the MALFORMED_TERMS error in validate_puzzle): exit code 1, stderr empty, PASS 43, FAIL 1. Detected by "terms not an Array" (got [MALFORMED_TERMS, WRONG_TYPE]). My first M4 attempt patched the wrong occurrence (`_check_terms_shape`) and produced a parse error; it was discarded and redone on the correct line.
All four mutations were detected. Production code was not changed.

## Review
- Diff vs pre-5.4 backup: 1 line added at the registration list (`test_property_3_validator()` after Property 2) and one contiguous block added after `test_property_2_round_ordering()`. 0 lines removed, no whitespace or format changes elsewhere. Property 1 and 2 code unchanged.
- File checks: UTF-8, no BOM, LF only, no tabs, no non-ASCII characters, four-space indentation.
- Spec/validator discrepancies: none found. The real validator matches the Property 3 text and the binding decisions.
- git status --short:
  M .kiro/specs/number-challenge-difficulty-system/tasks.md (orchestrator)
  M .kiro/specs/number-challenge-difficulty-system/tasks.meta.json (orchestrator)
  M project.godot (already modified before this task, not touched by it)
  M scripts/puzzle_bank.gd (already modified before this task, not touched by it)
  ?? tests/ (run_tests.gd, logs/)
- Nothing was staged (`git diff --cached --stat` empty) or committed.
- No scratch or backup files inside the project. Scratch dirs are in %TEMP% only. tasks.md was not updated. Gate 2 is not claimed.