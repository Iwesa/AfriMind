# Task 7 evidence: Validation gate 2 (bank validation, rubric and lint)

Decision: **Gate 2 PASSES** on everything observed in this run. No blocker was found. Task 7 was not marked completed by this run (the orchestrator does that).

Only this evidence file was created. No production script, `BANK`, test, review record, spec file, `project.godot` or earlier evidence file was changed (hashes below, before and after equal). Nothing was staged, committed, pushed, reset, cleaned or stashed. No human review is done or claimed.

All results below were obtained in this run (nothing is carried over from earlier evidence) unless marked "earlier evidence".

Godot: `C:\Users\ProH\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe` (v4.8.stable.official.6b1d9928d). Each run used `Start-Process -Wait -PassThru` with stdout and stderr in separate files, working directory the project root.

## Phase 1: state at start

- Branch `main`, HEAD `e6eb45edff315055b4356de87eb19052701df1ca`.
- Initial `git status --porcelain=v1 -uall`: ` M .kiro/specs/number-challenge-difficulty-system/tasks.md` and ` M .kiro/specs/number-challenge-difficulty-system/tasks.meta.json`. Nothing else. The `tasks.md` change is `- [ ] 7.` to `- [-] 7.` and the `tasks.meta.json` change is one added execution record. Both were left as found.
- Task statuses in `tasks.md`: Task 6 and all of 6.1 to 6.17 `[x]`; Task 7 `[-]` (in progress); 10.1 `[ ]`; 15.5 `[ ]`. Not started: 10.1 and later.
- Bank: 75 puzzles. beginner 15, easy 15, intermediate 15, advanced 15, expert 15.

## Spec versus request (discrepancies)

- Task 7 text (authoritative): `validate_bank()` has no errors for 75 puzzles; `rubric_rating` equals `d`; rating bounds, monotonicity and progression tests pass; `lint_hints` has zero warnings; validation, read-only and separation tests pass. It contains no RoundBuilder requirement. The RoundBuilder checks (10 unique puzzles, valid level members, non-decreasing difficulty, deterministic seeded rounds) are extra, from the request, and are reported separately in section D. Gate 2 pass/fail was decided on the Task 7 list only.
- Task 7 does not name the test functions. Mapping used: bounds = Property 13 (v2); monotonicity = Property 14 (v2); progression = `Bank mean d rises strictly` and `Shipped calibration: every d of a level is above every d of the level before it`, plus `-- --calibrate`; validation = Property 3, Property 4 and `Validator case` tests; read-only = Property 11; separation = Property 12.
- Task 5.15/5.16 text still describes the v1 "Length modifier". The running Properties 14 and 15 are the v2 versions revised by task 6.11. This is a wording lag in older task text, not a test failure.
- "Existing lint check" reports one combined count. The request asks for English and Kiswahili separately, so an independent probe was used (section C).
- "No stale results": no earlier output was reused. The only earlier-evidence reference is the Task 6.17 expected baseline (1044 tests, 1182 now), shown for context.

## Phase 2: baseline (before any action, no file changed)

| Command | Exit | Passed | Failed | Skipped | stderr bytes | Elapsed |
|---|---|---|---|---|---|---|
| `godot --headless --path . --quit` | 0 | n/a | n/a | n/a | 0 | 6 s |
| `godot --headless --path . --script res://tests/run_tests.gd -- --calibrate` | 0 | 29 | 0 | 0 | 0 | 3 s |
| `godot --headless --path . --script res://tests/run_tests.gd` | 0 | 1182 | 0 | 1 | 0 | 101 s |

Load output: only the engine banner, no parse or runtime error.

## Phase 5: final run (after the mutation test, same commands)

| Command | Exit | Passed | Failed | Skipped | stderr bytes | Elapsed |
|---|---|---|---|---|---|---|
| `godot --headless --path . --quit` | 0 | n/a | n/a | n/a | 0 | 1 s |
| `... --script res://tests/run_tests.gd -- --calibrate` | 0 | 29 | 0 | 0 | 0 | 3 s |
| `... --script res://tests/run_tests.gd` | 0 | 1182 | 0 | 1 | 0 | 101 s |
| probe (section A to D) | 0 | PROBE_RESULT fails=0 | | | 0 | 3 s |

Note on one tool glitch: one batched shell call returned no output while `--quit` was running. Its leftover `fin_load.err.txt` (3973 bytes of engine shutdown "Unreferenced static string" noise) came from that interrupted run. The load check was then re-run alone and gave exit 0, stderr 0. The 3973-byte file was overwritten and is not used.

## Phase 3: real shipped bank

