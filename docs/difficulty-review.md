# Difficulty Review Record (v2)

This is the record for the representative human difficulty review (requirement 2.11, task 15.2). It was rebuilt by task 6.14 on 2026-12-26 from the v2 bank (75 puzzles, 15 per level, `scripts/puzzle_bank.gd` SHA-256 `86FEC7678086CF072EFE3E06B8C916E7F1E0DCC18DE9F449F9CCCD0B695812C6`). **No review has taken place.** Every row is `not_reviewed`, no reviewer is assigned, and no solving time, wrong-attempt count, verdict, date or comment has been entered.

## Provisional status

- Every `d` value in the bank is provisional until the human difficulty review in task 15.2 has actually been done.
- The classification of the pre-existing puzzles is provisional for the same reason. Nine of the ten pre-existing puzzles remain in the bank, each placed at the level the v2 rubric gives and not by its position in the old list (Beginner 5, Easy 4, Intermediate 0, Advanced 0, Expert 0). The tenth, `2, 3, 5, 8, 12`, was replaced in task 6.11 by `3, 4, 6, 9, 13`.
- Agreement between `d` and `rubric_rating` is a formula check. It is not proof of good calibration. The v2 rubric constants are frozen under "Rubric change control" in `design.md`, and the automated calibration checks (`-- --calibrate`) test the formula and the round order, not whether real people find each puzzle appropriate for its level.
- Remove the provisional label only after task 15.2 has recorded a real review.

## The v1 sample is superseded

The v1 record of 25 rows described the bank as it stood after task 6.4. Task 6.11 changed the rubric, moved, removed, added and rewrote puzzles, and re-indexed every level, so the v1 ids no longer point to the same puzzles. No review was ever recorded in the v1 sample (every row was `not_reviewed`), so nothing is lost by replacing it. The v1 text also described an alphabetical rule order that its own table did not follow. This record states the order that the preparation script used (next section).

## How the sample was chosen

The method is deterministic and follows "Selection order" in `design.md`. It was applied by a temporary script that read `PuzzleBank.BANK` through production code (Godot 4.8). A second, separately written script then re-derived the selection and compared it with the table below (see the task 6.14 evidence). Row ids use the zero-based position of the puzzle in that level's array in `BANK`, written with two digits.

1. For each level in `LEVELS` order (beginner, easy, intermediate, advanced, expert): the lowest-rated puzzle, then the highest-rated puzzle. Ties go to the lowest index. Reasons: `lowest in level`, `highest in level`.
2. Rule coverage, with rule ids in the order of the rule table: `add`, `sub`, `mul`, `div`, `square`, `cube`, `fibonacci`, `growing_add`, `mul_add`, `alt_add`. For each id not yet in the sample, among the levels that have an unsampled puzzle with that id and fewer than 5 sampled rows, take the level with the fewest sampled rows (ties go to the earlier level in `LEVELS`) and add its lowest-index unsampled puzzle with that id. Reason: `rule coverage`. If no level qualifies the script stops and reports.
3. Each level is filled to 5 rows. For level position `p` (0 for Beginner) a `RandomNumberGenerator` is seeded with `6900 + p`. It draws `randi_range(0, 14)` repeatedly, and a drawn index is added if it is not yet in the sample, until the level has 5 rows. Reason: `random`.

Result: 25 puzzles, 5 per level, all 10 rule ids covered, and the lowest-rated and highest-rated puzzle of every level included. The additions in the order the script made them:

| order | step | id | reason |
|---|---|---|---|
| 1 | 1 | beginner-00 | lowest in level |
| 2 | 1 | beginner-13 | highest in level |
| 3 | 1 | easy-01 | lowest in level |
| 4 | 1 | easy-10 | highest in level |
| 5 | 1 | intermediate-01 | lowest in level |
| 6 | 1 | intermediate-00 | highest in level |
| 7 | 1 | advanced-05 | lowest in level |
| 8 | 1 | advanced-02 | highest in level |
| 9 | 1 | expert-00 | lowest in level |
| 10 | 1 | expert-05 | highest in level |
| 11 | 2 (sub) | beginner-02 | rule coverage |
| 12 | 2 (square) | easy-06 | rule coverage |
| 13 | 2 (cube) | intermediate-06 | rule coverage |
| 14 | 2 (fibonacci) | easy-05 | rule coverage |
| 15 | 2 (mul_add) | advanced-08 | rule coverage |
| 16 | 2 (alt_add) | expert-12 | rule coverage |
| 17 | 3 (seed 6900) | beginner-07 | random |
| 18 | 3 (seed 6900) | beginner-01 | random |
| 19 | 3 (seed 6901) | easy-14 | random |
| 20 | 3 (seed 6902) | intermediate-10 | random |
| 21 | 3 (seed 6902) | intermediate-12 | random |
| 22 | 3 (seed 6903) | advanced-11 | random |
| 23 | 3 (seed 6903) | advanced-04 | random |
| 24 | 3 (seed 6904) | expert-13 | random |
| 25 | 3 (seed 6904) | expert-14 | random |

