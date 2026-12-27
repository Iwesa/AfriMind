# Task 6.4 evidence

## Objective and spec references
Add exactly 15 new Advanced and 14 new Expert puzzles to the shipped `BANK` in `scripts/puzzle_bank.gd`, using only rule ids in the design.md rule table. Each puzzle has `q` (from `format_question`), `terms`, `a`, `o`, `hint`, `hint_sw`, `d` (equal to `rubric_rating`) and `rule`. Requirements 2.1, 2.5, 2.8, 3.1, 3.7 and the content and hint rules; design.md "Rule_Spec and rule table", "Proposed rubric constants", "Rule families by level". Tasks 6.5 to 6.8, 7 (gate 2), 9.1 and all UI work were not started. Gate 2 is not claimed. `tasks.md` checkboxes were not touched. Nothing was staged or committed.

Godot: `Godot_v4.8-stable_win64_console.exe` (v4.8.stable.official.6b1d9928d), run from the project root, foreground, stdout and stderr in separate files. No godot process was running before the work.

## Baseline (before editing)
- `git status --short`: M tasks.md, tasks.meta.json, scripts/main.gd, scripts/puzzle_bank.gd, tests/run_tests.gd; ?? tests/logs/task-6.2, 6.3, 8.1, 8.2, 8.3 evidence files.
- SHA-256 matched all five expected values (main.gd D2587AFC..., puzzle_bank.gd 36655C0A..., round_builder.gd 28C60F30..., project.godot 8020D23F..., run_tests.gd E42BB759...).
- Counts: Beginner 15, Easy 15, Intermediate 15, Advanced 0, Expert 1 (46).
- Full suite: exit 0, stderr empty (0 bytes), 84 s, `Summary: passed 591, failed 0, skipped 5`.
- Baseline SKIP lines: `Property 1 real bank advanced`, `Property 1 real bank expert`, `Property 2 real bank advanced`, `Property 2 real bank expert` (bank has too few puzzles) and `release checks: not requested`.

## Final bank counts
Beginner 15, Easy 15, Intermediate 15, Advanced 15, Expert 15 (75). Exactly 29 puzzles added: 15 Advanced + 14 Expert. No additions to Beginner, Easy or Intermediate.

## Method
A generator/checker script in `%TEMP%\t64` (outside the project, deleted afterwards) held each puzzle's rule, start value, term count, options and both hints. It:
- built `terms` and `a` with its own arithmetic (not the production step code), then compared `a` with `compute_next_term`, ran `check_terms_follow_rule`, used `format_question` for `q` and `rubric_rating` for `d`;
- ran `validate_puzzle(puzzle, level)` and `lint_hints`, required `o` ascending (the existing file style) with four distinct values and `a` exactly once, `d` inside the level band, 4 to 8 terms, and no duplicate `terms` against the existing bank or the other new puzzles;
- ran the ambiguity scan below, flagging any other rule that fits the displayed terms with a different or invalid next term, and any option equal to such an alternative;
- emitted the dictionary literals, which were inserted by script (8-space indent, CRLF, UTF-8 no BOM). Advanced puzzles replace `"advanced": [],`. Expert puzzles follow the existing Expert puzzle.

Ambiguity scan, over the full allowed parameter ranges: `add`, `sub` (n 1..1000); `mul`, `div` (n 2..1000); `square`, `cube`, `fibonacci`; `growing_add` (first and delta solved from the first three terms, must be 1..1000); `mul_add` (m 2..1000, n solved from the first two terms, must be 1..1000); `alt_add` (x and y solved from the first three terms, must be at least 1). Each candidate was tested with the production `check_terms_follow_rule`. Because every rule's parameters are fixed by the first three terms, this covers the whole range. Result for all 29 puzzles: no other rule fits the displayed terms, so there are no different-next-term alternatives and no same-next-term alternatives. Sensitivity check: the same candidate test reports that `[4, 9, 16, 25]` fits both `square` and a `growing_add` rule, so the check does detect overlapping rules.

