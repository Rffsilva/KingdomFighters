# Item icons

Decided 2026-10-25 (Ricardo: "I want menus to have a lot more icons instead of text, please create icons for each item in the game"). Menus show **icons first and text second**: an item is a tile you can read at a glance, and its name and numbers show for the focused tile (the mouse over a tile focuses it, so a stick, a finger and a pointer all see the same thing), with the name also as the tooltip.

## The system

- **One icon per item, found by its id.** Nothing in the game code names an item: `ItemIcons` (`scripts/game/item_icons.gd`) looks up `art/icons/weapons/<weapon id>.png` and `art/icons/armor/<art folder>.png` (an armor piece's `art_folder()`, so pieces that share a look, like the generic Light to Fortified tiers, share an icon). A new item gets its icon by being added to the tool below; `tests/test_item_icons.gd` fails for any weapon or armor piece without one.
- **Made from the models, not drawn twice.** `tools/gen_item_icons.py` renders each item again from its low-poly model (`tools/lowpoly/`), alone, tilted like an item on a shelf (weapons head to the upper right, armor from the front and side, gloves laid down like bracers, flails and whips hung from their handle, tomes and shields upright) and fitted in a 96 px square. Run `python3 tools/gen_item_icons.py` (or `weapons`, `armor`, `slots`, or item ids). The icon is only the item: its frame comes from the game, so rarity, tier and +level can change without regenerating anything.
- **The frame** (`ItemIcon`, `scripts/game/item_icon.gd`; `ItemTile` is a button holding one): a lighter-than-ink tile (so dark gear reads) with a rim in the color of its **rarity** (`ArtStyle.rarity_colors`: Normal grey, Uncommon blue, Rare gold, Legendary red), the **tier** as 1 to 4 small gold diamonds along the bottom left, the **+level** at the bottom right, one **socket** per gem slot down the right edge (a ring when empty, a filled disc with a gem), a **padlock** and dimmed art when the requirements aren't met, a red **weight** when armor is too heavy to wear, and a gold **check** on what is worn now.
- **Empty slots** show a dim silhouette of the slot (`art/icons/slots/`: main hand, off hand, helm, gloves, chest, pants), also made by the tool.
- **Menus**: choices are a grid of tiles with the focused item's name and numbers below; the Training Room's Character tab keeps its drop-downs but each option now carries the item's icon.

- **Skills** (built 2026-10-25, stage 2): a Skill has no art of its own. It is drawn as **the shape of its effect**, the one the arena draws (`EffectLooks`: a fireball, an arrow volley, a column of light, a quake, a fist, a kick...), as a grey glyph from `art/icons/skills/<shape>.png` (69 of them, modeled in `tools/lowpoly/skill_glyphs.py`) **recolored with its damage type's colors** by a shader (`art/ui/skill_icon.gdshader`: darkest grey to the type's shade, mid greys to its glow, white to its core). So every Skill, old or new, has an icon from its effect look alone. A Skill with no shape takes the glyph of what it is: **Heal**, **Dash** (a pass-through move), its buff's main effect icon (the buff icons of the HUD), or the motion it plays (a kick, a smash, a thrust, a slash, a throw, a volley...), else its weapon type's (a blade, a star, a sun, a bow). The tile's back is the damage type's color, dark; the rim says the kind (a Special stone, a **Super gold with 1 gauge pip**, an **Ultimate red with 3**); the weapon type is a small mark at the top left (a blade for Melee, a star for Magic, a cross for Holy, an arrow for Ranged, none for Neutral). The resolver is `SkillIcons` (`scripts/game/skill_icons.gd`); `tests/test_skill_icons.gd` fails for any Skill without a glyph. Shown in the gear chest's Skills tab (slots and choices as tiles, locked ones under a padlock), the level-up offers and the learned-Skills panel, and on the **fight HUD's Skill bar** (the icon with its keyboard key, pad button and cost; the Skill's name is no longer on the HUD).

Rules for every later icon: made from data or the models so new content gets one automatically; framed by the game, never baked; the name stays one hover or one focus away; icons never replace the numbers that decide a choice, they sit next to them.

## Stages (one PR each)

| Stage | What | Status |
|---|---|---|
| 1 | The icon system, every weapon and armor piece, the **gear chest**'s Equipment tab, icons in the Training Room's Character tab | **Built 2026-10-25** |
| 2 | **Skills**: Specials, Supers and Ultimates in the gear chest's Skills tab, the level-up offers and learned-Skills panel, and on the fight HUD's Skill bar (the Training Room's drop-downs and the Characters screen's gear pickers stay text, see [todo.md](../todo.md)) | **Built 2026-10-25** |
| 3 | **Gems, jewels, potions, gold, buffs and statuses**: the Gemsmith (gear lists, gem pouch, chest), the HUD's drops | Not built |
| 4 | **Archetypes** (the creator's page, the Kingdom slots), the main menu, the Gatekeeper, the Glossary and the rest | Not built |

See [todo.md](../todo.md) for what each stage waits for.
