# Design Document

## Overview

This design adds five Difficulty Levels (Beginner, Easy, Intermediate, Advanced, Expert) to the Number Challenge. The player taps Play, picks a level on a new Level Screen, and plays a Round of `TOTAL_QUESTIONS` puzzles from that level. All gameplay (question display, answers, scoring, results) keeps one implementation in `scripts/main.gd`.

Key decisions:

1. **Puzzle data, rule definitions, validation and hint linting live together in `res://scripts/puzzle_bank.gd` (approved).** The data is static GDScript constants, which work offline and need no parsing. No `scripts/puzzle_validator.gd` is created. A steering wording change that permits constants is proposed in the Risks section and applied only after implementation is verified.
2. **Round selection and scoring helpers move to `res://scripts/round_builder.gd`.** This is a UI-free `RefCounted` script with static functions. Future Word and Memory modes can reuse it.
3. **Responsibilities.** `puzzle_bank.gd` holds puzzle data, rule math, validation, rating and hint lint. `round_builder.gd` holds round selection and round logic. `main.gd` holds screens and UI interaction. `tests/` holds automated GDScript tests.
4. **The Level Screen follows the existing code-built pattern** (`_build_level_screen()`, `_show_level_screen()`) in `main.gd`. No scenes, theme resources, components or `ui_tokens.gd` are created.
5. **Puzzles gain three fields**: `terms` (the integer sequence values, separate from the display text `q`), `d` (integer difficulty rating 1 to 20) and `rule` (a machine-readable Rule_Spec). The math validator computes the expected next term from `terms` and `rule` only and compares it with `a`. It never reads `q`, `o` or hints. The puzzle shape in `coding-standards.md`, `product.md` and `structure.md` is updated by a task after implementation.
6. **Hints are checked separately, and the validator is read-only.** The math validator does not prove that a natural-language hint is accurate, and it never repairs or modifies a puzzle. Hint lint warnings are separate from validation errors. Hints get zero lint warnings and a recorded human review, with independent English review and native-speaker Kiswahili review. One rubric sets every `d`.
7. **No persistence.** The Selected Level lives only in a script variable.
8. **Tests are a headless GDScript script** with a seeded random generator, because Godot has no built-in property-testing library and third-party addons need approval.

## Architecture

```mermaid
flowchart TD
    Home[Home Screen] -- Play --> Levels[Level Screen]
    Levels -- level chosen --> Start[_start_round level]
    Start --> RB[RoundBuilder.build_round]
    RB --> PB[PuzzleBank.get_puzzles]
    RB --> Game[Game screen: question, answers, feedback]
    Game -- last answer + Next --> Results[Results view]
    Results -- Play Again --> Start
    Results -- Change level --> Levels
    Game -- HOME --> Home
    Levels -- HOME --> Home
    Results -- HOME --> Home
```

Responsibilities:

| Unit | Responsibility | UI code? |
|---|---|---|
| `scripts/puzzle_bank.gd` | Puzzle data constants and read access; rule math; puzzle and bank validation; hint lint. No round building. | No |
| `scripts/round_builder.gd` | Select and order a Round, check answers, pick hint, pick result message key, reset-state helper | No |
| `scripts/main.gd` | Screens, localization, input handlers, round state variables | Yes |
| `tests/run_tests.gd` | Headless checks for the two logic scripts and the localization tables (approved folder) | No |

Both new scripts are loaded with `const PuzzleBank = preload("res://scripts/puzzle_bank.gd")` to avoid adding `class_name` entries. Each gets a Godot-generated `.uid` file, which is kept next to it.

## Components and Interfaces

### `puzzle_bank.gd` (extends `RefCounted`)

This single file holds puzzle data, mathematical rule definitions, validation and hint linting (approved). A separate `puzzle_validator.gd` is not created. The file has three clearly separated parts. It contains no UI code, no node references and no `_tr` calls. Round building is not in this file.

| Part | Contents | Reads `BANK`? |
|---|---|---|
| 1. Data | Constants and read access | Yes |
| 2. Rules and math | `compute_next_term`, `check_terms_follow_rule` | No |
| 3. Validation, rating and lint | `validate_puzzle`, `validate_bank`, `lint_hints`, `rubric_rating`, `format_question` | Only through the default argument of `validate_bank` |

#### Puzzle record

Every puzzle in `BANK` is a dictionary with exactly these eight keys:

| Key | Type | Meaning | Used by |
|---|---|---|---|
| `q` | `String` | Question display text shown to the player, for example `"3, 6, 12, 24, ?"`. Display only. | `main.gd` |
| `terms` | `Array` of `int` | The given sequence terms, 4 to 8 values, for example `[3, 6, 12, 24]`. Mathematical data only. | Math validation, duplicate check |
| `a` | `int` | The correct answer, the term that follows `terms`. | Answer checking, math comparison |
| `o` | `Array` of 4 distinct `int` | The answer options. Contains `a` exactly once. | Answer buttons |
| `hint` | `String` | English hint. | `main.gd` |
| `hint_sw` | `String` | Kiswahili hint. | `main.gd` |
| `d` | `int`, 1 to 20 | Difficulty rating inside the level's band. | Round_Builder ordering |
| `rule` | `Dictionary` | Rule_Spec: `{"id": String, ...integer params}`. | Math validation |

Display text and mathematical data are separate. The math code never reads `q`. The validator only compares `q` with the text it builds from `terms` (see `format_question`).

#### Constants (Part 1)

```gdscript
const LEVELS: Array[String] = ["beginner", "easy", "intermediate", "advanced", "expert"]
const PUZZLES_PER_LEVEL := 15
const MIN_TERMS := 4
const MAX_TERMS := 8
const MAX_ABS_VALUE := 1000000      # limit for every term and every computed next term
const MAX_PARAM := 1000             # upper limit for every rule parameter
const RATING_BANDS := {             # inclusive [min, max] of field d
    "beginner": [1, 4], "easy": [5, 8], "intermediate": [9, 12],
    "advanced": [13, 16], "expert": [17, 20],
}
const RULES := {                    # rule id -> parameter name -> minimum value
    "add": {"n": 1}, "sub": {"n": 1},
    "mul": {"n": 2}, "div": {"n": 2},
    "square": {}, "cube": {}, "fibonacci": {},
    "growing_add": {"first": 1, "delta": 1},
    "mul_add": {"m": 2, "n": 1},
    "alt_add": {"x": 1, "y": 1},
}
const BANK := {
    "beginner": [ {...}, ... ],     # 15 puzzles
    "easy": [ ... ], "intermediate": [ ... ], "advanced": [ ... ], "expert": [ ... ],
}
```

`BANK`, `LEVELS`, `RATING_BANDS` and `RULES` are static GDScript constants (approved). They load with the script, work offline and need no parsing. GDScript constant arrays and dictionaries are read-only, so the getters return deep copies.

Error codes are string constants named `ERR_<CODE>` whose value is `<CODE>`: `UNKNOWN_LEVEL`, `MISSING_KEY`, `UNKNOWN_KEY`, `WRONG_TYPE`, `MALFORMED_TERMS`, `BAD_OPTIONS`, `ANSWER_NOT_IN_OPTIONS`, `RATING_OUT_OF_BAND`, `UNKNOWN_RULE`, `MISSING_PARAM`, `EXTRA_PARAM`, `NON_INTEGER_PARAM`, `PARAM_OUT_OF_RANGE`, `TERMS_BREAK_RULE`, `NEXT_TERM_INVALID`, `ANSWER_MISMATCH`, `BAD_HINT`, `Q_MISMATCH`, `DUPLICATE_TERMS`, `TOO_FEW_PUZZLES`, `BAD_BANK`. Hint lint codes `HINT_CONTAINS_ANSWER` and `HINT_MISSING_PARAM` are separate and are not error codes.

#### Public interface

```gdscript
# --- Part 1: data access (callers: round_builder.gd, main.gd, tests) ---
static func has_level(level: String) -> bool
    # true if level is one of LEVELS
static func get_puzzles(level: String) -> Array
    # deep copy of that level's puzzles in authored order. [] for an unknown level. Never null.
static func count_puzzles(level: String) -> int
    # number of puzzles at that level, 0 for an unknown level
static func get_bank() -> Dictionary
    # deep copy of BANK (level -> Array of puzzles)

# --- Part 2: rules and math (uses only terms and rule) ---
static func compute_next_term(terms: Array, rule: Dictionary) -> Dictionary
    # success: {"ok": true, "value": <int>}
    # failure: {"ok": false, "errors": Array[Dictionary]}   (Validation_Error shape, level "" and index -1)
static func check_terms_follow_rule(terms: Array, rule: Dictionary) -> Array[Dictionary]
    # [] when every given term after the seed terms equals the rule applied to the terms before it

# --- Part 3: validation (callers: tests and content checks; main.gd does not call it at start-up) ---
static func validate_puzzle(puzzle: Dictionary, level: String = "") -> Array[Dictionary]
    # Validation_Errors for one puzzle. [] means valid. level "" skips the rating-band check.
static func validate_bank(bank: Dictionary = BANK, min_per_level: int = PUZZLES_PER_LEVEL) -> Array[Dictionary]
    # Validation_Errors for the whole bank. [] means valid.
static func lint_hints(puzzle: Dictionary) -> Array[Dictionary]
    # hint warnings (codes HINT_*), never validation errors. [] means no warnings. See "Hint accuracy".
static func rubric_rating(terms: Array, rule: Dictionary) -> int
    # d computed from the difficulty-rating rubric, or -1 for malformed terms or an unknown rule id
static func format_question(terms: Array) -> String
    # "3, 6, 12, 24, ?" built from terms only. Used to author q and to check q.
```

