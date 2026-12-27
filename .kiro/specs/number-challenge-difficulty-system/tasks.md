# Implementation Plan: Number Challenge Difficulty System

## Overview

Implementation order: logic and data scripts first (no UI), then the automated tests, then the puzzle content and review records, then bank validation (gate 2), then the Level Screen and gameplay wiring in `main.gd`, then help text, then verification and regression (gate 3), then steering updates, then the release gates for English hint review, difficulty review, Kiswahili review and release readiness (gates 4 to 6). Each task has its own check. Implementation has not been approved to start. Do not record a task as passing unless the check was actually run, and report anything that could not be run as "not run". Gate tasks and the tests they depend on are not optional.

Approved file layout: `scripts/puzzle_bank.gd` (data, rule math, validation, rubric rating, hint lint), `scripts/round_builder.gd` (round selection and logic), `scripts/main.gd` (screens and UI interaction), `tests/` (automated GDScript tests). `scripts/puzzle_validator.gd` is not created. Steering documents are not edited until task 14.

## Tasks

- [x] 1. Create the puzzle bank script (data, rule math, validation, rating, lint)
  - [x] 1.1 Create `scripts/puzzle_bank.gd` (Part 1: data) with `LEVELS`, `PUZZLES_PER_LEVEL`, `MIN_TERMS`, `MAX_TERMS`, `MAX_ABS_VALUE`, `MAX_PARAM`, `RATING_BANDS`, `RULES`, the `ERR_*` codes, an empty `BANK` entry per level, and `has_level`, `get_puzzles` (deep copy), `count_puzzles` and `get_bank`
    - Static GDScript constants only. No UI code, node references or `_tr` calls. Four-space indentation. Keep the generated `.uid` file.
    - Check: `godot --path . --headless --quit` reports no script errors.
    - _Requirements: 1.2, 4.1, 4.6, 4.7_
  - [x] 1.2 Implement Part 2: `compute_next_term(terms, rule)` and `check_terms_follow_rule(terms, rule)` for `add`, `sub`, `mul`, `div`, `square`, `cube`, `fibonacci`, `growing_add`, `mul_add` and `alt_add`
    - Look up the rule id in `RULES` first. Reject unknown ids, missing, extra, non-integer (float, string, bool, null) and out-of-range parameters before any arithmetic. Reject malformed `terms`. Return error dictionaries, never raise.
    - Both functions use one shared step implementation and read only `terms` and `rule`. They are read-only.
    - _Requirements: 3.5, 3.8, 3.9, 3.10, 3.11, 3.13, 3.15_
  - [x] 1.3 Implement Part 3: `format_question(terms)`, `validate_puzzle(puzzle, level)` and `validate_bank(bank, min_per_level)`
    - Return arrays of Validation_Error dictionaries (`code`, `level`, `index`, `field`, `message`). Collect all errors. Check keys and types, math (`ANSWER_MISMATCH`), options, rating band, hint strings, `Q_MISMATCH` against the exact output of `format_question(terms)`, minimum puzzles per level, bank keys and `DUPLICATE_TERMS`.
    - Read-only: never modify, coerce, sort or repair an argument. Never return `HINT_` codes.
    - _Requirements: 2.1, 3.1, 3.2, 3.3, 3.6, 3.10, 3.11, 3.12, 3.13, 3.15, 3.16, 4.5_
  - [x] 1.4 Implement `lint_hints(puzzle)` returning `HINT_CONTAINS_ANSWER` and `HINT_MISSING_PARAM` warnings
    - Warnings use the same dictionary shape, are never validation errors, and are not proof of accuracy. Read-only.
    - _Requirements: 3.4, 3.14, 3.15, 3.16, 13.1_
  - [x] 1.5 Implement `rubric_rating(terms, rule)` using the rubric in `design.md`
    - Returns the rating, or -1 for malformed terms or an unknown rule id. Read-only.
    - _Requirements: 2.8, 3.15_

- [x] 2. Create the round builder script
  - [x] 2.1 Create `scripts/round_builder.gd` with `build_round(level, count, rng)`
    - Shuffle a copy of the pool from `PuzzleBank.get_puzzles(level)` with `rng`, take `count`, sort by `[d, shuffled_index]`. Return `[]` when the pool is too small. No UI code.
    - _Requirements: 2.2, 2.3, 2.4, 2.6, 4.3, 4.4, 5.6_
  - [x] 2.2 Add `is_correct`, `score_after`, `hint_for`, `result_message_key` and `new_round_state`
    - Keep the thresholds 8 and 5 from the current `_show_results` for every level.
    - _Requirements: 4.4, 5.1, 5.7, 6.6, 6.7_

- [x] 3. Investigate the instruction-label lookup in `_update_language_text`
  - [x] 3.1 Verify the suspected node-path fault by observation, with no change to `main.gd`
    - Requires a Godot executable. Run a temporary script outside the project, or an uncommitted temporary file, that loads `res://main.tscn`, adds it to the tree, prints the child names under the root, and prints whether `get_node_or_null("MarginContainer/VBoxContainer/PanelContainer/CardVBox/InstructionLabel")` returns a node. Also run the game and look at whether the instruction line shows on the puzzle screen in English and Kiswahili.
    - Record the observed result in the Notes. If no Godot executable is available, record "not run" and do not change anything. Delete the temporary script afterwards.
    - _Requirements: 12.3, 12.4_
  - [x] 3.2 Record the decision: fix in task 11 if confirmed, or no change if not confirmed
    - _Requirements: 12.3, 12.4_

- [x] 4. Validation gate 1: logic scripts load
  - Run `godot --path . --headless --quit` and confirm no parse or runtime errors. Report the output as observed.

- [x] 5. Create the test runner and automated tests
  - [x] 5.1 Create `tests/run_tests.gd` (extends `SceneTree`) with a seeded `RandomNumberGenerator`, PASS/FAIL printing, error printing as `<level>[<index>] <field> <code>: <message>`, a non-zero exit code on failure, and a `-- --release` mode for the review-record checks (skipped in a normal run)
    - Run with `godot --path . --headless --script res://tests/run_tests.gd`. No third-party addon.
    - _Requirements: 4.5_
  - [x] 5.2 Write property test for round composition
    - **Property 1: Round composition**
    - **Validates: Requirements 2.2, 2.4, 2.6, 5.6**
  - [x] 5.3 Write property test for round ordering
    - **Property 2: Round ordering**
    - **Validates: Requirements 2.3**
  - [x] 5.4 Write property test for the puzzle validator
    - **Property 3: Validator accepts exactly the valid puzzles**
    - **Validates: Requirements 3.1, 3.2, 3.3, 3.11, 3.12, 3.13**
  - [x] 5.5 Write property test for duplicate terms
    - **Property 4: Duplicate questions are rejected** (by equal `terms`)
    - **Validates: Requirements 3.6**
  - [x] 5.6 Write property test for scoring
    - **Property 5: Scoring**
    - **Validates: Requirements 5.1**
  - [x] 5.7 Write property test for hint language
    - **Property 6: Hint follows language**
    - **Validates: Requirements 5.7**
  - [x] 5.8 Write property test for round state reset
    - **Property 7: Round start resets state**
    - **Validates: Requirements 6.6**
  - [x] 5.9 Write property test for result message
    - **Property 8: Result message depends only on score**
    - **Validates: Requirements 6.7**
  - [x] 5.10 Write property test for rule-check independence
    - **Property 10: Rule check is independent of the answer**
    - Use a test-local reference implementation of each rule to generate `terms`.
    - **Validates: Requirements 3.5, 3.8, 3.9, 3.10**
  - [x] 5.11 Write property test for read-only behavior
    - **Property 11: Validation, linting and rating are read-only**
    - Compare `var_to_str` of the argument before and after each call, and compare results of two calls.
    - **Validates: Requirements 3.15**
  - [x] 5.12 Write property test for lint and validation separation
    - **Property 12: Lint warnings and validation errors are separate**
    - **Validates: Requirements 3.16, 13.1**
  - [x] 5.13 Write the validator example tests (`test_validator_cases`)
    - Cases from the table in `design.md`: valid puzzles (one per rule id), incorrect answer, answer not in options, duplicate options, unknown rule id, missing rule id, missing parameter, extra parameter (including on `square`), non-integer parameter (float, string, bool), parameter out of range, malformed terms (not an array, non-integer item, too few, too many, out of range), terms that break the rule, inexact next term, `q` changed with valid `terms`, hints and options replaced, missing and unknown keys, rating out of band, empty hint, bank checks and hint lint. Assert the exact error code in each case and that no script error stops the run.
    - _Requirements: 3.1, 3.2, 3.3, 3.5, 3.6, 3.8, 3.9, 3.10, 3.11, 3.12, 3.13, 3.14, 3.16_

  - [x] 5.14 Write property test for rubric bounds, with add/sub conditions read from `rule.n` and `max_term` and never from `terms.size()`
    - **Property 13: Rubric rating stays within bounds**
    - **Validates: Requirements 2.8, 2.10**
  - [x] 5.15 Write property test for rubric monotonicity at a constant number of displayed terms
    - **Property 14: Rubric rating does not fall when parameters or magnitudes grow, at a constant number of displayed terms**
    - The generator keeps `terms.size()` the same on both sides of each comparison, and varies one rule parameter or the largest absolute term.
    - **Validates: Requirements 2.10**
  - [x] 5.16 Write property test for the effect of the number of displayed terms
    - **Property 15: Number of displayed terms affects only the Length modifier**
    - Test it separately from monotonicity: for equal rule, parameters and `max_term`, 4 terms score exactly 1 more than 5 to 8 terms, and 5, 6, 7 and 8 terms score the same.
    - **Validates: Requirements 2.10**
  - [x] 5.17 Write the rubric example tests
    - The six worked examples in `design.md` (including `add` with `rule.n` of 11 and `add` with `rule.n` of 10 and a term above 500), and the tier-base order along the constants table (1, 5, 5, 9, 9, 13, 13, 13, 17, 17, 17).
    - _Requirements: 2.8, 2.10, 2.13_

