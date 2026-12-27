# Requirements Document

## Introduction

The Number Challenge in AfriMind currently serves one fixed set of 10 number-sequence puzzles. This milestone adds a structured difficulty system with five Difficulty Levels: Beginner, Easy, Intermediate, Advanced and Expert. After tapping Play, the player chooses a Difficulty_Level and then plays a Round of `TOTAL_QUESTIONS` puzzles for that level. Difficulty increases gradually from Beginner to Expert and also within each Round.

The feature preserves the working prototype: the 10-question Round, hints, answer feedback, scoring, results and replay keep their current behavior. The UI stays built in code, text is bilingual (English and Kiswahili) through `_tr(key)`, the layout is portrait and touch-first, and play is fully offline. The selected level is not saved between sessions. Word and Memory remain disabled "coming soon" stubs and are out of scope. No accounts, cloud services, ads, analytics or payments are added.

This is a planning milestone. The spec documents define the work, and no game scripts, scenes, project settings or assets are changed until the user approves implementation.

**Revision v2 (24 December 2026).** The user approved a controlled revision of the difficulty rubric and of the content-quality rules, based on the analytical report "Puzzle Difficulty Calibration - Google Gemini.pdf". The report is advice, not authority. Its claims were checked against the code in task 6.9. The revision adds criteria 1.7, 2.15 to 2.22 (and 2.23 to 2.27, added for task 6.16, and 2.28 to 2.30, added for task 6.17), 3.17 to 3.20, 7.7 and 13.9 to 13.12, and marks criteria 2.10 and 2.13 as superseded. Superseded text is kept for traceability.

## Glossary

- **AfriMind**: The bilingual number-puzzle game application.
- **Number_Challenge**: The game mode in which the player answers multiple-choice number-sequence puzzles.
- **Difficulty_Level**: One of five values, in increasing order of difficulty: `beginner`, `easy`, `intermediate`, `advanced`, `expert`.
- **Level_Screen**: The screen shown after the player taps Play, on which the player chooses a Difficulty_Level.
- **Selected_Level**: The Difficulty_Level chosen on the Level_Screen for the current Round.
- **Puzzle**: A data dictionary with the keys `q` (question display text), `terms` (array of integer sequence terms), `a` (integer correct answer), `o` (array of four answer options), `hint` and `hint_sw` (English and Kiswahili hints), `d` (integer difficulty rating from 1 to 20) and `rule` (a Rule_Spec).
- **Puzzle_Bank**: The data collection of Puzzles grouped by Difficulty_Level, stored as static GDScript constants in `scripts/puzzle_bank.gd`.
- **Round**: One play-through of `TOTAL_QUESTIONS` Puzzles at the Selected_Level.
- **Results_Screen**: The final view of a Round that shows the score and message.
- **Home_Screen**: The first screen, listing Play, Word, Memory, How to Play, Settings and About.
- **Language**: The active language, `en` (English) or `sw` (Kiswahili).
- **Round_Builder**: The UI-free logic that selects and orders the Puzzles for a Round.
- **Rule_Spec**: A machine-readable dictionary `{"id": <String>, ...integer parameters}` stored in a Puzzle's `rule` field. The `id` names a sequence rule and the parameters are the integers that rule needs.
- **Puzzle validator**: The UI-free static functions in `scripts/puzzle_bank.gd` that check one Puzzle or the whole bank and return a list of Validation_Errors. The validator is separate from the bank data and from Round_Builder.
- **Validation_Error**: A dictionary with the keys `code` (a string error code), `level` (level name or empty string), `index` (position in the level pool or -1), `field` (the key that failed, for example `terms` or `rule.n`) and `message` (developer-facing English text, not shown to players).
- **Rubric_Rating**: The difficulty rating computed from `terms` and `rule` by `rubric_rating(terms, rule)` using the single rubric in `design.md`. From the v2 revision the rubric also reads the Next_Term.
- **Next_Term**: The value returned by `compute_next_term(terms, rule)` for a Puzzle whose `terms` follow its `rule`.
- **Near_Duplicate**: A pair of Puzzles that match one of the near-duplicate signatures defined in `design.md` ("Near-duplicate detection").
- **Family_Nudge**: An approved English or Kiswahili hint phrase for one rule id, listed in `design.md`, that points to the pattern without stating the rule parameters.
- **Hint lint warning**: A warning returned by `lint_hints`, with a code starting `HINT_`. It is not a Validation_Error.
- **Math validation**: The part of the Puzzle validator that checks `a` against the Rule_Spec using only `terms` and `rule`. It does not check that hint text is accurate.
- **Instruction_Label**: The label on the game screen that shows "Find the missing number in the sequence."

## Requirements

### Requirement 1: Level Selection Screen After Play

**User Story:** As a player, I want to choose a difficulty level before a round starts, so that I can play puzzles that suit my skill.

