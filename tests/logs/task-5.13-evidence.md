# Task 5.13 evidence: validator example tests (`test_validator_cases`)

Requirements: 3.1, 3.2, 3.3, 3.5, 3.6, 3.8, 3.9, 3.10, 3.11, 3.12, 3.13, 3.14, 3.16.
Source of cases: the "Validator example tests" table in `.kiro/specs/number-challenge-difficulty-system/design.md` (about lines 593-624).

## Changes

- `tests/run_tests.gd` only (plus this file). `test_validator_cases()` is registered after `test_property_12_lint_validation_separation()` in `_run_all_tests()`. Helpers: `_vc_base`, `_vc_with`, `_vc_signature`, `_vc_bank_signature`, `_vc_make_bank`.
- No change to `scripts/`, `project.godot`, puzzle content, hints, rules or rubric constants.
- Expected values are literal lists of `"CODE field"` strings (bank cases: `"CODE level[index] field"`), written from the design.md table, not computed from production.

## Pre-checks

- No PowerShell or Godot process was running a mutate script (`Get-CimInstance Win32_Process` filtered on `mut|Godot|puzzle_bank`: none besides the editor shells). `git diff --stat -- scripts project.godot` was empty. `scripts/puzzle_bank.gd` SHA-256 `F097F627...2D019028`.

## Commands

Godot: `C:\Users\ProH\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe`

- Suite: `<godot> --path . --headless --script res://tests/run_tests.gd` (stdout and stderr redirected to separate files, run foreground via `Start-Process -Wait -PassThru`)
- Load check: `<godot> --path . --headless --quit`

| Run | Exit | PASS | FAIL | SKIP | stderr bytes | Time |
|---|---|---|---|---|---|---|
| Baseline, before changes | 0 | 200 | 0 | 11 | 0 | 114.7 s |
| After change (first run) | 0 | 254 | 0 | 11 | 0 | 82.0 s |
| Final clean run, after mutation checks | 0 | 254 | 0 | 11 | 0 | 98 s |
| `--headless --quit` | 0 | n/a | n/a | n/a | 0 | n/a |

New checks: 54 (40 table cases plus 14 extra checks). Skips are not counted as passes (the same 11 SKIP lines as the baseline). No `SCRIPT ERROR` or `Parse Error` text in stdout or stderr. The last check, "Validator cases all ran to the end without a script error", can only run if every earlier call returned.
Properties 1-8 and 10-12 still PASS: counts of PASS lines per property 1: 5, 2: 10, 3: 28, 4: 8, 5: 8, 6: 7, 7: 10, 8: 7, 10: 55, 11: 17, 12: 44.
Runtime of `test_validator_cases` was not timed on its own (it only does a few dozen small calls). Total suite time varied between runs: 114.7 s, 82.0 s, 98 s.

## Case-to-code table

Level is `easy` unless stated. Base: `3, 6, 12, 24, ?`, `a` 48, `o` [36, 42, 48, 54], rule `{"id": "mul", "n": 2}`, `d` 6.

