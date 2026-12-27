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
9. **Rubric v2 and content-quality rules (approved by the user on 24 December 2026).** The rubric moves familiar sequences and round steps down, rates the answer instead of the displayed terms, and drops the Length modifier. The validator gains a per-rule minimum term count, near-duplicate detection and an exact 15-per-level count. Hint lint gains a policy for parameters equal to the answer and for Advanced and Expert nudges. Answer options gain quality rules. The basis is the analytical report "Puzzle Difficulty Calibration - Google Gemini.pdf", treated as advice and checked against the code in task 6.9. v1 content that matters for traceability is kept under "superseded" headings. Tasks 6.10 to 6.14 implement the revision.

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
| `terms` | `Array` of `int` | The given sequence terms, 4 to 8 values (from v2, 5 to 8 for `alt_add`, `growing_add` and `mul_add`), for example `[3, 6, 12, 24]`. Mathematical data only. | Math validation, duplicate and near-duplicate checks |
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
const MIN_TERMS_BY_RULE := {        # v2: puzzle-level minimum displayed terms; other rules use MIN_TERMS
    "alt_add": 5, "growing_add": 5, "mul_add": 5,
}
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

Error codes are string constants named `ERR_<CODE>` whose value is `<CODE>`: `UNKNOWN_LEVEL`, `MISSING_KEY`, `UNKNOWN_KEY`, `WRONG_TYPE`, `MALFORMED_TERMS`, `BAD_OPTIONS`, `ANSWER_NOT_IN_OPTIONS`, `RATING_OUT_OF_BAND`, `UNKNOWN_RULE`, `MISSING_PARAM`, `EXTRA_PARAM`, `NON_INTEGER_PARAM`, `PARAM_OUT_OF_RANGE`, `TERMS_BREAK_RULE`, `NEXT_TERM_INVALID`, `ANSWER_MISMATCH`, `BAD_HINT`, `Q_MISMATCH`, `DUPLICATE_TERMS`, `TOO_FEW_PUZZLES`, `BAD_BANK`. The v2 revision adds `TOO_FEW_TERMS` (a rule in `MIN_TERMS_BY_RULE` with too few displayed terms), `NEAR_DUPLICATE` (see "Near-duplicate detection") and `TOO_MANY_PUZZLES` (a level above its maximum count). Hint lint codes `HINT_CONTAINS_ANSWER` and `HINT_MISSING_PARAM` are separate and are not error codes.

`MIN_TERMS_BY_RULE` is a puzzle-level rule checked only by `validate_puzzle`. `compute_next_term`, `check_terms_follow_rule` and `rubric_rating` keep accepting 4 to 8 terms for every rule, so the shared step code and the generators of Properties 10 and 13 are not affected. A separate code is used instead of `MALFORMED_TERMS` because a 4-term `alt_add` is well formed and mathematically checkable. It is a content rule (the pattern must be visible), not a shape error, and it does not block the Math validation.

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
static func validate_bank(bank: Dictionary = BANK, min_per_level: int = PUZZLES_PER_LEVEL, max_per_level: int = PUZZLES_PER_LEVEL) -> Array[Dictionary]
    # Validation_Errors for the whole bank. [] means valid.
    # v2: each level must hold min_per_level..max_per_level puzzles. The defaults make the shipped
    # bank exact (15). Fixtures pass explicit counts. TOO_FEW_PUZZLES below, TOO_MANY_PUZZLES above.
static func lint_hints(puzzle: Dictionary, level: String = "") -> Array[Dictionary]
    # hint warnings (codes HINT_*), never validation errors. [] means no warnings. See "Hint accuracy".
    # v2: level "advanced" or "expert" allows the approved Family_Nudges. Any other value,
    # including "" and unknown strings, requires every parameter (the v1 behavior).
static func rubric_rating(terms: Array, rule: Dictionary) -> int
    # d computed from the difficulty-rating rubric (v2), or -1 when the input cannot be rated:
    # malformed terms, unknown rule id, bad parameters, a term that breaks the rule, or a failing
    # compute_next_term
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

**Value domains (checked against `puzzle_bank.gd` in task 6.9).** `square` and `cube` need `t[0]` to be `k^2` or `k^3` with `k >= 1` (`_exact_root` rejects values below 1), so `t[0]` of 0 or a negative number is never valid for them. Every other rule accepts 0 and negative terms, within `MAX_ABS_VALUE`. Consequences: `fibonacci` accepts `[0, 1, 1, 2, 3]` and also degenerate inputs such as `[0, 0, 0, 0]`; `mul` and `mul_add` accept constant chains such as `[0, 0, 0, 0]` (`mul`) and `[-1, -1, -1, -1, -1]` (`mul_add` m=2 n=1). These are mathematically valid. They are excluded from the shipped bank by authoring (every shipped sequence must change from term to term) and by human review. No validator rule is added for them in this milestone. Parameter minimums are `n` 1 for `add` and `sub`, 2 for `mul` and `div`, `m` 2 and `n` 1 for `mul_add`, and 1 for `first`, `delta`, `x` and `y`, all with maximum `MAX_PARAM` (1000).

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
7. **(v2)** When `terms` is well formed and `rule` passes the structure check, a rule id in `MIN_TERMS_BY_RULE` with fewer displayed terms than its minimum is `TOO_FEW_TERMS` (field `terms`, message for example "Rule 'alt_add' needs at least 5 displayed terms."). The Math validation in step 2 still runs, so a 4-term `alt_add` with a wrong answer reports both `TOO_FEW_TERMS` and `ANSWER_MISMATCH`.

**Shape and structure errors are reported independently (v2 fix).** Task 6.9 confirmed two defects in the current `validate_puzzle`: (a) when `terms` is an Array but `rule` is missing or not a Dictionary, the `terms` shape errors are computed and then dropped; (b) when `terms` is malformed and `rule` is a malformed Dictionary, `check_terms_follow_rule` returns the rule errors first and never reports `MALFORMED_TERMS`. From v2, step 2 works as follows:

1. If `terms` is present and not an Array: one `MALFORMED_TERMS` on `terms` (as now).
2. If `terms` is an Array: `validate_puzzle` calls the shape check itself and reports every shape error, whatever the state of `rule`.
3. If `rule` is a Dictionary: `validate_puzzle` calls the rule structure check itself and reports every structure error, whatever the state of `terms`. A missing `rule` is `MISSING_KEY`, a non-Dictionary `rule` is `WRONG_TYPE` (step 1, unchanged).
4. Only when both checks are clean does it call `check_terms_follow_rule` and `compute_next_term` for `TERMS_BREAK_RULE`, `NEXT_TERM_INVALID` and `ANSWER_MISMATCH`. Their structural errors cannot occur at that point, so no error is reported twice.

Each error appears once. Nothing is repaired or coerced, and no engine error is raised (all type checks use `typeof` before any cast). `compute_next_term` and `check_terms_follow_rule` keep their documented order (rule structure first, then terms), because their callers only need to know that the input is unusable. Their behavior and Property 10 are unchanged.

`validate_bank(bank, min_per_level, max_per_level)` checks that the keys of `bank` are exactly `LEVELS` (`BAD_BANK`), that each level has an array with at least `min_per_level` puzzles (`TOO_FEW_PUZZLES`) and at most `max_per_level` puzzles (`TOO_MANY_PUZZLES`, v2), calls `validate_puzzle` for each puzzle, reports two puzzles of one level with equal `terms` (`DUPLICATE_TERMS`), and reports Near_Duplicates (`NEAR_DUPLICATE`, v2, see below). With the default arguments both limits are `PUZZLES_PER_LEVEL`, so the shipped bank must have exactly 15 per level. Tests that need other sizes pass both counts explicitly, for example `validate_bank(fixture, 2, 2)` for a fixture with two puzzles per level. Existing calls that pass only `min_per_level` keep a maximum of 15. Task 6.10 checks every fixture and passes an explicit maximum where a fixture holds more than 15 puzzles in a level.

#### Near-duplicate detection (v2)

Exact duplicates stay as they are: two puzzles of one level with equal `terms` are `DUPLICATE_TERMS`. Near-duplicates are found with three signatures. In these definitions, `ext(P)` is `P.terms` followed by `compute_next_term(P.terms, P.rule)` (the full chain the player sees and completes), `rev(X)` is `X` reversed, and `diffs(P)` is the first-difference vector of `P.terms` (`terms[i] - terms[i-1]`). A puzzle whose `terms` or `rule` is invalid is skipped by the near-duplicate check, because it already has other errors.

| Signature | Exact test | Scope | Why it is a near-duplicate |
|---|---|---|---|
| Shared run | `ext(A)` and `ext(B)` share a run of at least 4 consecutive equal values, or `ext(A)` and `rev(ext(B))` do | Whole bank, across levels | The player sees a full minimal puzzle (`MIN_TERMS` values) of the other chain, forwards or backwards, and can carry the answer across |
| Same differences | The shorter of `diffs(A)` and `diffs(B)` has at least 2 distinct values and appears as a contiguous run inside the longer | Within one level | The same non-constant step pattern, only shifted to other numbers |
| Integer-scaled mirror | One puzzle is `mul` with factor `n`, the other is `div` with the same `n`, and with `x = abs(first term of the mul puzzle)` and `y = abs(last term of the div puzzle)`, both non-zero, `y % x == 0` or `x % y == 0` | Within one level | The descending chain is the ascending chain multiplied by a whole number and read backwards |

False-positive limits, chosen so that ordinary variety is not flagged:

- **Constant steps are not compared by differences.** Two `add` or `sub` puzzles with the same `n` and different starts (for example `[2, 4, 6, 8]` and `[12, 14, 16, 18, 20]`) have constant difference vectors and are never flagged by "Same differences". They are flagged only if they share a run of 4 values (for example `[2, 4, 6, 8]` and `[4, 6, 8, 10]`), which is a real overlap. The bank has many `add` and `sub` puzzles with the same `n`, and this is intended.
- **Same-direction geometric chains are not flagged.** Two `mul` puzzles with the same `n` (for example `[3, 6, 12, 24]` and `[9, 18, 36, 72]`) are the multiplicative version of "same step, different start". They are allowed, as for `add`.
- **A mirror needs a whole-number scale.** `[4, 12, 36, 108]` (`mul` 3) and `[486, 162, 54, 18, 6]` (`div` 3) are not flagged, because 6 and 4 do not divide each other. The visible numbers differ.
- **Runs of 3 are allowed.** Adjacent slices of one chain that share 3 values, such as `[4, 9, 16, 25, 36]` and `[25, 36, 49, 64]` (shared run `25, 36, 49` after extension), are not flagged.
- **Differences and mirrors are compared within a level only**, because they are about variety inside one round pool. Shared runs are compared across levels as well, because a player who moves up a level would see the same numbers again.

Reporting: pairs are visited in bank order (levels in `LEVELS` order, then by index). For each pair at most one `NEAR_DUPLICATE` is reported, on the later puzzle, with `field` `terms` and a message that names the earlier puzzle and the signature, for example `"Near-duplicate of intermediate[4]: reversed shared run of 5 values."`. Signatures are tried in the table order and the first match is reported. A pair reported as `DUPLICATE_TERMS` is not also reported as `NEAR_DUPLICATE`. The check is read-only, deterministic and returns errors, never raises.