#### Acceptance Criteria

1. WHEN the player taps Play on the Home_Screen, THE AfriMind SHALL show the Level_Screen instead of starting a Round.
2. THE Level_Screen SHALL offer exactly five choices in this order: Beginner, Easy, Intermediate, Advanced and Expert.
3. WHEN the player chooses a Difficulty_Level on the Level_Screen, THE AfriMind SHALL start a Round at that Difficulty_Level.
4. WHEN the player taps HOME on the Level_Screen, THE AfriMind SHALL show the Home_Screen.
5. THE Level_Screen SHALL show a short description of each Difficulty_Level.
6. THE Level_Screen SHALL NOT mark any Difficulty_Level as locked, so that every level is playable at any time.
7. THE description of each Difficulty_Level SHALL name only rule families that the shipped Puzzle_Bank uses at that level, in both Languages, and SHALL be revised when the rule families at that level change.

### Requirement 2: Level-Appropriate Puzzles and Round Selection

**User Story:** As a player, I want each level to contain puzzles of matching difficulty, so that difficulty grows gradually from Beginner to Expert.

#### Acceptance Criteria

1. THE Puzzle_Bank SHALL contain at least `PUZZLES_PER_LEVEL` Puzzles for each of the five Difficulty_Levels, where `PUZZLES_PER_LEVEL` is 15, for a total of at least 75 Puzzles, while each Round continues to use `TOTAL_QUESTIONS` Puzzles. (Amended 24 December 2026: criterion 2.20 requires exactly `PUZZLES_PER_LEVEL` Puzzles per level in the shipped Puzzle_Bank.)
2. WHEN a Round starts, THE Round_Builder SHALL select `TOTAL_QUESTIONS` distinct Puzzles from the Puzzle_Bank entries for the Selected_Level.
3. THE Round_Builder SHALL order the Puzzles of a Round from easier to harder, using a difficulty rating stored with each Puzzle.
4. THE Round_Builder SHALL NOT select a Puzzle from a Difficulty_Level other than the Selected_Level.
5. THE Puzzle_Bank SHALL define the sequence rules used at each Difficulty_Level so that Beginner uses single-step rules, and each higher Difficulty_Level uses rules that are at least as complex as the level below it.
6. WHEN the player starts another Round at the same Difficulty_Level, THE Round_Builder SHALL apply the same selection rules as in criterion 2.2.
7. THE Puzzle_Bank SHALL place each pre-existing Puzzle that remains in the Puzzle_Bank in the Difficulty_Level given by the difficulty-rating rubric in `design.md`, and SHALL NOT distribute them by position in the old list. This classification and the `d` values of these Puzzles are provisional until the complete bank of 75 Puzzles has been authored and reviewed.
8. THE Puzzle_Bank SHALL set `d` for every Puzzle with one difficulty-rating rubric that is the same at all five Difficulty_Levels, and `rubric_rating(terms, rule)` SHALL return the `d` of every shipped Puzzle.
9. THE AfriMind SHALL NOT define or use a combined rule identifier in this milestone. Expert Puzzles SHALL use `growing_add` with varied parameters and more challenging `mul_add` and `alt_add` Puzzles, and any combined rule SHALL be introduced only after it has a precise mathematical definition in the rule table and independent support in `compute_next_term` and `check_terms_follow_rule`.
10. **Superseded on 24 December 2026 by criteria 2.15 to 2.18 (rubric v2). The v1 text below is kept for traceability and is no longer tested.** THE rubric SHALL set `d` as a rule-family tier base plus at most three modifier points, with every rating from 1 to 20, and THE automated tests SHALL check that every rating is within bounds, that with the same rule id and the same number of displayed terms a larger rule parameter or a larger largest displayed term never lowers a rating, that the number of displayed terms changes only the Length modifier, that `rubric_rating(terms, rule)` equals `d` for every shipped Puzzle, and that the shipped ratings progress across the five Difficulty_Levels without clustering.
11. THE AfriMind SHALL NOT treat agreement between `d` and `rubric_rating` as proof of good difficulty calibration, and SHALL record a human review of a representative sample of at least 5 Puzzles per Difficulty_Level in `docs/difficulty-review.md`, made by a reviewer who did not write the Puzzle, including the lowest-rated and highest-rated Puzzle of each level and every rule id in use.
12. THE difficulty review record SHALL NOT name a reviewer or contain a verdict until that review has taken place, and IF more than 20 percent of the sampled Puzzles of a level are judged misplaced, THEN work SHALL stop, the evidence SHALL be reported, and explicit approval SHALL be requested, and the rubric constants SHALL NOT be changed by the review.
13. **Superseded on 24 December 2026 by criteria 2.15 and 2.16 (rubric v2 has no Length modifier and never reads `terms.size()`). The v1 text below is kept for traceability.** IN the rubric, `rule.n`, `rule.m`, `rule.x`, `rule.y`, `rule.first` and `rule.delta` SHALL mean the integer parameters stored in the Puzzle's `rule` dictionary, the number of displayed terms SHALL be `terms.size()` (4 to 8), and a condition such as `rule.n >= 11` SHALL refer to the rule parameter and SHALL NOT refer to `terms.size()`. The rubric SHALL use `terms.size()` only for the Length modifier, which adds 1 point when exactly 4 terms are displayed.
14. THE rubric constants SHALL be frozen when initial calibration (task 6.5) completes, whether or not its one permitted adjustment was used, and an unused adjustment SHALL NOT be treated as permission for a later change. No task after initial calibration SHALL change a rubric constant without explicit approval, a revised Spec and an approved recalibration procedure. That procedure SHALL, in this order: validate the bank's structural and rule correctness with zero errors before the change; change the approved constants once; recalculate and store all 75 ratings; run the complete `validate_bank()` with zero errors, including the rating-band and 15-per-level checks, and the test that `rubric_rating` equals `d`; run the full calibration report, the real `RoundBuilder` checks and the dependent tests; and then reset every affected difficulty-review row to `not_reviewed` and repeat the required human reviews. The procedure SHALL NOT run `validate_bank()` or the rating agreement test between the constants change and the recalculation of the stored ratings. (Amended 24 December 2026: the one approved change under this criterion is the rubric v2 revision in criterion 2.19.)
15. THE rubric (v2) SHALL set the tier base from the decision table in `design.md` ("Rubric v2"), which reads only `rule.id`, the rule parameters, `terms[0]`, `terms[1]`, `max_term` and the Next_Term, and which assigns exactly one tier base from 1, 5, 9, 13 and 17 to every combination of rule id, parameters and `terms` that passes the Math validation.
16. THE rubric (v2) SHALL add 1 point for each true modifier among Messy parameter, Large answer and Non-round answer, as defined in `design.md`, for at most 3 points, SHALL NOT read `terms.size()`, `a`, `q`, `o`, `hint` or `hint_sw`, and `rubric_rating(terms, rule)` SHALL return -1 when `terms` is malformed, the rule id is unknown, a parameter is missing, extra, non-integer or out of range, a term breaks the rule, or `compute_next_term` fails.
17. THE automated tests SHALL check that every valid rating is from 1 to 20 and equals its tier base plus 0 to 3 points inside that tier's band (Property 13), that the tier base and the Large answer modifier never fall in the directions stated in Property 14, that `terms.size()` never changes a rating (Property 15), that the v2 worked examples give their stated `d`, that `rubric_rating(terms, rule)` equals `d` for every shipped Puzzle, and that the shipped ratings progress across the five Difficulty_Levels without clustering.
18. THE automated tests SHALL check each known non-monotonic boundary listed in `design.md` as an example test with its exact ratings, so that a fall in rating that is not on that list fails a test.
19. THE rubric v2 revision SHALL be recorded as approved by the user on 24 December 2026, based on the report "Puzzle Difficulty Calibration - Google Gemini.pdf", SHALL be applied once by task 6.11 in the order set out in "Rubric change control" in `design.md`, and the v2 constants SHALL be frozen when task 6.11 completes, under the same change control as criterion 2.14.
20. THE shipped Puzzle_Bank SHALL contain exactly `PUZZLES_PER_LEVEL` Puzzles for each Difficulty_Level, and `validate_bank()` called with its default arguments SHALL report `TOO_FEW_PUZZLES` or `TOO_MANY_PUZZLES` for any other count. Tests MAY pass explicit minimum and maximum counts to check banks of other sizes.
21. THE difficulty review record SHALL contain, for each sampled Puzzle, its `answer` and `alt_interpretations`, and for each review the reviewer, the reviewer's mathematics confidence, the solving time, the number of wrong attempts, the verdict, the comments and the date, and THE sample SHALL be chosen with the selection order and tie-breaks in `design.md`.
22. THE difficulty review SHALL be planned with three to five reviewers of different mathematics confidence. A sampled Puzzle SHALL count as misplaced when at least half of its recorded verdicts are not `appropriate`. IF fewer than three reviewers are available, THEN the shortfall SHALL be reported and explicit approval SHALL be requested before gate 4b is passed.
23. (Added for task 6.16.) THE detailed Reviews table in `docs/difficulty-review.md` SHALL be the only authoritative record of individual difficulty reviews, and the `reviewers` column of the sample table SHALL be only a summary of the distinct reviewers recorded for that sample in the Reviews table. Reviewer names SHALL be compared after removing leading and trailing whitespace and ignoring case. The summary SHALL use `;` as its only separator. WHERE the summary and the Reviews table disagree, THE Reviews table SHALL govern and the disagreement SHALL be reported as an error. The author of a sample SHALL be read from the sample-table row with the same id as the review row's `sample_id`, and the Reviews table SHALL NOT gain an author column. The validation SHALL NOT rewrite either table.
24. (Added for task 6.16.) THE difficulty review validation SHALL report an error for each of these, naming the sample and the reviewer: a reviewer in the summary with no review row; a review row whose reviewer is missing from the summary; the same reviewer twice for one sample; a blank or whitespace-only reviewer; a reviewer that is `not assigned` or `not recorded`; and a reviewer who is the author of that Puzzle (names compared as in criterion 2.23).
25. (Added for task 6.16.) THE difficulty review validation SHALL require at least three distinct, valid reviewers who are not the author for every sampled Puzzle, counted only from the Reviews table. Duplicate rows by one reviewer, the author, and blank, `not assigned` and `not recorded` names SHALL NOT count, and none of these SHALL appear as a valid reviewer in the summary. The number of valid reviewers SHALL NOT be capped: three to five is a planning target (criterion 2.22), and more than five SHALL NOT be an error. A count below three SHALL be accepted only for a sample that has a complete approved exception recorded in the `tasks.md` Notes ("Reviewer-count exceptions"), with the sample id, the Puzzle's `puzzle_terms`, the approved reviewer count (1 or 2), the reason and an approval reference. An incomplete, ambiguous or missing exception SHALL be reported as an unapproved shortfall. No exception SHALL be created, inferred or assumed by the validation or by the task that implements it. THE sample's `review_status` SHALL be `reviewed` if and only if its Reviews rows satisfy criteria 2.23 to 2.26 and the count rule above (at least three valid reviewers, or a complete approved exception for one or two), with no invalid or duplicate identity, no summary mismatch and no stale Puzzle data, and SHALL be `not_reviewed` otherwise. Invalid or duplicate rows SHALL NOT count toward the total. The validation SHALL report a status that disagrees with the rows and SHALL NOT change it.
26. (Added for task 6.16.) FOR every sample row, THE difficulty review validation SHALL resolve the row to its Puzzle in `PuzzleBank.BANK` by `level` and `index` and SHALL report an error unless `puzzle_terms` equals `terms` in value and order, `rule` equals the rule id and every rule parameter (same parameters, same values, no extra and none missing), `answer` equals `a`, and `d` equals `d`. A missing, malformed or extra value SHALL be reported as an error and SHALL NOT be repaired, ignored or treated as a match. The recorded values SHALL NOT be used to change `BANK`.
27. (Added for task 6.16.) THE difficulty review validation SHALL also report an error for a duplicate sample id, a sample id that does not match its `level` and `index`, a sample that is not in `BANK`, a review row whose `sample_id` matches no sample row, and a sample set that differs from the one given by the selection order and tie-breaks in `design.md` (criterion 2.21). THE validation SHALL re-derive that set independently from `BANK` and compare it with the actual sample, so a hand-chosen sample that meets only criterion 2.11 (at least 5 Puzzles per level, the lowest-rated and highest-rated Puzzle of each level, and every rule id in use) SHALL NOT pass. THE validation SHALL be deterministic and read-only, SHALL return every error it finds as structured data that names the sample, the reviewer or the field, and SHALL NOT enter a reviewer, a date, a verdict or an approval, or mark any review as passed or complete.
28. (Added for task 6.17.) A sample's author identity SHALL be valid only when, after removing leading and trailing whitespace and ignoring case, it is not empty, not `not recorded` and not `not assigned`. No other value SHALL be rejected as a placeholder. THE difficulty review validation SHALL report a blank author cell as `FIELD_MISSING` (and no second error for the same cell), and an author of `not recorded` or `not assigned` as `AUTHOR_IDENTITY_INVALID`, each naming the sample and the field `author`. THE validation SHALL NOT replace, normalize in place or repair the stored value.
29. (Added for task 6.17, refines criterion 2.25.) A reviewer SHALL count toward the required number of independent reviewers only when the author identity of that sample is valid, because independence cannot be established from an unknown author. WHERE the author identity is not valid, THE verified independent-reviewer count SHALL be 0, `REVIEWER_COUNT_SHORT` SHALL be reported once for that sample, and the reviewer-row errors and summary mismatches SHALL still be reported. A complete approved exception (criterion 2.25) SHALL lower only the required count. It SHALL NOT make an invalid author identity valid and SHALL NOT add to the verified count. Review rows SHALL NOT be discarded or altered.
30. (Added for task 6.17, extends criteria 2.25 and 2.27.) A sample's `review_status` SHALL be `reviewed` only when no error other than `STATUS_REVIEWED_INVALID` and `STATUS_NOT_REVIEWED_COMPLETE` is reported for that sample, whatever its kind: author identity, field, structural, selection, puzzle data, reviewer, summary, count or exception. The validation SHALL report `STATUS_REVIEWED_INVALID` otherwise and SHALL NOT change the status.

