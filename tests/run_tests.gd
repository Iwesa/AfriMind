extends SceneTree
## Test runner for AfriMind.
## Run: godot --path . --headless --script res://tests/run_tests.gd
## Release mode (review-record checks): append `-- --release`.

const PuzzleBank = preload("res://scripts/puzzle_bank.gd")
const RoundBuilder = preload("res://scripts/round_builder.gd")

const TEST_SEED: int = 20261216
const ITERATIONS: int = 100

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var release_mode: bool = false
var passed: int = 0
var failed: int = 0
var skipped: int = 0


func _init() -> void:
    release_mode = "--release" in OS.get_cmdline_user_args()
    rng.seed = TEST_SEED
    print("AfriMind tests. seed=%d iterations=%d release=%s" % [TEST_SEED, ITERATIONS, str(release_mode)])
    _run_all_tests()
    _run_release_checks()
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


## Builds {"rule", "terms", "a"} or {} when a value would leave +/-MAX_ABS_VALUE.
func _p3_try_build(rule_id: String, gen: RandomNumberGenerator, force_min: bool) -> Dictionary:
    var minimums: Dictionary = P3_PARAM_MINIMUMS[rule_id]
    var rule: Dictionary = {"id": rule_id}
    for param_name in minimums.keys():
        var minimum: int = minimums[param_name]
        rule[param_name] = minimum if force_min else _p3_pick_param(minimum, gen)
    var count: int = gen.randi_range(PuzzleBank.MIN_TERMS, PuzzleBank.MAX_TERMS)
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


## Builds a bank with `per_level` puzzles in every level and distinct terms within each level.
## Puzzles come from the Property 3 generator, which is checked valid there.
func _p4_make_bank(gen: RandomNumberGenerator, per_level: int) -> Dictionary:
    var bank: Dictionary = {}
    for level in PuzzleBank.LEVELS:
        var pool: Array = []
        var seen: Dictionary = {}
        var attempts: int = 0
        while pool.size() < per_level and attempts < 500:
            attempts += 1
            var rule_id: String = P3_RULE_IDS[gen.randi_range(0, P3_RULE_IDS.size() - 1)]
            var puzzle: Dictionary = _p3_make_puzzle(rule_id, level, gen)
            var key: String = var_to_str(puzzle["terms"])
            if seen.has(key):
                continue
            seen[key] = true
            pool.append(puzzle)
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
            if str(problems["cross_level"]).is_empty() and not cross_issues.is_empty():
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
    check("Property 4 equal terms in different levels are not duplicates (%d banks)" % int(counts["cross_level"]), str(problems["cross_level"]).is_empty() and int(counts["cross_level"]) >= ITERATIONS / 2, str(problems["cross_level"]) if not str(problems["cross_level"]).is_empty() else "only %d banks ran" % int(counts["cross_level"]))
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
    check("Property 4 example: [2, 4, 6, 8] and [2, 4, 6, 8, 10] are not duplicates", example_issues.is_empty(), _p3_format_issues(example_issues))
    var triple_pool: Array = example_bank["beginner"]
    triple_pool.append(triple_pool[0].duplicate(true))
    triple_pool.append(triple_pool[0].duplicate(true))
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
    var count: int = gen.randi_range(PuzzleBank.MIN_TERMS, PuzzleBank.MAX_TERMS)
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
    "BAD_HINT", "Q_MISMATCH", "DUPLICATE_TERMS", "TOO_FEW_PUZZLES", "BAD_BANK",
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
        if typeof(answer) == TYPE_INT and written.has(int(answer)):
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
    for level in PuzzleBank.LEVELS:
        var pool: Array = []
        var seen: Dictionary = {}
        var attempts: int = 0
        while pool.size() < per_level and attempts < 500:
            attempts += 1
            var rule_id: String = P3_RULE_IDS[gen.randi_range(0, P3_RULE_IDS.size() - 1)]
            var puzzle: Dictionary = _p12_make_base(rule_id, level, gen)
            var key: String = var_to_str(puzzle["terms"])
            if seen.has(key) or _p12_params(puzzle).has(int(puzzle["a"])):
                continue
            seen[key] = true
            pool.append(puzzle)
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
## The rating is the lowest value of the level's band.
func _vc_make_bank(count: int) -> Dictionary:
    var band_minimums: Dictionary = {"beginner": 1, "easy": 5, "intermediate": 9, "advanced": 13, "expert": 17}
    var bank: Dictionary = {}
    for level in band_minimums.keys():
        var pool: Array = []
        for i in range(count):
            var start: int = i + 1
            pool.append({"q": "%d, %d, %d, %d, ?" % [start, start + 1, start + 2, start + 3], "terms": [start, start + 1, start + 2, start + 3], "a": start + 4, "o": [start + 4, start + 5, start + 6, start + 7], "hint": "Add 1 each time.", "hint_sw": "Ongeza 1 kila mara.", "d": band_minimums[level], "rule": {"id": "add", "n": 1}})
        bank[level] = pool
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
        ["valid mul_add", {"q": "1, 3, 7, 15, ?", "terms": [1, 3, 7, 15], "a": 31, "o": [29, 31, 33, 63], "hint": "Multiply by 2 then add 1.", "hint_sw": "Zidisha kwa 2 kisha ongeza 1.", "d": 14, "rule": {"id": "mul_add", "m": 2, "n": 1}}, "advanced", []],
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


## Property 13: rubric rating stays within bounds.
## Expected values come from a reference written here from the design's rubric tables.
## It does not call the production rubric and does not read the RUBRIC_* constants.
## The add/sub tier reads rule.n and max_term, never terms.size(). Only the Length modifier does.
## **Validates: Requirements 2.8, 2.10**
const P13_BANDS := {1: [1, 4], 5: [5, 8], 9: [9, 12], 13: [13, 16], 17: [17, 20]}
const P13_MAX_PARAM: int = 1000
const P13_MAX_ABS: int = 1000000
const P13_RANDOM_PER_RULE: int = 200
const P13_MAX_TERM_PICKS: Array[int] = [0, 1, 99, 100, 101, 499, 500, 501, 1000000]
const P13_PARAM_PICKS: Array[int] = [1, 2, 3, 4, 5, 6, 9, 10, 11, 1000]
const P13_EXTRA_KEYS: Array[String] = ["n", "m", "x", "y", "first", "delta", "extra", "N"]
const P13_GRID_STEPS: Array[int] = [1, 4, 5, 6, 7, 8, 9, 10, 11, 12, 1000]
const P13_GRID_MAX_TERMS: Array[int] = [0, 99, 100, 499, 500, 501, 1000000]
const P13_FAMILIES: Array[String] = [
    "malformed terms",
    "unknown rule id",
    "missing parameter",
    "extra parameter",
    "non-integer parameter",
    "out-of-range parameter",
]


## Reference tier base from the design's constants table.
func _p13_ref_tier(rule_id: String, rule: Dictionary, max_term: int) -> int:
    match rule_id:
        "add", "sub":
            if int(rule["n"]) <= 10 and max_term <= 500:
                return 1
            return 5
        "mul", "div":
            if int(rule["n"]) >= 4:
                return 9
            return 5
        "square", "fibonacci":
            return 9
        "cube":
            return 13
        "mul_add":
            if int(rule["m"]) == 2 and int(rule["n"]) <= 9:
                return 13
            return 17
        "alt_add":
            if int(rule["x"]) <= 9 and int(rule["y"]) <= 9:
                return 13
            return 17
        "growing_add":
            return 17
    return -1


func _p13_ref_modifier_total(rule: Dictionary, max_term: int, count: int) -> int:
    var max_param := 0
    for key in rule.keys():
        if key != "id":
            max_param = maxi(max_param, int(rule[key]))
    var total := 0
    if max_term >= 100:
        total += 1
    if max_param >= 6:
        total += 1
    if count == 4:
        total += 1
    return total


func _p13_max_term(terms: Array) -> int:
    var largest := 0
    for item in terms:
        largest = maxi(largest, absi(int(item)))
    return largest


## `count` integers whose largest absolute value is exactly `max_term`, with random signs.
func _p13_terms(count: int, max_term: int, gen: RandomNumberGenerator) -> Array:
    var terms: Array = []
    var max_index: int = gen.randi_range(0, count - 1)
    for i in range(count):
        var magnitude: int = max_term if i == max_index else gen.randi_range(0, max_term)
        terms.append(-magnitude if gen.randi_range(0, 1) == 1 else magnitude)
    return terms


func _p13_pick_param(minimum: int, gen: RandomNumberGenerator) -> int:
    match gen.randi_range(0, 2):
        0:
            return clampi(P13_PARAM_PICKS[gen.randi_range(0, P13_PARAM_PICKS.size() - 1)], minimum, P13_MAX_PARAM)
        1:
            return gen.randi_range(minimum, 12)
    return gen.randi_range(minimum, P13_MAX_PARAM)


func _p13_make_rule(rule_id: String, gen: RandomNumberGenerator) -> Dictionary:
    var rule: Dictionary = {"id": rule_id}
    var minimums: Dictionary = P3_PARAM_MINIMUMS[rule_id]
    for param_name in minimums.keys():
        rule[param_name] = _p13_pick_param(int(minimums[param_name]), gen)
    return rule


func _p13_pick_max_term(gen: RandomNumberGenerator) -> int:
    match gen.randi_range(0, 2):
        0:
            return P13_MAX_TERM_PICKS[gen.randi_range(0, P13_MAX_TERM_PICKS.size() - 1)]
        1:
            return gen.randi_range(0, 600)
    return gen.randi_range(0, P13_MAX_ABS)