## Authors

- Nine pre-existing puzzles were in the project before this spec started. Their author was not recorded, so the `author` column says `not recorded` for them.
- Puzzles written by Kiro AI in tasks 6.2 to 6.4 and 6.11 say `Kiro AI`.
- The pre-existing puzzle `2, 3, 5, 8, 12` was replaced in task 6.11 by `3, 4, 6, 9, 13`. This puzzle (`intermediate-09`) says `Kiro AI` with a note.
- A reviewer must be someone other than the author. Kiro AI cannot be the reviewer of its own puzzles.

## Reviewer plan

- Three to five reviewers, with different mathematics confidence (at least one `low` and one `high`). Each reviewer reviews all 25 sampled puzzles in a shuffled order and does not see `d` or the rule.
- A sampled puzzle counts as misplaced when at least half of its recorded verdicts are not `appropriate`. A level with 2 or more misplaced puzzles out of 5 (more than 20 percent) triggers the stop in "Difficulty calibration checks" in `design.md`: work stops, the evidence is reported and explicit approval is requested. The rubric constants are not changed by the review.
- If fewer than three reviewers are available, the shortfall must be reported and the user's approval obtained before validation gate 4b passes (requirement 2.22). No reviewer is named, and no review row or result is entered, until the review has actually happened.

## Instructions for reviewers

1. Attempt each puzzle first. Work only from the question as shown. Do not look at the hint, the answer or `d`.
2. Note how long you took (`solving_time_seconds`) and how many wrong answers you gave before the right one (`wrong_attempts`, 0 if right first time).
3. Then view the answer. Check it against what you found.
4. Judge the puzzle for the level it is in: `too_easy`, `appropriate` or `too_hard`. Say whether its place among the level's other puzzles is sensible (`order_comment`).
5. Record any other rule that also fits the displayed terms, with the next term it would give, in `alt_interpretations`. The preparer has filled this column with its own initial analysis (see the note under the table). Add anything the preparer missed. `none identified by preparer` does not mean none exist.
6. Add comments, your name, your own mathematics confidence (`low`, `medium` or `high`) and the date. The author of a puzzle cannot review it.

## Sample (25 rows)

Allowed `verdict` values once reviewed: `too_easy`, `appropriate`, `too_hard`. `review_status` is `not_reviewed` or `reviewed`. `rubric_rating` is the value of `rubric_rating(terms, rule)` when this record was prepared. `alt_interpretations` holds the preparer's initial analysis. `solving_time_seconds`, `wrong_attempts`, `verdict`, `order_comment`, `review_date` and `comments` are empty on purpose.

