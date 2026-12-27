# Task 6.16 evidence: difficulty-review integrity checks

Added the review-integrity validator, its release-mode wiring and its self-tests to `tests/run_tests.gd`. Only `tests/run_tests.gd` and this evidence file were changed. No production script, `BANK`, `docs/difficulty-review.md`, `docs/hint-review.md`, spec file, `tasks.md` checkbox, `tasks.meta.json`, `project.godot` or earlier evidence file was touched (hashes below). Nothing was staged, committed, stashed, reset or pushed. No human review is done or claimed, no reviewer, date, verdict or approval was entered, and no exception row was added.

Project root: `C:\Users\ProH\Desktop\Projects\AfriMind`. Branch `main`, HEAD `f31dad4718618a8cf4306c0795572991825eb9e1` (unchanged).
Godot: `C:\Users\ProH\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe` (v4.8.stable.official.6b1d9928d). Every run used `Start-Process -Wait -PassThru` with stdout and stderr redirected to separate files, started as a background process that waited for Godot to exit. One targeted run that was first made in a foreground call was cut off before its Summary line and was discarded and repeated in the background.

## Baseline (before editing)
`git status --short --untracked-files=all`: ` M` design.md, requirements.md, tasks.md, tasks.meta.json (under `.kiro/specs/number-challenge-difficulty-system/`), ` M tests/run_tests.gd`, `??` `tests/logs/task-6.6-evidence.md`, `task-6.7-evidence.md`, `task-6.8-evidence.md`.

| Run | Args after the exe (cwd = project root) | Exit | Result | stdout lines | stderr | Duration |
|---|---|---|---|---|---|---|
| Normal | `--headless --path . --script res://tests/run_tests.gd` | 0 | `passed 878, failed 0, skipped 1` | 910 | 0 bytes | 144.9 s |
| Release | `... -- --release` | 1 | `passed 883, failed 4, skipped 0`; the 4 failures are the 6.8 review-state checks on the blank records | 919 | 0 bytes | 102.0 s |
| Calibrate | `... -- --calibrate` | 0 | `passed 29, failed 0, skipped 0` | 46 | 0 bytes | 4 s |
| Load | `--headless --path . --quit` | 0 | engine banner only | 1 | 0 bytes | 1 s |

The baseline matched the task 6.8 evidence exactly. No investigation was needed.

SHA-256 before editing (first 16 hex characters; full values were recorded and compared in full):
`tests/run_tests.gd` B87146AF039D194D, `docs/difficulty-review.md` 230BDF19194D9BAA, `docs/hint-review.md` 225DBCF6A55F06DF, `scripts/puzzle_bank.gd` 86FEC7678086CF07, `scripts/round_builder.gd` 28C60F3039714B1F, `scripts/main.gd` B06772B2D8E8B50F, `project.godot` 8020D23F44EBAD64, `requirements.md` A268F643A560421A, `design.md` 18AB6B3F799B3CBC, `tasks.md` AE5906C05BAAB73F, `tasks.meta.json` 22630852D4FE973A, and all 29 files in `tests/logs/*.md` (including the 6.6, 6.7 and 6.8 evidence: 9E005F2F94A27D75, E4DEB03C9104D0DC, 30A93A775778AD61).

## Plan
- Entry point: `_rvw_validate(record_text, notes_text, bank)`, a pure function returning `[{code, sample_id, reviewer, field, message}]`.
- Reused 6.8 helpers without changing them: `_rel_parse_table`, `_rel_read`, `_rel_report`, `_rel_result`, `_rel_failed_names`, `_rel_join`, `_rel_render`, `_rel_row_line`, `_rel_write`, `REL_NOT_ASSIGNED`, `REL_DIFFICULTY_PATH`, `REL_FAKE_DIFFICULTY_COLUMNS`, `REL_FAKE_AUTHOR`.
- New checks: reviewer identity, summary against Reviews table, count and exceptions, BANK comparison with strict parsers, id and structure, exact selection derivation, status consistency, grouped into 8 named release checks.
- Tests: `test_review_integrity()` registered in the normal run after `test_release_checks()`.
- Files expected to change: `tests/run_tests.gd`, this evidence file.

