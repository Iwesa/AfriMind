extends RefCounted
## Puzzle data for the Number Challenge: bank, rules and math, validation, near-duplicate and hint checks, and the v2 rating rubric.
## Static constants only. No UI code, node references or _tr calls.

const LEVELS: Array[String] = ["beginner", "easy", "intermediate", "advanced", "expert"]
const PUZZLES_PER_LEVEL := 15
const MIN_TERMS := 4
const MAX_TERMS := 8
# Puzzle-level minimum of displayed terms for rules whose pattern needs more than MIN_TERMS values
# to be visible (v2). Other rules use MIN_TERMS. Only validate_puzzle checks this (TOO_FEW_TERMS).
const MIN_TERMS_BY_RULE := {
    "alt_add": 5,
    "growing_add": 5,
    "mul_add": 5,
}
# Near-duplicate detection (v2): shortest shared run of values that makes two puzzles near-duplicates.
const NEAR_DUPLICATE_MIN_RUN := 4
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
const ERR_TOO_MANY_PUZZLES := "TOO_MANY_PUZZLES"
const ERR_TOO_FEW_TERMS := "TOO_FEW_TERMS"
const ERR_NEAR_DUPLICATE := "NEAR_DUPLICATE"
const ERR_BAD_BANK := "BAD_BANK"

