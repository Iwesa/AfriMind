# Task 6.8 evidence: release-mode review-record checks

Added the release-mode checks (`-- --release`) and their self-tests to `tests/run_tests.gd`. Only `tests/run_tests.gd` and this evidence file were changed. No production code, `BANK`, puzzle data, rubric, ratings, hints, translations, review records, steering docs, `project.godot`, `tasks.md` checkboxes or `tasks.meta.json` were touched. Nothing was staged, committed, amended, stashed, reset or pushed. This task does not start Gate 2 (task 7), later tasks or any human review, and does not claim the release gate or project is release-ready.

Project root: `C:\Users\ProH\Desktop\Projects\AfriMind`.
Godot: `C:\Users\ProH\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe` (v4.8.stable.official.6b1d9928d). Runs were started from the project root with `Start-Process -Wait -PassThru`, stdout and stderr to separate files, as background processes that waited for Godot to exit so the Summary prints.

## Prerequisites confirmed
- Task 6.5 and 6.7 complete, so both records exist. `docs/difficulty-review.md` (v2, 25 sample rows) and `docs/hint-review.md` (v2, 150 rows). Both are the real blank records: every row `not_reviewed`, every reviewer `not assigned`.
- Baseline: full suite `passed 826, failed 0, skipped 1` (the skip is the release-checks placeholder), matching the task-6.6/6.7 evidence.

## Branch and commit
- Branch `main`, HEAD `f31dad4` ("Add 75-puzzle bank, rubric v2 revision, option rebuild, level descriptions and review records"), equal to `origin/main`.

## Acceptance criteria (tasks.md 6.8; requirements 13.7, 13.8, 14.3, 14.4; design.md lines 386, 1082 incl. the v2 note)
The checkers are pure functions `_rel_check_hint_record(text, bank)` and `_rel_check_difficulty_record(text, bank)` that take the record text (or a path, via `_rel_read`) and the bank, so they run against both the real records and prepared fake records. Each returns one `{name, problems}` result per named check; release mode prints a PASS/FAIL line for each.

Hint record, fails unless:
- 150 rows, one per puzzle and language (also rejects duplicates, missing coverage and malformed rows) — check `150 hint rows`.
- every `hint_text` matches `BANK` (`hint` for `en`, `hint_sw` for `sw`, compared with `strip_edges`) — check `every hint_text matches BANK`.
- every hint row is `passed` — check `every hint row is passed`.
- English reviewers differ from authors (case-insensitive; `sw` rows are out of this check, matching requirement 13.4/13.5 split) — check `English reviewers differ from authors`.
- no reviewer is `not assigned` (or empty) — check `no reviewer is not assigned`.

Difficulty record, fails unless:
- at least 5 sample rows per level — check `at least 5 sample rows per level`.
- the lowest and highest `d` of each level (taken from `BANK`) are sampled — check `lowest and highest d of each level are sampled`.
- every sample row is `reviewed` — check `every sample row is reviewed`.
- reviewers are named (parsed from the `reviewers` column, split on `;`/`,`) and each differs from the author, and none is `not assigned` — check `reviewers are named and differ from authors`.

A normal run reports the release checks as skipped (`SKIP release checks: not requested (use -- --release)`). Release mode exits non-zero on any failure, zero only when all pass, and prints the PASS/FAIL lines so the checks demonstrably ran.

## Files changed
- `tests/run_tests.gd`: replaced the `_run_release_checks` placeholder with the real implementation (reader `_rel_read`, robust markdown-table parser `_rel_parse_table` handling LF/CRLF and ignoring other tables and prose, `_rel_check_hint_record`, `_rel_check_difficulty_record`, PASS/FAIL reporting). Added `test_release_checks()` (registered in `_run_all_tests` after `test_v2_shipped_bank_calibration()`) with fake-record builders, mutation cases, on-disk round-trip in `%TEMP%`, and real-record structure checks. Four-space indentation, no tabs, CRLF kept consistent (6776 CRLF / 6776 LF, 0 tabs).
- `tests/logs/task-6.8-evidence.md`: this file (new).

## Commands, exit codes, counts, durations, stderr
stderr was 0 bytes on every run listed below. (One early load check run in a foreground tool call was cut off by the tool and printed engine teardown errors; it was discarded and the load check was re-run as a background process, which is the run recorded here.)

