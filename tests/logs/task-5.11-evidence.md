# Task 5.11 evidence: Property 11 (read-only behavior)

Spec: `.kiro/specs/number-challenge-difficulty-system`, task 5.11, Requirements 3.15.
Changed file: `tests/run_tests.gd` (444 lines added, 0 removed). No production script, `project.godot`, `main.tscn` or puzzle content changed.

## Property 11 wording (design.md, lines 522-527)

> *For any* generated puzzle or bank, valid or invalid, the text produced by `var_to_str` for the argument is identical before and after calls to `validate_puzzle`, `validate_bank`, `compute_next_term`, `check_terms_follow_rule`, `lint_hints`, `rubric_rating` and `format_question`. Calling a function twice on the same input returns equal results. `BANK` compared before and after a full run is identical, and a puzzle with a defect (an unsorted `o`, a `float` parameter, a missing key) is reported and left unchanged.

All seven named functions exist in `scripts/puzzle_bank.gd`. No spec ambiguity found.

## What the test does

`test_property_11_read_only()` is registered after Property 10 in `_run_all_tests()`. Constants: `P11_FUNCTIONS`, `P11_BANK_ITERATIONS` (50), `P11_BANK_PER_LEVEL` (3), `P11_MUTATIONS_PER_PUZZLE` (3).

- Snapshots: before each call, `var_to_str(arg)` plus an independent `duplicate(true)` deep copy. After each call, the argument is compared by text and by `_p11_same`, a recursive comparison that also checks Variant types (so `2` differs from `2.0`) and dictionary key order (because `var_to_str` sorts keys).
- Each function is called twice on the same arguments. The arguments are checked after call 1 and after call 2, and the two results must be equal by text and by recursive comparison.
- After the two calls, the returned value (and every array and dictionary nested in it) is edited with a sentinel. An argument that changes at that point shows the result shared storage with the argument.
- Inputs, using the existing generators:
  - 1000 valid puzzles from `_p10_make_puzzle` (edge values) and 1000 from `_p3_make_puzzle`, 100 per rule id, with random level and seeded RNG (`rng`, seed 20261216).
  - 3 random mutations per puzzle from `_p3_mutations` (3000 invalid or valid-edge cases across all 12 mutation families), so malformed `terms`, wrong types, bad options, missing and unknown keys, bad hints and bad `q` are covered.
  - 450 bank variants (50 banks x 9): valid, too few puzzles, duplicate terms, one invalid puzzle, missing level, unknown level key, level that is not an Array, puzzle that is not a Dictionary, empty bank.
  - 110 defect cases: unsorted `o` with a repeated option (`BAD_OPTIONS`) and unsorted `o` without the answer (`ANSWER_NOT_IN_OPTIONS`) for all 10 rules (20 cases); a `float` parameter for every parameter of every rule (10 cases, `NON_INTEGER_PARAM`, `compute_next_term` and `check_terms_follow_rule` report it, `rubric_rating` returns -1, the value is still a `float` afterwards); each of the 8 keys removed for all 10 rules (80 cases, `MISSING_KEY`, key not filled in).
  - Shipped `PuzzleBank.BANK` constant data passed directly (no copy) to all functions, `validate_bank(BANK, 15)`, `validate_bank(BANK, 1)` and `validate_bank()` with default arguments.
- `BANK` snapshot taken at the start of the test and compared (text and deep copy) after everything above.
- Harness self-check: the comparison must detect an in-place sort, an erased key, an append, a normalized float, a nested change, a reordered key and a change inside a nested array. This proves the snapshot code is not vacuous.
- Classification checks: every generated valid puzzle is accepted by `validate_puzzle` and every mutated puzzle matches its expected valid or invalid status, so the "valid and invalid" coverage counts are real. Coverage check: 4 to 8 terms, all five levels, all ten rules, all twelve mutation families.

Production calls: 31,172 (each run twice). Property 11 adds 17 PASS lines.

## Commands (project root `c:\Users\ProH\Desktop\Projects\AfriMind`)

Godot: `C:\Users\ProH\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe`

Runner (stdout and stderr captured to separate files, numeric exit code taken from the process):

```
Godot_v4.8-stable_win64_console.exe --path . --headless --script res://tests/run_tests.gd
```

Load check:

```
Godot_v4.8-stable_win64_console.exe --path . --headless --quit
```

## Results

| Run | Exit | PASS | FAIL | SKIP | Elapsed | stderr |
|---|---|---|---|---|---|---|
| Baseline before the change (Properties 1-8, 10) | 0 | 139 | 0 | 11 | 70.5 s | 0 bytes |
| First run with Property 11 | 1 | 155 | 1 | 11 | 73.4 s | 0 bytes |
| Second run (after fix) | 0 | 156 | 0 | 11 | 73.0 s | 0 bytes |
| Third run | 0 | 156 | 0 | 11 | 46.6 s | 0 bytes |
| Final clean run, `git diff -- scripts` empty | 0 | 156 | 0 | 11 | 55.7 s | 0 bytes |
| `--headless --quit` | 0 | n/a | n/a | n/a | n/a | 0 bytes, stdout is only the Godot banner |

