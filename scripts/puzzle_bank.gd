extends RefCounted
## Puzzle data for the Number Challenge (Part 1: data and read access).
## Static constants only. No UI code, node references or _tr calls.

const LEVELS: Array[String] = ["beginner", "easy", "intermediate", "advanced", "expert"]
const PUZZLES_PER_LEVEL := 15
const MIN_TERMS := 4
const MAX_TERMS := 8
const MAX_ABS_VALUE := 1000000  # limit for every term and every computed next term
const MAX_PARAM := 1000  # upper limit for every rule parameter

# Inclusive [min, max] of puzzle field d for each level.
const RATING_BANDS := {
    "beginner": [1, 4],
    "easy": [5, 8],
    "intermediate": [9, 12],
    "advanced": [13, 16],
    "expert": [17, 20],
}

# Rule id -> parameter name -> minimum value.
const RULES := {
    "add": {"n": 1},
    "sub": {"n": 1},
    "mul": {"n": 2},
    "div": {"n": 2},
    "square": {},
    "cube": {},
    "fibonacci": {},
    "growing_add": {"first": 1, "delta": 1},
    "mul_add": {"m": 2, "n": 1},
    "alt_add": {"x": 1, "y": 1},
}

# Validation error codes. Each value equals its code name.
const ERR_UNKNOWN_LEVEL := "UNKNOWN_LEVEL"
const ERR_MISSING_KEY := "MISSING_KEY"
const ERR_UNKNOWN_KEY := "UNKNOWN_KEY"
const ERR_WRONG_TYPE := "WRONG_TYPE"
const ERR_MALFORMED_TERMS := "MALFORMED_TERMS"
const ERR_BAD_OPTIONS := "BAD_OPTIONS"
const ERR_ANSWER_NOT_IN_OPTIONS := "ANSWER_NOT_IN_OPTIONS"
const ERR_RATING_OUT_OF_BAND := "RATING_OUT_OF_BAND"
const ERR_UNKNOWN_RULE := "UNKNOWN_RULE"
const ERR_MISSING_PARAM := "MISSING_PARAM"
const ERR_EXTRA_PARAM := "EXTRA_PARAM"
const ERR_NON_INTEGER_PARAM := "NON_INTEGER_PARAM"
const ERR_PARAM_OUT_OF_RANGE := "PARAM_OUT_OF_RANGE"
const ERR_TERMS_BREAK_RULE := "TERMS_BREAK_RULE"
const ERR_NEXT_TERM_INVALID := "NEXT_TERM_INVALID"
const ERR_ANSWER_MISMATCH := "ANSWER_MISMATCH"
const ERR_BAD_HINT := "BAD_HINT"
const ERR_Q_MISMATCH := "Q_MISMATCH"
const ERR_DUPLICATE_TERMS := "DUPLICATE_TERMS"
const ERR_TOO_FEW_PUZZLES := "TOO_FEW_PUZZLES"
const ERR_BAD_BANK := "BAD_BANK"

