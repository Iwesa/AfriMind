# Task 8.3 evidence: Property 9, missing localization key falls back to the key

Test-only task. No production file was changed. No UI wiring. Task 8.4 not started.

## Source references

- tasks.md line 161: "8.3 Write property test for missing-key fallback. Property 9. Validates: Requirements 7.5".
- design.md line 523 (Property 9): for any generated string that is not a key in the active Language's dictionary, `_tr` returns that same string. Line 571: "`_tr` returns the key text (existing behavior)".
- requirements.md 7.5: if a localization key is missing for the active Language, the AfriMind shows the key text instead of an empty label.
- scripts/main.gd line 51 `func _tr(key: String) -> String`, last line `return words[language].get(key, key)`.

## Expected behavior (code-review conclusion, then confirmed by runs)

`_tr` looks the key up in the table of the current `language` value and falls back to the key itself. The fallback does not depend on the language, so it is the same in `en` and `sw`. The test covers both. Production already satisfies Property 9, so no production change was needed.

## Test

- Function: `test_property_9_missing_key_fallback()` in tests/run_tests.gd. Registered once in `_run_all_tests()`, directly after `test_localization_parity_examples()`.
- Helpers `_p9_*`, constants `P9_*`, RNG `TEST_SEED + 9`.
- Invokes the real production `_tr()`: `(load("res://scripts/main.gd") as GDScript).new()` (not added to the tree), `set("language", code)`, `call("_tr", candidate)`. No `_tr` logic is copied.
- Key set: read from main.gd source with the Task 8.2 parser `_pl_parse_tables` (unmodified), union of en and sw keys, not from `_tr`.

Cases and literal expected results:

| Case | Expected |
|---|---|
| 360 generated candidates (6 families x 60: lowercase/underscore identifiers, identifiers with digits, mixed case/digits/`_-.`, existing key + suffix, existing key with random case, existing key shortened) | `_tr(candidate) == candidate` in en, sw and en again |
| 8 literals: `zz_missing_key`, `nonexistent_key_42`, `level_beginner_x`, `LEVEL_BEGINNER`, `choose_leve`, `Hint`, `level_beginners`, `x` | each returns itself |
| Guard | no candidate is a key in the en or sw table (1 generated string that matched a key was excluded) |
| Contrast `choose_level` | en `CHOOSE YOUR LEVEL`, sw `CHAGUA KIWANGO CHAKO` (not the key) |
| Contrast `level_beginner` | en `BEGINNER`, sw `MWANZO` |
| Contrast `level_current` | en `Level: %s`, sw `Kiwango: %s` |
| Same call twice | identical results |
| Language en, sw, en on one instance | result arrays identical |
| State | script variables of the instance unchanged by the `_tr` calls; language is still `en` after the last pass |
| Counts | at least 200 generated candidates; at least 200 comparisons per language (368 candidates; actual counts 736 in en over two passes, 368 in sw; each is also called twice) |
| Keys only in the other language's table | none (observed `INFO`: en-only 0, sw-only 0), so no such candidate was added |

Not covered on purpose: empty key, null, whitespace, unknown language codes, malformed dictionaries (Property 9 does not require them).

## Results (observed)

- `git status --short` before: ` M tasks.md`, ` M tasks.meta.json`, ` M scripts/main.gd`, ` M tests/run_tests.gd`, `?? task-8.1-evidence.md`, `?? task-8.2-evidence.md`.
- Baseline full suite (before edit): exit 0, stderr 0 bytes, 570 PASS, 0 FAIL, 11 SKIP, 69 s.
- New test alone (temp runner copy with only this registration): exit 0, stderr 0 bytes, 13 PASS (1 runner check + 12 Property 9), 0 FAIL, 1 SKIP, 2 s.
- Full suite after edit: exit 0, stderr 0 bytes, 582 PASS, 0 FAIL, 11 SKIP, 84 s. No engine `SCRIPT ERROR`, `ERROR:` or `WARNING:` lines.
- Final clean full suite after all mutation restores: exit 0, stderr 0 bytes, 582 PASS, 0 FAIL, 11 SKIP, 70 s.
- `--path . --headless --quit`: exit 0, stderr 0 bytes, only the engine banner.
- Registration: `test_property_9_missing_key_fallback` appears twice in the file, once as the call and once as the definition.
- File format of tests/run_tests.gd: CRLF only (0 bare LF), no BOM, no tabs, no trailing whitespace.