| id | level | index | puzzle_terms | question_shown | answer | rule | d | rubric_rating | sample_reason | author | alt_interpretations | reviewers | solving_time_seconds | wrong_attempts | verdict | order_comment | review_status | review_date | comments |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| beginner-00 | beginner | 0 | [2, 4, 6, 8] | 2, 4, 6, 8, ? | 10 | add n=2 | 1 | 1 | lowest in level | not recorded | none identified by preparer | not assigned |  |  |  |  | not_reviewed |  |  |
| beginner-01 | beginner | 1 | [5, 10, 15, 20] | 5, 10, 15, 20, ? | 25 | add n=5 | 2 | 2 | random | not recorded | none identified by preparer | not assigned |  |  |  |  | not_reviewed |  |  |
| beginner-02 | beginner | 2 | [100, 90, 80, 70] | 100, 90, 80, 70, ? | 60 | sub n=10 | 1 | 1 | rule coverage | not recorded | none identified by preparer | not assigned |  |  |  |  | not_reviewed |  |  |
| beginner-07 | beginner | 7 | [27, 25, 23, 21, 19, 17, 15] | 27, 25, 23, 21, 19, 17, 15, ? | 13 | sub n=2 | 1 | 1 | random | Kiro AI | none identified by preparer | not assigned |  |  |  |  | not_reviewed |  |  |
| beginner-13 | beginner | 13 | [150, 159, 168, 177] | 150, 159, 168, 177, ? | 186 | add n=9 | 4 | 4 | highest in level | Kiro AI | none identified by preparer | not assigned |  |  |  |  | not_reviewed |  |  |
| easy-01 | easy | 1 | [64, 32, 16, 8] | 64, 32, 16, 8, ? | 4 | div n=2 | 5 | 5 | lowest in level | not recorded | none identified by preparer | not assigned |  |  |  |  | not_reviewed |  |  |
| easy-05 | easy | 5 | [1, 1, 2, 3, 5] | 1, 1, 2, 3, 5, ? | 8 | fibonacci | 5 | 5 | rule coverage | not recorded | none identified by preparer | not assigned |  |  |  |  | not_reviewed |  |  |
| easy-06 | easy | 6 | [1, 4, 9, 16] | 1, 4, 9, 16, ? | 25 | square | 6 | 6 | rule coverage | not recorded | differences 3, 5, 7, 9 grow by a constant 2 (growing_add first=3 delta=2): next 25, same answer | not assigned |  |  |  |  | not_reviewed |  |  |
| easy-10 | easy | 10 | [110, 135, 160, 185, 210] | 110, 135, 160, 185, 210, ? | 235 | add n=25 | 8 | 8 | highest in level | Kiro AI | none identified by preparer | not assigned |  |  |  |  | not_reviewed |  |  |
| easy-14 | easy | 14 | [120, 134, 148, 162] | 120, 134, 148, 162, ? | 176 | add n=14 | 8 | 8 | random | Kiro AI | none identified by preparer | not assigned |  |  |  |  | not_reviewed |  |  |
| intermediate-00 | intermediate | 0 | [1, 4, 16, 64] | 1, 4, 16, 64, ? | 256 | mul n=4 | 11 | 11 | highest in level | Kiro AI | none identified by preparer | not assigned |  |  |  |  | not_reviewed |  |  |
| intermediate-01 | intermediate | 1 | [1250, 250, 50, 10] | 1250, 250, 50, 10, ? | 2 | div n=5 | 9 | 9 | lowest in level | Kiro AI | none identified by preparer | not assigned |  |  |  |  | not_reviewed |  |  |
| intermediate-06 | intermediate | 6 | [1, 8, 27, 64] | 1, 8, 27, 64, ? | 125 | cube | 11 | 11 | rule coverage | Kiro AI | none identified by preparer | not assigned |  |  |  |  | not_reviewed |  |  |
| intermediate-10 | intermediate | 10 | [5, 7, 10, 12, 15, 17] | 5, 7, 10, 12, 15, 17, ? | 20 | alt_add x=2 y=3 | 9 | 9 | random | Kiro AI | none identified by preparer | not assigned |  |  |  |  | not_reviewed |  |  |
| intermediate-12 | intermediate | 12 | [12, 17, 20, 25, 28, 33] | 12, 17, 20, 25, 28, 33, ? | 36 | alt_add x=5 y=3 | 10 | 10 | random | Kiro AI | none identified by preparer | not assigned |  |  |  |  | not_reviewed |  |  |
| advanced-02 | advanced | 2 | [3, 18, 108, 648] | 3, 18, 108, 648, ? | 3888 | mul n=6 | 16 | 16 | highest in level | Kiro AI | none identified by preparer | not assigned |  |  |  |  | not_reviewed |  |  |
| advanced-04 | advanced | 4 | [729, 1000, 1331, 1728] | 729, 1000, 1331, 1728, ? | 2197 | cube | 15 | 15 | random | Kiro AI | none identified by preparer | not assigned |  |  |  |  | not_reviewed |  |  |
| advanced-05 | advanced | 5 | [3, 5, 9, 15, 23, 33] | 3, 5, 9, 15, 23, 33, ? | 45 | growing_add first=2 delta=2 | 14 | 14 | lowest in level | Kiro AI | none identified by preparer | not assigned |  |  |  |  | not_reviewed |  |  |
| advanced-08 | advanced | 8 | [3, 7, 15, 31, 63] | 3, 7, 15, 31, 63, ? | 127 | mul_add m=2 n=1 | 15 | 15 | rule coverage | Kiro AI | differences 4, 8, 16, 32 double: next 127, same answer; terms are powers of 2 minus 1 (2^2-1 to 2^6-1): next 2^7-1 = 127, same answer | not assigned |  |  |  |  | not_reviewed |  |  |
| advanced-11 | advanced | 11 | [20, 49, 107, 223, 455] | 20, 49, 107, 223, 455, ? | 919 | mul_add m=2 n=9 | 16 | 16 | random | Kiro AI | differences 29, 58, 116, 232 double: next 919, same answer | not assigned |  |  |  |  | not_reviewed |  |  |
| expert-00 | expert | 0 | [5, 10, 20, 35, 55] | 5, 10, 20, 35, 55, ? | 80 | growing_add first=5 delta=5 | 17 | 17 | lowest in level | Kiro AI | none identified by preparer | not assigned |  |  |  |  | not_reviewed |  |  |
| expert-05 | expert | 5 | [70, 79, 96, 121, 154] | 70, 79, 96, 121, 154, ? | 195 | growing_add first=9 delta=8 | 20 | 20 | highest in level | Kiro AI | none identified by preparer | not assigned |  |  |  |  | not_reviewed |  |  |
| expert-12 | expert | 12 | [10, 20, 40, 50, 70] | 10, 20, 40, 50, 70, ? | 80 | alt_add x=10 y=20 | 17 | 17 | rule coverage | Kiro AI | none identified by preparer | not assigned |  |  |  |  | not_reviewed |  |  |
| expert-13 | expert | 13 | [20, 50, 60, 90, 100] | 20, 50, 60, 90, 100, ? | 130 | alt_add x=30 y=10 | 18 | 18 | random | Kiro AI | none identified by preparer | not assigned |  |  |  |  | not_reviewed |  |  |
| expert-14 | expert | 14 | [90, 101, 119, 130, 148] | 90, 101, 119, 130, 148, ? | 159 | alt_add x=11 y=18 | 20 | 20 | random | Kiro AI | none identified by preparer | not assigned |  |  |  |  | not_reviewed |  |  |