Method: the normal runner (existing tests) plus an independent read-only probe script `%TEMP%\afri7\probe.gd`, run with `--script` from outside the repo. The probe loads `res://scripts/puzzle_bank.gd` and `res://scripts/round_builder.gd`, calls the real functions, and compares `var_to_str(PuzzleBank.BANK)` before and after (unchanged in every run). It is not part of the repository.

### A. Bank validation

- `validate_bank()` returned **0 errors**. Count 75: beginner 15, easy 15, intermediate 15, advanced 15, expert 15.
- Runner checks: `Shipped bank has exactly 15 puzzles in each of the 5 levels` PASS; `Shipped bank: validate_bank() reports no NEAR_DUPLICATE, no TOO_FEW_TERMS and no other error` PASS; `v2 lint the shipped bank has zero validation errors` PASS.
- No real-bank check was skipped. The Property 1 and Property 2 `real bank` checks ran for all five levels (10 PASS). The only skip in the normal run is `release checks: not requested (use -- --release)`, which is a Gate 6 item, not Gate 2.
- Validation is read-only: `BANK` identical before and after (probe), and runner `Property 11 BANK is identical before and after the full run` PASS.

### B. Rubric, bands, progression

- Stored `d` equals `rubric_rating(terms, rule)` for **75 of 75**, mismatches none (probe). Runner: `Shipped bank: rubric_rating, the test-local reference and the stored d agree for all 75 puzzles` PASS; calibrate precondition PASS.
- Every rating is inside its level band (bands 1-4, 5-8, 9-12, 13-16, 17-20): out of band none.
- Per-level distribution (probe, matches the runner's `Shipped calibration ... d counts` checks):

| Level | Band | Min | Max | Mean | d counts | Largest share |
|---|---|---|---|---|---|---|
| beginner | 1-4 | 1 | 4 | 2.067 | 1:5, 2:5, 3:4, 4:1 | 33.3% |
| easy | 5-8 | 5 | 8 | 6.733 | 5:2, 6:3, 7:7, 8:3 | 46.7% |
| intermediate | 9-12 | 9 | 11 | 10.067 | 9:4, 10:6, 11:5 | 40.0% |
| advanced | 13-16 | 14 | 16 | 15.133 | 14:3, 15:7, 16:5 | 46.7% |
| expert | 17-20 | 17 | 20 | 18.533 | 17:2, 18:5, 19:6, 20:2 | 40.0% |

- Level means rise strictly (2.067, 6.733, 10.067, 15.133, 18.533). Every d of a level is above every d of the level before. Each level has at least 3 distinct d (4, 4, 3, 3, 4), none above 60 percent, Intermediate, Advanced and Expert use at least 2 rule ids.
- `-- --calibrate`: 29 PASS, 0 FAIL, including 5 levels x 200 seeded rounds of 10 from the real `RoundBuilder.build_round`, read unsorted.
- Runner groups (all FAIL 0): Property 13 (rubric bounds) 25 PASS; Property 14 (monotonicity) 43 PASS; Property 15 (term count) 24 PASS; `Shipped` 40 PASS; `Rubric v2` worked examples and tier order PASS.

### C. Hint lint on the real bank

| Language (field) | Warnings, `lint_hints(puzzle, level)` | Warnings, `lint_hints(puzzle)` without level |
|---|---|---|
| English (`hint`) | 0 | 0 |
| Kiswahili (`hint_sw`) | 0 | 0 |

- 75 puzzles linted, no warning of any other field. Runner: `v2 lint the shipped bank has zero warnings when linted with each puzzle's level (75 puzzles)` PASS. No allow-list, no weakened rule and no excluded record was used.
- Separation and read-only: Property 12 44 PASS (including `shipped bank: validate_bank() and validate_puzzle have no HINT_ code and lint_hints has only HINT_ codes (75 puzzles)`), Property 11 17 PASS.

### D. Extra RoundBuilder checks (request only, not part of the Task 7 pass/fail)

Real `RoundBuilder.build_round(level, 10, rng)` on the real bank, 5 levels x 300 seeds (1 to 300), 1500 rounds, each also rebuilt with a second generator of the same seed.

- 10 puzzles in every round: pass.
- 10 unique puzzles (by `terms`): pass.
- Every puzzle is a member of the requested level's pool: pass.
- `d` non-decreasing in the order returned (no sorting in the probe): pass.
- Same seed gives an identical round (`var_to_str` equal): pass for all 1500.
- Variety: 300 different round orders for each of the 5 levels (300 seeds).
- Editing a returned puzzle does not change `BANK`: pass.
- Problems found: 0.
- Not tested here: gameplay wiring (task 10), UI.

### E. Tests of Tasks 6.5, 6.6, 6.8, 6.16 and 6.17

- 6.5: `-- --calibrate` 29 PASS, 0 FAIL (this run).
- 6.6 shipped-bank tests: `Shipped` 40 PASS, `v2 lint` 83 PASS, `Property 1/2 real bank` 10 PASS (this run).
- 6.8 release-record self-tests: `Release self-test` 52 PASS, 0 FAIL (this run).
- 6.16 and 6.17 integrity and author-identity self-tests: `Review integrity self-test` 304 PASS, 0 FAIL (this run).
- The real record checks in `-- --release` (Gate 6) were **not run** in this task. Earlier evidence (6.17) says they fail on the unreviewed records, which is expected and outside Gate 2.

## Phase 4: implementation

None required. No change was made, so there was no content change to propose.

## Mutation test (disposable copy, removed)

A copy of the project (without `.git`) was made at `%TEMP%\afri7\mutant`. Two edits were made in the copy only: `beginner[0]` stored `d` 1 changed to 2 (still inside its band), and the `beginner[2]` English hint changed to "Subtract 10 each time to reach 60." (contains the answer).

- Probe on the copy: `validate_bank()` 0 errors (the validator checks the band, not rubric agreement, as designed), rubric mismatch `beginner[0] stored=2 rubric=1` found, lint `HINT_CONTAINS_ANSWER` on `beginner[2]` hint found.
- `-- --calibrate` on the copy: exit 1, 6 passed, 1 failed (`stored d equals rubric_rating ... beginner[0] d=2 rubric_rating=1`).
- Normal run on the copy: exit 1, 1163 passed, 19 failed, including the rubric agreement, shipped lint, shipped calibration and distribution checks.
- The copy was deleted (`Test-Path` returned False). The real tree was not touched (hash comparison below).

## Skipped

1 skip, in the normal run: `release checks: not requested (use -- --release)`. Explanation: release checks need the human review records and are the Gate 6 check (task 15.5). Same single skip as in the earlier baseline. Calibrate mode: 0 skipped.

## Files changed and hashes

Files changed by this task: `tests/logs/task-7-evidence.md` (new, untracked; its hash is given in the report to the orchestrator because a file cannot contain its own hash).

SHA-256 before and after were identical for each file below (comparison difference count 0):

```
2C412C727D120ADF7CC36F458E92FC480C42568CAB17BDD069AE2DA7082F2E02 tests/run_tests.gd
B06772B2D8E8B50FB15A3A15A9DCCAC31CCC3E0A3104BEDDCBE3BDA786142BF0 scripts/main.gd
86FEC7678086CF072EFE3E06B8C916E7F1E0DCC18DE9F449F9CCCD0B695812C6 scripts/puzzle_bank.gd
28C60F3039714B1FCD0E220F1398AE989818599B2BDC5D51F66C8CBB2B4D6E39 scripts/round_builder.gd
8020D23F44EBAD64450801A6904142A336D76E96287E77D6F6B3E47D442C1F0A project.godot
638FC60CA1BE286EFB9CD5626B0492959D56CC30CAF13B5528E8CED5FA42564E docs/design-system.md
230BDF19194D9BAA4BA96C6162362E94DA4CD9850BC7B95A686C998B2800ADA8 docs/difficulty-review.md
225DBCF6A55F06DFFAA19E833D4775C0EB02749AB6343C98EB52ED2365A0C8A3 docs/hint-review.md
BB4DC29D1DB792CA9CE7110F12E34A7944855259EC8D5F0A56BA55749E7D6921 design.md (spec)
5EBA7B9616ED67C6AB02696C06653FC277EA56AC82576370DF53EBFD8DF092B9 requirements.md (spec)
3B87E862886E0B1489C998CC9BA4BDA346DFE99B39E610651AC7AA3AE9718E73 tasks.md (spec, already modified on entry)
EEFD6A4DF426FB53918F534E10B3E3C339E796EB0300035D714F6F92A14C38F1 tasks.meta.json (spec, already modified on entry)
```

## Final git status

Branch `main`, HEAD `e6eb45edff315055b4356de87eb19052701df1ca` (unchanged). Status before writing this file: ` M tasks.md`, ` M tasks.meta.json` (both pre-existing). After this file: those two plus `?? tests/logs/task-7-evidence.md`.

## Unresolved defects

None found for Gate 2. Open items outside Gate 2 (earlier evidence, not rechecked here): the human hint and difficulty reviews remain `not_reviewed`, so `-- --release` (task 15.5) is expected to fail until they are done. Kiswahili text is pending native-speaker review.

## Not run

- `-- --release` (Gate 6, not part of Gate 2).
- Any UI, gameplay, device or Android check (not part of Gate 2; task 10 and later were not started).
