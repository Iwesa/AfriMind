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


func _run_release_checks() -> void:
    if not release_mode:
        skip("release checks", "not requested (use -- --release)")
        return
    # Task 6.8 replaces this placeholder with the review-record checks.
    check("release checks", false, "release checks not implemented yet (task 6.8)")