**Preparer's alt_interpretations (initial analysis, 26 December 2026, prepared by Kiro AI).** This column is the preparer's initial analysis. It is not an independent review. Independent reviewers' findings go in the separate reviewer cells, which remain untouched and empty.

`none identified by preparer` means the preparer's scan found nothing to list. It does not claim that no other rule fits.

Families scanned for each of the 25 puzzles: every rule id (add, sub, mul, div, square, cube, fibonacci, growing_add, mul_add, alt_add) with its parameters derived from the displayed terms and checked with the production check_terms_follow_rule and compute_next_term; constant first difference; constant second and third difference; constant ratio; ratio-then-add (m*x+n, m from -10 to 20); differences that form a constant ratio (powers); alternating two differences; alternating multipliers; Fibonacci-like sums; consecutive squares and cubes. Turn-taking mixes of two different operations that fit only by choosing odd constants (for example divide by 2, then subtract 16) were produced by the scan and not listed, as they are not plausible readings for a player. Restatements of the stored rule itself (for example an add rule seen as alt_add with equal steps) are not listed. Every alternative listed here gives the same next term as the stored answer.

## Reviews table

One row for each review of one sampled puzzle by one reviewer. It starts empty. The `reviewers`, `solving_time_seconds`, `wrong_attempts`, `verdict` and `order_comment` columns of the sample table summarise these rows once reviews exist.

| sample_id | reviewer | math_confidence | solving_time_seconds | wrong_attempts | verdict | order_comment | comments | review_date |
|---|---|---|---|---|---|---|---|---|

## Per-level summary

Nothing in this table is filled in until the review has happened.

| level | sampled | misplaced | decision |
|---|---|---|---|
| beginner | 5 |  |  |
| easy | 5 |  |  |
| intermediate | 5 |  |  |
| advanced | 5 |  |  |
| expert | 5 |  |  |