## Implementation summary (`tests/run_tests.gd`)
Wiring (the only edits outside the new block, both one line):
- Line 31: `_run_review_integrity_checks()` is called in `_init` after `_run_release_checks()`, in the non-calibrate branch. The 6.8 function `_run_release_checks` itself is unchanged. The new function returns silently in a normal run, so the single `SKIP release checks: not requested` line (skip count 1) still covers release mode.
- Line 105: `test_review_integrity()` registered after `test_release_checks()`.

New block (lines 6597 to 7914, inserted before the calibration section):

| Function | Line | Role |
|---|---|---|
| constants `RVW_*` (codes, columns, checks, seed, paths) | 6607 to 6690 | named constants, `RVW_CHECKS` groups the 23 codes into 8 named checks |
| `_run_review_integrity_checks` | 6692 | release entry, one PASS or FAIL line per named check via `_rel_report` |
| `_rvw_group_results`, `_rvw_describe` | 6704, 6715 | group errors into named checks |
| `_rvw_normalize`, `_rvw_identity_code` | 6722, 6727 | trim and lower-case, blank / not assigned / not recorded |
| `_rvw_sink`, `_rvw_push` | 6738, 6742 | collect errors, count non-status errors per sample |
| `_rvw_validate` | 6754 | pure entry point |
| `_rvw_read_summary` | 6797 | `;`-only summary, set of valid names |
| `_rvw_read_reviews` | 6818 | Reviews table: unknown sample, invalid identity, duplicate, author, not in summary, valid set |
| `_rvw_notes_section`, `_rvw_read_exceptions` | 6858, 6878 | exception table from the Notes section, complete rows only approve |
| `_rvw_parse_terms`, `_rvw_parse_rule`, `_rvw_same_ints`, `_rvw_same_rule` | 6922 to 6958 | strict parsers and comparison |
| `_rvw_check_sample_row`, `_rvw_resolve`, `_rvw_check_puzzle_fields`, `_rvw_check_integer`, `_rvw_check_reviewers` | 6973 to 7050 | per-row checks |
| `_rvw_check_selection_set`, `_rvw_check_status`, `_rvw_reason_map` | 7066 to 7086 | selection set and status consistency |
| `_rvw_derive_sample` (+ `_rvw_take`, `_rvw_rule_id`, `_rvw_rule_sampled`, `_rvw_first_unsampled`) | 7099 to 7170 | independent three-step derivation from `BANK` only |
| fixtures and helpers `_rvw_fixture*`, `_rvw_edit`, `_rvw_set_reviewers`, ... | 7185 to 7356 | in-memory fake records |
| `test_review_integrity` and `_rvw_test_*` | 7358 to 7915 | self-tests |

Behaviour (as specified):
- Reviews table is authoritative. The `reviewers` summary is split on `;` only and compared as a set after `normalize` (trim, lower-case, internal whitespace kept). Empty or exactly `not assigned` claims no reviewer. A comma is not a separator.
- Count: distinct valid non-author reviewers from the Reviews table, at least 3, no maximum (7 reviewers tested). The author is read from the sample-table row with the same id.
- Exceptions: read only from the Notes section under `Reviewer-count exceptions (requirement 2.24)`. A row approves only when all cells are non-blank, the sample is known, `puzzle_terms` equals that sample's after normalization, the count is `1` or `2`, the reference is not `not assigned`, and the sample id is not repeated. Nothing is approved by default.
- BANK comparison: strict `[a, b, c]`, strict `id key=int` rule parser (same keys and values, pair order irrelevant), `String.is_valid_int()` for `answer`, `d` and `index`.
- Selection: expected sample derived from `BANK` only with the three documented steps (`RandomNumberGenerator` seeded `6900 + p`, `randi_range(0, 14)`), compared by id set and `sample_reason`, row order ignored.
- Status: a sample is supported when no non-status error is reported for it. `reviewed` iff supported. Never changed.
- Error order: sample-table rows (in table order), missing derived ids, exception-table rows, Reviews-table rows, then status errors.

