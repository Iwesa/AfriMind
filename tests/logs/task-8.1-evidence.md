# Task 8.1 evidence: add localization keys to `_tr()`

Scope: dictionary entries only in `scripts/main.gd` (`_tr()` `en` and `sw`). Nothing is wired into screens or dialogs. The hardcoded How to Play / About dialog text is unchanged (task 12 replaces it). Requirements 1.5, 7.1, 7.6, 10.4.

## Source

All keys and text come from `design.md`, section "Localization keys (added to both `en` and `sw`)" (lines 304 to 328). No keys or text were invented. The `_tr()` structure and fallback (`words[language].get(key, key)`) are unchanged. Existing keys are unchanged except that the last existing entry in each language (`"home"`) gained a trailing comma.

## Keys added (19, in both `en` and `sw`)

| Key | English | Kiswahili (pending native review) |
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

The `sw` additions are preceded by the comment `# Kiswahili pending native-speaker review (task 15.3)`. No review record, reviewer or status was created.

## Kiswahili awaiting native-speaker review

All 19 `sw` strings above (Requirement 11, Gate 5, task 15.3). Translations I am least sure of, to flag to the reviewer:

- `level_advanced` "YA JUU" (literally "high"), and `level_intermediate` "WASTANI" (means "average").
- `level_desc_easy` "kuzidisha mara mbili" for "doubling" and "kugawanya" for "halving". "Kugawanya" means "dividing"; "kugawanya kwa mbili" may be clearer.
- `level_desc_intermediate` "Namba za mraba" (square numbers).
- `how_body` and `about_body` "vitendawili" for "puzzles", matching existing `question` text ("Kitendawili"). "Raundi" is a loanword.

## Verification

Godot 4.8 console exe, run from the project root, stdout and stderr captured separately.

| Check | Result |
|---|---|
| Baseline `--headless --script res://tests/run_tests.gd` (before edit) | exit 0, PASS 495, FAIL 0, SKIP 11, 165.6 s, stderr empty |
| `--path . --headless --quit` (after edit) | exit 0, 0.9 s, stdout only the engine banner, stderr empty |
| `--path . --headless --script res://tests/run_tests.gd` (after edit) | exit 0, PASS 495, FAIL 0, SKIP 11, 62.8 s, stderr empty |
| Temp script outside the project (`%TEMP%\check81.gd`, deleted afterwards): load and instantiate `main.gd`, add to tree, call `_tr()` | load true, can_instantiate true, no script errors |
| `_tr()` for all 19 new keys and all 17 existing keys, in `en` and `sw` | 0 bad: every value non-empty and different from its key |
| New `sw` values differ from `en` values | Yes for all 19 |
| Key parity (new keys in `en` and `sw`) | Every new key resolves in both languages (above). Diff shows 19 `en` and 19 `sw` additions. |
| Missing-key fallback (`zz_missing`) | Returns the key in both languages |
| Format substitution | `how_body` and `about_body` with `%d` = 10 and `level_current` with `%s` format correctly in both languages |

The first baseline attempt through `Start-Process` returned no stdout; the numbers above come from a rerun that used a .NET process wrapper with separate stdout/stderr capture. Godot printed `ERROR: Pages in use exist at exit in PagedAllocator` to stderr in that first attempt only (an exit-time engine message, not from project scripts). It did not appear in any later run.

## File checks (`scripts/main.gd`)

- No BOM. Valid UTF-8. 546 CRLF line endings, 0 bare LF, 0 bare CR (original was all CRLF: 507). File ends with CRLF.
- 0 tabs, 0 trailing-whitespace lines, four-space indentation.
- 15 non-ASCII characters before and after. No added or removed lines contain non-ASCII characters, so the bullets are untouched. 0 mojibake.
- Diff: 41 insertions, 2 deletions. The 2 deletions are the two `"home": "AFRIMIND"` lines, replaced by the same text with a trailing comma.
- `scripts/puzzle_bank.gd` SHA-256 unchanged: D2972D059FC3931A1B74030121B57034330E764C0E8C8B4D1C59104A3317CE0D.

## Clipping notes (reporting only, nothing resized)

New strings are not displayed anywhere yet, so clipping is untested. Risks for later tasks:

- `how_body` and `about_body` are longer than the current dialog text. Both dialogs are 420x220. Fit or scroll must be recorded for each language in task 12.2.
- `level_desc_easy` and `level_desc_intermediate` in Kiswahili are long. They need autowrap on the level screen.
- `change_level` "BADILISHA KIWANGO" is longer than "CHANGE LEVEL" and must stay at least 44 px high on its button.

## Not run

Main scene play-through, language toggle at each screen, Kiswahili clipping, dialog fit, touch input, resizing and other aspect ratios, minimum control heights, save/load, Android export. The keys are not referenced by any screen yet, so these do not apply until they are wired in (tasks 9 to 12).
