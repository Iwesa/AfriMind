# Task 5.9 evidence: Property 8, result message depends only on score
Spec: `.kiro/specs/number-challenge-difficulty-system/design.md`, Property 8. Validates Requirements 6.7.
Wording: "For any score from 0 to `TOTAL_QUESTIONS`, `result_message_key` returns the same key regardless of the level, and the key is `excellent` for scores of 8 or more, `good` for 5 to 7, and `try_again` below 5."
Requirement 6.7: the Results_Screen shows the existing score-based message, using the same score thresholds at every Difficulty_Level.
## Change
- `tests/run_tests.gd` only: added `_p8_expected_key`, `test_property_8_result_message`, and its registration after Property 7.
- No production code changed (`git diff -- scripts` is empty at the end).
- Expected keys come from literals in the test (8, 5, `excellent`, `good`, `try_again`), not from `RoundBuilder`. One check also reads `RoundBuilder.EXCELLENT_THRESHOLD` and `GOOD_THRESHOLD` and compares them with 8 and 5.
- `result_message_key(score)` takes no level, so level independence is covered by calling it once for each of the five levels plus `""` and `"bogus"` with the same scores and comparing with the expected key.
- Scores: every value 0 to TOTAL_QUESTIONS (10), plus -2147483648, -1000000, -100, -1, 11, 12, 100, 1000000, 2147483647. Fixed boundary table: 0, 4 try_again; 5, 6, 7 good; 8, 9, 10 excellent.
- Also checked: result is a String, two calls agree, a call between two calls with other scores does not change the result (100 random runs), all three keys occur in the generated data.
- Not tested here: that `_show_results` passes the score and shows the matching text (task 10.2, manual regression).
- Property 7 blank lines: not changed. The file uses two blank lines between top-level functions everywhere, and Property 7 follows that. There is no inconsistency to fix.
## Commands
Godot: `C:\Users\ProH\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe`
```text
godot --path . --headless --script res://tests/run_tests.gd
godot --path . --headless --quit
```
Each run used `Start-Process -NoNewWindow -Wait -PassThru` with stdout and stderr redirected to separate files outside the project.
## Results
- Test runner: exit code 0, stderr empty (0 bytes). `Summary: passed 84, failed 0, skipped 11`. Counted lines: 84 PASS, 0 FAIL, 11 SKIP.
- Property 8: 7 PASS checks (140 calls over 7 levels and 20 scores, plus boundaries and 100 order runs).
- Skips (not passes): 10 existing Property 1 and 2 real-bank checks (bank has fewer than TOTAL_QUESTIONS puzzles per level) and the release-checks placeholder.
- Project load (`--quit`): exit code 0, stderr empty, stdout only the engine banner.
- Properties 1 to 7 still pass: 77 PASS before, 84 after, +7 from Property 8.
## Fault injection on `RoundBuilder.result_message_key` (and its constants)
Each mutation was written to `scripts/round_builder.gd`, checked as applied (text differed from the original), the runner was run, and the original bytes were restored. 22 mutations, all applied, all killed (exit code 1, only Property 8 checks failed, no other FAIL lines).
| Mutation | Property 8 FAIL lines |
|---|---|
| M01 EXCELLENT_THRESHOLD 8 to 9 | 5 |
| M02 EXCELLENT_THRESHOLD 8 to 7 | 5 |
| M03 GOOD_THRESHOLD 5 to 6 | 5 |
| M04 GOOD_THRESHOLD 5 to 4 | 5 |
| M05 excellent `>=` to `>` | 4 |
| M06 good `>=` to `>` | 4 |
| M07 literal 9 in function (constant left at 8) | 4 |
| M08 literal 4 in function (constant left at 5) | 4 |
| M09 keys excellent and good swapped | 5 |
| M10 key typo `excelent` | 5 |
| M11 key typo `try again` | 5 |
| M12 wrong key name `great` | 4 |
| M13 score + 1 before comparing | 4 |
| M14 score - 1 before comparing | 4 |
| M15 negative score returns good | 3 |
| M16 score above 10 returns good | 3 |
| M17 score 0 returns empty string | 4 |
| M18 non-deterministic (`randi() % 4 == 0` returns good) | 5 |
| M19 depends on earlier call (static last score) | 1 |
| M20 depends on call count (static counter, every 50th call) | 2 |
| M21 depends on level (static level variable, expert and score 8) | 4 |
| M22 excellent threshold scaled to 10 | 4 |
Notes:
- M13 to M21 were first run with a PowerShell array-precedence error in my mutation script. M13 and M14 then produced a parse error, and M15 to M21 applied different, unintended edits. Those results were discarded. All nine were rerun with the correct edits (results above) and each was applied and killed.
- `result_message_key` has no level parameter, so M21 uses a static variable standing in for a level. A level argument cannot be passed to the real function.
- M19 is killed by one check only (the order and repeat check). M20 is killed by the main check and the order check. The 11 skips were identical before and after every mutation.
## Review
- `git diff -- scripts`: empty.
- `tests/run_tests.gd`: no removed lines, additions only (one registration line and the Property 8 block before `_run_release_checks`). CRLF only, no tabs, no trailing whitespace, four-space indentation, UTF-8 without BOM.
- Temp files (mutation scripts, outputs) are in `%TEMP%\afri59`, not in the project.
- Nothing staged or committed. `tasks.md` checkboxes not touched by this task.