**How callers get puzzles for a level.** `PuzzleBank.get_puzzles(level)` returns the whole pool of 15. `RoundBuilder.build_round` calls it, shuffles, takes `TOTAL_QUESTIONS` and orders by `d`. `main.gd` never reads `BANK` directly.

**How errors are reported.** Every error is a Validation_Error dictionary with the same five keys:

```gdscript
{
    "code": "UNKNOWN_RULE",          # one of the error codes above
    "level": "advanced",             # level name, or "" when not known
    "index": 3,                      # position in the level pool, or -1 when not known
    "field": "rule.id",              # "terms", "a", "o", "d", "rule.n", "hint_sw", "q", "bank", ...
    "message": "Unknown rule id 'cubic'."   # developer-facing English only, not shown to players
}
```

`validate_puzzle` sets `level` from its argument and `index` to -1. `validate_bank` fills in `level` and `index` for every puzzle error. Errors are returned in an array and never raised. Validation does not call `assert`, `push_error` or `print`, so a bad puzzle cannot stop a test run or the game. The test runner prints each error as `<level>[<index>] <field> <code>: <message>`.

#### Rule_Spec and rule table (Part 2)

`rule` is `{"id": String, ...}` with one integer entry per parameter named in `RULES[id]`. It holds no free text. In the table, `t[i]` is `terms[i]` counting from 0, `last` is the final given term, and `count` is the number of given terms.

| `id` | Parameters (minimum) | Meaning | Next term from the given terms |
|---|---|---|---|
| `add` | `n` (1) | add `n` | `last + n` |
| `sub` | `n` (1) | subtract `n` | `last - n` |
| `mul` | `n` (2) | multiply by `n` | `last * n` |
| `div` | `n` (2) | divide by `n`, exact | `last / n`, and `last % n` must be 0 |
| `square` | none | consecutive squares | `(k + count)^2`, where `k` is the integer square root of `t[0]` (`t[0]` must be a perfect square, `k >= 1`) |
| `cube` | none | consecutive cubes | `(k + count)^3`, where `k` is the integer cube root of `t[0]` (`k >= 1`) |
| `fibonacci` | none | sum of the previous two | `t[count-1] + t[count-2]` |
| `growing_add` | `first` (1), `delta` (1) | the added amount starts at `first` and rises by `delta` | `last + first + (count-1)*delta` |
| `mul_add` | `m` (2), `n` (1) | multiply by `m`, then add `n` | `last * m + n` |
| `alt_add` | `x` (1), `y` (1) | add `x`, then `y`, alternating, starting with `x` | `last + x` if `count-1` is even, otherwise `last + y` |

Every parameter must have type `TYPE_INT` and lie in `[minimum, MAX_PARAM]`. A `bool`, a `float` (including `2.0`), a `String` and `null` are not integers.

**`compute_next_term(terms, rule)`** works only from `terms` and `rule`:

1. Check the rule structure. Return a failure for an unknown id (`UNKNOWN_RULE`), a missing parameter (`MISSING_PARAM`), an extra key (`EXTRA_PARAM`), a parameter that is not an `int` (`NON_INTEGER_PARAM`) or a parameter outside its range (`PARAM_OUT_OF_RANGE`). No arithmetic runs on a rule that fails this step. An unknown id is never guessed, defaulted or evaluated dynamically: the id is looked up in `RULES` first and rejected if absent, so the step code is only reached for known ids.
2. Check `terms`. Return `MALFORMED_TERMS` if `terms` is not an `Array`, has fewer than `MIN_TERMS` or more than `MAX_TERMS` items, has an item that is not an `int` (including `bool` and `float`), or has an item whose absolute value is above `MAX_ABS_VALUE`.
3. Apply the step for the rule. If the result is not an integer (inexact `div`, `t[0]` not a perfect square or cube) or its absolute value is above `MAX_ABS_VALUE`, return `NEXT_TERM_INVALID`.
4. Return `{"ok": true, "value": result}`.

**`check_terms_follow_rule(terms, rule)`** repeats the structure checks of steps 1 and 2. Then, for every position `i` after the seed terms (position 1 for every rule except `fibonacci`, which starts at position 2), it applies the same step to `terms[0..i-1]` and compares with `terms[i]`. Each mismatch is a `TERMS_BREAK_RULE` error with `field` `terms[i]`. Because it uses the same step code as `compute_next_term`, the two cannot disagree about a rule.

#### Puzzle validation (Part 3)

`validate_puzzle(puzzle, level)` collects every error it can find instead of stopping at the first:

1. All eight keys are present (`MISSING_KEY`), have the right type (`WRONG_TYPE`), and no other key exists (`UNKNOWN_KEY`).
2. Math: call `check_terms_follow_rule` and `compute_next_term`. If the structure of `terms` or `rule` is bad, their errors are returned and the answer comparison is skipped. Otherwise the computed `value` is compared with `a`, and a difference is `ANSWER_MISMATCH`. The comparison reads `a` only as the value being checked. It reads no other field.
3. `o` is an array of exactly four distinct `int` values (`BAD_OPTIONS`) and contains `a` exactly once (`ANSWER_NOT_IN_OPTIONS`). An answer that is absent from `o` or that appears more than once in `o` is `ANSWER_NOT_IN_OPTIONS`, so `o` of `[48, 48, 36, 54]` with `a` of 48 reports both `BAD_OPTIONS` and `ANSWER_NOT_IN_OPTIONS` (decision recorded in the tasks.md Notes).
4. `d` is an `int` inside `RATING_BANDS[level]` (`RATING_OUT_OF_BAND`). Skipped when `level` is `""`. A non-empty level that is not in `LEVELS` is `UNKNOWN_LEVEL`.
5. `hint` and `hint_sw` are non-empty strings (`BAD_HINT`). A value that is not a `String`, an empty string and a whitespace-only string are each `BAD_HINT` only. A wrong-type hint does not also report `WRONG_TYPE`. A missing hint key is still `MISSING_KEY`.
6. `q` is exactly equal to `format_question(terms)` for this milestone (`Q_MISMATCH`). This is a string comparison. No number is read out of `q`.

`validate_bank(bank, min_per_level)` checks that the keys of `bank` are exactly `LEVELS` (`BAD_BANK`), that each level has an array with at least `min_per_level` puzzles (`TOO_FEW_PUZZLES`), calls `validate_puzzle` for each puzzle, and reports two puzzles of one level with equal `terms` (`DUPLICATE_TERMS`).

#### Read-only behavior

Every function in `puzzle_bank.gd` that receives a puzzle, a bank, terms or a rule treats the argument as read-only. `validate_puzzle`, `validate_bank`, `compute_next_term`, `check_terms_follow_rule`, `lint_hints`, `rubric_rating` and `format_question`:

- never assign to, append to, erase from, sort or otherwise modify an argument or a nested array or dictionary of it (for example `o` is never sorted, `terms` is never trimmed, and a missing key is never filled in);
- never coerce a value to repair it (a `float` `2.0` is reported as non-integer, not converted to `2`);
- never write to `BANK`, which is a constant;
- return new dictionaries and arrays that do not share references with the input;
- return the same result when called twice on the same input.

A problem is only reported, never fixed. Fixing a puzzle is an edit to `BANK` made by a person.

#### Hint accuracy

The math validation proves that `a` follows from `terms` and `rule`. It does not prove that `hint` or `hint_sw` describes that rule correctly, because a hint is natural language. Hints are checked separately, and hint results are kept apart from validation results:

