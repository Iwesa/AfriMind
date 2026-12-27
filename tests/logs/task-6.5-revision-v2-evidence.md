# Task 6.5 revision v2 evidence

This file records the controlled v2 revision (tasks 6.9 to 6.14). Each step appends its own section. No human review is claimed anywhere in this file.

## Step 1 (task 6.9): spec revision and v1 baseline

### Approval and rationale

- **Approved by:** the user, 24 December 2026.
- **Basis:** the analytical report "Puzzle Difficulty Calibration - Google Gemini.pdf" (10 pages), read in full from the `pdftotext -layout` extraction at `%TEMP%\v2rpt\report.txt`. The report is advice, not authority. Its claims were checked against `scripts/puzzle_bank.gd`, `scripts/main.gd` and `docs/difficulty-review.md` (results below).
- **Why:** the v1 rubric rated round steps as harder than unround ones, rated the displayed terms instead of the answer, rewarded fewer clues on multi-step rules (Length modifier) and placed famous sequences by family only. The bank also has near-duplicates, answer options with the answer always in the middle two positions, a hint-lint deadlock and two validator reporting defects.
- **Scope of task 6.9:** documentation only. Changed: `requirements.md`, `design.md`, and this new evidence file. Not changed: any code, `BANK`, tests, `main.gd`, `docs/difficulty-review.md`, `project.godot`, `tasks.md` (checkboxes untouched, file untouched). Nothing staged or committed. No destructive git command.

### Baseline (recorded before any edit)

- No Godot or mutate process was running before the runs (checked with `Get-Process`).
- `git status --short`:
  ```
   M .kiro/specs/number-challenge-difficulty-system/tasks.md
   M .kiro/specs/number-challenge-difficulty-system/tasks.meta.json
   M scripts/main.gd
   M scripts/puzzle_bank.gd
   M tests/run_tests.gd
  ?? docs/difficulty-review.md
  ?? tests/logs/task-6.2-evidence.md
  ?? tests/logs/task-6.3-evidence.md
  ?? tests/logs/task-6.4-evidence.md
  ?? tests/logs/task-6.5-evidence.md
  ?? tests/logs/task-8.1-evidence.md
  ?? tests/logs/task-8.2-evidence.md
  ?? tests/logs/task-8.3-evidence.md
  ```
