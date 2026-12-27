# Task 6.2 evidence

## Objective and spec references
Add 10 new Beginner and 13 new Easy puzzles to the shipped `BANK` in `scripts/puzzle_bank.gd`, each with `q` (built by `format_question`), `terms`, `a`, `o`, `hint`, `hint_sw`, `d` (from `rubric_rating`) and `rule`. Requirements 2.1, 2.5, 2.8, 3.1, 3.7. Tasks 6.3 to 6.8, 7 and 9.1 were not started. Gate 2 is not passed and the bank is not complete (Intermediate, Advanced and Expert are still short).

Godot: `Godot_v4.8-stable_win64_console.exe` (v4.8.stable.official.6b1d9928d), run from the project root, foreground, stdout and stderr redirected to separate files. No godot process was running before or after.

## Baseline (before editing)
- `git status --short`: M tasks.md, tasks.meta.json, scripts/main.gd, tests/run_tests.gd; ?? tests/logs/task-8.1/8.2/8.3-evidence.md.
- SHA-256 matched the expected values for main.gd, puzzle_bank.gd, round_builder.gd, project.godot and run_tests.gd.
- Per-level counts: Beginner 5, Easy 2, Intermediate 2, Advanced 0, Expert 1 (10).
- File format of puzzle_bank.gd: UTF-8, no BOM, CRLF only (569 CRLF, 0 bare LF), no tabs, no trailing whitespace.
- Full suite: exit 0, stderr empty, 132 s, `Summary: passed 585, failed 0, skipped 11`. (A first attempt through Start-Process ended early with only the banner printed. It was discarded and rerun in the foreground.)
- Baseline SKIP lines: Property 1 and Property 2 real bank for all five levels (10 lines, "bank has N puzzles, needs TOTAL_QUESTIONS") and "release checks: not requested".