## Inventory (index = position in `BANK[level]`)
Advanced (index 0 to 14)

| Index | Rule | terms | a | d | n terms |
|---|---|---|---|---|---|
| 0 | cube | 1, 8, 27, 64 | 125 | 14 | 4 |
| 1 | cube | 125, 216, 343, 512 | 729 | 15 | 4 |
| 2 | cube | 729, 1000, 1331, 1728 | 2197 | 15 | 4 |
| 3 | mul_add m=2 n=1 | 3, 7, 15, 31, 63 | 127 | 13 | 5 |
| 4 | mul_add m=2 n=3 | 1, 5, 13, 29, 61 | 125 | 13 | 5 |
| 5 | mul_add m=2 n=5 | 2, 9, 23, 51, 107 | 219 | 14 | 5 |
| 6 | mul_add m=2 n=4 | 4, 12, 28, 60 | 124 | 14 | 4 |
| 7 | mul_add m=2 n=7 | 5, 17, 41, 89 | 185 | 15 | 4 |
| 8 | mul_add m=2 n=9 | 20, 49, 107, 223 | 455 | 16 | 4 |
| 9 | alt_add x=2 y=3 | 5, 7, 10, 12, 15, 17 | 20 | 13 | 6 |
| 10 | alt_add x=4 y=1 | 10, 14, 15, 19, 20, 24, 25, 29 | 30 | 13 | 8 |
| 11 | alt_add x=5 y=3 | 12, 17, 20, 25, 28, 33 | 36 | 13 | 6 |
| 12 | alt_add x=7 y=2 | 30, 37, 39, 46, 48 | 55 | 14 | 5 |
| 13 | alt_add x=6 y=4 | 98, 104, 108, 114 | 118 | 16 | 4 |
| 14 | alt_add x=9 y=5 | 40, 49, 54, 63 | 68 | 15 | 4 |

Expert (index 0 is the existing growing_add puzzle, unchanged; new puzzles are index 1 to 14)

| Index | Rule | terms | a | d | n terms |
|---|---|---|---|---|---|
| 1 | growing_add first=2 delta=2 | 3, 5, 9, 15, 23, 33 | 45 | 17 | 6 |
| 2 | growing_add first=3 delta=1 | 1, 4, 8, 13, 19, 26, 34 | 43 | 17 | 7 |
| 3 | growing_add first=3 delta=7 | 8, 11, 21, 38, 62 | 93 | 18 | 5 |
| 4 | growing_add first=7 delta=3 | 15, 22, 32, 45, 61 | 80 | 18 | 5 |
| 5 | growing_add first=6 delta=5 | 50, 56, 67, 83, 104 | 130 | 19 | 5 |
| 6 | growing_add first=9 delta=8 | 70, 79, 96, 121 | 154 | 20 | 4 |
| 7 | mul_add m=3 n=1 | 2, 7, 22, 67 | 202 | 18 | 4 |
| 8 | mul_add m=3 n=10 | 2, 16, 58, 184 | 562 | 20 | 4 |
| 9 | mul_add m=5 n=2 | 1, 7, 37, 187 | 937 | 19 | 4 |
| 10 | mul_add m=2 n=10 | 3, 16, 42, 94, 198 | 406 | 19 | 5 |
| 11 | alt_add x=12 y=5 | 10, 22, 27, 39, 44 | 56 | 18 | 5 |
| 12 | alt_add x=4 y=15 | 85, 89, 104, 108, 123 | 127 | 19 | 5 |
| 13 | alt_add x=20 y=7 | 30, 50, 57, 77 | 84 | 19 | 4 |
| 14 | alt_add x=11 y=18 | 90, 101, 119, 130 | 148 | 20 | 4 |

Options (`o`, ascending, `a` once) and both hint texts are in `scripts/puzzle_bank.gd`. Distractors are the usual wrong steps: the previous term times `m` without the added `n`, the wrong alternating step, a repeated last difference, the next-but-one cube, or a neighbouring value. None equals a valid alternative next term (the scan found no alternatives).

