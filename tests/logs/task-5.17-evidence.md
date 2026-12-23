# Task 5.17 evidence: rubric example tests

Test-only change. Requirements 2.8, 2.10, 2.13. No production change.

## Spec source

`.kiro/specs/number-challenge-difficulty-system/design.md`:
- "Proposed rubric constants" tables, lines 357-379.
- "Worked examples" table, lines 381-392.
- Test table rows "Tier table order" and "Worked examples", lines 638-639.

## Worked examples (literals from design.md)

| # | terms | rule | tier | Size | Param | Length | d |
|---|---|---|---|---|---|---|---|
| 1 | [12, 14, 16, 18, 20] | add n=2 | 1 | 0 | 0 | 0 | 1 |
| 2 | [7, 14, 21, 28] | add n=7 | 1 | 0 | 1 | 1 | 3 |
| 3 | [11, 22, 33, 44] | add n=11 | 5 | 0 | 1 | 1 | 7 |
| 4 | [480, 490, 500, 510, 520] | add n=10 (max_term 520 > 500) | 5 | 1 | 1 | 0 | 7 |
| 5 | [3, 6, 12, 24] | mul n=2 | 5 | 0 | 0 | 1 | 6 |
| 6 | [2, 3, 5, 8, 12] | growing_add first=1 delta=1 | 17 | 0 | 0 | 0 | 17 |

All six agree with the current implementation. No discrepancy found.

## Tier table order (literal sequence 1, 5, 5, 9, 9, 13, 13, 13, 17, 17, 17)

One representative per constants-table row. Expected rating = tier + Size + Parameter + Length, all literals.

| Row | Input | tier | S | P | L | rating |
|---|---|---|---|---|---|---|
| 1 add/sub small | add n=2 [2, 4, 6, 8, 10] | 1 | 0 | 0 | 0 | 1 |
| 2 add/sub large | add n=11 [11, 22, 33, 44, 55] | 5 | 0 | 1 | 0 | 6 |
| 3 mul/div n 2-3 | mul n=2 [1, 2, 4, 8, 16] | 5 | 0 | 0 | 0 | 5 |
| 4 mul/div n>=4 | mul n=4 [1, 4, 16, 64] | 9 | 0 | 0 | 1 | 10 |
| 5 square/fibonacci | square [1, 4, 9, 16, 25] | 9 | 0 | 0 | 0 | 9 |
| 6 cube | cube [0, 1, 8, 27, 64] | 13 | 0 | 0 | 0 | 13 |
| 7 mul_add m=2, n<=9 | m=2 n=1 [1, 3, 7, 15, 31] | 13 | 0 | 0 | 0 | 13 |
| 8 alt_add x,y<=9 | x=2 y=3 [1, 3, 6, 8, 11] | 13 | 0 | 0 | 0 | 13 |
| 9 mul_add m>=3 | m=3 n=1 [1, 4, 13, 40] | 17 | 0 | 0 | 1 | 18 |
| 10 alt_add x or y>=10 | x=10 y=1 [1, 11, 12, 22, 23] | 17 | 0 | 1 | 0 | 18 |
| 11 growing_add | first=1 delta=1 [0, 1, 3, 6, 10] | 17 | 0 | 0 | 0 | 17 |
| extra: fibonacci (row 5) | [1, 1, 2, 3, 5] | 9 | 0 | 0 | 0 | 9 |

The test also checks the literal `RE_TIER_ORDER` equals the tier column of the 11 rows, and that it is non-decreasing.

## Test function and registration

- `tests/run_tests.gd` line 85: `test_rubric_examples()`, registered once, directly after `test_property_15_displayed_terms()`.
- Block at lines 4656-4738: `RE_TIER_ORDER`, `RE_EXAMPLE_COUNT`, `_re_examples()`, `_re_tier_rows()`, `_re_problem()`, `test_rubric_examples()` (line 4716).
- 21 `check` calls: 1 example-count, 6 worked examples, 11 tier rows, 1 fibonacci, 1 tier-order equality, 1 non-decreasing.
- Per input (6 + 11 + 1 = 18 inputs), `_re_problem` asserts 4 things: literal tier + Size + Parameter + Length sum equals the literal d, `rubric_rating` equals the literal d, a second call gives the same result, and `terms`/`rule` are unchanged (`var_to_str` before and after, plus deep copies). That is 72 input assertions, plus 3 table-level assertions.
- Expected values are literals. Nothing is computed from production helpers or from the Property 13 reference.

## Results (all foreground; Godot 4.8 console exe, run from the project root)