## Mutation results

Production mutations of the last line of `_tr` (main.gd), run against the new test alone. Test-copy mutants were run in files under %TEMP%. Each was confirmed applied by a hash change, and main.gd was restored from saved bytes with a hash check after every run.

| Mutation | Result |
|---|---|
| fallback returns `""` | caught (missing-key check and identical-results check) |
| fallback returns fixed `"MISSING"` | caught |
| fallback returns key uppercased | caught |
| fallback returns key `strip_edges()` | SURVIVED. Equivalent for the candidates: none contain leading or trailing whitespace, and whitespace is deliberately not covered |
| fallback tries English table, then key | SURVIVED. Equivalent for missing keys (still returns the key) |
| always English lookup (`words["en"]`) | caught by the contrast case only (sw returns English text). Property 9 cases alone cannot see it, since a missing key still returns the key |
| other-language lookup | caught by the contrast case only |
| fallback returns `null` | caught. Also produced engine script errors ("Trying to return a value of type Nil ..."), so classified as script-error plus assertion failure; stderr 1.2 MB |
| fallback empty in sw only | caught (368 sw problems) |
| fallback empty in en only | caught (736 en problems) |

Test-copy mutations:

| Mutation | Result |
|---|---|
| expected fallback changed to uppercase | caught by the missing-key check (intended) |
| missing-key assertion disabled, vs production returning `""` | still failed through the separate "identical results" check (redundant coverage) |
| sw pass omitted, vs production sw-only empty | SURVIVED, as expected: shows the sw pass is needed. The full test fails against the same production mutant |
| en passes omitted, vs production en-only empty | failed, but only through the "language is still en" check, an incidental side effect of the mutation, not the intended reason. Treat the en-omission as not independently proven |
| existing key `choose_level` added as a candidate | caught by the not-a-key guard (intended), plus the fallback checks |
| contrast check omitted, vs production always-English | SURVIVED, as expected: shows the contrast case is needed. The full test fails against the same mutant |
| generated candidates dropped (`P9_PER_FAMILY = 0`) | caught by the count checks (0 candidates, 16 en and 8 sw comparisons) |

Survivors: `strip_edges` (equivalent for tested inputs), English-then-key (equivalent for missing keys), and the two "check removed" test mutants, which are expected to survive because they remove the very check that catches the paired production mutant.

## Files changed

- tests/run_tests.gd: registration line and the Property 9 block (constants, `_p9_*` helpers, test function). Properties 1 to 15, validator, rubric and the 8.2 test and helpers were not modified.
- tests/logs/task-8.3-evidence.md (this file).

Production hashes unchanged (SHA-256, before and after, matched the recorded values):

- scripts/main.gd D2587AFCB3CADA75533CC5383CDB84E732818FC7F19E8C3540232BE11F7E8AC7
- scripts/puzzle_bank.gd D2972D059FC3931A1B74030121B57034330E764C0E8C8B4D1C59104A3317CE0D
- scripts/round_builder.gd 28C60F3039714B1FCD0E220F1398AE989818599B2BDC5D51F66C8CBB2B4D6E39
- project.godot 8020D23F44EBAD64450801A6904142A336D76E96287E77D6F6B3E47D442C1F0A

tasks.md checkboxes were not touched. Nothing was staged or committed. No Godot process was left running.

## Limitations and not run

- Not run: device, emulator, manual play-through, UI checks, Android export. Not applicable to a logic-only test.
- Kiswahili texts used in the contrast cases come from Task 8.1 and remain pending native-speaker review (Requirement 7.6).
- The test reads key names with the 8.2 text parser. If main.gd's dictionary layout changes so the parser reports errors, the 8.2 test and this test's first check fail.

## Targeted follow-up — independent language fallback assertions

Purpose: the earlier mutation review found that omitting the English generated pass was caught only through the incidental "language is still en" check. This follow-up adds direct, once-per-language missing-key assertions. Test-quality change only. Production code was not changed.

### Assertions added (tests/run_tests.gd)

New constant after `P9_CONTRAST`:

```gdscript
const P9_DIRECT_MISSING_KEY: String = "p9_direct_missing_key_literal"
```

Inserted at the end of `test_property_9_missing_key_fallback()`, after the contrast-list check and before `instance.free()`. No existing check was removed or reordered.

