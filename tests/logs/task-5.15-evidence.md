# Task 5.15 evidence: Property 14, rubric monotonicity at a constant number of displayed terms

Validates: Requirements 2.10 (also related to 2.8). No production, rubric, puzzle, hint or `project.godot` change.

## Property (design.md, Property 14)

For any rule family and well-formed terms, comparing two inputs with the same rule id and the same `terms.size()`:

- raising one integer parameter of `rule`, everything else unchanged, never lowers `rubric_rating`;
- replacing the largest absolute term (`max_term`) with a larger absolute value, same number of terms and same rule, never lowers `rubric_rating`.

## Implementation (tests/run_tests.gd only)

`test_property_14_rubric_monotonicity()` is registered after `test_property_13_rubric_bounds()`. Helpers use the prefix `_p14_` and constants use `P14_`. The Property 13 reference rubric (`_p13_ref_tier`, `_p13_ref_modifier_total`) and the P3 tables are reused, not modified. Seed: `TEST_SEED + 14` (repeatability uses `TEST_SEED + 1400`).

Per rule id (10 ids):

- Parameter sweep (rules with parameters): each parameter separately from its minimum through 12, then 13, 20, 50, 99, 100, 101, 500, 999, 1000. Other parameters take 1, 5, 6, 9, 10, 1000 (clamped to their minimum). Term counts 4, 5, 6, 7, 8. `max_term` 0, 99, 100, 499, 500, 501, 1000000. Every ordered pair (small, large) with small <= large is compared, so equal values are included. The terms are identical on both sides.
- Max-term sweep: `max_term` values 0, 1, 99, 100, 101, 498, 499, 500, 501, 502, 1000, 5000, 999999, 1000000. Every pair (small, large) with small <= large. The large side is the small side's terms with the largest absolute term replaced (random sign). Parameter combinations from 1, 2, 6, 9, 10, 1000 (clamped). Term counts 4 to 8.
- Random pairs: 150 per kind per rule, with random rules, terms, counts and larger-or-equal values.
- Relation checked on every pair: `rating(large) >= rating(small)`, and both ratings are valid (>= 1).
- Reference check: each rating equals the Property 13 reference rubric, and the reference is itself non-decreasing.
- 17 hand-computed literal pairs (thresholds 5/6, 10/11, 99/100, 499/500/501, mul 3/4, div 5/6, mul_add n and m, alt_add x and y, growing_add first, square, cube, fibonacci).
- Non-vacuity: minimum comparison counts per rule (5000 parameter, 500 max-term, 150 or 300 random), at least one strictly increasing comparison per sweep, at least 10 strictly increasing literal pairs matching the expected count, and at least 1000 strictly increasing comparisons overall.
- Input immutability and repeated-call equality on random pairs. Seeded generation repeats (two generators, one seed, identical traces).

## Commands (run from the project root)

Godot: `C:\Users\ProH\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe`

- Full suite: `<godot> --path . --headless --script res://tests/run_tests.gd`
- Load check: `<godot> --path . --headless --quit`
- Property 14 alone: a copy of `run_tests.gd` under `%TEMP%` with the registrations for Properties 1 to 13 and the other tests removed, run with `<godot> --path . --headless --script <temp copy>`.
- stdout and stderr were redirected to separate files and exit codes read from the process.

## Results

| Run | Exit | PASS | FAIL | SKIP | stderr bytes | Wall time |
|---|---|---|---|---|---|---|
| Baseline full suite, before the edit | 0 | 346 | 0 | 11 | 0 | 66.6 s |
| Full suite with Property 14 | 0 | 406 | 0 | 11 | 0 | 68.8 s |
| Property 14 alone (temp copy) | 0 | 61 (60 Property 14 checks + runner self-check) | 0 | 1 | 0 | 6.1 s |
| `--headless --quit` | 0 | n/a | n/a | n/a | 0 | 1 s |
| Final full suite after all mutation restores | 0 | 406 | 0 | 11 | 0 | 70.0 s |

