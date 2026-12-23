# Task 5.7 evidence: Property 6, Hint follows language

Validates: Requirements 5.7. Engine: Godot 4.8-stable (console exe, full path
`C:\Users\ProH\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe`).

## Property wording (design.md)

"For any puzzle, `hint_for(puzzle, "sw")` equals `hint_sw` and `hint_for(puzzle, "en")` equals `hint`."

Edge cases named by the spec (design.md, verification note 4): any language other than "sw" gives the
English `hint`; a missing key or a value that is not a String gives "".

## Change

Only `tests/run_tests.gd`: registration line `test_property_6_hint_language()` and the new
`_p6_expected_hint` and `test_property_6_hint_language` functions. No production code changed.

## Commands (stdout and stderr redirected separately, exit code read from the process)

- `godot --path . --headless --script res://tests/run_tests.gd`: exit 0, stderr 0 bytes.
  Summary line: `passed 67, failed 0, skipped 11`.
- `godot --path . --headless --quit`: exit 0, stderr 0 bytes, stdout only the engine banner.

## Property 6 checks (all PASS)

- hint_for returns hint_sw for "sw" and hint for "en" (370 calls on 185 puzzles: 10 real, 75 synthetic, 100 generated with unique hints; seeded rng 20261216).
- Real and different-text puzzles present (generator not vacuous).
- Fixed examples for sw and en.
- 12 other language values (including "", "EN", "SW", "sw ", "sw-KE") give the English hint.
- Missing key and non-String values (int, float, bool, null, Array, Dictionary, Vector2) give "", and the other language is unaffected.
- An empty String hint is returned as "".
- Input not modified and repeat calls equal, on every call.

Expected values come from the puzzle keys directly (`_p6_expected_hint` and literal strings), not from hint_for.

## Skips (not passes): 11

10 SKIP for Property 1 and 2 real-bank checks (bank has fewer than TOTAL_QUESTIONS puzzles per level, task 6) and
1 SKIP "release checks" (not requested). Gate 2 stays open while the bank is incomplete.

## Fault injection on scripts/round_builder.gd (each run in full, file restored after each, try/finally)

Baseline before mutations: passed 67, failed 0.

| Mutation of hint_for | Result |
|---|---|
| languages swapped | exit 1, 6 Property 6 FAIL |
| always "hint" | exit 1, 4 FAIL |
| always "hint_sw" | exit 1, 5 FAIL |
| wrong key "hint_swa" | exit 1, 3 FAIL |
| `language == "en"` test instead of "sw" | exit 1, 1 FAIL |
| missing key returns "x" | exit 1, 1 FAIL |
| non-String value returned via str() | exit 1, 1 FAIL |
| language compared with to_lower() | exit 1, 1 FAIL |
| language compared with begins_with("sw") | exit 1, 1 FAIL |
| random wrong choice (non-deterministic) | exit 1, 2 FAIL |
| writes to the input puzzle | exit 1, 2 FAIL |
| `has(key)` check removed | NOT killed (exit 0, 67 pass), see below |

No non-Property-6 test failed under any mutation. After all runs: 67 passed, 0 failed, and
`git diff -- scripts` empty.

Equivalent mutant: with the `has(key)` check removed, `puzzle[key]` on a missing key prints an engine error to
stderr (1738 bytes) and returns null, which the String check then turns into "". The return values are identical,
so the return-value test cannot kill it. The runner does not inspect stderr. Reported, not changed.

## Not run

No device, emulator, Android export or UI play-through (not part of this task).
