---
inclusion: always
---

# AfriMind Coding Standards

## Before You Write Code

- Inspect existing code first. Read `scripts/main.gd` and `main.tscn`, and find the pattern that already solves your problem (UI building, `_tr()` lookups, `_button_style()`, puzzle dictionaries).
- Reuse an existing pattern. Introduce a new one only when none fits, and say why in your summary.
- For visual values (colors, typography, spacing, buttons, cards), read `docs/design-system.md`.
- Keep changes scoped to the request. Do not refactor working code or change gameplay or project settings unless asked.

## GDScript (Godot 4.x)

- Indent with four spaces in all new and edited GDScript, matching the existing `scripts/main.gd`. Never mix tabs and spaces in one file.
- Otherwise follow the official GDScript style guide.
- Naming: `snake_case` for variables, functions, signals and files. `PascalCase` for classes and nodes. `UPPER_SNAKE_CASE` for constants and enum values. Prefix private members with `_`.
- Use static typing where practical: `var x: int`, `:=` when the type is obvious, typed arrays (`Array[Button]`), typed function parameters and return types (`-> void`).
- Use `@export`, `@onready`, and `class_name` only when they add value. Use `@onready` for nodes that already exist in a scene. Nodes created in code, as `main.gd` does, are kept in script-level variables, and `@onready` is not required for them.
- Connect signals in code with `signal.connect(callable)`. Name handlers `_on_<node>_<signal>`.
- Use named constants instead of magic numbers (sizes, colors, counts, durations).
- Keep functions small and single-purpose. Remove unused variables, dead code, and debug `print` calls.
- Prefer composition and signals over reaching into other nodes' internals.

## Screens, Scenes and Components

- **Existing:** `scripts/main.gd` builds all screens in code. **Planned, not approved:** reusable scenes, UI components and theme resources.
- Until modularization is explicitly approved, build each new screen with a `_build_<screen>()` function and a `_show_<screen>()` function, as `main.gd` does. For a substantial feature, the screen may live in a new script under `res://scripts/`.
- Reuse `_button_style` and `_make_home_button`. Do not copy and paste styling blocks.
- Name any proposed component (answer button, primary button, card, dialog) or theme resource in your summary. Do not create it without approval.
- Local named color constants inside the script you edit are allowed. A shared `ui_tokens.gd` requires approval.
- Keep game logic (scoring, puzzle selection) free of UI code so modes can share it.
- Do not move or rename existing files without being asked. Keep each `.uid` file next to its script.

## Data-Driven Puzzles

- Puzzles are data, not code. Keep them as dictionaries: `q` (sequence text), `a` (integer answer), `o` (options, which must contain `a`), `hint` (English) and `hint_sw` (Kiswahili). Add new puzzle types by extending the data, not by adding branches in UI code.
- Each puzzle has exactly one correct answer. Hints explain the rule without giving the answer.
- Keep difficulty progressive. Read round length from `TOTAL_QUESTIONS`, never a literal.
- If puzzle data moves out of `main.gd`, use a Godot-native format (`Resource` or JSON under `res://`) and keep it loadable offline.

## Localization (English and Kiswahili)

- Every user-visible string must exist in both `en` and `sw`. Never ship one language only.
- Route text through `_tr(key)` (or its successor). Do not add hardcoded display strings in new code.
- Some existing home-screen and dialog text is hardcoded. Leave it unless asked, but do not copy that pattern.
- Keep Kiswahili natural, simple, and consistent (for example `Ongeza` for "add"). Flag any translation you are unsure of.
- Any screen with text must refresh when the language toggles.
- Allow for text that is longer in Kiswahili. Use autowrap and flexible containers instead of fixed widths.
- Keep files UTF-8.

## Offline-First

- The game must be fully playable with no network.
- Do not add cloud services, accounts, sign-in, analytics, advertisements, or payments without explicit approval from the user.
- Store any local data (settings, progress) with Godot's local APIs such as `ConfigFile` or `FileAccess` under `user://`. Handle missing or corrupt files with safe defaults.

## Responsive Portrait Layout

- Design for portrait at 720x1280 with `canvas_items` stretch. Check smaller and taller aspect ratios.
- Use containers and anchors (`MarginContainer`, `VBoxContainer`, `GridContainer`, `SIZE_EXPAND_FILL`). Avoid fixed pixel positions.
- Keep the dark navy theme and the palette in `docs/design-system.md`.

## Accessibility

- Minimum heights: answer buttons 64 px, other gameplay buttons 58 px, all other tappable controls 44 px. Space buttons so they are not easy to mis-tap.
- Maintain strong text contrast against the dark background, and use readable font sizes. Avoid text below 13 px on new UI.
- Do not rely on color alone for correct or wrong feedback. Pair color with text.
- Support both touch and mouse input. Do not require hover or precise gestures.
- Keep wording short, encouraging, and simple. Never shame a wrong answer.

## Low-End Android Performance

- Keep the GL Compatibility renderer. Do not use features that need Forward+ or Mobile renderers.
- Avoid per-frame work in `_process` unless required. Prefer signals and tweens over polling.
- Do not rebuild whole UI trees on each question. Update existing nodes.
- Keep textures small, avoid heavy shaders and large particle effects, and free nodes you no longer need (`queue_free`).
- Preload or load assets once, not repeatedly in loops.