The first run's single failure was my harness self-check: it expected `var_to_str` to notice a reordered dictionary key, but `var_to_str` sorts keys (confirmed with a probe script outside the project). I added a key-order comparison to `_p11_same` and the self-check passed. Later runs also include the deeper result-edit check (`_p11_edit_result`).

Runtime: the runner takes 46.6 to 73.4 s across runs. The baseline was 70.5 s, so Property 11 adds roughly 2.5 s or less, and run-to-run variation on this machine is larger than that. The elapsed time includes Godot start-up.

SKIP lines (11, skips are not passes): 5 for Property 1 and 5 for Property 2 "real bank <level>: bank has N puzzles, needs TOTAL_QUESTIONS (task 6)", and 1 "release checks: not requested (use -- --release)". These existed before this task.

Properties 1-8 and 10 still pass (138 PASS lines plus the runner self-check = 139, as in the baseline).

## Mutation and fault injection

Each mutation was applied to `scripts/puzzle_bank.gd` by inserting lines at the start of the named function (a `static var _p11_calls` counter line before the signature for the call-count mutations), after checking that the file hash changed. The runner was run once per mutation, one at a time, and the file was restored from the original bytes after each run (`restored=True` for all 15, final hash `F097F6275B000A2581B570B89BBAB7F89A98A414C54E74CBE7AB25D92D019028`, `git diff -- scripts` empty). Script: temporary files outside the project (removed from the project, kept in `%TEMP%`).

| ID | Function | Fault | Applied | Exit | PASS/FAIL | Property 11 checks that failed |
|---|---|---|---|---|---|---|
| M01 | validate_puzzle | sort `o` in place | yes | 1 | 137/19 | 6 (validate_puzzle, validate_bank, whole-puzzle, 3 defect checks) |
| M02 | validate_puzzle | call-count-dependent result (every 2nd call returns `[]`) | yes | 1 | 107/49 | 7 |
| M03 | validate_puzzle | fill in a missing key (`hint`) | yes | 1 | 151/5 | 3 |
| M04 | validate_bank | append to a list in the bank argument | yes | 1 | 147/9 | 2 (validate_bank, bank variants) |
| M05 | validate_bank | write to `BANK` (shared constant) | yes | 0 | 156/0 | 0, **not killed** |
| M06 | compute_next_term | append to `terms` | yes | 1 | 65/91 | 9 |
| M07 | compute_next_term | result holds a reference to the `terms` argument | yes | 1 | 154/2 | 2 (only Property 11 failed) |
| M08 | check_terms_follow_rule | normalize a float parameter in place | yes | 1 | 145/11 | 3 |
| M09 | check_terms_follow_rule | non-deterministic result (`randi`) | yes | 1 | 121/35 | 2 |
| M10 | lint_hints | erase a key from the puzzle | yes | 1 | 150/6 | 6 |
| M11 | lint_hints | write to a string value in the puzzle | yes | 1 | 151/5 | 5 |
| M12 | rubric_rating | sort `terms` in place | yes | 1 | 150/6 | 6 |
| M13 | rubric_rating | call-count-dependent result | yes | 1 | 155/1 | 1 (only Property 11 failed) |
| M14 | format_question | write to `terms` | yes | 1 | 77/79 | 9 |
| M15 | format_question | call-count-dependent result | yes | 1 | 123/33 | 4 |

Not killed: M05. Godot enforces read-only on a `const` array or dictionary. The injected `BANK[LEVELS[0]].append({})` is rejected by the engine with `ERROR: Array is in read-only state. at: push_back (core/variant/array.cpp:281)` (626,414 bytes on stderr), so `BANK` is not changed and the test cannot observe a difference. The test cannot see engine error output. The BANK before/after check is still in place for any fault that does change `BANK`, but no such fault can be made through a constant in Godot 4.8. Other shared-state faults (the static counters in M02, M13, M15) were killed. M01 also produced 46,260 bytes of the same read-only error on stderr, because the shipped constant puzzles were passed directly.

M07 and M13 were killed only by Property 11, which shows it adds coverage beyond the existing Properties 3, 4 and 10.

## Not run

- Manual game play, English and Kiswahili checks, touch and layout checks, Android export: not run. This task changed only the test runner.
- `-- --release` mode: not run (placeholder, task 6.8).

## Review

- Only `tests/run_tests.gd` (modified) and this file (new) changed in this task. Other entries in `git status` (`tasks.md`, `tasks.meta.json`, earlier evidence files) were already present before this task.
- `tests/run_tests.gd`: CRLF only (2674 lines, 0 bare LF), no BOM, 0 tabs, 0 trailing whitespace, no indentation that is not a multiple of four, all ASCII, two blank lines between top-level functions.
- Nothing was staged or committed. No temporary files in the project.