### Requirement 3: Puzzle Data Validity and Verifiable Rules

**User Story:** As a content author, I want every puzzle to be valid and unambiguous, so that players always get a fair question.

#### Acceptance Criteria
1. THE Puzzle_Bank SHALL define every Puzzle with the keys `q`, `terms`, `a`, `o`, `hint`, `hint_sw`, `d` and `rule`, where `terms` is an array of integers, `q` is display text only, `d` is an integer from 1 to 20 inside the rating band of the Puzzle's Difficulty_Level and `rule` is a Rule_Spec.
2. THE Puzzle_Bank SHALL define `a` as an integer that appears exactly once in `o`.
3. THE Puzzle_Bank SHALL define `o` with exactly four distinct integers.
4. THE Puzzle_Bank SHALL define a `hint` and `hint_sw` that explain the sequence rule without stating the answer.
5. THE Puzzle_Bank SHALL define each Puzzle so that its Rule_Spec, applied to `terms`, produces `a`.
6. THE Puzzle_Bank SHALL contain no two Puzzles with the same `terms` within one Difficulty_Level.
7. THE Puzzle_Bank SHALL contain content that is age-appropriate and culturally relevant to African learners.
8. THE Math validation SHALL compute the expected next term using only `terms` and `rule`, SHALL compare it with `a`, and SHALL NOT read `q`, `o`, `hint` or `hint_sw` to compute it.
9. THE Math validation SHALL confirm that every term in `terms` after the seed terms follows the Rule_Spec, so that `terms` and `rule` agree.
10. IF a Rule_Spec has an unknown identifier, a missing parameter, an extra parameter, a non-integer parameter or a parameter outside its allowed range, THEN THE Puzzle validator SHALL report a Validation_Error with the code `UNKNOWN_RULE`, `MISSING_PARAM`, `EXTRA_PARAM`, `NON_INTEGER_PARAM` or `PARAM_OUT_OF_RANGE` respectively, SHALL NOT compute a next term for that Puzzle, and SHALL NOT stop or raise a script error.
11. IF `terms` is not an array of integers, has fewer than 4 or more than 8 elements, or has a value whose absolute value exceeds 1,000,000, THEN THE Puzzle validator SHALL report a Validation_Error with code `MALFORMED_TERMS`.
12. THE Puzzle validator SHALL check that `q` is exactly equal to the string returned by `format_question(terms)` for this milestone, by string comparison only, and SHALL NOT read numbers from `q`.
13. THE Puzzle validator SHALL return all Validation_Errors it finds for a Puzzle or a bank as an array, and SHALL return an empty array when there are none.
14. THE Math validation SHALL NOT be treated as proof that `hint` or `hint_sw` is accurate. THE AfriMind SHALL check hint accuracy separately, as set out in Requirement 13.
15. THE Puzzle validator, `lint_hints` and `rubric_rating` SHALL be read-only: they SHALL NOT modify, coerce, sort, repair or fill in any field of a Puzzle, a bank or an argument, and SHALL return the same result when called twice on the same input.
16. THE Puzzle validator SHALL report only Validation_Errors, and `lint_hints` SHALL report only hint lint warnings. A hint lint warning SHALL NOT appear in the result of `validate_puzzle` or `validate_bank`, and a Validation_Error SHALL NOT appear in the result of `lint_hints`.
17. IF a Puzzle with rule id `alt_add`, `growing_add` or `mul_add` has fewer than 5 elements in `terms`, THEN THE Puzzle validator SHALL report a Validation_Error with code `TOO_FEW_TERMS` and field `terms`, and SHALL still run the Math validation for that Puzzle.
18. IF two Puzzles in a bank are Near_Duplicates under the signatures and comparison scope in `design.md`, THEN `validate_bank` SHALL report one Validation_Error with code `NEAR_DUPLICATE` on the later Puzzle of the pair, naming the earlier Puzzle in the message, and SHALL NOT report `NEAR_DUPLICATE` for a pair that it reports as `DUPLICATE_TERMS`.
19. THE Puzzle validator SHALL check the shape of `terms` and the structure of `rule` independently, SHALL report `MALFORMED_TERMS` when `rule` is missing, is not a Dictionary or is malformed, SHALL report each error once, and SHALL do so without engine errors and without repairing or coercing any value.
20. THE shipped Puzzle_Bank SHALL satisfy the answer-option rules in `design.md` ("Answer options"), checked by required shipped-bank tests: `o` sorted ascending, no displayed term in `o`, the correct-answer index spread within the stated shares, a distractor that shares the last digit of `a` when `a` has two or more digits, and no distractor farther from `a` than the stated distance. Whether each distractor is a plausible learner mistake SHALL be a human review item.

