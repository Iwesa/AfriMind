# Whitespace-only hint handling: evidence

Decision (approved): an empty or whitespace-only hint is `BAD_HINT` from `validate_puzzle()` and gives no warning from `lint_hints()`.

| Hint value | validate_puzzle() | lint_hints() |
|---|---|---|
| Empty string `""` | BAD_HINT | No warning |
| Whitespace-only string | BAD_HINT | No warning |
| Non-empty hint missing a required rule parameter | No hint validation error | HINT_MISSING_PARAM |
| Non-empty hint containing the answer | No hint validation error | HINT_CONTAINS_ANSWER |

## Pre-checks
- `git diff -- scripts project.godot` was empty before editing. No Godot or mutation process was running.
- Before the change, `lint_hints` skipped only non-String and `""` hints. `validate_puzzle` already reported whitespace-only hints as `BAD_HINT` (it uses `strip_edges().is_empty()`).

## Changes
- `requirements.md`, Requirement 13, criterion 1: added that `lint_hints` returns no warning for a hint that is not a String, is empty or is whitespace only.
- `design.md`, "Hint verification" item 1: added the sentence and the table above.
- `scripts/puzzle_bank.gd`, `lint_hints`: skip condition changed from `text == ""` to `(text as String).strip_edges().is_empty()`. The comment above the function was updated. The stored hint is never trimmed.
- `tests/run_tests.gd`: added `test_whitespace_hint_handling()`, registered after `test_validator_cases()`. 71 new checks.

## Test cases added (expected values are literals)
- Blank values: `""`, `" "`, `"    "`, `"\t"`, `"\n"`, `" \t\r\n "`, each for `hint` and `hint_sw`. Each gives `BAD_HINT <field>` only from `validate_puzzle`, no lint warning, an unchanged and untrimmed stored value, and equal results on a repeated call (48 checks).
- Both hints blank: `BAD_HINT hint`, `BAD_HINT hint_sw`, no warnings, input unchanged.
- Blank `hint` with the answer in `hint_sw`: validation `BAD_HINT hint` only, lint `HINT_CONTAINS_ANSWER hint_sw` only.
- Non-String hints (5, 2.5, true, null, [], {}): `BAD_HINT hint`, no warning.
- Non-empty hint missing a parameter, English and Kiswahili: no validation error, `HINT_MISSING_PARAM` for the right field.
- Non-empty hint containing the answer, English and Kiswahili: no validation error, `HINT_CONTAINS_ANSWER` for the right field.
- Padded non-empty hints are checked as written: no findings when valid, `HINT_CONTAINS_ANSWER` when the answer is present, and the padding is kept in the stored value.
- The valid base puzzle has no errors and no warnings.

Property 12 and `test_validator_cases` were not changed.

## Commands and results
Console exe: `%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe`. Stdout and stderr were redirected to separate files. All runs were in the foreground.

| Command | Exit | stderr | Result |
|---|---|---|---|
| `--path . --headless --script res://tests/run_tests.gd` (after change) | 0 | 0 bytes | PASS 325, FAIL 0, SKIP 11, 67 s |
| `--path . --headless --script res://tests/run_tests.gd` (final clean run, after mutation restore) | 0 | 0 bytes | PASS 325, FAIL 0, SKIP 11, 75 s |
| `--path . --headless --quit` | 0 | 0 bytes | Engine banner only |

- Previous total: 254 PASS (task 5.13). New: 71 checks, so 325. No existing check failed.
- The 11 skips are not passes: 10 real-bank checks for Properties 1 and 2, and the release placeholder.

## Mutation checks
Six mutations of `scripts/puzzle_bank.gd`, one at a time, in the foreground, against a reduced copy of the runner in `%TEMP%` (Property registrations removed, whitespace test and Properties-free checks kept). Each was confirmed applied by a changed file hash. The file was restored from saved bytes after each, and the final hash matched the post-change file.

| Mutation | Applied | Result |
|---|---|---|
| M1 lint skip reverted to `text == ""` | yes | exit 1, 12 FAIL |
| M2 lint skips only non-String | yes | exit 1, 14 FAIL |
| M3 lint skip never true for Strings | yes | exit 1, 14 FAIL |
| M4 lint also skips any hint starting with a space | yes | exit 1, 1 FAIL |
| M5 validate no longer reports whitespace-only | yes | exit 1, 12 FAIL |
| M6 lint trims the stored hint in place | yes | exit 1, 1 FAIL |

All six were killed. A first M2 attempt had a PowerShell precedence mistake and was not applied (hash unchanged), so I corrected the pattern and reran M2. The reported M2 result is from the corrected run. An earlier script invocation was garbled by the shell tool and never ran; nothing was mutated by it.

## Review
- Changed: `requirements.md`, `design.md`, `scripts/puzzle_bank.gd`, `tests/run_tests.gd`, and this file. `project.godot` is unchanged.
- All four edited files are CRLF only, no BOM, no tabs, no trailing whitespace. `validate_spec_format` found no issues in `requirements.md` or `design.md`.
- Temporary files are in `%TEMP%` only. No background processes remain.
- Nothing staged or committed.

## Limitations
- "Whitespace" means what Godot's `strip_edges()` removes. `validate_puzzle` and `lint_hints` use the same call, so they agree. Other Unicode whitespace is not tested.
- Gate 2 is not passed. The shipped bank is incomplete (10 of 75 puzzles).
- Task 5.14 has not been implemented.
