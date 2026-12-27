# Task 6.3 evidence

## Objective and spec references
Add exactly 13 new Intermediate puzzles to the shipped `BANK` in `scripts/puzzle_bank.gd`, each with `q` (built by `format_question`), `terms`, `a`, `o`, `hint`, `hint_sw`, `d` (equal to `rubric_rating`) and `rule`. Requirements 2.1, 2.5, 2.8, 3.1, 3.7. Tasks 6.4 and later, 9.1 and all UI work were not started. Gate 2 is not passed. `tasks.md` checkboxes were not touched.

Godot: `Godot_v4.8-stable_win64_console.exe` (v4.8.stable.official.6b1d9928d), run from the project root, foreground, stdout and stderr in separate files. No godot process was running before or after.

## Baseline (before editing)
- `git status --short`: M tasks.md, tasks.meta.json, scripts/main.gd, scripts/puzzle_bank.gd, tests/run_tests.gd; ?? tests/logs/task-6.2, 8.1, 8.2, 8.3 evidence files.
- SHA-256 matched all five expected values (main.gd D2587AFC..., puzzle_bank.gd 5FD922C3..., round_builder.gd 28C60F30..., project.godot 8020D23F..., run_tests.gd E42BB759...).
- Counts: Beginner 15, Easy 15, Intermediate 2, Advanced 0, Expert 1 (33).
- Full suite: exit 0, stderr empty, 95 s, `Summary: passed 589, failed 0, skipped 7`.

## Final bank counts
Beginner 15, Easy 15, Intermediate 15, Advanced 0, Expert 1 (46). Exactly 13 puzzles were added, all in `intermediate`.

## Method
A generator/checker script in `%TEMP%\t63` (outside the project, deleted afterwards) held each puzzle's `terms`, `rule`, `o`, hints. It:
- computed `a` by hand (independent arithmetic) and compared with `compute_next_term`; used `format_question` for `q` and `rubric_rating` for `d`;
- ran `check_terms_follow_rule`, `validate_puzzle(puzzle, "intermediate")`, `lint_hints`, required `o` sorted ascending (existing file style), `a` once in `o`, `d` in 9 to 12, no duplicate `terms` against the whole bank;
- ran an ambiguity scan over every rule id and the whole allowed parameter range: add, sub, mul, div with n 1..1000; square, cube, fibonacci; growing_add (first and delta solved from the first three terms, range 1..1000); mul_add (m 2..1000, n solved from the first two terms, range 1..1000); alt_add (x and y solved from the first three terms, range 1..1000). Any rule that fits the terms but gives a different next term, or whose next term is invalid, would be flagged. None was flagged;
- emitted the dictionary literals, inserted by script after the last Intermediate entry (8-space indent, CRLF, UTF-8 no BOM).

Note on the scan: the three `square` puzzles also fit a `growing_add` rule (squares have linearly growing differences). That rule gives the same next term as `square`, so the answer is not ambiguous. Fibonacci, mul and div puzzles fit only their own rule.

## Inventory (indexes are positions in `BANK["intermediate"]`)
| Index | Rule | terms | a | d | n terms |
|---|---|---|---|---|---|
| 2 | mul n=4 | 3, 12, 48, 192 | 768 | 11 | 4 |
| 3 | mul n=5 | 1, 5, 25, 125, 625 | 3125 | 10 | 5 |
| 4 | mul n=6 | 2, 12, 72, 432 | 2592 | 12 | 4 |
| 5 | mul n=4 | 1, 4, 16, 64 | 256 | 10 | 4 |
| 6 | div n=4 | 2048, 512, 128, 32 | 8 | 11 | 4 |
| 7 | div n=5 | 1250, 250, 50, 10 | 2 | 11 | 4 |
| 8 | div n=6 | 2592, 432, 72, 12 | 2 | 12 | 4 |
| 9 | square | 4, 9, 16, 25, 36 | 49 | 9 | 5 |
| 10 | square | 25, 36, 49, 64 | 81 | 10 | 4 |
| 11 | square | 81, 100, 121, 144 | 169 | 11 | 4 |
| 12 | fibonacci | 2, 3, 5, 8, 13 | 21 | 9 | 5 |
| 13 | fibonacci | 3, 4, 7, 11, 18, 29 | 47 | 9 | 6 |
| 14 | fibonacci | 6, 7, 13, 20 | 33 | 10 | 4 |

