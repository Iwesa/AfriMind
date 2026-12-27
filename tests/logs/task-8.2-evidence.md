# Task 8.2 evidence: localization parity example test
Scope: test only. `tests/run_tests.gd` gains `test_localization_parity_examples()` and `_pl_` helpers. No production file changed. Task 8.3 (Property 9, missing-key fallback) is not implemented and not tested here. Checkboxes in tasks.md untouched.

## Spec source and requirements
- tasks.md 8.2: "Add the localization parity example test (every `en` key exists in `sw` and the reverse, and each level has name and description keys)". Requirements 1.5, 7.1.
- requirements.md 7.1 (every new user-visible string in English and Kiswahili), 7.6 (consistent level names, Kiswahili pending native review), 1.5.
- design.md "Localization keys (added to both `en` and `sw`)" (lines ~304-328): the 19 keys with English and Kiswahili text. design.md line ~42: `tests/run_tests.gd` covers the localization tables.
- design.md has no separate parity example table. The expected key list and texts are literals copied from the key table. The 17 pre-existing keys are listed by name only (the spec gives no text for them).
- Registration: tasks.md gives no required position. Registered once in `_run_all_tests()` (run_tests.gd line 86) directly after `test_rubric_examples()`.

## How the tables are obtained
`_tr()` builds its dictionary inside the function, so tests cannot read it directly.
1. `_pl_parse_tables(source)` reads the `en` and `sw` literals from the text of `res://scripts/main.gd`. This gives the full dictionaries (all 36 keys per language), so parity covers keys the test does not list.
2. `_pl_runtime_mismatches(tables)` loads main.gd, creates an instance that is never added to the tree (no `_ready`, no side effects), sets `language` and calls `_tr(key)` for every parsed key. This guards the parser against drifting from real behavior. It calls only existing keys, so it does not test the fallback.
Limits: the parser reads one `"key": "value"` per line. Any other line inside a table (concatenation, trailing comment, escapes, quotes in values, duplicate keys) is reported as an error, not skipped. `#` comment lines and blank lines are skipped. Placeholders are compared as ordered `%` specifier lists (GDScript `%` formatting has no positional form).
Kiswahili text: design.md states it, so the exact literal is asserted for the 19 keys, plus "differs from the English text and from the key". Kiswahili is pending native-speaker review.

## Examples and expected results
Helper `_pl_problems(en, sw)` returns sorted codes. Base pair: en `{a: "A %d", b: "B"}`, sw `{a: "X %d", b: "Y"}`.

| Example | Expected result |
|---|---|
| matching pair | `[]` |
| two empty tables | `[]` |
| sw missing `b` | `["MISSING_SW:b"]` |
| sw extra `c` | `["MISSING_EN:c"]` |
| sw `b` empty | `["EMPTY_SW:b"]` |
| sw `b` blank (spaces) | `["EMPTY_SW:b"]` |
| en `b` empty | `["EMPTY_EN:b"]` |
| `%d` vs `%s` | `["PLACEHOLDER:a"]` |
| placeholder dropped in sw | `["PLACEHOLDER:a"]` |
| extra placeholder in sw | `["PLACEHOLDER:a"]` |
| sw `a` with `%s`, sw missing `b`, sw extra `c` | `["MISSING_EN:c", "MISSING_SW:b", "PLACEHOLDER:a"]` |
| hand-made level set, `easy` | no required problems |
| sw lacks `level_desc_easy` | `["REQUIRED_MISSING_SW:level_desc_easy"]` |
| en `level_expert` empty | `["REQUIRED_EMPTY_EN:level_expert"]` |
| `{level_a: X, level_b: X}` | not distinct |
| parser sample (comment line, `%d`) | en and sw read, no errors; same result with CRLF |
| parser sample with `"B" + "C"` | exactly 1 parser error |

Each helper example also checks the input tables are unchanged.