## Interpretations to confirm (not blocking, none weakens a criterion)
1. "Supported" is applied literally as in the task text: any other error for that sample, including `SAMPLE_SELECTION_MISMATCH` and `FIELD_*`, makes it unsupported. `design.md` also lists review-related causes in a colon list. The two readings differ only by an extra `STATUS_REVIEWED_INVALID` on a `reviewed` sample that has a selection or field error. The release result is the same either way.
2. An incomplete or ambiguous exception row is reported as `EXCEPTION_*` and the shortfall is also reported as `REVIEWER_COUNT_SHORT` (it counts as an unapproved shortfall, requirement 2.25). The tests expect both codes.
3. A blank sample-row cell in `id, level, index, puzzle_terms, answer, rule, d, sample_reason, author, review_status` is `FIELD_MISSING`. A blank `author` was added to this list because the independence check needs it. `rubric_rating` and the other columns are not checked.
4. A missing sample table or Reviews table is `FIELD_MISSING`. A missing sample table stops validation. A missing Notes table or heading means no approval and is not an error.
5. A repeated sample id reports `SAMPLE_ID_DUPLICATE` for the later row, and that row is skipped for the other checks.

## Finding: seeded fill reproduces the shipped sample
Godot 4.8's `RandomNumberGenerator` sequences for seeds 6900 to 6904 (probe: seed 6900 draws 13, 7, 1; 6901 draws 14; 6902 draws 10, 12; 6903 draws 11, 2, 4; 6904 draws 5, 13, 5, 14) give the shipped random picks. The independently derived sample equals the real 25-row sample in `docs/difficulty-review.md`, including every `sample_reason`. No mismatch, nothing repaired.

## New tests (166 PASS lines in the normal run, all prefixed `Review integrity self-test:`)
Groups, in `test_review_integrity` order:
- Code groups: every one of the 23 codes belongs to exactly one named check. One status error fails exactly one named check.
- Derivation: 25 distinct ids, 5 per level, deterministic (two derivations identical, also on a deep copy), bank not changed by it, a rule id no level uses fails the derivation with a reason and is reported as `SAMPLE_SELECTION_MISMATCH`.
- Counts and identities: 3, 4, 5 and 7 valid reviewers pass; repeated reviewer in other capitals; exact duplicate row; summary in other order, case and spacing; internal whitespace kept; blank (`   `), `not assigned`, `Not Assigned`, `not recorded` as review rows; blank, `not assigned`, `not recorded` and repeated names in the summary only; author as reviewer (other capitals), with and without enough other reviewers; same name as the author of another sample accepted; reviewer equal to that row's author rejected, naming the sample.
- Summary: reviewer only in the Reviews table, reviewer only in the summary, comma-separated summary, summary `not assigned` or empty with 3 rows, no rows with `not assigned` or empty summary (the blank-record state, count shortfall only).
- Exceptions: 2 reviewers without an exception; complete exception for 2; for 1 (1 reviewer); exception 1 with 2 reviewers; approved 2 with only 1 valid reviewer (and with the author as the second); exception for another sample; blank `puzzle_terms`, count, reason or reference; reference `not assigned`; unknown sample; different terms; counts `0`, `3`, `two`, `1.5`; duplicate rows; row with missing cells; approval row under another heading ignored; empty Notes text.
- BANK comparison (BANK copies): altered term, shorter terms, changed rule parameter, changed rule id, extra BANK parameter, changed answer, changed `d` (selection unaffected). Record edits: reordered terms, altered term, extra term, other rule id, other parameter value, missing parameter, extra parameter, other answer, other `d`, `alt_add` pair order irrelevant, `x` and `y` exchanged is stale. Real `BANK` hash unchanged.
- Fields and structure: 15 malformed cells (`puzzle_terms` without brackets, no space, empty item, non-integer, `[]`; `rule` with non-integer, repeated key, double space, no id; `answer` `ten` and `10.0`; `d` `1.5` and `one`; `index`; `review_status`), blank cells for 9 columns, bad level, index out of range, id not matching level and index, duplicate sample id, Reviews row for a nonexistent sample, Reviews row without sample_id, malformed sample row, malformed Reviews row, empty text, other-table-only text, record without Reviews table, missing sample row.
- Status: valid complete `reviewed`; complete but `not_reviewed`; incomplete `not_reviewed`; incomplete `reviewed`; invalid identity, duplicate, summary mismatch, stale `d` and author reviewer on `reviewed` samples (each with `STATUS_REVIEWED_INVALID` besides the underlying code); complete exception but `not_reviewed`.
- Selection: exact sample passes (and meets 2.11); wrong `sample_reason`; one extra id; one missing id; a hand-chosen sample (two random beginner rows swapped) that passes a test-side requirement 2.11 check but fails with 2 extra and 2 missing; a BANK copy whose `d` moves the highest puzzle is reported.
- Order and read-only: errors in sample-then-Reviews order, repeated validation identical, record text, Notes text and bank byte-identical (SHA-256) after validation, error shape.
- Files and real records: fake record and Notes written to `%TEMP%` with CRLF, validated, bytes unchanged, then removed (no leftover files); missing file fails. Real `docs/difficulty-review.md` against the validator (read-only): no id, field, exception, BANK-stale or selection error, and the real record, `tasks.md` and `BANK` hashes unchanged.

