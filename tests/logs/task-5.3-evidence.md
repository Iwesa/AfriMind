# Task 5.3 evidence (Property 2: Round ordering)

Godot: C:\Users\Admin\Downloads\Compressed\godot\godot.exe (v4.8.stable). Each command ran via Start-Process -PassThru -NoNewWindow with redirected stdout/stderr, handle read before WaitForExit, 120 s timeout. No godot process remained afterwards (checked).

Acceptance criteria: Property 2: "For any Difficulty Level and any random seed, the `d` values of the puzzles returned by `build_round` are in non-decreasing order." Validates: Requirements 2.3.

Change: tests/run_tests.gd only (insertions only, nothing removed or reformatted). Added `test_property_2_round_ordering()` (registered after Property 1), `_non_decreasing_d_error(round: Array) -> String`, `_replay_shuffled_prefix(pool, count, seed_value)` and `_expected_terms_order(prefix)`. `_total_questions()` and `_make_synthetic_pool()` are reused. Pre-edit backup: %TEMP%\t53\run_tests.gd.bak (outside the project). File is UTF-8, LF only, no tabs, no non-ASCII, four-space indentation.

## What the test checks
- Part A (real bank, per level): if `PuzzleBank.count_puzzles(level) < TOTAL_QUESTIONS` it calls `skip(...)` only. Otherwise, for ITERATIONS seeds drawn from the runner rng, it calls `RoundBuilder.build_round(level, TOTAL_QUESTIONS, rng)`, asserts size == TOTAL_QUESTIONS and that `d` read in returned order is non-decreasing (no sort or copy). First failing seed is reported. One `check` per level. Runs as real checks once the bank has enough puzzles, with no edit.
- Part B (synthetic pool with ties in d, per level): ITERATIONS seeds, `RoundBuilder.select_round(pool, TOTAL_QUESTIONS, rng)`. Asserts exact count, non-decreasing `d` in returned order, and tie stability. Stability method chosen: independent replay of the same Fisher-Yates shuffle with an identical seed using only `rng.randi_range` (as documented in `select_round`), then the expected order is built by repeated minimum selection (no sort call, equal d keeps shuffled order) and compared with the returned `terms` sequence.
- Non-vacuous check (one extra `check` per level): at least one iteration's shuffled prefix (no sort) is NOT non-decreasing, and at least one returned round contains adjacent equal `d` (ties exercised).

## (a) godot.exe --path c:\Development\AfriMind --headless --script res://tests/run_tests.gd
exit code: 0
stdout:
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
SKIP release checks: not requested (use -- --release)
Summary: passed 16, failed 0, skipped 11
stderr: (empty, 0 bytes)
Counts: PASS 16, FAIL 0, SKIP 11. Property 1 lines are identical to the task 6.1 run (6 PASS/6 SKIP before; now plus 10 PASS and 5 SKIP for Property 2). All five Property 2 real-bank checks SKIP, so Property 2 is NOT verified against the shipped bank yet. Skipped is not passed.

## (b) godot.exe --path c:\Development\AfriMind --headless --quit
exit code: 0
stdout: Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
stderr: (empty)

## (c) Mutation checks (scratch copies of run_tests.gd in %TEMP%\t53, outside the project; run with --path c:\Development\AfriMind --headless --script <copy>)
- M0, helper on a deliberately unordered round: `_non_decreasing_d_error([d=1, d=3, d=2])` returned "d falls from 3 to 2 at position 2". On [1, 2, 2, 3] it returned "". Exit code 0 (the extra lines only printed).
- M1, sort removed (the shuffled prefix used as the round in Part B): exit code 1, 10 FAIL (ordering check, e.g. "seed 3850946459: d falls from 5 to 1 at position 1", plus the non-vacuous checks), PASS 6, SKIP 11.
- M2, replay seed changed by +1 (tie-stability check): exit code 1, 5 FAIL ("tie order differs from shuffled order ..."), PASS 11, SKIP 11.
The scratch copies were not part of the project. The production scripts were not changed. Part A has no mutation run because it is skipped (bank under-filled); it shares `_non_decreasing_d_error` with Part B.

## Review
- Diff vs backup (tests/ is untracked, so git diff is not available for it): 0 lines removed, additions only. Registration line added after `test_property_1_round_composition()`.
- git status --short at the end:
  M .kiro/specs/number-challenge-difficulty-system/tasks.md (orchestrator)
  M .kiro/specs/number-challenge-difficulty-system/tasks.meta.json (orchestrator)
  M project.godot (already modified before this task, not touched by it)
  M scripts/puzzle_bank.gd (already modified before this task, not touched by it)
  ?? tests/ (run_tests.gd, logs/)
- Nothing was staged or committed.
- No scratch or backup files remain inside the project.