## Empty string when the rating is valid. `expected_tier` above 0 also pins the reference to a literal.
func _p13_valid_problem(terms: Array, rule: Dictionary, expected_tier: int) -> String:
    var rule_id: String = rule["id"]
    var max_term: int = _p13_max_term(terms)
    var tier: int = _p13_ref_tier(rule_id, rule, max_term)
    var modifiers: int = _p13_ref_modifier_total(rule, max_term, terms.size())
    var label := "%s %s terms=%s" % [rule_id, var_to_str(rule), str(terms)]
    if expected_tier > 0 and tier != expected_tier:
        return "reference tier %d differs from the literal %d for %s" % [tier, expected_tier, label]
    var before: String = var_to_str([terms, rule])
    var actual: int = PuzzleBank.rubric_rating(terms, rule)
    var again: int = PuzzleBank.rubric_rating(terms, rule)
    if actual < 1 or actual > 20:
        return "rating %d is outside 1..20 for %s" % [actual, label]
    if actual - tier < 0 or actual - tier > 3:
        return "rating %d minus tier %d is not 0..3 for %s" % [actual, tier, label]
    if actual != tier + modifiers:
        return "rating %d, expected tier %d + modifiers %d for %s" % [actual, tier, modifiers, label]
    var band: Array = P13_BANDS[tier]
    if actual < int(band[0]) or actual > int(band[1]):
        return "rating %d is outside the band %s of tier %d for %s" % [actual, str(band), tier, label]
    if again != actual:
        return "repeated call gave %d then %d for %s" % [actual, again, label]
    if var_to_str([terms, rule]) != before:
        return "rubric_rating modified its arguments for %s" % label
    return ""


## Empty string when rubric_rating returns -1 and leaves its arguments unchanged.
func _p13_invalid_problem(case_name: String, terms: Array, rule: Dictionary) -> String:
    var before: String = var_to_str([terms, rule])
    var actual: int = PuzzleBank.rubric_rating(terms, rule)
    var again: int = PuzzleBank.rubric_rating(terms, rule)
    if actual != -1:
        return "%s: returned %d, expected -1 (terms=%s rule=%s)" % [case_name, actual, str(terms), var_to_str(rule)]
    if again != -1 or var_to_str([terms, rule]) != before:
        return "%s: repeated call or read-only check failed" % case_name
    return ""


## Hand-computed ratings: [label, terms, rule, expected rating]. They use no reference code.
func _p13_literal_cases() -> Array:
    return [
        ["lowest rating", [1, 2, 3, 4, 5], {"id": "add", "n": 1}, 1],
        ["square, max_term 25", [1, 4, 9, 16, 25], {"id": "square"}, 9],
        ["square, max_term 99 (no Size)", [3, 9, 27, 81, 99], {"id": "square"}, 9],
        ["square, max_term 100 (Size)", [3, 9, 27, 81, 100], {"id": "square"}, 10],
        ["add n=5, no Parameter", [0, 5, 10, 15, 20], {"id": "add", "n": 5}, 1],
        ["add n=6, Parameter", [0, 6, 12, 18, 24], {"id": "add", "n": 6}, 2],
        ["add n=6, 4 terms, Parameter and Length", [0, 6, 12, 18], {"id": "add", "n": 6}, 3],
        ["mul_add m=2 n=5, max_param 5", [1, 2, 3, 4, 5], {"id": "mul_add", "m": 2, "n": 5}, 13],
        ["mul_add m=2 n=6, max_param 6", [1, 2, 3, 4, 5], {"id": "mul_add", "m": 2, "n": 6}, 14],
        ["cube, 4 terms, Length", [1, 8, 27, 64], {"id": "cube"}, 14],
        ["cube, 8 terms, Size", [1, 8, 27, 64, 125, 216, 343, 512], {"id": "cube"}, 14],
        ["growing_add example", [2, 3, 5, 8, 12], {"id": "growing_add", "first": 1, "delta": 1}, 17],
        ["negative terms count by absolute value", [-501, -499, -497, -495, -493], {"id": "add", "n": 2}, 6],
        ["add n=10 with a term above 500", [480, 490, 500, 510, 520], {"id": "add", "n": 10}, 7],
        ["alt_add x=9 y=9, Parameter", [1, 10, 19, 28, 37], {"id": "alt_add", "x": 9, "y": 9}, 14],
        ["fibonacci, 8 terms", [1, 1, 2, 3, 5, 8, 13, 21], {"id": "fibonacci"}, 9],
        ["highest rating", [100, 200, 300, 400], {"id": "growing_add", "first": 1000, "delta": 1000}, 20],
    ]


## Tier boundaries: [label, rule, literal tier base, max_term]. Each is rated with 4 to 8 terms at that max_term.
func _p13_tier_cases() -> Array:
    return [
        ["add n=1", {"id": "add", "n": 1}, 1, 0],
        ["add n=10", {"id": "add", "n": 10}, 1, 500],
        ["add n=10, max_term 501", {"id": "add", "n": 10}, 5, 501],
        ["add n=11", {"id": "add", "n": 11}, 5, 500],
        ["add n=1000", {"id": "add", "n": 1000}, 5, 0],
        ["sub n=10", {"id": "sub", "n": 10}, 1, 500],
        ["sub n=10, max_term 501", {"id": "sub", "n": 10}, 5, 501],
        ["sub n=11", {"id": "sub", "n": 11}, 5, 500],
        ["sub n=1, max_term 1000000", {"id": "sub", "n": 1}, 5, 1000000],
        ["mul n=2", {"id": "mul", "n": 2}, 5, 0],
        ["mul n=3", {"id": "mul", "n": 3}, 5, 0],
        ["mul n=4", {"id": "mul", "n": 4}, 9, 0],
        ["mul n=1000", {"id": "mul", "n": 1000}, 9, 0],
        ["div n=2", {"id": "div", "n": 2}, 5, 0],
        ["div n=3", {"id": "div", "n": 3}, 5, 0],
        ["div n=4", {"id": "div", "n": 4}, 9, 0],
        ["div n=5", {"id": "div", "n": 5}, 9, 0],
        ["square", {"id": "square"}, 9, 0],
        ["fibonacci", {"id": "fibonacci"}, 9, 0],
        ["cube", {"id": "cube"}, 13, 0],
        ["mul_add m=2 n=1", {"id": "mul_add", "m": 2, "n": 1}, 13, 0],
        ["mul_add m=2 n=9", {"id": "mul_add", "m": 2, "n": 9}, 13, 0],
        ["mul_add m=2 n=10", {"id": "mul_add", "m": 2, "n": 10}, 17, 0],
        ["mul_add m=3 n=1", {"id": "mul_add", "m": 3, "n": 1}, 17, 0],
        ["mul_add m=1000 n=1000", {"id": "mul_add", "m": 1000, "n": 1000}, 17, 0],
        ["alt_add x=1 y=1", {"id": "alt_add", "x": 1, "y": 1}, 13, 0],
        ["alt_add x=9 y=9", {"id": "alt_add", "x": 9, "y": 9}, 13, 0],
        ["alt_add x=10 y=1", {"id": "alt_add", "x": 10, "y": 1}, 17, 0],
        ["alt_add x=1 y=10", {"id": "alt_add", "x": 1, "y": 10}, 17, 0],
        ["alt_add x=9 y=10", {"id": "alt_add", "x": 9, "y": 10}, 17, 0],
        ["alt_add x=10 y=9", {"id": "alt_add", "x": 10, "y": 9}, 17, 0],
        ["alt_add x=1000 y=1000", {"id": "alt_add", "x": 1000, "y": 1000}, 17, 0],
        ["growing_add first=1 delta=1", {"id": "growing_add", "first": 1, "delta": 1}, 17, 0],
        ["growing_add first=1000 delta=1", {"id": "growing_add", "first": 1000, "delta": 1}, 17, 0],
        ["growing_add first=1000 delta=1000", {"id": "growing_add", "first": 1000, "delta": 1000}, 17, 0],
    ]


func _p13_report(family: String, problems: Array[String], cases: int) -> void:
    check("Property 13 %s (%d cases)" % [family, cases], problems.is_empty(), "; ".join(problems))


func _p13_note(problems: Array[String], problem: String) -> void:
    if not problem.is_empty() and problems.size() < 3:
        problems.append(problem)


func _p13_random_valid(gen: RandomNumberGenerator) -> void:
    for rule_id in P3_RULE_IDS:
        var problems: Array[String] = []
        for i in range(P13_RANDOM_PER_RULE):
            var rule: Dictionary = _p13_make_rule(rule_id, gen)
            var terms: Array = _p13_terms(gen.randi_range(4, 8), _p13_pick_max_term(gen), gen)
            _p13_note(problems, _p13_valid_problem(terms, rule, 0))
        _p13_report("%s: rating is 1..20, equals tier base + 0..3 modifiers, inside its band" % rule_id, problems, P13_RANDOM_PER_RULE)


func _p13_literal_and_tier_checks(gen: RandomNumberGenerator) -> void:
    var literal_problems: Array[String] = []
    var literal_cases: Array = _p13_literal_cases()
    for entry in literal_cases:
        var terms: Array = entry[1]
        var rule: Dictionary = entry[2]
        var actual: int = PuzzleBank.rubric_rating(terms, rule)
        if actual != int(entry[3]):
            _p13_note(literal_problems, "%s: expected %d, got %d" % [entry[0], int(entry[3]), actual])
        _p13_note(literal_problems, _p13_valid_problem(terms, rule, 0))
    _p13_report("hand-computed ratings", literal_problems, literal_cases.size())
    var tier_problems: Array[String] = []
    var tier_count := 0
    for entry in _p13_tier_cases():
        var rule: Dictionary = entry[1]
        for count in range(4, 9):
            tier_count += 1
            _p13_note(tier_problems, _p13_valid_problem(_p13_terms(count, int(entry[3]), gen), rule, int(entry[2])))
    _p13_report("tier boundaries at every term count 4 to 8", tier_problems, tier_count)