```gdscript
var direct_guard: Array[String] = _p9_guard_problems([P9_DIRECT_MISSING_KEY], en, "en")
direct_guard.append_array(_p9_guard_problems([P9_DIRECT_MISSING_KEY], sw, "sw"))
check("Property 9 direct: '%s' is not a key in the en or sw table" % P9_DIRECT_MISSING_KEY, direct_guard.is_empty() and not key_set.has(P9_DIRECT_MISSING_KEY), _p9_first(direct_guard))
instance.set("language", "en")
var direct_en: Variant = instance.call("_tr", P9_DIRECT_MISSING_KEY)
check("Property 9 direct en: missing key returns the key unchanged while language is en", typeof(direct_en) == TYPE_STRING and direct_en == P9_DIRECT_MISSING_KEY, "returned '%s'" % str(direct_en))
instance.set("language", "sw")
var direct_sw: Variant = instance.call("_tr", P9_DIRECT_MISSING_KEY)
check("Property 9 direct sw: missing key returns the key unchanged while language is sw", typeof(direct_sw) == TYPE_STRING and direct_sw == P9_DIRECT_MISSING_KEY, "returned '%s'" % str(direct_sw))
```

The calls go to the real `_tr()` on the existing test instance. They are outside the generated-candidate loop and run after the language-state check, so they do not depend on it.

### Results

All runs used the Godot 4.8 console exe, headless, with stdout and stderr captured to separate files.

| Run | Exit | stderr | Result |
|---|---|---|---|
| Full suite baseline, before the edit (run_tests.gd hash 0F32395A…CD9D) | 0 | 0 bytes | 582 PASS, 0 FAIL, 11 SKIP |
| Targeted Property 9, after the edit (temp copy runner, only the self-check and Property 9 registered) | 0 | 0 bytes | 16 PASS, 0 FAIL, 1 SKIP (the skip is the release-checks placeholder) |
| Full suite, after the edit | 0 | 0 bytes | 585 PASS, 0 FAIL, 11 SKIP. The 3 extra passes are the new checks |
| `--path . --headless --quit` | 0 | 0 bytes | stdout holds only the engine banner. No script errors |

Each new label appears exactly once in the final full-suite output (counted with Select-String):

```text
PASS Property 9 direct: 'p9_direct_missing_key_literal' is not a key in the en or sw table
PASS Property 9 direct en: missing key returns the key unchanged while language is en
PASS Property 9 direct sw: missing key returns the key unchanged while language is sw
```

A foreground run in the agent shell ended early with partial output and was not used as a result. The results above come from runs started as background processes with completed output files.

### Mutation experiments (demonstrated)

Workflow: the project (without `.git`) was copied to `%TEMP%\p9\proj`. Mutations were applied to the copy's `scripts/main.gd` and to a targeted runner `tests/p9_only.gd` inside the copy. The real `scripts/main.gd` was never written. A single `powershell -NoProfile -File` script ran the experiments in the foreground, one after another. After each run it restored the copy's main.gd from saved bytes and checked the hash. It also restored in a `finally` block. The copy's run_tests.gd hash matched the real edited file (E42BB759…7E95). The copy was deleted afterwards.

Production mutants (copy of `_tr`, inserted before `return words[language].get(key, key)`):

- M-EN: `if language == "en" and not words["en"].has(key): return key + "_x"`. Hash during run 68CD1373…6ECC.
- M-SW: `if language == "sw" and not words["sw"].has(key): return key + "_x"`. Hash during run 770CD5AF…1E14.

Test-copy mutants:

- T-noEN: the first and second en generated passes replaced by `candidates.duplicate()`.
- T-noSW: the sw generated pass replaced by `candidates.duplicate()`.
- T-delDirectEN and T-delDirectSW: the new direct en or sw check line deleted.
- T-noEN-delDirectEN and T-noSW-delDirectSW: both changes together.

