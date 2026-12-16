# AfriMind Design System

This document records the visual identity of AfriMind as it exists in the code today, and recommends how to organize it as Godot theme resources. Sections marked **Current** describe values found in `scripts/main.gd` and `project.godot`. Sections marked **Recommended** are proposals that no scene or script uses yet.

No existing scene or script was changed to produce this document.

## Identity

- Bilingual (English and Kiswahili) number-puzzle game for portrait phones.
- Dark navy surfaces with a single gold accent. Calm, focused, and encouraging.
- Tone: short, simple, friendly text. Never shame a wrong answer.
- Offline-first. No ads, accounts or payments in the UI without explicit approval.

## Colors

**Current** palette, all hardcoded as hex strings in `main.gd`:

| Role | Hex | Used for |
|---|---|---|
| Background | `#091326` | Full-screen `ColorRect` behind all screens |
| Project clear color | `#090E1C` | `project.godot` default clear color (`Color(0.035, 0.055, 0.11)`) |
| Card surface | `#14233D` | Question card panel |
| Button surface | `#263B5D` | Answer and secondary buttons (normal) |
| Button hover | `#35527B` | Answer and secondary buttons (hover) |
| Button disabled | `#1B2B43` | Disabled home buttons |
| Accent gold | `#F8C547` | Titles, progress, hint, primary button, pressed answer |
| Accent gold hover | `#FFD66B` | Primary button hover |
| Text primary | `#FFFFFF` | Question and button text |
| Text muted | `#B8C4D9` | Subtitle, instruction, score line |
| Text on gold | `#091326` | Label on primary (gold) buttons |
| Correct text | `#72E0A2` | Correct feedback text |
| Wrong text | `#FF8B8B` | Wrong feedback text |
| Correct surface | `#246B50` | Correct answer button after answering |
| Wrong surface | `#813F4B` | Chosen wrong answer button after answering |

Rules:

- Gold is the only accent. Use it for the single most important action or highlight on a screen.
- Always pair feedback color with text (for example "Correct!"). Never use color alone.
- Keep text contrast high against the navy surfaces. Use dark navy text on gold, never white.
- Do not add new hues without approval.

Known inconsistencies to resolve later (do not fix them as a side effect of other work):

- The project clear color (`#090E1C`) differs slightly from the in-game background (`#091326`).
- The pressed answer style is gold but the label stays white, which has poor contrast.

## Typography

**Current:** Godot's default font. Sizes are set per label with `font_size` overrides.

| Role | Size (px) | Color |
|---|---|---|
| Home title | 40 | Gold |
| Game title | 38 | Gold |
| Question sequence | 31 | White |
| Decorative glyph | 25 | Gold |
| Answer button | 22 | White |
| Feedback, Next button | 16 | Gold or feedback color |
| Instruction, progress, home primary button | 15 | Muted, gold |
| Hint, score, section heading | 14 | Gold or muted |
| Subtitle, tagline, home secondary buttons | 13 | Muted, white |

Rules:

- All text is horizontally centered except top-bar buttons.
- Use `AUTOWRAP_WORD_SMART` for any label that can exceed one line.
- Titles, subtitles and buttons use uppercase text. Sentences (feedback, instruction) use sentence case.
- Do not set new text below 13 px. Prefer 14 px or larger for anything the player must read.
- Kiswahili strings are often longer. Design for 30 to 40 percent more width than English.

**Recommended:** bundle one open-licensed font with full Latin support (including accented characters) as `res://assets/fonts/`, set it as the theme default font, and keep file size small for low-end Android. Ask before adding a font file.

## Spacing and Shape

**Current** values:

| Item | Value (px) |
|---|---|
| Game screen margins | 34 left and right, 36 top and bottom |
| Game screen vertical separation | 20 |
| Card inner margins | 24 left and right, 26 top and bottom |
| Card inner separation | 18 |
| Answer grid gap | 12 horizontal and vertical (2 columns) |
| Home screen margins | 28 all sides |
| Home screen separation | 14 |
| Card corner radius | 22 |
| Button corner radius | 14 |
| Button vertical content margin | 10 top and bottom |

Rules:

- Use multiples of 2 and these existing values. Do not introduce new spacing values without a reason.
- Express spacing through containers (`MarginContainer`, `VBoxContainer`, `GridContainer`) and constant overrides, not absolute positions.
- Use `SIZE_EXPAND_FILL` spacers to push groups to the top and bottom, as the home screen does.

## Buttons

**Current** variants, all built from `StyleBoxFlat` in code (`_button_style`, `_make_home_button`):

| Variant | Min height (px) | Font (px) | Normal | Hover | Notes |
|---|---|---|---|---|---|
| Primary (home) | 52 | 15 | `#F8C547` | `#FFD66B` | Dark navy text |
| Next | 58 | 16 | `#F8C547` | `#FFD66B` | Dark navy text |
| Answer | 64 | 22 | `#263B5D` | `#35527B` | 2-column grid, expand fill |
| Secondary (home) | 44 | 13 | `#263B5D` | `#35527B` | White text |
| Disabled | 44 | 13 | `#1B2B43` | none | Used for "coming soon" |
| Answer, correct | 64 | 22 | `#246B50` | none | After answering |
| Answer, wrong | 64 | 22 | `#813F4B` | none | After answering |