# Level -> Array of puzzles. The ten existing puzzles are placed by the rubric.
# The classification is provisional until the complete bank is authored and reviewed.
# More content is added in later tasks.
const BANK := {
    "beginner": [
        {"q": "2, 4, 6, 8, ?", "terms": [2, 4, 6, 8], "a": 10, "o": [9, 10, 12, 14], "hint": "Add 2 each time.", "hint_sw": "Ongeza 2 kila mara.", "d": 2, "rule": {"id": "add", "n": 2}},
        {"q": "5, 10, 15, 20, ?", "terms": [5, 10, 15, 20], "a": 25, "o": [22, 25, 30, 35], "hint": "Add 5 each time.", "hint_sw": "Ongeza 5 kila mara.", "d": 2, "rule": {"id": "add", "n": 5}},
        {"q": "100, 90, 80, 70, ?", "terms": [100, 90, 80, 70], "a": 60, "o": [50, 55, 60, 65], "hint": "Subtract 10 each time.", "hint_sw": "Punguza 10 kila mara.", "d": 4, "rule": {"id": "sub", "n": 10}},
        {"q": "2, 5, 8, 11, ?", "terms": [2, 5, 8, 11], "a": 14, "o": [12, 13, 14, 15], "hint": "Add 3 each time.", "hint_sw": "Ongeza 3 kila mara.", "d": 2, "rule": {"id": "add", "n": 3}},
        {"q": "7, 14, 21, 28, ?", "terms": [7, 14, 21, 28], "a": 35, "o": [32, 35, 36, 42], "hint": "Add 7 each time.", "hint_sw": "Ongeza 7 kila mara.", "d": 3, "rule": {"id": "add", "n": 7}},
    ],
    "easy": [
        {"q": "3, 6, 12, 24, ?", "terms": [3, 6, 12, 24], "a": 48, "o": [36, 42, 48, 54], "hint": "Multiply by 2 each time.", "hint_sw": "Zidisha kwa 2 kila mara.", "d": 6, "rule": {"id": "mul", "n": 2}},
        {"q": "64, 32, 16, 8, ?", "terms": [64, 32, 16, 8], "a": 4, "o": [2, 4, 6, 8], "hint": "Divide by 2 each time.", "hint_sw": "Gawanya kwa 2 kila mara.", "d": 6, "rule": {"id": "div", "n": 2}},
    ],
    "intermediate": [
        {"q": "1, 1, 2, 3, 5, ?", "terms": [1, 1, 2, 3, 5], "a": 8, "o": [6, 7, 8, 9], "hint": "Add the previous two numbers.", "hint_sw": "Jumlisha namba mbili zilizotangulia.", "d": 9, "rule": {"id": "fibonacci"}},
        {"q": "1, 4, 9, 16, ?", "terms": [1, 4, 9, 16], "a": 25, "o": [20, 24, 25, 36], "hint": "These are square numbers.", "hint_sw": "Hizi ni namba za mraba.", "d": 10, "rule": {"id": "square"}},
    ],
    "advanced": [],
    "expert": [
        {"q": "2, 3, 5, 8, 12, ?", "terms": [2, 3, 5, 8, 12], "a": 17, "o": [15, 16, 17, 18], "hint": "The added amount increases by 1.", "hint_sw": "Kiasi kinachoongezwa huongezeka kwa 1.", "d": 17, "rule": {"id": "growing_add", "first": 1, "delta": 1}},
    ],
}


static func has_level(level: String) -> bool:
    return LEVELS.has(level)


static func get_puzzles(level: String) -> Array:
    if not BANK.has(level):
        return []
    var pool: Array = BANK[level]
    return pool.duplicate(true)


static func count_puzzles(level: String) -> int:
    if not BANK.has(level):
        return 0
    var pool: Array = BANK[level]
    return pool.size()


static func get_bank() -> Dictionary:
    return BANK.duplicate(true)


# ---------------------------------------------------------------------------
# Part 2: rules and math. Uses only `terms` and `rule`. Never reads BANK.
# Arguments are read-only: nothing is modified, sorted or coerced.
# ---------------------------------------------------------------------------

static func _make_error(code: String, field: String, message: String) -> Dictionary:
    return {"code": code, "level": "", "index": -1, "field": field, "message": message}


## Step 1: rule structure. Returns [] when the rule is well formed.
static func _check_rule_structure(rule: Dictionary) -> Array[Dictionary]:
    var errors: Array[Dictionary] = []
    if not rule.has("id") or typeof(rule["id"]) != TYPE_STRING or not RULES.has(rule["id"]):
        errors.append(_make_error(ERR_UNKNOWN_RULE, "rule.id", "Unknown or missing rule id."))
        return errors
    var rule_id: String = rule["id"]
    var spec: Dictionary = RULES[rule_id]
    for key in rule.keys():
        if typeof(key) != TYPE_STRING:
            errors.append(_make_error(ERR_EXTRA_PARAM, "rule", "Rule has a non-string key."))
        elif key != "id" and not spec.has(key):
            errors.append(_make_error(ERR_EXTRA_PARAM, "rule." + str(key), "Rule '%s' has no parameter '%s'." % [rule_id, str(key)]))
    for param in spec.keys():
        var field := "rule." + str(param)
        if not rule.has(param):
            errors.append(_make_error(ERR_MISSING_PARAM, field, "Missing parameter '%s'." % str(param)))
            continue
        var value: Variant = rule[param]
        if typeof(value) != TYPE_INT:
            errors.append(_make_error(ERR_NON_INTEGER_PARAM, field, "Parameter '%s' must be an integer." % str(param)))
            continue
        var minimum: int = spec[param]
        var number: int = value
        if number < minimum or number > MAX_PARAM:
            errors.append(_make_error(ERR_PARAM_OUT_OF_RANGE, field, "Parameter '%s' must be in [%d, %d]." % [str(param), minimum, MAX_PARAM]))
    return errors