### Requirement 4: Maintainable Puzzle Data Separate From UI

**User Story:** As a maintainer, I want puzzle data to be easy to extend and separate from gameplay code, so that adding puzzles or levels does not require changing UI logic.

#### Acceptance Criteria

1. THE AfriMind SHALL store the Puzzle_Bank as data, separate from the screen-building and answer-handling code.
2. WHEN a Puzzle is added to a Difficulty_Level in the Puzzle_Bank, THE AfriMind SHALL include it in Round selection for that level without any change to UI code.
3. THE AfriMind SHALL use a single implementation of question display, answer handling, scoring and results for all Difficulty_Levels.
4. THE Round_Builder SHALL contain no UI code, so that other game modes can reuse it.
5. THE AfriMind SHALL provide a way to check the Puzzle_Bank against the rules in Requirement 3 without starting the game screens.
6. THE AfriMind SHALL define the Puzzle_Bank data as static GDScript constants, SHALL load no puzzle data from files at run time, and SHALL contain no UI code, node references or `_tr` calls in `scripts/puzzle_bank.gd` or `scripts/round_builder.gd`.
7. THE AfriMind SHALL keep puzzle data, mathematical rule definitions, validation and hint linting together in `scripts/puzzle_bank.gd`, Round selection and Round logic in `scripts/round_builder.gd`, and screens and UI interaction in `scripts/main.gd`, and SHALL NOT create `scripts/puzzle_validator.gd`.

