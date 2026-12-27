# Task 6.17 evidence: author identity validation for independent reviews

Only `tests/run_tests.gd` and this evidence file were changed. No production script, `BANK`, `docs/difficulty-review.md`, `docs/hint-review.md`, spec file (`requirements.md`, `design.md`, `tasks.md`), task checkbox, `tasks.meta.json`, `project.godot` or earlier evidence file was touched (hashes below). Nothing was staged, committed, stashed, reset, cleaned or pushed. No human review is done or claimed. No author, reviewer, date, verdict, approval or exception row was entered or invented.

Godot: `C:\Users\ProH\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe` (v4.8.stable.official.6b1d9928d). Every run used `Start-Process -Wait -PassThru` in a background process with stdout and stderr in separate files, so the Summary line printed. Runs without a Summary line would have been discarded (none occurred).

## Spec check before implementing

Read in full: the task 6.17 block in `tasks.md`, requirements 2.25 and 2.27 to 2.30, and `design.md` "Status consistency", "Author identity (task 6.17)" and "Error reporting". They are consistent with each other. No ambiguity found, so nothing was stopped.

## Baseline (before editing)

- Branch `main`, HEAD `f31dad4718618a8cf4306c0795572991825eb9e1`.
- `git status --short --untracked-files=all`: ` M` design.md, requirements.md, tasks.md, tasks.meta.json, `tests/run_tests.gd`; `??` `tests/logs/task-6.16-evidence.md`, `task-6.6-evidence.md`, `task-6.7-evidence.md`, `task-6.8-evidence.md`. Identical to `%TEMP%\afrimind_617_pre_status.txt`.
- SHA-256 before (all equal the expected values): `tests/run_tests.gd` 4DA4AB5A72BBD1787E9560F9D696BC74847AED4245B8C2EE30F6D5DBE92E0C36, `scripts/puzzle_bank.gd` 86FEC767..., `round_builder.gd` 28C60F30..., `main.gd` B06772B2..., `project.godot` 8020D23F..., `docs/difficulty-review.md` 230BDF19...ADA8, `docs/hint-review.md` 225DBCF6...C8A3, `design.md` BB4DC29D..., `requirements.md` 5EBA7B96..., `tasks.md` A0FAB771..., `tasks.meta.json` D995F20C..., `task-6.6-evidence.md` 9E005F2F..., `task-6.7` E4DEB03C..., `task-6.8` 30A93A77..., `task-6.16` D4B4E56B... (full values in the hash section).
- Commands (working directory the project root):
  - normal: `godot --headless --path . --script res://tests/run_tests.gd` exit 0, `Summary: passed 1044, failed 0, skipped 1`, 127 s, stderr 0 bytes.
  - release: `... -- --release` exit 1, `Summary: passed 1056, failed 5, skipped 0`, 127.3 s, stderr 0. The 5 failures: hint record "every hint row is passed" (150 problems), hint record "no reviewer is not assigned" (150), difficulty record "every sample row is reviewed" (25), difficulty record "reviewers are named and differ from authors" (25), review integrity "at least 3 independent reviewers or a complete approved exception" (25).
  - calibrate: `... -- --calibrate` exit 0, `Summary: passed 29, failed 0, skipped 0`, 3.1 s, stderr 0.
  - load: `godot --headless --path . --quit` exit 0, 1 s, stderr 0, no script error.

## Plan