## For add and sub the tier comes from rule.n and max_term. Varying terms.size() with both held
## fixed changes only the Length modifier (4 terms add 1 point, 5 to 8 terms score the same).
func _p13_add_sub_grid(gen: RandomNumberGenerator) -> void:
    var tier_problems: Array[String] = []
    var length_problems: Array[String] = []
    var cases := 0
    var length_cases := 0
    for rule_id in ["add", "sub"]:
        for step in P13_GRID_STEPS:
            for max_term in P13_GRID_MAX_TERMS:
                var rule: Dictionary = {"id": rule_id, "n": step}
                var tier: int = 1 if step <= 10 and max_term <= 500 else 5
                var rest: int = (1 if max_term >= 100 else 0) + (1 if step >= 6 else 0)
                var ratings: Array[int] = []
                for count in range(4, 9):
                    var terms: Array = _p13_terms(count, max_term, gen)
                    cases += 1
                    ratings.append(PuzzleBank.rubric_rating(terms, rule))
                    var expected: int = tier + rest + (1 if count == 4 else 0)
                    if ratings[count - 4] != expected:
                        _p13_note(tier_problems, "%s n=%d max_term=%d terms=%d: expected %d, got %d" % [rule_id, step, max_term, count, expected, ratings[count - 4]])
                length_cases += 1
                var same_tail: bool = ratings[1] == ratings[2] and ratings[2] == ratings[3] and ratings[3] == ratings[4]
                if not same_tail or ratings[0] != ratings[1] + 1:
                    _p13_note(length_problems, "%s n=%d max_term=%d: ratings for 4 to 8 terms were %s" % [rule_id, step, max_term, str(ratings)])
    _p13_report("add/sub tier uses rule.n and max_term at every term count", tier_problems, cases)
    _p13_report("add/sub: term count changes only the Length modifier", length_problems, length_cases)


func _p13_bad_terms_problems(gen: RandomNumberGenerator) -> Array[String]:
    var problems: Array[String] = []
    var rule_index := 0
    for count in [0, 1, 2, 3, 9, 10, 16]:
        var short_terms: Array = []
        for i in range(count):
            short_terms.append(i + 1)
        _p13_note(problems, _p13_invalid_problem("%d terms" % count, short_terms, _p13_make_rule(P3_RULE_IDS[count % P3_RULE_IDS.size()], gen)))
    var bad_items: Array = [2.0, 1.5, "5", true, false, null, [1], {}, 1000001, -1000001, 9223372036854775807, -9223372036854775807]
    for item in bad_items:
        for count in [4, 8]:
            for position in [0, count - 1]:
                var terms: Array = _p13_terms(count, 50, gen)
                terms[position] = item
                var rule_id: String = P3_RULE_IDS[rule_index % P3_RULE_IDS.size()]
                rule_index += 1
                _p13_note(problems, _p13_invalid_problem("%d terms, item %s at %d" % [count, var_to_str(item), position], terms, _p13_make_rule(rule_id, gen)))
    return problems


func _p13_unknown_id_problems(gen: RandomNumberGenerator) -> Array[String]:
    var problems: Array[String] = []
    var terms: Array = _p13_terms(5, 20, gen)
    var rules: Array = [
        {}, {"id": ""}, {"id": "cubic", "n": 1}, {"id": "Add", "n": 1}, {"id": "ADD", "n": 1}, {"id": " add", "n": 1},
        {"id": "add ", "n": 1}, {"id": "pow", "n": 2}, {"id": "mul_sub", "m": 2, "n": 1}, {"n": 1},
        {"id": 5, "n": 1}, {"id": null, "n": 1}, {"id": 2.0, "n": 1}, {"id": true, "n": 1}, {"id": ["add"], "n": 1},
    ]
    for rule in rules:
        _p13_note(problems, _p13_invalid_problem("rule %s" % var_to_str(rule), terms, rule))
    return problems


## Builds missing, extra, non-integer and out-of-range parameter cases for every rule that has parameters.
func _p13_param_problems(gen: RandomNumberGenerator) -> Dictionary:
    var result := {"missing parameter": [] as Array[String], "extra parameter": [] as Array[String], "non-integer parameter": [] as Array[String], "out-of-range parameter": [] as Array[String]}
    var counts := {"missing parameter": 0, "extra parameter": 0, "non-integer parameter": 0, "out-of-range parameter": 0}
    var terms: Array = _p13_terms(5, 30, gen)
    var non_integers: Array = [2.0, 6.0, 3.5, "3", true, false, null, [], {}]
    for rule_id in P3_RULE_IDS:
        var minimums: Dictionary = P3_PARAM_MINIMUMS[rule_id]
        var valid: Dictionary = _p13_make_rule(rule_id, gen)
        for param_name in minimums.keys():
            var missing: Dictionary = valid.duplicate()
            missing.erase(param_name)
            counts["missing parameter"] += 1
            _p13_note(result["missing parameter"], _p13_invalid_problem("%s without %s" % [rule_id, param_name], terms, missing))
            for value in non_integers:
                var changed: Dictionary = valid.duplicate()
                changed[param_name] = value
                counts["non-integer parameter"] += 1
                _p13_note(result["non-integer parameter"], _p13_invalid_problem("%s %s=%s" % [rule_id, param_name, var_to_str(value)], terms, changed))
            var minimum: int = int(minimums[param_name])
            for value in [minimum - 1, 0, -1, -1000, P13_MAX_PARAM + 1, 2 * P13_MAX_PARAM, 1000000]:
                if value >= minimum and value <= P13_MAX_PARAM:
                    continue
                var out_of_range: Dictionary = valid.duplicate()
                out_of_range[param_name] = value
                counts["out-of-range parameter"] += 1
                _p13_note(result["out-of-range parameter"], _p13_invalid_problem("%s %s=%d" % [rule_id, param_name, value], terms, out_of_range))
        for key in P13_EXTRA_KEYS:
            if minimums.has(key):
                continue
            for value in [1, 2.0, "1", null]:
                var extra: Dictionary = valid.duplicate()
                extra[key] = value
                counts["extra parameter"] += 1
                _p13_note(result["extra parameter"], _p13_invalid_problem("%s with extra %s=%s" % [rule_id, key, var_to_str(value)], terms, extra))
    result["counts"] = counts
    return result


func test_property_13_rubric_bounds() -> void:
    var started: int = Time.get_ticks_msec()
    var gen := RandomNumberGenerator.new()
    gen.seed = TEST_SEED + 13
    _p13_random_valid(gen)
    _p13_literal_and_tier_checks(gen)
    _p13_add_sub_grid(gen)
    var bad_terms: Array[String] = _p13_bad_terms_problems(gen)
    _p13_report("-1 for malformed terms", bad_terms, 7 + 12 * 4)
    var unknown: Array[String] = _p13_unknown_id_problems(gen)
    _p13_report("-1 for an unknown rule id", unknown, 15)
    var param_results: Dictionary = _p13_param_problems(gen)
    var counts: Dictionary = param_results["counts"]
    for family in ["missing parameter", "extra parameter", "non-integer parameter", "out-of-range parameter"]:
        var family_problems: Array[String] = param_results[family]
        _p13_report("-1 for %s" % family, family_problems, int(counts[family]))
    # Seeded repeatability: the same seed gives the same generated cases and ratings.
    var first_gen := RandomNumberGenerator.new()
    var second_gen := RandomNumberGenerator.new()
    first_gen.seed = TEST_SEED + 1300
    second_gen.seed = TEST_SEED + 1300
    var same := true
    for i in range(50):
        var rule_id: String = P3_RULE_IDS[i % P3_RULE_IDS.size()]
        var first_rule: Dictionary = _p13_make_rule(rule_id, first_gen)
        var second_rule: Dictionary = _p13_make_rule(rule_id, second_gen)
        var first_terms: Array = _p13_terms(5, _p13_pick_max_term(first_gen), first_gen)
        var second_terms: Array = _p13_terms(5, _p13_pick_max_term(second_gen), second_gen)
        if var_to_str([first_rule, first_terms]) != var_to_str([second_rule, second_terms]) or PuzzleBank.rubric_rating(first_terms, first_rule) != PuzzleBank.rubric_rating(second_terms, second_rule):
            same = false
    check("Property 13 seeded generation and ratings repeat (50 cases)", same)
    print("Property 13 elapsed %d ms" % (Time.get_ticks_msec() - started))


## Property 14: rubric rating does not fall when parameters or magnitudes grow, at a constant
## number of displayed terms.
## Both sides of every comparison share the rule id and terms.size(), so the Length modifier is
## identical on both sides. The generated terms need not follow the rule, because rubric_rating
## reads only their sizes. The property is the relation rating(large) >= rating(small). Expected
## ratings come from the Property 13 reference rubric (written from the design tables, not from
## the RUBRIC_* constants) and from hand-computed literal pairs.
## **Validates: Requirements 2.10**
const P14_MIN_COUNT: int = 4
const P14_MAX_COUNT: int = 8
const P14_RANDOM_PER_RULE: int = 150
const P14_REPEAT_PER_RULE: int = 30
const P14_PARAM_EXTRA_VALUES: Array[int] = [13, 20, 50, 99, 100, 101, 500, 999, 1000]
const P14_PARAM_MAX_TERMS: Array[int] = [0, 99, 100, 499, 500, 501, 1000000]
const P14_OTHER_PICKS: Array[int] = [1, 5, 6, 9, 10, 1000]
const P14_COMBO_PICKS: Array[int] = [1, 2, 6, 9, 10, 1000]
const P14_MAX_TERM_VALUES: Array[int] = [0, 1, 99, 100, 101, 498, 499, 500, 501, 502, 1000, 5000, 999999, 1000000]
const P14_MIN_PARAM_COMPARISONS: int = 5000
const P14_MIN_TERM_COMPARISONS: int = 500
const P14_MIN_TOTAL_STRICT: int = 1000
const P14_MIN_LITERAL_STRICT: int = 10


## Reference rating: tier base plus modifiers, from the Property 13 reference helpers.
func _p14_ref_rating(terms: Array, rule: Dictionary) -> int:
    var max_term: int = _p13_max_term(terms)
    return _p13_ref_tier(rule["id"], rule, max_term) + _p13_ref_modifier_total(rule, max_term, terms.size())


