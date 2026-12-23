# Task 5.6 Evidence: Property test for scoring

## Property 5 (design.md, verbatim)

> *For any* puzzle, any score and any chosen option, `score_after` returns `score + 1` when the chosen option equals `a` and returns `score` otherwise.
>
> **Validates: Requirements 5.1**

Requirement 5.1: WHEN the player selects a correct answer, THE AfriMind SHALL increase the score by 1 and show positive feedback. (This test covers the score part only. Feedback is UI and is not covered here.)

## Implementation

File: `tests/run_tests.gd` (test code only, no production changes).

- `_p5_expected_score(score, answer, chosen)`: an independent reference that does not call production code.
- `_p5_chosen_values(puzzle)`: each option in `o`, plus `a`, `a+1`, `a-1`, `-a`, `0`, `-1`, `1000000` and `-1000000`.
- `test_property_5_scoring()`, registered after Property 4 in `_run_all_tests()`:
  - The pool is every real bank puzzle (10 today) plus the five synthetic pools from `_make_synthetic_pool` (75 puzzles).
  - Each of the `ITERATIONS` (100) iterations uses the shared seeded `rng` (`TEST_SEED` 20261216). It picks a puzzle and tries 7 scores: 0, 1, `TOTAL_QUESTIONS - 1`, `TOTAL_QUESTIONS`, 1000000000, one random value in [0, `TOTAL_QUESTIONS`] and one random value in [0, 1000000]. Each score is paired with every chosen value.
  - Each call checks that the result equals the reference. It also checks that a second call gives the same result, that the puzzle is not modified, and that `is_correct` agrees with `chosen == a`.
  - A coverage check requires correct and wrong choices and at least one real puzzle.
  - Fixed examples: a correct choice adds 1, a wrong option keeps the score, a score of 0 with wrong and correct choices, and a choice outside the options.
  - The documented fallback is also checked: a missing, String, float, null or bool `a` never scores.

## Commands and results

Godot: `C:\Users\ProH\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe` (v4.8.stable.official.6b1d9928d).

1. `<godot> --path . --headless --script res://tests/run_tests.gd`. stdout and stderr went to separate files through `cmd /c`.
   - Exit code: 0. stderr: 0 bytes.
   - `Summary: passed 60, failed 0, skipped 11`.
   - PASS lines: 60. FAIL lines: 0. SKIP lines: 11. Skips are not counted as passes.
   - Property 5 lines: 8 PASS. The run reported `Property 5: 8400 calls (1400 correct, 7000 wrong), 10 real puzzles in the pool`.
   - Properties 1 to 4: 51 PASS lines and 0 FAIL lines.
   - The 11 skips: Property 1 and Property 2 real-bank checks for all five levels (the bank is still incomplete, task 6), plus `release checks` (not requested).
2. `<godot> --path . --headless --quit`: exit code 0, stderr 0 bytes, stdout shows only the engine banner.

## Mutation (fault-injection) checks

Each mutation was applied temporarily to `scripts/round_builder.gd` by a script outside the project (`%TEMP%\p5_mut.ps1`). The script ran the full suite and then restored the original bytes in a `finally` block. After the run, `git diff -- scripts` was empty.

| Mutant | Change | Exit | Property 5 FAIL lines | Result |
|---|---|---|---|---|
| M1 | correct adds 2 | 1 | 3 | killed |
| M2 | always adds 1 | 1 | 6 | killed |
| M3 | never adds | 1 | 3 | killed |
| M4 | wrong subtracts 1 | 1 | 6 | killed |
| M5 | correct returns 1 (resets) | 1 | 2 | killed |
| M6 | `is_correct` uses `>=` | 1 | 4 | killed |
| M7 | `is_correct` accepts a non-int `a` | 1 | 1 | killed (stderr: `Invalid operands 'String' and 'int'`) |

Every FAIL line under every mutant came from Property 5.

Note: the first mutation attempt did not run correctly. For M1 to M5 it reported "pattern not found", and for M6 and M7 the output file was locked, so those results were discarded. During that attempt a cut-off command left one mutation in `scripts/round_builder.gd`. It was restored with `git checkout -- scripts/round_builder.gd`; the file had no uncommitted changes before the task. The table above comes from the clean rerun.

## Not run

- Main scene gameplay, both languages, touch and layout checks. No UI changed, and this task only adds tests.
- Property 1 and Property 2 real-bank checks. They are skipped until the puzzle bank is complete, so Gate 2 stays open.