### Requirement 5: Consistent Gameplay Loop Across All Levels

**User Story:** As a player, I want the existing gameplay loop to work the same at every level, so that I get familiar feedback and scoring.

#### Acceptance Criteria

1. WHEN the player selects a correct answer, THE AfriMind SHALL increase the score by 1 and show positive feedback.
2. WHEN the player selects a wrong answer, THE AfriMind SHALL show the correct answer and an encouraging message.
3. WHEN the player has answered a Puzzle, THE AfriMind SHALL lock the answer buttons and enable the Next button.
4. WHILE the player has not answered the current Puzzle, THE AfriMind SHALL keep the Next button disabled.
5. WHEN the player answers the last Puzzle of a Round and taps the final Next button, THE AfriMind SHALL show the Results_Screen with the score out of `TOTAL_QUESTIONS`.
6. THE AfriMind SHALL read the Round length from `TOTAL_QUESTIONS` at every Difficulty_Level.
7. THE AfriMind SHALL show the hint for each Puzzle in the active Language.

### Requirement 6: Level Context, Replay and Change Level

**User Story:** As a player, I want to know which level I am playing and to replay or change level at the end, so that I can keep practising or try a different challenge.

#### Acceptance Criteria

1. WHILE a Round is in progress, THE AfriMind SHALL show the name of the Selected_Level on the game screen.
2. WHILE the Results_Screen is shown, THE AfriMind SHALL show the name of the Selected_Level.
3. WHEN the player taps Play Again on the Results_Screen, THE AfriMind SHALL start a new Round at the same Selected_Level.
4. THE Results_Screen SHALL offer a way to return to the Level_Screen to choose a different Difficulty_Level.
5. WHEN the player taps HOME during a Round, THE AfriMind SHALL show the Home_Screen.
6. WHEN a new Round starts, THE AfriMind SHALL reset `question_index`, `score` and `answered` to their starting values.
7. WHEN the Results_Screen is shown, THE AfriMind SHALL show the existing score-based message, using the same score thresholds at every Difficulty_Level.