func _p14_new_stats() -> Dictionary:
    return {
        "comparisons": 0,
        "strict": 0,
        "relation": [] as Array[String],
        "reference": [] as Array[String],
        "immutable": [] as Array[String],
        "trace": [],
    }


## Records one (small, large) comparison. `small` and `large` are the varied values, for messages.
func _p14_record(stats: Dictionary, context: String, small: int, large: int, small_actual: int, large_actual: int, small_ref: int, large_ref: int) -> void:
    stats["comparisons"] += 1
    if small_actual < 1 or large_actual < 1 or large_actual < small_actual:
        _p13_note(stats["relation"], "%s: %d -> %d gave ratings %d -> %d" % [context, small, large, small_actual, large_actual])
    if small_actual != small_ref or large_actual != large_ref or large_ref < small_ref:
        _p13_note(stats["reference"], "%s: %d -> %d gave %d -> %d, reference %d -> %d" % [context, small, large, small_actual, large_actual, small_ref, large_ref])
    if large_actual > small_actual:
        stats["strict"] += 1


## Parameter values from `minimum` up to the allowed maximum, in ascending order.
func _p14_param_values(minimum: int) -> Array[int]:
    var values: Array[int] = []
    for value in range(minimum, 13):
        values.append(value)
    for value in P14_PARAM_EXTRA_VALUES:
        if value >= minimum and value <= P13_MAX_PARAM:
            values.append(value)
    return values


func _p14_picks(minimum: int, picks: Array[int]) -> Array[int]:
    var values: Array[int] = []
    for pick in picks:
        var value: int = clampi(pick, minimum, P13_MAX_PARAM)
        if not values.has(value):
            values.append(value)
    return values


## Every combination of values for the parameters of a rule, leaving out `skip_param`.
func _p14_combos(minimums: Dictionary, skip_param: String, picks: Array[int]) -> Array:
    var combos: Array = [{}]
    for param_name in minimums.keys():
        if param_name == skip_param:
            continue
        var expanded: Array = []
        for combo in combos:
            for value in _p14_picks(int(minimums[param_name]), picks):
                var extended: Dictionary = combo.duplicate()
                extended[param_name] = value
                expanded.append(extended)
        combos = expanded
    return combos


## Copy of `terms` in which the largest absolute term is replaced by `new_max` with a random sign.
func _p14_replace_max(terms: Array, new_max: int, gen: RandomNumberGenerator) -> Array:
    var replaced: Array = terms.duplicate()
    var index: int = 0
    for i in range(replaced.size()):
        if absi(int(replaced[i])) > absi(int(replaced[index])):
            index = i
    replaced[index] = -new_max if gen.randi_range(0, 1) == 1 else new_max
    return replaced


## A value at least `current` and at most `limit`: equal, a little larger, or anywhere above.
func _p14_pick_larger(current: int, limit: int, gen: RandomNumberGenerator) -> int:
    match gen.randi_range(0, 4):
        0:
            return current
        1:
            return mini(current + 1, limit)
        2:
            return mini(current + gen.randi_range(0, 20), limit)
        3:
            return gen.randi_range(current, limit)
    return limit


## Raises one parameter from its minimum through its whole allowed range, for every count of terms.
func _p14_parameter_sweep(rule_id: String, gen: RandomNumberGenerator) -> Dictionary:
    var stats: Dictionary = _p14_new_stats()
    var minimums: Dictionary = P3_PARAM_MINIMUMS[rule_id]
    for varied in minimums.keys():
        var values: Array[int] = _p14_param_values(int(minimums[varied]))
        for others in _p14_combos(minimums, varied, P14_OTHER_PICKS):
            for count in range(P14_MIN_COUNT, P14_MAX_COUNT + 1):
                for max_term in P14_PARAM_MAX_TERMS:
                    var terms: Array = _p13_terms(count, max_term, gen)
                    var actual: Array[int] = []
                    var expected: Array[int] = []
                    for value in values:
                        var rule: Dictionary = others.duplicate()
                        rule["id"] = rule_id
                        rule[varied] = value
                        actual.append(PuzzleBank.rubric_rating(terms, rule))
                        expected.append(_p14_ref_rating(terms, rule))
                    var context: String = "%s raising %s, others %s, %d terms, max_term %d" % [rule_id, varied, var_to_str(others), count, max_term]
                    for small in range(values.size()):
                        for large in range(small, values.size()):
                            _p14_record(stats, context, values[small], values[large], actual[small], actual[large], expected[small], expected[large])
    return stats


## Replaces the largest absolute term by a larger or equal one, across thresholds and term counts.
func _p14_max_term_sweep(rule_id: String, gen: RandomNumberGenerator) -> Dictionary:
    var stats: Dictionary = _p14_new_stats()
    var minimums: Dictionary = P3_PARAM_MINIMUMS[rule_id]
    for params in _p14_combos(minimums, "", P14_COMBO_PICKS):
        var rule: Dictionary = params.duplicate()
        rule["id"] = rule_id
        for count in range(P14_MIN_COUNT, P14_MAX_COUNT + 1):
            for small in range(P14_MAX_TERM_VALUES.size()):
                var small_terms: Array = _p13_terms(count, P14_MAX_TERM_VALUES[small], gen)
                var small_actual: int = PuzzleBank.rubric_rating(small_terms, rule)
                var small_ref: int = _p14_ref_rating(small_terms, rule)
                var context: String = "%s raising max_term, rule %s, terms %s" % [rule_id, var_to_str(rule), str(small_terms)]
                for large in range(small, P14_MAX_TERM_VALUES.size()):
                    var large_terms: Array = _p14_replace_max(small_terms, P14_MAX_TERM_VALUES[large], gen)
                    _p14_record(stats, context, P14_MAX_TERM_VALUES[small], P14_MAX_TERM_VALUES[large], small_actual, PuzzleBank.rubric_rating(large_terms, rule), small_ref, _p14_ref_rating(large_terms, rule))
    return stats


## Compares one random pair. Also checks the inputs are unchanged and the ratings repeat.
func _p14_random_compare(stats: Dictionary, context: String, small: int, large: int, small_terms: Array, small_rule: Dictionary, large_terms: Array, large_rule: Dictionary) -> void:
    var before: String = var_to_str([small_terms, small_rule, large_terms, large_rule])
    var small_actual: int = PuzzleBank.rubric_rating(small_terms, small_rule)
    var large_actual: int = PuzzleBank.rubric_rating(large_terms, large_rule)
    if PuzzleBank.rubric_rating(small_terms, small_rule) != small_actual or PuzzleBank.rubric_rating(large_terms, large_rule) != large_actual:
        _p13_note(stats["immutable"], "%s: a repeated call gave a different rating" % context)
    if var_to_str([small_terms, small_rule, large_terms, large_rule]) != before:
        _p13_note(stats["immutable"], "%s: rubric_rating changed its arguments" % context)
    _p14_record(stats, context, small, large, small_actual, large_actual, _p14_ref_rating(small_terms, small_rule), _p14_ref_rating(large_terms, large_rule))
    stats["trace"].append([small_terms, small_rule, large_terms, large_rule, small_actual, large_actual])


## Random rules and terms: raises the largest term, and one random parameter when the rule has any.
func _p14_random_pairs(rule_id: String, gen: RandomNumberGenerator, per_kind: int) -> Dictionary:
    var stats: Dictionary = _p14_new_stats()
    var param_names: Array = P3_PARAM_MINIMUMS[rule_id].keys()
    for i in range(per_kind):
        var count: int = gen.randi_range(P14_MIN_COUNT, P14_MAX_COUNT)
        var rule: Dictionary = _p13_make_rule(rule_id, gen)
        var terms: Array = _p13_terms(count, _p13_pick_max_term(gen), gen)
        var larger_max: int = _p14_pick_larger(_p13_max_term(terms), P13_MAX_ABS, gen)
        var raised_terms: Array = _p14_replace_max(terms, larger_max, gen)
        _p14_random_compare(stats, "%s random max_term, %d terms" % [rule_id, count], _p13_max_term(terms), larger_max, terms, rule, raised_terms, rule)
        if param_names.is_empty():
            continue
        var varied: String = param_names[gen.randi_range(0, param_names.size() - 1)]
        var raised_rule: Dictionary = rule.duplicate()
        raised_rule[varied] = _p14_pick_larger(int(rule[varied]), P13_MAX_PARAM, gen)
        _p14_random_compare(stats, "%s random %s, %d terms" % [rule_id, varied, count], int(rule[varied]), int(raised_rule[varied]), terms, rule, terms, raised_rule)
    return stats