| design.md row | Change | Asserted result (exact) |
|---|---|---|
| Valid puzzles | none | `[]` |
| Valid, one per rule id | add, sub, mul, div, square, cube, fibonacci, growing_add, mul_add, alt_add | `[]` each (10 cases) |
| Incorrect answer | `a`=50, option 50 | `ANSWER_MISMATCH a` |
| Answer not in options | `o` [36, 42, 50, 54] | `ANSWER_NOT_IN_OPTIONS o` |
| Duplicate options | `o` [36, 36, 48, 54] | `BAD_OPTIONS o` |
| Unknown rule id | `{"id": "cubic", "n": 2}` | `UNKNOWN_RULE rule.id` only (no ANSWER_MISMATCH) |
| Missing rule id | `{"n": 2}` | `UNKNOWN_RULE rule.id` |
| Missing parameter | `{"id": "mul"}` | `MISSING_PARAM rule.n` |
| Extra parameter | `{"id": "mul", "n": 2, "z": 1}` | `EXTRA_PARAM rule.z` |
| Extra parameter on square | `{"id": "square", "n": 1}` | `EXTRA_PARAM rule.n` |
| Non-integer, float | `n` 2.0 | `NON_INTEGER_PARAM rule.n` |
| Non-integer, string | `n` "2" | `NON_INTEGER_PARAM rule.n` |
| Non-integer, bool | `n` true | `NON_INTEGER_PARAM rule.n` |
| Parameter out of range | `n` 1 and `n` 5000 | `PARAM_OUT_OF_RANGE rule.n` (both) |
| Malformed terms, not an array | `"3, 6, 12, 24"` | `MALFORMED_TERMS terms` |
| Malformed terms, non-integer item | `[3, 6.0, 12, 24]`, `[3, "6", 12, 24]`, `[3, null, 12, 24]` | `MALFORMED_TERMS terms[1]` (each) |
| Malformed terms, too few / too many | 3 items; 9 items | `MALFORMED_TERMS terms` (each) |
| Malformed terms, out of range | item 2000000 | `MALFORMED_TERMS terms[3]` |
| Terms break the rule | `[3, 6, 13, 24]`, q matching | `TERMS_BREAK_RULE terms[2]`, `TERMS_BREAK_RULE terms[3]` |
| Terms break the rule, q unchanged | same terms, q not updated | the same two, plus `Q_MISMATCH q` |
| Inexact next term | `{"id": "div", "n": 5}` on `[64, 32, 16, 8]` | `TERMS_BREAK_RULE terms[1]`, `[2]`, `[3]`, then `NEXT_TERM_INVALID terms`. Both allowed codes occur; a separate check asserts every code seen is one of the two, and `compute_next_term` gives `NEXT_TERM_INVALID terms`. |
| Answer taken from `q` | `q` "1, 2, 3, 4, ?" | `Q_MISMATCH q` only; `compute_next_term` returns ok, 48 |
| Hints and options do not affect math | `hint`, `hint_sw`, `o` replaced | `compute_next_term` returns ok, 48; `validate_puzzle` gives only `ANSWER_NOT_IN_OPTIONS o` |
| Missing key | `d` removed | `MISSING_KEY d` |
| Unknown key | `x` added | `UNKNOWN_KEY x` |
| Rating out of band | `d` 9, level `beginner` | `RATING_OUT_OF_BAND d` (level `beginner`, index -1 also checked) |
| Empty hint | `hint_sw` "" (and `hint` "") | `BAD_HINT hint_sw` (`BAD_HINT hint`) |
| Bank: too few | one level with 14 puzzles | `TOO_FEW_PUZZLES easy[-1] bank` |
| Bank: missing level | `expert` removed | `BAD_BANK expert[-1] bank` |
| Bank: duplicate terms | puzzle 5 equals puzzle 2 (beginner) | `DUPLICATE_TERMS beginner[5] terms` |
| Hint lint: answer | hint contains 48 | `HINT_CONTAINS_ANSWER hint`, and `validate_puzzle` returns `[]` |
| Hint lint: parameter | mul hint without 2 | `HINT_MISSING_PARAM hint`, and `validate_puzzle` returns `[]` |

A valid helper bank (15 per level) is also checked to give no errors, so each bank case differs from it by one change only. Each case also checks that `validate_puzzle` did not change the puzzle.

## Mutation checks