### Requirement 7: Bilingual English and Kiswahili Support

**User Story:** As a Kiswahili-speaking player, I want the level choices and messages in my language, so that I can use the whole feature in Kiswahili.

#### Acceptance Criteria

1. THE AfriMind SHALL provide every new user-visible string in both English and Kiswahili.
2. WHEN the player toggles the Language, THE AfriMind SHALL update all visible Level_Screen text to the new Language.
3. WHEN the player toggles the Language during a Round, THE AfriMind SHALL update the Selected_Level name and the current Puzzle hint to the new Language without changing the current Puzzle or score.
4. THE Level_Screen SHALL display Kiswahili text without clipping, overlap or truncation.
5. IF a localization key is missing for the active Language, THEN THE AfriMind SHALL show the key text instead of an empty label.
6. THE AfriMind SHALL use consistent Kiswahili terms for the five Difficulty_Level names and mark each new Kiswahili string as pending native-speaker review until Requirement 11 is met.
7. THE AfriMind SHALL use the Kiswahili terms chosen in the user's review edits of 24 December 2026, `fumbo` (plural `mafumbo`) for puzzle and `kidokezo` for hint, in all new and revised Kiswahili text, and SHALL mark that text as pending native-speaker review.

### Requirement 8: Touch-Friendly Portrait Level Screen

**User Story:** As a player on a phone, I want the level screen to be easy to use by touch, so that I can pick a level without mis-taps.

#### Acceptance Criteria

