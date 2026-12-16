
---
inclusion: always
---

# AfriMind Design System Rules

The authoritative design reference is:

#[[file:docs/design-system.md]]

## Rules for development

1. Read the design-system document before creating or modifying UI.
2. Preserve existing visual styles unless a design change is explicitly approved.
3. Distinguish existing implementation from proposed recommendations.
4. Do not introduce recommended theme resources, constants scripts, or reusable components without an approved implementation task.
5. Use the existing color palette, typography, spacing, button and card conventions.
6. Ensure buttons remain touch-friendly, especially during gameplay.
7. All new user-facing text must support English and Kiswahili through the established localization approach.
8. Allow sufficient space for longer Kiswahili translations.
9. Maintain portrait-first, responsive layouts and compatibility with lower-end Android devices.
10. Never rely on color alone to communicate correct or incorrect answers.

## Change control

- Do not redesign existing screens without approval.
- Do not change project settings or global theme resources without approval.
- Do not add external fonts, plugins or paid services without approval.
- Make small, reversible changes.
- Test affected screens in Godot after implementation.
- Update the design-system document when an approved design decision changes the implementation.
