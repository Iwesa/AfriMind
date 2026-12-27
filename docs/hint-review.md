# Hint Review Record (v2)

This is the record for the human review of every `hint` (English) and `hint_sw` (Kiswahili) in the Number Challenge bank (requirements 3.14, 13.3 to 13.8, tasks 15.1 and 15.3). It was created by task 6.14 on 2026-12-26 from the v2 bank (75 puzzles, 15 per level, `scripts/puzzle_bank.gd` SHA-256 `86FEC7678086CF072EFE3E06B8C916E7F1E0DCC18DE9F449F9CCCD0B695812C6`). **No review has taken place.** Every row is `not_reviewed`, every `reviewer` is `not assigned`, and `review_date` and `comments` are empty.

## Notes

- **Reset.** Task 6.11 moved, removed, added and rewrote puzzles and re-indexed every level, and task 6.11 also reworded some hints. Every id and many contents are new, so every row starts as `not_reviewed`. No v1 hint review was recorded anywhere, so no result is lost or carried over.
- **Kiswahili review by the user is not entered here.** The user has independently done a partial review of the Kiswahili strings in the app. No per-row result was provided to task 6.14, so none is recorded. Every `sw` row stays `not_reviewed` until a native Kiswahili speaker's result is entered for that row.
- A row is marked `passed` only after a person has reviewed it. For `en` rows the reviewer must differ from the author. For `sw` rows the reviewer must be a native Kiswahili speaker. If a hint is edited, its row goes back to `not_reviewed`. A row whose `hint_text` differs from `BANK` is stale and does not count.
- Terms: a **fumbo** is one puzzle, a **kidokezo** is its hint. All Kiswahili text here is pending native-speaker review.
- `reviewer_type` says what kind of reviewer the row needs (`independent_english` or `native_kiswahili`). It does not mean a review has happened.

## Approved hint wording patterns

One pattern for each rule id, so that hints stay consistent. A puzzle may use other wording if the review passes. `design.md` states the `add` pattern word for word. The other patterns are the wording most used in the shipped bank, and are recorded here as the reference. The Family_Nudge column holds the approved nudge phrases from "Hint lint policy v2" in `design.md`. These are the only wording that Advanced and Expert hints may use without showing every parameter. They are listed for the rules that have one. Kiswahili is pending native-speaker review. Uncertain phrases are `ileile`, `kiasi kilekile`, `mapengo ... yanavyoongezeka` and `kwa zamu`.

| rule id | English pattern | Kiswahili pattern (pending native-speaker review) | English Family_Nudge | Kiswahili Family_Nudge (pending native-speaker review) |
|---|---|---|---|---|
| add | Add {n} each time. | Ongeza {n} kila mara. | none | none |
| sub | Subtract {n} each time. | Punguza {n} kila mara. | none | none |
| mul | Multiply by {n} each time. | Zidisha kwa {n} kila mara. | multiply by the same number each time | zidisha kwa namba ileile kila mara |
| div | Divide by {n} each time. | Gawanya kwa {n} kila mara. | none | none |
| square | These are square numbers. | Hizi ni namba za mraba. | none (no parameters) | none (no parameters) |
| cube | These are cube numbers: a whole number times itself, then times itself again. | Hizi ni namba za mchemraba: namba nzima mara yenyewe, kisha mara yenyewe tena. | none (no parameters) | none (no parameters) |
| fibonacci | Add the previous two numbers. | Jumlisha namba mbili zilizotangulia. | none (no parameters) | none (no parameters) |
| growing_add | The amount added starts at {first} and grows by {delta} each time. | Kiasi kinachoongezwa huanza na {first}, kisha huongezeka kwa {delta} kila mara. | look at how the gaps between the numbers grow | angalia jinsi mapengo kati ya namba yanavyoongezeka |
| mul_add | Multiply by {m}, then add {n}. | Zidisha kwa {m}, kisha ongeza {n}. | multiply, then add the same amount each time | zidisha, kisha ongeza kiasi kilekile kila mara |
| alt_add | Take turns adding {x} and {y}. | Ongeza {x} na {y} kwa zamu. | two numbers are added in turn | namba mbili huongezwa kwa zamu |

## Authors

