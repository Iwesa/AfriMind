# Task 5.5 evidence (Property 4: Duplicate questions are rejected, by equal `terms`)
Validates: Requirements 3.6.
Godot: `C:\Users\ProH\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe` (v4.8.stable.official.6b1d9928d). Run from the project root via `Start-Process -Wait -PassThru` with stdout and stderr redirected to files.

## Property (design.md, not redefined)
"For any generated bank in which two puzzles of one level share the same `terms`, `validate_bank` returns at least one `DUPLICATE_TERMS` error, and for a bank with all-distinct `terms` per level it returns none."

## What `test_property_4_duplicate_terms()` checks (tests/run_tests.gd)
Banks are generated with the Property 3 puzzle generator (`_p3_make_puzzle`), 2 to 6 puzzles per level, all five levels, distinct terms per level, validated with `validate_bank(bank, per_level)`. 100 seeded banks per check (`ITERATIONS`).
- Distinct terms: no errors of any kind, so no `DUPLICATE_TERMS`.
- Duplicate in one level: a puzzle is replaced by a copy of another puzzle of the same level. Four scenarios rotate (adjacent, first and last, random positions, same terms with options order, hints and rating changed). The copy goes to the later or the earlier position on alternate banks. Expected: at least one `DUPLICATE_TERMS`, for that level, field `terms`, index equal to one of the two positions, and no other error code.
- Same terms in two different levels: not a duplicate, no errors (rating adjusted into the target band).
- A duplicate in every level at once: reported for all five levels.
- `validate_bank` does not modify its argument and gives the same result twice.
- Fixed examples: `[2, 4, 6, 8]` with `[2, 4, 6, 8, 10]` in one level is not a duplicate. Three puzzles with the same terms give at least one `DUPLICATE_TERMS`.
- Registered after `test_property_3_validator()`. No production code, puzzle content, rubric constant or project.godot change.

## Command 1: `godot_console.exe --path . --headless --script res://tests/run_tests.gd`
exit code: 0. stderr: empty (0 bytes).
Counts: PASS 52, FAIL 0, SKIP 11. `Summary: passed 52, failed 0, skipped 11`.
The 8 new Property 4 lines, all PASS:
```
PASS Property 4 bank with distinct terms per level has no errors (100 banks)
PASS Property 4 two puzzles of one level with equal terms give DUPLICATE_TERMS (100 banks)
PASS Property 4 generator coverage (adjacent, first and last, random positions, other fields differ)
PASS Property 4 equal terms in different levels are not duplicates (100 banks)
PASS Property 4 a duplicate in every level is reported for every level (100 banks)
PASS Property 4 validate_bank is read-only and deterministic
PASS Property 4 example: [2, 4, 6, 8] and [2, 4, 6, 8, 10] are not duplicates
PASS Property 4 example: three puzzles with the same terms give at least one DUPLICATE_TERMS
Property 4: 100 banks per check, 31 non-adjacent duplicate positions
```
The 11 SKIPs are unchanged by this task: Property 1 and 2 real-bank checks for five levels each (bank has fewer than `TOTAL_QUESTIONS` puzzles, task 6) and `release checks` (not requested). Skips are not passes. The Properties 1 to 3 PASS lines are the same lines as before (44 PASS before plus 8 new = 52). The earlier 44 PASS count was not re-measured on the old file in this run.

## Command 2: `godot_console.exe --path . --headless --quit`
exit code: 0. stderr: empty (0 bytes). stdout: `Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org`.

## Mutation checks (production `scripts/puzzle_bank.gd` temporarily edited, then restored from saved bytes; `git status` afterwards shows the file unmodified)
| Mutation of the duplicate check in `validate_bank` | Result | Failing Property 4 checks |
|---|---|---|
| M1 detection disabled (`pool[j]["terms"] == puzzle["terms"]` replaced by `false`) | exit 1, passed 49, failed 3 | equal terms give DUPLICATE_TERMS; duplicate in every level; three-puzzle example |
| M2 compares only the first term | exit 1, passed 48, failed 4 | distinct terms no errors; equal terms; different levels; `[2,4,6,8]` vs `[2,4,6,8,10]` example |
| M3 compares only the adjacent previous puzzle | exit 1, passed 50, failed 2 | equal terms (first and last); duplicate in every level |
| M4 every pair reported as duplicate (`true`) | exit 1, passed 48, failed 4 | distinct terms no errors; equal terms; different levels; extension example |
All four mutations were detected. A cross-level false positive (comparing across levels) was not mutated as a separate case. M2 and M4 fail the cross-level check only because they also flag within-level pairs.
A first attempt at the mutation run was interrupted by the tool and left M3 in `scripts/puzzle_bank.gd`. It was restored with `git checkout -- scripts/puzzle_bank.gd` (the file had no earlier change, per `git status`) before the final runs. The final git status shows it unmodified.

## Review
`git diff --numstat`: tests/run_tests.gd 184 added, 0 removed. File is CRLF throughout (971 CR, 971 LF), no BOM, no tabs, no trailing whitespace. No untracked files in the project. Temporary scripts and outputs are under `%TEMP%`, outside the project. `tasks.md` and `tasks.meta.json` were already modified before this task and were not touched by it.

## Not run
Release mode (`-- --release`, task 6.8). Godot editor and Android checks (not applicable to this test-only task).