## Hand-computed pairs: [label, small terms, small rule, large terms, large rule, small d, large d].
func _p14_literal_pairs() -> Array:
    return [
        ["add n 5 to 6", [1, 2, 3, 4, 5], {"id": "add", "n": 5}, [1, 2, 3, 4, 5], {"id": "add", "n": 6}, 1, 2],
        ["add n 3 to 3", [1, 2, 3, 4, 5], {"id": "add", "n": 3}, [1, 2, 3, 4, 5], {"id": "add", "n": 3}, 1, 1],
        ["add n 10 to 11", [10, 20, 30, 40, 50], {"id": "add", "n": 10}, [10, 20, 30, 40, 50], {"id": "add", "n": 11}, 2, 6],
        ["add max_term 99 to 100", [1, 2, 3, 99, 5], {"id": "add", "n": 2}, [1, 2, 3, 100, 5], {"id": "add", "n": 2}, 1, 2],
        ["add max_term 499 to 500", [2, 4, 6, 8, 499], {"id": "add", "n": 2}, [2, 4, 6, 8, 500], {"id": "add", "n": 2}, 2, 2],
        ["add max_term 500 to 501", [2, 4, 6, 8, 500], {"id": "add", "n": 2}, [2, 4, 6, 8, 501], {"id": "add", "n": 2}, 2, 6],
        ["sub max_term 100 to 501", [100, 90, 80, 70, 60], {"id": "sub", "n": 10}, [501, 90, 80, 70, 60], {"id": "sub", "n": 10}, 3, 7],
        ["mul n 3 to 4", [1, 2, 3, 4, 5], {"id": "mul", "n": 3}, [1, 2, 3, 4, 5], {"id": "mul", "n": 4}, 5, 9],
        ["div n 5 to 6, 4 terms", [1, 2, 3, 4], {"id": "div", "n": 5}, [1, 2, 3, 4], {"id": "div", "n": 6}, 10, 11],
        ["square max_term 125 replaces 25, 4 terms", [4, 9, 16, 25], {"id": "square"}, [4, 9, 16, 125], {"id": "square"}, 10, 11],
        ["cube max_term 99 to 100", [1, 2, 3, 4, 99], {"id": "cube"}, [1, 2, 3, 4, 100], {"id": "cube"}, 13, 14],
        ["fibonacci max_term 0 to 1000000", [0, 0, 0, 0, 0], {"id": "fibonacci"}, [0, 0, 0, 0, 1000000], {"id": "fibonacci"}, 9, 10],
        ["mul_add n 9 to 10", [1, 2, 3, 4, 5], {"id": "mul_add", "m": 2, "n": 9}, [1, 2, 3, 4, 5], {"id": "mul_add", "m": 2, "n": 10}, 14, 18],
        ["mul_add m 2 to 3", [1, 2, 3, 4, 5], {"id": "mul_add", "m": 2, "n": 1}, [1, 2, 3, 4, 5], {"id": "mul_add", "m": 3, "n": 1}, 13, 17],
        ["alt_add x 9 to 10", [1, 2, 3, 4, 5], {"id": "alt_add", "x": 9, "y": 1}, [1, 2, 3, 4, 5], {"id": "alt_add", "x": 10, "y": 1}, 14, 18],
        ["alt_add y 9 to 10", [1, 2, 3, 4, 5], {"id": "alt_add", "x": 1, "y": 9}, [1, 2, 3, 4, 5], {"id": "alt_add", "x": 1, "y": 10}, 14, 18],
        ["growing_add first 5 to 6", [1, 2, 3, 4, 5], {"id": "growing_add", "first": 5, "delta": 1}, [1, 2, 3, 4, 5], {"id": "growing_add", "first": 6, "delta": 1}, 17, 18],
    ]


func _p14_literal_checks() -> void:
    var problems: Array[String] = []
    var strict_expected: int = 0
    var strict_actual: int = 0
    var pairs: Array = _p14_literal_pairs()
    for entry in pairs:
        var small_actual: int = PuzzleBank.rubric_rating(entry[1], entry[2])
        var large_actual: int = PuzzleBank.rubric_rating(entry[3], entry[4])
        if small_actual != int(entry[5]) or large_actual != int(entry[6]):
            _p13_note(problems, "%s: expected %d -> %d, got %d -> %d" % [entry[0], int(entry[5]), int(entry[6]), small_actual, large_actual])
        if large_actual < small_actual:
            _p13_note(problems, "%s: rating fell from %d to %d" % [entry[0], small_actual, large_actual])
        if int(entry[6]) > int(entry[5]):
            strict_expected += 1
        if large_actual > small_actual:
            strict_actual += 1
    if strict_actual != strict_expected or strict_expected < P14_MIN_LITERAL_STRICT:
        _p13_note(problems, "strictly increasing pairs: %d actual, %d expected, at least %d required" % [strict_actual, strict_expected, P14_MIN_LITERAL_STRICT])
    _p14_report("hand-computed pairs", problems, pairs.size())


func _p14_report(family: String, problems: Array[String], cases: int) -> void:
    check("Property 14 %s (%d cases)" % [family, cases], problems.is_empty(), "; ".join(problems))


## Runs the random pairs for every rule on two generators with one seed and compares them.
func _p14_repeatability_checks() -> void:
    var first_gen := RandomNumberGenerator.new()
    var second_gen := RandomNumberGenerator.new()
    first_gen.seed = TEST_SEED + 1400
    second_gen.seed = TEST_SEED + 1400
    var first_trace: Array = []
    var second_trace: Array = []
    for rule_id in P3_RULE_IDS:
        first_trace.append_array(_p14_random_pairs(rule_id, first_gen, P14_REPEAT_PER_RULE)["trace"])
        second_trace.append_array(_p14_random_pairs(rule_id, second_gen, P14_REPEAT_PER_RULE)["trace"])
    check("Property 14 seeded generation and ratings repeat (%d comparisons)" % first_trace.size(), not first_trace.is_empty() and var_to_str(first_trace) == var_to_str(second_trace))


func test_property_14_rubric_monotonicity() -> void:
    var started: int = Time.get_ticks_msec()
    var gen := RandomNumberGenerator.new()
    gen.seed = TEST_SEED + 14
    _p14_literal_checks()
    var total_comparisons: int = 0
    var total_strict: int = 0
    for rule_id in P3_RULE_IDS:
        var has_params: bool = not (P3_PARAM_MINIMUMS[rule_id] as Dictionary).is_empty()
        var param_stats: Dictionary = _p14_parameter_sweep(rule_id, gen)
        var term_stats: Dictionary = _p14_max_term_sweep(rule_id, gen)
        var random_stats: Dictionary = _p14_random_pairs(rule_id, gen, P14_RANDOM_PER_RULE)
        var all_stats: Array = [param_stats, term_stats, random_stats]
        var comparisons: int = 0
        var reference_problems: Array[String] = []
        var immutable_problems: Array[String] = []
        for stats in all_stats:
            comparisons += int(stats["comparisons"])
            total_strict += int(stats["strict"])
            reference_problems.append_array(stats["reference"])
            immutable_problems.append_array(stats["immutable"])
        total_comparisons += comparisons
        if has_params:
            _p14_report("%s: raising a parameter never lowers the rating" % rule_id, param_stats["relation"], int(param_stats["comparisons"]))
        _p14_report("%s: raising the largest term never lowers the rating" % rule_id, term_stats["relation"], int(term_stats["comparisons"]))
        _p14_report("%s: random pairs never lower the rating" % rule_id, random_stats["relation"], int(random_stats["comparisons"]))
        _p14_report("%s: sweep and random ratings equal the reference rubric" % rule_id, reference_problems, comparisons)
        _p14_report("%s: arguments unchanged and ratings repeat" % rule_id, immutable_problems, int(random_stats["comparisons"]))
        var vacuity: Array[String] = []
        if has_params and int(param_stats["comparisons"]) < P14_MIN_PARAM_COMPARISONS:
            vacuity.append("only %d parameter comparisons" % int(param_stats["comparisons"]))
        if has_params and int(param_stats["strict"]) < 1:
            vacuity.append("no parameter comparison raised the rating")
        if int(term_stats["comparisons"]) < P14_MIN_TERM_COMPARISONS:
            vacuity.append("only %d max_term comparisons" % int(term_stats["comparisons"]))
        if int(term_stats["strict"]) < 1:
            vacuity.append("no max_term comparison raised the rating")
        if int(random_stats["comparisons"]) < P14_RANDOM_PER_RULE * (2 if has_params else 1):
            vacuity.append("only %d random comparisons" % int(random_stats["comparisons"]))
        if int(random_stats["strict"]) < 1:
            vacuity.append("no random comparison raised the rating")
        _p14_report("%s: comparisons are enough and some are strictly increasing" % rule_id, vacuity, comparisons)
    var totals: Array[String] = []
    if total_strict < P14_MIN_TOTAL_STRICT:
        totals.append("only %d strictly increasing comparisons, at least %d required" % [total_strict, P14_MIN_TOTAL_STRICT])
    _p14_report("total strictly increasing comparisons (of %d)" % total_comparisons, totals, total_strict)
    _p14_repeatability_checks()
    print("Property 14 comparisons %d, strictly increasing %d, elapsed %d ms" % [total_comparisons, total_strict, Time.get_ticks_msec() - started])


## Property 15: the number of displayed terms affects only the Length modifier.
## For one rule, one set of parameters and one max_term, a 4-term array is rated exactly 1 higher
## than an array with 5, 6, 7 or 8 terms, and the 5, 6, 7 and 8-term arrays are rated the same.
## Only terms.size() varies. Terms are appended with absolute values at most max_term, so
## max_term and every threshold stay the same. Expected values come from the Property 13
## reference rubric (written from the design tables) and from hand-computed literal cases.
## rule.n and the other rule parameters are parameters. They never change with the term count.
## **Validates: Requirements 2.10**
const P15_BASE_COUNT: int = 4
const P15_MAX_COUNT: int = 8
const P15_RANDOM_PER_RULE: int = 300
const P15_REPEAT_PER_RULE: int = 30
const P15_PARAM_PICKS: Array[int] = [1, 2, 3, 4, 5, 6, 9, 10, 11, 50, 500, 1000]
const P15_MAX_TERM_PICKS: Array[int] = [0, 1, 2, 99, 100, 101, 498, 499, 500, 501, 502, 1000, 999999, 1000000]
const P15_EXTENSION_KINDS: int = 5
const P15_MIN_PER_COUNT: int = 300
const P15_MIN_TOTAL_DIFF_ONE: int = 40000
const P15_MIN_LITERAL_CASES: int = 25
const P15_TIERS_PER_RULE := {
    "add": [1, 5],
    "sub": [1, 5],
    "mul": [5, 9],
    "div": [5, 9],
    "square": [9],
    "cube": [13],
    "fibonacci": [9],
    "growing_add": [17],
    "mul_add": [13, 17],
    "alt_add": [13, 17],
}