- `pre-existing project text`: the hint is word for word the hint that was in the project before this spec started.
- `pre-existing project text, reworded 16 December 2026 with user approval`: the two hints of `easy-00`, reworded so that they show the number 2 (old English "Double the previous number.", old Kiswahili "Zidisha namba iliyotangulia mara mbili.").
- `Kiro AI`: written by Kiro AI in tasks 6.2 to 6.4 and 6.11.
- `Kiro AI, reworded in 6.11`: a hint that task 6.11 rewrote. For `intermediate-09` this replaced a pre-existing hint, because the puzzle's terms changed.
- An English reviewer must be someone other than the author. Kiro AI cannot review its own hints.

## Hints (150 rows)

Order: level, then index, `en` row before `sw` row. `hint_text` is copied exactly from `BANK`. Allowed `review_status` values: `not_reviewed`, `changes_requested`, `passed`.

| id | level | index | puzzle_terms | rule | language | field | hint_text | author | reviewer | reviewer_type | review_status | review_date | comments |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| beginner-00-en | beginner | 0 | [2, 4, 6, 8] | add n=2 | en | hint | Add 2 each time. | pre-existing project text | not assigned | independent_english | not_reviewed |  |  |
| beginner-00-sw | beginner | 0 | [2, 4, 6, 8] | add n=2 | sw | hint_sw | Ongeza 2 kila mara. | pre-existing project text | not assigned | native_kiswahili | not_reviewed |  |  |
| beginner-01-en | beginner | 1 | [5, 10, 15, 20] | add n=5 | en | hint | Add 5 each time. | pre-existing project text | not assigned | independent_english | not_reviewed |  |  |
| beginner-01-sw | beginner | 1 | [5, 10, 15, 20] | add n=5 | sw | hint_sw | Ongeza 5 kila mara. | pre-existing project text | not assigned | native_kiswahili | not_reviewed |  |  |
| beginner-02-en | beginner | 2 | [100, 90, 80, 70] | sub n=10 | en | hint | Subtract 10 each time. | pre-existing project text | not assigned | independent_english | not_reviewed |  |  |
| beginner-02-sw | beginner | 2 | [100, 90, 80, 70] | sub n=10 | sw | hint_sw | Punguza 10 kila mara. | pre-existing project text | not assigned | native_kiswahili | not_reviewed |  |  |
| beginner-03-en | beginner | 3 | [2, 5, 8, 11] | add n=3 | en | hint | Add 3 each time. | pre-existing project text | not assigned | independent_english | not_reviewed |  |  |
| beginner-03-sw | beginner | 3 | [2, 5, 8, 11] | add n=3 | sw | hint_sw | Ongeza 3 kila mara. | pre-existing project text | not assigned | native_kiswahili | not_reviewed |  |  |
| beginner-04-en | beginner | 4 | [7, 14, 21, 28] | add n=7 | en | hint | Add 7 each time. | pre-existing project text | not assigned | independent_english | not_reviewed |  |  |
| beginner-04-sw | beginner | 4 | [7, 14, 21, 28] | add n=7 | sw | hint_sw | Ongeza 7 kila mara. | pre-existing project text | not assigned | native_kiswahili | not_reviewed |  |  |
| beginner-05-en | beginner | 5 | [3, 7, 11, 15, 19] | add n=4 | en | hint | Add 4 each time. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| beginner-05-sw | beginner | 5 | [3, 7, 11, 15, 19] | add n=4 | sw | hint_sw | Ongeza 4 kila mara. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| beginner-06-en | beginner | 6 | [30, 27, 24, 21, 18, 15] | sub n=3 | en | hint | Subtract 3 each time. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| beginner-06-sw | beginner | 6 | [30, 27, 24, 21, 18, 15] | sub n=3 | sw | hint_sw | Punguza 3 kila mara. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| beginner-07-en | beginner | 7 | [27, 25, 23, 21, 19, 17, 15] | sub n=2 | en | hint | Subtract 2 each time. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| beginner-07-sw | beginner | 7 | [27, 25, 23, 21, 19, 17, 15] | sub n=2 | sw | hint_sw | Punguza 2 kila mara. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| beginner-08-en | beginner | 8 | [40, 36, 32, 28] | sub n=4 | en | hint | Subtract 4 each time. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| beginner-08-sw | beginner | 8 | [40, 36, 32, 28] | sub n=4 | sw | hint_sw | Punguza 4 kila mara. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| beginner-09-en | beginner | 9 | [4, 10, 16, 22, 28] | add n=6 | en | hint | Add 6 each time. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| beginner-09-sw | beginner | 9 | [4, 10, 16, 22, 28] | add n=6 | sw | hint_sw | Ongeza 6 kila mara. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| beginner-10-en | beginner | 10 | [120, 115, 110, 105, 100] | sub n=5 | en | hint | Subtract 5 each time. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| beginner-10-sw | beginner | 10 | [120, 115, 110, 105, 100] | sub n=5 | sw | hint_sw | Punguza 5 kila mara. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| beginner-11-en | beginner | 11 | [62, 56, 50, 44] | sub n=6 | en | hint | Each number is 6 less than the one before. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| beginner-11-sw | beginner | 11 | [62, 56, 50, 44] | sub n=6 | sw | hint_sw | Punguza 6 kila mara. | Kiro AI, reworded in 6.11 | not assigned | native_kiswahili | not_reviewed |  |  |
| beginner-12-en | beginner | 12 | [112, 116, 120, 124] | add n=4 | en | hint | Add 4 each time. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| beginner-12-sw | beginner | 12 | [112, 116, 120, 124] | add n=4 | sw | hint_sw | Ongeza 4 kila mara. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| beginner-13-en | beginner | 13 | [150, 159, 168, 177] | add n=9 | en | hint | Add 9 each time. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| beginner-13-sw | beginner | 13 | [150, 159, 168, 177] | add n=9 | sw | hint_sw | Ongeza 9 kila mara. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| beginner-14-en | beginner | 14 | [150, 170, 190, 210] | add n=20 | en | hint | Add 20 each time. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| beginner-14-sw | beginner | 14 | [150, 170, 190, 210] | add n=20 | sw | hint_sw | Ongeza 20 kila mara. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| easy-00-en | easy | 0 | [3, 6, 12, 24] | mul n=2 | en | hint | Multiply by 2 each time. | pre-existing project text, reworded 16 December 2026 with user approval | not assigned | independent_english | not_reviewed |  |  |
| easy-00-sw | easy | 0 | [3, 6, 12, 24] | mul n=2 | sw | hint_sw | Zidisha kwa 2 kila mara. | pre-existing project text, reworded 16 December 2026 with user approval | not assigned | native_kiswahili | not_reviewed |  |  |
| easy-01-en | easy | 1 | [64, 32, 16, 8] | div n=2 | en | hint | Divide by 2 each time. | pre-existing project text | not assigned | independent_english | not_reviewed |  |  |
| easy-01-sw | easy | 1 | [64, 32, 16, 8] | div n=2 | sw | hint_sw | Gawanya kwa 2 kila mara. | pre-existing project text | not assigned | native_kiswahili | not_reviewed |  |  |
| easy-02-en | easy | 2 | [1, 3, 9, 27, 81] | mul n=3 | en | hint | Multiply by 3 each time. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| easy-02-sw | easy | 2 | [1, 3, 9, 27, 81] | mul n=3 | sw | hint_sw | Zidisha kwa 3 kila mara. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| easy-03-en | easy | 3 | [5, 10, 20, 40, 80] | mul n=2 | en | hint | Multiply by 2 each time. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| easy-03-sw | easy | 3 | [5, 10, 20, 40, 80] | mul n=2 | sw | hint_sw | Zidisha kwa 2 kila mara. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| easy-04-en | easy | 4 | [9, 18, 36, 72] | mul n=2 | en | hint | Multiply by 2 each time. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| easy-04-sw | easy | 4 | [9, 18, 36, 72] | mul n=2 | sw | hint_sw | Zidisha kwa 2 kila mara. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| easy-05-en | easy | 5 | [1, 1, 2, 3, 5] | fibonacci | en | hint | Add the previous two numbers. | pre-existing project text | not assigned | independent_english | not_reviewed |  |  |
| easy-05-sw | easy | 5 | [1, 1, 2, 3, 5] | fibonacci | sw | hint_sw | Jumlisha namba mbili zilizotangulia. | pre-existing project text | not assigned | native_kiswahili | not_reviewed |  |  |
| easy-06-en | easy | 6 | [1, 4, 9, 16] | square | en | hint | These are square numbers. | pre-existing project text | not assigned | independent_english | not_reviewed |  |  |
| easy-06-sw | easy | 6 | [1, 4, 9, 16] | square | sw | hint_sw | Hizi ni namba za mraba. | pre-existing project text | not assigned | native_kiswahili | not_reviewed |  |  |
| easy-07-en | easy | 7 | [5, 17, 29, 41, 53] | add n=12 | en | hint | Add 12 each time. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| easy-07-sw | easy | 7 | [5, 17, 29, 41, 53] | add n=12 | sw | hint_sw | Ongeza 12 kila mara. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| easy-08-en | easy | 8 | [12, 27, 42, 57] | add n=15 | en | hint | Add 15 each time. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| easy-08-sw | easy | 8 | [12, 27, 42, 57] | add n=15 | sw | hint_sw | Ongeza 15 kila mara. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| easy-09-en | easy | 9 | [90, 77, 64, 51] | sub n=13 | en | hint | Each number is 13 less than the one before. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| easy-09-sw | easy | 9 | [90, 77, 64, 51] | sub n=13 | sw | hint_sw | Punguza 13 kila mara. | Kiro AI, reworded in 6.11 | not assigned | native_kiswahili | not_reviewed |  |  |
| easy-10-en | easy | 10 | [110, 135, 160, 185, 210] | add n=25 | en | hint | Add 25 each time. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| easy-10-sw | easy | 10 | [110, 135, 160, 185, 210] | add n=25 | sw | hint_sw | Ongeza 25 kila mara. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| easy-11-en | easy | 11 | [4, 12, 36, 108] | mul n=3 | en | hint | Multiply by 3 each time. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| easy-11-sw | easy | 11 | [4, 12, 36, 108] | mul n=3 | sw | hint_sw | Zidisha kwa 3 kila mara. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| easy-12-en | easy | 12 | [400, 385, 370, 355] | sub n=15 | en | hint | Subtract 15 each time. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| easy-12-sw | easy | 12 | [400, 385, 370, 355] | sub n=15 | sw | hint_sw | Punguza 15 kila mara. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| easy-13-en | easy | 13 | [640, 632, 624, 616] | sub n=8 | en | hint | Subtract 8 each time. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| easy-13-sw | easy | 13 | [640, 632, 624, 616] | sub n=8 | sw | hint_sw | Punguza 8 kila mara. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| easy-14-en | easy | 14 | [120, 134, 148, 162] | add n=14 | en | hint | Add 14 each time. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| easy-14-sw | easy | 14 | [120, 134, 148, 162] | add n=14 | sw | hint_sw | Ongeza 14 kila mara. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| intermediate-00-en | intermediate | 0 | [1, 4, 16, 64] | mul n=4 | en | hint | Each number is 4 times the one before. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| intermediate-00-sw | intermediate | 0 | [1, 4, 16, 64] | mul n=4 | sw | hint_sw | Kila namba ni mara 4 ya namba iliyotangulia. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| intermediate-01-en | intermediate | 1 | [1250, 250, 50, 10] | div n=5 | en | hint | Divide by 5 each time. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| intermediate-01-sw | intermediate | 1 | [1250, 250, 50, 10] | div n=5 | sw | hint_sw | Gawanya kwa 5 kila mara. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| intermediate-02-en | intermediate | 2 | [2592, 432, 72, 12] | div n=6 | en | hint | Each number is the one before divided by 6. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| intermediate-02-sw | intermediate | 2 | [2592, 432, 72, 12] | div n=6 | sw | hint_sw | Kila namba ni namba iliyotangulia ikigawanywa kwa 6. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| intermediate-03-en | intermediate | 3 | [9, 16, 25, 36] | square | en | hint | These are square numbers. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| intermediate-03-sw | intermediate | 3 | [9, 16, 25, 36] | square | sw | hint_sw | Hizi ni namba za mraba. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| intermediate-04-en | intermediate | 4 | [25, 36, 49, 64] | square | en | hint | Each number is a whole number multiplied by itself. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| intermediate-04-sw | intermediate | 4 | [25, 36, 49, 64] | square | sw | hint_sw | Kila namba ni namba nzima iliyozidishwa kwa yenyewe. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| intermediate-05-en | intermediate | 5 | [81, 100, 121, 144] | square | en | hint | Look for square numbers: a number times itself. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| intermediate-05-sw | intermediate | 5 | [81, 100, 121, 144] | square | sw | hint_sw | Tafuta namba za mraba: namba mara yenyewe. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| intermediate-06-en | intermediate | 6 | [1, 8, 27, 64] | cube | en | hint | These are cube numbers: a whole number times itself, then times itself again. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| intermediate-06-sw | intermediate | 6 | [1, 8, 27, 64] | cube | sw | hint_sw | Hizi ni namba za mchemraba: namba nzima mara yenyewe, kisha mara yenyewe tena. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| intermediate-07-en | intermediate | 7 | [3, 4, 7, 11, 18, 29] | fibonacci | en | hint | Each number is the sum of the two numbers before it. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| intermediate-07-sw | intermediate | 7 | [3, 4, 7, 11, 18, 29] | fibonacci | sw | hint_sw | Kila namba ni jumla ya namba mbili zilizo kabla yake. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| intermediate-08-en | intermediate | 8 | [6, 7, 13, 20] | fibonacci | en | hint | Add the last two numbers to get the next one. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| intermediate-08-sw | intermediate | 8 | [6, 7, 13, 20] | fibonacci | sw | hint_sw | Jumlisha namba mbili za mwisho ili kupata inayofuata. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| intermediate-09-en | intermediate | 9 | [3, 4, 6, 9, 13] | growing_add first=1 delta=1 | en | hint | The added amount starts at 1 and grows by 1 each time. | Kiro AI, reworded in 6.11 (replaces the pre-existing hint) | not assigned | independent_english | not_reviewed |  |  |
| intermediate-09-sw | intermediate | 9 | [3, 4, 6, 9, 13] | growing_add first=1 delta=1 | sw | hint_sw | Kiasi kinachoongezwa huanza na 1, kisha huongezeka kwa 1 kila mara. | Kiro AI, reworded in 6.11 (replaces the pre-existing hint) | not assigned | native_kiswahili | not_reviewed |  |  |
| intermediate-10-en | intermediate | 10 | [5, 7, 10, 12, 15, 17] | alt_add x=2 y=3 | en | hint | Add 2, then add 3, and keep taking turns. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| intermediate-10-sw | intermediate | 10 | [5, 7, 10, 12, 15, 17] | alt_add x=2 y=3 | sw | hint_sw | Ongeza 2, kisha ongeza 3, na endelea kupokezana. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| intermediate-11-en | intermediate | 11 | [10, 14, 15, 19, 20, 24, 25, 29] | alt_add x=4 y=1 | en | hint | The amount added switches between 4 and 1, starting with 4. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| intermediate-11-sw | intermediate | 11 | [10, 14, 15, 19, 20, 24, 25, 29] | alt_add x=4 y=1 | sw | hint_sw | Kiasi kinachoongezwa hubadilishana kati ya 4 na 1, kuanzia na 4. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| intermediate-12-en | intermediate | 12 | [12, 17, 20, 25, 28, 33] | alt_add x=5 y=3 | en | hint | Start by adding 5, then add 3, and repeat. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| intermediate-12-sw | intermediate | 12 | [12, 17, 20, 25, 28, 33] | alt_add x=5 y=3 | sw | hint_sw | Anza kwa kuongeza 5, kisha ongeza 3, kisha rudia. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| intermediate-13-en | intermediate | 13 | [30, 37, 39, 46, 48] | alt_add x=7 y=2 | en | hint | Two different amounts are added in turn: 7 and 2. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| intermediate-13-sw | intermediate | 13 | [30, 37, 39, 46, 48] | alt_add x=7 y=2 | sw | hint_sw | Namba mbili tofauti huongezwa kwa zamu: 7 na 2. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| intermediate-14-en | intermediate | 14 | [40, 49, 54, 63, 68] | alt_add x=9 y=5 | en | hint | The steps go up by 9, then by 5, over and over. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| intermediate-14-sw | intermediate | 14 | [40, 49, 54, 63, 68] | alt_add x=9 y=5 | sw | hint_sw | Hatua hupanda kwa 9, kisha kwa 5, tena na tena. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| advanced-00-en | advanced | 0 | [3, 12, 48, 192] | mul n=4 | en | hint | Multiply by 4 each time. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| advanced-00-sw | advanced | 0 | [3, 12, 48, 192] | mul n=4 | sw | hint_sw | Zidisha kwa 4 kila mara. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| advanced-01-en | advanced | 1 | [1, 5, 25, 125, 625] | mul n=5 | en | hint | Each number is 5 times the one before. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| advanced-01-sw | advanced | 1 | [1, 5, 25, 125, 625] | mul n=5 | sw | hint_sw | Kila namba ni mara 5 ya namba iliyotangulia. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| advanced-02-en | advanced | 2 | [3, 18, 108, 648] | mul n=6 | en | hint | Multiply by 6 each time. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| advanced-02-sw | advanced | 2 | [3, 18, 108, 648] | mul n=6 | sw | hint_sw | Zidisha kwa 6 kila mara. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| advanced-03-en | advanced | 3 | [125, 216, 343, 512] | cube | en | hint | Think of cube numbers. For example, 2 times 2 times 2 is 8. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| advanced-03-sw | advanced | 3 | [125, 216, 343, 512] | cube | sw | hint_sw | Fikiria namba za mchemraba. Kwa mfano, 2 mara 2 mara 2 ni 8. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| advanced-04-en | advanced | 4 | [729, 1000, 1331, 1728] | cube | en | hint | Each number is a whole number cubed (times itself three times). | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| advanced-04-sw | advanced | 4 | [729, 1000, 1331, 1728] | cube | sw | hint_sw | Kila namba ni namba nzima iliyozidishwa yenyewe mara tatu: namba mara namba mara namba. | Kiro AI, reworded in 6.11 | not assigned | native_kiswahili | not_reviewed |  |  |
| advanced-05-en | advanced | 5 | [3, 5, 9, 15, 23, 33] | growing_add first=2 delta=2 | en | hint | The amount added starts at 2 and grows by 2 each time. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| advanced-05-sw | advanced | 5 | [3, 5, 9, 15, 23, 33] | growing_add first=2 delta=2 | sw | hint_sw | Kiasi kinachoongezwa huanza na 2, kisha huongezeka kwa 2 kila mara. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| advanced-06-en | advanced | 6 | [1, 4, 8, 13, 19, 26, 34] | growing_add first=3 delta=1 | en | hint | The first step adds 3, and each step adds 1 more than the step before. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| advanced-06-sw | advanced | 6 | [1, 4, 8, 13, 19, 26, 34] | growing_add first=3 delta=1 | sw | hint_sw | Hatua ya kwanza huongeza 3, na kila hatua huongeza 1 zaidi ya hatua iliyotangulia. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| advanced-07-en | advanced | 7 | [15, 22, 32, 45, 61] | growing_add first=7 delta=3 | en | hint | The gaps between numbers begin at 7 and grow by 3 each time. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| advanced-07-sw | advanced | 7 | [15, 22, 32, 45, 61] | growing_add first=7 delta=3 | sw | hint_sw | Mapengo kati ya namba huanza na 7 na huongezeka kwa 3 kila mara. | Kiro AI, reworded in 6.11 | not assigned | native_kiswahili | not_reviewed |  |  |
| advanced-08-en | advanced | 8 | [3, 7, 15, 31, 63] | mul_add m=2 n=1 | en | hint | Multiply by 2, then add 1. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| advanced-08-sw | advanced | 8 | [3, 7, 15, 31, 63] | mul_add m=2 n=1 | sw | hint_sw | Zidisha kwa 2, kisha ongeza 1. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| advanced-09-en | advanced | 9 | [2, 9, 23, 51, 107] | mul_add m=2 n=5 | en | hint | Multiply by 2 and then add 5 to get the next number. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| advanced-09-sw | advanced | 9 | [2, 9, 23, 51, 107] | mul_add m=2 n=5 | sw | hint_sw | Zidisha kwa 2 kisha ongeza 5 ili kupata namba inayofuata. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| advanced-10-en | advanced | 10 | [5, 17, 41, 89, 185] | mul_add m=2 n=7 | en | hint | Multiply the last number by 2, then add 7. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| advanced-10-sw | advanced | 10 | [5, 17, 41, 89, 185] | mul_add m=2 n=7 | sw | hint_sw | Zidisha namba ya mwisho kwa 2, kisha ongeza 7. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| advanced-11-en | advanced | 11 | [20, 49, 107, 223, 455] | mul_add m=2 n=9 | en | hint | Each time, multiply by 2, then add 9. | Kiro AI, reworded in 6.11 | not assigned | independent_english | not_reviewed |  |  |
| advanced-11-sw | advanced | 11 | [20, 49, 107, 223, 455] | mul_add m=2 n=9 | sw | hint_sw | Kila mara, zidisha kwa 2, kisha ongeza 9. | Kiro AI, reworded in 6.11 | not assigned | native_kiswahili | not_reviewed |  |  |
| advanced-12-en | advanced | 12 | [10, 22, 27, 39, 44] | alt_add x=12 y=5 | en | hint | Add 12, then add 5, and repeat. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| advanced-12-sw | advanced | 12 | [10, 22, 27, 39, 44] | alt_add x=12 y=5 | sw | hint_sw | Ongeza 12, kisha ongeza 5, kisha rudia. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| advanced-13-en | advanced | 13 | [85, 89, 104, 108, 123] | alt_add x=4 y=15 | en | hint | The added amount switches between 4 and 15, starting with 4. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| advanced-13-sw | advanced | 13 | [85, 89, 104, 108, 123] | alt_add x=4 y=15 | sw | hint_sw | Kiasi kinachoongezwa hubadilishana kati ya 4 na 15, kuanzia na 4. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| advanced-14-en | advanced | 14 | [30, 50, 57, 77, 84] | alt_add x=20 y=7 | en | hint | Take turns adding 20 and 7. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| advanced-14-sw | advanced | 14 | [30, 50, 57, 77, 84] | alt_add x=20 y=7 | sw | hint_sw | Ongeza 20 na 7 kwa zamu. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| expert-00-en | expert | 0 | [5, 10, 20, 35, 55] | growing_add first=5 delta=5 | en | hint | The amount added starts at 5 and grows by 5 each time. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| expert-00-sw | expert | 0 | [5, 10, 20, 35, 55] | growing_add first=5 delta=5 | sw | hint_sw | Kiasi kinachoongezwa huanza na 5, kisha huongezeka kwa 5 kila mara. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| expert-01-en | expert | 1 | [4, 6, 13, 25, 42] | growing_add first=2 delta=5 | en | hint | The first step adds 2, and each step adds 5 more than the step before. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| expert-01-sw | expert | 1 | [4, 6, 13, 25, 42] | growing_add first=2 delta=5 | sw | hint_sw | Hatua ya kwanza huongeza 2, na kila hatua huongeza 5 zaidi ya hatua iliyotangulia. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| expert-02-en | expert | 2 | [5, 8, 21, 44, 77] | growing_add first=3 delta=10 | en | hint | Start by adding 3. Each new step adds 10 more than the last one. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| expert-02-sw | expert | 2 | [5, 8, 21, 44, 77] | growing_add first=3 delta=10 | sw | hint_sw | Anza kwa kuongeza 3. Kila hatua mpya huongeza 10 zaidi ya iliyotangulia. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| expert-03-en | expert | 3 | [8, 11, 21, 38, 62] | growing_add first=3 delta=7 | en | hint | Start by adding 3. Each new step adds 7 more than the last one. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| expert-03-sw | expert | 3 | [8, 11, 21, 38, 62] | growing_add first=3 delta=7 | sw | hint_sw | Anza kwa kuongeza 3. Kila hatua mpya huongeza 7 zaidi ya iliyotangulia. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| expert-04-en | expert | 4 | [50, 56, 67, 83, 104] | growing_add first=6 delta=5 | en | hint | The amount added starts at 6, then goes up by 5 each step. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| expert-04-sw | expert | 4 | [50, 56, 67, 83, 104] | growing_add first=6 delta=5 | sw | hint_sw | Kiasi kinachoongezwa huanza na 6, kisha hupanda kwa 5 kila hatua. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| expert-05-en | expert | 5 | [70, 79, 96, 121, 154] | growing_add first=9 delta=8 | en | hint | First add 9. Then the added amount rises by 8 each time. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| expert-05-sw | expert | 5 | [70, 79, 96, 121, 154] | growing_add first=9 delta=8 | sw | hint_sw | Kwanza ongeza 9. Kisha kiasi kinachoongezwa hupanda kwa 8 kila mara. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| expert-06-en | expert | 6 | [5, 20, 50, 110, 230] | mul_add m=2 n=10 | en | hint | Multiply by 2, then add 10 to get the next number. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| expert-06-sw | expert | 6 | [5, 20, 50, 110, 230] | mul_add m=2 n=10 | sw | hint_sw | Zidisha kwa 2, kisha ongeza 10 ili kupata namba inayofuata. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| expert-07-en | expert | 7 | [0, 10, 50, 210, 850] | mul_add m=4 n=10 | en | hint | Multiply by 4, then add 10 each time. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| expert-07-sw | expert | 7 | [0, 10, 50, 210, 850] | mul_add m=4 n=10 | sw | hint_sw | Zidisha kwa 4, kisha ongeza 10 kila mara. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| expert-08-en | expert | 8 | [2, 7, 22, 67, 202] | mul_add m=3 n=1 | en | hint | Multiply by 3, then add 1. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| expert-08-sw | expert | 8 | [2, 7, 22, 67, 202] | mul_add m=3 n=1 | sw | hint_sw | Zidisha kwa 3, kisha ongeza 1. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| expert-09-en | expert | 9 | [2, 16, 58, 184, 562] | mul_add m=3 n=10 | en | hint | Multiply by 3, then add 10 each time. | Kiro AI, reworded in 6.11 | not assigned | independent_english | not_reviewed |  |  |
| expert-09-sw | expert | 9 | [2, 16, 58, 184, 562] | mul_add m=3 n=10 | sw | hint_sw | Zidisha kwa 3, kisha ongeza 10 kila mara. | Kiro AI, reworded in 6.11 | not assigned | native_kiswahili | not_reviewed |  |  |
| expert-10-en | expert | 10 | [1, 7, 37, 187, 937] | mul_add m=5 n=2 | en | hint | Multiply by 5, then add 2 to get the next number. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| expert-10-sw | expert | 10 | [1, 7, 37, 187, 937] | mul_add m=5 n=2 | sw | hint_sw | Zidisha kwa 5, kisha ongeza 2 ili kupata namba inayofuata. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| expert-11-en | expert | 11 | [3, 16, 42, 94, 198] | mul_add m=2 n=10 | en | hint | Multiply by 2, then add 10 each time. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| expert-11-sw | expert | 11 | [3, 16, 42, 94, 198] | mul_add m=2 n=10 | sw | hint_sw | Zidisha kwa 2, kisha ongeza 10 kila mara. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| expert-12-en | expert | 12 | [10, 20, 40, 50, 70] | alt_add x=10 y=20 | en | hint | Add 10, then add 20, and repeat. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| expert-12-sw | expert | 12 | [10, 20, 40, 50, 70] | alt_add x=10 y=20 | sw | hint_sw | Ongeza 10, kisha ongeza 20, kisha rudia. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| expert-13-en | expert | 13 | [20, 50, 60, 90, 100] | alt_add x=30 y=10 | en | hint | Take turns adding 30 and 10. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| expert-13-sw | expert | 13 | [20, 50, 60, 90, 100] | alt_add x=30 y=10 | sw | hint_sw | Ongeza 30 na 10 kwa zamu. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
| expert-14-en | expert | 14 | [90, 101, 119, 130, 148] | alt_add x=11 y=18 | en | hint | Add 11, then 18, then 11 again, taking turns. | Kiro AI | not assigned | independent_english | not_reviewed |  |  |
| expert-14-sw | expert | 14 | [90, 101, 119, 130, 148] | alt_add x=11 y=18 | sw | hint_sw | Ongeza 11, kisha 18, kisha 11 tena, kwa kupokezana. | Kiro AI | not assigned | native_kiswahili | not_reviewed |  |  |