## Per-puzzle validation (generator, then re-run on the shipped bank)
For every one of the 29 new puzzles, status OK with no problems: `compute_next_term` equals `a`; `check_terms_follow_rule` returned no errors; `validate_puzzle(puzzle, level)` returned 0 errors; `lint_hints` returned 0 warnings; `rubric_rating(terms, rule) == d`; `d` in the band (Advanced 13 to 16, Expert 17 to 20); `q == format_question(terms)`; four distinct options in ascending order with `a` exactly once; 4 to 8 terms; no duplicate `terms`; ambiguity scan clean. After insertion, the same checks were re-run against the shipped `BANK` for all 75 puzzles (`BAD_VALIDATE_OR_MATH|0`).

## Full-bank validation (verbatim)
```
VALIDATE_BANK|errors=0
TOTAL|75|BAD_D|0|BAD_Q|0|LINT|0|BAD_VALIDATE_OR_MATH|0
DUP_TERMS_WHOLE_BANK|0
```
`validate_bank()` returned no errors for 75 puzzles (15 per level). Whole-bank lint: 0 warnings. Stored `d` equals `rubric_rating` for 75 of 75. `q` equals `format_question(terms)` for 75 of 75.

## Progression metrics (information for tasks 6.5 and 6.6; not a claim that those tasks pass)
| Level | n | min d | max d | distinct d | max single-d share | mean d | d counts | rule ids |
|---|---|---|---|---|---|---|---|---|
| beginner | 15 | 1 | 4 | 4 | 40.0% | 2.200 | 1:4, 2:6, 3:3, 4:2 | add 9, sub 6 |
| easy | 15 | 5 | 8 | 4 | 33.3% | 6.467 | 5:3, 6:5, 7:4, 8:3 | add 4, sub 3, mul 5, div 3 |
| intermediate | 15 | 9 | 12 | 4 | 33.3% | 10.267 | 9:4, 10:5, 11:4, 12:2 | fibonacci 4, square 4, mul 4, div 3 |
| advanced | 15 | 13 | 16 | 4 | 33.3% | 14.200 | 13:5, 14:4, 15:4, 16:2 | cube 3, mul_add 6, alt_add 6 |
| expert | 15 | 17 | 20 | 4 | 33.3% | 18.533 | 17:3, 18:4, 19:5, 20:3 | growing_add 7, mul_add 4, alt_add 4 |

Mean d rises strictly: 2.200, 6.467, 10.267, 14.200, 18.533. Every level has at least 3 distinct `d` values and no value above 60 percent. Intermediate, Advanced and Expert each use at least 2 rule ids (4, 3, 3). Expert has headroom: values at 17, 18, 19 and 20 all occur.
Round ordering with the production `RoundBuilder.build_round(level, 10, rng)`, seeds 1 to 200 for each level, output read without sorting: 0 ordering violations for all five levels (200 rounds each).

## Full permanent suite
Baseline: exit 0, stderr 0 bytes, 84 s, `Summary: passed 591, failed 0, skipped 5`.
Final: exit 0, stderr 0 bytes, 92 s, `Summary: passed 595, failed 0, skipped 1`.
Changed lines: 4 SKIP lines became PASS: `Property 1 real bank advanced`, `Property 1 real bank expert`, `Property 2 real bank advanced`, `Property 2 real bank expert` (all five levels now have at least `TOTAL_QUESTIONS` puzzles). Remaining SKIP, unchanged and expected: `release checks: not requested (use -- --release)`. No existing test was modified, weakened, removed or skipped.
Two earlier final-run attempts did not complete (one captured only the Godot banner, one hit a file lock because an earlier invocation was still finishing). Their output was discarded and the suite was rerun to completion. The 595/0/1 result above is from that complete run, and the `Summary` line was present.

## Load check
`godot --path . --headless --quit`: exit 0, stderr 0 bytes, stdout only the Godot banner.