## Reference rating from the Property 13 reference helpers (tier base plus modifiers).
func _p15_ref_rating(terms: Array, rule: Dictionary) -> int:
    var max_term: int = _p13_max_term(terms)
    return _p13_ref_tier(rule["id"], rule, max_term) + _p13_ref_modifier_total(rule, max_term, terms.size())


func _p15_new_stats() -> Dictionary:
    var per_count: Dictionary = {}
    var relation_by_count: Dictionary = {}
    for extra in range(1, P15_MAX_COUNT - P15_BASE_COUNT + 1):
        per_count[extra] = 0
        relation_by_count[extra] = [] as Array[String]
    return {
        "groups": 0,
        "fresh_groups": 0,
        "pairs": 0,
        "diff_one": 0,
        "per_count": per_count,
        "relation_by_count": relation_by_count,
        "relation": [] as Array[String],
        "equal": [] as Array[String],
        "reference": [] as Array[String],
        "generator": [] as Array[String],
        "immutable": [] as Array[String],
        "base_ratings": {},
        "tiers": {},
        "trace": [],
    }


## Parameter values to cross: fixed picks plus every RUBRIC_* parameter threshold and its neighbours.
func _p15_param_picks() -> Array[int]:
    var picks: Array[int] = []
    for value in P15_PARAM_PICKS:
        picks.append(value)
    var thresholds: Array[int] = [
        PuzzleBank.RUBRIC_ADD_SUB_MAX_STEP,
        PuzzleBank.RUBRIC_MUL_DIV_SPLIT,
        PuzzleBank.RUBRIC_MUL_ADD_ADVANCED_M,
        PuzzleBank.RUBRIC_MUL_ADD_ADVANCED_MAX_N,
        PuzzleBank.RUBRIC_ALT_ADD_ADVANCED_MAX,
        PuzzleBank.RUBRIC_PARAM_MIN,
        PuzzleBank.MAX_PARAM,
    ]
    for threshold in thresholds:
        for offset in [-1, 0, 1]:
            var value: int = clampi(threshold + offset, 1, PuzzleBank.MAX_PARAM)
            if not picks.has(value):
                picks.append(value)
    return picks


## max_term values to cross: fixed picks plus every RUBRIC_* term threshold and its neighbours.
func _p15_max_term_values() -> Array[int]:
    var values: Array[int] = []
    for value in P15_MAX_TERM_PICKS:
        values.append(value)
    var thresholds: Array[int] = [PuzzleBank.RUBRIC_ADD_SUB_MAX_TERM, PuzzleBank.RUBRIC_SIZE_MIN_TERM]
    for threshold in thresholds:
        for offset in [-1, 0, 1]:
            var value: int = clampi(threshold + offset, 0, PuzzleBank.MAX_ABS_VALUE)
            if not values.has(value):
                values.append(value)
    if not values.has(PuzzleBank.MAX_ABS_VALUE):
        values.append(PuzzleBank.MAX_ABS_VALUE)
    return values


## `count` terms to append. Every absolute value is at most max_term. Kinds 0 to 3 are fixed
## (all max_term, all -max_term, all zero, a mix), other kinds are random.
func _p15_appended(kind: int, count: int, max_term: int, gen: RandomNumberGenerator) -> Array:
    var appended: Array = []
    for i in range(count):
        match kind:
            0:
                appended.append(max_term)
            1:
                appended.append(-max_term)
            2:
                appended.append(0)
            3:
                appended.append([max_term, -max_term, 0, mini(1, max_term)][i % 4])
            _:
                match gen.randi_range(0, 3):
                    0:
                        appended.append(max_term)
                    1:
                        appended.append(-max_term)
                    2:
                        appended.append(0)
                    _:
                        appended.append(gen.randi_range(-max_term, max_term))
    return appended


## Checks one 4-term base against the same array with 1, 2, 3 and 4 appended terms.
## Only the size changes: the rule, its parameters and max_term are the same on every call.
func _p15_check_group(stats: Dictionary, source: String, base: Array, appended: Array, rule: Dictionary, max_term: int) -> void:
    var before: String = var_to_str([base, appended, rule])
    var label: String = "%s %s" % [source, var_to_str(rule)]
    stats["groups"] += 1
    if base.size() != P15_BASE_COUNT or _p13_max_term(base) != max_term:
        _p13_note(stats["generator"], "%s: base is not 4 terms with max_term %d: %s" % [label, max_term, str(base)])
    if appended.size() != P15_MAX_COUNT - P15_BASE_COUNT:
        _p13_note(stats["generator"], "%s: expected 4 appended terms, got %s" % [label, str(appended)])
    for value in appended:
        if absi(int(value)) > max_term:
            _p13_note(stats["generator"], "%s: appended term %d is larger than max_term %d" % [label, int(value), max_term])
    var base_actual: int = PuzzleBank.rubric_rating(base, rule)
    var base_ref: int = _p15_ref_rating(base, rule)
    stats["base_ratings"][base_actual] = true
    stats["tiers"][_p13_ref_tier(rule["id"], rule, max_term)] = true
    if PuzzleBank.rubric_rating(base, rule) != base_actual:
        _p13_note(stats["immutable"], "%s: a repeated call on the 4-term array gave a different rating" % label)
    if base_actual != base_ref:
        _p13_note(stats["reference"], "%s: 4 terms gave %d, reference %d, terms %s" % [label, base_actual, base_ref, str(base)])
    var actuals: Array[int] = []
    for extra in range(1, P15_MAX_COUNT - P15_BASE_COUNT + 1):
        var extended: Array = base.duplicate()
        extended.append_array(appended.slice(0, extra))
        if extended.size() != P15_BASE_COUNT + extra or _p13_max_term(extended) != max_term or extended.slice(0, P15_BASE_COUNT) != base:
            _p13_note(stats["generator"], "%s: appending %d terms changed more than the size: %s" % [label, extra, str(extended)])
        var actual: int = PuzzleBank.rubric_rating(extended, rule)
        var ref_rating: int = _p15_ref_rating(extended, rule)
        stats["per_count"][extra] += 1
        if PuzzleBank.rubric_rating(extended, rule) != actual:
            _p13_note(stats["immutable"], "%s: a repeated call with %d terms gave a different rating" % [label, extended.size()])
        if actual < 1 or actual != base_actual - 1:
            var problem: String = "%s: 4 terms gave %d, 4 + %d terms gave %d, expected %d, terms %s" % [label, base_actual, extra, actual, base_actual - 1, str(extended)]
            _p13_note(stats["relation"], problem)
            _p13_note(stats["relation_by_count"][extra], problem)
        else:
            stats["diff_one"] += 1
        if actual != ref_rating or base_ref - ref_rating != 1:
            _p13_note(stats["reference"], "%s: 4 + %d terms gave %d, reference %d (4 terms: reference %d), terms %s" % [label, extra, actual, ref_rating, base_ref, str(extended)])
        actuals.append(actual)
    for i in range(actuals.size()):
        for j in range(i + 1, actuals.size()):
            stats["pairs"] += 1
            if actuals[i] != actuals[j]:
                _p13_note(stats["equal"], "%s: %d terms gave %d but %d terms gave %d" % [label, P15_BASE_COUNT + 1 + i, actuals[i], P15_BASE_COUNT + 1 + j, actuals[j]])
    if var_to_str([base, appended, rule]) != before:
        _p13_note(stats["immutable"], "%s: rubric_rating changed its arguments" % label)
    stats["trace"].append([base, appended, rule, base_actual, actuals])


## Independent arrays of 4, 5, 6, 7 and 8 terms, each with largest absolute value max_term.
func _p15_check_fresh(stats: Dictionary, rule: Dictionary, max_term: int, gen: RandomNumberGenerator) -> void:
    var label: String = "fresh arrays %s max_term %d" % [var_to_str(rule), max_term]
    stats["fresh_groups"] += 1
    var four: Array = _p13_terms(P15_BASE_COUNT, max_term, gen)
    var four_actual: int = PuzzleBank.rubric_rating(four, rule)
    var first: int = -1
    for count in range(P15_BASE_COUNT + 1, P15_MAX_COUNT + 1):
        var terms: Array = _p13_terms(count, max_term, gen)
        var actual: int = PuzzleBank.rubric_rating(terms, rule)
        if actual < 1 or actual != four_actual - 1:
            var problem: String = "%s: 4 terms gave %d, %d terms gave %d, terms %s" % [label, four_actual, count, actual, str(terms)]
            _p13_note(stats["relation"], problem)
            _p13_note(stats["relation_by_count"][count - P15_BASE_COUNT], problem)
        if actual != _p15_ref_rating(terms, rule):
            _p13_note(stats["reference"], "%s: %d terms gave %d, reference %d" % [label, count, actual, _p15_ref_rating(terms, rule)])
        if count == P15_BASE_COUNT + 1:
            first = actual
        elif actual != first:
            _p13_note(stats["equal"], "%s: %d terms gave %d but 5 terms gave %d" % [label, count, actual, first])
    if four_actual != _p15_ref_rating(four, rule):
        _p13_note(stats["reference"], "%s: 4 terms gave %d, reference %d" % [label, four_actual, _p15_ref_rating(four, rule)])


## Every parameter combination crossed with every max_term value. The appended terms cycle
## through fixed and random kinds.
func _p15_sweep(stats: Dictionary, rule_id: String, gen: RandomNumberGenerator) -> void:
    var minimums: Dictionary = P3_PARAM_MINIMUMS[rule_id]
    var max_terms: Array[int] = _p15_max_term_values()
    var group: int = 0
    for params in _p14_combos(minimums, "", _p15_param_picks()):
        var rule: Dictionary = params.duplicate()
        rule["id"] = rule_id
        for max_term in max_terms:
            var base: Array = _p13_terms(P15_BASE_COUNT, max_term, gen)
            var appended: Array = _p15_appended(group % P15_EXTENSION_KINDS, P15_MAX_COUNT - P15_BASE_COUNT, max_term, gen)
            _p15_check_group(stats, "%s sweep" % rule_id, base, appended, rule, max_term)
            group += 1


