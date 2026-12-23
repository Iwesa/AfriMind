# Task 5.14 evidence: Property 13, rubric rating stays within bounds

Validates: Requirements 2.8, 2.10 (and 2.13: add/sub tier conditions read `rule.n` and `max_term`, never `terms.size()`).

## Property 13 wording (design.md lines 541-545)

"For any rule id in the rule table, parameters inside their allowed range and well-formed terms, `rubric_rating(terms, rule)` is an integer from 1 to 20, equals the tier base plus a modifier total of 0 to 3, and lies inside the band of the tier base. For malformed terms, a rule id that is not in the table, or a rule whose parameters are missing, extra, non-integer or out of range, it returns -1."

## What was added (tests/run_tests.gd only)

`test_property_13_rubric_bounds()` registered after `test_whitespace_hint_handling()`, plus `_p13_*` helpers and `P13_*` constants placed before `_run_release_checks()`. It reuses `P3_RULE_IDS` and `P3_PARAM_MINIMUMS`. The reference rubric (`_p13_ref_tier`, `_p13_ref_modifier_total`) is test-local, written from the design's constants table. It does not call production and does not read `RUBRIC_*` constants. Seed is `TEST_SEED + 13`.

Checks (21 new PASS lines):

- 10 checks, one per rule id, 200 random valid cases each: rating is an int 1..20, equals tier base + modifiers, modifier total 0..3, inside the band of the tier base, repeat call equal, arguments unchanged (`var_to_str` before and after). Parameters are biased to minimum, 5, 6, 9, 10, 11 and `MAX_PARAM`. Largest term is biased to 0, 99, 100, 101, 499, 500, 501 and 1000000, with random signs.
- 17 hand-computed ratings (literal expected values, no reference code), including negative terms, 4 and 8 terms, the highest rating 20 and the lowest rating 1.
- 175 tier-boundary cases (35 rules/conditions x 4 to 8 terms): literal tier base for add/sub `n` 10/11 and `max_term` 500/501, mul/div `n` 2/3/4, square, fibonacci, cube, mul_add m/n (2/9, 2/10, 3/1), alt_add x/y (9/9, 10/1, 1/10, 9/10, 10/9) and growing_add. Each also confirms the reference equals the literal.
- 770 add/sub grid cases (add and sub x 11 values of `rule.n` including 4 to 8 x 7 values of `max_term` x term counts 4 to 8) with `rule.n` and `max_term` fixed: tier base unchanged at every term count. 154 further checks that ratings for 5, 6, 7 and 8 terms are equal and 4 terms score exactly 1 more.
- -1 checks, one per family: malformed terms (55 cases: 0, 1, 2, 3, 9, 10, 16 items; float, string, bool, null, array, dictionary items; +-1000001; +-int64 limits), unknown rule id (15 cases: `{}`, empty, case/space variants, missing id key, non-String ids), missing parameter (10), extra parameter (280), non-integer parameter (90), out-of-range parameter (70). Each also confirms arguments unchanged.
- Seeded repeatability of the generators and ratings (50 cases).

The function signature takes `terms: Array` and `rule: Dictionary`, so a non-Array `terms` or non-Dictionary `rule` cannot be passed. Those cases are not tested, and the Spec does not require them.

## Commands (PowerShell, foreground, from the project root)

Godot: `C:\Users\ProH\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe`

```
Start-Process -FilePath <godot> -ArgumentList '--path','.','--headless','--script','res://tests/run_tests.gd' -NoNewWindow -Wait -PassThru -RedirectStandardOutput out.txt -RedirectStandardError err.txt
Start-Process -FilePath <godot> -ArgumentList '--path','.','--headless','--quit' -NoNewWindow -Wait -PassThru -RedirectStandardOutput out.txt -RedirectStandardError err.txt
```

## Results

| Run | Exit | PASS | FAIL | SKIP | stderr | Time |
|---|---|---|---|---|---|---|
| Baseline before the change | 0 | 325 | 0 | 11 | empty | 65.7 s |
| Mid-work run after adding the test | 0 | 346 | 0 | 11 | empty | 68.8 s |
| Final run | 0 | 346 | 0 | 11 | empty | 74.8 s |
| `--headless --quit` | 0 | n/a | n/a | n/a | empty | about 1 s |

Baseline matched the expected 325 / 0 / 11. The difference is +21 PASS from Property 13. The Property 13 test itself runs in about 0.4 s (printed as `Property 13 elapsed`).

The 11 SKIPs are not passes: 10 are "real bank has fewer than TOTAL_QUESTIONS puzzles (task 6)" for Properties 1 and 2, and 1 is "release checks not requested".

