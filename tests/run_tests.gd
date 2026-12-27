extends SceneTree
## Test runner for AfriMind.
## Run: godot --path . --headless --script res://tests/run_tests.gd
## Release mode (review-record checks): append `-- --release`.
## Calibration mode (bank and round calibration report): append `-- --calibrate`.

const PuzzleBank = preload("res://scripts/puzzle_bank.gd")
const RoundBuilder = preload("res://scripts/round_builder.gd")

const TEST_SEED: int = 20261216
const ITERATIONS: int = 100

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var release_mode: bool = false
var calibrate_mode: bool = false
var passed: int = 0
var failed: int = 0
var skipped: int = 0


func _init() -> void:
    release_mode = "--release" in OS.get_cmdline_user_args()
    calibrate_mode = "--calibrate" in OS.get_cmdline_user_args()
    rng.seed = TEST_SEED
    if calibrate_mode:
        _run_calibration()
    else:
        print("AfriMind tests. seed=%d iterations=%d release=%s" % [TEST_SEED, ITERATIONS, str(release_mode)])
        _run_all_tests()
        _run_release_checks()
        _run_review_integrity_checks()
    print("Summary: passed %d, failed %d, skipped %d" % [passed, failed, skipped])
    quit(1 if failed > 0 else 0)


func check(test_name: String, condition: bool, detail: String = "") -> void:
    if condition:
        passed += 1
        print("PASS %s" % test_name)
    else:
        failed += 1
        if detail.is_empty():
            print("FAIL %s" % test_name)
        else:
            print("FAIL %s: %s" % [test_name, detail])


func skip(test_name: String, reason: String) -> void:
    skipped += 1
    print("SKIP %s: %s" % [test_name, reason])


## Formats one validation error or warning as `<level>[<index>] <field> <code>: <message>`.
func format_issue(issue: Dictionary) -> String:
    return "%s[%s] %s %s: %s" % [
        str(issue.get("level", "")),
        str(issue.get("index", -1)),
        str(issue.get("field", "")),
        str(issue.get("code", "")),
        str(issue.get("message", "")),
    ]


func print_issues(issues: Array) -> void:
    for issue in issues:
        if issue is Dictionary:
            print(format_issue(issue))
        else:
            print(str(issue))


func _run_all_tests() -> void:
    # Self-check: the runner works and the scripts under test load.
    check("runner loads PuzzleBank and RoundBuilder", PuzzleBank != null and RoundBuilder != null)
    # --- Later tasks (5.2 to 5.17) register their test functions below. ---
    test_property_1_round_composition()
    test_property_2_round_ordering()
    test_property_3_validator()
    test_property_4_duplicate_terms()
    test_property_5_scoring()
    test_property_6_hint_language()
    test_property_7_round_state_reset()
    test_property_8_result_message()
    test_property_10_rule_independence()
    test_property_11_read_only()
    test_property_12_lint_validation_separation()
    test_validator_cases()
    test_whitespace_hint_handling()
    test_property_13_rubric_bounds()
    test_property_14_rubric_monotonicity()
    test_property_15_displayed_terms()
    test_rubric_examples()
    test_rubric_v2_boundaries()
    test_rubric_reads_only_terms_and_rule()
    test_v2_too_few_terms()
    test_v2_near_duplicates()
    test_v2_shipped_bank_rubric()
    test_localization_parity_examples()
    test_property_9_missing_key_fallback()
    test_v2_validator_fixes()
    test_v2_hint_lint_policy()
    test_v2_option_quality()
    test_v2_shipped_bank_calibration()
    test_release_checks()
    test_review_integrity()
    # --- End of test registration list. ---


## Reads TOTAL_QUESTIONS from main.gd's constant map. main.gd is not instantiated.
func _total_questions() -> int:
    var main_script: GDScript = load("res://scripts/main.gd")
    var constants: Dictionary = main_script.get_script_constant_map()
    return int(constants.get("TOTAL_QUESTIONS", -1))


## Returns "" when `round_puzzles` satisfies Property 1 for `pool`, else the first problem found.
func _round_composition_error(round_puzzles: Array, pool: Array, count: int) -> String:
    if round_puzzles.size() != count:
        return "round has %d puzzles, expected %d" % [round_puzzles.size(), count]
    var seen_terms: Dictionary = {}
    for puzzle in round_puzzles:
        if not puzzle is Dictionary:
            return "round entry is not a Dictionary"
        var key: String = var_to_str(puzzle.get("terms"))
        if seen_terms.has(key):
            return "duplicate terms %s" % key
        seen_terms[key] = true
        var in_pool: bool = false
        for candidate in pool:
            if candidate == puzzle:
                in_pool = true
                break
        if not in_pool:
            return "puzzle with terms %s is not in the pool" % key
    return ""


## Builds a synthetic pool: 15 puzzles, distinct terms, deliberate ties in d.
func _make_synthetic_pool(level_index: int) -> Array:
    var pool: Array = []
    for i in range(PuzzleBank.PUZZLES_PER_LEVEL):
        var start: int = level_index * 100 + i * 7
        var terms: Array = [start, start + 2, start + 4, start + 6]
        pool.append({
            "q": "%d, %d, %d, %d, ?" % [terms[0], terms[1], terms[2], terms[3]],
            "terms": terms,
            "a": start + 8,
            "o": [start + 5, start + 6, start + 8, start + 10],
            "hint": "Add 2 each time.",
            "hint_sw": "Ongeza 2 kila mara.",
            "d": 1 + (i / 3) + level_index * 4,
            "rule": {"id": "add", "n": 2},
        })
    return pool


## Property 1: Round composition. Validates: Requirements 2.2, 2.4, 2.6, 5.6.
func test_property_1_round_composition() -> void:
    var total: int = _total_questions()
    if total < 1:
        check("Property 1 reads TOTAL_QUESTIONS from main.gd", false, "constant not found")
        return
    # Part A: the real bank. Skipped until the bank has enough puzzles (task 6).
    for level in PuzzleBank.LEVELS:
        var available: int = PuzzleBank.count_puzzles(level)
        var label_real: String = "Property 1 real bank %s" % level
        if available < total:
            skip(label_real, "bank has %d puzzles, needs TOTAL_QUESTIONS (task 6)" % available)
            continue
        var pool_real: Array = PuzzleBank.get_puzzles(level)
        var problem_real: String = ""
        for iteration in range(ITERATIONS):
            var seed_real: int = rng.randi()
            var rng_real: RandomNumberGenerator = RandomNumberGenerator.new()
            rng_real.seed = seed_real
            var round_real: Array = RoundBuilder.build_round(level, total, rng_real)
            var error_real: String = _round_composition_error(round_real, pool_real, total)
            if not error_real.is_empty():
                problem_real = "seed %d: %s" % [seed_real, error_real]
                break
        check(label_real, problem_real.is_empty(), problem_real)
    # Part B: the shared selection logic on synthetic pools.
    for level_index in range(PuzzleBank.LEVELS.size()):
        var level: String = PuzzleBank.LEVELS[level_index]
        var pool: Array = _make_synthetic_pool(level_index)
        var before: String = var_to_str(pool)
        var problem: String = ""
        for iteration in range(ITERATIONS):
            var seed_value: int = rng.randi()
            var iteration_rng: RandomNumberGenerator = RandomNumberGenerator.new()
            iteration_rng.seed = seed_value
            var round_puzzles: Array = RoundBuilder.select_round(pool, total, iteration_rng)
            var error: String = _round_composition_error(round_puzzles, pool, total)
            if error.is_empty() and var_to_str(pool) != before:
                error = "pool was modified"
            if error.is_empty():
                var small_rng: RandomNumberGenerator = RandomNumberGenerator.new()
                small_rng.seed = seed_value
                var small: Array = RoundBuilder.select_round(pool.slice(0, total - 1), total, small_rng)
                if not small.is_empty():
                    error = "pool smaller than TOTAL_QUESTIONS gave %d puzzles" % small.size()
            if not error.is_empty():
                problem = "seed %d: %s" % [seed_value, error]
                break
        check("Property 1 synthetic pool %s" % level, problem.is_empty(), problem)


## Returns "" when the `d` values of `round`, read in the order given, never decrease.
## Otherwise returns the first violation. Does not sort or copy the round.
func _non_decreasing_d_error(round: Array) -> String:
    var previous: int = 0
    for position in range(round.size()):
        var entry: Variant = round[position]
        if not entry is Dictionary or typeof(entry.get("d")) != TYPE_INT:
            return "entry %d has no integer d" % position
        var current: int = entry["d"]
        if position > 0 and current < previous:
            return "d falls from %d to %d at position %d" % [previous, current, position]
        previous = current
    return ""


## Replays select_round's shuffle with an identical seeded rng (Fisher-Yates using only
## rng.randi_range, as production does) and returns the first `count` shuffled puzzles.
func _replay_shuffled_prefix(pool: Array, count: int, seed_value: int) -> Array:
    var replay_rng: RandomNumberGenerator = RandomNumberGenerator.new()
    replay_rng.seed = seed_value
    var shuffled: Array = pool.duplicate(true)
    var i: int = shuffled.size() - 1
    while i > 0:
        var j: int = replay_rng.randi_range(0, i)
        var swap: Variant = shuffled[i]
        shuffled[i] = shuffled[j]
        shuffled[j] = swap
        i -= 1
    return shuffled.slice(0, count)


## Expected order for a shuffled prefix: ascending d, equal d in shuffled order.
## Built by repeated selection (no sort call) as a list of terms keys.
func _expected_terms_order(prefix: Array) -> Array:
    var remaining: Array = prefix.duplicate()
    var expected: Array = []
    while not remaining.is_empty():
        var best: int = 0
        for k in range(1, remaining.size()):
            if int(remaining[k]["d"]) < int(remaining[best]["d"]):
                best = k
        expected.append(var_to_str(remaining[best]["terms"]))
        remaining.remove_at(best)
    return expected


## Property 2: Round ordering. Validates: Requirements 2.3.
func test_property_2_round_ordering() -> void:
    var total: int = _total_questions()
    if total < 1:
        check("Property 2 reads TOTAL_QUESTIONS from main.gd", false, "constant not found")
        return
    # Part A: the real bank. Skipped until the bank has enough puzzles (task 6).
    for level in PuzzleBank.LEVELS:
        var available: int = PuzzleBank.count_puzzles(level)
        var label_real: String = "Property 2 real bank %s" % level
        if available < total:
            skip(label_real, "bank has %d puzzles, needs TOTAL_QUESTIONS (task 6)" % available)
            continue
        var problem_real: String = ""
        for iteration in range(ITERATIONS):
            var seed_real: int = rng.randi()
            var rng_real: RandomNumberGenerator = RandomNumberGenerator.new()
            rng_real.seed = seed_real
            var round_real: Array = RoundBuilder.build_round(level, total, rng_real)
            var error_real: String = ""
            if round_real.size() != total:
                error_real = "round has %d puzzles, expected %d" % [round_real.size(), total]
            else:
                error_real = _non_decreasing_d_error(round_real)
            if not error_real.is_empty():
                problem_real = "seed %d: %s" % [seed_real, error_real]
                break
        check(label_real, problem_real.is_empty(), problem_real)
    # Part B: the shared selection logic on synthetic pools with ties in d.
    # Stability is checked by an independent replay of the shuffle with an identical seed.
    for level_index in range(PuzzleBank.LEVELS.size()):
        var level: String = PuzzleBank.LEVELS[level_index]
        var pool: Array = _make_synthetic_pool(level_index)
        var problem: String = ""
        var unordered_before_sort: int = 0
        var rounds_with_ties: int = 0
        for iteration in range(ITERATIONS):
            var seed_value: int = rng.randi()
            var iteration_rng: RandomNumberGenerator = RandomNumberGenerator.new()
            iteration_rng.seed = seed_value
            var round_puzzles: Array = RoundBuilder.select_round(pool, total, iteration_rng)
            var error: String = ""
            if round_puzzles.size() != total:
                error = "round has %d puzzles, expected %d" % [round_puzzles.size(), total]
            else:
                error = _non_decreasing_d_error(round_puzzles)
            if error.is_empty():
                var prefix: Array = _replay_shuffled_prefix(pool, total, seed_value)
                var expected: Array = _expected_terms_order(prefix)
                for position in range(total):
                    if var_to_str(round_puzzles[position]["terms"]) != expected[position]:
                        error = "tie order differs from shuffled order at position %d" % position
                        break
                if not _non_decreasing_d_error(prefix).is_empty():
                    unordered_before_sort += 1
                for position in range(1, total):
                    if int(round_puzzles[position]["d"]) == int(round_puzzles[position - 1]["d"]):
                        rounds_with_ties += 1
                        break
            if not error.is_empty():
                problem = "seed %d: %s" % [seed_value, error]
                break
        check("Property 2 synthetic pool %s" % level, problem.is_empty(), problem)
        check(
            "Property 2 synthetic pool %s is not vacuous (sort had work, ties present)" % level,
            unordered_before_sort > 0 and rounds_with_ties > 0,
            "rounds unordered before sort: %d, rounds with ties: %d" % [unordered_before_sort, rounds_with_ties],
        )


const P3_RULE_IDS: Array[String] = [
    "add", "sub", "mul", "div", "square", "cube", "fibonacci", "growing_add", "mul_add", "alt_add",
]

# Test-local reference tables. They are independent copies of the spec, compared with the
# production constants in two checks below.
const P3_PARAM_MINIMUMS := {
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

const P3_BANDS := {
    "beginner": [1, 4],
    "easy": [5, 8],
    "intermediate": [9, 12],
    "advanced": [13, 16],
    "expert": [17, 20],
}

const P3_KEYS: Array[String] = ["q", "terms", "a", "o", "hint", "hint_sw", "d", "rule"]

const P3_FAMILIES: Array[String] = [
    "missing key",
    "unknown key",
    "wrong type",
    "terms not an Array",
    "terms malformed",
    "options shape",
    "answer in options",
    "rating band",
    "level argument",
    "hints",
    "q text",
    "answer mismatch",
]

const P3_HINTS_EN: Array[String] = ["Add the same number each time.", "Look at how the gaps change.", "Each number follows the one before it."]
const P3_HINTS_SW: Array[String] = ["Ongeza namba ileile kila mara.", "Angalia jinsi tofauti zinavyobadilika.", "Kila namba hufuata iliyotangulia."]


## Reference step for the ten rules, written for this test. Does not call production code.
@warning_ignore("integer_division")
func _p3_ref_next(rule_id: String, params: Dictionary, terms: Array) -> int:
    var count: int = terms.size()
    var last: int = terms[count - 1]
    match rule_id:
        "add":
            return last + int(params["n"])
        "sub":
            return last - int(params["n"])
        "mul":
            return last * int(params["n"])
        "div":
            return last / int(params["n"])
        "square":
            var root_square: int = roundi(sqrt(float(terms[0])))
            return (root_square + count) * (root_square + count)
        "cube":
            var root_cube: int = roundi(pow(float(terms[0]), 1.0 / 3.0))
            return (root_cube + count) * (root_cube + count) * (root_cube + count)
        "fibonacci":
            return last + int(terms[count - 2])
        "growing_add":
            return last + int(params["first"]) + (count - 1) * int(params["delta"])
        "mul_add":
            return last * int(params["m"]) + int(params["n"])
        "alt_add":
            if (count - 1) % 2 == 0:
                return last + int(params["x"])
            return last + int(params["y"])
    return 0


func _p3_pick_param(minimum: int, gen: RandomNumberGenerator) -> int:
    match gen.randi_range(0, 3):
        0:
            return minimum
        1:
            return PuzzleBank.MAX_PARAM
        2:
            return gen.randi_range(minimum, PuzzleBank.MAX_PARAM)
    return gen.randi_range(minimum, 12)


## Fewest displayed terms of a valid puzzle for a rule id (v2, requirement 3.17): 5 for alt_add, growing_add and mul_add, else MIN_TERMS.
func _min_displayed_terms(rule_id: String) -> int:
    return 5 if rule_id == "alt_add" or rule_id == "growing_add" or rule_id == "mul_add" else PuzzleBank.MIN_TERMS


## Builds {"rule", "terms", "a"} or {} when a value would leave +/-MAX_ABS_VALUE.
func _p3_try_build(rule_id: String, gen: RandomNumberGenerator, force_min: bool) -> Dictionary:
    var minimums: Dictionary = P3_PARAM_MINIMUMS[rule_id]
    var rule: Dictionary = {"id": rule_id}
    for param_name in minimums.keys():
        var minimum: int = minimums[param_name]
        rule[param_name] = minimum if force_min else _p3_pick_param(minimum, gen)
    var count: int = gen.randi_range(_min_displayed_terms(rule_id), PuzzleBank.MAX_TERMS)
    var terms: Array = []
    match rule_id:
        "square":
            var root_square: int = gen.randi_range(1, 6)
            terms.append(root_square * root_square)
        "cube":
            var root_cube: int = gen.randi_range(1, 6)
            terms.append(root_cube * root_cube * root_cube)
        "fibonacci":
            terms.append(gen.randi_range(1, 9))
            terms.append(gen.randi_range(1, 9))
        "div":
            var start: int = gen.randi_range(1, 5)
            for step in range(count):
                start *= int(rule["n"])
                if start > PuzzleBank.MAX_ABS_VALUE:
                    return {}
            terms.append(start)
        _:
            terms.append(gen.randi_range(1, 20))
    while terms.size() < count:
        terms.append(_p3_ref_next(rule_id, rule, terms))
        if absi(int(terms.back())) > PuzzleBank.MAX_ABS_VALUE:
            return {}
    var answer: int = _p3_ref_next(rule_id, rule, terms)
    if absi(answer) > PuzzleBank.MAX_ABS_VALUE:
        return {}
    return {"rule": rule, "terms": terms, "a": answer}


## Builds a valid puzzle for `rule_id` with `d` inside the band of `level`.
func _p3_make_puzzle(rule_id: String, level: String, gen: RandomNumberGenerator) -> Dictionary:
    var built: Dictionary = {}
    for attempt in range(40):
        built = _p3_try_build(rule_id, gen, false)
        if not built.is_empty():
            break
    if built.is_empty():
        built = _p3_try_build(rule_id, gen, true)
    var terms: Array = built["terms"]
    var answer: int = built["a"]
    var parts: PackedStringArray = PackedStringArray()
    for item in terms:
        parts.append(str(item))
    parts.append("?")
    var options: Array = [answer]
    while options.size() < 4:
        var candidate: int = answer + gen.randi_range(-10, 10)
        if candidate != answer and not options.has(candidate):
            options.append(candidate)
    var i: int = options.size() - 1
    while i > 0:
        var j: int = gen.randi_range(0, i)
        var swap: int = options[i]
        options[i] = options[j]
        options[j] = swap
        i -= 1
    var band: Array = P3_BANDS[level]
    var rating: int = gen.randi_range(int(band[0]), int(band[1]))
    return {
        "q": ", ".join(parts),
        "terms": terms,
        "a": answer,
        "o": options,
        "hint": P3_HINTS_EN[gen.randi_range(0, P3_HINTS_EN.size() - 1)],
        "hint_sw": P3_HINTS_SW[gen.randi_range(0, P3_HINTS_SW.size() - 1)],
        "d": rating,
        "rule": built["rule"],
    }


## Sorted list of the distinct error codes in `issues`.
func _p3_codes(issues: Array) -> Array:
    var codes: Array = []
    for issue in issues:
        var code: String = str(issue.get("code", ""))
        if not codes.has(code):
            codes.append(code)
    codes.sort()
    return codes


func _p3_format_issues(issues: Array) -> String:
    var lines: PackedStringArray = PackedStringArray()
    for issue in issues:
        lines.append(format_issue(issue))
    return "; ".join(lines)


## Calls validate_puzzle twice. Records modification of the puzzle or differing results in `stats`.
func _p3_validate(puzzle: Dictionary, level: String, stats: Dictionary) -> Array:
    var before: String = var_to_str(puzzle)
    var first: Array = PuzzleBank.validate_puzzle(puzzle, level)
    var second: Array = PuzzleBank.validate_puzzle(puzzle, level)
    stats["calls"] = int(stats["calls"]) + 1
    if str(stats["problem"]).is_empty():
        if var_to_str(puzzle) != before:
            stats["problem"] = "validate_puzzle modified the puzzle (level '%s')" % level
        elif var_to_str(first) != var_to_str(second):
            stats["problem"] = "two calls gave different results (level '%s')" % level
    return first


func _p3_case(family: String, case_name: String, puzzle: Dictionary, expected: Array, field: String, level: String) -> Dictionary:
    return {"family": family, "name": case_name, "puzzle": puzzle, "expected": expected, "field": field, "level": level}


## Returns "" when the validator reports exactly the expected code set (and field, when given).
func _p3_case_problem(case: Dictionary, stats: Dictionary) -> String:
    var level: String = case["level"]
    var issues: Array = _p3_validate(case["puzzle"], level, stats)
    var codes: Array = _p3_codes(issues)
    var expected: Array = case["expected"].duplicate()
    expected.sort()
    if codes != expected:
        return "%s: expected %s, got %s [%s]" % [case["name"], str(expected), str(codes), _p3_format_issues(issues)]
    var field: String = case["field"]
    if not field.is_empty():
        for issue in issues:
            if str(issue.get("field", "")) != field:
                return "%s: expected field '%s', got [%s]" % [case["name"], field, _p3_format_issues(issues)]
    return ""


## Every single mutation of `original`, each on its own deep copy, with the expected code set.
func _p3_mutations(original: Dictionary, level: String, gen: RandomNumberGenerator) -> Array:
    var cases: Array = []
    var band: Array = P3_BANDS[level]
    var band_min: int = band[0]
    var band_max: int = band[1]
    var answer: int = original["a"]
    var base_options: Array = original["o"]
    var base_terms: Array = original["terms"]
    var other_indexes: Array = []
    var answer_index: int = -1
    for index in range(base_options.size()):
        if int(base_options[index]) == answer:
            answer_index = index
        else:
            other_indexes.append(index)
    var first_other: int = other_indexes[gen.randi_range(0, other_indexes.size() - 1)]
    var second_other: int = other_indexes[(other_indexes.find(first_other) + 1 + gen.randi_range(0, 1)) % other_indexes.size()]
    var fresh_option: int = answer + 11  # distractors lie within +/-10 of the answer

    # Missing key.
    for key in P3_KEYS:
        var missing: Dictionary = original.duplicate(true)
        missing.erase(key)
        cases.append(_p3_case("missing key", "remove " + key, missing, ["MISSING_KEY"], key, level))

    # Unknown key.
    var unknown_keys: Array = ["extra", "Q", 7]
    for unknown_key in unknown_keys:
        var with_extra: Dictionary = original.duplicate(true)
        with_extra[unknown_key] = 1
        cases.append(_p3_case("unknown key", "add key %s" % str(unknown_key), with_extra, ["UNKNOWN_KEY"], str(unknown_key), level))

    # Wrong type for q, a, o, d and rule. (Hints are a separate decision: BAD_HINT only.)
    var wrong_types: Array = [
        ["q", 5, "int"], ["q", null, "null"],
        ["a", 3.0, "float"], ["a", true, "bool"], ["a", "5", "string"],
        ["o", "1, 2, 3, 4", "string"], ["o", 4, "int"],
        ["d", 2.5, "float"], ["d", true, "bool"], ["d", "3", "string"],
        ["rule", [], "array"], ["rule", "add", "string"], ["rule", null, "null"],
    ]
    for entry in wrong_types:
        var typed: Dictionary = original.duplicate(true)
        typed[entry[0]] = entry[1]
        cases.append(_p3_case("wrong type", "%s as %s" % [entry[0], entry[2]], typed, ["WRONG_TYPE"], str(entry[0]), level))

    # terms that is not an Array: MALFORMED_TERMS only, no WRONG_TYPE.
    var not_arrays: Array = [["1, 2, 3, 4", "String"], [4, "int"], [null, "null"], [{"a": 1}, "Dictionary"], [PackedInt32Array(base_terms), "PackedInt32Array"]]
    for entry in not_arrays:
        var not_array: Dictionary = original.duplicate(true)
        not_array["terms"] = entry[0]
        cases.append(_p3_case("terms not an Array", "terms as %s" % entry[1], not_array, ["MALFORMED_TERMS"], "terms", level))

    # terms that is an Array but malformed.
    var malformed: Array = []
    malformed.append(["3 items", base_terms.slice(0, 3)])
    malformed.append(["0 items", []])
    var nine: Array = base_terms.duplicate()
    while nine.size() < 9:
        nine.append(1)
    malformed.append(["9 items", nine])
    var bad_items: Array = ["7", 1.5, true, null, 1000001, -1000001]
    for bad_item in bad_items:
        var bad_terms: Array = base_terms.duplicate()
        bad_terms[gen.randi_range(0, bad_terms.size() - 1)] = bad_item
        malformed.append(["item %s" % var_to_str(bad_item), bad_terms])
    for entry in malformed:
        var malformed_puzzle: Dictionary = original.duplicate(true)
        malformed_puzzle["terms"] = entry[1]
        cases.append(_p3_case("terms malformed", entry[0], malformed_puzzle, ["MALFORMED_TERMS"], "", level))

    # Options shape (answer stays in o exactly once).
    var duplicated: Dictionary = original.duplicate(true)
    var duplicated_options: Array = duplicated["o"]
    duplicated_options[first_other] = duplicated_options[second_other]
    cases.append(_p3_case("options shape", "duplicate a non-answer option", duplicated, ["BAD_OPTIONS"], "o", level))
    var three: Dictionary = original.duplicate(true)
    var three_options: Array = three["o"]
    three_options.remove_at(first_other)
    cases.append(_p3_case("options shape", "3 options", three, ["BAD_OPTIONS"], "o", level))
    var five: Dictionary = original.duplicate(true)
    var five_options: Array = five["o"]
    five_options.append(fresh_option)
    cases.append(_p3_case("options shape", "5 options", five, ["BAD_OPTIONS"], "o", level))
    var non_int_items: Array = [1.5, "x", true, null]
    for item in non_int_items:
        var non_int: Dictionary = original.duplicate(true)
        var non_int_options: Array = non_int["o"]
        non_int_options[first_other] = item
        cases.append(_p3_case("options shape", "non-int option %s" % var_to_str(item), non_int, ["BAD_OPTIONS"], "o", level))

    # Answer in options.
    var removed: Dictionary = original.duplicate(true)
    var removed_options: Array = removed["o"]
    removed_options[answer_index] = fresh_option
    cases.append(_p3_case("answer in options", "answer removed from o", removed, ["ANSWER_NOT_IN_OPTIONS"], "o", level))
    var repeated: Dictionary = original.duplicate(true)
    var repeated_options: Array = repeated["o"]
    repeated_options[first_other] = answer
    cases.append(_p3_case("answer in options", "answer repeated in o", repeated, ["ANSWER_NOT_IN_OPTIONS", "BAD_OPTIONS"], "o", level))
    var emptied: Dictionary = original.duplicate(true)
    emptied["o"] = []
    cases.append(_p3_case("answer in options", "o empty", emptied, ["ANSWER_NOT_IN_OPTIONS", "BAD_OPTIONS"], "o", level))

    # Rating band: out of band is rejected, the exact edges and inside are valid.
    var out_of_band: Array = [band_min - 1, band_max + 1, 0, -3, 21, 99]
    for rating in out_of_band:
        var rated: Dictionary = original.duplicate(true)
        rated["d"] = rating
        cases.append(_p3_case("rating band", "d=%d outside %s" % [rating, level], rated, ["RATING_OUT_OF_BAND"], "d", level))
    var in_band: Array = [band_min, band_max, gen.randi_range(band_min, band_max)]
    for rating in in_band:
        var inside: Dictionary = original.duplicate(true)
        inside["d"] = rating
        cases.append(_p3_case("rating band", "d=%d inside %s is valid" % [rating, level], inside, [], "", level))

    # Level argument.
    var bogus: Dictionary = original.duplicate(true)
    cases.append(_p3_case("level argument", "unknown level 'bogus'", bogus, ["UNKNOWN_LEVEL"], "level", "bogus"))
    var wrong_case: Dictionary = original.duplicate(true)
    cases.append(_p3_case("level argument", "unknown level 'Beginner'", wrong_case, ["UNKNOWN_LEVEL"], "level", "Beginner"))
    var any_level: Dictionary = original.duplicate(true)
    any_level["d"] = 99
    cases.append(_p3_case("level argument", "level '' skips the band check (d=99)", any_level, [], "", ""))
    var no_level: Dictionary = original.duplicate(true)
    cases.append(_p3_case("level argument", "valid puzzle with level ''", no_level, [], "", ""))

    # Hints: empty, whitespace only and non-string are BAD_HINT only.
    var bad_hints: Array = ["", "   ", "\t\n ", 5, null, ["x"], 1.5, true]
    for hint_key in ["hint", "hint_sw"]:
        for bad_hint in bad_hints:
            var hinted: Dictionary = original.duplicate(true)
            hinted[hint_key] = bad_hint
            cases.append(_p3_case("hints", "%s = %s" % [hint_key, var_to_str(bad_hint)], hinted, ["BAD_HINT"], hint_key, level))

    # q text, with valid terms.
    var swapped_terms: Array = base_terms.duplicate()
    var swap_done: bool = false
    for first_index in range(swapped_terms.size()):
        for second_index in range(first_index + 1, swapped_terms.size()):
            if not swap_done and swapped_terms[first_index] != swapped_terms[second_index]:
                var held: Variant = swapped_terms[first_index]
                swapped_terms[first_index] = swapped_terms[second_index]
                swapped_terms[second_index] = held
                swap_done = true
    var swapped_parts: PackedStringArray = PackedStringArray()
    for item in swapped_terms:
        swapped_parts.append(str(item))
    swapped_parts.append("?")
    var original_q: String = original["q"]
    var changed_q: Array = [
        ["append a character", original_q + "x"],
        ["numbers swapped", ", ".join(swapped_parts)],
        ["question mark dropped", original_q.trim_suffix("?")],
        ["leading space", " " + original_q],
        ["empty q", ""],
    ]
    for entry in changed_q:
        var shown: Dictionary = original.duplicate(true)
        shown["q"] = entry[1]
        cases.append(_p3_case("q text", "q: " + entry[0], shown, ["Q_MISMATCH"], "q", level))

    # Answer mismatch: only `a` is wrong, and o stays valid for the new a.
    var mismatch_offset: int = 11 + gen.randi_range(0, 5)
    var mismatch_new: int = answer + (mismatch_offset if gen.randi_range(0, 1) == 0 else -mismatch_offset)
    var mismatch_fresh: Dictionary = original.duplicate(true)
    mismatch_fresh["a"] = mismatch_new
    var mismatch_options: Array = mismatch_fresh["o"]
    mismatch_options[answer_index] = mismatch_new
    cases.append(_p3_case("answer mismatch", "a changed, matching option replaced", mismatch_fresh, ["ANSWER_MISMATCH"], "a", level))
    var mismatch_other: Dictionary = original.duplicate(true)
    mismatch_other["a"] = base_options[first_other]
    cases.append(_p3_case("answer mismatch", "a set to another option", mismatch_other, ["ANSWER_MISMATCH"], "a", level))
    return cases


## Property 3: Validator accepts exactly the valid puzzles. Validates: Requirements 3.1, 3.2, 3.3, 3.11, 3.12, 3.13.
func test_property_3_validator() -> void:
    var stats: Dictionary = {"calls": 0, "problem": ""}
    # Reference tables agree with the production constants.
    var bands_problem: String = ""
    for level in PuzzleBank.LEVELS:
        if not PuzzleBank.RATING_BANDS.has(level) or PuzzleBank.RATING_BANDS[level] != P3_BANDS.get(level):
            bands_problem = "band for %s differs" % level
    check("Property 3 reference bands equal RATING_BANDS", bands_problem.is_empty() and PuzzleBank.RATING_BANDS.size() == P3_BANDS.size(), bands_problem)
    var rules_problem: String = ""
    for rule_id in P3_RULE_IDS:
        if not PuzzleBank.RULES.has(rule_id) or var_to_str(PuzzleBank.RULES[rule_id]) != var_to_str(P3_PARAM_MINIMUMS[rule_id]):
            rules_problem = "parameters for %s differ" % rule_id
    check("Property 3 reference parameter minimums equal RULES", rules_problem.is_empty() and PuzzleBank.RULES.size() == P3_RULE_IDS.size(), rules_problem)

    # Positive direction: every generated valid puzzle has no errors, for every rule id.
    var term_counts: Dictionary = {}
    var levels_seen: Dictionary = {}
    var saw_max_param: bool = false
    var saw_min_param: bool = false
    var q_problem: String = ""
    for rule_id in P3_RULE_IDS:
        var problem: String = ""
        for iteration in range(ITERATIONS):
            var seed_value: int = rng.randi()
            var gen: RandomNumberGenerator = RandomNumberGenerator.new()
            gen.seed = seed_value
            var level: String = PuzzleBank.LEVELS[gen.randi_range(0, PuzzleBank.LEVELS.size() - 1)]
            var puzzle: Dictionary = _p3_make_puzzle(rule_id, level, gen)
            var terms: Array = puzzle["terms"]
            term_counts[terms.size()] = true
            levels_seen[level] = true
            var minimums: Dictionary = P3_PARAM_MINIMUMS[rule_id]
            for param_name in minimums.keys():
                saw_max_param = saw_max_param or int(puzzle["rule"][param_name]) == PuzzleBank.MAX_PARAM
                saw_min_param = saw_min_param or int(puzzle["rule"][param_name]) == int(minimums[param_name])
            if q_problem.is_empty() and str(puzzle["q"]) != PuzzleBank.format_question(terms):
                q_problem = "seed %d rule %s: q '%s' differs from format_question '%s'" % [seed_value, rule_id, str(puzzle["q"]), PuzzleBank.format_question(terms)]
            if not problem.is_empty():
                continue
            var issues: Array = _p3_validate(puzzle, level, stats)
            var issues_without_level: Array = _p3_validate(puzzle, "", stats)
            if not issues.is_empty():
                print_issues(issues)
                problem = "seed %d level %s puzzle %s: %s" % [seed_value, level, var_to_str(puzzle), _p3_format_issues(issues)]
            elif not issues_without_level.is_empty():
                print_issues(issues_without_level)
                problem = "seed %d with level '': %s" % [seed_value, _p3_format_issues(issues_without_level)]
        check("Property 3 valid puzzles accepted: %s" % rule_id, problem.is_empty(), problem)
    check("Property 3 test-built q equals format_question(terms)", q_problem.is_empty(), q_problem)
    check(
        "Property 3 generator coverage (4 to 8 terms, all levels, min and MAX_PARAM parameters)",
        term_counts.size() == PuzzleBank.MAX_TERMS - PuzzleBank.MIN_TERMS + 1 and levels_seen.size() == PuzzleBank.LEVELS.size() and saw_max_param and saw_min_param,
        "term counts %s, levels %s, max param %s, min param %s" % [str(term_counts.keys()), str(levels_seen.keys()), str(saw_max_param), str(saw_min_param)],
    )

    # Only-if direction: each single mutation is rejected with exactly the matching codes.
    var families: Dictionary = {}
    for family in P3_FAMILIES:
        families[family] = {"count": 0, "problem": ""}
    var original_problem: String = ""
    for iteration in range(ITERATIONS):
        var seed_value: int = rng.randi()
        var gen: RandomNumberGenerator = RandomNumberGenerator.new()
        gen.seed = seed_value
        var rule_id: String = P3_RULE_IDS[iteration % P3_RULE_IDS.size()]
        var level: String = PuzzleBank.LEVELS[gen.randi_range(0, PuzzleBank.LEVELS.size() - 1)]
        var original: Dictionary = _p3_make_puzzle(rule_id, level, gen)
        var snapshot: String = var_to_str(original)
        for case in _p3_mutations(original, level, gen):
            var entry: Dictionary = families[case["family"]]
            entry["count"] = int(entry["count"]) + 1
            if str(entry["problem"]).is_empty():
                var case_problem: String = _p3_case_problem(case, stats)
                if not case_problem.is_empty():
                    entry["problem"] = "seed %d rule %s level %s mutation %s" % [seed_value, rule_id, level, case_problem]
        if original_problem.is_empty() and var_to_str(original) != snapshot:
            original_problem = "seed %d: a mutation changed the generated puzzle" % seed_value
    var total_cases: int = 0
    for family in P3_FAMILIES:
        var entry: Dictionary = families[family]
        total_cases += int(entry["count"])
        check("Property 3 mutation family: %s" % family, int(entry["count"]) >= ITERATIONS and str(entry["problem"]).is_empty(), str(entry["problem"]) if int(entry["count"]) >= ITERATIONS else "only %d cases ran" % int(entry["count"]))
    check("Property 3 mutations were applied to copies (originals unchanged)", original_problem.is_empty(), original_problem)
    check(
        "Property 3 validate_puzzle is read-only and deterministic",
        str(stats["problem"]).is_empty() and int(stats["calls"]) > 0,
        "%s (calls %d)" % [str(stats["problem"]), int(stats["calls"])],
    )
    print("Property 3: %d mutation cases, %d validate_puzzle calls (each call run twice)" % [total_cases, int(stats["calls"])])


const P4_SCENARIOS: Array[String] = ["adjacent", "first and last", "random positions", "same terms, other fields differ"]

## Longest run of equal consecutive values that two arrays share.
func _bank_shared_run(first: Array, second: Array) -> int:
    var longest: int = 0
    for i in range(first.size()):
        for j in range(second.size()):
            var length: int = 0
            while i + length < first.size() and j + length < second.size() and first[i + length] == second[j + length]:
                length += 1
            longest = maxi(longest, length)
    return longest


## First differences of `terms`.
func _bank_diffs(terms: Array) -> Array:
    var diffs: Array = []
    for i in range(1, terms.size()):
        diffs.append(int(terms[i]) - int(terms[i - 1]))
    return diffs


## True when `inner` has at least 2 distinct values and appears as a contiguous run inside `outer`.
func _bank_contains_run(outer: Array, inner: Array) -> bool:
    var distinct: Dictionary = {}
    for value in inner:
        distinct[value] = true
    if distinct.size() < 2 or inner.size() > outer.size():
        return false
    for start in range(outer.size() - inner.size() + 1):
        if outer.slice(start, start + inner.size()) == inner:
            return true
    return false


## Test-local clash check for generated banks (v2). The banks of Properties 4, 11 and 12 test other things,
## so their puzzles must not be near-duplicates of each other (design.md, "Near-duplicate detection (v2)").
## This check is stricter than the rule: a shared run of 3 values counts, and differences and mirrors are
## compared across the whole bank instead of inside one level.
func _bank_clash(candidate: Dictionary, accepted: Array) -> bool:
    var chain: Array = candidate["terms"] + [candidate["a"]]
    var diffs: Array = _bank_diffs(candidate["terms"])
    for other in accepted:
        var other_chain: Array = other["terms"] + [other["a"]]
        var reversed_chain: Array = other_chain.duplicate()
        reversed_chain.reverse()
        if _bank_shared_run(chain, other_chain) >= 3 or _bank_shared_run(chain, reversed_chain) >= 3:
            return true
        var other_diffs: Array = _bank_diffs(other["terms"])
        if _bank_contains_run(diffs, other_diffs) or _bank_contains_run(other_diffs, diffs):
            return true
        var ids: Array = [candidate["rule"]["id"], other["rule"]["id"]]
        if ids.has("mul") and ids.has("div") and candidate["rule"]["n"] == other["rule"]["n"]:
            return true
    return false


## Builds a bank with `per_level` puzzles in every level and distinct terms within each level.
## Puzzles come from the Property 3 generator, which is checked valid there. No two puzzles in the
## bank are near-duplicates (v2), so the bank itself has no validation error.
func _p4_make_bank(gen: RandomNumberGenerator, per_level: int) -> Dictionary:
    var bank: Dictionary = {}
    var accepted: Array = []
    for level in PuzzleBank.LEVELS:
        var pool: Array = []
        var seen: Dictionary = {}
        var attempts: int = 0
        while pool.size() < per_level and attempts < 5000:
            attempts += 1
            var rule_id: String = P3_RULE_IDS[gen.randi_range(0, P3_RULE_IDS.size() - 1)]
            var puzzle: Dictionary = _p3_make_puzzle(rule_id, level, gen)
            var key: String = var_to_str(puzzle["terms"])
            if seen.has(key) or _bank_clash(puzzle, accepted):
                continue
            seen[key] = true
            pool.append(puzzle)
            accepted.append(puzzle)
        bank[level] = pool
    return bank


## Copy of `source` for use in `level`. With `keep_all` the copy is identical. Otherwise the
## terms stay equal but the options order, hint and rating differ (still a valid puzzle).
func _p4_same_terms_puzzle(source: Dictionary, level: String, keep_all: bool, gen: RandomNumberGenerator) -> Dictionary:
    var copy: Dictionary = source.duplicate(true)
    var band: Array = P3_BANDS[level]
    if keep_all:
        copy["d"] = clampi(int(copy["d"]), int(band[0]), int(band[1]))
        return copy
    var options: Array = copy["o"]
    options.reverse()
    copy["hint"] = "Look at how the numbers change."
    copy["hint_sw"] = "Angalia jinsi namba zinavyobadilika."
    copy["d"] = gen.randi_range(int(band[0]), int(band[1]))
    return copy


func _p4_duplicate_issues(issues: Array) -> Array:
    var found: Array = []
    for issue in issues:
        if str(issue.get("code", "")) == PuzzleBank.ERR_DUPLICATE_TERMS:
            found.append(issue)
    return found


## Returns "" when `issues` hold DUPLICATE_TERMS for `level` (index `first` or `second`) and nothing else.
func _p4_expected_duplicate_problem(issues: Array, level: String, first: int, second: int) -> String:
    var duplicates: Array = _p4_duplicate_issues(issues)
    if duplicates.is_empty():
        return "no DUPLICATE_TERMS reported"
    if duplicates.size() != issues.size():
        return "other errors reported: %s" % _p3_format_issues(issues)
    for issue in duplicates:
        var index: int = int(issue.get("index", -1))
        if str(issue.get("level", "")) != level or str(issue.get("field", "")) != "terms" or (index != first and index != second):
            return "unexpected duplicate report: %s" % format_issue(issue)
    return ""


## Property 4: Duplicate questions are rejected (by equal terms). Validates: Requirements 3.6.
func test_property_4_duplicate_terms() -> void:
    var problems: Dictionary = {"distinct": "", "duplicate": "", "cross_level": "", "all_levels": "", "read_only": ""}
    var counts: Dictionary = {"distinct": 0, "duplicate": 0, "cross_level": 0, "all_levels": 0}
    var scenario_counts: Dictionary = {}
    var non_adjacent: int = 0
    for scenario in P4_SCENARIOS:
        scenario_counts[scenario] = 0
    for iteration in range(ITERATIONS):
        var seed_value: int = rng.randi()
        var gen: RandomNumberGenerator = RandomNumberGenerator.new()
        gen.seed = seed_value
        var per_level: int = gen.randi_range(2, 6)
        var bank: Dictionary = _p4_make_bank(gen, per_level)
        var snapshot: String = var_to_str(bank)
        var tag: String = "seed %d per_level %d" % [seed_value, per_level]

        # All terms distinct in every level: no errors at all, so no DUPLICATE_TERMS.
        counts["distinct"] = int(counts["distinct"]) + 1
        var distinct_issues: Array = PuzzleBank.validate_bank(bank, per_level)
        if str(problems["distinct"]).is_empty() and not distinct_issues.is_empty():
            problems["distinct"] = "%s: %s" % [tag, _p3_format_issues(distinct_issues)]

        # Two puzzles of one level share terms.
        var scenario: String = P4_SCENARIOS[iteration % P4_SCENARIOS.size()]
        scenario_counts[scenario] = int(scenario_counts[scenario]) + 1
        var level: String = PuzzleBank.LEVELS[gen.randi_range(0, PuzzleBank.LEVELS.size() - 1)]
        var first: int = gen.randi_range(0, per_level - 2)
        var second: int = first + 1
        if scenario == "first and last":
            first = 0
            second = per_level - 1
        elif scenario == "random positions" or scenario == "same terms, other fields differ":
            first = gen.randi_range(0, per_level - 2)
            second = gen.randi_range(first + 1, per_level - 1)
        if second - first > 1:
            non_adjacent += 1
        var duplicate_bank: Dictionary = bank.duplicate(true)
        var duplicate_pool: Array = duplicate_bank[level]
        # Either puzzle may be the later one: the copy goes to `second` or, on odd iterations, to `first`.
        var source_index: int = first if iteration % 2 == 0 else second
        var target_index: int = second if iteration % 2 == 0 else first
        duplicate_pool[target_index] = _p4_same_terms_puzzle(duplicate_pool[source_index], level, scenario != "same terms, other fields differ", gen)
        counts["duplicate"] = int(counts["duplicate"]) + 1
        var duplicate_issues: Array = PuzzleBank.validate_bank(duplicate_bank, per_level)
        var duplicate_problem: String = _p4_expected_duplicate_problem(duplicate_issues, level, first, second)
        if str(problems["duplicate"]).is_empty() and not duplicate_problem.is_empty():
            problems["duplicate"] = "%s %s level %s positions %d and %d: %s" % [tag, scenario, level, first, second, duplicate_problem]

        # Equal terms in two different levels are not a duplicate.
        var level_a: String = PuzzleBank.LEVELS[gen.randi_range(0, PuzzleBank.LEVELS.size() - 1)]
        var level_b: String = PuzzleBank.LEVELS[(PuzzleBank.LEVELS.find(level_a) + gen.randi_range(1, PuzzleBank.LEVELS.size() - 1)) % PuzzleBank.LEVELS.size()]
        var cross_bank: Dictionary = bank.duplicate(true)
        var pool_a: Array = cross_bank[level_a]
        var pool_b: Array = cross_bank[level_b]
        var cross_index_b: int = gen.randi_range(0, per_level - 1)
        pool_b[cross_index_b] = _p4_same_terms_puzzle(pool_a[gen.randi_range(0, per_level - 1)], level_b, false, gen)
        var cross_key: String = var_to_str(pool_b[cross_index_b]["terms"])
        var clashes_in_b: bool = false
        for position in range(per_level):
            if position != cross_index_b and var_to_str(pool_b[position]["terms"]) == cross_key:
                clashes_in_b = true
        if not clashes_in_b:
            counts["cross_level"] = int(counts["cross_level"]) + 1
            var cross_issues: Array = PuzzleBank.validate_bank(cross_bank, per_level)
            # v2 (requirement 3.18): equal terms in two levels are still not DUPLICATE_TERMS, but they share a
            # run of values across levels, so exactly one NEAR_DUPLICATE is reported and nothing else.
            var cross_ok: bool = cross_issues.size() == 1 and str(cross_issues[0].get("code", "")) == PuzzleBank.ERR_NEAR_DUPLICATE and str(cross_issues[0].get("field", "")) == "terms" and _p4_duplicate_issues(cross_issues).is_empty()
            if str(problems["cross_level"]).is_empty() and not cross_ok:
                problems["cross_level"] = "%s %s to %s: %s" % [tag, level_a, level_b, _p3_format_issues(cross_issues)]

        # A duplicate in every level is reported for every level.
        var all_bank: Dictionary = bank.duplicate(true)
        for each_level in PuzzleBank.LEVELS:
            var each_pool: Array = all_bank[each_level]
            each_pool[per_level - 1] = _p4_same_terms_puzzle(each_pool[0], each_level, true, gen)
        counts["all_levels"] = int(counts["all_levels"]) + 1
        var all_issues: Array = PuzzleBank.validate_bank(all_bank, per_level)
        var reported_levels: Dictionary = {}
        for issue in _p4_duplicate_issues(all_issues):
            reported_levels[str(issue.get("level", ""))] = true
        if str(problems["all_levels"]).is_empty() and (reported_levels.size() != PuzzleBank.LEVELS.size() or _p4_duplicate_issues(all_issues).size() != all_issues.size()):
            problems["all_levels"] = "%s: DUPLICATE_TERMS for levels %s, issues [%s]" % [tag, str(reported_levels.keys()), _p3_format_issues(all_issues)]

        # validate_bank does not modify its argument and gives the same result twice.
        if str(problems["read_only"]).is_empty():
            var duplicate_snapshot: String = var_to_str(duplicate_bank)
            var again: Array = PuzzleBank.validate_bank(duplicate_bank, per_level)
            if var_to_str(bank) != snapshot or var_to_str(duplicate_bank) != duplicate_snapshot:
                problems["read_only"] = "%s: validate_bank modified the bank" % tag
            elif var_to_str(again) != var_to_str(duplicate_issues):
                problems["read_only"] = "%s: two calls gave different results" % tag

    check("Property 4 bank with distinct terms per level has no errors (%d banks)" % int(counts["distinct"]), str(problems["distinct"]).is_empty() and int(counts["distinct"]) == ITERATIONS, str(problems["distinct"]))
    check("Property 4 two puzzles of one level with equal terms give DUPLICATE_TERMS (%d banks)" % int(counts["duplicate"]), str(problems["duplicate"]).is_empty() and int(counts["duplicate"]) == ITERATIONS, str(problems["duplicate"]))
    var scenarios_problem: String = ""
    for scenario in P4_SCENARIOS:
        if int(scenario_counts[scenario]) < ITERATIONS / P4_SCENARIOS.size():
            scenarios_problem = "scenario '%s' ran %d times" % [scenario, int(scenario_counts[scenario])]
    if non_adjacent == 0:
        scenarios_problem = "no duplicate at non-adjacent positions"
    check("Property 4 generator coverage (adjacent, first and last, random positions, other fields differ)", scenarios_problem.is_empty(), scenarios_problem)
    check("Property 4 equal terms in different levels are not DUPLICATE_TERMS but give exactly one NEAR_DUPLICATE (v2) (%d banks)" % int(counts["cross_level"]), str(problems["cross_level"]).is_empty() and int(counts["cross_level"]) >= ITERATIONS / 2, str(problems["cross_level"]) if not str(problems["cross_level"]).is_empty() else "only %d banks ran" % int(counts["cross_level"]))
    check("Property 4 a duplicate in every level is reported for every level (%d banks)" % int(counts["all_levels"]), str(problems["all_levels"]).is_empty() and int(counts["all_levels"]) == ITERATIONS, str(problems["all_levels"]))
    check("Property 4 validate_bank is read-only and deterministic", str(problems["read_only"]).is_empty(), str(problems["read_only"]))

    # Fixed examples. A sequence that extends another is not the same terms.
    var example_gen: RandomNumberGenerator = RandomNumberGenerator.new()
    example_gen.seed = TEST_SEED
    var example_bank: Dictionary = _p4_make_bank(example_gen, 2)
    example_bank["beginner"] = [
        {"q": "2, 4, 6, 8, ?", "terms": [2, 4, 6, 8], "a": 10, "o": [9, 10, 12, 14], "hint": "Add 2 each time.", "hint_sw": "Ongeza 2 kila mara.", "d": 2, "rule": {"id": "add", "n": 2}},
        {"q": "2, 4, 6, 8, 10, ?", "terms": [2, 4, 6, 8, 10], "a": 12, "o": [11, 12, 14, 16], "hint": "Add 2 each time.", "hint_sw": "Ongeza 2 kila mara.", "d": 2, "rule": {"id": "add", "n": 2}},
    ]
    var example_issues: Array = PuzzleBank.validate_bank(example_bank, 2)
    # v2 (requirement 3.18): [2, 4, 6, 8] and [2, 4, 6, 8, 10] are not the same terms (no DUPLICATE_TERMS), but they
    # share a run of 5 values, so the later one is a NEAR_DUPLICATE of the earlier one and nothing else is reported.
    check("Property 4 example: [2, 4, 6, 8] and [2, 4, 6, 8, 10] are not DUPLICATE_TERMS but one NEAR_DUPLICATE on beginner[1] (v2)", _p4_duplicate_issues(example_issues).is_empty() and _vc_bank_signature(example_issues) == ["NEAR_DUPLICATE beginner[1] terms"], _p3_format_issues(example_issues))
    # Three puzzles with the same terms. The longer [2, 4, 6, 8, 10] is left out, because under v2 it is a
    # NEAR_DUPLICATE of every copy and this example is about DUPLICATE_TERMS only.
    var triple_source: Dictionary = example_bank["beginner"][0]
    var triple_pool: Array = [triple_source, triple_source.duplicate(true), triple_source.duplicate(true)]
    example_bank["beginner"] = triple_pool
    var triple_issues: Array = PuzzleBank.validate_bank(example_bank, 2)
    var triple_duplicates: Array = _p4_duplicate_issues(triple_issues)
    check("Property 4 example: three puzzles with the same terms give at least one DUPLICATE_TERMS", triple_duplicates.size() >= 1 and triple_duplicates.size() == triple_issues.size(), _p3_format_issues(triple_issues))
    print("Property 4: %d banks per check, %d non-adjacent duplicate positions" % [ITERATIONS, non_adjacent])


## Independent reference for Property 5: one point only when `chosen` equals the answer.
func _p5_expected_score(score: int, answer: int, chosen: int) -> int:
    return score + 1 if chosen == answer else score


## Chosen values to try for `answer`: every option, near misses, zero, negatives and extremes.
func _p5_chosen_values(puzzle: Dictionary) -> Array:
    var answer: int = puzzle["a"]
    var values: Array = []
    for option in puzzle["o"]:
        values.append(int(option))
    values.append_array([answer, answer + 1, answer - 1, -answer, 0, -1, 1000000, -1000000])
    return values


## Property 5: Scoring. Validates: Requirements 5.1.
func test_property_5_scoring() -> void:
    var total: int = _total_questions()
    if total < 1:
        check("Property 5 reads TOTAL_QUESTIONS from main.gd", false, "constant not found")
        return
    # Fixed scores: zero, mid-round, one short of a full round, a full round and a large value.
    var boundary_scores: Array = [0, 1, total - 1, total, 1000000000]
    var puzzles: Array = []
    var real_count: int = 0
    for level in PuzzleBank.LEVELS:
        for puzzle in PuzzleBank.get_puzzles(level):
            puzzles.append(puzzle)
            real_count += 1
    for level_index in range(PuzzleBank.LEVELS.size()):
        puzzles.append_array(_make_synthetic_pool(level_index))
    var problem: String = ""
    var correct_cases: int = 0
    var wrong_cases: int = 0
    var calls: int = 0
    for iteration in range(ITERATIONS):
        var puzzle: Dictionary = puzzles[rng.randi_range(0, puzzles.size() - 1)]
        var answer: int = puzzle["a"]
        var scores: Array = boundary_scores.duplicate()
        scores.append(rng.randi_range(0, total))
        scores.append(rng.randi_range(0, 1000000))
        for score in scores:
            for chosen in _p5_chosen_values(puzzle):
                var before: String = var_to_str(puzzle)
                var expected: int = _p5_expected_score(score, answer, chosen)
                var actual: int = RoundBuilder.score_after(score, puzzle, chosen)
                calls += 1
                if chosen == answer:
                    correct_cases += 1
                else:
                    wrong_cases += 1
                if actual != expected:
                    problem = "score %d, chosen %d, answer %d: expected %d, got %d" % [score, chosen, answer, expected, actual]
                elif RoundBuilder.score_after(score, puzzle, chosen) != actual:
                    problem = "score %d, chosen %d: two calls differ" % [score, chosen]
                elif var_to_str(puzzle) != before:
                    problem = "score_after modified the puzzle (score %d, chosen %d)" % [score, chosen]
                elif RoundBuilder.is_correct(puzzle, chosen) != (chosen == answer):
                    problem = "is_correct disagrees with the answer (chosen %d, answer %d)" % [chosen, answer]
                if not problem.is_empty():
                    break
            if not problem.is_empty():
                break
        if not problem.is_empty():
            problem = "iteration %d: %s" % [iteration, problem]
            break
    check("Property 5 score_after adds 1 only for the correct option (%d calls)" % calls, problem.is_empty(), problem)
    check("Property 5 generator covers correct and wrong choices on real and synthetic puzzles", correct_cases > 0 and wrong_cases > 0 and real_count > 0, "correct %d, wrong %d, real puzzles %d" % [correct_cases, wrong_cases, real_count])

    # Fixed examples, including a wrong choice that equals a different option.
    var example: Dictionary = {"a": 8, "o": [5, 6, 8, 10]}
    check("Property 5 example: correct option adds 1", RoundBuilder.score_after(3, example, 8) == 4)
    check("Property 5 example: wrong option keeps the score", RoundBuilder.score_after(3, example, 6) == 3)
    check("Property 5 example: zero score, wrong choice stays 0", RoundBuilder.score_after(0, example, 5) == 0)
    check("Property 5 example: zero score, correct choice gives 1", RoundBuilder.score_after(0, example, 8) == 1)
    check("Property 5 example: a choice outside the options keeps the score", RoundBuilder.score_after(3, example, 99) == 3)

    # Documented fallback: a missing or non-integer answer never scores.
    var odd_answers: Array = [{}, {"a": "8"}, {"a": 8.0}, {"a": null}, {"a": true}]
    var odd_problem: String = ""
    for odd in odd_answers:
        if RoundBuilder.score_after(3, odd, 8) != 3 or RoundBuilder.is_correct(odd, 8):
            odd_problem = "scored for %s" % var_to_str(odd)
            break
    check("Property 5 a missing or non-integer answer never scores", odd_problem.is_empty(), odd_problem)
    print("Property 5: %d calls (%d correct, %d wrong), %d real puzzles in the pool" % [calls, correct_cases, wrong_cases, real_count])


## Hint text for a puzzle in one language, built for this test from the keys directly.
## Independent of RoundBuilder.hint_for. Other languages use English, odd values give "".
func _p6_expected_hint(puzzle: Dictionary, language: String) -> String:
    var key: String = "hint"
    if language == "sw":
        key = "hint_sw"
    if not puzzle.has(key):
        return ""
    if typeof(puzzle[key]) != TYPE_STRING:
        return ""
    return puzzle[key]


## Property 6: Hint follows language. Validates: Requirements 5.7.
## Spec edge cases (design.md): a language other than "sw" gives the English hint, and a
## missing or non-String hint value gives "".
func test_property_6_hint_language() -> void:
    var puzzles: Array = []
    var real_count: int = 0
    for level in PuzzleBank.LEVELS:
        for puzzle in PuzzleBank.get_puzzles(level):
            puzzles.append(puzzle)
            real_count += 1
    for level_index in range(PuzzleBank.LEVELS.size()):
        puzzles.append_array(_make_synthetic_pool(level_index))
    # Generated puzzles with unique hints, so swapped or fallback results cannot match by chance.
    for index in range(ITERATIONS):
        var tag: int = rng.randi()
        puzzles.append({
            "hint": "EN %d: add %d each time." % [tag, index],
            "hint_sw": "SW %d: ongeza %d kila mara \u2022 \u00e9\u2726" % [tag, index],
        })
    var languages: Array = ["sw", "en"]
    var problem: String = ""
    var distinct_cases: int = 0
    var calls: int = 0
    for puzzle in puzzles:
        var english: String = String(puzzle["hint"])
        var swahili: String = String(puzzle["hint_sw"])
        if english != swahili:
            distinct_cases += 1
        var before: String = var_to_str(puzzle)
        for language in languages:
            var expected: String = swahili if language == "sw" else english
            var actual: String = RoundBuilder.hint_for(puzzle, language)
            calls += 1
            if actual != expected:
                problem = "language '%s': expected '%s', got '%s'" % [language, expected, actual]
            elif _p6_expected_hint(puzzle, language) != expected:
                problem = "test reference disagrees for '%s'" % language
            elif RoundBuilder.hint_for(puzzle, language) != actual:
                problem = "language '%s': two calls differ" % language
            elif var_to_str(puzzle) != before:
                problem = "hint_for modified the puzzle (language '%s')" % language
            if not problem.is_empty():
                break
        if not problem.is_empty():
            problem = "puzzle %s: %s" % [var_to_str(puzzle.get("terms", [])), problem]
            break
    check("Property 6 hint_for returns hint_sw for sw and hint for en (%d calls)" % calls, problem.is_empty(), problem)
    check("Property 6 generator has puzzles whose English and Kiswahili hints differ, real puzzles included", distinct_cases > 0 and real_count > 0, "differing %d, real puzzles %d" % [distinct_cases, real_count])

    # Fixed examples.
    var example: Dictionary = {"hint": "Add 3.", "hint_sw": "Ongeza 3."}
    check("Property 6 example: sw gives the Kiswahili hint", RoundBuilder.hint_for(example, "sw") == "Ongeza 3.")
    check("Property 6 example: en gives the English hint", RoundBuilder.hint_for(example, "en") == "Add 3.")

    # Edge case: any other language value gives the English hint.
    var other_languages: Array = ["", "fr", "EN", "SW", "Sw", "sw ", " sw", "sw-KE", "en-US", "kiswahili", "swahili", "null"]
    var other_problem: String = ""
    for other in other_languages:
        var got: String = RoundBuilder.hint_for(example, other)
        if got != "Add 3.":
            other_problem = "language '%s' gave '%s'" % [other, got]
            break
    check("Property 6 any language other than sw gives the English hint", other_problem.is_empty(), other_problem)

    # Edge case: a missing key or a value that is not a String gives "".
    var odd_values: Array = [5, 1.5, true, null, ["x"], {"x": 1}, Vector2(1, 2)]
    var odd_problem: String = ""
    for key in ["hint", "hint_sw"]:
        var other_key: String = "hint_sw" if key == "hint" else "hint"
        var language_for_key: String = "en" if key == "hint" else "sw"
        var missing: Dictionary = {other_key: "Other text."}
        if RoundBuilder.hint_for(missing, language_for_key) != "":
            odd_problem = "missing %s did not give an empty string" % key
        if RoundBuilder.hint_for({}, language_for_key) != "":
            odd_problem = "empty puzzle did not give an empty string for %s" % key
        for odd in odd_values:
            var odd_puzzle: Dictionary = {"hint": "Add 3.", "hint_sw": "Ongeza 3."}
            odd_puzzle[key] = odd
            var odd_before: String = var_to_str(odd_puzzle)
            if RoundBuilder.hint_for(odd_puzzle, language_for_key) != "":
                odd_problem = "%s = %s did not give an empty string" % [key, var_to_str(odd)]
            elif var_to_str(odd_puzzle) != odd_before:
                odd_problem = "hint_for modified the puzzle for %s = %s" % [key, var_to_str(odd)]
            elif RoundBuilder.hint_for(odd_puzzle, "sw" if language_for_key == "en" else "en") != ("Ongeza 3." if language_for_key == "en" else "Add 3."):
                odd_problem = "bad %s changed the other language's hint" % key
            if not odd_problem.is_empty():
                break
        if not odd_problem.is_empty():
            break
    check("Property 6 a missing or non-String hint gives an empty string, other language unaffected", odd_problem.is_empty(), odd_problem)

    # Edge case: an empty String is a String and is returned as is.
    check("Property 6 an empty String hint is returned as an empty string", RoundBuilder.hint_for({"hint": "", "hint_sw": "Ongeza."}, "en") == "" and RoundBuilder.hint_for({"hint": "Add.", "hint_sw": ""}, "sw") == "")
    print("Property 6: %d calls on %d puzzles (%d real)" % [calls, puzzles.size(), real_count])


## Returns "" when `state` is exactly the starting state from design.md, else the first difference.
## The expected key set and values are literals written from the spec, not read from production.
func _p7_state_error(state: Dictionary) -> String:
    if state.size() != 3:
        return "state has %d keys, expected 3: %s" % [state.size(), var_to_str(state)]
    for key in ["question_index", "score", "answered"]:
        if not state.has(key):
            return "missing key '%s'" % key
    if typeof(state["question_index"]) != TYPE_INT or state["question_index"] != 0:
        return "question_index is %s, expected int 0" % var_to_str(state["question_index"])
    if typeof(state["score"]) != TYPE_INT or state["score"] != 0:
        return "score is %s, expected int 0" % var_to_str(state["score"])
    if typeof(state["answered"]) != TYPE_BOOL or state["answered"] != false:
        return "answered is %s, expected bool false" % var_to_str(state["answered"])
    return ""


## Property 7: Round start resets state. Validates: Requirements 6.6.
## new_round_state() takes no arguments, so "any previous values and any level" is covered by
## changing a returned state to previous values before each call and calling once per level.
## That _start_round assigns the values to the script variables is left to the manual regression run.
func test_property_7_round_state_reset() -> void:
    var starting: Dictionary = {"question_index": 0, "score": 0, "answered": false}
    var first: Dictionary = RoundBuilder.new_round_state()
    var first_error: String = _p7_state_error(first)
    check("Property 7 example: new_round_state() is question_index 0, score 0, answered false", first_error.is_empty() and first == starting, first_error)
    check("Property 7 example: the state is a plain Dictionary that can be changed", not first.is_read_only())

    # Previous values: random plus the edge values. Each is written into the state a round
    # would have used, then a new round state must still be the starting state.
    var previous_indexes: Array = [0, 1, 9, 10, 11, -1, 1000000, -1000000, 2147483647, -2147483648]
    var previous_scores: Array = [0, 1, 5, 8, 10, 11, -1, 1000000, -1000000, 2147483647, -2147483648]
    var problem: String = ""
    var calls: int = 0
    var dirty_calls: int = 0
    var levels: Array = ["", "bogus"]
    levels.append_array(PuzzleBank.LEVELS)
    var previous: Dictionary = RoundBuilder.new_round_state()
    for iteration in range(ITERATIONS):
        var level: String = levels[iteration % levels.size()]
        # Change the earlier state to arbitrary previous values.
        if iteration < previous_indexes.size():
            previous["question_index"] = previous_indexes[iteration]
        else:
            previous["question_index"] = rng.randi_range(-100, 100)
        if iteration < previous_scores.size():
            previous["score"] = previous_scores[iteration]
        else:
            previous["score"] = rng.randi_range(-100, 100)
        previous["answered"] = iteration % 2 == 0
        if var_to_str(previous) != var_to_str(starting):
            dirty_calls += 1
        # Level and previous values are not inputs, so a call after them must still reset.
        var fresh: Dictionary = RoundBuilder.new_round_state()
        calls += 1
        var error: String = _p7_state_error(fresh)
        if error.is_empty() and fresh != starting:
            error = "state differs from the starting state: %s" % var_to_str(fresh)
        if error.is_empty() and is_same(fresh, previous):
            error = "returned the earlier dictionary instead of a new one"
        if not error.is_empty():
            problem = "iteration %d (level '%s', previous %s): %s" % [iteration, level, var_to_str(previous), error]
            break
        previous = fresh
    check("Property 7 a new state is the starting state after any previous values (%d calls)" % calls, problem.is_empty(), problem)
    check("Property 7 generator used previous values that differ from the starting state", dirty_calls > ITERATIONS / 2, "dirty calls: %d of %d" % [dirty_calls, calls])

    # Repeatable: many calls in a row all give the starting state.
    var repeat_problem: String = ""
    for call_index in range(ITERATIONS):
        var repeated_error: String = _p7_state_error(RoundBuilder.new_round_state())
        if not repeated_error.is_empty():
            repeat_problem = "call %d: %s" % [call_index, repeated_error]
            break
    check("Property 7 repeated calls always give the starting state", repeat_problem.is_empty(), repeat_problem)

    # Independent dictionaries: changing one returned state does not change another,
    # whether it is changed before or after the other is created.
    var one: Dictionary = RoundBuilder.new_round_state()
    var two: Dictionary = RoundBuilder.new_round_state()
    check("Property 7 two calls return different Dictionary objects", not is_same(one, two))
    one["question_index"] = 7
    one["score"] = 6
    one["answered"] = true
    one["extra"] = "x"
    var two_error: String = _p7_state_error(two)
    check("Property 7 changing one state leaves an earlier state unchanged", two_error.is_empty(), two_error)
    var three_error: String = _p7_state_error(RoundBuilder.new_round_state())
    check("Property 7 changing one state leaves the next state unchanged", three_error.is_empty(), three_error)
    one.erase("score")
    one.clear()
    var four_error: String = _p7_state_error(RoundBuilder.new_round_state())
    check("Property 7 erasing keys from one state leaves the next state unchanged", four_error.is_empty(), four_error)
    var third: Dictionary = RoundBuilder.new_round_state()
    third.merge({"question_index": 3, "score": 2, "answered": true}, true)
    var after_third: String = _p7_state_error(RoundBuilder.new_round_state())
    check("Property 7 merging values into one state leaves the next state unchanged", after_third.is_empty(), after_third)
    print("Property 7: %d calls, %d with changed previous values" % [calls, dirty_calls])


## Expected result key for a score, written for this test from the Spec literals.
## Independent of RoundBuilder.result_message_key and its constants.
func _p8_expected_key(score: int) -> String:
    if score >= 8:
        return "excellent"
    if score >= 5:
        return "good"
    return "try_again"


## Property 8: Result message depends only on score. Validates: Requirements 6.7.
## result_message_key(score) takes no level, so level independence is covered by calling it
## once per level (and for unknown levels) with the same scores and comparing the results.
## That _show_results passes the score and shows the matching text is left to the manual regression run.
func test_property_8_result_message() -> void:
    var total: int = _total_questions()
    if total < 1:
        check("Property 8 reads TOTAL_QUESTIONS from main.gd", false, "constant not found")
        return
    # Every score of a round, and the scores either side of it and of each threshold.
    var scores: Array = []
    for score in range(0, total + 1):
        scores.append(score)
    scores.append_array([-2147483648, -1000000, -100, -1, total + 1, total + 2, 100, 1000000, 2147483647])
    var levels: Array = ["", "bogus"]
    levels.append_array(PuzzleBank.LEVELS)
    var problem: String = ""
    var calls: int = 0
    var seen_keys: Dictionary = {}
    for level in levels:
        for score in scores:
            var expected: String = _p8_expected_key(score)
            var actual: Variant = RoundBuilder.result_message_key(score)
            calls += 1
            if typeof(actual) != TYPE_STRING:
                problem = "level '%s', score %d: result is not a String" % [level, score]
            elif actual != expected:
                problem = "level '%s', score %d: expected '%s', got '%s'" % [level, score, expected, actual]
            elif RoundBuilder.result_message_key(score) != actual:
                problem = "level '%s', score %d: two calls differ" % [level, score]
            if not problem.is_empty():
                break
            seen_keys[actual] = int(seen_keys.get(actual, 0)) + 1
        if not problem.is_empty():
            break
    check("Property 8 key matches the thresholds for every level and score (%d calls)" % calls, problem.is_empty(), problem)
    check("Property 8 generator covers all three keys", seen_keys.has("excellent") and seen_keys.has("good") and seen_keys.has("try_again"), var_to_str(seen_keys))

    # Fixed boundaries, written as literals.
    var boundaries: Array = [
        [0, "try_again"], [4, "try_again"], [5, "good"], [6, "good"], [7, "good"], [8, "excellent"], [9, "excellent"], [10, "excellent"],
    ]
    var boundary_problem: String = ""
    for entry in boundaries:
        var got: String = RoundBuilder.result_message_key(entry[0])
        if got != entry[1]:
            boundary_problem = "score %d: expected '%s', got '%s'" % [entry[0], entry[1], got]
            break
    check("Property 8 boundaries: 4 try_again, 5 good, 7 good, 8 excellent", boundary_problem.is_empty(), boundary_problem)
    check("Property 8 scores below 0 give try_again", RoundBuilder.result_message_key(-1) == "try_again" and RoundBuilder.result_message_key(-2147483648) == "try_again")
    check("Property 8 scores above TOTAL_QUESTIONS give excellent", RoundBuilder.result_message_key(total + 1) == "excellent" and RoundBuilder.result_message_key(2147483647) == "excellent")
    check("Property 8 thresholds are 8 and 5 and are not scaled to TOTAL_QUESTIONS", RoundBuilder.EXCELLENT_THRESHOLD == 8 and RoundBuilder.GOOD_THRESHOLD == 5)

    # Only the score matters: random order, interleaved calls and repeats give the same key.
    var order_problem: String = ""
    var order_calls: int = 0
    for iteration in range(ITERATIONS):
        var score_a: int = rng.randi_range(-3, total + 3)
        var score_b: int = rng.randi_range(-3, total + 3)
        var first: String = RoundBuilder.result_message_key(score_a)
        RoundBuilder.result_message_key(score_b)
        var second: String = RoundBuilder.result_message_key(score_a)
        order_calls += 1
        if first != second or first != _p8_expected_key(score_a):
            order_problem = "iteration %d: score %d gave '%s' then '%s' (expected '%s'), after score %d" % [iteration, score_a, first, second, _p8_expected_key(score_a), score_b]
            break
    check("Property 8 the key depends only on the score, not on earlier calls (%d runs)" % order_calls, order_problem.is_empty(), order_problem)
    print("Property 8: %d calls over %d levels and %d scores" % [calls, levels.size(), scores.size()])


const P10_FAMILIES: Array[String] = ["accepted", "wrong answer", "changed term", "bad rule", "q o hint independence"]

# The bad-rule and independence families run on every P10_SPARSE_EVERY-th puzzle of each rule: they are the slowest.
const P10_SPARSE_EVERY: int = 20

# Codes that come from the rule and answer check. Option, rating, hint and q codes are not in this list.
const P10_MATH_CODES: Array[String] = [
    "UNKNOWN_RULE", "MISSING_PARAM", "EXTRA_PARAM", "NON_INTEGER_PARAM", "PARAM_OUT_OF_RANGE",
    "TERMS_BREAK_RULE", "NEXT_TERM_INVALID", "ANSWER_MISMATCH", "MALFORMED_TERMS",
]

# Keys tried as extra parameters. Keys that a rule really uses are skipped for that rule.
const P10_EXTRA_KEYS: Array[String] = ["n", "m", "x", "y", "first", "delta", "extra", "N", "z"]


## Largest power `base ** exponent`, or `cap + 1` as soon as it passes `cap`. Never overflows.
func _p10_pow_capped(base: int, exponent: int, cap: int) -> int:
    var result: int = 1
    for step in range(exponent):
        result *= base
        if result > cap:
            return cap + 1
    return result


## Exact integer root of `value` for power 2 or 3, or -1 when there is none (or value < 1).
func _p10_exact_root(value: int, power: int) -> int:
    if value < 1:
        return -1
    for candidate in range(1, 1001):
        var powered: int = candidate * candidate if power == 2 else candidate * candidate * candidate
        if powered == value:
            return candidate
        if powered > value:
            return -1
    return -1


## Reference A for Property 10: closed form for the term at `index` (0-based), written for this test.
## `start` holds the seed values: [t0] for most rules, [root] for square and cube, [t0, t1] for fibonacci.
## Does not call production code. Callers stop at the first term outside +/-MAX_ABS_VALUE.
@warning_ignore("integer_division")
func _p10_ref_term(rule_id: String, params: Dictionary, start: Array, index: int) -> int:
    var base_value: int = start[0]
    var limit: int = 2 * PuzzleBank.MAX_ABS_VALUE
    match rule_id:
        "add":
            return base_value + index * int(params["n"])
        "sub":
            return base_value - index * int(params["n"])
        "mul":
            return base_value * _p10_pow_capped(int(params["n"]), index, limit)
        "div":
            return base_value / _p10_pow_capped(int(params["n"]), index, limit)
        "square":
            return (base_value + index) * (base_value + index)
        "cube":
            return (base_value + index) * (base_value + index) * (base_value + index)
        "fibonacci":
            var low: int = start[0]
            var high: int = start[1]
            for step in range(index):
                var total: int = low + high
                low = high
                high = total
            return low
        "growing_add":
            return base_value + index * int(params["first"]) + int(params["delta"]) * (index * (index - 1) / 2)
        "mul_add":
            var running: int = base_value
            for step in range(index):
                running = running * int(params["m"]) + int(params["n"])
            return running
        "alt_add":
            return base_value + int(params["x"]) * ((index + 1) / 2) + int(params["y"]) * (index / 2)
    return 0


## `count` given terms followed by the next term, or [] when any of them leaves +/-MAX_ABS_VALUE.
func _p10_ref_sequence(rule_id: String, params: Dictionary, start: Array, count: int) -> Array:
    var terms: Array = []
    for index in range(count + 1):
        var value: int = _p10_ref_term(rule_id, params, start, index)
        if absi(value) > PuzzleBank.MAX_ABS_VALUE:
            return []
        terms.append(value)
    return terms


## Reference B for Property 10: the rule table applied to any prefix (the terms before the one wanted).
## Returns {"ok": true, "value": int}, or {"ok": false} when the step has no integer result in range.
@warning_ignore("integer_division")
func _p10_ref_step(rule_id: String, params: Dictionary, prefix: Array) -> Dictionary:
    var count: int = prefix.size()
    var last: int = prefix[count - 1]
    var result: int = 0
    match rule_id:
        "add":
            result = last + int(params["n"])
        "sub":
            result = last - int(params["n"])
        "mul":
            result = last * int(params["n"])
        "div":
            if last % int(params["n"]) != 0:
                return {"ok": false}
            result = last / int(params["n"])
        "square", "cube":
            var power: int = 2 if rule_id == "square" else 3
            var root: int = _p10_exact_root(int(prefix[0]), power)
            if root < 1:
                return {"ok": false}
            result = (root + count) * (root + count) if power == 2 else (root + count) * (root + count) * (root + count)
        "fibonacci":
            result = last + int(prefix[count - 2])
        "growing_add":
            result = last + int(params["first"]) + (count - 1) * int(params["delta"])
        "mul_add":
            result = last * int(params["m"]) + int(params["n"])
        "alt_add":
            result = last + int(params["x"] if (count - 1) % 2 == 0 else params["y"])
        _:
            return {"ok": false}
    if absi(result) > PuzzleBank.MAX_ABS_VALUE:
        return {"ok": false}
    return {"ok": true, "value": result}


## Indexes of the given terms that do not follow the rule, by reference B.
func _p10_expected_breaks(rule_id: String, params: Dictionary, terms: Array) -> Array:
    var breaks: Array = []
    var first_checked: int = 2 if rule_id == "fibonacci" else 1
    for index in range(first_checked, terms.size()):
        var step: Dictionary = _p10_ref_step(rule_id, params, terms.slice(0, index))
        if not step["ok"] or int(step["value"]) != int(terms[index]):
            breaks.append(index)
    return breaks


## Sorted list of "CODE|field" strings, so two issue lists compare by code and field only.
func _p10_signature(issues: Array) -> Array:
    var items: Array = []
    for issue in issues:
        items.append("%s|%s" % [str(issue.get("code", "")), str(issue.get("field", ""))])
    items.sort()
    return items


func _p10_sorted(items: Array) -> Array:
    var copy: Array = items.duplicate()
    copy.sort()
    return copy


## Question text built from terms only. Written for this test, not format_question.
func _p10_question(terms: Array) -> String:
    var parts: PackedStringArray = PackedStringArray()
    for item in terms:
        parts.append(str(item))
    parts.append("?")
    return ", ".join(parts)


## Four distinct options that contain `answer` exactly once, in a shuffled order.
func _p10_options(answer: int, gen: RandomNumberGenerator) -> Array:
    var options: Array = [answer]
    while options.size() < 4:
        var candidate: int = answer + gen.randi_range(-10, 10)
        if candidate != answer and not options.has(candidate):
            options.append(candidate)
    var i: int = options.size() - 1
    while i > 0:
        var j: int = gen.randi_range(0, i)
        var swap: int = options[i]
        options[i] = options[j]
        options[j] = swap
        i -= 1
    return options


func _p10_pick_start(gen: RandomNumberGenerator) -> int:
    match gen.randi_range(0, 4):
        0:
            return 0
        1:
            return gen.randi_range(-9, 9)
        2:
            return gen.randi_range(-1000, 1000)
        3:
            return gen.randi_range(-100000, 100000)
    return gen.randi_range(1, 9)


## A value in [1, limit]: the smallest, the largest, or a random one.
func _p10_pick_up_to(limit: int, gen: RandomNumberGenerator) -> int:
    match gen.randi_range(0, 3):
        0:
            return 1
        1:
            return limit
        2:
            return gen.randi_range(1, limit)
    return gen.randi_range(1, mini(limit, 9))


## Builds {"rule", "terms", "next", "start"} from the closed-form reference, or {} when a term leaves
## +/-MAX_ABS_VALUE. With `small` set, the minimum parameters and a tiny seed are used and the build succeeds.
@warning_ignore("integer_division")
func _p10_try_build(rule_id: String, gen: RandomNumberGenerator, small: bool) -> Dictionary:
    var minimums: Dictionary = P3_PARAM_MINIMUMS[rule_id]
    var rule: Dictionary = {"id": rule_id}
    for param_name in minimums.keys():
        var minimum: int = minimums[param_name]
        rule[param_name] = minimum if small else _p3_pick_param(minimum, gen)
    var count: int = gen.randi_range(_min_displayed_terms(rule_id), PuzzleBank.MAX_TERMS)
    var start: Array = []
    match rule_id:
        "square":
            start.append(1 if small else _p10_pick_up_to(1000 - count, gen))
        "cube":
            start.append(1 if small else _p10_pick_up_to(100 - count, gen))
        "fibonacci":
            if small:
                start.append_array([gen.randi_range(1, 5), gen.randi_range(1, 5)])
            else:
                start.append_array([_p10_pick_start(gen), _p10_pick_start(gen)])
        "div":
            var power: int = _p10_pow_capped(int(rule["n"]), count, PuzzleBank.MAX_ABS_VALUE)
            if power > PuzzleBank.MAX_ABS_VALUE:
                return {}
            var multiple: int = 1 if small else _p10_pick_up_to(PuzzleBank.MAX_ABS_VALUE / power, gen)
            var direction: int = -1 if (not small and gen.randi_range(0, 3) == 0) else 1
            start.append(direction * multiple * power)
        "add":
            if not small and gen.randi_range(0, 5) == 0:
                start.append(PuzzleBank.MAX_ABS_VALUE - count * int(rule["n"]))
            else:
                start.append(gen.randi_range(1, 5) if small else _p10_pick_start(gen))
        "sub":
            if not small and gen.randi_range(0, 5) == 0:
                start.append(-PuzzleBank.MAX_ABS_VALUE + count * int(rule["n"]))
            else:
                start.append(gen.randi_range(1, 5) if small else _p10_pick_start(gen))
        _:
            start.append(gen.randi_range(1, 5) if small else _p10_pick_start(gen))
    var sequence: Array = _p10_ref_sequence(rule_id, rule, start, count)
    if sequence.is_empty():
        return {}
    return {"rule": rule, "terms": sequence.slice(0, count), "next": sequence[count], "start": start}


## A valid puzzle for `rule_id` built from the closed-form reference. Returns {"puzzle", "next", "start"}.
func _p10_make_puzzle(rule_id: String, level: String, gen: RandomNumberGenerator, build_stats: Dictionary) -> Dictionary:
    var built: Dictionary = {}
    for attempt in range(40):
        built = _p10_try_build(rule_id, gen, false)
        if not built.is_empty():
            break
    if built.is_empty():
        build_stats["fallbacks"] = int(build_stats["fallbacks"]) + 1
        built = _p10_try_build(rule_id, gen, true)
    var terms: Array = built["terms"]
    var answer: int = built["next"]
    var band: Array = P3_BANDS[level]
    var puzzle: Dictionary = {
        "q": _p10_question(terms),
        "terms": terms,
        "a": answer,
        "o": _p10_options(answer, gen),
        "hint": P3_HINTS_EN[gen.randi_range(0, P3_HINTS_EN.size() - 1)],
        "hint_sw": P3_HINTS_SW[gen.randi_range(0, P3_HINTS_SW.size() - 1)],
        "d": gen.randi_range(int(band[0]), int(band[1])),
        "rule": built["rule"],
    }
    return {"puzzle": puzzle, "next": answer, "start": built["start"]}


## compute_next_term called twice. Records modified arguments or differing results in `stats`.
func _p10_next(terms: Array, rule: Dictionary, stats: Dictionary) -> Dictionary:
    var before: String = var_to_str([terms, rule])
    var first: Dictionary = PuzzleBank.compute_next_term(terms, rule)
    var second: Dictionary = PuzzleBank.compute_next_term(terms, rule)
    stats["calls"] = int(stats["calls"]) + 2
    if str(stats["problem"]).is_empty():
        if var_to_str([terms, rule]) != before:
            stats["problem"] = "compute_next_term modified terms or rule"
        elif var_to_str(first) != var_to_str(second):
            stats["problem"] = "compute_next_term gave different results on two calls"
    return first


## check_terms_follow_rule called twice. Records modified arguments or differing results in `stats`.
func _p10_follow(terms: Array, rule: Dictionary, stats: Dictionary) -> Array:
    var before: String = var_to_str([terms, rule])
    var first: Array = PuzzleBank.check_terms_follow_rule(terms, rule)
    var second: Array = PuzzleBank.check_terms_follow_rule(terms, rule)
    stats["calls"] = int(stats["calls"]) + 2
    if str(stats["problem"]).is_empty():
        if var_to_str([terms, rule]) != before:
            stats["problem"] = "check_terms_follow_rule modified terms or rule"
        elif var_to_str(first) != var_to_str(second):
            stats["problem"] = "check_terms_follow_rule gave different results on two calls"
    return first


## Returns "" when reference B agrees with the closed-form sequence at every checked position.
func _p10_reference_problem(rule_id: String, rule: Dictionary, terms: Array, answer: int) -> String:
    var full: Array = terms.duplicate()
    full.append(answer)
    var first_checked: int = 2 if rule_id == "fibonacci" else 1
    for index in range(first_checked, full.size()):
        var step: Dictionary = _p10_ref_step(rule_id, rule, full.slice(0, index))
        if not step["ok"] or int(step["value"]) != int(full[index]):
            return "reference B and reference A differ at position %d" % index
    return ""


## Reference-built terms are accepted, compute_next_term gives the reference next term,
## and validate_puzzle accepts the puzzle (with the level and with level "").
func _p10_accepted_problem(puzzle: Dictionary, level: String, stats: Dictionary, cases: Dictionary) -> String:
    var terms: Array = puzzle["terms"]
    var rule: Dictionary = puzzle["rule"]
    var answer: int = puzzle["a"]
    cases["accepted"] = int(cases["accepted"]) + 1
    var reference_problem: String = _p10_reference_problem(str(rule["id"]), rule, terms, answer)
    if not reference_problem.is_empty():
        return reference_problem
    var follow: Array = _p10_follow(terms, rule, stats)
    if not follow.is_empty():
        return "check_terms_follow_rule rejected reference terms: %s" % _p3_format_issues(follow)
    var next: Dictionary = _p10_next(terms, rule, stats)
    if not next["ok"]:
        return "compute_next_term failed: %s" % _p3_format_issues(next.get("errors", []))
    if typeof(next["value"]) != TYPE_INT or int(next["value"]) != answer:
        return "compute_next_term gave %s, reference next term is %d" % [str(next["value"]), answer]
    for level_argument in [level, ""]:
        var issues: Array = _p3_validate(puzzle, level_argument, stats)
        if not issues.is_empty():
            return "validate_puzzle (level '%s') rejected the reference puzzle: %s" % [level_argument, _p3_format_issues(issues)]
    return ""


## Wrong answers, near and far, give exactly ANSWER_MISMATCH. compute_next_term does not depend on `a`.
func _p10_wrong_answer_problem(puzzle: Dictionary, level: String, gen: RandomNumberGenerator, stats: Dictionary, cases: Dictionary) -> String:
    var answer: int = puzzle["a"]
    var wrong_values: Array = []
    for offset in [1, -1, 2, -2, 10, -10, 100, -1000, 123456]:
        wrong_values.append(answer + offset)
    wrong_values.append_array([0, -answer, answer * 2, answer + 1000000, answer - 1000000, 2147483647, -2147483647])
    var wrong_puzzles: Array = []
    for wrong in wrong_values:
        if wrong == answer:
            continue
        var changed: Dictionary = puzzle.duplicate(true)
        changed["a"] = wrong
        changed["o"] = _p10_options(wrong, gen)
        wrong_puzzles.append(changed)
    # Another option of the original puzzle used as the answer.
    var original_options: Array = puzzle["o"]
    for option in original_options:
        if int(option) != answer:
            var distractor: Dictionary = puzzle.duplicate(true)
            distractor["a"] = option
            wrong_puzzles.append(distractor)
    for wrong_puzzle in wrong_puzzles:
        cases["wrong answer"] = int(cases["wrong answer"]) + 1
        var issues: Array = _p3_validate(wrong_puzzle, level, stats)
        if _p10_signature(issues) != ["ANSWER_MISMATCH|a"]:
            return "a=%d (reference %d): expected [ANSWER_MISMATCH|a], got [%s]" % [int(wrong_puzzle["a"]), answer, _p3_format_issues(issues)]
        var next: Dictionary = _p10_next(wrong_puzzle["terms"], wrong_puzzle["rule"], stats)
        if not next["ok"] or int(next["value"]) != answer:
            return "compute_next_term changed when only a was changed to %d" % int(wrong_puzzle["a"])
    return ""


## Returns a copy of `terms` with the term at `index` changed by a non-zero amount, staying inside the limit.
func _p10_change_term(terms: Array, index: int, gen: RandomNumberGenerator) -> Array:
    var changed: Array = terms.duplicate()
    var old: int = changed[index]
    var deltas: Array = [1, -1, 2, -2, 3, 7, -10, 100, -1000, gen.randi_range(1, 1000), -gen.randi_range(1, 1000)]
    var delta: int = deltas[gen.randi_range(0, deltas.size() - 1)]
    var value: int = old + delta
    if absi(value) > PuzzleBank.MAX_ABS_VALUE:
        value = old - delta
    if absi(value) > PuzzleBank.MAX_ABS_VALUE:
        value = 1 if old == 0 else 0
    changed[index] = value
    return changed


## One given term changed: exactly the reference positions break the rule, and the other codes follow
## from reference B (ANSWER_MISMATCH when the new next term differs from a, NEXT_TERM_INVALID when there is none).
func _p10_changed_term_problem(puzzle: Dictionary, level: String, gen: RandomNumberGenerator, stats: Dictionary, cases: Dictionary) -> String:
    var terms: Array = puzzle["terms"]
    var rule: Dictionary = puzzle["rule"]
    var rule_id: String = rule["id"]
    var answer: int = puzzle["a"]
    var indexes: Array = [gen.randi_range(0, terms.size() - 1), 0, terms.size() - 1]
    for index in indexes:
        cases["changed term"] = int(cases["changed term"]) + 1
        var changed_terms: Array = _p10_change_term(terms, index, gen)
        var expected_breaks: Array = _p10_expected_breaks(rule_id, rule, changed_terms)
        if expected_breaks.is_empty():
            return "test fault: changing term %d left every term following the rule" % index
        var break_signature: Array = []
        for position in expected_breaks:
            break_signature.append("TERMS_BREAK_RULE|terms[%d]" % position)
        break_signature.sort()
        var follow: Array = _p10_follow(changed_terms, rule, stats)
        if _p10_signature(follow) != break_signature:
            return "changed term %d to %d: check_terms_follow_rule gave [%s], expected %s" % [index, int(changed_terms[index]), _p3_format_issues(follow), str(break_signature)]
        var reference_next: Dictionary = _p10_ref_step(rule_id, rule, changed_terms)
        var next: Dictionary = _p10_next(changed_terms, rule, stats)
        var expected_codes: Array = break_signature.duplicate()
        if reference_next["ok"]:
            if not next["ok"] or int(next["value"]) != int(reference_next["value"]):
                return "changed term %d: compute_next_term did not give the reference value %d" % [index, int(reference_next["value"])]
            if int(reference_next["value"]) != answer:
                expected_codes.append("ANSWER_MISMATCH|a")
        else:
            if next["ok"] or _p10_signature(next.get("errors", [])) != ["NEXT_TERM_INVALID|terms"]:
                return "changed term %d: compute_next_term should give NEXT_TERM_INVALID only" % index
            expected_codes.append("NEXT_TERM_INVALID|terms")
        expected_codes.sort()
        var changed_puzzle: Dictionary = puzzle.duplicate(true)
        changed_puzzle["terms"] = changed_terms
        changed_puzzle["q"] = _p10_question(changed_terms)
        var issues: Array = _p3_validate(changed_puzzle, level, stats)
        if _p10_signature(issues) != expected_codes:
            return "changed term %d to %d: validate_puzzle gave [%s], expected %s" % [index, int(changed_terms[index]), _p3_format_issues(issues), str(expected_codes)]
    return ""


func _p10_rule_case(case_name: String, rule: Dictionary, expected: Array) -> Dictionary:
    return {"name": case_name, "rule": rule, "expected": _p10_sorted(expected)}


## Bad Rule_Specs built from a valid `rule`, each with the exact "CODE|field" list it must give.
func _p10_rule_cases(rule_id: String, rule: Dictionary) -> Array:
    var cases: Array = []
    var minimums: Dictionary = P3_PARAM_MINIMUMS[rule_id]
    var names: Array = minimums.keys()

    # MISSING_PARAM: each parameter, then all of them.
    for param_name in names:
        var missing: Dictionary = rule.duplicate(true)
        missing.erase(param_name)
        cases.append(_p10_rule_case("missing %s" % param_name, missing, ["MISSING_PARAM|rule.%s" % param_name]))
    if names.size() > 1:
        var none: Dictionary = rule.duplicate(true)
        var none_expected: Array = []
        for param_name in names:
            none.erase(param_name)
            none_expected.append("MISSING_PARAM|rule.%s" % param_name)
        cases.append(_p10_rule_case("all parameters missing", none, none_expected))

    # EXTRA_PARAM: every key the rule does not use, then one extra key with other value types.
    for key in P10_EXTRA_KEYS:
        if minimums.has(key):
            continue
        var extra: Dictionary = rule.duplicate(true)
        extra[key] = 5
        cases.append(_p10_rule_case("extra %s" % key, extra, ["EXTRA_PARAM|rule.%s" % key]))
    for extra_value in [0, -1, 1000000, 2.5, "x", null, true, [1]]:
        var extra_typed: Dictionary = rule.duplicate(true)
        extra_typed["extra"] = extra_value
        cases.append(_p10_rule_case("extra = %s" % var_to_str(extra_value), extra_typed, ["EXTRA_PARAM|rule.extra"]))
    var extra_key: Dictionary = rule.duplicate(true)
    extra_key[7] = 1
    cases.append(_p10_rule_case("extra non-String key", extra_key, ["EXTRA_PARAM|rule"]))

    # NON_INTEGER_PARAM: float (including 2.0), String, bool, null, Array and Dictionary values.
    var non_integers: Array = [2.0, 1.5, "2", true, false, null, [2], {"v": 2}]
    for param_name in names:
        for bad in non_integers:
            var typed: Dictionary = rule.duplicate(true)
            typed[param_name] = bad
            cases.append(_p10_rule_case("%s = %s" % [param_name, var_to_str(bad)], typed, ["NON_INTEGER_PARAM|rule.%s" % param_name]))

    # PARAM_OUT_OF_RANGE: just below the minimum, zero, negatives, just above MAX_PARAM and very large.
    for param_name in names:
        var minimum: int = minimums[param_name]
        var out_of_range: Array = [minimum - 1, 0, -1, -1000, PuzzleBank.MAX_PARAM + 1, PuzzleBank.MAX_PARAM * 10, 1000000, 2147483647]
        for bad in out_of_range:
            if int(bad) >= minimum and int(bad) <= PuzzleBank.MAX_PARAM:
                continue
            var ranged: Dictionary = rule.duplicate(true)
            ranged[param_name] = bad
            cases.append(_p10_rule_case("%s = %d" % [param_name, int(bad)], ranged, ["PARAM_OUT_OF_RANGE|rule.%s" % param_name]))

    # Several problems at once: every one is reported.
    if names.size() > 1:
        var combined: Dictionary = rule.duplicate(true)
        combined[names[0]] = 2.5
        combined[names[1]] = int(minimums[names[1]]) - 1
        cases.append(_p10_rule_case("non-integer and out of range", combined, ["NON_INTEGER_PARAM|rule.%s" % names[0], "PARAM_OUT_OF_RANGE|rule.%s" % names[1]]))
        var triple: Dictionary = rule.duplicate(true)
        triple.erase(names[0])
        triple[names[1]] = PuzzleBank.MAX_PARAM + 1
        triple["extra"] = 1
        cases.append(_p10_rule_case("missing, out of range and extra", triple, ["MISSING_PARAM|rule.%s" % names[0], "PARAM_OUT_OF_RANGE|rule.%s" % names[1], "EXTRA_PARAM|rule.extra"]))
    elif names.size() == 1:
        var pair: Dictionary = rule.duplicate(true)
        pair.erase(names[0])
        pair["extra"] = 1
        cases.append(_p10_rule_case("missing and extra", pair, ["MISSING_PARAM|rule.%s" % names[0], "EXTRA_PARAM|rule.extra"]))
    else:
        var two_extras: Dictionary = rule.duplicate(true)
        two_extras["n"] = 2
        two_extras["m"] = 3
        cases.append(_p10_rule_case("two extra parameters", two_extras, ["EXTRA_PARAM|rule.n", "EXTRA_PARAM|rule.m"]))

    # UNKNOWN_RULE: wrong spelling or case, combined names, non-String ids, no id, empty rule.
    var bad_ids: Array = ["Add", "ADD", " add", "add ", "cubic", "combined", "", "mul-add", "sqrt", "growing_add2", "add\n", rule_id + "_x", 5, null, 2.0, true, ["add"]]
    for bad_id in bad_ids:
        var unknown: Dictionary = rule.duplicate(true)
        unknown["id"] = bad_id
        cases.append(_p10_rule_case("id = %s" % var_to_str(bad_id), unknown, ["UNKNOWN_RULE|rule.id"]))
    var without_id: Dictionary = rule.duplicate(true)
    without_id.erase("id")
    cases.append(_p10_rule_case("no id", without_id, ["UNKNOWN_RULE|rule.id"]))
    cases.append(_p10_rule_case("empty rule", {}, ["UNKNOWN_RULE|rule.id"]))
    return cases


## Bad rules are reported with the exact codes by all three functions, and no next term is computed.
func _p10_bad_rule_problem(puzzle: Dictionary, level: String, gen: RandomNumberGenerator, stats: Dictionary, cases: Dictionary) -> String:
    var terms: Array = puzzle["terms"]
    var rule: Dictionary = puzzle["rule"]
    var rule_id: String = rule["id"]
    for rule_case in _p10_rule_cases(rule_id, rule):
        cases["bad rule"] = int(cases["bad rule"]) + 1
        var bad_rule: Dictionary = rule_case["rule"]
        var expected: Array = rule_case["expected"]
        var case_name: String = rule_case["name"]
        var follow: Array = _p10_follow(terms, bad_rule, stats)
        if _p10_signature(follow) != expected:
            return "%s: check_terms_follow_rule gave [%s], expected %s" % [case_name, _p3_format_issues(follow), str(expected)]
        var next: Dictionary = _p10_next(terms, bad_rule, stats)
        if next["ok"] or next.has("value"):
            return "%s: compute_next_term computed a next term for a bad rule" % case_name
        if _p10_signature(next.get("errors", [])) != expected:
            return "%s: compute_next_term gave [%s], expected %s" % [case_name, _p3_format_issues(next.get("errors", [])), str(expected)]
        var bad_puzzle: Dictionary = puzzle.duplicate(true)
        bad_puzzle["rule"] = bad_rule
        var issues: Array = _p3_validate(bad_puzzle, level, stats)
        if _p10_signature(issues) != expected:
            return "%s: validate_puzzle gave [%s], expected %s" % [case_name, _p3_format_issues(issues), str(expected)]
        # A wrong answer is not compared when the rule is bad.
        var wrong_answer: int = int(puzzle["a"]) + 1
        bad_puzzle["a"] = wrong_answer
        bad_puzzle["o"] = _p10_options(wrong_answer, gen)
        var wrong_issues: Array = _p3_validate(bad_puzzle, level, stats)
        if _p10_signature(wrong_issues) != expected:
            return "%s with a wrong answer: validate_puzzle gave [%s], expected %s" % [case_name, _p3_format_issues(wrong_issues), str(expected)]
    return ""


## Replacement values for q, o, hint and hint_sw. Each entry is {"name", "fields"}.
func _p10_field_variants(puzzle: Dictionary, gen: RandomNumberGenerator) -> Array:
    var answer: int = puzzle["a"]
    var variants: Array = []
    var texts: Array = ["", "1, 2, 3, ?", str(answer), "Multiply by 7.", 5, null]
    for key in ["q", "hint", "hint_sw"]:
        for text in texts:
            variants.append({"name": "%s = %s" % [key, var_to_str(text)], "fields": {key: text}})
    var original_options: Array = puzzle["o"]
    var shuffled: Array = original_options.duplicate()
    var i: int = shuffled.size() - 1
    while i > 0:
        var j: int = gen.randi_range(0, i)
        var swap: int = shuffled[i]
        shuffled[i] = shuffled[j]
        shuffled[j] = swap
        i -= 1
    var reversed_options: Array = original_options.duplicate()
    reversed_options.reverse()
    var with_answer_twice: Array = original_options.duplicate()
    with_answer_twice.append(answer)
    var options_list: Array = [[], shuffled, reversed_options, with_answer_twice, [answer, answer, answer, answer], "text", null]
    for options in options_list:
        variants.append({"name": "o = %s" % var_to_str(options), "fields": {"o": options}})
    variants.append({"name": "q, o, hint and hint_sw all replaced", "fields": {"q": "x", "o": [], "hint": "", "hint_sw": ""}})
    return variants


## Math view of a puzzle: the math codes from validate_puzzle plus the two functions' own results.
func _p10_math_view(puzzle: Dictionary, level: String, stats: Dictionary) -> Dictionary:
    var terms: Array = puzzle["terms"]
    var rule: Dictionary = puzzle["rule"]
    var issues: Array = _p3_validate(puzzle, level, stats)
    var math_items: Array = []
    for item in _p10_signature(issues):
        var code: String = str(item).get_slice("|", 0)
        if P10_MATH_CODES.has(code):
            math_items.append(item)
    var view: String = var_to_str([math_items, _p10_next(terms, rule, stats), _p10_follow(terms, rule, stats)])
    return {"view": view, "math_count": math_items.size()}


## Changing only q, o, hint or hint_sw never changes the math result, for a valid puzzle and for
## puzzles with a wrong answer, a changed term and a bad rule (so that the math result is not empty).
func _p10_independence_problem(puzzle: Dictionary, level: String, gen: RandomNumberGenerator, stats: Dictionary, cases: Dictionary) -> String:
    var terms: Array = puzzle["terms"]
    var answer: int = puzzle["a"]
    var baselines: Array = [["valid", puzzle]]
    var wrong_answer: Dictionary = puzzle.duplicate(true)
    wrong_answer["a"] = answer + 1
    wrong_answer["o"] = _p10_options(answer + 1, gen)
    baselines.append(["wrong answer", wrong_answer])
    var changed_terms: Array = _p10_change_term(terms, gen.randi_range(0, terms.size() - 1), gen)
    var changed: Dictionary = puzzle.duplicate(true)
    changed["terms"] = changed_terms
    changed["q"] = _p10_question(changed_terms)
    baselines.append(["changed term", changed])
    var bad_rule: Dictionary = puzzle.duplicate(true)
    var bad_rule_spec: Dictionary = bad_rule["rule"]
    bad_rule_spec["extra"] = 1
    baselines.append(["bad rule", bad_rule])
    for baseline in baselines:
        var label: String = baseline[0]
        var base_puzzle: Dictionary = baseline[1]
        var base_view: Dictionary = _p10_math_view(base_puzzle, level, stats)
        if label != "valid" and int(base_view["math_count"]) == 0:
            return "%s baseline has no math error, so the check would be empty" % label
        for variant in _p10_field_variants(base_puzzle, gen):
            cases["q o hint independence"] = int(cases["q o hint independence"]) + 1
            var replaced: Dictionary = base_puzzle.duplicate(true)
            var fields: Dictionary = variant["fields"]
            for key in fields.keys():
                replaced[key] = fields[key]
            var replaced_view: Dictionary = _p10_math_view(replaced, level, stats)
            if str(replaced_view["view"]) != str(base_view["view"]):
                return "%s baseline, %s: the math result changed" % [label, variant["name"]]
    return ""


## Fixed sequences written out by hand from the rule table: [rule id, rule, start, count, given terms + next term].
func _p10_reference_examples() -> Array:
    return [
        ["add", {"id": "add", "n": 2}, [2], 4, [2, 4, 6, 8, 10]],
        ["sub", {"id": "sub", "n": 10}, [100], 4, [100, 90, 80, 70, 60]],
        ["mul", {"id": "mul", "n": 2}, [3], 4, [3, 6, 12, 24, 48]],
        ["div", {"id": "div", "n": 2}, [64], 4, [64, 32, 16, 8, 4]],
        ["square", {"id": "square"}, [1], 4, [1, 4, 9, 16, 25]],
        ["square", {"id": "square"}, [3], 4, [9, 16, 25, 36, 49]],
        ["cube", {"id": "cube"}, [1], 4, [1, 8, 27, 64, 125]],
        ["cube", {"id": "cube"}, [2], 4, [8, 27, 64, 125, 216]],
        ["fibonacci", {"id": "fibonacci"}, [1, 1], 5, [1, 1, 2, 3, 5, 8]],
        ["growing_add", {"id": "growing_add", "first": 1, "delta": 1}, [2], 5, [2, 3, 5, 8, 12, 17]],
        ["growing_add", {"id": "growing_add", "first": 3, "delta": 2}, [1], 4, [1, 4, 9, 16, 25]],
        ["mul_add", {"id": "mul_add", "m": 2, "n": 1}, [1], 4, [1, 3, 7, 15, 31]],
        ["mul_add", {"id": "mul_add", "m": 3, "n": 2}, [1], 4, [1, 5, 17, 53, 161]],
        ["alt_add", {"id": "alt_add", "x": 2, "y": 5}, [1], 4, [1, 3, 8, 10, 15]],
        ["alt_add", {"id": "alt_add", "x": 4, "y": 1}, [10], 5, [10, 14, 15, 19, 20, 24]],
    ]


## The hand-written examples agree with both references and with the production functions.
func _p10_examples_problem(stats: Dictionary) -> String:
    for example in _p10_reference_examples():
        var rule_id: String = example[0]
        var rule: Dictionary = example[1]
        var start: Array = example[2]
        var count: int = example[3]
        var full: Array = example[4]
        var tag: String = "%s %s" % [rule_id, str(full)]
        if _p10_ref_sequence(rule_id, rule, start, count) != full:
            return "%s: reference A gave %s" % [tag, str(_p10_ref_sequence(rule_id, rule, start, count))]
        var given: Array = full.slice(0, count)
        var step: Dictionary = _p10_ref_step(rule_id, rule, given)
        if not step["ok"] or int(step["value"]) != int(full[count]):
            return "%s: reference B gave %s" % [tag, str(step)]
        if not _p10_expected_breaks(rule_id, rule, full).is_empty():
            return "%s: reference B reports a term that does not follow the rule" % tag
        var follow: Array = _p10_follow(given, rule, stats)
        if not follow.is_empty():
            return "%s: check_terms_follow_rule rejected the literal terms: %s" % [tag, _p3_format_issues(follow)]
        var next: Dictionary = _p10_next(given, rule, stats)
        if not next["ok"] or int(next["value"]) != int(full[count]):
            return "%s: compute_next_term gave %s, literal next term is %d" % [tag, str(next), int(full[count])]
    return ""


## Every rule parameter at its minimum, minimum + 1, MAX_PARAM - 1 and MAX_PARAM is accepted.
## The terms need not follow the rule: the structure check must not report a parameter error,
## and the other results must equal reference B.
func _p10_boundary_params_problem(stats: Dictionary, counter: Dictionary) -> String:
    var term_sets: Array = [[1, 2, 3, 4], [4, 3, 2, 1], [10, 20, 30, 40], [-5, 0, 5, 10]]
    for rule_id in P3_RULE_IDS:
        var minimums: Dictionary = P3_PARAM_MINIMUMS[rule_id]
        var rules: Array = []
        if minimums.is_empty():
            rules.append({"id": rule_id})
        for param_name in minimums.keys():
            var minimum: int = minimums[param_name]
            for value in [minimum, minimum + 1, PuzzleBank.MAX_PARAM - 1, PuzzleBank.MAX_PARAM]:
                var candidate: Dictionary = {"id": rule_id}
                for other_name in minimums.keys():
                    candidate[other_name] = int(minimums[other_name])
                candidate[param_name] = value
                rules.append(candidate)
        for rule in rules:
            for terms in term_sets:
                counter["count"] = int(counter["count"]) + 1
                var expected_breaks: Array = []
                for position in _p10_expected_breaks(rule_id, rule, terms):
                    expected_breaks.append("TERMS_BREAK_RULE|terms[%d]" % position)
                var follow: Array = _p10_follow(terms, rule, stats)
                if _p10_signature(follow) != _p10_sorted(expected_breaks):
                    return "%s: check_terms_follow_rule gave [%s], expected %s" % [str(rule), _p3_format_issues(follow), str(expected_breaks)]
                var step: Dictionary = _p10_ref_step(rule_id, rule, terms)
                var next: Dictionary = _p10_next(terms, rule, stats)
                if step["ok"]:
                    if not next["ok"] or int(next["value"]) != int(step["value"]):
                        return "%s on %s: compute_next_term gave %s, reference is %d" % [str(rule), str(terms), str(next), int(step["value"])]
                elif next["ok"] or _p10_signature(next.get("errors", [])) != ["NEXT_TERM_INVALID|terms"]:
                    return "%s on %s: compute_next_term should give NEXT_TERM_INVALID only, got %s" % [str(rule), str(terms), str(next)]
    return ""


## Terms and next terms at the +/-MAX_ABS_VALUE edge, and terms with no integer next term.
func _p10_edge_problem(stats: Dictionary) -> String:
    var add_rule: Dictionary = {"id": "add", "n": 1}
    var sub_rule: Dictionary = {"id": "sub", "n": 1}
    var edge_cases: Array = [
        ["add reaches 1000000", add_rule, [999996, 999997, 999998, 999999], 1000000],
        ["add passes 1000000", add_rule, [999997, 999998, 999999, 1000000], null],
        ["sub reaches -1000000", sub_rule, [-999996, -999997, -999998, -999999], -1000000],
        ["sub passes -1000000", sub_rule, [-999997, -999998, -999999, -1000000], null],
        ["square reaches 1000000", {"id": "square"}, [992016, 994009, 996004, 998001], 1000000],
        ["cube reaches 1000000", {"id": "cube"}, [884736, 912673, 941192, 970299], 1000000],
        ["div with no exact next term", {"id": "div", "n": 2}, [8, 4, 2, 1], null],
        ["div by 3 with no exact next term", {"id": "div", "n": 3}, [54, 18, 6, 2], null],
    ]
    for edge in edge_cases:
        var rule: Dictionary = edge[1]
        var terms: Array = edge[2]
        var follow: Array = _p10_follow(terms, rule, stats)
        if not follow.is_empty():
            return "%s: check_terms_follow_rule rejected the terms: %s" % [edge[0], _p3_format_issues(follow)]
        var next: Dictionary = _p10_next(terms, rule, stats)
        if edge[3] == null:
            if next["ok"] or _p10_signature(next.get("errors", [])) != ["NEXT_TERM_INVALID|terms"]:
                return "%s: expected NEXT_TERM_INVALID only, got %s" % [edge[0], str(next)]
        elif not next["ok"] or int(next["value"]) != int(edge[3]):
            return "%s: expected next term %d, got %s" % [edge[0], int(edge[3]), str(next)]
    # Terms that are not consecutive squares or cubes: a square or cube start that is not exact breaks every later term.
    for rule_id in ["square", "cube"]:
        var non_power_terms: Array = [2, 5, 10, 17]
        var non_power_rule: Dictionary = {"id": rule_id}
        var follow_signature: Array = _p10_signature(_p10_follow(non_power_terms, non_power_rule, stats))
        if follow_signature != ["TERMS_BREAK_RULE|terms[1]", "TERMS_BREAK_RULE|terms[2]", "TERMS_BREAK_RULE|terms[3]"]:
            return "%s on [2, 5, 10, 17]: check_terms_follow_rule gave %s" % [rule_id, str(follow_signature)]
        var non_power_next: Dictionary = _p10_next(non_power_terms, non_power_rule, stats)
        if non_power_next["ok"] or _p10_signature(non_power_next.get("errors", [])) != ["NEXT_TERM_INVALID|terms"]:
            return "%s on [2, 5, 10, 17]: expected NEXT_TERM_INVALID only" % rule_id
    return ""


## Property 10: Rule check is independent of the answer. Validates: Requirements 3.5, 3.8, 3.9, 3.10.
## Terms are generated by test-local reference implementations of the ten rules (a closed form and a
## step table), never by production code. The reference tables for rule ids, parameter minimums,
## bands and hint texts are the Property 3 tables, which are compared with the production constants there.
func test_property_10_rule_independence() -> void:
    var stats: Dictionary = {"calls": 0, "problem": ""}
    var build_stats: Dictionary = {"fallbacks": 0}
    var cases: Dictionary = {}
    for family in P10_FAMILIES:
        cases[family] = 0
    var problems: Dictionary = {}
    var counts: Dictionary = {}
    for family in P10_FAMILIES:
        for rule_id in P3_RULE_IDS:
            var key: String = "%s|%s" % [family, rule_id]
            problems[key] = ""
            counts[key] = 0

    # The references themselves are checked against hand-written sequences first.
    var examples_problem: String = _p10_examples_problem(stats)
    check("Property 10 reference implementations and production agree with hand-written sequences (%d examples)" % _p10_reference_examples().size(), examples_problem.is_empty(), examples_problem)

    var lengths_seen: Dictionary = {}
    var levels_seen: Dictionary = {}
    var saw_min_param: Dictionary = {}
    var saw_max_param: Dictionary = {}
    var at_limit: int = 0
    var negative_terms: int = 0
    for rule_id in P3_RULE_IDS:
        for iteration in range(ITERATIONS):
            var seed_value: int = rng.randi()
            var gen: RandomNumberGenerator = RandomNumberGenerator.new()
            gen.seed = seed_value
            var level: String = PuzzleBank.LEVELS[gen.randi_range(0, PuzzleBank.LEVELS.size() - 1)]
            var made: Dictionary = _p10_make_puzzle(rule_id, level, gen, build_stats)
            var puzzle: Dictionary = made["puzzle"]
            var terms: Array = puzzle["terms"]
            var rule: Dictionary = puzzle["rule"]
            lengths_seen[terms.size()] = true
            levels_seen[level] = true
            if absi(int(puzzle["a"])) == PuzzleBank.MAX_ABS_VALUE:
                at_limit += 1
            for item in terms:
                if int(item) < 0:
                    negative_terms += 1
                    break
            var minimums: Dictionary = P3_PARAM_MINIMUMS[rule_id]
            for param_name in minimums.keys():
                if int(rule[param_name]) == int(minimums[param_name]):
                    saw_min_param[rule_id] = true
                if int(rule[param_name]) == PuzzleBank.MAX_PARAM:
                    saw_max_param[rule_id] = true
            var snapshot: String = var_to_str(puzzle)
            var tag: String = "seed %d level %s puzzle %s" % [seed_value, level, snapshot]
            var results: Array = [
                ["accepted", _p10_accepted_problem(puzzle, level, stats, cases)],
                ["wrong answer", _p10_wrong_answer_problem(puzzle, level, gen, stats, cases)],
                ["changed term", _p10_changed_term_problem(puzzle, level, gen, stats, cases)],
            ]
            if iteration % P10_SPARSE_EVERY == 0:
                results.append(["bad rule", _p10_bad_rule_problem(puzzle, level, gen, stats, cases)])
                results.append(["q o hint independence", _p10_independence_problem(puzzle, level, gen, stats, cases)])
            for result in results:
                var key: String = "%s|%s" % [result[0], rule_id]
                counts[key] = int(counts[key]) + 1
                if str(problems[key]).is_empty() and not str(result[1]).is_empty():
                    problems[key] = "%s: %s" % [tag, str(result[1])]
            var modified_key: String = "accepted|%s" % rule_id
            if var_to_str(puzzle) != snapshot and str(problems[modified_key]).is_empty():
                problems[modified_key] = "%s: a check modified the generated puzzle" % tag

    for family in P10_FAMILIES:
        for rule_id in P3_RULE_IDS:
            var key: String = "%s|%s" % [family, rule_id]
            var expected_count: int = ITERATIONS if family == "accepted" or family == "wrong answer" or family == "changed term" else ITERATIONS / P10_SPARSE_EVERY
            var label: String = "Property 10 %s: %s (%d puzzles)" % [family, rule_id, int(counts[key])]
            check(label, str(problems[key]).is_empty() and int(counts[key]) == expected_count, str(problems[key]) if not str(problems[key]).is_empty() else "ran %d, expected %d" % [int(counts[key]), expected_count])

    var boundary_counter: Dictionary = {"count": 0}
    var boundary_problem: String = _p10_boundary_params_problem(stats, boundary_counter)
    check("Property 10 every parameter is accepted at its minimum and at MAX_PARAM (%d rule and terms pairs)" % int(boundary_counter["count"]), boundary_problem.is_empty() and int(boundary_counter["count"]) > 0, boundary_problem)
    var edge_problem: String = _p10_edge_problem(stats)
    check("Property 10 edge examples: +/-MAX_ABS_VALUE, inexact div and non-power square and cube starts", edge_problem.is_empty(), edge_problem)

    var coverage_problem: String = ""
    if lengths_seen.size() != PuzzleBank.MAX_TERMS - PuzzleBank.MIN_TERMS + 1:
        coverage_problem = "term counts seen: %s" % str(lengths_seen.keys())
    elif levels_seen.size() != PuzzleBank.LEVELS.size():
        coverage_problem = "levels seen: %s" % str(levels_seen.keys())
    elif at_limit == 0:
        coverage_problem = "no puzzle had a next term at exactly +/-MAX_ABS_VALUE"
    elif negative_terms == 0:
        coverage_problem = "no puzzle had a negative term"
    elif int(build_stats["fallbacks"]) > P3_RULE_IDS.size() * ITERATIONS / 20:
        coverage_problem = "%d puzzles fell back to minimum parameters" % int(build_stats["fallbacks"])
    for rule_id in P3_RULE_IDS:
        var minimums: Dictionary = P3_PARAM_MINIMUMS[rule_id]
        if minimums.is_empty():
            continue
        if not saw_min_param.has(rule_id):
            coverage_problem = "rule %s never had a parameter at its minimum" % rule_id
    for rule_id in ["add", "sub", "growing_add", "alt_add"]:
        if not saw_max_param.has(rule_id):
            coverage_problem = "rule %s never had a parameter at MAX_PARAM" % rule_id
    check("Property 10 generator coverage (4 to 8 terms, all levels, negative terms, MAX_ABS_VALUE edge, minimum and MAX_PARAM parameters)", coverage_problem.is_empty(), coverage_problem)
    check(
        "Property 10 compute_next_term, check_terms_follow_rule and validate_puzzle are read-only and repeatable",
        str(stats["problem"]).is_empty() and int(stats["calls"]) > 0,
        "%s (calls %d)" % [str(stats["problem"]), int(stats["calls"])],
    )
    var total_cases: int = 0
    for family in P10_FAMILIES:
        total_cases += int(cases[family])
    print("Property 10: %d puzzles, %d cases %s, %d production calls (each run twice), %d fallbacks" % [P3_RULE_IDS.size() * ITERATIONS, total_cases, str(cases), int(stats["calls"]), int(build_stats["fallbacks"])])


const P11_FUNCTIONS: Array[String] = [
    "validate_puzzle",
    "validate_bank",
    "compute_next_term",
    "check_terms_follow_rule",
    "lint_hints",
    "rubric_rating",
    "format_question",
]

const P11_BANK_ITERATIONS: int = 50
const P11_BANK_PER_LEVEL: int = 3
const P11_MUTATIONS_PER_PUZZLE: int = 3
const P11_SENTINEL_KEY: String = "p11_sentinel"


## Recursive comparison that also compares Variant types, so 2 and 2.0 are different
## and nested arrays and dictionaries are compared item by item.
func _p11_same(first: Variant, second: Variant) -> bool:
    if typeof(first) != typeof(second):
        return false
    if first is Dictionary:
        var first_dict: Dictionary = first
        var second_dict: Dictionary = second
        if first_dict.size() != second_dict.size():
            return false
        # var_to_str sorts dictionary keys, so key order is compared here.
        if first_dict.keys() != second_dict.keys():
            return false
        for key in first_dict.keys():
            if not second_dict.has(key) or not _p11_same(first_dict[key], second_dict[key]):
                return false
        return true
    if first is Array:
        var first_array: Array = first
        var second_array: Array = second
        if first_array.size() != second_array.size():
            return false
        for index in range(first_array.size()):
            if not _p11_same(first_array[index], second_array[index]):
                return false
        return true
    return first == second


## Independent snapshot: the var_to_str text plus a deep copy that shares nothing with `value`.
func _p11_snapshot(value: Variant) -> Dictionary:
    var copy: Variant = value
    if value is Array or value is Dictionary:
        copy = value.duplicate(true)
    return {"text": var_to_str(value), "copy": copy}


## Returns "" when `value` still matches `snapshot` by text and by recursive comparison.
func _p11_changed(value: Variant, snapshot: Dictionary) -> String:
    if var_to_str(value) != str(snapshot["text"]):
        return "var_to_str text changed"
    if not _p11_same(value, snapshot["copy"]):
        return "recursive comparison with the deep copy differs"
    return ""


func _p11_args_problem(args: Array, snapshots: Array, when: String) -> String:
    for index in range(args.size()):
        var problem: String = _p11_changed(args[index], snapshots[index])
        if not problem.is_empty():
            return "argument %d changed %s (%s)" % [index, when, problem]
    return ""


func _p11_call(function_name: String, args: Array) -> Variant:
    match function_name:
        "validate_puzzle":
            return PuzzleBank.validate_puzzle(args[0], args[1])
        "validate_bank":
            return PuzzleBank.validate_bank(args[0], args[1])
        "compute_next_term":
            return PuzzleBank.compute_next_term(args[0], args[1])
        "check_terms_follow_rule":
            return PuzzleBank.check_terms_follow_rule(args[0], args[1])
        "lint_hints":
            return PuzzleBank.lint_hints(args[0])
        "rubric_rating":
            return PuzzleBank.rubric_rating(args[0], args[1])
        "format_question":
            return PuzzleBank.format_question(args[0])
    return null


## Edits a returned value and every array and dictionary nested in it. If any part of the
## result is shared with an argument, the argument changes and the caller reports it.
func _p11_edit_result(value: Variant, depth: int) -> void:
    if depth > 3:
        return
    if value is Array:
        for item in value:
            _p11_edit_result(item, depth + 1)
        value.append({P11_SENTINEL_KEY: 1})
    elif value is Dictionary:
        for key in value.keys():
            _p11_edit_result(value[key], depth + 1)
        value[P11_SENTINEL_KEY] = 1

## Calls `function_name` twice on `args` and records any problem in `stats[function_name]`:
## an argument that changed (text or deep copy), two different results, or a result that
## shares storage with an argument. Returns an independent copy of the first result.
func _p11_check_call(function_name: String, args: Array, valid: bool, stats: Dictionary) -> Variant:
    var snapshots: Array = []
    var texts: PackedStringArray = PackedStringArray()
    for arg in args:
        snapshots.append(_p11_snapshot(arg))
        texts.append(var_to_str(arg))
    var first: Variant = _p11_call(function_name, args)
    var first_snapshot: Dictionary = _p11_snapshot(first)
    var problem: String = _p11_args_problem(args, snapshots, "after the first call")
    if problem.is_empty():
        var second: Variant = _p11_call(function_name, args)
        problem = _p11_args_problem(args, snapshots, "after the second call")
        if problem.is_empty() and (var_to_str(second) != str(first_snapshot["text"]) or not _p11_same(second, first_snapshot["copy"])):
            problem = "two calls on the same input gave different results"
    if problem.is_empty():
        _p11_edit_result(first, 0)
        problem = _p11_args_problem(args, snapshots, "after the returned value was edited")
    var record: Dictionary = stats[function_name]
    record["calls"] = int(record["calls"]) + 1
    record["valid" if valid else "invalid"] = int(record["valid" if valid else "invalid"]) + 1
    if not problem.is_empty() and str(record["problem"]).is_empty():
        record["problem"] = "%s: %s. input: %s" % [function_name, problem, " | ".join(texts)]
    return first_snapshot["copy"]


## Runs the six puzzle-level functions on one puzzle and checks the whole puzzle is unchanged.
## `valid` says whether the puzzle is expected to be valid. Returns each function's first result.
func _p11_run_puzzle(puzzle: Dictionary, level: String, valid: bool, stats: Dictionary) -> Dictionary:
    var whole: Dictionary = _p11_snapshot(puzzle)
    var terms_value: Variant = puzzle.get("terms")
    var rule_value: Variant = puzzle.get("rule")
    var terms_arg: Array = terms_value if terms_value is Array else []
    var rule_arg: Dictionary = rule_value if rule_value is Dictionary else {}
    var results: Dictionary = {}
    results["validate_puzzle"] = _p11_check_call("validate_puzzle", [puzzle, level], valid, stats)
    results["compute_next_term"] = _p11_check_call("compute_next_term", [terms_arg, rule_arg], valid, stats)
    results["check_terms_follow_rule"] = _p11_check_call("check_terms_follow_rule", [terms_arg, rule_arg], valid, stats)
    results["lint_hints"] = _p11_check_call("lint_hints", [puzzle], valid, stats)
    results["rubric_rating"] = _p11_check_call("rubric_rating", [terms_arg, rule_arg], valid, stats)
    results["format_question"] = _p11_check_call("format_question", [terms_arg], valid, stats)
    var problem: String = _p11_changed(puzzle, whole)
    if not problem.is_empty() and str(stats["whole"]).is_empty():
        stats["whole"] = "puzzle changed after all six calls (%s): %s" % [problem, str(whole["text"])]
    stats["puzzles"] = int(stats["puzzles"]) + 1
    return results


## Banks for validate_bank: one valid bank and variants that each carry one defect.
func _p11_bank_variants(gen: RandomNumberGenerator) -> Array:
    var bank: Dictionary = _p4_make_bank(gen, P11_BANK_PER_LEVEL)
    var level: String = PuzzleBank.LEVELS[gen.randi_range(0, PuzzleBank.LEVELS.size() - 1)]
    var variants: Array = []
    variants.append({"name": "valid", "bank": bank.duplicate(true), "min": P11_BANK_PER_LEVEL, "valid": true})
    variants.append({"name": "too few puzzles", "bank": bank.duplicate(true), "min": P11_BANK_PER_LEVEL + 1, "valid": false})
    var duplicate_bank: Dictionary = bank.duplicate(true)
    var duplicate_pool: Array = duplicate_bank[level]
    duplicate_pool.append(duplicate_pool[0].duplicate(true))
    variants.append({"name": "duplicate terms", "bank": duplicate_bank, "min": P11_BANK_PER_LEVEL, "valid": false})
    var mutated_bank: Dictionary = bank.duplicate(true)
    var mutation_cases: Array = _p3_mutations(mutated_bank[level][0], level, gen)
    var mutation_case: Dictionary = mutation_cases[gen.randi_range(0, mutation_cases.size() - 1)]
    while Array(mutation_case["expected"]).is_empty() or mutation_case["level"] != level:
        mutation_case = mutation_cases[gen.randi_range(0, mutation_cases.size() - 1)]
    var mutated_pool: Array = mutated_bank[level]
    mutated_pool[0] = mutation_case["puzzle"]
    variants.append({"name": "invalid puzzle", "bank": mutated_bank, "min": P11_BANK_PER_LEVEL, "valid": false})
    var missing_level: Dictionary = bank.duplicate(true)
    missing_level.erase(level)
    variants.append({"name": "missing level", "bank": missing_level, "min": P11_BANK_PER_LEVEL, "valid": false})
    var extra_level: Dictionary = bank.duplicate(true)
    extra_level["bogus"] = []
    variants.append({"name": "unknown level key", "bank": extra_level, "min": P11_BANK_PER_LEVEL, "valid": false})
    var wrong_type: Dictionary = bank.duplicate(true)
    wrong_type[level] = "not an array"
    variants.append({"name": "level is not an Array", "bank": wrong_type, "min": P11_BANK_PER_LEVEL, "valid": false})
    var not_a_puzzle: Dictionary = bank.duplicate(true)
    var not_a_puzzle_pool: Array = not_a_puzzle[level]
    not_a_puzzle_pool[0] = 5
    variants.append({"name": "puzzle is not a Dictionary", "bank": not_a_puzzle, "min": P11_BANK_PER_LEVEL, "valid": false})
    variants.append({"name": "empty bank", "bank": {}, "min": P11_BANK_PER_LEVEL, "valid": false})
    return variants


## Defect puzzles named by Property 11: an unsorted `o`, a float parameter and a missing key.
## Each entry is {"name", "puzzle", "level", "codes", "field"}.
func _p11_defect_cases(gen: RandomNumberGenerator) -> Array:
    var cases: Array = []
    for rule_id in P3_RULE_IDS:
        var level: String = PuzzleBank.LEVELS[gen.randi_range(0, PuzzleBank.LEVELS.size() - 1)]
        var base: Dictionary = _p3_make_puzzle(rule_id, level, gen)
        var answer: int = base["a"]
        var duplicated: Dictionary = base.duplicate(true)
        duplicated["o"] = [answer + 5, answer, answer + 5, answer - 2]
        cases.append({"name": "%s: unsorted o with a repeated option" % rule_id, "puzzle": duplicated, "level": level, "codes": ["BAD_OPTIONS"], "field": "o"})
        var absent: Dictionary = base.duplicate(true)
        absent["o"] = [answer + 9, answer + 1, answer + 5, answer + 3]
        cases.append({"name": "%s: unsorted o without the answer" % rule_id, "puzzle": absent, "level": level, "codes": ["ANSWER_NOT_IN_OPTIONS"], "field": "o"})
        var rule: Dictionary = base["rule"]
        for param_name in rule.keys():
            if param_name == "id":
                continue
            var floated: Dictionary = base.duplicate(true)
            var floated_rule: Dictionary = floated["rule"]
            floated_rule[param_name] = float(rule[param_name])
            cases.append({"name": "%s: float parameter %s" % [rule_id, param_name], "puzzle": floated, "level": level, "codes": ["NON_INTEGER_PARAM"], "field": "rule.%s" % param_name})
        for key in P3_KEYS:
            var missing: Dictionary = base.duplicate(true)
            missing.erase(key)
            cases.append({"name": "%s: missing key %s" % [rule_id, key], "puzzle": missing, "level": level, "codes": ["MISSING_KEY"], "field": key})
    return cases


## Runs one defect case through all functions. Returns "" when the defect is reported
## with the expected code and field, no result is changed by the call, and the puzzle is unchanged.
func _p11_defect_problem(defect: Dictionary, stats: Dictionary) -> String:
    var puzzle: Dictionary = defect["puzzle"]
    var level: String = defect["level"]
    var expected_text: String = var_to_str(puzzle)
    var results: Dictionary = _p11_run_puzzle(puzzle, level, false, stats)
    if var_to_str(puzzle) != expected_text:
        return "%s: the puzzle changed" % defect["name"]
    var issues: Array = results["validate_puzzle"]
    var expected_codes: Array = defect["codes"]
    if _p3_codes(issues) != expected_codes:
        return "%s: expected %s, got [%s]" % [defect["name"], str(expected_codes), _p3_format_issues(issues)]
    for issue in issues:
        if str(issue.get("field", "")) != str(defect["field"]):
            return "%s: expected field '%s', got [%s]" % [defect["name"], str(defect["field"]), _p3_format_issues(issues)]
    var field: String = defect["field"]
    if field.begins_with("rule."):
        var rule: Dictionary = puzzle["rule"]
        if typeof(rule[field.trim_prefix("rule.")]) != TYPE_FLOAT:
            return "%s: the float parameter is no longer a float" % defect["name"]
        var next_result: Dictionary = results["compute_next_term"]
        if next_result["ok"] or _p3_codes(next_result.get("errors", [])) != ["NON_INTEGER_PARAM"]:
            return "%s: compute_next_term did not report NON_INTEGER_PARAM only" % defect["name"]
        if _p3_codes(results["check_terms_follow_rule"]) != ["NON_INTEGER_PARAM"]:
            return "%s: check_terms_follow_rule did not report NON_INTEGER_PARAM only" % defect["name"]
        if int(results["rubric_rating"]) != -1:
            return "%s: rubric_rating did not return -1" % defect["name"]
    elif defect["codes"] == ["MISSING_KEY"]:
        if puzzle.has(field):
            return "%s: the missing key was filled in" % defect["name"]
    else:
        var options: Array = puzzle["o"]
        var original_options: Array = []
        original_options.append_array(options)
        var sorted_options: Array = original_options.duplicate()
        sorted_options.sort()
        if original_options == sorted_options:
            return "%s: test input is not unsorted" % defect["name"]
    return ""


## The comparison harness must detect each kind of change. Returns "" when it does.
func _p11_harness_problem() -> String:
    var gen: RandomNumberGenerator = RandomNumberGenerator.new()
    gen.seed = TEST_SEED
    var base: Dictionary = _p3_make_puzzle("add", "beginner", gen)
    base["o"] = [int(base["a"]) + 3, int(base["a"]) - 1, int(base["a"]) + 7, int(base["a"])]
    var base_rule: Dictionary = base["rule"]
    base_rule["n"] = 2.0
    var untouched: Dictionary = _p11_snapshot(base)
    if not _p11_changed(base, untouched).is_empty():
        return "an unchanged puzzle was reported as changed"
    if _p11_same(2, 2.0) or _p11_same([1, [2]], [1, [2.0]]) or _p11_same({"a": [1]}, {"a": [2]}):
        return "_p11_same ignored a type or nested difference"
    var sabotage: Array[String] = ["sort o", "erase key", "append to terms", "normalize float parameter", "nested change", "reorder keys"]
    for kind in sabotage:
        var victim: Dictionary = base.duplicate(true)
        var snapshot: Dictionary = _p11_snapshot(victim)
        match kind:
            "sort o":
                var victim_options: Array = victim["o"]
                victim_options.sort()
            "erase key":
                victim.erase("hint")
            "append to terms":
                var victim_terms: Array = victim["terms"]
                victim_terms.append(1)
            "normalize float parameter":
                var victim_rule: Dictionary = victim["rule"]
                victim_rule["n"] = int(victim_rule["n"])
            "nested change":
                var nested_rule: Dictionary = victim["rule"]
                nested_rule["id"] = "sub"
            "reorder keys":
                var held: Variant = victim["q"]
                victim.erase("q")
                victim["q"] = held
        if _p11_changed(victim, snapshot).is_empty():
            return "the harness did not detect: %s" % kind
    var shared_result: Dictionary = {}
    var original_result: Array = [1]
    shared_result["errors"] = original_result
    var result_snapshot: Dictionary = _p11_snapshot(shared_result)
    original_result.append(2)
    if _p11_changed(shared_result, result_snapshot).is_empty():
        return "the harness did not detect a change inside a nested array"
    return ""


## Runs every function on the shipped bank's own constant data (no copies), then checks `BANK`.
func _p11_shipped_problem(stats: Dictionary) -> String:
    var count: int = 0
    for level in PuzzleBank.LEVELS:
        var pool: Array = PuzzleBank.BANK[level]
        for puzzle in pool:
            _p11_run_puzzle(puzzle, level, true, stats)
            count += 1
    _p11_check_call("validate_bank", [PuzzleBank.BANK, PuzzleBank.PUZZLES_PER_LEVEL], true, stats)
    _p11_check_call("validate_bank", [PuzzleBank.BANK, 1], true, stats)
    var default_before: String = var_to_str(PuzzleBank.validate_bank())
    var default_after: String = var_to_str(PuzzleBank.validate_bank())
    if default_before != default_after:
        return "validate_bank() with its default arguments gave different results on two calls"
    if count == 0:
        return "the shipped bank has no puzzles"
    return ""


## Property 11: Validation, linting and rating are read-only. Validates: Requirements 3.15.
## Each of the seven functions runs twice on generated valid and invalid puzzles (and banks for
## validate_bank). Each argument is compared before and after by var_to_str text and by a
## recursive comparison with an independent deep copy. The three named defects must be reported
## and left unchanged, and BANK must be identical before and after the full run.
func test_property_11_read_only() -> void:
    var bank_before: Dictionary = _p11_snapshot(PuzzleBank.BANK)
    var stats: Dictionary = {"whole": "", "classification": "", "puzzles": 0, "banks": 0, "bank_problem": ""}
    for function_name in P11_FUNCTIONS:
        stats[function_name] = {"calls": 0, "valid": 0, "invalid": 0, "problem": ""}

    var harness_problem: String = _p11_harness_problem()
    check("Property 11 comparison harness detects a sort, an erased key, an append, a normalized float, a nested change and a reordered key", harness_problem.is_empty(), harness_problem)

    var lengths_seen: Dictionary = {}
    var levels_seen: Dictionary = {}
    var rules_seen: Dictionary = {}
    var families_seen: Dictionary = {}
    var generated: int = 0
    var mutated: int = 0
    for rule_id in P3_RULE_IDS:
        for iteration in range(ITERATIONS):
            var seed_value: int = rng.randi()
            var gen: RandomNumberGenerator = RandomNumberGenerator.new()
            gen.seed = seed_value
            var level: String = PuzzleBank.LEVELS[gen.randi_range(0, PuzzleBank.LEVELS.size() - 1)]
            var edge_made: Dictionary = _p10_make_puzzle(rule_id, level, gen, {"fallbacks": 0})
            var edge_puzzle: Dictionary = edge_made["puzzle"]
            var edge_results: Dictionary = _p11_run_puzzle(edge_puzzle, level, true, stats)
            var base: Dictionary = _p3_make_puzzle(rule_id, level, gen)
            var base_results: Dictionary = _p11_run_puzzle(base, level, true, stats)
            generated += 2
            for results in [edge_results, base_results]:
                if not Array(results["validate_puzzle"]).is_empty() and str(stats["classification"]).is_empty():
                    stats["classification"] = "seed %d: a generated valid puzzle was rejected: %s" % [seed_value, _p3_format_issues(results["validate_puzzle"])]
            lengths_seen[Array(base["terms"]).size()] = true
            levels_seen[level] = true
            rules_seen[rule_id] = true
            var cases: Array = _p3_mutations(base, level, gen)
            for pick in range(P11_MUTATIONS_PER_PUZZLE):
                var picked: Dictionary = cases[gen.randi_range(0, cases.size() - 1)]
                var expected: Array = picked["expected"]
                var mutated_results: Dictionary = _p11_run_puzzle(picked["puzzle"], picked["level"], expected.is_empty(), stats)
                var reported: bool = not Array(mutated_results["validate_puzzle"]).is_empty()
                if reported == expected.is_empty() and str(stats["classification"]).is_empty():
                    stats["classification"] = "seed %d, %s: expected %s, got [%s]" % [seed_value, picked["name"], str(expected), _p3_format_issues(mutated_results["validate_puzzle"])]
                families_seen[picked["family"]] = true
                mutated += 1

    for iteration in range(P11_BANK_ITERATIONS):
        var bank_gen: RandomNumberGenerator = RandomNumberGenerator.new()
        bank_gen.seed = rng.randi()
        for variant in _p11_bank_variants(bank_gen):
            var found: Array = _p11_check_call("validate_bank", [variant["bank"], variant["min"]], variant["valid"], stats)
            stats["banks"] = int(stats["banks"]) + 1
            if found.is_empty() != bool(variant["valid"]) and str(stats["bank_problem"]).is_empty():
                stats["bank_problem"] = "bank variant '%s': expected valid=%s, got [%s]" % [variant["name"], str(variant["valid"]), _p3_format_issues(found)]

    var defect_gen: RandomNumberGenerator = RandomNumberGenerator.new()
    defect_gen.seed = rng.randi()
    var defect_problems: Dictionary = {"unsorted o": "", "float parameter": "", "missing key": ""}
    var defect_counts: Dictionary = {"unsorted o": 0, "float parameter": 0, "missing key": 0}
    for defect in _p11_defect_cases(defect_gen):
        var defect_name: String = str(defect["name"])
        var defect_kind: String = "unsorted o"
        if "float parameter" in defect_name:
            defect_kind = "float parameter"
        elif "missing key" in defect_name:
            defect_kind = "missing key"
        defect_counts[defect_kind] = int(defect_counts[defect_kind]) + 1
        var defect_problem: String = _p11_defect_problem(defect, stats)
        if not defect_problem.is_empty() and str(defect_problems[defect_kind]).is_empty():
            defect_problems[defect_kind] = defect_problem

    var shipped_problem: String = _p11_shipped_problem(stats)

    for function_name in P11_FUNCTIONS:
        var record: Dictionary = stats[function_name]
        var problem: String = str(record["problem"])
        if problem.is_empty() and (int(record["valid"]) == 0 or int(record["invalid"]) == 0):
            problem = "inputs not covered: %d valid, %d invalid" % [int(record["valid"]), int(record["invalid"])]
        check(
            "Property 11 %s leaves its arguments unchanged, repeats its result and shares no storage with it (%d calls: %d valid inputs, %d invalid inputs)" % [function_name, int(record["calls"]), int(record["valid"]), int(record["invalid"])],
            problem.is_empty(),
            problem,
        )
    check("Property 11 a puzzle is unchanged after all six puzzle-level calls", str(stats["whole"]).is_empty() and int(stats["puzzles"]) > 0, str(stats["whole"]))
    check("Property 11 generated valid puzzles are accepted and mutated puzzles are rejected as expected (%d valid, %d mutated)" % [generated, mutated], str(stats["classification"]).is_empty(), str(stats["classification"]))
    check("Property 11 bank variants are classified as expected (%d banks)" % int(stats["banks"]), str(stats["bank_problem"]).is_empty() and int(stats["banks"]) > 0, str(stats["bank_problem"]))
    for kind in ["unsorted o", "float parameter", "missing key"]:
        check(
            "Property 11 defect '%s' is reported and the puzzle is left unchanged (%d cases)" % [kind, int(defect_counts[kind])],
            str(defect_problems[kind]).is_empty() and int(defect_counts[kind]) > 0,
            str(defect_problems[kind]),
        )
    check("Property 11 shipped bank: every function runs on the constant data and validate_bank() repeats", shipped_problem.is_empty(), shipped_problem)
    var bank_after_problem: String = _p11_changed(PuzzleBank.BANK, bank_before)
    check("Property 11 BANK is identical before and after the full run (var_to_str and deep copy)", bank_after_problem.is_empty(), bank_after_problem)

    var coverage_problem: String = ""
    if lengths_seen.size() != PuzzleBank.MAX_TERMS - PuzzleBank.MIN_TERMS + 1:
        coverage_problem = "term counts seen: %s" % str(lengths_seen.keys())
    elif levels_seen.size() != PuzzleBank.LEVELS.size():
        coverage_problem = "levels seen: %s" % str(levels_seen.keys())
    elif rules_seen.size() != P3_RULE_IDS.size():
        coverage_problem = "rules seen: %s" % str(rules_seen.keys())
    elif families_seen.size() != P3_FAMILIES.size():
        coverage_problem = "mutation families seen: %s" % str(families_seen.keys())
    check("Property 11 generator coverage (4 to 8 terms, all levels, all ten rules, all %d mutation families)" % P3_FAMILIES.size(), coverage_problem.is_empty(), coverage_problem)

    var total_calls: int = 0
    for function_name in P11_FUNCTIONS:
        total_calls += int(Dictionary(stats[function_name])["calls"])
    print("Property 11: %d puzzles, %d bank variants, %d defect cases, %d production calls (each run twice)" % [int(stats["puzzles"]), int(stats["banks"]), int(defect_counts["unsorted o"]) + int(defect_counts["float parameter"]) + int(defect_counts["missing key"]), total_calls])


const P12_HINT_FIELDS: Array[String] = ["hint", "hint_sw"]
const P12_PARAM_NAMES: Array[String] = ["n", "first", "delta", "m", "x", "y"]
const P12_LINT_CODES: Array[String] = ["HINT_CONTAINS_ANSWER", "HINT_MISSING_PARAM"]

# Literal list of every validation error code in the design (design.md, "Error codes").
const P12_VALIDATION_CODES: Array[String] = [
    "UNKNOWN_LEVEL", "MISSING_KEY", "UNKNOWN_KEY", "WRONG_TYPE", "MALFORMED_TERMS", "BAD_OPTIONS",
    "ANSWER_NOT_IN_OPTIONS", "RATING_OUT_OF_BAND", "UNKNOWN_RULE", "MISSING_PARAM", "EXTRA_PARAM",
    "NON_INTEGER_PARAM", "PARAM_OUT_OF_RANGE", "TERMS_BREAK_RULE", "NEXT_TERM_INVALID", "ANSWER_MISMATCH",
    "BAD_HINT", "Q_MISMATCH", "DUPLICATE_TERMS", "TOO_FEW_PUZZLES", "TOO_MANY_PUZZLES", "BAD_BANK",
]

# Both validation errors and lint warnings carry exactly these five keys.
const P12_ISSUE_KEYS: Array = ["code", "field", "index", "level", "message"]

const P12_FAMILIES: Array[String] = [
    "clean",
    "answer in both hints",
    "answer in hint only",
    "answer in hint_sw only",
    "missing parameters in both hints",
    "one parameter missing",
    "missing parameters in hint_sw only",
    "answer and missing parameters",
    "float parameter",
    "wrong answer, clean hints",
    "wrong answer, options unchanged, clean hints",
    "wrong answer, hints state it",
    "wrong answer, hints state the computed answer",
    "empty hint and hint_sw states the answer",
    "non-string hint_sw and hint states the answer",
    "q mismatch, hints state the answer",
    "rating out of band, hints state the answer",
    "mutation, clean hints",
    "mutation, hints state the answer",
]

const P12_CLEAN_EN: String = "Look at the pattern."
const P12_CLEAN_SW: String = "Angalia mfuatano."
const P12_ATTEMPTS: int = 40
const P12_MUTATIONS_PER_PUZZLE: int = 4
const P12_BANK_ITERATIONS: int = 30
const P12_BANK_PER_LEVEL: int = 3


## Integer rule parameters of `rule`, by name. Non-integer values and non-Dictionary rules give none.
func _p12_param_dict(rule: Variant) -> Dictionary:
    var found: Dictionary = {}
    if typeof(rule) != TYPE_DICTIONARY:
        return found
    var rule_dict: Dictionary = rule
    for param_name in P12_PARAM_NAMES:
        if rule_dict.has(param_name) and typeof(rule_dict[param_name]) == TYPE_INT:
            found[param_name] = int(rule_dict[param_name])
    return found


## Parameter values of a puzzle's rule, in P12_PARAM_NAMES order.
func _p12_params(puzzle: Dictionary) -> Array:
    var values: Array = []
    var by_name: Dictionary = _p12_param_dict(puzzle.get("rule"))
    for param_name in P12_PARAM_NAMES:
        if by_name.has(param_name):
            values.append(int(by_name[param_name]))
    return values


## Hint text that shows exactly the integers in `numbers` and no other digit.
func _p12_hint_text(numbers: Array, english: bool, style: int) -> String:
    if numbers.is_empty():
        return P12_CLEAN_EN if english else P12_CLEAN_SW
    var parts: PackedStringArray = PackedStringArray()
    for number in numbers:
        parts.append(str(number))
    var joined: String = ", ".join(parts)
    var pattern: String
    if english:
        pattern = ["Look at the numbers %s in the pattern.", "%s is the key.", "The key numbers: %s."][style % 3]
    else:
        pattern = ["Angalia namba %s kwenye mfuatano.", "%s ni muhimu.", "Namba muhimu: %s."][style % 3]
    return pattern % joined


## Copy of `puzzle` whose hints show the numbers in `placed` ({"hint": Array, "hint_sw": Array}).
func _p12_with_hints(puzzle: Dictionary, placed: Dictionary, gen: RandomNumberGenerator) -> Dictionary:
    var copy: Dictionary = puzzle.duplicate(true)
    copy["hint"] = _p12_hint_text(placed["hint"], true, gen.randi_range(0, 2))
    copy["hint_sw"] = _p12_hint_text(placed["hint_sw"], false, gen.randi_range(0, 2))
    return copy


## Expected lint warnings as sorted "field:code" strings. Computed from the numbers that were
## written into each hint (`placed`, null for a hint the case does not lint), the puzzle's `a`
## and the integer rule parameters. It never scans hint text.
func _p12_expected_lint(puzzle: Dictionary, placed: Dictionary) -> Array:
    var pairs: Array = []
    var answer: Variant = puzzle.get("a")
    var params: Dictionary = _p12_param_dict(puzzle.get("rule"))
    for field in P12_HINT_FIELDS:
        var numbers: Variant = placed[field]
        if numbers == null:
            continue
        var written: Array = numbers
        # v2 (requirements 13.9, design "Hint lint policy v2" (a)): the answer is reported only when it
        # is written more often than the number of rule parameters that equal it.
        if typeof(answer) == TYPE_INT:
            var written_count: int = 0
            for number in written:
                if int(number) == int(answer):
                    written_count += 1
            var allowed_count: int = 0
            for param_name in P12_PARAM_NAMES:
                if params.has(param_name) and int(params[param_name]) == int(answer):
                    allowed_count += 1
            if written_count > allowed_count:
                pairs.append("%s:HINT_CONTAINS_ANSWER" % field)
        for param_name in P12_PARAM_NAMES:
            if params.has(param_name) and not written.has(int(params[param_name])):
                pairs.append("%s:HINT_MISSING_PARAM" % field)
    pairs.sort()
    return pairs


func _p12_pairs(warnings: Array) -> Array:
    var pairs: Array = []
    for warning in warnings:
        pairs.append("%s:%s" % [str(warning.get("field", "")), str(warning.get("code", ""))])
    pairs.sort()
    return pairs


## A valid puzzle whose answer is not one of its rule parameters, so a hint can show every
## parameter without showing the answer.
func _p12_make_base(rule_id: String, level: String, gen: RandomNumberGenerator) -> Dictionary:
    var base: Dictionary = {}
    for attempt in range(P12_ATTEMPTS):
        base = _p3_make_puzzle(rule_id, level, gen)
        if not _p12_params(base).has(int(base["a"])):
            break
    return base


## Copy of `base` with a wrong answer. When `fix_options` is true the options contain the wrong
## answer instead of the right one, so only the answer is wrong.
func _p12_wrong_variant(base: Dictionary, fix_options: bool, gen: RandomNumberGenerator) -> Dictionary:
    var answer: int = base["a"]
    var params: Array = _p12_params(base)
    var wrong: int = answer + 11
    for attempt in range(P12_ATTEMPTS):
        var offset: int = gen.randi_range(11, 16)
        wrong = answer + (offset if gen.randi_range(0, 1) == 0 else -offset)
        if not params.has(wrong):
            break
    var copy: Dictionary = base.duplicate(true)
    copy["a"] = wrong
    if fix_options:
        var options: Array = copy["o"]
        options[options.find(answer)] = wrong
    return copy


func _p12_case(family: String, case_name: String, puzzle: Dictionary, level: String, validation: Array, placed: Dictionary, must_be_clean: bool = false) -> Dictionary:
    var expected_validation: Array = validation.duplicate()
    expected_validation.sort()
    return {
        "family": family,
        "name": case_name,
        "puzzle": puzzle,
        "level": level,
        "validation": expected_validation,
        "lint": _p12_expected_lint(puzzle, placed),
        "must_be_clean": must_be_clean,
    }


## All cases for one generated base puzzle. Validation expectations are literal code lists.
func _p12_cases_for(rule_id: String, level: String, parity: int, gen: RandomNumberGenerator) -> Array:
    var base: Dictionary = _p12_make_base(rule_id, level, gen)
    var answer: int = base["a"]
    var params: Array = _p12_params(base)
    var with_answer: Array = params.duplicate()
    with_answer.append(answer)
    var cases: Array = []

    var clean: Dictionary = {"hint": params, "hint_sw": params}
    cases.append(_p12_case("clean", rule_id, _p12_with_hints(base, clean, gen), level, [], clean, true))

    var both: Dictionary = {"hint": with_answer, "hint_sw": with_answer}
    cases.append(_p12_case("answer in both hints", rule_id, _p12_with_hints(base, both, gen), level, [], both))
    var only_hint: Dictionary = {"hint": with_answer, "hint_sw": params}
    cases.append(_p12_case("answer in hint only", rule_id, _p12_with_hints(base, only_hint, gen), level, [], only_hint))
    var only_sw: Dictionary = {"hint": params, "hint_sw": with_answer}
    cases.append(_p12_case("answer in hint_sw only", rule_id, _p12_with_hints(base, only_sw, gen), level, [], only_sw))

    var nothing: Dictionary = {"hint": [], "hint_sw": []}
    cases.append(_p12_case("missing parameters in both hints", rule_id, _p12_with_hints(base, nothing, gen), level, [], nothing))
    var short: Array = []
    for value in params:
        if value != params[0]:
            short.append(value)
    var one_missing: Dictionary = {"hint": short if not params.is_empty() else params, "hint_sw": params}
    cases.append(_p12_case("one parameter missing", rule_id, _p12_with_hints(base, one_missing, gen), level, [], one_missing))
    var sw_empty: Dictionary = {"hint": params, "hint_sw": []}
    cases.append(_p12_case("missing parameters in hint_sw only", rule_id, _p12_with_hints(base, sw_empty, gen), level, [], sw_empty))
    var only_answer: Dictionary = {"hint": [answer], "hint_sw": [answer]}
    cases.append(_p12_case("answer and missing parameters", rule_id, _p12_with_hints(base, only_answer, gen), level, [], only_answer))

    var rule: Dictionary = base["rule"]
    if rule.size() > 1:
        var floated: Dictionary = _p12_with_hints(base, clean, gen)
        var floated_rule: Dictionary = floated["rule"]
        var float_name: String = ""
        for key in rule.keys():
            if key != "id":
                float_name = str(key)
        floated_rule[float_name] = float(rule[float_name])
        cases.append(_p12_case("float parameter", rule_id, floated, level, ["NON_INTEGER_PARAM"], clean))

    var wrong_fixed: Dictionary = _p12_wrong_variant(base, true, gen)
    var wrong_answer: int = wrong_fixed["a"]
    var wrong_clean: Dictionary = {"hint": params, "hint_sw": params}
    cases.append(_p12_case("wrong answer, clean hints", rule_id, _p12_with_hints(wrong_fixed, wrong_clean, gen), level, ["ANSWER_MISMATCH"], wrong_clean, true))
    var wrong_loose: Dictionary = _p12_wrong_variant(base, false, gen)
    cases.append(_p12_case("wrong answer, options unchanged, clean hints", rule_id, _p12_with_hints(wrong_loose, wrong_clean, gen), level, ["ANSWER_MISMATCH", "ANSWER_NOT_IN_OPTIONS"], wrong_clean, true))
    var wrong_states: Array = params.duplicate()
    wrong_states.append(wrong_answer)
    var states: Dictionary = {"hint": wrong_states, "hint_sw": wrong_states}
    cases.append(_p12_case("wrong answer, hints state it", rule_id, _p12_with_hints(wrong_fixed, states, gen), level, ["ANSWER_MISMATCH"], states))
    var computed: Dictionary = {"hint": with_answer, "hint_sw": with_answer}
    cases.append(_p12_case("wrong answer, hints state the computed answer", rule_id, _p12_with_hints(wrong_fixed, computed, gen), level, ["ANSWER_MISMATCH"], computed))

    var empty_hint: Dictionary = _p12_with_hints(base, only_sw, gen)
    empty_hint["hint"] = ""
    var empty_placed: Dictionary = {"hint": null, "hint_sw": with_answer}
    cases.append(_p12_case("empty hint and hint_sw states the answer", rule_id, empty_hint, level, ["BAD_HINT"], empty_placed))
    var bad_sw: Dictionary = _p12_with_hints(base, only_hint, gen)
    bad_sw["hint_sw"] = [5, null, 2.5, true][gen.randi_range(0, 3)]
    var bad_placed: Dictionary = {"hint": with_answer, "hint_sw": null}
    cases.append(_p12_case("non-string hint_sw and hint states the answer", rule_id, bad_sw, level, ["BAD_HINT"], bad_placed))

    var q_broken: Dictionary = _p12_with_hints(base, both, gen)
    q_broken["q"] = str(q_broken["q"]) + "x"
    cases.append(_p12_case("q mismatch, hints state the answer", rule_id, q_broken, level, ["Q_MISMATCH"], both))
    var band: Array = P3_BANDS[level]
    var rated: Dictionary = _p12_with_hints(base, both, gen)
    rated["d"] = int(band[1]) + 1
    cases.append(_p12_case("rating out of band, hints state the answer", rule_id, rated, level, ["RATING_OUT_OF_BAND"], both))

    # Mutations of the whole puzzle (when parity is 0 or 1), hints clean or stating the answer. The expected validation
    # codes are the ones the Property 3 generator defines. The expected lint list is recomputed
    # from the mutated puzzle's own `a` and parameters.
    if parity < 0:
        return cases
    var mutation_placed: Dictionary = clean if parity == 0 else both
    var mutation_base: Dictionary = _p12_with_hints(base, mutation_placed, gen)
    var mutations: Array = _p3_mutations(mutation_base, level, gen)
    for pick in range(P12_MUTATIONS_PER_PUZZLE):
        var picked: Dictionary = mutations[gen.randi_range(0, mutations.size() - 1)]
        while picked["family"] == "hints":
            picked = mutations[gen.randi_range(0, mutations.size() - 1)]
        var picked_placed: Dictionary = mutation_placed.duplicate()
        for field in P12_HINT_FIELDS:
            if picked["name"] == "remove " + field:
                picked_placed[field] = null
        var family: String = "mutation, clean hints" if parity == 0 else "mutation, hints state the answer"
        cases.append(_p12_case(family, "%s: %s" % [rule_id, picked["name"]], picked["puzzle"], picked["level"], picked["expected"], picked_placed))
    return cases


## Returns "" when every code in `validation` is a literal validation code, every code in
## `warnings` is a literal HINT_ code, and every entry has the five documented keys.
func _p12_output_problem(validation: Array, warnings: Array) -> String:
    for issue in validation:
        var code: String = str(issue.get("code", ""))
        if code.begins_with("HINT_"):
            return "validate output has the lint code %s" % code
        if not P12_VALIDATION_CODES.has(code):
            return "validate output has the unknown code '%s'" % code
        var keys: Array = issue.keys()
        keys.sort()
        if keys != P12_ISSUE_KEYS:
            return "validation error keys are %s" % str(keys)
    for warning in warnings:
        var warning_code: String = str(warning.get("code", ""))
        if not warning_code.begins_with("HINT_"):
            return "lint output has the non-HINT_ code '%s'" % warning_code
        if not P12_LINT_CODES.has(warning_code):
            return "lint output has the unknown code '%s'" % warning_code
        if P12_VALIDATION_CODES.has(warning_code):
            return "lint output has the validation code %s" % warning_code
        var warning_keys: Array = warning.keys()
        warning_keys.sort()
        if warning_keys != P12_ISSUE_KEYS:
            return "lint warning keys are %s" % str(warning_keys)
        if not P12_HINT_FIELDS.has(str(warning.get("field", ""))) or str(warning.get("level", "x")) != "" or int(warning.get("index", 0)) != -1:
            return "lint warning has field/level/index %s/%s/%s" % [str(warning.get("field", "")), str(warning.get("level", "")), str(warning.get("index", ""))]
    return ""


func _p12_hints_are_text(puzzle: Dictionary) -> bool:
    for field in P12_HINT_FIELDS:
        if typeof(puzzle.get(field)) != TYPE_STRING or str(puzzle[field]).strip_edges().is_empty():
            return false
    return true


## Changing only hint text must not change validation. Changing only fields that lint does not
## read (terms, o, q, d, an extra key) must not change lint. Returns "" when both hold.
func _p12_independence_problem(puzzle: Dictionary, level: String, validation: Array, warnings: Array) -> String:
    var validation_text: String = var_to_str(validation)
    if _p12_hints_are_text(puzzle):
        var answer: Variant = puzzle.get("a")
        var dirty_en: String = "The answer is %d." % int(answer) if typeof(answer) == TYPE_INT else "Look at 7 and 8."
        var dirty_sw: String = "Jibu ni %d." % int(answer) if typeof(answer) == TYPE_INT else "Angalia 7 na 8."
        var variants: Array = [[P12_CLEAN_EN, P12_CLEAN_SW], [dirty_en, dirty_sw], [dirty_en, P12_CLEAN_SW]]
        for variant in variants:
            var hinted: Dictionary = puzzle.duplicate(true)
            hinted["hint"] = variant[0]
            hinted["hint_sw"] = variant[1]
            if var_to_str(PuzzleBank.validate_puzzle(hinted, level)) != validation_text:
                return "validation changed when only the hint text changed to %s" % str(variant)
    var warnings_text: String = var_to_str(warnings)
    var rewritten: Dictionary = puzzle.duplicate(true)
    rewritten["terms"] = []
    rewritten["o"] = []
    rewritten["q"] = ""
    rewritten["d"] = 99
    rewritten["p12_extra"] = 1
    if var_to_str(PuzzleBank.lint_hints(rewritten)) != warnings_text:
        return "lint changed when only terms, o, q, d and an extra key changed"
    return ""


func _p12_note(stats: Dictionary, slot: String, problem: String) -> void:
    if not problem.is_empty() and str(stats[slot]).is_empty():
        stats[slot] = problem


## Runs validate_puzzle and lint_hints (each twice) on one case and records every finding in `stats`.
func _p12_run_case(case: Dictionary, stats: Dictionary) -> void:
    var puzzle: Dictionary = case["puzzle"]
    var level: String = case["level"]
    var family: String = case["family"]
    var record: Dictionary = stats["families"][family]
    record["cases"] = int(record["cases"]) + 1
    var before: String = var_to_str(puzzle)
    var validation: Array = PuzzleBank.validate_puzzle(puzzle, level)
    var warnings: Array = PuzzleBank.lint_hints(puzzle)
    var validation_again: Array = PuzzleBank.validate_puzzle(puzzle, level)
    var warnings_again: Array = PuzzleBank.lint_hints(puzzle)
    stats["calls"] = int(stats["calls"]) + 4

    var repeat_problem: String = ""
    if var_to_str(puzzle) != before:
        repeat_problem = "%s: the puzzle changed" % case["name"]
    elif var_to_str(validation) != var_to_str(validation_again) or var_to_str(warnings) != var_to_str(warnings_again):
        repeat_problem = "%s: a second call gave a different result" % case["name"]
    _p12_note(stats, "repeat", repeat_problem)
    _p12_note(stats, "output", _p12_output_problem(validation, warnings))

    var codes: Array = _p3_codes(validation)
    var pairs: Array = _p12_pairs(warnings)
    var expected_codes: Array = case["validation"]
    var expected_pairs: Array = case["lint"]
    var problem: String = ""
    if codes != expected_codes:
        problem = "%s: validation expected %s, got %s [%s]" % [case["name"], str(expected_codes), str(codes), _p3_format_issues(validation)]
    elif pairs != expected_pairs:
        problem = "%s: lint expected %s, got %s [%s]" % [case["name"], str(expected_pairs), str(pairs), _p3_format_issues(warnings)]
    elif bool(case["must_be_clean"]) and not expected_pairs.is_empty():
        problem = "%s: the generator did not make clean hints" % case["name"]
    if not problem.is_empty() and str(record["problem"]).is_empty():
        record["problem"] = problem

    var rule_id: String = "none"
    if typeof(puzzle.get("rule")) == TYPE_DICTIONARY and typeof(Dictionary(puzzle["rule"]).get("id")) == TYPE_STRING:
        rule_id = str(Dictionary(puzzle["rule"])["id"])
    for pair in pairs:
        stats["lint_seen"]["%s|%s" % [rule_id, pair]] = true
    for code in codes:
        stats["validation_seen"][code] = true
    var combination: String = "%s validation, %s lint" % ["with" if not codes.is_empty() else "no", "with" if not pairs.is_empty() else "no"]
    stats["combinations"][combination] = int(stats["combinations"].get(combination, 0)) + 1
    stats["independence_checks"] = int(stats["independence_checks"]) + 1
    _p12_note(stats, "independence", _p12_independence_problem(puzzle, level, validation, warnings))


## Banks of collision-free puzzles (the answer is never a rule parameter), distinct terms per level.
func _p12_make_bank(gen: RandomNumberGenerator, per_level: int) -> Dictionary:
    var bank: Dictionary = {}
    var accepted: Array = []
    for level in PuzzleBank.LEVELS:
        var pool: Array = []
        var seen: Dictionary = {}
        var attempts: int = 0
        while pool.size() < per_level and attempts < 5000:
            attempts += 1
            var rule_id: String = P3_RULE_IDS[gen.randi_range(0, P3_RULE_IDS.size() - 1)]
            var puzzle: Dictionary = _p12_make_base(rule_id, level, gen)
            var key: String = var_to_str(puzzle["terms"])
            if seen.has(key) or _p12_params(puzzle).has(int(puzzle["a"])) or _bank_clash(puzzle, accepted):
                continue
            seen[key] = true
            pool.append(puzzle)
            accepted.append(puzzle)
        bank[level] = pool
    return bank


## Numbers written into a puzzle's hints: the parameters, plus the answer when `dirty`.
func _p12_bank_numbers(puzzle: Dictionary, dirty: bool) -> Array:
    var numbers: Array = _p12_params(puzzle)
    if dirty and typeof(puzzle.get("a")) == TYPE_INT:
        numbers.append(int(puzzle["a"]))
    return numbers


## Deep copy of `bank` in which every puzzle with text hints gets hints showing its parameters,
## plus its answer when `dirty`. Other puzzles and other fields are left as they are.
func _p12_rewrite_bank(bank: Dictionary, dirty: bool, gen: RandomNumberGenerator) -> Dictionary:
    var copy: Dictionary = bank.duplicate(true)
    for level in copy.keys():
        if typeof(copy[level]) != TYPE_ARRAY:
            continue
        var pool: Array = copy[level]
        for index in range(pool.size()):
            if typeof(pool[index]) != TYPE_DICTIONARY:
                continue
            var puzzle: Dictionary = pool[index]
            if not _p12_hints_are_text(puzzle):
                continue
            var numbers: Array = _p12_bank_numbers(puzzle, dirty)
            pool[index] = _p12_with_hints(puzzle, {"hint": numbers, "hint_sw": numbers}, gen)
    return copy


## Validates `bank` and lints every puzzle. `expected_errors` is a list of [code, level, index], or
## null when only the clean-versus-dirty comparison applies. `dirty` says what the hints show.
## Returns the first problem found, or "".
func _p12_bank_problem(name: String, bank: Dictionary, min_per_level: int, expected_errors: Variant, dirty: bool, stats: Dictionary) -> String:
    var before: String = var_to_str(bank)
    var errors: Array = PuzzleBank.validate_bank(bank, min_per_level)
    var errors_again: Array = PuzzleBank.validate_bank(bank, min_per_level)
    stats["bank_calls"] = int(stats["bank_calls"]) + 2
    if var_to_str(bank) != before or var_to_str(errors) != var_to_str(errors_again):
        return "%s: validate_bank changed the bank or gave two different results" % name
    var output_problem: String = _p12_output_problem(errors, [])
    if not output_problem.is_empty():
        return "%s: %s" % [name, output_problem]
    if expected_errors != null:
        var actual: Array = []
        for error in errors:
            actual.append([str(error["code"]), str(error["level"]), int(error["index"])])
        actual.sort()
        var expected: Array = expected_errors
        expected.sort()
        if actual != expected:
            return "%s: validate_bank expected %s, got %s" % [name, str(expected), str(actual)]
    for level in bank.keys():
        if typeof(bank[level]) != TYPE_ARRAY:
            continue
        for puzzle in bank[level]:
            if typeof(puzzle) != TYPE_DICTIONARY:
                continue
            var puzzle_before: String = var_to_str(puzzle)
            var warnings: Array = PuzzleBank.lint_hints(puzzle)
            stats["bank_lint_calls"] = int(stats["bank_lint_calls"]) + 1
            var lint_problem: String = _p12_output_problem([], warnings)
            if not lint_problem.is_empty() or var_to_str(puzzle) != puzzle_before:
                return "%s: lint_hints output or input problem: %s" % [name, lint_problem]
            if not _p12_hints_are_text(puzzle):
                continue
            var numbers: Array = _p12_bank_numbers(puzzle, dirty)
            var expected_pairs: Array = _p12_expected_lint(puzzle, {"hint": numbers, "hint_sw": numbers})
            if _p12_pairs(warnings) != expected_pairs:
                return "%s: lint expected %s, got %s" % [name, str(expected_pairs), str(_p12_pairs(warnings))]
            if not warnings.is_empty():
                stats["bank_puzzles_with_warnings"] = int(stats["bank_puzzles_with_warnings"]) + 1
            else:
                stats["bank_puzzles_clean"] = int(stats["bank_puzzles_clean"]) + 1
    return ""


## Bank scenarios for one iteration. Returns a list of {name, bank, min, errors, dirty}.
func _p12_bank_scenarios(gen: RandomNumberGenerator) -> Array:
    var scenarios: Array = []
    var clean_bank: Dictionary = _p12_rewrite_bank(_p12_make_bank(gen, P12_BANK_PER_LEVEL), false, gen)
    var dirty_bank: Dictionary = _p12_rewrite_bank(clean_bank, true, gen)
    scenarios.append({"name": "clean bank", "bank": clean_bank, "min": P12_BANK_PER_LEVEL, "errors": [], "dirty": false})
    scenarios.append({"name": "hints state the answers, valid math", "bank": dirty_bank, "min": P12_BANK_PER_LEVEL, "errors": [], "dirty": true})
    var level: String = PuzzleBank.LEVELS[gen.randi_range(0, PuzzleBank.LEVELS.size() - 1)]
    var index: int = gen.randi_range(0, P12_BANK_PER_LEVEL - 1)
    var wrong_bank: Dictionary = clean_bank.duplicate(true)
    var wrong_pool: Array = wrong_bank[level]
    var wrong_puzzle: Dictionary = _p12_wrong_variant(wrong_pool[index], true, gen)
    var wrong_numbers: Array = _p12_params(wrong_puzzle)
    wrong_pool[index] = _p12_with_hints(wrong_puzzle, {"hint": wrong_numbers, "hint_sw": wrong_numbers}, gen)
    scenarios.append({"name": "wrong answer, clean hints", "bank": wrong_bank, "min": P12_BANK_PER_LEVEL, "errors": [["ANSWER_MISMATCH", level, index]], "dirty": false})
    var both_bank: Dictionary = dirty_bank.duplicate(true)
    var both_pool: Array = both_bank[level]
    var both_puzzle: Dictionary = _p12_wrong_variant(both_pool[index], true, gen)
    var both_numbers: Array = _p12_bank_numbers(both_puzzle, true)
    both_pool[index] = _p12_with_hints(both_puzzle, {"hint": both_numbers, "hint_sw": both_numbers}, gen)
    scenarios.append({"name": "wrong answer and hints state the answers", "bank": both_bank, "min": P12_BANK_PER_LEVEL, "errors": [["ANSWER_MISMATCH", level, index]], "dirty": true})
    scenarios.append({"name": "too few puzzles, hints state the answers", "bank": dirty_bank, "min": P12_BANK_PER_LEVEL + 1, "errors": [["TOO_FEW_PUZZLES", "beginner", -1], ["TOO_FEW_PUZZLES", "easy", -1], ["TOO_FEW_PUZZLES", "intermediate", -1], ["TOO_FEW_PUZZLES", "advanced", -1], ["TOO_FEW_PUZZLES", "expert", -1]], "dirty": true})
    return scenarios


## Property 12: Lint warnings and validation errors are separate. Validates: Requirements 3.16, 13.1.
## Expected lint results are computed from the numbers written into each hint, expected validation
## results are literal code lists, and validation and lint are compared on the same puzzles.
func test_property_12_lint_validation_separation() -> void:
    var stats: Dictionary = {
        "families": {}, "calls": 0, "bank_calls": 0, "bank_lint_calls": 0,
        "output": "", "repeat": "", "independence": "", "independence_checks": 0,
        "lint_seen": {}, "validation_seen": {}, "combinations": {},
        "bank_puzzles_with_warnings": 0, "bank_puzzles_clean": 0,
    }
    for family in P12_FAMILIES:
        stats["families"][family] = {"cases": 0, "problem": ""}

    # Literal examples on a shipped-style puzzle (3, 6, 12, 24, ? with answer 48, rule mul by 2).
    var example: Dictionary = {"q": "3, 6, 12, 24, ?", "terms": [3, 6, 12, 24], "a": 48, "o": [36, 42, 48, 54], "hint": "Multiply by 2 each time.", "hint_sw": "Zidisha kwa 2 kila mara.", "d": 6, "rule": {"id": "mul", "n": 2}}
    var wrong_example: Dictionary = example.duplicate(true)
    wrong_example["a"] = 50
    wrong_example["o"] = [36, 42, 50, 54]
    var square: Dictionary = {"q": "1, 4, 9, 16, ?", "terms": [1, 4, 9, 16], "a": 25, "o": [20, 24, 25, 36], "hint": "These are square numbers.", "hint_sw": "Hizi ni namba za mraba.", "d": 10, "rule": {"id": "square"}}
    var literal_cases: Array = [
        ["clean", example, "easy", {}, [], []],
        ["answer in hint", example, "easy", {"hint": "Multiply by 2 to get 48."}, [], ["hint:HINT_CONTAINS_ANSWER"]],
        ["answer in hint_sw", example, "easy", {"hint_sw": "Zidisha kwa 2 kupata 48."}, [], ["hint_sw:HINT_CONTAINS_ANSWER"]],
        ["parameter missing from both hints", example, "easy", {"hint": "Multiply each time.", "hint_sw": "Zidisha kila mara."}, [], ["hint:HINT_MISSING_PARAM", "hint_sw:HINT_MISSING_PARAM"]],
        ["answer shown and parameter missing", example, "easy", {"hint": "Multiply to get 48."}, [], ["hint:HINT_CONTAINS_ANSWER", "hint:HINT_MISSING_PARAM"]],
        ["wrong answer, clean hints", wrong_example, "easy", {}, ["ANSWER_MISMATCH"], []],
        ["wrong answer and hint states it", wrong_example, "easy", {"hint": "Multiply by 2 to get 50."}, ["ANSWER_MISMATCH"], ["hint:HINT_CONTAINS_ANSWER"]],
        ["empty hint and hint_sw states the answer", example, "easy", {"hint": "", "hint_sw": "Zidisha kwa 2 kupata 48."}, ["BAD_HINT"], ["hint_sw:HINT_CONTAINS_ANSWER"]],
        ["rule without parameters, clean", square, "intermediate", {}, [], []],
        ["rule without parameters, answer shown", square, "intermediate", {"hint": "These are square numbers, like 25."}, [], ["hint:HINT_CONTAINS_ANSWER"]],
    ]
    var literal_problem: String = ""
    for entry in literal_cases:
        var literal_puzzle: Dictionary = Dictionary(entry[1]).duplicate(true)
        var overrides: Dictionary = entry[3]
        for key in overrides.keys():
            literal_puzzle[key] = overrides[key]
        var literal_validation: Array = PuzzleBank.validate_puzzle(literal_puzzle, str(entry[2]))
        var literal_warnings: Array = PuzzleBank.lint_hints(literal_puzzle)
        var literal_expected_codes: Array = entry[4]
        var literal_expected_pairs: Array = entry[5]
        if _p3_codes(literal_validation) != literal_expected_codes or _p12_pairs(literal_warnings) != literal_expected_pairs:
            literal_problem = "%s: expected validation %s and lint %s, got %s [%s] and %s [%s]" % [entry[0], str(literal_expected_codes), str(literal_expected_pairs), str(_p3_codes(literal_validation)), _p3_format_issues(literal_validation), str(_p12_pairs(literal_warnings)), _p3_format_issues(literal_warnings)]
            break
    check("Property 12 literal examples (clean, answer in hint, answer in hint_sw, missing parameter, wrong answer, both defects, empty hint, rule without parameters) report exact codes (%d examples)" % literal_cases.size(), literal_problem.is_empty(), literal_problem)

    # Reference helper self-check: the expected-lint computation must give these literal lists.
    var helper_problem: String = ""
    var helper_puzzle: Dictionary = {"a": -5, "rule": {"id": "mul_add", "m": 2, "n": 1}}
    if _p12_expected_lint(helper_puzzle, {"hint": [2, 1], "hint_sw": [-5, 2]}) != ["hint_sw:HINT_CONTAINS_ANSWER", "hint_sw:HINT_MISSING_PARAM"]:
        helper_problem = "expected-lint helper gave a wrong list for a negative answer"
    elif _p12_expected_lint(helper_puzzle, {"hint": null, "hint_sw": []}) != ["hint_sw:HINT_MISSING_PARAM", "hint_sw:HINT_MISSING_PARAM"]:
        helper_problem = "expected-lint helper gave a wrong list for missing parameters or a skipped hint"
    elif _p12_hint_text([-5, 2], true, 0) != "Look at the numbers -5, 2 in the pattern.":
        helper_problem = "hint text helper gave a wrong text"
    check("Property 12 reference helpers give the literal expected lists", helper_problem.is_empty(), helper_problem)

    var rules_seen: Dictionary = {}
    var levels_seen: Dictionary = {}
    var total_cases: int = 0
    for rule_id in P3_RULE_IDS:
        for iteration in range(ITERATIONS):
            var gen: RandomNumberGenerator = RandomNumberGenerator.new()
            gen.seed = rng.randi()
            var level: String = PuzzleBank.LEVELS[gen.randi_range(0, PuzzleBank.LEVELS.size() - 1)]
            for case in _p12_cases_for(rule_id, level, (iteration >> 1) % 2 if iteration % 2 == 0 else -1, gen):
                _p12_run_case(case, stats)
                total_cases += 1
            rules_seen[rule_id] = true
            levels_seen[level] = true

    for family in P12_FAMILIES:
        var record: Dictionary = stats["families"][family]
        var family_problem: String = str(record["problem"])
        if family_problem.is_empty() and int(record["cases"]) == 0:
            family_problem = "no cases generated"
        check("Property 12 '%s': validation and lint report exactly the expected codes (%d cases)" % [family, int(record["cases"])], family_problem.is_empty(), family_problem)
    check("Property 12 every code from validate_puzzle is a validation code (no HINT_), every code from lint_hints is HINT_CONTAINS_ANSWER or HINT_MISSING_PARAM, and every entry has the five keys (%d calls)" % int(stats["calls"]), str(stats["output"]).is_empty() and int(stats["calls"]) > 0, str(stats["output"]))
    check("Property 12 both functions leave the puzzle unchanged and repeat their result", str(stats["repeat"]).is_empty(), str(stats["repeat"]))
    check("Property 12 hint text does not change validation, and terms, o, q and d do not change lint (%d puzzles)" % int(stats["independence_checks"]), str(stats["independence"]).is_empty() and int(stats["independence_checks"]) > 0, str(stats["independence"]))

    var combinations: Dictionary = stats["combinations"]
    var combination_problem: String = ""
    for combination in ["no validation, no lint", "no validation, with lint", "with validation, no lint", "with validation, with lint"]:
        if int(combinations.get(combination, 0)) == 0:
            combination_problem = "no case with: %s" % combination
    check("Property 12 all four outcomes occur: neither, lint only, validation only, both %s" % str(combinations), combination_problem.is_empty(), combination_problem)

    var lint_seen: Dictionary = stats["lint_seen"]
    var lint_problem: String = ""
    for rule_id in P3_RULE_IDS:
        for field in P12_HINT_FIELDS:
            if not lint_seen.has("%s|%s:HINT_CONTAINS_ANSWER" % [rule_id, field]):
                lint_problem = "never saw %s:HINT_CONTAINS_ANSWER for rule %s" % [field, rule_id]
            if not Dictionary(P3_PARAM_MINIMUMS[rule_id]).is_empty() and not lint_seen.has("%s|%s:HINT_MISSING_PARAM" % [rule_id, field]):
                lint_problem = "never saw %s:HINT_MISSING_PARAM for rule %s" % [field, rule_id]
    check("Property 12 each lint code is produced for hint and hint_sw under every rule (HINT_MISSING_PARAM for every rule that has parameters)", lint_problem.is_empty(), lint_problem)

    var validation_seen: Dictionary = stats["validation_seen"]
    var seen_codes: Array = validation_seen.keys()
    seen_codes.sort()
    var validation_problem: String = ""
    for code in ["ANSWER_MISMATCH", "ANSWER_NOT_IN_OPTIONS", "BAD_HINT", "Q_MISMATCH", "RATING_OUT_OF_BAND", "NON_INTEGER_PARAM", "MISSING_KEY", "WRONG_TYPE", "MALFORMED_TERMS", "BAD_OPTIONS", "UNKNOWN_KEY"]:
        if not validation_seen.has(code):
            validation_problem = "validation code %s never occurred" % code
    check("Property 12 the validation codes seen include answer, options, hint, q, rating, parameter, key, type and terms errors (%d distinct)" % seen_codes.size(), validation_problem.is_empty(), validation_problem)

    # Banks.
    var bank_stats: Dictionary = stats
    var bank_problems: Dictionary = {}
    var bank_counts: Dictionary = {}
    for iteration in range(P12_BANK_ITERATIONS):
        var bank_gen: RandomNumberGenerator = RandomNumberGenerator.new()
        bank_gen.seed = rng.randi()
        for scenario in _p12_bank_scenarios(bank_gen):
            var scenario_name: String = scenario["name"]
            bank_counts[scenario_name] = int(bank_counts.get(scenario_name, 0)) + 1
            var bank_problem: String = _p12_bank_problem(scenario_name, scenario["bank"], scenario["min"], scenario["errors"], scenario["dirty"], bank_stats)
            if not bank_problem.is_empty() and not bank_problems.has(scenario_name):
                bank_problems[scenario_name] = bank_problem
        # Existing bank variants (valid, too few, duplicates, invalid puzzle, malformed levels) with
        # hints rewritten both ways: validate_bank must give the same result, with no HINT_ code.
        for variant in _p11_bank_variants(bank_gen):
            var variant_name: String = "variant: %s" % variant["name"]
            bank_counts[variant_name] = int(bank_counts.get(variant_name, 0)) + 1
            var clean_variant: Dictionary = _p12_rewrite_bank(variant["bank"], false, bank_gen)
            var dirty_variant: Dictionary = _p12_rewrite_bank(clean_variant, true, bank_gen)
            var variant_problem: String = _p12_bank_problem(variant_name + " (clean hints)", clean_variant, variant["min"], null, false, bank_stats)
            if variant_problem.is_empty():
                variant_problem = _p12_bank_problem(variant_name + " (hints state the answers)", dirty_variant, variant["min"], null, true, bank_stats)
            if variant_problem.is_empty() and var_to_str(PuzzleBank.validate_bank(clean_variant, variant["min"])) != var_to_str(PuzzleBank.validate_bank(dirty_variant, variant["min"])):
                variant_problem = "%s: validate_bank changed when only hint text changed" % variant_name
            if variant_problem.is_empty() and PuzzleBank.validate_bank(clean_variant, variant["min"]).is_empty() != bool(variant["valid"]):
                variant_problem = "%s: expected valid=%s" % [variant_name, str(variant["valid"])]
            if not variant_problem.is_empty() and not bank_problems.has(variant_name):
                bank_problems[variant_name] = variant_problem
    var bank_names: Array = bank_counts.keys()
    bank_names.sort()
    for bank_name in bank_names:
        check("Property 12 bank scenario '%s': validate_bank reports only the expected validation errors and lint reports only HINT_ warnings (%d banks)" % [bank_name, int(bank_counts[bank_name])], not bank_problems.has(bank_name), str(bank_problems.get(bank_name, "")))
    var bank_coverage_problem: String = ""
    if int(stats["bank_puzzles_with_warnings"]) == 0 or int(stats["bank_puzzles_clean"]) == 0:
        bank_coverage_problem = "bank puzzles with warnings: %d, without: %d" % [int(stats["bank_puzzles_with_warnings"]), int(stats["bank_puzzles_clean"])]
    check("Property 12 bank puzzles include both ones with lint warnings (%d) and ones without (%d)" % [int(stats["bank_puzzles_with_warnings"]), int(stats["bank_puzzles_clean"])], bank_coverage_problem.is_empty(), bank_coverage_problem)

    # Shipped bank: only the code prefixes and sets are checked. The count of warnings is not asserted here.
    var shipped_problem: String = ""
    var shipped_before: String = var_to_str(PuzzleBank.BANK)
    var shipped_errors: Array = PuzzleBank.validate_bank()
    shipped_problem = _p12_output_problem(shipped_errors, [])
    var shipped_puzzles: int = 0
    for level in PuzzleBank.LEVELS:
        var pool: Array = PuzzleBank.BANK[level]
        for puzzle in pool:
            shipped_puzzles += 1
            if shipped_problem.is_empty():
                shipped_problem = _p12_output_problem(PuzzleBank.validate_puzzle(puzzle, level), PuzzleBank.lint_hints(puzzle))
    if shipped_problem.is_empty() and var_to_str(PuzzleBank.BANK) != shipped_before:
        shipped_problem = "BANK changed"
    check("Property 12 shipped bank: validate_bank() and validate_puzzle have no HINT_ code and lint_hints has only HINT_ codes (%d puzzles)" % shipped_puzzles, shipped_problem.is_empty() and shipped_puzzles > 0, shipped_problem)

    var coverage_problem: String = ""
    if rules_seen.size() != P3_RULE_IDS.size():
        coverage_problem = "rules seen: %s" % str(rules_seen.keys())
    elif levels_seen.size() != PuzzleBank.LEVELS.size():
        coverage_problem = "levels seen: %s" % str(levels_seen.keys())
    check("Property 12 generator coverage (all ten rules, all five levels)", coverage_problem.is_empty(), coverage_problem)
    print("Property 12: %d puzzle cases, %d bank scenarios, %d puzzle-level production calls, %d validate_bank calls, %d bank lint calls" % [total_cases, bank_counts.size(), int(stats["calls"]), int(stats["bank_calls"]), int(stats["bank_lint_calls"])])


## The known valid puzzle every validator case starts from (3, 6, 12, 24, ? with rule mul by 2).
func _vc_base() -> Dictionary:
    return {"q": "3, 6, 12, 24, ?", "terms": [3, 6, 12, 24], "a": 48, "o": [36, 42, 48, 54], "hint": "Multiply by 2 each time.", "hint_sw": "Zidisha kwa 2 kila mara.", "d": 6, "rule": {"id": "mul", "n": 2}}


## The base puzzle with the given keys replaced. Nothing else changes.
func _vc_with(changes: Dictionary) -> Dictionary:
    var puzzle: Dictionary = _vc_base()
    for key in changes.keys():
        puzzle[key] = changes[key]
    return puzzle


## Validation issues as "CODE field" strings, in the order returned.
func _vc_signature(issues: Array) -> Array:
    var result: Array = []
    for issue in issues:
        result.append("%s %s" % [str(issue["code"]), str(issue["field"])])
    return result


## Bank issues as "CODE level[index] field" strings, in the order returned.
func _vc_bank_signature(issues: Array) -> Array:
    var result: Array = []
    for issue in issues:
        result.append("%s %s[%d] %s" % [str(issue["code"]), str(issue["level"]), int(issue["index"]), str(issue["field"])])
    return result


## A valid bank: `count` puzzles per level, each an `add` by 1 puzzle with its own terms.
## The starts are 10 apart inside a level and 200 apart between levels, so no two puzzles share a run of
## 4 values (v2 near-duplicate rule). The rating is the lowest value of the level's band.
func _vc_make_bank(count: int) -> Dictionary:
    var band_minimums: Dictionary = {"beginner": 1, "easy": 5, "intermediate": 9, "advanced": 13, "expert": 17}
    var bank: Dictionary = {}
    var level_offset: int = 0
    for level in band_minimums.keys():
        var pool: Array = []
        for i in range(count):
            var start: int = level_offset + 10 * i + 1
            pool.append({"q": "%d, %d, %d, %d, ?" % [start, start + 1, start + 2, start + 3], "terms": [start, start + 1, start + 2, start + 3], "a": start + 4, "o": [start + 4, start + 5, start + 6, start + 7], "hint": "Add 1 each time.", "hint_sw": "Ongeza 1 kila mara.", "d": band_minimums[level], "rule": {"id": "add", "n": 1}})
        bank[level] = pool
        level_offset += 200
    return bank


## Validator example tests. Each case changes one thing in a known valid puzzle and asserts the
## exact codes (and fields) listed in the "Validator example tests" table in design.md.
## Validates: Requirements 3.1, 3.2, 3.3, 3.5, 3.6, 3.8, 3.9, 3.10, 3.11, 3.12, 3.13, 3.14, 3.16.
func test_validator_cases() -> void:
    var nine_terms: Array = [3, 6, 12, 24, 48, 96, 192, 384, 768]
    var div_inexact: Dictionary = {"q": "64, 32, 16, 8, ?", "terms": [64, 32, 16, 8], "a": 4, "o": [2, 4, 6, 8], "hint": "Divide by 2 each time.", "hint_sw": "Gawanya kwa 2 kila mara.", "d": 6, "rule": {"id": "div", "n": 5}}

    # Each entry: [name, puzzle, level, expected "CODE field" list].
    var cases: Array = [
        # Valid puzzles: the base, then one per rule id.
        ["valid base puzzle (mul)", _vc_base(), "easy", []],
        ["valid add", {"q": "2, 4, 6, 8, ?", "terms": [2, 4, 6, 8], "a": 10, "o": [9, 10, 12, 14], "hint": "Add 2 each time.", "hint_sw": "Ongeza 2 kila mara.", "d": 2, "rule": {"id": "add", "n": 2}}, "beginner", []],
        ["valid sub", {"q": "100, 90, 80, 70, ?", "terms": [100, 90, 80, 70], "a": 60, "o": [50, 55, 60, 65], "hint": "Subtract 10 each time.", "hint_sw": "Punguza 10 kila mara.", "d": 4, "rule": {"id": "sub", "n": 10}}, "beginner", []],
        ["valid mul", _vc_with({}), "easy", []],
        ["valid div", {"q": "64, 32, 16, 8, ?", "terms": [64, 32, 16, 8], "a": 4, "o": [2, 4, 6, 8], "hint": "Divide by 2 each time.", "hint_sw": "Gawanya kwa 2 kila mara.", "d": 6, "rule": {"id": "div", "n": 2}}, "easy", []],
        ["valid square", {"q": "1, 4, 9, 16, ?", "terms": [1, 4, 9, 16], "a": 25, "o": [20, 24, 25, 36], "hint": "These are square numbers.", "hint_sw": "Hizi ni namba za mraba.", "d": 10, "rule": {"id": "square"}}, "intermediate", []],
        ["valid cube", {"q": "1, 8, 27, 64, ?", "terms": [1, 8, 27, 64], "a": 125, "o": [100, 120, 125, 216], "hint": "These are cube numbers.", "hint_sw": "Hizi ni namba za mchemraba.", "d": 13, "rule": {"id": "cube"}}, "advanced", []],
        ["valid fibonacci", {"q": "1, 1, 2, 3, 5, ?", "terms": [1, 1, 2, 3, 5], "a": 8, "o": [6, 7, 8, 9], "hint": "Add the previous two numbers.", "hint_sw": "Jumlisha namba mbili zilizotangulia.", "d": 9, "rule": {"id": "fibonacci"}}, "intermediate", []],
        ["valid growing_add", {"q": "2, 3, 5, 8, 12, ?", "terms": [2, 3, 5, 8, 12], "a": 17, "o": [15, 16, 17, 18], "hint": "The added amount increases by 1.", "hint_sw": "Kiasi kinachoongezwa huongezeka kwa 1.", "d": 17, "rule": {"id": "growing_add", "first": 1, "delta": 1}}, "expert", []],
        ["valid mul_add (5 terms, the v2 minimum)", {"q": "1, 3, 7, 15, 31, ?", "terms": [1, 3, 7, 15, 31], "a": 63, "o": [61, 63, 65, 127], "hint": "Multiply by 2 then add 1.", "hint_sw": "Zidisha kwa 2 kisha ongeza 1.", "d": 14, "rule": {"id": "mul_add", "m": 2, "n": 1}}, "advanced", []],
        ["valid alt_add", {"q": "1, 3, 6, 8, 11, ?", "terms": [1, 3, 6, 8, 11], "a": 13, "o": [12, 13, 14, 16], "hint": "Add 2, then 3, then 2, then 3.", "hint_sw": "Ongeza 2, kisha 3, kisha 2, kisha 3.", "d": 14, "rule": {"id": "alt_add", "x": 2, "y": 3}}, "advanced", []],
        # Answer and options.
        ["incorrect answer (a and option changed to 50) -> ANSWER_MISMATCH a", _vc_with({"a": 50, "o": [36, 42, 50, 54]}), "easy", ["ANSWER_MISMATCH a"]],
        ["answer not in options -> ANSWER_NOT_IN_OPTIONS o", _vc_with({"o": [36, 42, 50, 54]}), "easy", ["ANSWER_NOT_IN_OPTIONS o"]],
        ["duplicate options -> BAD_OPTIONS o", _vc_with({"o": [36, 36, 48, 54]}), "easy", ["BAD_OPTIONS o"]],
        # Rule structure.
        ["unknown rule id (cubic): UNKNOWN_RULE only, no ANSWER_MISMATCH", _vc_with({"rule": {"id": "cubic", "n": 2}}), "easy", ["UNKNOWN_RULE rule.id"]],
        ["missing rule id -> UNKNOWN_RULE", _vc_with({"rule": {"n": 2}}), "easy", ["UNKNOWN_RULE rule.id"]],
        ["missing parameter -> MISSING_PARAM rule.n", _vc_with({"rule": {"id": "mul"}}), "easy", ["MISSING_PARAM rule.n"]],
        ["extra parameter -> EXTRA_PARAM rule.z", _vc_with({"rule": {"id": "mul", "n": 2, "z": 1}}), "easy", ["EXTRA_PARAM rule.z"]],
        ["extra parameter on square -> EXTRA_PARAM rule.n", _vc_with({"rule": {"id": "square", "n": 1}}), "easy", ["EXTRA_PARAM rule.n"]],
        ["non-integer parameter, float 2.0 -> NON_INTEGER_PARAM rule.n", _vc_with({"rule": {"id": "mul", "n": 2.0}}), "easy", ["NON_INTEGER_PARAM rule.n"]],
        ["non-integer parameter, string \"2\" -> NON_INTEGER_PARAM rule.n", _vc_with({"rule": {"id": "mul", "n": "2"}}), "easy", ["NON_INTEGER_PARAM rule.n"]],
        ["non-integer parameter, bool true -> NON_INTEGER_PARAM rule.n", _vc_with({"rule": {"id": "mul", "n": true}}), "easy", ["NON_INTEGER_PARAM rule.n"]],
        ["parameter out of range, n=1 -> PARAM_OUT_OF_RANGE rule.n", _vc_with({"rule": {"id": "mul", "n": 1}}), "easy", ["PARAM_OUT_OF_RANGE rule.n"]],
        ["parameter out of range, n=5000 -> PARAM_OUT_OF_RANGE rule.n", _vc_with({"rule": {"id": "mul", "n": 5000}}), "easy", ["PARAM_OUT_OF_RANGE rule.n"]],
        # Terms shape.
        ["malformed terms, not an array -> MALFORMED_TERMS terms", _vc_with({"terms": "3, 6, 12, 24"}), "easy", ["MALFORMED_TERMS terms"]],
        ["malformed terms, float item 6.0 -> MALFORMED_TERMS terms[1]", _vc_with({"terms": [3, 6.0, 12, 24]}), "easy", ["MALFORMED_TERMS terms[1]"]],
        ["malformed terms, string item \"6\" -> MALFORMED_TERMS terms[1]", _vc_with({"terms": [3, "6", 12, 24]}), "easy", ["MALFORMED_TERMS terms[1]"]],
        ["malformed terms, null item -> MALFORMED_TERMS terms[1]", _vc_with({"terms": [3, null, 12, 24]}), "easy", ["MALFORMED_TERMS terms[1]"]],
        ["malformed terms, too few (3 items) -> MALFORMED_TERMS terms", _vc_with({"terms": [3, 6, 12]}), "easy", ["MALFORMED_TERMS terms"]],
        ["malformed terms, too many (9 items) -> MALFORMED_TERMS terms", _vc_with({"terms": nine_terms}), "easy", ["MALFORMED_TERMS terms"]],
        ["malformed terms, item out of range (2000000) -> MALFORMED_TERMS terms[3]", _vc_with({"terms": [3, 6, 12, 2000000]}), "easy", ["MALFORMED_TERMS terms[3]"]],
        # Terms against the rule.
        ["terms break the rule ([3, 6, 13, 24], q matches) -> TERMS_BREAK_RULE terms[2] and terms[3]", _vc_with({"q": "3, 6, 13, 24, ?", "terms": [3, 6, 13, 24]}), "easy", ["TERMS_BREAK_RULE terms[2]", "TERMS_BREAK_RULE terms[3]"]],
        ["terms break the rule ([3, 6, 13, 24], q unchanged) -> the same two plus Q_MISMATCH q", _vc_with({"terms": [3, 6, 13, 24]}), "easy", ["TERMS_BREAK_RULE terms[2]", "TERMS_BREAK_RULE terms[3]", "Q_MISMATCH q"]],
        ["inexact next term (div by 5 on [64, 32, 16, 8]) -> TERMS_BREAK_RULE on terms[1..3], then NEXT_TERM_INVALID terms", div_inexact, "easy", ["TERMS_BREAK_RULE terms[1]", "TERMS_BREAK_RULE terms[2]", "TERMS_BREAK_RULE terms[3]", "NEXT_TERM_INVALID terms"]],
        # q, rating and hints.
        ["q changed with valid terms -> Q_MISMATCH q only", _vc_with({"q": "1, 2, 3, 4, ?"}), "easy", ["Q_MISMATCH q"]],
        ["rating out of band (d=9 for beginner) -> RATING_OUT_OF_BAND d", _vc_with({"d": 9}), "beginner", ["RATING_OUT_OF_BAND d"]],
        ["empty hint_sw -> BAD_HINT hint_sw", _vc_with({"hint_sw": ""}), "easy", ["BAD_HINT hint_sw"]],
        ["empty hint -> BAD_HINT hint", _vc_with({"hint": ""}), "easy", ["BAD_HINT hint"]],
    ]
    var missing_key: Dictionary = _vc_base()
    missing_key.erase("d")
    cases.append(["missing key d -> MISSING_KEY d", missing_key, "easy", ["MISSING_KEY d"]])
    cases.append(["unknown key x -> UNKNOWN_KEY x", _vc_with({"x": 1}), "easy", ["UNKNOWN_KEY x"]])

    var ran: int = 0
    for entry in cases:
        var puzzle: Dictionary = entry[1]
        var snapshot: String = var_to_str(puzzle)
        var actual: Array = _vc_signature(PuzzleBank.validate_puzzle(puzzle, str(entry[2])))
        var expected: Array = entry[3]
        var detail: String = "expected %s, got %s" % [str(expected), str(actual)]
        if var_to_str(puzzle) != snapshot:
            detail += " (validate_puzzle changed the puzzle)"
            actual.append("MUTATED")
        check("Validator case %s" % entry[0], actual == expected, detail)
        ran += 1

    # The inexact next term row allows TERMS_BREAK_RULE or NEXT_TERM_INVALID: report the code seen.
    var inexact_codes: Array = []
    for issue in PuzzleBank.validate_puzzle(div_inexact, "easy"):
        inexact_codes.append(str(issue["code"]))
    var allowed_inexact: bool = not inexact_codes.is_empty()
    for code in inexact_codes:
        if code != "TERMS_BREAK_RULE" and code != "NEXT_TERM_INVALID":
            allowed_inexact = false
    check("Validator case inexact next term: every code seen is TERMS_BREAK_RULE or NEXT_TERM_INVALID (seen %s)" % str(inexact_codes), allowed_inexact)
    var inexact_next: Dictionary = PuzzleBank.compute_next_term([64, 32, 16, 8], {"id": "div", "n": 5})
    check("Validator case inexact next term: compute_next_term fails with NEXT_TERM_INVALID", not inexact_next["ok"] and _vc_signature(inexact_next["errors"]) == ["NEXT_TERM_INVALID terms"], str(inexact_next))

    # Issue fields: the level passed in is carried, and puzzle issues have index -1.
    var band_issues: Array = PuzzleBank.validate_puzzle(_vc_with({"d": 9}), "beginner")
    check("Validator case rating out of band carries level beginner and index -1", band_issues.size() == 1 and band_issues[0]["level"] == "beginner" and int(band_issues[0]["index"]) == -1, str(band_issues))

    # The answer comes from terms and rule only. q, hints and options do not change the math.
    var q_changed: Dictionary = _vc_with({"q": "1, 2, 3, 4, ?"})
    var next_with_q: Dictionary = PuzzleBank.compute_next_term(q_changed["terms"], q_changed["rule"])
    check("Validator case q changed: compute_next_term still returns 48", next_with_q["ok"] and int(next_with_q["value"]) == 48, str(next_with_q))
    var replaced: Dictionary = _vc_with({"hint": "Look at the numbers.", "hint_sw": "Angalia namba.", "o": [1, 2, 3, 4]})
    var next_with_replaced: Dictionary = PuzzleBank.compute_next_term(replaced["terms"], replaced["rule"])
    check("Validator case hints and options replaced: compute_next_term still returns 48", next_with_replaced["ok"] and int(next_with_replaced["value"]) == 48, str(next_with_replaced))
    check("Validator case hints and options replaced: only ANSWER_NOT_IN_OPTIONS o is reported, no ANSWER_MISMATCH", _vc_signature(PuzzleBank.validate_puzzle(replaced, "easy")) == ["ANSWER_NOT_IN_OPTIONS o"], str(_vc_signature(PuzzleBank.validate_puzzle(replaced, "easy"))))

    # Bank checks.
    var full_bank: Dictionary = _vc_make_bank(PuzzleBank.PUZZLES_PER_LEVEL)
    check("Validator case bank: the valid helper bank (%d per level) has no errors" % PuzzleBank.PUZZLES_PER_LEVEL, _vc_bank_signature(PuzzleBank.validate_bank(full_bank)).is_empty(), str(_vc_bank_signature(PuzzleBank.validate_bank(full_bank))))
    var short_bank: Dictionary = _vc_make_bank(PuzzleBank.PUZZLES_PER_LEVEL)
    short_bank["easy"].pop_back()
    check("Validator case bank: one level with %d puzzles -> TOO_FEW_PUZZLES easy" % (PuzzleBank.PUZZLES_PER_LEVEL - 1), _vc_bank_signature(PuzzleBank.validate_bank(short_bank)) == ["TOO_FEW_PUZZLES easy[-1] bank"], str(_vc_bank_signature(PuzzleBank.validate_bank(short_bank))))
    var missing_level_bank: Dictionary = _vc_make_bank(PuzzleBank.PUZZLES_PER_LEVEL)
    missing_level_bank.erase("expert")
    check("Validator case bank: a missing level -> BAD_BANK expert", _vc_bank_signature(PuzzleBank.validate_bank(missing_level_bank)) == ["BAD_BANK expert[-1] bank"], str(_vc_bank_signature(PuzzleBank.validate_bank(missing_level_bank))))
    var duplicate_bank: Dictionary = _vc_make_bank(PuzzleBank.PUZZLES_PER_LEVEL)
    duplicate_bank["beginner"][5] = duplicate_bank["beginner"][2].duplicate(true)
    check("Validator case bank: two puzzles with equal terms -> DUPLICATE_TERMS beginner[5]", _vc_bank_signature(PuzzleBank.validate_bank(duplicate_bank)) == ["DUPLICATE_TERMS beginner[5] terms"], str(_vc_bank_signature(PuzzleBank.validate_bank(duplicate_bank))))

    # Hint lint: warnings, not validation errors.
    var answer_hint: Dictionary = _vc_with({"hint": "Multiply by 2 to get 48."})
    check("Validator case hint lint: a hint containing 48 -> HINT_CONTAINS_ANSWER hint (warning only)", _vc_signature(PuzzleBank.lint_hints(answer_hint)) == ["HINT_CONTAINS_ANSWER hint"] and PuzzleBank.validate_puzzle(answer_hint, "easy").is_empty(), str(_vc_signature(PuzzleBank.lint_hints(answer_hint))))
    var missing_param_hint: Dictionary = _vc_with({"hint": "Multiply each time."})
    check("Validator case hint lint: a mul hint without the number 2 -> HINT_MISSING_PARAM hint (warning only)", _vc_signature(PuzzleBank.lint_hints(missing_param_hint)) == ["HINT_MISSING_PARAM hint"] and PuzzleBank.validate_puzzle(missing_param_hint, "easy").is_empty(), str(_vc_signature(PuzzleBank.lint_hints(missing_param_hint))))
    check("Validator case hint lint: the base puzzle has no warnings", PuzzleBank.lint_hints(_vc_base()).is_empty(), str(_vc_signature(PuzzleBank.lint_hints(_vc_base()))))

    # This check is reached only if no earlier call stopped the run.
    check("Validator cases all ran to the end without a script error (%d table cases)" % ran, ran == cases.size() and ran > 0)


## Whitespace-only hint handling (approved decision, design.md "Hint verification" table).
## An empty or whitespace-only hint is BAD_HINT from validate_puzzle and gives no lint warning.
## A non-empty hint is never BAD_HINT and keeps its lint behavior. Expected values are literals.
func test_whitespace_hint_handling() -> void:
    var level := "easy"
    var blank_values: Array = [["empty string", ""], ["single space", " "], ["spaces", "    "], ["tab", "\t"], ["newline", "\n"], ["mixed whitespace", " \t\r\n "]]
    for entry in blank_values:
        var label: String = entry[0]
        var blank: String = entry[1]
        for field in ["hint", "hint_sw"]:
            var puzzle: Dictionary = _vc_with({field: blank})
            var before: String = var_to_str(puzzle)
            var validation: Array = _vc_signature(PuzzleBank.validate_puzzle(puzzle, level))
            var lint: Array = _vc_signature(PuzzleBank.lint_hints(puzzle))
            check("Whitespace hint %s as %s: validate_puzzle -> BAD_HINT %s only" % [label, field, field], validation == ["BAD_HINT %s" % field], str(validation))
            check("Whitespace hint %s as %s: lint_hints -> no warning" % [label, field], lint.is_empty(), str(lint))
            check("Whitespace hint %s as %s: stored value is not trimmed or rewritten" % [label, field], var_to_str(puzzle) == before and puzzle[field] == blank)
            check("Whitespace hint %s as %s: repeated calls give equal results" % [label, field], _vc_signature(PuzzleBank.validate_puzzle(puzzle, level)) == validation and _vc_signature(PuzzleBank.lint_hints(puzzle)) == lint)
    # Both hints blank on an otherwise valid puzzle: two validation errors, no warnings.
    var both_blank: Dictionary = _vc_with({"hint": "   ", "hint_sw": "\t "})
    var both_before: String = var_to_str(both_blank)
    check("Whitespace hint, both hints blank: validate_puzzle -> BAD_HINT hint, BAD_HINT hint_sw", _vc_signature(PuzzleBank.validate_puzzle(both_blank, level)) == ["BAD_HINT hint", "BAD_HINT hint_sw"], str(_vc_signature(PuzzleBank.validate_puzzle(both_blank, level))))
    check("Whitespace hint, both hints blank: lint_hints -> no warnings", PuzzleBank.lint_hints(both_blank).is_empty(), str(_vc_signature(PuzzleBank.lint_hints(both_blank))))
    check("Whitespace hint, both hints blank: input unchanged by both calls", var_to_str(both_blank) == both_before)
    # A blank hint next to a hint that has a lint finding: each function reports only its own finding.
    var blank_and_answer: Dictionary = _vc_with({"hint": "  ", "hint_sw": "Zidisha kwa 2 hadi 48."})
    check("Whitespace hint plus answer in hint_sw: validate_puzzle -> BAD_HINT hint only", _vc_signature(PuzzleBank.validate_puzzle(blank_and_answer, level)) == ["BAD_HINT hint"], str(_vc_signature(PuzzleBank.validate_puzzle(blank_and_answer, level))))
    check("Whitespace hint plus answer in hint_sw: lint_hints -> HINT_CONTAINS_ANSWER hint_sw only", _vc_signature(PuzzleBank.lint_hints(blank_and_answer)) == ["HINT_CONTAINS_ANSWER hint_sw"], str(_vc_signature(PuzzleBank.lint_hints(blank_and_answer))))
    # A hint that is not a String stays BAD_HINT with no warning.
    for wrong_type in [5, 2.5, true, null, [], {}]:
        var typed: Dictionary = _vc_with({"hint": wrong_type})
        check("Non-String hint %s: validate_puzzle -> BAD_HINT hint, lint_hints -> no warning" % var_to_str(wrong_type), _vc_signature(PuzzleBank.validate_puzzle(typed, level)) == ["BAD_HINT hint"] and PuzzleBank.lint_hints(typed).is_empty(), str(_vc_signature(PuzzleBank.validate_puzzle(typed, level))))
    # Non-empty hints keep their existing lint behavior and are never BAD_HINT.
    var missing_en: Dictionary = _vc_with({"hint": "Multiply each time."})
    check("Non-empty English hint missing the parameter: no validation error", PuzzleBank.validate_puzzle(missing_en, level).is_empty())
    check("Non-empty English hint missing the parameter: lint_hints -> HINT_MISSING_PARAM hint", _vc_signature(PuzzleBank.lint_hints(missing_en)) == ["HINT_MISSING_PARAM hint"], str(_vc_signature(PuzzleBank.lint_hints(missing_en))))
    var missing_sw: Dictionary = _vc_with({"hint_sw": "Zidisha kila mara."})
    check("Non-empty Kiswahili hint missing the parameter: no validation error", PuzzleBank.validate_puzzle(missing_sw, level).is_empty())
    check("Non-empty Kiswahili hint missing the parameter: lint_hints -> HINT_MISSING_PARAM hint_sw", _vc_signature(PuzzleBank.lint_hints(missing_sw)) == ["HINT_MISSING_PARAM hint_sw"], str(_vc_signature(PuzzleBank.lint_hints(missing_sw))))
    var answer_en: Dictionary = _vc_with({"hint": "Multiply by 2 to get 48."})
    check("Non-empty English hint containing the answer: no validation error", PuzzleBank.validate_puzzle(answer_en, level).is_empty())
    check("Non-empty English hint containing the answer: lint_hints -> HINT_CONTAINS_ANSWER hint", _vc_signature(PuzzleBank.lint_hints(answer_en)) == ["HINT_CONTAINS_ANSWER hint"], str(_vc_signature(PuzzleBank.lint_hints(answer_en))))
    var answer_sw: Dictionary = _vc_with({"hint_sw": "Zidisha kwa 2 hadi 48."})
    check("Non-empty Kiswahili hint containing the answer: no validation error", PuzzleBank.validate_puzzle(answer_sw, level).is_empty())
    check("Non-empty Kiswahili hint containing the answer: lint_hints -> HINT_CONTAINS_ANSWER hint_sw", _vc_signature(PuzzleBank.lint_hints(answer_sw)) == ["HINT_CONTAINS_ANSWER hint_sw"], str(_vc_signature(PuzzleBank.lint_hints(answer_sw))))
    # A non-empty hint with surrounding whitespace is not blank: it is checked as written, not trimmed.
    var padded_ok: Dictionary = _vc_with({"hint": "  Multiply by 2 each time.  ", "hint_sw": "\tZidisha kwa 2 kila mara.\n"})
    check("Padded non-empty hints: no validation error and no warning", PuzzleBank.validate_puzzle(padded_ok, level).is_empty() and PuzzleBank.lint_hints(padded_ok).is_empty(), str(_vc_signature(PuzzleBank.lint_hints(padded_ok))))
    var padded_answer: Dictionary = _vc_with({"hint": "  Multiply by 2 to get 48.  "})
    check("Padded hint containing the answer: lint_hints -> HINT_CONTAINS_ANSWER hint", _vc_signature(PuzzleBank.lint_hints(padded_answer)) == ["HINT_CONTAINS_ANSWER hint"], str(_vc_signature(PuzzleBank.lint_hints(padded_answer))))
    check("Padded hints: stored values keep their padding", padded_ok["hint"] == "  Multiply by 2 each time.  " and padded_ok["hint_sw"] == "\tZidisha kwa 2 kila mara.\n")
    # The base puzzle still has neither errors nor warnings.
    check("Whitespace hint handling: the valid base puzzle has no errors and no warnings", PuzzleBank.validate_puzzle(_vc_base(), level).is_empty() and PuzzleBank.lint_hints(_vc_base()).is_empty())


## ---------------------------------------------------------------------------
## Rubric v2 tests (task 6.11). Validates: Requirements 2.8, 2.15, 2.16, 2.17, 2.18.
## Expected values come from a reference written here from the text of design.md ("Rubric v2"):
## the tier decision table and the three modifiers. The reference never calls the production
## rubric and never reads the RUBRIC_* constants. Valid inputs are built with the closed-form
## reference of Property 10 (`_p10_ref_sequence`), so the next term is also test-local.
## The rating reads terms, rule and the next term only. It never reads terms.size().
## ---------------------------------------------------------------------------
const RV_BANDS := {1: [1, 4], 5: [5, 8], 9: [9, 12], 13: [13, 16], 17: [17, 20]}
const RV_PARAM_PICKS: Array[int] = [1, 2, 3, 4, 5, 6, 9, 10, 11, 19, 20, 21, 29, 30, 31, 39, 40, 49, 50, 51, 60, 100, 1000]
const RV_MUL_PICKS: Array[int] = [2, 3, 4, 5, 6, 9, 10, 11, 20, 100, 1000]
const RV_DIV_PICKS: Array[int] = [2, 3, 4, 5, 6, 7, 9, 10, 11]
const RV_PAIR_PICKS: Array[int] = [1, 2, 4, 5, 6, 9, 10, 11, 20, 1000]
const RV_STARTS_ADD: Array[int] = [-1000, -501, -500, -37, -1, 0, 1, 6, 17, 99, 100, 250, 440, 490, 499, 500, 501, 100000]
const RV_STARTS_MUL: Array[int] = [-7, -1, 0, 1, 2, 3, 5, 9, 12, 100]
const RV_STARTS_SMALL: Array[int] = [-60, 0, 1, 5, 7, 100, 480]
const RV_ROOTS: Array[int] = [1, 2, 3, 4, 5, 9, 10, 17, 31, 90]
const RV_SQUARE_ROOTS: Array[int] = [1, 2, 3, 4, 5, 9, 10, 17, 31, 99, 500, 980]
const RV_FIB_STARTS: Array = [[1, 1], [0, 1], [1, 0], [1, 2], [2, 1], [0, 0], [3, 4], [-1, 1], [5, -2], [6, 7], [21, 34], [1, 3]]
const RV_RANDOM_PER_RULE: int = 150
const RV_MIN_CASES_PER_RULE: int = 100


## Largest absolute value among the displayed terms.
func _rv_max_term(terms: Array) -> int:
    var largest: int = 0
    for item in terms:
        largest = maxi(largest, absi(int(item)))
    return largest


## Canonical start (design.md, "Rubric v2", decisions 3 and 4).
func _rv_canonical(rule_id: String, terms: Array) -> bool:
    match rule_id:
        "fibonacci":
            return (int(terms[0]) == 1 and int(terms[1]) == 1) or (int(terms[0]) == 0 and int(terms[1]) == 1)
        "square", "cube":
            return int(terms[0]) == 1
    return false


## Tier base from the decision table, row by row.
func _rv_base(rule: Dictionary, terms: Array, next: int) -> int:
    var rule_id: String = rule["id"]
    match rule_id:
        "add", "sub":
            var step: int = rule["n"]
            if _rv_max_term(terms) <= 500 and (step <= 10 or (step % 10 == 0 and step <= 50)):
                return 1
            return 5
        "mul":
            if int(rule["n"]) <= 3:
                return 5
            return 9 if absi(next) <= 500 else 13
        "div":
            return 5 if int(rule["n"]) <= 3 else 9
        "fibonacci", "square":
            return 5 if _rv_canonical(rule_id, terms) else 9
        "cube":
            return 9 if _rv_canonical(rule_id, terms) else 13
        "alt_add":
            var large_steps: int = (1 if int(rule["x"]) >= 10 else 0) + (1 if int(rule["y"]) >= 10 else 0)
            return [9, 13, 17][large_steps]
        "growing_add":
            if int(rule["first"]) == 1 and int(rule["delta"]) == 1:
                return 9
            return 13 if int(rule["delta"]) <= 4 else 17
        "mul_add":
            if int(rule["m"]) == 2 and int(rule["n"]) <= 9:
                return 13
            return 17
    return -1


## [Messy parameter, Large answer, Non-round answer], each 0 or 1.
func _rv_modifiers(rule: Dictionary, next: int) -> Array:
    var messy: int = 0
    for key in rule.keys():
        if key == "id":
            continue
        var parameter: int = rule[key]
        if parameter >= 6 and parameter % 10 != 0:
            messy = 1
    var large: int = 1 if absi(next) >= 100 else 0
    var non_round: int = 1 if absi(next) >= 20 and absi(next) % 10 != 0 else 0
    return [messy, large, non_round]


func _rv_rating(rule: Dictionary, terms: Array, next: int) -> int:
    var modifiers: Array = _rv_modifiers(rule, next)
    return _rv_base(rule, terms, next) + int(modifiers[0]) + int(modifiers[1]) + int(modifiers[2])


## {"rule", "terms", "next"} from the closed-form reference, or {} when a value leaves +/-MAX_ABS_VALUE.
func _rv_case(rule: Dictionary, start: Array, count: int) -> Dictionary:
    var sequence: Array = _p10_ref_sequence(rule["id"], rule, start, count)
    if sequence.is_empty():
        return {}
    return {"rule": rule, "terms": sequence.slice(0, count), "next": sequence[count], "start": start}


func _rv_push(cases: Array, rule: Dictionary, start: Array, count: int) -> void:
    var built: Dictionary = _rv_case(rule, start, count)
    if not built.is_empty():
        cases.append(built)


## Deterministic grid of valid inputs for one rule id. `forced_count` of 0 rotates the count 4 to 8.
func _rv_grid(rule_id: String, forced_count: int = 0) -> Array:
    var cases: Array = []
    var index: int = 0
    match rule_id:
        "add", "sub":
            for step in RV_PARAM_PICKS:
                for start in RV_STARTS_ADD:
                    index += 1
                    _rv_push(cases, {"id": rule_id, "n": step}, [start], forced_count if forced_count > 0 else 4 + index % 5)
        "mul":
            for step in RV_MUL_PICKS:
                for start in RV_STARTS_MUL:
                    index += 1
                    _rv_push(cases, {"id": rule_id, "n": step}, [start], forced_count if forced_count > 0 else 4 + index % 5)
        "div":
            for step in RV_DIV_PICKS:
                for multiple in [-3, 0, 1, 2, 7]:
                    index += 1
                    var count: int = forced_count if forced_count > 0 else 4 + index % 5
                    var power: int = _p10_pow_capped(step, count, PuzzleBank.MAX_ABS_VALUE)
                    if power <= PuzzleBank.MAX_ABS_VALUE:
                        _rv_push(cases, {"id": rule_id, "n": step}, [multiple * power], count)
        "square":
            for root in RV_SQUARE_ROOTS:
                for count in range(4, 9):
                    if forced_count == 0 or forced_count == count:
                        _rv_push(cases, {"id": rule_id}, [root], count)
        "cube":
            for root in RV_ROOTS:
                for count in range(4, 9):
                    if forced_count == 0 or forced_count == count:
                        _rv_push(cases, {"id": rule_id}, [root], count)
        "fibonacci":
            for pair in RV_FIB_STARTS:
                for count in range(4, 9):
                    if forced_count == 0 or forced_count == count:
                        _rv_push(cases, {"id": rule_id}, pair, count)
        "alt_add":
            for first_step in RV_PAIR_PICKS:
                for second_step in RV_PAIR_PICKS:
                    for start in RV_STARTS_SMALL:
                        index += 1
                        _rv_push(cases, {"id": rule_id, "x": first_step, "y": second_step}, [start], forced_count if forced_count > 0 else 4 + index % 5)
        "growing_add":
            for first_step in RV_PAIR_PICKS:
                for delta in RV_PAIR_PICKS:
                    for start in RV_STARTS_SMALL:
                        index += 1
                        _rv_push(cases, {"id": rule_id, "first": first_step, "delta": delta}, [start], forced_count if forced_count > 0 else 4 + index % 5)
        "mul_add":
            for multiplier in RV_PAIR_PICKS:
                if multiplier < 2:
                    continue
                for addend in RV_PAIR_PICKS:
                    for start in RV_STARTS_SMALL:
                        index += 1
                        _rv_push(cases, {"id": rule_id, "m": multiplier, "n": addend}, [start], forced_count if forced_count > 0 else 4 + index % 5)
    return cases


## `RV_RANDOM_PER_RULE` seeded random valid inputs for one rule id (random parameters, seeds and counts).
func _rv_random_cases(rule_id: String, gen: RandomNumberGenerator) -> Array:
    var cases: Array = []
    var attempts: int = 0
    while cases.size() < RV_RANDOM_PER_RULE and attempts < RV_RANDOM_PER_RULE * 20:
        attempts += 1
        var built: Dictionary = _p10_try_build(rule_id, gen, false)
        if not built.is_empty():
            cases.append(built)
    return cases


func _rv_new_stats() -> Dictionary:
    return {"cases": 0, "bases": {}, "ratings": {}, "modifier_values": {}, "rules": {}}


## "" when production agrees with the reference for one valid input. Also records coverage in `stats`.
func _rv_valid_problem(case: Dictionary, stats: Dictionary) -> String:
    var terms: Array = case["terms"]
    var rule: Dictionary = case["rule"]
    var next: int = case["next"]
    var label: String = "%s %s terms %s" % [rule["id"], var_to_str(rule), str(terms)]
    var before: String = var_to_str([terms, rule])
    var base: int = _rv_base(rule, terms, next)
    var modifiers: Array = _rv_modifiers(rule, next)
    var expected: int = base + int(modifiers[0]) + int(modifiers[1]) + int(modifiers[2])
    var actual: int = PuzzleBank.rubric_rating(terms, rule)
    var again: int = PuzzleBank.rubric_rating(terms, rule)
    var production_next: Dictionary = PuzzleBank.compute_next_term(terms, rule)
    stats["cases"] += 1
    stats["bases"][base] = true
    stats["ratings"][expected] = true
    stats["rules"][rule["id"]] = int(stats["rules"].get(rule["id"], 0)) + 1
    for position in range(3):
        stats["modifier_values"]["%d:%d" % [position, modifiers[position]]] = true
    if not PuzzleBank.check_terms_follow_rule(terms, rule).is_empty() or not production_next["ok"] or int(production_next["value"]) != next:
        return "generator and production disagree on validity or next term for %s (reference next %d)" % [label, next]
    if not RV_BANDS.has(base) or expected < RV_BANDS[base][0] or expected > RV_BANDS[base][1] or expected < 1 or expected > 20:
        return "reference rating %d is outside the band of base %d for %s" % [expected, base, label]
    if actual != expected:
        return "rubric_rating gave %d, reference %d (base %d, modifiers %s) for %s" % [actual, expected, base, str(modifiers), label]
    if again != actual:
        return "second call gave %d, first gave %d for %s" % [again, actual, label]
    if var_to_str([terms, rule]) != before:
        return "rubric_rating changed its arguments for %s" % label
    return ""


func _rv_note(problems: Array[String], problem: String) -> void:
    if not problem.is_empty() and problems.size() < 3:
        problems.append(problem)


func _rv_report(family: String, problems: Array[String], cases: int) -> void:
    check("%s (%d cases)" % [family, cases], problems.is_empty(), "; ".join(problems))


## Each way an input can be invalid, built from a valid sequence with exactly one defect.
## Every case must give -1 and leave its arguments unchanged. Returns [problems, case count].
func _rv_invalid_problems(gen: RandomNumberGenerator) -> Array:
    var problems: Array[String] = []
    var total: int = 0
    var seen_rules: Dictionary = {}
    for rule_id in P3_RULE_IDS:
        var built: Dictionary = _p10_try_build(rule_id, gen, true)
        while built.is_empty():
            built = _p10_try_build(rule_id, gen, true)
        var terms: Array = built["terms"]
        var rule: Dictionary = built["rule"]
        var cases: Array = []
        # Number of terms.
        for count in [0, 1, 2, 3, 9, 10]:
            var sized: Dictionary = _rv_case(rule, built["start"], count)
            if not sized.is_empty():
                cases.append(["%d terms" % count, sized["terms"], rule])
        # Bad item at the first and last position, for several kinds of bad item.
        for item in [2.0, 1.5, "5", true, false, null, [1], {}, 1000001, -1000001, 9223372036854775807, -9223372036854775807]:
            for position in [0, terms.size() - 1]:
                var changed: Array = terms.duplicate()
                changed[position] = item
                cases.append(["item %s at %d" % [var_to_str(item), position], changed, rule])
        # A term that breaks the rule, at every position, up by one and down by one.
        for position in range(terms.size()):
            for delta in [-1, 1]:
                var shifted: Array = terms.duplicate()
                shifted[position] = int(shifted[position]) + delta
                if not _p10_expected_breaks(rule_id, rule, shifted).is_empty():
                    cases.append(["term %d changed by %d" % [position, delta], shifted, rule])
        # Rule id.
        for bad_id in ["", "cubic", "Add", "ADD", " add", "add ", "pow", "mul_sub", 5, null, 2.0, true, ["add"]]:
            var renamed: Dictionary = rule.duplicate()
            renamed["id"] = bad_id
            if not (bad_id is String and PuzzleBank.RULES.has(bad_id) and bad_id == rule_id):
                cases.append(["id %s" % var_to_str(bad_id), terms, renamed])
        var no_id: Dictionary = rule.duplicate()
        no_id.erase("id")
        cases.append(["no id", terms, no_id])
        cases.append(["empty rule", terms, {}])
        # Parameters.
        var minimums: Dictionary = P3_PARAM_MINIMUMS[rule_id]
        for param_name in minimums.keys():
            var missing: Dictionary = rule.duplicate()
            missing.erase(param_name)
            cases.append(["missing %s" % param_name, terms, missing])
            for value in [2.0, 6.0, 3.5, "3", true, false, null, [], {}]:
                var wrong_type: Dictionary = rule.duplicate()
                wrong_type[param_name] = value
                cases.append(["%s=%s" % [param_name, var_to_str(value)], terms, wrong_type])
            var minimum: int = minimums[param_name]
            for value in [minimum - 1, 0, -1, -1000, PuzzleBank.MAX_PARAM + 1, 2 * PuzzleBank.MAX_PARAM, 1000000]:
                if value >= minimum and value <= PuzzleBank.MAX_PARAM:
                    continue
                # The terms follow the out-of-range parameter, so the range check is the only defect.
                var out_of_range: Dictionary = rule.duplicate()
                out_of_range[param_name] = value
                var following: Dictionary = {}
                if not (rule_id == "div" and value == 0):
                    following = _rv_case(out_of_range, built["start"], terms.size())
                cases.append(["%s=%d out of range" % [param_name, value], following["terms"] if not following.is_empty() else terms, out_of_range])
        for key in ["n", "m", "x", "y", "first", "delta", "extra", "N", "z"]:
            if minimums.has(key):
                continue
            for value in [1, 2.0, "1", null]:
                var extra: Dictionary = rule.duplicate()
                extra[key] = value
                cases.append(["extra %s=%s" % [key, var_to_str(value)], terms, extra])
        for entry in cases:
            var before: String = var_to_str([entry[1], entry[2]])
            var actual: int = PuzzleBank.rubric_rating(entry[1], entry[2])
            total += 1
            seen_rules[rule_id] = true
            if actual != -1:
                _rv_note(problems, "%s: %s gave %d instead of -1" % [rule_id, entry[0], actual])
            elif var_to_str([entry[1], entry[2]]) != before:
                _rv_note(problems, "%s: %s changed its arguments" % [rule_id, entry[0]])
    if seen_rules.size() != P3_RULE_IDS.size():
        problems.append("only %d of %d rule ids covered" % [seen_rules.size(), P3_RULE_IDS.size()])
    return [problems, total]


## Property 13 (v2): rating bounds, exact decomposition, and -1 for invalid input.
## **Validates: Requirements 2.8, 2.15, 2.16, 2.17**
func test_property_13_rubric_bounds() -> void:
    var started: int = Time.get_ticks_msec()
    var gen: RandomNumberGenerator = RandomNumberGenerator.new()
    gen.seed = TEST_SEED + 13
    var stats: Dictionary = _rv_new_stats()
    for rule_id in P3_RULE_IDS:
        var rule_stats: Dictionary = _rv_new_stats()
        var problems: Array[String] = []
        var cases: Array = _rv_grid(rule_id)
        cases.append_array(_rv_random_cases(rule_id, gen))
        for case in cases:
            _rv_note(problems, _rv_valid_problem(case, rule_stats))
        _rv_report("Property 13 (v2) %s: rating equals tier base plus modifiers, 1 to 20, inside the band of its base" % rule_id, problems, int(rule_stats["cases"]))
        check("Property 13 (v2) %s: at least %d valid inputs rated" % [rule_id, RV_MIN_CASES_PER_RULE], int(rule_stats["cases"]) >= RV_MIN_CASES_PER_RULE, "only %d" % int(rule_stats["cases"]))
        stats["cases"] += rule_stats["cases"]
        for key in ["bases", "ratings", "modifier_values"]:
            for item in rule_stats[key].keys():
                stats[key][item] = true
    var all_bases: Array = stats["bases"].keys()
    all_bases.sort()
    check("Property 13 (v2) every tier base 1, 5, 9, 13 and 17 was generated", all_bases == [1, 5, 9, 13, 17], str(all_bases))
    var all_ratings: Array = stats["ratings"].keys()
    all_ratings.sort()
    check("Property 13 (v2) every rating from 1 to 20 was generated", all_ratings == range(1, 21), str(all_ratings))
    var missing_modifier_values: Array = []
    for position in range(3):
        for value in range(2):
            if not stats["modifier_values"].has("%d:%d" % [position, value]):
                missing_modifier_values.append("%d:%d" % [position, value])
    check("Property 13 (v2) each modifier was generated both as 0 and as 1", missing_modifier_values.is_empty(), str(missing_modifier_values))
    var invalid: Array = _rv_invalid_problems(gen)
    _rv_report("Property 13 (v2) -1 for invalid input: terms count and items, rule id, parameters, a broken term", invalid[0], int(invalid[1]))
    # Seeded repeatability: the same seed gives the same generated cases and ratings.
    var first_gen: RandomNumberGenerator = RandomNumberGenerator.new()
    var second_gen: RandomNumberGenerator = RandomNumberGenerator.new()
    first_gen.seed = TEST_SEED + 1300
    second_gen.seed = TEST_SEED + 1300
    var same: bool = true
    for rule_id in P3_RULE_IDS:
        var first_cases: Array = _rv_random_cases(rule_id, first_gen)
        var second_cases: Array = _rv_random_cases(rule_id, second_gen)
        if var_to_str(first_cases) != var_to_str(second_cases):
            same = false
    check("Property 13 (v2) seeded generation repeats", same)
    print("Property 13 (v2) valid inputs %d, elapsed %d ms" % [stats["cases"], Time.get_ticks_msec() - started])


## Property 14 (v2): the tier base and the Large answer modifier never fall in the stated directions.
## The statement is limited to exactly these comparisons, and every comparison below checks its premises
## with the test-local reference before it looks at the production rating:
## 1. one parameter raised (add and sub: the old and new n both round or both not round), or t[0] of
##    square or cube raised, or add and sub with the same n and a larger max_term, with equal Messy,
##    Large and Non-round values on both sides: the rating does not fall.
## 2. equal tier base, Messy and Non-round, and abs(next) not smaller: the rating does not fall.
## 3. a canonical fibonacci, square or cube start does not rate higher than a non-canonical start of the
##    same rule id, at equal Large and Non-round values (Messy is always 0 for these rules).
## Falls outside these premises exist by design and are tested as literal examples (Requirement 2.18).
## **Validates: Requirements 2.15, 2.16, 2.17, 2.18**
func _rv_new_pair_stats() -> Dictionary:
    return {"eligible": 0, "strict": 0, "excluded": 0, "falls_when_excluded": 0, "problems": [] as Array[String]}


## Cached production rating and reference modifiers for one case.
func _rv_entry(case: Dictionary) -> Dictionary:
    return {
        "case": case,
        "rating": PuzzleBank.rubric_rating(case["terms"], case["rule"]),
        "modifiers": var_to_str(_rv_modifiers(case["rule"], case["next"])),
        "max_term": _rv_max_term(case["terms"]),
    }


## Compares `low` and `high` (the second has the raised parameter, root or max_term).
func _rv_compare_raised(stats: Dictionary, context: String, low: Dictionary, high: Dictionary, round_flag_matters: bool) -> void:
    var eligible: bool = low["modifiers"] == high["modifiers"]
    if eligible and round_flag_matters:
        eligible = (int(low["case"]["rule"]["n"]) % 10 == 0) == (int(high["case"]["rule"]["n"]) % 10 == 0)
    if not eligible:
        stats["excluded"] += 1
        if int(high["rating"]) < int(low["rating"]):
            stats["falls_when_excluded"] += 1
        return
    stats["eligible"] += 1
    if int(high["rating"]) > int(low["rating"]):
        stats["strict"] += 1
    elif int(high["rating"]) < int(low["rating"]):
        _rv_note(stats["problems"], "%s: rating fell from %d to %d (%s then %s)" % [context, low["rating"], high["rating"], var_to_str(low["case"]["rule"]), var_to_str(high["case"]["rule"])])


func _rv_compare_all(stats: Dictionary, context: String, entries: Array, round_flag_matters: bool) -> void:
    for i in range(entries.size()):
        for j in range(i + 1, entries.size()):
            _rv_compare_raised(stats, context, entries[i], entries[j], round_flag_matters)


## Other parameters of the rule, crossed over RV_PAIR_PICKS, for a sweep of `varied`.
func _rv_other_combos(minimums: Dictionary, varied: String) -> Array:
    var combos: Array = [{}]
    for param_name in minimums.keys():
        if param_name == varied:
            continue
        var grown: Array = []
        for combo in combos:
            for value in RV_PAIR_PICKS:
                if value >= int(minimums[param_name]):
                    var copy: Dictionary = combo.duplicate()
                    copy[param_name] = value
                    grown.append(copy)
        combos = grown
    return combos


## Part 1, one parameter raised (every rule id that has parameters except div, which is below).
func _rv_raise_parameter(rule_id: String, stats: Dictionary) -> void:
    var minimums: Dictionary = P3_PARAM_MINIMUMS[rule_id]
    var starts: Array = [-60, 0, 1, 5, 99, 380, 480] if rule_id == "add" or rule_id == "sub" else ([-2, 0, 1, 3] if rule_id == "mul" else [0, 1, 7])
    var counts: Array = [4, 5, 8] if minimums.size() == 1 else [5, 8]
    for varied in minimums.keys():
        for other in _rv_other_combos(minimums, varied):
            for start in starts:
                for count in counts:
                    var entries: Array = []
                    for value in RV_PARAM_PICKS:
                        if value < int(minimums[varied]):
                            continue
                        var rule: Dictionary = other.duplicate()
                        rule["id"] = rule_id
                        rule[varied] = value
                        var case: Dictionary = _rv_case(rule, [start], count)
                        if not case.is_empty():
                            entries.append(_rv_entry(case))
                    _rv_compare_all(stats, "%s raise %s from %d, %d terms" % [rule_id, varied, start, count], entries, rule_id == "add" or rule_id == "sub")


## Part 1 for div: the seed is a multiple of every n^count in the group, so the terms stay exact.
func _rv_raise_div(stats: Dictionary) -> void:
    for group in [[2, 4, 8], [3, 9]]:
        var top: int = group[group.size() - 1]
        for count in [4, 5, 6]:
            var power: int = _p10_pow_capped(top, count, PuzzleBank.MAX_ABS_VALUE)
            if power > PuzzleBank.MAX_ABS_VALUE:
                continue
            for multiple in [-9, -2, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 13]:
                var entries: Array = []
                for value in group:
                    var case: Dictionary = _rv_case({"id": "div", "n": value}, [multiple * power], count)
                    if not case.is_empty():
                        entries.append(_rv_entry(case))
                _rv_compare_all(stats, "div raise n, %d terms, seed %d" % [count, multiple * power], entries, false)


## Part 1 for square and cube: t[0] raised to a larger perfect power.
func _rv_raise_root(rule_id: String, stats: Dictionary) -> void:
    var roots: Array = RV_SQUARE_ROOTS if rule_id == "square" else RV_ROOTS
    for count in [4, 5, 8]:
        var entries: Array = []
        for root in roots:
            var case: Dictionary = _rv_case({"id": rule_id}, [root], count)
            if not case.is_empty():
                entries.append(_rv_entry(case))
        _rv_compare_all(stats, "%s raise t[0], %d terms" % [rule_id, count], entries, false)


## Part 1 for add and sub: same n, larger max_term. Entries are ordered by max_term first.
func _rv_raise_max_term(rule_id: String, stats: Dictionary) -> void:
    for step in RV_PARAM_PICKS:
        for count in [4, 5, 8]:
            var entries: Array = []
            for start in RV_STARTS_ADD:
                var case: Dictionary = _rv_case({"id": rule_id, "n": step}, [start], count)
                if not case.is_empty():
                    entries.append(_rv_entry(case))
            for i in range(entries.size()):
                for j in range(entries.size()):
                    if int(entries[j]["max_term"]) > int(entries[i]["max_term"]):
                        _rv_compare_raised(stats, "%s n=%d larger max_term, %d terms" % [rule_id, step, count], entries[i], entries[j], false)


## Parts 2 and 3 over one rule id's pool. Groups are formed with the reference, ratings are production.
func _rv_answer_size_and_canonical(rule_id: String, cases: Array, stats: Dictionary) -> void:
    var size_groups: Dictionary = {}
    var canonical_groups: Dictionary = {}
    for case in cases:
        var terms: Array = case["terms"]
        var rule: Dictionary = case["rule"]
        var next: int = case["next"]
        var rating: int = PuzzleBank.rubric_rating(terms, rule)
        var modifiers: Array = _rv_modifiers(rule, next)
        var key: String = "%d|%d|%d|%d" % [terms.size(), _rv_base(rule, terms, next), modifiers[0], modifiers[2]]
        if not size_groups.has(key):
            size_groups[key] = []
        size_groups[key].append([absi(next), rating])
        if rule_id == "fibonacci" or rule_id == "square" or rule_id == "cube":
            var canonical_key: String = "%d|%d|%d" % [terms.size(), modifiers[1], modifiers[2]]
            if not canonical_groups.has(canonical_key):
                canonical_groups[canonical_key] = {"canonical": [], "other": []}
            canonical_groups[canonical_key]["canonical" if _rv_canonical(rule_id, terms) else "other"].append(rating)
    for key in size_groups.keys():
        var members: Array = size_groups[key]
        members.sort()
        stats["size_groups"] += 1
        for index in range(1, members.size()):
            stats["size_pairs"] += 1
            if int(members[index][1]) < int(members[index - 1][1]):
                _rv_note(stats["problems"], "%s group %s: abs(next) %d rated %d but abs(next) %d rated %d" % [rule_id, key, members[index - 1][0], members[index - 1][1], members[index][0], members[index][1]])
            if int(members[index][0]) == int(members[index - 1][0]) and int(members[index][1]) != int(members[index - 1][1]):
                _rv_note(stats["problems"], "%s group %s: equal abs(next) %d rated differently" % [rule_id, key, members[index][0]])
            if int(members[index][1]) > int(members[index - 1][1]):
                stats["size_rises"] += 1
    for key in canonical_groups.keys():
        var group: Dictionary = canonical_groups[key]
        if group["canonical"].is_empty() or group["other"].is_empty():
            continue
        stats["canonical_groups"] += 1
        if int(group["canonical"].max()) > int(group["other"].min()):
            _rv_note(stats["problems"], "%s group %s: a canonical start rated %d, above a non-canonical %d" % [rule_id, key, group["canonical"].max(), group["other"].min()])


func test_property_14_rubric_monotonicity() -> void:
    var started: int = Time.get_ticks_msec()
    var gen: RandomNumberGenerator = RandomNumberGenerator.new()
    gen.seed = TEST_SEED + 14
    for rule_id in P3_RULE_IDS:
        var stats: Dictionary = _rv_new_pair_stats()
        match rule_id:
            "square", "cube":
                _rv_raise_root(rule_id, stats)
            "div":
                _rv_raise_div(stats)
            "add", "sub":
                _rv_raise_parameter(rule_id, stats)
                _rv_raise_max_term(rule_id, stats)
            "fibonacci":
                pass
            _:
                _rv_raise_parameter(rule_id, stats)
        if rule_id != "fibonacci":
            _rv_report("Property 14 (v2) part 1 %s: raising a parameter or t[0] with equal modifiers does not lower the rating" % rule_id, stats["problems"], int(stats["eligible"]))
            check("Property 14 (v2) part 1 %s: enough eligible pairs and at least one strict rise" % rule_id, int(stats["eligible"]) >= (20 if rule_id == "div" else 50) and int(stats["strict"]) >= 1, "eligible %d, strict %d" % [stats["eligible"], stats["strict"]])
        if rule_id == "add" or rule_id == "sub":
            check("Property 14 (v2) part 1 %s: the restriction matters (falls exist outside the premises)" % rule_id, int(stats["excluded"]) > 0 and int(stats["falls_when_excluded"]) > 0, "excluded %d, falls %d" % [stats["excluded"], stats["falls_when_excluded"]])
        var pool_stats: Dictionary = {"problems": [] as Array[String], "size_groups": 0, "size_pairs": 0, "size_rises": 0, "canonical_groups": 0}
        var cases: Array = _rv_grid(rule_id)
        cases.append_array(_rv_random_cases(rule_id, gen))
        _rv_answer_size_and_canonical(rule_id, cases, pool_stats)
        _rv_report("Property 14 (v2) parts 2 and 3 %s: equal base, Messy and Non-round, larger answer never lowers the rating; canonical never rates higher" % rule_id, pool_stats["problems"], int(pool_stats["size_pairs"]))
        # Every cube answer is at least 125, so Large is always 1 and the rating cannot rise inside a group.
        check("Property 14 (v2) part 2 %s: enough comparisons and some strict rises" % rule_id, int(pool_stats["size_pairs"]) >= 50 and (int(pool_stats["size_rises"]) >= 1 or rule_id == "cube"), "pairs %d, rises %d" % [pool_stats["size_pairs"], pool_stats["size_rises"]])
        if rule_id == "fibonacci" or rule_id == "square" or rule_id == "cube":
            check("Property 14 (v2) part 3 %s: canonical and non-canonical inputs were compared" % rule_id, int(pool_stats["canonical_groups"]) >= 1, "groups %d" % pool_stats["canonical_groups"])
    print("Property 14 (v2) elapsed %d ms" % (Time.get_ticks_msec() - started))


## Property 15 (v2): the number of displayed terms never changes the rating.
## Same rule (id and parameters), same next term, same canonical status and, for add and sub, the same
## value of max_term <= 500, for every term count from the rule's minimum to MAX_TERMS.
## **Validates: Requirements 2.16, 2.17, 3.17**
func _rv_new_count_stats() -> Dictionary:
    return {"groups": 0, "windows": 0, "multi": 0, "problems": [] as Array[String]}


## Windows are term arrays of one rule and one next term. They are grouped by canonical status and by
## max_term <= 500 (add and sub), and every window must rate as the reference does, so equal within a group.
func _rv_check_windows(stats: Dictionary, label: String, rule: Dictionary, windows: Array, next: int) -> void:
    var groups: Dictionary = {}
    for terms in windows:
        var key: String = "%s|%s" % [str(_rv_canonical(rule["id"], terms)), str(_rv_max_term(terms) <= 500) if rule["id"] == "add" or rule["id"] == "sub" else "-"]
        if not groups.has(key):
            groups[key] = []
        groups[key].append(terms)
    for key in groups.keys():
        var members: Array = groups[key]
        var expected: int = _rv_rating(rule, members[0], next)
        stats["groups"] += 1
        if members.size() >= 2:
            stats["multi"] += 1
        for terms in members:
            stats["windows"] += 1
            if _rv_rating(rule, terms, next) != expected:
                _rv_note(stats["problems"], "%s: reference rating depends on the term count for %s" % [label, str(terms)])
            var actual: int = PuzzleBank.rubric_rating(terms, rule)
            if actual != expected:
                _rv_note(stats["problems"], "%s: %d terms %s rated %d, expected %d (rule %s, next %d)" % [label, terms.size(), str(terms), actual, expected, var_to_str(rule), next])


## Suffix windows of 8-term cases: dropping leading terms keeps the rule and the next term.
func _rv_count_suffixes(rule_id: String, stats: Dictionary) -> void:
    for case in _rv_grid(rule_id, 8):
        var terms: Array = case["terms"]
        var windows: Array = []
        for size in range(PuzzleBank.MIN_TERMS, PuzzleBank.MAX_TERMS + 1):
            windows.append(terms.slice(PuzzleBank.MAX_TERMS - size))
        _rv_check_windows(stats, "%s suffixes" % rule_id, case["rule"], windows, case["next"])


## alt_add: an even number of leading terms is dropped so x and y keep their order (counts 5 to 8).
func _rv_count_alternating(stats: Dictionary) -> void:
    for count in [7, 8]:
        for case in _rv_grid("alt_add", count):
            var terms: Array = case["terms"]
            var windows: Array = [terms, terms.slice(2)]
            _rv_check_windows(stats, "alt_add %d terms and %d terms" % [count, count - 2], case["rule"], windows, case["next"])


## growing_add: different lengths with the same first and delta that end at the same next term.
@warning_ignore("integer_division")
func _rv_count_growing(stats: Dictionary) -> void:
    for first_step in RV_PAIR_PICKS:
        for delta in RV_PAIR_PICKS:
            for start in RV_STARTS_SMALL:
                var rule: Dictionary = {"id": "growing_add", "first": first_step, "delta": delta}
                var longest: Dictionary = _rv_case(rule, [start], PuzzleBank.MAX_TERMS)
                if longest.is_empty():
                    continue
                var next: int = longest["next"]
                var windows: Array = [longest["terms"]]
                for size in range(PuzzleBank.MIN_TERMS_BY_RULE["growing_add"], PuzzleBank.MAX_TERMS):
                    var seed_value: int = next - (size * first_step + delta * (size * (size - 1) / 2))
                    var shorter: Dictionary = _rv_case(rule, [seed_value], size)
                    if shorter.is_empty() or int(shorter["next"]) != next:
                        _rv_note(stats["problems"], "growing_add generator: %d terms from seed %d does not end at next %d" % [size, seed_value, next])
                    else:
                        windows.append(shorter["terms"])
                _rv_check_windows(stats, "growing_add lengths", rule, windows, next)


func test_property_15_displayed_terms() -> void:
    var started: int = Time.get_ticks_msec()
    var total: int = 0
    for rule_id in P3_RULE_IDS:
        var stats: Dictionary = _rv_new_count_stats()
        match rule_id:
            "alt_add":
                _rv_count_alternating(stats)
            "growing_add":
                _rv_count_growing(stats)
            _:
                _rv_count_suffixes(rule_id, stats)
        total += int(stats["windows"])
        _rv_report("Property 15 (v2) %s: every term count gives the reference rating for the same rule, next term and tier predicates" % rule_id, stats["problems"], int(stats["windows"]))
        check("Property 15 (v2) %s: enough comparisons across different term counts" % rule_id, int(stats["multi"]) >= 8, "groups with two or more term counts: %d" % int(stats["multi"]))
    # Literal: a 4-term and a 5-term input with the same rule and next term rate the same (no Length modifier).
    var literal_pairs: Array = [
        [[7, 14, 21, 28], [0, 7, 14, 21, 28], {"id": "add", "n": 7}, 3],
        [[2, 4, 8, 16], [1, 2, 4, 8, 16], {"id": "mul", "n": 2}, 6],
        [[10, 12, 15, 17], [5, 7, 10, 12, 15, 17], {"id": "alt_add", "x": 2, "y": 3}, 9],
        [[8, 11, 21, 38, 62], [-30, -27, -17, 0, 24, 55], {"id": "growing_add", "first": 3, "delta": 7}, 19],
    ]
    for entry in literal_pairs:
        var short_terms: Array = entry[0]
        var long_terms: Array = entry[1]
        check("Property 15 (v2) literal: %d and %d terms of %s both rate %d" % [short_terms.size(), long_terms.size(), entry[2]["id"], entry[3]], PuzzleBank.rubric_rating(short_terms, entry[2]) == entry[3] and PuzzleBank.rubric_rating(long_terms, entry[2]) == entry[3], "%d and %d" % [PuzzleBank.rubric_rating(short_terms, entry[2]), PuzzleBank.rubric_rating(long_terms, entry[2])])
    print("Property 15 (v2) windows compared %d, elapsed %d ms" % [total, Time.get_ticks_msec() - started])


## ---------------------------------------------------------------------------
## Rubric v2 example tests (task 6.11). Validates: Requirements 2.15, 2.16, 2.17, 2.18.
## Every expected value below is a literal worked out by hand from the tables in design.md ("Rubric v2").
## The arithmetic columns (tier base, Messy, Large, Non-round) must add up to d, so a typing slip in a
## literal is reported as a table error. Nothing here is copied from production output.
## ---------------------------------------------------------------------------
const RV_EXAMPLE_COUNT: int = 20


## The 20 worked examples of design.md: [label, terms, rule, next, tier base, Messy, Large, Non-round, d].
func _rv_worked_examples() -> Array:
    return [
        ["example 1: add n=2", [12, 14, 16, 18, 20], {"id": "add", "n": 2}, 22, 1, 0, 0, 1, 2],
        ["example 2: add n=7", [7, 14, 21, 28], {"id": "add", "n": 7}, 35, 1, 1, 0, 1, 3],
        ["example 3: add n=20, round step at most 50", [150, 170, 190, 210], {"id": "add", "n": 20}, 230, 1, 0, 1, 0, 2],
        ["example 4: add n=11", [11, 22, 33, 44], {"id": "add", "n": 11}, 55, 5, 1, 0, 1, 7],
        ["example 5: add n=10, max_term 520 above 500", [480, 490, 500, 510, 520], {"id": "add", "n": 10}, 530, 5, 0, 1, 0, 6],
        ["example 6: add n=60, round step above 50", [100, 160, 220, 280], {"id": "add", "n": 60}, 340, 5, 0, 1, 0, 6],
        ["example 7: mul n=2 (corrected d 6)", [3, 6, 12, 24], {"id": "mul", "n": 2}, 48, 5, 0, 0, 1, 6],
        ["example 8: canonical fibonacci", [1, 1, 2, 3, 5], {"id": "fibonacci"}, 8, 5, 0, 0, 0, 5],
        ["example 9: canonical square", [1, 4, 9, 16], {"id": "square"}, 25, 5, 0, 0, 1, 6],
        ["example 10: div n=6", [2592, 432, 72, 12], {"id": "div", "n": 6}, 2, 9, 1, 0, 0, 10],
        ["example 11: canonical cube", [1, 8, 27, 64], {"id": "cube"}, 125, 9, 0, 1, 1, 11],
        ["example 12: growing_add 1, 1", [2, 3, 5, 8, 12], {"id": "growing_add", "first": 1, "delta": 1}, 17, 9, 0, 0, 0, 9],
        ["example 13: alt_add 2, 3", [5, 7, 10, 12, 15, 17], {"id": "alt_add", "x": 2, "y": 3}, 20, 9, 0, 0, 0, 9],
        ["example 14: mul n=6, answer above 500", [2, 12, 72, 432], {"id": "mul", "n": 6}, 2592, 13, 1, 1, 1, 16],
        ["example 15: mul_add 2, 1", [3, 7, 15, 31, 63], {"id": "mul_add", "m": 2, "n": 1}, 127, 13, 0, 1, 1, 15],
        ["example 16: alt_add 10, 5 (one step 10 or more)", [0, 10, 15, 25, 30], {"id": "alt_add", "x": 10, "y": 5}, 40, 13, 0, 0, 0, 13],
        ["example 17: growing_add 2, 2", [3, 5, 9, 15, 23, 33], {"id": "growing_add", "first": 2, "delta": 2}, 45, 13, 0, 0, 1, 14],
        ["example 18: alt_add 10, 20", [10, 20, 40, 50, 70], {"id": "alt_add", "x": 10, "y": 20}, 80, 17, 0, 0, 0, 17],
        ["example 19: growing_add 5, 5", [5, 10, 20, 35, 55], {"id": "growing_add", "first": 5, "delta": 5}, 80, 17, 0, 0, 0, 17],
        ["example 20: mul_add 3, 1", [0, 1, 4, 13, 40], {"id": "mul_add", "m": 3, "n": 1}, 121, 17, 0, 1, 1, 19],
    ]


## One representative input per row of the tier decision table, in table order:
## [label, terms, rule, next, tier base, Messy, Large, Non-round, d].
func _rv_tier_rows() -> Array:
    return [
        ["add/sub row 1: add n=2 (Beginner)", [2, 4, 6, 8, 10], {"id": "add", "n": 2}, 12, 1, 0, 0, 0, 1],
        ["add/sub row 1: sub n=10 (Beginner)", [100, 90, 80, 70], {"id": "sub", "n": 10}, 60, 1, 0, 0, 0, 1],
        ["add/sub row 2: add n=60 (Easy)", [0, 60, 120, 180], {"id": "add", "n": 60}, 240, 5, 0, 1, 0, 6],
        ["add/sub row 2: sub n=15 (Easy)", [400, 385, 370, 355], {"id": "sub", "n": 15}, 340, 5, 1, 1, 0, 7],
        ["mul row 1: n=2 (Easy)", [1, 2, 4, 8, 16], {"id": "mul", "n": 2}, 32, 5, 0, 0, 1, 6],
        ["mul row 2: n=4, answer 256 (Intermediate)", [1, 4, 16, 64], {"id": "mul", "n": 4}, 256, 9, 0, 1, 1, 11],
        ["mul row 3: n=4, answer 768 (Advanced)", [3, 12, 48, 192], {"id": "mul", "n": 4}, 768, 13, 0, 1, 1, 15],
        ["div row 1: n=2 (Easy)", [64, 32, 16, 8], {"id": "div", "n": 2}, 4, 5, 0, 0, 0, 5],
        ["div row 2: n=4 (Intermediate)", [2048, 512, 128, 32], {"id": "div", "n": 4}, 8, 9, 0, 0, 0, 9],
        ["fibonacci row 1: canonical (Easy)", [1, 1, 2, 3, 5], {"id": "fibonacci"}, 8, 5, 0, 0, 0, 5],
        ["fibonacci row 2: other start (Intermediate)", [2, 3, 5, 8, 13], {"id": "fibonacci"}, 21, 9, 0, 0, 1, 10],
        ["square row 1: canonical (Easy)", [1, 4, 9, 16, 25], {"id": "square"}, 36, 5, 0, 0, 1, 6],
        ["square row 2: t[0] above 1 (Intermediate)", [4, 9, 16, 25, 36], {"id": "square"}, 49, 9, 0, 0, 1, 10],
        ["cube row 1: canonical (Intermediate)", [1, 8, 27, 64, 125], {"id": "cube"}, 216, 9, 0, 1, 1, 11],
        ["cube row 2: t[0] above 1 (Advanced)", [8, 27, 64, 125], {"id": "cube"}, 216, 13, 0, 1, 1, 15],
        ["alt_add row 1: both steps at most 9 (Intermediate)", [5, 7, 10, 12, 15, 17], {"id": "alt_add", "x": 2, "y": 3}, 20, 9, 0, 0, 0, 9],
        ["alt_add row 2: one step 10 or more (Advanced)", [0, 10, 15, 25, 30], {"id": "alt_add", "x": 10, "y": 5}, 40, 13, 0, 0, 0, 13],
        ["alt_add row 3: both steps 10 or more (Expert)", [10, 20, 40, 50, 70], {"id": "alt_add", "x": 10, "y": 20}, 80, 17, 0, 0, 0, 17],
        ["growing_add row 1: first 1, delta 1 (Intermediate)", [2, 3, 5, 8, 12], {"id": "growing_add", "first": 1, "delta": 1}, 17, 9, 0, 0, 0, 9],
        ["growing_add row 2: delta at most 4 (Advanced)", [3, 5, 9, 15, 23, 33], {"id": "growing_add", "first": 2, "delta": 2}, 45, 13, 0, 0, 1, 14],
        ["growing_add row 3: delta 5 or more (Expert)", [5, 10, 20, 35, 55], {"id": "growing_add", "first": 5, "delta": 5}, 80, 17, 0, 0, 0, 17],
        ["mul_add row 1: m=2 and n at most 9 (Advanced)", [3, 7, 15, 31, 63], {"id": "mul_add", "m": 2, "n": 1}, 127, 13, 0, 1, 1, 15],
        ["mul_add row 2: n 10 or more (Expert)", [3, 16, 42, 94, 198], {"id": "mul_add", "m": 2, "n": 10}, 406, 17, 0, 1, 1, 19],
        ["mul_add row 2: m 3 or more (Expert)", [0, 1, 4, 13, 40], {"id": "mul_add", "m": 3, "n": 1}, 121, 17, 0, 1, 1, 19],
    ]


## Exact boundaries of every tier predicate and every modifier: [label, terms, rule, next, d].
## The tier base and modifiers behind each d are in the label or worked out in the design tables.
func _rv_boundary_rows() -> Array:
    return [
        # add and sub: step 10 is small, 11 is not, round steps up to 50 are Beginner, 60 and above are Easy.
        ["add n=10 (small step)", [0, 10, 20, 30], {"id": "add", "n": 10}, 40, 1],
        ["add n=11 (first step above 10)", [0, 11, 22, 33], {"id": "add", "n": 11}, 44, 7],
        ["add n=9 (Messy)", [1, 10, 19, 28], {"id": "add", "n": 9}, 37, 3],
        ["add n=19", [5, 24, 43, 62], {"id": "add", "n": 19}, 81, 7],
        ["add n=20 (round step)", [5, 25, 45, 65], {"id": "add", "n": 20}, 85, 2],
        ["add n=29", [0, 29, 58, 87], {"id": "add", "n": 29}, 116, 8],
        ["add n=30 (round step)", [0, 30, 60, 90], {"id": "add", "n": 30}, 120, 2],
        ["add n=39", [0, 39, 78, 117], {"id": "add", "n": 39}, 156, 8],
        ["add n=40 (round step)", [0, 40, 80, 120], {"id": "add", "n": 40}, 160, 2],
        ["add n=49", [0, 49, 98, 147], {"id": "add", "n": 49}, 196, 8],
        ["add n=50 (largest round Beginner step)", [0, 50, 100, 150], {"id": "add", "n": 50}, 200, 2],
        ["add n=51", [0, 51, 102, 153], {"id": "add", "n": 51}, 204, 8],
        ["add n=60 (round step above 50)", [0, 60, 120, 180], {"id": "add", "n": 60}, 240, 6],
        ["add n=1000", [0, 1000, 2000, 3000], {"id": "add", "n": 1000}, 4000, 6],
        ["add n=10 with max_term 500", [470, 480, 490, 500], {"id": "add", "n": 10}, 510, 2],
        ["add n=10 with max_term 510", [480, 490, 500, 510], {"id": "add", "n": 10}, 520, 6],
        ["sub n=10 with max_term 500 (absolute value)", [-470, -480, -490, -500], {"id": "sub", "n": 10}, -510, 2],
        ["sub n=10 with max_term 510 (absolute value)", [-480, -490, -500, -510], {"id": "sub", "n": 10}, -520, 6],
        ["add n=1 near the value limit", [999996, 999997, 999998, 999999], {"id": "add", "n": 1}, 1000000, 6],
        # Non-round and Large boundaries on the answer.
        ["answer 19 (below 20, no Non-round)", [15, 16, 17, 18], {"id": "add", "n": 1}, 19, 1],
        ["answer 20 (round)", [16, 17, 18, 19], {"id": "add", "n": 1}, 20, 1],
        ["answer 21 (first Non-round)", [17, 18, 19, 20], {"id": "add", "n": 1}, 21, 2],
        ["answer 99 (Non-round, not Large)", [95, 96, 97, 98], {"id": "add", "n": 1}, 99, 2],
        ["answer 100 (Large, round)", [96, 97, 98, 99], {"id": "add", "n": 1}, 100, 2],
        ["answer 101 (Large and Non-round)", [97, 98, 99, 100], {"id": "add", "n": 1}, 101, 3],
        ["answer -21 (absolute value)", [-17, -18, -19, -20], {"id": "sub", "n": 1}, -21, 2],
        # Messy parameter: 5 is not Messy, 6 is, 10 is round.
        ["add n=5 (not Messy)", [1, 6, 11, 16], {"id": "add", "n": 5}, 21, 2],
        ["add n=6 (Messy)", [1, 7, 13, 19], {"id": "add", "n": 6}, 25, 3],
        # mul: n of 2 or 3 is Easy whatever the answer, n of 4 or more splits at an answer of 500.
        ["mul n=2", [3, 6, 12, 24], {"id": "mul", "n": 2}, 48, 6],
        ["mul n=3 with an answer above 500 stays Easy", [100, 300, 900, 2700], {"id": "mul", "n": 3}, 8100, 6],
        ["mul n=4, answer 256", [1, 4, 16, 64], {"id": "mul", "n": 4}, 256, 11],
        ["mul n=4, answer 512", [2, 8, 32, 128], {"id": "mul", "n": 4}, 512, 15],
        ["mul n=5, answer 625", [1, 5, 25, 125], {"id": "mul", "n": 5}, 625, 15],
        ["mul n=10, answer 10000", [1, 10, 100, 1000], {"id": "mul", "n": 10}, 10000, 14],
        ["mul n=4 with negative terms", [-1, -4, -16, -64], {"id": "mul", "n": 4}, -256, 11],
        ["mul n=4 zero chain", [0, 0, 0, 0], {"id": "mul", "n": 4}, 0, 9],
        ["mul n=2 zero chain", [0, 0, 0, 0], {"id": "mul", "n": 2}, 0, 5],
        ["mul n=6", [2, 12, 72, 432], {"id": "mul", "n": 6}, 2592, 16],
        ["mul n=2 with the largest answer", [62500, 125000, 250000, 500000], {"id": "mul", "n": 2}, 1000000, 6],
        # div: n of 2 or 3 is Easy, 4 or more is Intermediate.
        ["div n=2", [64, 32, 16, 8], {"id": "div", "n": 2}, 4, 5],
        ["div n=3", [486, 162, 54, 18], {"id": "div", "n": 3}, 6, 5],
        ["div n=4", [2048, 512, 128, 32], {"id": "div", "n": 4}, 8, 9],
        ["div n=5", [1250, 250, 50, 10], {"id": "div", "n": 5}, 2, 9],
        ["div n=6 (Messy)", [2592, 432, 72, 12], {"id": "div", "n": 6}, 2, 10],
        ["div n=7 (Messy)", [2401, 343, 49, 7], {"id": "div", "n": 7}, 1, 10],
        ["div n=10 (round, not Messy)", [10000, 1000, 100, 10], {"id": "div", "n": 10}, 1, 9],
        ["div n=2 with negative terms", [-64, -32, -16, -8], {"id": "div", "n": 2}, -4, 5],
        ["div n=2 zero chain", [0, 0, 0, 0], {"id": "div", "n": 2}, 0, 5],
        # fibonacci: only (1, 1) and (0, 1) starts are canonical.
        ["fibonacci 1, 1 (canonical)", [1, 1, 2, 3, 5], {"id": "fibonacci"}, 8, 5],
        ["fibonacci 0, 1 (canonical)", [0, 1, 1, 2, 3], {"id": "fibonacci"}, 5, 5],
        ["fibonacci 1, 1 with 4 terms", [1, 1, 2, 3], {"id": "fibonacci"}, 5, 5],
        ["fibonacci 1, 2 (later slice, not canonical)", [1, 2, 3, 5, 8], {"id": "fibonacci"}, 13, 9],
        ["fibonacci 1, 0 (not canonical)", [1, 0, 1, 1, 2], {"id": "fibonacci"}, 3, 9],
        ["fibonacci 2, 3", [2, 3, 5, 8, 13], {"id": "fibonacci"}, 21, 10],
        ["fibonacci 3, 4", [3, 4, 7, 11, 18, 29], {"id": "fibonacci"}, 47, 10],
        ["fibonacci 0, 0 (degenerate)", [0, 0, 0, 0], {"id": "fibonacci"}, 0, 9],
        ["fibonacci with negative terms", [-1, -1, -2, -3, -5], {"id": "fibonacci"}, -8, 9],
        ["fibonacci canonical, 8 terms", [1, 1, 2, 3, 5, 8, 13, 21], {"id": "fibonacci"}, 34, 6],
        ["fibonacci 0, 1, 8 terms", [0, 1, 1, 2, 3, 5, 8, 13], {"id": "fibonacci"}, 21, 6],
        ["fibonacci 21, 34 (Large)", [21, 34, 55, 89, 144], {"id": "fibonacci"}, 233, 11],
        # square and cube: only t[0] of 1 is canonical.
        ["square from 1", [1, 4, 9, 16], {"id": "square"}, 25, 6],
        ["square from 1, 8 terms", [1, 4, 9, 16, 25, 36, 49, 64], {"id": "square"}, 81, 6],
        ["square from 4", [4, 9, 16, 25], {"id": "square"}, 36, 10],
        ["square from 9", [9, 16, 25, 36], {"id": "square"}, 49, 10],
        ["square, answer 100 (Large, round)", [36, 49, 64, 81], {"id": "square"}, 100, 10],
        ["square from 81 (Large and Non-round)", [81, 100, 121, 144], {"id": "square"}, 169, 11],
        ["square from 100", [100, 121, 144, 169], {"id": "square"}, 196, 11],
        ["cube from 1", [1, 8, 27, 64], {"id": "cube"}, 125, 11],
        ["cube from 1, 8 terms", [1, 8, 27, 64, 125, 216, 343, 512], {"id": "cube"}, 729, 11],
        ["cube from 8 (not canonical)", [8, 27, 64, 125], {"id": "cube"}, 216, 15],
        ["cube, answer 1000 (round)", [216, 343, 512, 729], {"id": "cube"}, 1000, 14],
        ["cube from 125", [125, 216, 343, 512], {"id": "cube"}, 729, 15],
        ["cube from 729", [729, 1000, 1331, 1728], {"id": "cube"}, 2197, 15],
        # alt_add: the number of steps that are 10 or more decides the tier, the order does not.
        ["alt_add 2, 3", [5, 7, 10, 12, 15, 17], {"id": "alt_add", "x": 2, "y": 3}, 20, 9],
        ["alt_add 2, 3 with 4 terms (rating accepts 4)", [5, 7, 10, 12], {"id": "alt_add", "x": 2, "y": 3}, 15, 9],
        ["alt_add 1, 1", [1, 2, 3, 4, 5], {"id": "alt_add", "x": 1, "y": 1}, 6, 9],
        ["alt_add 9, 9 (Messy)", [0, 9, 18, 27, 36], {"id": "alt_add", "x": 9, "y": 9}, 45, 11],
        ["alt_add 10, 5", [0, 10, 15, 25, 30], {"id": "alt_add", "x": 10, "y": 5}, 40, 13],
        ["alt_add 5, 10 (order does not matter)", [0, 5, 15, 20, 30], {"id": "alt_add", "x": 5, "y": 10}, 35, 14],
        ["alt_add 9, 10", [0, 9, 19, 28, 38], {"id": "alt_add", "x": 9, "y": 10}, 47, 15],
        ["alt_add 10, 9", [0, 10, 19, 29, 38], {"id": "alt_add", "x": 10, "y": 9}, 48, 15],
        ["alt_add 10, 10", [0, 10, 20, 30, 40], {"id": "alt_add", "x": 10, "y": 10}, 50, 17],
        ["alt_add 10, 20", [10, 20, 40, 50, 70], {"id": "alt_add", "x": 10, "y": 20}, 80, 17],
        ["alt_add 1000, 1000", [0, 1000, 2000, 3000, 4000], {"id": "alt_add", "x": 1000, "y": 1000}, 5000, 18],
        ["alt_add 12, 5", [10, 22, 27, 39, 44], {"id": "alt_add", "x": 12, "y": 5}, 56, 15],
        # growing_add: only (1, 1) is Intermediate, delta of 1 to 4 is Advanced, delta of 5 or more is Expert.
        ["growing_add 1, 1", [2, 3, 5, 8, 12], {"id": "growing_add", "first": 1, "delta": 1}, 17, 9],
        ["growing_add 1, 1 with a larger answer", [6, 7, 9, 12, 16, 21], {"id": "growing_add", "first": 1, "delta": 1}, 27, 10],
        ["growing_add 2, 2", [3, 5, 9, 15, 23, 33], {"id": "growing_add", "first": 2, "delta": 2}, 45, 14],
        ["growing_add 1, 4 (largest Advanced delta)", [0, 1, 6, 15, 28], {"id": "growing_add", "first": 1, "delta": 4}, 45, 14],
        ["growing_add 1, 5 (smallest Expert delta)", [0, 1, 7, 18, 34], {"id": "growing_add", "first": 1, "delta": 5}, 55, 18],
        ["growing_add 5, 5", [5, 10, 20, 35, 55], {"id": "growing_add", "first": 5, "delta": 5}, 80, 17],
        ["growing_add 2, 1 (first not 1)", [0, 2, 5, 9, 14], {"id": "growing_add", "first": 2, "delta": 1}, 20, 13],
        ["growing_add 3, 1", [1, 4, 8, 13, 19, 26, 34], {"id": "growing_add", "first": 3, "delta": 1}, 43, 14],
        ["growing_add 1, 2 (delta not 1)", [0, 1, 4, 9, 16], {"id": "growing_add", "first": 1, "delta": 2}, 25, 14],
        ["growing_add 6, 1 (Messy)", [0, 6, 13, 21, 30], {"id": "growing_add", "first": 6, "delta": 1}, 40, 14],
        ["growing_add 1, 1000", [0, 1, 1002, 3003, 6004], {"id": "growing_add", "first": 1, "delta": 1000}, 10005, 19],
        # mul_add: Advanced only for m = 2 and n at most 9.
        ["mul_add 2, 1", [3, 7, 15, 31, 63], {"id": "mul_add", "m": 2, "n": 1}, 127, 15],
        ["mul_add 2, 1 with 4 terms (rating accepts 4)", [3, 7, 15, 31], {"id": "mul_add", "m": 2, "n": 1}, 63, 14],
        ["mul_add 2, 5", [2, 9, 23, 51, 107], {"id": "mul_add", "m": 2, "n": 5}, 219, 15],
        ["mul_add 2, 9 (largest Advanced n, Messy)", [0, 9, 27, 63, 135], {"id": "mul_add", "m": 2, "n": 9}, 279, 16],
        ["mul_add 2, 10 (smallest Expert n)", [3, 16, 42, 94, 198], {"id": "mul_add", "m": 2, "n": 10}, 406, 19],
        ["mul_add 3, 1 (smallest Expert m)", [0, 1, 4, 13, 40], {"id": "mul_add", "m": 3, "n": 1}, 121, 19],
        ["mul_add 3, 10", [2, 16, 58, 184, 562], {"id": "mul_add", "m": 3, "n": 10}, 1696, 19],
        ["mul_add 6, 1 (Messy, highest rating)", [0, 1, 7, 43, 259], {"id": "mul_add", "m": 6, "n": 1}, 1555, 20],
    ]


## Known non-monotonic boundaries (Requirement 2.18): [label, terms A, rule A, next A, d A, terms B, rule B, next B, d B].
## B has a larger parameter or a smaller answer than A and rates lower, except the last row, which rises.
func _rv_known_drops() -> Array:
    return [
        ["round step 19 to 20 loses the tier (-5)", [5, 24, 43, 62], {"id": "add", "n": 19}, 81, 7, [5, 25, 45, 65], {"id": "add", "n": 20}, 85, 2],
        ["round step 29 to 30", [0, 29, 58, 87], {"id": "add", "n": 29}, 116, 8, [0, 30, 60, 90], {"id": "add", "n": 30}, 120, 2],
        ["round step 39 to 40", [0, 39, 78, 117], {"id": "add", "n": 39}, 156, 8, [0, 40, 80, 120], {"id": "add", "n": 40}, 160, 2],
        ["round step 49 to 50", [0, 49, 98, 147], {"id": "add", "n": 49}, 196, 8, [0, 50, 100, 150], {"id": "add", "n": 50}, 200, 2],
        ["round step 11 to 20", [0, 11, 22, 33], {"id": "add", "n": 11}, 44, 7, [0, 20, 40, 60], {"id": "add", "n": 20}, 80, 1],
        ["parameter 9 to 10 loses Messy (-1)", [1, 10, 19, 28, 37], {"id": "add", "n": 9}, 46, 3, [1, 11, 21, 31, 41], {"id": "add", "n": 10}, 51, 2],
        ["mul 9 to 10 loses Messy and Non-round", [1, 9, 81, 729], {"id": "mul", "n": 9}, 6561, 16, [1, 10, 100, 1000], {"id": "mul", "n": 10}, 10000, 14],
        ["answer 29 to 30 loses Non-round (-1)", [1, 8, 15, 22], {"id": "add", "n": 7}, 29, 3, [2, 9, 16, 23], {"id": "add", "n": 7}, 30, 2],
        ["answer 109 to 110 loses Non-round", [105, 106, 107, 108], {"id": "add", "n": 1}, 109, 3, [106, 107, 108, 109], {"id": "add", "n": 1}, 110, 2],
        ["a larger sub step lowers the answer (-1)", [450, 445, 440, 435, 430], {"id": "sub", "n": 5}, 425, 3, [450, 400, 350, 300, 250], {"id": "sub", "n": 50}, 200, 2],
        ["later slice of fibonacci rises (+4, not a fall)", [1, 1, 2, 3, 5], {"id": "fibonacci"}, 8, 5, [1, 2, 3, 5, 8], {"id": "fibonacci"}, 13, 9],
    ]


## Literal inputs that must give -1, one defect each: [label, terms, rule].
func _rv_invalid_rows() -> Array:
    return [
        ["3 terms", [1, 2, 3], {"id": "add", "n": 1}],
        ["9 terms", [1, 2, 3, 4, 5, 6, 7, 8, 9], {"id": "add", "n": 1}],
        ["no terms", [], {"id": "add", "n": 1}],
        ["float item", [1, 2.0, 3, 4], {"id": "add", "n": 1}],
        ["string item", [1, "2", 3, 4], {"id": "add", "n": 1}],
        ["null item", [1, null, 3, 4], {"id": "add", "n": 1}],
        ["bool item", [1, true, 3, 4], {"id": "add", "n": 1}],
        ["nested array item", [1, [2], 3, 4], {"id": "add", "n": 1}],
        ["item above MAX_ABS_VALUE", [1000001, 1000002, 1000003, 1000004], {"id": "add", "n": 1}],
        ["add: a term breaks the rule", [1, 2, 3, 5], {"id": "add", "n": 1}],
        ["mul: a term breaks the rule", [3, 6, 12, 25], {"id": "mul", "n": 2}],
        ["unknown rule id", [1, 2, 3, 4], {"id": "pow", "n": 1}],
        ["rule id in capitals", [1, 2, 3, 4], {"id": "ADD", "n": 1}],
        ["missing rule id", [1, 2, 3, 4], {"n": 1}],
        ["missing parameter", [1, 2, 3, 4], {"id": "add"}],
        ["extra parameter", [1, 2, 3, 4], {"id": "add", "n": 1, "m": 2}],
        ["float parameter", [1, 2, 3, 4], {"id": "add", "n": 1.0}],
        ["string parameter", [1, 2, 3, 4], {"id": "add", "n": "1"}],
        ["add n=0 (terms follow it)", [5, 5, 5, 5], {"id": "add", "n": 0}],
        ["add n=1001 (terms follow it)", [0, 1001, 2002, 3003], {"id": "add", "n": 1001}],
        ["mul n=1 (terms follow it)", [3, 3, 3, 3], {"id": "mul", "n": 1}],
        ["div n=1 (terms follow it)", [3, 3, 3, 3], {"id": "div", "n": 1}],
        ["mul_add m=1 (terms follow it)", [0, 1, 2, 3], {"id": "mul_add", "m": 1, "n": 1}],
        ["div: the next term is not exact", [8, 4, 2, 1], {"id": "div", "n": 2}],
        ["div: a term is not exact", [10, 5, 2, 1], {"id": "div", "n": 2}],
        ["square start is not a perfect square", [2, 5, 10, 17], {"id": "square"}],
        ["square start 0", [0, 1, 4, 9], {"id": "square"}],
        ["cube start 0", [0, 1, 8, 27], {"id": "cube"}],
        ["cube start is not a perfect cube", [2, 9, 28, 65], {"id": "cube"}],
        ["fibonacci: a term breaks the rule", [1, 1, 2, 4], {"id": "fibonacci"}],
        ["add: the next term is above MAX_ABS_VALUE", [999997, 999998, 999999, 1000000], {"id": "add", "n": 1}],
        ["mul: the next term is above MAX_ABS_VALUE", [125000, 250000, 500000, 1000000], {"id": "mul", "n": 2}],
    ]


## "" when one literal row holds: arithmetic, the next term, the literal rating, the reference, repeatability, no change.
func _rv_literal_problem(label: String, terms: Array, rule: Dictionary, next: int, expected: int, arithmetic: int = -1) -> String:
    if arithmetic >= 0 and arithmetic != expected:
        return "%s: table literals disagree, parts add up to %d but d is %d" % [label, arithmetic, expected]
    var before: String = var_to_str([terms, rule])
    var produced: Dictionary = PuzzleBank.compute_next_term(terms, rule)
    if not produced["ok"] or int(produced["value"]) != next:
        return "%s: compute_next_term gave %s, expected %d" % [label, str(produced), next]
    var reference: int = _rv_rating(rule, terms, next)
    if reference != expected:
        return "%s: reference rating %d differs from the literal %d" % [label, reference, expected]
    var first: int = PuzzleBank.rubric_rating(terms, rule)
    var second: int = PuzzleBank.rubric_rating(terms, rule)
    if first != expected:
        return "%s: rubric_rating gave %d, expected %d" % [label, first, expected]
    if second != first:
        return "%s: second call gave %d, first gave %d" % [label, second, first]
    if var_to_str([terms, rule]) != before:
        return "%s: rubric_rating changed its arguments" % label
    return ""


func test_rubric_examples() -> void:
    var examples: Array = _rv_worked_examples()
    check("Rubric v2: %d worked examples present" % RV_EXAMPLE_COUNT, examples.size() == RV_EXAMPLE_COUNT, "found %d" % examples.size())
    for entry in examples:
        var problem: String = _rv_literal_problem(entry[0], entry[1], entry[2], entry[3], entry[8], int(entry[4]) + int(entry[5]) + int(entry[6]) + int(entry[7]))
        check("Rubric v2 worked %s gives d = %d" % [entry[0], entry[8]], problem.is_empty(), problem)
    var rows: Array = _rv_tier_rows()
    for entry in rows:
        var problem: String = _rv_literal_problem(entry[0], entry[1], entry[2], entry[3], entry[8], int(entry[4]) + int(entry[5]) + int(entry[6]) + int(entry[7]))
        check("Rubric v2 tier table %s gives d = %d" % [entry[0], entry[8]], problem.is_empty(), problem)
    # Tier order, per rule id: the bases of the decision table rows never fall from one row to the next.
    var expected_bases: Dictionary = {
        "add": [1, 5], "sub": [1, 5], "mul": [5, 9, 13], "div": [5, 9], "fibonacci": [5, 9], "square": [5, 9],
        "cube": [9, 13], "alt_add": [9, 13, 17], "growing_add": [9, 13, 17], "mul_add": [13, 17],
    }
    var row_bases: Dictionary = {}
    for entry in rows:
        var rule_id: String = entry[2]["id"]
        if not row_bases.has(rule_id):
            row_bases[rule_id] = []
        if not (row_bases[rule_id] as Array).has(entry[4]):
            row_bases[rule_id].append(entry[4])
    for rule_id in expected_bases.keys():
        var bases: Array = row_bases.get(rule_id, [])
        var non_decreasing: bool = true
        for index in range(1, bases.size()):
            if int(bases[index]) < int(bases[index - 1]):
                non_decreasing = false
        check("Rubric v2 tier order %s: row bases %s never fall" % [rule_id, str(expected_bases[rule_id])], bases == expected_bases[rule_id] and non_decreasing, "rows gave %s" % str(bases))
    var full_order: Array = []
    for rule_id in ["add", "mul", "div", "fibonacci", "square", "cube", "alt_add", "growing_add", "mul_add"]:
        full_order.append_array(expected_bases[rule_id])
    check("Rubric v2 tier order: the table bases listed in design.md are 1, 5, 5, 9, 13, 5, 9, 5, 9, 5, 9, 9, 13, 9, 13, 17, 9, 13, 17, 13, 17", full_order == [1, 5, 5, 9, 13, 5, 9, 5, 9, 5, 9, 9, 13, 9, 13, 17, 9, 13, 17, 13, 17], str(full_order))


func test_rubric_v2_boundaries() -> void:
    var problems: Array[String] = []
    var rows: Array = _rv_boundary_rows()
    for entry in rows:
        _rv_note(problems, _rv_literal_problem(entry[0], entry[1], entry[2], entry[3], entry[4]))
    _rv_report("Rubric v2 boundaries: every tier predicate and every modifier threshold gives its literal rating", problems, rows.size())
    var drops: Array = _rv_known_drops()
    var drop_problems: Array[String] = []
    for entry in drops:
        _rv_note(drop_problems, _rv_literal_problem("%s (A)" % entry[0], entry[1], entry[2], entry[3], entry[4]))
        _rv_note(drop_problems, _rv_literal_problem("%s (B)" % entry[0], entry[5], entry[6], entry[7], entry[8]))
    _rv_report("Rubric v2 known non-monotonic boundaries (Requirement 2.18): both inputs of every example give their literal ratings", drop_problems, drops.size() * 2)
    var changes: Array = []
    for entry in drops:
        changes.append(int(entry[8]) - int(entry[4]))
    check("Rubric v2 known boundaries: the changes are -5, -6, -6, -6, -6, -1, -2, -1, -1, -1 and +4", changes == [-5, -6, -6, -6, -6, -1, -2, -1, -1, -1, 4], str(changes))
    # Invalid input.
    var invalid_problems: Array[String] = []
    for entry in _rv_invalid_rows():
        var before: String = var_to_str([entry[1], entry[2]])
        var actual: int = PuzzleBank.rubric_rating(entry[1], entry[2])
        if actual != -1:
            _rv_note(invalid_problems, "%s gave %d instead of -1" % [entry[0], actual])
        if var_to_str([entry[1], entry[2]]) != before:
            _rv_note(invalid_problems, "%s changed its arguments" % entry[0])
    _rv_report("Rubric v2 invalid input gives -1 and leaves the arguments unchanged", invalid_problems, _rv_invalid_rows().size())


## The rating reads only terms and rule (Requirement 2.16). Every shipped puzzle is rated again after each
## other field is changed: answer, question, options, hints and stored rating. The validator does notice
## the changes of `a`, `q` and `o`, so the unchanged rating is not a vacuous result.
func test_rubric_reads_only_terms_and_rule() -> void:
    var problems: Array[String] = []
    var noticed: int = 0
    var rated: int = 0
    var bank: Dictionary = PuzzleBank.get_bank()
    for level in PuzzleBank.LEVELS:
        for puzzle in bank[level]:
            var base_rating: int = PuzzleBank.rubric_rating(puzzle["terms"], puzzle["rule"])
            var variants: Array = [
                {"a": int(puzzle["a"]) + 1}, {"a": -int(puzzle["a"]) - 7}, {"a": 0},
                {"q": "not the question"}, {"o": [1, 2, 3, 4]}, {"o": [int(puzzle["a"]), 0, -1, -2]},
                {"hint": ""}, {"hint": "The answer is %d." % int(puzzle["a"])}, {"hint_sw": "Jibu ni zaidi."}, {"d": 99}, {"d": 1},
            ]
            for variant in variants:
                var changed: Dictionary = puzzle.duplicate(true)
                changed.merge(variant, true)
                rated += 1
                var actual: int = PuzzleBank.rubric_rating(changed["terms"], changed["rule"])
                if actual != base_rating:
                    _rv_note(problems, "%s with %s: rating %d, was %d" % [level, str(variant.keys()), actual, base_rating])
                if (variant.has("a") or variant.has("q") or variant.has("o")) and not PuzzleBank.validate_puzzle(changed, level).is_empty():
                    noticed += 1
    _rv_report("Rubric v2 rating ignores a, q, o, hints and d for all shipped puzzles", problems, rated)
    check("Rubric v2 independence is not vacuous: the validator reports the changed a, q and o fields", noticed > 0, "validator noticed %d changes" % noticed)


## ---------------------------------------------------------------------------
## TOO_FEW_TERMS and NEAR_DUPLICATE tests (task 6.11). Validates: Requirements 3.17, 3.18.
## ---------------------------------------------------------------------------
## A valid puzzle for `rule` and `terms`. The answer comes from the test-local reference unless `answer` is given.
func _nd_puzzle(rule: Dictionary, terms: Array, level: String, answer: int = -999999999) -> Dictionary:
    var correct: int = int(_p10_ref_step(rule["id"], rule, terms)["value"])
    var stored: int = correct if answer == -999999999 else answer
    return {
        "q": _p10_question(terms),
        "terms": terms.duplicate(),
        "a": stored,
        "o": [stored, stored + 1, stored + 2, stored + 3],
        "hint": "Look at the pattern.",
        "hint_sw": "Angalia mfumo.",
        "d": int(P3_BANDS[level][0]),
        "rule": rule.duplicate(),
    }


## A bank with the given puzzles: entries are [level, rule, terms]. Levels without entries stay empty.
func _nd_bank(entries: Array) -> Dictionary:
    var bank: Dictionary = {}
    for level in PuzzleBank.LEVELS:
        bank[level] = []
    for entry in entries:
        bank[entry[0]].append(_nd_puzzle(entry[1], entry[2], entry[0]))
    return bank


func _nd_signature(errors: Array) -> Array:
    var items: Array = []
    for issue in errors:
        items.append("%s %s[%d] %s" % [issue["code"], issue["level"], int(issue["index"]), issue["field"]])
    items.sort()
    return items


## The near-duplicate errors as [later level, later index, earlier "level[index]", reason text].
func _nd_near_errors(errors: Array) -> Array:
    var found: Array = []
    for issue in errors:
        if issue["code"] != "NEAR_DUPLICATE":
            continue
        var message: String = issue["message"]
        var prefix: String = "Near-duplicate of "
        var colon: int = message.find(":")
        var earlier: String = message.substr(prefix.length(), colon - prefix.length()) if message.begins_with(prefix) and colon > 0 else "?"
        found.append([issue["level"], int(issue["index"]), earlier, message.substr(colon + 1).strip_edges() if colon > 0 else message, issue["field"]])
    return found


## One regression case. `expected` rows are [later level, later index, earlier level, earlier index, reason fragment].
## `others` are the other validation errors that the fixture is expected to report, as signatures.
func _nd_run(name: String, entries: Array, expected: Array, others: Array = []) -> void:
    var bank: Dictionary = _nd_bank(entries)
    var before: String = var_to_str(bank)
    var errors: Array = PuzzleBank.validate_bank(bank, 0, 15)
    var again: Array = PuzzleBank.validate_bank(bank, 0, 15)
    var near: Array = _nd_near_errors(errors)
    var problems: Array[String] = []
    if near.size() != expected.size():
        problems.append("%d near-duplicate error(s), expected %d: %s" % [near.size(), expected.size(), str(near)])
    for row in expected:
        var earlier: String = "%s[%d]" % [row[2], row[3]]
        var matches: int = 0
        for found in near:
            if found[0] == row[0] and found[1] == row[1] and found[2] == earlier and str(found[3]).contains(row[4]) and found[4] == "terms":
                matches += 1
        if matches != 1:
            problems.append("expected exactly one error on %s[%d] naming %s with '%s', found %d in %s" % [row[0], row[1], earlier, row[4], matches, str(near)])
    var other_signatures: Array = []
    for item in _nd_signature(errors):
        if not str(item).begins_with("NEAR_DUPLICATE"):
            other_signatures.append(item)
    var sorted_others: Array = others.duplicate()
    sorted_others.sort()
    if other_signatures != sorted_others:
        problems.append("other errors %s, expected %s" % [str(other_signatures), str(sorted_others)])
    if var_to_str(errors) != var_to_str(again):
        problems.append("two calls gave different errors")
    if var_to_str(bank) != before:
        problems.append("validate_bank changed the bank")
    check("Near-duplicate %s" % name, problems.is_empty(), "; ".join(problems))


func test_v2_too_few_terms() -> void:
    check("MIN_TERMS_BY_RULE lists alt_add, growing_add and mul_add with 5 and nothing else", var_to_str(PuzzleBank.MIN_TERMS_BY_RULE) == var_to_str({"alt_add": 5, "growing_add": 5, "mul_add": 5}), var_to_str(PuzzleBank.MIN_TERMS_BY_RULE))
    var alt_rule: Dictionary = {"id": "alt_add", "x": 2, "y": 3}
    var growing_rule: Dictionary = {"id": "growing_add", "first": 1, "delta": 1}
    var mul_add_rule: Dictionary = {"id": "mul_add", "m": 2, "n": 1}
    # [name, rule, terms, level, expected signatures]
    var cases: Array = [
        ["alt_add x=2 y=3 [5, 7, 10, 12], a = 15 (design example)", alt_rule, [5, 7, 10, 12], "intermediate", ["TOO_FEW_TERMS terms"]],
        ["alt_add with 5 terms", alt_rule, [5, 7, 10, 12, 15], "intermediate", []],
        ["alt_add with 8 terms", alt_rule, [5, 7, 10, 12, 15, 17, 20, 22], "intermediate", []],
        ["growing_add with 4 terms", growing_rule, [2, 3, 5, 8], "intermediate", ["TOO_FEW_TERMS terms"]],
        ["growing_add with 5 terms", growing_rule, [2, 3, 5, 8, 12], "intermediate", []],
        ["mul_add with 4 terms", mul_add_rule, [3, 7, 15, 31], "advanced", ["TOO_FEW_TERMS terms"]],
        ["mul_add with 5 terms", mul_add_rule, [3, 7, 15, 31, 63], "advanced", []],
        ["add with 4 terms", {"id": "add", "n": 2}, [2, 4, 6, 8], "beginner", []],
        ["sub with 4 terms", {"id": "sub", "n": 10}, [100, 90, 80, 70], "beginner", []],
        ["mul with 4 terms", {"id": "mul", "n": 2}, [3, 6, 12, 24], "easy", []],
        ["div with 4 terms", {"id": "div", "n": 2}, [64, 32, 16, 8], "easy", []],
        ["square with 4 terms", {"id": "square"}, [1, 4, 9, 16], "easy", []],
        ["cube with 4 terms", {"id": "cube"}, [1, 8, 27, 64], "intermediate", []],
        ["fibonacci with 4 terms", {"id": "fibonacci"}, [1, 1, 2, 3], "easy", []],
    ]
    for entry in cases:
        var puzzle: Dictionary = _nd_puzzle(entry[1], entry[2], entry[3])
        var before: String = var_to_str(puzzle)
        var signature: Array = _vc_signature(PuzzleBank.validate_puzzle(puzzle, entry[3]))
        check("TOO_FEW_TERMS %s" % entry[0], signature == entry[4] and var_to_str(puzzle) == before, "got %s" % str(signature))
    # The answer is still checked: a 4-term alt_add with a wrong answer reports both errors.
    var wrong: Dictionary = _nd_puzzle(alt_rule, [5, 7, 10, 12], "intermediate", 16)
    var wrong_signature: Array = _vc_signature(PuzzleBank.validate_puzzle(wrong, "intermediate"))
    wrong_signature.sort()
    check("TOO_FEW_TERMS with a wrong answer still reports ANSWER_MISMATCH", wrong_signature == ["ANSWER_MISMATCH a", "TOO_FEW_TERMS terms"], str(wrong_signature))
    # TOO_FEW_TERMS is a validation rule only: the math functions and the rating accept 4 terms.
    for entry in [[alt_rule, [5, 7, 10, 12], 15, 9], [growing_rule, [2, 3, 5, 8], 12, 9], [mul_add_rule, [3, 7, 15, 31], 63, 14]]:
        var follows: Array = PuzzleBank.check_terms_follow_rule(entry[1], entry[0])
        var next: Dictionary = PuzzleBank.compute_next_term(entry[1], entry[0])
        check("4 terms of %s: check_terms_follow_rule, compute_next_term and rubric_rating still accept them" % entry[0]["id"], follows.is_empty() and next["ok"] and int(next["value"]) == entry[2] and PuzzleBank.rubric_rating(entry[1], entry[0]) == entry[3], "%s %s %d" % [str(follows), str(next), PuzzleBank.rubric_rating(entry[1], entry[0])])
    # A rule that fails the structure check reports its own errors and no TOO_FEW_TERMS.
    var broken: Dictionary = _nd_puzzle(alt_rule, [5, 7, 10, 12], "intermediate", 15)
    broken["rule"] = {"id": "alt_add", "x": 2}
    check("4-term alt_add with a missing parameter reports no TOO_FEW_TERMS", not _vc_signature(PuzzleBank.validate_puzzle(broken, "intermediate")).has("TOO_FEW_TERMS terms"), str(_vc_signature(PuzzleBank.validate_puzzle(broken, "intermediate"))))
    # Shipped bank: every alt_add, growing_add and mul_add puzzle has at least 5 terms.
    var short_shipped: Array = []
    for level in PuzzleBank.LEVELS:
        var puzzles: Array = PuzzleBank.get_bank()[level]
        for index in range(puzzles.size()):
            var shipped_rule: String = puzzles[index]["rule"]["id"]
            if PuzzleBank.MIN_TERMS_BY_RULE.has(shipped_rule) and puzzles[index]["terms"].size() < int(PuzzleBank.MIN_TERMS_BY_RULE[shipped_rule]):
                short_shipped.append("%s[%d]" % [level, index])
    check("Shipped bank: no alt_add, growing_add or mul_add puzzle has fewer than 5 terms", short_shipped.is_empty(), str(short_shipped))


func test_v2_near_duplicates() -> void:
    var mul_add_2_1: Dictionary = {"id": "mul_add", "m": 2, "n": 1}
    var mul_add_2_3: Dictionary = {"id": "mul_add", "m": 2, "n": 3}
    var mul_add_2_4: Dictionary = {"id": "mul_add", "m": 2, "n": 4}
    var growing_1_1: Dictionary = {"id": "growing_add", "first": 1, "delta": 1}
    # Flagged cases, from the regression table in design.md (fixture indexes, not bank indexes).
    _nd_run("same differences, shifted: advanced mul_add 2,1 and 2,3", [["advanced", mul_add_2_1, [3, 7, 15, 31, 63]], ["advanced", mul_add_2_3, [1, 5, 13, 29, 61]]], [["advanced", 1, "advanced", 0, "same differences [4, 8, 16, 32]"]])
    _nd_run("differences tail: a 4-term puzzle against two puzzles with the same differences", [["advanced", mul_add_2_1, [3, 7, 15, 31, 63]], ["advanced", mul_add_2_3, [1, 5, 13, 29, 61]], ["advanced", mul_add_2_4, [4, 12, 28, 60]]], [["advanced", 1, "advanced", 0, "same differences [4, 8, 16, 32]"], ["advanced", 2, "advanced", 0, "same differences [8, 16, 32]"], ["advanced", 2, "advanced", 1, "same differences [8, 16, 32]"]], ["TOO_FEW_TERMS advanced[2] terms"])
    _nd_run("exact reverse: mul 6 and div 6", [["intermediate", {"id": "mul", "n": 6}, [2, 12, 72, 432]], ["intermediate", {"id": "div", "n": 6}, [2592, 432, 72, 12]]], [["intermediate", 1, "intermediate", 0, "reversed shared run of 5 values"]])
    _nd_run("scaled mirror, scale 32: mul 4 [1, 4, 16, 64] and div 4 [2048, 512, 128, 32]", [["intermediate", {"id": "mul", "n": 4}, [1, 4, 16, 64]], ["intermediate", {"id": "div", "n": 4}, [2048, 512, 128, 32]]], [["intermediate", 1, "intermediate", 0, "mirror"]])
    _nd_run("scaled mirror, scale 10: mul 5 [1, 5, 25, 125, 625] and div 5 [1250, 250, 50, 10]", [["intermediate", {"id": "mul", "n": 5}, [1, 5, 25, 125, 625]], ["intermediate", {"id": "div", "n": 5}, [1250, 250, 50, 10]]], [["intermediate", 1, "intermediate", 0, "mirror"]])
    _nd_run("reversed chain: easy mul 2 [3, 6, 12, 24] and div 2 [96, 48, 24, 12, 6]", [["easy", {"id": "mul", "n": 2}, [3, 6, 12, 24]], ["easy", {"id": "div", "n": 2}, [96, 48, 24, 12, 6]]], [["easy", 1, "easy", 0, "reversed shared run of 5 values"]])
    _nd_run("scaled mirror, scale 6: mul 3 [1, 3, 9, 27, 81] and div 3 [486, 162, 54, 18, 6]", [["easy", {"id": "mul", "n": 3}, [1, 3, 9, 27, 81]], ["easy", {"id": "div", "n": 3}, [486, 162, 54, 18, 6]]], [["easy", 1, "easy", 0, "mirror"]])
    _nd_run("fibonacci overlap: [1, 1, 2, 3, 5] and [2, 3, 5, 8, 13]", [["intermediate", {"id": "fibonacci"}, [1, 1, 2, 3, 5]], ["intermediate", {"id": "fibonacci"}, [2, 3, 5, 8, 13]]], [["intermediate", 1, "intermediate", 0, "shared run of 4 values"]])
    _nd_run("cross-level overlap: intermediate [2, 3, 5, 8, 13] and expert [2, 3, 5, 8, 12]", [["intermediate", {"id": "fibonacci"}, [2, 3, 5, 8, 13]], ["expert", growing_1_1, [2, 3, 5, 8, 12]]], [["expert", 0, "intermediate", 0, "shared run of 4 values"]])
    _nd_run("cross-level overlap with two earlier puzzles: expert [2, 3, 5, 8, 12] names both", [["intermediate", {"id": "fibonacci"}, [1, 1, 2, 3, 5]], ["intermediate", {"id": "fibonacci"}, [2, 3, 5, 8, 13]], ["expert", growing_1_1, [2, 3, 5, 8, 12]]], [["intermediate", 1, "intermediate", 0, "shared run of 4 values"], ["expert", 0, "intermediate", 0, "shared run of 4 values"], ["expert", 0, "intermediate", 1, "shared run of 4 values"]])
    _nd_run("square overlap: [1, 4, 9, 16] and [4, 9, 16, 25, 36]", [["intermediate", {"id": "square"}, [1, 4, 9, 16]], ["intermediate", {"id": "square"}, [4, 9, 16, 25, 36]]], [["intermediate", 1, "intermediate", 0, "shared run of 4 values"]])
    _nd_run("flagged: add 2 [2, 4, 6, 8] and [4, 6, 8, 10] share a run of 4", [["beginner", {"id": "add", "n": 2}, [2, 4, 6, 8]], ["beginner", {"id": "add", "n": 2}, [4, 6, 8, 10]]], [["beginner", 1, "beginner", 0, "shared run of 4 values"]])
    _nd_run("flagged: alt_add 2,3 and alt_add 3,2 with differences [3, 2, 3, 2] inside [2, 3, 2, 3, 2]", [["intermediate", {"id": "alt_add", "x": 2, "y": 3}, [5, 7, 10, 12, 15, 17]], ["intermediate", {"id": "alt_add", "x": 3, "y": 2}, [20, 23, 25, 28, 30]]], [["intermediate", 1, "intermediate", 0, "same differences [3, 2, 3, 2]"]])
    _nd_run("cross-level exact terms: the same terms in two levels share a run", [["easy", {"id": "mul", "n": 2}, [3, 6, 12, 24]], ["intermediate", {"id": "mul", "n": 2}, [3, 6, 12, 24]]], [["intermediate", 0, "easy", 0, "shared run of 5 values"]])
    # Not flagged.
    _nd_run("not flagged: add 2 [2, 4, 6, 8] and [12, 14, 16, 18, 20]", [["easy", {"id": "add", "n": 2}, [2, 4, 6, 8]], ["easy", {"id": "add", "n": 2}, [12, 14, 16, 18, 20]]], [])
    _nd_run("not flagged: mul 2 [3, 6, 12, 24] and [9, 18, 36, 72]", [["easy", {"id": "mul", "n": 2}, [3, 6, 12, 24]], ["easy", {"id": "mul", "n": 2}, [9, 18, 36, 72]]], [])
    _nd_run("not flagged: mul 3 [4, 12, 36, 108] and div 3 [486, 162, 54, 18, 6] (6 and 4 do not divide)", [["easy", {"id": "mul", "n": 3}, [4, 12, 36, 108]], ["easy", {"id": "div", "n": 3}, [486, 162, 54, 18, 6]]], [])
    _nd_run("not flagged: square [4, 9, 16, 25, 36] and [25, 36, 49, 64] (shared run of 3)", [["intermediate", {"id": "square"}, [4, 9, 16, 25, 36]], ["intermediate", {"id": "square"}, [25, 36, 49, 64]]], [])
    _nd_run("not flagged: add 4 [3, 7, 11, 15, 19] and sub 4 [40, 36, 32, 28]", [["beginner", {"id": "add", "n": 4}, [3, 7, 11, 15, 19]], ["beginner", {"id": "sub", "n": 4}, [40, 36, 32, 28]]], [])
    # A pair of exact duplicates is DUPLICATE_TERMS only. A puzzle with invalid terms or rule is skipped.
    _nd_run("exact duplicate in one level is DUPLICATE_TERMS only", [["easy", {"id": "mul", "n": 2}, [3, 6, 12, 24]], ["easy", {"id": "mul", "n": 2}, [3, 6, 12, 24]]], [], ["DUPLICATE_TERMS easy[1] terms"])
    var skipped: Dictionary = _nd_bank([["easy", {"id": "mul", "n": 2}, [3, 6, 12, 24]], ["intermediate", {"id": "mul", "n": 2}, [3, 6, 12, 24]]])
    skipped["intermediate"][0]["rule"] = {"id": "mul", "n": 3}
    var skipped_errors: Array = PuzzleBank.validate_bank(skipped, 0, 15)
    check("A puzzle whose terms break its rule is skipped by the near-duplicate check", _nd_near_errors(skipped_errors).is_empty() and not skipped_errors.is_empty(), str(_nd_signature(skipped_errors)))
    # The shipped bank has none (no false positives) and no other error.
    var shipped_errors: Array = PuzzleBank.validate_bank()
    check("Shipped bank: validate_bank() reports no NEAR_DUPLICATE, no TOO_FEW_TERMS and no other error", shipped_errors.is_empty(), str(_nd_signature(shipped_errors)))


## Shipped bank and the rubric (Requirements 2.8, 2.17, 2.20): exact count, rating agreement, bands.
func test_v2_shipped_bank_rubric() -> void:
    var bank: Dictionary = PuzzleBank.get_bank()
    var count_problems: Array[String] = []
    var agreement: Array[String] = []
    var bands: Array[String] = []
    var total: int = 0
    for level in PuzzleBank.LEVELS:
        if bank[level].size() != PuzzleBank.PUZZLES_PER_LEVEL:
            count_problems.append("%s has %d" % [level, bank[level].size()])
        for index in range(bank[level].size()):
            var puzzle: Dictionary = bank[level][index]
            total += 1
            var rating: int = PuzzleBank.rubric_rating(puzzle["terms"], puzzle["rule"])
            var reference: int = _rv_rating(puzzle["rule"], puzzle["terms"], int(puzzle["a"]))
            if rating != puzzle["d"] or reference != puzzle["d"]:
                agreement.append("%s[%d] d=%s rubric_rating=%d reference=%d" % [level, index, str(puzzle["d"]), rating, reference])
            if rating < P3_BANDS[level][0] or rating > P3_BANDS[level][1]:
                bands.append("%s[%d] rating %d" % [level, index, rating])
    check("Shipped bank has exactly %d puzzles in each of the 5 levels" % PuzzleBank.PUZZLES_PER_LEVEL, count_problems.is_empty() and total == 5 * PuzzleBank.PUZZLES_PER_LEVEL, "; ".join(count_problems))
    check("Shipped bank: rubric_rating, the test-local reference and the stored d agree for all %d puzzles" % total, agreement.is_empty(), "; ".join(agreement))
    check("Shipped bank: every rating is inside the band of its level", bands.is_empty(), "; ".join(bands))


## Localization parity example test (task 8.2). Validates: Requirements 1.5, 7.1.
## Expected keys and texts are literals copied from design.md ("Localization keys (added to both `en` and `sw`)").
## The 17 pre-existing keys are listed by name only. The `en` and `sw` tables are read from the text of
## main.gd (the `_tr()` dictionary literals), then cross-checked against a real `_tr()` call on an
## instance that is never added to the tree. Limits: the parser reads one `"key": "value"` per line and
## reports any other line inside the tables as an error. Values with a backslash or a quote are rejected.
## Kiswahili texts are pending native-speaker review (Requirement 7.6, task 15.3).
## No missing-key fallback behavior is tested here (that is Property 9, task 8.3).
const PL_MAIN_PATH: String = "res://scripts/main.gd"
const PL_LEVELS: Array[String] = ["beginner", "easy", "intermediate", "advanced", "expert"]
const PL_EXISTING_KEYS: Array[String] = [
    "subtitle", "daily", "instruction", "hint", "correct", "wrong", "next", "finish", "play_again",
    "complete", "score", "excellent", "good", "try_again", "language", "question", "home",
]
## [key, English text, Kiswahili text] for the 19 keys added by task 8.1.
const PL_REQUIRED: Array = [
    ["choose_level", "CHOOSE YOUR LEVEL", "CHAGUA KIWANGO CHAKO"],
    ["level_beginner", "BEGINNER", "MWANZO"],
    ["level_easy", "EASY", "RAHISI"],
    ["level_intermediate", "INTERMEDIATE", "WASTANI"],
    ["level_advanced", "ADVANCED", "YA JUU"],
    ["level_expert", "EXPERT", "MTAALAMU"],
    ["level_desc_beginner", "One simple step each time.", "Hatua moja rahisi kila mara."],
    ["level_desc_easy", "Bigger steps, multiplying or dividing by 2 or 3, and well-known patterns.", "Hatua kubwa zaidi, kuzidisha au kugawanya kwa 2 au 3, na mifumo maarufu."],
    ["level_desc_intermediate", "Multiplying or dividing by 4 or more, squares, cubes, and steps that take turns or grow.", "Kuzidisha au kugawanya kwa 4 au zaidi, namba za mraba, namba za mchemraba, na hatua zinazopokezana au kuongezeka."],
    ["level_desc_advanced", "Multiplying then adding, bigger cubes, large products and changing steps.", "Kuzidisha kisha kuongeza, namba kubwa za mchemraba, matokeo makubwa ya kuzidisha, na hatua zinazobadilika."],
    ["level_desc_expert", "The toughest sequences. Think carefully.", "Mfuatano mgumu zaidi. Fikiria kwa makini."],
    ["level_current", "Level: %s", "Kiwango: %s"],
    ["change_level", "CHANGE LEVEL", "BADILISHA KIWANGO"],
    ["back_home", "HOME", "NYUMBANI"],
    ["round_unavailable", "No puzzles for this level yet.", "Hakuna vitendawili vya kiwango hiki bado."],
    ["how_title", "HOW TO PLAY", "JINSI YA KUCHEZA"],
    ["how_body", "Choose a level, then answer %d number-sequence puzzles. Pick one of four answers. Each correct answer earns 1 point. Use the hint if you get stuck.", "Chagua kiwango, kisha jibu vitendawili %d vya mfuatano wa namba. Chagua jibu moja kati ya manne. Kila jibu sahihi hupata alama 1. Tumia dokezo ukikwama."],
    ["about_title", "ABOUT AFRIMIND", "KUHUSU AFRIMIND"],
    ["about_body", "AfriMind is a collection of fun brain games designed to help you think, learn and challenge yourself. The Number Challenge has five levels, with %d puzzles in each round.", "AfriMind ni michezo ya kufikirisha inayokusaidia kujifunza na kujiburudisha. Changamoto ya Namba ina viwango vitano, na kila raundi ina mafumbo %d."],
]
const PL_REQUIRED_COUNT: int = 19
const PL_EXISTING_COUNT: int = 17
const PL_HELPER_EXAMPLE_COUNT: int = 11
const PL_PARSER_SAMPLE: String = "func _tr(key: String) -> String:\n    var words = {\n        \"en\": {\n            # comment line\n            \"a\": \"A %d\",\n            \"b\": \"B\"\n        },\n        \"sw\": {\n            \"a\": \"X %d\",\n            \"b\": \"Y\"\n        }\n    }\n    return words[language].get(key, key)\n"


## Reads the `en` and `sw` literals of `_tr()` from main.gd source text.
## Returns {"en": Dictionary, "sw": Dictionary, "errors": Array}. A line that is not understood is an error.
func _pl_parse_tables(source: String) -> Dictionary:
    var result: Dictionary = {"en": {}, "sw": {}, "errors": []}
    var errors: Array = result["errors"]
    var lines: PackedStringArray = source.split("\n")
    var start: int = -1
    for i in range(lines.size()):
        if lines[i].strip_edges().begins_with("func _tr("):
            start = i
            break
    if start < 0:
        errors.append("no _tr function found")
        return result
    var entry_regex: RegEx = RegEx.new()
    entry_regex.compile("^\"([^\"]+)\":\\s*\"(.*)\",?$")
    var current: String = ""
    var seen: Dictionary = {}
    for i in range(start + 1, lines.size()):
        var line: String = lines[i].strip_edges()
        if current.is_empty():
            if line == "\"en\": {":
                current = "en"
            elif line == "\"sw\": {":
                current = "sw"
            elif line.begins_with("return ") or line.begins_with("func "):
                break
            continue
        if line.is_empty() or line.begins_with("#"):
            continue
        if line.begins_with("}"):
            current = ""
            continue
        var found: RegExMatch = entry_regex.search(line)
        if found == null:
            errors.append("unparsed line in %s: %s" % [current, line])
            continue
        var key: String = found.get_string(1)
        var value: String = found.get_string(2)
        if value.contains("\\") or value.contains("\""):
            errors.append("unsupported escape or quote in %s.%s" % [current, key])
            continue
        if seen.has(current + ":" + key):
            errors.append("duplicate key %s.%s" % [current, key])
            continue
        seen[current + ":" + key] = true
        var table: Dictionary = result[current]
        table[key] = value
    if (result["en"] as Dictionary).is_empty():
        errors.append("no en table found")
    if (result["sw"] as Dictionary).is_empty():
        errors.append("no sw table found")
    return result


## Ordered list of format specifiers such as "%d" and "%s" in `text`.
func _pl_placeholders(text: String) -> Array:
    var regex: RegEx = RegEx.new()
    regex.compile("%[%a-zA-Z]")
    var found: Array = []
    for item: RegExMatch in regex.search_all(text):
        found.append(item.get_string())
    return found


## Parity problems between two tables, sorted. Codes: MISSING_SW:key (in en only), MISSING_EN:key (in sw only),
## EMPTY_EN:key, EMPTY_SW:key (blank after trimming), PLACEHOLDER:key (specifier lists differ; checked only
## when both values are non-empty). An empty result means parity.
func _pl_problems(en: Dictionary, sw: Dictionary) -> Array:
    var problems: Array = []
    for key: String in en:
        var en_text: String = str(en[key])
        if en_text.strip_edges().is_empty():
            problems.append("EMPTY_EN:" + key)
        if not sw.has(key):
            problems.append("MISSING_SW:" + key)
            continue
        var sw_text: String = str(sw[key])
        if not en_text.strip_edges().is_empty() and not sw_text.strip_edges().is_empty():
            if _pl_placeholders(en_text) != _pl_placeholders(sw_text):
                problems.append("PLACEHOLDER:" + key)
    for key: String in sw:
        if str(sw[key]).strip_edges().is_empty():
            problems.append("EMPTY_SW:" + key)
        if not en.has(key):
            problems.append("MISSING_EN:" + key)
    problems.sort()
    return problems


## Required-key problems: REQUIRED_MISSING_EN:key, REQUIRED_MISSING_SW:key, REQUIRED_EMPTY_EN:key, REQUIRED_EMPTY_SW:key.
func _pl_required_problems(en: Dictionary, sw: Dictionary, keys: Array) -> Array:
    var problems: Array = []
    for key: String in keys:
        for code: String in ["EN", "SW"]:
            var table: Dictionary = en if code == "EN" else sw
            if not table.has(key):
                problems.append("REQUIRED_MISSING_%s:%s" % [code, key])
            elif str(table[key]).strip_edges().is_empty():
                problems.append("REQUIRED_EMPTY_%s:%s" % [code, key])
    return problems


func _pl_level_keys(level_id: String) -> Array:
    return ["level_" + level_id, "level_desc_" + level_id]


## "" when the entry [key, English, Kiswahili] matches the literal texts, and Kiswahili differs from both English and the key.
func _pl_entry_problem(en: Dictionary, sw: Dictionary, entry: Array) -> String:
    var key: String = entry[0]
    var missing: Array = _pl_required_problems(en, sw, [key])
    if not missing.is_empty():
        return str(missing)
    if str(en[key]) != str(entry[1]):
        return "English text is '%s', expected '%s'" % [en[key], entry[1]]
    if str(sw[key]) != str(entry[2]):
        return "Kiswahili text is '%s', expected '%s'" % [sw[key], entry[2]]
    if str(sw[key]) == str(en[key]) or str(sw[key]) == key:
        return "Kiswahili text equals the English text or the key"
    return ""


## True when the values of `keys` in `table` are all different.
func _pl_values_distinct(table: Dictionary, keys: Array) -> bool:
    var seen: Dictionary = {}
    for key: String in keys:
        var text: String = str(table.get(key, ""))
        if text.is_empty() or seen.has(text):
            return false
        seen[text] = true
    return true


## Keys where a real `_tr()` call (on an instance that is not in the tree) differs from the parsed value.
func _pl_runtime_mismatches(tables: Dictionary) -> Array:
    var mismatches: Array = []
    var main_script: GDScript = load(PL_MAIN_PATH)
    var instance: Control = main_script.new()
    for code: String in ["en", "sw"]:
        instance.set("language", code)
        var table: Dictionary = tables[code]
        for key: String in table:
            var text: String = instance.call("_tr", key)
            if text != str(table[key]):
                mismatches.append("%s:%s" % [code, key])
    instance.free()
    return mismatches


## Hand-made table pairs: [label, en, sw, expected sorted problems].
func _pl_helper_examples() -> Array:
    var base_en: Dictionary = {"a": "A %d", "b": "B"}
    return [
        ["matching pair has no problems", base_en, {"a": "X %d", "b": "Y"}, []],
        ["two empty tables have no problems", {}, {}, []],
        ["sw missing one key", base_en, {"a": "X %d"}, ["MISSING_SW:b"]],
        ["sw has one extra key", base_en, {"a": "X %d", "b": "Y", "c": "Z"}, ["MISSING_EN:c"]],
        ["sw empty value", base_en, {"a": "X %d", "b": ""}, ["EMPTY_SW:b"]],
        ["sw blank value", base_en, {"a": "X %d", "b": "   "}, ["EMPTY_SW:b"]],
        ["en empty value", {"a": "A %d", "b": ""}, {"a": "X %d", "b": "Y"}, ["EMPTY_EN:b"]],
        ["placeholder %d against %s", base_en, {"a": "X %s", "b": "Y"}, ["PLACEHOLDER:a"]],
        ["placeholder dropped in sw", base_en, {"a": "X", "b": "Y"}, ["PLACEHOLDER:a"]],
        ["extra placeholder in sw", base_en, {"a": "X %d %s", "b": "Y"}, ["PLACEHOLDER:a"]],
        ["three defects at once", base_en, {"a": "X %s", "c": "Z"}, ["MISSING_EN:c", "MISSING_SW:b", "PLACEHOLDER:a"]],
    ]


func test_localization_parity_examples() -> void:
    var source: String = FileAccess.get_file_as_string(PL_MAIN_PATH)
    check("Localization parity: main.gd source is readable", not source.is_empty())
    var tables: Dictionary = _pl_parse_tables(source)
    var en: Dictionary = tables["en"]
    var sw: Dictionary = tables["sw"]
    check("Localization parity: en and sw tables parse with no unparsed lines", (tables["errors"] as Array).is_empty(), str(tables["errors"]))
    check("Localization parity: parsing main.gd twice gives equal tables", var_to_str(tables) == var_to_str(_pl_parse_tables(source)))
    print("INFO localization key counts: en %d, sw %d" % [en.size(), sw.size()])
    check("Localization parity: en and sw hold the same number of keys (at least %d)" % [PL_EXISTING_COUNT + PL_REQUIRED_COUNT], en.size() == sw.size() and en.size() >= PL_EXISTING_COUNT + PL_REQUIRED_COUNT, "en %d, sw %d" % [en.size(), sw.size()])
    # Parser examples.
    var sample: Dictionary = _pl_parse_tables(PL_PARSER_SAMPLE)
    check("Localization parity: parser reads a small sample, skipping comments", (sample["errors"] as Array).is_empty() and sample["en"] == {"a": "A %d", "b": "B"} and sample["sw"] == {"a": "X %d", "b": "Y"}, str(sample))
    var sample_crlf: Dictionary = _pl_parse_tables(PL_PARSER_SAMPLE.replace("\n", "\r\n"))
    check("Localization parity: parser gives the same result for CRLF source", var_to_str(sample_crlf) == var_to_str(sample))
    var bad_sample: Dictionary = _pl_parse_tables(PL_PARSER_SAMPLE.replace("\"b\": \"B\"", "\"b\": \"B\" + \"C\""))
    check("Localization parity: parser reports a line it cannot read", (bad_sample["errors"] as Array).size() == 1, str(bad_sample["errors"]))
    # Full-dictionary parity, both directions.
    var before: String = var_to_str([en, sw])
    var problems: Array = _pl_problems(en, sw)
    check("Localization parity: every en key exists in sw", problems.filter(func(p: String) -> bool: return p.begins_with("MISSING_SW:")).is_empty(), str(problems))
    check("Localization parity: every sw key exists in en", problems.filter(func(p: String) -> bool: return p.begins_with("MISSING_EN:")).is_empty(), str(problems))
    check("Localization parity: no en or sw value is empty", problems.filter(func(p: String) -> bool: return p.begins_with("EMPTY_")).is_empty(), str(problems))
    check("Localization parity: format placeholders agree between en and sw for every key", problems.filter(func(p: String) -> bool: return p.begins_with("PLACEHOLDER:")).is_empty(), str(problems))
    check("Localization parity: the parity helper leaves its tables unchanged", var_to_str([en, sw]) == before)
    # Required keys.
    check("Localization parity: the literal required key list has %d entries" % PL_REQUIRED_COUNT, PL_REQUIRED.size() == PL_REQUIRED_COUNT, str(PL_REQUIRED.size()))
    check("Localization parity: the literal existing key list has %d entries" % PL_EXISTING_COUNT, PL_EXISTING_KEYS.size() == PL_EXISTING_COUNT, str(PL_EXISTING_KEYS.size()))
    for entry: Array in PL_REQUIRED:
        var entry_problem: String = _pl_entry_problem(en, sw, entry)
        check("Localization parity: required key %s exists in en and sw with the design.md text" % entry[0], entry_problem.is_empty(), entry_problem)
    # Existing keys.
    for key: String in PL_EXISTING_KEYS:
        var existing_problems: Array = _pl_required_problems(en, sw, [key])
        if existing_problems.is_empty() and _pl_placeholders(str(en[key])) != _pl_placeholders(str(sw[key])):
            existing_problems.append("placeholders differ")
        check("Localization parity: existing key %s exists in en and sw, non-empty, with matching placeholders" % key, existing_problems.is_empty(), str(existing_problems))
    # Levels.
    check("Localization parity: the level list is beginner, easy, intermediate, advanced, expert", PL_LEVELS == ["beginner", "easy", "intermediate", "advanced", "expert"], str(PL_LEVELS))
    for level_id: String in PL_LEVELS:
        var level_problems: Array = _pl_required_problems(en, sw, _pl_level_keys(level_id))
        check("Localization parity: level %s has name and description keys in en and sw" % level_id, level_problems.is_empty(), str(level_problems))
    var name_keys: Array = []
    for level_id: String in PL_LEVELS:
        name_keys.append("level_" + level_id)
    check("Localization parity: the five level names are distinct in en", _pl_values_distinct(en, name_keys))
    check("Localization parity: the five level names are distinct in sw", _pl_values_distinct(sw, name_keys))
    # Cross-check against a real _tr() call.
    var mismatches: Array = _pl_runtime_mismatches(tables)
    check("Localization parity: _tr() on an instance returns the parsed text for every key in en and sw", mismatches.is_empty(), str(mismatches))
    # The checker must detect defects: hand-made pairs with known expected problems.
    var helper_examples: Array = _pl_helper_examples()
    check("Localization parity: %d hand-made table pairs are present" % PL_HELPER_EXAMPLE_COUNT, helper_examples.size() == PL_HELPER_EXAMPLE_COUNT, str(helper_examples.size()))
    for example: Array in helper_examples:
        var example_before: String = var_to_str([example[1], example[2]])
        var found: Array = _pl_problems(example[1], example[2])
        check("Localization parity example: %s -> %s" % [example[0], str(example[3])], found == example[3] and var_to_str([example[1], example[2]]) == example_before, "got %s" % str(found))
    var level_en: Dictionary = {}
    var level_sw: Dictionary = {}
    for level_id: String in PL_LEVELS:
        for key: String in _pl_level_keys(level_id):
            level_en[key] = "E " + key
            level_sw[key] = "S " + key
    check("Localization parity example: a complete hand-made level set has no required problems", _pl_required_problems(level_en, level_sw, _pl_level_keys("easy")).is_empty())
    level_sw.erase("level_desc_easy")
    level_en["level_expert"] = ""
    check("Localization parity example: missing sw description for easy is reported", _pl_required_problems(level_en, level_sw, _pl_level_keys("easy")) == ["REQUIRED_MISSING_SW:level_desc_easy"])
    check("Localization parity example: empty en name for expert is reported", _pl_required_problems(level_en, level_sw, _pl_level_keys("expert")) == ["REQUIRED_EMPTY_EN:level_expert"])
    check("Localization parity example: a repeated level name is not distinct", not _pl_values_distinct({"level_a": "X", "level_b": "X"}, ["level_a", "level_b"]))


## Property 9: Missing localization key falls back to the key.
## For any generated string that is not a key in the active language's dictionary, the real `_tr()` of main.gd
## (on an instance that is not in the tree) returns that same string. Validates: Requirements 7.5.
## The key set is read from main.gd source with the Task 8.2 parser (_pl_parse_tables), not from `_tr()` itself.
const P9_LANGUAGES: Array[String] = ["en", "sw"]
const P9_PER_FAMILY: int = 60
const P9_MIN_PER_LANGUAGE: int = 200
const P9_ID_CHARS: String = "abcdefghijklmnopqrstuvwxyz_"
const P9_DIGIT_CHARS: String = "abcdefghijklmnopqrstuvwxyz0123456789_"
const P9_MIXED_CHARS: String = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-."
const P9_FAMILIES: Array[String] = ["identifier", "identifier with digits", "mixed characters", "key plus suffix", "key with changed case", "key shortened"]
const P9_LITERALS: Array[String] = [
    "zz_missing_key", "nonexistent_key_42", "level_beginner_x", "LEVEL_BEGINNER", "choose_leve", "Hint", "level_beginners", "x",
]
## [key, English text, Kiswahili text] for keys that do exist: the result differs from the key.
const P9_CONTRAST: Array = [
    ["choose_level", "CHOOSE YOUR LEVEL", "CHAGUA KIWANGO CHAKO"],
    ["level_beginner", "BEGINNER", "MWANZO"],
    ["level_current", "Level: %s", "Kiwango: %s"],
]
## Missing key checked once directly in each language, outside the generated-candidate passes.
const P9_DIRECT_MISSING_KEY: String = "p9_direct_missing_key_literal"


func _p9_random_text(chars: String, min_length: int, max_length: int, gen: RandomNumberGenerator) -> String:
    var text: String = ""
    for i in range(gen.randi_range(min_length, max_length)):
        text += chars[gen.randi_range(0, chars.length() - 1)]
    return text


func _p9_case_change(key: String, gen: RandomNumberGenerator) -> String:
    var text: String = ""
    for i in range(key.length()):
        text += key[i].to_upper() if gen.randf() < 0.5 else key[i].to_lower()
    return text


## One candidate of the given family. `keys` is the sorted list of real keys.
func _p9_candidate(family: int, keys: Array, gen: RandomNumberGenerator) -> String:
    var key: String = keys[gen.randi_range(0, keys.size() - 1)]
    match family:
        0:
            return _p9_random_text(P9_ID_CHARS, 1, 30, gen)
        1:
            return _p9_random_text(P9_DIGIT_CHARS, 2, 24, gen)
        2:
            return _p9_random_text(P9_MIXED_CHARS, 1, 40, gen)
        3:
            return key + _p9_random_text(P9_DIGIT_CHARS, 1, 6, gen)
        4:
            return _p9_case_change(key, gen)
    return key.substr(0, maxi(1, key.length() - gen.randi_range(1, 3)))


## Generated candidates that are not keys in either table. Returns {"candidates": Array[String], "excluded": int}.
func _p9_generate(gen: RandomNumberGenerator, keys: Array, key_set: Dictionary) -> Dictionary:
    var candidates: Array[String] = []
    var seen: Dictionary = {}
    var excluded: int = 0
    for family in range(P9_FAMILIES.size()):
        var made: int = 0
        var attempts: int = 0
        while made < P9_PER_FAMILY and attempts < P9_PER_FAMILY * 20:
            attempts += 1
            var text: String = _p9_candidate(family, keys, gen)
            if key_set.has(text):
                excluded += 1
            elif not seen.has(text):
                seen[text] = true
                candidates.append(text)
                made += 1
    return {"candidates": candidates, "excluded": excluded}


## Problems for candidates that are keys in `table` (the guard against a vacuous pass).
func _p9_guard_problems(candidates: Array, table: Dictionary, code: String) -> Array[String]:
    var problems: Array[String] = []
    for candidate: String in candidates:
        if table.has(candidate):
            problems.append("candidate '%s' is a key in %s" % [candidate, code])
    return problems


## Calls the real _tr() twice per candidate with language `code`. Appends problems and returns the first results.
func _p9_run_pass(instance: Control, code: String, candidates: Array, problems: Array[String], counts: Dictionary) -> Array:
    instance.set("language", code)
    var results: Array = []
    for candidate: String in candidates:
        var first: Variant = instance.call("_tr", candidate)
        var second: Variant = instance.call("_tr", candidate)
        results.append(first)
        counts[code] = int(counts.get(code, 0)) + 1
        if typeof(first) != TYPE_STRING or first != candidate:
            problems.append("%s: _tr('%s') returned '%s'" % [code, candidate, str(first)])
        elif second != first:
            problems.append("%s: _tr('%s') changed between two calls" % [code, candidate])
    return results


func _p9_snapshot(instance: Control) -> String:
    var values: Dictionary = {}
    for property: Dictionary in instance.get_property_list():
        if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE != 0:
            values[property["name"]] = str(instance.get(property["name"]))
    return var_to_str(values)


func _p9_contrast_problems(instance: Control) -> Array[String]:
    var problems: Array[String] = []
    for index in range(P9_LANGUAGES.size()):
        instance.set("language", P9_LANGUAGES[index])
        for entry: Array in P9_CONTRAST:
            var text: String = instance.call("_tr", entry[0])
            if text != str(entry[index + 1]):
                problems.append("%s: _tr('%s') returned '%s', expected '%s'" % [P9_LANGUAGES[index], entry[0], text, entry[index + 1]])
            if text == entry[0]:
                problems.append("%s: existing key '%s' fell back to the key" % [P9_LANGUAGES[index], entry[0]])
    return problems


func _p9_first(problems: Array[String]) -> String:
    return str(problems.slice(0, 5)) + " (%d problems)" % problems.size()


func test_property_9_missing_key_fallback() -> void:
    var tables: Dictionary = _pl_parse_tables(FileAccess.get_file_as_string(PL_MAIN_PATH))
    var en: Dictionary = tables["en"]
    var sw: Dictionary = tables["sw"]
    var key_set: Dictionary = {}
    for key: String in en:
        key_set[key] = true
    for key: String in sw:
        key_set[key] = true
    var keys: Array = key_set.keys()
    keys.sort()
    check("Property 9: main.gd tables parse and hold at least %d keys" % [PL_EXISTING_COUNT + PL_REQUIRED_COUNT], (tables["errors"] as Array).is_empty() and keys.size() >= PL_EXISTING_COUNT + PL_REQUIRED_COUNT, "%s, %d keys" % [str(tables["errors"]), keys.size()])
    var gen: RandomNumberGenerator = RandomNumberGenerator.new()
    gen.seed = TEST_SEED + 9
    var generated: Dictionary = _p9_generate(gen, keys, key_set)
    var candidates: Array = (generated["candidates"] as Array).duplicate()
    candidates.append_array(P9_LITERALS)
    print("INFO property 9: %d generated candidates, %d generated strings excluded because they are keys, %d literal candidates" % [(generated["candidates"] as Array).size(), int(generated["excluded"]), P9_LITERALS.size()])
    check("Property 9: at least %d generated candidates" % P9_MIN_PER_LANGUAGE, (generated["candidates"] as Array).size() >= P9_MIN_PER_LANGUAGE, str((generated["candidates"] as Array).size()))
    check("Property 9: the literal candidate list has %d entries" % 8, P9_LITERALS.size() == 8, str(P9_LITERALS.size()))
    # Guard: every candidate is verifiably not a key in either table.
    var guard: Array[String] = _p9_guard_problems(candidates, en, "en")
    guard.append_array(_p9_guard_problems(candidates, sw, "sw"))
    check("Property 9: no candidate is a key in the en or sw table", guard.is_empty(), _p9_first(guard))
    # Keys that exist only in the other language's table (none expected after the 8.2 parity check).
    var only_other: Dictionary = {"en": [], "sw": []}
    for key: String in sw:
        if not en.has(key):
            (only_other["en"] as Array).append(key)
    for key: String in en:
        if not sw.has(key):
            (only_other["sw"] as Array).append(key)
    print("INFO property 9: keys missing from en only: %d, missing from sw only: %d" % [(only_other["en"] as Array).size(), (only_other["sw"] as Array).size()])
    # Run the real _tr().
    var instance: Control = (load(PL_MAIN_PATH) as GDScript).new()
    var problems: Array[String] = []
    var counts: Dictionary = {}
    instance.set("language", "en")
    var state_before: String = _p9_snapshot(instance)
    var first_en: Array = _p9_run_pass(instance, "en", candidates, problems, counts)
    var state_after: String = _p9_snapshot(instance)
    var first_sw: Array = _p9_run_pass(instance, "sw", candidates, problems, counts)
    var second_en: Array = _p9_run_pass(instance, "en", candidates, problems, counts)
    var language_after: String = str(instance.get("language"))
    for code: String in P9_LANGUAGES:
        for other: String in only_other[code]:
            _p9_run_pass(instance, code, [other], problems, counts)
    check("Property 9: en, then sw, then en again return each missing key unchanged", problems.is_empty(), _p9_first(problems))
    for code: String in P9_LANGUAGES:
        check("Property 9: at least %d missing-key comparisons in %s" % [P9_MIN_PER_LANGUAGE, code], int(counts.get(code, 0)) >= P9_MIN_PER_LANGUAGE, str(counts.get(code, 0)))
    check("Property 9: results are identical in en, in sw and in en after switching", first_en == candidates and first_sw == candidates and second_en == candidates and first_en == second_en)
    check("Property 9: _tr() leaves the instance variables unchanged", state_before == state_after)
    check("Property 9: the instance language is still the last one set", language_after == "en")
    var contrast: Array[String] = _p9_contrast_problems(instance)
    check("Property 9: existing keys return their translation, not the key, in en and sw", contrast.is_empty(), _p9_first(contrast))
    check("Property 9: the contrast list has %d entries" % 3, P9_CONTRAST.size() == 3, str(P9_CONTRAST.size()))
    # Direct checks: one missing key, once with English active and once with Kiswahili active.
    var direct_guard: Array[String] = _p9_guard_problems([P9_DIRECT_MISSING_KEY], en, "en")
    direct_guard.append_array(_p9_guard_problems([P9_DIRECT_MISSING_KEY], sw, "sw"))
    check("Property 9 direct: '%s' is not a key in the en or sw table" % P9_DIRECT_MISSING_KEY, direct_guard.is_empty() and not key_set.has(P9_DIRECT_MISSING_KEY), _p9_first(direct_guard))
    instance.set("language", "en")
    var direct_en: Variant = instance.call("_tr", P9_DIRECT_MISSING_KEY)
    check("Property 9 direct en: missing key returns the key unchanged while language is en", typeof(direct_en) == TYPE_STRING and direct_en == P9_DIRECT_MISSING_KEY, "returned '%s'" % str(direct_en))
    instance.set("language", "sw")
    var direct_sw: Variant = instance.call("_tr", P9_DIRECT_MISSING_KEY)
    check("Property 9 direct sw: missing key returns the key unchanged while language is sw", typeof(direct_sw) == TYPE_STRING and direct_sw == P9_DIRECT_MISSING_KEY, "returned '%s'" % str(direct_sw))
    instance.free()


## Task 6.10 (v2 revision, step 2): validator reporting fixes and the exact bank count.
## Expected values are literals. Engine errors cannot be seen from inside the run, so the
## runner's stderr must also be empty (checked by the person or script that runs the suite).
## Validates: Requirements 2.20, 3.13, 3.15, 3.19 and design.md "Shape and structure errors are
## reported independently (v2 fix)" and "validate_bank(bank, min_per_level, max_per_level)".
func test_v2_validator_fixes() -> void:
    var nine_terms: Array = [3, 6, 12, 24, 48, 96, 192, 384, 768]
    var no_rule_float: Dictionary = _vc_with({"terms": [3, 6.0, 12, 24]})
    no_rule_float.erase("rule")
    var no_rule_short: Dictionary = _vc_with({"terms": [3, 6, 12]})
    no_rule_short.erase("rule")
    var no_rule_text: Dictionary = _vc_with({"terms": "3, 6, 12, 24"})
    no_rule_text.erase("rule")
    var no_rule_good: Dictionary = _vc_with({})
    no_rule_good.erase("rule")

    # Each entry: [name, puzzle, expected "CODE field" list, in the order returned].
    var cases: Array = [
        ["rule missing, float item: MISSING_KEY and MALFORMED_TERMS terms[1]", no_rule_float, ["MISSING_KEY rule", "MALFORMED_TERMS terms[1]"]],
        ["rule missing, 3 terms: MISSING_KEY and MALFORMED_TERMS terms", no_rule_short, ["MISSING_KEY rule", "MALFORMED_TERMS terms"]],
        ["rule missing, terms is a String: MISSING_KEY and MALFORMED_TERMS terms", no_rule_text, ["MISSING_KEY rule", "MALFORMED_TERMS terms"]],
        ["rule missing, terms fine: MISSING_KEY only", no_rule_good, ["MISSING_KEY rule"]],
        ["rule is a String, 3 terms: WRONG_TYPE and MALFORMED_TERMS terms", _vc_with({"terms": [3, 6, 12], "rule": "mul"}), ["WRONG_TYPE rule", "MALFORMED_TERMS terms"]],
        ["rule is an Array, 3 terms: WRONG_TYPE and MALFORMED_TERMS terms", _vc_with({"terms": [3, 6, 12], "rule": []}), ["WRONG_TYPE rule", "MALFORMED_TERMS terms"]],
        ["rule is null, item out of range: WRONG_TYPE and MALFORMED_TERMS terms[3]", _vc_with({"terms": [3, 6, 12, 2000000], "rule": null}), ["WRONG_TYPE rule", "MALFORMED_TERMS terms[3]"]],
        ["rule is a number, terms fine: WRONG_TYPE only", _vc_with({"rule": 2}), ["WRONG_TYPE rule"]],
        ["both malformed: float item and float n", _vc_with({"terms": [3, 6.0, 12, 24], "rule": {"id": "mul", "n": 2.0}}), ["MALFORMED_TERMS terms[1]", "NON_INTEGER_PARAM rule.n"]],
        ["both malformed: 3 terms and unknown rule id", _vc_with({"terms": [3, 6, 12], "rule": {"id": "cubic", "n": 2}}), ["MALFORMED_TERMS terms", "UNKNOWN_RULE rule.id"]],
        ["both malformed: terms is a String and n is missing", _vc_with({"terms": "3, 6, 12, 24", "rule": {"id": "mul"}}), ["MALFORMED_TERMS terms", "MISSING_PARAM rule.n"]],
        ["both malformed: 9 terms and n is missing", _vc_with({"terms": nine_terms, "rule": {"id": "mul"}}), ["MALFORMED_TERMS terms", "MISSING_PARAM rule.n"]],
        ["both malformed: every term error and every rule error, each once", _vc_with({"terms": [3, "6", null, 2000000], "rule": {"id": "mul", "n": 1, "z": 3}}), ["MALFORMED_TERMS terms[1]", "MALFORMED_TERMS terms[2]", "MALFORMED_TERMS terms[3]", "EXTRA_PARAM rule.z", "PARAM_OUT_OF_RANGE rule.n"]],
        ["terms malformed only (rule fine): unchanged", _vc_with({"terms": [3, 6.0, 12, 24]}), ["MALFORMED_TERMS terms[1]"]],
        ["rule malformed only (terms fine): unchanged", _vc_with({"rule": {"id": "mul", "n": 2.0}}), ["NON_INTEGER_PARAM rule.n"]],
        ["valid puzzle: no errors", _vc_with({}), []],
    ]
    for entry in cases:
        var puzzle: Dictionary = entry[1]
        var snapshot: String = var_to_str(puzzle)
        var actual: Array = _vc_signature(PuzzleBank.validate_puzzle(puzzle, "easy"))
        var again: Array = _vc_signature(PuzzleBank.validate_puzzle(puzzle, "easy"))
        var expected: Array = entry[2]
        var detail: String = "expected %s, got %s" % [str(expected), str(actual)]
        if var_to_str(puzzle) != snapshot:
            detail += " (validate_puzzle changed the puzzle)"
            actual.append("MUTATED")
        check("v2 validator %s" % entry[0], actual == expected and again == actual, detail)

    # The shared helpers keep their documented order (rule structure first, then terms).
    var float_terms: Array = [3, 6.0, 12, 24]
    var missing_n: Dictionary = {"id": "mul"}
    var direct_follow: Array = _vc_signature(PuzzleBank.check_terms_follow_rule(float_terms, missing_n))
    check("v2 validator check_terms_follow_rule keeps its order: rule structure first", direct_follow == ["MISSING_PARAM rule.n"], str(direct_follow))
    var direct_next: Dictionary = PuzzleBank.compute_next_term(float_terms, missing_n)
    check("v2 validator compute_next_term keeps its order: rule structure first", not direct_next["ok"] and _vc_signature(direct_next["errors"]) == ["MISSING_PARAM rule.n"], str(direct_next))

    # Exact count per level. The default limits are both PUZZLES_PER_LEVEL (15).
    var default_counts: Array = []
    for level in PuzzleBank.LEVELS:
        default_counts.append(PuzzleBank.count_puzzles(level))
    check("v2 bank the shipped bank holds exactly 15 puzzles in each level", default_counts == [15, 15, 15, 15, 15] and PuzzleBank.PUZZLES_PER_LEVEL == 15, str(default_counts))
    check("v2 bank validate_bank() on the shipped bank has no errors", PuzzleBank.validate_bank().is_empty(), str(_vc_bank_signature(PuzzleBank.validate_bank())))
    var exact_bank: Dictionary = _vc_make_bank(15)
    check("v2 bank 15 puzzles per level (at the limit): no errors", PuzzleBank.validate_bank(exact_bank).is_empty(), str(_vc_bank_signature(PuzzleBank.validate_bank(exact_bank))))
    var below_bank: Dictionary = _vc_make_bank(14)
    check("v2 bank 14 puzzles per level (below): TOO_FEW_PUZZLES in every level", _vc_bank_signature(PuzzleBank.validate_bank(below_bank)) == ["TOO_FEW_PUZZLES beginner[-1] bank", "TOO_FEW_PUZZLES easy[-1] bank", "TOO_FEW_PUZZLES intermediate[-1] bank", "TOO_FEW_PUZZLES advanced[-1] bank", "TOO_FEW_PUZZLES expert[-1] bank"], str(_vc_bank_signature(PuzzleBank.validate_bank(below_bank))))
    var above_bank: Dictionary = _vc_make_bank(16)
    check("v2 bank 16 puzzles per level (above): TOO_MANY_PUZZLES in every level", _vc_bank_signature(PuzzleBank.validate_bank(above_bank)) == ["TOO_MANY_PUZZLES beginner[-1] bank", "TOO_MANY_PUZZLES easy[-1] bank", "TOO_MANY_PUZZLES intermediate[-1] bank", "TOO_MANY_PUZZLES advanced[-1] bank", "TOO_MANY_PUZZLES expert[-1] bank"], str(_vc_bank_signature(PuzzleBank.validate_bank(above_bank))))
    var one_over: Dictionary = _vc_make_bank(15)
    one_over["easy"].append({"q": "5000, 5001, 5002, 5003, ?", "terms": [5000, 5001, 5002, 5003], "a": 5004, "o": [5004, 5005, 5006, 5007], "hint": "Add 1 each time.", "hint_sw": "Ongeza 1 kila mara.", "d": 5, "rule": {"id": "add", "n": 1}})
    var one_over_errors: Array = PuzzleBank.validate_bank(one_over)
    check("v2 bank one level with a 16th puzzle: only TOO_MANY_PUZZLES easy, level and message exact", _vc_bank_signature(one_over_errors) == ["TOO_MANY_PUZZLES easy[-1] bank"] and one_over_errors.size() == 1 and one_over_errors[0]["level"] == "easy" and int(one_over_errors[0]["index"]) == -1 and one_over_errors[0]["message"] == "Level 'easy' has 16 puzzles, allows 15.", str(one_over_errors))
    var one_short: Dictionary = _vc_make_bank(15)
    one_short["expert"].pop_back()
    check("v2 bank one level with 14 puzzles: only TOO_FEW_PUZZLES expert", _vc_bank_signature(PuzzleBank.validate_bank(one_short)) == ["TOO_FEW_PUZZLES expert[-1] bank"], str(_vc_bank_signature(PuzzleBank.validate_bank(one_short))))

    # Fixtures of other sizes through the public arguments (min_per_level, max_per_level).
    var one_each: Dictionary = _vc_make_bank(1)
    var two_each: Dictionary = _vc_make_bank(2)
    var three_each: Dictionary = _vc_make_bank(3)
    check("v2 bank fixture of 2 per level, limits (2, 2): no errors", PuzzleBank.validate_bank(two_each, 2, 2).is_empty(), str(_vc_bank_signature(PuzzleBank.validate_bank(two_each, 2, 2))))
    check("v2 bank fixture of 3 per level, limits (2, 2): TOO_MANY_PUZZLES in every level", _vc_bank_signature(PuzzleBank.validate_bank(three_each, 2, 2)) == ["TOO_MANY_PUZZLES beginner[-1] bank", "TOO_MANY_PUZZLES easy[-1] bank", "TOO_MANY_PUZZLES intermediate[-1] bank", "TOO_MANY_PUZZLES advanced[-1] bank", "TOO_MANY_PUZZLES expert[-1] bank"], str(_vc_bank_signature(PuzzleBank.validate_bank(three_each, 2, 2))))
    check("v2 bank fixture of 1 per level, limits (2, 2): TOO_FEW_PUZZLES in every level", _vc_bank_signature(PuzzleBank.validate_bank(one_each, 2, 2)) == ["TOO_FEW_PUZZLES beginner[-1] bank", "TOO_FEW_PUZZLES easy[-1] bank", "TOO_FEW_PUZZLES intermediate[-1] bank", "TOO_FEW_PUZZLES advanced[-1] bank", "TOO_FEW_PUZZLES expert[-1] bank"], str(_vc_bank_signature(PuzzleBank.validate_bank(one_each, 2, 2))))
    check("v2 bank fixture of 2 per level, limits (1, 3): no errors", PuzzleBank.validate_bank(two_each, 1, 3).is_empty())
    check("v2 bank fixture of 2 per level, limits (3, 5): TOO_FEW_PUZZLES in every level", _vc_bank_signature(PuzzleBank.validate_bank(two_each, 3, 5)) == ["TOO_FEW_PUZZLES beginner[-1] bank", "TOO_FEW_PUZZLES easy[-1] bank", "TOO_FEW_PUZZLES intermediate[-1] bank", "TOO_FEW_PUZZLES advanced[-1] bank", "TOO_FEW_PUZZLES expert[-1] bank"], str(_vc_bank_signature(PuzzleBank.validate_bank(two_each, 3, 5))))
    check("v2 bank fixture of 2 per level, limits (0, 1): TOO_MANY_PUZZLES in every level", _vc_bank_signature(PuzzleBank.validate_bank(two_each, 0, 1)) == ["TOO_MANY_PUZZLES beginner[-1] bank", "TOO_MANY_PUZZLES easy[-1] bank", "TOO_MANY_PUZZLES intermediate[-1] bank", "TOO_MANY_PUZZLES advanced[-1] bank", "TOO_MANY_PUZZLES expert[-1] bank"], str(_vc_bank_signature(PuzzleBank.validate_bank(two_each, 0, 1))))
    check("v2 bank existing call with only min_per_level (2) keeps a maximum of 15", PuzzleBank.validate_bank(two_each, 2).is_empty() and PuzzleBank.validate_bank(exact_bank, 1).is_empty())
    check("v2 bank min_per_level alone does not lift the maximum: 16 per level with min 1 -> TOO_MANY_PUZZLES", _vc_bank_signature(PuzzleBank.validate_bank(above_bank, 1)) == ["TOO_MANY_PUZZLES beginner[-1] bank", "TOO_MANY_PUZZLES easy[-1] bank", "TOO_MANY_PUZZLES intermediate[-1] bank", "TOO_MANY_PUZZLES advanced[-1] bank", "TOO_MANY_PUZZLES expert[-1] bank"], str(_vc_bank_signature(PuzzleBank.validate_bank(above_bank, 1))))
    check("v2 bank 16 per level with limits (1, 16): no errors", PuzzleBank.validate_bank(above_bank, 1, 16).is_empty())

    # Read-only and repeatable.
    var bank_snapshot: String = var_to_str(above_bank)
    var first_run: String = var_to_str(PuzzleBank.validate_bank(above_bank))
    var second_run: String = var_to_str(PuzzleBank.validate_bank(above_bank))
    check("v2 bank validate_bank does not change the bank and repeats its result", var_to_str(above_bank) == bank_snapshot and first_run == second_run)


## Task 6.10 (v2 revision, step 2): hint lint policy v2. Expected values are literals.
## Validates: Requirements 3.15, 3.16, 13.1, 13.9, 13.10, 13.11, 13.12 and design.md "Hint lint policy v2".
func test_v2_hint_lint_policy() -> void:
    var minus: String = String.chr(8722)
    var both_missing: Array = ["HINT_MISSING_PARAM hint", "HINT_MISSING_PARAM hint_sw"]

    # (a) A parameter equal to the answer.
    var div4: Dictionary = _v2l_puzzle({"id": "div", "n": 4}, [1024, 256, 64, 16], 4, "Divide by 4 each time.", "Gawanya kwa 4 kila mara.")
    for level in ["", "beginner", "advanced"]:
        _v2l_run("div n=4, a=4, parameter shown once: no warning", div4, level, [])
    _v2l_run("div n=4, a=4, hint states the answer a second time -> HINT_CONTAINS_ANSWER", _v2l_with(div4, {"hint": "Divide by 4. You get 4.", "hint_sw": "Gawanya kwa 4. Unapata 4."}), "", ["HINT_CONTAINS_ANSWER hint", "HINT_CONTAINS_ANSWER hint_sw"])
    _v2l_run("div n=4, a=4, the answer appears more often than the parameter -> HINT_CONTAINS_ANSWER hint only", _v2l_with(div4, {"hint": "Divide by 4 each time. The answer is 4."}), "", ["HINT_CONTAINS_ANSWER hint"])
    _v2l_run("div n=4, a=4, the number written three times -> HINT_CONTAINS_ANSWER", _v2l_with(div4, {"hint": "4, 4, 4."}), "", ["HINT_CONTAINS_ANSWER hint"])
    _v2l_run("div n=4, a=4, parameter hidden -> HINT_MISSING_PARAM only", _v2l_with(div4, {"hint": "Divide each time.", "hint_sw": "Gawanya kila mara."}), "", both_missing)
    var div6: Dictionary = _v2l_puzzle({"id": "div", "n": 6}, [7776, 1296, 216, 36], 6, "Divide by 6 each time.", "Gawanya kwa 6 kila mara.")
    _v2l_run("div n=6, a=6, parameter shown once: no warning", div6, "", [])
    _v2l_run("div n=6, a=6, 'Divide by 6 to get 6.' -> HINT_CONTAINS_ANSWER hint", _v2l_with(div6, {"hint": "Divide by 6 to get 6."}), "", ["HINT_CONTAINS_ANSWER hint"])
    var sub5: Dictionary = _v2l_puzzle({"id": "sub", "n": 5}, [25, 20, 15, 10], 5, "Subtract 5 each time.", "Punguza 5 kila mara.")
    _v2l_run("sub n=5, a=5, parameter shown once: no warning", sub5, "", [])
    _v2l_run("sub n=5, a=5, 25 is not the standalone number 5: no warning", _v2l_with(sub5, {"hint": "Subtract 5 each time, starting from 25."}), "", [])
    _v2l_run("sub n=5, a=5, 'Subtract 5 to reach 5.' -> HINT_CONTAINS_ANSWER hint", _v2l_with(sub5, {"hint": "Subtract 5 to reach 5."}), "", ["HINT_CONTAINS_ANSWER hint"])
    var alt44: Dictionary = _v2l_puzzle({"id": "alt_add", "x": 4, "y": 4}, [-16, -12, -8, -4, 0], 4, "Add 4, then 4.", "Ongeza 4, kisha 4.")
    _v2l_run("alt_add x=4, y=4, a=4: two parameters equal the answer, two occurrences allowed", alt44, "", [])
    _v2l_run("alt_add x=4, y=4, a=4: one occurrence is enough for both parameters", _v2l_with(alt44, {"hint": "Add 4 each time."}), "", [])
    _v2l_run("alt_add x=4, y=4, a=4: three occurrences -> HINT_CONTAINS_ANSWER", _v2l_with(alt44, {"hint": "Add 4, then 4. The answer is 4."}), "", ["HINT_CONTAINS_ANSWER hint"])

    # (b) Negative answers, ASCII and Unicode minus.
    var sub15: Dictionary = _v2l_puzzle({"id": "sub", "n": 15}, [45, 30, 15, 0], -15, "Subtract 15 each time.", "Punguza 15 kila mara.")
    _v2l_run("a=-15, 'Subtract 15 each time.' is not flagged", sub15, "", [])
    _v2l_run("a=-15, the same at easy", sub15, "easy", [])
    _v2l_run("a=-15, ASCII '-15' -> HINT_CONTAINS_ANSWER and HINT_MISSING_PARAM", _v2l_with(sub15, {"hint": "The next number is -15."}), "", ["HINT_CONTAINS_ANSWER hint", "HINT_MISSING_PARAM hint"])
    _v2l_run("a=-15, Unicode minus U+2212 -> HINT_CONTAINS_ANSWER and HINT_MISSING_PARAM", _v2l_with(sub15, {"hint": "The next number is " + minus + "15."}), "", ["HINT_CONTAINS_ANSWER hint", "HINT_MISSING_PARAM hint"])
    _v2l_run("a=-15, Unicode minus in hint_sw -> HINT_CONTAINS_ANSWER and HINT_MISSING_PARAM hint_sw", _v2l_with(sub15, {"hint_sw": "Namba inayofuata ni " + minus + "15."}), "", ["HINT_CONTAINS_ANSWER hint_sw", "HINT_MISSING_PARAM hint_sw"])
    _v2l_run("a=-15, 'Subtract 15, from 0 to -15.' -> HINT_CONTAINS_ANSWER only", _v2l_with(sub15, {"hint": "Subtract 15, from 0 to -15."}), "", ["HINT_CONTAINS_ANSWER hint"])
    _v2l_run("a=-15, 'Subtract 15, from 0 to U+2212 15.' -> HINT_CONTAINS_ANSWER only", _v2l_with(sub15, {"hint": "Subtract 15, from 0 to " + minus + "15."}), "", ["HINT_CONTAINS_ANSWER hint"])
    _v2l_run("a=-15, a Unicode minus at the start of the hint is a sign", _v2l_with(sub15, {"hint": minus + "15 is next. Subtract 15."}), "", ["HINT_CONTAINS_ANSWER hint"])
    _v2l_run("a=-15, a Unicode minus after a letter is not a sign: 15 is read as positive", _v2l_with(sub15, {"hint": "Use a" + minus + "15 pattern."}), "", [])
    _v2l_run("a=-15, a Unicode minus after a digit is not a sign: 15 is read as positive", _v2l_with(sub15, {"hint": "Work out 20" + minus + "15 each time."}), "", [])
    var add15: Dictionary = _v2l_puzzle({"id": "add", "n": 15}, [-45, -30, -15, 0], 15, "Add 15 each time.", "Ongeza 15 kila mara.")
    _v2l_run("a=15, n=15, positive: parameter shown once is not flagged", add15, "", [])
    _v2l_run("a=15, n=15, a negative -15 never matches the positive answer", _v2l_with(add15, {"hint": "Add 15. It is -15."}), "", [])
    var add3: Dictionary = _v2l_puzzle({"id": "add", "n": 3}, [-2, 1, 4, 7], 10, "Add 3 each time.", "Ongeza 3 kila mara.")
    _v2l_run("a=10, n=3, baseline: no warning", add3, "", [])
    _v2l_run("a=10, n=3, 'Count 10-3 backwards.' -> HINT_CONTAINS_ANSWER only (the minus after a digit is no sign)", _v2l_with(add3, {"hint": "Count 10-3 backwards."}), "", ["HINT_CONTAINS_ANSWER hint"])

    # (c) Family_Nudges at Advanced and Expert.
    var mul4: Dictionary = _v2l_puzzle({"id": "mul", "n": 4}, [3, 12, 48, 192], 768, "Multiply by the same number each time.", "Zidisha kwa namba ileile kila mara.")
    for level in ["advanced", "expert"]:
        _v2l_run("mul nudge in English and Kiswahili passes without the parameter", mul4, level, [])
    for level in ["", "beginner", "easy", "intermediate", "Advanced", "EXPERT", "expert ", "master"]:
        _v2l_run("mul nudge still needs the parameter", mul4, level, both_missing)
    check("v2 lint one-argument call keeps the v1 behavior (nudge without the parameter warns)", _vc_signature(PuzzleBank.lint_hints(mul4)) == both_missing, str(_vc_signature(PuzzleBank.lint_hints(mul4))))
    _v2l_run("mul nudge with other case and spacing passes", _v2l_with(mul4, {"hint": "  MULTIPLY   by the same\tnumber each time!  ", "hint_sw": "ZIDISHA kwa namba ileile\nkila   mara"}), "advanced", [])
    _v2l_run("mul nudge with other punctuation does not match", _v2l_with(mul4, {"hint": "Multiply by the same number, each time."}), "advanced", ["HINT_MISSING_PARAM hint"])
    _v2l_run("mul parameters shown without a nudge pass at Advanced", _v2l_with(mul4, {"hint": "Multiply by 4 each time.", "hint_sw": "Zidisha kwa 4 kila mara."}), "advanced", [])
    _v2l_run("irrelevant text at Advanced still warns", _v2l_with(mul4, {"hint": "Think carefully about the numbers.", "hint_sw": "Fikiria kwa makini."}), "advanced", both_missing)
    _v2l_run("irrelevant text at Expert still warns", _v2l_with(mul4, {"hint": "Think carefully about the numbers.", "hint_sw": "Fikiria kwa makini."}), "expert", both_missing)
    _v2l_run("a nudge of another rule does not pass", _v2l_with(mul4, {"hint": "Two numbers are added in turn.", "hint_sw": "Namba mbili huongezwa kwa zamu."}), "expert", both_missing)
    _v2l_run("the nudge of the other language does not pass", _v2l_with(mul4, {"hint": "Zidisha kwa namba ileile kila mara.", "hint_sw": "Multiply by the same number each time."}), "advanced", both_missing)
    _v2l_run("a nudge does not cancel HINT_CONTAINS_ANSWER", _v2l_with(mul4, {"hint": "Multiply by the same number each time. It is 768."}), "advanced", ["HINT_CONTAINS_ANSWER hint"])
    _v2l_run("a nudge for a rule that has none at that level: add needs its parameter at Advanced", _v2l_puzzle({"id": "add", "n": 2}, [2, 4, 6, 8], 10, "Add the same number each time.", "Ongeza namba ileile kila mara."), "advanced", both_missing)
    _v2l_run("a nudge for a rule that has none at that level: div needs its parameter at Expert", _v2l_puzzle({"id": "div", "n": 2}, [64, 32, 16, 8], 4, "Divide by the same number each time.", "Gawanya kwa namba ileile kila mara."), "expert", both_missing)

    var family_cases: Array = [
        ["mul_add", _v2l_puzzle({"id": "mul_add", "m": 2, "n": 3}, [1, 5, 13, 29, 61], 125, "Multiply, then add the same amount each time.", "Zidisha, kisha ongeza kiasi kilekile kila mara.")],
        ["alt_add", _v2l_puzzle({"id": "alt_add", "x": 2, "y": 3}, [5, 7, 10, 12, 15], 17, "Two numbers are added in turn.", "Namba mbili huongezwa kwa zamu.")],
        ["growing_add", _v2l_puzzle({"id": "growing_add", "first": 2, "delta": 3}, [1, 3, 8, 16], 27, "Look at how the gaps between the numbers grow.", "Angalia jinsi mapengo kati ya namba yanavyoongezeka.")],
    ]
    for entry in family_cases:
        var family_puzzle: Dictionary = entry[1]
        for level in ["advanced", "expert"]:
            _v2l_run("%s nudge in English and Kiswahili passes without parameters" % entry[0], family_puzzle, level, [])
        for level in ["", "beginner", "easy", "intermediate"]:
            _v2l_run("%s nudge still needs its parameters" % entry[0], family_puzzle, level, _v2l_missing_two_params())
        _v2l_run("%s irrelevant text at Advanced still warns" % entry[0], _v2l_with(family_puzzle, {"hint": "Look closely.", "hint_sw": "Tazama kwa makini."}), "advanced", _v2l_missing_two_params())
    var mul_add_nudge_on_mul: Dictionary = _v2l_with(mul4, {"hint": "Multiply, then add the same amount each time.", "hint_sw": "Zidisha, kisha ongeza kiasi kilekile kila mara."})
    _v2l_run("the mul_add nudge does not pass for a mul puzzle", mul_add_nudge_on_mul, "advanced", both_missing)

    # Empty, whitespace-only and non-String hints: validation's job, no lint warning at any level.
    var blank: Dictionary = _vc_with({"hint": "", "hint_sw": " \t\n "})
    var wrong_type: Dictionary = _vc_with({"hint": 123, "hint_sw": null})
    for level in ["", "beginner", "advanced", "expert"]:
        _v2l_run("empty and whitespace-only hints give no warning", blank, level, [])
        _v2l_run("non-String hints give no warning", wrong_type, level, [])
    check("v2 lint empty and whitespace-only hints are BAD_HINT in validate_puzzle", _vc_signature(PuzzleBank.validate_puzzle(blank, "easy")) == ["BAD_HINT hint", "BAD_HINT hint_sw"] and _vc_signature(PuzzleBank.validate_puzzle(wrong_type, "easy")) == ["BAD_HINT hint", "BAD_HINT hint_sw"], str(_vc_signature(PuzzleBank.validate_puzzle(blank, "easy"))))

    # The shipped bank, linted with each puzzle's own level, has zero warnings and zero errors.
    var shipped_problem: String = ""
    var shipped_count: int = 0
    for level in PuzzleBank.LEVELS:
        var pool: Array = PuzzleBank.BANK[level]
        for index in range(pool.size()):
            shipped_count += 1
            var warnings: Array = PuzzleBank.lint_hints(pool[index], level)
            if not warnings.is_empty() and shipped_problem.is_empty():
                shipped_problem = "%s[%d]: %s" % [level, index, str(_vc_signature(warnings))]
    check("v2 lint the shipped bank has zero warnings when linted with each puzzle's level (%d puzzles)" % shipped_count, shipped_problem.is_empty() and shipped_count == 75, shipped_problem)
    check("v2 lint the shipped bank has zero validation errors", PuzzleBank.validate_bank().is_empty(), str(_vc_bank_signature(PuzzleBank.validate_bank())))


## A puzzle with only the fields lint_hints reads, plus the terms.
func _v2l_puzzle(rule: Dictionary, terms: Array, answer: int, hint: String, hint_sw: String) -> Dictionary:
    return {"terms": terms, "a": answer, "rule": rule, "hint": hint, "hint_sw": hint_sw}


## Copy of `puzzle` with the given keys replaced.
func _v2l_with(puzzle: Dictionary, changes: Dictionary) -> Dictionary:
    var copy: Dictionary = puzzle.duplicate(true)
    for key in changes.keys():
        copy[key] = changes[key]
    return copy


## Rules with two parameters (mul_add, alt_add, growing_add): each hint warns once per parameter.
func _v2l_missing_two_params() -> Array:
    return ["HINT_MISSING_PARAM hint", "HINT_MISSING_PARAM hint", "HINT_MISSING_PARAM hint_sw", "HINT_MISSING_PARAM hint_sw"]


## Runs lint_hints(puzzle, level) twice and checks the exact warnings, that every code starts with
## HINT_, that the puzzle is unchanged and that the two results are equal. An empty level is also
## called with one argument.
func _v2l_run(name: String, puzzle: Dictionary, level: String, expected: Array) -> void:
    var snapshot: String = var_to_str(puzzle)
    var warnings: Array = PuzzleBank.lint_hints(puzzle, level)
    var again: Array = PuzzleBank.lint_hints(puzzle, level)
    var actual: Array = _vc_signature(warnings)
    var only_hint_codes: bool = true
    for warning in warnings:
        if not str(warning["code"]).begins_with("HINT_"):
            only_hint_codes = false
    var stable: bool = var_to_str(puzzle) == snapshot and var_to_str(warnings) == var_to_str(again)
    if level.is_empty():
        stable = stable and var_to_str(PuzzleBank.lint_hints(puzzle)) == var_to_str(warnings)
    check("v2 lint %s (level '%s')" % [name, level], actual == expected and only_hint_codes and stable, "expected %s, got %s, only HINT_ codes %s, stable %s" % [str(expected), str(actual), str(only_hint_codes), str(stable)])


## ---------------------------------------------------------------------------
## Answer options v2 (task 6.12). The quality rules are in design.md, "Answer options (v2)".
## Each helper returns problem codes as Strings so a fixture can name the exact failure.
## ---------------------------------------------------------------------------

const V2O_MIN_BANK_PERCENT: int = 15
const V2O_MAX_BANK_PERCENT: int = 35
const V2O_MIN_LEVEL_COUNT: int = 2
const V2O_MAX_LEVEL_COUNT: int = 6


func test_v2_option_quality() -> void:
    var bank: Dictionary = PuzzleBank.get_bank()
    var by_code: Dictionary = {}
    var level_indices: Array = []
    for level in PuzzleBank.LEVELS:
        var indices: Array = []
        var puzzles: Array = bank[level]
        for i in range(puzzles.size()):
            var puzzle: Dictionary = puzzles[i]
            indices.append((puzzle["o"] as Array).find(puzzle["a"]))
            for code in _v2o_problems(puzzle):
                if not by_code.has(code):
                    by_code[code] = []
                by_code[code].append("%s[%d]" % [level, i])
        level_indices.append(indices)
    var rule_codes: Array = [
        ["four distinct integers", "DISTINCT"],
        ["the answer appears exactly once", "ANSWER_ONCE"],
        ["sorted ascending", "SORTED"],
        ["no displayed term is an option", "DISPLAYED_TERM"],
        ["a distractor shares the last digit of a two-digit answer", "LAST_DIGIT"],
        ["no distractor is farther than max(40, abs(a)) / 4 from the answer", "DISTANCE"],
        ["no distractor is the next term of another rule that fits the terms", "OTHER_RULE_NEXT"],
    ]
    for entry in rule_codes:
        var offenders: Array = by_code.get(entry[1], [])
        check("v2 options shipped bank: %s" % entry[0], offenders.is_empty(), "failing puzzles: %s" % str(offenders))
    var balance: Array = _v2o_balance_problems(level_indices)
    check("v2 options shipped bank: answer index is balanced bank-wide and in every level", balance.is_empty(), "problems: %s" % str(balance))

    # The puzzles the difficulty report named. Literal expectations.
    var literal_cases: Array = [
        ["beginner", 7, [3, 12, 13, 14], "the displayed term 15 is gone"],
        ["easy", 1, [2, 3, 4, 5], "the displayed term 8 is gone"],
        ["easy", 13, [598, 600, 607, 608], "the displayed term 616 is gone"],
        ["expert", 10, [4677, 4683, 4685, 4687], "a distractor ends in 7, like the answer 4687"],
    ]
    for entry in literal_cases:
        var shown: Dictionary = bank[entry[0]][entry[1]]
        check("v2 options %s[%d]: %s" % [entry[0], entry[1], entry[3]], shown["o"] == entry[2], "got %s" % str(shown["o"]))

    # Fixtures: each check fails on a bad example and passes on a good one.
    var fixtures: Array = [
        ["good puzzle passes every check", _v2o_fixture([2, 4, 6, 8], 10, [9, 10, 11, 20]), []],
        ["a leaked displayed term is caught", _v2o_fixture([2, 4, 6, 8], 10, [6, 10, 11, 20]), ["DISPLAYED_TERM"]],
        ["a last-digit giveaway is caught", _v2o_fixture([2, 4, 6, 8], 10, [9, 10, 11, 12]), ["LAST_DIGIT"]],
        ["an extreme distractor is caught", _v2o_fixture([3, 6, 12, 24], 48, [36, 48, 58, 200]), ["DISTANCE"]],
        ["unsorted options are caught", _v2o_fixture([2, 4, 6, 8], 10, [11, 10, 9, 20]), ["SORTED"]],
        ["a repeated option is caught", _v2o_fixture([2, 4, 6, 8], 10, [10, 10, 11, 20]), ["DISTINCT", "ANSWER_ONCE"]],
        ["an option that another fitting rule produces is caught", _v2o_fixture([2, 3, 5, 8], 13, [12, 13, 14, 23]), ["OTHER_RULE_NEXT"]],
    ]
    for entry in fixtures:
        var actual: Array = _v2o_problems(entry[1])
        check("v2 options fixture: %s" % entry[0], actual == entry[2], "expected %s, got %s" % [str(entry[2]), str(actual)])

    var one_level: Array = [0, 1, 2, 3, 0, 1, 2, 3, 0, 1, 2, 3, 0, 1, 2]
    var spread: Array = [one_level, one_level, one_level, one_level, one_level]
    check("v2 options fixture: a spread answer index passes the balance check", _v2o_balance_problems(spread).is_empty(), str(_v2o_balance_problems(spread)))
    var stuck: Array = []
    for level_number in range(5):
        stuck.append([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1])
    var stuck_problems: Array = _v2o_balance_problems(stuck)
    check("v2 options fixture: every answer at index 1 is caught bank-wide and per level", stuck_problems.size() == 24 and stuck_problems.slice(0, 4) == ["BANK_INDEX_0", "BANK_INDEX_1", "BANK_INDEX_2", "BANK_INDEX_3"] and stuck_problems[4] == "LEVEL_0_INDEX_0", str(stuck_problems))


func _v2o_fixture(terms: Array, answer: int, options: Array) -> Dictionary:
    return {"terms": terms, "a": answer, "o": options}


## Returns the codes of every quality rule that `puzzle` breaks, in a fixed order.
func _v2o_problems(puzzle: Dictionary) -> Array:
    var terms: Array = puzzle["terms"]
    var answer: int = puzzle["a"]
    var options: Array = puzzle["o"]
    var problems: Array = []
    var all_ints: bool = options.size() == 4
    for option in options:
        if typeof(option) != TYPE_INT:
            all_ints = false
    var distinct: bool = true
    for i in range(options.size()):
        for j in range(i + 1, options.size()):
            if options[i] == options[j]:
                distinct = false
    if not (all_ints and distinct):
        problems.append("DISTINCT")
    if not all_ints:
        return problems
    if options.count(answer) != 1:
        problems.append("ANSWER_ONCE")
    var sorted_copy: Array = options.duplicate()
    sorted_copy.sort()
    if sorted_copy != options:
        problems.append("SORTED")
    var distractors: Array = []
    for option in options:
        if option != answer:
            distractors.append(option)
    for option in options:
        if terms.has(option):
            problems.append("DISPLAYED_TERM")
            break
    if absi(answer) >= 10:
        var shares_digit: bool = false
        for option in distractors:
            if absi(option) % 10 == absi(answer) % 10:
                shares_digit = true
        if not shares_digit:
            problems.append("LAST_DIGIT")
    for option in distractors:
        if 4 * absi(option - answer) > maxi(40, absi(answer)):
            problems.append("DISTANCE")
            break
    var other_next: Array = _v2o_next_terms_of_fitting_rules(terms)
    for option in distractors:
        if other_next.has(option):
            problems.append("OTHER_RULE_NEXT")
            break
    return problems


## Counts per answer index. `levels` is an Array of Arrays of answer indices, one per puzzle.
func _v2o_balance_problems(levels: Array) -> Array:
    var problems: Array = []
    var total: int = 0
    var bank_counts: Array = [0, 0, 0, 0]
    var level_counts: Array = []
    for indices in levels:
        var counts: Array = [0, 0, 0, 0]
        for index in indices:
            if index >= 0 and index < 4:
                counts[index] += 1
                bank_counts[index] += 1
        total += indices.size()
        level_counts.append(counts)
    for index in range(4):
        var count: int = bank_counts[index]
        if count * 100 < V2O_MIN_BANK_PERCENT * total or count * 100 > V2O_MAX_BANK_PERCENT * total:
            problems.append("BANK_INDEX_%d" % index)
    for level_number in range(level_counts.size()):
        for index in range(4):
            var count: int = level_counts[level_number][index]
            if count < V2O_MIN_LEVEL_COUNT or count > V2O_MAX_LEVEL_COUNT:
                problems.append("LEVEL_%d_INDEX_%d" % [level_number, index])
    return problems


## Every value that some rule id, over its allowed parameter range, gives as the next term when the
## rule fits all displayed terms. Two-parameter rules take the second parameter from a displayed
## term. The first step is only a pre-filter: check_terms_follow_rule judges every term.
func _v2o_next_terms_of_fitting_rules(terms: Array) -> Array:
    var first: int = terms[0]
    var second: int = terms[1]
    var third: int = terms[2]
    var candidates: Array = [{"id": "square"}, {"id": "cube"}, {"id": "fibonacci"}]
    for n in range(1, PuzzleBank.MAX_PARAM + 1):
        if first + n == second:
            candidates.append({"id": "add", "n": n})
            candidates.append({"id": "alt_add", "x": n, "y": third - second})
            candidates.append({"id": "growing_add", "first": n, "delta": (third - second) - n})
        if first - n == second:
            candidates.append({"id": "sub", "n": n})
        if n >= 2 and first * n == second:
            candidates.append({"id": "mul", "n": n})
        if n >= 2 and first % n == 0 and first / n == second:
            candidates.append({"id": "div", "n": n})
        if n >= 2 and second - first * n >= 1:
            candidates.append({"id": "mul_add", "m": n, "n": second - first * n})
    var values: Array = []
    for rule in candidates:
        if not PuzzleBank.check_terms_follow_rule(terms, rule).is_empty():
            continue
        var step_result: Dictionary = PuzzleBank.compute_next_term(terms, rule)
        if step_result["ok"] and not values.has(int(step_result["value"])):
            values.append(int(step_result["value"]))
    return values


## ---------------------------------------------------------------------------
## Shipped-bank calibration tests (task 6.6). Validates: Requirements 2.1, 2.7, 2.8, 2.10, 3.1, 3.2,
## 3.3, 3.5, 3.6, 3.8, 3.9, 13.2, 14.1, 14.6.
## Every expected value below is a literal. Sources: the v2 constants list and the "Classification of the
## existing ten puzzles" table in design.md, the hand-worked v2 rubric arithmetic in the rows (tier base,
## Messy, Large, Non-round), and the v2 calibration report recorded in
## tests/logs/task-6.5-revision-v2-evidence.md (per-level d counts and rule ids). Nothing is copied from
## production output. The 6.5 step 3 bank checks and the round check (real RoundBuilder.build_round,
## fixed seeds, output read unsorted) run here as part of the normal required run.
## Validate_bank, the 75-puzzle count, rubric_rating == d and zero lint warnings are already asserted in
## test_v2_shipped_bank_rubric, test_v2_near_duplicates and test_v2_hint_lint_policy and are not repeated.
## ---------------------------------------------------------------------------
const SB_LEVELS: Array[String] = ["beginner", "easy", "intermediate", "advanced", "expert"]
const SB_BANDS: Array = [[1, 4], [5, 8], [9, 12], [13, 16], [17, 20]]
## design.md, "Constants for task 6.11".
const SB_RUBRIC_CONSTANTS := {
    "RUBRIC_TIER_BEGINNER": 1, "RUBRIC_TIER_EASY": 5, "RUBRIC_TIER_INTERMEDIATE": 9,
    "RUBRIC_TIER_ADVANCED": 13, "RUBRIC_TIER_EXPERT": 17, "RUBRIC_ADD_SUB_MAX_STEP": 10,
    "RUBRIC_ROUND": 10, "RUBRIC_ADD_SUB_MAX_ROUND_STEP": 50, "RUBRIC_ADD_SUB_MAX_TERM": 500,
    "RUBRIC_MUL_DIV_SPLIT": 4, "RUBRIC_MUL_INTERMEDIATE_MAX_NEXT": 500, "RUBRIC_MUL_ADD_ADVANCED_M": 2,
    "RUBRIC_MUL_ADD_ADVANCED_MAX_N": 9, "RUBRIC_ALT_ADD_SMALL_MAX": 9,
    "RUBRIC_GROWING_ADD_ADVANCED_MAX_DELTA": 4, "RUBRIC_MESSY_MIN": 6, "RUBRIC_LARGE_ANSWER_MIN": 100,
    "RUBRIC_NON_ROUND_MIN": 20,
}
const SB_TIER_NAMES: Array[String] = ["RUBRIC_TIER_BEGINNER", "RUBRIC_TIER_EASY", "RUBRIC_TIER_INTERMEDIATE", "RUBRIC_TIER_ADVANCED", "RUBRIC_TIER_EXPERT"]


## Representative shipped puzzles, worked by hand with the v2 rubric:
## [level, index, terms, rule, next, tier base, Messy, Large, Non-round, d].
## Covers the lowest and highest d of every level and every rule family in the bank except fibonacci
## and square (those two are pinned by the existing-puzzle table).
func _sb_representative_rows() -> Array:
    return [
        ["beginner", 2, [100, 90, 80, 70], {"id": "sub", "n": 10}, 60, 1, 0, 0, 0, 1],
        ["beginner", 13, [150, 159, 168, 177], {"id": "add", "n": 9}, 186, 1, 1, 1, 1, 4],
        ["easy", 1, [64, 32, 16, 8], {"id": "div", "n": 2}, 4, 5, 0, 0, 0, 5],
        ["easy", 10, [110, 135, 160, 185, 210], {"id": "add", "n": 25}, 235, 5, 1, 1, 1, 8],
        ["intermediate", 1, [1250, 250, 50, 10], {"id": "div", "n": 5}, 2, 9, 0, 0, 0, 9],
        ["intermediate", 0, [1, 4, 16, 64], {"id": "mul", "n": 4}, 256, 9, 0, 1, 1, 11],
        ["intermediate", 14, [40, 49, 54, 63, 68], {"id": "alt_add", "x": 9, "y": 5}, 77, 9, 1, 0, 1, 11],
        ["advanced", 5, [3, 5, 9, 15, 23, 33], {"id": "growing_add", "first": 2, "delta": 2}, 45, 13, 0, 0, 1, 14],
        ["advanced", 3, [125, 216, 343, 512], {"id": "cube"}, 729, 13, 0, 1, 1, 15],
        ["advanced", 2, [3, 18, 108, 648], {"id": "mul", "n": 6}, 3888, 13, 1, 1, 1, 16],
        ["expert", 12, [10, 20, 40, 50, 70], {"id": "alt_add", "x": 10, "y": 20}, 80, 17, 0, 0, 0, 17],
        ["expert", 9, [2, 16, 58, 184, 562], {"id": "mul_add", "m": 3, "n": 10}, 1696, 17, 0, 1, 1, 19],
        ["expert", 5, [70, 79, 96, 121, 154], {"id": "growing_add", "first": 9, "delta": 8}, 195, 17, 1, 1, 1, 20],
    ]


## design.md "Classification of the existing ten puzzles", v2 table and the final-bank note:
## [terms, rule, d, level]. The tenth pre-existing puzzle [2, 3, 5, 8, 12] was replaced.
func _sb_existing_rows() -> Array:
    return [
        [[2, 4, 6, 8], {"id": "add", "n": 2}, 1, "beginner"],
        [[5, 10, 15, 20], {"id": "add", "n": 5}, 2, "beginner"],
        [[2, 5, 8, 11], {"id": "add", "n": 3}, 1, "beginner"],
        [[7, 14, 21, 28], {"id": "add", "n": 7}, 3, "beginner"],
        [[100, 90, 80, 70], {"id": "sub", "n": 10}, 1, "beginner"],
        [[64, 32, 16, 8], {"id": "div", "n": 2}, 5, "easy"],
        [[3, 6, 12, 24], {"id": "mul", "n": 2}, 6, "easy"],
        [[1, 1, 2, 3, 5], {"id": "fibonacci"}, 5, "easy"],
        [[1, 4, 9, 16], {"id": "square"}, 6, "easy"],
        [[3, 4, 6, 9, 13], {"id": "growing_add", "first": 1, "delta": 1}, 9, "intermediate"],
    ]


## v2 calibration report (task 6.5 v2 evidence): level -> [d counts, rule id counts, sum of d].
func _sb_distribution() -> Dictionary:
    return {
        "beginner": [{1: 5, 2: 5, 3: 4, 4: 1}, {"add": 9, "sub": 6}, 31],
        "easy": [{5: 2, 6: 3, 7: 7, 8: 3}, {"add": 4, "div": 1, "fibonacci": 1, "mul": 5, "square": 1, "sub": 3}, 101],
        "intermediate": [{9: 4, 10: 6, 11: 5}, {"alt_add": 5, "cube": 1, "div": 2, "fibonacci": 2, "growing_add": 1, "mul": 1, "square": 3}, 151],
        "advanced": [{14: 3, 15: 7, 16: 5}, {"alt_add": 3, "cube": 2, "growing_add": 3, "mul": 3, "mul_add": 4}, 227],
        "expert": [{17: 2, 18: 5, 19: 6, 20: 2}, {"alt_add": 3, "growing_add": 6, "mul_add": 6}, 278],
    }


## True when two rule dictionaries hold the same keys and values, in any key order.
func _sb_same_rule(first: Variant, second: Variant) -> bool:
    if not first is Dictionary or not second is Dictionary:
        return false
    if (first as Dictionary).size() != (second as Dictionary).size():
        return false
    for key in first:
        if not (second as Dictionary).has(key) or second[key] != first[key]:
            return false
    return true


## Every [level, index] whose terms equal `terms`, across the whole bank.
func _sb_find_terms(bank: Dictionary, terms: Array) -> Array:
    var found: Array = []
    for level in SB_LEVELS:
        var puzzles: Array = bank.get(level, [])
        for index in range(puzzles.size()):
            if puzzles[index] is Dictionary and puzzles[index].get("terms") == terms:
                found.append([level, index])
    return found


func test_v2_shipped_bank_calibration() -> void:
    var bank: Dictionary = PuzzleBank.get_bank()

    # Level order, bands and rubric constants (the final v2 values, frozen after task 6.11).
    check("Shipped calibration: LEVELS is beginner, easy, intermediate, advanced, expert in that order", PuzzleBank.LEVELS == SB_LEVELS, str(PuzzleBank.LEVELS))
    var band_problems: Array[String] = []
    for i in range(SB_LEVELS.size()):
        var actual_band: Variant = PuzzleBank.RATING_BANDS.get(SB_LEVELS[i])
        if actual_band != SB_BANDS[i]:
            band_problems.append("%s band %s, expected %s" % [SB_LEVELS[i], str(actual_band), str(SB_BANDS[i])])
        if i > 0 and int(SB_BANDS[i][0]) != int(SB_BANDS[i - 1][1]) + 1:
            band_problems.append("literal bands not contiguous at %s" % SB_LEVELS[i])
    check("Shipped calibration: RATING_BANDS are 1-4, 5-8, 9-12, 13-16, 17-20, contiguous and rising", band_problems.is_empty() and PuzzleBank.RATING_BANDS.size() == SB_LEVELS.size(), "; ".join(band_problems))
    var constants: Dictionary = (PuzzleBank as GDScript).get_script_constant_map()
    var constant_problems: Array[String] = []
    for const_name in SB_RUBRIC_CONSTANTS:
        if not constants.has(const_name):
            constant_problems.append("%s missing" % const_name)
        elif constants[const_name] != SB_RUBRIC_CONSTANTS[const_name]:
            constant_problems.append("%s is %s, expected %d" % [const_name, str(constants[const_name]), SB_RUBRIC_CONSTANTS[const_name]])
    check("Shipped calibration: the %d v2 rubric constants equal the design.md values" % SB_RUBRIC_CONSTANTS.size(), constant_problems.is_empty(), "; ".join(constant_problems))
    var tier_problems: Array[String] = []
    for i in range(SB_TIER_NAMES.size()):
        var tier: Variant = constants.get(SB_TIER_NAMES[i])
        if tier != SB_BANDS[i][0]:
            tier_problems.append("%s is %s, the %s band starts at %d" % [SB_TIER_NAMES[i], str(tier), SB_LEVELS[i], SB_BANDS[i][0]])
        if i > 0 and typeof(tier) == TYPE_INT and typeof(constants.get(SB_TIER_NAMES[i - 1])) == TYPE_INT and int(tier) <= int(constants[SB_TIER_NAMES[i - 1]]):
            tier_problems.append("%s does not rise above %s" % [SB_TIER_NAMES[i], SB_TIER_NAMES[i - 1]])
    check("Shipped calibration: tier bases rise strictly and each equals the lowest d of its level band", tier_problems.is_empty(), "; ".join(tier_problems))

    # Representative shipped puzzles: identity, stored d and rubric rating against hand-worked literals.
    var rows: Array = _sb_representative_rows()
    for entry in rows:
        var label: String = "%s[%d]" % [entry[0], entry[1]]
        var problem: String = ""
        var puzzles: Array = bank.get(entry[0], [])
        if entry[1] >= puzzles.size():
            problem = "%s is missing" % label
        else:
            var puzzle: Dictionary = puzzles[entry[1]]
            if puzzle["terms"] != entry[2] or not _sb_same_rule(puzzle["rule"], entry[3]):
                problem = "%s holds terms %s rule %s, expected %s %s" % [label, str(puzzle["terms"]), str(puzzle["rule"]), str(entry[2]), str(entry[3])]
            elif puzzle["a"] != entry[4]:
                problem = "%s answer %s, expected %d" % [label, str(puzzle["a"]), entry[4]]
            elif puzzle["d"] != entry[9]:
                problem = "%s stored d %s, expected %d" % [label, str(puzzle["d"]), entry[9]]
            else:
                problem = _rv_literal_problem(label, entry[2], entry[3], entry[4], entry[9], int(entry[5]) + int(entry[6]) + int(entry[7]) + int(entry[8]))
        check("Shipped calibration example %s %s gives d = %d" % [label, entry[3]["id"], entry[9]], problem.is_empty(), problem)

    # The ten pre-existing puzzles sit in the levels the final rubric gives (one replaced, see design.md).
    var existing_problems: Array[String] = []
    for entry in _sb_existing_rows():
        var found: Array = _sb_find_terms(bank, entry[0])
        if found.size() != 1:
            existing_problems.append("%s found %d times" % [str(entry[0]), found.size()])
            continue
        var puzzle: Dictionary = bank[found[0][0]][found[0][1]]
        if found[0][0] != entry[3] or puzzle["d"] != entry[2] or not _sb_same_rule(puzzle["rule"], entry[1]):
            existing_problems.append("%s is in %s with d %s rule %s, expected %s d %d" % [str(entry[0]), found[0][0], str(puzzle["d"]), str(puzzle["rule"]), entry[3], entry[2]])
    check("Shipped calibration: the existing puzzles are in their v2 levels with their v2 d (design.md table)", existing_problems.is_empty(), "; ".join(existing_problems))
    var replaced: Array = _sb_find_terms(bank, [2, 3, 5, 8, 12])
    check("Shipped calibration: the replaced near-duplicate [2, 3, 5, 8, 12] is not in the bank", replaced.is_empty(), str(replaced))

    # The final distribution recorded by the v2 calibration report.
    var distribution: Dictionary = _sb_distribution()
    var all_stats: Dictionary = {}
    for level in SB_LEVELS:
        var stats: Dictionary = _cal_level_stats(bank.get(level, []))
        all_stats[level] = stats
        var expected: Array = distribution[level]
        var d_text: String = _cal_sorted_counts_text(stats["d_counts"], true)
        var rule_text: String = _cal_sorted_counts_text(stats["rule_counts"], false)
        check("Shipped calibration %s: d counts are {%s}" % [level, _cal_sorted_counts_text(expected[0], true)], d_text == _cal_sorted_counts_text(expected[0], true) and int(stats["bad_entries"]) == 0, "got {%s}" % d_text)
        check("Shipped calibration %s: rule ids are {%s}" % [level, _cal_sorted_counts_text(expected[1], false)], rule_text == _cal_sorted_counts_text(expected[1], false), "got {%s}" % rule_text)
        check("Shipped calibration %s: sum of d is %d (mean %.3f)" % [level, expected[2], float(expected[2]) / 15.0], int(stats["sum"]) == int(expected[2]), "got %d" % stats["sum"])
    var overlap: Array[String] = []
    for i in range(1, SB_LEVELS.size()):
        if int(all_stats[SB_LEVELS[i]]["min"]) <= int(all_stats[SB_LEVELS[i - 1]]["max"]):
            overlap.append("%s min %d <= %s max %d" % [SB_LEVELS[i], all_stats[SB_LEVELS[i]]["min"], SB_LEVELS[i - 1], all_stats[SB_LEVELS[i - 1]]["max"]])
    check("Shipped calibration: every d of a level is above every d of the level before it", overlap.is_empty(), "; ".join(overlap))

    # Task 6.5 step 3 checks, now part of the normal run: bank bounds, spread, progression, rule ids,
    # and rounds from the real RoundBuilder.build_round with fixed seeds, read in the order returned.
    _cal_bank_checks(bank)
    _cal_round_checks()


## ---------------------------------------------------------------------------
## Release mode (task 6.8). Run: godot --path . --headless --script res://tests/run_tests.gd -- --release
## Reads docs/hint-review.md and docs/difficulty-review.md and fails unless both records are complete and
## current. This proves a record is complete and matches BANK. It cannot prove that a real person did the
## review, so the human gate in task 15 still applies. A normal run reports the release checks as skipped.
## The checkers take the record text and the bank, so they can be tested against a prepared fake record
## (test_release_checks) without touching the real files.
## ---------------------------------------------------------------------------
const REL_HINT_PATH: String = "res://docs/hint-review.md"
const REL_DIFFICULTY_PATH: String = "res://docs/difficulty-review.md"
const REL_HINT_ROWS: int = 150
const REL_MIN_SAMPLE_PER_LEVEL: int = 5
const REL_NOT_ASSIGNED: String = "not assigned"
const REL_HINT_PASSED: String = "passed"
const REL_DIFFICULTY_REVIEWED: String = "reviewed"
const REL_LANGUAGE_FIELDS := {"en": "hint", "sw": "hint_sw"}
const REL_PROBLEMS_SHOWN: int = 3
# Columns a table must have to be read as the record. Other tables in the same file are ignored.
const REL_HINT_COLUMNS: Array[String] = ["id", "level", "index", "language", "hint_text", "author", "reviewer", "review_status"]
const REL_DIFFICULTY_COLUMNS: Array[String] = ["id", "level", "index", "author", "reviewers", "review_status"]
const REL_HINT_CHECKS: Array[String] = [
    "150 hint rows, one per puzzle and language",
    "every hint_text matches BANK",
    "every hint row is passed",
    "English reviewers differ from authors",
    "no reviewer is not assigned",
]
const REL_DIFFICULTY_CHECKS: Array[String] = [
    "at least 5 sample rows per level",
    "lowest and highest d of each level are sampled",
    "every sample row is reviewed",
    "reviewers are named and differ from authors",
]
# Column lists used only to build the prepared fake records for the self-tests.
const REL_FAKE_HINT_COLUMNS: Array[String] = [
    "id", "level", "index", "puzzle_terms", "rule", "language", "field", "hint_text",
    "author", "reviewer", "reviewer_type", "review_status", "review_date", "comments",
]
const REL_FAKE_DIFFICULTY_COLUMNS: Array[String] = [
    "id", "level", "index", "puzzle_terms", "question_shown", "answer", "rule", "d", "rubric_rating",
    "sample_reason", "author", "alt_interpretations", "reviewers", "solving_time_seconds", "wrong_attempts",
    "verdict", "order_comment", "review_status", "review_date", "comments",
]
const REL_FAKE_AUTHOR: String = "Fake Author"
const REL_FAKE_EN_REVIEWER: String = "Fake English Reviewer"
const REL_FAKE_SW_REVIEWER: String = "Fake Kiswahili Reviewer"
const REL_FAKE_SAMPLE_REVIEWERS: String = "Fake Reviewer One; Fake Reviewer Two; Fake Reviewer Three"
const REL_FAKE_FILE_STEM: String = "afrimind_release_selftest"


func _run_release_checks() -> void:
    if not release_mode:
        skip("release checks", "not requested (use -- --release)")
        return
    print("Release mode: checking %s and %s" % [REL_HINT_PATH, REL_DIFFICULTY_PATH])
    var bank: Dictionary = PuzzleBank.get_bank()
    _rel_report("hint record", _rel_check_hint_record(_rel_read(REL_HINT_PATH), bank))
    _rel_report("difficulty record", _rel_check_difficulty_record(_rel_read(REL_DIFFICULTY_PATH), bank))


## Reads a text file. Returns "" when the file is missing or cannot be opened.
func _rel_read(path: String) -> String:
    if not FileAccess.file_exists(path):
        return ""
    var file: FileAccess = FileAccess.open(path, FileAccess.READ)
    if file == null:
        return ""
    var text: String = file.get_as_text()
    file.close()
    return text.trim_prefix("\uFEFF")


func _rel_join(items: Array, limit: int) -> String:
    var parts: PackedStringArray = PackedStringArray()
    for item in items:
        if parts.size() >= limit:
            break
        parts.append(str(item))
    return "; ".join(parts)


## Prints one PASS or FAIL line for each named check in a result list.
func _rel_report(label: String, results: Array) -> void:
    for result in results:
        var problems: Array = result["problems"]
        var detail: String = ""
        if not problems.is_empty():
            detail = "%d problem(s). First: %s" % [problems.size(), _rel_join(problems, REL_PROBLEMS_SHOWN)]
        check("Release: %s: %s" % [label, result["name"]], problems.is_empty(), detail)


func _rel_result(check_name: String, problems: Array) -> Dictionary:
    return {"name": check_name, "problems": problems}


func _rel_all_failed(names: Array[String], reason: String) -> Array:
    var results: Array = []
    for check_name in names:
        results.append(_rel_result(check_name, [reason]))
    return results


func _rel_failed_names(results: Array) -> Array[String]:
    var names: Array[String] = []
    for result in results:
        if not (result["problems"] as Array).is_empty():
            names.append(result["name"])
    return names


## Splits one markdown table line into trimmed cells. Cells may be empty.
func _rel_split_row(line: String) -> Array[String]:
    var body: String = line.strip_edges()
    if body.begins_with("|"):
        body = body.substr(1)
    if body.ends_with("|"):
        body = body.left(body.length() - 1)
    var cells: Array[String] = []
    for cell in body.split("|"):
        cells.append(cell.strip_edges())
    return cells


func _rel_is_separator(line: String) -> bool:
    var body: String = line.strip_edges()
    if not body.begins_with("|"):
        return false
    for character in body:
        if not (character in "|-: "):
            return false
    return true


## Finds the first markdown table whose header has every required column and reads its rows.
## Returns {"found": bool, "rows": Array of Dictionary (column to cell), "malformed": Array of String}.
## Handles LF and CRLF. A row with a different number of cells than the header is reported in "malformed".
func _rel_parse_table(text: String, required: Array[String]) -> Dictionary:
    var lines: PackedStringArray = text.replace("\r\n", "\n").replace("\r", "\n").split("\n")
    var header: Array[String] = []
    var rows: Array = []
    var malformed: Array[String] = []
    var in_table: bool = false
    for line_number in range(lines.size()):
        var line: String = lines[line_number].strip_edges()
        if not line.begins_with("|"):
            if in_table:
                break
            continue
        var cells: Array[String] = _rel_split_row(line)
        if not in_table:
            var has_all: bool = true
            for column in required:
                if not (column in cells):
                    has_all = false
            if has_all:
                header = cells
                in_table = true
            continue
        if _rel_is_separator(line):
            continue
        if cells.size() != header.size():
            malformed.append("line %d has %d cells, expected %d" % [line_number + 1, cells.size(), header.size()])
            continue
        var row: Dictionary = {}
        for i in range(header.size()):
            row[header[i]] = cells[i]
        rows.append(row)
    return {"found": in_table, "rows": rows, "malformed": malformed}


## Returns the BANK puzzle for a level name and an index written as text, or {} when there is none.
func _rel_puzzle(bank: Dictionary, level: String, index_text: String) -> Dictionary:
    if not bank.has(level) or not index_text.is_valid_int():
        return {}
    var puzzles: Array = bank[level]
    var index: int = index_text.to_int()
    if index < 0 or index >= puzzles.size():
        return {}
    return puzzles[index]


func _rel_key(level: String, index_text: String, suffix: String = "") -> String:
    var index_key: String = index_text
    if index_text.is_valid_int():
        index_key = str(index_text.to_int())
    return "%s|%s|%s" % [level, index_key, suffix]


## Hint record checks. Returns one {"name", "problems"} entry for each name in REL_HINT_CHECKS.
func _rel_check_hint_record(text: String, bank: Dictionary) -> Array:
    var table: Dictionary = _rel_parse_table(text, REL_HINT_COLUMNS)
    if not table["found"]:
        return _rel_all_failed(REL_HINT_CHECKS, "hint table not found (needs columns %s)" % _rel_join(REL_HINT_COLUMNS, 100))
    var rows: Array = table["rows"]
    var count_problems: Array = []
    for line_problem in table["malformed"]:
        count_problems.append(line_problem)
    if rows.size() != REL_HINT_ROWS:
        count_problems.append("%d rows, expected %d" % [rows.size(), REL_HINT_ROWS])
    var text_problems: Array = []
    var status_problems: Array = []
    var differ_problems: Array = []
    var assigned_problems: Array = []
    var seen: Dictionary = {}
    for row in rows:
        var row_id: String = row["id"]
        var language: String = row["language"]
        var key: String = _rel_key(row["level"], row["index"], language)
        if seen.has(key):
            count_problems.append("%s: duplicate row for %s" % [row_id, key])
        seen[key] = true
        var puzzle: Dictionary = _rel_puzzle(bank, row["level"], row["index"])
        if puzzle.is_empty() or not REL_LANGUAGE_FIELDS.has(language):
            text_problems.append("%s: no such puzzle or language in BANK" % row_id)
        elif row["hint_text"] != str(puzzle.get(REL_LANGUAGE_FIELDS[language], "")).strip_edges():
            text_problems.append("%s: hint_text differs from BANK" % row_id)
        if row["review_status"] != REL_HINT_PASSED:
            status_problems.append("%s: review_status is '%s'" % [row_id, row["review_status"]])
        var reviewer: String = row["reviewer"]
        if language == "en" and not reviewer.is_empty() and reviewer.to_lower() == (row["author"] as String).to_lower():
            differ_problems.append("%s: reviewer is the author" % row_id)
        if reviewer.is_empty() or reviewer.to_lower() == REL_NOT_ASSIGNED:
            assigned_problems.append("%s: reviewer is '%s'" % [row_id, reviewer])
    for level in bank:
        for index in range((bank[level] as Array).size()):
            for language in REL_LANGUAGE_FIELDS:
                if not seen.has(_rel_key(level, str(index), language)):
                    count_problems.append("missing row for %s %d %s" % [level, index, language])
    return [
        _rel_result(REL_HINT_CHECKS[0], count_problems),
        _rel_result(REL_HINT_CHECKS[1], text_problems),
        _rel_result(REL_HINT_CHECKS[2], status_problems),
        _rel_result(REL_HINT_CHECKS[3], differ_problems),
        _rel_result(REL_HINT_CHECKS[4], assigned_problems),
    ]


## Difficulty record checks. Returns one {"name", "problems"} entry for each name in REL_DIFFICULTY_CHECKS.
## The sample rows are read from the sample table. Reviewer names come from its `reviewers` column
## (names separated by ; or ,). The lowest and highest d of each level are taken from BANK.
func _rel_check_difficulty_record(text: String, bank: Dictionary) -> Array:
    var table: Dictionary = _rel_parse_table(text, REL_DIFFICULTY_COLUMNS)
    if not table["found"]:
        return _rel_all_failed(REL_DIFFICULTY_CHECKS, "sample table not found (needs columns %s)" % _rel_join(REL_DIFFICULTY_COLUMNS, 100))
    var rows: Array = table["rows"]
    var count_problems: Array = []
    for line_problem in table["malformed"]:
        count_problems.append(line_problem)
    var extreme_problems: Array = []
    var status_problems: Array = []
    var reviewer_problems: Array = []
    var seen: Dictionary = {}
    var distinct_per_level: Dictionary = {}
    var sampled_d: Dictionary = {}
    for level in bank:
        distinct_per_level[level] = 0
        sampled_d[level] = []
    for row in rows:
        var row_id: String = row["id"]
        var level: String = row["level"]
        var puzzle: Dictionary = _rel_puzzle(bank, level, row["index"])
        if puzzle.is_empty():
            count_problems.append("%s: no such puzzle in BANK" % row_id)
        else:
            var key: String = _rel_key(level, row["index"])
            if seen.has(key):
                count_problems.append("%s: duplicate sample row for %s" % [row_id, key])
            else:
                seen[key] = true
                distinct_per_level[level] = int(distinct_per_level[level]) + 1
                (sampled_d[level] as Array).append(int(puzzle.get("d", -1)))
        if row["review_status"] != REL_DIFFICULTY_REVIEWED:
            status_problems.append("%s: review_status is '%s'" % [row_id, row["review_status"]])
        var names: Array[String] = []
        for name_text in (row["reviewers"] as String).replace(";", ",").split(","):
            if not name_text.strip_edges().is_empty():
                names.append(name_text.strip_edges())
        if names.is_empty():
            reviewer_problems.append("%s: no reviewer named" % row_id)
        for reviewer_name in names:
            if reviewer_name.to_lower() == REL_NOT_ASSIGNED:
                reviewer_problems.append("%s: reviewer is '%s'" % [row_id, reviewer_name])
            elif reviewer_name.to_lower() == (row["author"] as String).to_lower():
                reviewer_problems.append("%s: reviewer '%s' is the author" % [row_id, reviewer_name])
    for level in bank:
        if int(distinct_per_level[level]) < REL_MIN_SAMPLE_PER_LEVEL:
            count_problems.append("%s has %d sample rows, needs %d" % [level, int(distinct_per_level[level]), REL_MIN_SAMPLE_PER_LEVEL])
        var low: int = 1000000
        var high: int = -1000000
        for puzzle in bank[level]:
            low = mini(low, int(puzzle["d"]))
            high = maxi(high, int(puzzle["d"]))
        if not (low in sampled_d[level]):
            extreme_problems.append("%s: no sampled puzzle has the lowest d (%d)" % [level, low])
        if not (high in sampled_d[level]):
            extreme_problems.append("%s: no sampled puzzle has the highest d (%d)" % [level, high])
    return [
        _rel_result(REL_DIFFICULTY_CHECKS[0], count_problems),
        _rel_result(REL_DIFFICULTY_CHECKS[1], extreme_problems),
        _rel_result(REL_DIFFICULTY_CHECKS[2], status_problems),
        _rel_result(REL_DIFFICULTY_CHECKS[3], reviewer_problems),
    ]


## --- Prepared fake records for the self-tests (never written over the real records) ---

func _rel_row_line(columns: Array[String], row: Dictionary) -> String:
    var cells: PackedStringArray = PackedStringArray()
    for column in columns:
        cells.append(str(row.get(column, "")))
    return "| " + " | ".join(cells) + " |"


## Renders rows as a markdown document with another table before the record table and prose around it.
func _rel_render(columns: Array[String], rows: Array, line_end: String) -> String:
    var header: Dictionary = {}
    for column in columns:
        header[column] = column
    var lines: Array[String] = [
        "# Fake review record", "", "Prose with a | pipe in it is not a table row.", "",
        "| rule id | pattern |", "|---|---|", "| add | Add n each time. |", "",
        "## Rows", "", _rel_row_line(columns, header), "|" + "---|".repeat(columns.size()),
    ]
    for row in rows:
        lines.append(_rel_row_line(columns, row))
    lines.append_array(["", "Closing prose.", ""])
    return line_end.join(PackedStringArray(lines))


## One row for each puzzle and language, all passed, with an English and a Kiswahili reviewer who are not the author.
func _rel_fake_hint_rows(bank: Dictionary) -> Array:
    var rows: Array = []
    for level in PuzzleBank.LEVELS:
        var puzzles: Array = bank[level]
        for index in range(puzzles.size()):
            for language in REL_LANGUAGE_FIELDS:
                var field: String = REL_LANGUAGE_FIELDS[language]
                rows.append({
                    "id": "%s-%02d-%s" % [level, index, language], "level": level, "index": str(index),
                    "puzzle_terms": str(puzzles[index]["terms"]), "rule": "fake", "language": language,
                    "field": field, "hint_text": str(puzzles[index][field]).strip_edges(),
                    "author": REL_FAKE_AUTHOR,
                    "reviewer": REL_FAKE_EN_REVIEWER if language == "en" else REL_FAKE_SW_REVIEWER,
                    "reviewer_type": "independent_english" if language == "en" else "native_kiswahili",
                    "review_status": REL_HINT_PASSED, "review_date": "2026-01-01", "comments": "",
                })
    return rows


## Indexes of a level's sample: the first lowest-d and first highest-d puzzle (unless dropped), then others.
## A dropped extreme also excludes every other puzzle with that d, so the sample really lacks it.
func _rel_pick_sample(puzzles: Array, drop_lowest: bool, drop_highest: bool) -> Array[int]:
    var low: int = 1000000
    var high: int = -1000000
    for puzzle in puzzles:
        low = mini(low, int(puzzle["d"]))
        high = maxi(high, int(puzzle["d"]))
    var picks: Array[int] = []
    for index in range(puzzles.size()):
        if not drop_lowest and int(puzzles[index]["d"]) == low:
            picks.append(index)
            break
    for index in range(puzzles.size()):
        if not drop_highest and int(puzzles[index]["d"]) == high:
            picks.append(index)
            break
    for index in range(puzzles.size()):
        var d: int = int(puzzles[index]["d"])
        if picks.size() >= REL_MIN_SAMPLE_PER_LEVEL:
            break
        if picks.has(index) or (drop_lowest and d == low) or (drop_highest and d == high):
            continue
        picks.append(index)
    picks.sort()
    return picks


## Sample rows, all reviewed, with reviewers who are not the author. drop_lowest_level and drop_highest_level
## name a level whose sample leaves out its lowest-d or highest-d puzzles.
func _rel_fake_sample_rows(bank: Dictionary, drop_lowest_level: String = "", drop_highest_level: String = "") -> Array:
    var rows: Array = []
    for level in PuzzleBank.LEVELS:
        var puzzles: Array = bank[level]
        for index in _rel_pick_sample(puzzles, level == drop_lowest_level, level == drop_highest_level):
            rows.append({
                "id": "%s-%02d" % [level, index], "level": level, "index": str(index),
                "puzzle_terms": str(puzzles[index]["terms"]), "answer": str(puzzles[index]["a"]),
                "rule": "fake", "d": str(puzzles[index]["d"]), "rubric_rating": str(puzzles[index]["d"]),
                "sample_reason": "fake", "author": REL_FAKE_AUTHOR, "reviewers": REL_FAKE_SAMPLE_REVIEWERS,
                "verdict": "appropriate", "review_status": REL_DIFFICULTY_REVIEWED, "review_date": "2026-01-01",
            })
    return rows


## Indexes (into rows) of the sample rows of a level whose d is neither the level's lowest nor highest.
func _rel_middle_rows(rows: Array, level: String, bank: Dictionary) -> Array[int]:
    var low: int = 1000000
    var high: int = -1000000
    for puzzle in bank[level]:
        low = mini(low, int(puzzle["d"]))
        high = maxi(high, int(puzzle["d"]))
    var found: Array[int] = []
    for i in range(rows.size()):
        if rows[i]["level"] != level:
            continue
        var d: int = int(bank[level][int(rows[i]["index"])]["d"])
        if d != low and d != high:
            found.append(i)
    return found


func _rel_hint_text(rows: Array, line_end: String = "\n") -> String:
    return _rel_render(REL_FAKE_HINT_COLUMNS, rows, line_end)


func _rel_difficulty_text(rows: Array, line_end: String = "\n") -> String:
    return _rel_render(REL_FAKE_DIFFICULTY_COLUMNS, rows, line_end)


## Asserts that exactly the expected checks failed.
func _rel_case(label: String, results: Array, expected: Array[String]) -> void:
    var actual: Array[String] = _rel_failed_names(results)
    var wanted: Array[String] = expected.duplicate()
    actual.sort()
    wanted.sort()
    check("Release self-test: %s" % label, actual == wanted, "failed checks %s, expected %s" % [str(actual), str(wanted)])


func test_release_checks() -> void:
    var bank: Dictionary = PuzzleBank.get_bank()
    var pipe_free: bool = true
    for level in bank:
        for puzzle in bank[level]:
            if "|" in str(puzzle["hint"]) or "|" in str(puzzle["hint_sw"]):
                pipe_free = false
    check("Release self-test: no BANK hint contains a table separator, so rows can be rendered", pipe_free)
    _rel_test_hint_cases(bank)
    _rel_test_difficulty_cases(bank)
    _rel_test_files(bank)
    _rel_test_real_records(bank)


func _rel_test_hint_cases(bank: Dictionary) -> void:
    var none: Array[String] = []
    var counts: Array[String] = [REL_HINT_CHECKS[0]]
    var texts: Array[String] = [REL_HINT_CHECKS[1]]
    var statuses: Array[String] = [REL_HINT_CHECKS[2]]
    var differs: Array[String] = [REL_HINT_CHECKS[3]]
    var assigned: Array[String] = [REL_HINT_CHECKS[4]]
    var rows: Array = _rel_fake_hint_rows(bank)
    check("Release self-test: fake hint record has 150 rows", rows.size() == REL_HINT_ROWS, str(rows.size()))
    _rel_case("fake hint record, all passed, passes every check", _rel_check_hint_record(_rel_hint_text(rows), bank), none)
    _rel_case("fake hint record with CRLF line endings passes", _rel_check_hint_record(_rel_hint_text(rows, "\r\n"), bank), none)
    # Row count and coverage.
    rows = _rel_fake_hint_rows(bank)
    rows.pop_back()
    _rel_case("149 rows fails the row count", _rel_check_hint_record(_rel_hint_text(rows), bank), counts)
    rows = _rel_fake_hint_rows(bank)
    rows.append(rows[0].duplicate())
    _rel_case("151 rows fails the row count", _rel_check_hint_record(_rel_hint_text(rows), bank), counts)
    rows = _rel_fake_hint_rows(bank)
    rows[REL_HINT_ROWS - 1] = rows[0].duplicate()
    _rel_case("150 rows with one puzzle twice and one missing fails the row count", _rel_check_hint_record(_rel_hint_text(rows), bank), counts)
    rows = _rel_fake_hint_rows(bank)
    var broken: String = _rel_hint_text(rows).replace("| fake | en | hint |", "| fake | extra | en | hint |")
    _rel_case("a row with an extra cell fails the row count", _rel_check_hint_record(broken, bank), counts)
    # hint_text against BANK.
    rows = _rel_fake_hint_rows(bank)
    rows[0]["hint_text"] = str(rows[0]["hint_text"]) + " Extra."
    _rel_case("English hint_text differing from BANK fails", _rel_check_hint_record(_rel_hint_text(rows), bank), texts)
    rows = _rel_fake_hint_rows(bank)
    rows[1]["hint_text"] = rows[0]["hint_text"]
    _rel_case("Kiswahili row holding the English text fails", _rel_check_hint_record(_rel_hint_text(rows), bank), texts)
    rows = _rel_fake_hint_rows(bank)
    rows[3]["hint_text"] = str(rows[3]["hint_text"]) + " Extra."
    _rel_case("Kiswahili hint_text differing from BANK fails", _rel_check_hint_record(_rel_hint_text(rows), bank), texts)
    # review_status.
    rows = _rel_fake_hint_rows(bank)
    rows[10]["review_status"] = "not_reviewed"
    _rel_case("one row not_reviewed fails", _rel_check_hint_record(_rel_hint_text(rows), bank), statuses)
    rows = _rel_fake_hint_rows(bank)
    rows[149]["review_status"] = "changes_requested"
    _rel_case("one row changes_requested fails", _rel_check_hint_record(_rel_hint_text(rows), bank), statuses)
    # English reviewer versus author.
    rows = _rel_fake_hint_rows(bank)
    rows[2]["reviewer"] = rows[2]["author"]
    _rel_case("English reviewer equal to author fails", _rel_check_hint_record(_rel_hint_text(rows), bank), differs)
    rows = _rel_fake_hint_rows(bank)
    rows[2]["reviewer"] = str(rows[2]["author"]).to_upper()
    _rel_case("English reviewer equal to author in other letter case fails", _rel_check_hint_record(_rel_hint_text(rows), bank), differs)
    rows = _rel_fake_hint_rows(bank)
    rows[3]["reviewer"] = rows[3]["author"]
    _rel_case("Kiswahili reviewer equal to author is outside this check", _rel_check_hint_record(_rel_hint_text(rows), bank), none)
    # Reviewer not assigned.
    rows = _rel_fake_hint_rows(bank)
    rows[4]["reviewer"] = REL_NOT_ASSIGNED
    _rel_case("English reviewer not assigned fails", _rel_check_hint_record(_rel_hint_text(rows), bank), assigned)
    rows = _rel_fake_hint_rows(bank)
    rows[5]["reviewer"] = REL_NOT_ASSIGNED
    _rel_case("Kiswahili reviewer not assigned fails", _rel_check_hint_record(_rel_hint_text(rows), bank), assigned)
    rows = _rel_fake_hint_rows(bank)
    rows[6]["reviewer"] = ""
    _rel_case("empty reviewer fails", _rel_check_hint_record(_rel_hint_text(rows), bank), assigned)
    # A record in the shape of the real blank one.
    rows = _rel_fake_hint_rows(bank)
    for row in rows:
        row["review_status"] = "not_reviewed"
        row["reviewer"] = REL_NOT_ASSIGNED
        row["review_date"] = ""
    var blank_failures: Array[String] = [REL_HINT_CHECKS[2], REL_HINT_CHECKS[4]]
    _rel_case("blank hint record (not_reviewed, not assigned) fails status and reviewer", _rel_check_hint_record(_rel_hint_text(rows), bank), blank_failures)
    # No table.
    _rel_case("empty text fails every check", _rel_check_hint_record("", bank), REL_HINT_CHECKS)
    _rel_case("text with only another table fails every check", _rel_check_hint_record("| rule id | pattern |\n|---|---|\n| add | x |\n", bank), REL_HINT_CHECKS)


func _rel_test_difficulty_cases(bank: Dictionary) -> void:
    var none: Array[String] = []
    var counts: Array[String] = [REL_DIFFICULTY_CHECKS[0]]
    var extremes: Array[String] = [REL_DIFFICULTY_CHECKS[1]]
    var statuses: Array[String] = [REL_DIFFICULTY_CHECKS[2]]
    var reviewers: Array[String] = [REL_DIFFICULTY_CHECKS[3]]
    var rows: Array = _rel_fake_sample_rows(bank)
    check("Release self-test: fake sample has 5 rows for each of the 5 levels", rows.size() == 25, str(rows.size()))
    _rel_case("fake difficulty record, all reviewed, passes every check", _rel_check_difficulty_record(_rel_difficulty_text(rows), bank), none)
    _rel_case("fake difficulty record with CRLF line endings passes", _rel_check_difficulty_record(_rel_difficulty_text(rows, "\r\n"), bank), none)
    # Rows per level.
    rows = _rel_fake_sample_rows(bank)
    var mutated_level: String = ""
    var middle: Array[int] = []
    for level in PuzzleBank.LEVELS:
        middle = _rel_middle_rows(rows, level, bank)
        if middle.size() >= 2:
            mutated_level = level
            break
    check("Release self-test: some fake sample level has two middle rows to mutate", middle.size() >= 2, str(middle))
    if middle.size() >= 2:
        rows.remove_at(middle[0])
        _rel_case("4 sample rows in the %s level fails the row count only" % mutated_level, _rel_check_difficulty_record(_rel_difficulty_text(rows), bank), counts)
        rows = _rel_fake_sample_rows(bank)
        rows[middle[0]] = rows[middle[1]].duplicate()
        _rel_case("the same puzzle sampled twice counts once and fails the row count", _rel_check_difficulty_record(_rel_difficulty_text(rows), bank), counts)
    rows = _rel_fake_sample_rows(bank)
    var kept: Array = []
    for row in rows:
        if row["level"] != "expert":
            kept.append(row)
    var both: Array[String] = [REL_DIFFICULTY_CHECKS[0], REL_DIFFICULTY_CHECKS[1]]
    _rel_case("a level with no sample rows fails the row count and the lowest and highest d", _rel_check_difficulty_record(_rel_difficulty_text(kept), bank), both)
    # Lowest and highest d.
    rows = _rel_fake_sample_rows(bank, "easy", "")
    check("Release self-test: the sample without the lowest easy d still has 5 easy rows", rows.size() == 25, str(rows.size()))
    _rel_case("sample missing the lowest d of a level fails", _rel_check_difficulty_record(_rel_difficulty_text(rows), bank), extremes)
    rows = _rel_fake_sample_rows(bank, "", "expert")
    check("Release self-test: the sample without the highest expert d still has 5 expert rows", rows.size() == 25, str(rows.size()))
    _rel_case("sample missing the highest d of a level fails", _rel_check_difficulty_record(_rel_difficulty_text(rows), bank), extremes)
    # review_status.
    rows = _rel_fake_sample_rows(bank)
    rows[7]["review_status"] = "not_reviewed"
    _rel_case("one sample row not_reviewed fails", _rel_check_difficulty_record(_rel_difficulty_text(rows), bank), statuses)
    # Reviewer versus author, and named reviewers.
    rows = _rel_fake_sample_rows(bank)
    rows[3]["reviewers"] = rows[3]["author"]
    _rel_case("the only reviewer equal to the author fails", _rel_check_difficulty_record(_rel_difficulty_text(rows), bank), reviewers)
    rows = _rel_fake_sample_rows(bank)
    rows[3]["reviewers"] = "Fake Reviewer One, %s" % str(rows[3]["author"]).to_upper()
    _rel_case("the author among several reviewers (other case, comma) fails", _rel_check_difficulty_record(_rel_difficulty_text(rows), bank), reviewers)
    rows = _rel_fake_sample_rows(bank)
    rows[4]["reviewers"] = REL_NOT_ASSIGNED
    _rel_case("a reviewed row whose reviewer is not assigned fails", _rel_check_difficulty_record(_rel_difficulty_text(rows), bank), reviewers)
    rows = _rel_fake_sample_rows(bank)
    rows[4]["reviewers"] = ""
    _rel_case("a reviewed row with no reviewer fails", _rel_check_difficulty_record(_rel_difficulty_text(rows), bank), reviewers)
    # A record in the shape of the real blank one.
    rows = _rel_fake_sample_rows(bank)
    for row in rows:
        row["review_status"] = "not_reviewed"
        row["reviewers"] = REL_NOT_ASSIGNED
        row["review_date"] = ""
    var blank_failures: Array[String] = [REL_DIFFICULTY_CHECKS[2], REL_DIFFICULTY_CHECKS[3]]
    _rel_case("blank difficulty record (not_reviewed, not assigned) fails status and reviewer", _rel_check_difficulty_record(_rel_difficulty_text(rows), bank), blank_failures)
    # No table.
    _rel_case("empty text fails every check", _rel_check_difficulty_record("", bank), REL_DIFFICULTY_CHECKS)
    var reviews_only: String = "| sample_id | reviewer | verdict |\n|---|---|---|\n| easy-01 | A | appropriate |\n"
    _rel_case("text with only a reviews table fails every check", _rel_check_difficulty_record(reviews_only, bank), REL_DIFFICULTY_CHECKS)


## Writes the fake records to the temp folder, reads them back through the same reader the release mode uses,
## and removes them. The real records are never written.
func _rel_test_files(bank: Dictionary) -> void:
    var none: Array[String] = []
    var hint_path: String = OS.get_temp_dir().path_join("%s_hint.md" % REL_FAKE_FILE_STEM)
    var difficulty_path: String = OS.get_temp_dir().path_join("%s_difficulty.md" % REL_FAKE_FILE_STEM)
    var wrote: bool = _rel_write(hint_path, _rel_hint_text(_rel_fake_hint_rows(bank), "\r\n"))
    wrote = _rel_write(difficulty_path, _rel_difficulty_text(_rel_fake_sample_rows(bank), "\r\n")) and wrote
    check("Release self-test: fake records written to the temp folder", wrote, OS.get_temp_dir())
    _rel_case("fake hint file read from disk passes", _rel_check_hint_record(_rel_read(hint_path), bank), none)
    _rel_case("fake difficulty file read from disk passes", _rel_check_difficulty_record(_rel_read(difficulty_path), bank), none)
    DirAccess.remove_absolute(hint_path)
    DirAccess.remove_absolute(difficulty_path)
    check("Release self-test: fake record files removed from the temp folder", not FileAccess.file_exists(hint_path) and not FileAccess.file_exists(difficulty_path))
    check("Release self-test: a missing file reads as empty text", _rel_read(hint_path).is_empty())
    _rel_case("a missing hint file fails every check", _rel_check_hint_record(_rel_read(hint_path), bank), REL_HINT_CHECKS)
    _rel_case("a missing difficulty file fails every check", _rel_check_difficulty_record(_rel_read(difficulty_path), bank), REL_DIFFICULTY_CHECKS)


func _rel_write(path: String, text: String) -> bool:
    var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
    if file == null:
        return false
    file.store_string(text)
    file.close()
    return true


## Reads the real records (read-only). The structure checks must pass on them. The review checks are not
## asserted here, because they are expected to pass only after the human reviews of task 15. The -- --release
## run is where the real review state is checked.
func _rel_test_real_records(bank: Dictionary) -> void:
    var hint_results: Array = _rel_check_hint_record(_rel_read(REL_HINT_PATH), bank)
    var hint_failed: Array[String] = _rel_failed_names(hint_results)
    check("Release self-test: real hint record has 150 rows, one per puzzle and language", not (REL_HINT_CHECKS[0] in hint_failed), str(hint_failed))
    check("Release self-test: real hint record hint_text matches BANK on every row", not (REL_HINT_CHECKS[1] in hint_failed), str(hint_failed))
    var difficulty_results: Array = _rel_check_difficulty_record(_rel_read(REL_DIFFICULTY_PATH), bank)
    var difficulty_failed: Array[String] = _rel_failed_names(difficulty_results)
    check("Release self-test: real difficulty record has 5 sample rows per level", not (REL_DIFFICULTY_CHECKS[0] in difficulty_failed), str(difficulty_failed))
    check("Release self-test: real difficulty record samples the lowest and highest d of each level", not (REL_DIFFICULTY_CHECKS[1] in difficulty_failed), str(difficulty_failed))


## ---------------------------------------------------------------------------
## Difficulty review integrity (task 6.16, requirements 2.23 to 2.27). Release mode: append `-- --release`.
## Extends the task 6.8 release checks without changing them. The Reviews table in docs/difficulty-review.md
## is the authoritative record of who reviewed what. The sample table's `reviewers` column is only a
## `;`-separated summary that is compared with it. `_rvw_validate` is a pure, read-only function of the record
## text, the tasks.md Notes text and the bank. It returns structured errors and never edits a record, the bank,
## a status or an approval. This proves a record is consistent. It cannot prove a person did the review, so the
## human gate in task 15 still applies. A normal run reports the release checks as skipped and runs the
## self-tests (test_review_integrity) on prepared fake records.
## ---------------------------------------------------------------------------
const RVW_TASKS_PATH: String = "res://.kiro/specs/number-challenge-difficulty-system/tasks.md"
const RVW_EXCEPTION_HEADING: String = "Reviewer-count exceptions (requirement 2.24)"
const RVW_MIN_REVIEWERS: int = 3
const RVW_EXCEPTION_COUNTS: Array[String] = ["1", "2"]
const RVW_NOT_RECORDED: String = "not recorded"
const RVW_STATUS_REVIEWED: String = "reviewed"
const RVW_STATUS_NOT_REVIEWED: String = "not_reviewed"
const RVW_STATUS_PREFIX: String = "STATUS_"
const RVW_SAMPLE_PER_LEVEL: int = 5
const RVW_SEED_BASE: int = 6900
const RVW_RANDOM_MAX_INDEX: int = 14
const RVW_MAX_DRAWS: int = 10000
const RVW_REASON_LOWEST: String = "lowest in level"
const RVW_REASON_HIGHEST: String = "highest in level"
const RVW_REASON_RULE: String = "rule coverage"
const RVW_REASON_RANDOM: String = "random"
# Rule ids in the order of the rule table (design.md, "Selection order", step 2).
const RVW_RULE_ORDER: Array[String] = [
    "add", "sub", "mul", "div", "square", "cube", "fibonacci", "growing_add", "mul_add", "alt_add",
]
const RVW_SAMPLE_COLUMNS: Array[String] = [
    "id", "level", "index", "puzzle_terms", "answer", "rule", "d", "sample_reason", "author", "reviewers", "review_status",
]
const RVW_SAMPLE_REQUIRED_CELLS: Array[String] = [
    "id", "level", "index", "puzzle_terms", "answer", "rule", "d", "sample_reason", "author", "review_status",
]
const RVW_REVIEW_COLUMNS: Array[String] = [
    "sample_id", "reviewer", "math_confidence", "solving_time_seconds", "wrong_attempts", "verdict",
    "order_comment", "comments", "review_date",
]
const RVW_EXCEPTION_COLUMNS: Array[String] = [
    "sample_id", "puzzle_terms", "approved_reviewer_count", "reason", "approval_reference",
]
# Error codes (design.md, "Error reporting"). Each value equals its code name.
const RVW_SAMPLE_ID_DUPLICATE: String = "SAMPLE_ID_DUPLICATE"
const RVW_SAMPLE_ID_MISMATCH: String = "SAMPLE_ID_MISMATCH"
const RVW_SAMPLE_NOT_IN_BANK: String = "SAMPLE_NOT_IN_BANK"
const RVW_REVIEW_UNKNOWN_SAMPLE: String = "REVIEW_UNKNOWN_SAMPLE"
const RVW_REVIEWER_BLANK: String = "REVIEWER_BLANK"
const RVW_REVIEWER_NOT_ASSIGNED: String = "REVIEWER_NOT_ASSIGNED"
const RVW_REVIEWER_NOT_RECORDED: String = "REVIEWER_NOT_RECORDED"
const RVW_REVIEWER_IS_AUTHOR: String = "REVIEWER_IS_AUTHOR"
const RVW_REVIEWER_DUPLICATE: String = "REVIEWER_DUPLICATE"
const RVW_SUMMARY_REVIEWER_WITHOUT_REVIEW: String = "SUMMARY_REVIEWER_WITHOUT_REVIEW"
const RVW_REVIEW_REVIEWER_NOT_IN_SUMMARY: String = "REVIEW_REVIEWER_NOT_IN_SUMMARY"
const RVW_REVIEWER_COUNT_SHORT: String = "REVIEWER_COUNT_SHORT"
const RVW_EXCEPTION_INCOMPLETE: String = "EXCEPTION_INCOMPLETE"
const RVW_EXCEPTION_AMBIGUOUS: String = "EXCEPTION_AMBIGUOUS"
const RVW_FIELD_MISSING: String = "FIELD_MISSING"
const RVW_FIELD_MALFORMED: String = "FIELD_MALFORMED"
const RVW_TERMS_STALE: String = "TERMS_STALE"
const RVW_RULE_STALE: String = "RULE_STALE"
const RVW_ANSWER_STALE: String = "ANSWER_STALE"
const RVW_D_STALE: String = "D_STALE"
const RVW_SAMPLE_SELECTION_MISMATCH: String = "SAMPLE_SELECTION_MISMATCH"
const RVW_AUTHOR_IDENTITY_INVALID: String = "AUTHOR_IDENTITY_INVALID"
const RVW_STATUS_REVIEWED_INVALID: String = "STATUS_REVIEWED_INVALID"
const RVW_STATUS_NOT_REVIEWED_COMPLETE: String = "STATUS_NOT_REVIEWED_COMPLETE"
# Named release checks. Each error code belongs to exactly one check (test_review_integrity asserts this).
const RVW_CHECKS := [
    {"name": "sample ids are unique, match level and index, and exist in BANK", "codes": [
        RVW_SAMPLE_ID_DUPLICATE, RVW_SAMPLE_ID_MISMATCH, RVW_SAMPLE_NOT_IN_BANK, RVW_REVIEW_UNKNOWN_SAMPLE,
    ]},
    {"name": "reviewer identities are valid, unique and not the author", "codes": [
        RVW_REVIEWER_BLANK, RVW_REVIEWER_NOT_ASSIGNED, RVW_REVIEWER_NOT_RECORDED, RVW_REVIEWER_IS_AUTHOR,
        RVW_REVIEWER_DUPLICATE,
    ]},
    {"name": "sample reviewers summary matches the Reviews table", "codes": [
        RVW_SUMMARY_REVIEWER_WITHOUT_REVIEW, RVW_REVIEW_REVIEWER_NOT_IN_SUMMARY,
    ]},
    {"name": "at least 3 independent reviewers or a complete approved exception", "codes": [
        RVW_REVIEWER_COUNT_SHORT, RVW_EXCEPTION_INCOMPLETE, RVW_EXCEPTION_AMBIGUOUS,
    ]},
    {"name": "no missing or malformed field", "codes": [RVW_FIELD_MISSING, RVW_FIELD_MALFORMED]},
    {"name": "puzzle_terms, rule, answer and d match BANK", "codes": [
        RVW_TERMS_STALE, RVW_RULE_STALE, RVW_ANSWER_STALE, RVW_D_STALE,
    ]},
    {"name": "sample equals the documented selection order", "codes": [RVW_SAMPLE_SELECTION_MISMATCH]},
    {"name": "review_status matches the Reviews rows", "codes": [
        RVW_STATUS_REVIEWED_INVALID, RVW_STATUS_NOT_REVIEWED_COMPLETE,
    ]},
    {"name": "sample author identity is recorded (task 6.17)", "codes": [RVW_AUTHOR_IDENTITY_INVALID]},
]


## Release-mode entry for the review integrity checks. A normal run does nothing here: the single skip line of
## _run_release_checks already reports that the release checks were not requested.
func _run_review_integrity_checks() -> void:
    if not release_mode:
        return
    print("Release mode: checking review integrity of %s against %s" % [REL_DIFFICULTY_PATH, RVW_TASKS_PATH])
    var notes_text: String = _rel_read(RVW_TASKS_PATH)
    if notes_text.is_empty():
        print("NOTE %s could not be read, so no reviewer-count exception can be approved." % RVW_TASKS_PATH)
    var errors: Array = _rvw_validate(_rel_read(REL_DIFFICULTY_PATH), notes_text, PuzzleBank.get_bank())
    _rel_report("review integrity", _rvw_group_results(errors))


## Groups validator errors into one {"name", "problems"} result for each entry of RVW_CHECKS.
func _rvw_group_results(errors: Array) -> Array:
    var results: Array = []
    for entry in RVW_CHECKS:
        var problems: Array = []
        for error in errors:
            if (entry["codes"] as Array).has(error["code"]):
                problems.append(_rvw_describe(error))
        results.append(_rel_result(entry["name"], problems))
    return results


func _rvw_describe(error: Dictionary) -> String:
    var who: String = str(error["sample_id"])
    if not (error["reviewer"] as String).is_empty():
        who += " (reviewer '%s')" % error["reviewer"]
    return "%s %s %s: %s" % [who, error["code"], error["field"], error["message"]]


func _rvw_normalize(reviewer_name: String) -> String:
    return reviewer_name.strip_edges().to_lower()


## Returns the error code for an invalid reviewer identity (already normalized), or "" for a valid one.
func _rvw_identity_code(normalized: String) -> String:
    if normalized.is_empty():
        return RVW_REVIEWER_BLANK
    if normalized == REL_NOT_ASSIGNED:
        return RVW_REVIEWER_NOT_ASSIGNED
    if normalized == RVW_NOT_RECORDED:
        return RVW_REVIEWER_NOT_RECORDED
    return ""


## An author identity is valid when, after trimming and ignoring case, it is not empty, `not recorded` or
## `not assigned` (task 6.17). Nothing else is a placeholder, so a name with spaces or punctuation is valid.
func _rvw_author_valid(author: String) -> bool:
    var normalized: String = _rvw_normalize(author)
    return not normalized.is_empty() and normalized != REL_NOT_ASSIGNED and normalized != RVW_NOT_RECORDED


## A sink collects errors in a list and counts, for each sample, the errors that are not status errors.
func _rvw_sink(counts: Dictionary) -> Dictionary:
    return {"list": [], "counts": counts}


func _rvw_push(sink: Dictionary, code: String, sample_id: String, reviewer: String, field: String, message: String) -> void:
    (sink["list"] as Array).append({
        "code": code, "sample_id": sample_id, "reviewer": reviewer, "field": field, "message": message,
    })
    if not code.begins_with(RVW_STATUS_PREFIX):
        var counts: Dictionary = sink["counts"]
        counts[sample_id] = int(counts.get(sample_id, 0)) + 1


## Validates the difficulty review record. Pure and read-only. Returns every error as
## {code, sample_id, reviewer, field, message}, or [] when there is none. The order is: sample table rows, the
## sample set against the derived selection, the exception table, the Reviews table rows, then status errors.
func _rvw_validate(record_text: String, notes_text: String, bank: Dictionary) -> Array:
    var counts: Dictionary = {}
    var sample_sink: Dictionary = _rvw_sink(counts)
    var exception_sink: Dictionary = _rvw_sink(counts)
    var review_sink: Dictionary = _rvw_sink(counts)
    var status_sink: Dictionary = _rvw_sink(counts)
    var sample_table: Dictionary = _rel_parse_table(record_text, RVW_SAMPLE_COLUMNS)
    if not sample_table["found"]:
        _rvw_push(sample_sink, RVW_FIELD_MISSING, "", "", "sample table", "sample table not found (needs columns %s)" % _rel_join(RVW_SAMPLE_COLUMNS, 100))
        return sample_sink["list"]
    var review_table: Dictionary = _rel_parse_table(record_text, RVW_REVIEW_COLUMNS)
    var rows: Array = sample_table["rows"]
    var by_id: Dictionary = {}
    var summaries: Dictionary = {}
    for row in rows:
        var sample_id: String = row["id"]
        if not sample_id.is_empty() and not by_id.has(sample_id):
            by_id[sample_id] = row
            summaries[sample_id] = _rvw_read_summary(sample_id, row["reviewers"], _rvw_sink({}))
    var reviews: Dictionary = _rvw_read_reviews(review_table, by_id, summaries, review_sink)
    var approved: Dictionary = _rvw_read_exceptions(notes_text, by_id, exception_sink)
    var derived: Dictionary = _rvw_derive_sample(bank)
    var context: Dictionary = {
        "bank": bank, "reviews": reviews, "approved": approved, "derived": derived, "by_id": by_id,
        "seen": {}, "reasons": _rvw_reason_map(derived),
    }
    for line_problem in sample_table["malformed"]:
        _rvw_push(sample_sink, RVW_FIELD_MALFORMED, "", "", "sample row", str(line_problem))
    for row in rows:
        _rvw_check_sample_row(row, context, sample_sink)
    _rvw_check_selection_set(context, sample_sink)
    _rvw_check_status(by_id, counts, status_sink)
    var errors: Array = []
    errors.append_array(sample_sink["list"])
    errors.append_array(exception_sink["list"])
    errors.append_array(review_sink["list"])
    errors.append_array(status_sink["list"])
    return errors


## Reads a `reviewers` summary, split on `;` only. Returns the valid names as {normalized: written}.
## An empty summary or exactly `not assigned` claims no reviewer. Blank, `not assigned` and `not recorded`
## parts, and a name written twice, are pushed as errors and are not valid summary reviewers.
func _rvw_read_summary(sample_id: String, summary: String, sink: Dictionary) -> Dictionary:
    var names: Dictionary = {}
    var whole: String = _rvw_normalize(summary)
    if whole.is_empty() or whole == REL_NOT_ASSIGNED:
        return names
    for part in summary.split(";", true):
        var written: String = part.strip_edges()
        var normalized: String = _rvw_normalize(part)
        var code: String = _rvw_identity_code(normalized)
        if not code.is_empty():
            _rvw_push(sink, code, sample_id, written, "reviewers", "the summary lists an invalid reviewer identity")
        elif names.has(normalized):
            _rvw_push(sink, RVW_REVIEWER_DUPLICATE, sample_id, written, "reviewers", "the summary lists this reviewer twice")
        else:
            names[normalized] = written
    return names


## Reads the Reviews table. Returns {"all": {sample_id: {name: true}}, "valid": {sample_id: {name: true}}}.
## "all" holds every valid identity that has a row. "valid" holds those that count: not the author and not a
## repeat. Errors go to the sink in table order.
func _rvw_read_reviews(table: Dictionary, by_id: Dictionary, summaries: Dictionary, sink: Dictionary) -> Dictionary:
    var all_names: Dictionary = {}
    var valid_names: Dictionary = {}
    if not table["found"]:
        _rvw_push(sink, RVW_FIELD_MISSING, "", "", "reviews table", "Reviews table not found (needs columns %s)" % _rel_join(RVW_REVIEW_COLUMNS, 100))
        return {"all": all_names, "valid": valid_names}
    for line_problem in table["malformed"]:
        _rvw_push(sink, RVW_FIELD_MALFORMED, "", "", "reviews row", str(line_problem))
    for row in table["rows"]:
        var sample_id: String = row["sample_id"]
        var written: String = row["reviewer"]
        if sample_id.is_empty():
            _rvw_push(sink, RVW_FIELD_MISSING, "", written, "sample_id", "a review row has no sample_id")
            continue
        if not by_id.has(sample_id):
            _rvw_push(sink, RVW_REVIEW_UNKNOWN_SAMPLE, sample_id, written, "sample_id", "the review row names no sample in the sample table")
            continue
        var normalized: String = _rvw_normalize(written)
        var code: String = _rvw_identity_code(normalized)
        if not code.is_empty():
            _rvw_push(sink, code, sample_id, written, "reviewer", "the reviewer identity is not valid and does not count")
            continue
        if not all_names.has(sample_id):
            all_names[sample_id] = {}
            valid_names[sample_id] = {}
        if (all_names[sample_id] as Dictionary).has(normalized):
            _rvw_push(sink, RVW_REVIEWER_DUPLICATE, sample_id, written, "reviewer", "a second review row for the same reviewer does not count")
            continue
        all_names[sample_id][normalized] = true
        if normalized == _rvw_normalize(by_id[sample_id]["author"]):
            _rvw_push(sink, RVW_REVIEWER_IS_AUTHOR, sample_id, written, "reviewer", "the reviewer is the author of this puzzle and does not count")
        else:
            valid_names[sample_id][normalized] = true
        if not (summaries[sample_id] as Dictionary).has(normalized):
            _rvw_push(sink, RVW_REVIEW_REVIEWER_NOT_IN_SUMMARY, sample_id, written, "reviewers", "the reviewer has a review row but is not in the sample's reviewers summary")
    return {"all": all_names, "valid": valid_names}


## Returns the part of the Notes text under the exceptions heading, up to the next heading. When the heading
## is absent the whole text is returned.
func _rvw_notes_section(notes_text: String) -> String:
    var lines: PackedStringArray = notes_text.replace("\r\n", "\n").replace("\r", "\n").split("\n")
    var start: int = -1
    for i in range(lines.size()):
        if lines[i].strip_edges().begins_with("#") and RVW_EXCEPTION_HEADING in lines[i]:
            start = i
            break
    if start < 0:
        return notes_text
    var kept: PackedStringArray = PackedStringArray()
    for i in range(start + 1, lines.size()):
        if lines[i].strip_edges().begins_with("#"):
            break
        kept.append(lines[i])
    return "\n".join(kept)


## Reads the reviewer-count exception table. Returns {sample_id: approved count} for complete, unambiguous rows
## only. Partial rows are EXCEPTION_INCOMPLETE. Unknown samples, different puzzle terms, a count outside 1 to 2
## and repeated sample ids are EXCEPTION_AMBIGUOUS. Nothing is ever approved by default.
func _rvw_read_exceptions(notes_text: String, by_id: Dictionary, sink: Dictionary) -> Dictionary:
    var approved: Dictionary = {}
    var table: Dictionary = _rel_parse_table(_rvw_notes_section(notes_text), RVW_EXCEPTION_COLUMNS)
    if not table["found"]:
        return approved
    for line_problem in table["malformed"]:
        _rvw_push(sink, RVW_EXCEPTION_INCOMPLETE, "", "", "exception row", "partial exception row: %s" % str(line_problem))
    var occurrences: Dictionary = {}
    for row in table["rows"]:
        occurrences[row["sample_id"]] = int(occurrences.get(row["sample_id"], 0)) + 1
    for row in table["rows"]:
        var sample_id: String = row["sample_id"]
        var blank: PackedStringArray = PackedStringArray()
        for column in RVW_EXCEPTION_COLUMNS:
            if (row[column] as String).is_empty():
                blank.append(column)
        var complete: bool = true
        if not blank.is_empty():
            complete = false
            _rvw_push(sink, RVW_EXCEPTION_INCOMPLETE, sample_id, "", ", ".join(blank), "the exception row has a blank cell, so it is not an approval")
        elif _rvw_normalize(row["approval_reference"]) == REL_NOT_ASSIGNED:
            complete = false
            _rvw_push(sink, RVW_EXCEPTION_INCOMPLETE, sample_id, "", "approval_reference", "the approval reference is 'not assigned', so it is not an approval")
        if not sample_id.is_empty():
            if not by_id.has(sample_id):
                complete = false
                _rvw_push(sink, RVW_EXCEPTION_AMBIGUOUS, sample_id, "", "sample_id", "the exception names no sample in the sample table")
            elif not (row["puzzle_terms"] as String).is_empty() and _rvw_normalize(row["puzzle_terms"]) != _rvw_normalize(by_id[sample_id]["puzzle_terms"]):
                complete = false
                _rvw_push(sink, RVW_EXCEPTION_AMBIGUOUS, sample_id, "", "puzzle_terms", "the exception names different puzzle terms than the sample")
            if int(occurrences[sample_id]) > 1:
                complete = false
                _rvw_push(sink, RVW_EXCEPTION_AMBIGUOUS, sample_id, "", "sample_id", "the sample has more than one exception row")
        var count_text: String = row["approved_reviewer_count"]
        if not count_text.is_empty() and not RVW_EXCEPTION_COUNTS.has(count_text):
            complete = false
            _rvw_push(sink, RVW_EXCEPTION_AMBIGUOUS, sample_id, "", "approved_reviewer_count", "the approved reviewer count must be 1 or 2, not '%s'" % count_text)
        if complete:
            approved[sample_id] = count_text.to_int()
    return approved


## Parses `[a, b, c]` strictly: brackets, base-10 integers separated by ", ", no empty item.
## Returns {"ok": bool, "values": Array}.
func _rvw_parse_terms(text: String) -> Dictionary:
    var values: Array = []
    if text.length() < 3 or not text.begins_with("[") or not text.ends_with("]"):
        return {"ok": false, "values": values}
    for part in text.substr(1, text.length() - 2).split(", ", true):
        if part != part.strip_edges() or not part.is_valid_int():
            return {"ok": false, "values": []}
        values.append(part.to_int())
    return {"ok": true, "values": values}


## Parses `<rule id> key=integer ...` strictly (single spaces, no repeated key).
## Returns {"ok": bool, "id": String, "params": Dictionary}.
func _rvw_parse_rule(text: String) -> Dictionary:
    var failed: Dictionary = {"ok": false, "id": "", "params": {}}
    var tokens: PackedStringArray = text.split(" ", true)
    if text.is_empty() or tokens[0].is_empty() or "=" in tokens[0]:
        return failed
    var params: Dictionary = {}
    for i in range(1, tokens.size()):
        var pair: PackedStringArray = tokens[i].split("=", true)
        if pair.size() != 2 or pair[0].is_empty() or not pair[1].is_valid_int() or params.has(pair[0]):
            return failed
        params[pair[0]] = pair[1].to_int()
    return {"ok": true, "id": tokens[0], "params": params}


func _rvw_same_ints(first: Array, second: Array) -> bool:
    if first.size() != second.size():
        return false
    for i in range(first.size()):
        if int(first[i]) != int(second[i]):
            return false
    return true


func _rvw_same_rule(parsed: Dictionary, rule: Dictionary) -> bool:
    if parsed["id"] != str(rule.get("id", "")):
        return false
    var params: Dictionary = parsed["params"]
    var expected_keys: int = 0
    for key in rule:
        if key == "id":
            continue
        expected_keys += 1
        if not params.has(key) or int(params[key]) != int(rule[key]):
            return false
    return params.size() == expected_keys


## Checks one sample table row: fields, BANK comparison, selection reason, summary, count. Errors go to the sink.
func _rvw_check_sample_row(row: Dictionary, context: Dictionary, sink: Dictionary) -> void:
    var sample_id: String = row["id"]
    for column in RVW_SAMPLE_REQUIRED_CELLS:
        if (row[column] as String).is_empty():
            _rvw_push(sink, RVW_FIELD_MISSING, sample_id, "", column, "the %s cell is blank" % column)
    var seen: Dictionary = context["seen"]
    if not sample_id.is_empty() and seen.has(sample_id):
        _rvw_push(sink, RVW_SAMPLE_ID_DUPLICATE, sample_id, "", "id", "the sample id appears in more than one row")
        return
    seen[sample_id] = true
    # A blank author is already FIELD_MISSING above. Only a non-blank placeholder is AUTHOR_IDENTITY_INVALID.
    if not _rvw_normalize(row["author"]).is_empty() and not _rvw_author_valid(row["author"]):
        _rvw_push(sink, RVW_AUTHOR_IDENTITY_INVALID, sample_id, "", "author", "the author '%s' is a placeholder, so no reviewer can be shown to be independent" % row["author"].strip_edges())
    var puzzle: Dictionary = _rvw_resolve(row, context["bank"], sink)
    _rvw_check_puzzle_fields(row, puzzle, sink)
    var reasons: Dictionary = context["reasons"]
    if (context["derived"] as Dictionary)["ok"] and not sample_id.is_empty():
        if not reasons.has(sample_id):
            _rvw_push(sink, RVW_SAMPLE_SELECTION_MISMATCH, sample_id, "", "id", "this puzzle is not in the sample the documented selection order gives")
        elif not (row["sample_reason"] as String).is_empty() and reasons[sample_id] != row["sample_reason"]:
            _rvw_push(sink, RVW_SAMPLE_SELECTION_MISMATCH, sample_id, "", "sample_reason", "sample_reason is '%s', the selection order gives '%s'" % [row["sample_reason"], reasons[sample_id]])
    var status: String = row["review_status"]
    if not status.is_empty() and status != RVW_STATUS_REVIEWED and status != RVW_STATUS_NOT_REVIEWED:
        _rvw_push(sink, RVW_FIELD_MALFORMED, sample_id, "", "review_status", "review_status is '%s', expected reviewed or not_reviewed" % status)
    _rvw_check_reviewers(row, context, sink)


## Resolves a row to its BANK puzzle by level and index. Returns {} when it cannot be resolved.
func _rvw_resolve(row: Dictionary, bank: Dictionary, sink: Dictionary) -> Dictionary:
    var sample_id: String = row["id"]
    var level: String = row["level"]
    var index_text: String = row["index"]
    if level.is_empty() or index_text.is_empty():
        return {}
    if not index_text.is_valid_int():
        _rvw_push(sink, RVW_FIELD_MALFORMED, sample_id, "", "index", "index '%s' is not a base-10 integer" % index_text)
        return {}
    var puzzles: Array = bank.get(level, [])
    var index: int = index_text.to_int()
    if index < 0 or index >= puzzles.size():
        _rvw_push(sink, RVW_SAMPLE_NOT_IN_BANK, sample_id, "", "level", "BANK has no puzzle %s at index %d" % [level, index])
        return {}
    if not sample_id.is_empty() and sample_id != "%s-%02d" % [level, index]:
        _rvw_push(sink, RVW_SAMPLE_ID_MISMATCH, sample_id, "", "id", "the id should be %s-%02d for this level and index" % [level, index])
    return puzzles[index]


## Compares puzzle_terms, rule, answer and d with the resolved puzzle (when there is one) with strict parsers.
func _rvw_check_puzzle_fields(row: Dictionary, puzzle: Dictionary, sink: Dictionary) -> void:
    var sample_id: String = row["id"]
    var resolved: bool = not puzzle.is_empty()
    var terms_text: String = row["puzzle_terms"]
    if not terms_text.is_empty():
        var terms: Dictionary = _rvw_parse_terms(terms_text)
        if not terms["ok"]:
            _rvw_push(sink, RVW_FIELD_MALFORMED, sample_id, "", "puzzle_terms", "puzzle_terms '%s' is not [a, b, c] with base-10 integers" % terms_text)
        elif resolved and not _rvw_same_ints(terms["values"], puzzle["terms"]):
            _rvw_push(sink, RVW_TERMS_STALE, sample_id, "", "puzzle_terms", "puzzle_terms '%s' differs from BANK %s" % [terms_text, str(puzzle["terms"])])
    var rule_text: String = row["rule"]
    if not rule_text.is_empty():
        var rule: Dictionary = _rvw_parse_rule(rule_text)
        if not rule["ok"]:
            _rvw_push(sink, RVW_FIELD_MALFORMED, sample_id, "", "rule", "rule '%s' is not a rule id and key=integer pairs" % rule_text)
        elif resolved and not _rvw_same_rule(rule, puzzle["rule"]):
            _rvw_push(sink, RVW_RULE_STALE, sample_id, "", "rule", "rule '%s' differs from BANK %s" % [rule_text, str(puzzle["rule"])])
    _rvw_check_integer(row, "answer", puzzle, "a", RVW_ANSWER_STALE, sink)
    _rvw_check_integer(row, "d", puzzle, "d", RVW_D_STALE, sink)


func _rvw_check_integer(row: Dictionary, column: String, puzzle: Dictionary, key: String, stale_code: String, sink: Dictionary) -> void:
    var text: String = row[column]
    if text.is_empty():
        return
    if not text.is_valid_int():
        _rvw_push(sink, RVW_FIELD_MALFORMED, row["id"], "", column, "%s '%s' is not a base-10 integer" % [column, text])
    elif not puzzle.is_empty() and text.to_int() != int(puzzle[key]):
        _rvw_push(sink, stale_code, row["id"], "", column, "%s %s differs from BANK %d" % [column, text, int(puzzle[key])])


## Compares the summary with the Reviews table and checks the valid reviewer count against the requirement.
func _rvw_check_reviewers(row: Dictionary, context: Dictionary, sink: Dictionary) -> void:
    var sample_id: String = row["id"]
    var summary: Dictionary = _rvw_read_summary(sample_id, row["reviewers"], sink)
    var reviews: Dictionary = context["reviews"]
    var all_names: Dictionary = (reviews["all"] as Dictionary).get(sample_id, {})
    for normalized in summary:
        if not all_names.has(normalized):
            _rvw_push(sink, RVW_SUMMARY_REVIEWER_WITHOUT_REVIEW, sample_id, summary[normalized], "reviewers", "the summary lists a reviewer with no review row")
    # Independence cannot be shown against an unknown author, so no reviewer is verified then (task 6.17).
    var author_valid: bool = _rvw_author_valid(row["author"])
    var valid_count: int = ((reviews["valid"] as Dictionary).get(sample_id, {}) as Dictionary).size() if author_valid else 0
    var approved: Dictionary = context["approved"]
    var required: int = int(approved.get(sample_id, RVW_MIN_REVIEWERS))
    if valid_count < required:
        var source: String = "approved exception" if approved.has(sample_id) else "requirement"
        var reason: String = "" if author_valid else " (the author identity is not valid, so none is verified)"
        _rvw_push(sink, RVW_REVIEWER_COUNT_SHORT, sample_id, "", "reviewer", "%d valid independent reviewer(s)%s, the %s needs %d" % [valid_count, reason, source, required])


func _rvw_reason_map(derived: Dictionary) -> Dictionary:
    var reasons: Dictionary = {}
    for entry in derived["entries"]:
        reasons[entry["id"]] = entry["reason"]
    return reasons


## Reports the derived ids that the sample table lacks, or the reason the derivation failed.
func _rvw_check_selection_set(context: Dictionary, sink: Dictionary) -> void:
    var derived: Dictionary = context["derived"]
    if not derived["ok"]:
        _rvw_push(sink, RVW_SAMPLE_SELECTION_MISMATCH, "", "", "id", "the selection order cannot be derived from BANK: %s" % derived["reason"])
        return
    for entry in derived["entries"]:
        if not (context["by_id"] as Dictionary).has(entry["id"]):
            _rvw_push(sink, RVW_SAMPLE_SELECTION_MISMATCH, entry["id"], "", "id", "the sample table lacks this puzzle the documented selection order gives")


## A sample is supported when no other error is reported for it. review_status must then be reviewed, and
## not_reviewed otherwise. The status is only validated, never changed.
func _rvw_check_status(by_id: Dictionary, counts: Dictionary, sink: Dictionary) -> void:
    for sample_id in by_id:
        var status: String = by_id[sample_id]["review_status"]
        var other_errors: int = int(counts.get(sample_id, 0))
        if status == RVW_STATUS_REVIEWED and other_errors > 0:
            _rvw_push(sink, RVW_STATUS_REVIEWED_INVALID, sample_id, "", "review_status", "marked reviewed, but %d other error(s) are reported for this sample" % other_errors)
        elif status == RVW_STATUS_NOT_REVIEWED and other_errors == 0:
            _rvw_push(sink, RVW_STATUS_NOT_REVIEWED_COMPLETE, sample_id, "", "review_status", "marked not_reviewed, but its Reviews rows meet every rule")


## Re-derives the expected sample from the bank alone, with the three steps of design.md "Selection order"
## and no other algorithm. Returns {"ok": bool, "reason": String, "entries": [{id, level, index, reason}]}.
## Reads only d, the rule id and the level arrays of the bank, and never uses the sample document.
func _rvw_derive_sample(bank: Dictionary) -> Dictionary:
    var entries: Array = []
    var taken: Dictionary = {}
    var counts: Dictionary = {}
    for level in PuzzleBank.LEVELS:
        taken[level] = {}
        counts[level] = 0
        var size: int = (bank.get(level, []) as Array).size()
        if size <= RVW_RANDOM_MAX_INDEX:
            return {"ok": false, "reason": "level %s has %d puzzles, needs more than %d" % [level, size, RVW_RANDOM_MAX_INDEX], "entries": []}
    for level in PuzzleBank.LEVELS:
        var puzzles: Array = bank[level]
        var low: int = 0
        var high: int = 0
        for i in range(puzzles.size()):
            if int(puzzles[i]["d"]) < int(puzzles[low]["d"]):
                low = i
            if int(puzzles[i]["d"]) > int(puzzles[high]["d"]):
                high = i
        _rvw_take(entries, taken, counts, level, low, RVW_REASON_LOWEST)
        _rvw_take(entries, taken, counts, level, high, RVW_REASON_HIGHEST)
    for rule_id in RVW_RULE_ORDER:
        if _rvw_rule_sampled(bank, taken, rule_id):
            continue
        var best_level: String = ""
        for level in PuzzleBank.LEVELS:
            if int(counts[level]) >= RVW_SAMPLE_PER_LEVEL or _rvw_first_unsampled(bank[level], taken[level], rule_id) < 0:
                continue
            if best_level.is_empty() or int(counts[level]) < int(counts[best_level]):
                best_level = level
        if best_level.is_empty():
            return {"ok": false, "reason": "rule coverage found no level with fewer than %d sampled rows and an unsampled puzzle with rule id '%s'" % [RVW_SAMPLE_PER_LEVEL, rule_id], "entries": []}
        _rvw_take(entries, taken, counts, best_level, _rvw_first_unsampled(bank[best_level], taken[best_level], rule_id), RVW_REASON_RULE)
    var position: int = 0
    for level in PuzzleBank.LEVELS:
        var generator: RandomNumberGenerator = RandomNumberGenerator.new()
        generator.seed = RVW_SEED_BASE + position
        var draws: int = 0
        while int(counts[level]) < RVW_SAMPLE_PER_LEVEL and draws < RVW_MAX_DRAWS:
            _rvw_take(entries, taken, counts, level, generator.randi_range(0, RVW_RANDOM_MAX_INDEX), RVW_REASON_RANDOM)
            draws += 1
        position += 1
    return {"ok": true, "reason": "", "entries": entries}


## Adds a puzzle to the derived sample unless it is already there.
func _rvw_take(entries: Array, taken: Dictionary, counts: Dictionary, level: String, index: int, reason: String) -> void:
    if (taken[level] as Dictionary).has(index):
        return
    taken[level][index] = true
    counts[level] = int(counts[level]) + 1
    entries.append({"id": "%s-%02d" % [level, index], "level": level, "index": index, "reason": reason})


func _rvw_rule_id(puzzle: Dictionary) -> String:
    return str((puzzle.get("rule", {}) as Dictionary).get("id", ""))


func _rvw_rule_sampled(bank: Dictionary, taken: Dictionary, rule_id: String) -> bool:
    for level in taken:
        for index in taken[level]:
            if _rvw_rule_id(bank[level][index]) == rule_id:
                return true
    return false


## Lowest index in a level's puzzles that has the rule id and is not yet sampled, or -1.
func _rvw_first_unsampled(puzzles: Array, taken_in_level: Dictionary, rule_id: String) -> int:
    for i in range(puzzles.size()):
        if not taken_in_level.has(i) and _rvw_rule_id(puzzles[i]) == rule_id:
            return i
    return -1


## --- Prepared fake records for the review integrity self-tests (never written over the real records) ---

const RVW_FAKE_REVIEWERS: Array[String] = [
    "Fake Reviewer One", "Fake Reviewer Two", "Fake Reviewer Three", "Fake Reviewer Four",
    "Fake Reviewer Five", "Fake Reviewer Six", "Fake Reviewer Seven",
]
const RVW_FAKE_DATE: String = "2026-01-01"
const RVW_FAKE_FILE_STEM: String = "afrimind_review_integrity_selftest"
const RVW_FAKE_APPROVAL: String = "Fake approval, not real"
const RVW_SWAP_LEVEL: String = "beginner"


func _rvw_rule_text(rule: Dictionary) -> String:
    var parts: PackedStringArray = PackedStringArray([str(rule["id"])])
    for key in rule:
        if key != "id":
            parts.append("%s=%d" % [key, int(rule[key])])
    return " ".join(parts)


func _rvw_fixture_sample(bank: Dictionary, entry: Dictionary, names: Array) -> Dictionary:
    var puzzle: Dictionary = bank[entry["level"]][int(entry["index"])]
    return {
        "id": entry["id"], "level": entry["level"], "index": str(entry["index"]),
        "puzzle_terms": str(puzzle["terms"]), "question_shown": str(puzzle["q"]), "answer": str(puzzle["a"]),
        "rule": _rvw_rule_text(puzzle["rule"]), "d": str(puzzle["d"]), "rubric_rating": str(puzzle["d"]),
        "sample_reason": entry["reason"], "author": REL_FAKE_AUTHOR, "alt_interpretations": "none",
        "reviewers": "; ".join(PackedStringArray(names)), "review_status": RVW_STATUS_REVIEWED,
    }


func _rvw_fixture_review(sample_id: String, reviewer_name: String) -> Dictionary:
    return {
        "sample_id": sample_id, "reviewer": reviewer_name, "math_confidence": "medium", "solving_time_seconds": "30",
        "wrong_attempts": "0", "verdict": "appropriate", "order_comment": "fine", "comments": "", "review_date": RVW_FAKE_DATE,
    }


## A complete fake record: the derived sample, each puzzle reviewed by `reviewer_count` fake reviewers who are
## not the author, every status `reviewed`, and no exception rows.
func _rvw_fixture(bank: Dictionary, reviewer_count: int = RVW_MIN_REVIEWERS) -> Dictionary:
    var names: Array = []
    for i in range(reviewer_count):
        names.append(RVW_FAKE_REVIEWERS[i])
    var samples: Array = []
    var reviews: Array = []
    for entry in _rvw_derive_sample(bank)["entries"]:
        samples.append(_rvw_fixture_sample(bank, entry, names))
        for reviewer_name in names:
            reviews.append(_rvw_fixture_review(entry["id"], reviewer_name))
    return {"samples": samples, "reviews": reviews, "exceptions": []}


func _rvw_sample_at(fx: Dictionary, sample_id: String) -> Dictionary:
    for row in fx["samples"]:
        if row["id"] == sample_id:
            return row
    return {}


func _rvw_sample_id(fx: Dictionary, position: int) -> String:
    return fx["samples"][position]["id"]


func _rvw_edit(fx: Dictionary, sample_id: String, column: String, value: String) -> void:
    var row: Dictionary = _rvw_sample_at(fx, sample_id)
    row[column] = value


func _rvw_add_review(fx: Dictionary, sample_id: String, reviewer_name: String) -> void:
    (fx["reviews"] as Array).append(_rvw_fixture_review(sample_id, reviewer_name))


## Replaces the review rows of one sample and sets its summary to the same names, in that order.
func _rvw_set_reviewers(fx: Dictionary, sample_id: String, names: Array) -> void:
    var kept: Array = []
    for review in fx["reviews"]:
        if review["sample_id"] != sample_id:
            kept.append(review)
    for reviewer_name in names:
        kept.append(_rvw_fixture_review(sample_id, str(reviewer_name)))
    fx["reviews"] = kept
    _rvw_edit(fx, sample_id, "reviewers", "; ".join(PackedStringArray(names)))


func _rvw_drop_sample(fx: Dictionary, sample_id: String) -> void:
    var samples: Array = []
    for row in fx["samples"]:
        if row["id"] != sample_id:
            samples.append(row)
    fx["samples"] = samples
    var reviews: Array = []
    for review in fx["reviews"]:
        if review["sample_id"] != sample_id:
            reviews.append(review)
    fx["reviews"] = reviews


## Points a sample row (and its review rows) at another BANK puzzle, so the sample set differs.
func _rvw_swap_sample(fx: Dictionary, bank: Dictionary, old_id: String, level: String, index: int) -> void:
    var puzzle: Dictionary = bank[level][index]
    var new_id: String = "%s-%02d" % [level, index]
    var row: Dictionary = _rvw_sample_at(fx, old_id)
    row["id"] = new_id
    row["level"] = level
    row["index"] = str(index)
    row["puzzle_terms"] = str(puzzle["terms"])
    row["answer"] = str(puzzle["a"])
    row["rule"] = _rvw_rule_text(puzzle["rule"])
    row["d"] = str(puzzle["d"])
    for review in fx["reviews"]:
        if review["sample_id"] == old_id:
            review["sample_id"] = new_id


func _rvw_exception_row(fx: Dictionary, sample_id: String, approved_count: String) -> Dictionary:
    return {
        "sample_id": sample_id, "puzzle_terms": (_rvw_sample_at(fx, sample_id) as Dictionary)["puzzle_terms"],
        "approved_reviewer_count": approved_count, "reason": "Fake reason, only two reviewers", "approval_reference": RVW_FAKE_APPROVAL,
    }


func _rvw_record_text(fx: Dictionary, line_end: String = "\n") -> String:
    return _rel_render(REL_FAKE_DIFFICULTY_COLUMNS, fx["samples"], line_end) + line_end + _rel_render(RVW_REVIEW_COLUMNS, fx["reviews"], line_end)


## Notes text: a decoy exception table with a complete approval row under another heading, then the real
## section (the table under the exceptions heading), then a later section.
func _rvw_notes_text(fx: Dictionary, line_end: String = "\n") -> String:
    var header: Dictionary = {}
    for column in RVW_EXCEPTION_COLUMNS:
        header[column] = column
    var decoy: Dictionary = _rvw_exception_row(fx, _rvw_sample_id(fx, 0), "2")
    var lines: Array[String] = [
        "# Notes", "", "### Some other section", "", _rel_row_line(RVW_EXCEPTION_COLUMNS, header),
        "|" + "---|".repeat(RVW_EXCEPTION_COLUMNS.size()), _rel_row_line(RVW_EXCEPTION_COLUMNS, decoy), "",
        "### " + RVW_EXCEPTION_HEADING, "", _rel_row_line(RVW_EXCEPTION_COLUMNS, header),
        "|" + "---|".repeat(RVW_EXCEPTION_COLUMNS.size()),
    ]
    for row in fx["exceptions"]:
        lines.append(_rel_row_line(RVW_EXCEPTION_COLUMNS, row))
    lines.append_array(["", "### Next section", "", "Closing prose.", ""])
    return line_end.join(PackedStringArray(lines))


func _rvw_codes(errors: Array) -> Array[String]:
    var codes: Array[String] = []
    for error in errors:
        codes.append(error["code"])
    return codes


func _rvw_describe_all(errors: Array) -> String:
    var parts: PackedStringArray = PackedStringArray()
    for error in errors:
        parts.append(_rvw_describe(error))
    return " | ".join(parts)


## Asserts that exactly the expected codes were reported (as a sorted list, so a repeated code counts).
func _rvw_assert_codes(label: String, errors: Array, expected: Array) -> void:
    var actual: Array[String] = _rvw_codes(errors)
    var wanted: Array[String] = []
    for code in expected:
        wanted.append(str(code))
    actual.sort()
    wanted.sort()
    check("Review integrity self-test: %s" % label, actual == wanted, "codes %s, expected %s: %s" % [str(actual), str(wanted), _rvw_describe_all(errors)])


func _rvw_expect(label: String, fx: Dictionary, bank: Dictionary, expected: Array) -> Array:
    var errors: Array = _rvw_validate(_rvw_record_text(fx), _rvw_notes_text(fx), bank)
    _rvw_assert_codes(label, errors, expected)
    return errors


## Asserts that an error with this code names the sample, the reviewer and the field.
func _rvw_assert_named(label: String, errors: Array, code: String, sample_id: String, reviewer_name: String, field: String) -> void:
    var found: bool = false
    for error in errors:
        if error["code"] == code and error["sample_id"] == sample_id and error["reviewer"] == reviewer_name and error["field"] == field:
            found = true
    check("Review integrity self-test: %s names the sample, reviewer and field" % label, found, _rvw_describe_all(errors))


func test_review_integrity() -> void:
    var bank: Dictionary = PuzzleBank.get_bank()
    var real_bank_before: String = var_to_str(PuzzleBank.BANK).sha256_text()
    _rvw_test_code_groups()
    _rvw_test_derivation(bank)
    _rvw_test_counts_and_identities(bank)
    _rvw_test_summary(bank)
    _rvw_test_exceptions(bank)
    _rvw_test_bank_comparison(bank)
    _rvw_test_fields_and_structure(bank)
    _rvw_test_status(bank)
    _rvw_test_author_identity(bank)
    _rvw_test_author_exceptions_and_status(bank)
    _rvw_test_author_read_only_and_order(bank)
    _rvw_test_real_authors(bank)
    _rvw_test_selection(bank)
    _rvw_test_order_and_read_only(bank)
    _rvw_test_files_and_real_records(bank)
    check("Review integrity self-test: the real BANK constant is unchanged by every case", var_to_str(PuzzleBank.BANK).sha256_text() == real_bank_before)


func _rvw_test_code_groups() -> void:
    var seen: Dictionary = {}
    var duplicated: Array[String] = []
    for entry in RVW_CHECKS:
        for code in entry["codes"]:
            if seen.has(code):
                duplicated.append(code)
            seen[code] = true
    check("Review integrity self-test: every error code belongs to exactly one named check (24 codes)", seen.size() == 24 and duplicated.is_empty(), "%d codes, repeated %s" % [seen.size(), str(duplicated)])
    var fx: Dictionary = _rvw_fixture(PuzzleBank.get_bank())
    _rvw_edit(fx, _rvw_sample_id(fx, 0), "review_status", RVW_STATUS_NOT_REVIEWED)
    var results: Array = _rvw_group_results(_rvw_validate(_rvw_record_text(fx), _rvw_notes_text(fx), PuzzleBank.get_bank()))
    var failed: Array[String] = _rel_failed_names(results)
    var wanted: Array[String] = []
    wanted.append(RVW_CHECKS[7]["name"])
    check("Review integrity self-test: one named check fails for one status error, one result per check", results.size() == RVW_CHECKS.size() and failed == wanted, str(failed))


func _rvw_test_derivation(bank: Dictionary) -> void:
    var first: Dictionary = _rvw_derive_sample(bank)
    var second: Dictionary = _rvw_derive_sample(bank.duplicate(true))
    check("Review integrity self-test: derivation succeeds with 25 distinct ids", first["ok"] and (first["entries"] as Array).size() == 25 and _rvw_reason_map(first).size() == 25)
    check("Review integrity self-test: seeded fill is deterministic (two derivations are identical)", var_to_str(first) == var_to_str(second))
    var per_level: Dictionary = {}
    for entry in first["entries"]:
        per_level[entry["level"]] = int(per_level.get(entry["level"], 0)) + 1
    var five_each: bool = true
    for level in PuzzleBank.LEVELS:
        five_each = five_each and int(per_level.get(level, 0)) == RVW_SAMPLE_PER_LEVEL
    check("Review integrity self-test: derivation gives 5 rows in every level", five_each, str(per_level))
    var before: String = var_to_str(bank).sha256_text()
    _rvw_derive_sample(bank)
    check("Review integrity self-test: derivation does not change the bank it reads", var_to_str(bank).sha256_text() == before)
    var broken: Dictionary = bank.duplicate(true)
    for level in PuzzleBank.LEVELS:
        for puzzle in broken[level]:
            if puzzle["rule"]["id"] == "cube":
                puzzle["rule"]["id"] = "square"
    var failure: Dictionary = _rvw_derive_sample(broken)
    check("Review integrity self-test: a rule id no level uses makes the derivation fail with a reason", not failure["ok"] and "cube" in str(failure["reason"]), str(failure["reason"]))
    var fx: Dictionary = _rvw_fixture(bank)
    var errors: Array = _rvw_validate(_rvw_record_text(fx), _rvw_notes_text(fx), broken)
    var reported: bool = false
    for error in errors:
        if error["code"] == RVW_SAMPLE_SELECTION_MISMATCH and error["sample_id"] == "" and "cube" in str(error["message"]):
            reported = true
    check("Review integrity self-test: a failed derivation is reported as SAMPLE_SELECTION_MISMATCH with its reason", reported, _rvw_describe_all(errors))


func _rvw_test_counts_and_identities(bank: Dictionary) -> void:
    var none: Array = []
    for count in [3, 4, 5, 7]:
        _rvw_expect("%d valid reviewers on every sample pass" % count, _rvw_fixture(bank, count), bank, none)
    var fx: Dictionary = _rvw_fixture(bank)
    var sample_id: String = _rvw_sample_id(fx, 0)
    var other_id: String = _rvw_sample_id(fx, 1)
    # Duplicate identities.
    _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
    _rvw_add_review(fx, sample_id, "FAKE REVIEWER ONE")
    var errors: Array = _rvw_expect("reviewer repeated with other capital letters is one duplicate", fx, bank, [RVW_REVIEWER_DUPLICATE])
    _rvw_assert_named("a repeated reviewer", errors, RVW_REVIEWER_DUPLICATE, sample_id, "FAKE REVIEWER ONE", "reviewer")
    fx = _rvw_fixture(bank)
    _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
    _rvw_add_review(fx, sample_id, RVW_FAKE_REVIEWERS[0])
    _rvw_expect("an exact duplicate review row is a duplicate", fx, bank, [RVW_REVIEWER_DUPLICATE])
    fx = _rvw_fixture(bank)
    _rvw_edit(fx, sample_id, "reviewers", "  fake reviewer two ;FAKE REVIEWER ONE;   fake reviewer three ")
    _rvw_expect("summary names in another order, case and spacing still match the Reviews table", fx, bank, none)
    fx = _rvw_fixture(bank)
    _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
    _rvw_add_review(fx, sample_id, "Fake  Reviewer One")
    _rvw_expect("internal whitespace is kept, so 'Fake  Reviewer One' is another identity missing from the summary", fx, bank, [RVW_REVIEW_REVIEWER_NOT_IN_SUMMARY])
    # Invalid identities as review rows (4 other valid reviewers keep the count at 3).
    var invalid_names: Array = ["   ", "not assigned", "Not Assigned", "not recorded"]
    var invalid_codes: Array = [RVW_REVIEWER_BLANK, RVW_REVIEWER_NOT_ASSIGNED, RVW_REVIEWER_NOT_ASSIGNED, RVW_REVIEWER_NOT_RECORDED]
    for i in range(invalid_names.size()):
        fx = _rvw_fixture(bank)
        _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
        _rvw_add_review(fx, sample_id, invalid_names[i])
        _rvw_expect("review row with reviewer '%s' reports only %s" % [invalid_names[i], invalid_codes[i]], fx, bank, [invalid_codes[i]])
    # Invalid identities only in the summary.
    var summaries: Array = [
        "Fake Reviewer One; Fake Reviewer Two; Fake Reviewer Three; not recorded",
        "Fake Reviewer One; Fake Reviewer Two; Fake Reviewer Three; not assigned",
        "Fake Reviewer One; Fake Reviewer Two; Fake Reviewer Three;",
        "Fake Reviewer One; Fake Reviewer Two; Fake Reviewer Three; Fake reviewer three",
    ]
    var summary_codes: Array = [RVW_REVIEWER_NOT_RECORDED, RVW_REVIEWER_NOT_ASSIGNED, RVW_REVIEWER_BLANK, RVW_REVIEWER_DUPLICATE]
    for i in range(summaries.size()):
        fx = _rvw_fixture(bank)
        _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
        _rvw_edit(fx, sample_id, "reviewers", summaries[i])
        _rvw_expect("summary '%s' reports only %s" % [summaries[i], summary_codes[i]], fx, bank, [summary_codes[i]])
    # Author as reviewer, read from the sample row.
    fx = _rvw_fixture(bank)
    _rvw_set_reviewers(fx, sample_id, [RVW_FAKE_REVIEWERS[0], RVW_FAKE_REVIEWERS[1], RVW_FAKE_REVIEWERS[2], "FAKE AUTHOR"])
    _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
    errors = _rvw_expect("author among 4 reviewers (other capital letters) reports only REVIEWER_IS_AUTHOR", fx, bank, [RVW_REVIEWER_IS_AUTHOR])
    _rvw_assert_named("the author as reviewer", errors, RVW_REVIEWER_IS_AUTHOR, sample_id, "FAKE AUTHOR", "reviewer")
    fx = _rvw_fixture(bank)
    _rvw_set_reviewers(fx, sample_id, [RVW_FAKE_REVIEWERS[0], RVW_FAKE_REVIEWERS[1], REL_FAKE_AUTHOR])
    _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
    _rvw_expect("the author does not count, so 2 other reviewers are short", fx, bank, [RVW_REVIEWER_IS_AUTHOR, RVW_REVIEWER_COUNT_SHORT])
    fx = _rvw_fixture(bank)
    _rvw_edit(fx, other_id, "author", "Other Author")
    _rvw_set_reviewers(fx, sample_id, [RVW_FAKE_REVIEWERS[0], RVW_FAKE_REVIEWERS[1], RVW_FAKE_REVIEWERS[2], "Other Author"])
    _rvw_expect("a reviewer with the same name as the author of another sample is accepted", fx, bank, none)
    _rvw_set_reviewers(fx, other_id, [RVW_FAKE_REVIEWERS[0], RVW_FAKE_REVIEWERS[1], RVW_FAKE_REVIEWERS[2], "other author"])
    _rvw_edit(fx, other_id, "review_status", RVW_STATUS_NOT_REVIEWED)
    errors = _rvw_expect("the author of that row is rejected as its reviewer", fx, bank, [RVW_REVIEWER_IS_AUTHOR])
    _rvw_assert_named("the author read from that row", errors, RVW_REVIEWER_IS_AUTHOR, other_id, "other author", "reviewer")


func _rvw_test_summary(bank: Dictionary) -> void:
    var fx: Dictionary = _rvw_fixture(bank)
    var sample_id: String = _rvw_sample_id(fx, 0)
    var errors: Array = []
    _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
    _rvw_edit(fx, sample_id, "reviewers", "Fake Reviewer One; Fake Reviewer Two")
    errors = _rvw_expect("a reviewer only in the Reviews table is not in the summary", fx, bank, [RVW_REVIEW_REVIEWER_NOT_IN_SUMMARY])
    _rvw_assert_named("a reviewer missing from the summary", errors, RVW_REVIEW_REVIEWER_NOT_IN_SUMMARY, sample_id, RVW_FAKE_REVIEWERS[2], "reviewers")
    _rvw_edit(fx, sample_id, "reviewers", "Fake Reviewer One; Fake Reviewer Two; Fake Reviewer Three; Ghost Reviewer")
    errors = _rvw_expect("a reviewer only in the summary has no review row", fx, bank, [RVW_SUMMARY_REVIEWER_WITHOUT_REVIEW])
    _rvw_assert_named("a summary reviewer without a review", errors, RVW_SUMMARY_REVIEWER_WITHOUT_REVIEW, sample_id, "Ghost Reviewer", "reviewers")
    _rvw_edit(fx, sample_id, "reviewers", "Fake Reviewer One, Fake Reviewer Two, Fake Reviewer Three")
    _rvw_expect("a comma-separated summary is one identity, so it is rejected", fx, bank, [RVW_SUMMARY_REVIEWER_WITHOUT_REVIEW, RVW_REVIEW_REVIEWER_NOT_IN_SUMMARY, RVW_REVIEW_REVIEWER_NOT_IN_SUMMARY, RVW_REVIEW_REVIEWER_NOT_IN_SUMMARY])
    for claim in ["not assigned", ""]:
        _rvw_edit(fx, sample_id, "reviewers", claim)
        _rvw_expect("summary '%s' with 3 review rows claims no reviewer, so the rows are not in the summary" % claim, fx, bank, [RVW_REVIEW_REVIEWER_NOT_IN_SUMMARY, RVW_REVIEW_REVIEWER_NOT_IN_SUMMARY, RVW_REVIEW_REVIEWER_NOT_IN_SUMMARY])
    _rvw_set_reviewers(fx, sample_id, [])
    _rvw_edit(fx, sample_id, "reviewers", "not assigned")
    _rvw_expect("no review rows and summary 'not assigned' is only a count shortfall (the blank record state)", fx, bank, [RVW_REVIEWER_COUNT_SHORT])
    _rvw_edit(fx, sample_id, "reviewers", "")
    _rvw_expect("no review rows and an empty summary is only a count shortfall", fx, bank, [RVW_REVIEWER_COUNT_SHORT])


func _rvw_test_exceptions(bank: Dictionary) -> void:
    var none: Array = []
    var fx: Dictionary = _rvw_fixture(bank)
    var sample_id: String = _rvw_sample_id(fx, 0)
    var other_id: String = _rvw_sample_id(fx, 1)
    var two: Array = [RVW_FAKE_REVIEWERS[0], RVW_FAKE_REVIEWERS[1]]
    _rvw_set_reviewers(fx, sample_id, two)
    _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
    var errors: Array = _rvw_expect("2 reviewers and no exception is an unapproved shortfall", fx, bank, [RVW_REVIEWER_COUNT_SHORT])
    _rvw_assert_named("a count shortfall", errors, RVW_REVIEWER_COUNT_SHORT, sample_id, "", "reviewer")
    # Complete exceptions lower the count for that sample only.
    _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_REVIEWED)
    fx["exceptions"] = [_rvw_exception_row(fx, sample_id, "2")]
    _rvw_expect("2 reviewers with a complete exception for 2 pass", fx, bank, none)
    _rvw_set_reviewers(fx, sample_id, [RVW_FAKE_REVIEWERS[0]])
    fx["exceptions"] = [_rvw_exception_row(fx, sample_id, "1")]
    _rvw_expect("1 reviewer with a complete exception for 1 passes", fx, bank, none)
    _rvw_set_reviewers(fx, sample_id, two)
    fx["exceptions"] = [_rvw_exception_row(fx, sample_id, "1")]
    _rvw_expect("2 reviewers with an exception for 1 pass (actual is at least approved)", fx, bank, none)
    _rvw_set_reviewers(fx, sample_id, [RVW_FAKE_REVIEWERS[0]])
    fx["exceptions"] = [_rvw_exception_row(fx, sample_id, "2")]
    _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
    _rvw_expect("an exception for 2 but only 1 valid reviewer is still short", fx, bank, [RVW_REVIEWER_COUNT_SHORT])
    _rvw_set_reviewers(fx, sample_id, [RVW_FAKE_REVIEWERS[0], REL_FAKE_AUTHOR])
    _rvw_expect("an exception for 2 does not count the author, so it is short", fx, bank, [RVW_REVIEWER_IS_AUTHOR, RVW_REVIEWER_COUNT_SHORT])
    _rvw_set_reviewers(fx, sample_id, two)
    fx["exceptions"] = [_rvw_exception_row(fx, other_id, "2")]
    _rvw_expect("an exception for another sample does not lower this sample's count", fx, bank, [RVW_REVIEWER_COUNT_SHORT])
    # Incomplete and ambiguous exceptions give no approval.
    for column in ["puzzle_terms", "approved_reviewer_count", "reason", "approval_reference"]:
        var row: Dictionary = _rvw_exception_row(fx, sample_id, "2")
        row[column] = ""
        fx["exceptions"] = [row]
        _rvw_expect("an exception with a blank %s is incomplete and gives no approval" % column, fx, bank, [RVW_EXCEPTION_INCOMPLETE, RVW_REVIEWER_COUNT_SHORT])
    var reference_row: Dictionary = _rvw_exception_row(fx, sample_id, "2")
    reference_row["approval_reference"] = "Not Assigned"
    fx["exceptions"] = [reference_row]
    _rvw_expect("an exception whose approval reference is 'not assigned' is incomplete", fx, bank, [RVW_EXCEPTION_INCOMPLETE, RVW_REVIEWER_COUNT_SHORT])
    var wrong_sample: Dictionary = _rvw_exception_row(fx, sample_id, "2")
    wrong_sample["sample_id"] = "beginner-99"
    fx["exceptions"] = [wrong_sample]
    _rvw_expect("an exception naming a sample that does not exist is ambiguous", fx, bank, [RVW_EXCEPTION_AMBIGUOUS, RVW_REVIEWER_COUNT_SHORT])
    var wrong_terms: Dictionary = _rvw_exception_row(fx, sample_id, "2")
    wrong_terms["puzzle_terms"] = (_rvw_sample_at(fx, other_id) as Dictionary)["puzzle_terms"]
    fx["exceptions"] = [wrong_terms]
    _rvw_expect("an exception naming different puzzle terms is ambiguous", fx, bank, [RVW_EXCEPTION_AMBIGUOUS, RVW_REVIEWER_COUNT_SHORT])
    for bad_count in ["0", "3", "two", "1.5"]:
        fx["exceptions"] = [_rvw_exception_row(fx, sample_id, bad_count)]
        _rvw_expect("an exception with approved count '%s' is ambiguous" % bad_count, fx, bank, [RVW_EXCEPTION_AMBIGUOUS, RVW_REVIEWER_COUNT_SHORT])
    fx["exceptions"] = [_rvw_exception_row(fx, sample_id, "2"), _rvw_exception_row(fx, sample_id, "2")]
    _rvw_expect("two exception rows for one sample are ambiguous and give no approval", fx, bank, [RVW_EXCEPTION_AMBIGUOUS, RVW_EXCEPTION_AMBIGUOUS, RVW_REVIEWER_COUNT_SHORT])
    fx["exceptions"] = []
    var partial_notes: String = _rvw_notes_text(fx).replace("|---|---|---|---|---|\n\n### Next section", "|---|---|---|---|---|\n| %s | partial row |\n\n### Next section" % sample_id)
    var partial: Array = _rvw_validate(_rvw_record_text(fx), partial_notes, bank)
    var partial_codes: Array[String] = _rvw_codes(partial)
    check("Review integrity self-test: an exception row with missing cells is EXCEPTION_INCOMPLETE and approves nothing", partial_codes.has(RVW_EXCEPTION_INCOMPLETE) and partial_codes.has(RVW_REVIEWER_COUNT_SHORT), _rvw_describe_all(partial))
    fx["exceptions"] = []
    _rvw_expect("a complete-looking approval under another heading is ignored (decoy table), so the shortfall stands", fx, bank, [RVW_REVIEWER_COUNT_SHORT])
    var no_notes: Array = _rvw_validate(_rvw_record_text(fx), "", bank)
    check("Review integrity self-test: empty Notes text approves nothing", _rvw_codes(no_notes) == [RVW_REVIEWER_COUNT_SHORT], _rvw_describe_all(no_notes))


func _rvw_test_bank_comparison(bank: Dictionary) -> void:
    var none: Array = []
    var fx: Dictionary = _rvw_fixture(bank)
    var sample_id: String = _rvw_sample_id(fx, 0)
    var alt_id: String = "expert-12"
    var real_before: String = var_to_str(PuzzleBank.BANK).sha256_text()
    _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
    # Stale values: the BANK copy changes and the record stays as it was.
    var changed: Dictionary = bank.duplicate(true)
    changed["beginner"][0]["terms"] = [2, 5, 6, 8]
    var errors: Array = _rvw_validate(_rvw_record_text(fx), _rvw_notes_text(fx), changed)
    _rvw_assert_codes("a term altered in a BANK copy is TERMS_STALE only", errors, [RVW_TERMS_STALE])
    _rvw_assert_named("a stale term", errors, RVW_TERMS_STALE, sample_id, "", "puzzle_terms")
    changed = bank.duplicate(true)
    changed["beginner"][0]["terms"] = [2, 4, 6]
    _rvw_assert_codes("a shorter terms array in a BANK copy is TERMS_STALE only", _rvw_validate(_rvw_record_text(fx), _rvw_notes_text(fx), changed), [RVW_TERMS_STALE])
    changed = bank.duplicate(true)
    changed["beginner"][0]["rule"]["n"] = 3
    errors = _rvw_validate(_rvw_record_text(fx), _rvw_notes_text(fx), changed)
    _rvw_assert_codes("a rule parameter changed in a BANK copy is RULE_STALE only", errors, [RVW_RULE_STALE])
    _rvw_assert_named("a stale rule", errors, RVW_RULE_STALE, sample_id, "", "rule")
    changed = bank.duplicate(true)
    changed["beginner"][0]["rule"]["id"] = "mul"
    _rvw_assert_codes("a rule id changed in a BANK copy is RULE_STALE only", _rvw_validate(_rvw_record_text(fx), _rvw_notes_text(fx), changed), [RVW_RULE_STALE])
    changed = bank.duplicate(true)
    changed["beginner"][0]["rule"]["extra"] = 1
    _rvw_assert_codes("a parameter added to the BANK rule (missing in the record) is RULE_STALE only", _rvw_validate(_rvw_record_text(fx), _rvw_notes_text(fx), changed), [RVW_RULE_STALE])
    changed = bank.duplicate(true)
    changed["beginner"][0]["a"] = 11
    errors = _rvw_validate(_rvw_record_text(fx), _rvw_notes_text(fx), changed)
    _rvw_assert_codes("an answer changed in a BANK copy is ANSWER_STALE only", errors, [RVW_ANSWER_STALE])
    _rvw_assert_named("a stale answer", errors, RVW_ANSWER_STALE, sample_id, "", "answer")
    var middle_id: String = "easy-14"
    changed = bank.duplicate(true)
    changed["easy"][14]["d"] = int(bank["easy"][14]["d"]) - 1
    var middle_fx: Dictionary = _rvw_fixture(bank)
    _rvw_edit(middle_fx, middle_id, "review_status", RVW_STATUS_NOT_REVIEWED)
    errors = _rvw_validate(_rvw_record_text(middle_fx), _rvw_notes_text(middle_fx), changed)
    _rvw_assert_codes("a d changed in a BANK copy (selection unaffected) is D_STALE only", errors, [RVW_D_STALE])
    _rvw_assert_named("a stale d", errors, RVW_D_STALE, middle_id, "", "d")
    # Record values that differ from the BANK.
    var cases: Array = [
        ["puzzle_terms", "[4, 2, 6, 8]", RVW_TERMS_STALE, "reordered terms"],
        ["puzzle_terms", "[2, 4, 6, 9]", RVW_TERMS_STALE, "one altered term"],
        ["puzzle_terms", "[2, 4, 6, 8, 10]", RVW_TERMS_STALE, "an extra term"],
        ["rule", "sub n=2", RVW_RULE_STALE, "another rule id"],
        ["rule", "add n=3", RVW_RULE_STALE, "another parameter value"],
        ["rule", "add", RVW_RULE_STALE, "a missing parameter"],
        ["rule", "add n=2 m=1", RVW_RULE_STALE, "an extra parameter"],
        ["answer", "11", RVW_ANSWER_STALE, "another answer"],
        ["d", "2", RVW_D_STALE, "another d"],
    ]
    for case_row in cases:
        fx = _rvw_fixture(bank)
        _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
        _rvw_edit(fx, sample_id, case_row[0], case_row[1])
        _rvw_expect("record with %s is %s only" % [case_row[3], case_row[2]], fx, bank, [case_row[2]])
    # alt_add pairs: order of the pairs is not significant, a swapped value is stale.
    var alt_rule: String = str(_rvw_sample_at(fx, alt_id)["rule"])
    var swapped: PackedStringArray = alt_rule.split(" ")
    var pair_swapped: String = "%s %s %s" % [swapped[0], swapped[2], swapped[1]]
    fx = _rvw_fixture(bank)
    _rvw_edit(fx, alt_id, "rule", pair_swapped)
    _rvw_expect("rule pairs in another order (%s) still match" % pair_swapped, fx, bank, none)
    fx = _rvw_fixture(bank)
    _rvw_edit(fx, alt_id, "review_status", RVW_STATUS_NOT_REVIEWED)
    _rvw_edit(fx, alt_id, "rule", "alt_add x=20 y=10")
    _rvw_expect("alt_add x and y exchanged is RULE_STALE", fx, bank, [RVW_RULE_STALE])
    check("Review integrity self-test: the real BANK constant is unchanged by the stale cases", var_to_str(PuzzleBank.BANK).sha256_text() == real_before)


func _rvw_test_fields_and_structure(bank: Dictionary) -> void:
    var none: Array = []
    var fx: Dictionary = _rvw_fixture(bank)
    var sample_id: String = _rvw_sample_id(fx, 0)
    var malformed: Array = [
        ["puzzle_terms", "2, 4, 6, 8"], ["puzzle_terms", "[2,4,6,8]"], ["puzzle_terms", "[2, , 6, 8]"],
        ["puzzle_terms", "[2, x, 6, 8]"], ["puzzle_terms", "[]"], ["rule", "add n=two"], ["rule", "add n=2 n=2"],
        ["rule", "add  n=2"], ["rule", "n=2"], ["answer", "ten"], ["answer", "10.0"], ["d", "1.5"], ["d", "one"],
        ["index", "zero"], ["review_status", "done"],
    ]
    for case_row in malformed:
        fx = _rvw_fixture(bank)
        _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
        _rvw_edit(fx, sample_id, case_row[0], case_row[1])
        _rvw_expect("%s '%s' is FIELD_MALFORMED only" % [case_row[0], case_row[1]], fx, bank, [RVW_FIELD_MALFORMED])
    var missing: Array = ["puzzle_terms", "rule", "answer", "d", "level", "index", "sample_reason", "author", "review_status"]
    for column in missing:
        fx = _rvw_fixture(bank)
        _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
        _rvw_edit(fx, sample_id, column, "")
        var errors: Array = _rvw_validate(_rvw_record_text(fx), _rvw_notes_text(fx), bank)
        var codes: Array[String] = _rvw_codes(errors)
        check("Review integrity self-test: a blank %s cell is reported as FIELD_MISSING" % column, codes.has(RVW_FIELD_MISSING), _rvw_describe_all(errors))
    fx = _rvw_fixture(bank)
    _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
    _rvw_edit(fx, sample_id, "puzzle_terms", "")
    _rvw_assert_codes("a blank puzzle_terms is FIELD_MISSING only", _rvw_validate(_rvw_record_text(fx), _rvw_notes_text(fx), bank), [RVW_FIELD_MISSING])
    # Resolution and ids.
    fx = _rvw_fixture(bank)
    _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
    _rvw_edit(fx, sample_id, "level", "gold")
    _rvw_expect("a level that is not in BANK is SAMPLE_NOT_IN_BANK only", fx, bank, [RVW_SAMPLE_NOT_IN_BANK])
    fx = _rvw_fixture(bank)
    _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
    _rvw_edit(fx, sample_id, "index", "99")
    _rvw_expect("an index outside the level is SAMPLE_NOT_IN_BANK only", fx, bank, [RVW_SAMPLE_NOT_IN_BANK])
    fx = _rvw_fixture(bank)
    var misnamed: String = "beginner-0"
    _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
    _rvw_edit(fx, sample_id, "id", misnamed)
    for review in fx["reviews"]:
        if review["sample_id"] == sample_id:
            review["sample_id"] = misnamed
    _rvw_expect("an id that is not <level>-<two-digit index> is SAMPLE_ID_MISMATCH (and leaves the selection set)", fx, bank, [RVW_SAMPLE_ID_MISMATCH, RVW_SAMPLE_SELECTION_MISMATCH, RVW_SAMPLE_SELECTION_MISMATCH])
    fx = _rvw_fixture(bank)
    _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
    (fx["samples"] as Array).append((_rvw_sample_at(fx, sample_id) as Dictionary).duplicate())
    var errors_dup: Array = _rvw_expect("a repeated sample id is SAMPLE_ID_DUPLICATE only", fx, bank, [RVW_SAMPLE_ID_DUPLICATE])
    _rvw_assert_named("a duplicate sample id", errors_dup, RVW_SAMPLE_ID_DUPLICATE, sample_id, "", "id")
    # Reviews table structure.
    fx = _rvw_fixture(bank)
    _rvw_add_review(fx, "beginner-99", "Fake Reviewer One")
    var errors_unknown: Array = _rvw_expect("a Reviews row for a nonexistent sample is REVIEW_UNKNOWN_SAMPLE only", fx, bank, [RVW_REVIEW_UNKNOWN_SAMPLE])
    _rvw_assert_named("an unknown sample", errors_unknown, RVW_REVIEW_UNKNOWN_SAMPLE, "beginner-99", "Fake Reviewer One", "sample_id")
    fx = _rvw_fixture(bank)
    _rvw_add_review(fx, "", "Fake Reviewer One")
    _rvw_expect("a Reviews row with no sample_id is FIELD_MISSING only", fx, bank, [RVW_FIELD_MISSING])
    # Malformed tables.
    fx = _rvw_fixture(bank)
    var last_id: String = _rvw_sample_id(fx, 24)
    var good_text: String = _rvw_record_text(fx)
    var marker: String = "| %s | %s |" % [last_id, (_rvw_sample_at(fx, last_id) as Dictionary)["level"]]
    check("Review integrity self-test: malformed-row fixture marker is present", marker in good_text, marker)
    var broken_text: String = good_text.replace(marker, "| extra | %s | %s |" % [last_id, (_rvw_sample_at(fx, last_id) as Dictionary)["level"]])
    var broken_errors: Array = _rvw_validate(broken_text, _rvw_notes_text(fx), bank)
    _rvw_assert_codes("a sample row with an extra cell is FIELD_MALFORMED and its sample and reviews are lost", broken_errors, [RVW_FIELD_MALFORMED, RVW_SAMPLE_SELECTION_MISMATCH, RVW_REVIEW_UNKNOWN_SAMPLE, RVW_REVIEW_UNKNOWN_SAMPLE, RVW_REVIEW_UNKNOWN_SAMPLE])
    var review_row: String = "| %s | %s |" % [sample_id, RVW_FAKE_REVIEWERS[0]]
    var broken_review: String = good_text.replace(review_row, "| %s | extra | %s |" % [sample_id, RVW_FAKE_REVIEWERS[0]])
    check("Review integrity self-test: malformed-review fixture marker is present", review_row in good_text, review_row)
    var broken_review_errors: Array = _rvw_validate(broken_review, _rvw_notes_text(fx), bank)
    _rvw_assert_codes("a Reviews row with an extra cell is FIELD_MALFORMED and does not count", broken_review_errors, [RVW_FIELD_MALFORMED, RVW_SUMMARY_REVIEWER_WITHOUT_REVIEW, RVW_REVIEWER_COUNT_SHORT, RVW_STATUS_REVIEWED_INVALID])
    _rvw_assert_codes("empty text is FIELD_MISSING only", _rvw_validate("", "", bank), [RVW_FIELD_MISSING])
    _rvw_assert_codes("text with only another table is FIELD_MISSING only", _rvw_validate("| rule id | pattern |\n|---|---|\n| add | x |\n", "", bank), [RVW_FIELD_MISSING])
    var no_reviews_text: String = _rel_render(REL_FAKE_DIFFICULTY_COLUMNS, fx["samples"], "\n")
    var no_reviews: Array = _rvw_validate(no_reviews_text, "", bank)
    var no_reviews_codes: Array[String] = _rvw_codes(no_reviews)
    check("Review integrity self-test: a record without a Reviews table reports FIELD_MISSING", no_reviews_codes.has(RVW_FIELD_MISSING) and no_reviews_codes.has(RVW_REVIEWER_COUNT_SHORT), _rvw_describe_all(no_reviews))
    # A removed sample row (and its reviews) leaves the sample incomplete.
    fx = _rvw_fixture(bank)
    _rvw_drop_sample(fx, _rvw_sample_id(fx, 5))
    _rvw_expect("a missing sample row is SAMPLE_SELECTION_MISMATCH only", fx, bank, [RVW_SAMPLE_SELECTION_MISMATCH])
    fx = _rvw_fixture(bank)
    _rvw_expect("an unchanged fixture still passes", fx, bank, none)


func _rvw_test_status(bank: Dictionary) -> void:
    var none: Array = []
    var fx: Dictionary = _rvw_fixture(bank)
    var sample_id: String = _rvw_sample_id(fx, 0)
    var two: Array = [RVW_FAKE_REVIEWERS[0], RVW_FAKE_REVIEWERS[1]]
    _rvw_expect("valid complete sample marked reviewed passes", fx, bank, none)
    _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
    var errors: Array = _rvw_expect("complete (3 valid reviewers) but marked not_reviewed", fx, bank, [RVW_STATUS_NOT_REVIEWED_COMPLETE])
    _rvw_assert_named("a complete sample marked not_reviewed", errors, RVW_STATUS_NOT_REVIEWED_COMPLETE, sample_id, "", "review_status")
    fx = _rvw_fixture(bank)
    _rvw_set_reviewers(fx, sample_id, [])
    _rvw_edit(fx, sample_id, "reviewers", "not assigned")
    _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
    _rvw_expect("valid incomplete sample marked not_reviewed has only the count shortfall", fx, bank, [RVW_REVIEWER_COUNT_SHORT])
    fx = _rvw_fixture(bank)
    _rvw_set_reviewers(fx, sample_id, two)
    errors = _rvw_expect("2 reviewers, no exception, marked reviewed", fx, bank, [RVW_REVIEWER_COUNT_SHORT, RVW_STATUS_REVIEWED_INVALID])
    _rvw_assert_named("a reviewed sample that is not supported", errors, RVW_STATUS_REVIEWED_INVALID, sample_id, "", "review_status")
    fx = _rvw_fixture(bank)
    _rvw_add_review(fx, sample_id, "not assigned")
    _rvw_expect("an invalid identity on a reviewed sample", fx, bank, [RVW_REVIEWER_NOT_ASSIGNED, RVW_STATUS_REVIEWED_INVALID])
    fx = _rvw_fixture(bank)
    _rvw_add_review(fx, sample_id, RVW_FAKE_REVIEWERS[0])
    _rvw_expect("a duplicate on a reviewed sample", fx, bank, [RVW_REVIEWER_DUPLICATE, RVW_STATUS_REVIEWED_INVALID])
    fx = _rvw_fixture(bank)
    _rvw_edit(fx, sample_id, "reviewers", "Fake Reviewer One; Fake Reviewer Two")
    _rvw_expect("a summary mismatch on a reviewed sample", fx, bank, [RVW_REVIEW_REVIEWER_NOT_IN_SUMMARY, RVW_STATUS_REVIEWED_INVALID])
    fx = _rvw_fixture(bank)
    _rvw_edit(fx, sample_id, "d", "9")
    _rvw_expect("stale puzzle data on a reviewed sample", fx, bank, [RVW_D_STALE, RVW_STATUS_REVIEWED_INVALID])
    fx = _rvw_fixture(bank)
    _rvw_add_review(fx, sample_id, REL_FAKE_AUTHOR)
    _rvw_expect("the author as reviewer on a reviewed sample (also not in the summary)", fx, bank, [RVW_REVIEWER_IS_AUTHOR, RVW_REVIEW_REVIEWER_NOT_IN_SUMMARY, RVW_STATUS_REVIEWED_INVALID])
    fx = _rvw_fixture(bank)
    _rvw_set_reviewers(fx, sample_id, two)
    fx["exceptions"] = [_rvw_exception_row(fx, sample_id, "2")]
    _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
    _rvw_expect("2 reviewers with a complete exception but marked not_reviewed", fx, bank, [RVW_STATUS_NOT_REVIEWED_COMPLETE])


## Message of the REVIEWER_COUNT_SHORT error for a sample, or "" when there is none.
func _rvw_count_message(errors: Array, sample_id: String) -> String:
    for error in errors:
        if error["code"] == RVW_REVIEWER_COUNT_SHORT and error["sample_id"] == sample_id:
            return error["message"]
    return ""


## Asserts the verified independent-reviewer count in the one shortfall error of a sample, and the requirement.
func _rvw_assert_verified(label: String, errors: Array, sample_id: String, verified: int, required: int, source: String) -> void:
    var wanted: String = "%d valid independent reviewer(s)" % verified
    var message: String = _rvw_count_message(errors, sample_id)
    var ends: String = "the %s needs %d" % [source, required]
    check("Review integrity self-test: %s (verified count %d, %s)" % [label, verified, ends], message.begins_with(wanted) and message.ends_with(ends), message)


## Asserts that no error of any STATUS_ code is reported.
func _rvw_assert_no_status(label: String, errors: Array) -> void:
    var status_codes: Array[String] = []
    for code in _rvw_codes(errors):
        if code.begins_with(RVW_STATUS_PREFIX):
            status_codes.append(code)
    check("Review integrity self-test: %s reports no status error" % label, status_codes.is_empty(), str(status_codes))


## Task 6.17: author identity (requirements 2.28 to 2.30). Blank author, placeholders, matching rules, counting.
func _rvw_test_author_identity(bank: Dictionary) -> void:
    var none: Array = []
    var fx: Dictionary = _rvw_fixture(bank)
    var sample_id: String = _rvw_sample_id(fx, 0)
    # (1) A blank author is FIELD_MISSING for that cell only, with no second error for the same cell.
    for blank_author in ["", "   "]:
        fx = _rvw_fixture(bank)
        _rvw_edit(fx, sample_id, "author", blank_author)
        _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
        var errors: Array = _rvw_expect("blank author '%s' is FIELD_MISSING for that cell and a count shortfall, not AUTHOR_IDENTITY_INVALID" % blank_author, fx, bank, [RVW_FIELD_MISSING, RVW_REVIEWER_COUNT_SHORT])
        _rvw_assert_named("a blank author cell", errors, RVW_FIELD_MISSING, sample_id, "", "author")
        _rvw_assert_verified("a blank author verifies no reviewer", errors, sample_id, 0, RVW_MIN_REVIEWERS, "requirement")
        _rvw_assert_no_status("blank author on a not_reviewed sample", errors)
    # (2) to (5) Placeholders in any letter case and with surrounding whitespace, with three otherwise valid rows (7).
    var placeholders: Array = [
        "not recorded", "not assigned", "NOT RECORDED", "Not Assigned", "nOt ReCoRdEd", "  not recorded", "not assigned   ",
        "   Not Recorded   ",
    ]
    for placeholder in placeholders:
        fx = _rvw_fixture(bank)
        _rvw_edit(fx, sample_id, "author", placeholder)
        _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
        var errors: Array = _rvw_expect("author '%s' with 3 otherwise valid rows is AUTHOR_IDENTITY_INVALID and one count shortfall" % placeholder, fx, bank, [RVW_AUTHOR_IDENTITY_INVALID, RVW_REVIEWER_COUNT_SHORT])
        _rvw_assert_named("author '%s'" % placeholder, errors, RVW_AUTHOR_IDENTITY_INVALID, sample_id, "", "author")
        _rvw_assert_verified("author '%s' with 3 valid rows verifies none" % placeholder, errors, sample_id, 0, RVW_MIN_REVIEWERS, "requirement")
        _rvw_assert_no_status("author '%s' on a not_reviewed sample (12)" % placeholder, errors)
        check("Review integrity self-test: the author error for '%s' names the sample in its message path" % placeholder, _rvw_describe_all(errors).begins_with(sample_id), _rvw_describe_all(errors))
    # (5) The record table parser already trims cells, so the validator's own trimming is tested directly.
    var spaced_invalid: Array = ["  not recorded  ", "\tNot Assigned\n", " NOT RECORDED", "not assigned ", "", "   ", "\t \n"]
    var spaced_ok: Array = [" Dr. A. B-Smith ", "\tFake Author\n", " not recorded yet ", "  x"]
    var trims: bool = true
    for author in spaced_invalid:
        trims = trims and not _rvw_author_valid(author)
    for author in spaced_ok:
        trims = trims and _rvw_author_valid(author)
    check("Review integrity self-test: _rvw_author_valid ignores case and surrounding whitespace and accepts every other value (4, 5)", trims)
    # Other samples with a valid author are unaffected by one invalid sample (13).
    fx = _rvw_fixture(bank)
    _rvw_edit(fx, sample_id, "author", "not recorded")
    _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
    var mixed: Array = _rvw_validate(_rvw_record_text(fx), _rvw_notes_text(fx), bank)
    var elsewhere: bool = true
    for error in mixed:
        elsewhere = elsewhere and error["sample_id"] == sample_id
    check("Review integrity self-test: one invalid author reports errors only for its own sample", elsewhere and mixed.size() == 2, _rvw_describe_all(mixed))
    # (6) and (13) Valid authors, including names with spaces and punctuation, pass with three valid reviewers.
    for author in ["Fake Author", "Dr. A. B-Smith", "Amina O'Neil (Nairobi)", "not recorded yet", "Not Assigned Person", "x"]:
        fx = _rvw_fixture(bank)
        _rvw_edit(fx, sample_id, "author", author)
        _rvw_expect("valid author '%s' with 3 valid reviewers passes the count and every check" % author, fx, bank, none)
    # (13) 4 and 5 reviewers for a valid author still pass.
    for count in [4, 5]:
        fx = _rvw_fixture(bank, count)
        _rvw_edit(fx, sample_id, "author", "Dr. A. B-Smith")
        _rvw_expect("valid author with %d valid reviewers passes" % count, fx, bank, none)
    # A reviewer named like the valid author is still REVIEWER_IS_AUTHOR (6.16 behavior is unchanged).
    fx = _rvw_fixture(bank)
    _rvw_edit(fx, sample_id, "author", "Dr. A. B-Smith")
    _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
    _rvw_set_reviewers(fx, sample_id, [RVW_FAKE_REVIEWERS[0], RVW_FAKE_REVIEWERS[1], RVW_FAKE_REVIEWERS[2], "dr. a. b-smith"])
    _rvw_expect("a valid author who is also a reviewer is still REVIEWER_IS_AUTHOR only", fx, bank, [RVW_REVIEWER_IS_AUTHOR])
    # (8) An invalid author with fewer than three rows gives one shortfall and no duplicate or contradictory error.
    for row_count in [0, 1, 2]:
        fx = _rvw_fixture(bank)
        _rvw_edit(fx, sample_id, "author", "not recorded")
        _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
        var names: Array = []
        for i in range(row_count):
            names.append(RVW_FAKE_REVIEWERS[i])
        _rvw_set_reviewers(fx, sample_id, names)
        var errors: Array = _rvw_expect("invalid author with %d valid row(s) gives the author error and exactly one shortfall" % row_count, fx, bank, [RVW_AUTHOR_IDENTITY_INVALID, RVW_REVIEWER_COUNT_SHORT])
        _rvw_assert_verified("invalid author with %d row(s)" % row_count, errors, sample_id, 0, RVW_MIN_REVIEWERS, "requirement")
    # Reviewer-row errors and summary mismatches are still reported next to the author and count errors, and the
    # placeholder never produces REVIEWER_IS_AUTHOR.
    var row_cases: Array = [
        ["a blank row", "   ", [RVW_REVIEWER_BLANK]],
        ["a 'not assigned' row", "not assigned", [RVW_REVIEWER_NOT_ASSIGNED]],
        ["a 'not recorded' row (equal to the placeholder author)", "not recorded", [RVW_REVIEWER_NOT_RECORDED]],
        ["a repeated row", RVW_FAKE_REVIEWERS[0], [RVW_REVIEWER_DUPLICATE]],
    ]
    for case_row in row_cases:
        fx = _rvw_fixture(bank)
        _rvw_edit(fx, sample_id, "author", "not recorded")
        _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
        _rvw_add_review(fx, sample_id, case_row[1])
        var wanted: Array = [RVW_AUTHOR_IDENTITY_INVALID, RVW_REVIEWER_COUNT_SHORT]
        wanted.append_array(case_row[2])
        _rvw_expect("invalid author plus %s keeps the reviewer-row error, with one shortfall" % case_row[0], fx, bank, wanted)
    fx = _rvw_fixture(bank)
    _rvw_edit(fx, sample_id, "author", "not assigned")
    _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
    _rvw_edit(fx, sample_id, "reviewers", "Fake Reviewer One; Ghost Reviewer")
    _rvw_expect("invalid author keeps the summary mismatches (two reviewers missing from the summary, one ghost)", fx, bank, [RVW_AUTHOR_IDENTITY_INVALID, RVW_REVIEWER_COUNT_SHORT, RVW_REVIEW_REVIEWER_NOT_IN_SUMMARY, RVW_REVIEW_REVIEWER_NOT_IN_SUMMARY, RVW_SUMMARY_REVIEWER_WITHOUT_REVIEW])
    # The review rows are kept as written: the record text still holds the three rows and the stored placeholder.
    fx = _rvw_fixture(bank)
    _rvw_edit(fx, sample_id, "author", "not recorded")
    var text: String = _rvw_record_text(fx)
    var rows_before: int = text.count(RVW_FAKE_REVIEWERS[0])
    _rvw_validate(text, _rvw_notes_text(fx), bank)
    check("Review integrity self-test: the placeholder author and the three review rows are still stored as written", text.count(RVW_FAKE_REVIEWERS[0]) == rows_before and rows_before > 0 and "| not recorded |" in text)
    # The named release check for the new code: one PASS or FAIL line, and a separate one from the count check.
    var results: Array = _rvw_group_results(_rvw_validate(text, _rvw_notes_text(fx), bank))
    var failed: Array[String] = _rel_failed_names(results)
    var wanted_checks: Array[String] = []
    for position in [3, 8, 7]:
        wanted_checks.append(RVW_CHECKS[position]["name"])
    wanted_checks.sort()
    failed.sort()
    check("Review integrity self-test: an invalid author fails the author check, the count check and the status check, one result per check", results.size() == RVW_CHECKS.size() and failed == wanted_checks, str(failed))
    check("Review integrity self-test: AUTHOR_IDENTITY_INVALID belongs to exactly one named release check", _rvw_check_count_for(RVW_AUTHOR_IDENTITY_INVALID) == 1)


func _rvw_check_count_for(code: String) -> int:
    var found: int = 0
    for entry in RVW_CHECKS:
        if (entry["codes"] as Array).has(code):
            found += 1
    return found


## Task 6.17: exceptions only lower the required count, and `reviewed` or `not_reviewed` with an invalid author.
func _rvw_test_author_exceptions_and_status(bank: Dictionary) -> void:
    var fx: Dictionary = _rvw_fixture(bank)
    var sample_id: String = _rvw_sample_id(fx, 0)
    var errors: Array = []
    # (9) A complete exception lowers the required count only. It never fixes the author or adds to the count.
    for approved_count in ["1", "2"]:
        for row_count in [1, 2, 3]:
            fx = _rvw_fixture(bank)
            var names: Array = []
            for i in range(row_count):
                names.append(RVW_FAKE_REVIEWERS[i])
            _rvw_set_reviewers(fx, sample_id, names)
            _rvw_edit(fx, sample_id, "author", "not recorded")
            _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
            fx["exceptions"] = [_rvw_exception_row(fx, sample_id, approved_count)]
            errors = _rvw_expect("complete exception for %s with %d row(s) and an invalid author: author error and shortfall remain" % [approved_count, row_count], fx, bank, [RVW_AUTHOR_IDENTITY_INVALID, RVW_REVIEWER_COUNT_SHORT])
            _rvw_assert_verified("exception for %s with %d row(s) adds nothing to the count" % [approved_count, row_count], errors, sample_id, 0, int(approved_count), "approved exception")
            _rvw_assert_no_status("exception for %s with an invalid author on not_reviewed" % approved_count, errors)
    # The same exception still rescues a sample whose author is valid (the lowered requirement is real).
    for approved_count in ["1", "2"]:
        fx = _rvw_fixture(bank)
        var names: Array = []
        for i in range(int(approved_count)):
            names.append(RVW_FAKE_REVIEWERS[i])
        _rvw_set_reviewers(fx, sample_id, names)
        _rvw_edit(fx, sample_id, "author", "Dr. A. B-Smith")
        fx["exceptions"] = [_rvw_exception_row(fx, sample_id, approved_count)]
        _rvw_expect("a complete exception for %s with a valid author and %s reviewer(s) passes" % [approved_count, approved_count], fx, bank, [])
    # A blank author is invalid too, and an exception does not rescue it either.
    fx = _rvw_fixture(bank)
    _rvw_set_reviewers(fx, sample_id, [RVW_FAKE_REVIEWERS[0], RVW_FAKE_REVIEWERS[1]])
    _rvw_edit(fx, sample_id, "author", "")
    _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
    fx["exceptions"] = [_rvw_exception_row(fx, sample_id, "2")]
    errors = _rvw_expect("complete exception and a blank author: FIELD_MISSING and the shortfall remain", fx, bank, [RVW_FIELD_MISSING, RVW_REVIEWER_COUNT_SHORT])
    _rvw_assert_verified("exception and a blank author", errors, sample_id, 0, 2, "approved exception")
    # (10) An invalid or incomplete exception does not lower the required count.
    fx = _rvw_fixture(bank)
    _rvw_set_reviewers(fx, sample_id, [RVW_FAKE_REVIEWERS[0], RVW_FAKE_REVIEWERS[1]])
    _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
    var incomplete: Dictionary = _rvw_exception_row(fx, sample_id, "2")
    incomplete["approval_reference"] = ""
    fx["exceptions"] = [incomplete]
    errors = _rvw_expect("incomplete exception, valid author, 2 rows: still short", fx, bank, [RVW_EXCEPTION_INCOMPLETE, RVW_REVIEWER_COUNT_SHORT])
    _rvw_assert_verified("an incomplete exception", errors, sample_id, 2, RVW_MIN_REVIEWERS, "requirement")
    var ambiguous: Dictionary = _rvw_exception_row(fx, sample_id, "3")
    fx["exceptions"] = [ambiguous]
    errors = _rvw_expect("ambiguous exception (count 3), valid author, 2 rows: still short", fx, bank, [RVW_EXCEPTION_AMBIGUOUS, RVW_REVIEWER_COUNT_SHORT])
    _rvw_assert_verified("an ambiguous exception", errors, sample_id, 2, RVW_MIN_REVIEWERS, "requirement")
    _rvw_edit(fx, sample_id, "author", "not assigned")
    fx["exceptions"] = [incomplete]
    errors = _rvw_expect("incomplete exception and an invalid author: author, exception and one shortfall", fx, bank, [RVW_AUTHOR_IDENTITY_INVALID, RVW_EXCEPTION_INCOMPLETE, RVW_REVIEWER_COUNT_SHORT])
    _rvw_assert_verified("an incomplete exception and an invalid author", errors, sample_id, 0, RVW_MIN_REVIEWERS, "requirement")
    fx["exceptions"] = [ambiguous]
    errors = _rvw_expect("ambiguous exception and an invalid author: author, exception and one shortfall", fx, bank, [RVW_AUTHOR_IDENTITY_INVALID, RVW_EXCEPTION_AMBIGUOUS, RVW_REVIEWER_COUNT_SHORT])
    _rvw_assert_verified("an ambiguous exception and an invalid author", errors, sample_id, 0, RVW_MIN_REVIEWERS, "requirement")
    # (11) `reviewed` with an invalid or blank author is STATUS_REVIEWED_INVALID.
    for author in ["not recorded", "not assigned", " Not Recorded ", ""]:
        fx = _rvw_fixture(bank)
        _rvw_edit(fx, sample_id, "author", author)
        var first_code: String = RVW_FIELD_MISSING if author.is_empty() else RVW_AUTHOR_IDENTITY_INVALID
        errors = _rvw_expect("reviewed with author '%s' and 3 valid rows: author error, shortfall and STATUS_REVIEWED_INVALID" % author, fx, bank, [first_code, RVW_REVIEWER_COUNT_SHORT, RVW_STATUS_REVIEWED_INVALID])
        _rvw_assert_named("a reviewed sample with author '%s'" % author, errors, RVW_STATUS_REVIEWED_INVALID, sample_id, "", "review_status")
    fx = _rvw_fixture(bank)
    _rvw_set_reviewers(fx, sample_id, [RVW_FAKE_REVIEWERS[0], RVW_FAKE_REVIEWERS[1]])
    _rvw_edit(fx, sample_id, "author", "not recorded")
    fx["exceptions"] = [_rvw_exception_row(fx, sample_id, "2")]
    _rvw_expect("reviewed with a complete exception and an invalid author is still STATUS_REVIEWED_INVALID", fx, bank, [RVW_AUTHOR_IDENTITY_INVALID, RVW_REVIEWER_COUNT_SHORT, RVW_STATUS_REVIEWED_INVALID])
    # (12) `not_reviewed` with an invalid author has no status error, STATUS_NOT_REVIEWED_COMPLETE included. The
    # 3 valid rows would complete the sample if the author were valid.
    fx = _rvw_fixture(bank)
    _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
    _rvw_expect("control: the same sample with a valid author and not_reviewed is STATUS_NOT_REVIEWED_COMPLETE", fx, bank, [RVW_STATUS_NOT_REVIEWED_COMPLETE])
    _rvw_edit(fx, sample_id, "author", "not recorded")
    errors = _rvw_expect("not_reviewed with an invalid author and 3 valid rows: author and count errors only", fx, bank, [RVW_AUTHOR_IDENTITY_INVALID, RVW_REVIEWER_COUNT_SHORT])
    _rvw_assert_no_status("not_reviewed with an invalid author", errors)
    # An error of another kind on another sample does not change this sample's status.
    fx = _rvw_fixture(bank)
    _rvw_edit(fx, _rvw_sample_id(fx, 1), "author", "not recorded")
    _rvw_expect("an invalid author on one reviewed sample leaves a different reviewed sample alone", fx, bank, [RVW_AUTHOR_IDENTITY_INVALID, RVW_REVIEWER_COUNT_SHORT, RVW_STATUS_REVIEWED_INVALID])
    # Requirement 2.30 for every kind of error on a reviewed sample (a non-STATUS error of any code).
    var kinds: Array = [
        ["structural (SAMPLE_ID_MISMATCH)", "id", "beginner-0"],
        ["field (FIELD_MALFORMED)", "d", "one"],
        ["selection (SAMPLE_SELECTION_MISMATCH)", "sample_reason", RVW_REASON_RANDOM],
        ["puzzle data (D_STALE)", "d", "9"],
    ]
    for kind in kinds:
        fx = _rvw_fixture(bank)
        _rvw_edit(fx, sample_id, kind[1], kind[2])
        for review in fx["reviews"]:
            if kind[1] == "id" and review["sample_id"] == sample_id:
                review["sample_id"] = kind[2]
        errors = _rvw_validate(_rvw_record_text(fx), _rvw_notes_text(fx), bank)
        var reported: bool = false
        for error in errors:
            reported = reported or (error["code"] == RVW_STATUS_REVIEWED_INVALID and error["sample_id"] == (kind[2] if kind[1] == "id" else sample_id))
        check("Review integrity self-test: a reviewed sample with a %s error is STATUS_REVIEWED_INVALID" % kind[0], reported, _rvw_describe_all(errors))


## Task 6.17: validation changes nothing it reads, and repeats exactly (tests 14 and 15).
func _rvw_test_author_read_only_and_order(bank: Dictionary) -> void:
    var fx: Dictionary = _rvw_fixture(bank)
    var first_id: String = _rvw_sample_id(fx, 0)
    var second_id: String = _rvw_sample_id(fx, 1)
    var third_id: String = _rvw_sample_id(fx, 2)
    _rvw_edit(fx, first_id, "author", "not recorded")
    _rvw_edit(fx, second_id, "author", "  NOT ASSIGNED ")
    _rvw_edit(fx, third_id, "author", "")
    _rvw_set_reviewers(fx, second_id, [RVW_FAKE_REVIEWERS[0], RVW_FAKE_REVIEWERS[1]])
    _rvw_add_review(fx, first_id, "not assigned")
    fx["exceptions"] = [_rvw_exception_row(fx, second_id, "2")]
    var record: String = _rvw_record_text(fx)
    var notes: String = _rvw_notes_text(fx)
    var fixture_hash: String = var_to_str(fx).sha256_text()
    var samples_hash: String = var_to_str(fx["samples"]).sha256_text()
    var reviews_hash: String = var_to_str(fx["reviews"]).sha256_text()
    var exceptions_hash: String = var_to_str(fx["exceptions"]).sha256_text()
    var record_hash: String = record.sha256_text()
    var notes_hash: String = notes.sha256_text()
    var bank_hash: String = var_to_str(bank).sha256_text()
    var real_bank_hash: String = var_to_str(PuzzleBank.BANK).sha256_text()
    var first: Array = _rvw_validate(record, notes, bank)
    var second: Array = _rvw_validate(record, notes, bank)
    var third: Array = _rvw_validate(record, notes, bank)
    check("Review integrity self-test: the sample rows, review rows and exception data are unchanged by validation (14)", var_to_str(fx).sha256_text() == fixture_hash and var_to_str(fx["samples"]).sha256_text() == samples_hash and var_to_str(fx["reviews"]).sha256_text() == reviews_hash and var_to_str(fx["exceptions"]).sha256_text() == exceptions_hash)
    check("Review integrity self-test: the record text, Notes text and bank are byte-identical after validating invalid authors (14)", record.sha256_text() == record_hash and notes.sha256_text() == notes_hash and var_to_str(bank).sha256_text() == bank_hash and var_to_str(PuzzleBank.BANK).sha256_text() == real_bank_hash)
    check("Review integrity self-test: the stored author values are still the placeholders and the blank (14)", "| not recorded |" in record and "NOT ASSIGNED" in record)
    var codes: Array[String] = _rvw_codes(first)
    var author_count: int = codes.count(RVW_AUTHOR_IDENTITY_INVALID)
    check("Review integrity self-test: two placeholder authors give two AUTHOR_IDENTITY_INVALID errors and the blank gives FIELD_MISSING", author_count == 2 and codes.count(RVW_FIELD_MISSING) == 1 and codes.count(RVW_REVIEWER_COUNT_SHORT) == 3, str(codes))
    check("Review integrity self-test: repeated validation gives identical errors in identical order with invalid authors (15)", var_to_str(first) == var_to_str(second) and var_to_str(second) == var_to_str(third) and first.size() > 0)
    # Order: sample table rows (author errors in table order), the Reviews table rows, then status errors.
    var positions: Array[String] = []
    for error in first:
        positions.append("%s %s" % [error["sample_id"], error["code"]])
    var expected: Array = [
        "%s %s" % [first_id, RVW_AUTHOR_IDENTITY_INVALID], "%s %s" % [first_id, RVW_REVIEWER_COUNT_SHORT],
        "%s %s" % [second_id, RVW_AUTHOR_IDENTITY_INVALID], "%s %s" % [second_id, RVW_REVIEWER_COUNT_SHORT],
        "%s %s" % [third_id, RVW_FIELD_MISSING], "%s %s" % [third_id, RVW_REVIEWER_COUNT_SHORT],
        "%s %s" % [first_id, RVW_REVIEWER_NOT_ASSIGNED],
    ]
    var sample_part: Array = positions.slice(0, 6)
    check("Review integrity self-test: author and count errors follow the sample table order", sample_part == expected.slice(0, 6), str(sample_part))
    check("Review integrity self-test: the Reviews table error (a 'not assigned' row) follows the sample table errors", positions.slice(6, 7) == expected.slice(6, 7), str(positions))
    check("Review integrity self-test: status errors come last and name the three reviewed samples", positions.slice(7) == ["%s %s" % [first_id, RVW_STATUS_REVIEWED_INVALID], "%s %s" % [second_id, RVW_STATUS_REVIEWED_INVALID], "%s %s" % [third_id, RVW_STATUS_REVIEWED_INVALID]], str(positions))


## Task 6.17: the shipped record. Its `not recorded` authors are reported on the real text (read only).
func _rvw_test_real_authors(bank: Dictionary) -> void:
    var real_hash: String = FileAccess.get_sha256(REL_DIFFICULTY_PATH)
    var text: String = _rel_read(REL_DIFFICULTY_PATH)
    var errors: Array = _rvw_validate(text, _rel_read(RVW_TASKS_PATH), bank)
    var table: Dictionary = _rel_parse_table(text, RVW_SAMPLE_COLUMNS)
    var placeholder_ids: Array[String] = []
    var blank_ids: Array[String] = []
    for row in table["rows"]:
        if not _rvw_author_valid(row["author"]):
            if _rvw_normalize(row["author"]).is_empty():
                blank_ids.append(row["id"])
            else:
                placeholder_ids.append(row["id"])
    var reported: Array[String] = []
    var shortfalls: Array[String] = []
    for error in errors:
        if error["code"] == RVW_AUTHOR_IDENTITY_INVALID:
            reported.append(error["sample_id"])
            check("Review integrity self-test: real record %s names the author field" % error["sample_id"], error["field"] == "author" and (error["reviewer"] as String).is_empty())
        elif error["code"] == RVW_REVIEWER_COUNT_SHORT:
            shortfalls.append(error["sample_id"])
    check("Review integrity self-test: the real record has samples whose author is a placeholder", not placeholder_ids.is_empty(), str(placeholder_ids))
    check("Review integrity self-test: every real sample with a placeholder author gets exactly one AUTHOR_IDENTITY_INVALID", reported == placeholder_ids, "reported %s, expected %s" % [str(reported), str(placeholder_ids)])
    var covered: bool = true
    for sample_id in placeholder_ids + blank_ids:
        covered = covered and shortfalls.count(sample_id) == 1
    check("Review integrity self-test: every real sample with an invalid author also has exactly one REVIEWER_COUNT_SHORT", covered, str(shortfalls))
    check("Review integrity self-test: the real record is read only (hash unchanged) while its authors are validated", FileAccess.get_sha256(REL_DIFFICULTY_PATH) == real_hash)


func _rvw_meets_requirement_2_11(fx: Dictionary, bank: Dictionary) -> bool:
    var per_level: Dictionary = {}
    var rules: Dictionary = {}
    for row in fx["samples"]:
        var level: String = row["level"]
        if not per_level.has(level):
            per_level[level] = []
        (per_level[level] as Array).append(int(bank[level][int(row["index"])]["d"]))
        rules[_rvw_rule_id(bank[level][int(row["index"])])] = true
    for level in PuzzleBank.LEVELS:
        var sampled: Array = per_level.get(level, [])
        var d_values: Array = []
        for puzzle in bank[level]:
            d_values.append(int(puzzle["d"]))
        if sampled.size() < RVW_SAMPLE_PER_LEVEL or not sampled.has(d_values.min()) or not sampled.has(d_values.max()):
            return false
    for level in bank:
        for puzzle in bank[level]:
            if not rules.has(_rvw_rule_id(puzzle)):
                return false
    return true


func _rvw_test_selection(bank: Dictionary) -> void:
    var none: Array = []
    var fx: Dictionary = _rvw_fixture(bank)
    check("Review integrity self-test: the exact derived sample meets requirement 2.11 too", _rvw_meets_requirement_2_11(fx, bank))
    _rvw_expect("the exact derived sample passes", fx, bank, none)
    var sample_id: String = _rvw_sample_id(fx, 0)
    var reason_row: Dictionary = _rvw_sample_at(fx, sample_id)
    var real_reason: String = reason_row["sample_reason"]
    _rvw_edit(fx, sample_id, "sample_reason", RVW_REASON_RANDOM)
    _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
    var errors: Array = _rvw_expect("a wrong sample_reason ('%s' instead of '%s') is SAMPLE_SELECTION_MISMATCH only" % [RVW_REASON_RANDOM, real_reason], fx, bank, [RVW_SAMPLE_SELECTION_MISMATCH])
    _rvw_assert_named("a wrong sample_reason", errors, RVW_SAMPLE_SELECTION_MISMATCH, sample_id, "", "sample_reason")
    fx = _rvw_fixture(bank)
    var random_id: String = ""
    for row in fx["samples"]:
        if row["sample_reason"] == RVW_REASON_RANDOM and row["level"] == RVW_SWAP_LEVEL:
            random_id = row["id"]
            break
    var spare: int = 0
    while _rvw_sample_at(fx, "%s-%02d" % [RVW_SWAP_LEVEL, spare]).size() > 0:
        spare += 1
    _rvw_swap_sample(fx, bank, random_id, RVW_SWAP_LEVEL, spare)
    _rvw_edit(fx, "%s-%02d" % [RVW_SWAP_LEVEL, spare], "review_status", RVW_STATUS_NOT_REVIEWED)
    errors = _rvw_expect("one extra id replacing a random row is an extra and a missing id", fx, bank, [RVW_SAMPLE_SELECTION_MISMATCH, RVW_SAMPLE_SELECTION_MISMATCH])
    _rvw_assert_named("an extra id", errors, RVW_SAMPLE_SELECTION_MISMATCH, "%s-%02d" % [RVW_SWAP_LEVEL, spare], "", "id")
    _rvw_assert_named("a missing id", errors, RVW_SAMPLE_SELECTION_MISMATCH, random_id, "", "id")
    fx = _rvw_fixture(bank)
    _rvw_drop_sample(fx, random_id)
    errors = _rvw_expect("one missing id is SAMPLE_SELECTION_MISMATCH only", fx, bank, [RVW_SAMPLE_SELECTION_MISMATCH])
    _rvw_assert_named("a missing id (row removed)", errors, RVW_SAMPLE_SELECTION_MISMATCH, random_id, "", "id")
    # A hand-chosen sample that meets requirement 2.11 but is not what the selection order gives.
    fx = _rvw_fixture(bank)
    var replaced: Array[String] = []
    var next_index: int = 0
    for row in (fx["samples"] as Array).duplicate():
        if row["sample_reason"] == RVW_REASON_RANDOM and row["level"] == RVW_SWAP_LEVEL:
            while _rvw_sample_at(fx, "%s-%02d" % [RVW_SWAP_LEVEL, next_index]).size() > 0:
                next_index += 1
            var new_id: String = "%s-%02d" % [RVW_SWAP_LEVEL, next_index]
            _rvw_swap_sample(fx, bank, row["id"], RVW_SWAP_LEVEL, next_index)
            _rvw_edit(fx, new_id, "review_status", RVW_STATUS_NOT_REVIEWED)
            replaced.append(new_id)
    check("Review integrity self-test: the hand-chosen sample differs from the derived one but meets requirement 2.11", replaced.size() == 2 and _rvw_meets_requirement_2_11(fx, bank), str(replaced))
    _rvw_expect("a hand-chosen sample that meets requirement 2.11 fails the selection check (2 extra, 2 missing)", fx, bank, [RVW_SAMPLE_SELECTION_MISMATCH, RVW_SAMPLE_SELECTION_MISMATCH, RVW_SAMPLE_SELECTION_MISMATCH, RVW_SAMPLE_SELECTION_MISMATCH])
    # A later change to d moves the expected sample, and that is reported, not repaired.
    var changed: Dictionary = bank.duplicate(true)
    changed["easy"][14]["d"] = int(bank["easy"][10]["d"]) + 1
    fx = _rvw_fixture(bank)
    _rvw_edit(fx, "easy-14", "review_status", RVW_STATUS_NOT_REVIEWED)
    var moved: Array = _rvw_validate(_rvw_record_text(fx), _rvw_notes_text(fx), changed)
    var moved_codes: Array[String] = _rvw_codes(moved)
    check("Review integrity self-test: a BANK copy whose d moves the highest puzzle reports SAMPLE_SELECTION_MISMATCH", moved_codes.has(RVW_SAMPLE_SELECTION_MISMATCH) and moved_codes.has(RVW_D_STALE), _rvw_describe_all(moved))


func _rvw_test_order_and_read_only(bank: Dictionary) -> void:
    var fx: Dictionary = _rvw_fixture(bank)
    var late_id: String = _rvw_sample_id(fx, 3)
    var early_id: String = _rvw_sample_id(fx, 1)
    var review_id: String = _rvw_sample_id(fx, 0)
    for sample_id in [early_id, late_id, review_id]:
        _rvw_edit(fx, sample_id, "review_status", RVW_STATUS_NOT_REVIEWED)
    _rvw_edit(fx, late_id, "d", "9")
    _rvw_edit(fx, early_id, "answer", "9999")
    _rvw_add_review(fx, review_id, RVW_FAKE_REVIEWERS[0])
    var record: String = _rvw_record_text(fx)
    var notes: String = _rvw_notes_text(fx)
    var record_hash: String = record.sha256_text()
    var notes_hash: String = notes.sha256_text()
    var bank_hash: String = var_to_str(bank).sha256_text()
    var first: Array = _rvw_validate(record, notes, bank)
    var second: Array = _rvw_validate(record, notes, bank)
    var codes: Array[String] = _rvw_codes(first)
    var expected: Array[String] = [RVW_ANSWER_STALE, RVW_D_STALE, RVW_REVIEWER_DUPLICATE]
    check("Review integrity self-test: errors come in sample table order, then Reviews table order", codes == expected, str(codes))
    check("Review integrity self-test: repeated validation gives identical errors", var_to_str(first) == var_to_str(second))
    check("Review integrity self-test: record text, Notes text and bank are byte-identical after validation", record.sha256_text() == record_hash and notes.sha256_text() == notes_hash and var_to_str(bank).sha256_text() == bank_hash)
    var shape: bool = true
    for error in first:
        shape = shape and (error as Dictionary).keys() == ["code", "sample_id", "reviewer", "field", "message"]
    check("Review integrity self-test: each error is {code, sample_id, reviewer, field, message}", shape and first.size() == 3, str(first))


func _rvw_test_files_and_real_records(bank: Dictionary) -> void:
    var none: Array = []
    var fx: Dictionary = _rvw_fixture(bank)
    var record_path: String = OS.get_temp_dir().path_join("%s_record.md" % RVW_FAKE_FILE_STEM)
    var notes_path: String = OS.get_temp_dir().path_join("%s_notes.md" % RVW_FAKE_FILE_STEM)
    var wrote: bool = _rel_write(record_path, _rvw_record_text(fx, "\r\n"))
    wrote = _rel_write(notes_path, _rvw_notes_text(fx, "\r\n")) and wrote
    check("Review integrity self-test: fake record and Notes written to the temp folder", wrote, OS.get_temp_dir())
    var record_hash: String = FileAccess.get_sha256(record_path)
    var notes_hash: String = FileAccess.get_sha256(notes_path)
    var errors: Array = _rvw_validate(_rel_read(record_path), _rel_read(notes_path), bank)
    _rvw_assert_codes("fake record and Notes read from disk with CRLF pass", errors, none)
    check("Review integrity self-test: the files on disk are byte-identical after validation", FileAccess.get_sha256(record_path) == record_hash and FileAccess.get_sha256(notes_path) == notes_hash)
    DirAccess.remove_absolute(record_path)
    DirAccess.remove_absolute(notes_path)
    check("Review integrity self-test: fake files removed from the temp folder", not FileAccess.file_exists(record_path) and not FileAccess.file_exists(notes_path))
    _rvw_assert_codes("a missing record file reads as empty text and fails", _rvw_validate(_rel_read(record_path), "", bank), [RVW_FIELD_MISSING])
    # The real records (read-only). The review state is not asserted: it passes only after the human reviews.
    var real_hash: String = FileAccess.get_sha256(REL_DIFFICULTY_PATH)
    var tasks_hash: String = FileAccess.get_sha256(RVW_TASKS_PATH)
    var real: Array = _rvw_validate(_rel_read(REL_DIFFICULTY_PATH), _rel_read(RVW_TASKS_PATH), bank)
    var structural: Array[String] = [
        RVW_SAMPLE_ID_DUPLICATE, RVW_SAMPLE_ID_MISMATCH, RVW_SAMPLE_NOT_IN_BANK, RVW_REVIEW_UNKNOWN_SAMPLE,
        RVW_FIELD_MISSING, RVW_FIELD_MALFORMED, RVW_EXCEPTION_INCOMPLETE, RVW_EXCEPTION_AMBIGUOUS,
    ]
    var stale: Array[String] = [RVW_TERMS_STALE, RVW_RULE_STALE, RVW_ANSWER_STALE, RVW_D_STALE]
    var selection: Array[String] = [RVW_SAMPLE_SELECTION_MISMATCH]
    var found: Array[String] = _rvw_codes(real)
    check("Review integrity self-test: real record has unique valid ids, no malformed field and a well-formed exception table", _rvw_none_of(found, structural), _rvw_describe_all(real))
    check("Review integrity self-test: real record puzzle_terms, rule, answer and d match BANK", _rvw_none_of(found, stale), _rvw_describe_all(real))
    check("Review integrity self-test: real sample equals the documented selection order derived from BANK", _rvw_none_of(found, selection), _rvw_describe_all(real))
    check("Review integrity self-test: the real record and tasks.md are unchanged by validation", FileAccess.get_sha256(REL_DIFFICULTY_PATH) == real_hash and FileAccess.get_sha256(RVW_TASKS_PATH) == tasks_hash)


func _rvw_none_of(codes: Array[String], unwanted: Array[String]) -> bool:
    for code in codes:
        if unwanted.has(code):
            return false
    return true


## ---------------------------------------------------------------------------
## Calibration mode (task 6.5, v2 revision). Run: godot --path . --headless --script res://tests/run_tests.gd -- --calibrate
## Runs only the calibration checks and prints a per-level report. It is not part of a normal run.
## Bank checks read the stored puzzle data. The round check calls the real
## RoundBuilder.build_round and reads the returned order without sorting it.
## ---------------------------------------------------------------------------
const CAL_ROUND_SEEDS: int = 200
const CAL_SEED_BASE: int = 6500000
const CAL_MIN_DISTINCT_D: int = 3
const CAL_MAX_SHARE_PERCENT: int = 60
const CAL_MIN_RULE_IDS: int = 2
const CAL_MULTI_RULE_LEVELS: Array[String] = ["intermediate", "advanced", "expert"]


## Returns the per-level numbers used by the bank checks and the report.
func _cal_level_stats(puzzles: Array) -> Dictionary:
    var d_counts: Dictionary = {}
    var rule_counts: Dictionary = {}
    var sum: int = 0
    var low: int = 1000000
    var high: int = 0
    var bad_entries: int = 0
    for puzzle in puzzles:
        if not puzzle is Dictionary or typeof(puzzle.get("d")) != TYPE_INT or not puzzle.get("rule") is Dictionary:
            bad_entries += 1
            continue
        var d: int = puzzle["d"]
        var rule_id: String = str((puzzle["rule"] as Dictionary).get("id", ""))
        d_counts[d] = int(d_counts.get(d, 0)) + 1
        rule_counts[rule_id] = int(rule_counts.get(rule_id, 0)) + 1
        low = mini(low, d)
        high = maxi(high, d)
        sum += d
    var valid_count: int = puzzles.size() - bad_entries
    if valid_count == 0:
        low = 0
    var top_d: int = 0
    var top_count: int = 0
    for d in d_counts:
        if int(d_counts[d]) > top_count:
            top_count = int(d_counts[d])
            top_d = int(d)
    return {
        "count": puzzles.size(),
        "bad_entries": bad_entries,
        "min": low,
        "max": high,
        "sum": sum,
        "valid_count": valid_count,
        "mean": float(sum) / float(valid_count) if valid_count > 0 else 0.0,
        "d_counts": d_counts,
        "distinct": d_counts.size(),
        "top_d": top_d,
        "top_count": top_count,
        "rule_counts": rule_counts,
    }


func _cal_sorted_counts_text(counts: Dictionary, numeric: bool) -> String:
    var keys: Array = counts.keys()
    keys.sort()
    var parts: Array[String] = []
    for key in keys:
        parts.append("%s%s%d" % [str(key), ":" if numeric else " ", int(counts[key])])
    return ", ".join(parts)


func _cal_print_report(all_stats: Dictionary) -> void:
    print("--- Per-level calibration report ---")
    for level in PuzzleBank.LEVELS:
        var stats: Dictionary = all_stats[level]
        var share: float = 100.0 * float(stats["top_count"]) / float(maxi(1, int(stats["count"])))
        print("REPORT %s: count=%d min=%d max=%d mean=%.3f distinct_d=%d largest_single_d_share=%.1f%% (d=%d x%d)" % [
            level, stats["count"], stats["min"], stats["max"], stats["mean"], stats["distinct"],
            share, stats["top_d"], stats["top_count"],
        ])
        print("REPORT %s: d counts {%s}; rule ids {%s}" % [
            level,
            _cal_sorted_counts_text(stats["d_counts"], true),
            _cal_sorted_counts_text(stats["rule_counts"], false),
        ])


## Prerequisites (steps 1 and 2): the bank is valid and every stored d equals rubric_rating.
## Returns true when both hold. Calibrating invalid data is not meaningful.
func _cal_preconditions(bank: Dictionary) -> bool:
    var errors: Array[Dictionary] = PuzzleBank.validate_bank(bank, PuzzleBank.PUZZLES_PER_LEVEL)
    check("Calibration precondition: validate_bank returns no errors (%d per level)" % PuzzleBank.PUZZLES_PER_LEVEL, errors.is_empty(), "%d error(s)" % errors.size())
    print_issues(errors)
    var mismatches: Array[String] = []
    var total_puzzles: int = 0
    for level in PuzzleBank.LEVELS:
        var puzzles: Array = bank.get(level, [])
        for index in range(puzzles.size()):
            total_puzzles += 1
            if not puzzles[index] is Dictionary:
                mismatches.append("%s[%d] is not a Dictionary" % [level, index])
                continue
            var puzzle: Dictionary = puzzles[index]
            var rating: int = PuzzleBank.rubric_rating(puzzle.get("terms", []), puzzle.get("rule", {}))
            if rating != puzzle.get("d"):
                mismatches.append("%s[%d] d=%s rubric_rating=%d" % [level, index, str(puzzle.get("d")), rating])
    check("Calibration precondition: stored d equals rubric_rating for every puzzle (%d puzzles)" % total_puzzles, mismatches.is_empty(), "; ".join(mismatches))
    return errors.is_empty() and mismatches.is_empty()


func _cal_bank_checks(bank: Dictionary) -> void:
    var all_stats: Dictionary = {}
    for level in PuzzleBank.LEVELS:
        all_stats[level] = _cal_level_stats(bank.get(level, []))
    _cal_print_report(all_stats)
    print("--- Bank checks ---")
    for level in PuzzleBank.LEVELS:
        var stats: Dictionary = all_stats[level]
        var band: Array = PuzzleBank.RATING_BANDS[level]
        var outside: Array[String] = []
        var puzzles: Array = bank.get(level, [])
        for index in range(puzzles.size()):
            var d: Variant = puzzles[index].get("d") if puzzles[index] is Dictionary else null
            if typeof(d) != TYPE_INT or d < 1 or d > 20 or d < band[0] or d > band[1]:
                outside.append("%s[%d] d=%s" % [level, index, str(d)])
        check("Bank %s: every d is 1 to 20 and inside the band %d to %d" % [level, band[0], band[1]], outside.is_empty(), "; ".join(outside))
        check("Bank %s: at least %d distinct d values" % [level, CAL_MIN_DISTINCT_D], int(stats["distinct"]) >= CAL_MIN_DISTINCT_D, "%d distinct" % stats["distinct"])
        var within_share: bool = int(stats["count"]) > 0 and int(stats["top_count"]) * 100 <= CAL_MAX_SHARE_PERCENT * int(stats["count"])
        check("Bank %s: no single d covers more than %d percent" % [level, CAL_MAX_SHARE_PERCENT], within_share, "d=%d covers %d of %d" % [stats["top_d"], stats["top_count"], stats["count"]])
    for index in range(1, PuzzleBank.LEVELS.size()):
        var lower: String = PuzzleBank.LEVELS[index - 1]
        var upper: String = PuzzleBank.LEVELS[index]
        var lower_mean: float = all_stats[lower]["mean"]
        var upper_mean: float = all_stats[upper]["mean"]
        check("Bank mean d rises strictly from %s to %s" % [lower, upper], upper_mean > lower_mean, "%.3f then %.3f" % [lower_mean, upper_mean])
    for level in CAL_MULTI_RULE_LEVELS:
        var rule_total: int = (all_stats[level]["rule_counts"] as Dictionary).size()
        check("Bank %s: at least %d rule ids used" % [level, CAL_MIN_RULE_IDS], rule_total >= CAL_MIN_RULE_IDS, "%d rule id(s)" % rule_total)


## Returns "" when `round_puzzles` has `count` puzzles, none repeated, with d never decreasing in the
## order given. Does not sort, copy or reorder the round.
func _cal_round_problem(round_puzzles: Array, count: int) -> String:
    if round_puzzles.size() != count:
        return "round has %d puzzles, expected %d" % [round_puzzles.size(), count]
    var seen: Dictionary = {}
    for entry in round_puzzles:
        if not entry is Dictionary:
            return "round entry is not a Dictionary"
        var key: String = var_to_str(entry.get("terms"))
        if seen.has(key):
            return "puzzle repeated: terms %s" % key
        seen[key] = true
    return _non_decreasing_d_error(round_puzzles)


func _cal_round_checks() -> void:
    print("--- Round check (real RoundBuilder.build_round, output read in the order returned) ---")
    var total: int = _total_questions()
    if total < 1:
        check("Round check reads TOTAL_QUESTIONS from main.gd", false, "constant not found")
        return
    for level_index in range(PuzzleBank.LEVELS.size()):
        var level: String = PuzzleBank.LEVELS[level_index]
        var problem: String = ""
        for i in range(CAL_ROUND_SEEDS):
            var seed_value: int = CAL_SEED_BASE + level_index * 1000 + i
            var round_rng: RandomNumberGenerator = RandomNumberGenerator.new()
            round_rng.seed = seed_value
            var round_puzzles: Array = RoundBuilder.build_round(level, total, round_rng)
            var round_problem: String = _cal_round_problem(round_puzzles, total)
            if not round_problem.is_empty():
                problem = "RoundBuilder fault (not a bank fault), seed %d: %s" % [seed_value, round_problem]
                break
        check("Round %s: %d seeded rounds of %d, d non-decreasing, no repeats" % [level, CAL_ROUND_SEEDS, total], problem.is_empty(), problem)


func _run_calibration() -> void:
    print("=== AfriMind difficulty calibration (task 6.5, v2 revision) ===")
    print("Mode: --calibrate. Only the calibration checks run. The normal test suite is not run.")
    var bank: Dictionary = PuzzleBank.get_bank()
    if _cal_preconditions(bank):
        _cal_bank_checks(bank)
    else:
        print("Calibration not run: the bank is invalid or a stored d differs from rubric_rating.")
    _cal_round_checks()
