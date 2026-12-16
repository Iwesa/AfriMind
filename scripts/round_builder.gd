extends RefCounted
## Round selection for the Number Challenge.
## Pure logic: no UI code, node references or _tr calls.
## Only the supplied RandomNumberGenerator is used, so a seed gives the same round.

const PuzzleBank = preload("res://scripts/puzzle_bank.gd")

## Result thresholds. The same for every level and not scaled to TOTAL_QUESTIONS.
const EXCELLENT_THRESHOLD: int = 8
const GOOD_THRESHOLD: int = 5


## Builds a round for a level: shuffle the level pool, take `count`, order by d.
## Returns [] for an unknown level, count < 1, a null rng or a pool smaller than count.
static func build_round(level: String, count: int, rng: RandomNumberGenerator) -> Array:
    return select_round(PuzzleBank.get_puzzles(level), count, rng)


## Selects a round from `pool` (not modified).
## 1. Fisher-Yates shuffle of a copy of the pool, using rng.randi_range.
## 2. Take the first `count` puzzles.
## 3. Order them by [d, shuffled_index] ascending, so equal d keeps shuffled order.
## Returns deep copies, distinct from each other. Returns [] when rng is null,
## count < 1 or the pool has fewer than `count` puzzles.
static func select_round(pool: Array, count: int, rng: RandomNumberGenerator) -> Array:
    if rng == null or count < 1 or pool.size() < count:
        return []
    var shuffled: Array = pool.duplicate(true)
    var i: int = shuffled.size() - 1
    while i > 0:
        var j: int = rng.randi_range(0, i)
        var swap: Variant = shuffled[i]
        shuffled[i] = shuffled[j]
        shuffled[j] = swap
        i -= 1
    var keyed: Array = []
    for index in range(count):
        var puzzle: Variant = shuffled[index]
        var rating: int = 0
        if puzzle is Dictionary:
            rating = int(puzzle.get("d", 0))
        keyed.append([rating, index, puzzle])
    keyed.sort_custom(_compare_keyed)
    var round_puzzles: Array = []
    for entry in keyed:
        round_puzzles.append(entry[2])
    return round_puzzles


static func _compare_keyed(a: Array, b: Array) -> bool:
    if a[0] != b[0]:
        return a[0] < b[0]
    return a[1] < b[1]


## True only when the puzzle has an int "a" equal to `chosen`. Never raises.
static func is_correct(puzzle: Dictionary, chosen: int) -> bool:
    if not puzzle.has("a"):
        return false
    var answer: Variant = puzzle["a"]
    if typeof(answer) != TYPE_INT:
        return false
    return answer == chosen


## Returns score + 1 for a correct choice, otherwise score unchanged.
static func score_after(score: int, puzzle: Dictionary, chosen: int) -> int:
    if is_correct(puzzle, chosen):
        return score + 1
    return score


## Returns "hint_sw" for language "sw", otherwise "hint".
## Returns "" when the key is missing or the value is not a String.
static func hint_for(puzzle: Dictionary, language: String) -> String:
    var key: String = "hint_sw" if language == "sw" else "hint"
    if not puzzle.has(key):
        return ""
    var text: Variant = puzzle[key]
    if typeof(text) != TYPE_STRING:
        return ""
    return text


## Returns the result message key for a final score. Same thresholds for every level.
static func result_message_key(score: int) -> String:
    if score >= EXCELLENT_THRESHOLD:
        return "excellent"
    if score >= GOOD_THRESHOLD:
        return "good"
    return "try_again"


## Returns a fresh round state. A new dictionary on every call.
static func new_round_state() -> Dictionary:
    return {"question_index": 0, "score": 0, "answered": false}