- SHA-256 before any edit (all expected values given in the task matched):

  | File | SHA-256 | Expected match |
  |---|---|---|
  | scripts/puzzle_bank.gd | AA7132B1DC0820B664D4F1B07E7E6F7B012FD7C43B8B94B973480A774FE1528F | yes |
  | scripts/main.gd | 484D7E5C467D463C977790A64BA71355750CA9970EC1991594EEBA4C13023F67 | yes (includes the user's Kiswahili edits) |
  | scripts/round_builder.gd | 28C60F3039714B1FCD0E220F1398AE989818599B2BDC5D51F66C8CBB2B4D6E39 | yes |
  | tests/run_tests.gd | D1D6B6E611A58E160263EAFF269B2E2B27842A5D226B8730E72A7BB7098C8FB1 | yes |
  | project.godot | 8020D23F44EBAD64450801A6904142A336D76E96287E77D6F6B3E47D442C1F0A | yes |
  | docs/difficulty-review.md | 0A8819AC9C5D222C47B1CF6DE136EB2A4D24930F1A0B851234B7044C970B94AA | recorded |
  | requirements.md | E3701E04729D7B75EBD52071218AFC26FB8AAF1CE23B0F9B9A3E4D7C544E392C | recorded |
  | design.md | 27DFC1D8D5412A4D512E73D5361DD3F978AFA1FCEFF6836008CCAA0173C66D6C | recorded |
  | tasks.md | ACECD788DD83801C60839FB32349EAAAFCD0431B4B9B54752E3FEC506AD91120 | recorded |

- Line endings checked before editing: every file above uses CRLF only, UTF-8 without BOM.
- Godot: `C:\Users\ProH\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe` (v4.8.stable.official.6b1d9928d), project root, foreground, stdout and stderr to separate files.
- **Full suite** (`--headless --path . --script res://tests/run_tests.gd`): exit code 1, stderr 0 bytes, 615 stdout lines, Summary line present: `Summary: passed 594, failed 1, skipped 1`. The reference was 595 / 0 / 1. The one failure, verbatim:
  ```
  FAIL Localization parity: required key about_body exists in en and sw with the design.md text: Kiswahili text is 'AfriMind ni michezo ya kufikirisha inayokusaidia kujifunza na kujiburudisha. Changamoto ya Namba ina viwango vitano, na kila raundi ina mafumbo %d.', expected 'AfriMind ni michezo ya kufikirisha inayokusaidia kujifunza na kujiburudisha. Changamoto ya Namba ina viwango vitano, na kila raundi ina vitendawili %d.'
  ```
  Cause: the user's uncommitted review edit of `about_body` (sw) in `main.gd` (`vitendawili` to `mafumbo`). This key was not in the list of edits given for this task. The test literal was not changed (out of scope). The skip is the usual `release checks: not requested`.
- **Calibration** (`-- --calibrate`): exit code 0, stderr 0 bytes, `Summary: passed 29, failed 0, skipped 0`. Per level (v1): beginner min 1 max 4 mean 2.200, 4 distinct, largest share 40.0%; easy 5 to 8, mean 6.467, 33.3%; intermediate 9 to 12, mean 10.267, 33.3%; advanced 13 to 16, mean 14.200, 33.3%; expert 17 to 20, mean 18.533, 33.3%. All bank checks and all five round checks (200 seeded rounds each, real `RoundBuilder.build_round`) passed.
- **Load check** (`--path . --headless --quit`): exit code 0, stdout only the version banner, stderr 0 bytes.
- An earlier combined attempt in this task (one PowerShell call for suite, calibrate and load check) returned no output to the tool. Its suite output file held only the version banner (no Summary line), and its stderr held "A Thread object is being destroyed without its completion having been realized" and "Pages in use exist at exit in PagedAllocator", that is a truncated run that was stopped. It was discarded. After confirming that no Godot process remained, each command was rerun on its own. All results above come from those complete runs, with their Summary lines present.

### Spec changes

`requirements.md` (CRLF kept, no BOM, no trailing whitespace):

- Introduction: a "Revision v2" paragraph recording the approval and the new and superseded criteria.
- Glossary: Rubric_Rating updated; new terms Next_Term, Near_Duplicate, Family_Nudge.
- 1.7 (new): level descriptions name only the rule families used at that level.
- 2.1: amended note pointing to 2.20 (exact count).
- 2.10 and 2.13: marked "Superseded on 24 December 2026", v1 text kept.
- 2.14: amended note pointing to 2.19.
- 2.15 to 2.22 (new): v2 tier table, v2 modifiers and -1 cases, v2 tests, known boundaries as example tests, approval and freeze after 6.11, exactly 15 per level with explicit counts for fixtures, difficulty review record fields, three to five reviewers and the misplaced rule.
- 3.17 to 3.20 (new): `TOO_FEW_TERMS`, `NEAR_DUPLICATE`, independent shape and structure errors, answer-option rules for the shipped bank.
- 7.7 (new): Kiswahili terminology `fumbo`/`mafumbo` and `kidokezo` from the user's review.
- 13.1: amended note pointing to 13.9 to 13.12. 13.9 to 13.12 (new): parameter equal to the answer, sign rule, Family_Nudges for Advanced and Expert, `lint_hints(puzzle, level)`.

`design.md` (CRLF kept, no BOM, no trailing whitespace):

- Overview: key decision 9 (rubric v2 and content-quality rules).
- Constants: `MIN_TERMS_BY_RULE`; new codes `TOO_FEW_TERMS`, `NEAR_DUPLICATE`, `TOO_MANY_PUZZLES`, and why `TOO_FEW_TERMS` is separate from `MALFORMED_TERMS`.
- Public interface: `validate_bank(bank, min_per_level, max_per_level)`, `lint_hints(puzzle, level := "")`, `rubric_rating` -1 cases.
- Puzzle record: `terms` minimum per rule.
- Rule table: "Value domains" (0 and negative terms per rule, degenerate chains).
- Puzzle validation: step 7 (`TOO_FEW_TERMS`), the independent shape/structure reporting fix, exact count in `validate_bank`.
- New subsection "Near-duplicate detection (v2)": signatures, scope, false-positive limits, reporting, regression cases.
- New subsection "Answer options (v2)": sorted `o` kept, the testable rules, plausible-mistake guidance, current measurements.
- Hint accuracy: new subsection "Hint lint policy v2" with (a) parameter equal to answer, (b) sign rule with U+2212, (c) Family_Nudge table and matching, no-bypass rules, calls.
- Hint review record: v2 creation rules for task 6.14.
- Localization keys: v2 level descriptions (Easy, Intermediate, Advanced), `about_body` sw set to the user's edit, `how_body` and `round_unavailable` sw proposed with `mafumbo`/`kidokezo`, terminology record, v1 texts, uncertain phrases.
- Data Models example: `d` 7 corrected to 6, hints aligned with the shipped `easy-00`.
- Difficulty-rating rubric: new "Rubric v2" (notation, what is read, -1 cases, tier decision table, modifiers, constants for 6.11, decisions on open cases, reachable ratings, known non-monotonic boundaries, 20 worked examples, tier-order example); the v1 content moved under "v1 (superseded 24 December 2026)" with a note on why it was replaced.
- Difficulty calibration checks: bounds now for valid inputs; multi-reviewer note.
- Rubric change control: new "Approved revision v2" with the approval record, why the v1 order is adapted, the 10-step procedure for 6.11 and 6.14, and the freeze after 6.11.
- Existing ten puzzles: v2 table first, v1 table kept under a superseded label.
- Rule families by level: v2 table first, v1 table kept.
- Properties: Property 3 v2 additions; Properties 13, 14, 15 rewritten (v2) with proofs and reasons; v1 texts kept under "Superseded v1 statements".
- Testing strategy: new validator example cases (6.10, 6.11); rubric test table rewritten for v2; difficulty review record v2 (sample table, reviews table, plan, selection order); v1 record kept as superseded; release-mode note for 6.8; smoke tests use `lint_hints(puzzle, level)` and the option rules.
- Remaining decisions: item 1 marked v1, item 6 lists the v2 open points.

No spec format validator was available to this task, so the existing structure (headings, numbered EARS criteria, "Validates" lines) was kept by hand.

### Report claims checked against the code

Executed with a temporary script outside the project (`%TEMP%\v2proj\proj.gd`, calling production functions read-only; deleted at the end of this task):

- `validate_puzzle` with `terms` `[3, 6.0, 12, 24]` and no `rule` returned only `MISSING_KEY@rule` (the `MALFORMED_TERMS` was dropped). With `terms` `[3, 6, 12]` and `rule` `"mul"`: only `WRONG_TYPE@rule`. With `terms` `[3, 6, 12]` and `rule` `{"id": "mul", "n": 2.0}`: only `NON_INTEGER_PARAM@rule.n`. The report's two validator defects are confirmed.
- `validate_bank()` on the shipped bank with a 16th Beginner puzzle appended returned no error. The missing exact count is confirmed.
- `lint_hints` on `div` n=4 `[1024, 256, 64, 16]`, a = 4: "Divide by 4 each time." gave `HINT_CONTAINS_ANSWER` on both hints; without the 4 it gave `HINT_MISSING_PARAM` on both. The deadlock is confirmed.
- `lint_hints` on `sub` n=15 `[45, 30, 15, 0]`, a = -15, "Subtract 15 each time.": no warning (the report's worry does not apply; the current matcher is sign-aware). "The next number is −15." (U+2212): no warning, because U+2212 is not read as a minus sign. This gap is closed by the v2 sign rule.
- `main.gd` shows `o[i]` on button `i` (`answer_buttons[i].text = str(p["o"][i])`) and does not shuffle.
- Option positions: `a` is at index 1 in 39 puzzles and index 2 in 36 (the report said 40 and 35), never 0 or 3. The five displayed-term options are as the report said.
- Mirror scales: the report called `easy-02`/`easy-06`, `intermediate-05`/`06` and `intermediate-03`/`07` "scaled 2x". The actual scales are 6, 32 and 10.
- The report's v2 values for the sampled rows and its reclassification counts (16 / 16 / 18 / 17 / 8) match the projection below.
- The report's rebalancing plan keeps nine 4-term multi-step puzzles (`advanced-07`, `advanced-08`, `advanced-14`, `expert-06`, `expert-07`, `expert-08`, `expert-09`, `expert-13`, `expert-14`) that break its own minimum of 5 terms, and keeps four near-duplicate pairs (listed under open issues). The report praises `expert-00` as a "Fibonacci trap" after `intermediate-00`, while also asking for overlap detection that flags it. The spec follows the rule, not the praise.
- `docs/difficulty-review.md` says rule ids are taken in alphabetical order, while its rows follow the rule-table order. Confirmed. The v2 record states the rule-table order.

### v2 projection of the 75 current puzzles

Computed with the final v2 definition in `design.md`, implemented only in the temporary script. `v1 d` is the production `rubric_rating` and equals the stored `d` for all 75. "Out of band" means the v2 `d` is outside the band of the level array the puzzle is in today. For 4-term `alt_add`, `growing_add` and `mul_add` puzzles the last column also gives the v2 rating if the puzzle is extended by appending its current answer (one way task 6.11 can meet the minimum).

| id | rule | terms | next | v1 d | v2 d | v2 working (base+M+L+N) | v2 level | out of band? | min-5 note |
|---|---|---|---|---|---|---|---|---|---|
| beginner-00 | add n=2 | [2, 4, 6, 8] | 10 | 2 | 1 | 1+0+0+0 | beginner | no |  |
| beginner-01 | add n=5 | [5, 10, 15, 20] | 25 | 2 | 2 | 1+0+0+1 | beginner | no |  |
| beginner-02 | sub n=10 | [100, 90, 80, 70] | 60 | 4 | 1 | 1+0+0+0 | beginner | no |  |
| beginner-03 | add n=3 | [2, 5, 8, 11] | 14 | 2 | 1 | 1+0+0+0 | beginner | no |  |
| beginner-04 | add n=7 | [7, 14, 21, 28] | 35 | 3 | 3 | 1+1+0+1 | beginner | no |  |
| beginner-05 | add n=4 | [3, 7, 11, 15, 19] | 23 | 1 | 2 | 1+0+0+1 | beginner | no |  |
| beginner-06 | sub n=3 | [30, 27, 24, 21, 18, 15] | 12 | 1 | 1 | 1+0+0+0 | beginner | no |  |
| beginner-07 | sub n=2 | [27, 25, 23, 21, 19, 17, 15] | 13 | 1 | 1 | 1+0+0+0 | beginner | no |  |
| beginner-08 | add n=1 | [14, 15, 16, 17, 18, 19] | 20 | 1 | 1 | 1+0+0+0 | beginner | no |  |
| beginner-09 | sub n=4 | [40, 36, 32, 28] | 24 | 2 | 2 | 1+0+0+1 | beginner | no |  |
| beginner-10 | add n=6 | [4, 10, 16, 22, 28] | 34 | 2 | 3 | 1+1+0+1 | beginner | no |  |
| beginner-11 | sub n=5 | [120, 115, 110, 105, 100] | 95 | 2 | 2 | 1+0+0+1 | beginner | no |  |
| beginner-12 | sub n=6 | [62, 56, 50, 44] | 38 | 3 | 3 | 1+1+0+1 | beginner | no |  |
| beginner-13 | add n=4 | [112, 116, 120, 124] | 128 | 3 | 3 | 1+0+1+1 | beginner | no |  |
| beginner-14 | add n=9 | [150, 159, 168, 177] | 186 | 4 | 4 | 1+1+1+1 | beginner | no |  |
| easy-00 | mul n=2 | [3, 6, 12, 24] | 48 | 6 | 6 | 5+0+0+1 | easy | no |  |
| easy-01 | div n=2 | [64, 32, 16, 8] | 4 | 6 | 5 | 5+0+0+0 | easy | no |  |
| easy-02 | mul n=3 | [1, 3, 9, 27, 81] | 243 | 5 | 7 | 5+0+1+1 | easy | no |  |
| easy-03 | div n=2 | [96, 48, 24, 12, 6] | 3 | 5 | 5 | 5+0+0+0 | easy | no |  |
| easy-04 | mul n=2 | [5, 10, 20, 40, 80] | 160 | 5 | 6 | 5+0+1+0 | easy | no |  |
| easy-05 | mul n=2 | [9, 18, 36, 72] | 144 | 6 | 7 | 5+0+1+1 | easy | no |  |
| easy-06 | div n=3 | [486, 162, 54, 18, 6] | 2 | 6 | 5 | 5+0+0+0 | easy | no |  |
| easy-07 | add n=12 | [5, 17, 29, 41, 53] | 65 | 6 | 7 | 5+1+0+1 | easy | no |  |
| easy-08 | add n=15 | [12, 27, 42, 57] | 72 | 7 | 7 | 5+1+0+1 | easy | no |  |
| easy-09 | sub n=13 | [90, 77, 64, 51] | 38 | 7 | 7 | 5+1+0+1 | easy | no |  |
| easy-10 | add n=25 | [110, 135, 160, 185, 210] | 235 | 7 | 8 | 5+1+1+1 | easy | no |  |
| easy-11 | mul n=3 | [4, 12, 36, 108] | 324 | 7 | 7 | 5+0+1+1 | easy | no |  |
| easy-12 | add n=20 | [150, 170, 190, 210] | 230 | 8 | 2 | 1+0+1+0 | beginner | yes |  |
| easy-13 | sub n=15 | [400, 385, 370, 355] | 340 | 8 | 7 | 5+1+1+0 | easy | no |  |
| easy-14 | sub n=8 | [640, 632, 624, 616] | 608 | 8 | 8 | 5+1+1+1 | easy | no |  |
| intermediate-00 | fibonacci | [1, 1, 2, 3, 5] | 8 | 9 | 5 | 5+0+0+0 | easy | yes |  |
| intermediate-01 | square | [1, 4, 9, 16] | 25 | 10 | 6 | 5+0+0+1 | easy | yes |  |
| intermediate-02 | mul n=4 | [3, 12, 48, 192] | 768 | 11 | 15 | 13+0+1+1 | advanced | yes |  |
| intermediate-03 | mul n=5 | [1, 5, 25, 125, 625] | 3125 | 10 | 15 | 13+0+1+1 | advanced | yes |  |
| intermediate-04 | mul n=6 | [2, 12, 72, 432] | 2592 | 12 | 16 | 13+1+1+1 | advanced | yes |  |
| intermediate-05 | mul n=4 | [1, 4, 16, 64] | 256 | 10 | 11 | 9+0+1+1 | intermediate | no |  |
| intermediate-06 | div n=4 | [2048, 512, 128, 32] | 8 | 11 | 9 | 9+0+0+0 | intermediate | no |  |
| intermediate-07 | div n=5 | [1250, 250, 50, 10] | 2 | 11 | 9 | 9+0+0+0 | intermediate | no |  |
| intermediate-08 | div n=6 | [2592, 432, 72, 12] | 2 | 12 | 10 | 9+1+0+0 | intermediate | no |  |
| intermediate-09 | square | [4, 9, 16, 25, 36] | 49 | 9 | 10 | 9+0+0+1 | intermediate | no |  |
| intermediate-10 | square | [25, 36, 49, 64] | 81 | 10 | 10 | 9+0+0+1 | intermediate | no |  |
| intermediate-11 | square | [81, 100, 121, 144] | 169 | 11 | 11 | 9+0+1+1 | intermediate | no |  |
| intermediate-12 | fibonacci | [2, 3, 5, 8, 13] | 21 | 9 | 10 | 9+0+0+1 | intermediate | no |  |
| intermediate-13 | fibonacci | [3, 4, 7, 11, 18, 29] | 47 | 9 | 10 | 9+0+0+1 | intermediate | no |  |
| intermediate-14 | fibonacci | [6, 7, 13, 20] | 33 | 10 | 10 | 9+0+0+1 | intermediate | no |  |
| advanced-00 | cube | [1, 8, 27, 64] | 125 | 14 | 11 | 9+0+1+1 | intermediate | yes |  |
| advanced-01 | cube | [125, 216, 343, 512] | 729 | 15 | 15 | 13+0+1+1 | advanced | no |  |
| advanced-02 | cube | [729, 1000, 1331, 1728] | 2197 | 15 | 15 | 13+0+1+1 | advanced | no |  |
| advanced-03 | mul_add m=2 n=1 | [3, 7, 15, 31, 63] | 127 | 13 | 15 | 13+0+1+1 | advanced | no |  |
| advanced-04 | mul_add m=2 n=3 | [1, 5, 13, 29, 61] | 125 | 13 | 15 | 13+0+1+1 | advanced | no |  |
| advanced-05 | mul_add m=2 n=5 | [2, 9, 23, 51, 107] | 219 | 14 | 15 | 13+0+1+1 | advanced | no |  |
| advanced-06 | mul_add m=2 n=4 | [4, 12, 28, 60] | 124 | 14 | 15 | 13+0+1+1 | advanced | no | 4 terms, below minimum 5; extended by its answer: [4, 12, 28, 60, 124], next 252, d 15 (advanced) |
| advanced-07 | mul_add m=2 n=7 | [5, 17, 41, 89] | 185 | 15 | 16 | 13+1+1+1 | advanced | no | 4 terms, below minimum 5; extended by its answer: [5, 17, 41, 89, 185], next 377, d 16 (advanced) |
| advanced-08 | mul_add m=2 n=9 | [20, 49, 107, 223] | 455 | 16 | 16 | 13+1+1+1 | advanced | no | 4 terms, below minimum 5; extended by its answer: [20, 49, 107, 223, 455], next 919, d 16 (advanced) |
| advanced-09 | alt_add x=2 y=3 | [5, 7, 10, 12, 15, 17] | 20 | 13 | 9 | 9+0+0+0 | intermediate | yes |  |
| advanced-10 | alt_add x=4 y=1 | [10, 14, 15, 19, 20, 24, 25, 29] | 30 | 13 | 9 | 9+0+0+0 | intermediate | yes |  |
| advanced-11 | alt_add x=5 y=3 | [12, 17, 20, 25, 28, 33] | 36 | 13 | 10 | 9+0+0+1 | intermediate | yes |  |
| advanced-12 | alt_add x=7 y=2 | [30, 37, 39, 46, 48] | 55 | 14 | 11 | 9+1+0+1 | intermediate | yes |  |
| advanced-13 | alt_add x=6 y=4 | [98, 104, 108, 114] | 118 | 16 | 12 | 9+1+1+1 | intermediate | yes | 4 terms, below minimum 5; extended by its answer: [98, 104, 108, 114, 118], next 124, d 12 (intermediate) |
| advanced-14 | alt_add x=9 y=5 | [40, 49, 54, 63] | 68 | 15 | 11 | 9+1+0+1 | intermediate | yes | 4 terms, below minimum 5; extended by its answer: [40, 49, 54, 63, 68], next 77, d 11 (intermediate) |
| expert-00 | growing_add first=1 delta=1 | [2, 3, 5, 8, 12] | 17 | 17 | 9 | 9+0+0+0 | intermediate | yes |  |
| expert-01 | growing_add first=2 delta=2 | [3, 5, 9, 15, 23, 33] | 45 | 17 | 14 | 13+0+0+1 | advanced | yes |  |
| expert-02 | growing_add first=3 delta=1 | [1, 4, 8, 13, 19, 26, 34] | 43 | 17 | 14 | 13+0+0+1 | advanced | yes |  |
| expert-03 | growing_add first=3 delta=7 | [8, 11, 21, 38, 62] | 93 | 18 | 19 | 17+1+0+1 | expert | no |  |
| expert-04 | growing_add first=7 delta=3 | [15, 22, 32, 45, 61] | 80 | 18 | 14 | 13+1+0+0 | advanced | yes |  |
| expert-05 | growing_add first=6 delta=5 | [50, 56, 67, 83, 104] | 130 | 19 | 19 | 17+1+1+0 | expert | no |  |
| expert-06 | growing_add first=9 delta=8 | [70, 79, 96, 121] | 154 | 20 | 20 | 17+1+1+1 | expert | no | 4 terms, below minimum 5; extended by its answer: [70, 79, 96, 121, 154], next 195, d 20 (expert) |
| expert-07 | mul_add m=3 n=1 | [2, 7, 22, 67] | 202 | 18 | 19 | 17+0+1+1 | expert | no | 4 terms, below minimum 5; extended by its answer: [2, 7, 22, 67, 202], next 607, d 19 (expert) |
| expert-08 | mul_add m=3 n=10 | [2, 16, 58, 184] | 562 | 20 | 19 | 17+0+1+1 | expert | no | 4 terms, below minimum 5; extended by its answer: [2, 16, 58, 184, 562], next 1696, d 19 (expert) |
| expert-09 | mul_add m=5 n=2 | [1, 7, 37, 187] | 937 | 19 | 19 | 17+0+1+1 | expert | no | 4 terms, below minimum 5; extended by its answer: [1, 7, 37, 187, 937], next 4687, d 19 (expert) |
| expert-10 | mul_add m=2 n=10 | [3, 16, 42, 94, 198] | 406 | 19 | 19 | 17+0+1+1 | expert | no |  |
| expert-11 | alt_add x=12 y=5 | [10, 22, 27, 39, 44] | 56 | 18 | 15 | 13+1+0+1 | advanced | yes |  |
| expert-12 | alt_add x=4 y=15 | [85, 89, 104, 108, 123] | 127 | 19 | 16 | 13+1+1+1 | advanced | yes |  |
| expert-13 | alt_add x=20 y=7 | [30, 50, 57, 77] | 84 | 19 | 15 | 13+1+0+1 | advanced | yes | 4 terms, below minimum 5; extended by its answer: [30, 50, 57, 77, 84], next 104, d 16 (advanced) |
| expert-14 | alt_add x=11 y=18 | [90, 101, 119, 130] | 148 | 20 | 20 | 17+1+1+1 | expert | no | 4 terms, below minimum 5; extended by its answer: [90, 101, 119, 130, 148], next 159, d 20 (expert) |

**Projected per-level counts** (by v2 tier, before any rebalancing): Beginner 16, Easy 16, Intermediate 18, Advanced 17, Expert 8.

**Out of band (20):** easy-12 (to Beginner); intermediate-00, intermediate-01 (to Easy); intermediate-02, intermediate-03, intermediate-04 (to Advanced); advanced-00, advanced-09, advanced-10, advanced-11, advanced-12, advanced-13, advanced-14 (to Intermediate); expert-00 (to Intermediate); expert-01, expert-02, expert-04, expert-11, expert-12, expert-13 (to Advanced).

**Below the v2 minimum of 5 terms (11):** advanced-06, advanced-07, advanced-08, advanced-13, advanced-14, expert-06, expert-07, expert-08, expert-09, expert-13, expert-14. Appending the current answer keeps each in its projected level (advanced-06 15, advanced-07 16, advanced-08 16, advanced-13 12, advanced-14 11, expert-06 20, expert-07 19, expert-08 19, expert-09 19, expert-13 16, expert-14 20).

**Near-duplicates under the v2 rule** (one error per pair, on the later puzzle):

- With today's level arrays (12 pairs): easy-03 / easy-00 (reversed run of 5); easy-06 / easy-02 (mirror x6); intermediate-06 / intermediate-05 (mirror x32); intermediate-07 / intermediate-03 (mirror x10); intermediate-08 / intermediate-04 (reversed run of 5); intermediate-09 / intermediate-01 (run of 4, not in the report); intermediate-12 / intermediate-00 (run of 4); advanced-04 / advanced-03 (differences [4, 8, 16, 32]); advanced-06 / advanced-03 and advanced-06 / advanced-04 (differences [8, 16, 32]); expert-00 / intermediate-00 and expert-00 / intermediate-12 (run of 4, cross-level).
- With the projected v2 levels (11 pairs): the same, except intermediate-07 / intermediate-03, which is a cross-level mirror once intermediate-03 moves to Advanced (mirrors are compared within a level only).
- Probes not flagged: `add` 2 `[2, 4, 6, 8]` / `[12, 14, 16, 18, 20]`; `mul` 2 `[3, 6, 12, 24]` / `[9, 18, 36, 72]`; `mul` 3 `[4, 12, 36, 108]` / `div` 3 `[486, 162, 54, 18, 6]`; `square` `[4, 9, 16, 25, 36]` / `[25, 36, 49, 64]`; `add` 4 `[3, 7, 11, 15, 19]` / `sub` 4 `[40, 36, 32, 28]`. Probes flagged: `add` 2 `[2, 4, 6, 8]` / `[4, 6, 8, 10]` (run of 4); `alt_add` 2,3 / 3,2 (differences [3, 2, 3, 2]).

**Answer options today** (v2 rules, informational for 6.12): index distribution [0, 39, 36, 0]; per level beginner [0, 7, 8, 0], easy [0, 4, 11, 0], intermediate [0, 3, 12, 0], advanced [0, 13, 2, 0], expert [0, 12, 3, 0]. 5 puzzles show a displayed term, 57 fail the last-digit check, 23 fail the distance check, 0 are unsorted, 10 pass every per-puzzle check.

**Rubric checks by enumeration** (temporary script): 61,916 valid generated inputs, 0 bound violations, every `d` from 1 to 20 reached; reachable values per tier as listed in `design.md`; 9 invalid inputs (too few terms, broken sequence, `square` and `cube` from 0, inexact `div`, unknown id, float, out-of-range and missing parameter) all gave -1. Property 14 part 1: 357,340 restricted pairs, 0 violations; part 2: 16,205,432 pairs, 0 violations; `square`/`cube` start pairs: 31, 0 violations. Unrestricted falls found only of the listed kinds (Non-round lost, Messy lost, round step into Beginner, Large lost when a larger `sub` step lowers the answer). Property 15: 14,799 pairs, 0 violations. Every rubric example value written into `design.md` (worked examples, boundaries, reachability examples) was computed by the same script. The v2 lint examples in `design.md` are specified, not executed, because v2 lint is not implemented yet.

### The report's seven Expert candidates

Rule facts checked in `puzzle_bank.gd`: `alt_add` adds `x` first (`(count - 1) % 2 == 0` gives `x`), so the first difference is `x`; `growing_add` adds `first + (count - 1) * delta`, so the differences are `first, first + delta, ...`; `mul_add` is `last * m + n` with `m >= 2`, `n >= 1`; terms may be 0 for these rules; every parameter must be at most `MAX_PARAM` 1000 and every term and next term at most `MAX_ABS_VALUE` 1,000,000 in absolute value. Each candidate was run through production `check_terms_follow_rule` and `compute_next_term`.

| terms | rule | check_terms_follow_rule | compute_next_term | report's a | Valid as given | v2 d (base+M+L+N) |
|---|---|---|---|---|---|---|
| [10, 20, 40, 50, 70] | alt_add x=10 y=20 | [] | 80 | 80 | yes | 17 (17+0+0+0) |
| [5, 10, 20, 35, 55] | growing_add first=5 delta=5 | [] | 80 | 80 | yes | 17 (17+0+0+0) |
| [5, 20, 50, 110, 230] | mul_add m=2 n=10 | [] | 470 | 470 | yes | 18 (17+0+1+0) |
| [4, 6, 13, 25, 42] | growing_add first=2 delta=5 | [] | 64 | 64 | yes | 18 (17+0+0+1) |
| [20, 50, 60, 90, 100] | alt_add x=30 y=10 | [] | 130 | 130 | yes | 18 (17+0+1+0) |
| [0, 10, 50, 210, 850] | mul_add m=4 n=10 | [] | 3410 | 3410 | yes | 18 (17+0+1+0) |
| [5, 8, 21, 44, 77] | growing_add first=3 delta=10 | [] | 120 | 120 | yes | 18 (17+0+1+0) |

All seven are valid as given and rate in the Expert band. None is a near-duplicate of another candidate or of any current puzzle under the v2 rule (0 flags; shared runs checked bank-wide, differences and mirrors against the projected Expert puzzles). Their hints, options, `q` and lint results were not checked here (task 6.11 and 6.12). Two candidates have the same answer (80), which is allowed.

### Decisions made in task 6.9 (with reasons)

1. Round `add`/`sub` steps above 50 are Easy (Beginner means one small step; the report stops at 50; no gap).
2. `add`/`sub` with `n <= 10` and `max_term > 500` stay Easy (v1 kept).
3. Canonical `fibonacci` is `(1, 1)` or `(0, 1)`. `(0, 1)` added to the report's definition because `[0, 1, 1, 2, 3]` is the textbook start. The user may remove it; the projection is unaffected (no current puzzle starts `0, 1`).
4. `square`/`cube` canonical means `t[0] == 1`; 0 and negative starts are impossible by the rule definition.
5. `rubric_rating` returns -1 for any input whose terms break the rule, because v2 reads `next`, `t[0]` and `t[1]`.
6. `TOO_FEW_TERMS` is a new code, checked in `validate_puzzle` only; `compute_next_term`, `check_terms_follow_rule` and `rubric_rating` keep accepting 4 to 8 terms.
7. Near-duplicates: shared runs of at least 4 values (forwards or reversed, including the next term) across the whole bank; non-constant difference vectors and integer-scaled `mul`/`div` mirrors within a level. Constant steps and same-direction geometric chains are never flagged by differences. One error per pair, on the later puzzle.
8. `validate_bank(bank, min_per_level, max_per_level)`, both defaulting to 15; new `TOO_MANY_PUZZLES`.
9. `validate_puzzle` reports shape and structure errors itself; `compute_next_term` and `check_terms_follow_rule` keep their order.
10. Lint: `count_a > allowed` rule for parameters equal to the answer; U+2212 accepted as a minus sign; exact-phrase Family_Nudges for `mul`, `mul_add`, `alt_add`, `growing_add` at Advanced and Expert only; `lint_hints(puzzle, level := "")`.
11. Options stay sorted ascending; option-quality rules are shipped-bank tests, not validation codes; index share 15 to 35 percent of the bank and 2 to 6 per level; last-digit rule for `abs(a) >= 10`; distance rule `4 * abs(x - a) <= max(40, abs(a))`.
12. Difficulty review: separate sample and reviews tables, 3 to 5 reviewers, misplaced when at least half of the verdicts are not `appropriate`, approval needed for fewer than 3 reviewers, seeded fill with `RandomNumberGenerator` seed `6900 + level position`.
13. Level descriptions proposed for Easy, Intermediate and Advanced; `how_body` and `round_unavailable` sw proposed with the user's terminology, to be confirmed by the user in 6.13; `about_body` sw in `design.md` now matches the user's edit.

### Open issues for tasks 6.10 to 6.14

1. **Known suite failure.** The `about_body` parity test fails because of the user's edit, until task 6.13 updates the literal. Recommendation: let task 6.10 update only that literal to the user's text (with the user's agreement), so that 6.10 and 6.11 can require a fully green suite. Otherwise every run until 6.13 must report this one failure as known and accept no other.
2. **Error-code literal list** in `tests/run_tests.gd` (the "every validation error code in the design" list, near line 2688) must gain `TOO_MANY_PUZZLES` (6.10) and `TOO_FEW_TERMS` and `NEAR_DUPLICATE` (6.11).
3. **Fixture sizes.** With the new default maximum of 15, task 6.10 must check every `validate_bank(bank, k)` call (lines 885, 910, 930, 940, 950, 977, 982, 3112, 3309 and the Property 12 scenarios) and pass an explicit maximum where a fixture holds more than 15 puzzles in a level.
4. **Generators.** After 6.11 adds `TOO_FEW_TERMS`, the generators of Properties 3, 10, 11 and 12 must build at least 5 terms for `alt_add`, `growing_add` and `mul_add` puzzles that are meant to be valid.
5. **Residual problems in the report's plan** (6.11): the plan keeps nine 4-term multi-step puzzles (listed above) and four near-duplicate pairs: easy-06 / easy-02 (mirror, both stay Easy), intermediate-08 / intermediate-04 (reversed run, cross-level after intermediate-04 moves to Advanced), intermediate-09 / intermediate-01 (run of 4, cross-level after intermediate-01 moves to Easy) and expert-00 / intermediate-00 (run of 4, cross-level). Each needs a change or replacement, which may need further replacement puzzles to keep 15 per level.
6. **Intermediate `mul`.** Under v2 the only non-degenerate Intermediate `mul` inputs are `[1, 4, 16, 64]` and its negative. Intermediate will hold at most that one `mul` puzzle.
7. **Hint fixes** named by the report (expert-00 omits `first`; advanced-02 sw "inayozidishwa mara tatu"; beginner-12 and easy-09 sw "chini ya"; advanced-04, advanced-08, expert-08 noun/imperative mix; expert-04 "Pengo" singular) are for 6.11 where the puzzle is kept. Lint cannot detect the expert-00 problem, because `first` and `delta` are both 1.
8. **Level descriptions** must be checked against the final 6.11 bank in 6.13 (Requirement 1.7). `how_body` and `round_unavailable` sw need the user's confirmation.
9. **Release mode (6.8)** must read the v2 difficulty record format.
10. **Reviewer count.** Requirement 2.22 adds a process rule (at least three reviewers or recorded approval). The user should confirm it before 6.14 writes the plan into the record.
11. **Degenerate chains** (constant sequences) are valid for the validator and are excluded only by authoring and review.
12. **Not run in this task:** any manual or visual check, any device test, any change to code or tests. No difficulty, hint or Kiswahili review has taken place.

## Step 2 (task 6.10): validator fixes, exact bank count, lint policy v2

Scope: `scripts/puzzle_bank.gd` and `tests/run_tests.gd` only. No change to `BANK`, rubric, options, `main.gd`, `round_builder.gd`, `project.godot`, `tasks.md` or any spec file. Nothing staged or committed. No review is claimed anywhere in this section.

### Baseline (before any edit)

- No Godot process was running. `git status --short` matched the Step 1 list plus `requirements.md`, `design.md` and this evidence file (all spec files from 6.9).
- SHA-256 before editing (all matched the expected values): `puzzle_bank.gd` AA7132B1...1528F, `main.gd` 484D7E5C...23F67, `round_builder.gd` 28C60F30...D6E39, `run_tests.gd` D1D6B6E6...C8FB1, `project.godot` 8020D23F...C1F0A.
- Baseline suite run: the first full run after the production edits (before the test edits) showed `Summary: passed 586, failed 9, skipped 1`. The 8 extra failures were the Property 12 reference model (see "Authorised expectation updates" below) and the 9th was the known `about_body` literal. A clean pre-edit baseline run was not repeated in this task, because Step 1 recorded the same files at `passed 594, failed 1, skipped 1` and the hashes above proved they were unchanged.

### Production changes (`scripts/puzzle_bank.gd`)

| Change | Spec reference |
|---|---|
| `validate_puzzle`: the shape of `terms` and the structure of `rule` are checked independently. `terms` Array: all `_check_terms_shape` errors are reported whatever `rule` is (missing, not a Dictionary, malformed). `rule` Dictionary: all `_check_rule_structure` errors are reported whatever `terms` is. `check_terms_follow_rule` and `compute_next_term` run only when both are clean, so no error is reported twice. Error order: key errors, `terms` shape, `rule` structure, math. All existing codes kept. No coercion, no mutation, no engine error. | design "Shape and structure errors are reported independently (v2 fix)", requirement 3.19 |
| `check_terms_follow_rule` and `compute_next_term` unchanged (rule structure first, then terms). | design same section, last paragraph |
| New constant `ERR_TOO_MANY_PUZZLES := "TOO_MANY_PUZZLES"`. | design "Constants", requirement 2.20 |
| `validate_bank(bank = BANK, min_per_level = 15, max_per_level = 15)`: `TOO_FEW_PUZZLES` below the minimum, new `TOO_MANY_PUZZLES` above the maximum (field `bank`, index -1, message "Level 'easy' has 16 puzzles, allows 15."). | design "Public interface" and `validate_bank` paragraph, requirement 2.20 |
| `lint_hints(puzzle, level = "")`. (a) `HINT_CONTAINS_ANSWER` only when the number of standalone occurrences of `a` is greater than the number of parameters (names in `HINT_PARAM_NAMES`) whose value equals `a`. (b) `U+2212` accepted as a minus sign next to `-`, same rule (not after a digit or letter). (c) At level `advanced` or `expert` (exact, case-sensitive match), a hint that contains the approved Family_Nudge for its rule id and its own language skips the parameter check; otherwise the v1 parameter check runs. `HINT_CONTAINS_ANSWER` is never cancelled. Other levels, `""` and unknown strings: v1 behavior. | design "Hint lint policy v2" (a), (b), (c); requirements 13.9 to 13.12 |
| New helpers `_count_number`, `_count_params_equal`, `_normalize_hint_text`, `_has_family_nudge`; new constants `MINUS_HYPHEN`, `MINUS_UNICODE`, `NUDGE_LEVELS`, `FAMILY_NUDGES` (the four rule ids from the design table, English and Kiswahili, copied exactly). `_text_has_number` now calls `_count_number`. Matching: `to_lower()`, whitespace runs to one space, edges stripped, substring test, punctuation kept. | design "Hint lint policy v2" (c) |
| Comment renumbering in `validate_puzzle` (steps 2 to 7). | none (cosmetic) |

Not done, by scope: `TOO_FEW_TERMS`, `NEAR_DUPLICATE`, `MIN_TERMS_BY_RULE` (6.11).

### API change and call sites

- `validate_bank` gained a third optional argument. Existing calls with one or two arguments keep working: a call with only `min_per_level` keeps a maximum of 15. With the defaults the count is exact (15). Production call sites: none (only tests call it). Test call sites (lines about 885, 910, 930, 940, 950, 977, 982, 2557 to 2621, 3112, 3309, 3315, 3491 to 3500, 5315): reviewed, no fixture holds more than 15 puzzles in a level, so none needed an explicit maximum and none was edited. The full suite passes with them unchanged.
- `lint_hints` gained a second optional argument. Production call sites: none (`puzzle_bank.gd` does not call it, `main.gd` and `round_builder.gd` do not use it). One-argument test calls keep the v1 behavior (`level = ""`). The shipped-bank check in the new test passes each puzzle's own level.

### Test changes (`tests/run_tests.gd`)

New, registered after `test_property_9_missing_key_fallback()`:

- `test_v2_validator_fixes()` (35 checks, reusing the `_vc_*` helpers): 16 literal `validate_puzzle` cases (rule missing with float item, 3 terms and String terms; rule String, Array, null and number; both malformed in five ways including every term error and every rule error once; terms-only and rule-only unchanged; valid), each also checked for repeatability and no mutation; `check_terms_follow_rule` and `compute_next_term` keep their order; bank counts: shipped bank 15 per level and zero errors, 15 (none), 14 (`TOO_FEW_PUZZLES` x5), 16 (`TOO_MANY_PUZZLES` x5), one level at 16 with exact level, index and message, one level at 14; fixture sizes through `(min, max)`: (2,2) with 1, 2 and 3 per level, (1,3), (3,5), (0,1), min-only call keeps maximum 15, 16 per level with `(1, 16)`; bank read-only and repeatable.
- `test_v2_hint_lint_policy()` and helpers `_v2l_puzzle`, `_v2l_with`, `_v2l_missing_two_params`, `_v2l_run` (each call runs the lint twice, checks exact warnings, only `HINT_` codes, puzzle unchanged, equal results, and for level `""` also the one-argument call): div n=4 a=4, div n=6 a=6, sub n=5 a=5, alt_add x=y=4 a=4 (two occurrences allowed, three warn), answer written more often than the parameter warns, hidden parameter warns; a=-15 with "Subtract 15 each time." clean, "-15" and U+2212 "15" flagged (hint and hint_sw), U+2212 at the start of a hint, after a letter and after a digit, a=15 with a written -15, add n=3 a=10 "10-3"; nudges for `mul`, `mul_add`, `alt_add`, `growing_add` in English and Kiswahili pass at `advanced` and `expert` and fail at `""`, `beginner`, `easy`, `intermediate`, `Advanced`, `EXPERT`, `"expert "`, `master` and with the one-argument call; case and whitespace normalisation passes, other punctuation fails; irrelevant text at Advanced and Expert warns for every family; another rule's nudge and the other language's nudge fail; a nudge does not cancel `HINT_CONTAINS_ANSWER`; `add` and `div` have no nudge; empty, whitespace-only and non-String hints give no warning at any level while `validate_puzzle` reports `BAD_HINT`; the shipped bank has zero warnings when linted with each puzzle's own level (75 puzzles) and zero validation errors.
- Counts in the final run: 18 `v2 validator` checks, 17 `v2 bank` checks, 83 `v2 lint` checks (118 new checks).

### Authorised expectation updates (the only edits to existing tests)

1. **Task 8.2 localization test, `about_body` Kiswahili literal** (line about 4792): `vitendawili %d.` changed to `mafumbo %d.`, copied from `scripts/main.gd` line 128 (the user's approved text). Spec reference: requirement 7.7, design localization key table (6.9). `how_body` was left as it is (the test and `main.gd` still agree on `vitendawili`).
2. **Property 12 reference model `_p12_expected_lint`**: it encoded the old lint deadlock (`written.has(answer)` means `HINT_CONTAINS_ANSWER`). It now expects `HINT_CONTAINS_ANSWER` only when the answer is written more often than the number of parameters equal to it. Spec reference: requirement 13.9, design "Hint lint policy v2" (a). Without this change 8 Property 12 bank scenarios failed (the variant banks use puzzles whose answer equals a parameter). The helper self-check literals in the same test still pass unchanged. No assertion was removed or weakened.
3. **`P12_VALIDATION_CODES`**: added `"TOO_MANY_PUZZLES"` (open issue 2 of Step 1). The list is the literal set of validation codes used to check that `lint_hints` and `validate_puzzle` stay separate (Property 12); this only widens what counts as a validation code.

No other existing test was changed. No existing test expected the old `validate_puzzle` early return.

### Results after the change (each command run on its own, foreground, stdout and stderr to separate files)

| Run | Exit code | stderr | Result |
|---|---|---|---|
| Full suite (`--headless --path . --script res://tests/run_tests.gd`) | 0 | 0 bytes | `Summary: passed 713, failed 0, skipped 1` (skip: `release checks: not requested`) |
| `-- --calibrate` | 0 | 0 bytes | `Summary: passed 29, failed 0, skipped 0` |
| `--path . --headless --quit` | 0 | 0 bytes | only the version banner |

The shipped `BANK` passes `validate_bank()` with zero errors and `lint_hints(puzzle, level)` with zero warnings for all 75 puzzles (tests above). Calibration output is unchanged from Step 1 (the bank and the rubric did not change).

### Mutation checks

Script `%TEMP%\s2_mutate.ps1` (run with `powershell -NoProfile -File`, sequential, outside the project). Each mutation was applied to `scripts/puzzle_bank.gd` by exact text replacement (the pattern had to match once), confirmed by a changed SHA-256, run with the full suite, and the file was restored from the saved bytes in `finally`. Final restore check: hash 6DD6C5B5...C193A equal to the pre-mutation hash.

| Mutation | Result | Suite summary | First failing tests |
|---|---|---|---|
| M1 shape errors dropped when `rule` is not a Dictionary (old defect a) | caught | passed 708, failed 5 | v2 validator: rule missing, rule String |
| M2 shape errors dropped when the rule structure is bad (old defect b) | caught | passed 709, failed 4 | v2 validator: both malformed |
| M3 rule errors dropped when `terms` is malformed | caught | passed 708, failed 5 | v2 validator: both malformed |
| M4 remove `TOO_MANY_PUZZLES` | caught | passed 708, failed 5 | v2 bank: 16 per level, one level at 16, fixtures |
| M5 revert the parameter-equals-answer rule (`> 0`) | caught | passed 690, failed 23 | v2 lint div/sub/alt_add cases and Property 12 bank scenarios |
| M6 drop the Unicode minus | caught | passed 709, failed 4 | v2 lint U+2212 cases |
| M7 accept nudges at all levels | caught | passed 692, failed 21 | v2 lint "still needs the parameter" |
| M8 accept any text at Advanced and Expert | caught | passed 702, failed 11 | v2 lint irrelevant text, punctuation |
| M9 nudge matched without language | caught | passed 701, failed 12 | v2 lint nudge in English and Kiswahili |
| M10 nudge matching case-sensitive | caught | passed 702, failed 11 | v2 lint nudge cases |
| M11 a nudge cancels `HINT_CONTAINS_ANSWER` | caught | passed 712, failed 1 | v2 lint "a nudge does not cancel" |

Survivors: none. Script errors: none (every run printed a `Summary` line and stderr was 0 bytes). The result file labels every row "CAUGHT but with script errors". That label is wrong: the script's error pattern was case-insensitive and matched the passing test name "Validator cases all ran to the end without a script error". The Summary lines and empty stderr files show that no engine or script error occurred.

### Hygiene and final hashes

`puzzle_bank.gd` and `run_tests.gd`: CRLF only (no bare LF or CR), UTF-8 without BOM, no tabs, no trailing whitespace, every indented line a multiple of 4 spaces, file ends with CRLF. No Godot process left running. Temporary files were only under `%TEMP%`.

| File | SHA-256 |
|---|---|
| scripts/puzzle_bank.gd | 6DD6C5B5B1EF58DB29425382A47DE3ECCFA331E619AFB7A9E42A8900653C193A |
| tests/run_tests.gd | 8BFC07F233A99D07C4B0C035F200E6ED8BEFE1BA40E0232DF6116979AFD5CD6D |
| scripts/main.gd | 484D7E5C467D463C977790A64BA71355750CA9970EC1991594EEBA4C13023F67 (unchanged) |
| scripts/round_builder.gd | 28C60F3039714B1FCD0E220F1398AE989818599B2BDC5D51F66C8CBB2B4D6E39 (unchanged) |
| project.godot | 8020D23F44EBAD64450801A6904142A336D76E96287E77D6F6B3E47D442C1F0A (unchanged) |

### Points the spec leaves open or that were decided here

1. `validate_bank` with `min_per_level` greater than `max_per_level` reports both codes for a level in between. The spec does not say, and no test depends on it.
2. The minus rule keeps the ASCII-letter definition of "letter" from v1. A non-ASCII letter before a minus sign counts as "not a letter". Kiswahili text uses ASCII letters only, so nothing changes today.
3. Error order from `validate_puzzle` when both `terms` and `rule` are malformed is terms shape errors first, then rule structure errors. The spec fixes only that each is reported once; the tests pin this order.
4. `TOO_FEW_TERMS` tests and the near-duplicate table are 6.11, and the shipped bank still has eleven 4-term puzzles of the three rules concerned. They stay valid until 6.11.
5. Not run: any visual, manual, device or release-mode (`-- --release`) check.

## Step 3 (task 6.11): rubric v2, minimum term counts, near-duplicate detection, rebalanced bank

Scope: `scripts/puzzle_bank.gd` and `tests/run_tests.gd` only (plus this evidence file). `main.gd`, `round_builder.gd`, `project.godot` and `tasks.md` are not touched. Nothing staged or committed. No review is claimed anywhere in this section.

### Interrupted first attempt and restore

A first attempt at this task was cut off by a network failure in the middle of the procedure. It left `scripts/puzzle_bank.gd` and `tests/run_tests.gd` in an unverified partial state (its last suite run showed 754 PASS, 73 FAIL and a script error "Nonexistent function 'get_script_method_list' in base 'RefCounted (puzzle_bank.gd)'" in `test_rubric_reads_only_terms_and_rule`; the tests were edited again after that run). The orchestrator saved the partial files to `%TEMP%\s3_partial_snapshot\` and restored the verified Task 6.10 versions. Snapshot SHA-256: `puzzle_bank.gd.partial` 3253B760F23D811404EF1A47D2D09395AEF3B97EBFC488DE931175BDE7504A1E, `run_tests.gd.partial` D2025B2EE391664C6B641FF6EBFFC4D022D113B0AC5A8117699DBC8D827EA757. This attempt started from the restored files; artifacts of the first attempt were treated as unverified and every piece was re-derived or re-checked against the spec and production functions.

### Step 1 of the procedure: baseline (v1 rubric, before any edit)

- Restored files confirmed: `puzzle_bank.gd` 6DD6C5B5B1EF58DB29425382A47DE3ECCFA331E619AFB7A9E42A8900653C193A, `run_tests.gd` 8BFC07F233A99D07C4B0C035F200E6ED8BEFE1BA40E0232DF6116979AFD5CD6D. Also matching: `main.gd` 484D7E5C...23F67, `round_builder.gd` 28C60F30...D6E39, `project.godot` 8020D23F...C1F0A.
- No Godot or mutate process was running (checked with `Get-Process`).
- Full suite: exit 0, stderr 0 bytes, `Summary: passed 713, failed 0, skipped 1`.
- `-- --calibrate`: exit 0, stderr 0 bytes, `Summary: passed 29, failed 0, skipped 0` (v1 per-level d unchanged from Step 2).
- v1 `validate_bank()` (temporary script outside the project): 0 errors, 15 puzzles per level, 0 rating mismatches (`rubric_rating == d` for all 75), 0 lint warnings with each puzzle's own level.
### Procedure steps 2 and 3: rubric changed once, then all 75 ratings recalculated

- `scripts/puzzle_bank.gd` Part 3c (constants, `rubric_rating`, `_rubric_messy_parameter`, `_rubric_tier_base`) was replaced by rubric v2 exactly as in design.md "Rubric v2": the tier decision table, the three modifiers (Messy parameter, Large answer, Non-round answer), at most 3 points by construction, and -1 when `check_terms_follow_rule` is not empty or `compute_next_term` fails. The v1 constants `RUBRIC_SIZE_MIN_TERM`, `RUBRIC_PARAM_MIN`, `RUBRIC_LENGTH_TERMS` and `RUBRIC_ALT_ADD_ADVANCED_MAX` were removed and the new constants named in design.md were added (`RUBRIC_ROUND`, `RUBRIC_ADD_SUB_MAX_ROUND_STEP`, `RUBRIC_MUL_INTERMEDIATE_MAX_NEXT`, `RUBRIC_ALT_ADD_SMALL_MAX`, `RUBRIC_GROWING_ADD_ADVANCED_MAX_DELTA`, `RUBRIC_MESSY_MIN`, `RUBRIC_LARGE_ANSWER_MIN`, `RUBRIC_NON_ROUND_MIN`). The rating reads only `terms`, `rule` and the next term it computes, never `a`, `q`, `o`, hints or `terms.size()`.
- Rubric logic before (v1): tier from the rule family and its parameters (`add`/`sub` with `n` at most 10 and `max_term` at most 500 = 1, other `add`/`sub` = 5, `mul`/`div` with `n` 2 or 3 = 5, `n` at least 4 = 9, `square` and `fibonacci` = 9, `cube` = 13, `mul_add` with `m` 2 and `n` at most 9 = 13 and otherwise 17, `alt_add` with both steps at most 9 = 13 and otherwise 17, `growing_add` = 17) plus Size (`max_term` at least 100), Parameter (largest parameter at least 6) and Length (exactly 4 terms). After (v2): see design.md "Rubric v2" (round steps and round answers are easier, canonical `fibonacci`/`square`/`cube` starts are lower, `mul` is split by the size of the answer, `alt_add` and `growing_add` are tiered by their parameters, Messy/Large/Non-round modifiers, no Length modifier).
- Nothing else was edited in this step (BANK, validators and tests unchanged). `validate_bank()`, the agreement test and the suite were not run between the rubric change and the recalculation, as the change control requires.
- Recalculation: a temporary script outside the project called production `rubric_rating(terms, rule)` for all 75 puzzles (read-only). The result is identical to the Step 1 projection and to the first attempt's output (compared with `fc`: no differences).

| id | rule | terms | v1 d (stored) | v2 d | v2 level | out of band? |
|---|---|---|---|---|---|---|
| beginner-00 | add n=2 | [2, 4, 6, 8] | 2 | 1 | beginner | no |
| beginner-01 | add n=5 | [5, 10, 15, 20] | 2 | 2 | beginner | no |
| beginner-02 | sub n=10 | [100, 90, 80, 70] | 4 | 1 | beginner | no |
| beginner-03 | add n=3 | [2, 5, 8, 11] | 2 | 1 | beginner | no |
| beginner-04 | add n=7 | [7, 14, 21, 28] | 3 | 3 | beginner | no |
| beginner-05 | add n=4 | [3, 7, 11, 15, 19] | 1 | 2 | beginner | no |
| beginner-06 | sub n=3 | [30, 27, 24, 21, 18, 15] | 1 | 1 | beginner | no |
| beginner-07 | sub n=2 | [27, 25, 23, 21, 19, 17, 15] | 1 | 1 | beginner | no |
| beginner-08 | add n=1 | [14, 15, 16, 17, 18, 19] | 1 | 1 | beginner | no |
| beginner-09 | sub n=4 | [40, 36, 32, 28] | 2 | 2 | beginner | no |
| beginner-10 | add n=6 | [4, 10, 16, 22, 28] | 2 | 3 | beginner | no |
| beginner-11 | sub n=5 | [120, 115, 110, 105, 100] | 2 | 2 | beginner | no |
| beginner-12 | sub n=6 | [62, 56, 50, 44] | 3 | 3 | beginner | no |
| beginner-13 | add n=4 | [112, 116, 120, 124] | 3 | 3 | beginner | no |
| beginner-14 | add n=9 | [150, 159, 168, 177] | 4 | 4 | beginner | no |
| easy-00 | mul n=2 | [3, 6, 12, 24] | 6 | 6 | easy | no |
| easy-01 | div n=2 | [64, 32, 16, 8] | 6 | 5 | easy | no |
| easy-02 | mul n=3 | [1, 3, 9, 27, 81] | 5 | 7 | easy | no |
| easy-03 | div n=2 | [96, 48, 24, 12, 6] | 5 | 5 | easy | no |
| easy-04 | mul n=2 | [5, 10, 20, 40, 80] | 5 | 6 | easy | no |
| easy-05 | mul n=2 | [9, 18, 36, 72] | 6 | 7 | easy | no |
| easy-06 | div n=3 | [486, 162, 54, 18, 6] | 6 | 5 | easy | no |
| easy-07 | add n=12 | [5, 17, 29, 41, 53] | 6 | 7 | easy | no |
| easy-08 | add n=15 | [12, 27, 42, 57] | 7 | 7 | easy | no |
| easy-09 | sub n=13 | [90, 77, 64, 51] | 7 | 7 | easy | no |
| easy-10 | add n=25 | [110, 135, 160, 185, 210] | 7 | 8 | easy | no |
| easy-11 | mul n=3 | [4, 12, 36, 108] | 7 | 7 | easy | no |
| easy-12 | add n=20 | [150, 170, 190, 210] | 8 | 2 | beginner | yes (to beginner) |
| easy-13 | sub n=15 | [400, 385, 370, 355] | 8 | 7 | easy | no |
| easy-14 | sub n=8 | [640, 632, 624, 616] | 8 | 8 | easy | no |
| intermediate-00 | fibonacci  | [1, 1, 2, 3, 5] | 9 | 5 | easy | yes (to easy) |
| intermediate-01 | square  | [1, 4, 9, 16] | 10 | 6 | easy | yes (to easy) |
| intermediate-02 | mul n=4 | [3, 12, 48, 192] | 11 | 15 | advanced | yes (to advanced) |
| intermediate-03 | mul n=5 | [1, 5, 25, 125, 625] | 10 | 15 | advanced | yes (to advanced) |
| intermediate-04 | mul n=6 | [2, 12, 72, 432] | 12 | 16 | advanced | yes (to advanced) |
| intermediate-05 | mul n=4 | [1, 4, 16, 64] | 10 | 11 | intermediate | no |
| intermediate-06 | div n=4 | [2048, 512, 128, 32] | 11 | 9 | intermediate | no |
| intermediate-07 | div n=5 | [1250, 250, 50, 10] | 11 | 9 | intermediate | no |
| intermediate-08 | div n=6 | [2592, 432, 72, 12] | 12 | 10 | intermediate | no |
| intermediate-09 | square  | [4, 9, 16, 25, 36] | 9 | 10 | intermediate | no |
| intermediate-10 | square  | [25, 36, 49, 64] | 10 | 10 | intermediate | no |
| intermediate-11 | square  | [81, 100, 121, 144] | 11 | 11 | intermediate | no |
| intermediate-12 | fibonacci  | [2, 3, 5, 8, 13] | 9 | 10 | intermediate | no |
| intermediate-13 | fibonacci  | [3, 4, 7, 11, 18, 29] | 9 | 10 | intermediate | no |
| intermediate-14 | fibonacci  | [6, 7, 13, 20] | 10 | 10 | intermediate | no |
| advanced-00 | cube  | [1, 8, 27, 64] | 14 | 11 | intermediate | yes (to intermediate) |
| advanced-01 | cube  | [125, 216, 343, 512] | 15 | 15 | advanced | no |
| advanced-02 | cube  | [729, 1000, 1331, 1728] | 15 | 15 | advanced | no |
| advanced-03 | mul_add m=2 n=1 | [3, 7, 15, 31, 63] | 13 | 15 | advanced | no |
| advanced-04 | mul_add m=2 n=3 | [1, 5, 13, 29, 61] | 13 | 15 | advanced | no |
| advanced-05 | mul_add m=2 n=5 | [2, 9, 23, 51, 107] | 14 | 15 | advanced | no |
| advanced-06 | mul_add m=2 n=4 | [4, 12, 28, 60] | 14 | 15 | advanced | no |
| advanced-07 | mul_add m=2 n=7 | [5, 17, 41, 89] | 15 | 16 | advanced | no |
| advanced-08 | mul_add m=2 n=9 | [20, 49, 107, 223] | 16 | 16 | advanced | no |
| advanced-09 | alt_add x=2 y=3 | [5, 7, 10, 12, 15, 17] | 13 | 9 | intermediate | yes (to intermediate) |
| advanced-10 | alt_add x=4 y=1 | [10, 14, 15, 19, 20, 24, 25, 29] | 13 | 9 | intermediate | yes (to intermediate) |
| advanced-11 | alt_add x=5 y=3 | [12, 17, 20, 25, 28, 33] | 13 | 10 | intermediate | yes (to intermediate) |
| advanced-12 | alt_add x=7 y=2 | [30, 37, 39, 46, 48] | 14 | 11 | intermediate | yes (to intermediate) |
| advanced-13 | alt_add x=6 y=4 | [98, 104, 108, 114] | 16 | 12 | intermediate | yes (to intermediate) |
| advanced-14 | alt_add x=9 y=5 | [40, 49, 54, 63] | 15 | 11 | intermediate | yes (to intermediate) |
| expert-00 | growing_add first=1 delta=1 | [2, 3, 5, 8, 12] | 17 | 9 | intermediate | yes (to intermediate) |
| expert-01 | growing_add first=2 delta=2 | [3, 5, 9, 15, 23, 33] | 17 | 14 | advanced | yes (to advanced) |
| expert-02 | growing_add first=3 delta=1 | [1, 4, 8, 13, 19, 26, 34] | 17 | 14 | advanced | yes (to advanced) |
| expert-03 | growing_add first=3 delta=7 | [8, 11, 21, 38, 62] | 18 | 19 | expert | no |
| expert-04 | growing_add first=7 delta=3 | [15, 22, 32, 45, 61] | 18 | 14 | advanced | yes (to advanced) |
| expert-05 | growing_add first=6 delta=5 | [50, 56, 67, 83, 104] | 19 | 19 | expert | no |
| expert-06 | growing_add first=9 delta=8 | [70, 79, 96, 121] | 20 | 20 | expert | no |
| expert-07 | mul_add m=3 n=1 | [2, 7, 22, 67] | 18 | 19 | expert | no |
| expert-08 | mul_add m=3 n=10 | [2, 16, 58, 184] | 20 | 19 | expert | no |
| expert-09 | mul_add m=5 n=2 | [1, 7, 37, 187] | 19 | 19 | expert | no |
| expert-10 | mul_add m=2 n=10 | [3, 16, 42, 94, 198] | 19 | 19 | expert | no |
| expert-11 | alt_add x=12 y=5 | [10, 22, 27, 39, 44] | 18 | 15 | advanced | yes (to advanced) |
| expert-12 | alt_add x=4 y=15 | [85, 89, 104, 108, 123] | 19 | 16 | advanced | yes (to advanced) |
| expert-13 | alt_add x=20 y=7 | [30, 50, 57, 77] | 19 | 15 | advanced | yes (to advanced) |
| expert-14 | alt_add x=11 y=18 | [90, 101, 119, 130] | 20 | 20 | expert | no |

**Out of band (20, listed from the recalculation):** easy-12 (to beginner, d 2); intermediate-00 (easy, 5); intermediate-01 (easy, 6); intermediate-02 (advanced, 15); intermediate-03 (advanced, 15); intermediate-04 (advanced, 16); advanced-00 (intermediate, 11); advanced-09 (intermediate, 9); advanced-10 (intermediate, 9); advanced-11 (intermediate, 10); advanced-12 (intermediate, 11); advanced-13 (intermediate, 12); advanced-14 (intermediate, 11); expert-00 (intermediate, 9); expert-01 (advanced, 14); expert-02 (advanced, 14); expert-04 (advanced, 14); expert-11 (advanced, 15); expert-12 (advanced, 16); expert-13 (advanced, 15). Projected counts before rebalancing: beginner 16, easy 16, intermediate 18, advanced 17, expert 8. The stored `d` values were not changed at this point (the new ratings were stored by the rebalance step below, from `rubric_rating`, never by hand).
### Procedure step 4: TOO_FEW_TERMS and NEAR_DUPLICATE (production code, `scripts/puzzle_bank.gd`)

- New constants `MIN_TERMS_BY_RULE` (`alt_add`, `growing_add`, `mul_add`: 5), `NEAR_DUPLICATE_MIN_RUN` (4), `ERR_TOO_FEW_TERMS`, `ERR_NEAR_DUPLICATE`.
- `validate_puzzle`: after the math checks, when `terms` is well formed and `rule` passes the structure check, a rule in `MIN_TERMS_BY_RULE` with fewer displayed terms reports `TOO_FEW_TERMS` (field `terms`). The math validation still runs (a 4-term `alt_add` with a wrong answer reports both). `compute_next_term`, `check_terms_follow_rule` and `rubric_rating` still accept 4 to 8 terms for every rule.
- `validate_bank`: after the per-puzzle checks, `_near_duplicate_errors(bank)` visits pairs in bank order (levels in `LEVELS` order, then by index), skips a puzzle whose terms or rule are invalid, skips a pair of the same level with equal `terms` (that is `DUPLICATE_TERMS`), and reports at most one `NEAR_DUPLICATE` per pair on the later puzzle (field `terms`, message `Near-duplicate of <level>[<index>]: <reason>.`). Signatures are tried in the design order: shared run of at least 4 values in `ext(A)` and `ext(B)`, or in `ext(A)` and `rev(ext(B))` (whole bank, forward first); same differences (the shorter first-difference vector, with at least 2 distinct values, inside the longer; same level); integer-scaled `mul`/`div` mirror (same `n`, first term of the `mul` puzzle and last term of the `div` puzzle both non-zero and one divides the other; same level). Helpers: `_extended_chain`, `_longest_common_run`, `_differences`, `_contains_run`, `_distinct_count`, `_is_scaled_mirror`, `_near_duplicate_reason`.
- Diagnostic run of `validate_bank()` on the bank as it stood after the rubric change and before the rebalance (v1 content, nothing moved): 23 errors, exactly 11 `TOO_FEW_TERMS` (advanced[6], [7], [8], [13], [14]; expert[6], [7], [8], [9], [13], [14]) and 12 `NEAR_DUPLICATE`, no other code. The 12 pairs equal the design list: easy[3]/easy[0] (reversed shared run of 5), easy[6]/easy[2] (scaled mirror), intermediate[6]/[5] (mirror), [7]/[3] (mirror), [8]/[4] (reversed shared run of 5), [9]/[1] (shared run of 4), [12]/[0] (shared run of 4), advanced[4]/[3] (same differences [4, 8, 16, 32]), advanced[6]/[3] and [6]/[4] (same differences [8, 16, 32]), expert[0]/intermediate[0] and expert[0]/intermediate[12] (shared run of 4). The stored `d` were still the v1 values in this diagnostic, so no `RATING_OUT_OF_BAND` appeared. A first diagnostic launch returned truncated output (banner and part of the lines, engine leak messages in stderr). It was discarded and the run was repeated alone with complete output and empty stderr.

### Procedure step 5: rebalance to exactly 15 per level

Method: a temporary generator outside the project (`%TEMP%\s3b\genbank.gd`) read the bank and built the new one. Every `a` came from production `compute_next_term`, every `q` from `format_question` and every `d` from `rubric_rating` (never typed by hand). Options of unchanged puzzles were kept. Options of changed, extended and new puzzles were written by hand. The generated text was applied to `BANK` with the edit tool and then compared line by line with the generator output (identical).

**Removed (8).** beginner-08 (`add` 1 `[14, 15, 16, 17, 18, 19]`, trivial, option 19 is a displayed term; report plan). easy-03 (`[96, 48, 24, 12, 6]`, reversed chain of easy-00, `NEAR_DUPLICATE`; report plan). easy-06 (`[486, 162, 54, 18, 6]`, scaled mirror of easy-02, `NEAR_DUPLICATE`; this task's choice, the report kept it). intermediate-06 (`div` 4 `[2048, 512, 128, 32]`, scaled mirror of intermediate-05; report plan). intermediate-12 (`[2, 3, 5, 8, 13]`, shares `2, 3, 5, 8` with intermediate-00; report plan). advanced-04 (`mul_add` 2,3 `[1, 5, 13, 29, 61]`, same differences as advanced-03; report plan). advanced-06 (`[4, 12, 28, 60]`, 4 terms and a same-difference tail; report plan). advanced-13 (`alt_add` 6,4 `[98, 104, 108, 114]`, 4 terms; report plan).

**Added (8).** One new Easy puzzle: `add` 14 `[120, 134, 148, 162]`, answer 176, d 8 (restores 15 in Easy after the extra mirror removal; Easy because `n` is 11 or more and not round). The report's seven 5-term Expert candidates, all verified valid as given with the report's answers and d 17 or 18: `alt_add` 10,20 `[10, 20, 40, 50, 70]` a 80 d 17; `growing_add` 5,5 `[5, 10, 20, 35, 55]` a 80 d 17; `mul_add` 2,10 `[5, 20, 50, 110, 230]` a 470 d 18; `growing_add` 2,5 `[4, 6, 13, 25, 42]` a 64 d 18; `alt_add` 30,10 `[20, 50, 60, 90, 100]` a 130 d 18; `mul_add` 4,10 `[0, 10, 50, 210, 850]` a 3410 d 18; `growing_add` 3,10 `[5, 8, 21, 44, 77]` a 120 d 18.

**Final bank, all 75 puzzles** (new id = position in the new level array, old id = v1 position, `a` is the final answer, old d = stored v1 rating, new d = production `rubric_rating`). Within Intermediate, Advanced and Expert the puzzles are grouped by rule family in rule-table order and by ascending `d` inside a family (the grouping the file already had, made stable). Beginner and Easy keep their authored order, with moved puzzles inserted.

| new id | old id | terms | a | old d | new d | action |
|---|---|---|---|---|---|---|
| beginner-00 | beginner-00 | [2, 4, 6, 8] | 10 | 2 | 1 | kept (only d recalculated) |
| beginner-01 | beginner-01 | [5, 10, 15, 20] | 25 | 2 | 2 | kept (only d recalculated) |
| beginner-02 | beginner-02 | [100, 90, 80, 70] | 60 | 4 | 1 | kept (only d recalculated) |
| beginner-03 | beginner-03 | [2, 5, 8, 11] | 14 | 2 | 1 | kept (only d recalculated) |
| beginner-04 | beginner-04 | [7, 14, 21, 28] | 35 | 3 | 3 | kept (only d recalculated) |
| beginner-05 | beginner-05 | [3, 7, 11, 15, 19] | 23 | 1 | 2 | kept (only d recalculated) |
| beginner-06 | beginner-06 | [30, 27, 24, 21, 18, 15] | 12 | 1 | 1 | kept (only d recalculated) |
| beginner-07 | beginner-07 | [27, 25, 23, 21, 19, 17, 15] | 13 | 1 | 1 | kept (only d recalculated) |
| beginner-08 | beginner-09 | [40, 36, 32, 28] | 24 | 2 | 2 | kept (only d recalculated) |
| beginner-09 | beginner-10 | [4, 10, 16, 22, 28] | 34 | 2 | 3 | kept (only d recalculated) |
| beginner-10 | beginner-11 | [120, 115, 110, 105, 100] | 95 | 2 | 2 | kept (only d recalculated) |
| beginner-11 | beginner-12 | [62, 56, 50, 44] | 38 | 3 | 3 | kept; hint_sw reworded |
| beginner-12 | beginner-13 | [112, 116, 120, 124] | 128 | 3 | 3 | kept (only d recalculated) |
| beginner-13 | beginner-14 | [150, 159, 168, 177] | 186 | 4 | 4 | kept (only d recalculated) |
| beginner-14 | easy-12 | [150, 170, 190, 210] | 230 | 8 | 2 | moved Easy to Beginner (v2 d 2) |
| easy-00 | easy-00 | [3, 6, 12, 24] | 48 | 6 | 6 | kept (only d recalculated) |
| easy-01 | easy-01 | [64, 32, 16, 8] | 4 | 6 | 5 | kept (only d recalculated) |
| easy-02 | easy-02 | [1, 3, 9, 27, 81] | 243 | 5 | 7 | kept (only d recalculated) |
| easy-03 | easy-04 | [5, 10, 20, 40, 80] | 160 | 5 | 6 | kept (only d recalculated) |
| easy-04 | easy-05 | [9, 18, 36, 72] | 144 | 6 | 7 | kept (only d recalculated) |
| easy-05 | intermediate-00 | [1, 1, 2, 3, 5] | 8 | 9 | 5 | moved Intermediate to Easy (canonical fibonacci) |
| easy-06 | intermediate-01 | [1, 4, 9, 16] | 25 | 10 | 6 | moved Intermediate to Easy (square from 1) |
| easy-07 | easy-07 | [5, 17, 29, 41, 53] | 65 | 6 | 7 | kept (only d recalculated) |
| easy-08 | easy-08 | [12, 27, 42, 57] | 72 | 7 | 7 | kept (only d recalculated) |
| easy-09 | easy-09 | [90, 77, 64, 51] | 38 | 7 | 7 | kept; hint_sw reworded |
| easy-10 | easy-10 | [110, 135, 160, 185, 210] | 235 | 7 | 8 | kept (only d recalculated) |
| easy-11 | easy-11 | [4, 12, 36, 108] | 324 | 7 | 7 | kept (only d recalculated) |
| easy-12 | easy-13 | [400, 385, 370, 355] | 340 | 8 | 7 | kept (only d recalculated) |
| easy-13 | easy-14 | [640, 632, 624, 616] | 608 | 8 | 8 | kept (only d recalculated) |
| easy-14 | - | [120, 134, 148, 162] | 176 | - | 8 | NEW (added) |
| intermediate-00 | intermediate-05 | [1, 4, 16, 64] | 256 | 10 | 11 | kept (only d recalculated) |
| intermediate-01 | intermediate-07 | [1250, 250, 50, 10] | 2 | 11 | 9 | kept (only d recalculated) |
| intermediate-02 | intermediate-08 | [2592, 432, 72, 12] | 2 | 12 | 10 | kept (only d recalculated) |
| intermediate-03 | intermediate-09 | [9, 16, 25, 36] | 49 | 9 | 10 | kept in Intermediate; terms changed [4, 9, 16, 25, 36] to [9, 16, 25, 36] (shared run of 4 with new Easy puzzle 1, 4, 9, 16), answer 49 unchanged, options unchanged |
| intermediate-04 | intermediate-10 | [25, 36, 49, 64] | 81 | 10 | 10 | kept (only d recalculated) |
| intermediate-05 | intermediate-11 | [81, 100, 121, 144] | 169 | 11 | 11 | kept (only d recalculated) |
| intermediate-06 | advanced-00 | [1, 8, 27, 64] | 125 | 14 | 11 | moved Advanced to Intermediate (canonical cube) |
| intermediate-07 | intermediate-13 | [3, 4, 7, 11, 18, 29] | 47 | 9 | 10 | kept (only d recalculated) |
| intermediate-08 | intermediate-14 | [6, 7, 13, 20] | 33 | 10 | 10 | kept (only d recalculated) |
| intermediate-09 | expert-00 | [3, 4, 6, 9, 13] | 18 | 17 | 9 | moved Expert to Intermediate AND terms changed [2, 3, 5, 8, 12] to [3, 4, 6, 9, 13], answer 17 to 18, hints rewritten (first and delta), options rebuilt (shared run of 4 with intermediate-00) |
| intermediate-10 | advanced-09 | [5, 7, 10, 12, 15, 17] | 20 | 13 | 9 | moved Advanced to Intermediate (alt_add, both steps at most 9) |
| intermediate-11 | advanced-10 | [10, 14, 15, 19, 20, 24, 25, 29] | 30 | 13 | 9 | moved Advanced to Intermediate |
| intermediate-12 | advanced-11 | [12, 17, 20, 25, 28, 33] | 36 | 13 | 10 | moved Advanced to Intermediate |
| intermediate-13 | advanced-12 | [30, 37, 39, 46, 48] | 55 | 14 | 11 | moved Advanced to Intermediate |
| intermediate-14 | advanced-14 | [40, 49, 54, 63, 68] | 77 | 15 | 11 | moved Advanced to Intermediate AND extended to 5 terms by appending 68; answer 68 to 77; options rebuilt |
| advanced-00 | intermediate-02 | [3, 12, 48, 192] | 768 | 11 | 15 | moved Intermediate to Advanced (mul by 4, answer above 500) |
| advanced-01 | intermediate-03 | [1, 5, 25, 125, 625] | 3125 | 10 | 15 | moved Intermediate to Advanced (mul by 5, answer above 500) |
| advanced-02 | intermediate-04 | [3, 18, 108, 648] | 3888 | 12 | 16 | moved Intermediate to Advanced AND terms changed [2, 12, 72, 432] to [3, 18, 108, 648], answer 2592 to 3888, options rebuilt (reversed run of 5 with intermediate-08) |
| advanced-03 | advanced-01 | [125, 216, 343, 512] | 729 | 15 | 15 | kept (only d recalculated) |
| advanced-04 | advanced-02 | [729, 1000, 1331, 1728] | 2197 | 15 | 15 | kept; hint_sw reworded |
| advanced-05 | expert-01 | [3, 5, 9, 15, 23, 33] | 45 | 17 | 14 | moved Expert to Advanced |
| advanced-06 | expert-02 | [1, 4, 8, 13, 19, 26, 34] | 43 | 17 | 14 | moved Expert to Advanced |
| advanced-07 | expert-04 | [15, 22, 32, 45, 61] | 80 | 18 | 14 | moved Expert to Advanced; hint_sw uses plural Mapengo |
| advanced-08 | advanced-03 | [3, 7, 15, 31, 63] | 127 | 13 | 15 | kept (only d recalculated) |
| advanced-09 | advanced-05 | [2, 9, 23, 51, 107] | 219 | 14 | 15 | kept (only d recalculated) |
| advanced-10 | advanced-07 | [5, 17, 41, 89, 185] | 377 | 15 | 16 | extended to 5 terms by appending 185; answer 185 to 377; options rebuilt |
| advanced-11 | advanced-08 | [20, 49, 107, 223, 455] | 919 | 16 | 16 | extended to 5 terms by appending 455; answer 455 to 919; hints rewritten; options rebuilt |
| advanced-12 | expert-11 | [10, 22, 27, 39, 44] | 56 | 18 | 15 | moved Expert to Advanced |
| advanced-13 | expert-12 | [85, 89, 104, 108, 123] | 127 | 19 | 16 | moved Expert to Advanced |
| advanced-14 | expert-13 | [30, 50, 57, 77, 84] | 104 | 19 | 16 | moved Expert to Advanced AND extended to 5 terms by appending 84; answer 84 to 104; options rebuilt |
| expert-00 | - | [5, 10, 20, 35, 55] | 80 | - | 17 | NEW (added) |
| expert-01 | - | [4, 6, 13, 25, 42] | 64 | - | 18 | NEW (added) |
| expert-02 | - | [5, 8, 21, 44, 77] | 120 | - | 18 | NEW (added) |
| expert-03 | expert-03 | [8, 11, 21, 38, 62] | 93 | 18 | 19 | kept (only d recalculated) |
| expert-04 | expert-05 | [50, 56, 67, 83, 104] | 130 | 19 | 19 | kept (only d recalculated) |
| expert-05 | expert-06 | [70, 79, 96, 121, 154] | 195 | 20 | 20 | extended to 5 terms by appending 154; answer 154 to 195; options rebuilt |
| expert-06 | - | [5, 20, 50, 110, 230] | 470 | - | 18 | NEW (added) |
| expert-07 | - | [0, 10, 50, 210, 850] | 3410 | - | 18 | NEW (added) |
| expert-08 | expert-07 | [2, 7, 22, 67, 202] | 607 | 18 | 19 | extended to 5 terms by appending 202; answer 202 to 607; options rebuilt |
| expert-09 | expert-08 | [2, 16, 58, 184, 562] | 1696 | 20 | 19 | extended to 5 terms by appending 562; answer 562 to 1696; hints rewritten; options rebuilt |
| expert-10 | expert-09 | [1, 7, 37, 187, 937] | 4687 | 19 | 19 | extended to 5 terms by appending 937; answer 937 to 4687; options rebuilt |
| expert-11 | expert-10 | [3, 16, 42, 94, 198] | 406 | 19 | 19 | kept (only d recalculated) |
| expert-12 | - | [10, 20, 40, 50, 70] | 80 | - | 17 | NEW (added) |
| expert-13 | - | [20, 50, 60, 90, 100] | 130 | - | 18 | NEW (added) |
| expert-14 | expert-14 | [90, 101, 119, 130, 148] | 159 | 20 | 20 | extended to 5 terms by appending 148; answer 148 to 159; options rebuilt |

Open issues from Step 1 that needed a change to the report's plan: intermediate-08 / intermediate-04 (reversed run, cross-level): intermediate-04 (now advanced-02) was changed to `[3, 18, 108, 648]`. intermediate-09 / intermediate-01 (shared run of 4, cross-level): intermediate-09 (now intermediate-03) was changed to `[9, 16, 25, 36]`. expert-00 / intermediate-00 (shared run of 4, cross-level): expert-00 (now intermediate-09) was changed to `[3, 4, 6, 9, 13]` (still `growing_add` 1,1, Intermediate, d 9). easy-06 / easy-02 (mirror): easy-06 was removed. The nine 4-term multi-step puzzles kept by the report's plan were all extended to 5 terms by appending their current answer (advanced-07, advanced-08, advanced-14, expert-06, expert-07, expert-08, expert-09, expert-13, expert-14). advanced-06 and advanced-13 were removed instead.

**Decisions where the spec allowed a choice.** (1) easy-06 removed, not easy-02, because easy-02 starts at 1 and so mirrors any `div` by 3, while easy-06 starts at 486. (2) intermediate-04 changed rather than intermediate-08, so the Intermediate `div` puzzle stays. (3) expert-00 changed rather than intermediate-00, so the textbook `[1, 1, 2, 3, 5]` stays. (4) One new Easy puzzle (`add` 14, d 8). (5) Options of changed, extended and new puzzles are valid (four distinct integers, answer once, sorted ascending), contain no displayed term and avoid an obvious last-digit giveaway. The full option rebuild for all 75 puzzles is task 6.12.

**Hint changes** (old to new). All stay `not_reviewed`. No review record was touched.

| puzzle (new id) | field | old | new |
|---|---|---|---|
| beginner-11 (old beginner-12) | hint_sw | Kila namba ni 6 chini ya namba iliyotangulia. | Punguza 6 kila mara. |
| easy-09 | hint_sw | Kila namba ni 13 chini ya namba iliyotangulia. | Punguza 13 kila mara. |
| intermediate-09 (old expert-00) | hint | The added amount increases by 1. | The added amount starts at 1 and grows by 1 each time. |
| intermediate-09 (old expert-00) | hint_sw | Kiasi kinachoongezwa huongezeka kwa 1. | Kiasi kinachoongezwa huanza na 1, kisha huongezeka kwa 1 kila mara. |
| advanced-04 (old advanced-02) | hint_sw | Kila namba ni namba nzima inayozidishwa mara tatu: namba mara namba mara namba. | Kila namba ni namba nzima iliyozidishwa yenyewe mara tatu: namba mara namba mara namba. |
| advanced-07 (old expert-04) | hint_sw | Pengo kati ya namba huanza na 7 na huongezeka kwa 3 kila mara. | Mapengo kati ya namba huanza na 7 na huongezeka kwa 3 kila mara. |
| advanced-11 (old advanced-08) | hint | Two things happen each time: multiply by 2, then add 9. | Each time, multiply by 2, then add 9. |
| advanced-11 (old advanced-08) | hint_sw | Mambo mawili hutokea kila mara: zidisha kwa 2, kisha ongeza 9. | Kila mara, zidisha kwa 2, kisha ongeza 9. |
| expert-09 (old expert-08) | hint | Each number is 3 times the one before, plus 10. | Multiply by 3, then add 10 each time. |
| expert-09 (old expert-08) | hint_sw | Kila namba ni mara 3 ya namba iliyotangulia, kisha ongeza 10. | Zidisha kwa 3, kisha ongeza 10 kila mara. |

The old advanced-04 (removed) is the one report-named hint that is no longer in the bank. The English hints of beginner-11 and easy-09 were not changed (the report named only the Kiswahili). The new puzzles got hints in the approved patterns (final text in `BANK`). The hints of moved puzzles needed no change to match their new level (Beginner, Easy and Intermediate hints show their parameters). The Kiswahili phrases `mapengo`, `iliyozidishwa yenyewe mara tatu` and `Punguza N kila mara` are pending native-speaker review.

### Procedure step 6: validation of the rebalanced bank (this continuation)

State verified before starting: `puzzle_bank.gd` A7F2A5A37B4217AC448E4D53914BB3FAC2750353017BBCD9347B0AF4B6126701, `run_tests.gd` 8BFC07F233A99D07C4B0C035F200E6ED8BEFE1BA40E0232DF6116979AFD5CD6D, `main.gd` 484D7E5C...23F67, `round_builder.gd` 28C60F30...D6E39, `project.godot` 8020D23F...C1F0A (all equal to the expected values). No Godot process was running.

Method: the temporary script `%TEMP%\s3b\verify.gd` (outside the project, read-only) was inspected and rerun in this attempt (`--headless --path . --script`, foreground, exit code 0, stderr 0 bytes). It calls the production functions and an independent reference simulation written in the script. For every puzzle it checks: `validate_bank()` returns no error; the reference simulation says the terms follow the rule and its next term equals both `a` and `compute_next_term`; `q == format_question(terms)`; `d == rubric_rating(terms, rule)` and `d` inside the band of its level; `lint_hints(puzzle, level)` returns no warning; the number of terms is at least the rule's minimum; options sorted. It also scans every rule id over its full parameter range for other rules that fit the displayed terms.

| Check | Result |
|---|---|
| `validate_bank()` (defaults, exactly 15 per level) | 0 errors |
| Puzzles per level | 15, 15, 15, 15, 15 |
| `d == rubric_rating` (75), `d` in band | 0 mismatches |
| `q == format_question(terms)`, `a == compute_next_term` and reference next term | 0 mismatches |
| `lint_hints(puzzle, own level)` | 0 warnings |
| `NEAR_DUPLICATE`, `TOO_FEW_TERMS`, `DUPLICATE_TERMS` | 0 |
| Ambiguity scan (other rule or parameters that also fit the displayed terms but give a different next term) | 0 puzzles; 92 other fits all give the same next term |
| Option leaks (displayed term shown as an option; left for 6.12) | beginner-07 (15), easy-01 (8), easy-13 (616) |

| Level | Count | d distribution | Mean d | Largest share | Rule ids |
|---|---|---|---|---|---|
| Beginner | 15 | 1: 5, 2: 5, 3: 4, 4: 1 | 2.067 | 33.3% | add, sub |
| Easy | 15 | 5: 2, 6: 3, 7: 7, 8: 3 | 6.733 | 46.7% | mul, div, fibonacci, square, add, sub |
| Intermediate | 15 | 9: 4, 10: 6, 11: 5 | 10.067 | 40.0% | mul, div, square, cube, fibonacci, growing_add, alt_add |
| Advanced | 15 | 14: 3, 15: 7, 16: 5 | 15.133 | 46.7% | mul, cube, growing_add, mul_add, alt_add |
| Expert | 15 | 17: 2, 18: 5, 19: 6, 20: 2 | 18.533 | 40.0% | growing_add, mul_add, alt_add |

Same result as the interrupted attempt's `%TEMP%\s3b\verify.out`.

### Procedure step 7: tests revised

File: `tests/run_tests.gd`, SHA-256 `3FE8301360A856E324C2873FFBA62732CC87CD6F2521BF981D920109A3277A8C` (5775 lines; the Task 6.10 version `8BFC07F2...` had 5655). Hygiene checked by script: CRLF only (5775 CRLF, 0 bare LF), UTF-8 without BOM, 0 non-ASCII bytes, 0 tabs, 0 trailing-whitespace lines, every indent a multiple of 4. No `get_script_method_list`, `get_method_list` or `has_method` call remains.

Removed helper functions (v1 only, 54): `_p13_*` (ref tier, modifier total, max term, literal/tier cases, grid, bad-terms, unknown-id and param problems, report), `_p14_*` (ref rating, parameter and max-term sweeps, random compare, literal pairs, repeatability), `_p15_*` (ref rating, group/fresh/appended checks, sweep, literal, add/sub, vacuity, repeatability) and `_re_examples`, `_re_tier_rows`, `_re_problem`.

Added (49): `_rv_*` helpers (reference rating, canonical, base, modifiers, grid, raise-parameter, raise-div, raise-root, raise-max-term, answer size and canonical, count windows, worked examples, tier rows, boundary rows, known drops, invalid rows), `_nd_*` helpers (near-duplicate), `_min_displayed_terms`, `_bank_shared_run`, `_bank_diffs`, `_bank_contains_run`, `_bank_clash`, and tests `test_rubric_v2_boundaries`, `test_rubric_reads_only_terms_and_rule`, `test_v2_too_few_terms`, `test_v2_near_duplicates`, `test_v2_shipped_bank_rubric`. Rewritten in place: `test_property_13_rubric_bounds`, `test_property_14_rubric_monotonicity`, `test_property_15_displayed_terms`, `test_rubric_examples`.

Changed or removed assertions, with the spec reason and the v2 replacement:

| v1 assertion | Reason (design.md, requirements.md) | v2 replacement |
|---|---|---|
| P13 v1: rating = tier base + modifier total, base in band, total 0..3 including the Length modifier | v2 removes Length, adds Large (answer size) and Non-round (Req 2.15, 2.16) | P13 v2 (25 PASS lines): bounds 1..20, base plus Messy, Large and Non-round, band check, -1 cases, over 4267 valid inputs |
| P14 v1: a larger parameter or max_term never lowers d | False by design in v2 (round steps and round answers rate easier; Req 2.18) | P14 v2 (43 PASS lines): part 1 tier order with equal modifiers, part 2 answer size, part 3 canonical starts, each with a vacuity guard and a restriction-matters check; the exceptions are tested as examples |
| P15 v1: 4 displayed terms add exactly 1 point | Length modifier removed (Req 2.16, 2.17) | P15 v2 (24 PASS lines): term count never changes the rating, 10800 window comparisons, suffix, alternating and growing-add generators |
| v1 worked examples and tier rows | Table and examples changed in v2 | 20 worked examples, 28 tier-row cases, 10 tier-order checks (one per rule id) plus the table-bases check |
| none (new) | Tier and modifier boundaries | `test_rubric_v2_boundaries`: 104 literal cases |
| none (new) | Req 2.18 known drops | 22 literal cases (11 pairs) and the list of changes -5, -6, -6, -6, -6, -1, -2, -1, -1, -1, +4 |
| none (new) | Rating reads only terms and rule | `test_rubric_reads_only_terms_and_rule`: 825 cases over the shipped bank, plus a non-vacuity check |
| none (new) | TOO_FEW_TERMS | `test_v2_too_few_terms` (17 PASS lines) |
| none (new) | NEAR_DUPLICATE, including non-duplicates | `test_v2_near_duplicates` (24 PASS lines) |
| none (new) | No false positives in the shipped bank | `test_v2_shipped_bank_rubric` (11 PASS lines) |

The equal-strength statement rests on the replacement names, counts and the spec mapping above. I did not compare all 5775 lines one by one. The one deliberate narrowing is P14: v1's unconditional monotonicity is replaced by the v2 premises, as design.md states.

The two late fixes (suite2 failures), checked against the spec and the Task 6.10 version:
- "Property 14 (v2) part 1 div: enough eligible pairs and at least one strict rise" is a vacuity guard, not the property. The `div` domain has only n in {2, 3, 4, 8, 9} to raise within, so it gives 21 eligible pairs (21 strict). The guard is now at least 20 pairs for `div` and 50 for the other rules, with at least 1 strict rise kept. The monotonicity comparison itself (`_rv_compare_all`) was not touched. Not weakened in substance. A guard of 20 against 21 is tight, so a change to the div generator would trip it, which is the intended alarm.
- "v2 bank one level with a 16th puzzle: only TOO_MANY_PUZZLES easy..." keeps its exact checks (signature, size 1, level "easy", index -1, message `Level 'easy' has 16 puzzles, allows 15.`), identical to the 6.10 assertion and to the production message at `scripts/puzzle_bank.gd` line 503. Only the fixture puzzle changed, from terms 50..53 to 5000..5003, so the 16th puzzle no longer raises NEAR_DUPLICATE against the fixture bank. Not weakened.

### Procedure step 8: verification

All runs: Godot 4.8 console exe, project root, stdout and stderr to separate files under `%TEMP%\s3c`, foreground, one command per call. File hashes before and after: `puzzle_bank.gd` A7F2A5A3..., `run_tests.gd` 3FE83013..., `main.gd` 484D7E5C..., `round_builder.gd` 28C60F30..., `project.godot` 8020D23F... (all as specified, unchanged).

| Command | Exit code | stderr | Result | Runtime |
|---|---|---|---|---|
| `--path . --headless --script res://tests/run_tests.gd` | 0 | empty (0 bytes) | `Summary: passed 743, failed 0, skipped 1` (the skip is `release checks: not requested`) | 87 s |
| `... --script res://tests/run_tests.gd -- --calibrate` | 0 | empty | `Summary: passed 29, failed 0, skipped 0` | 2 s |
| `--path . --headless --quit` | 0 | empty | Banner only, no script errors | 1 s |

Property timings from the suite: P13 v2 4267 valid inputs in 1395 ms, P14 v2 1744 ms, P15 v2 10800 windows in 932 ms.

Calibrate code review: `_cal_round_checks` calls the real `RoundBuilder.build_round(level, total, rng)` and reads the result in the returned order (no sort or copy). `CAL_ROUND_SEEDS` is 200 per level, with `total` read from `TOTAL_QUESTIONS` in `main.gd`. It checks 10 puzzles, no repeats and non-decreasing d. Bank checks: validate_bank clean, stored d equals `rubric_rating` for all 75, every d inside its band, at least 3 distinct d per level, no single d above 60 percent, strictly rising level means, at least 2 rule ids in intermediate, advanced and expert. These match the design's calibration checks. The banner text still says "task 6.5".

Calibrate per-level table (observed):

| Level | Count | Min-Max d | Mean d | Distinct d | Largest share | d counts | Rule ids |
|---|---|---|---|---|---|---|---|
| Beginner | 15 | 1-4 | 2.067 | 4 | 33.3% (d=1 x5) | 1:5, 2:5, 3:4, 4:1 | add 9, sub 6 |
| Easy | 15 | 5-8 | 6.733 | 4 | 46.7% (d=7 x7) | 5:2, 6:3, 7:7, 8:3 | add 4, div 1, fibonacci 1, mul 5, square 1, sub 3 |
| Intermediate | 15 | 9-11 | 10.067 | 3 | 40.0% (d=10 x6) | 9:4, 10:6, 11:5 | alt_add 5, cube 1, div 2, fibonacci 2, growing_add 1, mul 1, square 3 |
| Advanced | 15 | 14-16 | 15.133 | 3 | 46.7% (d=15 x7) | 14:3, 15:7, 16:5 | alt_add 3, cube 2, growing_add 3, mul 3, mul_add 4 |
| Expert | 15 | 17-20 | 18.533 | 4 | 40.0% (d=19 x6) | 17:2, 18:5, 19:6, 20:2 | alt_add 3, growing_add 6, mul_add 6 |

Round check: 200 seeded rounds of 10 per level, all PASS. No Godot process left running.

Mutation checks: pending, separate run.


### Procedure step 8b: mutation checks

Method: `%TEMP%\s3c\mutate.ps1` (one script, sequential, foreground). For each mutation it replaced one exact text in `scripts/puzzle_bank.gd` (CRLF-aware), required exactly one match and a changed SHA-256, ran the reduced runner, recorded exit code, FAIL count and the first failing checks, then restored the original bytes in a `finally` block and compared the hash with A7F2A5A3... after every mutation. All 49 mutations matched once. No run produced a real `SCRIPT ERROR` line (classified separately from assertion failures).

Reduced runner: `%TEMP%\s3c\run_reduced.gd`, a copy of `tests/run_tests.gd` with release checks removed. Registrations kept: the self-check, `test_property_13_rubric_bounds`, `test_property_14_rubric_monotonicity` (tier order), `test_property_15_displayed_terms`, `test_rubric_examples` (worked examples), `test_rubric_v2_boundaries`, `test_rubric_reads_only_terms_and_rule`, `test_v2_too_few_terms`, `test_v2_near_duplicates`, `test_v2_shipped_bank_rubric`. Unmutated baseline: exit 0, 201 PASS, 0 FAIL.

Not mutated as stated: "rating reading stored a or o" is not expressible as a text edit (`rubric_rating` receives only `terms` and `rule`). The stand-in (#22) makes it read the last displayed term instead of the computed next term. The near-duplicate code has four signatures (forward run, reversed run, same differences, scaled mirror), so four were disabled.

| # | Mutation | Applied | Exit | Fails | First failing check | Verdict |
|---|---|---|---|---|---|---|
| 1 | tier add/sub Beginner->Easy | yes | 1 | 16 | Property 13 (v2) add ;; Property 13 (v2) sub ;; Property 14 (v2) part 1 add | KILLED |
| 2 | tier mul Easy->Intermediate | yes | 1 | 8 | Property 13 (v2) mul ;; Property 15 (v2) mul ;; Property 15 (v2) literal | KILLED |
| 3 | tier div Easy->Intermediate | yes | 1 | 7 | Property 13 (v2) div ;; Property 14 (v2) part 1 div ;; Property 15 (v2) div | KILLED |
| 4 | tier square canonical Easy->Intermediate | yes | 1 | 8 | Property 13 (v2) square ;; Property 14 (v2) part 1 square ;; Property 15 (v2) square | KILLED |
| 5 | tier cube non-canonical Advanced->Expert | yes | 1 | 6 | Property 13 (v2) cube ;; Property 15 (v2) cube ;; Rubric v2 tier table cube row 2 | KILLED |
| 6 | tier cube canonical Intermediate->Advanced | yes | 1 | 8 | Property 13 (v2) cube ;; Property 14 (v2) part 1 cube ;; Property 15 (v2) cube | KILLED |
| 7 | tier mul_add large Expert->Advanced | yes | 1 | 9 | Property 13 (v2) mul_add ;; Property 14 (v2) part 1 mul_add ;; Property 15 (v2) mul_add | KILLED |
| 8 | tier mul_add small Advanced->Expert | yes | 1 | 9 | Property 13 (v2) mul_add ;; Property 14 (v2) part 1 mul_add ;; Property 15 (v2) mul_add | KILLED |
| 9 | tier growing_add (1,1) Intermediate->Advanced | yes | 1 | 8 | Property 13 (v2) growing_add ;; Property 15 (v2) growing_add ;; Rubric v2 worked example 12 | KILLED |
| 10 | modifier messy removed | yes | 1 | 23 | Property 13 (v2) add ;; Property 13 (v2) sub ;; Property 13 (v2) mul | KILLED |
| 11 | modifier large removed | yes | 1 | 47 | Property 13 (v2) add ;; Property 13 (v2) sub ;; Property 13 (v2) mul | KILLED |
| 12 | modifier non-round removed | yes | 1 | 48 | Property 13 (v2) add ;; Property 13 (v2) sub ;; Property 13 (v2) mul | KILLED |
| 13 | messy min 6->7 | yes | 1 | 27 | Property 13 (v2) add ;; Property 13 (v2) sub ;; Property 13 (v2) mul | KILLED |
| 14 | messy min 6->5 | yes | 1 | 31 | Property 13 (v2) add ;; Property 13 (v2) sub ;; Property 13 (v2) mul | KILLED |
| 15 | messy: p % 10 != 0 removed | yes | 1 | 32 | Property 13 (v2) add ;; Property 13 (v2) sub ;; Property 13 (v2) mul | KILLED |
| 16 | large answer 100->101 | yes | 1 | 13 | Property 13 (v2) add ;; Property 13 (v2) sub ;; Property 13 (v2) div | KILLED |
| 17 | large answer 100->99 | yes | 1 | 7 | Property 13 (v2) add ;; Property 13 (v2) sub ;; Property 13 (v2) fibonacci | KILLED |
| 18 | non-round min 20->21 | yes | 0 | 0 |  | SURVIVED |
| 19 | non-round min 20->19 | yes | 1 | 10 | Property 13 (v2) sub ;; Property 13 (v2) alt_add ;; Property 14 (v2) part 1 add | KILLED |
| 20 | non-round: % 10 != 0 removed | yes | 1 | 38 | Property 13 (v2) add ;; Property 13 (v2) sub ;; Property 13 (v2) mul | KILLED |
| 21 | Length (4-term) modifier reintroduced | yes | 1 | 45 | Property 13 (v2) add ;; Property 13 (v2) sub ;; Property 13 (v2) mul | KILLED |
| 22 | rating reads last stored term instead of computed next | yes | 1 | 57 | Property 13 (v2) add ;; Property 13 (v2) sub ;; Property 13 (v2) mul | KILLED |
| 23 | canonical fibonacci (0,1) dropped | yes | 1 | 4 | Property 13 (v2) fibonacci ;; Property 14 (v2) parts 2 and 3 fibonacci ;; Property 15 (v2) fibonacci | KILLED |
| 24 | canonical fibonacci (1,1) dropped | yes | 1 | 8 | Property 13 (v2) fibonacci ;; Property 15 (v2) fibonacci ;; Rubric v2 worked example 8 | KILLED |
| 25 | canonical square start 1->2 | yes | 1 | 8 | Property 13 (v2) square ;; Property 14 (v2) part 1 square ;; Property 15 (v2) square | KILLED |
| 26 | canonical cube start 1->2 | yes | 1 | 8 | Property 13 (v2) cube ;; Property 14 (v2) part 1 cube ;; Property 15 (v2) cube | KILLED |
| 27 | mul next boundary <= to < | yes | 0 | 0 |  | SURVIVED |
| 28 | mul next max 500->501 | yes | 0 | 0 |  | SURVIVED |
| 29 | alt_add one-large treated like both (>=1 -> Advanced... one<->both) | yes | 1 | 7 | Property 13 (v2) alt_add ;; Property 15 (v2) alt_add ;; Rubric v2 worked example 18 | KILLED |
| 30 | alt_add small max 9->10 | yes | 1 | 10 | Property 13 (v2) alt_add ;; Property 14 (v2) parts 2 and 3 alt_add ;; Property 15 (v2) alt_add | KILLED |
| 31 | alt_add x counts at >= 9 (off by one) | yes | 1 | 6 | Property 13 (v2) alt_add ;; Property 14 (v2) parts 2 and 3 alt_add ;; Property 15 (v2) alt_add | KILLED |
| 32 | alt_add y counts at >= 9 (off by one) | yes | 1 | 4 | Property 13 (v2) alt_add ;; Property 14 (v2) parts 2 and 3 alt_add ;; Property 15 (v2) alt_add | KILLED |
| 33 | growing_add delta <= to < | yes | 1 | 4 | Property 13 (v2) growing_add ;; Property 14 (v2) parts 2 and 3 growing_add ;; Property 15 (v2) growing_add | KILLED |
| 34 | growing_add max delta 4->5 | yes | 1 | 8 | Property 13 (v2) growing_add ;; Property 14 (v2) parts 2 and 3 growing_add ;; Property 15 (v2) growing_add | KILLED |
| 35 | mul_add n <= to < | yes | 1 | 6 | Property 13 (v2) mul_add ;; Property 14 (v2) parts 2 and 3 mul_add ;; Property 15 (v2) mul_add | KILLED |
| 36 | mul_add max n 9->10 | yes | 1 | 7 | Property 13 (v2) mul_add ;; Property 14 (v2) parts 2 and 3 mul_add ;; Property 15 (v2) mul_add | KILLED |
| 37 | mul_add m == 2 -> >= 2 | yes | 1 | 8 | Property 13 (v2) mul_add ;; Property 14 (v2) parts 2 and 3 mul_add ;; Property 15 (v2) mul_add | KILLED |
| 38 | add/sub small step <= 10 to < 10 | yes | 0 | 0 |  | SURVIVED |
| 39 | add/sub max term 500 -> 501 | yes | 1 | 6 | Property 13 (v2) add ;; Property 13 (v2) sub ;; Property 14 (v2) parts 2 and 3 add | KILLED |
| 40 | TOO_FEW_TERMS check removed | yes | 1 | 5 | TOO_FEW_TERMS alt_add x=2 y=3 [5, 7, 10, 12], a = 15 (design example) ;; TOO_FEW_TERMS growing_add with 4 terms ;; TOO_FEW_TERMS mul_add with 4 terms | KILLED |
| 41 | TOO_FEW_TERMS alt_add min 5->4 | yes | 1 | 3 | MIN_TERMS_BY_RULE lists alt_add, growing_add and mul_add with 5 and nothing else ;; TOO_FEW_TERMS alt_add x=2 y=3 [5, 7, 10, 12], a = 15 (design example) ;; TOO_FEW_TERMS with a wrong answer still reports ANSWER_MISMATCH | KILLED |
| 42 | TOO_FEW_TERMS growing_add min 5->4 | yes | 1 | 2 | MIN_TERMS_BY_RULE lists alt_add, growing_add and mul_add with 5 and nothing else ;; TOO_FEW_TERMS growing_add with 4 terms | KILLED |
| 43 | TOO_FEW_TERMS mul_add min 5->4 | yes | 1 | 3 | MIN_TERMS_BY_RULE lists alt_add, growing_add and mul_add with 5 and nothing else ;; TOO_FEW_TERMS mul_add with 4 terms ;; Near-duplicate differences tail | KILLED |
| 44 | TOO_FEW_TERMS: size < to <= | yes | 1 | 9 | TOO_FEW_TERMS alt_add with 5 terms ;; TOO_FEW_TERMS growing_add with 5 terms ;; TOO_FEW_TERMS mul_add with 5 terms | KILLED |
| 45 | near-dup signature 1 (forward run) disabled | yes | 1 | 6 | Near-duplicate fibonacci overlap ;; Near-duplicate cross-level overlap ;; Near-duplicate cross-level overlap with two earlier puzzles | KILLED |
| 46 | near-dup signature 2 (reversed run) disabled | yes | 1 | 2 | Near-duplicate exact reverse ;; Near-duplicate reversed chain | KILLED |
| 47 | near-dup signature 3 (same differences) disabled | yes | 1 | 3 | Near-duplicate same differences, shifted ;; Near-duplicate differences tail ;; Near-duplicate flagged | KILLED |
| 48 | near-dup signature 4 (scaled mirror) disabled | yes | 1 | 3 | Near-duplicate scaled mirror, scale 32 ;; Near-duplicate scaled mirror, scale 10 ;; Near-duplicate scaled mirror, scale 6 | KILLED |
| 49 | near-dup min run 4->5 | yes | 1 | 5 | Near-duplicate fibonacci overlap ;; Near-duplicate cross-level overlap ;; Near-duplicate cross-level overlap with two earlier puzzles | KILLED |

Result: 45 killed, 4 survived (#18, #27, #28, #38). Hash after the last mutation: A7F2A5A37B4217AC448E4D53914BB3FAC2750353017BBCD9347B0AF4B6126701.

Survivors, all judged equivalent (no behavior difference for any input the rubric accepts):
- #18 non-round min 20 -> 21: the thresholds differ only at abs(next) = 20, and 20 is a multiple of 10, so the "not round" test already excludes it.
- #27 and #28 mul next 500 boundary (`<` instead of `<=`, and 500 -> 501): with n >= 4 and at least 4 displayed terms, next = start * n^4, so it is at least 256 and a multiple of n^4. 500 = 2^2*5^3 and 501 = 3*167 are not multiples of any n^4 with n >= 4, so no valid input has next of 500 or 501. The boundary cannot be exercised. The constant stays as specified.
- #38 add/sub small step `<= 10` -> `< 10`: step 10 is round and at most 50, so the second clause of `small_or_round` accepts it anyway.

No test gap was found among the survivors.

### Step 3 summary

What 6.11 did: reworked `scripts/puzzle_bank.gd` and `tests/run_tests.gd` to the v2 rubric (tier base plus three modifiers), TOO_FEW_TERMS and NEAR_DUPLICATE validation, shipped-bank rubric checks, and tests for each. The mutation checks above confirm those tests detect tier, modifier, canonical, boundary, TOO_FEW_TERMS and near-duplicate regressions.

v2 constants now frozen under change control (`puzzle_bank.gd`): RUBRIC_TIER_BEGINNER 1, EASY 5, INTERMEDIATE 9, ADVANCED 13, EXPERT 17; RUBRIC_ROUND 10; RUBRIC_ADD_SUB_MAX_STEP 10, MAX_ROUND_STEP 50, MAX_TERM 500; RUBRIC_MUL_DIV_SPLIT 4; RUBRIC_MUL_INTERMEDIATE_MAX_NEXT 500; RUBRIC_MUL_ADD_ADVANCED_M 2, MAX_N 9; RUBRIC_ALT_ADD_SMALL_MAX 9; RUBRIC_GROWING_ADD_ADVANCED_MAX_DELTA 4; RUBRIC_MESSY_MIN 6; RUBRIC_LARGE_ANSWER_MIN 100; RUBRIC_NON_ROUND_MIN 20; MIN_TERMS_BY_RULE (alt_add, growing_add, mul_add = 5); NEAR_DUPLICATE_MIN_RUN 4.

Final hashes: `scripts/puzzle_bank.gd` A7F2A5A37B4217AC448E4D53914BB3FAC2750353017BBCD9347B0AF4B6126701; `tests/run_tests.gd` 3FE8301360A856E324C2873FFBA62732CC87CD6F2521BF981D920109A3277A8C.

Left for 6.12 to 6.14:
- Full option rebuild, including the three option leaks beginner-07 (15), easy-01 (8) and easy-13 (616).
- Level descriptions.
- The calibrate banner in `tests/run_tests.gd` that still says "task 6.5".
- Stale comments.
- Review records.

Final confirmation run (full real suite, after all restores): `godot --headless --path . --script res://tests/run_tests.gd`, exit 0, `Summary: passed 743, failed 0, skipped 1`, stderr empty.


## Step 4 (task 6.12): answer options

### Phase 1: generation (done)

Start state verified: `scripts/puzzle_bank.gd` A7F2A5A3..., `tests/run_tests.gd` 3FE83013..., no Godot process running.

Method. A temporary generator (`%TEMP%\o612\gen.gd`, run with `--headless --path . --script`, read-only on the project) loads `BANK` through `puzzle_bank.gd`. For each puzzle it builds a pool of distractors from plausible mistakes for the rule family (step one too big or small, step applied twice, previous gap repeated, wrong operation, forgot the constant, constant added twice, alternation misapplied, gap grew by the wrong amount, root or square slips for square and cube numbers), plus rank-1 generic slips (off by 1, 2, 3, 5) and last-digit slips (plus or minus 10, 20, 100, 200). Each candidate is dropped when it equals `a`, is below 1, is a displayed term, fails `4 * abs(x - a) <= max(40, abs(a))`, or is the next term of any other rule that fits the displayed terms (the ambiguity scan from `%TEMP%\s3b\verify.gd`, every rule id over its full parameter range, using `check_terms_follow_rule` and `compute_next_term`). Answer positions are assigned per level by a seeded (612001) depth-first search with exactly four counts per level (4, 4, 4, 3, the short position rotating 3, 2, 1, 0, 3 across the levels), restricted to positions that are feasible for that puzzle's pool, which gives bank totals of 19, 19, 19, 18. For a target position p the generator takes p distractors below `a` and 3 - p above, always including one distractor with the answer's last digit when abs(a) >= 10, and prefers a rule-specific mistake over a generic slip (80 percent of the time) and a non-last-digit candidate for the other slots, so at most one distractor shares the answer's last digit unless the pool forces more. Output: `%TEMP%\o612\gen_out.txt` (75 lines, deterministic for the seed).

### Phase 2: application (done)

`%TEMP%\o612\apply.ps1` replaced only the `"o": [...]` value on each of the 75 puzzle lines of `scripts/puzzle_bank.gd` (read as UTF-8, split on CRLF, rejoined with CRLF, written without BOM). Checks: 947 lines before and after; 75 lines changed; with the `o` value masked, all 947 lines are identical to the backup (`%TEMP%\o612\bank_before.gd`, equal to the start-state file); no trailing whitespace; CRLF count unchanged. New `puzzle_bank.gd` SHA-256 5DD2AA7519B5B42DF1A23F83DAC443F8B7D48ED003264859D67B5C9FF2183891. The generated lines in `gen_out.txt` and the written `o` values were produced by the same script from the same text, so the edited file matches the generator output.

### Phase 3: tests (done)

Added `test_v2_option_quality()` and helpers `_v2o_fixture`, `_v2o_problems`, `_v2o_balance_problems`, `_v2o_next_terms_of_fitting_rules`, constants `V2O_*`, in `tests/run_tests.gd`, registered after `test_v2_hint_lint_policy()` (21 new checks: 8 shipped-bank rule checks, 4 literal checks for the puzzles the report named, 7 fixtures that each fail on a bad example and pass on a good one, 2 balance fixtures). No existing test was changed: no existing test encodes a shipped puzzle's `o`. First full run after the change: `Summary: passed 764, failed 0, skipped 1`, exit 0, stderr 0 bytes (743 + 21). `run_tests.gd` SHA-256 352A67E607FCE285223564E0C47A9E50B80D55623C8189C4ABF38DFFC2D3A7B8.

### Phase 4: verification (done)

Commands (Godot 4.8 console exe, project root, stdout and stderr in separate files, foreground, one command per call):

| Check | Command | Exit | stderr | Result |
|---|---|---|---|---|
| Bank, per puzzle, lint | `--headless --path . --script %TEMP%\o612\verify.gd` (read-only) | 0 | 0 bytes | `validate_bank()` 0 errors; 15 puzzles per level; `validate_puzzle` 0 errors for all 75; `lint_hints(puzzle, level)` 0 warnings at every level |
| Full suite | `--headless --path . --script res://tests/run_tests.gd` | 0 | 0 bytes | `Summary: passed 764, failed 0, skipped 1` (743 before, plus 21 new checks; the skip is the existing release-mode skip) |
| Calibration | `--headless --path . --script res://tests/run_tests.gd -- --calibrate` | 0 | 0 bytes | `Summary: passed 29, failed 0, skipped 0` |
| Load | `--headless --path . --quit` | 0 | 0 bytes | no script errors |

`d`, `q`, `a`, `terms`, hints, `rule` and puzzle order are unchanged: with the `o` value masked, all 947 lines of `puzzle_bank.gd` equal both `%TEMP%\o612\bank_before.gd` and `%TEMP%\v2_after_6_11\puzzle_bank.gd` (non-`o` differences: 0). Not run: the game scene in the editor (no UI change; `main.gd` untouched).

### Answer index distribution

| Level | idx 0 | idx 1 | idx 2 | idx 3 |
|---|---|---|---|---|
| beginner | 4 | 4 | 4 | 3 |
| easy | 4 | 4 | 3 | 4 |
| intermediate | 4 | 3 | 4 | 4 |
| advanced | 3 | 4 | 4 | 4 |
| expert | 4 | 4 | 4 | 3 |
| bank (75) | 19 (25.3%) | 19 (25.3%) | 19 (25.3%) | 18 (24.0%) |

Spec bounds: 12 to 26 per index in the bank, 2 to 6 per index per level. Before: 39 at index 1, 36 at index 2, none at 0 or 3.

### Fixes the report asked for

| Report item | Old o | New o | How |
|---|---|---|---|
| `beginner[7]` showed displayed term 15 | [11, 13, 14, 15] | [3, 12, 13, 14] | Displayed terms are excluded from every pool; distractors are one step too big (12), one step too small (14) and the tens-digit slip 3 |
| `easy[1]` showed displayed term 8 | [2, 4, 6, 8] | [2, 3, 4, 5] | Same filter; answer 4 with 2, 3, 5 |
| `easy[13]` showed displayed term 616 | [600, 606, 608, 616] | [598, 600, 607, 608] | Same filter; 598 is the tens-digit slip and shares the last digit 8 |
| Advanced `mul_add` (indices 8 to 11) had 3x last and 2x last as extremes | e.g. `advanced[8]` [126, 127, 129, 190] | e.g. `advanced[8]` [117, 127, 128, 132] | The distance bound removes every extreme; the mistakes used are forgot to add, constant added twice, constant subtracted, off by one, plus a tens-digit slip |
| Old `expert-09` (terms 1, 7, 37, 187, 937; now `expert[10]`) had neighbouring odd options | [4685, 4687, 4689, 4697] | [4677, 4683, 4685, 4687] | 4677 is the tens-digit slip with the answer's last digit 7, 4685 is "forgot to add" (937 times 5), 4683 is "constant subtracted" |

Note on the last row: the current set [4685, 4687, 4689, 4697] already passed the last-digit rule (4697 ends in 7). The new set replaces the +2, +10 neighbours with the three mistakes above, and the sorted answer now sits at index 3.

### Tests added

`test_v2_option_quality()` and helpers (`tests/run_tests.gd`, 21 checks, see Phase 3). Shipped bank: four distinct integers, answer once, sorted ascending, no displayed term, last-digit rule, distance bound, no non-answer option that is the next term of any rule fitting the terms (every rule id over its full parameter range), index balance bank-wide and per level. Literal checks for `beginner[7]`, `easy[1]`, `easy[13]`, `expert[10]`. Fixtures: good puzzle, leaked term, last-digit giveaway, extreme distractor, unsorted options, repeated option, option produced by another fitting rule, a spread index list (passes), every answer at index 1 (caught bank-wide and per level). No existing test needed a change.

### Mutation checks

Script `%TEMP%\o612\mutate.ps1`, reduced runner `%TEMP%\o612\mut_runner.gd` (self-check plus `test_v2_option_quality` only). The bank was changed in place, then restored from saved bytes in a `finally` block with a hash comparison after every run. Final bank hash after all runs equals the original.

| Mutation | Exit | stderr | Caught by |
|---|---|---|---|
| One answer moved to index 1 (`beginner[0]` set to [9, 10, 11, 20]) | 0 | 0 bytes | Not caught, by design: one move leaves every count inside the spec bounds (beginner 3, 5, 4, 3 of 15; bank 18, 20, 19, 18) |
| Every beginner answer at index 1 | 1 | 0 bytes | Balance check (`BANK_INDEX_1`, `LEVEL_0_INDEX_0` to `3`); the rewrite also tripped the displayed-term check and the `beginner[7]` literal |
| Displayed term 8 added to `easy[1]` | 1 | 0 bytes | No displayed term; the `easy[1]` literal |
| Extreme distractor 200 in `easy[0]` | 1 | 0 bytes | Distance bound |
| `beginner[0]` set to [10, 11, 15, 16] (no shared last digit) | 1 | 0 bytes | Last-digit rule |
| `beginner[0]` set to [10, 11, 11, 20] (duplicate) | 1 | 0 bytes | Four distinct integers |

### Remaining concerns for human review

- Plausible mistakes are a human-review item. Of the 225 distractors, 42 are generic "off by 1, 2, 3 or 5" values and 50 are tens or hundreds digit slips (all labelled in the table). The other 133 are rule-family mistakes, including the add and sub "carry slip of 10". Generic values teach less than rule-specific ones.
- Some sets are tightly clustered because the distance bound limits spread when `a` is small or when the mistakes are close together (for example `expert[7]` 3400, 3409, 3410, 3411; `expert[11]` 396, 406, 407, 408).
- `easy[1]`, `intermediate[1]` and `intermediate[2]` have answers 4, 2 and 2. The bound (within 10, never below 1) leaves few distractors there, and some (for example 7 = "added the divisor") are weak.
- Whether "carry slip of 10" is a realistic mistake for each add or sub puzzle is a reviewer call.
- The balance rule counts only, so moving one answer to another index is not detected unless a count leaves its bounds. That follows the spec.
- The ambiguity scan treats alt_add, growing_add and mul_add rules as fitting even when fewer terms are displayed than `MIN_TERMS_BY_RULE`. That is stricter than the validator, not looser.
- `o` is shown in stored order (no shuffle), so each puzzle's answer index is fixed data. Only the order of the questions in a round is shuffled.

### Final hashes

- `scripts/puzzle_bank.gd` 5DD2AA7519B5B42DF1A23F83DAC443F8B7D48ED003264859D67B5C9FF2183891
- `tests/run_tests.gd` 352A67E607FCE285223564E0C47A9E50B80D55623C8189C4ABF38DFFC2D3A7B8
- `scripts/main.gd` 484D7E5C467D463C977790A64BA71355750CA9970EC1991594EEBA4C13023F67 (unchanged)
- `scripts/round_builder.gd` 28C60F3039714B1FCD0E220F1398AE989818599B2BDC5D51F66C8CBB2B4D6E39 (unchanged)
- `project.godot` 8020D23F44EBAD64450801A6904142A336D76E96287E77D6F6B3E47D442C1F0A (unchanged)

### Per-puzzle table (id, terms, a, old o, new o, answer index, mistake behind each distractor)

| id | terms | a | old o | new o | idx | distractor mistakes (value = mistake) |
|---|---|---|---|---|---|---|
| beginner-00 | 2, 4, 6, 8 | 10 | [9, 10, 12, 14] | [10, 11, 15, 20] | 0 | 20=carry slip of 10; 11=step one too big; 15=off by 5 |
| beginner-01 | 5, 10, 15, 20 | 25 | [22, 25, 30, 35] | [22, 24, 25, 35] | 2 | 35=carry slip of 10; 24=step one too small; 22=off by 3 |
| beginner-02 | 100, 90, 80, 70 | 60 | [50, 55, 60, 65] | [50, 57, 59, 60] | 3 | 50=subtracted the step twice; 59=step one too big; 57=off by 3 |
| beginner-03 | 2, 5, 8, 11 | 14 | [12, 13, 14, 15] | [14, 15, 19, 24] | 0 | 24=carry slip of 10; 19=off by 5; 15=step one too big |
| beginner-04 | 7, 14, 21, 28 | 35 | [32, 35, 36, 42] | [35, 36, 42, 45] | 0 | 45=carry slip of 10; 36=step one too big; 42=added the step twice |
| beginner-05 | 3, 7, 11, 15, 19 | 23 | [21, 23, 24, 27] | [13, 18, 22, 23] | 3 | 13=tens digit slip (-10), same last digit; 18=off by 5; 22=step one too small |
| beginner-06 | 30, 27, 24, 21, 18, 15 | 12 | [9, 11, 12, 13] | [2, 7, 10, 12] | 3 | 2=tens digit slip (-10), same last digit; 10=off by 2; 7=off by 5 |
| beginner-07 | 27, 25, 23, 21, 19, 17, 15 | 13 | [11, 13, 14, 15] | [3, 12, 13, 14] | 2 | 3=tens digit slip (-10), same last digit; 12=step one too big; 14=step one too small |
| beginner-08 | 40, 36, 32, 28 | 24 | [20, 23, 24, 26] | [21, 24, 25, 34] | 1 | 34=tens digit slip (+10), same last digit; 21=off by 3; 25=step one too small |
| beginner-09 | 4, 10, 16, 22, 28 | 34 | [32, 33, 34, 40] | [32, 33, 34, 44] | 2 | 44=carry slip of 10; 33=step one too small; 32=off by 2 |
| beginner-10 | 120, 115, 110, 105, 100 | 95 | [85, 90, 95, 96] | [75, 95, 96, 97] | 1 | 75=tens digit slip (-20), same last digit; 96=step one too small; 97=off by 2 |
| beginner-11 | 62, 56, 50, 44 | 38 | [32, 36, 38, 40] | [37, 38, 39, 48] | 1 | 48=tens digit slip (+10), same last digit; 37=step one too big; 39=step one too small |
| beginner-12 | 112, 116, 120, 124 | 128 | [126, 128, 130, 132] | [126, 127, 128, 138] | 2 | 138=carry slip of 10; 127=step one too small; 126=off by 2 |
| beginner-13 | 150, 159, 168, 177 | 186 | [180, 185, 186, 195] | [183, 186, 195, 196] | 1 | 196=carry slip of 10; 183=off by 3; 195=added the step twice |
| beginner-14 | 150, 170, 190, 210 | 230 | [220, 225, 230, 250] | [230, 231, 232, 250] | 0 | 250=added the step twice; 231=step one too big; 232=off by 2 |
| easy-00 | 3, 6, 12, 24 | 48 | [36, 42, 48, 54] | [36, 48, 50, 58] | 1 | 58=tens digit slip (+10), same last digit; 36=added the last gap instead of multiplying; 50=added the factor after multiplying |
| easy-01 | 64, 32, 16, 8 | 4 | [2, 4, 6, 8] | [2, 3, 4, 5] | 2 | 2=off by 2; 3=one too small; 5=one too big |
| easy-02 | 1, 3, 9, 27, 81 | 243 | [162, 240, 243, 324] | [243, 244, 246, 253] | 0 | 253=tens digit slip (+10), same last digit; 246=added the factor after multiplying; 244=off by one |
| easy-03 | 5, 10, 20, 40, 80 | 160 | [120, 150, 160, 320] | [120, 158, 160, 162] | 2 | 120=added the last gap instead of multiplying; 158=took the factor off after multiplying; 162=added the factor after multiplying |
| easy-04 | 9, 18, 36, 72 | 144 | [108, 126, 144, 288] | [144, 145, 146, 154] | 0 | 154=tens digit slip (+10), same last digit; 146=added the factor after multiplying; 145=off by one |
| easy-05 | 1, 1, 2, 3, 5 | 8 | [6, 7, 8, 9] | [6, 8, 9, 10] | 1 | 6=sum minus two; 10=doubled the last term; 9=sum plus one |
| easy-06 | 1, 4, 9, 16 | 25 | [20, 24, 25, 36] | [15, 22, 24, 25] | 3 | 15=tens digit slip (-10), same last digit; 22=off by 3; 24=gap grew by 1, not 2 |
| easy-07 | 5, 17, 29, 41, 53 | 65 | [60, 63, 65, 77] | [65, 66, 75, 77] | 0 | 75=carry slip of 10; 77=added the step twice; 66=step one too big |
| easy-08 | 12, 27, 42, 57 | 72 | [67, 69, 72, 87] | [71, 72, 77, 82] | 1 | 82=carry slip of 10; 71=step one too small; 77=off by 5 |
| easy-09 | 90, 77, 64, 51 | 38 | [26, 38, 40, 41] | [28, 37, 38, 39] | 2 | 28=tens digit slip (-10), same last digit; 37=step one too big; 39=step one too small |
| easy-10 | 110, 135, 160, 185, 210 | 235 | [220, 230, 235, 260] | [235, 236, 245, 260] | 0 | 245=carry slip of 10; 236=step one too big; 260=added the step twice |
| easy-11 | 4, 12, 36, 108 | 324 | [144, 216, 324, 432] | [314, 324, 325, 327] | 1 | 314=tens digit slip (-10), same last digit; 325=off by one; 327=added the factor after multiplying |
| easy-12 | 400, 385, 370, 355 | 340 | [325, 335, 340, 345] | [320, 325, 335, 340] | 3 | 320=tens digit slip (-20), same last digit; 325=subtracted the step twice; 335=off by 5 |
| easy-13 | 640, 632, 624, 616 | 608 | [600, 606, 608, 616] | [598, 600, 607, 608] | 3 | 598=tens digit slip (-10), same last digit; 607=step one too big; 600=subtracted the step twice |
| easy-14 | 120, 134, 148, 162 | 176 | [175, 176, 177, 186] | [156, 173, 175, 176] | 3 | 156=tens digit slip (-20), same last digit; 175=step one too small; 173=off by 3 |
| intermediate-00 | 1, 4, 16, 64 | 256 | [128, 192, 256, 320] | [240, 256, 257, 276] | 1 | 276=tens digit slip (+20), same last digit; 240=subtracted the earlier term; 257=off by one |
| intermediate-01 | 1250, 250, 50, 10 | 2 | [1, 2, 5, 6] | [1, 2, 4, 7] | 1 | 1=one too small; 4=divided one step too few; 7=added the divisor |
| intermediate-02 | 2592, 432, 72, 12 | 2 | [1, 2, 3, 6] | [2, 3, 4, 6] | 0 | 6=subtracted instead of dividing; 3=one too big; 4=divided one step too few |
| intermediate-03 | 9, 16, 25, 36 | 49 | [42, 47, 49, 64] | [49, 51, 56, 59] | 0 | 59=tens digit slip (+10), same last digit; 51=gap grew by 4, not 2; 56=square plus its root |
| intermediate-04 | 25, 36, 49, 64 | 81 | [72, 80, 81, 100] | [61, 79, 80, 81] | 3 | 61=tens digit slip (-20), same last digit; 79=repeated the last gap; 80=gap grew by 1, not 2 |
| intermediate-05 | 81, 100, 121, 144 | 169 | [156, 168, 169, 196] | [168, 169, 179, 182] | 1 | 179=tens digit slip (+10), same last digit; 168=gap grew by 1, not 2; 182=square plus its root |
| intermediate-06 | 1, 8, 27, 64 | 125 | [100, 125, 126, 216] | [115, 122, 125, 126] | 2 | 115=tens digit slip (-10), same last digit; 122=off by 3; 126=one more than the cube |
| intermediate-07 | 3, 4, 7, 11, 18, 29 | 47 | [40, 46, 47, 58] | [37, 45, 46, 47] | 3 | 37=tens digit slip (-10), same last digit; 45=sum minus two; 46=sum minus one |
| intermediate-08 | 6, 7, 13, 20 | 33 | [26, 32, 33, 40] | [33, 35, 38, 43] | 0 | 43=tens digit slip (+10), same last digit; 35=sum plus two; 38=off by 5 |
| intermediate-09 | 3, 4, 6, 9, 13 | 18 | [16, 17, 18, 19] | [18, 19, 21, 28] | 0 | 28=tens digit slip (+10), same last digit; 21=off by 3; 19=gap grew twice |
| intermediate-10 | 5, 7, 10, 12, 15, 17 | 20 | [19, 20, 22, 25] | [18, 19, 20, 30] | 2 | 30=tens digit slip (+10), same last digit; 19=used the same step as before; 18=off by 2 |
| intermediate-11 | 10, 14, 15, 19, 20, 24, 25, 29 | 30 | [28, 30, 33, 34] | [27, 28, 30, 40] | 2 | 40=tens digit slip (+10), same last digit; 27=off by 3; 28=off by 2 |
| intermediate-12 | 12, 17, 20, 25, 28, 33 | 36 | [35, 36, 38, 41] | [26, 34, 35, 36] | 3 | 26=tens digit slip (-10), same last digit; 35=step one too small; 34=off by 2 |
| intermediate-13 | 30, 37, 39, 46, 48 | 55 | [50, 54, 55, 57] | [45, 54, 55, 56] | 2 | 45=tens digit slip (-10), same last digit; 54=step one too small; 56=step one too big |
| intermediate-14 | 40, 49, 54, 63, 68 | 77 | [73, 77, 82, 87] | [67, 73, 76, 77] | 3 | 67=tens digit slip (-10), same last digit; 73=used the same step as before; 76=step one too small |
| advanced-00 | 3, 12, 48, 192 | 768 | [240, 576, 768, 960] | [668, 720, 764, 768] | 3 | 668=hundreds digit slip (-100), same last digit; 764=took the factor off after multiplying; 720=subtracted the earlier term |
| advanced-01 | 1, 5, 25, 125, 625 | 3125 | [2500, 3000, 3125, 3750] | [3000, 3025, 3124, 3125] | 3 | 3025=hundreds digit slip (-100), same last digit; 3124=off by one; 3000=subtracted the earlier term |
| advanced-02 | 3, 18, 108, 648 | 3888 | [3240, 3888, 3894, 4536] | [3688, 3780, 3885, 3888] | 3 | 3688=hundreds digit slip (-200), same last digit; 3780=subtracted the earlier term; 3885=off by 3 |
| advanced-03 | 125, 216, 343, 512 | 729 | [681, 729, 730, 1000] | [681, 728, 729, 749] | 2 | 749=tens digit slip (+20), same last digit; 681=repeated the last gap; 728=one less than the cube |
| advanced-04 | 729, 1000, 1331, 1728 | 2197 | [2125, 2197, 2198, 2744] | [2097, 2196, 2197, 2210] | 2 | 2097=hundreds digit slip (-100), same last digit; 2196=one less than the cube; 2210=cube plus its root |
| advanced-05 | 3, 5, 9, 15, 23, 33 | 45 | [43, 45, 47, 57] | [35, 45, 47, 48] | 1 | 35=tens digit slip (-10), same last digit; 47=gap grew twice; 48=off by 3 |
| advanced-06 | 1, 4, 8, 13, 19, 26, 34 | 43 | [41, 42, 43, 45] | [41, 43, 45, 53] | 1 | 53=tens digit slip (+10), same last digit; 41=gap two too small; 45=gap two too big |
| advanced-07 | 15, 22, 32, 45, 61 | 80 | [77, 80, 83, 92] | [70, 75, 77, 80] | 3 | 70=tens digit slip (-10), same last digit; 75=off by 5; 77=repeated the last gap |
| advanced-08 | 3, 7, 15, 31, 63 | 127 | [126, 127, 129, 190] | [117, 127, 128, 132] | 1 | 117=tens digit slip (-10), same last digit; 132=off by 5; 128=added the constant twice |
| advanced-09 | 2, 9, 23, 51, 107 | 219 | [214, 219, 224, 326] | [209, 219, 220, 224] | 1 | 209=subtracted the constant; 224=added the constant twice; 220=off by one |
| advanced-10 | 5, 17, 41, 89, 185 | 377 | [367, 370, 377, 387] | [377, 382, 384, 387] | 0 | 387=tens digit slip (+10), same last digit; 382=off by 5; 384=added the constant twice |
| advanced-11 | 20, 49, 107, 223, 455 | 919 | [909, 910, 919, 929] | [919, 922, 928, 929] | 0 | 929=tens digit slip (+10), same last digit; 922=off by 3; 928=added the constant twice |
| advanced-12 | 10, 22, 27, 39, 44 | 56 | [49, 54, 56, 61] | [46, 49, 56, 58] | 2 | 46=tens digit slip (-10), same last digit; 49=used the same step as before; 58=off by 2 |
| advanced-13 | 85, 89, 104, 108, 123 | 127 | [125, 127, 138, 142] | [122, 126, 127, 147] | 2 | 147=tens digit slip (+20), same last digit; 126=step one too small; 122=off by 5 |
| advanced-14 | 30, 50, 57, 77, 84 | 104 | [91, 94, 104, 114] | [104, 106, 109, 124] | 0 | 124=added the step twice; 109=off by 5; 106=off by 2 |
| expert-00 | 5, 10, 20, 35, 55 | 80 | [65, 70, 75, 80] | [80, 81, 85, 90] | 0 | 90=tens digit slip (+10), same last digit; 85=gap grew twice; 81=gap one too big |
| expert-01 | 4, 6, 13, 25, 42 | 64 | [59, 64, 66, 69] | [64, 65, 66, 74] | 0 | 74=tens digit slip (+10), same last digit; 65=gap one too big; 66=gap two too big |
| expert-02 | 5, 8, 21, 44, 77 | 120 | [110, 120, 130, 150] | [115, 120, 121, 130] | 1 | 130=gap grew twice; 115=off by 5; 121=gap one too big |
| expert-03 | 8, 11, 21, 38, 62 | 93 | [86, 93, 100, 107] | [73, 91, 93, 95] | 2 | 73=tens digit slip (-20), same last digit; 91=gap two too small; 95=gap two too big |
| expert-04 | 50, 56, 67, 83, 104 | 130 | [125, 130, 135, 150] | [110, 125, 128, 130] | 3 | 110=tens digit slip (-20), same last digit; 128=gap two too small; 125=repeated the last gap |
| expert-05 | 70, 79, 96, 121, 154 | 195 | [187, 195, 203, 205] | [195, 196, 197, 205] | 0 | 205=tens digit slip (+10), same last digit; 196=gap one too big; 197=gap two too big |
| expert-06 | 5, 20, 50, 110, 230 | 470 | [460, 470, 480, 490] | [470, 471, 475, 480] | 0 | 480=added the constant twice; 471=off by one; 475=off by 5 |
| expert-07 | 0, 10, 50, 210, 850 | 3410 | [3400, 3410, 3420, 3440] | [3400, 3409, 3410, 3411] | 2 | 3400=forgot to add; 3409=off by one; 3411=off by one |
| expert-08 | 2, 7, 22, 67, 202 | 607 | [606, 607, 608, 617] | [597, 606, 607, 608] | 2 | 597=tens digit slip (-10), same last digit; 606=forgot to add; 608=added the constant twice |
| expert-09 | 2, 16, 58, 184, 562 | 1696 | [1686, 1696, 1706, 1966] | [1686, 1691, 1696, 1697] | 2 | 1686=forgot to add; 1691=off by 5; 1697=off by one |
| expert-10 | 1, 7, 37, 187, 937 | 4687 | [4685, 4687, 4689, 4697] | [4677, 4683, 4685, 4687] | 3 | 4677=tens digit slip (-10), same last digit; 4685=forgot to add; 4683=subtracted the constant |
| expert-11 | 3, 16, 42, 94, 198 | 406 | [396, 406, 416, 594] | [396, 406, 407, 408] | 1 | 396=forgot to add; 407=off by one; 408=off by 2 |
| expert-12 | 10, 20, 40, 50, 70 | 80 | [80, 85, 90, 100] | [60, 77, 79, 80] | 3 | 60=tens digit slip (-20), same last digit; 79=step one too small; 77=off by 3 |
| expert-13 | 20, 50, 60, 90, 100 | 130 | [110, 120, 130, 140] | [125, 130, 131, 140] | 1 | 140=added both steps; 125=off by 5; 131=step one too big |
| expert-14 | 90, 101, 119, 130, 148 | 159 | [157, 159, 166, 169] | [156, 159, 160, 179] | 1 | 179=tens digit slip (+20), same last digit; 156=off by 3; 160=step one too big |

## Step 5 (task 6.13): level descriptions, comments, spec mismatches

### Phase 1: level descriptions in scripts/main.gd (`_tr`)
Source: design.md "Localization keys" table (v2 rows). The final bank was checked first. Every family named at a level occurs at that level (Easy: mul 2 and 3, div 2, square, fibonacci; Intermediate: mul 4, div 5 and 6, square, cube, alt_add, growing_add, fibonacci; Advanced: mul_add, cube, mul 4 to 6, alt_add, growing_add). The spec strings were applied byte for byte. Only lines 78-80 (en) and 117-119 (sw) changed, confirmed by a line diff against the backup (546 lines both, six differences). The user's Kiswahili review edits are untouched. The comment `# Kiswahili pending native-speaker review (task 15.3)` is kept at line 109, directly above the sw block that holds the changed strings. CRLF kept (0 LF-only), no BOM, no tabs, no trailing whitespace.

| Key | Language | Old | New |
|---|---|---|---|
| level_desc_easy | en | Adding, subtracting, doubling and halving. | Bigger steps, multiplying or dividing by 2 or 3, and well-known patterns. |
| level_desc_easy | sw | Kuongeza, kupunguza, kuzidisha mara mbili na kugawanya. | Hatua kubwa zaidi, kuzidisha au kugawanya kwa 2 au 3, na mifumo maarufu. |
| level_desc_intermediate | en | Squares and numbers built from earlier ones. | Multiplying or dividing by 4 or more, squares, cubes, and steps that take turns or grow. |
| level_desc_intermediate | sw | Namba za mraba na namba zinazotokana na zilizotangulia. | Kuzidisha au kugawanya kwa 4 au zaidi, namba za mraba, namba za mchemraba, na hatua zinazopokezana au kuongezeka. |
| level_desc_advanced | en | Patterns that change as they go. | Multiplying then adding, bigger cubes, large products and changing steps. |
| level_desc_advanced | sw | Mifumo inayobadilika inapoendelea. | Kuzidisha kisha kuongeza, namba kubwa za mchemraba, matokeo makubwa ya kuzidisha, na hatua zinazobadilika. |

Uncertain Kiswahili, for the native-speaker review (task 15.3): `mifumo maarufu` (well-known patterns), `namba za mchemraba` and `namba kubwa za mchemraba` (cubes), `hatua zinazopokezana au kuongezeka` (steps that take turns or grow), `matokeo makubwa ya kuzidisha` (large products). The existing `namba za mraba` is kept. The Kiswahili descriptions are also longer than the v1 ones, so check the level-select layout for wrapping in a later UI pass (not run here).

### Phase 2: tests/run_tests.gd
- Task 8.2 parity literals for level_desc_easy, level_desc_intermediate and level_desc_advanced (en and sw) now hold the new strings above, copied from the design table.
- Calibrate banner text only: `## Calibration mode (task 6.5, v2 revision).` and `=== AfriMind difficulty calibration (task 6.5, v2 revision) ===`. No check logic changed.
- No other localization test changed (about_body literal already matched the user's text; the suite passed before the description change was tested).

### Phase 3: comments in scripts/puzzle_bank.gd (comments only)
- Line 2 header: was "(Part 1: data and read access)". Now names the whole file: bank, rules and math, validation, near-duplicate and hint checks, and the v2 rating rubric.
- Three comment lines above BANK: was "The ten existing puzzles are placed by the rubric. / The classification is provisional until the complete bank is authored and reviewed. / More content is added in later tasks." Now: "PUZZLES_PER_LEVEL per level, 75 in total. / Each puzzle's d is its v2 rubric rating (checked by tests/run_tests.gd). / Changing a puzzle or a rubric constant is governed by design.md, `Rubric change control`."
- Checked and left unchanged: the v2 rubric header ("FROZEN when task 6.11 completes"), the hint-lint comments, the Family_Nudge comments. A search for v1, provisional, 6.5, Length modifier and frozen found no other stale text (`length` hits are variable names).
- Proof of comment-only change: with comment-only lines and blank lines stripped, the new file equals the backup (True). The SHA256 of the BANK region (from `const BANK := {` up to `static func has_level`) is identical before and after: (DA-C2-FA-F9-5E-C7-3F-58-21-33-3D-CA-52-86-2C-4D-5C-E1-12-CB-95-C1-57-47-20-95-85-F6-2B-77-E5-F9). CRLF kept, no BOM.

### Phase 4: spec mismatches (documentation only)
Fixed in design.md (backup of the previous file: %TEMP%\s5_design_before.md, SHA256 630F72850E2884F9881216715263E435519E4883C1EFBA40D23250D7C0571ED4):
1. Localization notes: the about_body note said task 6.13 would update the test literal. It is already updated, so the note now says so.
2. Localization notes: the level description note said task 6.13 would check the strings against the final bank. It now records that this was done and which families each level has.
3. Rubric change control, point 1: added a short note that this is the v1 step and the v2 constants freeze when task 6.11 completes (point 9).
4. "Classification of the existing ten puzzles": added the final-bank outcome. Nine of the ten are in their levels. `2, 3, 5, 8, 12` was replaced in task 6.11 by `3, 4, 6, 9, 13` (growing_add first=1, delta=1, Intermediate, d 9).
5. Verification section: the statement "the ten existing puzzles appear in their classified levels" now says nine appear and the tenth was replaced in task 6.11.

Checked and found consistent: the Family_Nudge table in design.md against `FAMILY_NUDGES` in the code (all four rows, en and sw); 150 hint rows and 75 puzzles; 25 sample rows with 5 per level; exact 15 per level; Properties 13 to 15 numbering for v2 (v1 versions kept as "(v1)"); key table has 18 keys and no "19 keys" statement exists in design.md or requirements.md. The spec format validator is not available in this workspace, so it was not run. Only the headings and tables edited above were touched, and EARS lines were not edited.

Listed, not changed (needs a decision):
- requirements.md criterion 2.7 says the bank SHALL place each of the ten pre-existing puzzles by the rubric. The final bank has nine of them, because the tenth was replaced in task 6.11 (near-duplicate with `1, 1, 2, 3, 5`). The criterion needs an amendment such as "each of the pre-existing puzzles that remains in the bank". A bank test does not currently assert the ten (no test found).
- design.md "Localization notes": `how_body` sw and `round_unavailable` sw are still proposals that need the user's confirmation. The task said not to change other keys, so main.gd still has the v1 texts for those two.
- requirements.md criterion 2.14 still says "frozen when task 6.5 completes" for v1. Its amendment note and criterion 2.19 cover v2, so it was left.
- tasks.md was not edited (it still describes tasks 6.5 and 6.9 as written).

### Mutation checks (saved-bytes restore, main.gd)
- en: `Bigger steps,` changed to `Bigger step,` in level_desc_easy. Exit 1, 1 FAIL: "Localization parity: required key level_desc_easy exists in en and sw with the design.md text: English text is 'Bigger step, ...'", Summary: passed 763, failed 1, skipped 1.
- sw: `Kuzidisha kisha kuongeza` changed to `Kuzidisha kisha kuongeze` in level_desc_advanced. Exit 1, 1 FAIL (same test, Kiswahili text mismatch), Summary: passed 763, failed 1, skipped 1.
- main.gd restored from saved bytes each time (hash B06772B2... confirmed). One earlier attempt was interrupted by the tool before a result; the file was restored and the mutation was repeated by script. A first sw mutation target did not exist (no change was made, script threw before writing).

### Results (final state)
| Command | Exit | stderr | Result |
|---|---|---|---|
| `--headless --script res://tests/run_tests.gd` | 0 | 0 bytes | Summary: passed 764, failed 0, skipped 1 (the SKIP is release checks, not requested) |
| `--headless --script res://tests/run_tests.gd -- --calibrate` | 0 | 0 bytes | Summary: passed 29, failed 0, skipped 0 |
| `--headless --quit` | 0 | 0 bytes | no script errors |
Not run: manual play-through in English and Kiswahili, dialog and layout checks, touch input, Android export. The descriptions are not shown anywhere I could verify without the editor, so wrapping in the level-select screen is untested.

### Hashes (SHA256)
| File | Before | After |
|---|---|---|
| scripts/main.gd | 484D7E5C467D463C977790A64BA71355750CA9970EC1991594EEBA4C13023F67 | B06772B2D8E8B50FB15A3A15A9DCCAC31CCC3E0A3104BEDDCBE3BDA786142BF0 |
| scripts/puzzle_bank.gd | 5DD2AA7519B5B42DF1A23F83DAC443F8B7D48ED003264859D67B5C9FF2183891 | 86FEC7678086CF072EFE3E06B8C916E7F1E0DCC18DE9F449F9CCCD0B695812C6 |
| tests/run_tests.gd | 352A67E607FCE285223564E0C47A9E50B80D55623C8189C4ABF38DFFC2D3A7B8 | 669245F3F0F93441B599EEF24B6EDF1A6306E140AA57D93B7278DFE8A6CAB5D2 |
| design.md (spec) | 630F72850E2884F9881216715263E435519E4883C1EFBA40D23250D7C0571ED4 | 3FE68A176CEE3187FD61355778F002567E2933272B9DB9E2D3FF8364E7269E6B |
| scripts/round_builder.gd | 28C60F3039714B1FCD0E220F1398AE989818599B2BDC5D51F66C8CBB2B4D6E39 | 28C60F3039714B1FCD0E220F1398AE989818599B2BDC5D51F66C8CBB2B4D6E39 (unchanged) |
| project.godot | 8020D23F44EBAD64450801A6904142A336D76E96287E77D6F6B3E47D442C1F0A | 8020D23F44EBAD64450801A6904142A336D76E96287E77D6F6B3E47D442C1F0A (unchanged) |
| requirements.md, tasks.md | not edited | 321A56C644C71AFF2B7A2E1BD3F2A329A911285DD52EBE5906BD091B4BF45926 ; 73BC04ABAB40A9788908295437BC573FD1A99CA76419B1511F5F2380DD209C21 |
## Step 6 (task 6.14) and final summary
This section closes the v2 revision (tasks 6.9 to 6.14). It claims no review of any kind. Gate 2 (task 7) is not claimed to have passed and was not run. No review record entry, task checkbox or `tasks.md` line was changed. Nothing was staged or committed, and no destructive git command was run.
### Scope of task 6.14
- Rebuilt `docs/difficulty-review.md` (25 rows, v2 format) and created `docs/hint-review.md` (150 rows). Both are generated from `PuzzleBank.BANK` by a temporary script (`%TEMP%\v2_6_14\gen_records.gd`) and not copied by hand.
- Ran calibration, the full suite and the load check, and wrote this section.
- Amended requirement 2.7 in `requirements.md` (documentation only, see "Requirement 2.7 amendment").
- Not changed: `scripts/puzzle_bank.gd` (BANK and everything else), `scripts/round_builder.gd`, `scripts/main.gd`, `tests/run_tests.gd`, `project.godot`, `design.md`, `tasks.md`, `tasks.meta.json`.
### Approved change-control rationale
- Approved by the user on 24 December 2026, on the basis of the analytical report "Puzzle Difficulty Calibration - Google Gemini.pdf" (advice, not authority; each claim was checked against the code in Step 1).
- The v1 rubric rated round steps as harder than unround ones, rated the displayed terms and not the answer, rewarded fewer clues on multi-step rules (Length modifier), and placed famous sequences by family only. The bank also had near-duplicates, answer options with the answer always in the middle two positions, a hint-lint deadlock and two validator reporting defects. Details are in Step 1 "Approval and rationale" and "Report claims checked against the code".
- The v2 rubric constants were changed once, in task 6.11, and are frozen under "Rubric change control" in `design.md`. This step changed no constant.
### Baseline hashes and results
Start of task 6.14 (all matched the values given for this task before anything was edited):
| File | SHA-256 at start |
|---|---|
| scripts/puzzle_bank.gd | 86FEC7678086CF072EFE3E06B8C916E7F1E0DCC18DE9F449F9CCCD0B695812C6 |
| scripts/main.gd | B06772B2D8E8B50FB15A3A15A9DCCAC31CCC3E0A3104BEDDCBE3BDA786142BF0 |
| tests/run_tests.gd | 669245F3F0F93441B599EEF24B6EDF1A6306E140AA57D93B7278DFE8A6CAB5D2 |
| scripts/round_builder.gd | 28C60F3039714B1FCD0E220F1398AE989818599B2BDC5D51F66C8CBB2B4D6E39 |
| project.godot | 8020D23F44EBAD64450801A6904142A336D76E96287E77D6F6B3E47D442C1F0A |
| docs/difficulty-review.md (v1 sample, 25 rows, now stale) | 0A8819AC9C5D222C47B1CF6DE136EB2A4D24930F1A0B851234B7044C970B94AA |
| requirements.md | 321A56C644C71AFF2B7A2E1BD3F2A329A911285DD52EBE5906BD091B4BF45926 |
`docs/hint-review.md` did not exist. Last known results before this step: suite 764 PASS, 0 FAIL, 1 SKIP; calibrate 29 PASS, 0 FAIL. The v1 baseline recorded in Step 1 was suite 594 PASS, 1 FAIL, 1 SKIP (the failure was the user's uncommitted `about_body` Kiswahili edit against an older test literal) and calibrate 29 PASS, 0 FAIL.
### Specification changes
- Steps 1 and 2 (`requirements.md`, `design.md`): see "Spec changes" in Step 1. Step 5 phase 4 lists the spec mismatches fixed there.
- Step 6 (this task): requirement 2.7 only.
#### Requirement 2.7 amendment
`requirements.md` criterion 2.7, minimal wording change, EARS format and numbering kept. Before: "THE Puzzle_Bank SHALL place each of the ten pre-existing Puzzles in the Difficulty_Level given by the difficulty-rating rubric in `design.md`, and SHALL NOT distribute them by position in the old list." After: "THE Puzzle_Bank SHALL place each pre-existing Puzzle that remains in the Puzzle_Bank in the Difficulty_Level given by the difficulty-rating rubric in `design.md`, and SHALL NOT distribute them by position in the old list." The provisional sentence that follows is unchanged. Reason: task 6.11 replaced the tenth pre-existing puzzle (`2, 3, 5, 8, 12`) with `3, 4, 6, 9, 13`, so only nine remain, and the old wording could no longer be satisfied literally. `design.md` already says "nine of the ten" in its smoke-test text. `requirements.md` SHA-256 before 321A56C6...F45926, after 219161507E46E4C4A974B0E06EF12A52CA1054DAE072490D4A9076C7E1E4336C. The user should confirm this is acceptable (open decision a).
### Old and new rubric (short)
- v1 (superseded): a tier base from the rule family (1, 5, 5, 9, 9, 13, 13, 13, 17, 17, 17 in tier order) plus Length, Size and Parameter modifiers, reading the displayed terms.
- v2 (frozen): a tier base from a decision table by rule id and parameters (Beginner 1, Easy 5, Intermediate 9, Advanced 13, Expert 17) plus three modifiers (Messy parameter, Large answer, Non-round answer) that read the computed next term. `TOO_FEW_TERMS` requires at least 5 displayed terms for `alt_add`, `growing_add` and `mul_add`. Full definition: `design.md` "Rubric v2". How it was applied: Step 3.
- Formula agreement (`rubric_rating(terms, rule) == d` for all 75 puzzles) is a check of the formula. It is not proof that the levels feel right to players.
### Every puzzle moved, removed, replaced or modified
Built by a script (`%TEMP%\v2_6_14\build_table.ps1`) from the Step 3 final-bank table, the Step 1 v1 projection table, the Step 4 per-puzzle table and a dump of `BANK` read through production code. The script cross-checked every row: v2 answer and v2 `d` equal `BANK`, the v1 answer equals the Step 1 value, the answer-change text matches, and the v2 option index equals the Step 4 index (0 problems). v1 ids are the ids in the v1 bank, v2 ids are the final ids. "Option index before 6.12" is the position of the answer in the options as task 6.11 left them (the v1 options for puzzles whose answer was unchanged, rebuilt options for puzzles changed in 6.11). Task 6.12 then rebuilt the options of all 75 puzzles. The 8 removed puzzles have no v2 row. Their v1 option index was not recorded in this file, so the cells show `-`.
| v1 id | v2 id | action | v1 d | v2 d | v1 answer | v2 answer | option index before 6.12 | v2 option index |
|---|---|---|---|---|---|---|---|---|
| beginner-00 | beginner-00 | kept (only d recalculated) | 2 | 1 | 10 | 10 | 1 | 0 |
| beginner-01 | beginner-01 | kept (only d recalculated) | 2 | 2 | 25 | 25 | 1 | 2 |
| beginner-02 | beginner-02 | kept (only d recalculated) | 4 | 1 | 60 | 60 | 2 | 3 |
| beginner-03 | beginner-03 | kept (only d recalculated) | 2 | 1 | 14 | 14 | 2 | 0 |
| beginner-04 | beginner-04 | kept (only d recalculated) | 3 | 3 | 35 | 35 | 1 | 0 |
| beginner-05 | beginner-05 | kept (only d recalculated) | 1 | 2 | 23 | 23 | 1 | 3 |
| beginner-06 | beginner-06 | kept (only d recalculated) | 1 | 1 | 12 | 12 | 2 | 3 |
| beginner-07 | beginner-07 | kept (only d recalculated) | 1 | 1 | 13 | 13 | 1 | 2 |
| beginner-09 | beginner-08 | kept (only d recalculated) | 2 | 2 | 24 | 24 | 2 | 1 |
| beginner-10 | beginner-09 | kept (only d recalculated) | 2 | 3 | 34 | 34 | 2 | 2 |
| beginner-11 | beginner-10 | kept (only d recalculated) | 2 | 2 | 95 | 95 | 2 | 1 |
| beginner-12 | beginner-11 | kept; hint_sw reworded | 3 | 3 | 38 | 38 | 2 | 1 |
| beginner-13 | beginner-12 | kept (only d recalculated) | 3 | 3 | 128 | 128 | 1 | 2 |
| beginner-14 | beginner-13 | kept (only d recalculated) | 4 | 4 | 186 | 186 | 2 | 1 |
| easy-12 | beginner-14 | moved Easy to Beginner (v2 d 2) | 8 | 2 | 230 | 230 | 2 | 0 |
| easy-00 | easy-00 | kept (only d recalculated) | 6 | 6 | 48 | 48 | 2 | 1 |
| easy-01 | easy-01 | kept (only d recalculated) | 6 | 5 | 4 | 4 | 1 | 2 |
| easy-02 | easy-02 | kept (only d recalculated) | 5 | 7 | 243 | 243 | 2 | 0 |
| easy-04 | easy-03 | kept (only d recalculated) | 5 | 6 | 160 | 160 | 2 | 2 |
| easy-05 | easy-04 | kept (only d recalculated) | 6 | 7 | 144 | 144 | 2 | 0 |
| intermediate-00 | easy-05 | moved Intermediate to Easy (canonical fibonacci) | 9 | 5 | 8 | 8 | 2 | 1 |
| intermediate-01 | easy-06 | moved Intermediate to Easy (square from 1) | 10 | 6 | 25 | 25 | 2 | 3 |
| easy-07 | easy-07 | kept (only d recalculated) | 6 | 7 | 65 | 65 | 2 | 0 |
| easy-08 | easy-08 | kept (only d recalculated) | 7 | 7 | 72 | 72 | 2 | 1 |
| easy-09 | easy-09 | kept; hint_sw reworded | 7 | 7 | 38 | 38 | 1 | 2 |
| easy-10 | easy-10 | kept (only d recalculated) | 7 | 8 | 235 | 235 | 2 | 0 |
| easy-11 | easy-11 | kept (only d recalculated) | 7 | 7 | 324 | 324 | 2 | 1 |
| easy-13 | easy-12 | kept (only d recalculated) | 8 | 7 | 340 | 340 | 2 | 3 |
| easy-14 | easy-13 | kept (only d recalculated) | 8 | 8 | 608 | 608 | 2 | 3 |
| - | easy-14 | NEW (added) | - | 8 | - | 176 | 1 | 3 |
| intermediate-05 | intermediate-00 | kept (only d recalculated) | 10 | 11 | 256 | 256 | 2 | 1 |
| intermediate-07 | intermediate-01 | kept (only d recalculated) | 11 | 9 | 2 | 2 | 1 | 1 |
| intermediate-08 | intermediate-02 | kept (only d recalculated) | 12 | 10 | 2 | 2 | 1 | 0 |
| intermediate-09 | intermediate-03 | kept in Intermediate; terms changed [4, 9, 16, 25, 36] to [9, 16, 25, 36] (shared run of 4 with new Easy puzzle 1, 4, 9, 16), answer 49 unchanged, options unchanged | 9 | 10 | 49 | 49 | 2 | 0 |
| intermediate-10 | intermediate-04 | kept (only d recalculated) | 10 | 10 | 81 | 81 | 2 | 3 |
| intermediate-11 | intermediate-05 | kept (only d recalculated) | 11 | 11 | 169 | 169 | 2 | 1 |
| advanced-00 | intermediate-06 | moved Advanced to Intermediate (canonical cube) | 14 | 11 | 125 | 125 | 1 | 2 |
| intermediate-13 | intermediate-07 | kept (only d recalculated) | 9 | 10 | 47 | 47 | 2 | 3 |
| intermediate-14 | intermediate-08 | kept (only d recalculated) | 10 | 10 | 33 | 33 | 2 | 0 |
| expert-00 | intermediate-09 | moved Expert to Intermediate AND terms changed [2, 3, 5, 8, 12] to [3, 4, 6, 9, 13], answer 17 to 18, hints rewritten (first and delta), options rebuilt (shared run of 4 with intermediate-00) | 17 | 9 | 17 | 18 | 2 | 0 |
| advanced-09 | intermediate-10 | moved Advanced to Intermediate (alt_add, both steps at most 9) | 13 | 9 | 20 | 20 | 1 | 2 |
| advanced-10 | intermediate-11 | moved Advanced to Intermediate | 13 | 9 | 30 | 30 | 1 | 2 |
| advanced-11 | intermediate-12 | moved Advanced to Intermediate | 13 | 10 | 36 | 36 | 1 | 3 |
| advanced-12 | intermediate-13 | moved Advanced to Intermediate | 14 | 11 | 55 | 55 | 2 | 2 |
| advanced-14 | intermediate-14 | moved Advanced to Intermediate AND extended to 5 terms by appending 68; answer 68 to 77; options rebuilt | 15 | 11 | 68 | 77 | 1 | 3 |
| intermediate-02 | advanced-00 | moved Intermediate to Advanced (mul by 4, answer above 500) | 11 | 15 | 768 | 768 | 2 | 3 |
| intermediate-03 | advanced-01 | moved Intermediate to Advanced (mul by 5, answer above 500) | 10 | 15 | 3125 | 3125 | 2 | 3 |
| intermediate-04 | advanced-02 | moved Intermediate to Advanced AND terms changed [2, 12, 72, 432] to [3, 18, 108, 648], answer 2592 to 3888, options rebuilt (reversed run of 5 with intermediate-08) | 12 | 16 | 2592 | 3888 | 1 | 3 |
| advanced-01 | advanced-03 | kept (only d recalculated) | 15 | 15 | 729 | 729 | 1 | 2 |
| advanced-02 | advanced-04 | kept; hint_sw reworded | 15 | 15 | 2197 | 2197 | 1 | 2 |
| expert-01 | advanced-05 | moved Expert to Advanced | 17 | 14 | 45 | 45 | 1 | 1 |
| expert-02 | advanced-06 | moved Expert to Advanced | 17 | 14 | 43 | 43 | 2 | 1 |
| expert-04 | advanced-07 | moved Expert to Advanced; hint_sw uses plural Mapengo | 18 | 14 | 80 | 80 | 1 | 3 |
| advanced-03 | advanced-08 | kept (only d recalculated) | 13 | 15 | 127 | 127 | 1 | 1 |
| advanced-05 | advanced-09 | kept (only d recalculated) | 14 | 15 | 219 | 219 | 1 | 1 |
| advanced-07 | advanced-10 | extended to 5 terms by appending 185; answer 185 to 377; options rebuilt | 15 | 16 | 185 | 377 | 2 | 0 |
| advanced-08 | advanced-11 | extended to 5 terms by appending 455; answer 455 to 919; hints rewritten; options rebuilt | 16 | 16 | 455 | 919 | 2 | 0 |
| expert-11 | advanced-12 | moved Expert to Advanced | 18 | 15 | 56 | 56 | 2 | 2 |
| expert-12 | advanced-13 | moved Expert to Advanced | 19 | 16 | 127 | 127 | 1 | 2 |
| expert-13 | advanced-14 | moved Expert to Advanced AND extended to 5 terms by appending 84; answer 84 to 104; options rebuilt | 19 | 16 | 84 | 104 | 2 | 0 |
| - | expert-00 | NEW (added) | - | 17 | - | 80 | 3 | 0 |
| - | expert-01 | NEW (added) | - | 18 | - | 64 | 1 | 0 |
| - | expert-02 | NEW (added) | - | 18 | - | 120 | 1 | 1 |
| expert-03 | expert-03 | kept (only d recalculated) | 18 | 19 | 93 | 93 | 1 | 2 |
| expert-05 | expert-04 | kept (only d recalculated) | 19 | 19 | 130 | 130 | 1 | 3 |
| expert-06 | expert-05 | extended to 5 terms by appending 154; answer 154 to 195; options rebuilt | 20 | 20 | 154 | 195 | 1 | 0 |
| - | expert-06 | NEW (added) | - | 18 | - | 470 | 1 | 0 |
| - | expert-07 | NEW (added) | - | 18 | - | 3410 | 1 | 2 |
| expert-07 | expert-08 | extended to 5 terms by appending 202; answer 202 to 607; options rebuilt | 18 | 19 | 202 | 607 | 1 | 2 |
| expert-08 | expert-09 | extended to 5 terms by appending 562; answer 562 to 1696; hints rewritten; options rebuilt | 20 | 19 | 562 | 1696 | 1 | 2 |
| expert-09 | expert-10 | extended to 5 terms by appending 937; answer 937 to 4687; options rebuilt | 19 | 19 | 937 | 4687 | 1 | 3 |
| expert-10 | expert-11 | kept (only d recalculated) | 19 | 19 | 406 | 406 | 1 | 1 |
| - | expert-12 | NEW (added) | - | 17 | - | 80 | 0 | 3 |
| - | expert-13 | NEW (added) | - | 18 | - | 130 | 2 | 1 |
| expert-14 | expert-14 | extended to 5 terms by appending 148; answer 148 to 159; options rebuilt | 20 | 20 | 148 | 159 | 1 | 1 |
| advanced-04 | - | REMOVED (terms [1, 5, 13, 29, 61]) | 13 | - | 125 | - | - | - |
| advanced-06 | - | REMOVED (terms [4, 12, 28, 60]) | 14 | - | 124 | - | - | - |
| advanced-13 | - | REMOVED (terms [98, 104, 108, 114]) | 16 | - | 118 | - | - | - |
| beginner-08 | - | REMOVED (terms [14, 15, 16, 17, 18, 19]) | 1 | - | 20 | - | - | - |
| easy-03 | - | REMOVED (terms [96, 48, 24, 12, 6]) | 5 | - | 3 | - | - | - |
| easy-06 | - | REMOVED (terms [486, 162, 54, 18, 6]) | 6 | - | 2 | - | - | - |
| intermediate-06 | - | REMOVED (terms [2048, 512, 128, 32]) | 11 | - | 8 | - | - | - |
| intermediate-12 | - | REMOVED (terms [2, 3, 5, 8, 13]) | 9 | - | 21 | - | - | - |
Action counts: kept with only `d` recalculated 37, kept with a `hint_sw` reworded 3, kept with terms changed 1, kept and extended to 5 terms 7, moved between levels 15, moved and also changed 4, new 8, removed 8 (total 83 rows: 75 in the v2 bank and 8 removed).
### Before and after
| Item | v1 | v2 |
|---|---|---|
| Puzzles | 75 (15 per level) | 75 (15 per level) |
| Removed | - | 8 (v1 ids advanced-04, advanced-06, advanced-13, beginner-08, easy-03, easy-06, intermediate-06, intermediate-12) |
| Added | - | 8 (1 Easy, 7 Expert) |
| Moved between levels | - | 19 (4 of them also changed) |
Rating distribution (count of puzzles at each `d`, with the mean). v1 from the Step 1 table, v2 from `BANK`.
| Level | v1 d counts | v1 mean | v2 d counts | v2 mean |
|---|---|---|---|---|
| beginner | 1:4, 2:6, 3:3, 4:2 | 2.2 | 1:5, 2:5, 3:4, 4:1 | 2.067 |
| easy | 5:3, 6:5, 7:4, 8:3 | 6.467 | 5:2, 6:3, 7:7, 8:3 | 6.733 |
| intermediate | 9:4, 10:5, 11:4, 12:2 | 10.267 | 9:4, 10:6, 11:5 | 10.067 |
| advanced | 13:5, 14:4, 15:4, 16:2 | 14.2 | 14:3, 15:7, 16:5 | 15.133 |
| expert | 17:3, 18:4, 19:5, 20:3 | 18.533 | 17:2, 18:5, 19:6, 20:2 | 18.533 |
Rule ids per level in v2 (from the calibration run): beginner add 9, sub 6. Easy add 4, div 1, fibonacci 1, mul 5, square 1, sub 3. Intermediate alt_add 5, cube 1, div 2, fibonacci 2, growing_add 1, mul 1, square 3. Advanced alt_add 3, cube 2, growing_add 3, mul 3, mul_add 4. Expert alt_add 3, growing_add 6, mul_add 6.
### Answer-index distribution
Before task 6.12: 39 puzzles had the answer at index 1, 36 at index 2, none at 0 or 3 (Step 4). After, read from `BANK` in this step:
| Level | idx 0 | idx 1 | idx 2 | idx 3 |
|---|---|---|---|---|
| beginner | 4 | 4 | 4 | 3 |
| easy | 4 | 4 | 3 | 4 |
| intermediate | 4 | 3 | 4 | 4 |
| advanced | 3 | 4 | 4 | 4 |
| expert | 4 | 4 | 4 | 3 |
| bank (75) | 19 | 19 | 19 | 18 |
Spec bounds: 12 to 26 per index in the bank and 2 to 6 per index per level. The bounds are checked by the shipped-bank option tests in the suite.
### Duplicate-detection results
- On the bank as it stood after the rubric change and before the rebalance (v1 content, nothing moved), `validate_bank()` reported 23 errors: 11 `TOO_FEW_TERMS` and 12 `NEAR_DUPLICATE`, matching the 12 pairs in `design.md` (Step 3, procedure step 4).
- After the rebalance, `validate_bank()` returned no errors for the 75 puzzles (Step 3 procedure step 6). In this step the same fact is covered by the shipped-bank tests in the full suite (764 PASS, 0 FAIL). I did not run a separate `validate_bank()` call in task 6.14.
- Known limit: `NEAR_DUPLICATE` checks four signatures (shared run of 4, reversed run, same differences, scaled mirror). It does not judge whether two puzzles feel alike to a player.
### Validator and hint-lint fixes (Step 2, task 6.10)
- `validate_puzzle` now checks the shape of `terms` and the structure of `rule` independently, so one malformed field no longer hides errors in the other.
- `validate_bank(bank, min_per_level, max_per_level)` reports `TOO_MANY_PUZZLES` as well as `TOO_FEW_PUZZLES`, so the shipped bank must have exactly 15 per level.
- `lint_hints(puzzle, level)`: `HINT_CONTAINS_ANSWER` only when the answer appears more often than the parameters equal to it; U+2212 accepted as a minus sign; at Advanced and Expert an approved Family_Nudge (English or Kiswahili, in its own field) can replace the parameters. Nudges do not cancel `HINT_CONTAINS_ANSWER` and do not apply at other levels.
- Task 6.11 added `TOO_FEW_TERMS` and `NEAR_DUPLICATE`. Task 6.12 added the answer-option tests. Task 6.13 changed level descriptions in `main.gd`, comments in `puzzle_bank.gd` and spec mismatches.
### Review records: changes and reset
- `docs/difficulty-review.md`: the v1 sample (25 rows, SHA-256 0A8819AC...B94AA) is replaced by the v2 sample (25 rows, 5 per level). No v1 review had occurred, so nothing was lost.
- `docs/hint-review.md`: new, 150 rows, in `BANK` order.
- Reset rule applied: ids and contents changed in 6.11, so every row of both records is new and `not_reviewed`, with reviewer `not assigned`. No result from v1 is carried over (none existed).
- The user's own partial Kiswahili review of the app strings is not entered anywhere, because no per-row result was provided. A note in `docs/hint-review.md` says so.
- Sampled-puzzle authors: `not recorded` for the nine kept pre-existing puzzles, `Kiro AI` for the others, and `Kiro AI` with a note for `intermediate-09` (changed in 6.11 from the pre-existing puzzle `2, 3, 5, 8, 12`). Hint authors: 16 hint rows are `pre-existing project text` (8 puzzles), 2 rows are `pre-existing project text, reworded 16 December 2026 with user approval` (`easy-00`), 10 rows are `Kiro AI, reworded in 6.11` (of which 2, `intermediate-09`, replace pre-existing hints), and the other 122 rows are `Kiro AI`.
- Puzzle ids whose position (id) changed, so any record keyed to a v1 id no longer points to the same puzzle: 49 puzzles: beginner-09 -> beginner-08, beginner-10 -> beginner-09, beginner-11 -> beginner-10, beginner-12 -> beginner-11, beginner-13 -> beginner-12, beginner-14 -> beginner-13, easy-12 -> beginner-14, easy-04 -> easy-03, easy-05 -> easy-04, intermediate-00 -> easy-05, intermediate-01 -> easy-06, easy-13 -> easy-12, easy-14 -> easy-13, intermediate-05 -> intermediate-00, intermediate-07 -> intermediate-01, intermediate-08 -> intermediate-02, intermediate-09 -> intermediate-03, intermediate-10 -> intermediate-04, intermediate-11 -> intermediate-05, advanced-00 -> intermediate-06, intermediate-13 -> intermediate-07, intermediate-14 -> intermediate-08, expert-00 -> intermediate-09, advanced-09 -> intermediate-10, advanced-10 -> intermediate-11, advanced-11 -> intermediate-12, advanced-12 -> intermediate-13, advanced-14 -> intermediate-14, intermediate-02 -> advanced-00, intermediate-03 -> advanced-01, intermediate-04 -> advanced-02, advanced-01 -> advanced-03, advanced-02 -> advanced-04, expert-01 -> advanced-05, expert-02 -> advanced-06, expert-04 -> advanced-07, advanced-03 -> advanced-08, advanced-05 -> advanced-09, advanced-07 -> advanced-10, advanced-08 -> advanced-11, expert-11 -> advanced-12, expert-12 -> advanced-13, expert-13 -> advanced-14, expert-05 -> expert-04, expert-06 -> expert-05, expert-07 -> expert-08, expert-08 -> expert-09, expert-09 -> expert-10, expert-10 -> expert-11.
- Puzzle ids that kept their id but changed in content (terms, answer, hints or rule): 2 puzzles: easy-09 (kept; hint_sw reworded); expert-14 (extended to 5 terms by appending 148; answer 148 to 159; options rebuilt).
- Puzzle ids that kept their id and changed only in stored `d` (rating recalculated under v2): 9 puzzles: beginner-00, beginner-02, beginner-03, beginner-05, easy-01, easy-02, easy-07, easy-10, expert-03. Every puzzle's options were also rebuilt in 6.12.
- Of the 49 puzzles whose id changed, the ones whose content also changed (terms, answer, hints) are marked in the action column of the table above ("moved ... AND", "extended", "kept; hint_sw reworded", "terms changed"). The 8 puzzles added in 6.11 have new ids that never existed in v1: easy-14, expert-00, expert-01, expert-02, expert-06, expert-07, expert-12, expert-13. The 8 removed puzzles have no v2 id.
- Hints reworded in 6.11 (new ids): beginner-11 sw, easy-09 sw, intermediate-09 en and sw, advanced-04 sw, advanced-07 sw, advanced-11 en and sw, expert-09 en and sw.
### Checks of the two records (independent script)
- Generator: `%TEMP%\v2_6_14\gen_records.gd` (reads `BANK` and `rubric_rating` through production code, implements the `design.md` selection order). It printed no warning (no pipe character in a cell, no leading or trailing whitespace in a hint, no pre-existing hint that differs from its recorded original).
- Verifier: `%TEMP%\v2_6_14\verify_records.gd`, written separately. It parses the two markdown files and re-derives the selection with different code (sort-based step 1, flat candidate list in step 2, same seeded generator in step 3). Result: `CHECKS 2442 FAILURES 0`, exit 0, stderr empty. It confirmed: 25 sample rows with 5 per level; the lowest-`d` and highest-`d` puzzle of every level (lowest index on ties) present; all ten rule ids present; `d`, `rubric_rating`, answer, terms and question equal `BANK`; every sample row `not_reviewed` with reviewers `not assigned` and every human field empty; the selection log of 25 additions and the sample table reproduce exactly from the documented order (each row's id and reason); `docs/hint-review.md` has 150 rows in `BANK` order with 150 unique ids, `hint_text` equal to `BANK` for every row, reviewer `not assigned`, status `not_reviewed`, date and comments empty; CRLF only, no BOM, no tabs, no trailing whitespace in either file.
- The order the script used (rule coverage in rule-table order, level with the fewest sampled rows, ties to the earlier level) is the order written in the document, and the document's "additions in the order the script made them" table matches the sample table. Hand walk-through of the first rows, as a second check: Beginner's lowest `d` is 1 first reached at index 0 (`beginner-00`) and its highest `d` is 4 at index 13 (`beginner-13`); Easy lowest 5 at index 1, highest 8 first reached at index 10; the first rule-coverage step is `sub` (not in the 10 Step 1 rows), which Beginner and Easy both use with 2 sampled rows each, so the tie goes to Beginner and its lowest-index unsampled `sub` puzzle is `beginner-02`. This matches rows 1 to 3 and row 11 of the log.
- Caveat: step 3 of the selection depends on Godot 4.8's `RandomNumberGenerator` for a given seed. A different engine version could give different random rows.
- Not checked by any script: that the Kiswahili text is natural, or that any hint teaches the rule well. Those are human review items.
### Mutation results (summary of Steps 3, 4 and 5)
| Step | What was mutated | Result |
|---|---|---|
| 2 (6.10) | 11 mutations of validator and lint behaviour | 11 caught, 0 survived |
| 3 (6.11) | 49 mutations of tiers, modifiers, canonical forms, boundaries, `TOO_FEW_TERMS` and near-duplicate signatures | 45 killed, 4 survived (#18, #27, #28, #38), all judged equivalent (no behavior difference for any input the rubric accepts) |
| 4 (6.12) | 6 mutations of the bank's options | 5 caught; the one not caught (one answer moved to index 1) stays inside the spec's count bounds by design |
| 5 (6.13) | 2 mutations of the level descriptions in `main.gd` | 2 caught |
| 6 (6.14) | None. The records are documentation, not code. The verifier script was not mutation-tested. | n/a |
### Final results
Godot 4.8 console executable (v4.8.stable.official.6b1d9928d), project root, foreground, one command per call, stdout and stderr to separate files. No Godot process remained afterwards.
| Command | Exit code | stderr | Result |
|---|---|---|---|
| `--headless --script res://tests/run_tests.gd` | 0 | 0 bytes | `Summary: passed 764, failed 0, skipped 1` (764 PASS lines, 0 FAIL lines; the skip is `release checks: not requested`) |
| `--headless --script res://tests/run_tests.gd -- --calibrate` | 0 | 0 bytes | `Summary: passed 29, failed 0, skipped 0` |
| `--headless --quit` | 0 | 0 bytes | stdout only the version banner, no script error |
| `--headless --script %TEMP%\v2_6_14\verify_records.gd` | 0 | 0 bytes | `CHECKS 2442 FAILURES 0` |
The docs files are not read by the normal run, so the counts stayed 764 / 0 / 1 as expected.
Calibration (`-- --calibrate`): every level ran 200 seeded rounds of 10 through the real `RoundBuilder.build_round` (`CAL_ROUND_SEEDS = 200`), and the check reads each round in the order returned (the checker's own comment says it does not sort or copy the round). All five round checks PASS (d non-decreasing, no repeats).
| Level | count | min d | max d | mean d | distinct d | largest single-d share | d counts |
|---|---|---|---|---|---|---|---|
| beginner | 15 | 1 | 4 | 2.067 | 4 | 33.3% (d=1 x5) | 1:5, 2:5, 3:4, 4:1 |
| easy | 15 | 5 | 8 | 6.733 | 4 | 46.7% (d=7 x7) | 5:2, 6:3, 7:7, 8:3 |
| intermediate | 15 | 9 | 11 | 10.067 | 3 | 40.0% (d=10 x6) | 9:4, 10:6, 11:5 |
| advanced | 15 | 14 | 16 | 15.133 | 3 | 46.7% (d=15 x7) | 14:3, 15:7, 16:5 |
| expert | 15 | 17 | 20 | 18.533 | 4 | 40.0% (d=19 x6) | 17:2, 18:5, 19:6, 20:2 |
Mean `d` rises strictly from beginner to expert. Beginner and Easy bands: the observed ranges sit inside 1 to 4 and 5 to 8. Intermediate uses only 9 to 11 of its band 9 to 12, and Advanced 14 to 16 of 13 to 16. Both are inside their bands. Both levels have exactly 3 distinct values, the minimum the spec allows.
### Final SHA-256 of every file changed since the last commit
Files listed by `git status --short` at the end of this task, hashed after the last edit. This evidence file is not listed with a hash, because its hash changes when the hash is written into it.
| File | Status | SHA-256 |
|---|---|---|
| .kiro/specs/number-challenge-difficulty-system/design.md | modified | 3FE68A176CEE3187FD61355778F002567E2933272B9DB9E2D3FF8364E7269E6B |
| .kiro/specs/number-challenge-difficulty-system/requirements.md | modified | 219161507E46E4C4A974B0E06EF12A52CA1054DAE072490D4A9076C7E1E4336C |
| .kiro/specs/number-challenge-difficulty-system/tasks.md | modified | 72FDBB37172B1AC9215AA4561611B5FFEFB153935CA57A38E9E191D4844E5251 |
| .kiro/specs/number-challenge-difficulty-system/tasks.meta.json | modified | 07CFAFC0E8FE425FE10313EAAAEE4739EC674B3C1F5617C276A2DD059032BBE1 |
| scripts/main.gd | modified | B06772B2D8E8B50FB15A3A15A9DCCAC31CCC3E0A3104BEDDCBE3BDA786142BF0 |
| scripts/puzzle_bank.gd | modified | 86FEC7678086CF072EFE3E06B8C916E7F1E0DCC18DE9F449F9CCCD0B695812C6 |
| tests/run_tests.gd | modified | 669245F3F0F93441B599EEF24B6EDF1A6306E140AA57D93B7278DFE8A6CAB5D2 |
| docs/difficulty-review.md | new, untracked | C431F4CE58AF64802A9BE32272AB82D5086AFC06966A3822EE4E525113F2957F |
| docs/hint-review.md | new, untracked | 225DBCF6A55F06DFFAA19E833D4775C0EB02749AB6343C98EB52ED2365A0C8A3 |
| tests/logs/task-6.2-evidence.md | new, untracked | FDD6DD241C2AA6055898E067E96CB20A1D3CBBD8DEF723433734AD428E62277E |
| tests/logs/task-6.3-evidence.md | new, untracked | 5D144F6C3E9373DCB15D16B9683C5B6E4B1EC6763DD6B4403A5489F43F964AFD |
| tests/logs/task-6.4-evidence.md | new, untracked | AFDC166C7D8DDF83EF87246665D182EDE865EE65BE5534EAD5B9BFED94217CD9 |
| tests/logs/task-6.5-evidence.md | new, untracked | 45C3D7FC3702303A3ECDBF40F59A2BB5C994357F9C0CC56895C412BD73EBD12D |
| tests/logs/task-8.1-evidence.md | new, untracked | AB9225F0611D0520CF8C5CBB83A55A10430F612D4075FAB6F87341EA1182ACC5 |
| tests/logs/task-8.2-evidence.md | new, untracked | 76869C5A799377053A440322F6E2E2F5006C39F53A8A53601ACCB35016EA5D3F |
| tests/logs/task-8.3-evidence.md | new, untracked | DFDEECFDE097D6A5C023A631802D53D7917AC6E4224C32817C1187B5D78B9AC4 |
`tasks.md` and `tasks.meta.json` differ from the hashes recorded in Step 5 (`tasks.md` 73BC04AB...) because task status was updated by the orchestrator. Task 6.14 did not edit them. `scripts/main.gd`, `scripts/puzzle_bank.gd` and `tests/run_tests.gd` are modified in the working tree compared with the last commit, but were not changed in task 6.14. `scripts/round_builder.gd` and `project.godot` are unchanged compared with the last commit.
### Known limitations
- Difficulty is judged by a formula and by a 25-puzzle sample that has not been reviewed. No real learner has played the levels.
- Intermediate has only three distinct `d` values (9, 10, 11), and Advanced has only three (14, 15, 16). They pass the spec minimum, but the ratings are coarse.
- Plausible-distractor quality is a human review item. Of the 225 distractors, 42 are generic "off by 1, 2, 3 or 5" values and 50 are digit slips (Step 4).
- Kiswahili hints, nudges and level descriptions are pending native-speaker review. Uncertain phrases include `ileile`, `kiasi kilekile`, `mapengo ... yanavyoongezeka`, `kwa zamu` and `Punguza N kila mara`.
- The wording pattern table at the top of `docs/hint-review.md` is partly derived: `design.md` states only the `add` pattern word for word, so the other patterns record the wording most used in the bank and are open to review.
- The `alt_interpretations` column of the difficulty sample is empty (the instruction for this task was to leave it empty). `design.md` says the preparer should write it. Reviewers are asked to fill it, and an empty cell is documented as "not yet checked".
- The `reviewer_type` column of the hint record holds the type of reviewer each row needs (`independent_english`, `native_kiswahili`), as in the schema. It is not a statement that a review happened.
- Not run in task 6.14: any play-through of the game in English or Kiswahili, dialog fit checks, touch input, Android export. No editor session was used.
- The previous parts of this evidence file contained mixed line endings (CRLF and LF). The file was normalised to CRLF in this step. The text was not changed.
### Human work still outstanding
- English hint review: all 75 `en` rows, by a reviewer who is not the author (task 15.1). No review has been done.
- Kiswahili review: all 75 `sw` rows and the Kiswahili level descriptions and nudge phrases, by a native speaker (task 15.3). The user's partial review of the app strings is not recorded per row.
- Difficulty review: the 25 sampled puzzles by three to five reviewers with different mathematics confidence (task 15.2). The decision for any level with 2 or more misplaced puzzles is the user's.
- Dialog fit and level-screen wrapping: the longer v2 level descriptions (English and Kiswahili) have not been seen on screen. The How to Play and About dialogs (420x220) must be checked for both languages (record fit or scrolling, do not resize them as part of testing). Check also the level-select wrapping at small and tall portrait sizes.
- Tasks 6.6, 6.7 and 6.8 and gate 2 (task 7) were not run or changed by this task, and none is claimed done or passed. Task 6.7 still has to verify the hint record against `BANK` after 6.6.
### Open decisions for the user
- (a) Requirement 2.7 amendment. This task applied the minimal wording change described above. The user should confirm it or ask for a different wording.
- (b) Kiswahili texts for `how_body` and `round_unavailable`. `design.md` proposes texts that use `mafumbo` and `kidokezo`. They are not applied in `scripts/main.gd` (the change would be to production code, which this task must not touch). The user should say whether to apply them, after a native speaker has seen them.
- (c) Fewer than three difficulty reviewers. If only one or two reviewers are available, the user's approval is required before validation gate 4b passes (requirement 2.22).
- (d) Canonical Fibonacci (0, 1). In task 6.9 the canonical `fibonacci` was defined as starting `(1, 1)` or `(0, 1)`. `(0, 1)` was added to the report's definition because `[0, 1, 1, 2, 3]` is the textbook start, and the user may remove it. No shipped puzzle starts `0, 1`, so removing it would not change any rating. The decision is still open.

## Step 7 (task 6.15), part 1: record verification

Verification and records only. No review was entered, and no hint, d, o, rule, puzzle data, rating, option or production code was changed.

### alt_interpretations (25 rows)

23 rows say `none identified by preparer` (finding: none listed). Three list alternatives, recomputed here:

| id | finding | answer |
|---|---|---|
| easy-06 | differences 3, 5, 7 then 9 (growing_add first=3 delta=2): 16 + 9 = 25 | same (25) |
| advanced-08 | differences 4, 8, 16, 32 double, so next 63 + 64 = 127; terms are 2^k - 1, next 2^7 - 1 = 127 | same (127) |
| advanced-11 | differences 29, 58, 116, 232 double, so next 455 + 464 = 919 | same (919) |

All other 22 rows: none identified by preparer. No listed alternative is wrong and no cell is empty.

Families scanned: every rule id with parameters derived from the displayed terms (production check_terms_follow_rule and compute_next_term); constant first difference; constant second and third difference; constant ratio; ratio-then-add (m*x+n, m from -10 to 20); differences with a constant ratio; alternating two differences; alternating multipliers; Fibonacci-like sums; consecutive squares and cubes.

### Sample verification (docs/difficulty-review.md)

Bank regenerated from production code (PuzzleBank.BANK) with a temporary script; identical to the earlier dump (bank.json SHA-256 697E329616E677413D5D889BFFA2177E9DA5BC42E83078C7989A84EBCDBFA976). A separate script re-derived the selection from the documented method (lowest index on ties, rule order add to alt_add, seeds 6900 to 6904 with randi_range(0, 14)) and compared it with the table.

- 25 sample rows, 5 per level, all 10 rule ids covered, lowest-d and highest-d puzzle of each level present.
- The derived order matches the document's order table in all 25 positions: beginner-00, beginner-13, easy-01, easy-10, intermediate-01, intermediate-00, advanced-05, advanced-02, expert-00, expert-05, beginner-02 (sub), easy-06 (square), intermediate-06 (cube), easy-05 (fibonacci), advanced-08 (mul_add), expert-12 (alt_add), beginner-07, beginner-01, easy-14, intermediate-10, intermediate-12, advanced-11, advanced-04, expert-13, expert-14.
- Level, index, terms, question text, answer, d, rubric_rating and sample_reason equal BANK in every row.
- The script reported 3 rule-text differences (advanced-05, expert-00, expert-05). They are only parameter order (document `first=.. delta=..`, JSON key order `delta=.. first=..`) and the values are identical, so they are not discrepancies.
- Every row is `not_reviewed` with reviewer `not assigned`. The reviewer-side cells (solving_time_seconds, wrong_attempts, verdict, order_comment, review_date, comments) are empty in every row.
- Format: UTF-8 without BOM, CRLF only, no tabs, no trailing whitespace, no control characters.

### Hint review verification (docs/hint-review.md)

- 150 rows, 150 unique ids, 75 `en` and 75 `sw`.
- Level, index, terms and rule equal BANK. hint_text equals the BANK hint (en) or hint_sw (sw) exactly (case-sensitive). The field column is `hint` for en and `hint_sw` for sw.
- All rows `not_reviewed`, reviewer `not assigned`, review_date and comments empty, no verdict or approval. reviewer_type is independent_english for en rows and native_kiswahili for sw rows.
- Authors: Kiro AI 122, pre-existing project text 16, pre-existing project text reworded 16 December 2026 with user approval 2, Kiro AI reworded in 6.11 8, Kiro AI reworded in 6.11 (replaces the pre-existing hint) 2. These match the Authors section.
- Format: UTF-8 without BOM, CRLF only, no tabs, no trailing whitespace, no control characters.
- No fixes were needed. No hint text was edited.

### Checks run

| check | exit code |
|---|---|
| Godot 4.8 --headless --script dump.gd (bank dump) | 0, stderr empty |
| verify_b.ps1 (selection re-derivation and row comparison) | 0 (3 parameter-order notes only) |
| hint-review row comparison script | 0 |
| Godot 4.8 --path . --headless --quit | 0, stderr empty |

Not run: the Godot test runner (tests/run_tests.gd), because no code or data changed in this step.

### Hashes

| file | before | after |
|---|---|---|
| docs/difficulty-review.md | C431F4CE58AF64802A9BE32272AB82D5086AFC06966A3822EE4E525113F2957F | 5936F43CD40B1A6D95304865028F864C7EB18C35009037F6DA2ED06EE7AB7F65 |
| docs/hint-review.md | 225DBCF6A55F06DFFAA19E833D4775C0EB02749AB6343C98EB52ED2365A0C8A3 | 225DBCF6A55F06DFFAA19E833D4775C0EB02749AB6343C98EB52ED2365A0C8A3 |

Unchanged: scripts/puzzle_bank.gd 86FEC7678086CF072EFE3E06B8C916E7F1E0DCC18DE9F449F9CCCD0B695812C6, scripts/main.gd B06772B2D8E8B50FB15A3A15A9DCCAC31CCC3E0A3104BEDDCBE3BDA786142BF0, scripts/round_builder.gd 28C60F3039714B1FCD0E220F1398AE989818599B2BDC5D51F66C8CBB2B4D6E39, tests/run_tests.gd 669245F3F0F93441B599EEF24B6EDF1A6306E140AA57D93B7278DFE8A6CAB5D2, project.godot 8020D23F44EBAD64450801A6904142A336D76E96287E77D6F6B3E47D442C1F0A.

### Unresolved issues

- None found in the records. The human difficulty review and the hint reviews have not taken place, so all rows stay `not_reviewed` and every `d` value stays provisional.
## Step 7 (task 6.15), part 1a: alt_interpretations
Date: 26 December 2026. Scope: docs/difficulty-review.md only (the `alt_interpretations` column, reviewer instruction 5, the Sample paragraph, and three explanatory paragraphs before "## Reviews table"). No script, test, data, hint, rule, `d` value, requirements, design, tasks or project setting was changed. This column is the preparer's initial analysis (Kiro AI), not an independent review.
### Findings (25 rows)
| id | finding | answer |
|---|---|---|
| beginner-00 | none identified by preparer | same |
| beginner-01 | none identified by preparer | same |
| beginner-02 | none identified by preparer | same |
| beginner-07 | none identified by preparer | same |
| beginner-13 | none identified by preparer | same |
| easy-01 | none identified by preparer | same |
| easy-05 | none identified by preparer | same |
| easy-06 | differences 3, 5, 7, 9 grow by a constant 2 (growing_add first=3 delta=2): next 25 | same |
| easy-10 | none identified by preparer | same |
| easy-14 | none identified by preparer | same |
| intermediate-00 | none identified by preparer | same |
| intermediate-01 | none identified by preparer | same |
| intermediate-06 | none identified by preparer | same |
| intermediate-10 | none identified by preparer | same |
| intermediate-12 | none identified by preparer | same |
| advanced-02 | none identified by preparer | same |
| advanced-04 | none identified by preparer | same |
| advanced-05 | none identified by preparer | same |
| advanced-08 | differences 4, 8, 16, 32 double: next 127; terms are powers of 2 minus 1 (2^2-1 to 2^6-1): next 2^7-1 = 127 | same |
| advanced-11 | differences 29, 58, 116, 232 double: next 919 | same |
| expert-00 | none identified by preparer | same |
| expert-05 | none identified by preparer | same |
| expert-12 | none identified by preparer | same |
| expert-13 | none identified by preparer | same |
| expert-14 | none identified by preparer | same |
No alternative with a different next term was found. 22 rows say `none identified by preparer` and 3 rows have a finding, all with the same next term as the stored answer.
### Families covered
Every rule id (add, sub, mul, div, square, cube, fibonacci, growing_add, mul_add, alt_add) with parameters derived from the displayed terms; constant first difference; constant second and third difference; constant ratio; ratio-then-add; differences that form a constant ratio; alternating two differences; alternating multipliers; Fibonacci-like sums; consecutive squares and cubes. Odd-constant turn-taking mixes and restatements of the stored rule were not listed (see the note in the document).
### Verification
- Re-verification script (Godot 4.8 --headless --script, production check_terms_follow_rule and compute_next_term, temp script under %TEMP%): for each of the 25 puzzles it tried add, sub, mul, div with n 1 to 1000, square, cube, fibonacci, alt_add and growing_add derived from the first three terms, and mul_add with m 2 to 1000 (n derived from the first two terms), and listed every other rule that fits all displayed terms. Result: no rule fits with a different next term in any puzzle. The only other rule hits were growing_add first=3 delta=2 for easy-06 (next 25, same) and alt_add with equal steps for the add puzzles beginner-00, beginner-01, beginner-13, easy-10 and easy-14 (a restatement of the stored add rule, not listed).
- The advanced-08 and advanced-11 doubling-differences and powers-of-2 readings are not rule ids. They were checked by hand: 63 + 64 = 127, 2^7 - 1 = 127, and 455 + 464 = 919.
- Not re-run: the broader non-rule families in the list above (ratio-then-add, alternating multipliers and so on). Their results are the preparer's earlier scan, not re-derived here.
- Document check (separate PowerShell script): the file differs from the pre-task original only in the instruction 5 line, the Sample paragraph line, the 25 sample rows and the three new paragraphs with their blank lines (Compare-Object: 27 original lines removed, 33 new lines shown, the extra 6 being the three paragraphs and their three blank lines; the file has 132 lines against 126 in the original). 25 rows, 5 per level, every `alt_interpretations` cell non-empty, every other human cell empty, every row `not_reviewed` and `not assigned`, column count 22 in every row, no cell other than `alt_interpretations` changed.
- Terms, question, answer, rule and `d` of all 25 rows equal BANK (Godot script reading the document and PuzzleBank): 25 rows, 0 mismatches.
- Format: UTF-8 without BOM, CRLF only (no bare LF or CR), ends with CRLF, no tabs, no control characters, no trailing whitespace.
- scripts/puzzle_bank.gd 86FEC7678086CF072EFE3E06B8C916E7F1E0DCC18DE9F449F9CCCD0B695812C6 and scripts/main.gd B06772B2D8E8B50FB15A3A15A9DCCAC31CCC3E0A3104BEDDCBE3BDA786142BF0 unchanged.
### Recovery incident
A faulty repair script truncated docs/difficulty-review.md to 24 lines. The truncated file was moved to %TEMP%, the intact original (the pre-task backup, 125 lines) was copied back, and the edits were reapplied from a .ps1 file using single-quoted strings, so no backtick escape (`n, `a, `f, `t) could corrupt the text again.
### Hashes
| file | before | after |
|---|---|---|
| docs/difficulty-review.md (intact original) | C431F4CE58AF64802A9BE32272AB82D5086AFC06966A3822EE4E525113F2957F | 230BDF19194D9BAA4BA96C6162362E94DA4CD9850BC7B95A686C998B2800ADA8 |
| docs/difficulty-review.md (truncated state) | F456E85D154BC6ABA9D543C426B25C96F79E771C73643CEF1BF420C28B5387F8 | replaced by the rebuilt file above |

## Step 7 (task 6.15), part 2: decisions, bookkeeping and distractor review

Documentation and bookkeeping only. No puzzle, d value, option array, rubric, rule, validator, lint, hint, production code or test was changed. No human review was entered. Nothing was staged or committed.

### Files inspected and changed

- Inspected: scripts/puzzle_bank.gd, scripts/main.gd, scripts/round_builder.gd, tests/run_tests.gd, project.godot, docs/difficulty-review.md, docs/hint-review.md, requirements.md, design.md, tasks.md, tasks.meta.json, tests/logs/task-6.5-evidence.md, tests/logs/task-5.14-evidence.md to task-5.17-evidence.md.
- Changed: design.md (one sentence appended to one existing line), tasks.md (one dependency line, two stale status lines, one new subsection), this evidence file (this section appended). requirements.md and tasks.meta.json were not changed.
- All starting hashes matched the values given for the task before any edit.

### Independent re-check of the two review records

A temporary Godot script dumped PuzzleBank.BANK to JSON (75 puzzles). A PowerShell script then compared the records with it.

- docs/difficulty-review.md: 25 sample rows, 25 unique ids, 5 per level, all 10 rule ids present. Lowest-d and highest-d puzzle of each level are in the sample (beginner-00 d1 and beginner-13 d4; easy-01 d5 and easy-10 d8; intermediate-01 d9 and intermediate-00 d11; advanced-05 d14 and advanced-02 d16; expert-00 d17 and expert-05 d20). Terms, answer and d equal BANK in every row. Every row is not_reviewed and not assigned. 0 mismatches.
- Selection order: a separate Godot script reproduced step 3 (RandomNumberGenerator seeds 6900 to 6904, randi_range(0, 14)) and gave beginner-07, beginner-01, easy-14, intermediate-10, intermediate-12, advanced-11, advanced-04, expert-13, expert-14, which equals table rows 17 to 25. Steps 1 and 2 were re-checked only for their results (lowest and highest per level, rule coverage), not re-derived tie by tie. The earlier part 1 run covers the full derivation.
- docs/hint-review.md: 150 rows, 150 unique ids, 75 en and 75 sw, hint_text equals BANK hint or hint_sw (case-sensitive) in every row, every row not_reviewed with reviewer not assigned, review_date and comments empty, no verdict. 0 mismatches.
- No discrepancy was found. Neither document was edited.
- The JSON dump of this run has SHA-256 591FC55072AF1C385D31F204558363AC7153FAD90C8A7AC007B208A204231473. It differs from the part 1 dump hash only because a different dump script (different key order and layout) was used. The data compared equal.

### Resolution of the outstanding decisions

1. Requirement 2.7 ("each pre-existing Puzzle that remains in the Puzzle_Bank"). Consistent. The v2 bank keeps nine of the ten existing puzzles. The tenth, 2, 3, 5, 8, 12, was replaced in task 6.11 by 3, 4, 6, 9, 13. design.md ("Classification of the existing ten puzzles", Final bank sentence, and the shipped-bank test paragraph "nine of the ten ... and the tenth was replaced"), tasks.md and docs/difficulty-review.md say the same. No wording change was needed. The user still has to confirm the 2.7 amendment (open decision (a) above).
2. Fibonacci canonical start (0, 1). Consistent everywhere it is stated: design.md decision table row and rubric decision 3 (t[0] == 1 and t[1] == 1, or t[0] == 0 and t[1] == 1), scripts/puzzle_bank.gd _rubric_tier_base (first == 1 and second == 1, or first == 0 and second == 1), tests/run_tests.gd _rv_canonical and the rubric example rows ("fibonacci 0, 1 (canonical)" rating 5, "fibonacci 1, 2 (later slice)" rating 9). requirements.md does not state the start (no requirement mentions it), so there is nothing to conflict. The comment on RUBRIC_TIER_EASY says "canonical fibonacci" without naming the start, which is not wrong. No code or rating was changed. OPEN USER DECISION: keep (0, 1) as canonical or remove it. No shipped puzzle starts 0, 1, so either choice would leave all 75 ratings unchanged. Removing it would need a change in design.md, puzzle_bank.gd and run_tests.gd, which this task must not make.
3. Kiswahili how_body and round_unavailable. The design.md proposals (mafumbo, kidokezo) differ from main.gd, which has the user's current text (vitendawili, dokezo): how_body "Chagua kiwango, kisha jibu vitendawili %d vya mfuatano wa namba ... Tumia dokezo ukikwama." and round_unavailable "Hakuna vitendawili vya kiwango hiki bado." Nothing was applied. A note was appended to the existing "All Kiswahili text above is pending native-speaker review" line in design.md: the proposals are PENDING native-speaker review, are NOT applied to main.gd, the main.gd strings are the user's current text, and no quality approval of either version is claimed. design.md also still says the proposals are "applied ... by task 6.13" in the sentence "v2 changes to this table, all applied to main.gd ... by task 6.13". That sentence is not true for these two keys. It was left alone (it is part of the proposal text, not a pure wording fix). The new note covers it.
4. Reviewer count. requirements.md 2.22, design.md (item 4 of the calibration checks and "Difficulty review record (v2)") and docs/difficulty-review.md ("Reviewer plan") all say three to five reviewers, with the shortfall reported and approval requested if fewer than three. The text of task 15.2 in tasks.md says "A reviewer" (singular) and did not mention the count. The count was not lowered. A bullet was added to the new tasks.md subsection: "Gate 4b cannot pass with fewer than three reviewers without the user's explicit approval (requirement 2.22)." Task 15.2 itself was not edited.

### Bookkeeping check (tasks.md and tasks.meta.json parsed together)

- tasks.meta.json has two keys, pbtResults (empty) and executionHistory (75 entries keyed by task title). It holds no status field and no dependency graph. The 75 history keys map to 75 distinct task ids that all exist in tasks.md. Every [x] leaf and parent-with-history in tasks.md has a history entry. Parent tasks 6 and 9 to 15 have no history entry (they were never queued as parents). No task id is in the JSON and not in tasks.md. A status mismatch cannot be tested, because the JSON stores no status. Entries for tasks that are not [x] in tasks.md are 6.6, 6.7, 6.8, 7, 9.1 to 15.5 and 6.15, which are queued or in progress history, not completion.
- tasks.md status: 6.9 to 6.14 [x]; 6.15 [-] (in progress, the orchestrator completes it); 6.5 [x] historical; 6.6, 6.7, 6.8 [ ]; task 7 [ ]; tasks 9 to 15 and all their sub-tasks [ ]; 5.14 to 5.17 [x]. Parent 6 is [ ] because 6.6 to 6.8 are open. No checkbox was changed.
- Task 6.5 v1 evidence: tests/logs/task-6.5-evidence.md was last written 23 December 2026 5:34 PM (before the 24 December revision), SHA-256 45C3D7FC3702303A3ECDBF40F59A2BB5C994357F9C0CC56895C412BD73EBD12D, and its content describes rubric v1 (200 seeded rounds per level, level means 2.200, 6.467, 10.267, 14.200, 18.533). The v2 revision is separately identified by tasks 6.9 to 6.15 and the v2 evidence file. The 6.6 text already says it is blocked until the v2 revision completes.
- Tasks 5.14 to 5.17: the evidence files were last written 21 to 23 December 2026 and describe the v1 rubric (Length modifier, Size and Parameter columns). tasks.md did not say so. CORRECTION: a "v2 revision record" subsection in ## Notes now states that these are v1 evidence and that the rubric tests were rewritten for v2 in task 6.11. No checkbox was touched.
- Dependency graph (JSON block in tasks.md): parsed with ConvertFrom-Json. 70 task ids, all unique, all present in tasks.md, waves 0 to 27 consecutive and in order, 6.15 in wave 15, 6.6 in wave 16 after it, 6.7 and 7 in wave 17. Task ids in tasks.md and not in the graph are only the parent ids 1, 2, 3, 5, 6, 8, 9, 10, 11, 12, 13, 14, 15, which is by design (the graph lists leaf tasks).
- Stale text corrected: the Review record in ## Notes said "docs/hint-review.md status: not created" and "docs/difficulty-review.md status: not created". Both files exist since task 6.14. The two lines now say created in task 6.14, all rows not_reviewed, no review taken place. The Dependencies list had no line for the v2 tasks. One line was added.
- Not changed, for the orchestrator: tasks.md Notes "Unresolved decisions" still lists "docs/difficulty-review.md as the location ... to be confirmed", which is now stale in a harmless way.

### Distractor classification (all 225 distractors of the 75 puzzles)

Method (a heuristic, run on production BANK data with a temporary script, no option changed). Order of tests for each distractor x with answer a: (1) generic offset when abs(x - a) is 1, 2, 3 or 5; (2) tens or hundreds digit slip when x has the same sign and digit count as a and differs in exactly one digit, in the tens or hundreds place; (3) rule-family mistake when x is in a list of learner errors computed from the terms and rule (repeat the last term, continue the previous difference, wrong operation or direction, parameter off by one, adjacent square or cube, wrong Fibonacci pair, one alt_add step only, and similar); (4) other, a distractor that fits none of the three.

| class | count |
|---|---|
| generic offset | 132 |
| tens or hundreds digit slip | 65 |
| rule-family mistake (matched list) | 17 |
| other (no identified learner error) | 11 |
| total | 225 |

By level (generic / slip / rule-family / other): beginner 28 / 13 / 2 / 2, easy 27 / 12 / 5 / 1, intermediate 27 / 13 / 4 / 1, advanced 21 / 15 / 4 / 5, expert 29 / 12 / 2 / 2.

With the tests in the other order (rule-family first, then slip, then generic) the counts are generic 77, slip 53, rule-family 84, other 11. The order changes the counts because several distractors (for example the parameter off by one) are both a small offset and a rule-family error.

The earlier report gave 42 generic, 50 digit slips and 133 rule-family (total 225). The total agrees. The class counts do not agree: the earlier method is not recorded here, and it appears to have counted everything that was not a pure offset or digit slip as rule-family. Under this run's stricter matching, only 17 to 84 distractors (depending on the order) can be tied to a specific learner error. This is a heuristic and not a finding about learners, so the human reviewer decides. What it does show: 49 of the 75 puzzles have all three distractors as generic offsets or digit slips, and 55 of 75 have two or more generic offsets.

### Priority human distractor review

Scope: priority items only. Counts for the full bank are in the table above. For all items the reviewer should assess whether a learner who applies the rule wrongly in a way that is plausible for this rule could pick that option, and whether the answer can be found by elimination, by the last digit or by the size of the numbers.

Small answers with few plausible alternatives:
- easy-01 (Easy, a = 4, options 2, 3, 4, 5, terms 64, 32, 16, 8, div 2). All three distractors are a - 2, a - 1 and a + 1. No identifiable learner mistake: the usual error (subtracting 2, giving 6, or halving wrongly) is not offered. Assess whether 2, 3 and 5 are credible, and whether a learner could guess it as the middle value.
- easy-05 (Easy, a = 8, options 6, 8, 9, 10, terms 1, 1, 2, 3, 5, fibonacci). All three distractors are generic offsets (a - 2, a + 1, a + 2). The typical Fibonacci errors (adding the wrong pair gives 7, or doubling 5 gives 10) are only partly covered (10 is one). Assess 6 and 9.
- intermediate-01 (Intermediate, a = 2, options 1, 2, 4, 7, terms 1250, 250, 50, 10, div 5). 1, 4 and 7 are generic offsets (a - 1, a + 2, a + 5). 1 may come from dividing 10 by 10 instead of 5. 4 and 7 are not tied to a learner mistake. Assess whether the answer is found without the rule.
- intermediate-02 (Intermediate, a = 2, options 2, 3, 4, 6, terms 2592, 432, 72, 12, div 6). 3 and 4 are a + 1 and a + 2. 6 equals the rule parameter, which a learner might pick by repeating it. None of the three is clearly tied to a rule error. Assess whether 6 is pulled by the parameter.

Tightly clustered options on large answers (spread 10 to 13 on answers of 300 to 4700, so the options differ mainly in the last two digits):
- expert-07 (Expert, d 18, a = 3410, options 3400, 3409, 3410, 3411, mul_add m 4 n 10). a - 10, a - 1, a + 1 only. Answer likely found by the last digits. Assess whether any distractor reflects a real mistake (multiply by 4 and forget the + 10 would give 3400, which is the a - 10 option and is a real error, so one of three is explained).
- expert-08 (Expert, d 19, a = 607, options 597, 606, 607, 608, terms 2, 7, 22, 67, 202, mul_add m 3 n 1). a - 10, a - 1, a + 1. 606 is 202 x 3 with the + 1 forgotten, a real mistake. 597 and 608 are not tied to a rule error.
- expert-09 (Expert, d 19, a = 1696, options 1686, 1691, 1696, 1697, mul_add m 3 n 10). a - 10, a - 5, a + 1. 1686 is 562 x 3 with the + 10 forgotten, a real mistake. Assess whether 1691 and 1697 are credible.
- expert-10 (Expert, d 19, a = 4687, options 4677, 4683, 4685, 4687, mul_add m 5 n 2). a - 10, a - 4, a - 2. 4685 is 937 x 5 with the + 2 forgotten, a real mistake. The three wrong options are all below a, so the answer is the largest option. Assess whether 4677 and 4683 are credible.
- expert-06 (Expert, d 18, a = 470, options 470, 471, 475, 480, mul_add m 2 n 10). a + 1, a + 5, a + 10. 480 may be the + 10 added twice. All three distractors are larger than the answer, so the answer is the smallest option. Assess whether it is found by elimination.
- expert-11 (Expert, d 19, a = 406, options 396, 406, 407, 408, mul_add m 2 n 10). a - 10, a + 1, a + 2. 396 is 198 x 2 with the + 10 forgotten, a real mistake. 407 and 408 are not tied to a mistake.
- advanced-10 (Advanced, d 16, a = 377, options 377, 382, 384, 387, mul_add m 2 n 7). a + 5, a + 7, a + 10. 384 equals the answer plus the rule parameter 7, which is a real mistake (adding 7 twice). 382 and 387 are not tied to a mistake.
- advanced-11 (Advanced, d 16, a = 919, options 919, 922, 928, 929, mul_add m 2 n 9). a + 3, a + 9, a + 10. 928 is a + 9 (adding 9 twice), a real mistake. 922 and 929 are not.
- advanced-01 (Advanced, d 15, a = 3125, options 3000, 3025, 3124, 3125, mul n 5). 3000 and 3025 are plausible rounding or hundreds slips, but 3124 is a - 1 with no identifiable mistake. Assess whether 3124 is a credible option.
- easy-13 (Easy, d 8, a = 608, options 598, 600, 607, 608, terms 640, 632, 624, 616, sub 8). a - 10, a - 8 and a - 1. 600 is a - 8 (subtracting 8 twice), a real mistake. 598 is a borrow slip of 10. 607 has no identifiable mistake.
- easy-02 (Easy, d 7, a = 243, options 243, 244, 246, 253, terms 1, 3, 9, 27, 81, mul 3). a + 1, a + 3, a + 10. No option corresponds to adding 3 to 81 (84), multiplying by 2 (162) or squaring. Assess whether a learner who misreads the rule has any option to choose.
- easy-11 (Easy, d 7, a = 324, options 314, 324, 325, 327, terms 4, 12, 36, 108, mul 3). a - 10, a + 1, a + 3. Same concern as easy-02.

Options with no identified learner mistake in the heuristic ("other" class, at least one option):
- advanced-00 (Advanced, a = 768, options 668, 720, 764, 768, terms 3, 12, 48, 192, mul 4). 668 is a hundreds slip. 720 and 764 are not tied to a mistake (764 is a - 4). Two of three options need a reason.
- advanced-02 (Advanced, a = 3888, options 3688, 3780, 3885, 3888, terms 3, 18, 108, 648, mul 6). 3688 is a hundreds slip, 3885 is a - 3, 3780 is not explained.
- advanced-04 (Advanced, a = 2197, options 2097, 2196, 2197, 2210, terms 729, 1000, 1331, 1728, cube). 2097 is a hundreds slip, 2196 is a - 1. 2210 is not tied to a cube error (the next cube after the answer is 2744, which is not offered).
- expert-05 (Expert, d 20, a = 195, options 195, 196, 197, 205, terms 70, 79, 96, 121, 154, growing_add first 9 delta 8). a + 1, a + 2, a + 10. The growing step (delta 8) is the point of this puzzle. 196 is the answer for delta 9 and 197 is a + 2. No option is the plain constant-step answer 187. Assess whether a learner who finds the rule is distinguished from one who guesses.
- intermediate-00 (Intermediate, a = 256, options 240, 256, 257, 276, terms 1, 4, 16, 64, mul 4). 276 is a tens slip, 257 is a + 1, 240 has no identified mistake.
- beginner-06 (Beginner, a = 12, options 2, 7, 10, 12, terms 30, 27, 24, 21, 18, 15, sub 3). 10 is a - 2, 7 and 2 are far below. 7 and 2 have no identified mistake and are easy to dismiss because they are much smaller than the terms. Assess whether the answer is found without applying the rule.
- beginner-07 (Beginner, a = 13, options 3, 12, 13, 14, terms 27, 25, 23, 21, 19, 17, 15, sub 2). 12 and 14 are a - 1 and a + 1, 3 is a - 10 with no identified mistake. Assess whether 3 is credible.

Carry or borrow slip of 10 on add and sub puzzles. 18 of the 22 add and sub puzzles have an option equal to a +/- 10 (or 100): beginner-00 to beginner-09, beginner-11, beginner-12, beginner-13, easy-07, easy-08, easy-09, easy-10, easy-13. The concern: a +/- 10 is a plausible carry mistake, but for most of them it is the only mistake offered, and the other two options are mostly a +/- 1 to 3. So a learner can not choose among three kinds of mistake. The reviewer should assess whether a +/- 10 is credible for each, and whether the set as a whole can be solved by the last digit alone (for beginner-00, a = 10, options 10, 11, 15, 20: a + 1, a + 5, a + 10).

Counts for the full bank: 49 of 75 puzzles have all three distractors as generic offsets or digit slips; 55 of 75 have two or more generic offsets; 3 puzzles (easy-01, easy-05, intermediate-01) have all three as generic offsets from a + 1, 2, 3 or 5; 4 puzzles have an answer below 10 (those three and intermediate-02); 12 puzzles with an answer of 100 or more have a spread of 5 percent of the answer or less (easy-02, easy-11, easy-13, advanced-01, advanced-10, advanced-11, expert-06 to expert-11); 10 puzzles have at least one option with no identified learner mistake (beginner-06, beginner-07, easy-13, intermediate-00, advanced-00, advanced-01, advanced-02, advanced-04, expert-05, expert-08). None of these was changed. Each is a question for the human reviewer, not a defect finding.

### Tests and checks run

| check | result |
|---|---|
| hashes of puzzle_bank.gd, main.gd, round_builder.gd, run_tests.gd, project.godot | byte-identical to the starting values |
| Godot 4.8 --path . --headless --quit | exit 0, stderr empty (0 bytes) |
| Godot 4.8 --headless --script res://tests/run_tests.gd (full suite, run once) | exit 0, stderr empty, Summary: passed 764, failed 0, skipped 1 (release checks not requested) |
| bank dump, RNG replication, record re-check, distractor scripts (temp files under %TEMP%\v2_6_15b) | all exit 0 |
| tasks.md and tasks.meta.json parse and compare | done, see bookkeeping above |
| format check of changed files (BOM, CRLF, tabs, trailing whitespace, control characters) | tasks.md: no BOM, 444 CRLF lines before the last edit, no bare LF, no tabs. design.md: no BOM, CRLF only, one tab in the file on the line "about_body sw now records the user's own edit" that was there before this task (not changed). requirements.md unchanged. Evidence file: see the final report |

Not run: the release-mode checks (-- --release) and the calibration run, because nothing in code or data changed. No Godot process was left running.

### Hashes of changed files

| file | before | after |
|---|---|---|
| .kiro/specs/number-challenge-difficulty-system/tasks.md | 06220BD566C2DA28F67E0048ACEDC2DED5023E0DCF830DDEFA0EFC85A29AC1D7 | 89AA47D35387316C01F08C660ED9871A6F07CB4967478B323C82088F6213D20C |
| .kiro/specs/number-challenge-difficulty-system/design.md | 3FE68A176CEE3187FD61355778F002567E2933272B9DB9E2D3FF8364E7269E6B | 277A853B8FEB991D4C7243177A871F4C8775EFFD64FBEEB5A1BB4C4543FF3908 |
| tests/logs/task-6.5-revision-v2-evidence.md | F6AE94CEA7273568B4246AE8637E477E65F5A29A07D924A522D16DEF719467AE | see the final report (the file cannot contain its own hash) |

Unchanged: requirements.md 219161507E46E4C4A974B0E06EF12A52CA1054DAE072490D4A9076C7E1E4336C, tasks.meta.json 74A386CBD1D7F7FB337276A27B602A547EE2F917D7A8EA8E917E010777CA4F47, docs/difficulty-review.md 230BDF19194D9BAA4BA96C6162362E94DA4CD9850BC7B95A686C998B2800ADA8, docs/hint-review.md 225DBCF6A55F06DFFAA19E833D4775C0EB02749AB6343C98EB52ED2365A0C8A3, scripts/puzzle_bank.gd 86FEC7678086CF072EFE3E06B8C916E7F1E0DCC18DE9F449F9CCCD0B695812C6, scripts/main.gd B06772B2D8E8B50FB15A3A15A9DCCAC31CCC3E0A3104BEDDCBE3BDA786142BF0, scripts/round_builder.gd 28C60F3039714B1FCD0E220F1398AE989818599B2BDC5D51F66C8CBB2B4D6E39, tests/run_tests.gd 669245F3F0F93441B599EEF24B6EDF1A6306E140AA57D93B7278DFE8A6CAB5D2, project.godot 8020D23F44EBAD64450801A6904142A336D76E96287E77D6F6B3E47D442C1F0A.

### Unresolved issues

- Open user decisions: (a) requirement 2.7 wording confirmation, (b) Kiswahili how_body and round_unavailable (apply the proposals or keep the current main.gd text, after native-speaker review), (c) fewer than three difficulty reviewers needs the user's approval, (d) keep or remove Fibonacci (0, 1) as canonical.
- design.md still has a sentence saying all the key-table changes were applied by task 6.13, which is not true for how_body and round_unavailable. The new note in the same paragraph says so. A native-speaker decision is needed before the sentence can be made true or removed.
- The distractor classification is a heuristic and does not reproduce the earlier counts (42, 50, 133). The human review in task 15.2 or a separate distractor review decides which options need replacing.
- Human work not done: English hint review (15.1), difficulty review (15.2), Kiswahili review (15.3). Tasks 6.6, 6.7, 6.8 and gate 2 (task 7) are not started and no gate is claimed.

## Step 7 (task 6.15), final cleanup

Date: 26 December 2026. Records only. No checkbox was edited by this step. No production code, puzzle data, rating, option, hint, translation, rubric or review criterion was changed.

### Task 6.15 status and completion assessment

- Checkbox at the time of writing: `- [-] 6.15` in tasks.md (line 184), set by the orchestrator for this cleanup. The earlier wording in the part 2 section ("6.15 [-] (in progress, the orchestrator completes it)") and any earlier statement that 6.9 to 6.15 are complete describe the state at those moments. They are not rewritten. This section gives the final assessment, and the orchestrator sets the final checkbox.
- tasks.md and tasks.meta.json hashes differ from the starting values quoted in the task request (see Hashes). tasks.md before this step equals the part 2 "after" hash (89AA47D3...), so the difference is not from this step. tasks.meta.json differs from the part 2 value (74A386CB...), so the orchestrator or a tool changed it after part 2. This step did not edit it. It still parses as JSON (keys `pbtResults`, `executionHistory`).

Criteria in tasks.md line 184 to 187, assessed against the files:

| criterion | evidence | verdict |
|---|---|---|
| No change to BANK, ratings, options, rubric, validators, lint, hints, main.gd, round_builder.gd, project.godot | SHA-256 of puzzle_bank.gd, main.gd, round_builder.gd, run_tests.gd, project.godot equal the starting values (run this session) | met |
| `alt_interpretations` unambiguous (preparer's analysis only, `none identified by preparer` where nothing was found, no reviewer content) | backup comparison below: 25 cells filled, no other cell changed, reviewer cells empty (checked this session) | met |
| Re-verify the 25-row sample against the final bank | all 25 selections and every row field reproduced this session (below) | met |
| Re-verify the 150 hint-review rows against the final bank | independent Godot script this session: 150 rows, 150 unique ids, each `hint_text`, terms, rule and language equal `BANK`, every row `not_reviewed`, reviewer `not assigned`, date and comments empty, 0 mismatches | met |
| Verify Requirement 2.7 and the Fibonacci `(0, 1)` classification across spec and code | done in earlier sessions (part 1 and part 2 sections). Not re-run in this session | reported by earlier session |
| Record the pending Kiswahili `how_body` and `round_unavailable` texts and the three-to-five reviewer requirement as open items | tasks.md "v2 revision record" and "Unresolved decisions", design.md (paragraph before the key table, and the corrected sentence below), evidence "Open decisions for the user". The three-to-five count is now also in task 15.2 itself | met |
| Check tasks.md and tasks.meta.json for consistency and correct any bookkeeping error | part 2 did this. This session found and corrected two stale statements in tasks.md (the "to be confirmed" location bullet and the singular reviewer wording in 15.2) and one in design.md | met after this step |
| Add a priority distractor review list to the evidence | present in the part 2 section ("Priority human distractor review", line 1384). Not re-run in this session | reported by earlier session |

Conclusion: the criteria of 6.15 are met by the actual files after this cleanup. Nothing in 6.15's own scope remains open. What remains is outside 6.15: the user decisions listed under Unresolved issues, tasks 6.6, 6.7, 6.8, gate 2 and the human reviews (15.1 to 15.3). The orchestrator sets the checkbox.

### The three corrections

A. tasks.md, "Unresolved decisions" (line 344).
- Old: `- \`docs/difficulty-review.md\` as the location of the difficulty review record, to be confirmed.`
- New: `- The difficulty review record is \`docs/difficulty-review.md\`. The file exists (created in task 6.5, rebuilt in task 6.14 for the v2 bank and extended in task 6.15), and its location is confirmed.`

B. tasks.md, task 15.2 (line 270) and one dependent sentence (line 406).
- Old 15.2: `A reviewer who did not write each sampled puzzle judges at least 5 puzzles per level (at least 25 in total, including the lowest-rated and highest-rated of each level and every rule id in use) as \`too_easy\`, \`appropriate\` or \`too_hard\`, and comments on the order within the level. Results go in \`docs/difficulty-review.md\``
- New 15.2: `Three to five independent reviewers of different mathematics confidence, none of whom wrote the puzzle they judge, each judge the same sample of at least 5 puzzles per level (at least 25 in total, including the lowest-rated and highest-rated of each level and every rule id in use) as \`too_easy\`, \`appropriate\` or \`too_hard\`, and comment on the order within the level. Fewer than three reviewers needs the user's explicit approval (requirement 2.22). Results go in \`docs/difficulty-review.md\``
- Criteria kept: at least 5 per level, at least 25 in total, lowest and highest rated, every rule id, the three verdicts, comments on order, results in the same file. The count was not lowered.
- Old line 406 sentence: `The single-reviewer wording in task 15.2 does not lower this.` New: `Task 15.2 states the same count.` (the old sentence would be false after edit B).
- Consistency checked: requirement 2.22 (three to five, fewer than three needs explicit approval), design.md "Reviews table" plan (three to five, each reviewing all 25), docs/difficulty-review.md "Reviewer plan" (three to five, fewer than three needs the user's approval) and the Notes bullet on gate 4b all agree. The Gates table row 4 and the dependency notes give no reviewer count, so they were not changed.
- Singular wording left as is, listed for the record: requirements.md line 70 (requirement 2.11, "made by a reviewer who did not write the Puzzle", read per reviewer and extended by 2.22; requirements.md is protected), design.md line 666 ("A reviewer who did not write the puzzle judges each", same reading; outside the three requested edits), and the role lists in tasks.md and design.md ("difficulty reviewer: not assigned"), which state only that nobody is assigned.

C. design.md, key-table paragraph (line 462).
- Old: `v2 changes to this table, all applied to \`main.gd\` and the localization parity literals by task 6.13, not before:`
- New: `v2 changes to this table. The \`level_desc_easy\`, \`level_desc_intermediate\` and \`level_desc_advanced\` changes (en and sw) were applied to \`main.gd\` by task 6.13. The proposed Kiswahili \`how_body\` and \`round_unavailable\` texts (using \`mafumbo\` and \`kidokezo\`) were NOT applied. They remain pending native-speaker review and the user's decision, and the \`main.gd\` strings for those two keys are unchanged. The \`about_body\` sw entry records the user's own edit, and task 6.13 updated its localization parity literal in \`tests/run_tests.gd\`:`
- The note added in part 2 (line 458: the proposals "are NOT applied to `scripts/main.gd`") and bullet 465 ("Task 6.13 asks the user to confirm before applying them") agree with the new sentence. One consistent statement remains. The part 2 "Unresolved issues" bullet saying design.md still had the wrong sentence is now resolved.
- Pre-existing damage in design.md, not edited (identical in the backup %TEMP%\v2_before_6_15\design.md): one tab character on line 464 (`about_body sw ...`, the text reads `<TAB>ests/run_tests.gd` where `tests/run_tests.gd` was meant), and four control characters on line 466 (two form feeds before `ibonacci` and two bell characters before `lt_add`, where `fibonacci` and `alt_add` were meant). They come from a past escape-sequence incident. They were left because the request said not to change the tab line, and the control characters are on the neighbouring line outside the three requested edits. Suggest a separate approved fix.

### 25-sample reproduction (this session, independent)

Method: a new temporary Godot headless script (%TEMP%\repro_sample.gd, written from the documented "How the sample was chosen" text only, not copied from earlier scripts) loaded `PuzzleBank` read-only and implemented the three stages. A second part of the same script read the tables in docs/difficulty-review.md and compared. Run with Godot 4.8 `--headless --path . --script`, exit 0, stderr empty.

| stage | documented rule as implemented | result |
|---|---|---|
| 1 | per level in LEVELS order: lowest `d`, then highest `d`, ties to the lowest index | reproduces exactly (rows 1 to 10) |
| 2 | rule ids in the documented order; skip an id already in the sample at that moment; among levels with fewer than 5 rows and an unsampled puzzle of that id take the fewest rows, ties to the earlier level; add the lowest-index unsampled puzzle | reproduces exactly (rows 11 to 16: beginner-02, easy-06, intermediate-06, easy-05, advanced-08, expert-12). No "no level qualifies" stop |
| 3 | per level position p, `RandomNumberGenerator` with `seed = 6900 + p`, `randi_range(0, 14)` until 5 rows, skipping drawn indexes already in the sample | reproduces exactly (rows 17 to 25) |
| final order | table in "Sample (25 rows)" | level order, then index. The document does not state this order in words, so it was inferred from the table and the script's sorted list matches it row for row |

- Addition-order table (25 rows): id, step label and reason equal for all 25 rows. Sample table: 25 rows, 5 per level, 10 rule ids, and for each row the id, level, index, terms, question text, answer, rule string, `d`, `rubric_rating` (production function) and sample_reason equal `BANK` (0 mismatches).
- Limitations. (1) The sample-table column count is 20 named columns. The "22" in the task request is the number of fields when a row is split on `|`, which includes the empty field before the first and after the last pipe. (2) The document does not say whether the "not yet in the sample" test in stage 2 is made when each id is reached (as implemented, and as the wording "for each id not yet in the sample" suggests) or against the stage 1 sample only. The second reading was not enumerated. The first reading reproduces every row exactly, so no selection is left unreproduced. (3) The final row order is inferred, see above. (4) Reproduction shows the document is consistent with the written algorithm and the current bank. It does not show the sample is a good one. The 25 samples were not changed.

### Backup comparison (docs/difficulty-review.md against %TEMP%\v2_before_6_15\difficulty-review.md)

Old: 126 lines, new: 132 lines, compared line by line with CRLF split (script %TEMP%\cmp2.ps1).

| lines | difference | classification |
|---|---|---|
| 1 to 72, 74 to 77, 79 to 81, 107 | identical | n/a |
| 73 | instruction 5 reworded (preparer filled the column, add anything missed, `none identified by preparer` does not mean none exist) | intended: instruction 5 wording |
| 78 | `alt_interpretations` removed from the list of empty fields and given its own sentence | intended: Sample paragraph sentence |
| 82 to 106 | 25 rows. Only the `alt_interpretations` cell changed, from empty to text, in every row. All other 21 fields (including author, terms, answer, rule, d, status, reviewer) identical | intended: 25 alt_interpretations cells |
| 108 to 113 (new) | inserted: preparer's note paragraph (108), the `none identified by preparer` paragraph (110), the families-scanned paragraph (112), with blank lines | intended: inserted preparer note paragraphs |
| old 108 to 126 | equal to new 114 to 132 (shifted by 6 lines), 0 mismatches | n/a |

Unexplained differences: 0.

Checks on the final file (this session): 25 sample rows, 20 columns each (22 fields when split on `|`), `reviewers` = `not assigned` in all 25, `solving_time_seconds`, `wrong_attempts`, `verdict`, `order_comment`, `review_date`, `comments` empty in all 25, `review_status` = `not_reviewed` in all 25, author column unchanged from the original, puzzle data equals the bank, no BOM, CRLF only (131 lines, 0 bare LF, 0 bare CR), 0 tabs, 0 control characters, no trailing whitespace. The Reviews table is still empty and the per-level summary still has empty `misplaced` and `decision`.

### Verification and hashes

| file | SHA-256 | state |
|---|---|---|
| scripts/puzzle_bank.gd | 86FEC7678086CF072EFE3E06B8C916E7F1E0DCC18DE9F449F9CCCD0B695812C6 | unchanged |
| scripts/main.gd | B06772B2D8E8B50FB15A3A15A9DCCAC31CCC3E0A3104BEDDCBE3BDA786142BF0 | unchanged |
| scripts/round_builder.gd | 28C60F3039714B1FCD0E220F1398AE989818599B2BDC5D51F66C8CBB2B4D6E39 | unchanged |
| tests/run_tests.gd | 669245F3F0F93441B599EEF24B6EDF1A6306E140AA57D93B7278DFE8A6CAB5D2 | unchanged |
| project.godot | 8020D23F44EBAD64450801A6904142A336D76E96287E77D6F6B3E47D442C1F0A | unchanged |
| docs/difficulty-review.md | 230BDF19194D9BAA4BA96C6162362E94DA4CD9850BC7B95A686C998B2800ADA8 | unchanged |
| docs/hint-review.md | 225DBCF6A55F06DFFAA19E833D4775C0EB02749AB6343C98EB52ED2365A0C8A3 | unchanged |
| requirements.md | 219161507E46E4C4A974B0E06EF12A52CA1054DAE072490D4A9076C7E1E4336C | unchanged |
| tasks.md | F27C9BBCA5D78FB578EDD74B2D073D706A3499581C29585A0AD4FED13DC33D2B | changed here (edits A and B, 3 replacements). Start-of-session value 89AA47D35387316C01F08C660ED9871A6F07CB4967478B323C82088F6213D20C differs from 17ED0FAC... in the request |
| design.md | BB46FA9FAEB4DE56475F00D82898238C9A8112585D4DE8B19CA3C14F1D412AF1 | changed here (edit C, 1 replacement). Start value 277A853B... matched |
| tasks.meta.json | E8F8D6C64E38A9D86C73C84021E944812DCAC479082E6A2C34123A940ACAD7F7 | not edited here. Differs from 5DF63238... in the request |
| this evidence file | not recorded (a file cannot contain its own hash). Start value 876CA00A45768C0022CF7BB165E33AB2D94E3D0D66A625CC63E0253D7F3157AF matched | appended |

Format after edits: tasks.md 57851 bytes, no BOM, 444 CRLF, 0 bare LF, 0 tabs, 0 control characters, 0 trailing whitespace. design.md 134365 bytes, no BOM, 1184 CRLF, 0 bare LF, 1 tab and 4 control characters, all pre-existing and identical to the backup (see correction C). Each replacement matched exactly one place before writing.

`godot --path . --headless --quit` (Godot 4.8 console, stdout and stderr redirected separately): exit code 0, stdout only the version banner, stderr empty. No Godot process left running. The full test suite was not run (no code or data changed).

### Unresolved issues

- User decisions still open: requirement 2.7 wording confirmation, the Kiswahili `how_body` and `round_unavailable` proposals (pending native-speaker review and the user), and whether to repair the pre-existing tab and control characters in design.md lines 464 and 466.
- Singular reviewer wording remains in requirements.md line 70 and design.md line 666 (read per reviewer, consistent with 2.22). Fixing requirements.md needs approval.
- tasks.meta.json and tasks.md hashes differ from the values quoted in the task request. Cause unknown. The tasks.md difference from part 2 is explained by the 6.15 `[-]` checkbox and the lines this step edited.
- Human work not done: reviews 15.1, 15.2, 15.3. Tasks 6.6, 6.7, 6.8 and gate 2 not started.

### Checks list

- Performed in this session: starting hashes and git status; reading tasks.md, design.md, requirements.md and difficulty-review.md for the three corrections; the three edits with single-match verification; format checks; independent 25-sample reproduction and comparison; independent 150-row hint-review check against `BANK`; line-level backup comparison and row and column checks of difficulty-review.md; final hash check of the protected files; `--headless --quit`.
- Reported by earlier sessions, not re-run: the full test suite (764 passed, 0 failed, 1 skipped, part 2); Requirement 2.7 and the Fibonacci `(0, 1)` verification; the distractor classification and priority list; the tasks.md and tasks.meta.json dependency graph parse; the mutation tests and calibration reports of steps 1 to 6.
- Not performed: the release-mode checks (`-- --release`) and the calibration run (no code or data changed); any human review; Android, device, touch or Kiswahili layout checks (no UI change); a repair of the pre-existing design.md tab and control characters.