## Test function
`test_localization_parity_examples()` (run_tests.gd, after `_pl_helper_examples()`, about line 4949). Constants `PL_*`, helpers `_pl_*`. Assertions: 75 new `check` calls (76 PASS in the independent run, which includes the runner's own self-check):
- source readable; tables parse with no errors; parse repeatable; key counts equal and at least 36 (prints `INFO localization key counts: en 36, sw 36`)
- parser: sample, CRLF sample, unparsable line
- full dictionaries: every en key in sw; every sw key in en; no empty value; placeholders agree; helper leaves tables unchanged
- literal list sizes (19 required, 17 existing); 19 required keys each exist in both languages with the exact design.md text and Kiswahili differing from English and the key
- 17 existing keys each exist in both, non-empty, placeholders agree
- level list is the five ids; each of 5 levels has `level_<id>` and `level_desc_<id>` in both languages; the five names are distinct in en and in sw
- `_tr()` instance cross-check for en and sw
- hand-made example count (11) plus the 11 pairs, 4 level/required examples

## Results (Godot 4.8 console, run from project root, headless)
| Run | Exit | PASS | FAIL | SKIP | stderr | Time |
|---|---|---|---|---|---|---|
| Baseline full suite (before edit) | 0 | 495 | 0 | 11 | empty | 66 s |
| New test only (temp runner copy, other registrations removed) | 0 | 76 | 0 | 1 | empty | ~1 s |
| Full suite after edit (before mutations) | 0 | 569 | 0 | 11 | empty | 68 s |
| Final clean full suite (after all restores, one extra example-count check added) | 0 | 570 | 0 | 11 | empty | 83 s |
| `--path . --headless --quit` | 0 | n/a | n/a | n/a | empty | ~1 s |

Final: 570 = 495 + 75. The 11 SKIPs are the existing ones (release checks and others), unchanged.

## Mutation checks
Run on the independent runner (only the new test registered) so each run takes seconds. Each mutation was confirmed applied (match count 1, hash changed). main.gd was restored from saved bytes after each and hash-checked. No script errors in any run.

| # | Mutation | Result |
|---|---|---|
| M1 | remove en `level_expert` | killed (5 FAIL) |
| M2 | remove sw `level_expert` | killed (5 FAIL) |
| M3 | rename sw key `change_level` to `change_levl` | killed (3 FAIL) |
| M4 | extra key only in sw | killed (2 FAIL) |
| M5 | empty sw value `back_home` | killed (2 FAIL) |
| M6 | sw `level_current` uses `%d` | killed (2 FAIL) |
| M7 | rename sw `level_desc_advanced` | killed (4 FAIL) |
| M8 | empty en value `round_unavailable` | killed (2 FAIL) |
| M9 | change sw text `level_easy` | killed (1 FAIL, exact text) |
| M10 | sw `level_beginner` equals English | killed (1 FAIL) |
| M11 | two sw level names equal | killed (2 FAIL) |
| M12 | remove sw existing key `hint` | killed (3 FAIL) |
| M13 | drop `%s` from en existing key `wrong` | killed (2 FAIL) |
| T1 | test: disable "every sw key exists in en", with extra sw key in main.gd | still killed by the key-count assertion (redundant coverage) |
| T2 | test: omit one hand-made example | killed by the example-count check |
| T3 | test: drop a level from `PL_LEVELS` | killed (2 FAIL) |
| T4 | test: `_pl_problems` always returns no problems | killed (9 FAIL) |
| T5 | test: required helper never reports a missing key | killed (1 FAIL) |
| T6 | test: placeholder comparison disabled | killed (4 FAIL) |
| T7 | test: distinctness check ignores duplicates | killed (1 FAIL) |

Survivors: none. Notes:
- An example-count check (`PL_HELPER_EXAMPLE_COUNT`) was added after a first mutation design showed an omitted example would otherwise survive.
- T1 is killed only through a different assertion (count equality), so the "sw key exists in en" assertion alone is not proven necessary. It is kept because it names the failure directly.
- The first attempt at T1, T3 and T7 did not apply (typo in the paired defect; LF vs CRLF in search strings). One later re-run was interrupted before its restore step and left a one-line `zz_extra` mutation in main.gd. I removed that exact line and confirmed the SHA-256 equals the original. All results above come from the completed re-run.
- Not mutated: the `REQUIRED_EMPTY_*` branch of the required helper (no hand-made example exercises it directly; the en empty example on `level_expert` does).

## Files changed
- `tests/run_tests.gd`: +281 lines (test, helpers, constants, one registration line). CRLF preserved (0 LF-only lines), no BOM, no tabs, no trailing whitespace, ASCII only in the added code.
- `tests/logs/task-8.2-evidence.md`: this file (new).
No production file changed:
- scripts/main.gd SHA-256 `D2587AFCB3CADA75533CC5383CDB84E732818FC7F19E8C3540232BE11F7E8AC7` before and after (still 41+/2- against HEAD, 19 keys on 38 key lines).
- scripts/puzzle_bank.gd `D2972D059FC3931A1B74030121B57034330E764C0E8C8B4D1C59104A3317CE0D` (unchanged).
- scripts/round_builder.gd `28C60F3039714B1FCD0E220F1398AE989818599B2BDC5D51F66C8CBB2B4D6E39` (unchanged).
Nothing staged or committed. No leftover Godot or mutation processes. Temp files remain under `%TEMP%` (runone.ps1, mutate82.ps1, mutate82b.ps1, main.gd.orig82, results).

## Not run
- Visual or UI checks in either language (no UI wiring in this task). Dialog fit at 420x220 is not covered.
- Android export, device tests, `--release` checks.
- Missing-key fallback (Property 9, task 8.3).