## Mutation checks

Script: `%TEMP%\mut514\mutate.ps1`, run with `powershell -NoProfile -File`. It builds a small runner in `%TEMP%\mut514\p13_runner.gd` that holds only the Property 13 test, copied from `tests/run_tests.gd` (the unmutated runner gave 21 PASS, 0 FAIL, exit 0). Each of 82 mutations replaced one exact string in `scripts/puzzle_bank.gd`. The script checked the pattern matched exactly once and that the file hash changed. It ran the runner in the foreground, then restored the original bytes and compared the hash after every mutation. A final `finally` step restored again.

Baseline hash of `scripts/puzzle_bank.gd`: `D2972D059FC3931A1B74030121B57034330E764C0E8C8B4D1C59104A3317CE0D`. All 82 mutations were applied, and the hash matched after each restore and at the end.

Result: 81 killed, 1 survived.

Killed groups (all with at least one FAIL, exit 1):

- Tier bases (each constant changed; BEGINNER to 2 and to 0, EASY to 6 and 4, INTERMEDIATE to 10, ADVANCED to 14, EXPERT to 18 and 16): 8 mutations.
- Tier routing (`sub` dropped, `div` dropped, wrong tier returned by the add/sub Easy branch, mul/div small branch, square/fibonacci, cube, growing_add, mul_add Expert branch, alt_add Expert branch): 9.
- Modifiers (Size, Parameter and Length each removed and each counting 2; Length `>=`, constant 5, constant 3, `<= 5`; a fourth modifier with no cap; max_param by sum and by min; max_term ignoring sign and using the first term only): 15.
- Constant thresholds off by one in both directions (`ADD_SUB_MAX_STEP`, `ADD_SUB_MAX_TERM`, `MUL_DIV_SPLIT`, `MUL_ADD_ADVANCED_M`, `MUL_ADD_ADVANCED_MAX_N`, `ALT_ADD_ADVANCED_MAX`, `SIZE_MIN_TERM`, `PARAM_MIN`): 16.
- Operator boundaries (`<=` to `<`, `>=` to `>`, `and` to `or`, a condition ignored, `m ==` to `>=`): 16 killed, 1 survived (below).
- Add/sub tier read from `terms.size()` (as the step, as `max_term`, added to the step, `max_term` raised when 4 terms): 4.
- -1 paths (malformed terms returning 0 and removed; rule structure returning 0 and removed; unknown-id-only check; missing/unknown only; extra, non-integer and out-of-range parameters each not rejected): 9.
- Result out of range or band (`+ 4`, 20 becomes 21, 1 becomes 0, tier base minus 1 with no modifiers): 4.

Mutations #71, #73, #74, #75 and #77 also printed script errors (for example `int()` on a bad value) and were killed by FAIL lines as well.

Survivor:

- #56 `mul_add`: `int(rule["m"]) == RUBRIC_MUL_ADD_ADVANCED_M` changed to `<=`. This is an equivalent mutant. The rule table gives `m` a minimum of 2, and any rule with `m` below 2 returns -1 before the tier is read, so `m <= 2` and `m == 2` accept the same inputs. The `>=` variant (#55) was killed.

Not covered by a mutation: none known beyond the above. The mutation names for #80 and #82 describe the actual edit: #80 returns 21 when the rating is 20, #82 subtracts 1 when the rating equals a bare tier base.

## Review

- `git diff --stat -- scripts project.godot` shows only the approved `scripts/puzzle_bank.gd` change (3 insertions, 2 deletions). `project.godot` is unchanged. Hash of `scripts/puzzle_bank.gd` equals the baseline.
- Files changed by this task: `tests/run_tests.gd` (about 390 lines added, plus one registration line) and this evidence file. No production code, constants, puzzle content, hints or Spec files were changed by this task.
- `tests/run_tests.gd`: no BOM, CRLF only (3951 CRLF, 0 bare LF), 0 tab characters, 0 trailing-whitespace lines, ASCII only, two blank lines between top-level functions.
- No Godot process was running before or after. Temp files live only under `%TEMP%` (`mut514\`, `b_out.txt`, `r1_out.txt`, `f_out.txt`, `q_out.txt` and their `err` files).
- Spec and implementation agree on the rubric. No ambiguity was found. One note: `rubric_rating` does not check that terms follow the rule. The design says it returns -1 only for malformed terms, an unknown id, or bad parameters, so the test uses arbitrary well-formed terms.

Not run: Godot editor play-through, device or emulator tests, English and Kiswahili UI checks. This task changes only a headless test.