The real blank records' review state is not asserted in the normal suite (it passes only after the human reviews). It is asserted by `-- --release` below.

## Final runs (after the change)
| Run | Command | Exit | Result | stdout lines | stderr | Duration |
|---|---|---|---|---|---|---|
| Targeted (disposable copy in `%TEMP%` whose registration list calls only `test_review_integrity()`) | `--headless --path <copy> --script res://tests/run_tests.gd` | 0 | `passed 167, failed 0, skipped 1` (166 new plus the runner self-check) | n/a | 0 bytes | about 25 s |
| Normal | `--headless --path . --script res://tests/run_tests.gd` | 0 | `passed 1044, failed 0, skipped 1` | 1076 | 0 bytes | 133 s |
| Release | `... -- --release` | 1 | `passed 1056, failed 5, skipped 0` | 1094 | 0 bytes | 118.4 s |
| Calibrate | `... -- --calibrate` | 0 | `passed 29, failed 0, skipped 0` | n/a | 0 bytes | 3 s |
| Load | `--headless --path . --quit` | 0 | engine banner only, no script error | 1 | 0 bytes | 2 s |

Differences from the baseline:
- Normal: 878 to 1044 passed (+166, the new self-tests). Failed 0. Skipped stays 1 (the existing release skip line).
- Release: 883 to 1056 passed (+166 self-tests, +7 new checks that pass), failed 4 to 5 (+1 new failing check). Total 887 to 1061 = +166 tests +8 new named checks.
- Calibrate and load: unchanged.

## Release-mode result on the real, unreviewed records
Output (new lines):
```
Release mode: checking review integrity of res://docs/difficulty-review.md against res://.kiro/specs/number-challenge-difficulty-system/tasks.md
PASS Release: review integrity: sample ids are unique, match level and index, and exist in BANK
PASS Release: review integrity: reviewer identities are valid, unique and not the author
PASS Release: review integrity: sample reviewers summary matches the Reviews table
FAIL Release: review integrity: at least 3 independent reviewers or a complete approved exception: 25 problem(s). First: beginner-00 REVIEWER_COUNT_SHORT reviewer: 0 valid independent reviewer(s), the requirement needs 3; ...
PASS Release: review integrity: no missing or malformed field
PASS Release: review integrity: puzzle_terms, rule, answer and d match BANK
PASS Release: review integrity: sample equals the documented selection order
PASS Release: review integrity: review_status matches the Reviews rows
```
Exit code 1. The 5 failing checks:
- Expected human-review blockers (4, from task 6.8, unchanged): `hint record: every hint row is passed` (150 rows), `hint record: no reviewer is not assigned` (150), `difficulty record: every sample row is reviewed` (25), `difficulty record: reviewers are named and differ from authors` (25).
- Expected human-review blocker (new): the count check, 25 `REVIEWER_COUNT_SHORT` (0 valid reviewers, no approved exception, the exception table is "None approved").
- Implementation failures: none.