Indexes 0 and 1 are the existing fibonacci (d 9) and square (d 10) puzzles.

## Per-puzzle validation (against the shipped BANK, production functions)
For all 46 puzzles in the bank (13 new, 33 existing): `compute_next_term` equals `a`; `check_terms_follow_rule` returned no errors; `validate_puzzle(puzzle, level)` returned 0 errors; `rubric_rating(terms, rule) == d`; `q == format_question(terms)`; `a` appears exactly once in `o`, `o` has four items; exactly 8 keys, `a` and `d` ints; `lint_hints` 0 warnings. Result `BADROWS|0`. Each of the 13 new rows printed OK. Every new `d` is in the Intermediate band 9 to 12.

## Full-bank validation
`validate_bank()` returned exactly these 2 errors (nothing else, no DUPLICATE_TERMS, no Intermediate error):
```
advanced[-1] bank TOO_FEW_PUZZLES: Level 'advanced' has 0 puzzles, needs 15.
expert[-1] bank TOO_FEW_PUZZLES: Level 'expert' has 1 puzzles, needs 15.
```
Hint lint over the whole bank: `LINT_TOTAL|0` (0 warnings).
Intermediate spread (informational; the shipped-bank progression tests are task 6.6): d=9 x4, d=10 x5, d=11 x4, d=12 x2. 4 distinct values, largest share 33% (5 of 15). Rule ids: fibonacci 4, square 4, mul 4, div 3 (4 distinct). Every stored `d` in the whole bank equals `rubric_rating`.

## Full permanent suite (after the change)
Exit 0, stderr empty (0 bytes), 108 s. `Summary: passed 591, failed 0, skipped 5`.
Compared with the baseline (589 / 0 / 7): +2 PASS, -2 SKIP, 0 FAIL. Changed lines only:
- SKIP became PASS: `Property 1 real bank intermediate` and `Property 2 real bank intermediate` (the level now has 15 puzzles, at least `TOTAL_QUESTIONS`). The count is 591, not 593, because each level has two real-bank tests (Properties 1 and 2), so only two skips could convert.
- Still SKIP: Property 1 and 2 real bank for advanced and expert (4 lines), and "release checks: not requested".
No existing test was modified, weakened, removed or skipped. No test was added (not required for 6.3).

## Project load
`godot --path . --headless --quit`: exit 0, stderr empty, stdout only the version banner, no script errors.

## Files and hashes
Changed: `scripts/puzzle_bank.gd` only, plus this evidence file (new).
- puzzle_bank.gd: before 5FD922C343DBD6EEACF23F681E848C905B72490894ADDF720FD078C04740AC53, after 36655C0AA8A622CDECB73D99233987E9494229CD4C09C00DC3897FCDD5CA0C1F.
- Unchanged, matching the expected hashes: main.gd D2587AFC..., round_builder.gd 28C60F30..., project.godot 8020D23F..., run_tests.gd E42BB759... (full values compared).
- Diff against a saved copy of the original file: 592 lines became 605. Removing the 13 inserted lines (lines 99 to 111, all inside `BANK`) gives a file identical to the original, so the 33 existing puzzles are byte-identical, including the two approved Easy hint corrections and the 23 puzzles of task 6.2. (`git diff` against HEAD also shows the earlier uncommitted 6.2 content, so the saved copy was used.)
- Format: UTF-8, no BOM, 605 CRLF, 0 bare LF, 0 tabs, 0 trailing whitespace, 0 non-ASCII characters.
- Nothing staged or committed. `git status --short` is the baseline set plus this evidence file (untracked). No `.uid` change. Temp folder `%TEMP%\t63` is outside the project and is deleted after this file. No godot process left.