1. THE Level_Screen SHALL display each Difficulty_Level button at a minimum height of 58 px.
2. THE Level_Screen SHALL display the HOME and language controls at a minimum height of 44 px.
3. THE Level_Screen SHALL lay out its controls with containers so that all five choices remain reachable at portrait sizes from 540x960 to taller screens.
4. IF the five choices and their descriptions do not fit the screen height, THEN THE Level_Screen SHALL provide vertical scrolling.
5. THE Level_Screen SHALL respond to both touch and mouse input.
6. THE Level_Screen SHALL use the colors, spacing and button styles defined in `docs/design-system.md`.
7. THE Level_Screen SHALL mark at most one button as the primary gold button.
8. THE Level_Screen SHALL NOT rely on color alone to tell Difficulty_Levels apart.

### Requirement 9: Offline-First Prototype Scope

**User Story:** As a maintainer, I want the change to stay inside the project's offline, prototype scope, so that nothing else in the game breaks.

#### Acceptance Criteria

1. THE AfriMind SHALL run the Level_Screen and all Rounds with no network access.
2. THE AfriMind SHALL NOT include accounts, cloud services, advertisements, analytics or payments.
3. THE AfriMind SHALL keep the Word and Memory entries on the Home_Screen as disabled "coming soon" buttons.
4. THE AfriMind SHALL NOT save the Selected_Level or any Round result to disk.
5. WHEN the application starts, THE AfriMind SHALL show the Home_Screen first.
6. THE AfriMind SHALL add no third-party addons, shared theme resources, reusable UI components or shared `ui_tokens.gd`.
7. THE AfriMind SHALL keep screens and UI interactions in `scripts/main.gd` and SHALL keep puzzle data and Round logic in `scripts/puzzle_bank.gd` and `scripts/round_builder.gd`.
8. THE AfriMind SHALL update `coding-standards.md`, `product.md`, `structure.md`, `tech.md` and `docs/design-system.md` only after the implementation is complete and verified, and SHALL NOT edit them before then.

### Requirement 10: Accurate How to Play and About Text

**User Story:** As a player, I want the How to Play and About dialogs to describe the game as it now works, so that I am not misled about the round.

#### Acceptance Criteria

1. THE How to Play dialog SHALL state in both Languages that the player chooses a level, answers `TOTAL_QUESTIONS` number-sequence puzzles with four options each, earns 1 point per correct answer and may use the hint.
2. THE About dialog SHALL describe AfriMind accurately in both Languages, including that the Number_Challenge has five levels and rounds of `TOTAL_QUESTIONS` puzzles.
3. THE AfriMind SHALL insert the round length into these texts from `TOTAL_QUESTIONS` and SHALL NOT hardcode the number 10.
4. THE AfriMind SHALL provide these texts through `_tr(key)` in both Languages.
5. THE AfriMind SHALL keep the existing 420x220 dialog dimensions for How to Play and About.
6. THE AfriMind SHALL be tested at those dimensions in English and in Kiswahili, and the test record SHALL state for each dialog and Language whether the text fits or needs scrolling.
7. IF a dialog text does not fit at 420x220 in either Language, THEN the exact issue (dialog, Language, the text and which part is cut off or needs scrolling) SHALL be reported and approval SHALL be requested before any dialog dimension is changed.

### Requirement 11: Kiswahili Native-Speaker Review Before Release

**User Story:** As a maintainer, I want a native Kiswahili speaker to review the new text, so that the Kiswahili is natural and correct before release.

#### Acceptance Criteria

1. THE release checklist SHALL require a native Kiswahili speaker to review every new Kiswahili string added by this feature before release.
2. THE review SHALL cover the level names "Ya Juu" (Advanced) and "Mtaalamu" (Expert), all five level descriptions and the new How to Play and About text.
3. THE review SHALL cover the `hint_sw` text of every new Puzzle.
4. THE release SHALL NOT be marked ready while any reviewed string is marked as needing change, or while the review has not been done.
5. THE AfriMind SHALL record the review status and any requested wording changes in the spec's `tasks.md` notes.

### Requirement 12: Reliable Instruction Label

**User Story:** As a player, I want the instruction line to appear on the puzzle screen in my language, so that I know what to do.

#### Acceptance Criteria

1. WHEN a Puzzle is shown, THE Instruction_Label SHALL display the instruction text in the active Language.
2. WHEN the player toggles the Language, THE Instruction_Label SHALL update to the new Language.
3. IF investigation confirms that the existing node-path lookup of the Instruction_Label returns no node, THEN THE AfriMind SHALL refer to the Instruction_Label through a script-level variable instead of a node path.
4. THE AfriMind SHALL change the Instruction_Label code only after the investigation in criterion 3 has confirmed the fault by observation.

### Requirement 13: Hint Quality Gates

**User Story:** As a learner, I want every hint to describe the real rule in clear English or Kiswahili, so that hints help me instead of misleading me.