# Level -> Array of puzzles: PUZZLES_PER_LEVEL per level, 75 in total.
# Each puzzle's d is its v2 rubric rating (checked by tests/run_tests.gd).
# Changing a puzzle or a rubric constant is governed by design.md, "Rubric change control".
const BANK := {
    "beginner": [
        {"q": "2, 4, 6, 8, ?", "terms": [2, 4, 6, 8], "a": 10, "o": [10, 11, 15, 20], "hint": "Add 2 each time.", "hint_sw": "Ongeza 2 kila mara.", "d": 1, "rule": {"id": "add", "n": 2}},
        {"q": "5, 10, 15, 20, ?", "terms": [5, 10, 15, 20], "a": 25, "o": [22, 24, 25, 35], "hint": "Add 5 each time.", "hint_sw": "Ongeza 5 kila mara.", "d": 2, "rule": {"id": "add", "n": 5}},
        {"q": "100, 90, 80, 70, ?", "terms": [100, 90, 80, 70], "a": 60, "o": [50, 57, 59, 60], "hint": "Subtract 10 each time.", "hint_sw": "Punguza 10 kila mara.", "d": 1, "rule": {"id": "sub", "n": 10}},
        {"q": "2, 5, 8, 11, ?", "terms": [2, 5, 8, 11], "a": 14, "o": [14, 15, 19, 24], "hint": "Add 3 each time.", "hint_sw": "Ongeza 3 kila mara.", "d": 1, "rule": {"id": "add", "n": 3}},
        {"q": "7, 14, 21, 28, ?", "terms": [7, 14, 21, 28], "a": 35, "o": [35, 36, 42, 45], "hint": "Add 7 each time.", "hint_sw": "Ongeza 7 kila mara.", "d": 3, "rule": {"id": "add", "n": 7}},
        {"q": "3, 7, 11, 15, 19, ?", "terms": [3, 7, 11, 15, 19], "a": 23, "o": [13, 18, 22, 23], "hint": "Add 4 each time.", "hint_sw": "Ongeza 4 kila mara.", "d": 2, "rule": {"id": "add", "n": 4}},
        {"q": "30, 27, 24, 21, 18, 15, ?", "terms": [30, 27, 24, 21, 18, 15], "a": 12, "o": [2, 7, 10, 12], "hint": "Subtract 3 each time.", "hint_sw": "Punguza 3 kila mara.", "d": 1, "rule": {"id": "sub", "n": 3}},
        {"q": "27, 25, 23, 21, 19, 17, 15, ?", "terms": [27, 25, 23, 21, 19, 17, 15], "a": 13, "o": [3, 12, 13, 14], "hint": "Subtract 2 each time.", "hint_sw": "Punguza 2 kila mara.", "d": 1, "rule": {"id": "sub", "n": 2}},
        {"q": "40, 36, 32, 28, ?", "terms": [40, 36, 32, 28], "a": 24, "o": [21, 24, 25, 34], "hint": "Subtract 4 each time.", "hint_sw": "Punguza 4 kila mara.", "d": 2, "rule": {"id": "sub", "n": 4}},
        {"q": "4, 10, 16, 22, 28, ?", "terms": [4, 10, 16, 22, 28], "a": 34, "o": [32, 33, 34, 44], "hint": "Add 6 each time.", "hint_sw": "Ongeza 6 kila mara.", "d": 3, "rule": {"id": "add", "n": 6}},
        {"q": "120, 115, 110, 105, 100, ?", "terms": [120, 115, 110, 105, 100], "a": 95, "o": [75, 95, 96, 97], "hint": "Subtract 5 each time.", "hint_sw": "Punguza 5 kila mara.", "d": 2, "rule": {"id": "sub", "n": 5}},
        {"q": "62, 56, 50, 44, ?", "terms": [62, 56, 50, 44], "a": 38, "o": [37, 38, 39, 48], "hint": "Each number is 6 less than the one before.", "hint_sw": "Punguza 6 kila mara.", "d": 3, "rule": {"id": "sub", "n": 6}},
        {"q": "112, 116, 120, 124, ?", "terms": [112, 116, 120, 124], "a": 128, "o": [126, 127, 128, 138], "hint": "Add 4 each time.", "hint_sw": "Ongeza 4 kila mara.", "d": 3, "rule": {"id": "add", "n": 4}},
        {"q": "150, 159, 168, 177, ?", "terms": [150, 159, 168, 177], "a": 186, "o": [183, 186, 195, 196], "hint": "Add 9 each time.", "hint_sw": "Ongeza 9 kila mara.", "d": 4, "rule": {"id": "add", "n": 9}},
        {"q": "150, 170, 190, 210, ?", "terms": [150, 170, 190, 210], "a": 230, "o": [230, 231, 232, 250], "hint": "Add 20 each time.", "hint_sw": "Ongeza 20 kila mara.", "d": 2, "rule": {"id": "add", "n": 20}},
    ],
    "easy": [
        {"q": "3, 6, 12, 24, ?", "terms": [3, 6, 12, 24], "a": 48, "o": [36, 48, 50, 58], "hint": "Multiply by 2 each time.", "hint_sw": "Zidisha kwa 2 kila mara.", "d": 6, "rule": {"id": "mul", "n": 2}},
        {"q": "64, 32, 16, 8, ?", "terms": [64, 32, 16, 8], "a": 4, "o": [2, 3, 4, 5], "hint": "Divide by 2 each time.", "hint_sw": "Gawanya kwa 2 kila mara.", "d": 5, "rule": {"id": "div", "n": 2}},
        {"q": "1, 3, 9, 27, 81, ?", "terms": [1, 3, 9, 27, 81], "a": 243, "o": [243, 244, 246, 253], "hint": "Multiply by 3 each time.", "hint_sw": "Zidisha kwa 3 kila mara.", "d": 7, "rule": {"id": "mul", "n": 3}},
        {"q": "5, 10, 20, 40, 80, ?", "terms": [5, 10, 20, 40, 80], "a": 160, "o": [120, 158, 160, 162], "hint": "Multiply by 2 each time.", "hint_sw": "Zidisha kwa 2 kila mara.", "d": 6, "rule": {"id": "mul", "n": 2}},
        {"q": "9, 18, 36, 72, ?", "terms": [9, 18, 36, 72], "a": 144, "o": [144, 145, 146, 154], "hint": "Multiply by 2 each time.", "hint_sw": "Zidisha kwa 2 kila mara.", "d": 7, "rule": {"id": "mul", "n": 2}},
        {"q": "1, 1, 2, 3, 5, ?", "terms": [1, 1, 2, 3, 5], "a": 8, "o": [6, 8, 9, 10], "hint": "Add the previous two numbers.", "hint_sw": "Jumlisha namba mbili zilizotangulia.", "d": 5, "rule": {"id": "fibonacci"}},
        {"q": "1, 4, 9, 16, ?", "terms": [1, 4, 9, 16], "a": 25, "o": [15, 22, 24, 25], "hint": "These are square numbers.", "hint_sw": "Hizi ni namba za mraba.", "d": 6, "rule": {"id": "square"}},
        {"q": "5, 17, 29, 41, 53, ?", "terms": [5, 17, 29, 41, 53], "a": 65, "o": [65, 66, 75, 77], "hint": "Add 12 each time.", "hint_sw": "Ongeza 12 kila mara.", "d": 7, "rule": {"id": "add", "n": 12}},
        {"q": "12, 27, 42, 57, ?", "terms": [12, 27, 42, 57], "a": 72, "o": [71, 72, 77, 82], "hint": "Add 15 each time.", "hint_sw": "Ongeza 15 kila mara.", "d": 7, "rule": {"id": "add", "n": 15}},
        {"q": "90, 77, 64, 51, ?", "terms": [90, 77, 64, 51], "a": 38, "o": [28, 37, 38, 39], "hint": "Each number is 13 less than the one before.", "hint_sw": "Punguza 13 kila mara.", "d": 7, "rule": {"id": "sub", "n": 13}},
        {"q": "110, 135, 160, 185, 210, ?", "terms": [110, 135, 160, 185, 210], "a": 235, "o": [235, 236, 245, 260], "hint": "Add 25 each time.", "hint_sw": "Ongeza 25 kila mara.", "d": 8, "rule": {"id": "add", "n": 25}},
        {"q": "4, 12, 36, 108, ?", "terms": [4, 12, 36, 108], "a": 324, "o": [314, 324, 325, 327], "hint": "Multiply by 3 each time.", "hint_sw": "Zidisha kwa 3 kila mara.", "d": 7, "rule": {"id": "mul", "n": 3}},
        {"q": "400, 385, 370, 355, ?", "terms": [400, 385, 370, 355], "a": 340, "o": [320, 325, 335, 340], "hint": "Subtract 15 each time.", "hint_sw": "Punguza 15 kila mara.", "d": 7, "rule": {"id": "sub", "n": 15}},
        {"q": "640, 632, 624, 616, ?", "terms": [640, 632, 624, 616], "a": 608, "o": [598, 600, 607, 608], "hint": "Subtract 8 each time.", "hint_sw": "Punguza 8 kila mara.", "d": 8, "rule": {"id": "sub", "n": 8}},
        {"q": "120, 134, 148, 162, ?", "terms": [120, 134, 148, 162], "a": 176, "o": [156, 173, 175, 176], "hint": "Add 14 each time.", "hint_sw": "Ongeza 14 kila mara.", "d": 8, "rule": {"id": "add", "n": 14}},
    ],
    "intermediate": [
        {"q": "1, 4, 16, 64, ?", "terms": [1, 4, 16, 64], "a": 256, "o": [240, 256, 257, 276], "hint": "Each number is 4 times the one before.", "hint_sw": "Kila namba ni mara 4 ya namba iliyotangulia.", "d": 11, "rule": {"id": "mul", "n": 4}},
        {"q": "1250, 250, 50, 10, ?", "terms": [1250, 250, 50, 10], "a": 2, "o": [1, 2, 4, 7], "hint": "Divide by 5 each time.", "hint_sw": "Gawanya kwa 5 kila mara.", "d": 9, "rule": {"id": "div", "n": 5}},
        {"q": "2592, 432, 72, 12, ?", "terms": [2592, 432, 72, 12], "a": 2, "o": [2, 3, 4, 6], "hint": "Each number is the one before divided by 6.", "hint_sw": "Kila namba ni namba iliyotangulia ikigawanywa kwa 6.", "d": 10, "rule": {"id": "div", "n": 6}},
        {"q": "9, 16, 25, 36, ?", "terms": [9, 16, 25, 36], "a": 49, "o": [49, 51, 56, 59], "hint": "These are square numbers.", "hint_sw": "Hizi ni namba za mraba.", "d": 10, "rule": {"id": "square"}},
        {"q": "25, 36, 49, 64, ?", "terms": [25, 36, 49, 64], "a": 81, "o": [61, 79, 80, 81], "hint": "Each number is a whole number multiplied by itself.", "hint_sw": "Kila namba ni namba nzima iliyozidishwa kwa yenyewe.", "d": 10, "rule": {"id": "square"}},
        {"q": "81, 100, 121, 144, ?", "terms": [81, 100, 121, 144], "a": 169, "o": [168, 169, 179, 182], "hint": "Look for square numbers: a number times itself.", "hint_sw": "Tafuta namba za mraba: namba mara yenyewe.", "d": 11, "rule": {"id": "square"}},
        {"q": "1, 8, 27, 64, ?", "terms": [1, 8, 27, 64], "a": 125, "o": [115, 122, 125, 126], "hint": "These are cube numbers: a whole number times itself, then times itself again.", "hint_sw": "Hizi ni namba za mchemraba: namba nzima mara yenyewe, kisha mara yenyewe tena.", "d": 11, "rule": {"id": "cube"}},
        {"q": "3, 4, 7, 11, 18, 29, ?", "terms": [3, 4, 7, 11, 18, 29], "a": 47, "o": [37, 45, 46, 47], "hint": "Each number is the sum of the two numbers before it.", "hint_sw": "Kila namba ni jumla ya namba mbili zilizo kabla yake.", "d": 10, "rule": {"id": "fibonacci"}},
        {"q": "6, 7, 13, 20, ?", "terms": [6, 7, 13, 20], "a": 33, "o": [33, 35, 38, 43], "hint": "Add the last two numbers to get the next one.", "hint_sw": "Jumlisha namba mbili za mwisho ili kupata inayofuata.", "d": 10, "rule": {"id": "fibonacci"}},
        {"q": "3, 4, 6, 9, 13, ?", "terms": [3, 4, 6, 9, 13], "a": 18, "o": [18, 19, 21, 28], "hint": "The added amount starts at 1 and grows by 1 each time.", "hint_sw": "Kiasi kinachoongezwa huanza na 1, kisha huongezeka kwa 1 kila mara.", "d": 9, "rule": {"id": "growing_add", "first": 1, "delta": 1}},
        {"q": "5, 7, 10, 12, 15, 17, ?", "terms": [5, 7, 10, 12, 15, 17], "a": 20, "o": [18, 19, 20, 30], "hint": "Add 2, then add 3, and keep taking turns.", "hint_sw": "Ongeza 2, kisha ongeza 3, na endelea kupokezana.", "d": 9, "rule": {"id": "alt_add", "x": 2, "y": 3}},
        {"q": "10, 14, 15, 19, 20, 24, 25, 29, ?", "terms": [10, 14, 15, 19, 20, 24, 25, 29], "a": 30, "o": [27, 28, 30, 40], "hint": "The amount added switches between 4 and 1, starting with 4.", "hint_sw": "Kiasi kinachoongezwa hubadilishana kati ya 4 na 1, kuanzia na 4.", "d": 9, "rule": {"id": "alt_add", "x": 4, "y": 1}},
        {"q": "12, 17, 20, 25, 28, 33, ?", "terms": [12, 17, 20, 25, 28, 33], "a": 36, "o": [26, 34, 35, 36], "hint": "Start by adding 5, then add 3, and repeat.", "hint_sw": "Anza kwa kuongeza 5, kisha ongeza 3, kisha rudia.", "d": 10, "rule": {"id": "alt_add", "x": 5, "y": 3}},
        {"q": "30, 37, 39, 46, 48, ?", "terms": [30, 37, 39, 46, 48], "a": 55, "o": [45, 54, 55, 56], "hint": "Two different amounts are added in turn: 7 and 2.", "hint_sw": "Namba mbili tofauti huongezwa kwa zamu: 7 na 2.", "d": 11, "rule": {"id": "alt_add", "x": 7, "y": 2}},
        {"q": "40, 49, 54, 63, 68, ?", "terms": [40, 49, 54, 63, 68], "a": 77, "o": [67, 73, 76, 77], "hint": "The steps go up by 9, then by 5, over and over.", "hint_sw": "Hatua hupanda kwa 9, kisha kwa 5, tena na tena.", "d": 11, "rule": {"id": "alt_add", "x": 9, "y": 5}},
    ],
    "advanced": [
        {"q": "3, 12, 48, 192, ?", "terms": [3, 12, 48, 192], "a": 768, "o": [668, 720, 764, 768], "hint": "Multiply by 4 each time.", "hint_sw": "Zidisha kwa 4 kila mara.", "d": 15, "rule": {"id": "mul", "n": 4}},
        {"q": "1, 5, 25, 125, 625, ?", "terms": [1, 5, 25, 125, 625], "a": 3125, "o": [3000, 3025, 3124, 3125], "hint": "Each number is 5 times the one before.", "hint_sw": "Kila namba ni mara 5 ya namba iliyotangulia.", "d": 15, "rule": {"id": "mul", "n": 5}},
        {"q": "3, 18, 108, 648, ?", "terms": [3, 18, 108, 648], "a": 3888, "o": [3688, 3780, 3885, 3888], "hint": "Multiply by 6 each time.", "hint_sw": "Zidisha kwa 6 kila mara.", "d": 16, "rule": {"id": "mul", "n": 6}},
        {"q": "125, 216, 343, 512, ?", "terms": [125, 216, 343, 512], "a": 729, "o": [681, 728, 729, 749], "hint": "Think of cube numbers. For example, 2 times 2 times 2 is 8.", "hint_sw": "Fikiria namba za mchemraba. Kwa mfano, 2 mara 2 mara 2 ni 8.", "d": 15, "rule": {"id": "cube"}},
        {"q": "729, 1000, 1331, 1728, ?", "terms": [729, 1000, 1331, 1728], "a": 2197, "o": [2097, 2196, 2197, 2210], "hint": "Each number is a whole number cubed (times itself three times).", "hint_sw": "Kila namba ni namba nzima iliyozidishwa yenyewe mara tatu: namba mara namba mara namba.", "d": 15, "rule": {"id": "cube"}},
        {"q": "3, 5, 9, 15, 23, 33, ?", "terms": [3, 5, 9, 15, 23, 33], "a": 45, "o": [35, 45, 47, 48], "hint": "The amount added starts at 2 and grows by 2 each time.", "hint_sw": "Kiasi kinachoongezwa huanza na 2, kisha huongezeka kwa 2 kila mara.", "d": 14, "rule": {"id": "growing_add", "first": 2, "delta": 2}},
        {"q": "1, 4, 8, 13, 19, 26, 34, ?", "terms": [1, 4, 8, 13, 19, 26, 34], "a": 43, "o": [41, 43, 45, 53], "hint": "The first step adds 3, and each step adds 1 more than the step before.", "hint_sw": "Hatua ya kwanza huongeza 3, na kila hatua huongeza 1 zaidi ya hatua iliyotangulia.", "d": 14, "rule": {"id": "growing_add", "first": 3, "delta": 1}},
        {"q": "15, 22, 32, 45, 61, ?", "terms": [15, 22, 32, 45, 61], "a": 80, "o": [70, 75, 77, 80], "hint": "The gaps between numbers begin at 7 and grow by 3 each time.", "hint_sw": "Mapengo kati ya namba huanza na 7 na huongezeka kwa 3 kila mara.", "d": 14, "rule": {"id": "growing_add", "first": 7, "delta": 3}},
        {"q": "3, 7, 15, 31, 63, ?", "terms": [3, 7, 15, 31, 63], "a": 127, "o": [117, 127, 128, 132], "hint": "Multiply by 2, then add 1.", "hint_sw": "Zidisha kwa 2, kisha ongeza 1.", "d": 15, "rule": {"id": "mul_add", "m": 2, "n": 1}},
        {"q": "2, 9, 23, 51, 107, ?", "terms": [2, 9, 23, 51, 107], "a": 219, "o": [209, 219, 220, 224], "hint": "Multiply by 2 and then add 5 to get the next number.", "hint_sw": "Zidisha kwa 2 kisha ongeza 5 ili kupata namba inayofuata.", "d": 15, "rule": {"id": "mul_add", "m": 2, "n": 5}},
        {"q": "5, 17, 41, 89, 185, ?", "terms": [5, 17, 41, 89, 185], "a": 377, "o": [377, 382, 384, 387], "hint": "Multiply the last number by 2, then add 7.", "hint_sw": "Zidisha namba ya mwisho kwa 2, kisha ongeza 7.", "d": 16, "rule": {"id": "mul_add", "m": 2, "n": 7}},
        {"q": "20, 49, 107, 223, 455, ?", "terms": [20, 49, 107, 223, 455], "a": 919, "o": [919, 922, 928, 929], "hint": "Each time, multiply by 2, then add 9.", "hint_sw": "Kila mara, zidisha kwa 2, kisha ongeza 9.", "d": 16, "rule": {"id": "mul_add", "m": 2, "n": 9}},
        {"q": "10, 22, 27, 39, 44, ?", "terms": [10, 22, 27, 39, 44], "a": 56, "o": [46, 49, 56, 58], "hint": "Add 12, then add 5, and repeat.", "hint_sw": "Ongeza 12, kisha ongeza 5, kisha rudia.", "d": 15, "rule": {"id": "alt_add", "x": 12, "y": 5}},
        {"q": "85, 89, 104, 108, 123, ?", "terms": [85, 89, 104, 108, 123], "a": 127, "o": [122, 126, 127, 147], "hint": "The added amount switches between 4 and 15, starting with 4.", "hint_sw": "Kiasi kinachoongezwa hubadilishana kati ya 4 na 15, kuanzia na 4.", "d": 16, "rule": {"id": "alt_add", "x": 4, "y": 15}},
        {"q": "30, 50, 57, 77, 84, ?", "terms": [30, 50, 57, 77, 84], "a": 104, "o": [104, 106, 109, 124], "hint": "Take turns adding 20 and 7.", "hint_sw": "Ongeza 20 na 7 kwa zamu.", "d": 16, "rule": {"id": "alt_add", "x": 20, "y": 7}},
    ],
    "expert": [
        {"q": "5, 10, 20, 35, 55, ?", "terms": [5, 10, 20, 35, 55], "a": 80, "o": [80, 81, 85, 90], "hint": "The amount added starts at 5 and grows by 5 each time.", "hint_sw": "Kiasi kinachoongezwa huanza na 5, kisha huongezeka kwa 5 kila mara.", "d": 17, "rule": {"id": "growing_add", "first": 5, "delta": 5}},
        {"q": "4, 6, 13, 25, 42, ?", "terms": [4, 6, 13, 25, 42], "a": 64, "o": [64, 65, 66, 74], "hint": "The first step adds 2, and each step adds 5 more than the step before.", "hint_sw": "Hatua ya kwanza huongeza 2, na kila hatua huongeza 5 zaidi ya hatua iliyotangulia.", "d": 18, "rule": {"id": "growing_add", "first": 2, "delta": 5}},
        {"q": "5, 8, 21, 44, 77, ?", "terms": [5, 8, 21, 44, 77], "a": 120, "o": [115, 120, 121, 130], "hint": "Start by adding 3. Each new step adds 10 more than the last one.", "hint_sw": "Anza kwa kuongeza 3. Kila hatua mpya huongeza 10 zaidi ya iliyotangulia.", "d": 18, "rule": {"id": "growing_add", "first": 3, "delta": 10}},
        {"q": "8, 11, 21, 38, 62, ?", "terms": [8, 11, 21, 38, 62], "a": 93, "o": [73, 91, 93, 95], "hint": "Start by adding 3. Each new step adds 7 more than the last one.", "hint_sw": "Anza kwa kuongeza 3. Kila hatua mpya huongeza 7 zaidi ya iliyotangulia.", "d": 19, "rule": {"id": "growing_add", "first": 3, "delta": 7}},
        {"q": "50, 56, 67, 83, 104, ?", "terms": [50, 56, 67, 83, 104], "a": 130, "o": [110, 125, 128, 130], "hint": "The amount added starts at 6, then goes up by 5 each step.", "hint_sw": "Kiasi kinachoongezwa huanza na 6, kisha hupanda kwa 5 kila hatua.", "d": 19, "rule": {"id": "growing_add", "first": 6, "delta": 5}},
        {"q": "70, 79, 96, 121, 154, ?", "terms": [70, 79, 96, 121, 154], "a": 195, "o": [195, 196, 197, 205], "hint": "First add 9. Then the added amount rises by 8 each time.", "hint_sw": "Kwanza ongeza 9. Kisha kiasi kinachoongezwa hupanda kwa 8 kila mara.", "d": 20, "rule": {"id": "growing_add", "first": 9, "delta": 8}},
        {"q": "5, 20, 50, 110, 230, ?", "terms": [5, 20, 50, 110, 230], "a": 470, "o": [470, 471, 475, 480], "hint": "Multiply by 2, then add 10 to get the next number.", "hint_sw": "Zidisha kwa 2, kisha ongeza 10 ili kupata namba inayofuata.", "d": 18, "rule": {"id": "mul_add", "m": 2, "n": 10}},
        {"q": "0, 10, 50, 210, 850, ?", "terms": [0, 10, 50, 210, 850], "a": 3410, "o": [3400, 3409, 3410, 3411], "hint": "Multiply by 4, then add 10 each time.", "hint_sw": "Zidisha kwa 4, kisha ongeza 10 kila mara.", "d": 18, "rule": {"id": "mul_add", "m": 4, "n": 10}},
        {"q": "2, 7, 22, 67, 202, ?", "terms": [2, 7, 22, 67, 202], "a": 607, "o": [597, 606, 607, 608], "hint": "Multiply by 3, then add 1.", "hint_sw": "Zidisha kwa 3, kisha ongeza 1.", "d": 19, "rule": {"id": "mul_add", "m": 3, "n": 1}},
        {"q": "2, 16, 58, 184, 562, ?", "terms": [2, 16, 58, 184, 562], "a": 1696, "o": [1686, 1691, 1696, 1697], "hint": "Multiply by 3, then add 10 each time.", "hint_sw": "Zidisha kwa 3, kisha ongeza 10 kila mara.", "d": 19, "rule": {"id": "mul_add", "m": 3, "n": 10}},
        {"q": "1, 7, 37, 187, 937, ?", "terms": [1, 7, 37, 187, 937], "a": 4687, "o": [4677, 4683, 4685, 4687], "hint": "Multiply by 5, then add 2 to get the next number.", "hint_sw": "Zidisha kwa 5, kisha ongeza 2 ili kupata namba inayofuata.", "d": 19, "rule": {"id": "mul_add", "m": 5, "n": 2}},
        {"q": "3, 16, 42, 94, 198, ?", "terms": [3, 16, 42, 94, 198], "a": 406, "o": [396, 406, 407, 408], "hint": "Multiply by 2, then add 10 each time.", "hint_sw": "Zidisha kwa 2, kisha ongeza 10 kila mara.", "d": 19, "rule": {"id": "mul_add", "m": 2, "n": 10}},
        {"q": "10, 20, 40, 50, 70, ?", "terms": [10, 20, 40, 50, 70], "a": 80, "o": [60, 77, 79, 80], "hint": "Add 10, then add 20, and repeat.", "hint_sw": "Ongeza 10, kisha ongeza 20, kisha rudia.", "d": 17, "rule": {"id": "alt_add", "x": 10, "y": 20}},
        {"q": "20, 50, 60, 90, 100, ?", "terms": [20, 50, 60, 90, 100], "a": 130, "o": [125, 130, 131, 140], "hint": "Take turns adding 30 and 10.", "hint_sw": "Ongeza 30 na 10 kwa zamu.", "d": 18, "rule": {"id": "alt_add", "x": 30, "y": 10}},
        {"q": "90, 101, 119, 130, 148, ?", "terms": [90, 101, 119, 130, 148], "a": 159, "o": [156, 159, 160, 179], "hint": "Add 11, then 18, then 11 again, taking turns.", "hint_sw": "Ongeza 11, kisha 18, kisha 11 tena, kwa kupokezana.", "d": 20, "rule": {"id": "alt_add", "x": 11, "y": 18}},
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
    # 2. Shape of terms and structure of rule are checked independently (v2), so one never
    # hides the other. Each error is reported once.
    var terms_well_formed := false
    if terms_is_array:
        var shape_errors := _check_terms_shape(puzzle["terms"])
        terms_well_formed = shape_errors.is_empty()
        for err in shape_errors:
            errors.append(_with_level(err, level))
    var rule_is_dict := puzzle.has("rule") and typeof(puzzle["rule"]) == TYPE_DICTIONARY
    var rule_well_formed := false
    if rule_is_dict:
        var structure_errors := _check_rule_structure(puzzle["rule"])
        rule_well_formed = structure_errors.is_empty()
        for err in structure_errors:
            errors.append(_with_level(err, level))

    # 3. Math, only when both the shape and the structure are clean.
    if terms_well_formed and rule_well_formed:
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

    # 3b. Minimum displayed terms for rules that need a visible pattern (v2). The math above still ran.
    if terms_well_formed and rule_well_formed:
        var rule_id: String = puzzle["rule"]["id"]
        var shown_terms: Array = puzzle["terms"]
        if MIN_TERMS_BY_RULE.has(rule_id) and shown_terms.size() < int(MIN_TERMS_BY_RULE[rule_id]):
            errors.append(_make_puzzle_error(ERR_TOO_FEW_TERMS, level, "terms", "Rule '%s' needs at least %d displayed terms." % [rule_id, int(MIN_TERMS_BY_RULE[rule_id])]))

    # 4. Options.
    if puzzle.has("o") and typeof(puzzle["o"]) == TYPE_ARRAY:
        _check_options(puzzle, level, errors)

    # 5. Rating band.
    if level != "":
        if not RATING_BANDS.has(level):
            errors.append(_make_puzzle_error(ERR_UNKNOWN_LEVEL, level, "level", "Unknown level '%s'." % level))
        elif puzzle.has("d") and typeof(puzzle["d"]) == TYPE_INT:
            var band: Array = RATING_BANDS[level]
            var rating: int = puzzle["d"]
            if rating < int(band[0]) or rating > int(band[1]):
                errors.append(_make_puzzle_error(ERR_RATING_OUT_OF_BAND, level, "d", "Rating %d is outside [%d, %d]." % [rating, int(band[0]), int(band[1])]))

    # 6. Hints.
    # A hint that is not a non-empty string (not a String, empty, or whitespace only) is BAD_HINT only.
    for hint_key in ["hint", "hint_sw"]:
        if puzzle.has(hint_key):
            if typeof(puzzle[hint_key]) != TYPE_STRING:
                errors.append(_make_puzzle_error(ERR_BAD_HINT, level, hint_key, "Hint '%s' must be a non-empty string." % hint_key))
            else:
                var text: String = puzzle[hint_key]
                if text.strip_edges().is_empty():
                    errors.append(_make_puzzle_error(ERR_BAD_HINT, level, hint_key, "Hint '%s' is empty." % hint_key))

    # 7. Display text, compared as a string only.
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
## Each level must hold min_per_level to max_per_level puzzles. The defaults make the count
## exact (PUZZLES_PER_LEVEL). Fixtures of other sizes pass both counts.
static func validate_bank(bank: Dictionary = BANK, min_per_level: int = PUZZLES_PER_LEVEL, max_per_level: int = PUZZLES_PER_LEVEL) -> Array[Dictionary]:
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
        if pool.size() > max_per_level:
            errors.append(_make_puzzle_error(ERR_TOO_MANY_PUZZLES, level, "bank", "Level '%s' has %d puzzles, allows %d." % [level, pool.size(), max_per_level]))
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
    errors.append_array(_near_duplicate_errors(bank))
    return errors


# ---------------------------------------------------------------------------
# Near-duplicate detection (v2). Read-only. A puzzle whose terms or rule are invalid is skipped,
# because it already has other errors. See design.md, "Near-duplicate detection (v2)".
# ---------------------------------------------------------------------------

## The terms followed by the computed next term, or [] when the puzzle cannot be read.
static func _extended_chain(puzzle: Dictionary) -> Array:
    var terms: Variant = puzzle.get("terms")
    var rule: Variant = puzzle.get("rule")
    if typeof(terms) != TYPE_ARRAY or typeof(rule) != TYPE_DICTIONARY:
        return []
    var term_list: Array = terms
    var rule_dict: Dictionary = rule
    if not check_terms_follow_rule(term_list, rule_dict).is_empty():
        return []
    var step := compute_next_term(term_list, rule_dict)
    if not step["ok"]:
        return []
    var chain: Array = term_list.duplicate()
    chain.append(step["value"])
    return chain


## Length of the longest run of consecutive equal values that `first` and `second` share.
static func _longest_common_run(first: Array, second: Array) -> int:
    var best := 0
    for i in range(first.size()):
        for j in range(second.size()):
            var length := 0
            while i + length < first.size() and j + length < second.size() and first[i + length] == second[j + length]:
                length += 1
            best = maxi(best, length)
    return best


## First differences of a list of terms.
static func _differences(terms: Array) -> Array:
    var diffs: Array = []
    for i in range(1, terms.size()):
        diffs.append(int(terms[i]) - int(terms[i - 1]))
    return diffs


## True when `shorter` appears as a contiguous run inside `longer`.
static func _contains_run(longer: Array, shorter: Array) -> bool:
    if shorter.is_empty() or shorter.size() > longer.size():
        return false
    for start in range(longer.size() - shorter.size() + 1):
        var matches := true
        for k in range(shorter.size()):
            if longer[start + k] != shorter[k]:
                matches = false
                break
        if matches:
            return true
    return false


## Number of distinct values in a list.
static func _distinct_count(values: Array) -> int:
    var seen: Dictionary = {}
    for value in values:
        seen[value] = true
    return seen.size()


## True when one puzzle is `mul` with factor n, the other is `div` with the same n, and the
## first term of the mul puzzle and the last term of the div puzzle divide one another (both non-zero).
static func _is_scaled_mirror(first: Dictionary, second: Dictionary) -> bool:
    var rule_a: Dictionary = first["rule"]
    var rule_b: Dictionary = second["rule"]
    var mul_puzzle := first
    var div_puzzle := second
    if rule_a["id"] == "div" and rule_b["id"] == "mul":
        mul_puzzle = second
        div_puzzle = first
    elif not (rule_a["id"] == "mul" and rule_b["id"] == "div"):
        return false
    var mul_rule: Dictionary = mul_puzzle["rule"]
    var div_rule: Dictionary = div_puzzle["rule"]
    if int(mul_rule["n"]) != int(div_rule["n"]):
        return false
    var mul_terms: Array = mul_puzzle["terms"]
    var div_terms: Array = div_puzzle["terms"]
    var x := absi(int(mul_terms[0]))
    var y := absi(int(div_terms[div_terms.size() - 1]))
    if x == 0 or y == 0:
        return false
    return y % x == 0 or x % y == 0


## Reason text when entries `earlier` and `later` (dictionaries with level, index, puzzle, chain)
## are near-duplicates, or "" when they are not. Signatures are tried in the order of the design table.
static func _near_duplicate_reason(earlier: Dictionary, later: Dictionary) -> String:
    var chain_a: Array = earlier["chain"]
    var chain_b: Array = later["chain"]
    var run := _longest_common_run(chain_a, chain_b)
    if run >= NEAR_DUPLICATE_MIN_RUN:
        return "shared run of %d values" % run
    var reversed_b := chain_b.duplicate()
    reversed_b.reverse()
    run = _longest_common_run(chain_a, reversed_b)
    if run >= NEAR_DUPLICATE_MIN_RUN:
        return "reversed shared run of %d values" % run
    if earlier["level"] != later["level"]:
        return ""
    var puzzle_a: Dictionary = earlier["puzzle"]
    var puzzle_b: Dictionary = later["puzzle"]
    var diffs_a := _differences(puzzle_a["terms"])
    var diffs_b := _differences(puzzle_b["terms"])
    var shorter := diffs_a if diffs_a.size() <= diffs_b.size() else diffs_b
    var longer := diffs_b if diffs_a.size() <= diffs_b.size() else diffs_a
    if _distinct_count(shorter) >= 2 and _contains_run(longer, shorter):
        return "same differences %s" % str(shorter)
    if _is_scaled_mirror(puzzle_a, puzzle_b):
        return "scaled mirror of a mul and a div puzzle"
    return ""


## NEAR_DUPLICATE errors for a whole bank. Pairs are visited in bank order (levels in LEVELS
## order, then by index) and at most one error is reported per pair, on the later puzzle.
## A pair of the same level with equal terms is DUPLICATE_TERMS and is not reported here.
static func _near_duplicate_errors(bank: Dictionary) -> Array[Dictionary]:
    var errors: Array[Dictionary] = []
    var entries: Array[Dictionary] = []
    for level in LEVELS:
        if not bank.has(level) or typeof(bank[level]) != TYPE_ARRAY:
            continue
        var pool: Array = bank[level]
        for i in range(pool.size()):
            if typeof(pool[i]) != TYPE_DICTIONARY:
                continue
            var puzzle: Dictionary = pool[i]
            var chain := _extended_chain(puzzle)
            if chain.is_empty():
                continue
            entries.append({"level": level, "index": i, "puzzle": puzzle, "chain": chain})
    for later_pos in range(entries.size()):
        var later := entries[later_pos]
        for earlier_pos in range(later_pos):
            var earlier := entries[earlier_pos]
            if earlier["level"] == later["level"] and earlier["puzzle"]["terms"] == later["puzzle"]["terms"]:
                continue
            var reason := _near_duplicate_reason(earlier, later)
            if reason != "":
                var err := _make_puzzle_error(ERR_NEAR_DUPLICATE, later["level"], "terms", "Near-duplicate of %s[%d]: %s." % [earlier["level"], int(earlier["index"]), reason])
                err["index"] = int(later["index"])
                errors.append(err)
    return errors

# ---------------------------------------------------------------------------
# Part 3b: hint lint (warnings only, never validation errors).
# ---------------------------------------------------------------------------
# Hint lint warning codes. These are not validation errors, so they are not named ERR_*.
const WARN_HINT_CONTAINS_ANSWER := "HINT_CONTAINS_ANSWER"
const WARN_HINT_MISSING_PARAM := "HINT_MISSING_PARAM"
# Rule parameters a reader needs to see in a hint, in the order they are checked.
const HINT_PARAM_NAMES: Array[String] = ["n", "first", "delta", "m", "x", "y"]
# Minus signs read by the sign rule: hyphen-minus U+002D and minus sign U+2212.
const MINUS_HYPHEN := 45
const MINUS_UNICODE := 8722
# Levels at which an approved Family_Nudge replaces the parameter check (design.md, "Hint lint policy v2").
const NUDGE_LEVELS: Array[String] = ["advanced", "expert"]
# Approved Family_Nudges by rule id and hint field. The Kiswahili phrases are pending
# native-speaker review. A change here is a change to the approved table in design.md.
const FAMILY_NUDGES := {
    "mul": {
        "hint": "multiply by the same number each time",
        "hint_sw": "zidisha kwa namba ileile kila mara",
    },
    "mul_add": {
        "hint": "multiply, then add the same amount each time",
        "hint_sw": "zidisha, kisha ongeza kiasi kilekile kila mara",
    },
    "alt_add": {
        "hint": "two numbers are added in turn",
        "hint_sw": "namba mbili huongezwa kwa zamu",
    },
    "growing_add": {
        "hint": "look at how the gaps between the numbers grow",
        "hint_sw": "angalia jinsi mapengo kati ya namba yanavyoongezeka",
    },
}

## True when `text` contains `value` as a standalone number.
## A standalone number is a maximal run of ASCII digits, so 48 matches "make 48" and "48."
## but not "148" or "480". Leading zeros are ignored ("048" is 48).
## Sign: a run is negative only when it is directly preceded by "-" (U+002D) or "−" (U+2212)
## and that minus sign is not preceded by a digit or letter. So -5 matches "-5" and "is −5",
## a positive 5 does not match "-5", and "10-5" or "3-5" read as 5 with no sign.
## Negative zero counts as zero.
static func _text_has_number(text: String, value: int) -> bool:
    return _count_number(text, value) > 0


## Number of standalone occurrences of `value` in `text`, with the sign rule above.
static func _count_number(text: String, value: int) -> int:
    var target := str(absi(value))
    var want_negative := value < 0
    var length := text.length()
    var found := 0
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
        if start >= 1 and (text.unicode_at(start - 1) == MINUS_HYPHEN or text.unicode_at(start - 1) == MINUS_UNICODE):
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
            found += 1
    return found

## Number of hint parameters of `rule` (integers named in HINT_PARAM_NAMES) whose value is `value`.
static func _count_params_equal(rule: Variant, value: int) -> int:
    if typeof(rule) != TYPE_DICTIONARY:
        return 0
    var matches := 0
    for param in HINT_PARAM_NAMES:
        var item: Variant = (rule as Dictionary).get(param)
        if typeof(item) == TYPE_INT and int(item) == value:
            matches += 1
    return matches


## Lowercase, every run of whitespace as one space, no leading or trailing space.
static func _normalize_hint_text(text: String) -> String:
    var folded := text.to_lower().replace("\t", " ").replace("\n", " ").replace("\r", " ")
    while folded.contains("  "):
        folded = folded.replace("  ", " ")
    return folded.strip_edges()


## True when `text` contains the approved Family_Nudge for the rule id in the language of `field`.
static func _has_family_nudge(text: String, rule: Dictionary, field: String) -> bool:
    var rule_id: Variant = rule.get("id")
    if typeof(rule_id) != TYPE_STRING or not FAMILY_NUDGES.has(rule_id):
        return false
    var phrase := _normalize_hint_text(str(FAMILY_NUDGES[rule_id][field]))
    return _normalize_hint_text(text).contains(phrase)


## Hint warnings for one puzzle (codes HINT_*). [] means no warnings.
## Tolerant and read-only: checks it cannot do (missing or wrong-typed `a`, `rule`, parameters
## or hint) are skipped, and a hint that is not a String, is empty or is whitespace only is
## left to validate_puzzle (BAD_HINT). The stored hint is never trimmed or rewritten.
## v2: `level` "advanced" or "expert" lets a hint pass the parameter check with the approved
## Family_Nudge of the rule. Any other value (including "" and unknown) requires every parameter.
## A parameter equal to the answer is allowed to appear as often as there are such parameters.
static func lint_hints(puzzle: Dictionary, level: String = "") -> Array[Dictionary]:
    var warnings: Array[Dictionary] = []
    var answer: Variant = puzzle.get("a")
    var rule: Variant = puzzle.get("rule")
    for field in ["hint", "hint_sw"]:
        var text: Variant = puzzle.get(field)
        if typeof(text) != TYPE_STRING or (text as String).strip_edges().is_empty():
            continue
        if typeof(answer) == TYPE_INT:
            var allowed := _count_params_equal(rule, int(answer))
            if _count_number(text, int(answer)) > allowed:
                warnings.append(_make_puzzle_error(WARN_HINT_CONTAINS_ANSWER, "", field, "The %s contains the answer %d." % [field, answer]))
        if typeof(rule) != TYPE_DICTIONARY:
            continue
        if NUDGE_LEVELS.has(level) and _has_family_nudge(text, rule, field):
            continue
        for param in HINT_PARAM_NAMES:
            var value: Variant = rule.get(param)
            if typeof(value) == TYPE_INT and not _text_has_number(text, value):
                warnings.append(_make_puzzle_error(WARN_HINT_MISSING_PARAM, "", field, "The %s does not show the rule parameter %s = %d." % [field, param, value]))
    return warnings

# ---------------------------------------------------------------------------
# Part 3c: difficulty-rating rubric v2 (design.md, "Rubric v2").
# d = tier_base + modifiers (Messy parameter, Large answer, Non-round answer).
# These constants are FROZEN when task 6.11 completes and may change only under
# "Rubric change control" in design.md.
# rule.n, rule.m, rule.x, rule.y, rule.first and rule.delta are rule parameters,
# never term counts. The rating never reads terms.size(), a, q, o, hint or hint_sw.
# ---------------------------------------------------------------------------
const RUBRIC_TIER_BEGINNER := 1  # add or sub with a small or round step and terms up to 500
const RUBRIC_TIER_EASY := 5  # other add or sub, mul or div by 2 or 3, canonical fibonacci and square
const RUBRIC_TIER_INTERMEDIATE := 9  # mul by 4 or more with a small answer, div by 4 or more, other fibonacci and square, canonical cube, small alt_add, growing_add 1,1
const RUBRIC_TIER_ADVANCED := 13  # other cube, mul by 4 or more with a large answer, small mul_add, alt_add with one large step, growing_add with delta 1 to 4
const RUBRIC_TIER_EXPERT := 17  # larger mul_add, alt_add with two large steps, growing_add with delta 5 or more
const RUBRIC_ROUND := 10  # a value is round when it is a multiple of this
const RUBRIC_ADD_SUB_MAX_STEP := 10  # add or sub: a step up to this is small
const RUBRIC_ADD_SUB_MAX_ROUND_STEP := 50  # add or sub: a round step up to this is also Beginner
const RUBRIC_ADD_SUB_MAX_TERM := 500  # add or sub: max_term at most this for the Beginner tier
const RUBRIC_MUL_DIV_SPLIT := 4  # mul or div: rule.n at least this is not Easy
const RUBRIC_MUL_INTERMEDIATE_MAX_NEXT := 500  # mul with n at least 4: abs(next) up to this is Intermediate
const RUBRIC_MUL_ADD_ADVANCED_M := 2  # mul_add: Advanced needs rule.m equal to this
const RUBRIC_MUL_ADD_ADVANCED_MAX_N := 9  # mul_add: Advanced needs rule.n at most this
const RUBRIC_ALT_ADD_SMALL_MAX := 9  # alt_add: a step up to this is small
const RUBRIC_GROWING_ADD_ADVANCED_MAX_DELTA := 4  # growing_add: Advanced needs rule.delta at most this
const RUBRIC_MESSY_MIN := 6  # Messy parameter modifier: a parameter at least this and not round
const RUBRIC_LARGE_ANSWER_MIN := 100  # Large answer modifier: abs(next) at least this
const RUBRIC_NON_ROUND_MIN := 20  # Non-round answer modifier: abs(next) at least this and not round






## Rubric rating d for terms and rule, or -1 when it cannot be rated.
## -1 is returned when the terms are malformed, the rule id is unknown, a parameter is missing,
## extra, non-integer or out of range, a term breaks the rule, or the next term cannot be
## computed (inexact div, square or cube start that is not a perfect power, result too large).
## Reads only `terms`, `rule` and the next term computed from them. Accepts 4 to 8 terms for
## every rule: the per-rule minimum is the validator's TOO_FEW_TERMS, not a rating rule.
## Read-only: nothing is modified, and the same input always gives the same result.
static func rubric_rating(terms: Array, rule: Dictionary) -> int:
    if not check_terms_follow_rule(terms, rule).is_empty():
        return -1
    var step := compute_next_term(terms, rule)
    if not step["ok"]:
        return -1
    var next: int = step["value"]
    var rule_id: String = rule["id"]
    var max_term := 0
    for item in terms:
        max_term = maxi(max_term, absi(int(item)))
    var rating := _rubric_tier_base(rule_id, rule, terms, max_term, next)
    if _rubric_messy_parameter(rule_id, rule):
        rating += 1
    if absi(next) >= RUBRIC_LARGE_ANSWER_MIN:
        rating += 1
    if absi(next) >= RUBRIC_NON_ROUND_MIN and absi(next) % RUBRIC_ROUND != 0:
        rating += 1
    return rating






## True when some parameter of the rule is at least RUBRIC_MESSY_MIN and not round.
static func _rubric_messy_parameter(rule_id: String, rule: Dictionary) -> bool:
    var spec: Dictionary = RULES[rule_id]
    for param in spec.keys():
        var value: int = rule[param]
        if value >= RUBRIC_MESSY_MIN and value % RUBRIC_ROUND != 0:
            return true
    return false






## Tier base for a validated rule that its terms follow. `rule` has every parameter of
## `rule_id` as an int, `terms` has 4 to 8 integers and `next` is the computed next term.
static func _rubric_tier_base(rule_id: String, rule: Dictionary, terms: Array, max_term: int, next: int) -> int:
    match rule_id:
        "add", "sub":
            var step: int = rule["n"]
            var small_or_round := step <= RUBRIC_ADD_SUB_MAX_STEP or (step % RUBRIC_ROUND == 0 and step <= RUBRIC_ADD_SUB_MAX_ROUND_STEP)
            if max_term <= RUBRIC_ADD_SUB_MAX_TERM and small_or_round:
                return RUBRIC_TIER_BEGINNER
            return RUBRIC_TIER_EASY
        "mul":
            if int(rule["n"]) < RUBRIC_MUL_DIV_SPLIT:
                return RUBRIC_TIER_EASY
            if absi(next) <= RUBRIC_MUL_INTERMEDIATE_MAX_NEXT:
                return RUBRIC_TIER_INTERMEDIATE
            return RUBRIC_TIER_ADVANCED
        "div":
            if int(rule["n"]) < RUBRIC_MUL_DIV_SPLIT:
                return RUBRIC_TIER_EASY
            return RUBRIC_TIER_INTERMEDIATE
        "fibonacci":
            var first := int(terms[0])
            var second := int(terms[1])
            if (first == 1 and second == 1) or (first == 0 and second == 1):
                return RUBRIC_TIER_EASY
            return RUBRIC_TIER_INTERMEDIATE
        "square":
            if int(terms[0]) == 1:
                return RUBRIC_TIER_EASY
            return RUBRIC_TIER_INTERMEDIATE
        "cube":
            if int(terms[0]) == 1:
                return RUBRIC_TIER_INTERMEDIATE
            return RUBRIC_TIER_ADVANCED
        "alt_add":
            var large_steps := 0
            if int(rule["x"]) > RUBRIC_ALT_ADD_SMALL_MAX:
                large_steps += 1
            if int(rule["y"]) > RUBRIC_ALT_ADD_SMALL_MAX:
                large_steps += 1
            if large_steps == 0:
                return RUBRIC_TIER_INTERMEDIATE
            if large_steps == 1:
                return RUBRIC_TIER_ADVANCED
            return RUBRIC_TIER_EXPERT
        "growing_add":
            if int(rule["first"]) == 1 and int(rule["delta"]) == 1:
                return RUBRIC_TIER_INTERMEDIATE
            if int(rule["delta"]) <= RUBRIC_GROWING_ADD_ADVANCED_MAX_DELTA:
                return RUBRIC_TIER_ADVANCED
            return RUBRIC_TIER_EXPERT
        "mul_add":
            if int(rule["m"]) == RUBRIC_MUL_ADD_ADVANCED_M and int(rule["n"]) <= RUBRIC_MUL_ADD_ADVANCED_MAX_N:
                return RUBRIC_TIER_ADVANCED
            return RUBRIC_TIER_EXPERT
    return RUBRIC_TIER_EXPERT