## Method
A generator/checker script in `%TEMP%\t62` (outside the project) held, for each puzzle, hand-computed `a` and `d`, plus `terms`, `o` and both hints. It then:
- built `q` with `PuzzleBank.format_question`, `d` with `PuzzleBank.rubric_rating`;
- compared hand `a` with `compute_next_term`, and hand `d` with `rubric_rating` (all agreed);
- required `o` to be sorted ascending (the file's existing style);
- ran `validate_puzzle(puzzle, level)`, `lint_hints`, the level band, and the tier rule (Beginner: add/sub, n <= 10, max_term <= 500; Easy: add/sub with n >= 11 or max_term > 500, or mul/div with n of 2 or 3);
- ran an ambiguity scan: every candidate rule (add, sub, mul, div with n 1..1000; square, cube, fibonacci; growing_add first and delta 1..60; mul_add m 2..12 and n 1..300; alt_add x and y 1..100) was tested with `check_terms_follow_rule`. Any rule that fits the displayed terms but gives a different next term would be flagged. None was flagged for any of the 23 puzzles;
- printed the dictionary literals, which were inserted by a script (not hand typed) into `BANK` with 8-space indent and CRLF.

## Puzzles added
Beginner 10, Easy 13. Existing 10 puzzles unchanged (see diff below).

| # | Level | Rule | terms | a | d | n terms |
|---|---|---|---|---|---|---|
| 1 | beginner | add n=4 | 3, 7, 11, 15, 19 | 23 | 1 | 5 |
| 2 | beginner | sub n=3 | 30, 27, 24, 21, 18, 15 | 12 | 1 | 6 |
| 3 | beginner | sub n=2 | 27, 25, 23, 21, 19, 17, 15 | 13 | 1 | 7 |
| 4 | beginner | add n=1 | 14, 15, 16, 17, 18, 19 | 20 | 1 | 6 |
| 5 | beginner | sub n=4 | 40, 36, 32, 28 | 24 | 2 | 4 |
| 6 | beginner | add n=6 | 4, 10, 16, 22, 28 | 34 | 2 | 5 |
| 7 | beginner | sub n=5 | 120, 115, 110, 105, 100 | 95 | 2 | 5 |
| 8 | beginner | sub n=6 | 62, 56, 50, 44 | 38 | 3 | 4 |
| 9 | beginner | add n=4 | 112, 116, 120, 124 | 128 | 3 | 4 |
| 10 | beginner | add n=9 | 150, 159, 168, 177 | 186 | 4 | 4 |
| 11 | easy | mul n=3 | 1, 3, 9, 27, 81 | 243 | 5 | 5 |
| 12 | easy | div n=2 | 96, 48, 24, 12, 6 | 3 | 5 | 5 |
| 13 | easy | mul n=2 | 5, 10, 20, 40, 80 | 160 | 5 | 5 |
| 14 | easy | mul n=2 | 9, 18, 36, 72 | 144 | 6 | 4 |
| 15 | easy | div n=3 | 486, 162, 54, 18, 6 | 2 | 6 | 5 |
| 16 | easy | add n=12 | 5, 17, 29, 41, 53 | 65 | 6 | 5 |
| 17 | easy | add n=15 | 12, 27, 42, 57 | 72 | 7 | 4 |
| 18 | easy | sub n=13 | 90, 77, 64, 51 | 38 | 7 | 4 |
| 19 | easy | add n=25 | 110, 135, 160, 185, 210 | 235 | 7 | 5 |
| 20 | easy | mul n=3 | 4, 12, 36, 108 | 324 | 7 | 4 |
| 21 | easy | add n=20 | 150, 170, 190, 210 | 230 | 8 | 4 |
| 22 | easy | sub n=15 | 400, 385, 370, 355 | 340 | 8 | 4 |
| 23 | easy | sub n=8 | 640, 632, 624, 616 | 608 | 8 | 4 |

Puzzle 23 is Easy because `max_term` (640) is above 500, even though n = 8.

## Per-puzzle validation (all 23, run against the shipped `BANK` by a second temp script)
For each of the 33 puzzles now in `BANK` (23 new, 10 existing): `validate_puzzle(puzzle, level)` returned 0 errors; `lint_hints` returned 0 warnings; `compute_next_term` equals `a`; `check_terms_follow_rule` returned no errors; `a` appears exactly once in `o`, `o` has four items; `rubric_rating(terms, rule) == d`; `q == format_question(terms)`; exactly eight keys, `a` and `d` are ints; both hints are non-empty after `strip_edges`. Result: 33 rows OK, 0 BAD. `d` is in band for every new puzzle (Beginner 1 to 4, Easy 5 to 8).

## Full-bank validation
Counts: beginner 15, easy 15, intermediate 2, advanced 0, expert 1 (33). `validate_bank()` returned exactly these 3 errors (nothing else, so no DUPLICATE_TERMS):
```
intermediate[-1] bank TOO_FEW_PUZZLES: Level 'intermediate' has 2 puzzles, needs 15.
advanced[-1] bank TOO_FEW_PUZZLES: Level 'advanced' has 0 puzzles, needs 15.
expert[-1] bank TOO_FEW_PUZZLES: Level 'expert' has 1 puzzles, needs 15.
```
Hint lint across the whole bank: 0 warnings (`LINT_TOTAL|0`).
Spread of `d` (progression requirements, informational; the shipped-bank progression tests are task 6.6):
- Beginner: d=1 x4, d=2 x6, d=3 x3, d=4 x2 (4 distinct, largest share 40%). Rules: add 9, sub 6.
- Easy: d=5 x3, d=6 x5, d=7 x4, d=8 x3 (4 distinct, largest share 33%). Rules: mul 5, div 3, add 4, sub 3.
A real `RoundBuilder.build_round` check (seed 62, not sorted by the check) returned non-decreasing `d`: Beginner [1,1,1,2,2,2,2,2,3,4], Easy [5,6,6,6,6,7,7,8,8,8].

## Full permanent suite (after the change)
Exit 0, stderr empty (0 bytes), 79 s, 615 output lines. `Summary: passed 589, failed 0, skipped 7`.
Compared with baseline (585 / 0 / 11): +4 PASS, -4 SKIP, 0 FAIL. Changed lines:
- SKIP became PASS: Property 1 real bank beginner, Property 1 real bank easy, Property 2 real bank beginner, Property 2 real bank easy (each level now has 15 puzzles, at least `TOTAL_QUESTIONS`).
- Still SKIP (fewer than 10 puzzles): Property 1 and Property 2 real bank for intermediate, advanced and expert (6 lines), plus "release checks: not requested".
No existing test was modified, weakened, removed or skipped. No test was added (not required for 6.2).

## Project load
`godot --path . --headless --quit`: exit 0, stderr empty, stdout only the version banner, no script errors.

## Files and hashes
Only `scripts/puzzle_bank.gd` changed in this task, plus this evidence file (new).
- puzzle_bank.gd: before D2972D059FC3931A1B74030121B57034330E764C0E8C8B4D1C59104A3317CE0D, after 5FD922C343DBD6EEACF23F681E848C905B72490894ADDF720FD078C04740AC53.
- Unchanged and matching the expected hashes: main.gd D2587AFC..., round_builder.gd 28C60F30..., project.godot 8020D23F..., run_tests.gd E42BB759... (full values were compared exactly).
- `git diff --numstat scripts/puzzle_bank.gd`: 23 additions, 0 deletions. Hunks: `@@ -67,0 +68,10 @@` (10 Beginner lines) and `@@ -71,0 +82,13 @@` (13 Easy lines), both inside the `BANK` constant. The 10 original puzzle lines are therefore byte-identical, including the two approved Easy hint corrections.
- Format after the edit: UTF-8, no BOM, 592 CRLF, 0 bare LF, 0 tabs, 0 trailing whitespace, 0 non-ASCII characters (no mojibake).
- Nothing staged or committed. `git status --short` shows the same files as the baseline plus ` M scripts/puzzle_bank.gd` and this evidence file. No `.uid` change. No temp files left in the project; the temp folder `%TEMP%\t62` was deleted after this file was written. No godot process left.

## Authorship note for task 6.7 (hint review record)
Every `hint` and `hint_sw` below was written by Kiro (AI assistant) in task 6.2. Reviewer: not assigned. `review_status`: not_reviewed. `hint_sw` is pending native-speaker Kiswahili review. No review has taken place.

| # | Level | hint (author Kiro) | hint_sw (author Kiro) |
|---|---|---|---|
| 1 | beginner | Add 4 each time. | Ongeza 4 kila mara. |
| 2 | beginner | Subtract 3 each time. | Punguza 3 kila mara. |
| 3 | beginner | Subtract 2 each time. | Punguza 2 kila mara. |
| 4 | beginner | Each number is 1 more than the one before. | Kila namba ni 1 zaidi ya namba iliyotangulia. |
| 5 | beginner | Subtract 4 each time. | Punguza 4 kila mara. |
| 6 | beginner | Add 6 each time. | Ongeza 6 kila mara. |
| 7 | beginner | Subtract 5 each time. | Punguza 5 kila mara. |
| 8 | beginner | Each number is 6 less than the one before. | Kila namba ni 6 chini ya namba iliyotangulia. |
| 9 | beginner | Add 4 each time. | Ongeza 4 kila mara. |
| 10 | beginner | Add 9 each time. | Ongeza 9 kila mara. |
| 11 | easy | Multiply by 3 each time. | Zidisha kwa 3 kila mara. |
| 12 | easy | Divide by 2 each time. | Gawanya kwa 2 kila mara. |
| 13 | easy | Multiply by 2 each time. | Zidisha kwa 2 kila mara. |
| 14 | easy | Multiply by 2 each time. | Zidisha kwa 2 kila mara. |
| 15 | easy | Divide by 3 each time. | Gawanya kwa 3 kila mara. |
| 16 | easy | Add 12 each time. | Ongeza 12 kila mara. |
| 17 | easy | Add 15 each time. | Ongeza 15 kila mara. |
| 18 | easy | Each number is 13 less than the one before. | Kila namba ni 13 chini ya namba iliyotangulia. |
| 19 | easy | Add 25 each time. | Ongeza 25 kila mara. |
| 20 | easy | Multiply by 3 each time. | Zidisha kwa 3 kila mara. |
| 21 | easy | Add 20 each time. | Ongeza 20 kila mara. |
| 22 | easy | Subtract 15 each time. | Punguza 15 kila mara. |
| 23 | easy | Subtract 8 each time. | Punguza 8 kila mara. |

## Flagged Kiswahili phrases (uncertain, for the native-speaker review)
- "Kila namba ni N zaidi ya namba iliyotangulia." (puzzle 4) and "Kila namba ni N chini ya namba iliyotangulia." (puzzles 8 and 18). I am fairly but not fully sure that "zaidi ya" and "chini ya" read naturally here. Fallback wording that matches the approved pattern: "Ongeza N kila mara." and "Punguza N kila mara."
- "Gawanya kwa N kila mara." and "Zidisha kwa N kila mara." reuse the wording of the existing approved puzzles. "Punguza N kila mara." reuses the existing Beginner puzzle wording.

## Limitations
- `d` equals the rubric by construction. It is not evidence that the rating matches how hard learners find a puzzle; the human difficulty review (task 15.2) is still required.
- No hint review has taken place. English hints await an independent reviewer; Kiswahili hints await a native speaker.
- The bank is incomplete: Intermediate 2, Advanced 0, Expert 1. `validate_bank()` still reports TOO_FEW_PUZZLES for those three levels. The shipped-bank example tests (6.6) and progression checks over all five levels were not run or written here.
- Gate 2 is not passed. The game itself was not played or viewed (no UI or main.gd change was made in this task). Touch, layout, device and Android checks: not run.