Method: `scripts/puzzle_bank.gd` was edited one change at a time, in sequence and in the foreground. Each mutation was confirmed applied (file SHA-256 differed from the original), run against a reduced copy of the runner (the real `tests/run_tests.gd` with the Property 1-12 registrations removed, kept in `%TEMP%`, outside the project) and then restored from saved bytes with the hash compared to the original. The temp files were deleted afterwards. An earlier attempt of this script was cut off by the shell tool and left one mutated constant in `scripts/puzzle_bank.gd`. It was restored with `git checkout -- scripts/puzzle_bank.gd` and the hash matched the original before anything else ran. The recorded results are from the complete second run (51 mutations, after correcting a case-insensitive `script error` match that counted my own check name). `git diff -- scripts` is empty after the run.

Result: 50 killed, 1 survived, 0 not applied.

Code renamed (const value `X` changed to `X_MUT`): ANSWER_MISMATCH, UNKNOWN_RULE, MISSING_PARAM, EXTRA_PARAM, NON_INTEGER_PARAM, PARAM_OUT_OF_RANGE, MALFORMED_TERMS, TERMS_BREAK_RULE, NEXT_TERM_INVALID, Q_MISMATCH, MISSING_KEY, UNKNOWN_KEY, RATING_OUT_OF_BAND, BAD_HINT, BAD_OPTIONS, ANSWER_NOT_IN_OPTIONS, DUPLICATE_TERMS, TOO_FEW_PUZZLES, BAD_BANK, HINT_CONTAINS_ANSWER, HINT_MISSING_PARAM: all 21 KILLED. The other 30 mutations are listed below (29 killed, 1 survived).

Checks removed, loosened or pointed at a wrong field (all KILLED unless noted):

| Mutation | Result |
|---|---|
| answer mismatch check removed; ANSWER_MISMATCH field `a` to `o` | KILLED, KILLED |
| duplicate-options detection off; answer-in-options check off | KILLED, KILLED |
| unknown rule also runs the next-term math | KILLED (16 FAIL) |
| square exempted from EXTRA_PARAM on `n` | KILLED |
| EXTRA_PARAM field `rule.z` to `rule`; MISSING_PARAM field `rule.n` to `rule` | KILLED, KILLED |
| non-integer parameter check removed | KILLED |
| parameter range lower bound removed; upper bound removed | KILLED, KILLED |
| too many terms not detected; too few not detected | KILLED, KILLED |
| term range loosened; non-integer term check removed | KILLED, KILLED |
| TERMS_BREAK_RULE field `terms[i]` to `terms`; value comparison removed | KILLED, KILLED |
| division exactness check removed; mul step changed | KILLED, KILLED |
| Q_MISMATCH check removed | KILLED |
| rating upper bound removed | KILLED |
| empty-hint check removed | KILLED |
| missing-key check removed; unknown-key check removed | KILLED, KILLED |
| TOO_FEW check removed; duplicate-terms check removed; DUPLICATE_TERMS index off by one | KILLED, KILLED, KILLED |
| lint answer check removed; lint missing-parameter check removed | KILLED, KILLED |
| `_check_terms_shape` "terms is not an Array" branch removed | SURVIVED |

Survivor reason: that branch is not reachable through any public function. `compute_next_term` and `check_terms_follow_rule` declare `terms: Array`, and `validate_puzzle` handles a non-Array `terms` itself (`MALFORMED_TERMS terms`) before calling the shape check. The "not an array" case in the table is asserted and passes through `validate_puzzle`, which has its own check. The branch is defensive and equivalent from the public interface. Not killable without calling a private function.

Some mutations produced engine script errors in the mutated production code (non-integer parameter check removed: 2 lines, non-integer term check removed: 9 lines, missing-key check removed: 1 line). Those runs still completed, and the test reported FAIL lines for them. The clean production code produced no script error in any run.

## Not run / open items

- No device, emulator, Android export or UI play-through: not part of this task.
- `-- --release` mode: not run.
- Open question, not asserted or resolved here: `lint_hints` reports `HINT_MISSING_PARAM` for a whitespace-only hint, while `validate_puzzle` reports `BAD_HINT` for it.
- Gate 2 stays open while the puzzle bank is incomplete (the shipped bank has 10 puzzles).
