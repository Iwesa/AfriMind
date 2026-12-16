---
inclusion: always
---

# AfriMind Technical Guide

AfriMind is a bilingual (English `en` / Swahili `sw`) number-puzzle game prototype, with planned word and memory modes. It is portrait-first and mobile-oriented.

## Stack

- Engine: Godot 4.8, GDScript only.
- Renderer: GL Compatibility (desktop and mobile). Don't use features that require Forward+ or Mobile renderers.
- Viewport: 720x1280 portrait, stretch mode `canvas_items`, window override 540x960.
- Main scene: `res://main.tscn` (root `Control` named `AfriMind`), script `res://scripts/main.gd`.

## Project Structure

- `scripts/`: GDScript files, each with a Godot-generated `.uid` file. Keep `.uid` files with their scripts.
- `main.tscn`: root scene. UI is currently built in code from `main.gd`.
- Never edit or commit the generated `.godot/` folder. Don't hand-edit `project.godot` when an editor setting or a script change works. If you must edit it, keep it minimal.
- Use `res://` paths in code and scenes, never absolute OS paths.

## Code Style (GDScript)

- Indent with four spaces in all new and edited GDScript, matching the existing `scripts/main.gd`. Never mix tabs and spaces in one file.
- Otherwise follow the official GDScript style guide. Naming, typing, signal, constant and cleanup rules are in `coding-standards.md`.
- Godot callbacks keep their standard names (`_ready`, `_process`).
- For a new game mode or substantial feature, use a new script under `res://scripts/` rather than growing `main.gd`. The limits on modularization are in `coding-standards.md` and `structure.md`.

## Architecture Patterns

- Game state (`language`, `question_index`, `score`, `answered`) lives in script variables. Reset it in one place when a game starts or restarts.
- Puzzle data shape and rules are in `coding-standards.md` (Data-Driven Puzzles).
- `TOTAL_QUESTIONS` controls round length. Don't hardcode round counts elsewhere.
- Layout rules (containers, anchors, no fixed pixel positions) are in `coding-standards.md`.
- Separate game logic (scoring, puzzle selection) from UI updates so logic can be tested and reused by new modes.

## Localization and Content

- Localization rules are in `coding-standards.md`. Strings are selected via the `language` value (`"en"` or `"sw"`).
- Keep content age-appropriate and culturally relevant to African learners. Puzzles must have exactly one correct answer and a clear hint explaining the rule.

## Product Conventions

- Mobile touch first. Minimum button heights are in `coding-standards.md` (Accessibility).
- The in-game background is `#091326`. The project clear color is `#090E1C` (`Color(0.035, 0.055, 0.11)`). This difference is known and documented in `docs/design-system.md`. Keep new UI consistent with the palette there and with sufficient contrast.
- Feedback after each answer (correct or incorrect) and a final score are part of the core loop. Preserve them.

## Workflow

- Verify changes as described in `testing.md`. Check for script errors with `godot --path . --headless --quit` when a Godot executable is available.
- Keep changes scoped and don't add third-party addons or dependencies without asking.
- Use clear, imperative commit messages.