## Step 2: terms. Returns [] when the terms are well formed.
static func _check_terms_shape(terms: Variant) -> Array[Dictionary]:
    var errors: Array[Dictionary] = []
    if typeof(terms) != TYPE_ARRAY:
        errors.append(_make_error(ERR_MALFORMED_TERMS, "terms", "Terms must be an Array."))
        return errors
    var items: Array = terms
    if items.size() < MIN_TERMS or items.size() > MAX_TERMS:
        errors.append(_make_error(ERR_MALFORMED_TERMS, "terms", "Terms must have %d to %d items." % [MIN_TERMS, MAX_TERMS]))
        return errors
    for i in range(items.size()):
        if typeof(items[i]) != TYPE_INT:
            errors.append(_make_error(ERR_MALFORMED_TERMS, "terms[%d]" % i, "Term must be an integer."))
        else:
            var number: int = items[i]
            if absi(number) > MAX_ABS_VALUE:
                errors.append(_make_error(ERR_MALFORMED_TERMS, "terms[%d]" % i, "Term is outside +/-%d." % MAX_ABS_VALUE))
    return errors


## Exact integer root (power 2 or 3) of a positive value. Returns -1 if there is none.
static func _exact_root(value: int, power: int) -> int:
    if value < 1:
        return -1
    var k := 1
    while true:
        var p := k * k if power == 2 else k * k * k
        if p == value:
            return k
        if p > value:
            return -1
        k += 1
    return -1


## Step 3: the single shared step. `prefix` and `rule` are already validated.
## Returns {"ok": true, "value": int} or {"ok": false, "message": String}.
static func _apply_step(prefix: Array, rule: Dictionary) -> Dictionary:
    var count: int = prefix.size()
    var last: int = prefix[count - 1]
    var rule_id: String = rule["id"]
    var result := 0
    match rule_id:
        "add":
            result = last + int(rule["n"])
        "sub":
            result = last - int(rule["n"])
        "mul":
            result = last * int(rule["n"])
        "div":
            var divisor: int = rule["n"]
            if last % divisor != 0:
                return {"ok": false, "message": "Division is not exact."}
            result = last / divisor
        "square", "cube":
            var power := 2 if rule_id == "square" else 3
            var root := _exact_root(int(prefix[0]), power)
            if root < 1:
                return {"ok": false, "message": "First term is not a perfect %s." % rule_id}
            var base := root + count
            result = base * base if power == 2 else base * base * base
        "fibonacci":
            result = last + int(prefix[count - 2])
        "growing_add":
            result = last + int(rule["first"]) + (count - 1) * int(rule["delta"])
        "mul_add":
            result = last * int(rule["m"]) + int(rule["n"])
        "alt_add":
            result = last + int(rule["x"] if (count - 1) % 2 == 0 else rule["y"])
        _:
            return {"ok": false, "message": "Unknown rule id."}
    if absi(result) > MAX_ABS_VALUE:
        return {"ok": false, "message": "Result is outside +/-%d." % MAX_ABS_VALUE}
    return {"ok": true, "value": result}


static func compute_next_term(terms: Array, rule: Dictionary) -> Dictionary:
    var errors := _check_rule_structure(rule)
    if errors.is_empty():
        errors = _check_terms_shape(terms)
    if not errors.is_empty():
        return {"ok": false, "errors": errors}
    var step := _apply_step(terms, rule)
    if not step["ok"]:
        var failure: Array[Dictionary] = [_make_error(ERR_NEXT_TERM_INVALID, "terms", str(step["message"]))]
        return {"ok": false, "errors": failure}
    return {"ok": true, "value": step["value"]}


static func check_terms_follow_rule(terms: Array, rule: Dictionary) -> Array[Dictionary]:
    var errors := _check_rule_structure(rule)
    if errors.is_empty():
        errors = _check_terms_shape(terms)
    if not errors.is_empty():
        return errors
    var first_checked := 2 if rule["id"] == "fibonacci" else 1
    for i in range(first_checked, terms.size()):
        var step := _apply_step(terms.slice(0, i), rule)
        if not step["ok"] or int(step["value"]) != int(terms[i]):
            errors.append(_make_error(ERR_TERMS_BREAK_RULE, "terms[%d]" % i, "Term %d does not follow the rule." % i))
    return errors


