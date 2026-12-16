---
inclusion: always
---

# AfriMind Product and Code Guide

## Product
- AfriMind is a bilingual (English `en` / Swahili `sw`) number-sequence puzzle game prototype for mobile-style portrait play.
- Core loop: home screen, then 10 multiple-choice puzzles (`TOTAL_QUESTIONS`), each with a hint, correct/wrong feedback, and a final score.
- Home screen also lists Word, Memory, How to Play, Settings, and About entries. Word and Memory are planned stubs (disabled "coming soon" buttons). How to Play, Settings and About exist in minimal form. Do not build any of them out unless asked.
- Tone: encouraging, short, and accessible to a broad audience. Never shame a wrong answer.
- Do not add cloud services, accounts, advertisements, or payments without explicit approval (see `coding-standards.md`, Offline-First).

## Tech Stack
- Godot 4.8 with GDScript, GL Compatibility renderer.
- Portrait viewport 720x1280, stretch mode `canvas_items`. Design all UI for portrait and touch.
- Entry scene is `res://main.tscn` (a `Control` root) with `res://scripts/main.gd` attached.
- Do not edit `.godot/` or hand-edit `.uid` files. Prefer the Godot editor for `project.godot` changes.

## Architecture
- UI is built in code (`_build_interface`, `_build_home_screen`, `_show_home_screen`), not in the `.tscn`. Follow this pattern when adding screens. Details and limits are in `structure.md`.
- State lives in script-level variables (`language`, `question_index`, `score`, `answered`). Reset all of them when starting a new game.
- Puzzle data is the `puzzles` array in `main.gd`. Its shape is defined in `coding-standards.md` (Data-Driven Puzzles).
- If `main.gd` grows, split by responsibility into new scripts under `res://scripts/` (for example puzzle data, localization, screens). Do this only when asked or when adding a substantial feature.

## Localization Rules
- Localization rules are in `coding-standards.md`. Every user-visible string exists in both `en` and `sw`.
- New puzzles must include both `hint` and `hint_sw`. Keep Swahili natural and simple.

## GDScript Style
- See `coding-standards.md` and `tech.md`. New and edited GDScript uses four-space indentation.

## Puzzle Content Rules
- Each puzzle has exactly one correct answer, with plausible distractors in `o`.
- Answers are integers. Hints must explain the pattern without giving away the answer.
- Keep difficulty progressive across the 10 questions.

## Workflow
- Keep changes minimal and scoped to the request. Do not add dependencies or plugins.
- After changes, verify as described in `testing.md`.
