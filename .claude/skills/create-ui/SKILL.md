---
name: create-ui
description: Build or restyle any Kingdom Fighters UI (a menu, NPC window, HUD element, picker, dialog, overlay, settings page or info screen) in the game's own look and structure: UiTheme and ArtStyle colors, ink and gold panels, Cinzel titles, icon tiles with the name on focus, centered window over a dimmed screen, hint footer, reusing existing screens. Use this whenever you add or change something the player reads or clicks on screen, together with controller-menus for the pad rules, even if the user only says "add a button", "a new window" or "make this screen nicer".
---

# Create UI

**Look rules first:** read [art-bible](../art-bible/SKILL.md) (what never changes, where the look is set, the art revamp's status) before making art, and run [art-audit](../art-audit/SKILL.md) and the [look-book](../look-book/SKILL.md) scenes it shows up in before calling it done.

Ricardo wants the game's UI built the way the game already builds it: **reuse an existing screen first, copy its shape second, invent last**. This skill is the look and the structure. **How a menu behaves on a pad** (default focus, A / B / Start, grid navigation, nested pickers, typing dialogs, pad pitfalls) is the [controller-menus](../controller-menus/SKILL.md) skill: read it, follow it, don't repeat it here. Icons on tiles are [create-icon](../create-icon/SKILL.md). Look rules: [art-style.md](../../../docs/design/art-style.md#ui) and the palette above it. Controls: [controls.md](../../../docs/design/controls.md#menu-navigation-built-2026-10-25). Run [add-anything](../add-anything/SKILL.md) (step 8 especially) before you call it done.

## Look
- **Never hard-code a color or font.** Take them from the `ArtStyle` resource (`const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")`): `ink`, `void_color`, `stone_dark` / `stone` / `stone_light`, `grace` (gold: titles, focus, Super gauge), `grace_dark`, `grace_pale` (highlighted text), `bone` (all text), `rarity_colors`, `element_colors`, `buff_icon_colors`.
- **Theme**: `theme = UiTheme.build(STYLE)` on the screen's root. It gives ink panels with a gold rim, stone buttons that light gold on focus, sunk text fields, tabs and pop-ups. Crowded screens pass `UiTheme.COMPACT_PAD` (the Gemsmith, Blacksmith). Sizes: `UiTheme.TEXT_SIZE` 18, `TITLE_SIZE` 26, a button about 38 px tall (a fingertip). Don't restyle a control by hand when the theme can.
- **Titles and names** use `theme_type_variation = &"TitleLabel"` (Cinzel, gold); body text is the default sans in `bone`; the focused item's name and numbers in `grace_pale`.
- **Sparse like Elden Ring's HUD**: ink, a thin gold rim, square-ish corners, no gradients, no emoji. Bars are framed in ink and gold. The world is quiet, whatever matters to combat is brighter.
- **Icons instead of text where the player chooses things**: tiles (`ItemTile`, `ItemIcon`, `FocusRing`) with the name on focus (the mouse over a tile focuses it), a text button only for actions (Prime, Salvage, Close). Numbers that decide a choice stay text next to the icon.

## Shape of a screen (copy `gear_menu.gd`, `kingdom_bank.gd`, `gear_chest.gd`)
1. A full-rect `Control` root, `visible = false` until opened, `PROCESS_MODE_ALWAYS` when it pauses the tree (see controller-menus rule 13).
2. A `ColorRect` dim (`void_color` at 0.8 alpha), a `CenterContainer`, a `PanelContainer` of a fixed size (`PANEL_SIZE`, the Gemsmith's is 1200×690 on the 1280×720 viewport), a `MarginContainer` of 16, a `VBoxContainer` with separation 10.
3. **Header row**: title (`TitleLabel`, size 24), tabs as toggle buttons if any, then a `Close  (Esc / Start)` button (Start's name from `Gamepads.button_name`).
4. **Body**: usually a list window and a detail window side by side (two `ScrollContainer`s, **zones**), each a grid of tiles or rows with the **same columns in every row**.
5. **Focus line** under the body (the focused tile's name and numbers), an info / message line for results and errors, then the **hint footer** `MenuHints.attach(...)`.
6. Words: project terms (Skills, Specials, Supers, Super gauge, **Add** = flat, **Increase** = percentage), short, no instructions in the body that the hints already give.
7. Sounds: `SoundPlayer.sfx(&"ui_select")`, `ui_back`, `ui_move`, `ui_tab`, `ui_start`, `ui_error`, and a sound for the thing the screen does (`chest_open`, `gem_enchant`...). Unavailable or destructive actions get `ui_error` and a message, never silence.

## Reuse before you build
- **A thing the player picks, wears or buys** (gear, a Skill): show it with the compare card (`CompareCard`, `compare_card.gd`: `show_gear` / `show_plain`; the Skill card in `skill_stand.gd`): worn → new number rows with a green up or red down mark, requirement chips have / need, one state line. Never a paragraph of numbers. Rule and layout: [menu-ui.md](../../../docs/design/menu-ui.md#one-job-per-npc-and-the-compare-card-built-2026-12-03-ricardos-pick-layout-proposed).
- **One job per NPC** (Ricardo, 2026-12-03): a new job gets its own stop or joins the NPC whose job it is, never a tab on another NPC's menu (Armory gear, Skill book Skills, Trainer stats, Weapon Master attacks, Blacksmith upgrades).
- **A new NPC window** (shop, crafter, storage): build on `gear_menu.gd` (the Kingdom Bank and the Celestial Blacksmith already extend it) so tabs, lists, Sort / Show buttons, tiles and the focus line come for free.
- **A text field**: `TextPrompt.attach(edit, title)` (opens a typing dialog; never a bare `LineEdit` on a menu page).
- **A chance or progress readout**: `OddsGauge`. **Defense / weapon numbers**: `defense_readout.gd`, `weapon_readout.gd`. **A star chart**: `star_chart.gd`. **XP**: `xp_bar.gd`. **Dungeon map**: `dungeon_minimap.gd`.
- **A page of explanation**: the Glossary (`glossary.gd`, numbers read from the data, status icons inline) and the Info screen, not a new popup. A lesson: the Tutorial cards.
- **A confirm**: a dialog whose default focus is the safe button; look at the Gemsmith's Salvage.
- **HUD pieces** (Skill bar, status chip, gold, buffs) draw from `ArtStyle` and the icon classes; the HUD is view-side, the sim only reports events.
- **The main menu** entries carry an emblem (`menu_glyphs.py`, `art/icons/menu/`).
- **Few words (2026-11-14, Ricardo: "Clarifications are good. But clutter is too high").** A screen shows at most one short line of explanation (under about 12 words), written as the clarification a player needs right there; the long version lives behind the "?" (the Glossary). No line repeats the hints footer (move, select, back, tabs), the title, a heading or where the player already is ("You are in..."). A card says a thing once: a Skill's card is its name, its purpose, its one plain sentence (`PlainText`) and its numbers. Count it: `tools/menu_fit_audit.gd -- text [screen]` prints `WORDS` per screen and `LONG` for every text over 12 words (`text=<n>` for another limit); a new `LONG` line needs a reason.
- **Pictures over text (2026-11-12, Ricardo's rule: visual language over text).** A list of choices is tiles or picture rows, never a column of sentences. Reuse: **a big choice button** gets an emblem with `MenuEmblem.add(button, id)` (Herald, Warden, Combat ask card; new glyphs in `menu_glyphs.py`); **a boss or a land** is a `TimelineTile` with a portrait from `art/icons/bosses/` (`tools/gen_boss_portraits.gd` renders every field boss, god and dungeon boss; `ItemIcons.boss_texture(unit_id)`); **a land** wears its own emblem `land_<region id>` (`TimelineManager.emblem_path`); **a quest** is a `QuestRow` (stop emblem `m_stop_*` and reward chips from `QuestIcons`); **a weapon move** is a `MoveDiagram` with a pose (see create-icon); **a fighter to pick** is an `ItemTile` with its main hand icon or archetype badge and a short card of icons for the focused one (`versus_select.gd`, and the same tiles in `online_versus.gd`, `ArchetypeBadge` on a character); **long explanation** is `GlossaryView` (a list of parts to jump to, blocks from `Glossary.blocks()`; a table of values is picture rows, like `buff_rows` and `attribute_rows`, never BBCode); **a gear piece's attributes** are `AttributeChips` (stat icon + value, "+3", "+5%", "-10%"; never the attribute's name; `fill_piece`, `fill_totals`, `icon_button`; test `test_attribute_chips`). Every such screen has a test that fails when a choice has no picture (`test_versus_pictures`, `test_quest_pictures`, `test_weapon_master_window`) and a case in `tools/menu_fit_audit.gd`.

## Responsive and input
Landscape 1280×720 (`canvas_items` stretch); phones are held sideways too (portrait is retired, see [create-mobile-controls](../create-mobile-controls/SKILL.md)); no hover-only information; touch targets at least a button tall; finger drag and the right stick scroll any window (`ScrollSupport`). A menu is a grid for `MenuNav`; don't set `focus_neighbor_*`.

## Prove it
1. `godot --headless --path . --script res://tools/menu_audit.gd -- <screen>` prints the grid; add the screen to `tests/test_menu_nav.gd`; hint text in `tests/test_menu_hints.gd`.
2. **Screenshot it**: `xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --script res://tools/icon_shots.gd -- <mode> out.png` (or `dungeon_shots.gd`, `art_shots.gd`; add a mode when none shows your screen). Look at it before pushing; put the shot in the PR.
3. Run the controller-menus checklist, then every `tests/test_*.gd`.
4. Online: a screen that exists in the Online courtyard must work while the room keeps running (the character stops acting, the room doesn't pause).
5. Add what is cut or stubbed to [docs/todo.md](../../../docs/todo.md) (`todo-on-close`).