1. **Automated lint (`lint_hints(puzzle) -> Array[Dictionary]`).** It returns warnings, not errors, and is a prompt for review, not proof. Each warning has the same five keys as a Validation_Error but its `code` starts with `HINT_`. It reports `HINT_CONTAINS_ANSWER` when `hint` or `hint_sw` contains `a` as a standalone number, and `HINT_MISSING_PARAM` when a rule parameter that a reader needs (`n`, `first`, `delta`, `m`, `x`, `y`) does not appear as a standalone number in the hint. `validate_puzzle` and `validate_bank` never return `HINT_` codes. `lint_hints` never returns validation codes. A hint that is not a non-empty string is a structural `BAD_HINT` validation error, not a lint warning. `lint_hints` skips a hint value that is not a `String`, is empty, or is whitespace only, without trimming or rewriting the stored value. The approved behavior for each hint value is:

   | Hint value | `validate_puzzle()` | `lint_hints()` |
   |---|---|---|
   | Empty string `""` | `BAD_HINT` | No warning |
   | Whitespace-only string | `BAD_HINT` | No warning |
   | Non-empty hint missing a required rule parameter | No hint validation error | `HINT_MISSING_PARAM` |
   | Non-empty hint containing the answer | No hint validation error | `HINT_CONTAINS_ANSWER` |
2. **Zero warnings in the shipped bank.** The shipped-bank test requires zero lint warnings and has no allow-list. If a correct hint triggers a warning, the author rewords the hint.
3. **Recorded human review.** Every `hint` and every `hint_sw` is reviewed against its `rule` and `terms` and recorded in `docs/hint-review.md` (created during content authoring, see "Hint review record"). The reviewer checks that the hint (a) describes the same rule as `rule.id` and its parameters, (b) does not state the answer, (c) suits the level, and (d) for `hint_sw`, reads as natural Kiswahili with the same meaning.
4. **Independent English review.** The person who wrote an English hint cannot be its reviewer. The record names both.
5. **Native-speaker Kiswahili review.** Every `hint_sw` is reviewed by a native Kiswahili speaker (Requirement 11).
6. **Honest records.** A row is marked `passed` only after a review has taken place. Author and reviewer fields stay `not assigned` until a person is named, and no reviewer is invented.
7. **Approved hint wording per rule.** A table of one approved English and Kiswahili wording pattern per rule id (for example `add`: "Add {n} each time." / "Ongeza {n} kila mara.") sits at the top of `docs/hint-review.md` so that hints stay consistent. Puzzles may use other wording if the review passes.

#### Hint review record (`docs/hint-review.md`)

The record is one table with one row for each puzzle and language, so 150 rows for 75 puzzles. Each row has these fields:

| Field | Meaning |
|---|---|
| `id` | Unique row id: `<level>-<index>-<lang>`, for example `advanced-07-sw`. `index` is the zero-based position in that level's array in `BANK`, written with two digits. |
| `level` | `beginner`, `easy`, `intermediate`, `advanced` or `expert` |
| `index` | Position in the level's array in `BANK` |
| `puzzle_terms` | The `terms` array, to identify the puzzle even if the bank is reordered |
| `rule` | The rule id and parameters, for example `mul_add m=2 n=3` |
| `language` | `en` or `sw` |
| `field` | `hint` for `en`, `hint_sw` for `sw` |
| `hint_text` | The exact hint text that was reviewed |
| `author` | Person who wrote the hint, or `not assigned` |
| `reviewer` | Person who reviewed it, or `not assigned` |
| `reviewer_type` | `independent_english` for `en`, `native_kiswahili` for `sw` |
| `review_status` | `not_reviewed`, `changes_requested` or `passed` |
| `review_date` | Date of the review, or empty until it happens |
| `comments` | The reviewer's comments and any requested change |

Rules for the record:

- `review_status` starts as `not_reviewed` for every row, and `reviewer` starts as `not assigned`.
- For `en` rows, `reviewer` must differ from `author`. A row cannot be `passed` if they are the same person or if either is `not assigned`.
- For `sw` rows, `reviewer` must be a native Kiswahili speaker, and the row cannot be `passed` while `reviewer` is `not assigned`.
- `hint_text` must equal the current hint in `BANK`. If a hint is edited after review, its row goes back to `not_reviewed`. A row whose `hint_text` differs from `BANK` is stale and does not count.
- `docs/hint-review.md` is a project document under `docs/`, next to `docs/design-system.md`.

`tests/run_tests.gd` has a release mode, `godot --path . --headless --script res://tests/run_tests.gd -- --release`. In release mode it reads `res://docs/hint-review.md` and `res://docs/difficulty-review.md`, and fails unless there are 150 hint rows (one for each puzzle and language), every `hint_text` matches `BANK`, every hint row is `passed`, English reviewers differ from authors, no reviewer is `not assigned`, and the difficulty record has the required sample with every row `reviewed`. This check proves the record is complete and current. It cannot prove that a real review took place, so the human release gate in task 15 still applies. Normal test runs do not use the release mode and report the release checks as skipped.

The release does not depend on lint alone. A shipped puzzle needs a clean lint result and a recorded passing review for both hints.

### `round_builder.gd` (extends `RefCounted`)

```gdscript
static func build_round(level: String, count: int, rng: RandomNumberGenerator) -> Array
    # shuffle the level pool with rng, take `count`, then sort by d ascending
    # (ties keep shuffled order by sorting on [d, shuffled_index]).
    # Returns [] if the pool has fewer than `count` puzzles (caller shows an error state).
static func is_correct(puzzle: Dictionary, chosen: int) -> bool
static func score_after(score: int, puzzle: Dictionary, chosen: int) -> int   # score + 1 if correct else score
static func hint_for(puzzle: Dictionary, language: String) -> String          # "hint_sw" for "sw", otherwise "hint" (any other language value falls back to English). "" if the value is missing or not a String.
static func result_message_key(score: int) -> String   # "excellent" if >= 8, "good" if >= 5, else "try_again"
static func new_round_state() -> Dictionary            # {"question_index": 0, "score": 0, "answered": false}
```

The result thresholds (8 and 5) are copied from the current `_show_results`. They do not depend on level, which satisfies Requirement 6.7. They are not scaled to `TOTAL_QUESTIONS`, matching today's behavior.

### `main.gd` changes

New state: `selected_level: String`, `round_puzzles: Array`, `rng := RandomNumberGenerator.new()` (randomized once in `_ready`). The `puzzles` array is removed and every use becomes `round_puzzles`.

| Function | Change |
|---|---|
| `_build_level_screen()` | New. Full-rect `Control` containing a `MarginContainer` (28 px, as home), a top row (HOME, language toggle), a title, and a `ScrollContainer` holding a `VBoxContainer` with one group per level: a 58 px secondary-style `Button` (level name) and a 14 px muted autowrapped description `Label`. All five buttons use `_make_home_button`-style styling with a taller minimum; no gold button. |
| `_show_level_screen()` | New. Shows the level screen, hides home and `root_box`. |
| `_show_home_screen()` | Also hides the level screen. |
| `_on_play_pressed()` | New. Replaces the Play button's direct call to `_start_number_game`; calls `_show_level_screen()`. |
| `_start_number_game()` | Renamed `_start_round(level)`. Sets `selected_level`, builds `round_puzzles`, resets `question_index`, `score`, `answered`, restores button styles, shows the first question. |
| `_on_level_pressed(level)` | New handler bound per button; calls `_start_round(level)`. |
| `_on_next_pressed()` | On the Play Again press, calls `_start_round(selected_level)` instead of only resetting the counters. |
| `_on_answer_pressed()` | Uses `RoundBuilder.is_correct` and `RoundBuilder.score_after`. |
| `_show_results()` | Uses `RoundBuilder.result_message_key(score)`. Shows the level name and the Change Level button. |
| `_update_language_text()` | Uses `RoundBuilder.hint_for`. Refreshes `level_label` and level-screen text. |
| `_toggle_language()` | Also refreshes level-screen text. |
| `_tr()` | Adds the keys listed below to both dictionaries. |
| `_show_how_to_play()` and `_show_about()` | Read title and body through `_tr`, inserting `TOTAL_QUESTIONS` into the body. Dialog size stays `Vector2i(420, 220)`. |
| `instruction_label` | New script-level variable, assigned in `_build_interface()`. `_update_language_text()` and `_update_instruction()` use it instead of the node-path lookup, but only if task 3 confirms the path fails. |

New game-screen widgets, built in `_build_interface()`:

- `level_label` (14 px, gold, centered) placed under the subtitle. It shows the Selected Level name during a Round and on the results view.
- `change_level_button` (58 px, secondary style) in the card below Next. It is visible only on the results view and opens the level screen.

The Next button stays the only gold button on the game screen.

### Localization keys (added to both `en` and `sw`)