## Mutation checks
Each mutation was applied to the validator code in a disposable copy of the project in `%TEMP%` (registration trimmed to the new tests so each run takes seconds), run, and the copy restored from the original text (the restored file's SHA-256 equals the original's). Every mutation made at least one new test fail.

| Mutation | Failing tests |
|---|---|
| M1 minimum reviewers 3 to 2 | 34 |
| M2 summary also split on commas | 1 |
| M3 author check disabled | 7 |
| M4 seed base 6900 to 6901 | 4 (including the real-sample derivation test) |
| M5 `normalize` no longer lower-cases | 10 |
| M6 `STATUS_REVIEWED_INVALID` disabled | 8 |
| M7 extra rule parameters no longer detected | 1 |
| M8 incomplete exceptions approve | 10 |
| M9 `sample_reason` not compared | 2 |
| M10 duplicate review rows not detected | 5 |

All 10 runs exited 1 with 0 bytes of stderr. The disposable copy was deleted afterwards. The real project files were never mutated.

## Read-only and determinism
- Test `record text, Notes text and bank are byte-identical after validation` compares SHA-256 of the two texts and `var_to_str(bank)` before and after. Another confirms the temp files' SHA-256 are unchanged and the real record, `tasks.md` and `PuzzleBank.BANK` hashes are unchanged. A third confirms two validations return identical errors. All PASS.
- Stale cases use `bank.duplicate(true)` copies. The real `BANK` constant hash is checked after the stale cases and after the whole test function.

## Hashes after
All 11 tracked files and 29 evidence files were hashed again and compared in full. The only difference is `tests/run_tests.gd` (B87146AF039D194D... to 4DA4AB5A72BBD178...). `docs/difficulty-review.md`, `docs/hint-review.md`, `scripts/*`, `project.godot`, the three spec files, `tasks.meta.json` and every earlier evidence file are identical. `tests/run_tests.gd`: 8097 CRLF and 8097 LF (consistent), 0 tabs, 0 non-ASCII characters, no new debug `print`.

## Git status after
Same set as before: ` M` design.md, requirements.md, tasks.md, tasks.meta.json, `tests/run_tests.gd`; `??` `tests/logs/task-6.6-evidence.md`, `task-6.7-evidence.md`, `task-6.8-evidence.md`, plus the new `tests/logs/task-6.16-evidence.md`. Nothing staged (0 staged files). HEAD unchanged. No Godot process left running, no `afrimind_*` file left in `%TEMP%`.

## Limitations
- The validation checks consistency only. It cannot prove that a person did a review or that an approval is real. The human gate in task 15 still applies.
- The real `tasks.md` exception table is empty ("None approved"). Approved-exception behaviour is tested only on fake records.
- A `reviewed` real record cannot be exercised until reviews exist, so the full pass path on the real files is untested. It is covered by fake records with 3, 4, 5 and 7 reviewers.
- Release mode reads `tasks.md` through `res://.kiro/...`. If it cannot be read, a NOTE line is printed and no exception can be approved.
- Review-row cell values (`math_confidence`, `verdict`, dates and so on) are not validated, as the spec does not require it.
- The runner has no filter option, so the targeted run used a disposable copy with a trimmed registration list.
- Task 6.8's comma-splitting check is unchanged, so a comma-separated summary can pass 6.8 and fail 6.16 (documented as intended in `tasks.md`).