func _p15_random(stats: Dictionary, rule_id: String, gen: RandomNumberGenerator, cases: int, with_fresh: bool) -> void:
    for i in range(cases):
        var rule: Dictionary = _p13_make_rule(rule_id, gen)
        var max_term: int = _p13_pick_max_term(gen)
        var base: Array = _p13_terms(P15_BASE_COUNT, max_term, gen)
        var appended: Array = _p15_appended(P15_EXTENSION_KINDS, P15_MAX_COUNT - P15_BASE_COUNT, max_term, gen)
        _p15_check_group(stats, "%s random" % rule_id, base, appended, rule, max_term)
        if with_fresh:
            _p15_check_fresh(stats, rule, max_term, gen)


## Hand-computed cases: [label, 4 terms, rule, rating of the 4 terms]. The rating with 5 to 8 terms is 1 lower.
## Each rating is tier + Size (max_term >= 100) + Parameter (largest parameter >= 6) + Length (4 terms).
func _p15_literal_cases() -> Array:
    return [
        ["add n=1, all zero", [0, 0, 0, 0], {"id": "add", "n": 1}, 2],
        ["add n=1", [1, 2, 3, 4], {"id": "add", "n": 1}, 2],
        ["add n=5, no Parameter", [0, 5, 10, 15], {"id": "add", "n": 5}, 2],
        ["add n=6, Parameter", [0, 6, 12, 18], {"id": "add", "n": 6}, 3],
        ["add n=10, max_term 500, Beginner", [10, 20, 30, 500], {"id": "add", "n": 10}, 4],
        ["add n=10, max_term 501, Easy", [10, 20, 30, 501], {"id": "add", "n": 10}, 8],
        ["add n=11, Easy", [1, 2, 3, 4], {"id": "add", "n": 11}, 7],
        ["sub n=10, max_term 100, Size", [100, 90, 80, 70], {"id": "sub", "n": 10}, 4],
        ["sub n=3, zero term", [9, 6, 3, 0], {"id": "sub", "n": 3}, 2],
        ["mul n=3", [1, 3, 9, 27], {"id": "mul", "n": 3}, 6],
        ["mul n=4, Intermediate", [1, 4, 16, 64], {"id": "mul", "n": 4}, 10],
        ["div n=6, Size and Parameter", [1296, 216, 36, 6], {"id": "div", "n": 6}, 12],
        ["square", [1, 4, 9, 16], {"id": "square"}, 10],
        ["cube", [1, 8, 27, 64], {"id": "cube"}, 14],
        ["fibonacci", [1, 1, 2, 3], {"id": "fibonacci"}, 10],
        ["fibonacci, max_term 100, Size", [0, 0, 0, 100], {"id": "fibonacci"}, 11],
        ["growing_add first=1 delta=1", [2, 3, 5, 8], {"id": "growing_add", "first": 1, "delta": 1}, 18],
        ["growing_add first=6 delta=1", [2, 3, 5, 8], {"id": "growing_add", "first": 6, "delta": 1}, 19],
        ["growing_add largest values", [1000000, 1, 2, 3], {"id": "growing_add", "first": 1000, "delta": 1000}, 20],
        ["mul_add m=2 n=9, Advanced", [1, 2, 3, 4], {"id": "mul_add", "m": 2, "n": 9}, 15],
        ["mul_add m=2 n=10, Expert", [1, 2, 3, 4], {"id": "mul_add", "m": 2, "n": 10}, 19],
        ["mul_add m=3 n=1, Expert", [1, 2, 3, 4], {"id": "mul_add", "m": 3, "n": 1}, 18],
        ["alt_add x=9 y=9, Advanced", [1, 10, 19, 28], {"id": "alt_add", "x": 9, "y": 9}, 15],
        ["alt_add x=10 y=1, Expert", [1, 11, 12, 22], {"id": "alt_add", "x": 10, "y": 1}, 19],
        ["alt_add negative terms, Size", [-100, -1, 0, 1], {"id": "alt_add", "x": 1, "y": 1}, 15],
    ]


## Terms 5 to 8 appended to a literal case: all absolute values at most max_term.
func _p15_literal_appended(max_term: int) -> Array:
    return [max_term, -max_term, 0, mini(1, max_term)]


func _p15_literal_checks() -> void:
    var problems: Array[String] = []
    var cases: Array = _p15_literal_cases()
    for entry in cases:
        var base: Array = entry[1]
        var rule: Dictionary = entry[2]
        var expected: int = int(entry[3])
        var max_term: int = _p13_max_term(base)
        var appended: Array = _p15_literal_appended(max_term)
        var before: String = var_to_str([base, rule])
        if PuzzleBank.rubric_rating(base, rule) != expected:
            _p13_note(problems, "%s: 4 terms gave %d, expected %d" % [entry[0], PuzzleBank.rubric_rating(base, rule), expected])
        if _p15_ref_rating(base, rule) != expected:
            _p13_note(problems, "%s: reference gave %d, literal %d" % [entry[0], _p15_ref_rating(base, rule), expected])
        for extra in range(1, appended.size() + 1):
            var extended: Array = base.duplicate()
            extended.append_array(appended.slice(0, extra))
            var actual: int = PuzzleBank.rubric_rating(extended, rule)
            if actual != expected - 1:
                _p13_note(problems, "%s: %d terms gave %d, expected %d" % [entry[0], extended.size(), actual, expected - 1])
        if var_to_str([base, rule]) != before:
            _p13_note(problems, "%s: rubric_rating changed its arguments" % entry[0])
    if cases.size() < P15_MIN_LITERAL_CASES:
        _p13_note(problems, "only %d hand-computed cases, at least %d required" % [cases.size(), P15_MIN_LITERAL_CASES])
    _p15_report("hand-computed cases", problems, cases.size())


## add and sub tiers read rule.n and max_term. Neither changes when only the term count changes.
## Expected ratings are written inline from the design (tier, Size, Parameter, Length).
func _p15_add_sub_checks() -> void:
    var problems: Array[String] = []
    var cases: int = 0
    var changed_by_step: int = 0
    var changed_by_term: int = 0
    for rule_id in ["add", "sub"]:
        for step in P13_GRID_STEPS:
            for max_term in P13_GRID_MAX_TERMS:
                var rule: Dictionary = {"id": rule_id, "n": step}
                var base: Array = [max_term, 0, -max_term, 0]
                var appended: Array = [-max_term, max_term, 0, max_term]
                var tier: int = 1 if (step <= 10 and max_term <= 500) else 5
                if tier == 5 and step > 10 and max_term <= 500:
                    changed_by_step += 1
                if tier == 5 and step <= 10 and max_term > 500:
                    changed_by_term += 1
                var without_length: int = tier + (1 if max_term >= 100 else 0) + (1 if step >= 6 else 0)
                for count in range(P15_BASE_COUNT, P15_MAX_COUNT + 1):
                    var terms: Array = base.duplicate()
                    terms.append_array(appended.slice(0, count - P15_BASE_COUNT))
                    var expected: int = without_length + (1 if count == P15_BASE_COUNT else 0)
                    var actual: int = PuzzleBank.rubric_rating(terms, rule)
                    cases += 1
                    if actual != expected or rule["n"] != step:
                        _p13_note(problems, "%s n=%d max_term %d, %d terms: got %d, expected %d" % [rule_id, step, max_term, count, actual, expected])
    if changed_by_step < 1 or changed_by_term < 1:
        _p13_note(problems, "tier changes seen: by rule.n %d, by max_term %d, at least 1 of each required" % [changed_by_step, changed_by_term])
    _p15_report("add and sub tier base does not depend on terms.size()", problems, cases)


func _p15_report(family: String, problems: Array[String], cases: int) -> void:
    check("Property 15 %s (%d cases)" % [family, cases], problems.is_empty(), "; ".join(problems))


## Problems with the amount of checking done for one rule. An empty list means the run was not vacuous.
func _p15_vacuity_problems(rule_id: String, stats: Dictionary) -> Array[String]:
    var problems: Array[String] = []
    for extra in range(1, P15_MAX_COUNT - P15_BASE_COUNT + 1):
        if int(stats["per_count"][extra]) < P15_MIN_PER_COUNT:
            problems.append("only %d comparisons with %d appended terms" % [int(stats["per_count"][extra]), extra])
    if int(stats["diff_one"]) < P15_MIN_PER_COUNT * (P15_MAX_COUNT - P15_BASE_COUNT):
        problems.append("only %d differences of exactly 1" % int(stats["diff_one"]))
    if int(stats["pairs"]) < 6 * P15_MIN_PER_COUNT:
        problems.append("only %d pairs of 5 to 8 term ratings compared" % int(stats["pairs"]))
    if int(stats["fresh_groups"]) < P15_RANDOM_PER_RULE:
        problems.append("only %d groups of independent arrays" % int(stats["fresh_groups"]))
    if (stats["base_ratings"] as Dictionary).size() < 2:
        problems.append("the 4-term rating never varied")
    var seen: Array = (stats["tiers"] as Dictionary).keys()
    seen.sort()
    var wanted: Array = P15_TIERS_PER_RULE[rule_id]
    if seen != wanted:
        problems.append("tier bases seen %s, expected %s" % [str(seen), str(wanted)])
    return problems


func _p15_repeatability_checks() -> void:
    var first_gen := RandomNumberGenerator.new()
    var second_gen := RandomNumberGenerator.new()
    first_gen.seed = TEST_SEED + 1500
    second_gen.seed = TEST_SEED + 1500
    var first_stats: Dictionary = _p15_new_stats()
    var second_stats: Dictionary = _p15_new_stats()
    for rule_id in P3_RULE_IDS:
        _p15_random(first_stats, rule_id, first_gen, P15_REPEAT_PER_RULE, false)
        _p15_random(second_stats, rule_id, second_gen, P15_REPEAT_PER_RULE, false)
    var first_trace: Array = first_stats["trace"]
    var second_trace: Array = second_stats["trace"]
    check("Property 15 seeded generation and ratings repeat (%d groups)" % first_trace.size(), not first_trace.is_empty() and var_to_str(first_trace) == var_to_str(second_trace))


