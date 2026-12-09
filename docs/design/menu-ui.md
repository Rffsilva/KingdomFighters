# Menu UI (2026-11-01, Proposed)

Ricardo: menus are inconsistent, about half show no character at all and the stats are nowhere. This is the shared frame every menu uses.

## The audit (2026-11-01)
- Only the Armory showed the character's numbers. The Kingdom Bank, Gemsmith, Celestial Blacksmith and Gatekeeper showed a name or gold in a title, nothing else; Helper, Quests, Herald and the Warden's desk showed nothing.
- Each menu built its own title row, its own Close button wording and its own tab buttons.

## The frame (what well-regarded RPG menus do: Diablo, Path of Exile, Elden Ring, Hades, Dark Souls)
1. **Persistent character strip in the header**: name and level, an XP bar, Health, Stamina, Mana and gold, always in the same place (`MenuHeader`).
2. **Stats one press away from every menu**: the Stats button, Tab on the keyboard, View on the pad. It lists every number of the character (`CharacterStats`), closes with Esc / B before the menu itself does.
3. **Title left, tabs and Close right, hints footer at the bottom** (`MenuHints`), the same order everywhere.
4. Item comparison stays in the Armory (before / after numbers in gold and red).
5. Three input methods: every control is a button (touch), has focus (pad) and a key.

## Built
- `MenuHeader` (`scripts/game/menu_header.gd`, `tests/test_menu_header.gd`): Kingdom Bank, Gemsmith, Celestial Blacksmith, Gatekeeper.
- Also the Helper, Quest log, Herald and Warden (the courtyard hands them the character).

- The Characters screen's character pages and the dungeon Esc menu; the Online courtyard shares the courtyard menu.
- A long name is clipped in the strip (full name in the tooltip) so Close stays on screen (checked with `tools/menu_header_check.gd`).

## Not built, on purpose
Portrait layouts: phones are landscape only since 2026-10-27 (`window/handheld/orientation=4`, the web page shows a rotate card in portrait).

## To hand-check
A real gamepad (View opens Stats, B closes it), one menu on the web build, one menu on a phone in landscape.

## Stat icons and requirement chips (built 2026-11-02, Ricardo)

One look for the stats in every menu (`StatMarks`, `tests/test_stat_marks.gd`): Strength orange, Intelligence blue, Dexterity green, Spirit violet, Speed cyan, each with its mark icon. A requirement shows as an icon chip ("Str 12"); the ones the character meets read in the normal text color, the ones it misses are **red and show what you have** ("Str 7/12"). Built into: Skill offer cards and the starter-kit cards (starter picks waive requirements, nothing red), the learned-Skills side list, the level-up stat rows (icon and color per stat), the Armory's detail under every weapon, armor piece and Skill, and the Survive run's stat cards. A menu that needs to show a requirement calls `StatMarks.row`, never prints "Str 12" itself. Not yet: the Kingdom Bank tiles, the creator's weapon line, the Training Room drop-downs and the Glossary text still print requirements as words (see docs/todo.md).

## Pictures over text (built 2026-11-12, Ricardo)
The text-heavy menus are tiles and picture rows: the Weapon Master (a diagram, pose and job mark per move, a mastery bar: `MoveDiagram`, `art/icons/moves/`), the Timeline Manager (boss portraits, hourglass and great clock, lit and cold braziers: `TimelineTile`, `art/icons/bosses/`), the Helper's Quests tab and the quest log (`QuestRow`, `QuestIcons`), the Glossary (a list of parts to jump to, `GlossaryView`), the Versus pickers (tiles, a controller chip per side, `versus_select.gd`) and emblems on the Herald's, Warden's and Combat ask card's choices (`MenuEmblem`); every menu leaves the same way (`UiTheme.back_text` / `close_text`) and fits a phone (`tools/menu_fit_audit.gd`). `tests/test_versus_pictures.gd`, `test_quest_pictures.gd`, `test_weapon_master_window.gd`, `test_menu_leave.gd`; skills `create-ui`, `create-icon`. Left: docs/todo.md.

## One front door (built 2026-12-03, wording Proposed)
Play is the one door; the title has no Online button (Ricardo's card "One door: Play is your Kingdom"). With a server address and a saved sign-in, Play opens the Online flow, and an account in exactly one Kingdom goes straight on to the character step (the list stays behind Back; none or several Kingdoms show the list). Signed out, Play shows a page of two icon tiles: **With friends** (sign in or make an account, focused first) and **Solo** (the device Kingdom). The last pick is kept in `user://front_door.cfg` only to set the default focus; a signed-out player always sees the page. No server address: Play goes solo, no page. Invite links (`?join=`, `?access=`, `?confirm=`) still open Online at once. The Info pitch was cut to about 60 words for the new game.

## One job per NPC and the compare card (built 2026-12-03, Ricardo's pick, layout Proposed)
Ricardo: the NPC menus were confusing and item changes and requirements hard to read. Each courtyard NPC has one job: **Armory** gear, **Skill book** stand every Skill job (equip, Skill quests, trees), **Trainer** stat points, **Weapon Master** attack picks, **Celestial Blacksmith** upgrades (and the jewel pouch), **Kingdom Bank** storage, **Gambler** buying. A new job gets its own stop or joins the NPC whose job it is, never a tab on another's menu.

Every gear and Skill screen has three columns: what you wear, the choices (icon tiles with a corner badge: green up better, red down worse, a lock when a requirement fails), and one **card** for the focused thing (`CompareCard`, `scripts/game/compare_card.gd`; the Skill card in `skill_stand.gd` follows it). The card: icon, name in its rarity colour, one type line; **number rows** `label  worn → new  mark` (green up when better, red down when worse, "=" when equal; lower Weight, Cooldown and Cast time are better); **requirement chips** as stat icon + have / need in green or red; attributes as chips; one state line (Worn, A: wear, or the lock reason in red). No scrolling text on the card.

## UI review of the new client (2026-12-09)
Ricardo found the UI worse after the move to the PixiJS client. The review compared every surface of both games in screenshots (doc: https://claude.ai/artifact/DqGP6dVtPUrphDcMAChCJV; method in skill `ui-shots`). What the new client's UI must keep to, checked by Hal (`next/tools/hal/features/review_*.mjs`):
- **Fonts**: Cinzel for titles, names and the combo count only. Running text, in menus and over the world, is sans (`BODY_FONT`).
- **Text over the world** (quest tracker, guide line, prompt, place name, tips) sits on a dark strip, never bare on the ground.
- **The courtyard shows no fight HUD**: level, gold and XP only. A run shows the place's name over the minimap.
- **Sizes**: body text 17 px, nothing under 13 px (the old game's 18 px body).
- **Mouse**: every window has a Close button in its header and the footer's Back hint is a button.
- **Pictures over text** holds in the new client too: Skill tiles in element colors with their cost, gear and jewels as pictures, stat marks in requirement chips, quest and dungeon emblems, boss portraits.
- **Phone** (sideways, under 480 px high): a one-line header, tabs that scroll sideways, list and card side by side with a scroll each; a window never passes the screen minus the notch; 40 px controls.
- **Pad**: the first focus is a control of the page, never the header's Close (mouse and touch only; B and Start do its job); the focus stays on the control after A.
Kept from the new client, with the reason for each, is the doc's second table. Rerun `next/tools/ui_review/phone_fit.cjs` and `pad_walk.cjs` after a menu change.