Rules:

- Minimum touch target height is 44 px. Gameplay buttons should be 58 px or taller.
- One primary (gold) button per screen.
- Every interactive state (normal, hover, pressed, disabled) must be visually distinct. Define all four.
- Answer buttons lock after an answer and show correct and wrong styles. The label text stays readable on every state.
- Top-bar buttons (`HOME`, language toggle) currently use the default Godot theme. Restyle them through the theme later, not ad hoc.

## Cards and Panels

**Current:** one card, a `PanelContainer` with a `StyleBoxFlat` of `#14233D`, corner radius 22, and inner margins 24 by 26. It holds progress, the question, instruction, hint, answer grid, feedback and the Next button.

Rules:

- Use cards to group one task. Do not nest cards.
- Cards use the card surface color on the navy background. No borders or shadows by default, to keep rendering cheap.
- Dialogs (`AcceptDialog`) are used for How to Play and About. Keep their copy short and localized.

## Localization

- Every visible string exists in English (`en`) and Kiswahili (`sw`) and is read through `_tr(key)`.
- Some existing home-screen and dialog strings are hardcoded in `main.gd`. Treat them as debt. New UI must use `_tr`.
- Switch language through the toggle button, which shows the other language's name ("Kiswahili" or "English").
- Any screen with text must refresh when the language changes.
- Keep button labels short in both languages. Check that Kiswahili does not clip, overlap or force a smaller font.
- Keep terminology consistent (for example `Ongeza` for "add"). Flag uncertain translations for a native speaker to review.
- Keep files UTF-8 so characters such as `•` and `✦` display correctly.

## Mobile Layout

- Design for portrait 720x1280 with `canvas_items` stretch. The window override is 540x960 for desktop testing.
- Build with containers and anchors. No fixed pixel positions for layout.
- Primary actions sit in the lower half of the screen where thumbs reach. Status and language controls sit at the top.
- Screens are full-rect `Control` nodes under the root, one visible at a time.
- Support taller and shorter portrait aspect ratios without clipping. Use scrolling (`ScrollContainer`) if content may exceed the height.
- Support touch and mouse. Do not depend on hover.
- Keep rendering cheap for low-end Android: flat colors, no large textures or heavy shaders, and GL Compatibility only.

## Recommended Godot Theme Resources

**Recommended**, not yet implemented. Today all styling is set through code overrides. Moving it into a theme removes duplication and makes new screens consistent.

Proposed files:

```text
res://themes/
├── afrimind_theme.tres        # Project-wide Theme (set in Project Settings > GUI > Theme)
└── styles/                    # Optional shared StyleBoxFlat resources
res://scripts/ui/
└── ui_tokens.gd               # Constants for colors, sizes and spacing
```

Proposed theme contents:

- **Default font and size:** the bundled font at 16 px.
- **Color and size constants:** one named constant per row of the color, typography and spacing tables above, defined in `ui_tokens.gd` (for example `COLOR_BG`, `COLOR_ACCENT`, `SPACE_CARD_V`).
- **Type variations** (`theme_type_variation`), each defined once:
  - `PrimaryButton`, `SecondaryButton`, `AnswerButton`, `AnswerButtonCorrect`, `AnswerButtonWrong`
  - `CardPanel` (for `PanelContainer`)
  - `TitleLabel`, `SubtitleLabel`, `QuestionLabel`, `HintLabel`, `FeedbackLabel`, `MutedLabel`
- **Button states:** `normal`, `hover`, `pressed`, `disabled` and `focus` styleboxes for each button variation.
- **Dialogs:** a themed `AcceptDialog` that matches the card surface.

Adoption approach, when approved:

1. Add the theme and tokens without changing any scene.
2. Switch one screen at a time to type variations and remove the matching code overrides.
3. Run the testing checklist in `.kiro/steering/testing.md` after each screen, in both languages.

## Reusable Components

**Recommended** scenes, to be built when a second screen or mode needs them:

- `answer_button.tscn` (variant states, locks after answer)
- `primary_button.tscn` and `secondary_button.tscn`
- `card.tscn` (themed panel with standard margins)
- `screen_header.tscn` (title, subtitle, language toggle)
- `feedback_banner.tscn` (text plus color, never color alone)

Each component takes its text through `_tr` keys, not literals, and reads colors and sizes from the theme or `ui_tokens.gd`.

## Checklist for New UI

- Uses theme colors and sizes, not new hex values.
- All text exists in `en` and `sw`.
- Touch targets are at least 44 px, with gameplay buttons 58 px or taller.
- Layout uses containers and works in portrait at several aspect ratios.
- Feedback uses text as well as color.
- Works with touch and mouse, and has no per-frame cost.
- Matches an existing pattern, or the summary explains why a new one was needed.