| Run | Command (args after the exe, cwd = project root) | Exit | Result | stdout lines | Duration |
|---|---|---|---|---|---|
| Baseline normal | `--headless --path . --script res://tests/run_tests.gd` | 0 | `Summary: passed 826, failed 0, skipped 1` (skip = placeholder) | 859 | 109 s |
| Baseline release | `... -- --release` | 1 | `FAIL release checks: release checks not implemented yet (task 6.8)`; `Summary: passed 826, failed 1, skipped 0` | 859 | 163 s |
| Baseline calibrate | `... -- --calibrate` | 0 | `Summary: passed 29, failed 0, skipped 0` | 47 | 3 s |
| Baseline load | `--headless --path . --quit` | 0 | engine banner only, no script error | 2 | 2 s |
| Final normal | `--headless --path . --script res://tests/run_tests.gd` | 0 | `Summary: passed 878, failed 0, skipped 1` (skip = release checks SKIP) | 911 | 128 s |
| Final release | `... -- --release` | 1 | real blank records FAIL (see below); `Summary: passed 883, failed 4, skipped 0` | 920 | 102 s |
| Final calibrate | `... -- --calibrate` | 0 | `Summary: passed 29, failed 0, skipped 0` (unchanged) | 47 | 3 s |
| Final load | `--headless --path . --quit` | 0 | engine banner only, no script error | 2 | 1 s |

### Final `-- --release` output (checks ran; real blank records fail, exit 1)
```
Release mode: checking res://docs/hint-review.md and res://docs/difficulty-review.md
PASS Release: hint record: 150 hint rows, one per puzzle and language
PASS Release: hint record: every hint_text matches BANK
FAIL Release: hint record: every hint row is passed: 150 problem(s). First: beginner-00-en: review_status is 'not_reviewed'; ...
PASS Release: hint record: English reviewers differ from authors
FAIL Release: hint record: no reviewer is not assigned: 150 problem(s). First: beginner-00-en: reviewer is 'not assigned'; ...
PASS Release: difficulty record: at least 5 sample rows per level
PASS Release: difficulty record: lowest and highest d of each level are sampled
FAIL Release: difficulty record: every sample row is reviewed: 25 problem(s). First: beginner-00: review_status is 'not_reviewed'; ...
FAIL Release: difficulty record: reviewers are named and differ from authors: 25 problem(s). First: beginner-00: reviewer is 'not assigned'; ...
Summary: passed 883, failed 4, skipped 0
```
This is the required behavior: the real records are blank, so the status and reviewer checks fail and release mode exits non-zero. The structure checks (row count, hint_text match, 5 per level, extremes sampled) pass because the records are structurally complete; only the human-review state is missing.

## Baseline vs final (every difference explained)
- Normal suite: 826 -> 878 passed, skipped 1 unchanged, failed 0 unchanged. The +52 passes are the new `test_release_checks()` self-tests (fake records pass, each mutation detected, on-disk round-trip, missing-file, and the real-record structure checks). The one skip is still the release checks, but now its message is `release checks: not requested (use -- --release)` from the real implementation instead of the placeholder path (same skip semantics and count).
- Release mode: baseline failed 1 (placeholder) at exit 1; final failed 4 at exit 1. The failures are now the four real review-state checks on the blank records, and the eight release PASS/FAIL lines show the checks actually ran (`passed 883`). Exit code unchanged (non-zero).
- Calibrate: 29 passed, unchanged.
- Load: unchanged (exit 0, no script error).

## Negative / mutation tests (all in-memory or in `%TEMP%`; the real records were never edited)
Each case asserts that exactly the expected check(s) failed on a fake all-passing record, verified in the final normal run (all PASS):

Hint record: 149 rows, 151 rows, one-puzzle-twice-one-missing, extra-cell row (all -> row count); English hint_text changed, Kiswahili row holding English text, Kiswahili hint_text changed (all -> hint_text); one `not_reviewed`, one `changes_requested` (-> passed); English reviewer == author, same in other letter case (-> differ), Kiswahili reviewer == author (-> none, correctly outside the check); English/Kiswahili reviewer `not assigned`, empty reviewer (-> not assigned); blank-shaped record (-> status + reviewer); empty text and other-table-only (-> every check). CRLF variant passes. On-disk round-trip passes, missing file fails every check.