## Authorship note for task 6.7 (hint review record)
Every `hint` and `hint_sw` below was written by Kiro (AI assistant) in task 6.3. Reviewer: not assigned. `review_status`: not_reviewed. Every `hint_sw` is pending native-speaker Kiswahili review. No review has taken place.

| Index | Rule | hint (author Kiro) | hint_sw (author Kiro) |
|---|---|---|---|
| 2 | mul 4 | Multiply by 4 each time. | Zidisha kwa 4 kila mara. |
| 3 | mul 5 | Each number is 5 times the one before. | Kila namba ni mara 5 ya namba iliyotangulia. |
| 4 | mul 6 | Multiply by 6 each time. | Zidisha kwa 6 kila mara. |
| 5 | mul 4 | Each number is 4 times the one before. | Kila namba ni mara 4 ya namba iliyotangulia. |
| 6 | div 4 | Divide by 4 each time. | Gawanya kwa 4 kila mara. |
| 7 | div 5 | Divide by 5 each time. | Gawanya kwa 5 kila mara. |
| 8 | div 6 | Each number is the one before divided by 6. | Kila namba ni namba iliyotangulia ikigawanywa kwa 6. |
| 9 | square | These are square numbers. | Hizi ni namba za mraba. |
| 10 | square | Each number is a whole number multiplied by itself. | Kila namba ni namba nzima iliyozidishwa kwa yenyewe. |
| 11 | square | Look for square numbers: a number times itself. | Tafuta namba za mraba: namba mara yenyewe. |
| 12 | fibonacci | Add the previous two numbers. | Jumlisha namba mbili zilizotangulia. |
| 13 | fibonacci | Each number is the sum of the two numbers before it. | Kila namba ni jumla ya namba mbili zilizo kabla yake. |
| 14 | fibonacci | Add the last two numbers to get the next one. | Jumlisha namba mbili za mwisho ili kupata inayofuata. |

Indexes 9 and 12 reuse the wording of the existing approved square and fibonacci hints. Square and fibonacci have no rule parameter, so lint requires no standalone number for them. For div, the answer (8, 2, 2) differs from `n` (4, 5, 6), so the hint can show `n` without stating the answer.

## Flagged Kiswahili phrases (for the native-speaker review)
- "Kila namba ni mara N ya namba iliyotangulia." (indexes 3 and 5): "mara N ya" for "N times" is fairly sure, not certain. Fallback: "Zidisha kwa N kila mara."
- "Kila namba ni namba iliyotangulia ikigawanywa kwa 6." (index 8): grammar of "ikigawanywa" is fairly sure, not certain. Fallback: "Gawanya kwa 6 kila mara."
- "Kila namba ni namba nzima iliyozidishwa kwa yenyewe." (index 10): "iliyozidishwa kwa yenyewe" is the least certain phrase. Fallback: "Hizi ni namba za mraba."
- "Tafuta namba za mraba: namba mara yenyewe." (index 11): terse; fallback as above.
- "Kila namba ni jumla ya namba mbili zilizo kabla yake." (index 13) and "Jumlisha namba mbili za mwisho ili kupata inayofuata." (index 14): fairly sure, not certain.
- "Zidisha kwa N kila mara.", "Gawanya kwa N kila mara.", "Hizi ni namba za mraba." and "Jumlisha namba mbili zilizotangulia." reuse existing wording.

## Remaining incomplete levels
Advanced 0 of 15 and Expert 1 of 15 (task 6.4). `validate_bank()` still reports TOO_FEW_PUZZLES for both.

## Limitations
- `d` equals the rubric by construction. It is not evidence that the rating matches how hard learners find a puzzle. The human difficulty review (task 15.2) is still required. Intermediate has no d=12 puzzle above 2 of 15 and uses only sizes up to 2592, so the top of the band is thin.
- Automated checks (validators, lint, ambiguity scan) are not human assessment. No hint has been reviewed by a person. English hints need an independent reviewer. Kiswahili hints need a native speaker.
- The shipped-bank progression tests (6.6) and gate 2 were not run or written. The game was not played or viewed (no UI change). Touch, layout, device and Android checks: not run.