Commands (`$g` is the full console exe path):
- Full: `& $g --path . --headless --script res://tests/run_tests.gd`
- Independent: same with `--script $env:TEMP\re_only.gd` (copy of the runner with only `test_rubric_examples()` registered).
- Load: `& $g --path . --headless --quit`

| Run | Exit | PASS | FAIL | SKIP | stderr | Time |
|---|---|---|---|---|---|---|
| Baseline full (before edit) | 0 | 474 | 0 | 11 | empty | 81 s |
| Independent (this test only) | 0 | 22 (runner self-check + 21) | 0 | 1 (release checks) | empty | few s |
| Final full (after all restores) | 0 | 495 | 0 | 11 | empty | 74 s |
| `--headless --quit` | 0 | n/a | n/a | n/a | empty | few s |

495 = 474 + 21 new.

## Mutation checks

Test mutants were applied to the temp runner copy only (hash change confirmed per mutant). Production mutants edited `scripts/puzzle_bank.gd`, ran the independent runner, and restored from saved bytes. Script errors: none in any mutant (classified separately from assertion failures).

Killed test mutants (assertion failure, exit 1): d literal changed in each of the 6 examples; rule parameter changed in ex 2, 3, 6; rule id changed in ex 1, 6; Parameter modifier literal changed in ex 2 (sum mismatch); Length modifier literal changed in ex 5; tier literal changed in ex 3 and tier row 6; example 6 removed from the data; tier row 4 and row 11 dropped; literal tier sequence altered (last 17 to 18) and made decreasing; Size ex 4 changed with the sum also changed.

Killed production mutants: each of the 5 tier bases +1 and -1; Size, Parameter and Length modifier removed; ADD_SUB_MAX_STEP 10 to 11; ADD_SUB_MAX_TERM 500 to 520; SIZE_MIN_TERM 100 to 521; LENGTH_TERMS 4 to 5; MUL_ADD_ADVANCED_M 2 to 3; ALT_ADD_ADVANCED_MAX 9 to 10.

Combined mutants: self-compare plus TIER_EASY+1 killed (5 failures, by the literal sum check); skip first example plus TIER_BEGINNER+1 killed; fibonacci check kept plus fibonacci dropped from `square, fibonacci` killed.

Survivors and equivalents (reported honestly):
- Param ex 4 n 10 to 11: equivalent. The tier comes from max_term 520, and Parameter is 1 for both values, so d stays 7.
- Rule id ex 5 mul to div: equivalent. The rubric treats mul and div the same.
- Modifier ex 4 Size 1 to 0 with Parameter and Length adjusted to keep the sum: survives. Only the rating (the sum) is observable through `rubric_rating`, so a compensating change in the literal breakdown is not detectable. The version that changes the sum is killed.
- Disabling an assertion, an always-true check, skipping an example, self-compare alone, dropping the fibonacci check, disabling the non-decreasing loop: survive on correct production because a correct implementation never trips them. Combined with a production mutant, the rating assertion is the only check that catches TIER_EASY+1 (disable rating assertion plus TIER_EASY+1 survives), and the fibonacci check is the only check that catches fibonacci dropped from its row. The non-decreasing loop is redundant with the literal-equality check.
- Production boundaries PARAM_MIN 6 to 7 and MUL_DIV_SPLIT 4 to 3 survive the example test (the examples use n of 7, 10, 11 and 2, 4, never 6 or 3). The full suite kills both (26 and 9 failures; existing Property 13 to 15 and literal cases cover n=6 and n=3). Not a gap in the full suite.

Incident: one supplementary mutation run was interrupted by the tool session and left `"square", "fibonacci":` changed to `"square":` in `scripts/puzzle_bank.gd`. It was restored by reversing the single line, and the SHA-256 was verified equal to D2972D059FC3931A1B74030121B57034330E764C0E8C8B4D1C59104A3317CE0D. The supplementary results from the contaminated run were discarded and rerun with a baseline-hash guard in the script.

## Files and preservation

- Changed by this task: `tests/run_tests.gd` (insertion only; removing the block and the registration line reproduces the pre-edit hash 638A908D...5915), and this evidence file.
- `scripts/puzzle_bank.gd` SHA-256 at the end: D2972D059FC3931A1B74030121B57034330E764C0E8C8B4D1C59104A3317CE0D (equals baseline). The approved whitespace-hint change (3+/2-) is preserved. `project.godot` untouched. No `.uid` changes.
- Format: CRLF, UTF-8 without BOM, no tabs, no trailing whitespace, two blank lines between top-level functions.

## Not run

- Manual gameplay checks, Kiswahili/English UI checks, touch input, Android export: not applicable to a test-only task.
- `-- --release` checks: not run (task 6.8 placeholder).
- Formula agreement on the shipped bank, progression and human review: out of scope for 5.17.