# ---------------------------------------------------------------------------
# Part 3: validation (format_question, validate_puzzle, validate_bank).
# Every argument is read-only: nothing is modified, sorted, coerced or repaired.
# Errors are returned, never raised, asserted, printed or pushed.
# ---------------------------------------------------------------------------

const PUZZLE_KEYS: Array[String] = ["q", "terms", "a", "o", "hint", "hint_sw", "d", "rule"]

# Expected Variant type for each puzzle key. `terms` is handled separately.
const PUZZLE_KEY_TYPES := {
    "q": TYPE_STRING,
    "a": TYPE_INT,
    "o": TYPE_ARRAY,
    "hint": TYPE_STRING,
    "hint_sw": TYPE_STRING,
    "d": TYPE_INT,
    "rule": TYPE_DICTIONARY,
}


## Display text built from terms only, for example "3, 6, 12, 24, ?".
static func format_question(terms: Array) -> String:
    var parts: Array[String] = []
    for item in terms:
        parts.append(str(item))
    parts.append("?")
    return ", ".join(parts)


static func _make_puzzle_error(code: String, level: String, field: String, message: String) -> Dictionary:
    return {"code": code, "level": level, "index": -1, "field": field, "message": message}


## Collects every error found in one puzzle. [] means valid.
static func validate_puzzle(puzzle: Dictionary, level: String = "") -> Array[Dictionary]:
    var errors: Array[Dictionary] = []

    # 1. Keys and types.
    for key in PUZZLE_KEYS:
        if not puzzle.has(key):
            errors.append(_make_puzzle_error(ERR_MISSING_KEY, level, key, "Missing key '%s'." % key))
        elif key != "terms" and key != "hint" and key != "hint_sw" and typeof(puzzle[key]) != int(PUZZLE_KEY_TYPES[key]):
            errors.append(_make_puzzle_error(ERR_WRONG_TYPE, level, key, "Key '%s' has the wrong type." % key))
    for key in puzzle.keys():
        if typeof(key) != TYPE_STRING or not PUZZLE_KEYS.has(key):
            errors.append(_make_puzzle_error(ERR_UNKNOWN_KEY, level, str(key), "Unknown key '%s'." % str(key)))

    var has_terms := puzzle.has("terms")
    var terms_is_array := has_terms and typeof(puzzle["terms"]) == TYPE_ARRAY
    if has_terms and not terms_is_array:
        errors.append(_make_puzzle_error(ERR_MALFORMED_TERMS, level, "terms", "Terms must be an Array."))
    var terms_well_formed := false
    if terms_is_array:
        var shape_errors := _check_terms_shape(puzzle["terms"])
        terms_well_formed = shape_errors.is_empty()

    # 2. Math, only when terms is an Array and rule is a Dictionary.
    var rule_is_dict := puzzle.has("rule") and typeof(puzzle["rule"]) == TYPE_DICTIONARY
    if terms_is_array and rule_is_dict:
        var terms: Array = puzzle["terms"]
        var rule: Dictionary = puzzle["rule"]
        var follow_errors := check_terms_follow_rule(terms, rule)
        var structural := false
        for err in follow_errors:
            errors.append(_with_level(err, level))
            if err["code"] != ERR_TERMS_BREAK_RULE:
                structural = true
        if not structural:
            var next := compute_next_term(terms, rule)
            if next["ok"]:
                if puzzle.has("a") and typeof(puzzle["a"]) == TYPE_INT and int(next["value"]) != int(puzzle["a"]):
                    errors.append(_make_puzzle_error(ERR_ANSWER_MISMATCH, level, "a", "Answer %d does not match the computed next term %d." % [int(puzzle["a"]), int(next["value"])]))
            else:
                for err in next["errors"]:
                    errors.append(_with_level(err, level))

    # 3. Options.
    if puzzle.has("o") and typeof(puzzle["o"]) == TYPE_ARRAY:
        _check_options(puzzle, level, errors)

    # 4. Rating band.
    if level != "":
        if not RATING_BANDS.has(level):
            errors.append(_make_puzzle_error(ERR_UNKNOWN_LEVEL, level, "level", "Unknown level '%s'." % level))
        elif puzzle.has("d") and typeof(puzzle["d"]) == TYPE_INT:
            var band: Array = RATING_BANDS[level]
            var rating: int = puzzle["d"]
            if rating < int(band[0]) or rating > int(band[1]):
                errors.append(_make_puzzle_error(ERR_RATING_OUT_OF_BAND, level, "d", "Rating %d is outside [%d, %d]." % [rating, int(band[0]), int(band[1])]))

    # 5. Hints.
    # A hint that is not a non-empty string (not a String, empty, or whitespace only) is BAD_HINT only.
    for hint_key in ["hint", "hint_sw"]:
        if puzzle.has(hint_key):
            if typeof(puzzle[hint_key]) != TYPE_STRING:
                errors.append(_make_puzzle_error(ERR_BAD_HINT, level, hint_key, "Hint '%s' must be a non-empty string." % hint_key))
            else:
                var text: String = puzzle[hint_key]
                if text.strip_edges().is_empty():
                    errors.append(_make_puzzle_error(ERR_BAD_HINT, level, hint_key, "Hint '%s' is empty." % hint_key))

    # 6. Display text, compared as a string only.
    if terms_well_formed and puzzle.has("q") and typeof(puzzle["q"]) == TYPE_STRING:
        var expected := format_question(puzzle["terms"])
        var shown: String = puzzle["q"]
        if shown != expected:
            errors.append(_make_puzzle_error(ERR_Q_MISMATCH, level, "q", "Question text does not match the terms."))
    return errors