| Key | English | Kiswahili (to be reviewed by a native speaker) |
|---|---|---|
| `choose_level` | CHOOSE YOUR LEVEL | CHAGUA KIWANGO CHAKO |
| `level_beginner` | BEGINNER | MWANZO |
| `level_easy` | EASY | RAHISI |
| `level_intermediate` | INTERMEDIATE | WASTANI |
| `level_advanced` | ADVANCED | YA JUU |
| `level_expert` | EXPERT | MTAALAMU |
| `level_desc_beginner` | One simple step each time. | Hatua moja rahisi kila mara. |
| `level_desc_easy` | Adding, subtracting, doubling and halving. | Kuongeza, kupunguza, kuzidisha mara mbili na kugawanya. |
| `level_desc_intermediate` | Squares and numbers built from earlier ones. | Namba za mraba na namba zinazotokana na zilizotangulia. |
| `level_desc_advanced` | Patterns that change as they go. | Mifumo inayobadilika inapoendelea. |
| `level_desc_expert` | The toughest sequences. Think carefully. | Mfuatano mgumu zaidi. Fikiria kwa makini. |
| `level_current` | Level: %s | Kiwango: %s |
| `change_level` | CHANGE LEVEL | BADILISHA KIWANGO |
| `back_home` | HOME | NYUMBANI |
| `round_unavailable` | No puzzles for this level yet. | Hakuna vitendawili vya kiwango hiki bado. |
| `how_title` | HOW TO PLAY | JINSI YA KUCHEZA |
| `how_body` | Choose a level, then answer %d number-sequence puzzles. Pick one of four answers. Each correct answer earns 1 point. Use the hint if you get stuck. | Chagua kiwango, kisha jibu vitendawili %d vya mfuatano wa namba. Chagua jibu moja kati ya manne. Kila jibu sahihi hupata alama 1. Tumia dokezo ukikwama. |
| `about_title` | ABOUT AFRIMIND | KUHUSU AFRIMIND |
| `about_body` | AfriMind is a collection of fun brain games designed to help you think, learn and challenge yourself. The Number Challenge has five levels, with %d puzzles in each round. | AfriMind ni michezo ya kufikirisha inayokusaidia kujifunza na kujiburudisha. Changamoto ya Namba ina viwango vitano, na kila raundi ina vitendawili %d. |

All Kiswahili text above is pending native-speaker review (Requirement 11). The dialog bodies are longer than today's text. The dialogs keep their 420x220 size. Testing records, for each dialog and Language, whether the text fits or needs scrolling. If it does not fit, the problem is reported and approval is requested before any dimension is changed (Requirement 10.5 to 10.7).

The level screen's title and HOME button use `_tr`. The level name is looked up as `"level_" + level`.

## Data Models

The puzzle record, rule table and constants are defined in the `puzzle_bank.gd` section above. Example:

```gdscript
{
    "q": "3, 6, 12, 24, ?",
    "terms": [3, 6, 12, 24],
    "a": 48,
    "o": [36, 42, 48, 54],
    "hint": "Double the previous number.",
    "hint_sw": "Zidisha namba iliyotangulia mara mbili.",
    "d": 7,
    "rule": {"id": "mul", "n": 2},
}
```

Bank: a `Dictionary` mapping each level name to an `Array` of puzzles, 15 per level (75 total). Each Round uses `TOTAL_QUESTIONS` (10) of the 15, so replays differ. Rating bands: Beginner 1 to 4, Easy 5 to 8, Intermediate 9 to 12, Advanced 13 to 16, Expert 17 to 20. The bands do not overlap, so level difficulty never decreases from Beginner to Expert, and `d` orders puzzles inside a Round.

### Difficulty-rating rubric

One shared rubric sets `d` for every puzzle at every level: `d = tier_base + modifiers`. The tier base comes from the rule family and its parameters. The modifiers add 0 to 3 in total. Ratings run from 1 to 20. `rubric_rating(terms, rule) -> int` in `puzzle_bank.gd` implements it.

**Notation.** In the rubric, `rule.n`, `rule.m`, `rule.x`, `rule.y`, `rule.first` and `rule.delta` are the integer parameters stored in the puzzle's `rule` dictionary. For example, `rule.n` is the step added by `add`, subtracted by `sub`, or the factor of `mul` and `div`. They are never counts of terms. The number of displayed terms is written `terms.size()`. It is always 4 to 8 (`MIN_TERMS` and `MAX_TERMS`), so a condition such as `rule.n >= 11` is about the step size and can be true (a parameter can be up to `MAX_PARAM`, 1000) even though `terms.size()` can never be 11. `terms.size()` is used only by the Length modifier. `max_term` means the largest absolute value among the displayed terms, and `max_param` means the largest value among the integer parameters in `rule`.

**Proposed rubric constants (provisional until task 6.5 and the difficulty review):**

| Rule family and condition | Tier base | Level band |
|---|---|---|
| `add` or `sub`, with `rule.n` at most 10 and `max_term` at most 500 | 1 | Beginner (1 to 4) |
| `add` or `sub`, with `rule.n` of 11 or more, or `max_term` above 500 | 5 | Easy (5 to 8) |
| `mul` or `div`, with `rule.n` of 2 or 3 | 5 | Easy |
| `mul` or `div`, with `rule.n` of 4 or more | 9 | Intermediate (9 to 12) |
| `square`, `fibonacci` | 9 | Intermediate |
| `cube` | 13 | Advanced (13 to 16) |
| `mul_add` with `rule.m` of 2 and `rule.n` of 9 or less | 13 | Advanced |
| `alt_add` with `rule.x` and `rule.y` both at most 9 | 13 | Advanced |
| `mul_add` with `rule.m` of 3 or more, or `rule.n` of 10 or more | 17 | Expert (17 to 20) |
| `alt_add` with `rule.x` or `rule.y` of 10 or more | 17 | Expert |
| `growing_add` (any `rule.first` and `rule.delta`) | 17 | Expert |

| Modifier (each adds 1 when true) | Condition |
|---|---|
| Size | `max_term` is 100 or more |
| Parameter | `max_param` is 6 or more (rules with no parameters never score this) |
| Length | `terms.size()` is exactly 4 (fewer clues) |

Other constants: rating range 1 to 20 (`RATING_BANDS` in `puzzle_bank.gd`), at most 3 modifier points, `MIN_TERMS` 4 and `MAX_TERMS` 8. `rubric_rating` returns -1 for malformed terms or a rule id that is not in the table, so an unrated puzzle cannot pass the shipped-bank test. No combined or new rule family has a tier. Adding one needs a precise mathematical definition in the rule table, validator support, tests and a rubric tier first.

**Worked examples** (each puzzle also has to pass the validator, which is separate from the rubric):

| `terms` | `rule` | Tier base | Size | Parameter | Length | `d` | Level |
|---|---|---|---|---|---|---|---|
| [12, 14, 16, 18, 20] | `add` `rule.n` = 2 | 1 | 0 | 0 | 0 (5 terms) | 1 | Beginner |
| [7, 14, 21, 28] | `add` `rule.n` = 7 | 1 (`rule.n` is 7, at most 10) | 0 | 1 | 1 | 3 | Beginner |
| [11, 22, 33, 44] | `add` `rule.n` = 11 | 5 (`rule.n` is 11 or more) | 0 | 1 | 1 | 7 | Easy |
| [480, 490, 500, 510, 520] | `add` `rule.n` = 10 | 5 (`rule.n` is 10, at most 10, but `max_term` 520 is above 500) | 1 | 1 | 0 (5 terms) | 7 | Easy |
| [3, 6, 12, 24] | `mul` `rule.n` = 2 | 5 | 0 | 0 | 1 | 6 | Easy |
| [2, 3, 5, 8, 12] | `growing_add` `rule.first` = 1, `rule.delta` = 1 | 17 | 0 | 0 | 0 (5 terms) | 17 | Expert |

The formula gives a consistent, repeatable rating. It does not prove that the rating matches how hard real learners find a puzzle. Calibration is checked by the progression tests and the human difficulty review below, and the rubric constants may be changed only under "Rubric change control" below: one adjustment in task 6.5, then frozen. A single puzzle is never given a rating that the rubric does not produce.

### Difficulty calibration checks

Formula agreement alone is not treated as proof of good calibration. Four separate checks apply:

1. **Formula agreement (automated).** `rubric_rating(terms, rule) == d` for every shipped puzzle.
2. **Rating bounds (automated).** Every `rubric_rating` result is between 1 and 20 for any valid puzzle, lies in the band of its tier, and uses at most 3 modifier points. A puzzle whose `d` falls outside the band of its level is a `RATING_OUT_OF_BAND` validation error.
3. **Progression on the shipped bank (automated example tests).**
   - The minimum `d` of each level is not below the level's band minimum, and the maximum is not above its band maximum.
   - The mean `d` strictly increases from Beginner to Expert.
   - Each level has at least 3 distinct `d` values, and no single `d` value covers more than 60 percent of a level's puzzles, so ratings are not clustered.
   - Intermediate, Advanced and Expert each use at least 2 different rule ids.
   - Round ordering is a separate check of `RoundBuilder`, not of the bank: rounds returned by the real `RoundBuilder.build_round` have non-decreasing `d` (Property 2), and the check reads the returned order without sorting it.