1. Add the code constant `RVW_AUTHOR_IDENTITY_INVALID` and one new named release check for it, appended last in `RVW_CHECKS` so the existing `RVW_CHECKS[7]` (status check) index used by a 6.16 test is unchanged.
2. Add `_rvw_author_valid` (trim, lower-case through `_rvw_normalize`, then not empty, not `not assigned`, not `not recorded`).
3. In `_rvw_check_sample_row` report the placeholder once for the sample (blank stays `FIELD_MISSING` only).
4. In `_rvw_check_reviewers` set the verified count to 0 when the author is not valid. The existing required-count logic then reports the one `REVIEWER_COUNT_SHORT`, with an exception only lowering the required number.
5. Status needed no change: `_rvw_push` already counts every non-`STATUS_` error per sample, so the new author and count errors make a `reviewed` sample `STATUS_REVIEWED_INVALID` and stop `STATUS_NOT_REVIEWED_COMPLETE` for a `not_reviewed` one.
6. Add permanent tests, run all runs, mutate a disposable copy, write this file.

## Implementation (`tests/run_tests.gd`)

Task 6.8 `_rel_check_*` code, constants and parsing, the derivation algorithm (`_rvw_derive_sample`), the error schema `{code, sample_id, reviewer, field, message}` and the summary and exception readers are unchanged.

- line 6662 `const RVW_AUTHOR_IDENTITY_INVALID`.
- line 6688 new `RVW_CHECKS` entry (index 8): "sample author identity is recorded (task 6.17)", codes `[RVW_AUTHOR_IDENTITY_INVALID]`. It is the only check that holds the code, so `_rvw_group_results` and the release PASS or FAIL line printing work unchanged.
- line 6741 `_rvw_author_valid(author) -> bool`.
- line 6993 in `_rvw_check_sample_row`: `AUTHOR_IDENTITY_INVALID` for a non-blank placeholder, field `author`, reviewer empty, naming the sample, placed after the duplicate-id return so a repeated id row does not repeat it. The stored value is never changed.
- line 7071 in `_rvw_check_reviewers`: `var author_valid` and `valid_count = ... if author_valid else 0`. The `REVIEWER_COUNT_SHORT` message now says "(the author identity is not valid, so none is verified)" in that case.
- `_rvw_test_code_groups`: the code count assertion changed from 23 to 24 codes (see changed expectations).

## Behavior

| Author cell | Errors for the sample (with 3 otherwise valid rows) | Verified count |
|---|---|---|
| blank or whitespace-only | `FIELD_MISSING` (field `author`, once), `REVIEWER_COUNT_SHORT` once | 0 |
| `not recorded`, `not assigned` (any case, surrounding whitespace) | `AUTHOR_IDENTITY_INVALID` (field `author`) once, `REVIEWER_COUNT_SHORT` once | 0 |
| any other text (for example `Dr. A. B-Smith`, `not recorded yet`) | none from the author rule | unchanged 6.16 count |

- Reviewer-row errors (blank, `not assigned`, `not recorded`, duplicate) and summary mismatches are still reported next to the author and count errors. Review rows are kept as written. A placeholder author never produces `REVIEWER_IS_AUTHOR` noise, because a reviewer row equal to the placeholder is already `REVIEWER_NOT_RECORDED` or `REVIEWER_NOT_ASSIGNED` and a blank row is `REVIEWER_BLANK` before the author comparison.
- A complete exception lowers only the required count (the message ends "the approved exception needs N"). It never makes the author valid and never adds to the verified count.
- `reviewed` plus any non-`STATUS_` error for the sample (author, field, structural, selection, puzzle data, reviewer, summary, count, exception) gives `STATUS_REVIEWED_INVALID`. `not_reviewed` plus an invalid author gives the author and count errors and no status error.

## Tests (permanent, in `test_review_integrity`)

New functions: `_rvw_count_message`, `_rvw_assert_verified`, `_rvw_assert_no_status`, `_rvw_check_count_for` (helpers, lines 7790 to 7813 and 7927), `_rvw_test_author_identity` (7815), `_rvw_test_author_exceptions_and_status` (7936), `_rvw_test_author_read_only_and_order` (8037), `_rvw_test_real_authors` (8085). The four test functions are called in order right after `_rvw_test_status` (line 7384 onward). They assert exact code multisets and the verified count and requirement text of the one shortfall error, not only the presence of an author error. All use in-memory fixtures built from the real `BANK`.