static func _with_level(err: Dictionary, level: String) -> Dictionary:
    var copy := err.duplicate(true)
    copy["level"] = level
    return copy


## Options must be four distinct ints that contain the answer exactly once.
static func _check_options(puzzle: Dictionary, level: String, errors: Array[Dictionary]) -> void:
    var options: Array = puzzle["o"]
    var all_int := true
    var seen: Dictionary = {}
    var has_duplicate := false
    for item in options:
        if typeof(item) != TYPE_INT:
            all_int = false
        elif seen.has(item):
            has_duplicate = true
        else:
            seen[item] = true
    if options.size() != 4 or not all_int or has_duplicate:
        errors.append(_make_puzzle_error(ERR_BAD_OPTIONS, level, "o", "Options must be four distinct integers."))
    # The answer must appear exactly once: an absent or a repeated answer is ANSWER_NOT_IN_OPTIONS.
    if puzzle.has("a") and typeof(puzzle["a"]) == TYPE_INT:
        var answer: int = puzzle["a"]
        var occurrences := 0
        for item in options:
            if typeof(item) == TYPE_INT and int(item) == answer:
                occurrences += 1
        if occurrences != 1:
            errors.append(_make_puzzle_error(ERR_ANSWER_NOT_IN_OPTIONS, level, "o", "Options do not contain the answer."))


## Collects every error in a bank. [] means valid.
static func validate_bank(bank: Dictionary = BANK, min_per_level: int = PUZZLES_PER_LEVEL) -> Array[Dictionary]:
    var errors: Array[Dictionary] = []
    for key in bank.keys():
        if typeof(key) != TYPE_STRING or not LEVELS.has(key):
            errors.append(_make_puzzle_error(ERR_BAD_BANK, "", "bank", "Unknown level key '%s'." % str(key)))
    for level in LEVELS:
        if not bank.has(level):
            errors.append(_make_puzzle_error(ERR_BAD_BANK, level, "bank", "Missing level '%s'." % level))
            continue
        if typeof(bank[level]) != TYPE_ARRAY:
            errors.append(_make_puzzle_error(ERR_WRONG_TYPE, level, "bank", "Level '%s' must be an Array." % level))
            continue
        var pool: Array = bank[level]
        if pool.size() < min_per_level:
            errors.append(_make_puzzle_error(ERR_TOO_FEW_PUZZLES, level, "bank", "Level '%s' has %d puzzles, needs %d." % [level, pool.size(), min_per_level]))
        for i in range(pool.size()):
            if typeof(pool[i]) != TYPE_DICTIONARY:
                var bad := _make_puzzle_error(ERR_WRONG_TYPE, level, "puzzle", "Puzzle must be a Dictionary.")
                bad["index"] = i
                errors.append(bad)
                continue
            var puzzle: Dictionary = pool[i]
            for err in validate_puzzle(puzzle, level):
                var copy := err.duplicate(true)
                copy["level"] = level
                copy["index"] = i
                errors.append(copy)
            if typeof(puzzle.get("terms")) != TYPE_ARRAY:
                continue
            for j in range(i):
                if typeof(pool[j]) == TYPE_DICTIONARY and typeof(pool[j].get("terms")) == TYPE_ARRAY and pool[j]["terms"] == puzzle["terms"]:
                    var dup := _make_puzzle_error(ERR_DUPLICATE_TERMS, level, "terms", "Same terms as puzzle %d." % j)
                    dup["index"] = i
                    errors.append(dup)
                    break
    return errors