- [x] 6. Add the puzzle content (15 per level, 75 total)
  - [x] 6.1 Add the ten existing puzzles at the levels the rubric gives, with `terms`, `d` and `rule`, and `q` built by `format_question(terms)`
    - Provisional result: Beginner 5, Easy 2, Intermediate 2, Advanced 0, Expert 1. Record any change from the table in `design.md` in the Notes.
    - _Requirements: 2.5, 2.7, 2.8, 3.1_
  - [x] 6.2 Write 10 new Beginner and 13 new Easy puzzles with both hints, `terms`, `d` (from `rubric_rating`) and `rule`
    - Write both `hint` and `hint_sw` for each puzzle here, and keep a note of who wrote each one, for the hint review record in task 6.7.
    - _Requirements: 2.1, 2.5, 2.8, 3.1, 3.7_
  - [x] 6.3 Write 13 new Intermediate puzzles
    - Write both `hint` and `hint_sw` for each puzzle here, and keep a note of who wrote each one, for the hint review record in task 6.7.
    - _Requirements: 2.1, 2.5, 2.8, 3.1, 3.7_
  - [x] 6.4 Write 15 new Advanced and 14 new Expert puzzles using only the rule ids in the rule table
    - Write both `hint` and `hint_sw` for each puzzle here, and keep a note of who wrote each one, for the hint review record in task 6.7.
    - Advanced uses `cube`, `mul_add` with `m` of 2 and a small `n`, and `alt_add` with small `x` and `y`. Expert uses `growing_add` with varied `first` and `delta`, and more challenging `mul_add` (`m` of 3 or more, or `n` of 10 or more) and `alt_add` (`x` or `y` of 10 or more) puzzles.
    - Do not invent a combined rule identifier. A combined rule may be introduced only after it has a precise mathematical definition in the rule table, independent support in `compute_next_term` and `check_terms_follow_rule`, validator and property tests, a rubric tier and a hint pattern, and only with your approval.
    - If these families cannot give 14 distinct, valid, reviewable Expert puzzles, stop and report the shortfall for approval. Do not fill the gap with unvalidated puzzles.
    - _Requirements: 2.1, 2.5, 2.8, 2.9, 3.1, 3.5, 3.7_
  - [x] 6.5 Validate, calibrate and prepare the difficulty review for the complete bank
    - Blocked until all of 6.1, 6.2 (Beginner and Easy), 6.3 (Intermediate) and 6.4 (Advanced and Expert) are complete, so that all five levels have their puzzles. Work through these steps in order and do not skip one:
    - **Step 1, validate the complete bank.** Run `validate_bank()` on the whole 75-puzzle bank. It must return no errors, with 15 puzzles in each level. If it returns errors, fix the puzzle data (a person edits `BANK`, the validator never repairs) and rerun. Do not calibrate invalid or incomplete puzzle data.
    - **Step 2, calculate the ratings.** Calculate `rubric_rating(terms, rule)` for every puzzle with the provisional rubric constants in `design.md`. Make each stored `d` equal that value (set it where it differs), and rerun step 1.
    - **Step 3, run the automated calibration checks.** Add a `-- --calibrate` report mode to `tests/run_tests.gd` that prints PASS or FAIL for each check, and run it. There are two kinds of check. Bank checks look at the stored puzzle data: every rating is 1 to 20 and inside its level's band; each level has at least 3 distinct `d` values and no `d` value covers more than 60 percent of a level; the level means rise strictly from Beginner to Expert; and Intermediate, Advanced and Expert each use at least 2 rule ids. The report prints, for each level, the minimum, maximum and mean `d`, the number of distinct `d` values, the largest share of one `d` value, and the rule ids used. The round check looks at round selection, not at the bank: ordering within a round is produced by `RoundBuilder.build_round`, so the report calls the real `RoundBuilder.build_round(level, TOTAL_QUESTIONS, rng)` for each level with many seeded random generators (at least 100 per level), reads the `d` of the puzzles in the order the function returned them, and checks that the sequence is non-decreasing, that it has `TOTAL_QUESTIONS` puzzles, and that no puzzle repeats. The report must not sort, copy or reorder the returned puzzles before checking, and must not compute the round order itself. A failure of the round check is a fault in `RoundBuilder`, not in the bank, and is reported as such.
    - **Step 4, one documented adjustment if a bank calibration check fails. This is the only point at which a rubric constant may change in this plan. When task 6.5 completes, the constants are frozen, whether or not the adjustment was used, and an unused adjustment is not carried forward.** If a bank check fails, one adjustment to the rubric constants is allowed, applied to the entire bank. Follow this order and do not reorder it. (a) Confirm that steps 1 and 2 passed with the current constants: `validate_bank()` clean, 15 per level, and every stored `d` equal to `rubric_rating`. (b) Record in the Notes the old constants, the new constants, the check that failed and the reason, then change the constants once. After this change do not run `validate_bank()` or the rating agreement test until (c) is done, because the stored ratings are stale and the results would not be valid. (c) Recalculate `rubric_rating(terms, rule)` for all 75 puzzles with the new constants and store each result as `d` (a person edits `BANK`, the validator never repairs). Do not move a puzzle to another level array. (d) Rerun steps 1 to 3 in full: `validate_bank()` must return zero errors for all 75 puzzles, including the rating-band check and 15 puzzles per level, and `rubric_rating` must equal `d` for every puzzle. If any puzzle is invalid, if a new rating falls outside the band of the level the puzzle is in, or if a level no longer has 15 puzzles, stop immediately, report which puzzle and which error, and accept no calibration result from that run. (e) Update the rubric worked examples and the tier-order example test to the new constants, and rerun the dependent rubric tests. Report the adjustment in every case, because the constants are a spec decision. A second adjustment is not allowed. A failure of the round check in step 3 is not fixed by changing the rubric constants.
    - **Step 5, stop and report if it still fails.** If the checks still fail after the one adjustment, or if the bank cannot supply 15 valid puzzles for every level (for example fewer than 14 distinct valid Expert puzzles from the allowed rule families), stop. Report the exact failing check, level and numbers, or the shortfall, and wait for approval. Do not invent a rule or a combined rule, do not add unvalidated puzzles, and do not weaken or skip an acceptance check.
    - **Step 6, prepare the human review sample.** Only after steps 1 to 4 pass: choose at least 5 puzzles per level, so at least 25 in total, including the lowest-rated and highest-rated puzzle of each level and at least one puzzle for every rule id used in the bank.
    - **Step 7, create the review record.** Create `docs/difficulty-review.md` with one row for each sampled puzzle, with every `review_status` set to `not_reviewed`, every `reviewer` set to `not assigned`, and no verdict, date or comment entered. The author column records who wrote the puzzle.
    - **Step 8, keep the classification provisional.** Keep the classification of the ten existing puzzles, and every `d` value, marked provisional. Do not remove the label until the human difficulty review in task 15.2 has actually been done. Formula agreement is not proof of good calibration.
    - _Requirements: 2.1, 2.5, 2.7, 2.8, 2.10, 2.11, 2.12, 14.1, 14.7_
  - [x] 6.6 Add the shipped-bank example tests to `tests/run_tests.gd` and run them
    - Blocked until task 6.5 has completed successfully, that is steps 1 to 7 are done and the calibration checks pass on the final rubric constants. If 6.5 stopped with a report, this task does not start.
    - Amended 24 December 2026: also blocked until the v2 revision (6.9 to 6.14) is complete. The tests assert against the v2 rubric and bank, not the v1 values recorded in 6.5.
    - Required, not optional. The tests assert against the final calibrated ratings and constants left by task 6.5, not against the provisional values in `design.md` if they were adjusted. `validate_bank()` returns no errors. There are 75 puzzles, 15 per level. `rubric_rating(terms, rule)` equals `d` for every puzzle. The bank checks (bounds, distribution, progression) from 6.5 step 3 are part of the normal required run, and so is the round-order check, which calls the real `RoundBuilder.build_round` and reads its output without sorting it. `lint_hints` returns no warnings for any puzzle, with no allow-list. The ten existing puzzles appear in the levels the final rubric gives.
    - Run the test runner and report the observed result. If constants were adjusted in 6.5, also confirm the worked examples and tier-order tests use the final constants.
    - _Requirements: 2.1, 2.7, 2.8, 2.10, 3.1, 3.2, 3.3, 3.5, 3.6, 3.8, 3.9, 13.2, 14.1, 14.6_
  - [x] 6.7 Create the hint review record `docs/hint-review.md` (records only)
    - Blocked until hint authoring is complete, that is the `hint` and `hint_sw` of all 75 puzzles are written in tasks 6.1 to 6.4, and task 6.6 has passed with zero lint warnings, so the hint text is final. If a hint is edited later, its row is reset to `not_reviewed`.
    - Create the approved hint wording pattern per rule id (English and Kiswahili) and one row for each puzzle and language (150 rows). Row fields: `id` (`<level>-<index>-<lang>`), `level`, `index`, `puzzle_terms`, `rule`, `language`, `field`, `hint_text` (copied exactly from `BANK`), `author`, `reviewer`, `reviewer_type`, `review_status`, `review_date`, `comments`.
    - This task creates records only. Every row is `not_reviewed`, every `reviewer` is `not assigned`, and `review_date` and `comments` are empty. Record each hint's author as the person who wrote it, and for the ten pre-existing hints record `pre-existing project text`. The task must not enter a reviewer name, a `passed` or `changes_requested` status, or any other statement that a human review has happened. Reviews happen in tasks 15.1 and 15.3.
    - Amended 24 December 2026: task 6.14 creates `docs/hint-review.md` from the v2 bank. This task stays open and, after 6.6 passes, verifies that every row matches its schema and `BANK` and that no review is recorded.
    - _Requirements: 3.14, 13.3, 13.4, 13.6, 13.8_
  - [x] 6.8 Add release-mode checks to `tests/run_tests.gd` (`-- --release`) that read `docs/hint-review.md` and `docs/difficulty-review.md`
    - Blocked until 6.5 and 6.7 are complete, because both records must exist.
    - Fail unless there are 150 hint rows, every `hint_text` matches `BANK`, every hint row is `passed`, English reviewers differ from authors, no reviewer is `not assigned`, and the difficulty record has at least 5 rows per level (including the lowest and highest `d`) with every row `reviewed` and reviewer different from author. A normal run reports these as skipped. Test the checks against a prepared fake record, and against the real blank records, which must fail.
    - _Requirements: 13.7, 13.8, 14.3, 14.4_
  - [x] 6.9 v2 revision, step 1: revise `requirements.md` and `design.md` to adopt rubric v2 and the content-quality rules, and record the v1 baseline
    - Controlled revision approved by the user on 24 December 2026, based on the analytical report "Puzzle Difficulty Calibration - Google Gemini.pdf". The report is advice, not authority. This is the documented spec revision that "Rubric change control" requires before any constant changes. Task 6.5 stays completed as the v1 record.
    - Documentation only, no code change. Define a complete, mutually exclusive and exhaustive v2 tier mapping, the three v2 modifiers (messy parameter, large answer, non-round answer; the Length modifier is removed), parameter meanings and boundaries, how `compute_next_term` is used in rating, and the rule that `a`, `q`, `o` and hints are never read. Resolve the cases the report leaves open: round add/sub steps above 50, non-canonical fibonacci and square, cubes with other starts, `growing_add` outside the canonical cases, `alt_add` with both or one parameter of 10 or more, and the `mul_add` boundaries of `m` and `n`.
    - Also specify: minimum 5 displayed terms for `alt_add`, `growing_add` and `mul_add`; near-duplicate detection (signatures, comparison logic, false-positive limits); exactly 15 puzzles per shipped level; the validator error-reporting fixes; the revised hint-lint policy (parameter equal to answer, negative answers, family-level nudges for Advanced and Expert that cannot be bypassed); option rules (answer position balance, no displayed term as a distractor, no last-digit or extreme giveaways); revised Properties 13 to 15 and the rubric worked examples (including the `[3, 6, 12, 24]` example `d` fix); and the recalibration and review-reset procedure.
    - Check the new rules for unreachable values, overlapping or missing tiers and monotonicity failures before finishing, and state how Property 14 is scoped. Record the v1 baseline: hashes, full suite, `-- --calibrate`, `--headless --quit`.
    - _Requirements: 2.7, 2.8, 2.10, 2.11, 2.12, 3.1, 3.6, 13.1, 14.1_
  - [x] 6.10 v2 revision, step 2: fix validator error reporting and hint lint, with regression tests
    - Blocked until 6.9 is complete.
    - `validate_puzzle` reports malformed `terms` even when `rule` is missing or not a Dictionary, and reports all independently detectable shape errors when both are malformed, with structured errors and no engine errors. `validate_bank` enforces exactly 15 puzzles per level for the shipped bank, while test fixtures can still exercise incomplete banks through the public API.
    - Implement the hint-lint policy from 6.9: a parameter equal to the answer does not make a valid hint impossible; negative answers are matched correctly; Advanced and Expert may use the approved family-level nudges; empty, irrelevant and answer-revealing hints still warn. `HINT_MISSING_PARAM` is not disabled globally.
    - Add regression tests for each defect and policy case. The shipped bank must stay valid with zero warnings. Preserve all other tests.
    - _Requirements: 3.1, 3.2, 3.3, 3.14, 3.16, 13.1_
  - [x] 6.11 v2 revision, step 3: implement rubric v2, minimum term counts and near-duplicate detection, recalculate and rebalance the bank to exactly 15 per level
    - Blocked until 6.10 is complete.
    - Follow "Rubric change control" as revised in 6.9: record the v1 `validate_bank()` result, change the rubric once, do not run `validate_bank()` or the agreement test until all 75 ratings are recalculated with `rubric_rating`, then list every out-of-band puzzle. Never assign `d` by hand.
    - Reclassify, remove and replace puzzles to restore exactly 15 per level, starting from the report's plan (removals `beginner-08`, `easy-03`, `intermediate-12`, `intermediate-06`, `advanced-13`, `advanced-04`, `advanced-06`, and the seven proposed 5-term Expert candidates), verifying every move, candidate, answer and rating independently. Replace anything that fails.
    - Apply the hint fixes the report identified (`expert-00`, `advanced-02` Kiswahili, `beginner-12` and `easy-09` Kiswahili, `advanced-04`, `advanced-08`, `expert-08` and `expert-04` phrasing) where the puzzle is kept.
    - Revise Properties 13 to 15, the rubric example and tier-order tests, and add tests for the v2 tiers and modifiers, minimum term counts and the near-duplicate regression cases (no false positives in the shipped bank). Do not weaken unrelated tests.
    - _Requirements: 2.1, 2.5, 2.8, 2.10, 2.11, 2.12, 3.1, 3.6, 3.7_
  - [x] 6.12 v2 revision, step 4: rebuild the answer options of all 75 puzzles and add option-quality tests
    - Blocked until 6.11 is complete.
    - Four distinct integers per puzzle with `a` exactly once, correct-answer index spread over 0 to 3 with every index used and no middle bias, no displayed term as an option, no extreme or last-digit giveaway, and plausible learner mistakes. Fix the report's examples (`beginner-07`, `easy-01`, `easy-14`, the Advanced `mul_add` puzzles, `expert-09`). Report the answer index of every puzzle and the distribution. Flag remaining concerns for human review.
    - _Requirements: 3.1, 3.3, 3.11_
  - [x] 6.13 v2 revision, step 5: correct the level descriptions, stale comments and spec mismatches
    - Blocked until 6.11 is complete.
    - Update `level_desc_easy`, `level_desc_intermediate` and `level_desc_advanced` in English and Kiswahili in `scripts/main.gd` to match the v2 bank, keeping the user's own Kiswahili review edits, and update the design key table and the localization parity test literals to match. Mark the changed Kiswahili strings pending native-speaker review. Update stale headers and comments in `scripts/puzzle_bank.gd`, and fix any remaining mismatch between `design.md` and the code.
    - _Requirements: 1.5, 7.1, 7.6, 10.4_
  - [x] 6.14 v2 revision, step 6: rebuild the review records, run calibration and write the v2 evidence report
    - Blocked until 6.12 and 6.13 are complete.
    - Rebuild `docs/difficulty-review.md`: 25 rows, 5 per level, lowest and highest `d` per level, all ten rule ids, an explicit reproducible selection order and tie-break, `answer` and `alt_interpretations` columns, space for reviewer, solving time, wrong attempts, verdict, comments and date, every row `not_reviewed` with reviewer `not assigned`, and a plan for three to five reviewers of different mathematics confidence.
    - Create `docs/hint-review.md` with the 150 rows and fields defined in task 6.7, every row `not_reviewed` and reviewer `not assigned`. Task 6.7 stays open and verifies this record against `BANK` after 6.6.
    - Run `-- --calibrate` (real `RoundBuilder.build_round` output, at least 200 seeds per level, unsorted), the full suite and the load check. Write `tests/logs/task-6.5-revision-v2-evidence.md` with every move, removal, replacement, changed answer and option index, before-and-after distributions, final hashes and the human work still outstanding. No review is claimed.
    - _Requirements: 2.7, 13.3, 13.6, 14.1, 14.2, 14.7_
  - [x] 6.15 v2 revision, step 7: documentation and bookkeeping corrections (records only)
    - Blocked until 6.14 is complete. No change to `BANK`, ratings, options, rubric, validators, lint, hints, `main.gd`, `round_builder.gd` or `project.godot`.
    - Make the difficulty-review `alt_interpretations` field unambiguous (preparer's analysis only, `none identified by preparer` where nothing was found, no invented patterns, no reviewer content). Re-verify the 25-row sample and the 150 hint-review rows against the final bank. Verify Requirement 2.7, the Fibonacci `(0, 1)` classification across spec and code, and record the pending Kiswahili `how_body` and `round_unavailable` texts and the three-to-five reviewer requirement as open items. Check `tasks.md` and `tasks.meta.json` for consistency and correct any bookkeeping error. Add a priority distractor review list to the evidence.
    - _Requirements: 2.7, 13.3, 14.1, 14.2, 14.7_

  - [x] 6.16 Add difficulty-review integrity checks to `tests/run_tests.gd` release mode (requirements 2.23 to 2.27, `design.md` "Difficulty review integrity")
    - Specification added on 27 December 2026 after the task 6.8 review. Implementation has not started. The task 6.8 checks, their acceptance criteria and the existing `_rel_check_hint_record` and `_rel_check_difficulty_record` behavior stay unchanged, and `docs/hint-review.md`, `docs/difficulty-review.md`, `BANK`, the rubric and the production scripts are not edited. Blocked until 6.8 and 6.14 are complete (both are).
    - **Authority.** Treat the Reviews table in `docs/difficulty-review.md` as authoritative. The sample table's `reviewers` column is a `;`-separated summary of its distinct reviewers, compared as a set after trimming and ignoring case. Do not add comma parsing and do not rewrite either table. Read each sample's author from its sample-table row with the same id (the Reviews table gets no author column). The invalid reviewer identities are blank or whitespace-only, `not assigned` and `not recorded`. Three to five reviewers is a target and no maximum is enforced.
    - **Checks.** Add a read-only function that takes the record text, the `tasks.md` Notes text and `BANK` and returns structured errors `{code, sample_id, reviewer, field, message}`, with the codes in `design.md`. It must detect: a summary reviewer with no review row; a review row whose reviewer is not in the summary; a repeated reviewer in one sample (including differences in capital letters or surrounding whitespace); a blank, `not assigned` or `not recorded` reviewer; the author as reviewer; fewer than three distinct valid independent reviewers without a complete exception; an incomplete or ambiguous exception; a duplicate or mismatched sample id; a sample not in `BANK`; a Reviews row for a nonexistent sample; a stale or malformed `puzzle_terms`, `rule` (id and every parameter), `answer` or `d`; a `reviewed` sample whose Reviews rows do not meet every rule, and a `not_reviewed` sample whose rows do (the status is validated and never changed); and a sample that differs from the set the documented selection order in `design.md` gives (requirement 2.21), which the validator re-derives independently from `BANK`. Meeting requirement 2.11 alone is not enough.
    - **Exceptions.** Read the exception table in the Notes ("Reviewer-count exceptions"). Do not add a row, invent an approval or assume one. If the table has no rows, every shortfall is unapproved.
    - **Wiring.** Run the checks in `-- --release`, print one PASS or FAIL line for each named check, and report them as skipped in a normal run. Keep the existing skip count of 1 unless the runner's skip line is reorganized with approval.
    - **Tests (required, in the normal run).** Use prepared fake records (in memory and in `%TEMP%`, never over the real files): a sample with 3 independent reviewers and one with 4 or 5 pass; and each case listed in "Tests (written in task 6.16)" in `design.md` fails with exactly the expected code. Add a test that the inputs are unchanged after validation. Confirm the real blank records fail the count check in `-- --release`. Use copies of `BANK` for stale cases and verify the real `BANK` hash is unchanged.
    - **Verify.** Run the normal suite, `-- --release` (it is expected to keep failing on the blank records, so report which checks fail and why), `-- --calibrate` and `--headless --path . --quit`, compare with the 6.8 baseline (normal run passed 878, failed 0, skipped 1), and write `tests/logs/task-6.16-evidence.md`. No human review is done or claimed.
    - _Requirements: 2.11, 2.12, 2.21, 2.22, 2.23, 2.24, 2.25, 2.26, 2.27, 14.3, 14.4, 14.7_
  - [x] 6.17 Validate author identity for independent reviews in `tests/run_tests.gd` (requirements 2.28 to 2.30, `design.md` "Author identity")
    - Specification added on 27 December 2026 after the task 6.16 audit. Needs 6.16 (complete). Runs in its own wave 20, after 6.16 and before gate 2. The task 6.8 checks and behavior are unchanged, and `BANK`, `docs/difficulty-review.md`, `docs/hint-review.md`, the rubric, `scripts/puzzle_bank.gd`, `scripts/round_builder.gd` and `scripts/main.gd` are not edited. Do not invent an author identity for any existing puzzle, and do not edit a review record to make a check pass.
    - **Policy.** An author is invalid when, after trimming and ignoring case, it is empty, `not recorded` or `not assigned`, and no other value (requirements 2.28 and 2.29). A blank author stays `FIELD_MISSING` with no second error for the same cell. A placeholder gives the new `AUTHOR_IDENTITY_INVALID` error `{code, sample_id, reviewer, field, message}`, naming the sample and the field `author`. The stored value is never replaced. Assign the new code to exactly one named release check (the existing field check or a new author-identity check) so `test_review_integrity` still finds every code in exactly one check, and print a PASS or FAIL line for it.
    - **Counting.** For a sample with an invalid author the verified independent-reviewer count is 0 and `REVIEWER_COUNT_SHORT` is reported once, even with three otherwise valid rows. A complete exception lowers only the required count and cannot make the author valid or add to the verified count. Reviewer-row errors and summary mismatches are still reported. Rows are not discarded or altered. For a valid author the 6.16 behavior is unchanged.
    - **Status.** A `reviewed` sample with any error for its sample id (author, field, structural, selection, puzzle data, reviewer, summary, count or exception) is `STATUS_REVIEWED_INVALID` (requirement 2.30). A `not_reviewed` sample with an invalid author gets the author and count errors and no status error. Change only the 6.16 review-integrity code. Do not change the sample derivation algorithm, the existing error schema or any task 6.8 `_rel_check_*` code. Four-space indentation, no tabs.
    - **Tests (required, permanent, in `test_review_integrity`).** Assert the exact error codes and the verified count behavior, not only that an author error exists: (1) blank author gives `FIELD_MISSING` only for that cell; (2) `not recorded` gives `AUTHOR_IDENTITY_INVALID`; (3) `not assigned` gives it too; (4) matching ignores case; (5) matching ignores surrounding whitespace; (6) a valid author with three valid reviewers still passes the count; (7) an invalid author with three otherwise valid rows has verified count 0 and gives `REVIEWER_COUNT_SHORT`; (8) an invalid author with fewer than three rows gives one shortfall and no duplicate or contradictory diagnostics; (9) a valid exception lowers the required count but does not make the author valid or add to the verified count; (10) an invalid or incomplete exception does not lower the required count; (11) `reviewed` with an invalid author gives `STATUS_REVIEWED_INVALID`; (12) `not_reviewed` with an invalid author gives the author and count errors and no status error; (13) a valid author with valid records is unaffected; (14) validation does not change the sample rows, review rows, exception data or `BANK`; (15) repeated validation gives identical errors in identical order. Also test that a name with spaces or punctuation is a valid author, and that the shipped samples whose author is `not recorded` are reported. Do not weaken or delete any existing 6.16 test, and update an existing expectation only where it assumed a placeholder author was valid, naming each such change in the evidence.
    - **Verify.** Run the baseline normal suite before editing (expected last result: passed 1044, failed 0, skipped 1), then the final normal suite, `-- --calibrate`, `--headless --path . --quit` and `-- --release` (it keeps failing on the unreviewed records, and now also reports the samples whose author is `not recorded`; report each remaining blocker and separate it from implementation failures). Mutate the validator on a disposable copy to show the new tests fail, and verify the restoration. Write `tests/logs/task-6.17-evidence.md` with counts, exit codes, stderr sizes, hashes, files changed and Git status. No human review is claimed.
    - _Requirements: 2.25, 2.27, 2.28, 2.29, 2.30, 14.3, 14.4, 14.7_

- [x] 7. Validation gate 2: bank validation, rubric and lint
  - Run the test runner and report passes and failures as observed. Gate 2 passes only when `validate_bank()` has no errors for 75 puzzles, `rubric_rating` equals `d`, the rating bounds, monotonicity and progression tests pass, `lint_hints` has zero warnings, and the validation, read-only and separation tests pass.
  - Do not wire rounds into gameplay (task 10), and do not start any later UI task, while this gate is open. If the test runner could not be run, report "not run" and the gate stays open.
  - _Requirements: 14.1, 14.6, 14.7_

- [x] 8. Add localization keys
  - [x] 8.1 Add the new keys to both the `en` and `sw` dictionaries in `_tr()` in `scripts/main.gd`, including `how_title`, `how_body`, `about_title` and `about_body`
    - Use the keys and text in `design.md`. Mark the Kiswahili text as pending native-speaker review.
    - _Requirements: 1.5, 7.1, 7.6, 10.4_
  - [x] 8.2 Add the localization parity example test (every `en` key exists in `sw` and the reverse, and each level has name and description keys)
    - _Requirements: 1.5, 7.1_
  - [x] 8.3 Write property test for missing-key fallback
    - **Property 9: Missing localization key falls back to the key**
    - **Validates: Requirements 7.5**

- [x] 9. Build the Level Screen
  - [x] 9.1 Add `_build_level_screen()` and `_show_level_screen()` to `main.gd`
    - Containers only, a `ScrollContainer` for the five level groups (button at least 58 px high plus a description label), HOME and language controls at least 44 px, no gold button, level names as text.
    - _Requirements: 1.2, 1.5, 1.6, 8.1, 8.2, 8.3, 8.4, 8.6, 8.7, 8.8, 9.7_
  - [x] 9.2 Connect the Play button to the level screen, connect each level button with `_on_level_pressed(level)`, and make `_show_home_screen()` hide the level screen
    - _Requirements: 1.1, 1.3, 1.4, 9.5_
  - [x] 9.3 Refresh level-screen text from `_toggle_language()` and `_refresh_home_text()`
    - _Requirements: 7.2_

- [x] 10. Wire rounds into gameplay
  - Blocked until task 7 (gate 2) has passed. Do not start any sub-task while gate 2 is open.
  - [x] 10.1 Replace `puzzles` with `round_puzzles`, add `selected_level` and `rng`, and create `_start_round(level)` using `RoundBuilder.build_round` and `new_round_state`
    - Show `round_unavailable` and stay on the level screen when the round is empty.
    - _Requirements: 1.3, 2.2, 4.3, 5.6, 6.6_
  - [x] 10.2 Use `RoundBuilder.is_correct`, `score_after`, `hint_for` and `result_message_key` in the answer, language and results code
    - Keep feedback text, colors, locking and Next behavior unchanged.
    - _Requirements: 5.1, 5.2, 5.3, 5.4, 5.5, 5.7, 6.7_
  - [x] 10.3 Add `level_label` to the game screen, show the level name during a Round and on results, and refresh it on language change
    - _Requirements: 6.1, 6.2, 7.3_
  - [x] 10.4 Make Play Again call `_start_round(selected_level)` and add the `change_level_button` (58 px, results view only)
    - _Requirements: 6.3, 6.4, 6.5_
  - [x] 10.5 Raise the gameplay-screen HOME and language buttons to a minimum height of 44 px
    - Added after the task 10.4 integration test measured both at 31 px. Set a minimum size on the two existing top-bar buttons in `_build_interface()` only. Keep their actions, signal connections and the default theme look. Check English and Kiswahili at 720x1280 and a smaller portrait viewport. Task 13.4 still verifies the result.
    - _Requirements: 8.2 (same minimum as the level screen), `testing.md` and `coding-standards.md` Accessibility_

- [ ] 11. Fix the instruction label (only if task 3 confirms the fault)
  - [ ] 11.1 Add a script-level `instruction_label` variable, assign it in `_build_interface()`, and use it in `_update_language_text()` and `_update_instruction()` instead of the node path
    - Minimal change only. No other behavior changes.
    - _Requirements: 12.1, 12.2, 12.3_
  - [ ] 11.2 Verify in English and Kiswahili that the instruction shows on every puzzle and after a language toggle, and record the observed result
    - _Requirements: 12.1, 12.2_

- [ ] 12. Update How to Play and About
  - [ ] 12.1 Change `_show_how_to_play()` and `_show_about()` to read title and body through `_tr`, inserting `TOTAL_QUESTIONS`
    - Keep the dialog size at `Vector2i(420, 220)`.
    - _Requirements: 10.1, 10.2, 10.3, 10.4, 10.5_
  - [ ] 12.2 Open each dialog in English and in Kiswahili at 420x220 and record for each whether the text fits or needs scrolling
    - If any text does not fit in either language, stop, report the exact issue (dialog, language, the text, and which part is cut off or needs scrolling), and request approval before changing any dimension. Do not resize.
    - _Requirements: 10.6, 10.7_

- [ ] 13. Validation and regression gate 3: full verification
  - Blocked until task 7 has passed and tasks 8 to 12 are complete. The regression in 13.3 is run for each of the five levels. Anything not run is reported as "not run" and the gate stays open.
  - [ ] 13.1 Run `godot --path . --headless --quit` and the test runner and record the observed output
    - _Requirements: 4.4, 4.5_
  - [ ] 13.2 Run the source-search smoke checks for network, saving, accounts, ads, analytics, payments, addons, theme resources, `ui_tokens.gd` and `puzzle_validator.gd`
    - Also confirm `puzzle_bank.gd` and `round_builder.gd` contain no `Control`, `Node`, `get_node` or `_tr`.
    - _Requirements: 4.6, 4.7, 9.1, 9.2, 9.4, 9.6_
  - [ ] 13.3 Run the existing-gameplay regression checklist from `testing.md` for each of the five levels: home first, Play opens the level screen, ten puzzles with question, four options and hint, correct and wrong feedback, answer locking, Next enabled only after answering, results with score and message, Play Again resets state, HOME works, Word and Memory disabled
    - _Requirements: 1.1, 1.3, 1.4, 5.2, 5.3, 5.4, 5.5, 6.1, 6.2, 6.3, 6.4, 6.5, 9.3, 9.5_
  - [ ] 13.4 Run the localization and layout checks: both languages on the home screen, level screen, mid-question, after answering and on results, Kiswahili clipping checks, touch emulation and mouse, 540x960 and other portrait sizes, and minimum heights (level buttons, Next, Play Again and Change Level at 58 px, HOME and language at 44 px)
    - List anything not run as "not run".
    - _Requirements: 7.2, 7.3, 7.4, 8.1, 8.2, 8.3, 8.4, 8.5, 12.1, 12.2_
  - [ ] 13.5 Report the dialog-fit record from task 12.2, giving for any dialog that does not fit the exact issue (dialog, language, text and what is cut off), and request approval before any dimension is changed
    - _Requirements: 10.6, 10.7_

- [ ] 14. Update steering and design documents (only after task 13 passes, and only with the approval already given)
  - Blocked until task 13 (gate 3) has passed. No steering document or `docs/design-system.md` is edited before then.
  - [ ] 14.1 In `coding-standards.md`, replace the Data-Driven Puzzles sentence that requires `Resource` or JSON with the wording proposed in `design.md`, and update the puzzle shape to `q`, `terms`, `a`, `o`, `hint`, `hint_sw`, `d`, `rule`
    - _Requirements: 9.8_
  - [ ] 14.2 Update `product.md`, `structure.md` and `tech.md` for the new files, the level screen, the puzzle shape, and `PuzzleBank` replacing the `puzzles` array in `main.gd`
    - _Requirements: 9.8_
  - [ ] 14.3 Update `docs/design-system.md` for the level screen as built
    - _Requirements: 8.6, 9.8_

- [ ] 15. Release gates: English hint review, difficulty review, Kiswahili review and release readiness
  - Every sub-task needs a real review by a real person. Do not enter a name, a result or a date that has not happened, and do not assign fictional reviewers. Gate tasks are not optional.
  - [ ] 15.1 Gate 4a, independent English hint review. A person other than each hint's author reviews every `hint` against its `rule` and `terms` and records the result in `docs/hint-review.md` (75 `en` rows)
    - Each row records author, reviewer, `reviewer_type` `independent_english`, `review_status`, date and comments. The reviewer must differ from the author.
    - _Requirements: 13.3, 13.4, 13.6, 13.8, 14.3_
  - [ ] 15.2 Gate 4b, representative difficulty review. Three to five independent reviewers of different mathematics confidence, none of whom wrote the puzzle they judge, each judge the same sample of at least 5 puzzles per level (at least 25 in total, including the lowest-rated and highest-rated of each level and every rule id in use) as `too_easy`, `appropriate` or `too_hard`, and comment on the order within the level. Fewer than three reviewers needs the user's explicit approval (requirement 2.22). Results go in `docs/difficulty-review.md`
    - If more than 20 percent of a level's sample is judged misplaced, stop, report the evidence (level, puzzles, verdicts and counts) and request explicit approval. Do not change any rubric constant in this task, and do not recompute ratings. The constants are frozen after task 6.5 and change only under "Rubric change control" in `design.md`. Record the review result and the decision per level.
    - Amended 27 December 2026: record each review in the Reviews table of `docs/difficulty-review.md` (the authoritative record) and keep the sample table's `reviewers` column equal to the distinct reviewers there, separated by `;`. A count below three reviewers needs the user's approval recorded in the Notes ("Reviewer-count exceptions"), as checked by task 6.16. Set a sample's `review_status` to `reviewed` only when its Reviews rows meet those checks. Otherwise it stays `not_reviewed`.
    - _Requirements: 2.11, 2.12, 14.3_
  - [ ] 15.3 Gate 5, native-speaker Kiswahili review. A native Kiswahili speaker reviews all new Kiswahili text: level names (especially "Ya Juu" and "Mtaalamu"), all five level descriptions, `choose_level`, `change_level`, `round_unavailable`, How to Play and About text, and every `hint_sw` (75 `sw` rows in `docs/hint-review.md`)
    - Record reviewer, `reviewer_type` `native_kiswahili`, result, date and comments in `docs/hint-review.md` and in the Notes.
    - _Requirements: 11.1, 11.2, 11.3, 13.5, 13.6, 14.3_
  - [ ] 15.4 Apply requested changes from 15.1 to 15.3, revalidate and retest the changed content, and send every affected human-review row back through a real review
    - Skip this task only if 15.1 to 15.3 requested no change. Record "no changes requested" in the Notes in that case.
    - **Apply.** Make only the requested changes. A person edits `BANK` and the localization dictionaries. The validator never repairs data.
    - **Revalidate and retest.** After any change, rerun `validate_bank()` and the full test runner (validation, read-only, lint, rubric, progression and round-order checks, and localization parity) and report the observed result. If the change touches round selection or order, rerun the `RoundBuilder` checks. If the change touches a dialog text, reopen both dialogs at 420x220 in English and in Kiswahili and record the fit again (report any problem and request approval before changing a dimension). If the change touches layout or flow, rerun the affected part of the task 13 regression. Gate 2 and gate 3 results that the change could affect are no longer valid until they are rerun.
    - **Reset the affected review rows to `not_reviewed`.** Set `review_status` to `not_reviewed` and clear `review_date`, `reviewer` (to `not assigned`) and the earlier comments' result, keeping a note of the requested change, for each row that the change affects:
      - an edited `hint`: that puzzle's `en` row in `docs/hint-review.md`, with `hint_text` updated to the new text;
      - an edited `hint_sw`: that puzzle's `sw` row, with `hint_text` updated;
      - an edited `terms`, `rule`, `a`, `o` or `q`: both the `en` and `sw` rows of that puzzle (because each hint must still match the changed puzzle), and the puzzle's row in `docs/difficulty-review.md` if it is in the sample;
      - a changed `d` on its own, made by editing a puzzle (it must still equal `rubric_rating`): the puzzle's row in `docs/difficulty-review.md` if it is in the sample, and any sample row whose lowest or highest rating status changed;
      - a change to the rubric constants: not allowed in this task. If a review shows a need to change them, stop, report the evidence and request explicit approval. If approval is given, revise the Spec and the recalibration procedure first, then follow the order in "Rubric change control" in `design.md`: validate the bank before the change, change the constants once, recalculate and store all 75 ratings, run the complete `validate_bank()` with zero errors and the rating agreement test, run the full calibration report, the real `RoundBuilder` checks and the dependent tests, and then reset every difficulty-review row to `not_reviewed` and repeat the real difficulty review. Do not treat an unused task 6.5 adjustment as permission for this change.
      - an edited Kiswahili UI string (level names, level descriptions, `choose_level`, `change_level`, `round_unavailable`, How to Play or About text): the Kiswahili native-speaker UI review item in the Notes review record goes back to `not done`.
    - **Keep them unreviewed until a real review happens.** A reset row stays `not_reviewed` until the appropriate person has actually reviewed the changed content: an English hint by a reviewer who is not its author (task 15.1 repeated), a Kiswahili hint or string by a native Kiswahili speaker (task 15.3 repeated), and a difficulty row by a reviewer who did not write the puzzle (task 15.2 repeated). Do not set a row to `passed` or `reviewed`, do not name a reviewer, and do not carry an old result over to changed content. If the same reviewer is not available, a reviewer is assigned only when a real person is named by you. Do not invent one.
    - **Repeat 15.1 to 15.3 for the reset rows only**, then return here and confirm no row is still `not_reviewed`. Unchanged rows keep their recorded result only if their `hint_text` and puzzle data still match `BANK`.
    - If any changed content has not been reviewed again, gates 4 and 5 stay open and task 15.5 cannot pass.
    - _Requirements: 10.6, 10.7, 11.4, 13.2, 13.3, 13.4, 13.5, 13.6, 14.2, 14.3, 14.5, 14.7_
  - [ ] 15.5 Gate 6, release readiness. Confirm gates 1 to 5 have passed, and run `godot --path . --headless --script res://tests/run_tests.gd -- --release`
    - The release-mode run must pass: 150 hint rows all `passed` with `hint_text` matching `BANK`, English reviewers different from authors, no reviewer `not assigned`, and the difficulty record complete. Report the observed output.
    - 15.5 cannot pass while any hint row or difficulty row is `not_reviewed` or `changes_requested`, while any content changed in 15.4 has not been revalidated, retested and reviewed again, or while the Kiswahili UI review item is `not done`. If any item is missing or the run could not be made, the release is not ready. Report which item.
    - Amended 27 December 2026: the same release-mode run must also pass the review-integrity checks of tasks 6.16 and 6.17 (Reviews table consistent with the sample table, at least three independent reviewers or a complete approved exception, every recorded `puzzle_terms`, `rule`, `answer` and `d` equal to `BANK`, the sample equal to the set the documented selection order gives, each `review_status` consistent with its Reviews rows, and a valid author identity for every sample).
    - _Requirements: 11.4, 11.5, 13.2, 13.7, 14.3, 14.4, 14.7, 2.23, 2.24, 2.25, 2.26, 2.27, 2.28, 2.29, 2.30_

## Notes

### Assumptions

- Puzzle data, rule definitions, validation, rubric rating and hint linting are all in `scripts/puzzle_bank.gd`. `scripts/puzzle_validator.gd` is not created. Round logic is in `scripts/round_builder.gd`, and UI in `scripts/main.gd`.
- Each puzzle has the eight keys `q`, `terms`, `a`, `o`, `hint`, `hint_sw`, `d`, `rule`. `q` is exactly the output of `format_question(terms)` in this milestone. The validator never reads numbers from `q`.
- The math validator computes the next term from `terms` and `rule` only, and compares it with `a`. It does not use `q`, `o` or hint text. The validator, lint and rating functions are read-only.
- No combined rule identifier is used. Expert uses `growing_add` with varied parameters and more challenging `mul_add` and `alt_add` puzzles. A combined rule needs a precise mathematical definition and independent validator support before it can be introduced.
- One shared rubric sets every `d`: tier base plus up to three modifiers, ratings 1 to 20. The proposed constants are in `design.md`. The constants and the classification of the ten existing puzzles are provisional until the complete bank is authored, calibrated (task 6.5) and the human difficulty review (task 15.2) is complete.
- In the rubric, `rule.n` and the other names are rule parameters, not term counts. The number of displayed terms is `terms.size()` (4 to 8) and only the Length modifier uses it. Monotonicity is tested at a constant number of displayed terms, and term-count effects are tested separately.
- Formula agreement is not proof of good calibration. Calibration is also checked by bounds, monotonicity and progression tests, and by a recorded human sample review.
- Hint lint warnings (`HINT_*`) are separate from validation errors. The shipped bank has zero lint warnings and no allow-list.
- Math validation does not prove hint accuracy. Hints need recorded human review with an independent English reviewer and a native Kiswahili reviewer.
- Review records are `docs/hint-review.md` (150 rows, one per puzzle and language) and `docs/difficulty-review.md` (sample rows). Their fields are defined in `design.md`.
- Godot 4.8 is available to run `godot --path . --headless --quit` and the test runner. If it is not, those checks are recorded as "not run" and their gates stay open.
- `TOTAL_QUESTIONS` stays 10, `PUZZLES_PER_LEVEL` is 15, there are five levels, and the result thresholds stay at 8 and 5.
- Dialogs stay at 420x220. Selected level and results are not saved. Offline-first rules stay in force.
- The instruction-label node-path fault was confirmed by observation in task 3.1 (see "Task 3 record" below). Task 11 therefore runs.
- Steering and `docs/design-system.md` are edited only in task 14, after gate 3.

### Dependencies

- Task 1 before 2, 5 and 6. Within task 1: 1.1, then 1.2, then 1.3, 1.4 and 1.5. Task 2 before 5 and 10.
- Tasks 5.13 to 5.17 need 1.2 to 1.5. Task 5.1 includes release mode, which is exercised in task 15.5.
- Task 6 needs the rubric from 1.5 and the rule set from 1.2. Task 6.5 needs all of 6.1, 6.2, 6.3 and 6.4, and `RoundBuilder.build_round` from task 2.1 for its round check. After the one permitted adjustment in 6.5, the whole bank must pass `validate_bank()` again before the recalibration is accepted. Task 6.6 needs 6.5 to have completed successfully. Task 6.7 needs the hints written in 6.1 to 6.4 and a passing 6.6. Task 6.8 needs 6.5 and 6.7.
- Task 7 (gate 2) needs 5, 6.5 and 6.6. Task 10 needs task 7. No UI wiring starts before gate 2 passes. In the wave graph, gate 2 (wave 21) is scheduled after 6.16 (wave 19) and 6.17 (wave 20) only so that a strict wave scheduler runs them first. Gate 2 does not depend on either, and 10.1 (wave 22) follows gate 2.
- Task 8 before 9, 10 and 12. Task 9 before 10. Task 3 is independent. Task 11 follows task 10.
- Task 13 (gate 3) follows 7 to 12. Task 14 starts only after task 13 passes. Task 15 starts only after task 13 passes, and needs the final text from tasks 6, 8 and 12 and the records from 6.7 and 6.8.
- Within task 15: 15.1, 15.2 and 15.3 can run in parallel with different people. 15.4 follows them. If 15.4 changes any content, the affected reviews in 15.1 to 15.3 are repeated for the reset rows only, and 15.4 is then confirmed again. 15.5 follows 15.4 and cannot pass while any row is `not_reviewed`.
- The v2 revision (6.9 to 6.15) follows 6.5 and runs in order: 6.9, 6.10, 6.11, then 6.12 and 6.13, then 6.14, then 6.15. Tasks 6.6, 6.7 and 6.8 need all of 6.9 to 6.15 to be complete, and gate 2 (task 7) needs 6.6.
- Task 6.16 (difficulty-review integrity checks) needs 6.8 and 6.14, extends the release-mode checks without changing 6.8, and is not required by gate 2 (task 7). It runs in its own wave 19, after 6.8 (wave 18) and before 6.17 (wave 20), gate 2 (wave 21) and task 10.1 (wave 22), so a strict wave scheduler reaches it without running gate 2 or 10.1 first. It depends on neither gate 2 nor any task gated behind it. Task 15.5 needs it to pass in the same release-mode run.
- Task 6.17 (author-identity validation) needs 6.16, runs in its own wave 20 before gate 2 (wave 21), and is not required by gate 2. Task 15.5 needs it to pass in the same release-mode run.

### Gates

| Gate | Task | Blocks |
|---|---|---|
| 1. Scripts load | 4 | Tests and content work |
| 2. Bank validation, rubric and lint | 7 | Round wiring (task 10) and everything after |
| 3. Regression, localization and dialog fit | 13 | Steering updates (14) and review gates (15) |
| 4. English hint review and difficulty review | 15.1, 15.2, repeated through 15.4 for any changed content | Release readiness |
| 5. Kiswahili native-speaker review | 15.3, repeated through 15.4 for any changed content | Release readiness |
| 6. Release readiness and release-mode test | 15.5 | Release |

No gate task is optional, and no implementation or release task can pass a gate without the actual run or recorded review.

### Unresolved decisions

- Rubric constants: proposed in `design.md`, confirmed in task 6.5 with at most one documented adjustment for the whole bank, and frozen when task 6.5 completes. Tasks 15.2 and 15.4 must not change them. If a review shows a need, work stops for explicit approval and a revised Spec and recalibration procedure ("Rubric change control" in `design.md`).
- Expert supply: whether `growing_add` with varied parameters and challenging `mul_add` and `alt_add` give 14 distinct, valid, reviewable Expert puzzles. A shortfall is reported for approval. No combined rule is invented.
- The difficulty review record is `docs/difficulty-review.md`. The file exists (created in task 6.5, rebuilt in task 6.14 for the v2 bank and extended in task 6.15), and its location is confirmed.
- Dialog fit at 420x220 in both languages, known only after testing. Any problem is reported with the exact dialog, language and text, and no dimension changes without approval.
- Reviewers: the independent English hint reviewer, the difficulty reviewer and the Kiswahili native speaker are not assigned, and no review has taken place.
- Task 6.16 decisions (27 December 2026, approved by the user): the sample is checked against the exact selection order in `design.md` (requirement 2.21), not only requirement 2.11; `not recorded` is an invalid reviewer identity like blank and `not assigned`; `review_status` must be `reviewed` exactly when a sample's Reviews rows meet every rule, and is validated and never changed; the author is read from the sample-table row; three to five reviewers is a target with no maximum. Still open: (1) task 6.8 still splits the sample `reviewers` column on commas as well as semicolons and stays unchanged, so a comma-separated summary can pass 6.8 and fail 6.16, which is intended; (2) the validation cannot prove an approval is real.
- Task 6.17 decision (27 December 2026, approved by the user): an author of `not recorded`, `not assigned` or blank cannot establish reviewer independence, so no reviewer counts as verified for such a sample (requirements 2.28 to 2.30). The shipped sample table has `not recorded` authors for the pre-existing puzzles, so `-- --release` will report those samples until a person identifies the real author in `docs/difficulty-review.md`. That is a human record decision, and no author is invented by any task.

### Reviewer-count exceptions (requirement 2.24)

A sampled puzzle needs at least three independent reviewers in the Reviews table of `docs/difficulty-review.md`. A smaller number is accepted only when the user has explicitly approved it and the approval is recorded here, in one row per sample, with every cell filled in. A row that is blank in any cell, names a different puzzle, repeats a sample, or has an approved count outside 1 to 2 is not an approval. Rows are added only after a real approval, and the approval reference says who approved it or where the approval is recorded.

| sample_id | puzzle_terms | approved_reviewer_count | reason | approval_reference |
|---|---|---|---|---|

None approved. No sample has any review yet.

### Instruction-label record (task 3)

**Task 3.1, observation (Godot 4.8 headless, temporary probe script outside the project, deleted afterwards; `main.gd` unchanged):**

- Child names under the root `AfriMind`: `@ColorRect@2`, `@MarginContainer@3`, `HomeScreen`.
- Under the card: `@MarginContainer@3 > @VBoxContainer@4 > @PanelContainer@11 > CardVBox > InstructionLabel`. Only `CardVBox` and `InstructionLabel` have names given in code. The containers created without a name get auto-generated `@Class@N` names.
- `get_node_or_null("MarginContainer/VBoxContainer/PanelContainer/CardVBox/InstructionLabel")` returned null (`PATH_RESOLVES: false`).
- `find_child("InstructionLabel", true, false)` found the node at `@MarginContainer@3/@VBoxContainer@4/@PanelContainer@11/CardVBox/InstructionLabel`.
- After `_start_number_game()` and `_update_language_text()` with `language` set to `en` and then `sw`, the label text stayed `''`. `_tr("instruction")` returned the correct text in each language. `_update_instruction()` uses the same path string and fails in the same way, but was not called separately.
- The label is visible in the tree once the game starts, so the empty text is the reason no instruction line shows.
- Result: the fault is **confirmed**.

**Task 3.2, decision:** fix it in task 11 (task 11.1: a script-level `instruction_label` variable assigned in `_build_interface()` and used in `_update_language_text()` and `_update_instruction()`). No change has been made to `main.gd`, and none is made before task 11.

**Still outstanding:** visual verification of the instruction line on the running puzzle screen, in English and in Kiswahili, was **not run** (headless runs cannot show it). It is required in task 11.2, and the "before" state should also be observed visually if possible. The text-property observation above is not a visual check.

### Specification decisions (approved by the user, 16 December 2026)

1. **Hints.** A `hint` or `hint_sw` that is not a `String`, is empty, or is whitespace only is `BAD_HINT` only. A wrong-type hint does not also report `WRONG_TYPE`. A missing key is `MISSING_KEY`.
2. **Options.** An answer that is absent from `o` or appears more than once in `o` is `ANSWER_NOT_IN_OPTIONS`. A repeated answer therefore reports both `BAD_OPTIONS` (not four distinct values) and `ANSWER_NOT_IN_OPTIONS`.
3. **`rubric_rating`.** Returns -1 for malformed terms, an unknown rule id, and any rule with a missing, extra, non-integer or out-of-range parameter.
4. **`RoundBuilder.hint_for`.** Returns `hint_sw` for language `"sw"` and `hint` for any other value. It returns `""` if the value is missing or not a `String`. (Today's `main.gd` `_get_hint` tests for `"en"` instead; both behave the same for `en` and `sw`. Task 10 replaces it.)
5. **Skipped arithmetic.** `validate_puzzle` does not call `compute_next_term` or `check_terms_follow_rule` when `terms` is not an Array or `rule` is not a Dictionary. This was verified by an instrumented scratch copy (call counter), not only from the error lists.

### Edited pre-existing hints (for task 6.7)
- **Date:** 16 December 2026.
- **Puzzle:** easy[0], terms [3, 6, 12, 24], rule mul, n=2.
- **hint:** old "Double the previous number." -> new "Multiply by 2 each time."
- **hint_sw:** old "Zidisha namba iliyotangulia mara mbili." -> new "Zidisha kwa 2 kila mara."
- **Reason:** lint warning HINT_MISSING_PARAM, because the number 2 was absent from both hints.
- **Approval:** approved by the user.
- **Consequence for task 6.7:** these two hints are NOT unmodified pre-existing project text. Task 6.7 must record their author as "pre-existing project text, reworded 16 December 2026 with user approval" (or equivalent), and their rows start as `not_reviewed` with the reworded text.
### Gate 1 record (task 4: logic scripts load)

- **Date:** 16 December 2026 (system date 2026-12-16).
- **Status:** PASSED.
- **Command:** `godot --path c:\Development\AfriMind --headless --quit`, run as `C:\Users\Admin\Downloads\Compressed\godot\godot.exe` (Godot Engine v4.8.stable.official.6b1d9928d). The earlier executable path used in tasks 1 to 2 no longer exists, so the executable in `...\Compressed\godot\` was used.
- **Exit code:** 0 (read from the process object after the run).
- **Output observed:** stdout was only the version banner `Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org`. stderr was empty (0 bytes). No parse or runtime errors.
- **Supplementary check, because `--quit` alone loads `main.tscn` and does not compile the new scripts:** a temporary script outside the project (deleted afterwards) ran with `--headless --quit-after 300 --script` and loaded `res://scripts/puzzle_bank.gd` and `res://scripts/round_builder.gd`. It wrote `puzzle_bank loaded: true` and `round_builder loaded: true` (`can_instantiate()`), and stderr was empty. The exit code of this second run was not captured, so none is claimed for it.
- **Scope:** Gate 1 shows only that the logic scripts load without script errors. It does not cover the permanent tests (task 5), the shipped bank (still empty), Gate 2, the instruction-label visual check (not run) or any gameplay regression.

### Review record (fill in only when a review actually happens)

- Independent English hint reviewer: not assigned.
- Difficulty reviewer: not assigned.
- Kiswahili native-speaker reviewer: not assigned.
- English hint review date and result: not done.
- Difficulty review date and result: not done.
- Kiswahili review date and result: not done.
- Requested changes: none recorded.
- `docs/hint-review.md` status: created in task 6.14 (150 rows, all `not_reviewed`, reviewer `not assigned`). No review has taken place.
- `docs/difficulty-review.md` status: created in task 6.14 (25 sample rows, all `not_reviewed`, reviewer `not assigned`). No review has taken place.

### v2 revision record (tasks 6.9 to 6.15)

- Task 6.5 is the historical v1 calibration task. Its checkbox stays complete, and its evidence file `tests/logs/task-6.5-evidence.md` (last written 23 December 2026) describes rubric v1 and was not changed. The v2 revision is recorded separately in tasks 6.9 to 6.15 and in `tests/logs/task-6.5-revision-v2-evidence.md`.
- Tasks 5.14 to 5.17 keep their historical completion. Their evidence files `tests/logs/task-5.14-evidence.md` to `task-5.17-evidence.md` are v1 evidence (they describe the v1 rubric, including the Length modifier). The rubric tests were rewritten for v2 in task 6.11, and the v2 results are in `tests/logs/task-6.5-revision-v2-evidence.md`.
- Gate 4b cannot pass with fewer than three reviewers without the user's explicit approval (requirement 2.22). Task 15.2 is to be run with three to five reviewers of different mathematics confidence as planned in `docs/difficulty-review.md`. Task 15.2 states the same count.
- Tasks 6.6, 6.7 and 6.8 are complete (evidence in `tests/logs/task-6.6-evidence.md`, `task-6.7-evidence.md` and `task-6.8-evidence.md`). Task 6.16 is complete (evidence in `tests/logs/task-6.16-evidence.md`). Task 6.17 (added 27 December 2026) is not started. Task 7 (gate 2) and tasks 9 to 15 are not started. No gate is claimed as passed.

## Task Dependency Graph

```json
{
  "waves": [
    { "id": 0, "tasks": ["1.1", "3.1"] },
    { "id": 1, "tasks": ["1.2"] },
    { "id": 2, "tasks": ["1.3", "1.4", "2.1"] },
    { "id": 3, "tasks": ["1.5", "2.2", "3.2"] },
    { "id": 4, "tasks": ["4"] },
    { "id": 5, "tasks": ["5.1", "6.1", "8.1"] },
    { "id": 6, "tasks": ["5.2", "5.3", "5.4", "5.5", "5.6", "5.7", "5.8", "5.9", "5.10", "5.11", "5.12", "5.13", "5.14", "5.15", "5.16", "5.17", "6.2", "8.2", "8.3", "9.1"] },
    { "id": 7, "tasks": ["6.3", "9.2"] },
    { "id": 8, "tasks": ["6.4", "9.3"] },
    { "id": 9, "tasks": ["6.5"] },
    { "id": 10, "tasks": ["6.9"] },
    { "id": 11, "tasks": ["6.10"] },
    { "id": 12, "tasks": ["6.11"] },
    { "id": 13, "tasks": ["6.12", "6.13"] },
    { "id": 14, "tasks": ["6.14"] },
    { "id": 15, "tasks": ["6.15"] },
    { "id": 16, "tasks": ["6.6"] },
    { "id": 17, "tasks": ["6.7"] },
    { "id": 18, "tasks": ["6.8"] },
    { "id": 19, "tasks": ["6.16"] },
    { "id": 20, "tasks": ["6.17"] },
    { "id": 21, "tasks": ["7"] },
    { "id": 22, "tasks": ["10.1"] },
    { "id": 23, "tasks": ["10.2"] },
    { "id": 24, "tasks": ["10.3", "10.4", "10.5"] },
    { "id": 25, "tasks": ["11.1", "12.1"] },
    { "id": 26, "tasks": ["11.2", "12.2"] },
    { "id": 27, "tasks": ["13.1", "13.2"] },
    { "id": 28, "tasks": ["13.3", "13.4", "13.5"] },
    { "id": 29, "tasks": ["14.1", "14.2", "14.3", "15.1", "15.2", "15.3"] },
    { "id": 30, "tasks": ["15.4"] },
    { "id": 31, "tasks": ["15.5"] }
  ]
}
```