Property 14 added 60 checks (346 to 406 PASS). It performs 386,745 comparisons, 93,414 of them strictly increasing. Its own elapsed time is about 3.8 to 4.1 s. Full-suite wall time rose by about 2 to 3 s (66.6 s to 68.8 s and 70.0 s, with run-to-run noise).

The 11 SKIP are the existing skips (real-bank tests waiting for task 6 and the release-mode skip). They are unchanged.

## Mutation checks

Script `%TEMP%\p14\mutate.ps1`, run with `powershell -NoProfile -File`. Each mutation replaced exactly one snippet in `scripts/puzzle_bank.gd`, was confirmed applied (match count 1 and hash changed), ran the Property 14 temp runner, and the file was restored in a `finally` block. After the run the hash equalled the baseline `D2972D059FC3931A1B74030121B57034330E764C0E8C8B4D1C59104A3317CE0D`. The 34 mutations ran twice (the second run added a count of failing relation checks). Results were identical.

All 34 were killed (exit 1, FAIL count above 0). None survived and none caused a script error.

Mutations that violate monotonicity, and so fail the "never lowers the rating" checks (relation fails in parentheses):

- M01 Size modifier inverted (10), M02 Size off at 1000 and above (10), M03 Size resets at `% 1000` (10), M04 Size only up to 500 (10)
- M07 Parameter modifier inverted (7), M08 Parameter off from 100 (7), M09 Parameter resets at `% 100` (7)
- M14 `max_term` read signed (10)
- M15 add/sub tier negated (4), M16 step comparison flipped (2), M17 `max_term` comparison flipped (2), M18 Beginner again for huge `max_term` (2), M20 add/sub tier drops for n >= 100 (2)
- M21 mul/div split flipped (2), M22 mul/div tier drops for n >= 100 (2)
- M24 mul_add n comparison flipped (1), M25 mul_add m negated (1), M27 mul_add Advanced again for n >= 100 (1)
- M28 alt_add comparisons flipped (1), M30 alt_add y ignored for large y (1)
- M31 growing_add tier drops for first >= 100 (1), M32 growing_add tier drops for delta >= 100 (1)

Mutations that stay monotone but give wrong ratings. They are not violations of Property 14, and were killed by the reference-rubric checks, the hand-computed pairs, or the non-vacuity checks (relation fails 0):

- M05 Size threshold `>` instead of `>=`, M06 Size disabled, M10 Parameter modifier disabled, M11 Parameter modifier reads the last parameter only
- M12 Length modifier lost when `max_term` grows, M13 Length modifier lost when a parameter grows (each loss is offset by the +1 that the grown value adds, so the net rating does not fall)
- M19 add/sub step limit `n < 10`, M23 mul/div split `n > 4`, M26 mul_add m `>= 2`, M29 alt_add `or` instead of `and`
- M33 constant rating, M34 modifiers dropped. Both killed by the reference check and the non-vacuity checks (22 failing checks for the constant rating). A constant function cannot pass.

Survivors: none. Equivalent mutants: none found among the 34.

## Format and diff review

- `tests/run_tests.gd`: no BOM, CRLF only (0 bare LF, 0 bare CR), 0 tabs, 0 trailing whitespace, indentation is a multiple of four spaces, 0 non-ASCII characters in the new block, two blank lines before each new top-level function.
- Diff of `tests/run_tests.gd` against its pre-task copy: 302 lines added, 0 removed. Properties 1 to 13 and the other tests are untouched.
- `scripts/puzzle_bank.gd` hash equals the baseline (`D2972D05...17CE0D`). `project.godot` and the rubric are unchanged. Nothing is staged or committed.
- No Godot process was left running. Temporary files are under `%TEMP%\p14` only.

## Not run

Gameplay, UI, Android, device, language and layout checks do not apply (test-only change). Release mode (`-- --release`) was not run.