# ---------------------------------------------------------------------------
# Part 3b: hint lint (warnings only, never validation errors).
# ---------------------------------------------------------------------------
# Hint lint warning codes. These are not validation errors, so they are not named ERR_*.
const WARN_HINT_CONTAINS_ANSWER := "HINT_CONTAINS_ANSWER"
const WARN_HINT_MISSING_PARAM := "HINT_MISSING_PARAM"
# Rule parameters a reader needs to see in a hint, in the order they are checked.
const HINT_PARAM_NAMES: Array[String] = ["n", "first", "delta", "m", "x", "y"]

## True when `text` contains `value` as a standalone number.
## A standalone number is a maximal run of ASCII digits, so 48 matches "make 48" and "48."
## but not "148" or "480". Leading zeros are ignored ("048" is 48).
## Sign: a run is negative only when it is directly preceded by "-" and that "-" is not
## preceded by a digit or letter. So -5 matches "-5" and "is -5", a positive 5 does not
## match "-5", and "10-5" or "3-5" read as 5 with no sign. Negative zero counts as zero.
static func _text_has_number(text: String, value: int) -> bool:
    var target := str(absi(value))
    var want_negative := value < 0
    var length := text.length()
    var i := 0
    while i < length:
        var c := text.unicode_at(i)
        if c < 48 or c > 57:
            i += 1
            continue
        var start := i
        while i < length and text.unicode_at(i) >= 48 and text.unicode_at(i) <= 57:
            i += 1
        var digits := text.substr(start, i - start).lstrip("0")
        if digits == "":
            digits = "0"
        var negative := false
        if start >= 1 and text.unicode_at(start - 1) == 45:
            if start == 1:
                negative = true
            else:
                var before := text.unicode_at(start - 2)
                var is_digit := before >= 48 and before <= 57
                var is_letter := (before >= 65 and before <= 90) or (before >= 97 and before <= 122)
                negative = not is_digit and not is_letter
        if digits == "0":
            negative = false
        if digits == target and negative == want_negative:
            return true
    return false

## Hint warnings for one puzzle (codes HINT_*). [] means no warnings.
## Tolerant and read-only: checks it cannot do (missing or wrong-typed `a`, `rule`, parameters
## or hint) are skipped, and a hint that is not a String, is empty or is whitespace only is
## left to validate_puzzle (BAD_HINT). The stored hint is never trimmed or rewritten.
static func lint_hints(puzzle: Dictionary) -> Array[Dictionary]:
    var warnings: Array[Dictionary] = []
    var answer: Variant = puzzle.get("a")
    var rule: Variant = puzzle.get("rule")
    for field in ["hint", "hint_sw"]:
        var text: Variant = puzzle.get(field)
        if typeof(text) != TYPE_STRING or (text as String).strip_edges().is_empty():
            continue
        if typeof(answer) == TYPE_INT and _text_has_number(text, answer):
            warnings.append(_make_puzzle_error(WARN_HINT_CONTAINS_ANSWER, "", field, "The %s contains the answer %d." % [field, answer]))
        if typeof(rule) != TYPE_DICTIONARY:
            continue
        for param in HINT_PARAM_NAMES:
            var value: Variant = rule.get(param)
            if typeof(value) == TYPE_INT and not _text_has_number(text, value):
                warnings.append(_make_puzzle_error(WARN_HINT_MISSING_PARAM, "", field, "The %s does not show the rule parameter %s = %d." % [field, param, value]))
    return warnings