Difficulty record: 4 rows in one level, same puzzle twice (-> row count); a whole level missing (-> row count + extremes); lowest-d missing, highest-d missing (-> extremes); one `not_reviewed` (-> reviewed); only reviewer == author, author among several (other case/comma), reviewer `not assigned`, empty reviewers (-> reviewers); blank-shaped record (-> reviewed + reviewers); empty text and reviews-table-only (-> every check). CRLF variant passes. On-disk round-trip passes, missing file fails every check.

A first final run exposed a brittle self-test assumption (it assumed the beginner fake sample always had two "middle" `d` rows; it had one). Fixed by picking the first level with two middle rows instead of hardcoding beginner. The fix was re-run: final normal suite `passed 878, failed 0`.

## Hashes (SHA-256)
Changed (expected):
- `tests/run_tests.gd`: before `2BB41E22...35F0B4`, after `B87146AF039D194D3E44A86A443ED1DCE8CDB6E9C0EE9AE21772F38D21D6DD80`.

Unchanged (verified before and after):
- `docs/hint-review.md`: `225DBCF6A55F06DFFAA19E833D4775C0EB02749AB6343C98EB52ED2365A0C8A3`
- `docs/difficulty-review.md`: `230BDF19194D9BAA4BA96C6162362E94DA4CD9850BC7B95A686C998B2800ADA8`
- `scripts/puzzle_bank.gd`: `86FEC7678086CF072EFE3E06B8C916E7F1E0DCC18DE9F449F9CCCD0B695812C6`
- `scripts/round_builder.gd`: `28C60F3039714B1FCD0E220F1398AE989818599B2BDC5D51F66C8CBB2B4D6E39`
- `scripts/main.gd`: `B06772B2D8E8B50FB15A3A15A9DCCAC31CCC3E0A3104BEDDCBE3BDA786142BF0`
- `project.godot`: `8020D23F44EBAD64450801A6904142A336D76E96287E77D6F6B3E47D442C1F0A`
- `.kiro/.../tasks.md`: `7CDC9B242B848265D893E802DA1310FA2FFCEA41DDDA72C56B1B6F3653AACD01`
- `.kiro/.../tasks.meta.json`: `351F050263C6AC574A6FAD9D308E9F28DF533CD68F5C9B3A408ACD0BED91EA03`

## Temp and process hygiene
- Disposable fake-record files `afrimind_release_selftest_hint.md` / `_difficulty.md` are written to `OS.get_temp_dir()`, read back, then removed inside `test_release_checks` (a self-test asserts their removal). After all runs, `%TEMP%` has 0 files matching `afrimind_release_selftest*`.
- No Godot process remained after the runs (0).

## Git status (before and after this task)
Before:
```
 M .kiro/specs/number-challenge-difficulty-system/tasks.md
 M .kiro/specs/number-challenge-difficulty-system/tasks.meta.json
 M tests/run_tests.gd
?? tests/logs/task-6.6-evidence.md
?? tests/logs/task-6.7-evidence.md
```
After (same, plus this new evidence file; nothing staged or committed):
```
 M .kiro/specs/number-challenge-difficulty-system/tasks.md
 M .kiro/specs/number-challenge-difficulty-system/tasks.meta.json
 M tests/run_tests.gd
?? tests/logs/task-6.6-evidence.md
?? tests/logs/task-6.7-evidence.md
?? tests/logs/task-6.8-evidence.md
```
Pre-existing uncommitted work (`tasks.md`, `tasks.meta.json`, `tests/run_tests.gd`, `tests/logs/task-6.6-evidence.md`, `tests/logs/task-6.7-evidence.md`) is preserved; `tasks.md` and `tasks.meta.json` hashes are byte-for-byte unchanged by this task.

## Checks not run / limitations
- No human review, native-speaker check, Android export or device test was done or claimed.
- The release-mode checks prove each record is complete, current and matches `BANK`. They cannot prove a real person did the review; the human gate in task 15 still applies.
- design.md line 1082's v2 note also mentions checking `answer` and extra per-sample "review rows". This task implements exactly the criteria enumerated in the tasks.md 6.8 line (row count, hint_text==BANK, hint passed, English reviewer != author, no reviewer `not assigned`; difficulty >=5 per level incl. lowest/highest d, every row reviewed, reviewer != author). The task line is authoritative and says not to infer criteria beyond it, so the extra design.md v2-note items were not added. The reader is path/text-based so those can be added later without restructuring if the user wants them.
- `-- --release` is expected to keep failing until the human reviews of task 15 are recorded; that is the intended gate behavior, not a defect.
- Gate 2 (task 7), later tasks and human reviews were not started.