## Changes and hygiene
- Changed by this task: `scripts/puzzle_bank.gd` (SHA-256 `AA7132B1DC0820B664D4F1B07E7E6F7B012FD7C43B8B94B973480A774FE1528F`) and this evidence file.
- Diff against the saved original: 1 line removed (`"advanced": [],`) and 31 lines added (the Advanced block of 15 plus its opening and closing lines, and 14 Expert lines). All 46 existing puzzle lines (including the existing Expert puzzle, the two approved Easy hint corrections and the 6.2/6.3 additions) are byte-identical (0 missing). The file-header comment above `BANK` still says "More content is added in later tasks" and was left as is.
- Unchanged, SHA-256 still equal to the expected values: `main.gd` D2587AFC..., `round_builder.gd` 28C60F30..., `project.godot` 8020D23F..., `run_tests.gd` E42BB759...
- Hygiene of `puzzle_bank.gd`: no BOM, no tabs, 0 trailing-whitespace lines, 0 LF-only line endings (all CRLF), 0 non-ASCII characters (as before), 4-space indentation.
- `git status --short` shows only the pre-existing approved changes plus this task's changes; `git diff --cached` is empty (nothing staged, nothing committed). The `%TEMP%\t64` helper folder is outside the project and was deleted.

## Authorship (for the hint review record in task 6.7)
All 29 puzzles: `hint` author Kiro AI; `hint_sw` author Kiro AI; reviewer not assigned; `review_status` not_reviewed. `hint_sw` is pending native-speaker review and `hint` needs independent English review. No review has taken place, no reviewer is named and `docs/hint-review.md` was not created.

| Level | Indexes | hint author | hint_sw author | reviewer | review_status |
|---|---|---|---|---|---|
| advanced | 0 to 14 | Kiro AI | Kiro AI | not assigned | not_reviewed |
| expert | 1 to 14 | Kiro AI | Kiro AI | not assigned | not_reviewed |

Hint wording follows the existing per-rule patterns (for example "Multiply by 2, then add 5." and "Zidisha kwa 2, kisha ongeza 5."), with modest variation. Each hint shows every rule parameter the lint requires as a standalone number and none contains the answer.

## Kiswahili phrases to flag for the native-speaker reviewer
- `namba za mchemraba` (cube numbers): confident `mchemraba` means cube, less sure it is the natural phrase for "cube numbers" in schools (alternatives: `kipeo cha tatu`).
- `namba mara namba mara namba` and `namba nzima inayozidishwa mara tatu` (cube explanation).
- `kupokezana` and `kwa zamu` (taking turns), `hubadilishana kati ya X na Y` (switches between), `kuanzia na X` (starting with).
- `Pengo kati ya namba` (the gap between numbers) in an Expert growing_add hint.
- `hupanda kwa` (goes up by), `Hatua hupanda kwa 9, kisha kwa 5, tena na tena`.
- `Namba mbili tofauti huongezwa kwa zamu` and `Mambo mawili hutokea kila mara`.
- `Kiasi kinachoongezwa huanza na 2, kisha huongezeka kwa 2 kila mara` (reuses the existing `Kiasi kinachoongezwa huongezeka kwa` vocabulary).

## Remaining work
Tasks 6.5 (validate and calibrate the whole bank, one permitted rubric adjustment), 6.6 (shipped-bank example tests), 6.7 (`docs/hint-review.md`), 6.8 (release-mode checks), gate 2, the independent English hint review, the native-speaker Kiswahili review and the human difficulty review are all not started.

## Limitations
- Automated checks prove the math, the schema, the rubric agreement, lint cleanliness and the absence of a competing rule in the rule table. They do not prove that a hint is accurate or natural, that the distractors are good, or that the ratings match how hard real learners find each puzzle. Those need the human reviews above.
- Two cube puzzles (index 1 and 2 of Advanced) and the larger cubes (up to 1728) are large for some players; the human difficulty review should look at them.
- No device, emulator or UI play-through was done, because this task is content only.