# ---------------------------------------------------------------------------
# Part 3c: difficulty-rating rubric (design.md, "Difficulty-rating rubric").
# d = tier_base + modifiers. These constants are FROZEN after task 6.5 and may
# change only under "Rubric change control" in design.md.
# rule.n, rule.m, rule.x, rule.y, rule.first and rule.delta are rule parameters,
# never term counts. terms.size() is used only by the Length modifier.
# ---------------------------------------------------------------------------
const RUBRIC_TIER_BEGINNER := 1  # add or sub with a small step and small terms
const RUBRIC_TIER_EASY := 5  # larger add or sub, small mul or div
const RUBRIC_TIER_INTERMEDIATE := 9  # larger mul or div, square, fibonacci
const RUBRIC_TIER_ADVANCED := 13  # cube, small mul_add, small alt_add
const RUBRIC_TIER_EXPERT := 17  # larger mul_add, larger alt_add, growing_add
const RUBRIC_ADD_SUB_MAX_STEP := 10  # add or sub: rule.n at most this for the Beginner tier
const RUBRIC_ADD_SUB_MAX_TERM := 500  # add or sub: max_term at most this for the Beginner tier
const RUBRIC_MUL_DIV_SPLIT := 4  # mul or div: rule.n at least this is Intermediate
const RUBRIC_MUL_ADD_ADVANCED_M := 2  # mul_add: Advanced needs rule.m equal to this
const RUBRIC_MUL_ADD_ADVANCED_MAX_N := 9  # mul_add: Advanced needs rule.n at most this
const RUBRIC_ALT_ADD_ADVANCED_MAX := 9  # alt_add: Advanced needs rule.x and rule.y at most this
const RUBRIC_SIZE_MIN_TERM := 100  # Size modifier: max_term at least this
const RUBRIC_PARAM_MIN := 6  # Parameter modifier: max_param at least this
const RUBRIC_LENGTH_TERMS := 4  # Length modifier: terms.size() exactly this


## Rubric rating d for terms and rule, or -1 when it cannot be rated.
## -1 is returned for malformed terms and for an unknown rule id. It is also returned
## when a known rule has missing, extra, non-integer or out-of-range parameters, because
## the rubric reads those parameters. It does not check that terms follow the rule.
## Read-only: nothing is modified, and the same input always gives the same result.
static func rubric_rating(terms: Array, rule: Dictionary) -> int:
    if not _check_terms_shape(terms).is_empty():
        return -1
    if not _check_rule_structure(rule).is_empty():
        return -1
    var rule_id: String = rule["id"]
    var max_term := 0
    for item in terms:
        max_term = maxi(max_term, absi(int(item)))
    var max_param := 0
    var spec: Dictionary = RULES[rule_id]
    for param in spec.keys():
        max_param = maxi(max_param, int(rule[param]))
    var rating := _rubric_tier_base(rule_id, rule, max_term)
    if max_term >= RUBRIC_SIZE_MIN_TERM:
        rating += 1
    if max_param >= RUBRIC_PARAM_MIN:
        rating += 1
    if terms.size() == RUBRIC_LENGTH_TERMS:
        rating += 1
    return rating


## Tier base for a validated rule. `rule` has every parameter of `rule_id` as an int.
static func _rubric_tier_base(rule_id: String, rule: Dictionary, max_term: int) -> int:
    match rule_id:
        "add", "sub":
            if int(rule["n"]) <= RUBRIC_ADD_SUB_MAX_STEP and max_term <= RUBRIC_ADD_SUB_MAX_TERM:
                return RUBRIC_TIER_BEGINNER
            return RUBRIC_TIER_EASY
        "mul", "div":
            if int(rule["n"]) >= RUBRIC_MUL_DIV_SPLIT:
                return RUBRIC_TIER_INTERMEDIATE
            return RUBRIC_TIER_EASY
        "square", "fibonacci":
            return RUBRIC_TIER_INTERMEDIATE
        "cube":
            return RUBRIC_TIER_ADVANCED
        "mul_add":
            if int(rule["m"]) == RUBRIC_MUL_ADD_ADVANCED_M and int(rule["n"]) <= RUBRIC_MUL_ADD_ADVANCED_MAX_N:
                return RUBRIC_TIER_ADVANCED
            return RUBRIC_TIER_EXPERT
        "alt_add":
            if int(rule["x"]) <= RUBRIC_ALT_ADD_ADVANCED_MAX and int(rule["y"]) <= RUBRIC_ALT_ADD_ADVANCED_MAX:
                return RUBRIC_TIER_ADVANCED
            return RUBRIC_TIER_EXPERT
    return RUBRIC_TIER_EXPERT  # growing_add, any parameters
