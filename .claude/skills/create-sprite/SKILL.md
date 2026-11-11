---
name: create-sprite
description: Make sprites for Kingdom Fighters in the game's own pipeline: low-poly models in tools/lowpoly/ rendered flat-shaded by the generators (fighters, armor, weapons, races, bosses, and world art such as floors, walls, chests and props), 5 drawn facings mirrored to 8 directions, deterministic, no external art tools. Use this whenever you add or change any sprite, model or picture drawn in the world (a new armor piece, weapon, race head, boss, floor or wall stone, chest, prop, set dressing), even if the user only says "draw", "model" or "make it look like...".
---

# Create a sprite

**Look rules first:** read [art-bible](../art-bible/SKILL.md) (what never changes, where the look is set, the art revamp's status) before making art, and run [art-audit](../art-audit/SKILL.md) and the [look-book](../look-book/SKILL.md) scenes it shows up in before calling it done.

The whole game is **sprite based**: every sprite is a small **3D model rendered flat-shaded to PNGs by our own Python tools**, never a hand drawing, never live 3D, never a flat shape in a painter (Ricardo, 2026-10-26: 8 directions, not 360, movement and aiming deterministic for rollback). Outside tools (SpriteCook, Mojulo, AI image makers) are not part of the pipeline; a model made elsewhere is rebuilt here. Style rules: [art-style.md](../../../docs/design/art-style.md) ("The rules in short"); sprite structure and file names: [art.md](../../../docs/design/art.md#art-files).

Run [add-anything](../add-anything/SKILL.md) before calling it done. Icons of the new thing are the [create-icon](../create-icon/SKILL.md) skill; weapons and armor have their own `create-*` skills, which point back here for the art.

## The model and the renderer (`tools/lowpoly/mesh.py`)
- Coordinates are **screen pixels**: x right, y toward the camera (south), z up. Build every model **facing +y** (the "S" direction); the renderer turns it (`YAW`: S 0, SE 45, E 90, NE 135, N 180). Heights stay 1:1, the ground is squashed by `DEPTH` 0.5.
- Primitives: `box`, `column` / `loft` / `tube` (rings of n-gons), `sphere`, `cone`, `slab` (an extruded outline). A `Mesh` can be moved, rotated, scaled and added to another; `glow=True` skips shading (eyes, gems, embers), `.holdout()` only hides what is behind it (the base body under armor).
- One flat color per triangle, light from the top left, `FACET_JITTER` so flat areas still read faceted, a thin ink rim around each layer. **Cloth and fur are cut into uneven facets, metal and wood stay crisp.** No gradients, no outlines drawn by hand. Rendered at `RES` 3 with supersampling; the game shows it at `art_scale` 1/3.
- The renderer is deterministic: no `random` without a fixed seed (the terrain models use an integer hash, `_hash` / `_rand`).

## Where each kind of sprite comes from
| What | Model | Generator and output |
|---|---|---|
| Base human, faces, hair | `human.py`, `looks.py` | `python3 tools/gen_lowpoly_art.py base` (and `hair`) → `art/human/` (5 facings `S SE E NE N`, mirrored for W, SW, NW by the game) |
| Armor piece | a builder in `armor.py`, listed in `SETS` (slot → art folder, builder); tiers in `tier_armor.py`, bosses in `boss_armor.py` | `python3 tools/gen_lowpoly_art.py <set>` → `art/armor/<armor id>/` (only the body part the piece covers). Dyeable colors in `DYES`, helms that hide hair in `HIDE_HAIR` |
| Weapon | `weapons.py` `WEAPONS` (builder, canvas size, centered?); shields `SHIELDS`, books `BOOKS`, gloves `GLOVES`, dangling heads `HEADS` | `gen_lowpoly_art.py weapons` → `art/weapons/<id>/weapon.png` (grip at the top) |
| Race head or body | `goblin.py`, `skeleton.py` (+ a `RaceLook` in `art/style/races.tres`) | `gen_lowpoly_art.py goblin` / `skeleton` |
| Boss | `boss_armor.py`, `boss_weapons.py`, `grave_boss_*.py` | same generator, see [bosses.md](../../../docs/design/bosses.md) |
| **World: floors, walls, wall caps, chest** | `terrain.py`; props (wood, cloth, portcullis, spikes, torch, dressing) in `props.py` (grey reliefs modeled flat in x and z with y as relief height) | `python3 tools/gen_terrain_art.py` → `art/terrain/`; the game tints them (`TerrainArt`), so a **new dungeon theme needs no new art**, only colors in `tools/gen_dungeon_looks.py` |
| Skill, item, menu and status icons | `skill_glyphs.py`, `loot_glyphs.py`, `menu_glyphs.py` | the [create-icon](../create-icon/SKILL.md) skill |

## Steps
1. **Find the closest existing model** and copy its shape: the sizes, anchors and canvas sizes are a contract with the game (`art/human/rig.tres`; part canvases legs 70×44, body 116×84, head 84×72, arm 32×30 at 3x; a part may reach below its anchor by `legs_drop`, `body_drop`, `head_drop`). The human is about 4 heads tall, 95 px on screen; constants are at the top of `human.py`.
2. **Palette**: reuse the material colors at the top of `armor.py` / `weapons.py` (steel `#4a4d55`, red cloth, gold trim, leather, ...); world stone is rendered grey and tinted by the theme. Damage-type and UI colors come from the `ArtStyle` resource, never hard-coded in game code.
3. **Write the model** in the right file, register it (`SETS`, `WEAPONS`, `terrain.py`'s exports...), and generate **only that group** (`gen_lowpoly_art.py <group>`) so other files don't change.
4. **Reimport**: `godot --headless --path . --import` (new files and any new `class_name`). Commit the PNGs and their `.import` files.
5. **Look at it.** Facings, walk frames and moves: `xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/art_shots.gd -- <sheet|moves|arena|tiers|levels|hair|lineup> out=<file.png>` (modes in its header). World art: `tools/dungeon_shots.gd` (hall, dungeon rooms) and the courtyard shots. Put before / after in `docs/screenshots/` when the look changes a lot. Check readability: a floor must stay quieter than the monsters on it, fighters brighter than the world.
6. **Check the blast radius**: `git status art/` shows only the files you meant. Hair must stay out of the body (`python3 tools/hair_audit.py --check`). Armor must not clip the base body (the holdout hides it, leave nothing to cut by hand).
7. **Tests**: `tests/test_item_icons.gd` (a new piece needs its icon), `test_terrain_art.gd`, `test_dungeon_dressing.gd`, the archetype's `test_<name>.gd`, `test_races.gd` as they apply.

## Environment props and set dressing
Floors, walls, caps, chests **and the props** are modeled ([the world](../../../docs/design/art-style.md#the-world-2026-10-25-built)): wood planks, cloth, the portcullis, spikes, the torch and the set dressing's solid pieces are in `tools/lowpoly/props.py`, listed in `FLAT_PROPS` (looked at straight on, for textures) or `MODEL_PROPS` (a standing model, with its anchor) in `tools/gen_terrain_art.py`, and drawn by `TerrainArt` (`draw_wood_face`, `draw_wood_top`, `fill` for any polygon, `draw_prop` for a standing model, anchors in `PROP_ANCHORS`). Models are grey and white so the painter tints them with an `ArtStyle` or dungeon theme color. A new prop kind: model it in `props.py`, add it to the generator and to `PROP_ANCHORS`, draw it in `courtyard_painter.gd` or `dungeon_dressing.gd` (kinds are `DungeonDressing.FLOOR_KINDS`, `WALL_KINDS`, `ROOM_KINDS`; placement is a pure integer hash of the dungeon seed, **art only**, no collision, nothing in the sim), extend `tests/test_terrain_art.gd`. **Still flat** (on the [to-do list](../../../docs/todo.md)): ground marks and plants of the dressing, the pen's earth, the Bank's roof and vault door.

## Rules that never bend
- **Art stays separate from gameplay**: nothing in `scripts/sim/` reads art; a sprite never changes hitboxes (the body in the sim stays `body_radius` 24, size comes from races).
- 8 directions, no free rotation. Anything that must point somewhere is drawn per facing, or rotated by code to one of 8.
- Everything is reproducible from the model: no hand-edited PNGs. Fix the model and regenerate.

## Capes, hands and icons (art review 2026-11-10)

- A cape is dyed by its color key, so its detail is shape only: `armor.cape` gives folds, a rolled hem and a collar roll. Keep a player's cape off the floor (`bottom` 7 or more).
- One accessory per set that floats or glows (a wheel, a halo or wings, not all three).
- A glove icon is the forearm and fist as a pair (`gen_item_icons.glove_icon`), not the whole sleeve.
- A full `gen_lowpoly_art.py` run takes about 20 minutes; run it in the background, then `godot --headless --path . --import`.
