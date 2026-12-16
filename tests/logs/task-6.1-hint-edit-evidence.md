# Task 6.1 follow-up: reworded hints for easy[0] (evidence)

- Date: 16 December 2026.
- Approval: the user explicitly approved rewording these two pre-existing hints.
- Godot: `C:\Users\Admin\Downloads\Compressed\godot\godot.exe` (Godot Engine v4.8.stable.official.6b1d9928d).
- Process handling: `Start-Process -PassThru -NoNewWindow`, stdout and stderr redirected to files, `$h = $pr.Handle` read before `WaitForExit(120000)`. No run timed out. No godot process remained after the runs (`Get-Process godot` count 0).

## Change

File: `scripts/puzzle_bank.gd`, line 70 (puzzle easy[0], terms [3, 6, 12, 24], rule `mul`, n=2).

| Field | Before | After |
|---|---|---|
| `hint` | `Double the previous number.` | `Multiply by 2 each time.` |
| `hint_sw` | `Zidisha namba iliyotangulia mara mbili.` | `Zidisha kwa 2 kila mara.` |

Reason: `lint_hints` reported `HINT_MISSING_PARAM` for both fields because the number 2 did not appear.

Method: a backup was copied outside the project, then one in-place string replacement was made (the match was asserted to occur exactly once). The file was written back as UTF-8 without BOM.

Diff against the backup (line comparison):

```text
<=         {"q": "3, 6, 12, 24, ?", "terms": [3, 6, 12, 24], "a": 48, "o": [36, 42, 48, 54], "hint": "Double the previous number.", "hint_sw": "Zidisha namba iliyotangulia mara mbili.", "d": 6, "rule": {"id": "mul", "n": 2}},
=>         {"q": "3, 6, 12, 24, ?", "terms": [3, 6, 12, 24], "a": 48, "o": [36, 42, 48, 54], "hint": "Multiply by 2 each time.", "hint_sw": "Zidisha kwa 2 kila mara.", "d": 6, "rule": {"id": "mul", "n": 2}},
```

- Only that line differs. Length change: -18 characters. Tabs added: 0. CR characters added: 0 (file stays LF, no BOM).

## Lint, validation and rubric check (temporary scratch script)

A temporary script outside the project (`C:\Development\afrimind_scratch_tmp\scratch.gd`, deleted afterwards) loaded `res://scripts/puzzle_bank.gd` and, for every puzzle in `BANK`, wrote `lint_hints`, `validate_puzzle(puzzle, level)`, `d`, `rubric_rating(terms, rule)` and `q == format_question(terms)` to a file through `FileAccess`.

Command: `godot.exe --path c:\Development\AfriMind --headless --script C:/Development/afrimind_scratch_tmp/scratch.gd`

- Exit code: 0. stdout: version banner only. stderr: empty.

After the edit:

```text
beginner terms=[2, 4, 6, 8] warns=0 [] errors=0 d=2 rubric=2 q_ok=true
beginner terms=[5, 10, 15, 20] warns=0 [] errors=0 d=2 rubric=2 q_ok=true
beginner terms=[100, 90, 80, 70] warns=0 [] errors=0 d=4 rubric=4 q_ok=true
beginner terms=[2, 5, 8, 11] warns=0 [] errors=0 d=2 rubric=2 q_ok=true
beginner terms=[7, 14, 21, 28] warns=0 [] errors=0 d=3 rubric=3 q_ok=true
easy terms=[3, 6, 12, 24] warns=0 [] errors=0 d=6 rubric=6 q_ok=true
easy terms=[64, 32, 16, 8] warns=0 [] errors=0 d=6 rubric=6 q_ok=true
intermediate terms=[1, 1, 2, 3, 5] warns=0 [] errors=0 d=9 rubric=9 q_ok=true
intermediate terms=[1, 4, 9, 16] warns=0 [] errors=0 d=10 rubric=10 q_ok=true
expert terms=[2, 3, 5, 8, 12] warns=0 [] errors=0 d=17 rubric=17 q_ok=true
PUZZLES=10 TOTAL_WARNINGS=0 TOTAL_ERRORS=0 ALL_Q_OK=true
```

Control run on the backup (pre-edit copy loaded by absolute path from the same scratch folder; exit code 0, stderr empty). It differs only for easy[0]:

```text
easy terms=[3, 6, 12, 24] warns=2 [{ "code": "HINT_MISSING_PARAM", ..., "field": "hint", "message": "The hint does not show the rule parameter n = 2." }, { "code": "HINT_MISSING_PARAM", ..., "field": "hint_sw", "message": "The hint_sw does not show the rule parameter n = 2." }] errors=0 d=6 rubric=6 q_ok=true
PUZZLES=10 TOTAL_WARNINGS=2 TOTAL_ERRORS=0 ALL_Q_OK=true
```

Result: the two `HINT_MISSING_PARAM` warnings are gone. Total lint warnings are 0 across the ten puzzles, validate errors are 0, `d == rubric_rating` for all ten, and `q == format_question(terms)` for all ten.

## Test suite

Command: `godot.exe --path c:\Development\AfriMind --headless --script res://tests/run_tests.gd`

- Exit code: 0. stderr: empty.
- stdout:

```text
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
```

## Load check

Command: `godot.exe --path c:\Development\AfriMind --headless --quit`

- Exit code: 0. stderr: empty (0 bytes).
- stdout: `Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org`

## Not run

- The game was not played in a window, so the reworded hints were not checked on screen in either language. Runtime still uses the old `puzzles` array in `main.gd`, which was not changed.
- The Kiswahili wording `Zidisha kwa 2 kila mara.` has not been reviewed by a native speaker (task 6.7 starts it as `not_reviewed`).