4. **Representative human review (recorded, release gate).** At least 5 puzzles per level (at least 25 of 75) are chosen so that each level's lowest-rated and highest-rated puzzle are included and every rule id in use appears at least once. A reviewer who did not write the puzzle judges each as `too easy`, `appropriate` or `too hard` for its level, and judges whether the order within the level is sensible. Results are recorded in `docs/difficulty-review.md`. If more than 20 percent of the sampled puzzles in a level are judged misplaced, work stops, the evidence is reported and explicit approval is requested. The constants are not changed by the review (see "Rubric change control"). No reviewer is named and no result is entered until the review has actually taken place. Playing real learners through the levels is not part of this milestone and is not claimed.

### Rubric change control

The rubric constants are changed in one place only, and are frozen afterwards:

1. **Initial calibration (task 6.5).** Task 6.5 permits one documented adjustment, for the whole bank, before any human difficulty review. When task 6.5 completes, the constants are frozen, whether or not the adjustment was used. An unused adjustment is not carried forward and is not permission for a later change.
2. **No later change by a task.** Task 15.2 (difficulty review), task 15.4 (applying requested changes) and every other later task must not change a rubric constant, a tier base, a modifier or a threshold, and must not recompute ratings with different constants.
3. **If a review shows a need.** If the human difficulty review, or any later check, shows that the constants need to change (for example more than 20 percent of a level's sample is judged misplaced), work stops. The evidence is reported (level, puzzles, verdicts and counts) and explicit approval is requested. Nothing is changed in the meantime.
4. **If approval is given.** The spec is revised first: the constants table, the worked examples, the example tests, and a written recalibration procedure approved with it. Only then may the constants change. The procedure must follow this order, and must not skip or reorder a step.

   `validate_bank()` checks that each stored `d` is an integer inside its level's rating band (`RATING_OUT_OF_BAND`). It does not check that `d` equals `rubric_rating`. That agreement is a separate shipped-bank test. So right after the constants change, stored ratings can be stale and a full `validate_bank()` could fail for that reason alone. The order below avoids a false failure:

   1. **Validate before the change.** With the current, consistent constants and stored ratings, run the full `validate_bank()` and require zero errors, with 15 puzzles per level. This confirms the structural and rule correctness of all 75 puzzles (keys, `terms`, `rule`, answers, options, `q`, hints as strings, no duplicate `terms`). If it fails, stop and report. Do not change constants on a bank that is already invalid.
   2. **Change the approved constants once**, for the whole bank. Do not run `validate_bank()` or the rating agreement test after this step and before step 3. Their results would reflect stale stored ratings and are not valid.
   3. **Recalculate and store all 75 ratings.** Compute `rubric_rating(terms, rule)` for every puzzle with the new constants and store it as `d` (a person edits `BANK`, the validator never repairs). Do not move a puzzle to another level array in this step. If a new rating falls outside the band of the level array the puzzle is in, do not move it: continue to step 4, where `RATING_OUT_OF_BAND` reports it.
   4. **Run the complete `validate_bank()` and require zero errors**, including `RATING_OUT_OF_BAND` and the 15-per-level check, and the test that `rubric_rating(terms, rule)` equals `d` for every puzzle. If any puzzle is invalid, or a puzzle's new rating belongs to a different level, or a level no longer has 15 puzzles, stop and report which puzzle and which error. Accept no recalibration result from that run.
   5. **Run the full calibration report** (the bank checks and the real `RoundBuilder.build_round` round check, without sorting its output) and every dependent test: the rubric bounds, monotonicity, term-count and example tests, and the shipped-bank tests. Report the observed results. If any check fails, stop and report.
   6. **Reset the affected review records and repeat the human reviews.** Reset every row in `docs/difficulty-review.md` to `not_reviewed`, because a rating change affects the whole sample, and add or change sample rows if a level's lowest or highest rating changed. A rating change alone does not reset hint rows. Reset the hint rows of a puzzle only if its content was rewritten (`terms`, `rule`, `a`, `o`, `q` or a hint), and create new `not_reviewed` rows for any puzzle that is rewritten or moved to a different level, because its row id or content changed. Then repeat the real difficulty review (task 15.2) for the reset rows and pass the later gates again.

   If a separate check is wanted between steps 2 and 3, it may only check structural correctness (every `validate_bank()` error other than `RATING_OUT_OF_BAND` is zero) and must not check agreement with the changed ratings. This plan does not require that check.

5. **Reviews are never carried forward.** No difficulty result recorded under the old constants counts under the new ones.

### Classification of the existing ten puzzles (provisional)

Each puzzle is placed by the rubric, not by its position in the old list. The table shows what the rubric gives today. It stays provisional until the complete bank is authored and reviewed, and it may change if the rubric changes. `q` is the exact output of `format_question(terms)`, which equals today's text.

| Existing `q` | `terms` | `rule` | Rubric working | `d` | Level |
|---|---|---|---|---|---|
| 2, 4, 6, 8, ? | [2, 4, 6, 8] | `add` n=2 | 1 + 0 + 0 + 1 (length) | 2 | Beginner |
| 5, 10, 15, 20, ? | [5, 10, 15, 20] | `add` n=5 | 1 + 0 + 0 + 1 | 2 | Beginner |
| 2, 5, 8, 11, ? | [2, 5, 8, 11] | `add` n=3 | 1 + 0 + 0 + 1 | 2 | Beginner |
| 7, 14, 21, 28, ? | [7, 14, 21, 28] | `add` n=7 | 1 + 0 + 1 (parameter) + 1 | 3 | Beginner |
| 100, 90, 80, 70, ? | [100, 90, 80, 70] | `sub` n=10 | 1 + 1 (size) + 1 + 1 | 4 | Beginner |
| 64, 32, 16, 8, ? | [64, 32, 16, 8] | `div` n=2 | 5 + 0 + 0 + 1 | 6 | Easy |
| 3, 6, 12, 24, ? | [3, 6, 12, 24] | `mul` n=2 | 5 + 0 + 0 + 1 | 6 | Easy |
| 1, 1, 2, 3, 5, ? | [1, 1, 2, 3, 5] | `fibonacci` | 9 + 0 + 0 + 0 (5 terms) | 9 | Intermediate |
| 1, 4, 9, 16, ? | [1, 4, 9, 16] | `square` | 9 + 0 + 0 + 1 | 10 | Intermediate |
| 2, 3, 5, 8, 12, ? | [2, 3, 5, 8, 12] | `growing_add` first=1, delta=1 | 17 + 0 + 0 + 0 | 17 | Expert |

Counts after classification: Beginner 5, Easy 2, Intermediate 2, Advanced 0, Expert 1. New puzzles needed to reach 15 per level: Beginner 10, Easy 13, Intermediate 13, Advanced 15, Expert 14 (65 in total). Several existing puzzles share a rating, so ties inside a round follow the shuffled order (Requirement 2.3 needs non-decreasing order, not strictly increasing).

### Rule families by level for this milestone

| Level | Rule families |
|---|---|
| Beginner | `add`, `sub` with small `n` and small numbers |
| Easy | `add` and `sub` with larger `n` or larger numbers, `mul` and `div` by 2 or 3 |
| Intermediate | `square`, `fibonacci`, `mul` and `div` by 4 or more |
| Advanced | `cube`, `mul_add` with `m` of 2 and a small `n`, `alt_add` with small `x` and `y` |
| Expert | `growing_add` with varied `first` and `delta`, and more challenging `mul_add` (`m` of 3 or more, or `n` of 10 or more) and `alt_add` (`x` or `y` of 10 or more) puzzles |

No combined rule identifier is defined in this milestone. A combined rule may be introduced only after it has a precise mathematical definition in the rule table (with its parameters, minimum values, step formula and exactness conditions), independent support in `compute_next_term` and `check_terms_follow_rule`, validator and property tests, a rubric tier and a hint pattern.

Round state in `main.gd`: `language`, `selected_level`, `round_puzzles`, `question_index`, `score`, `answered`, `last_answer_correct`. All are reset in `_start_round` from `RoundBuilder.new_round_state()`.

## Correctness Properties

A property is a statement that holds for all valid inputs. Each one is tested with at least 100 generated iterations using a seeded `RandomNumberGenerator`.

### Property 1: Round composition

*For any* Difficulty Level and any random seed, `build_round` returns exactly `TOTAL_QUESTIONS` puzzles, no two have the same `terms`, and every one is an element of that level's pool.

**Validates: Requirements 2.2, 2.4, 2.6, 5.6**

### Property 2: Round ordering

*For any* Difficulty Level and any random seed, the `d` values of the puzzles returned by `build_round` are in non-decreasing order.

**Validates: Requirements 2.3**

### Property 3: Validator accepts exactly the valid puzzles

*For any* generated puzzle, `validate_puzzle` returns no errors if and only if the puzzle has exactly the eight keys with the right types, `terms` is well formed, `rule` passes the Rule_Spec check and its next term equals `a`, `o` has four distinct integers and contains `a` once, `d` is an integer inside the level's band, both hints are non-empty strings, and `q` equals `format_question(terms)`. Each generated single mutation (remove or add a key, malform `terms`, duplicate an option, remove the answer from `o`, move `d` out of band, empty a hint, change `q`) is rejected with the matching error code.

**Validates: Requirements 3.1, 3.2, 3.3, 3.11, 3.12, 3.13**

### Property 10: Rule check is independent of the answer

*For any* rule id, valid parameters and seed terms, a `terms` array generated by a test-local reference implementation of the rule is accepted by `check_terms_follow_rule`, and `compute_next_term` returns the reference next term. `validate_puzzle` accepts a puzzle built with that next term as `a`, and rejects it with `ANSWER_MISMATCH` when `a` is any other integer, with `TERMS_BREAK_RULE` when one given term is changed, and with `MISSING_PARAM`, `EXTRA_PARAM`, `NON_INTEGER_PARAM`, `PARAM_OUT_OF_RANGE` or `UNKNOWN_RULE` for a bad rule. Changing only `q`, `o`, `hint` or `hint_sw` never changes the result of `compute_next_term` and `check_terms_follow_rule`.

**Validates: Requirements 3.5, 3.8, 3.9, 3.10**

### Property 4: Duplicate questions are rejected

*For any* generated bank in which two puzzles of one level share the same `terms`, `validate_bank` returns at least one `DUPLICATE_TERMS` error, and for a bank with all-distinct `terms` per level it returns none.

**Validates: Requirements 3.6**

### Property 5: Scoring

*For any* puzzle, any score and any chosen option, `score_after` returns `score + 1` when the chosen option equals `a` and returns `score` otherwise.

**Validates: Requirements 5.1**

### Property 6: Hint follows language

*For any* puzzle, `hint_for(puzzle, "sw")` equals `hint_sw` and `hint_for(puzzle, "en")` equals `hint`.

**Validates: Requirements 5.7**

### Property 7: Round start resets state

*For any* previous values of `question_index`, `score` and `answered`, and any level, the state returned by `RoundBuilder.new_round_state()` has `question_index = 0`, `score = 0` and `answered = false`, and `_start_round` assigns these values to the script variables.

The reset values come from `new_round_state()` so they can be tested without building screens. That `_start_round` applies them is checked by the manual regression run.

**Validates: Requirements 6.6**

### Property 8: Result message depends only on score

*For any* score from 0 to `TOTAL_QUESTIONS`, `result_message_key` returns the same key regardless of the level, and the key is `excellent` for scores of 8 or more, `good` for 5 to 7, and `try_again` below 5.

**Validates: Requirements 6.7**

### Property 9: Missing localization key falls back to the key

*For any* generated string that is not a key in the active Language's dictionary, `_tr` returns that same string.

**Validates: Requirements 7.5**

### Property 11: Validation, linting and rating are read-only

*For any* generated puzzle or bank, valid or invalid, the text produced by `var_to_str` for the argument is identical before and after calls to `validate_puzzle`, `validate_bank`, `compute_next_term`, `check_terms_follow_rule`, `lint_hints`, `rubric_rating` and `format_question`. Calling a function twice on the same input returns equal results. `BANK` compared before and after a full run is identical, and a puzzle with a defect (an unsorted `o`, a `float` parameter, a missing key) is reported and left unchanged.

**Validates: Requirements 3.15**

### Property 12: Lint warnings and validation errors are separate

*For any* generated puzzle, every `code` returned by `validate_puzzle` and `validate_bank` does not start with `HINT_`, and every `code` returned by `lint_hints` starts with `HINT_`. A puzzle with a hint that contains the answer and valid math has no validation error and one or more lint warnings. A puzzle with a wrong answer and clean hints has a validation error and no lint warning.

**Validates: Requirements 3.16, 13.1**

### Property 13: Rubric rating stays within bounds

*For any* rule id in the rule table, parameters inside their allowed range and well-formed terms, `rubric_rating(terms, rule)` is an integer from 1 to 20, equals the tier base plus a modifier total of 0 to 3, and lies inside the band of the tier base. For malformed terms, a rule id that is not in the table, or a rule whose parameters are missing, extra, non-integer or out of range, it returns -1.

**Validates: Requirements 2.8, 2.10**

### Property 14: Rubric rating does not fall when parameters or magnitudes grow, at a constant number of displayed terms

*For any* rule family and well-formed terms, comparing two inputs that have the same rule id and the same `terms.size()`:

- raising one integer parameter of `rule` (for example `rule.n`, within its allowed range), with everything else unchanged, never lowers `rubric_rating`;
- replacing the largest absolute term (`max_term`) with a larger absolute value, with the same number of terms and the same rule, never lowers `rubric_rating`.

The generator always keeps `terms.size()` the same on both sides of the comparison, so the Length modifier is identical on both sides and cannot affect the result. The rubric reads only the sizes of the displayed terms, so the generated terms need not follow the rule for this property. The family-order check below is an example test of the constants table, not a generated property.

**Validates: Requirements 2.10**

### Property 15: Number of displayed terms affects only the Length modifier

*For any* rule and parameters, and any well-formed `terms` array with 4 terms, appending 1 to 4 more terms whose absolute values are not larger than `max_term` (so `max_term` and every threshold stay the same) gives a rating that is exactly 1 lower than the rating of the 4-term array. Arrays with 5, 6, 7 or 8 terms that share the same rule, parameters and `max_term` all give the same rating. `terms.size()` is never read for anything except the Length modifier.

**Validates: Requirements 2.10**

## Error Handling

- **Empty or short pool.** `build_round` returns `[]`. `_start_round` then shows the `round_unavailable` message on the level screen and does not enter the game screen. `validate_bank` reports such levels before release.
- **Invalid puzzle at runtime.** Validation runs in the test script, not at startup, to avoid per-launch cost. A bad puzzle is a content error caught before release. Validators return `Validation_Error` arrays, so a bad puzzle never stops a test run.
- **Unknown rule id or bad rule parameters.** `compute_next_term` and `validate_puzzle` return `UNKNOWN_RULE`, `MISSING_PARAM`, `EXTRA_PARAM`, `NON_INTEGER_PARAM` or `PARAM_OUT_OF_RANGE`, perform no arithmetic for that rule, and report the puzzle as invalid. Nothing is guessed or defaulted.
- **Malformed `terms`.** Reported as `MALFORMED_TERMS`. The rule is not applied to bad terms.
- **Unknown level string.** `get_puzzles` returns `[]`, which follows the empty-pool path.
- **Missing localization key.** `_tr` returns the key text (existing behavior).
- **Language toggle on the level screen.** Handled by refreshing all level-screen labels in `_toggle_language`.

## Testing Strategy

Property-based testing fits the logic scripts (pure functions over data), so Properties 1 to 15 get automated tests. Example-based tests cover the specific failure cases required for the validator, and the read-only and lint-separation checks. UI behavior, layout and navigation use manual regression checks, because they depend on the rendered screen.

**Test runner.** `tests/run_tests.gd` extends `SceneTree`, runs with `godot --path . --headless --script res://tests/run_tests.gd`, prints one PASS or FAIL line per test, and exits with a non-zero code on failure. It uses a fixed seed and logs the seed, so any failure is reproducible. It also has a `-- --calibrate` report mode, used in task 6.5, that prints per-level rating statistics and PASS or FAIL for each calibration check, and a `-- --release` mode for the review-record checks. No third-party addon is used. The `tests/` folder is approved.

**Property tests** (one per property, at least 100 iterations each, tagged `Feature: number-challenge-difficulty-system, Property N: <text>`):

| Test | Property |
|---|---|
| `test_round_composition` | 1 |
| `test_round_ordering` | 2 |
| `test_validator_accepts_exactly_valid` | 3 |
| `test_duplicate_terms_rejected` | 4 |
| `test_scoring` | 5 |
| `test_hint_follows_language` | 6 |
| `test_start_round_resets_state` | 7 |
| `test_result_message_by_score` | 8 |
| `test_tr_missing_key_fallback` | 9 |
| `test_rule_check_independent_of_answer` | 10 |
| `test_validation_is_read_only` | 11 |
| `test_lint_and_validation_are_separate` | 12 |
| `test_rubric_bounds` | 13 |
| `test_rubric_monotonicity_constant_term_count` | 14 |
| `test_rubric_term_count_effect` | 15 |

**Validator example tests** (`test_validator_cases`). Each case starts from a known valid puzzle (the existing `3, 6, 12, 24, ?` puzzle with `rule` `{"id": "mul", "n": 2}` unless stated) and applies one change. The test checks the exact error code, and that the function returns instead of stopping.

| Case | Change | Expected result |
|---|---|---|
| Valid puzzles | None. Also one valid puzzle for each rule id (`add`, `sub`, `mul`, `div`, `square`, `cube`, `fibonacci`, `growing_add`, `mul_add`, `alt_add`). | `[]` |
| Incorrect answer | `a` and the matching option changed to `50` | `ANSWER_MISMATCH` |
| Answer not in options | `o` changed to `[36, 42, 50, 54]` | `ANSWER_NOT_IN_OPTIONS` |
| Duplicate options | `o` changed to `[36, 36, 48, 54]` | `BAD_OPTIONS` |
| Unknown rule id | `rule` changed to `{"id": "cubic", "n": 2}` | `UNKNOWN_RULE`, no `ANSWER_MISMATCH`, no script error |
| Missing rule id | `rule` changed to `{"n": 2}` | `UNKNOWN_RULE` |
| Missing parameter | `rule` changed to `{"id": "mul"}` | `MISSING_PARAM` on `rule.n` |
| Extra parameter | `rule` changed to `{"id": "mul", "n": 2, "z": 1}` | `EXTRA_PARAM` on `rule.z` |
| Extra parameter on a no-parameter rule | `{"id": "square", "n": 1}` | `EXTRA_PARAM` |
| Non-integer parameter, float | `rule` changed to `{"id": "mul", "n": 2.0}` | `NON_INTEGER_PARAM` |
| Non-integer parameter, string | `{"id": "mul", "n": "2"}` | `NON_INTEGER_PARAM` |
| Non-integer parameter, bool | `{"id": "mul", "n": true}` | `NON_INTEGER_PARAM` |
| Parameter out of range | `{"id": "mul", "n": 1}` and `{"id": "mul", "n": 5000}` | `PARAM_OUT_OF_RANGE` |
| Malformed terms, not an array | `terms` changed to `"3, 6, 12, 24"` | `MALFORMED_TERMS` |
| Malformed terms, non-integer item | `[3, 6.0, 12, 24]`, `[3, "6", 12, 24]`, `[3, null, 12, 24]` | `MALFORMED_TERMS` |
| Malformed terms, too few or too many | `[3, 6, 12]` and nine items | `MALFORMED_TERMS` |
| Malformed terms, out of range | an item of `2000000` | `MALFORMED_TERMS` |
| Terms break the rule | `terms` changed to `[3, 6, 13, 24]` | `TERMS_BREAK_RULE` |
| Inexact next term | `{"id": "div", "n": 5}` on `[64, 32, 16, 8]` | `TERMS_BREAK_RULE` or `NEXT_TERM_INVALID` |
| Answer taken from `q` | `q` changed to `"1, 2, 3, 4, ?"` with everything else valid | `Q_MISMATCH` only, and `compute_next_term` still returns 48 |
| Hints and options do not affect math | `hint`, `hint_sw` and `o` replaced | `compute_next_term` returns 48 unchanged |
| Missing or unknown key | key `d` removed; key `x` added | `MISSING_KEY`; `UNKNOWN_KEY` |
| Rating out of band | `d` set to `9` for level `beginner` | `RATING_OUT_OF_BAND` |
| Empty hint | `hint_sw` set to `""` | `BAD_HINT` |
| Bank checks | one level with 14 puzzles; a missing level; two puzzles with equal `terms` | `TOO_FEW_PUZZLES`; `BAD_BANK`; `DUPLICATE_TERMS` |
| Hint lint | hint containing `48`; `mul` hint without the number `2` | `HINT_CONTAINS_ANSWER`; `HINT_MISSING_PARAM` (warnings, not errors) |

**Rubric and progression tests.** Formula agreement alone is not treated as proof of good difficulty calibration, so four kinds of check are used:

| Check | Type | What it asserts |
|---|---|---|
| Bounds | Property 13 | Every valid rating is 1 to 20, equals tier base plus 0 to 3 modifier points, and is inside its tier's band. Unknown rule ids and malformed terms give -1. The add/sub tier conditions use `rule.n` and `max_term`, never `terms.size()`. |
| Monotonicity at constant term count | Property 14 | With the same rule id and the same number of displayed terms, a larger parameter or a larger `max_term` never lowers a rating. |
| Term-count effect | Property 15 | The number of displayed terms changes only the Length modifier: 4 terms score exactly 1 more than 5 to 8 terms, and 5, 6, 7 and 8 terms score the same, when the rule, parameters and `max_term` are equal. |
| Tier table order | Example test | The tier bases along the constants table are non-decreasing: 1, 5, 5, 9, 9, 13, 13, 13, 17, 17, 17. |
| Worked examples | Example test | The six worked examples in the rubric section give the stated `d`. |
| Formula agreement | Shipped-bank example test | `rubric_rating(terms, rule) == d` for all 75 puzzles. |
| Progression | Shipped-bank example tests | Per-level minimum and maximum `d` stay inside the level band. The mean `d` rises strictly from Beginner to Expert. Each level has at least 3 distinct `d` values, and no `d` value covers more than 60 percent of a level. Intermediate, Advanced and Expert each use at least 2 rule ids. Rounds returned by the real `RoundBuilder.build_round` have non-decreasing `d`, which checks round selection and order rather than the bank, and the check does not sort the result. |
| Human difficulty review | Recorded release gate | A sample of at least 5 puzzles per level (at least 25 of 75) is judged by a person who did not write the puzzle, and recorded in `docs/difficulty-review.md`. |

The automated checks can pass while the human review finds a bad calibration. If that happens, work stops and explicit approval is requested. The constants are frozen after task 6.5 and are changed only under "Rubric change control".

**Difficulty review record (`docs/difficulty-review.md`).** One row per sampled puzzle with these fields:

| Field | Meaning |
|---|---|
| `id` | `<level>-<index>`, for example `expert-03` |
| `level`, `index` | Level and zero-based position in that level's array in `BANK` |
| `puzzle_terms`, `rule` | The terms and the rule with parameters, to identify the puzzle |
| `d` and `rubric_rating` | The stored rating and the rubric's value at review time |
| `sample_reason` | Why it is in the sample: `lowest in level`, `highest in level`, `rule coverage` or `random` |
| `author` | Person who wrote the puzzle, or `not assigned` |
| `reviewer` | Person who reviewed it, or `not assigned`. Must differ from `author`. |
| `verdict` | `too_easy`, `appropriate` or `too_hard` for the level |
| `order_comment` | Whether its position among the level's other puzzles is sensible |
| `review_status` | `not_reviewed` or `reviewed` |
| `review_date` | Date of the review, or empty until it happens |
| `comments` | Reviewer's comments and any requested change |

The record also holds a short per-level summary: how many sampled puzzles were judged misplaced, and the decision (`keep rubric` or `rubric changed, sample repeated`). Nothing in this record is filled in until the review has happened.

**Release-mode tests.** `tests/run_tests.gd -- --release` checks that `docs/hint-review.md` has 150 rows, every row is `passed`, `hint_text` equals the hint in `BANK`, English reviewers differ from authors, and no reviewer is `not assigned`. It also checks that `docs/difficulty-review.md` has at least 5 rows per level, includes the lowest and highest `d` of each level, and has every row `reviewed` with a reviewer different from the author. These checks show the record is complete and current. They do not prove that a person really did the review, so the human gate in task 15 still applies. A normal run reports these tests as skipped.

**Example and smoke tests** (run once):

- The real `PuzzleBank.BANK` passes `validate_bank()` (no errors), giving 75 puzzles with 15 per level. This covers 2.1, 2.7 (the ten existing puzzles appear in their classified levels), 3.1 to 3.6, 3.8 to 3.13 and 4.5 on the shipped data.
- `lint_hints` returns no warnings for any shipped puzzle, with no allow-list (3.14, 13.2). `validate_bank()` returns no errors and `rubric_rating(terms, rule)` equals `d` for all 75 puzzles (2.8).
- Release gate, human part: every one of the 150 rows in `docs/hint-review.md` is `passed`, the English reviewer differs from the English author, and the reviewers named are real people who did the review (13.3 to 13.7, 11.1 to 11.5). The release-mode test checks that the record is complete and current. If a row is not reviewed, the gate fails.
- Every key in the `en` dictionary exists in `sw` and the reverse, and every level has a name and a description in both languages (1.5, 7.1).
- `LEVELS` has five entries in the required order (1.2).
- `RoundBuilder` and `PuzzleBank` run with no scene tree, and the source of both files contains no `Control`, `Node`, `get_node`, `_tr` or `preload` of a scene (4.4, 4.6).
- A source search finds no `HTTPRequest`, `ConfigFile`, `FileAccess` or `user://` use added by this feature (9.1, 9.2, 9.4), and no new addons, themes, components or `ui_tokens.gd` (9.6).

**Manual checks** (not automated; follow `testing.md`):

- Home first on start; Play opens the level screen; each of the five levels starts a Round; HOME works on every screen (1.1, 1.3, 1.4, 6.5, 9.5).
- All controls in 8.1 to 8.8, including minimum heights, scrolling on a short window, touch emulation and mouse.
- Level name visible in a Round and on results; Play Again keeps the level; Change Level returns to the level screen (6.1 to 6.4).
- Existing gameplay regression: feedback, answer locking, Next enable, results (5.2 to 5.5).
- Language toggle at home, on the level screen, mid-question, after answering and on results, with a check of Kiswahili clipping on the level screen and the new buttons (7.2 to 7.4).
- Word and Memory still disabled (9.3).
- How to Play and About: text is correct in both languages and shows the 10-question round and the five levels. Each dialog is opened at 420x220 in each language and the fit is recorded. Any text that does not fit is reported and no dimension is changed without approval (10.1 to 10.7).
- Instruction label appears on the puzzle screen in both languages and after a toggle (12.1, 12.2).
- Release gates: Kiswahili native-speaker review of the UI text recorded in `tasks.md` Notes (11.1 to 11.5), and the representative difficulty review recorded in `docs/difficulty-review.md` (2.11).
- The `godot --path . --headless --quit` load check.

## Verification and Release Gates

Six gates apply. A later task or release step cannot start, and cannot be marked complete, until the gate before it has passed on an actual run or an actual recorded review. No gate task is optional.

| Gate | Passes when | Blocks |
|---|---|---|
| 1. Scripts load | `godot --path . --headless --quit` shows no parse or runtime errors for the new scripts | Test runner and content work |
| 2. Bank validation | The test runner passes, `validate_bank()` returns no errors for 75 puzzles (15 per level), `rubric_rating` equals `d`, rating bounds and progression checks pass, and `lint_hints` returns zero warnings | Wiring rounds into `main.gd` (task 10) and every later task |
| 3. Regression and localization | The headless load check, test runner, source search, existing-gameplay regression for all five levels, both-language and layout checks, and the dialog-fit record are done | Steering updates (task 14) and the review gates |
| 4. English hint and difficulty review | Every English hint has a recorded `passed` review by someone other than its author, and the difficulty sample is recorded as `reviewed` | Release readiness |
| 5. Kiswahili native-speaker review | A native speaker has reviewed every `hint_sw` and all new Kiswahili UI text, and changes are applied and retested | Release readiness |
| 6. Release readiness | Gates 1 to 5 have passed, and `tests/run_tests.gd -- --release` passes | Release |

Rules that keep the gates from being bypassed:

- Gate 2 tests (validation, rubric, lint, progression) are required tests. They are not marked optional.
- Round wiring depends on Gate 2. Steering edits depend on Gate 3. Release readiness depends on Gates 1 to 5.
- If a hint, a puzzle, a rubric constant or a Kiswahili string is changed after its review, the affected records go back to `not_reviewed` (or `not done` for the UI string item), the changed content is revalidated and retested, and the affected review is done again by a real reviewer before Gate 4 or 5, and then Gate 6, can pass. A reset row is never marked `passed` or `reviewed` until that review has happened, and no reviewer is invented.
- A gate result is reported only from an actual run or recorded review. A check that could not be run is reported as "not run" and the gate stays open.

## Risks and Open Decisions

### Approved decisions applied in this design

- Puzzle data, rule definitions, validation, rubric rating and hint linting stay together in `scripts/puzzle_bank.gd`. `scripts/puzzle_validator.gd` is not created. Round logic is in `scripts/round_builder.gd` and UI in `scripts/main.gd`. The `tests/` folder is approved.
- The eight-key puzzle record, `q` equal to `format_question(terms)`, and `rule` as an id plus integer parameters.
- The math validator uses only `terms` and `rule`, is read-only, and keeps structured errors with exact codes. Lint warnings are separate.
- Five levels, 15 puzzles per level, 10 questions per round.
- No combined Expert rule is defined. Expert uses `growing_add` with varied parameters and more challenging `mul_add` and `alt_add` puzzles. A combined rule needs a precise definition and independent validator support first.
- One shared rubric: rule-family tier base plus up to three modifiers, ratings 1 to 20. The existing ten puzzles and every `d` stay provisional until the full bank is authored and reviewed.
- Rubric tests cover bounds, monotonicity, formula agreement and progression, plus a recorded human review of a representative sample. Formula agreement alone is not treated as proof.
- English hints get independent review. Kiswahili gets native-speaker review. No reviewer is named and no review is claimed.
- Review records are `docs/hint-review.md` and `docs/difficulty-review.md`.
- Dialogs stay at 420x220. If either language does not fit, the exact issue is reported and approval requested before any change.
- How to Play and About use `_tr` with `TOTAL_QUESTIONS`.
- Steering changes are approved and applied only after implementation is complete and verified.
- Offline-first restrictions remain.

### Proposed steering change (applied only after implementation is verified)

The sentence in `coding-standards.md` under Data-Driven Puzzles currently reads:

> If puzzle data moves out of `main.gd`, use a Godot-native format (`Resource` or JSON under `res://`) and keep it loadable offline.

Proposed replacement:

> If puzzle data moves out of `main.gd`, use a Godot-native format loadable offline: static GDScript constants in `res://scripts/puzzle_bank.gd` (the approved approach for the Number Challenge), or a `Resource` or JSON file under `res://`. Keep display text (`q`) separate from mathematical data (`terms`, `rule`). Keep UI code out of the puzzle data script.

The same task updates the puzzle shape wherever it is described (`coding-standards.md`, `product.md`, `structure.md`, `tech.md`) to `q`, `terms`, `a`, `o`, `hint`, `hint_sw`, `d`, `rule`, replaces references to "the `puzzles` array in `main.gd`" with `PuzzleBank`, and updates `docs/design-system.md` for the level screen. No steering file is edited before then.

### Remaining decisions

1. **Rubric constants.** The tier bases, the 10 and 500 limits for `add` and `sub`, the `mul` and `div` split at `n` of 4, the `mul_add` and `alt_add` Expert thresholds (`m` of 3 or more, `n` or `x` or `y` of 10 or more), and the modifier thresholds (largest term 100, largest parameter 6, 4 terms shown) are proposals. They are confirmed in task 6.5, with at most one documented adjustment for the whole bank, and are frozen when task 6.5 completes. A later change needs explicit approval and the recalibration procedure in "Rubric change control".
2. **Expert supply.** Expert has 14 puzzles to write from `growing_add` varied parameters and challenging `mul_add` and `alt_add`. If this cannot give 14 distinct, valid, reviewable puzzles, the shortfall is reported for approval. No combined rule is invented to fill it.
3. **Difficulty review record.** `docs/difficulty-review.md` is a new document location, proposed here for the representative difficulty review. Confirm it, or name another.
4. **Dialog fit.** Not known until the new text is tested at 420x220 in both languages. Any problem is reported with the exact dialog, language and text, and no dimension changes without approval.
5. **Reviewers.** The independent English hint reviewer, the Kiswahili native speaker, and the difficulty reviewer are not assigned. No review has taken place.

### Risks found in the current code

- **Instruction label lookup (suspected, not confirmed).** `_update_language_text` and `_update_instruction` use `get_node_or_null("MarginContainer/VBoxContainer/PanelContainer/CardVBox/InstructionLabel")`. Godot gives nodes created in code auto-generated names such as `@MarginContainer@2`, so this path likely returns null and the instruction text may never show. Task 3 verifies this by observation before any change. If confirmed, the fix is a script-level `instruction_label` variable, tested in both languages.
- `_restore_button_styles` resets only the normal and hover styles, and the pressed style stays gold with white text (known contrast issue in the design system). Not changed here.
- `_show_home_screen` hides only the home panel and `root_box`. The new level screen must be hidden there too, or it can overlap the home screen.
- Five levels with descriptions can exceed a 960 px high window in Kiswahili. The scroll container covers this, but it needs a visual check.
- Today's results flow reuses `question_index >= TOTAL_QUESTIONS` for Play Again. Changing it to call `_start_round` must keep the existing reset behavior.

### Risks in the design

- The test-local reference implementation of each rule (Property 10) duplicates the rule logic. A shared misunderstanding of a rule would pass both. Hint review and the rule table reduce this risk.
- `terms` and `q` are two copies of the same sequence. `Q_MISMATCH` catches drift between them, and `TERMS_BREAK_RULE` catches wrong `terms`.
- GDScript constant dictionaries are read-only. `get_puzzles` returns deep copies so callers can use them freely.
- Math validation does not prove hint accuracy. Lint can miss wrong hints, so the recorded human review is required.
- The rubric is a formula. It can agree with every `d` and still misjudge difficulty for real learners. The progression tests and the human sample reduce this risk but do not remove it. No learner playtest is part of this milestone.
- A narrow Expert rule set (`growing_add`, challenging `mul_add` and `alt_add`) may give puzzles that feel similar. The progression tests require several distinct ratings, and the difficulty review checks the order.
- The release-mode tests prove the review records are complete and current. They cannot prove that a real review happened.
- Putting all rule, validation, rating and lint code in one file makes `puzzle_bank.gd` large. Its three labelled parts and static interface keep it readable.
- Nothing in this design has been run. No Godot result is claimed until tests are executed during implementation.
