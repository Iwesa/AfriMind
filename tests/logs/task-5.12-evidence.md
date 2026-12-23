# Task 5.12 evidence: Property 12 (lint and validation separation)
Spec: `.kiro/specs/number-challenge-difficulty-system`, task 5.12, Requirements 3.16 and 13.1.
Changed file: `tests/run_tests.gd` (666 lines added, 0 removed, compared with the working copy before this task). No production script, `project.godot`, `main.tscn`, puzzle content, hint, rule or rubric constant changed. `tasks.md` checkboxes were not touched.
## Property 12 wording (design.md, lines 528-531)
> *For any* generated puzzle, every `code` returned by `validate_puzzle` and `validate_bank` does not start with `HINT_`, and every `code` returned by `lint_hints` starts with `HINT_`. A puzzle with a hint that contains the answer and valid math has no validation error and one or more lint warnings. A puzzle with a wrong answer and clean hints has a validation error and no lint warning.
Requirements 3.16 and 13.1 agree with it (lint warnings never appear in `validate_*`, validation errors never appear in `lint_hints`, lint codes are `HINT_CONTAINS_ANSWER` and `HINT_MISSING_PARAM`). No spec ambiguity found. `lint_hints` has exactly two rules, one per code, applied to both `hint` and `hint_sw`.
## What the test does
`test_property_12_lint_validation_separation()` is registered after Property 11. Helpers are prefixed `_p12_`; constants `P12_*`.
- Expected validation results are literal code lists. Expected lint results are computed from the integers the test wrote into each hint, the puzzle's `a` and its integer rule parameters. The test never scans hint text and never calls production code to build an expectation. Hint text is built from templates (number at the start, middle or end of the sentence, negative answers included).
- Literal examples (10) on the shipped-style puzzle `3, 6, 12, 24, ?` (answer 48, `mul` by 2) and a `square` puzzle: clean, answer in `hint`, answer in `hint_sw`, parameter missing in both hints, answer shown with parameter missing, wrong answer with clean hints, wrong answer with a hint that states it, empty `hint` with `hint_sw` stating the answer, parameterless rule clean and with the answer shown. Exact codes and fields are asserted.
- 1,000 generated base puzzles (100 per rule id, seeded `rng`, all levels). Each yields 17 to 18 cases: clean; answer in both hints, in `hint` only, in `hint_sw` only; parameters missing in both, one missing, missing in `hint_sw` only; answer plus missing parameters; float parameter; wrong answer with clean hints (options fixed, and options unchanged); wrong answer with hints that state it or state the computed answer; empty `hint` or non-string `hint_sw` with the other hint stating the answer; `q` mismatch and rating out of band with hints stating the answer. Every 2nd base puzzle also gets 4 random mutations from `_p3_mutations` (clean or answer-stating hints, all families except hint replacement). Total 18,700 puzzle cases, 74,800 production calls (each function twice per case).
- Per case: exact validation code set, exact sorted `field:code` lint list, every validation code in the literal list of 21 codes and none starting with `HINT_`, every lint code one of the two `HINT_` codes (and none a validation code), the five keys on every entry, lint entries with `level` "" and `index` -1, puzzle unchanged (`var_to_str` before and after), two calls equal.
- Independence per case: replacing only hint text (clean, answer-stating, mixed) must give an identical `validate_puzzle` result; replacing `terms`, `o`, `q`, `d` and adding an extra key must give an identical `lint_hints` result.
- Outcome coverage: counts for neither (1,977), lint only (6,173), validation only (4,713), both (5,837). Each lint code appears for `hint` and `hint_sw` under every rule id (`HINT_MISSING_PARAM` for every rule that has parameters).
- Banks: 30 iterations x 5 scenarios (clean, answer-stating hints with valid math, wrong answer with clean hints, wrong answer with answer-stating hints, too few puzzles) with exact `[code, level, index]` lists from `validate_bank`; plus the 9 existing `_p11_bank_variants` (valid, too few, duplicate terms, invalid puzzle, missing level, unknown level key, level not an Array, puzzle not a Dictionary, empty bank), each rewritten with clean and with answer-stating hints. `validate_bank` must give the same result for both, no `HINT_` code, bank unchanged, two calls equal, and per-puzzle lint equal to the computed expectation (4,831 bank puzzles with warnings, 4,241 without).
- Shipped `BANK`: output code sets and prefixes only (10 puzzles). The count of shipped warnings is not asserted (that belongs to the Gate 2 shipped-bank test).
Property 12 adds 44 PASS lines.
## Commands (project root `c:\Users\ProH\Desktop\Projects\AfriMind`)
Godot: `C:\Users\ProH\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe`
Run through `Start-Process -RedirectStandardOutput/-RedirectStandardError -Wait -PassThru` (stdout and stderr in separate files, numeric exit code from the process):
```
Godot_v4.8-stable_win64_console.exe --path . --headless --script res://tests/run_tests.gd
Godot_v4.8-stable_win64_console.exe --path . --headless --quit
```
## Results
| Run | Exit | PASS | FAIL | SKIP | Elapsed | stderr |
|---|---|---|---|---|---|---|
| First run with Property 12 | 0 | 200 | 0 | 11 | 98.4 s | 0 bytes |
| Run with temporary timing line | 0 | 200 | 0 | 11 | 103.4 s | 0 bytes |
| Run after moving mutation generation to every 2nd base puzzle (4 picks) | 0 | 200 | 0 | 11 | 109.1 s | 0 bytes |
| Final clean run, `git diff -- scripts` empty, timing line removed | 0 | 200 | 0 | 11 | 61.5 s | 0 bytes |
| `--headless --quit` | 0 | n/a | n/a | n/a | 2.1 s | 0 bytes, stdout is only the Godot banner |
Runtime: Property 12 itself took 25.8 s and 39.6 s in the two timed runs (a temporary `Time.get_ticks_msec()` line, removed afterwards). Total runner time on this machine varied from 46 s to 109 s between runs with no code change in the rest of the runner, so the variation is load on the machine, not the test. The final run took 61.5 s. The mutation runs below took 47 to 95 s each.
The first run passed without any fix. Because a first-time pass proves nothing by itself, the mutation checks below were run.
Properties 1-8, 10 and 11 still pass: 155 PASS lines plus the runner self-check = 156, the same as the Property 11 evidence. 156 + 44 = 200.
SKIP lines (11, skips are not passes), unchanged from before: 5 for Property 1 and 5 for Property 2 "real bank <level>: bank has N puzzles, needs TOTAL_QUESTIONS (task 6)", and 1 "release checks: not requested (use -- --release)".
## Mutation and fault injection
Each mutation was applied to `scripts/puzzle_bank.gd` by replacing one anchor string (checked to occur exactly once) in the original text, after checking that the file hash changed (`applied=True` for all 24). The full runner was run once per mutation, one at a time (sequential, no overlapping jobs). The file was restored from the original bytes after each run (`restored=True` for all 24). Final hash `F097F6275B000A2581B570B89BBAB7F89A98A414C54E74CBE7AB25D92D019028`, `git diff -- scripts` empty before the final clean run. The script and its raw results live outside the project in `%TEMP%\p12work`.
Result: all 24 mutations were killed by Property 12 (at least one `FAIL Property 12 ...` line each). "Other FAIL" counts failures from earlier properties.
| ID | Fault | Exit | PASS/FAIL | P12 FAIL | Other FAIL |
|---|---|---|---|---|---|
| M01 | `validate_puzzle` emits `HINT_CONTAINS_ANSWER` when lint has findings | 1 | 110/90 | 29 | 61 |
| M02 | `validate_puzzle` turns lint findings into `BAD_HINT` | 1 | 114/86 | 25 | 61 |
| M03 | `validate_bank` emits `HINT_CONTAINS_ANSWER` for puzzles with lint findings | 1 | 181/19 | 12 | 7 |
| M04 | lint code renamed `CONTAINS_ANSWER` (non-`HINT_`) | 1 | 175/25 | 25 | 0 |
| M05 | lint code renamed `MISSING_PARAM` (a validation code) | 1 | 192/8 | 8 | 0 |
| M06 | lint disabled (always `[]`) | 1 | 172/28 | 28 | 0 |
| M07 | lint returns `validate_puzzle` errors | 1 | 164/36 | 36 | 0 |
| M08 | lint adds a `BAD_HINT` validation error when validation finds errors | 1 | 184/16 | 16 | 0 |
| M09 | any validation error suppresses lint (wrong answer suppresses lint) | 1 | 191/9 | 9 | 0 |
| M10 | lint findings suppress validation (`validate_puzzle` returns `[]`) | 1 | 137/63 | 12 | 51 |
| M11 | answer-containing hint not detected | 1 | 175/25 | 25 | 0 |
| M12 | `HINT_MISSING_PARAM` check removed | 1 | 194/6 | 6 | 0 |
| M13 | `hint_sw` not linted | 1 | 176/24 | 24 | 0 |
| M14 | `hint` not linted | 1 | 176/24 | 24 | 0 |
| M15 | lint no longer checks parameter `m` | 1 | 196/4 | 4 | 0 |
| M16 | lint no longer checks parameter `n` | 1 | 194/6 | 6 | 0 |
| M17 | `HINT_CONTAINS_ANSWER` always reports field `hint` | 1 | 178/22 | 22 | 0 |
| M18 | lint warning has a non-empty `level` | 1 | 198/2 | 2 | 0 |
| M19 | `ANSWER_MISMATCH` renamed `HINT_ANSWER_MISMATCH` | 1 | 158/42 | 11 | 31 |
| M20 | lint warnings suppress the `ANSWER_MISMATCH` error | 1 | 168/32 | 5 | 27 |
| M21 | wrong answer suppresses `HINT_CONTAINS_ANSWER` only | 1 | 191/9 | 9 | 0 |
| M22 | `validate_bank` returns `[]` when a puzzle has lint findings | 1 | 187/13 | 9 | 4 |
| M23 | lint adds `HINT_CONTAINS_ANSWER` for a wrong-answer puzzle | 1 | 185/15 | 15 | 0 |
| M24 | lint reads the answer from `terms[0]` instead of `a` | 1 | 167/33 | 33 | 0 |
Not killed: none. M24 also wrote script errors to stderr (14,800 bytes, `Nonexistent 'int' constructor` from the mutated line, on puzzles where `terms[0]` is not an int). That is a side effect of the injected fault and the run still reached the summary. Every other mutation run had 0 bytes of stderr and reached the summary line.
## Observations (not changed, reported only)
- `lint_hints` skips a hint only when it is not a String or is exactly `""`. A whitespace-only hint such as `"   "` is `BAD_HINT` in `validate_puzzle` but is still scanned by `lint_hints` and gets `HINT_MISSING_PARAM` for rules with parameters. The spec says an empty or non-string hint is left to validation. Whitespace-only is not stated either way, so Property 12 does not assert it and the generators use `""`, `5`, `null`, `2.5` and `true` for bad hints. This may deserve an example in task 5.13.
- The shipped bank's lint warning count is not asserted in this task (Requirement 13.2 and Gate 2 cover it).
- Test-runner issue seen, not fixed: none.
## Format checks
`tests/run_tests.gd`: UTF-8 without BOM (the first three bytes are `ext`), CRLF everywhere (0 bare LF), 0 tabs, 0 lines with trailing whitespace, four-space indentation, two blank lines between top-level functions, file ends with one CRLF. `git diff --no-index` against the pre-task copy shows 666 insertions and 0 deletions in two hunks (the registration line and the Property 12 block before `_run_release_checks`).
## Not run
Manual gameplay regression, Android export and device checks do not apply to this test-only task and were not run.