#### Acceptance Criteria

1. THE `lint_hints` function SHALL return hint lint warnings with codes `HINT_CONTAINS_ANSWER` (a hint contains `a` as a standalone number) and `HINT_MISSING_PARAM` (a hint omits a rule parameter that a reader needs), and SHALL NOT return Validation_Errors. THE `lint_hints` function SHALL return no warning for a hint value that is not a `String`, is empty, or is whitespace only, because `validate_puzzle` reports that value as `BAD_HINT`. (Amended 24 December 2026: criteria 13.9 to 13.12 refine when these warnings are raised.)
2. THE shipped Puzzle_Bank SHALL produce zero hint lint warnings, with no allow-list of exceptions.
3. THE AfriMind SHALL record a human review of every `hint` and every `hint_sw` in `docs/hint-review.md` against the Puzzle's `terms` and `rule`, checking that the hint describes the same rule and parameters, does not state the answer, and suits the Difficulty_Level.
4. THE review of each English `hint` SHALL be done by a person other than the person who wrote it, and the record SHALL name both persons.
5. THE review of each `hint_sw` SHALL be done by a native Kiswahili speaker, as required by Requirement 11.
6. THE AfriMind SHALL NOT record a hint as reviewed, or name a reviewer, unless that review has actually taken place.
7. THE release SHALL NOT be marked ready until the review record contains a passing result for both hints of all 75 Puzzles.
8. THE review record SHALL have one row for each Puzzle and Language, with fields that identify the Puzzle (`id`, `level`, `index`, `puzzle_terms`, `rule`), the Language and field (`language`, `field`), the reviewed text (`hint_text`), the people involved (`author`, `reviewer`, `reviewer_type`) and the outcome (`review_status`, `review_date`, `comments`).
9. WHEN `a` equals the value of one or more rule parameters that a hint must show, THE `lint_hints` function SHALL report `HINT_CONTAINS_ANSWER` for that hint only if the hint contains `a` as a standalone number more times than the number of such parameters.
10. THE `lint_hints` function SHALL treat a standalone number as negative only when it directly follows a minus sign (`-` or `−`) that does not itself follow a digit or a letter, so that the hint "Subtract 15 each time." for a Puzzle with `a` of -15 and `rule.n` of 15 produces no warning.
11. WHERE the level passed to `lint_hints` is `advanced` or `expert`, THE `lint_hints` function SHALL NOT report `HINT_MISSING_PARAM` for a hint that contains an approved Family_Nudge for the Puzzle's rule id in the hint's Language, SHALL still report `HINT_CONTAINS_ANSWER` for that hint, and SHALL report `HINT_MISSING_PARAM` for a hint that contains neither such a Family_Nudge nor every required parameter.
12. THE `lint_hints` function SHALL take the Difficulty_Level as an optional second argument, SHALL require every rule parameter in each hint when that argument is empty, unknown, `beginner`, `easy` or `intermediate`, and THE shipped-bank test SHALL call it with each Puzzle's own level.

### Requirement 14: Verification and Release Gates Cannot Be Bypassed

**User Story:** As a maintainer, I want fixed verification and release gates, so that the game cannot be wired up or released with an invalid bank, a regression, or unreviewed text.

#### Acceptance Criteria

1. THE AfriMind SHALL NOT wire Rounds into `main.gd` until the test runner has passed on the shipped Puzzle_Bank with no Validation_Errors, with `rubric_rating` equal to `d` for every Puzzle, with the rating bounds and progression tests passing, and with zero hint lint warnings.
2. THE AfriMind SHALL NOT update steering documents or declare the implementation verified until the headless load check, the test runner, the source search, the existing-gameplay regression for all five Difficulty_Levels, the both-Language checks and the dialog-fit record have been run and their results recorded.
3. THE AfriMind SHALL NOT be marked ready for release until the independent English review of every `hint`, the representative difficulty review, and the native-speaker Kiswahili review are each recorded as completed.
4. THE AfriMind SHALL NOT be marked ready for release until `tests/run_tests.gd` run in release mode passes.
5. IF a `hint`, `hint_sw`, `terms`, `rule`, `a`, `o`, `q`, `d`, rubric constant (only under requirement 2.14) or Kiswahili UI string is changed after review, THEN the changed content SHALL be revalidated and retested, every affected review record SHALL be reset to `not_reviewed` (or `not done` for the Kiswahili UI review item) and SHALL stay so until a real review of the changed content has taken place, no result SHALL be carried over from the earlier version, and the English, difficulty or Kiswahili review gate and then the release readiness gate SHALL be passed again.
6. THE tests for Validation_Errors, rating bounds, rating monotonicity, progression, read-only behavior and lint separation SHALL be required tests and SHALL NOT be marked optional.
7. IF a check could not be run, THEN the AfriMind SHALL report it as "not run" and SHALL keep the gate it belongs to open.
