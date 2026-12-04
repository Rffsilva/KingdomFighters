---
name: create-icon
description: Make an icon for Kingdom Fighters the way the game already does it: a glyph or item model rendered to art/icons/ by tools/gen_item_icons.py, framed and recolored by the game (rarity rim, tier diamonds, +level, sockets, damage-type shader), found by id with a test that fails if it is missing. Covers weapon, armor, Skill, gem, jewel, potion, status, buff, menu, rank and archetype icons. Use this whenever a new item, Skill, gem, status, buff, menu entry or anything shown as a tile or chip needs an icon, or an icon looks wrong, even if the user only says "it needs a picture".
---

# Create an icon

**Look rules first:** read [art-bible](../art-bible/SKILL.md) (what never changes, where the look is set, the art revamp's status) before making art, and run [art-audit](../art-audit/SKILL.md) and the [look-book](../look-book/SKILL.md) scenes it shows up in before calling it done.

Icons are **made from data or from the item's model, never drawn twice and never baked with their frame**; the game finds one by the item's id and draws the frame around it, so rarity, tier, +level and gems can change without regenerating anything. The system and every stage are in [item-icons.md](../../../docs/design/item-icons.md): read it first. Style: [art-style.md](../../../docs/design/art-style.md#ui). Modeling basics are the [create-sprite](../create-sprite/SKILL.md) skill (same `tools/lowpoly/mesh.py`). Menus that show icons follow [create-ui](../create-ui/SKILL.md).

Rules for every icon: **made from data or the model so new content gets one automatically; framed by the game; the name stays one hover or one focus away; icons never replace the numbers that decide a choice, they sit next to them.**

## Which kind, and where it comes from
| Icon of | How it is made | Output (found by) | Game code |
|---|---|---|---|
| **Weapon** | its own model, tilted head to the upper right (shields and books upright, flails and whips hung from the handle, gloves laid down) | `art/icons/weapons/<weapon id>.png` | `ItemIcons` |
| **Armor piece** | its model, front and side (yaw 28°), 96 px | `art/icons/armor/<art folder>.png` (pieces sharing a look share an icon) | `ItemIcons` |
| **Empty slot** | white silhouette of a typical item | `art/icons/slots/<slot>.png` | `ItemIcon.set_empty` |
| **Skill** | no art of its own: the **shape of its effect** (`EffectLooks`) as a grey glyph, **recolored by element** with `art/ui/skill_icon.gdshader`; two corner marks (stat needed top right, status inflicted bottom right) | `art/icons/skills/<shape>.png`, `skills/marks/` | `SkillIcons` (a Skill with no shape takes Heal, Dash, its buff's icon, its motion's or its weapon type's glyph) |
| **Gem** (17 kinds × 3 sizes), **jewel**, **potion**, **gold** | cut stone in the kind's color with its symbol (`loot_glyphs.py`), crystals, flask, coin | `art/icons/gems/<gem id>_<0..2>.png`, `art/icons/loot/` | `ItemIcon` (count "x3") |
| **Status effect** | grey glyph recolored by the status's element (`EffectLooks.status_types`) | `art/icons/status/<status id>.png` | `SkillIcons.status_colored` |
| **Buff** | one white silhouette per effect, tinted by `ArtStyle.buff_icon_colors`, 1 to 3 arrows for the tier | `art/ui/buffs/` | `BuffIcons` |
| **Survivor run-level card** | grey glyph per Empower axis, boon, Magnet, Health stat, plus the `mark_up` / `mark_evolve` corner marks (`card_glyphs.py`), recolored by `CardIcons.TINTS`; upgrade and Evolve lay the mark on the Skill's colored icon, Empower lays the Skill's icon as a badge | `art/icons/cards/<key>.png` (group `cards`) | `CardIcons` (`survivors.gd`, `survivors_party.gd`) |
| **Skill tree node** | none per node: a grey glyph of what it does, picked by `tools/tree_icons.py` from its fx keys (the tree's own glyphs in `node_glyphs.py`, a status, a star chart axis), recolored by play style or element | `art/icons/nodes/<key>.png` (group `nodes`), the node's `icon` in `data/skill_trees.json` | `TreeIcons` (`skill_tree_screen.gd`) |
| **Main menu entry, monster rank, dungeon emblem** | `menu_glyphs.py` | `art/icons/menu/<entry>.png`, `rank_*.png`, `dungeon_<theme id>.png` | `main_menu.gd`, the Gatekeeper |
| **Archetype** | none: its **starting main-hand weapon's icon** (`ItemIcons.archetype_texture`) | | creator, Kingdom slots, Gatekeeper party |

## Frame and recoloring (done by the game, not the PNG)
`ItemIcon` (`scripts/game/item_icon.gd`) draws: a tile lighter than ink, a rim in the **rarity** color (`ArtStyle.rarity_colors`), **tier** as 1 to 4 gold diamonds bottom left, **+level** bottom right, one **socket** per gem slot on the right edge, a **padlock** and dimmed art when requirements are unmet, a red **weight** when armor is too heavy, a gold **check** when worn. A Skill tile's back is its element's dark color, the rim says the kind (Special stone, **Super gold with 1 pip**, **Ultimate red with 3**), a small mark top left says the weapon type. `ItemTile` is a button that holds one (the focused one shows the name and numbers; `FocusRing` draws the focus on top). Never draw a rarity, tier or level into the PNG.

## Steps
1. **Does it already get an icon?** Most new content does with no art: a weapon or armor piece with a model, a Skill whose effect look already has a glyph, an archetype with gear. Check with the tests before drawing anything.
2. **Model the glyph** if it is new: a new effect shape or status in `skill_glyphs.py` / `loot_glyphs.py` (greys: `CORE` white, `LIGHT`, `MID`, `DARK`, so the shader can recolor them; helpers `poly`, `disc`, `ring_`, `star`, `flame`, `spike`...), a new menu emblem in `menu_glyphs.py` (gold and bone), a new gem kind in `loot_glyphs.py` (`ATTRIBUTE_COLORS`, its symbol; weapon gems are lozenges, armor gems rounded hexagons). Glyphs are modeled **flat in x and z**, facing +y, one idea per glyph, readable at 32 px.
3. **Register it** in that file's dict (`GLYPHS`, `STATUS_GLYPHS`, `MENU_GLYPHS`, `ATTRIBUTE_COLORS`, `JEWELS`, `POTIONS`) and, for a Skill, add its effect shape in `art/style/effects.tres` (`EffectLooks`) so `SkillIcons` can find it.
4. **Render it**: `python3 tools/gen_item_icons.py <group or ids>` (groups: `weapons`, `armor`, `skills`, `gems`, `loot`, `status`, `menu`, `cards`, `slots`). Only your files should change (`git status art/icons/`). `godot --headless --path . --import`. Commit the PNGs and `.import` files.
5. **Look at it** in the menu that shows it: `xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --script res://tools/icon_shots.gd -- <chest|chest_skills|sheet|skills|loot|smith_gear|smith_gems|status|menu|archetype|slots|gate|glossary|dropdown|training|hud|offer|drops|pickers|card|...> out.png` (modes in its header). Check it reads at its smallest size (the Training Room drop-downs use 32 px, the HUD's Skill bar and status chip are small), against its tile, dimmed under a padlock, and next to its siblings: **how many identical looks are there?** (`tools/skill_glyph_stats.gd` counts Skill looks; the stat and status marks exist because 488 Skills shared 64 glyphs).
6. **Tests**: `tests/test_item_icons.gd` (every weapon and armor piece), `tests/test_skill_icons.gd` (every Skill), the Glossary test if the Glossary shows it inline. A missing icon must fail a test, never silently show a blank tile.
7. **Words and sound**: tooltip and name on focus, a Glossary line for a new status or mark, and the sound of whatever the icon opens ([add-anything](../add-anything/SKILL.md) steps 5 and 7).

## Move diagrams and poses (the Weapon Master, 2026-11-12)
The Weapon Master shows a family's 3 enders and 3 Uniques as pictures, two kinds:
- **The diagram on each tile** is drawn live from the move's data by `MoveDiagram` (`scripts/game/move_diagram.gd`): the hit box, cone or circle (`reach`, `half_width`, `cone_percent`, `area_radius`), shot dots (`projectile` speed x lifetime), a dashed carry arrow (`move_distance`), a pull or shove arrow (`push_distance`), a star sized by damage, the status icon (`hit_status`) and the job emblem and rim color. No art to make: a new move's diagram comes from its numbers. Its **job** is the lead word of its purpose line in `tools/gen_weapon_moves.py` (`balanced`, `single target`, `reach`, `mobility`, `crowd`, `control`, `damage over time`, `space`: `MoveDiagram.JOBS`), so every purpose line starts with one of those words and a colon (`DEFAULT_UNIQUE_JOB` sets the first Unique's).
- **The pose in the detail column** is a PNG per move, `art/icons/moves/<action id>.png`, a frame of the fighter mid-move rendered by `python3 tools/gen_move_poses.py <family>` (all families with no argument; it runs `art_shots.gd` `moves` mode, crops and lifts the brightness). A new weapon family runs it, then `godot --headless --path . --import`, and commits the PNGs and `.import` files.
- Check: `tests/test_weapon_master_window.gd` fails when a family's move has no pose or no diagram job; shots with `tools/weapon_master_shots.gd` (`weapon=<weapon folder id> picks=e,u focus=kind:index`, desktop 1280x720 and phone 844x390).

## Pitfalls
- A glyph with its own colors can't be recolored by the damage-type shader: keep Skill and status glyphs **grey**; only gems, jewels, potions, coins and menu emblems carry color.
- Don't give two things the same look when the player must tell them apart (the Skill marks fixed this once already).
- An icon replaces text only where the name is one focus away; numbers that decide a choice stay as text beside it.
- Icons are 96 px files fitted with `PAD` 7; anything larger is the game's job (`ItemIcon` scales), not a bigger file.