| Case | Covered by |
|---|---|
| 1 blank author, FIELD_MISSING only for that cell, no author error, verified 0 | `""` and `"   "` in `_rvw_test_author_identity` |
| 2 `not recorded` AUTHOR_IDENTITY_INVALID, named sample/field | placeholder loop |
| 3 `not assigned` | placeholder loop |
| 4 case-insensitive | `NOT RECORDED`, `Not Assigned`, `nOt ReCoRdEd`; direct `_rvw_author_valid` cases |
| 5 surrounding whitespace | whitespace values in the loop, plus direct `_rvw_author_valid` calls (the record parser already trims cells, so the validator's own trimming needs direct tests) |
| 6 valid author, 3 valid reviewers passes | `Fake Author` and the names below with 3, 4 and 5 reviewers |
| 7 invalid author, 3 otherwise valid rows: verified 0 and REVIEWER_COUNT_SHORT | placeholder loop (`_rvw_assert_verified` 0 of 3) |
| 8 invalid author with 0, 1, 2 rows: one shortfall, no duplicate or contradictory errors | row_count loop; extra blank, `not assigned`, `not recorded` and repeated rows keep only their own reviewer-row error; summary mismatches kept; no `REVIEWER_IS_AUTHOR` |
| 9 complete exception (1 and 2) with 1, 2, 3 rows: required lowered, author not repaired, count stays 0 | `_rvw_test_author_exceptions_and_status`; also a blank author, and a valid author that the same exception does pass |
| 10 incomplete or ambiguous exception does not lower the required count | blank approval reference and count `3`, with valid and invalid authors (requirement text stays "needs 3") |
| 11 `reviewed` with invalid author is STATUS_REVIEWED_INVALID | `not recorded`, `not assigned`, padded `Not Recorded`, blank, and with a complete exception |
| 12 `not_reviewed` with invalid author: author and count errors, no status error | control with a valid author gives `STATUS_NOT_REVIEWED_COMPLETE`, the invalid author does not; no-status assertions throughout |
| 13 valid author with valid records unaffected | other samples keep zero errors when one sample has a bad author |
| 14 read-only | fixture rows, review rows, exception data, record and Notes text, passed bank and real `PuzzleBank.BANK` hashes unchanged; stored placeholder text still in the record |
| 15 determinism | three validations give identical errors in identical order; explicit order check (sample-table errors, then the Reviews-table error, then status errors) |
| names with spaces or punctuation | `Dr. A. B-Smith`, `Amina O'Neil (Nairobi)`, `not recorded yet`, `Not Assigned Person`, `x` are valid |
| real shipped records | `_rvw_test_real_authors` parses the real `docs/difficulty-review.md`, expects one `AUTHOR_IDENTITY_INVALID` and one `REVIEWER_COUNT_SHORT` for every sample whose author is a placeholder or blank, and an unchanged file hash |
| release check wiring | an invalid author fails exactly the author check, the count check and the status check (indexes 8, 3, 7), one result per check, and the new code is in exactly one check |

Existing 6.16 tests were not weakened or deleted. Changed expectations (one):

1. `_rvw_test_code_groups`: "every error code belongs to exactly one named check" now asserts 24 codes instead of 23, because one code was added. It did not assume a placeholder author was valid. No other existing expectation needed a change. `_rvw_test_files_and_real_records` is unchanged and passes, because its real-record assertions list structural, stale and selection codes and `AUTHOR_IDENTITY_INVALID` is not among them.

## Results after the change (final file, SHA-256 2C412C727D120ADF7CC36F458E92FC480C42568CAB17BDD069AE2DA7082F2E02)

| Run | Exit | Result | Duration | stderr |
|---|---|---|---|---|
| normal suite | 0 | `passed 1182, failed 0, skipped 1` | 112.7 s | 0 bytes |
| `-- --release` | 1 | `passed 1194, failed 6, skipped 0` | 108.1 s | 0 bytes |
| `-- --calibrate` | 0 | `passed 29, failed 0, skipped 0` | 3.0 s | 0 bytes |
| `--headless --path . --quit` | 0 | no output beyond the engine banner | 1 s | 0 bytes |

Normal suite: 1182 passed against the baseline 1044 (138 more checks), still 0 failed and 1 skipped. An earlier run of the same code before one added direct whitespace test gave 1181 passed (same exit 0, 129.3 s).

## Release behavior and remaining blockers

`-- --release` still exits 1. Six FAIL lines:

Expected human-record blockers (the records are unreviewed and were not edited):
1. Hint record, "every hint row is passed": 150 rows `not_reviewed`.
2. Hint record, "no reviewer is not assigned": 150 rows.
3. Difficulty record, "every sample row is reviewed": 25 rows `not_reviewed`.
4. Difficulty record, "reviewers are named and differ from authors": 25 rows reviewer `not assigned`.
5. Review integrity, "at least 3 independent reviewers or a complete approved exception": 25 `REVIEWER_COUNT_SHORT` (the same 25 samples as before, now with "0 valid independent reviewer(s)", and for the six below with the note that the author identity is not valid).
6. Review integrity, "sample author identity is recorded (task 6.17)": 6 `AUTHOR_IDENTITY_INVALID`, for the samples whose author is `not recorded` in the real table: `beginner-00`, `beginner-01`, `beginner-02`, `easy-01`, `easy-05`, `easy-06`. A person must name the real author in the record. Nothing was invented.

Implementation failures: none. The other review-integrity checks (ids, reviewer identities, summary, fields, BANK match, selection, status) PASS on the real records. The status check passes because every real sample is `not_reviewed` and has errors, so there is no `STATUS_NOT_REVIEWED_COMPLETE`.

## Mutation testing (disposable copies in `%TEMP%`)

Each mutation was applied to its own copy of the project (without `.git`) in `%TEMP%\afr617_mut_*` and the normal suite was run in that copy (seven in parallel, stderr 0 bytes each). The real project was not used for any mutation. Every mutation is detected.

| Mutation | Result |
|---|---|
| M1 count reviewers despite an invalid author (`.size() if author_valid else 0` to `.size()`) | passed 1127, failed 55 |
| M2 a complete exception rescues an invalid author (`author_valid or approved.has(sample)`) | passed 1164, failed 18 |
| M3 drop the placeholder check (`return not normalized.is_empty()`) | passed 1095, failed 81 |
| M4 case-sensitive matching (`author.strip_edges()`) | passed 1159, failed 23 |
| M5 skip whitespace trimming (`author.to_lower()`) | passed 1181, failed 1 (the direct `_rvw_author_valid` whitespace test) |
| M6 ignore author and count errors in the status count | passed 1127, failed 55 |
| M7 report the blank author as AUTHOR_IDENTITY_INVALID too | passed 1174, failed 8 |

Note: a first mutation round (before the direct whitespace test was added) showed M5 was not detected through record text, because the table parser trims cells. The direct `_rvw_author_valid` test was added and the whole round was repeated on the final file. The results above are from that second round. In the first round one unrelated failure ("a missing record file reads as empty text") appeared in the parallel runs because seven copies shared one temp file name. It is not in the final round and does not occur in the sequential real-project runs. Restoration: the copies were deleted (0 `afr617_mut_*` directories left), and the real `tests/run_tests.gd` was never mutated (hash below equals the post-implementation hash used for the final runs).

## Determinism, read-only, style

- `_rvw_validate` is still a pure function of the record text, Notes text and `BANK`. The new code only reads `row["author"]` and the existing `valid` sets, adds no state and no randomness. Tests 14 and 15 above check that inputs are unchanged and that repeated runs are identical.
- `tests/run_tests.gd`: 8442 CRLF line endings, 0 bare LF, 0 tabs, 0 non-ASCII characters, four-space indentation, no new debug `print`. Files are in-memory only. The existing temp-file test still removes its own `%TEMP%` files.

## SHA-256 after (unchanged except `tests/run_tests.gd`)

- `tests/run_tests.gd` 4DA4AB5A... to 2C412C727D120ADF7CC36F458E92FC480C42568CAB17BDD069AE2DA7082F2E02 (changed)
- `scripts/puzzle_bank.gd` 86FEC7678086CF072EFE3E06B8C916E7F1E0DCC18DE9F449F9CCCD0B695812C6 (same)
- `scripts/round_builder.gd` 28C60F3039714B1FCD0E220F1398AE989818599B2BDC5D51F66C8CBB2B4D6E39 (same)
- `scripts/main.gd` B06772B2D8E8B50FB15A3A15A9DCCAC31CCC3E0A3104BEDDCBE3BDA786142BF0 (same)
- `project.godot` 8020D23F44EBAD64450801A6904142A336D76E96287E77D6F6B3E47D442C1F0A (same)
- `docs/difficulty-review.md` 230BDF19194D9BAA4BA96C6162362E94DA4CD9850BC7B95A686C998B2800ADA8 (same)
- `docs/hint-review.md` 225DBCF6A55F06DFFAA19E833D4775C0EB02749AB6343C98EB52ED2365A0C8A3 (same)
- `design.md` BB4DC29D1DB792CA9CE7110F12E34A7944855259EC8D5F0A56BA55749E7D6921 (same)
- `requirements.md` 5EBA7B9616ED67C6AB02696C06653FC277EA56AC82576370DF53EBFD8DF092B9 (same)
- `tasks.md` A0FAB771DBF4AC2CF344EE3346574D10D917A4847B445B2F8DF567D067031550 (same)
- `tasks.meta.json` D995F20C8162187AE6A0AEB4D50D9F98388DA9F0820E2F230049CE3FF32DA9B2 (same)
- `tests/logs/task-6.6-evidence.md` 9E005F2F94A27D75C5358D6A3F4CBB7235B1E1E2643757FCCA91DB09D285A295, `task-6.7` E4DEB03C9104D0DC5E232D8A4D278A249F5E02C27F23487EAE9EE44C4C70014E, `task-6.8` 30A93A775778AD61F3BA9EC988DD7D6708E6CA2F508DB80771E6761EA46AEEDB, `task-6.16` D4B4E56BF66E11D37B6D938063FBC55844CFF463891AC31E9A8B90990C1E2CB1 (all same)

Every file above was hashed again after the final run and compared in full with the baseline hashes in `%TEMP%\afrimind_617_hash_before.txt`: all SAME except `tests/run_tests.gd`. The 30 files in `tests/logs/` other than this one were not touched.

## Git status

Before and after (apart from this new evidence file): ` M` design.md, requirements.md, tasks.md, tasks.meta.json, `tests/run_tests.gd`; `??` `tests/logs/task-6.16-evidence.md`, `task-6.6-evidence.md`, `task-6.7-evidence.md`, `task-6.8-evidence.md`. After: the same set plus `?? tests/logs/task-6.17-evidence.md`. Nothing staged. HEAD unchanged (`f31dad47...`).

## Limitations

- This proves the validator reports invalid authors and enforces the counting rule. It does not prove any person identified an author or reviewed a puzzle. The task 15 human gate still applies, and `-- --release` stays red until a person fills in the authors and reviews.
- Only a literal `not recorded` or `not assigned` (after trim and lower-case) is a placeholder. Other values such as `unknown` or `n/a` are valid authors by the approved policy.
- The six `not recorded` authors are in `docs/difficulty-review.md`, which this task does not edit.
- The first mutation round ran seven copies in parallel and shared one `%TEMP%` file name, which caused one unrelated failure in that round only (described above).
