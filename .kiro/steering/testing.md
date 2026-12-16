---
inclusion: always
---

# AfriMind Testing Standards

## Honesty Rule

- Never claim a test passed unless you actually ran it and saw the result.
- If you could not run something (no Godot executable, no device, no emulator), say so and list it as "not run". Do not infer success from reading code.
- Report what was run, how, and the observed result. Report failures as they are.

## After Every Meaningful Change

- Check the project loads without script errors. When a Godot executable is available, run `godot --path . --headless --quit` and read the output for parse or runtime errors.
- Run the main scene (`res://main.tscn`) and play through the affected flow.
- Check the Godot Output and Debugger panels for errors and warnings you introduced.

## Regression Checklist (Existing Gameplay)

- Home screen appears first. Play opens the number challenge.
- All `TOTAL_QUESTIONS` puzzles show a question, four options, and a hint.
- A correct answer increments the score and shows positive feedback. A wrong answer shows the correct answer and an encouraging message.
- Answer buttons lock after an answer. Next is enabled only after answering.
- The final screen shows the score and the matching message, and Play Again resets `question_index`, `score` and `answered`.
- HOME returns to the home screen. How to Play and About dialogs open and close.
- Word and Memory entries remain disabled "coming soon" planned stubs unless the task changed them.

## Both Languages

- Run the changed flow in English and in Kiswahili.
- Toggle language at the home screen, mid-question, after answering, and on the results screen. Text must update everywhere with no missing keys (a raw key on screen is a bug).
- In Kiswahili, check for clipping, overlap and truncation on each of these:
  - Home buttons, especially `CHANGAMOTO YA KUMBUKUMBU • HIVI KARIBUNI`.
  - The Next button text `KITENDAWILI KINACHOFUATA`.
  - Wrong-answer feedback.
  - The How to Play and About dialogs. They currently open at 420x220.
  - The results screen.
- For each dialog in each language, record whether the text fits or would need scrolling. Report this. Do not resize or change the dialogs as part of testing.

## Input and Layout

- Test touch (device, emulator, or Godot touch emulation) and mouse. All controls must work with either.
- Resize the window and try other portrait aspect ratios, including small and tall screens. Nothing should clip, overlap, or fall off-screen.
- Confirm text stays readable.
- Check minimum heights against `coding-standards.md` (Accessibility): answer buttons 64 px, other gameplay buttons (Next, Play Again) 58 px, all other tappable controls (home buttons, HOME, language toggle) 44 px. Report any control below its minimum.

## Save/Load (When Applicable)

- If the change touches saved settings or progress, test first run (no file), save then reload, and a missing or corrupt file.
- Confirm saved language and progress restore correctly and that the game still works offline.

## Puzzle Data Checks

- For new or edited puzzles, confirm each has `q`, `a`, `o`, `hint`, `hint_sw`, that `o` contains `a`, and that the answer is the only correct option.
- Verify the pattern in the hint actually produces the answer.

## Before Release (Android)

- Confirm export presets and the Android build template are set up, and ask the user before changing project settings.
- Export a debug build and install it on a real low-end device or emulator when possible.
- Verify in the build: portrait orientation, layout, touch input, both languages, fully offline play, acceptable frame rate and load time, and no crashes.
- Check that no permissions beyond what is needed are requested, and that no cloud, account, ad, or payment code is present.
- Do not commit keystores, `.apk` or `.aab` files, or secrets.

## Reporting

- End each task with a short test summary: what was run, what passed, what failed, and what was not run.