func test_property_15_displayed_terms() -> void:
    var started: int = Time.get_ticks_msec()
    var gen := RandomNumberGenerator.new()
    gen.seed = TEST_SEED + 15
    _p15_literal_checks()
    _p15_add_sub_checks()
    var total_comparisons: int = 0
    var total_diff_one: int = 0
    var relation_by_count: Dictionary = {}
    var comparisons_by_count: Dictionary = {}
    for extra in range(1, P15_MAX_COUNT - P15_BASE_COUNT + 1):
        relation_by_count[extra] = [] as Array[String]
        comparisons_by_count[extra] = 0
    for rule_id in P3_RULE_IDS:
        var stats: Dictionary = _p15_new_stats()
        _p15_sweep(stats, rule_id, gen)
        _p15_random(stats, rule_id, gen, P15_RANDOM_PER_RULE, true)
        var comparisons: int = 0
        for extra in range(1, P15_MAX_COUNT - P15_BASE_COUNT + 1):
            comparisons += int(stats["per_count"][extra])
            comparisons_by_count[extra] += int(stats["per_count"][extra])
            relation_by_count[extra].append_array(stats["relation_by_count"][extra])
        total_comparisons += comparisons
        total_diff_one += int(stats["diff_one"])
        _p15_report("%s: 4 terms rate exactly 1 more than 5 to 8 terms" % rule_id, stats["relation"], comparisons)
        _p15_report("%s: 5, 6, 7 and 8 terms rate the same" % rule_id, stats["equal"], int(stats["pairs"]))
        _p15_report("%s: ratings equal the reference rubric" % rule_id, stats["reference"], comparisons)
        _p15_report("%s: generator keeps rule and max_term, only the size changes" % rule_id, stats["generator"], int(stats["groups"]))
        _p15_report("%s: arguments unchanged and ratings repeat" % rule_id, stats["immutable"], int(stats["groups"]))
        _p15_report("%s: comparisons are enough and differences of 1 were seen" % rule_id, _p15_vacuity_problems(rule_id, stats), int(stats["groups"]))
    for extra in range(1, P15_MAX_COUNT - P15_BASE_COUNT + 1):
        _p15_report("appending %d term(s) lowers the rating by exactly 1, all rules" % extra, relation_by_count[extra], int(comparisons_by_count[extra]))
    var totals: Array[String] = []
    if total_diff_one < P15_MIN_TOTAL_DIFF_ONE:
        totals.append("only %d differences of exactly 1, at least %d required" % [total_diff_one, P15_MIN_TOTAL_DIFF_ONE])
    _p15_report("total differences of exactly 1 (of %d comparisons)" % total_comparisons, totals, total_diff_one)
    _p15_repeatability_checks()
    print("Property 15 comparisons %d, differences of exactly 1 %d, elapsed %d ms" % [total_comparisons, total_diff_one, Time.get_ticks_msec() - started])


## Rubric example tests (task 5.17). Validates: Requirements 2.8, 2.10, 2.13.
## Every expected value below is a literal copied from design.md ("Proposed rubric constants" and
## "Worked examples"). Nothing here is computed from production code or from the Property 13 helper.
## Tier bases along the constants table, in table order, one entry per row.
const RE_TIER_ORDER: Array[int] = [1, 5, 5, 9, 9, 13, 13, 13, 17, 17, 17]
const RE_EXAMPLE_COUNT: int = 6


## The six worked examples: [label, terms, rule, tier base, Size, Parameter, Length, d].
func _re_examples() -> Array:
    return [
        ["example 1: add n=2, 5 terms", [12, 14, 16, 18, 20], {"id": "add", "n": 2}, 1, 0, 0, 0, 1],
        ["example 2: add n=7, 4 terms", [7, 14, 21, 28], {"id": "add", "n": 7}, 1, 0, 1, 1, 3],
        ["example 3: add n=11, 4 terms", [11, 22, 33, 44], {"id": "add", "n": 11}, 5, 0, 1, 1, 7],
        ["example 4: add n=10, max_term 520 above 500, 5 terms", [480, 490, 500, 510, 520], {"id": "add", "n": 10}, 5, 1, 1, 0, 7],
        ["example 5: mul n=2, 4 terms", [3, 6, 12, 24], {"id": "mul", "n": 2}, 5, 0, 0, 1, 6],
        ["example 6: growing_add first=1 delta=1, 5 terms", [2, 3, 5, 8, 12], {"id": "growing_add", "first": 1, "delta": 1}, 17, 0, 0, 0, 17],
    ]


## One representative input per row of the constants table, in table order:
## [label, terms, rule, tier base, Size, Parameter, Length, expected rating].
func _re_tier_rows() -> Array:
    return [
        ["row 1: add n=2, max_term 10 (tier 1)", [2, 4, 6, 8, 10], {"id": "add", "n": 2}, 1, 0, 0, 0, 1],
        ["row 2: add n=11 (tier 5)", [11, 22, 33, 44, 55], {"id": "add", "n": 11}, 5, 0, 1, 0, 6],
        ["row 3: mul n=2 (tier 5)", [1, 2, 4, 8, 16], {"id": "mul", "n": 2}, 5, 0, 0, 0, 5],
        ["row 4: mul n=4, 4 terms (tier 9)", [1, 4, 16, 64], {"id": "mul", "n": 4}, 9, 0, 0, 1, 10],
        ["row 5: square (tier 9)", [1, 4, 9, 16, 25], {"id": "square"}, 9, 0, 0, 0, 9],
        ["row 6: cube (tier 13)", [0, 1, 8, 27, 64], {"id": "cube"}, 13, 0, 0, 0, 13],
        ["row 7: mul_add m=2 n=1 (tier 13)", [1, 3, 7, 15, 31], {"id": "mul_add", "m": 2, "n": 1}, 13, 0, 0, 0, 13],
        ["row 8: alt_add x=2 y=3 (tier 13)", [1, 3, 6, 8, 11], {"id": "alt_add", "x": 2, "y": 3}, 13, 0, 0, 0, 13],
        ["row 9: mul_add m=3 n=1, 4 terms (tier 17)", [1, 4, 13, 40], {"id": "mul_add", "m": 3, "n": 1}, 17, 0, 0, 1, 18],
        ["row 10: alt_add x=10 y=1 (tier 17)", [1, 11, 12, 22, 23], {"id": "alt_add", "x": 10, "y": 1}, 17, 0, 1, 0, 18],
        ["row 11: growing_add first=1 delta=1 (tier 17)", [0, 1, 3, 6, 10], {"id": "growing_add", "first": 1, "delta": 1}, 17, 0, 0, 0, 17],
    ]


## Returns "" when `entry` holds: table arithmetic, the literal rating, repeatability and unchanged inputs.
func _re_problem(entry: Array) -> String:
    var terms: Array = entry[1]
    var rule: Dictionary = entry[2]
    var expected: int = int(entry[7])
    var breakdown: int = int(entry[3]) + int(entry[4]) + int(entry[5]) + int(entry[6])
    if breakdown != expected:
        return "table literals disagree: tier %d + Size %d + Parameter %d + Length %d = %d, d %d" % [entry[3], entry[4], entry[5], entry[6], breakdown, expected]
    var terms_copy: Array = terms.duplicate(true)
    var rule_copy: Dictionary = rule.duplicate(true)
    var before: String = var_to_str([terms, rule])
    var first: int = PuzzleBank.rubric_rating(terms, rule)
    var second: int = PuzzleBank.rubric_rating(terms, rule)
    if first != expected:
        return "rubric_rating gave %d, expected %d" % [first, expected]
    if second != first:
        return "second call gave %d, first gave %d" % [second, first]
    if var_to_str([terms, rule]) != before or terms != terms_copy or rule != rule_copy:
        return "rubric_rating changed its arguments"
    return ""


func test_rubric_examples() -> void:
    var examples: Array = _re_examples()
    check("Rubric examples: %d worked examples present" % examples.size(), examples.size() == RE_EXAMPLE_COUNT, "found %d" % examples.size())
    for entry in examples:
        var problem: String = _re_problem(entry)
        check("Rubric worked %s gives d = %d" % [entry[0], entry[7]], problem.is_empty(), problem)
    var rows: Array = _re_tier_rows()
    var row_tiers: Array[int] = []
    for entry in rows:
        row_tiers.append(int(entry[3]))
        var problem: String = _re_problem(entry)
        check("Rubric tier table %s gives rating %d" % [entry[0], entry[7]], problem.is_empty(), problem)
    var fibonacci: Array = ["fibonacci shares the square row (tier 9)", [1, 1, 2, 3, 5], {"id": "fibonacci"}, 9, 0, 0, 0, 9]
    var fibonacci_problem: String = _re_problem(fibonacci)
    check("Rubric tier table %s gives rating 9" % fibonacci[0], fibonacci_problem.is_empty(), fibonacci_problem)
    check("Rubric tier table has 11 rows with tier bases 1, 5, 5, 9, 9, 13, 13, 13, 17, 17, 17", row_tiers == RE_TIER_ORDER, "rows gave %s" % str(row_tiers))
    var non_decreasing: bool = RE_TIER_ORDER.size() == 11
    for i in range(1, RE_TIER_ORDER.size()):
        if RE_TIER_ORDER[i] < RE_TIER_ORDER[i - 1]:
            non_decreasing = false
    check("Rubric tier bases are non-decreasing along the table", non_decreasing, str(RE_TIER_ORDER))


func _run_release_checks() -> void:
    if not release_mode:
        skip("release checks", "not requested (use -- --release)")
        return
    # Task 6.8 replaces this placeholder with the review-record checks.
    check("release checks", false, "release checks not implemented yet (task 6.8)")
