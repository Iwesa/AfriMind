# Task 5.8 evidence: Property 7, round start resets state

Spec: `.kiro/specs/number-challenge-difficulty-system/design.md`, Property 7. Validates Requirements 6.6.

Wording: "For any previous values of `question_index`, `score` and `answered`, and any level, the state returned by `RoundBuilder.new_round_state()` has `question_index = 0`, `score = 0` and `answered = false`, and `_start_round` assigns these values to the script variables." The design notes say that `_start_round` applying the values is checked by the manual regression run (task 10), not by this test.

## Change

- `tests/run_tests.gd` only: added `_p7_state_error`, `test_property_7_round_state_reset`, and its registration after Property 6.
- No production code changed (`git diff -- scripts` is empty).
- Expected values are literals from the spec: exactly the keys `question_index`, `score`, `answered`, with `int 0`, `int 0`, `bool false`. Types are checked as well as values.
- `new_round_state()` takes no arguments, so "previous values" and "any level" are covered by changing an earlier returned state to previous values (edge and random) and calling once per iteration (levels cycle through beginner..expert plus `""` and `"bogus"`). The level does not reach the function; this is stated in the test comment.
- Also checked: repeatability, two calls give different Dictionary objects (`is_same`), mutation of one state (change values, add key, erase key, clear, merge) does not affect an earlier or later state, the state is not read-only.

## Commands

Godot: `C:\Users\ProH\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe`

```text
godot --path . --headless --script res://tests/run_tests.gd
godot --path . --headless --quit
```

(each run with Start-Process, stdout and stderr redirected to separate files)

## Results

- Test runner: exit code 0, stderr empty. `Summary: passed 77, failed 0, skipped 11`. Counted lines: 77 PASS, 0 FAIL, 11 SKIP.
- Property 7: 9 PASS checks. The 11 SKIPs are the existing Property 1 and 2 real-bank checks (bank has fewer than TOTAL_QUESTIONS puzzles per level) and the release-checks placeholder. Skips are not passes.
- Project load (`--quit`): exit code 0, stderr empty, stdout only the engine banner.
- Properties 1 to 6 still pass (68 PASS before, 77 after, +9 from Property 7).

## Fault injection on `RoundBuilder.new_round_state()`

Each mutation was written to `scripts/round_builder.gd`, checked as applied (file text differed from the original), the runner was run, and the file was restored. All 14 were applied and all 14 were killed (exit code 1, only Property 7 checks failed).

| Mutation | Applied | Property 7 FAIL lines |
|---|---|---|
| M1 question_index = 1 | yes | 8 |
| M2 score = 1 | yes | 8 |
| M3 answered = true | yes | 8 |
| M4 missing answered | yes | 8 |
| M5 missing score | yes | 8 |
| M6 missing question_index | yes | 8 |
| M7 extra key `last_answer_correct` | yes | 8 |
| M8 score `0.0` (float) | yes | 8 |
| M9 answered `0` (int) | yes | 8 |
| M10 question_index `null` | yes | 8 |
| M11 shared static dictionary returned | yes | 8 |
| M12 state carried over from a previous call | yes | 7 |
| M13 shared `const` dictionary returned (read-only) | yes | 1 |
| M14 empty dictionary | yes | 8 |

Final `git diff -- scripts`: empty.

Note: a first mutation run was garbled by the tool and left an unrelated mutation in `scripts/round_builder.gd`. Its results were discarded, the file was restored with `git checkout -- scripts/round_builder.gd` (the file had no earlier uncommitted changes), and the full set was rerun. The table above is from the clean rerun.

## Not run

- Manual regression of `_start_round` (task 10, not yet written).
- Android or device checks (not applicable to this task).

## Existing issues noticed, not changed

- Before this task there was one blank line, not two, between `test_property_6_hint_language` and `_run_release_checks`. The new code now sits between them with two blank lines on each side.