| Production | Test | Exit | Summary | FAIL lines |
|---|---|---|---|---|
| none | full | 0 | 16 / 0 / 1 | none |
| M-EN | full | 1 | 13 / 3 / 1 | generated en/sw/en check; identical-results check; **direct en** |
| M-SW | full | 1 | 13 / 3 / 1 | generated en/sw/en check; identical-results check; **direct sw** |
| none | T-noEN | 1 | 14 / 2 / 1 | en comparison count (0); language-state check |
| M-EN | T-noEN | 1 | 13 / 3 / 1 | en comparison count (0); language-state check; **direct en** |
| none | T-noSW | 1 | 15 / 1 / 1 | sw comparison count (0) |
| M-SW | T-noSW | 1 | 14 / 2 / 1 | sw comparison count (0); **direct sw** |
| M-EN | T-delDirectEN | 1 | 13 / 2 / 1 | generated en/sw/en check; identical-results check |
| M-SW | T-delDirectSW | 1 | 13 / 2 / 1 | generated en/sw/en check; identical-results check |
| M-EN | T-noEN-delDirectEN | 1 | 13 / 2 / 1 | en comparison count (0); language-state check |
| M-SW | T-noSW-delDirectSW | 1 | 14 / 1 / 1 | sw comparison count (0) |

The direct en check passed under M-SW, and the direct sw check passed under M-EN. Each new check fails only for its own language. Relevant FAIL output:

```text
M-EN full:  FAIL Property 9 direct en: missing key returns the key unchanged while language is en: returned 'p9_direct_missing_key_literal_x'
M-SW full:  FAIL Property 9 direct sw: missing key returns the key unchanged while language is sw: returned 'p9_direct_missing_key_literal_x'
M-EN full:  FAIL Property 9: en, then sw, then en again return each missing key unchanged: ["en: _tr('ifvwinfnxgtbtcvnavgpcunog') returned 'ifvwinfnxgtbtcvnavgpcunog_x'", ...
M-SW full:  FAIL Property 9: en, then sw, then en again return each missing key unchanged: ["sw: _tr('ifvwinfnxgtbtcvnavgpcunog') returned 'ifvwinfnxgtbtcvnavgpcunog_x'", ...
```

No run produced a script error, and stderr was 0 bytes in every run.

Hash verification: the copy's main.gd was D2587AFC…8AC7 before the experiments, after every restore, and at the end. The real main.gd was D2587AFC…8AC7 at the start and at the end of the experiment script.

### Conclusions

Demonstrated:

- Each new direct assertion fails against its own language mutant (M-EN and direct en, M-SW and direct sw), and passes against the other language's mutant.
- With a generated pass omitted, the matching production mutant is now caught by the new direct assertion for that language. The language-state check is no longer the only detector of a wrong English fallback (M-EN with T-noEN).
- The new direct assertions are not the only detectors. When the generated passes are present, deleting a direct assertion still leaves M-EN or M-SW caught by the generated en/sw/en check and the identical-results check. They are independently necessary only when the generated pass for that language is missing.

Differences from the earlier review, and limitations:

- The pass-omission mutants here also drop the per-language comparison count, so the count check (0 comparisons) catches them even against unmodified production. The earlier review's en-omission mutant seems to have kept the count check satisfied; its exact form is not recorded. This follow-up does not show how a count-preserving omission behaves. By reasoning, the new direct checks would catch the paired production mutant in that case too, because they call `_tr()` directly and do not use the loop or the counts. That is not demonstrated.
- Survivors: in T-noEN-delDirectEN against M-EN, and T-noSW-delDirectSW against M-SW, the wrong fallback itself goes unseen. Only the count check (and, for en, the language-state check) fails. This is expected because both the loop pass and the direct check for that language were removed.
- The direct checks use one key. They complement the generated coverage and do not replace it.
- Not run: device, emulator, manual play, UI and both-language visual checks. These do not apply to a test-only change.

### Files changed and scope

- tests/run_tests.gd: one constant and the three direct checks inside `test_property_9_missing_key_fallback()`. CRLF, UTF-8 without BOM, four spaces, 0 tabs, 0 trailing whitespace, 0 bare LF. Hash before 0F32395A57EF7E4BDD3AC2A8010B293FB7201B2CDFBAFB3E41CDBA18D0D1CD9D, after E42BB759BE61E833FFA15A3BABAFDD006529E2191CCE4CD76967318DE7667E95.
- tests/logs/task-8.3-evidence.md: this section appended. Earlier sections were not changed.
- scripts/main.gd, puzzle_bank.gd, round_builder.gd and project.godot match the pre-edit hashes. tasks.md was not touched. Nothing was staged or committed. No Godot process was left running, and the temp project copy was deleted.