Regression cases (task 6.11 tests them on literal fixtures with the puzzles' current terms and rules; "level" is the level used in the fixture):

| Case | Puzzles (current bank, v1 levels) | Expected |
|---|---|---|
| Same differences, shifted | `advanced-03` [3, 7, 15, 31, 63] and `advanced-04` [1, 5, 13, 29, 61], both `mul_add` m=2 | `NEAR_DUPLICATE` on advanced[4], same differences [4, 8, 16, 32] |
| Differences tail | `advanced-06` [4, 12, 28, 60] against `advanced-03` and `advanced-04` | Two `NEAR_DUPLICATE` errors on advanced[6], one naming advanced[3] and one naming advanced[4], differences [8, 16, 32] |
| Exact reverse | `intermediate-04` [2, 12, 72, 432] (`mul` 6) and `intermediate-08` [2592, 432, 72, 12] (`div` 6) | `NEAR_DUPLICATE` on intermediate[8], reversed shared run of 5 |
| Scaled mirror | `intermediate-05` [1, 4, 16, 64] and `intermediate-06` [2048, 512, 128, 32] (scale 32) | `NEAR_DUPLICATE` on intermediate[6] |
| Scaled mirror | `intermediate-03` [1, 5, 25, 125, 625] and `intermediate-07` [1250, 250, 50, 10] (scale 10) | `NEAR_DUPLICATE` on intermediate[7] |
| Reversed chain | `easy-00` [3, 6, 12, 24] and `easy-03` [96, 48, 24, 12, 6] | `NEAR_DUPLICATE` on easy[3], reversed shared run of 5 |
| Scaled mirror | `easy-02` [1, 3, 9, 27, 81] and `easy-06` [486, 162, 54, 18, 6] (scale 6) | `NEAR_DUPLICATE` on easy[6] |
| Fibonacci overlap | `intermediate-00` [1, 1, 2, 3, 5] and `intermediate-12` [2, 3, 5, 8, 13] | `NEAR_DUPLICATE` on intermediate[12], shared run [2, 3, 5, 8] |
| Cross-level overlap | `intermediate-12` [2, 3, 5, 8, 13] and `expert-00` [2, 3, 5, 8, 12] | `NEAR_DUPLICATE` on expert[0], shared run [2, 3, 5, 8] |
| Cross-level overlap | `intermediate-00` [1, 1, 2, 3, 5] and `expert-00` | A second `NEAR_DUPLICATE` on expert[0], naming intermediate[0], shared run [2, 3, 5, 8] |
| Square overlap (found in 6.9, not in the report) | `intermediate-01` [1, 4, 9, 16] and `intermediate-09` [4, 9, 16, 25, 36] | `NEAR_DUPLICATE` on intermediate[9], shared run [4, 9, 16, 25] |
| Not flagged | `add` n=2 [2, 4, 6, 8] and [12, 14, 16, 18, 20] | No error |
| Not flagged | `mul` n=2 [3, 6, 12, 24] and [9, 18, 36, 72] | No error |
| Not flagged | `mul` 3 [4, 12, 36, 108] and `div` 3 [486, 162, 54, 18, 6] | No error |
| Not flagged | `square` [4, 9, 16, 25, 36] and [25, 36, 49, 64] | No error |
| Not flagged | `add` 4 [3, 7, 11, 15, 19] and `sub` 4 [40, 36, 32, 28] | No error |
| Flagged | `add` 2 [2, 4, 6, 8] and [4, 6, 8, 10] | `NEAR_DUPLICATE` (shared run of 4) |
| Flagged | `alt_add` 2,3 [5, 7, 10, 12, 15, 17] and `alt_add` 3,2 [20, 23, 25, 28, 30] | `NEAR_DUPLICATE` (differences [3, 2, 3, 2] inside [2, 3, 2, 3, 2]) |

On the current bank (v1 levels) the rule flags exactly these 12 pairs: easy 03/00, easy 06/02, intermediate 06/05, 07/03, 08/04, 09/01, 12/00, advanced 04/03, 06/03, 06/04, expert-00/intermediate-00 and expert-00/intermediate-12 (computed in task 6.9 with a temporary implementation, one error per pair). The report's ratio notes for the mirrors ("scaled 2x") are wrong: the scales are 6, 32 and 10.

#### Read-only behavior

Every function in `puzzle_bank.gd` that receives a puzzle, a bank, terms or a rule treats the argument as read-only. `validate_puzzle`, `validate_bank`, `compute_next_term`, `check_terms_follow_rule`, `lint_hints`, `rubric_rating` and `format_question`:

- never assign to, append to, erase from, sort or otherwise modify an argument or a nested array or dictionary of it (for example `o` is never sorted, `terms` is never trimmed, and a missing key is never filled in);
- never coerce a value to repair it (a `float` `2.0` is reported as non-integer, not converted to `2`);
- never write to `BANK`, which is a constant;
- return new dictionaries and arrays that do not share references with the input;
- return the same result when called twice on the same input.

A problem is only reported, never fixed. Fixing a puzzle is an edit to `BANK` made by a person.

#### Answer options (v2)

`validate_puzzle` keeps its v1 option checks (four distinct integers, `a` exactly once). It does not require sorted options, and that stays, so the generators and defect cases of Properties 3, 10, 11 and 12 are unchanged. The v2 quality rules below apply to the shipped bank and are checked by required shipped-bank tests in `tests/run_tests.gd` (added in task 6.12), not by new validation codes.

`main.gd` shows `o[i]` on answer button `i` in stored order and does not shuffle (checked in task 6.9: `answer_buttons[i].text = str(p["o"][i])`). The stored index of `a` is therefore the screen position. Decision: `o` stays sorted ascending, which keeps the 2x2 grid easy to scan, and position balance is achieved by placing distractors both above and below `a`.

| Rule | Testable check |
|---|---|
| Distinct integers, answer once | Unchanged validator checks (`BAD_OPTIONS`, `ANSWER_NOT_IN_OPTIONS`) |
| Sorted | `o` equals a sorted copy of `o` (ascending) |
| No displayed term | No element of `o` is an element of `terms` |
| Index balance, bank | For each index 0 to 3, the number of puzzles with `a` at that index, `count`, satisfies `count * 100 >= 15 * 75` and `count * 100 <= 35 * 75` (at least 12 and at most 26 of 75) |
| Index balance, level | In each level, every index 0 to 3 holds `a` in at least 2 and at most 6 of the 15 puzzles |
| No last-digit giveaway | If `abs(a) >= 10`, at least one distractor `x` has `abs(x) % 10 == abs(a) % 10` |
| No extreme distractor | Every distractor `x` satisfies `4 * abs(x - a) <= max(40, abs(a))`, that is it is within 10, or within a quarter of `abs(a)` when that is larger |

Plausible-mistake guidance (human review item, not automated): each distractor should be a result a learner could reach by a real mistake, for example one step too few or too many, the previous difference used again, the wrong operation (adding instead of multiplying), the other parameter of an alternating rule, or a nearby value with the same last digit. Task 6.12 records the mistake behind each distractor in its evidence, and the human difficulty and hint reviews may comment on them. Distractors are never negative when every term and `a` are positive.

Current bank (task 6.9 measurement): `a` is at index 1 in 39 puzzles and index 2 in 36, never at 0 or 3. Five puzzles show a displayed term as an option (`beginner-07` 15, `beginner-08` 19, `easy-01` 8, `easy-03` 12, `easy-14` 616), 57 fail the last-digit check, 23 fail the distance check, all 75 are already sorted, and 10 pass every per-puzzle check (for example every Advanced `mul_add` with `3 * last + n` as the top option, and `easy-11` [144, 216, 324, 432]). `expert-09` ([935, 937, 939, 1122], a = 937) fails the last-digit check, as the report said. Task 6.12 rebuilds all 75 option sets.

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

#### Hint lint policy v2 (approved 24 December 2026)

`lint_hints(puzzle, level := "")` keeps the v1 checks and adds three refinements. All other v1 rules stay: warnings only, read-only, a hint that is not a non-empty string is skipped (it is `BAD_HINT` in validation), and Property 12 (lint and validation are separate) still holds.

**(a) A parameter equal to the answer.** In v1, `div` n=4 on `[1024, 256, 64, 16]` (a = 4) or `sub` n=5 on `[25, 20, 15, 10]` (a = 5) cannot get zero warnings: showing the parameter is `HINT_CONTAINS_ANSWER`, hiding it is `HINT_MISSING_PARAM`. From v2, let `count_a` be the number of standalone occurrences of `a` in the hint (sign-aware, as below) and `allowed` the number of parameters in `HINT_PARAM_NAMES` that the rule has and whose value equals `a`. `HINT_CONTAINS_ANSWER` is raised only when `count_a > allowed`. So "Divide by 4 each time." is clean for a = 4, while "Divide by 4. The answer is 4." warns. The rule does not depend on the level.

**(b) Negative answers.** A standalone number is a maximal run of ASCII digits (leading zeros ignored). It is negative only when the character directly before it is a minus sign, `-` (U+002D) or `−` (U+2212), and that minus sign does not itself follow a digit or a letter. U+2212 is new in v2. Negative zero counts as zero. A positive parameter never matches a negative answer and the reverse. Test cases:

| Puzzle | Hint | Expected |
|---|---|---|
| `sub` n=15, `[45, 30, 15, 0]`, a = -15 | "Subtract 15 each time." | No warning |
| same | "The next number is -15." | `HINT_CONTAINS_ANSWER` (and `HINT_MISSING_PARAM` for n) |
| same | "The next number is −15." (U+2212) | `HINT_CONTAINS_ANSWER` (and `HINT_MISSING_PARAM` for n) |
| same | "Subtract 15, from 0 to −15." | `HINT_CONTAINS_ANSWER` |
| `sub` n=5, `[25, 20, 15, 10]`, a = 5 | "Subtract 5 each time." | No warning (rule a) |
| `div` n=4, `[1024, 256, 64, 16]`, a = 4 | "Divide by 4. You get 4." | `HINT_CONTAINS_ANSWER` (2 occurrences, 1 allowed) |
| `add` n=3, a = 10 | "Count 10-3 backwards." | `HINT_CONTAINS_ANSWER` for 10 only (the `-` after a digit is not a sign, so "3" is positive 3 and also satisfies n) |

**(c) Family_Nudges for Advanced and Expert.** When `level` is `advanced` or `expert`, a hint passes the parameter check if it contains an approved Family_Nudge for the puzzle's `rule.id` in its own language (`hint` uses the English column, `hint_sw` the Kiswahili column), or if it shows every parameter as in v1. Otherwise `HINT_MISSING_PARAM` is raised for each missing parameter, as in v1. Matching: the hint and the phrase are both lowercased (`to_lower()`), runs of whitespace become one space, and leading and trailing spaces are removed. The hint passes when it contains the normalised phrase as a substring. Punctuation is kept and must match.

| Rule id | English Family_Nudge | Kiswahili Family_Nudge (pending native-speaker review) |
|---|---|---|
| `mul` | multiply by the same number each time | zidisha kwa namba ileile kila mara |
| `mul_add` | multiply, then add the same amount each time | zidisha, kisha ongeza kiasi kilekile kila mara |
| `alt_add` | two numbers are added in turn | namba mbili huongezwa kwa zamu |
| `growing_add` | look at how the gaps between the numbers grow | angalia jinsi mapengo kati ya namba yanavyoongezeka |

`square`, `cube` and `fibonacci` have no parameters, so `HINT_MISSING_PARAM` never applies to them. `add`, `sub` and `div` cannot reach Advanced or Expert under rubric v2 (see the decision table), so they have no nudge and always need their parameter. Uncertain Kiswahili: `ileile` (or `ile ile`), `kiasi kilekile`, and `mapengo ... yanavyoongezeka` (the report suggested the plural `mapengo`). A change to a phrase after review is a change to this table and resets the affected hint rows.

The policy cannot be bypassed:

- An empty or whitespace-only hint gets no lint warning but is `BAD_HINT` in validation, and the shipped-bank test needs zero validation errors and zero warnings.
- A nudge does not cancel `HINT_CONTAINS_ANSWER`. "Multiply, then add the same amount each time. It is 455." still warns.
- Irrelevant text, or a nudge of another rule id, contains neither this rule's nudge nor its parameters, so it still gets `HINT_MISSING_PARAM`.
- `HINT_MISSING_PARAM` is not disabled for any level. Beginner, Easy and Intermediate, and calls with `level` `""` or an unknown string, require every parameter, as in v1.

Nudges are allowed, not required. Whether an Advanced or Expert hint should be a nudge or a full rule is a content decision made per puzzle in task 6.11 and checked by the human hint review.

**Calls.** Existing one-argument calls (Property 12, the lint example tests) keep the v1 behavior. The shipped-bank test calls `lint_hints(puzzle, level)` with the level array the puzzle is in. Property 11 covers the new argument (read-only, same result twice).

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
- (v2) Task 6.14 creates the record from the final v2 bank: 150 rows with exactly the fields above, in `BANK` order (level, then index, `en` row before `sw` row), every row `not_reviewed`, `reviewer` `not assigned`, `review_date` and `comments` empty. `author` is `pre-existing project text` for the hints of the ten pre-existing puzzles, `pre-existing project text, reworded 16 December 2026 with user approval` for the two `easy-00` hints, and `Kiro AI` for hints Kiro AI wrote or rewrote. A pre-existing hint that task 6.11 rewrites gets `Kiro AI` and a comment-free row. The approved wording pattern table at the top includes the Family_Nudges. Task 6.7 then verifies the record against `BANK`.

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
| `level_desc_easy` (v2) | Bigger steps, multiplying or dividing by 2 or 3, and well-known patterns. | Hatua kubwa zaidi, kuzidisha au kugawanya kwa 2 au 3, na mifumo maarufu. |
| `level_desc_intermediate` (v2) | Multiplying or dividing by 4 or more, squares, cubes, and steps that take turns or grow. | Kuzidisha au kugawanya kwa 4 au zaidi, namba za mraba, namba za mchemraba, na hatua zinazopokezana au kuongezeka. |
| `level_desc_advanced` (v2) | Multiplying then adding, bigger cubes, large products and changing steps. | Kuzidisha kisha kuongeza, namba kubwa za mchemraba, matokeo makubwa ya kuzidisha, na hatua zinazobadilika. |
| `level_desc_expert` | The toughest sequences. Think carefully. | Mfuatano mgumu zaidi. Fikiria kwa makini. |
| `level_current` | Level: %s | Kiwango: %s |
| `change_level` | CHANGE LEVEL | BADILISHA KIWANGO |
| `back_home` | HOME | NYUMBANI |
| `round_unavailable` (v2 terminology) | No puzzles for this level yet. | Hakuna mafumbo ya kiwango hiki bado. |
| `how_title` | HOW TO PLAY | JINSI YA KUCHEZA |
| `how_body` (v2 terminology) | Choose a level, then answer %d number-sequence puzzles. Pick one of four answers. Each correct answer earns 1 point. Use the hint if you get stuck. | Chagua kiwango, kisha jibu mafumbo %d ya mfuatano wa namba. Chagua jibu moja kati ya manne. Kila jibu sahihi hupata alama 1. Tumia kidokezo ukikwama. |
| `about_title` | ABOUT AFRIMIND | KUHUSU AFRIMIND |
| `about_body` (user edit) | AfriMind is a collection of fun brain games designed to help you think, learn and challenge yourself. The Number Challenge has five levels, with %d puzzles in each round. | AfriMind ni michezo ya kufikirisha inayokusaidia kujifunza na kujiburudisha. Changamoto ya Namba ina viwango vitano, na kila raundi ina mafumbo %d. |

All Kiswahili text above is pending native-speaker review (Requirement 11). The proposed Kiswahili texts for `how_body` and `round_unavailable` (using `mafumbo` and `kidokezo`) are PENDING native-speaker review and are NOT applied to `scripts/main.gd`. The `main.gd` strings (`vitendawili` and `dokezo`) are the user's current text. No approval of the quality of either version is claimed.

**Kiswahili terminology from the user's review (24 December 2026, Requirement 7.7).** The user edited these existing keys in `scripts/main.gd` (uncommitted when task 6.9 ran): `daily` "FUMBO LA NAMBARI", `hint` "KIDOKEZO", `wrong` "Umekosea. Jibu sahihi ni %s.", `next` "FUMBO LINALOFUATA", `try_again` "Kila fumbo ni nafasi ya kujifunza.", `question` "Fumbo %s kati ya %s", and the new key `about_body` (`vitendawili` changed to `mafumbo`). From v2 the spec uses `fumbo` (plural `mafumbo`) for puzzle and `kidokezo` for hint in all new and revised Kiswahili text.

v2 changes to this table. The `level_desc_easy`, `level_desc_intermediate` and `level_desc_advanced` changes (en and sw) were applied to `main.gd` by task 6.13. The proposed Kiswahili `how_body` and `round_unavailable` texts (using `mafumbo` and `kidokezo`) were NOT applied. They remain pending native-speaker review and the user's decision, and the `main.gd` strings for those two keys are unchanged. The `about_body` sw entry records the user's own edit, and task 6.13 updated its localization parity literal in `tests/run_tests.gd`:

- `about_body` sw now records the user's own edit. The current localization parity test still expects `vitendawili` and fails on the user's text (observed in the task 6.9 baseline). The test literal in 	ests/run_tests.gd now holds the user's text (task 6.13).
- `how_body` sw and `round_unavailable` sw are proposed with the user's terminology (`mafumbo ... ya`, `kidokezo`, `Hakuna mafumbo ya ...`). v1 texts: "Chagua kiwango, kisha jibu vitendawili %d vya mfuatano wa namba. ... Tumia dokezo ukikwama." and "Hakuna vitendawili vya kiwango hiki bado.". Task 6.13 asks the user to confirm before applying them, because the user has not edited these two keys.
- `level_desc_easy`, `level_desc_intermediate` and `level_desc_advanced` (en and sw) are proposed to match the v2 bank as projected in task 6.9. v1 texts: "Adding, subtracting, doubling and halving." / "Kuongeza, kupunguza, kuzidisha mara mbili na kugawanya."; "Squares and numbers built from earlier ones." / "Namba za mraba na namba zinazotokana na zilizotangulia."; "Patterns that change as they go." / "Mifumo inayobadilika inapoendelea.". Task 6.13 checked them against the final bank from task 6.11 and applied them byte for byte (en and sw), as in the table above. Every family they name occurs at that level: Easy has mul by 2 and 3, div by 2, square and ibonacci; Intermediate has mul by 4, div by 5 and 6, square, cube, lt_add, growing_add and ibonacci; Advanced has mul_add, cube, mul by 4 to 6, lt_add and growing_add (Requirement 1.7).
- Uncertain Kiswahili for the native-speaker review: `mifumo maarufu` (well-known patterns), `namba za mchemraba` and `namba kubwa za mchemraba` (cubes), `hatua zinazopokezana au kuongezeka` (steps that take turns or grow), `matokeo makubwa ya kuzidisha` (large products), and `NAMBARI` in the user's `daily` against `Namba` elsewhere (left as the user wrote it).
- The Kiswahili descriptions are 15 to 30 percent longer than the English. The level description labels autowrap. Clipping is checked in task 13.4. The dialog bodies are longer than today's text. The dialogs keep their 420x220 size. Testing records, for each dialog and Language, whether the text fits or needs scrolling. If it does not fit, the problem is reported and approval is requested before any dimension is changed (Requirement 10.5 to 10.7).

The level screen's title and HOME button use `_tr`. The level name is looked up as `"level_" + level`.

## Data Models

The puzzle record, rule table and constants are defined in the `puzzle_bank.gd` section above. Example:

```gdscript
{
    "q": "3, 6, 12, 24, ?",
    "terms": [3, 6, 12, 24],
    "a": 48,
    "o": [36, 42, 48, 54],
    "hint": "Multiply by 2 each time.",
    "hint_sw": "Zidisha kwa 2 kila mara.",
    "d": 6,
    "rule": {"id": "mul", "n": 2},
}
```

(v2 correction: the example used to show `"d": 7`, which no rubric gives. v1 gives 6 (5 + 0 + 0 + 1 Length) and v2 also gives 6 (5 + 0 Messy + 0 Large + 1 Non-round, answer 48). The hints now match the shipped `easy-00` hints after the approved rewording of 16 December 2026. The example `o` is the current one and is rebuilt in task 6.12.)

Bank: a `Dictionary` mapping each level name to an `Array` of puzzles, 15 per level (75 total). Each Round uses `TOTAL_QUESTIONS` (10) of the 15, so replays differ. Rating bands: Beginner 1 to 4, Easy 5 to 8, Intermediate 9 to 12, Advanced 13 to 16, Expert 17 to 20. The bands do not overlap, so level difficulty never decreases from Beginner to Expert, and `d` orders puzzles inside a Round.

### Difficulty-rating rubric

One shared rubric sets `d` for every puzzle at every level: `d = tier_base + modifiers`. The tier base comes from the rule family and its parameters. The modifiers add 0 to 3 in total. Ratings run from 1 to 20. `rubric_rating(terms, rule) -> int` in `puzzle_bank.gd` implements it.

The current rubric is **v2**, approved by the user on 24 December 2026 and implemented by task 6.11. The v1 rubric, which task 6.5 calibrated, is kept below under "v1 (superseded 24 December 2026)" for traceability.

#### Rubric v2

**Notation.** `rule.n`, `rule.m`, `rule.x`, `rule.y`, `rule.first` and `rule.delta` are the integer parameters in `rule`, never term counts. `t[0]` and `t[1]` are `terms[0]` and `terms[1]`. `max_term` is the largest absolute value among the displayed terms. `next` is `compute_next_term(terms, rule).value`, the Next_Term. A value is *round* when it is a multiple of 10.

**What `rubric_rating` reads.** Only `terms` and `rule`, and `next`, which it computes from them with `compute_next_term`. It never reads `a`, `q`, `o`, `hint`, `hint_sw` or `d`, and it never reads `terms.size()` for the rating. Because it computes `next` itself and does not use `a`, Property 10 (rule check independent of the answer) still holds.

**When it returns -1.** First `check_terms_follow_rule(terms, rule)` must return `[]` (this covers malformed terms, an unknown rule id, missing, extra, non-integer and out-of-range parameters, and a term that breaks the rule), and then `compute_next_term(terms, rule)` must succeed (this covers an inexact `div`, a non-square or non-cube start and a result above `MAX_ABS_VALUE`). Otherwise the result is -1. `rubric_rating` accepts 4 to 8 terms for every rule. The puzzle-level minimum in `MIN_TERMS_BY_RULE` is a validation rule (`TOO_FEW_TERMS`), not a rating rule.

**Tier decision table.** For each rule id, exactly one row applies. The rows of a rule id are mutually exclusive and together cover every valid input of that id, given the parameter minimums (`n` >= 1 for `add` and `sub`, `n` >= 2 for `mul` and `div`, `m` >= 2 and `n` >= 1 for `mul_add`, `x`, `y`, `first`, `delta` >= 1) and the value domains above (`square` and `cube` have `t[0]` >= 1).

| Rule id | Condition (exact predicate) | Tier base | Band |
|---|---|---|---|
| `add`, `sub` | `max_term <= 500` and (`n <= 10` or (`n % 10 == 0` and `n <= 50`)) | 1 | Beginner (1 to 4) |
| `add`, `sub` | otherwise: `max_term > 500`, or `n >= 11` with `n` not in {20, 30, 40, 50} | 5 | Easy (5 to 8) |
| `mul` | `n <= 3` (that is `n` is 2 or 3) | 5 | Easy |
| `mul` | `n >= 4` and `abs(next) <= 500` | 9 | Intermediate (9 to 12) |
| `mul` | `n >= 4` and `abs(next) > 500` | 13 | Advanced (13 to 16) |
| `div` | `n <= 3` | 5 | Easy |
| `div` | `n >= 4` | 9 | Intermediate |
| `fibonacci` | canonical start: (`t[0] == 1` and `t[1] == 1`) or (`t[0] == 0` and `t[1] == 1`) | 5 | Easy |
| `fibonacci` | otherwise | 9 | Intermediate |
| `square` | canonical: `t[0] == 1` (the sequence starts at 1^2) | 5 | Easy |
| `square` | `t[0] > 1` | 9 | Intermediate |
| `cube` | canonical: `t[0] == 1` (starts at 1^3) | 9 | Intermediate |
| `cube` | `t[0] > 1` | 13 | Advanced |
| `alt_add` | `x <= 9` and `y <= 9` | 9 | Intermediate |
| `alt_add` | exactly one of `x`, `y` is 10 or more | 13 | Advanced |
| `alt_add` | `x >= 10` and `y >= 10` | 17 | Expert (17 to 20) |
| `growing_add` | `first == 1` and `delta == 1` | 9 | Intermediate |
| `growing_add` | `delta <= 4` and not (`first == 1` and `delta == 1`) | 13 | Advanced |
| `growing_add` | `delta >= 5` | 17 | Expert |
| `mul_add` | `m == 2` and `n <= 9` | 13 | Advanced |
| `mul_add` | otherwise: `m >= 3` or `n >= 10` | 17 | Expert |

**Modifiers (each adds 1 when true, at most 3 in total).**

| Modifier | Condition |
|---|---|
| Messy parameter | Some parameter `p` of the rule (every name in `RULES[rule.id]`: `n`, `m`, `x`, `y`, `first`, `delta`) has `p >= 6` and `p % 10 != 0`. Rules with no parameters (`square`, `cube`, `fibonacci`) never score it. |
| Large answer | `abs(next) >= 100` |
| Non-round answer | `abs(next) >= 20` and `abs(next) % 10 != 0` |

There are exactly three modifiers, each worth 0 or 1, so the cap of 3 holds by construction. The v1 Size modifier (`max_term >= 100`), Parameter modifier (`max_param >= 6`) and Length modifier (`terms.size() == 4`) are removed.

**Constants for task 6.11** (Part 3c of `puzzle_bank.gd`, replacing the v1 constants): `RUBRIC_TIER_BEGINNER` 1, `RUBRIC_TIER_EASY` 5, `RUBRIC_TIER_INTERMEDIATE` 9, `RUBRIC_TIER_ADVANCED` 13, `RUBRIC_TIER_EXPERT` 17, `RUBRIC_ADD_SUB_MAX_STEP` 10, `RUBRIC_ROUND` 10, `RUBRIC_ADD_SUB_MAX_ROUND_STEP` 50, `RUBRIC_ADD_SUB_MAX_TERM` 500, `RUBRIC_MUL_DIV_SPLIT` 4, `RUBRIC_MUL_INTERMEDIATE_MAX_NEXT` 500, `RUBRIC_MUL_ADD_ADVANCED_M` 2, `RUBRIC_MUL_ADD_ADVANCED_MAX_N` 9, `RUBRIC_ALT_ADD_SMALL_MAX` 9, `RUBRIC_GROWING_ADD_ADVANCED_MAX_DELTA` 4, `RUBRIC_MESSY_MIN` 6, `RUBRIC_LARGE_ANSWER_MIN` 100, `RUBRIC_NON_ROUND_MIN` 20. The names may be adjusted in 6.11 if the values and meaning stay the same.

**Decisions on cases the report left open (task 6.9).**

1. **Round `add` or `sub` steps above 50** (60, 70, ..., 1000) are Easy. Beginner is "one small step". A step of 60 or more is round but not small, and the report's own Beginner condition stops at 50. Easy is the next band, so there is no gap.
2. **`add` or `sub` with `n <= 10` and `max_term > 500`** stays Easy, as in v1.
3. **Canonical `fibonacci`** is the textbook start: `[1, 1, ...]` or `[0, 1, ...]`. The report named only `(1, 1)`. `(0, 1)` is added because `[0, 1, 1, 2, 3]` is the same famous sequence from its F0 start. Later slices of the same chain, such as `[1, 2, 3, 5, 8]` or `[2, 3, 5, 8, 13]`, are not canonical and are Intermediate (listed as a known inconsistency below). Degenerate starts such as `[0, 0, 0, 0]` are valid and Intermediate. They are excluded from the shipped bank by authoring.
4. **Canonical `square` and `cube`** start at `1^2` or `1^3`, that is `t[0] == 1`. `t[0]` of 0 or below cannot occur, because the rule definition rejects it.
5. **`alt_add`**: both parameters at most 9 is Intermediate, exactly one of 10 or more is Advanced, both 10 or more is Expert. Which parameter comes first does not matter for the tier.
6. **`growing_add`**: `(1, 1)` is Intermediate, any other `delta` of 1 to 4 is Advanced (whatever `first` is), `delta` of 5 or more is Expert.
7. **`mul_add`**: `m` has a minimum of 2, so "not (`m == 2` and `n <= 9`)" is exactly "`m >= 3` or `n >= 10`". The two rows are exhaustive.
8. **`mul` and `div`** use `n` of 2 or 3 for Easy. `mul` with `n >= 4` splits on `abs(next)` at 500. `div` with `n >= 4` is always Intermediate, because its answer is small.

**Reachable ratings per tier (checked in task 6.9).** A temporary implementation rated 61,916 valid generated inputs (all rule ids, parameter grids including 1 to 11, 15, 19 to 21, 30, 49 to 51, 60, 99, 100, 1000, several seeds, 4 to 8 terms). Every rating was inside the band of its tier and equal to tier base plus 0 to 3, every value from 1 to 20 was reached, and no input fell between tiers.

| Tier | Rule ids and reachable `d` |
|---|---|
| Beginner (1) | `add`, `sub`: 1 to 4 |
| Easy (5) | `add`, `sub`: 5 to 8 (5 needs a round step above 50 and a small round answer, for example `[-200, -140, -80, -20]` `add` 60, next 40); `mul`, `div`: 5 to 7 (n of 2 or 3 is never messy); canonical `fibonacci`: 5 or 6 (with 8 terms the answer is at most 34); canonical `square`: always 6 (the answer is 25, 36, 49, 64 or 81) |
| Intermediate (9) | `mul`: 9 to 11, and only `[1, 4, 16, 64]` or `[-1, -4, -16, -64]` (d 11) are non-degenerate, because `abs(t[0]) * n^4 <= 500` needs `n` = 4 and `abs(t[0])` = 1; 9 and 10 occur only for constant zero chains; `div`: 9 to 12 (12 for example `[130896, 21816, 3636, 606]` `div` 6, next 101); `fibonacci`: 9 to 11; `square`: 10 or 11; canonical `cube`: always 11 (125, 216, 343, 512 or 729); `alt_add`: 9 to 12; `growing_add` (1, 1): 9 to 11 |
| Advanced (13) | `mul`: 14 to 16 (the answer is always above 500); `cube`: 14 or 15 (14 only when the answer is 1000 or another multiple of 10); `mul_add`, `alt_add`, `growing_add`: 13 to 16 |
| Expert (17) | `mul_add`, `alt_add`, `growing_add`: 17 to 20 |

No band has a value that cannot be reached. Every band is fully reachable by at least two rule ids (Beginner and Easy by `add` and `sub`, Intermediate by `div` and `alt_add`, Advanced and Expert by `mul_add`, `alt_add` and `growing_add`).

**Known non-monotonic boundaries** (intended by the approved design, each tested as an example in task 6.11, Requirement 2.18):

| Boundary | Example A | Example B | Change |
|---|---|---|---|
| Round step at or below 50 drops a tier | `[5, 24, 43, 62]` `add` 19, next 81, d 7 (5+1+0+1) | `[5, 25, 45, 65]` `add` 20, next 85, d 2 (1+0+0+1) | -5 (also 29 to 30, 39 to 40, 49 to 50, 11 to 20) |
| A parameter reaching a multiple of 10 loses Messy | `[1, 10, 19, 28, 37]` `add` 9, next 46, d 3 | `[1, 11, 21, 31, 41]` `add` 10, next 51, d 2 | -1 (also 19 to 20 and so on, for every rule with parameters) |
| An answer reaching a multiple of 10 loses Non-round | `[1, 8, 15, 22]` `add` 7, next 29, d 3 | `[2, 9, 16, 23]` `add` 7, next 30, d 2 | -1 (also 109 to 110 and so on) |
| A larger `sub` step makes the answer smaller | `[450, 445, 440, 435, 430]` `sub` 5, next 425, d 3 | `[450, 400, 350, 300, 250]` `sub` 50, next 200, d 2 | -1 (Large or Non-round can be lost when a larger step lowers `abs(next)`) |
| Only the textbook Fibonacci start is canonical | `[1, 1, 2, 3, 5]`, d 5 (Easy) | `[1, 2, 3, 5, 8]`, d 9 (Intermediate) | +4 for a later slice of the same chain (not a fall, but a familiarity inconsistency) |

No other fall exists. Property 14 states exactly which comparisons can never fall.

**Worked examples (v2)** (computed in task 6.9 with a temporary implementation; each shipped puzzle must also pass the validator):

| `terms` | `rule` | `next` | Tier base | Messy | Large | Non-round | `d` | Level |
|---|---|---|---|---|---|---|---|---|
| [12, 14, 16, 18, 20] | `add` n=2 | 22 | 1 | 0 | 0 | 1 | 2 | Beginner |
| [7, 14, 21, 28] | `add` n=7 | 35 | 1 | 1 | 0 | 1 | 3 | Beginner |
| [150, 170, 190, 210] | `add` n=20 | 230 | 1 (round step at most 50) | 0 | 1 | 0 | 2 | Beginner |
| [11, 22, 33, 44] | `add` n=11 | 55 | 5 | 1 | 0 | 1 | 7 | Easy |
| [480, 490, 500, 510, 520] | `add` n=10 | 530 | 5 (`max_term` 520 above 500) | 0 | 1 | 0 | 6 | Easy |
| [100, 160, 220, 280] | `add` n=60 | 340 | 5 (round step above 50) | 0 | 1 | 0 | 6 | Easy |
| [3, 6, 12, 24] | `mul` n=2 | 48 | 5 | 0 | 0 | 1 | 6 | Easy |
| [1, 1, 2, 3, 5] | `fibonacci` | 8 | 5 (canonical) | 0 | 0 | 0 | 5 | Easy |
| [1, 4, 9, 16] | `square` | 25 | 5 (canonical) | 0 | 0 | 1 | 6 | Easy |
| [2592, 432, 72, 12] | `div` n=6 | 2 | 9 | 1 | 0 | 0 | 10 | Intermediate |
| [1, 8, 27, 64] | `cube` | 125 | 9 (canonical) | 0 | 1 | 1 | 11 | Intermediate |
| [2, 3, 5, 8, 12] | `growing_add` first=1, delta=1 | 17 | 9 | 0 | 0 | 0 | 9 | Intermediate |
| [5, 7, 10, 12, 15, 17] | `alt_add` x=2, y=3 | 20 | 9 | 0 | 0 | 0 | 9 | Intermediate |
| [2, 12, 72, 432] | `mul` n=6 | 2592 | 13 (`abs(next)` above 500) | 1 | 1 | 1 | 16 | Advanced |
| [3, 7, 15, 31, 63] | `mul_add` m=2, n=1 | 127 | 13 | 0 | 1 | 1 | 15 | Advanced |
| [0, 10, 15, 25, 30] | `alt_add` x=10, y=5 | 40 | 13 (one parameter 10 or more) | 0 | 0 | 0 | 13 | Advanced |
| [3, 5, 9, 15, 23, 33] | `growing_add` first=2, delta=2 | 45 | 13 | 0 | 0 | 1 | 14 | Advanced |
| [10, 20, 40, 50, 70] | `alt_add` x=10, y=20 | 80 | 17 | 0 | 0 | 0 | 17 | Expert |
| [5, 10, 20, 35, 55] | `growing_add` first=5, delta=5 | 80 | 17 | 0 | 0 | 0 | 17 | Expert |
| [0, 1, 4, 13, 40] | `mul_add` m=3, n=1 | 121 | 17 | 0 | 1 | 1 | 19 | Expert |

**Tier order example (v2).** Reading the decision table top to bottom, the tier bases are 1, 5, 5, 9, 13, 5, 9, 5, 9, 5, 9, 9, 13, 9, 13, 17, 9, 13, 17, 13, 17. Within each rule id the bases never fall from one row to the next (`add`/`sub` 1, 5; `mul` 5, 9, 13; `div` 5, 9; `fibonacci` 5, 9; `square` 5, 9; `cube` 9, 13; `alt_add` 9, 13, 17; `growing_add` 9, 13, 17; `mul_add` 13, 17). The v1 example test of a single non-decreasing sequence along the whole table is replaced by this per-rule-id check, because v2 no longer orders whole families.

The formula gives a consistent, repeatable rating. It does not prove that the rating matches how hard real learners find a puzzle. Calibration is also checked by the progression tests and the human difficulty review. The v2 constants may be changed only under "Rubric change control" below, and are frozen when task 6.11 completes. A single puzzle is never given a rating that the rubric does not produce.

#### v1 (superseded 24 December 2026)

Kept for traceability. This is the rubric that task 6.5 calibrated and that the bank used until task 6.11. It is not implemented after task 6.11, and its tests are replaced in task 6.11.

**Notation.** In the rubric, `rule.n`, `rule.m`, `rule.x`, `rule.y`, `rule.first` and `rule.delta` are the integer parameters stored in the puzzle's `rule` dictionary. For example, `rule.n` is the step added by `add`, subtracted by `sub`, or the factor of `mul` and `div`. They are never counts of terms. The number of displayed terms is written `terms.size()`. It is always 4 to 8 (`MIN_TERMS` and `MAX_TERMS`), so a condition such as `rule.n >= 11` is about the step size and can be true (a parameter can be up to `MAX_PARAM`, 1000) even though `terms.size()` can never be 11. `terms.size()` is used only by the Length modifier. `max_term` means the largest absolute value among the displayed terms, and `max_param` means the largest value among the integer parameters in `rule`.

**v1 rubric constants (confirmed without adjustment in task 6.5, superseded by v2):**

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

**Worked examples (v1, superseded)** (each puzzle also has to pass the validator, which is separate from the rubric):

| `terms` | `rule` | Tier base | Size | Parameter | Length | `d` | Level |
|---|---|---|---|---|---|---|---|
| [12, 14, 16, 18, 20] | `add` `rule.n` = 2 | 1 | 0 | 0 | 0 (5 terms) | 1 | Beginner |
| [7, 14, 21, 28] | `add` `rule.n` = 7 | 1 (`rule.n` is 7, at most 10) | 0 | 1 | 1 | 3 | Beginner |
| [11, 22, 33, 44] | `add` `rule.n` = 11 | 5 (`rule.n` is 11 or more) | 0 | 1 | 1 | 7 | Easy |
| [480, 490, 500, 510, 520] | `add` `rule.n` = 10 | 5 (`rule.n` is 10, at most 10, but `max_term` 520 is above 500) | 1 | 1 | 0 (5 terms) | 7 | Easy |
| [3, 6, 12, 24] | `mul` `rule.n` = 2 | 5 | 0 | 0 | 1 | 6 | Easy |
| [2, 3, 5, 8, 12] | `growing_add` `rule.first` = 1, `rule.delta` = 1 | 17 | 0 | 0 | 0 (5 terms) | 17 | Expert |

The formula gives a consistent, repeatable rating. It does not prove that the rating matches how hard real learners find a puzzle. Calibration is checked by the progression tests and the human difficulty review below, and the rubric constants may be changed only under "Rubric change control" below: one adjustment in task 6.5, then frozen. A single puzzle is never given a rating that the rubric does not produce. (v1 note. Task 6.5 used no adjustment. The v1 constants were then replaced once by the approved v2 revision.)

Why v1 was replaced (findings of the report, checked in task 6.9): round steps scored harder than unround ones (`[100, 90, 80, 70]` d 4 against `[3, 7, 11, 15, 19]` d 1); the Size modifier read the displayed terms, so `[2592, 432, 72, 12]` with answer 2 scored like `[2, 12, 72, 432]` with answer 2592 (both 12); the Length modifier rewarded fewer clues on multi-step rules; famous sequences were placed by family only (`[2, 3, 5, 8, 12]` at 17); and the Parameter modifier made some band values unreachable for split tiers (for example `add` and `sub` at Easy could not score 5 through a step of 11 or more, because such a step always scored the Parameter point).

### Difficulty calibration checks

Formula agreement alone is not treated as proof of good calibration. Four separate checks apply:

1. **Formula agreement (automated).** `rubric_rating(terms, rule) == d` for every shipped puzzle.
2. **Rating bounds (automated).** Every `rubric_rating` result is between 1 and 20 for any valid input (terms that follow the rule, see Property 13), lies in the band of its tier, and uses at most 3 modifier points. A puzzle whose `d` falls outside the band of its level is a `RATING_OUT_OF_BAND` validation error.
3. **Progression on the shipped bank (automated example tests).**
   - The minimum `d` of each level is not below the level's band minimum, and the maximum is not above its band maximum.
   - The mean `d` strictly increases from Beginner to Expert.
   - Each level has at least 3 distinct `d` values, and no single `d` value covers more than 60 percent of a level's puzzles, so ratings are not clustered.
   - Intermediate, Advanced and Expert each use at least 2 different rule ids.
   - Round ordering is a separate check of `RoundBuilder`, not of the bank: rounds returned by the real `RoundBuilder.build_round` have non-decreasing `d` (Property 2), and the check reads the returned order without sorting it.
4. **Representative human review (recorded, release gate).** At least 5 puzzles per level (at least 25 of 75) are chosen so that each level's lowest-rated and highest-rated puzzle are included and every rule id in use appears at least once. A reviewer who did not write the puzzle judges each as `too easy`, `appropriate` or `too hard` for its level, and judges whether the order within the level is sensible. Results are recorded in `docs/difficulty-review.md`. If more than 20 percent of the sampled puzzles in a level are judged misplaced, work stops, the evidence is reported and explicit approval is requested. From v2, three to five reviewers are planned, and a sampled puzzle is misplaced when at least half of its recorded verdicts are not `appropriate` (see "Difficulty review record (v2)"). The constants are not changed by the review (see "Rubric change control"). No reviewer is named and no result is entered until the review has actually taken place. Playing real learners through the levels is not part of this milestone and is not claimed.

### Rubric change control

The rubric constants are changed in one place only, and are frozen afterwards:

1. **Initial calibration (task 6.5).** Task 6.5 permits one documented adjustment, for the whole bank, before any human difficulty review. When task 6.5 completes, the constants are frozen, whether or not the adjustment was used. An unused adjustment is not carried forward and is not permission for a later change. (v1 step. The v2 constants freeze when task 6.11 completes, see point 9 of the v2 procedure.)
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

#### Approved revision v2 (24 December 2026)

**Approval record.** Approved by: the user. Date: 24 December 2026. Basis: the analytical report "Puzzle Difficulty Calibration - Google Gemini.pdf" (10 pages), treated as advice and checked against the code in task 6.9. Scope: the rubric v2 tier table and modifiers, the removal of the Length modifier, the per-rule minimum term count, near-duplicate detection, the exact 15-per-level count, the validator fixes, the hint lint policy v2 and the answer-option rules. This is the documented spec revision that point 4 above requires before any constant changes. It is a one-time change. It does not reopen task 6.5, which stays completed as the v1 record, and it does not permit any later change.

**Why the v1 order is adapted.** The v1 procedure forbids moving puzzles and stops on any `RATING_OUT_OF_BAND`. The v2 revision is a planned reclassification: 20 of 75 puzzles leave their band under v2 (task 6.9 projection). So the v2 procedure keeps the v1 safety rules (validate before the change, change once, never run the agreement test on stale ratings, never set `d` by hand) and adds an explicit, recorded rebalancing step before acceptance.

**Procedure for task 6.11 (in this order, no step skipped or reordered):**

1. **Validate before the change.** With the v1 rubric and the validator fixes of task 6.10, run the full `validate_bank()` and require zero errors with exactly 15 puzzles per level, `rubric_rating == d` for all 75, and zero `lint_hints(puzzle, level)` warnings. Record the result. If it fails, stop and report.
2. **Change the rubric once.** Replace the v1 constants and `rubric_rating` with v2 (tier table, three modifiers, -1 for invalid sequences). Do not edit `BANK`, the validators or the tests in this step. Do not run `validate_bank()`, the agreement test or the full suite until step 3 is done.
3. **Recalculate and store all 75 ratings** with the v2 `rubric_rating`, without moving any puzzle (a person edits `BANK`; nothing is set by hand).
4. **Diagnostic run (not acceptance).** Run `validate_bank()`. The only errors expected are `RATING_OUT_OF_BAND` for the 20 puzzles listed in the task 6.9 projection. Any other error, or a different list, means stop and report. Record the list.
5. **Add the per-rule minimum and near-duplicate detection** (`MIN_TERMS_BY_RULE`, `TOO_FEW_TERMS`, `NEAR_DUPLICATE`) with their regression tests on literal fixtures. Run `validate_bank()` again as a diagnostic and record every `TOO_FEW_TERMS` and `NEAR_DUPLICATE` (task 6.9 expects 11 puzzles with too few terms and the near-duplicate pairs listed in the evidence file).
6. **Rebalance to exactly 15 per level.** Move, remove, extend or replace puzzles until every level has 15 puzzles, every `d` (from `rubric_rating`) is inside the band of the level array the puzzle is in, and no `TOO_FEW_TERMS`, `NEAR_DUPLICATE` or `DUPLICATE_TERMS` remains. Start from the report's plan, adjusted by the task 6.9 findings. Check every moved, extended or new puzzle independently (`check_terms_follow_rule`, `compute_next_term`, `a`, `q`, `o`, both hints) and record it. Never assign `d` by hand.
7. **Revise the rubric tests.** Replace Properties 13 to 15, the worked-example test and the tier-order test with their v2 versions, and add the boundary examples, the v2 tier and modifier example tests and the minimum-term tests. Do not weaken unrelated tests.
8. **Accept.** Run the complete `validate_bank()` with zero errors (including `RATING_OUT_OF_BAND`, the exact 15-per-level count, `TOO_FEW_TERMS` and `NEAR_DUPLICATE`), `rubric_rating == d` for all 75, zero `lint_hints(puzzle, level)` warnings, the full suite, and `-- --calibrate` (real `RoundBuilder.build_round`, at least 200 seeds per level, output not sorted). If a bank check fails, fix the content and rerun. A constant may not change again. If content cannot fix it, stop and report.
9. **Freeze.** When task 6.11 completes, the v2 constants are frozen under points 1 to 5 above, read with "task 6.11" in place of "task 6.5". No further adjustment is allowed, used or unused.
10. **Reset reviews (task 6.14).** Rebuild `docs/difficulty-review.md` with every row `not_reviewed`, and create `docs/hint-review.md` with every row `not_reviewed`. No result from v1 is carried over.

### Classification of the existing ten puzzles (provisional)

**Under rubric v2** (computed in task 6.9; applied in task 6.11; provisional until the human difficulty review):

| Existing `q` | `terms` | `rule` | v2 working (base + Messy + Large + Non-round) | `d` | Level |
|---|---|---|---|---|---|
| 2, 4, 6, 8, ? | [2, 4, 6, 8] | `add` n=2 | 1 + 0 + 0 + 0 (answer 10) | 1 | Beginner |
| 5, 10, 15, 20, ? | [5, 10, 15, 20] | `add` n=5 | 1 + 0 + 0 + 1 (25) | 2 | Beginner |
| 2, 5, 8, 11, ? | [2, 5, 8, 11] | `add` n=3 | 1 + 0 + 0 + 0 (14) | 1 | Beginner |
| 7, 14, 21, 28, ? | [7, 14, 21, 28] | `add` n=7 | 1 + 1 + 0 + 1 (35) | 3 | Beginner |
| 100, 90, 80, 70, ? | [100, 90, 80, 70] | `sub` n=10 | 1 + 0 + 0 + 0 (60) | 1 | Beginner |
| 64, 32, 16, 8, ? | [64, 32, 16, 8] | `div` n=2 | 5 + 0 + 0 + 0 (4) | 5 | Easy |
| 3, 6, 12, 24, ? | [3, 6, 12, 24] | `mul` n=2 | 5 + 0 + 0 + 1 (48) | 6 | Easy |
| 1, 1, 2, 3, 5, ? | [1, 1, 2, 3, 5] | `fibonacci` | 5 (canonical) + 0 + 0 + 0 (8) | 5 | Easy |
| 1, 4, 9, 16, ? | [1, 4, 9, 16] | `square` | 5 (canonical) + 0 + 0 + 1 (25) | 6 | Easy |
| 2, 3, 5, 8, 12, ? | [2, 3, 5, 8, 12] | `growing_add` first=1, delta=1 | 9 + 0 + 0 + 0 (17) | 9 | Intermediate |

Counts under v2: Beginner 5, Easy 4, Intermediate 1, Advanced 0, Expert 0. `[2, 3, 5, 8, 12]` shares the run [2, 3, 5, 8] with `[1, 1, 2, 3, 5]` (extended by 8), so it is a cross-level `NEAR_DUPLICATE` under v2 and task 6.11 must change one of them (see the task 6.9 evidence). **Final bank (task 6.11):** nine of the ten are in the levels above. `[2, 3, 5, 8, 12]` was replaced by `3, 4, 6, 9, 13` (`growing_add` first=1, delta=1, Intermediate, `d` 9).

**Under rubric v1 (superseded 24 December 2026).** Each puzzle is placed by the rubric, not by its position in the old list. The table shows what the v1 rubric gave. It stays provisional until the complete bank is authored and reviewed, and it may change if the rubric changes. `q` is the exact output of `format_question(terms)`, which equals today's text.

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

**v2 (from task 6.11):**

| Level | Rule families |
|---|---|
| Beginner | `add`, `sub` with a step of at most 10, or a round step of 20, 30, 40 or 50, and terms up to 500 |
| Easy | `add` and `sub` with other steps or larger numbers, `mul` and `div` by 2 or 3, the textbook `fibonacci` start, `square` starting at 1 |
| Intermediate | `mul` by 4 or more with an answer up to 500, `div` by 4 or more, other `fibonacci` and `square` starts, `cube` starting at 1, `alt_add` with both steps at most 9, `growing_add` first=1 delta=1 |
| Advanced | other `cube` starts, `mul` by 4 or more with an answer above 500, `mul_add` with `m` 2 and `n` at most 9, `alt_add` with exactly one step of 10 or more, `growing_add` with `delta` 1 to 4 (except first=1 delta=1) |
| Expert | `mul_add` with `m` 3 or more or `n` 10 or more, `alt_add` with both steps 10 or more, `growing_add` with `delta` 5 or more |

`alt_add`, `growing_add` and `mul_add` puzzles show at least 5 terms. No combined rule id is added.

**v1 (superseded 24 December 2026):**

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

v2 additions (task 6.11): a valid puzzle also has at least `MIN_TERMS_BY_RULE[rule.id]` terms, so the generators build at least 5 terms for `alt_add`, `growing_add` and `mul_add`; the mutation "shorten such a puzzle to 4 terms" is rejected with `TOO_FEW_TERMS` only. Task 6.10 adds the mutations "malform `terms` and remove `rule`", "malform `terms` and make `rule` a non-Dictionary" and "malform both `terms` and `rule`", each expecting `MALFORMED_TERMS` together with the rule error (Requirement 3.19).

**Validates: Requirements 3.1, 3.2, 3.3, 3.11, 3.12, 3.13, 3.17, 3.19**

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

### Property 13: (v2) Rubric rating stays within bounds

*For any* valid input, that is a rule id in the rule table, parameters inside their allowed range, `terms` with 4 to 8 integers that follow the rule (`check_terms_follow_rule` returns `[]`) and a next term that `compute_next_term` can compute, `rubric_rating(terms, rule)` is an integer from 1 to 20 and equals `base + messy + large + non_round`, where `base` is the tier base that the decision table gives (one of 1, 5, 9, 13, 17), each modifier is 0 or 1 as defined in "Rubric v2", and the result lies inside the band of `base`. *For any* invalid input it returns -1: malformed `terms` (not an Array, a non-integer item, fewer than 4 or more than 8 items, an item above `MAX_ABS_VALUE`), an unknown or missing rule id, a missing, extra, non-integer or out-of-range parameter, a term that breaks the rule, an inexact `div`, a `square` or `cube` start that is not a perfect power of at least 1, and a next term above `MAX_ABS_VALUE`.

Generators build valid inputs with a test-local reference implementation of each rule (as in Property 10), and compute the expected base and modifiers test-locally from the decision table. They cover every row of the decision table, the boundaries of each predicate (for example `n` of 10, 11, 19, 20, 50, 51 and 60, `max_term` of 500 and 501, `abs(next)` of 19, 20, 99, 100, 500 and 501), negative and zero terms where the rule allows them, and term counts from 4 to 8.

Why v1 no longer holds and why this is not weaker: v1 rated any well-formed array, even one that did not follow its rule, because v1 read only sizes. v2 reads `next`, `t[0]` and `t[1]`, which only mean something when the terms follow the rule, so a rating of an invalid sequence would be meaningless and is now -1. The property now also fixes which tier each input gets (the decision table), not only that the result is in some band, so it is stronger.

**Validates: Requirements 2.8, 2.15, 2.16, 2.17**

### Property 14: (v2) The tier base and the Large answer modifier never fall in the stated directions

*For any* two valid inputs A and B with the same rule id and the same `terms.size()`:

1. **Tier order.** If B is made from A by raising exactly one parameter (all other parameters and the seed terms the same, the terms regenerated with the rule), and, for `add` and `sub`, the old and new `n` are both multiples of 10 or both not, and A and B have the same Messy, Large and Non-round values, then `rubric_rating(B) >= rubric_rating(A)`. The same holds when B is made from A by raising `t[0]` of a `square` or `cube` (a larger perfect power), and, for `add` and `sub`, when B has the same `n` and a larger `max_term`.
2. **Answer size.** If A and B have the same tier base, the same Messy value and the same Non-round value, and `abs(next_B) >= abs(next_A)`, then `rubric_rating(B) >= rubric_rating(A)`.
3. **Canonical starts.** A `fibonacci`, `square` or `cube` input with a canonical start never has a higher tier base than a non-canonical input of the same rule id.

Proof against the decision table. `d = base + messy + large + non_round`, each modifier 0 or 1. In part 1 the three modifiers are equal on both sides, so `d_B - d_A = base_B - base_A`, and it is enough to show that each base is non-decreasing in the stated direction:

- `add`, `sub`: Beginner holds exactly when `max_term <= 500` and `n` is in S = {1, ..., 10} ∪ {20, 30, 40, 50}. Among values of `n` that are not multiples of 10, S is {1, ..., 9}, a lower set, so raising `n` can only leave S. Among multiples of 10, S is {10, 20, 30, 40, 50}, also a lower set. `max_term <= 500` is a lower set in `max_term`. Raising `n` with the seed fixed never lowers `max_term`. The sequence is monotone, so `max_term = max(abs(t[0]), abs(t[last]))`, and `abs(t[0])` is fixed. When `n` rises, `t[last]` moves further from `t[0]`. Its absolute value can fall only while `t[last]` lies between `t[0]` and 0, and there it is already below `abs(t[0])`, so `max_term` stays `abs(t[0])`. So both conditions can only become false, and the base can only rise from 1 to 5.
- `mul`: the base is 5 for `n` of 2 or 3 and 9 or 13 for `n >= 4`, split by `abs(next) <= 500`. With the seed and term count fixed, `abs(next) = abs(t[0]) * n^count` does not fall when `n` rises. So the base does not fall.
- `div`: 5 for `n` of 2 or 3, 9 for `n >= 4`, non-decreasing in `n`.
- `mul_add`: Advanced exactly when `m == 2` and `n <= 9`, a lower set in both parameters (with `m >= 2`). Raising either parameter can only leave it.
- `alt_add`: the base is 9, 13 or 17 by the count of parameters that are 10 or more. Raising one parameter never lowers that count.
- `growing_add`: 9 only at (1, 1), 13 for any other `delta` from 1 to 4, 17 for `delta >= 5`. Raising `first` from 1 at `delta` 1 gives 9 to 13. Raising `first` at any other `delta` keeps the base. Raising `delta` gives 9 to 13, 13 to 13, or any to 17.
- `square`, `cube`: the base is lower only at `t[0] == 1`, so a larger start never lowers it. This also proves part 3 for them. For `fibonacci`, the canonical row has base 5 and the other row 9, which proves part 3.

In part 2 the base, Messy and Non-round values are equal, and Large is 1 exactly when `abs(next) >= 100`, a monotone condition in `abs(next)`. So `d` cannot fall.

What is deliberately not claimed: raising a parameter across a multiple of 10 (Messy is lost: `p` 9 to 10), raising `add` or `sub` `n` into {20, 30, 40, 50} from a non-round value (Easy to Beginner), an answer that becomes a multiple of 10 (Non-round is lost: 29 to 30), and a larger `sub` step that lowers `abs(next)`. Each of these is listed with exact ratings under "Known non-monotonic boundaries" and tested as an example (Requirement 2.18), so a fall that is not on that list fails a test. Task 6.9 checked parts 1 and 2 by brute force with a temporary implementation: 357,340 parameter pairs and 16,205,432 answer-size pairs, 0 violations. Without the restrictions, the same enumeration found falls only of the listed kinds.

Why v1 no longer holds and why this is meaningful: v1 claimed that a larger parameter or a larger `max_term` never lowers `d`. Under v2 that is false by design, because round steps and round answers are rated easier. Keeping it would forbid the approved calibration. The v2 property pins the order of the tiers for every rule id, which is the main calibration decision, and pins the one modifier that is monotone. The exceptions are enumerated instead of being hidden by a looser statement.

**Validates: Requirements 2.15, 2.16, 2.17, 2.18**

### Property 15: (v2) The number of displayed terms never changes the rating

*For any* two valid inputs with the same rule (id and parameters), the same `next`, the same canonical-start status (`fibonacci`, `square`, `cube`) and, for `add` and `sub`, the same value of `max_term <= 500`, `rubric_rating` gives the same result whatever their term counts are, for every count from the rule's `MIN_TERMS_BY_RULE` minimum (or `MIN_TERMS`) to `MAX_TERMS`.

Generators: for `add`, `sub`, `mul`, `div`, `mul_add`, `fibonacci`, `square` and `cube`, take a valid 8-term sequence and compare it with its suffixes (dropping 1 to 4 leading terms keeps the rule and `next`); for `alt_add`, drop an even number of terms so that `x` and `y` keep their order; for `growing_add`, build sequences of different lengths with the same `first` and `delta` that end at the same `next` (seed `next - (k * first + delta * k * (k - 1) / 2)` for `k` terms). Pairs whose canonical-start status or `max_term <= 500` status differ are skipped, because those inputs differ in a tier predicate, not in length. Task 6.9 checked this by brute force: 14,799 pairs, 0 violations.

Why v1 no longer holds: v1 required exactly 1 extra point for 4 terms (the Length modifier). v2 removes that modifier, so v1's property would now fail. The v2 property guards against term count coming back as a difficulty knob, which the report showed made multi-step puzzles under-determined rather than harder. The minimum term counts are a validation rule (`TOO_FEW_TERMS`), not part of the rating.

**Validates: Requirements 2.16, 2.17, 3.17**

### Superseded v1 statements of Properties 13 to 15 (kept for traceability)

The v1 texts below were tested until task 6.11 and are replaced by the v2 properties above.

#### Property 13 (v1): Rubric rating stays within bounds

*For any* rule id in the rule table, parameters inside their allowed range and well-formed terms, `rubric_rating(terms, rule)` is an integer from 1 to 20, equals the tier base plus a modifier total of 0 to 3, and lies inside the band of the tier base. For malformed terms, a rule id that is not in the table, or a rule whose parameters are missing, extra, non-integer or out of range, it returns -1.

**Validates: Requirements 2.8, 2.10**

#### Property 14 (v1): Rubric rating does not fall when parameters or magnitudes grow, at a constant number of displayed terms

*For any* rule family and well-formed terms, comparing two inputs that have the same rule id and the same `terms.size()`:

- raising one integer parameter of `rule` (for example `rule.n`, within its allowed range), with everything else unchanged, never lowers `rubric_rating`;
- replacing the largest absolute term (`max_term`) with a larger absolute value, with the same number of terms and the same rule, never lowers `rubric_rating`.

The generator always keeps `terms.size()` the same on both sides of the comparison, so the Length modifier is identical on both sides and cannot affect the result. The rubric reads only the sizes of the displayed terms, so the generated terms need not follow the rule for this property. The family-order check below is an example test of the constants table, not a generated property.

**Validates: Requirements 2.10**

#### Property 15 (v1): Number of displayed terms affects only the Length modifier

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
| (v2, 6.10) Malformed terms, rule missing | `terms` `[3, 6.0, 12, 24]` and key `rule` removed | `MALFORMED_TERMS` on `terms[1]` and `MISSING_KEY` on `rule` |
| (v2, 6.10) Malformed terms, rule not a Dictionary | `terms` `[3, 6, 12]` and `rule` `"mul"` | `MALFORMED_TERMS` on `terms` and `WRONG_TYPE` on `rule` |
| (v2, 6.10) Both malformed | `terms` `[3, 6, 12]` and `rule` `{"id": "mul", "n": 2.0}` | `MALFORMED_TERMS` and `NON_INTEGER_PARAM`, each once, no `TERMS_BREAK_RULE` or `ANSWER_MISMATCH` |
| (v2, 6.10) Exact count | a level with 16 puzzles, default arguments; the same bank with `max_per_level` 16 | `TOO_MANY_PUZZLES` for that level; no error |
| (v2, 6.10) Lint, parameter equals answer | `div` n=4 `[1024, 256, 64, 16]`, a = 4, hints "Divide by 4 each time." / "Gawanya kwa 4 kila mara." | No warning |
| (v2, 6.10) Lint, answer repeated | same puzzle, hint "Divide by 4. You get 4." | `HINT_CONTAINS_ANSWER` |
| (v2, 6.10) Lint, negative answer | `sub` n=15 `[45, 30, 15, 0]`, a = -15, hint "Subtract 15 each time."; and hints "The next number is -15." and "... −15." | No warning; `HINT_CONTAINS_ANSWER` and `HINT_MISSING_PARAM` for each of the other two |
| (v2, 6.10) Lint, nudge | `mul_add` m=2 n=1 `[3, 7, 15, 31, 63]`, hints "Multiply, then add the same amount each time." / "Zidisha, kisha ongeza kiasi kilekile kila mara.", level `advanced`; the same with level `intermediate` and with level `""` | No warning; `HINT_MISSING_PARAM` for `m` and `n` in each hint |
| (v2, 6.10) Lint, nudge cannot be bypassed | level `advanced`: a nudge plus "It is 127."; the `growing_add` nudge on a `mul_add` puzzle; irrelevant text "Think carefully."; `""` | `HINT_CONTAINS_ANSWER`; `HINT_MISSING_PARAM`; `HINT_MISSING_PARAM`; no lint warning but `BAD_HINT` from `validate_puzzle` |
| (v2, 6.11) Too few terms | `alt_add` x=2 y=3 `[5, 7, 10, 12]`, a = 15 | `TOO_FEW_TERMS` on `terms` only |
| (v2, 6.11) Near-duplicates | the regression cases in "Near-duplicate detection" | As listed there |

**Rubric and progression tests.** Formula agreement alone is not treated as proof of good difficulty calibration, so four kinds of check are used:

| Check | Type | What it asserts |
|---|---|---|
| Bounds (v2) | Property 13 | Every valid rating is 1 to 20, equals the decision-table base plus the three modifiers, and is inside its tier's band. Invalid inputs, including terms that break the rule and a failing next term, give -1. |
| Tier order and answer size (v2) | Property 14 | The tier base never falls when a parameter rises in the stated directions with equal modifiers, and the Large answer modifier never falls when `abs(next)` rises with equal base, Messy and Non-round values. |
| Term count (v2) | Property 15 | `terms.size()` never changes the rating for the same rule, `next` and tier predicates. |
| Known boundaries (v2) | Example tests | The five boundary rows under "Known non-monotonic boundaries" give their exact ratings. |
| Tier table order (v2) | Example test | Within each rule id the decision-table bases never fall: `add`/`sub` 1, 5; `mul` 5, 9, 13; `div` 5, 9; `fibonacci` 5, 9; `square` 5, 9; `cube` 9, 13; `alt_add` 9, 13, 17; `growing_add` 9, 13, 17; `mul_add` 13, 17. |
| Worked examples (v2) | Example test | The twenty v2 worked examples give the stated `next` and `d`. |
| Minimum terms (v2) | Example tests | 4-term `alt_add`, `growing_add` and `mul_add` give `TOO_FEW_TERMS`; 5 terms give none; 4-term puzzles of other rules give none. |
| Near-duplicates (v2) | Example tests | The regression cases in "Near-duplicate detection", and no `NEAR_DUPLICATE` in the shipped bank. |
| Answer options (v2) | Shipped-bank example tests | The rules in "Answer options" for all 75 puzzles. |
| (v1, superseded) | Properties 13 to 15, examples | The v1 Length, Size and Parameter checks and the v1 tier order 1, 5, 5, 9, 9, 13, 13, 13, 17, 17, 17 are removed in task 6.11. |
| Formula agreement | Shipped-bank example test | `rubric_rating(terms, rule) == d` for all 75 puzzles. |
| Progression | Shipped-bank example tests | Per-level minimum and maximum `d` stay inside the level band. The mean `d` rises strictly from Beginner to Expert. Each level has at least 3 distinct `d` values, and no `d` value covers more than 60 percent of a level. Intermediate, Advanced and Expert each use at least 2 rule ids. Rounds returned by the real `RoundBuilder.build_round` have non-decreasing `d`, which checks round selection and order rather than the bank, and the check does not sort the result. |
| Human difficulty review | Recorded release gate | A sample of at least 5 puzzles per level (at least 25 of 75) is judged by a person who did not write the puzzle, and recorded in `docs/difficulty-review.md`. |

The automated checks can pass while the human review finds a bad calibration. If that happens, work stops and explicit approval is requested. The v2 constants are frozen after task 6.11 and are changed only under "Rubric change control".

**Difficulty review record (v2, rebuilt by task 6.14).** The v1 record below is replaced. The v2 record has two tables and a plan.

*Sample table*, one row per sampled puzzle (25 rows, 5 per level):

| Field | Meaning |
|---|---|
| `id`, `level`, `index` | `<level>-<index>` with a two-digit index, the level and the zero-based position in `BANK` |
| `puzzle_terms`, `rule` | The terms and the rule with parameters |
| `answer` | `a`, so reviewers can feel the arithmetic the player must do |
| `alt_interpretations` | Other rules from the rule table, or simple patterns, that also fit the displayed terms, with the next term each gives, or `none found`. Written when the record is prepared, by the person preparing it, and checked by the reviewers |
| `d`, `rubric_rating` | The stored rating and the v2 rubric value at preparation time |
| `sample_reason` | `lowest in level`, `highest in level`, `rule coverage` or `random` |
| `author` | Who wrote the puzzle: `not recorded` for the ten pre-existing puzzles, `Kiro AI` for puzzles written by Kiro AI |
| `review_status` | `not_reviewed` until the planned number of reviews is recorded, then `reviewed` |

*Reviews table*, one row per review of one sampled puzzle by one reviewer. It starts empty.

| Field | Meaning |
|---|---|
| `sample_id` | The `id` of the sampled puzzle |
| `reviewer` | Name of the person, who must not be the puzzle's author |
| `math_confidence` | The reviewer's own rating: `low`, `medium` or `high` |
| `solving_time_seconds` | Time to reach an answer without the hint |
| `wrong_attempts` | Wrong answers before the right one (0 if right first time) |
| `verdict` | `too_easy`, `appropriate` or `too_hard` for the level |
| `order_comment` | Whether its position among the level's other puzzles is sensible |
| `comments` | Free text, including any alternative reading found |
| `review_date` | Date of the review |

*Plan*: three to five reviewers with different mathematics confidence (at least one `low` and one `high`), each reviewing all 25 sampled puzzles in a shuffled order without seeing `d`. A sampled puzzle counts as misplaced when at least half of its recorded verdicts are not `appropriate`. A level whose sample has more than 20 percent misplaced puzzles (2 or more of 5) triggers the stop in "Difficulty calibration checks". If fewer than three reviewers are available, the shortfall is reported and approval is requested before gate 4b passes (Requirement 2.22). No reviewer, review row or result is entered until the review has happened.

*Selection order* (deterministic, applied to the bank after task 6.11):

1. For each level in `LEVELS` order: the lowest-rated puzzle, then the highest-rated puzzle. Ties go to the lowest index.
2. Rule coverage, with rule ids taken in the order of the rule table (`add`, `sub`, `mul`, `div`, `square`, `cube`, `fibonacci`, `growing_add`, `mul_add`, `alt_add`). For each id not yet in the sample, among the levels that use it and have fewer than 5 sampled rows, take the level with the fewest sampled rows (ties go to the earlier level in `LEVELS`) and add its lowest-index unsampled puzzle with that id. If no such level exists, stop and report. (The v1 record described alphabetical order but its rows follow this rule-table order, as the report noted. v2 states the order that is used.)
3. Fill each level to 5 rows. For level position `p` (0 for Beginner), create a `RandomNumberGenerator` with `seed = 6900 + p`, repeatedly draw `randi_range(0, 14)`, and add the drawn index if it is not yet sampled, until the level has 5 rows.

The record also keeps the per-level summary (sampled, misplaced, decision).

**Difficulty review record (v1, superseded by the v2 format above).** One row per sampled puzzle with these fields:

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

**Release-mode tests.** `tests/run_tests.gd -- --release` checks that `docs/hint-review.md` has 150 rows, every row is `passed`, `hint_text` equals the hint in `BANK`, English reviewers differ from authors, and no reviewer is `not assigned`. It also checks that `docs/difficulty-review.md` has at least 5 rows per level, includes the lowest and highest `d` of each level, and has every row `reviewed` with a reviewer different from the author. (v2: task 6.8 keeps the checks listed above and reads the sample table's `reviewers` column. The detailed-review checks belong to task 6.16, described below: at least three independent reviewers in the Reviews table or an approved smaller number recorded in the `tasks.md` Notes, the `puzzle_terms`, `rule`, `answer` and `d` match against `BANK`, the sample selection, and the `review_status` consistency. Task 6.8 is not changed by task 6.16.) These checks show the record is complete and current. They do not prove that a person really did the review, so the human gate in task 15 still applies. A normal run reports these tests as skipped.

**Difficulty review integrity (task 6.16, requirements 2.23 to 2.27).** These checks extend release mode. They do not change the task 6.8 checks, which keep reading the sample table's `reviewers` column as before. Both sets run in the same `-- --release` run, and a normal run reports the new checks as skipped, with self-tests against prepared fake records.

*Data authority.* The Reviews table (`sample_id | reviewer | math_confidence | solving_time_seconds | wrong_attempts | verdict | order_comment | comments | review_date`) is the only authoritative record of who reviewed what. The sample table's `reviewers` column is a derived summary: the distinct reviewers of that sample, separated by `;`. The summary is never used to decide a count or an identity; it is only compared with the Reviews table. A comma is not a separator (a name that contains a comma is one identity). The schemas of both tables stay as they are.

*Identity rule.* `normalize(name)` removes leading and trailing whitespace and then lower-cases the text (`String.to_lower()`). Internal whitespace is kept as written. Reviewer against reviewer, reviewer against author, and reviewer against `not assigned` all use `normalize`. The summary is split on `;` only and each part is normalized. An empty part is a blank identity. A summary that is empty, or is exactly `not assigned`, means "no reviewer claimed", which is the documented state of a sample with no review rows and is consistent only with zero review rows for that sample. `not assigned` or `not recorded` next to other names is an error. The invalid identities are: blank or whitespace-only, `not assigned` and `not recorded`, compared after `normalize`. None counts toward the reviewer total and none may appear as a valid reviewer in the summary. The summary is compared with the Reviews table as sets, so its order is not checked. Writers should list reviewers in order of first appearance in the Reviews table, which is reproducible and needs no second source of truth.

*Count rule.* For each sample, the count is the number of distinct normalized names in the Reviews table that are valid (not blank, not `not assigned`, not `not recorded`) and not equal to the normalized author. The author is read from the sample-table row with the same `id` as the review row's `sample_id`; the Reviews table has no author column and gets none. Repeated rows by one reviewer add nothing. The count must be at least 3. Three to five is the planning target (requirement 2.22). No maximum is enforced, and more than five valid reviewers is not an error. A sample with a count below 3 passes only with an exception record that is complete and unambiguous. Because a real review has not happened yet, the real blank record fails this check in release mode, exactly as it fails the task 6.8 review-state checks.

*Reviewer-count exception record.* Exceptions live in the `tasks.md` Notes, under "Reviewer-count exceptions (requirement 2.24)", as a table with the columns `sample_id | puzzle_terms | approved_reviewer_count | reason | approval_reference`. A row is complete only when every cell is non-blank, `sample_id` is a sample in the sample table, `puzzle_terms` equals that sample's `puzzle_terms` after normalization, `approved_reviewer_count` is the integer 1 or 2, and `approval_reference` is not `not assigned`. A row that is partial, names an unknown sample or a different puzzle, gives a count outside 1 to 2, or repeats a sample id is ambiguous and does not count as an approval. A complete row lowers the required count for that sample only, to its `approved_reviewer_count`, and the actual count must still be at least that number. The validation checks that the record is present and complete. It cannot check that the approval is real, so who approved it remains a human responsibility. The table starts empty ("none approved"), and nothing creates a row on the user's behalf.

*BANK comparison.* A sample row resolves when `level` is a key of `PuzzleBank.BANK`, `index` is a base-10 integer inside that level's array, and `id` equals `<level>-<two-digit index>`. Then, using the strict parsers below, compare against that puzzle: `puzzle_terms` must be `[`, base-10 integers separated by `, `, `]`, with no empty item, and equal `terms` in length, order and every value. `rule` must be a rule id followed by zero or more ` key=integer` pairs. It is parsed into an id and a parameter dictionary and must equal `rule.id` and the other keys of `rule` (same keys, same values, no extra key, no repeated key, none missing), so that `alt_add x=11 y=18` does not match `alt_add x=18 y=11`. The order of the pairs in the text is not significant. `answer` and `d` must each be a base-10 integer (`String.is_valid_int()`) equal to `a` and `d`. A cell that is blank, has extra text, is not an integer, or cannot be parsed is reported as malformed, never as a match or as "no change". `rubric_rating` and `sample_reason` are not compared by this task. The check detects a stale sample after a change to `terms`, `rule`, `a` or `d`.

*Integrity checks.* Sample ids are unique and each equals `<level>-<two-digit index>`. Each Reviews row names an existing `sample_id`. A second Reviews row for the same sample and reviewer (whatever its other cells) is a duplicate. The sample is the one the documented selection order gives (see "Sample selection check" and "Status consistency" below).

*Sample selection check (requirement 2.21).* The validator re-derives the expected sample from `BANK` alone, using only the three steps of "Selection order" above exactly as written and no other algorithm: (1) for each level in `LEVELS` order, the lowest-`d` puzzle then the highest-`d` puzzle, ties to the lowest index; (2) rule coverage in rule-table order, with the stated choice of level and the lowest-index unsampled puzzle with that rule id; (3) filling each level to 5 rows with a `RandomNumberGenerator` seeded `6900 + p` for level position `p`, drawing `randi_range(0, 14)` and skipping indexes already sampled. If step 2 finds no level for a rule id, the derivation fails and the validator reports `SAMPLE_SELECTION_MISMATCH` with that reason. The actual sample passes only when its set of `id` values equals the derived set (none missing, none extra) and each row's `sample_reason` equals the reason of the first step that selected that puzzle. Row order is not checked. A sample that meets requirement 2.11 but differs from the derived set fails. Because the derivation reads the current `BANK`, a later change to `d`, `rule` or the level arrays that moves the expected sample is reported as a mismatch, not repaired. The check assumes that `RandomNumberGenerator` gives the same sequence for a seed in Godot 4.8. If an engine change alters it, the mismatch is investigated and not repaired. The derivation is test code and is not added to the production scripts.

*Status consistency (requirement 2.25).* The sample table's `review_status` keeps its existing values, `not_reviewed` and `reviewed`, and no new status is added. A sample is "supported" when no other error is reported for it: its Reviews rows have no invalid or duplicate identity, no author reviewer and no summary mismatch, the valid count meets the required number (3, or the approved exception count), its `puzzle_terms`, `rule`, `answer` and `d` match `BANK`, and its author identity is valid. This list is illustrative, not exhaustive: a sample is "supported" when no error with any code other than the two `STATUS_` codes is reported for its sample id, including author-identity, field, structural (`SAMPLE_ID_DUPLICATE`, `SAMPLE_ID_MISMATCH`, `SAMPLE_NOT_IN_BANK`), selection, puzzle-data, reviewer, summary, count and exception errors. An error that names no sample, or a different sample, does not change this sample's status, but it still fails its own release check. `review_status` must be `reviewed` for a supported sample and `not_reviewed` for a sample that is not supported. A `reviewed` sample that is not supported is reported as `STATUS_REVIEWED_INVALID`. A `not_reviewed` sample that is supported (for example one with three or more valid reviews) is reported as `STATUS_NOT_REVIEWED_COMPLETE`. Any other value is `FIELD_MALFORMED`. Invalid and duplicate rows never count toward the total. The validator reports the disagreement and never changes the status or any other cell.

*Author identity (task 6.17, requirements 2.28 to 2.30).* An author identity is valid when, after `normalize` (trim, lower-case), it is not empty, not `not recorded` and not `not assigned`. Nothing else is treated as a placeholder, so a name with spaces or punctuation is valid. A blank author cell is `FIELD_MISSING` (reported once, by the required-cell check). A non-blank placeholder is `AUTHOR_IDENTITY_INVALID`, reported once for the sample with the field `author`. The stored value is never replaced or repaired. An unknown author cannot establish that a reviewer is independent, so for a sample whose author identity is not valid, no reviewer is counted: the verified independent-reviewer count is 0, and `REVIEWER_COUNT_SHORT` is reported once for the sample, because the required count (3, or an approved exception count) is never met by 0. Reviewer-row errors (blank, `not assigned`, `not recorded`, duplicate) and summary mismatches are still reported, and the review rows are kept as written. A complete approved exception lowers only the required count. It never makes an invalid author valid and never adds to the verified count, so an exception cannot rescue a sample with an invalid author. A `reviewed` sample with an invalid author is `STATUS_REVIEWED_INVALID`, and a `not_reviewed` sample with an invalid author gets the author and count errors but no status error. The shipped sample table uses `not recorded` for the pre-existing puzzles, so until a person identifies the real author of each of those puzzles in the record, the release-mode run reports these samples. That is intended. Task 6.17 does not invent or fill in an author. The placeholder remains an allowed value in a record that has not been reviewed, and it only blocks release. Task 6.8 is unchanged and still reads the `author` column as before.
*Error reporting.* The validator is a pure function of the two documents, the `tasks.md` Notes text and `BANK`. It returns an array of dictionaries `{code, sample_id, reviewer, field, message}`, and `[]` when there is nothing to report, in the same spirit as `validate_bank()`. It reports every problem it finds, in the order of the sample table and then the Reviews table, and does not stop at the first. Codes: `SAMPLE_ID_DUPLICATE`, `SAMPLE_ID_MISMATCH`, `SAMPLE_NOT_IN_BANK`, `REVIEW_UNKNOWN_SAMPLE`, `REVIEWER_BLANK`, `REVIEWER_NOT_ASSIGNED`, `REVIEWER_NOT_RECORDED`, `REVIEWER_IS_AUTHOR`, `REVIEWER_DUPLICATE`, `SUMMARY_REVIEWER_WITHOUT_REVIEW`, `REVIEW_REVIEWER_NOT_IN_SUMMARY`, `REVIEWER_COUNT_SHORT`, `EXCEPTION_INCOMPLETE`, `EXCEPTION_AMBIGUOUS`, `FIELD_MISSING`, `FIELD_MALFORMED`, `TERMS_STALE`, `RULE_STALE`, `ANSWER_STALE`, `D_STALE`, `SAMPLE_SELECTION_MISMATCH`, `AUTHOR_IDENTITY_INVALID` (task 6.17), `STATUS_REVIEWED_INVALID`, `STATUS_NOT_REVIEWED_COMPLETE`. Release mode groups these into named checks and prints one PASS or FAIL line for each check, as task 6.8 does. It never edits a record or `BANK`, never fills in a reviewer, date, verdict or approval, and never sets a status.

*Tests (written in task 6.16).* A prepared fake record, generated in memory and in `%TEMP%`, passes with 3, 4 and 5 reviewers. Each of these mutations is reported with the expected code and nothing else: 2 reviewers and no exception; 2 reviewers with a complete exception; 2 reviewers with an incomplete or ambiguous exception; a reviewer repeated with different capital letters or surrounding whitespace; the author listed as reviewer; a blank or whitespace-only, a `not assigned` and a `not recorded` reviewer (and a reviewer in the summary only with one of these identities); a reviewer only in the Reviews table; a reviewer only in the summary; a duplicated review row; a Reviews row for a nonexistent sample; a stale `puzzle_terms`; a stale rule id and a stale rule parameter; a stale `answer`; a stale `d`; a missing or malformed field; a sample with more than five valid reviewers (it must pass); a sample marked `reviewed` with only two reviewers and no exception, with an invalid identity, with a duplicate, with a summary mismatch and with a stale puzzle field (each fails with `STATUS_REVIEWED_INVALID` besides the underlying code); a sample marked `not_reviewed` whose Reviews rows are valid and number three or more (`STATUS_NOT_REVIEWED_COMPLETE`); a hand-chosen sample that meets requirement 2.11 but differs from the derived selection (one extra id, one missing id and a wrong `sample_reason`, each `SAMPLE_SELECTION_MISMATCH`); the real shipped sample against the derivation (expected to match, since task 6.14 prepared it by that procedure; a mismatch is a finding to report, not to repair); and an author read from the sample row (a reviewer equal to that row's author fails, the same name as the author of another sample does not). Task 6.17 adds the author-identity cases listed in its task text in `tasks.md`. One more test confirms the inputs are byte-identical before and after validation. The real blank records must fail the count check in release mode, and `BANK` is never mutated (stale cases use copies).

**Example and smoke tests** (run once):

- The real `PuzzleBank.BANK` passes `validate_bank()` (no errors), giving 75 puzzles with 15 per level. This covers 2.1, 2.7 (nine of the ten existing puzzles appear in their classified levels, and the tenth was replaced in task 6.11), 3.1 to 3.6, 3.8 to 3.13 and 4.5 on the shipped data.
- `lint_hints(puzzle, level)`, called with each puzzle's own level, returns no warnings for any shipped puzzle, with no allow-list (3.14, 13.2, 13.12). `validate_bank()` returns no errors and `rubric_rating(terms, rule)` equals `d` for all 75 puzzles (2.8). The answer-option rules hold for all 75 puzzles (3.20).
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

1. **Rubric constants.** (v1 text, superseded.) The tier bases, the 10 and 500 limits for `add` and `sub`, the `mul` and `div` split at `n` of 4, the `mul_add` and `alt_add` Expert thresholds (`m` of 3 or more, `n` or `x` or `y` of 10 or more), and the modifier thresholds (largest term 100, largest parameter 6, 4 terms shown) are proposals. They are confirmed in task 6.5, with at most one documented adjustment for the whole bank, and are frozen when task 6.5 completes. A later change needs explicit approval and the recalibration procedure in "Rubric change control". **v2 (24 December 2026):** task 6.5 confirmed the v1 constants without adjustment. The user then approved the one-time v2 revision. The v2 constants are applied in task 6.11 and frozen when it completes.
2. **Expert supply.** Expert has 14 puzzles to write from `growing_add` varied parameters and challenging `mul_add` and `alt_add`. If this cannot give 14 distinct, valid, reviewable puzzles, the shortfall is reported for approval. No combined rule is invented to fill it.
3. **Difficulty review record.** `docs/difficulty-review.md` is a new document location, proposed here for the representative difficulty review. Confirm it, or name another.
4. **Dialog fit.** Not known until the new text is tested at 420x220 in both languages. Any problem is reported with the exact dialog, language and text, and no dimension changes without approval.
5. **Reviewers.** The independent English hint reviewer, the Kiswahili native speaker, and the difficulty reviewer are not assigned. No review has taken place.
6. **v2 open points for tasks 6.10 to 6.14** (details in `tests/logs/task-6.5-revision-v2-evidence.md`): the known localization parity failure for `about_body` until task 6.13; the cross-level `NEAR_DUPLICATE` pairs that the report's rebalancing plan keeps; the 4-term multi-step puzzles that the plan keeps; and confirmation of the proposed `how_body` and `round_unavailable` Kiswahili.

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
