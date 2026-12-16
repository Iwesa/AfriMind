# Task 6.1 evidence

Assumption: this location (tests/logs/) is not designated by any steering or spec file.
Godot: C:\Users\Admin\Downloads\Compressed\godot\godot.exe (v4.8.stable). Each command ran via Start-Process -PassThru -NoNewWindow with redirected stdout/stderr, 120 s timeout. No godot process remained afterwards.

Change: scripts/puzzle_bank.gd, BANK constant only (10 puzzles, original order within each level). Pre-edit backup: %TEMP%\t61\puzzle_bank.gd.bak (outside the project).

## (a) godot.exe --path c:\Development\AfriMind --headless --quit
exit code: 0
stdout:
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org

stderr: (empty)

## (b) godot.exe --path c:\Development\AfriMind --headless --script res://tests/run_tests.gd
exit code: 0
stdout:
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org

AfriMind tests. seed=20261216 iterations=100 release=false
PASS runner loads PuzzleBank and RoundBuilder
SKIP Property 1 real bank beginner: bank has 5 puzzles, needs TOTAL_QUESTIONS (task 6)
SKIP Property 1 real bank easy: bank has 2 puzzles, needs TOTAL_QUESTIONS (task 6)
SKIP Property 1 real bank intermediate: bank has 2 puzzles, needs TOTAL_QUESTIONS (task 6)
SKIP Property 1 real bank advanced: bank has 0 puzzles, needs TOTAL_QUESTIONS (task 6)
SKIP Property 1 real bank expert: bank has 1 puzzles, needs TOTAL_QUESTIONS (task 6)
PASS Property 1 synthetic pool beginner
PASS Property 1 synthetic pool easy
PASS Property 1 synthetic pool intermediate
PASS Property 1 synthetic pool advanced
PASS Property 1 synthetic pool expert
SKIP release checks: not requested (use -- --release)
Summary: passed 6, failed 0, skipped 6
stderr: (empty)
Counts: PASS 6, FAIL 0, SKIP 6. All five Property 1 real-bank checks SKIP (no level has 10 puzzles), as expected.

## (c) Scratch script (outside project, deleted afterwards): godot.exe --path c:\Development\AfriMind --headless --script <temp>\scratch.gd
exit code: 0
stdout:
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org

ROW|beginner|0|2, 4, 6, 8, ?|d=2|rubric=2|q_ok=true|a_in_o=1|orig_match=true|errors=[]|warnings=none
ROW|beginner|1|5, 10, 15, 20, ?|d=2|rubric=2|q_ok=true|a_in_o=1|orig_match=true|errors=[]|warnings=none
ROW|beginner|2|100, 90, 80, 70, ?|d=4|rubric=4|q_ok=true|a_in_o=1|orig_match=true|errors=[]|warnings=none
ROW|beginner|3|2, 5, 8, 11, ?|d=2|rubric=2|q_ok=true|a_in_o=1|orig_match=true|errors=[]|warnings=none
ROW|beginner|4|7, 14, 21, 28, ?|d=3|rubric=3|q_ok=true|a_in_o=1|orig_match=true|errors=[]|warnings=none
ROW|easy|0|3, 6, 12, 24, ?|d=6|rubric=6|q_ok=true|a_in_o=1|orig_match=true|errors=[]|warnings=["HINT_MISSING_PARAM:hint:The hint does not show the rule parameter n = 2.", "HINT_MISSING_PARAM:hint_sw:The hint_sw does not show the rule parameter n = 2."]
ROW|easy|1|64, 32, 16, 8, ?|d=6|rubric=6|q_ok=true|a_in_o=1|orig_match=true|errors=[]|warnings=none
ROW|intermediate|0|1, 1, 2, 3, 5, ?|d=9|rubric=9|q_ok=true|a_in_o=1|orig_match=true|errors=[]|warnings=none
ROW|intermediate|1|1, 4, 9, 16, ?|d=10|rubric=10|q_ok=true|a_in_o=1|orig_match=true|errors=[]|warnings=none
ROW|expert|0|2, 3, 5, 8, 12, ?|d=17|rubric=17|q_ok=true|a_in_o=1|orig_match=true|errors=[]|warnings=none
COUNTS|{ "beginner": 5, "easy": 2, "intermediate": 2, "advanced": 0, "expert": 1 }
BANK_ERRORS|{ "TOO_FEW_PUZZLES": 5 }
stderr: (empty)

Note: a first attempt at (c) failed because the scratch file was written empty (tooling issue). It was rewritten and rerun. The result above is the rerun.

### Per-puzzle results
All ten: validate_puzzle errors = none; rubric_rating == d (2,2,4,2,3 / 6,6 / 9,10 / 17); q == format_question(terms); answer appears once in o; q/a/o/hint/hint_sw match main.gd's puzzles literal text.
Level counts: beginner 5, easy 2, intermediate 2, advanced 0, expert 1.
validate_bank(): TOO_FEW_PUZZLES x5, nothing else.

### Lint findings (pre-existing hint text, NOT edited)
- easy[0] "3, 6, 12, 24, ?" (rule mul n=2), hint "Double the previous number.": HINT_MISSING_PARAM (hint does not show n = 2)
- easy[0] hint_sw "Zidisha namba iliyotangulia mara mbili.": HINT_MISSING_PARAM (hint_sw does not show n = 2)
No HINT_CONTAINS_ANSWER warnings. Needs user decision (rewording requires approval); to be recorded in task 6.7.