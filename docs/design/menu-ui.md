# Menu UI (2026-11-01, Proposed)

Ricardo: menus are inconsistent, about half show no character at all and the stats are nowhere. This is the shared frame every menu uses.

## The audit (2026-11-01)
- Only the Armory showed the character's numbers. The Kingdom Bank, Gemsmith, Celestial Blacksmith and Gatekeeper showed a name or gold in a title, nothing else; Helper, Quests, Combat Master, Herald and the Warden's desk showed nothing.
- Each menu built its own title row, its own Close button wording and its own tab buttons.

## The frame (what well-regarded RPG menus do: Diablo, Path of Exile, Elden Ring, Hades, Dark Souls)
1. **Persistent character strip in the header**: name and level, an XP bar, Health, Stamina, Mana and gold, always in the same place (`MenuHeader`).
2. **Stats one press away from every menu**: the Stats button, Tab on the keyboard, View on the pad. It lists every number of the character (`CharacterStats`), closes with Esc / B before the menu itself does.
3. **Title left, tabs and Close right, hints footer at the bottom** (`MenuHints`), the same order everywhere.
4. Item comparison stays in the Armory (before / after numbers in gold and red).
5. Three input methods: every control is a button (touch), has focus (pad) and a key.

## Built
- `MenuHeader` (`scripts/game/menu_header.gd`, `tests/test_menu_header.gd`): Kingdom Bank, Gemsmith, Celestial Blacksmith, Gatekeeper.
- Also the Helper, Quest log, Combat Master, Herald and Warden (the courtyard hands them the character).

- The Characters screen's character pages and the dungeon Esc menu; the Online courtyard shares the courtyard menu.
- A long name is clipped in the strip (full name in the tooltip) so Close stays on screen (checked with `tools/menu_header_check.gd`).

## Not built, on purpose
Portrait layouts: phones are landscape only since 2026-10-27 (`window/handheld/orientation=4`, the web page shows a rotate card in portrait).

## To hand-check
A real gamepad (View opens Stats, B closes it), one menu on the web build, one menu on a phone in landscape.
