---
name: create-npc
description: Add or change a Kingdom Fighters NPC (a courtyard handler, a shopkeeper, the Scrapmoor's Quartermaster or goblin folk) as a low-poly figure - its entry in data/kingdom/npc_cast.json (look, armor, weapon, race, size, act), its idle timing in NpcMotion, where the painter stands it, its shadow and highlight, and the test. Use whenever a new person stands in a scene or an NPC's look changes.
---

# Create an NPC

Since 2026-11-07 (depth pass, Ricardo: "NPCs still feel very 2D") NPCs are drawn by the fighters' own painter, so they have the models' volume and light, five drawn facings, an idle and real weapon moves. Never draw a person as vector shapes (trapezoid and circle) again. Read [art-bible](../art-bible/SKILL.md) and [depth-pass](../depth-pass/SKILL.md) first.

## 1. The cast entry
Add the NPC to `data/kingdom/npc_cast.json` (read by `NpcFigures`, `scripts/game/npc_figures.gd`):
- `look`: `Appearance` fields (sex, face, hair, hair_color, facial_hair for men, jewelry for women only, skin, eye_color, markings, clothes_color, armor_dye).
- `armor`: `helm`, `chest`, `gloves`, `pants` paths. **A human NPC wears an outfit made for its job** (2026-11-08, Ricardo: "they lost their character and look like generic humans", "dedicated models for each of them, more based on what their roles are"): a set of four pieces in `tools/lowpoly/npc_armor.py` (`SETS`, the smith's apron and tongs, the banker's eyeshade, the Herald's quartered tabard...), rendered with `python3 tools/gen_lowpoly_art.py <set>` into `art/armor/npc_<set>_<piece>/`, and written as `data/npc_gear/<id>.tres` by `python3 tools/gen_npc_gear.py` (outside `data/armor`, so no catalog, loot table or icon check sees them). Never borrow a player or soldier set; `tests/test_npc_figures.gd` fails when two human NPCs share a chest piece or an outfit has no art. Build the silhouette round the job (a hat, a tool at the belt, something on the back), see the other sets for the helpers (`_sleeves`, `_legs`, `_belt`, `_key`). Leave a helm out when the face or hair is the NPC's mark; list helms that cover the hair in `HIDE_HAIR`.
- `weapon`, `off_hand`: `WeaponData` paths. **Every named NPC holds a tool of its own** (2026-11-08, Ricardo: "give them their own tools instead of just reusing the normal assets"): model it in `tools/lowpoly/npc_tools.py` (`WEAPONS`, grip at the top, see the other tools), add a row to `TOOLS` in `tools/gen_npc_gear.py` (its id, name and the weapon whose moves and hold it copies; `data/npc_gear/tools/<id>.tres`), render with `python3 tools/gen_lowpoly_art.py <tool id>`. Never point a cast entry at a player weapon. Empty for none.
- `race`: a `RaceData` path for a non-human (goblins take the race's own body and head).
- `size`: percent of a fighter (handlers about 104 to 110 so they read as figures of authority; kids 60).
- `act`: the weapon move played in the NPC's act window (`light`, `medium`, `heavy`, `unique`) or empty.
Pick armor and a weapon that say the NPC's job at a glance, and keep the outfit distinct from the others.

## 1a. Build and the camps' folk
Give each named NPC its own build in the cast entry: `size` (height percent), `width` (body width percent: the smith 124, the Weapon Master 90) and `lean` (a stoop, per mille of height; Helper and Timeline Manager). Width and lean are view only (`CharacterPainter.build`, `lean`). Civilians of the camps wear **work gear by job** over their race's body: `_jobs` in the cast file maps a job (`stir`, `hammer`, `dice`, `fuse`, `dig`, `pray`, `drum`, `wash`) to a helm and a chest, and `figures.draw_as(..., job)` applies it (kids and idle folk stay in rags). A new camp job needs a `_jobs` row and, if no outfit fits, a helm and chest in `npc_armor.py` (cook, digger and acolyte are job-only sets).

A race's civilians carry an `echo` (an `art/armor/echo_<race>_paint` folder, `tools/lowpoly/god_tokens.py`); `NpcFigures.VARIANTS` `devout` decides which of a crowd wear it. A new race's civilian entries need it.

## 1b. Life: looks, glances, pacing (`NpcMotion`, `NpcFigures.live`)
An NPC must not stare at the character (Ricardo 2026-11-08). `NpcFigures.live` decides each frame: it faces the character while the character uses it or stands within `CLOSE_RANGE`, **glances** at the character for `GLANCE_LENGTH` ticks every `GLANCE_EVERY` when within `GLANCE_RANGE`, and otherwise looks about on its own list (`NpcMotion.LOOKS`, facings with a hold time). Give every new NPC a `LOOKS` row (a guard scans, a smith watches his work), an optional `PACE` row (a short beat to and fro for NPCs standing in the open, never behind a counter; it stops where it is when used) and `REPEAT` (the smith's hammer falls three times in his act window). Role animation is the weapon move chosen by `act` plus these; a Scrapmoor NPC calls `NpcMotion.glancing` / `idle_facing` itself (see the Quartermaster in `world_painter.gd`). Do not call `facing_index` toward the player unconditionally.

## 2. Timing and placement
- Courtyard NPCs need a row in `NpcMotion.DEFS` (breath and act timing; `tests/test_npc_motion.gd`).
- The courtyard painter's `_npc_begin` draws any id in the cast as a figure (shadow, gold ring while lit, turning toward the character within `NpcMotion.NOTICE_RANGE`), so a new courtyard NPC only needs its draw function to call `_npc_begin` with its spot. Counters and props in front of it are drawn by their own functions after it.
- Elsewhere (Scrapmoor), call `figures.draw(canvas, id, feet, toward, act, tick)` (turns one step at a time) or `figures.draw_as(...)` for crowds sharing one figure (facing set at once, `walk_ticks` > 0 walks). Draw its shadow with `Depth.cast` first, and anything it stands behind after it.

- **A held tool that is not a weapon** (the Timeline Manager's hourglass, the old Gemsmith's gem): give the figure the closest weapon for its pose and silhouette (a staff, a wand, a tome) and draw the tool as a small prop beside its hand in the painter after `_npc_begin` (`_draw_timeline` floats an hourglass at the hand and turns it over in the NPC's act window, read from `NpcMotion.DEFS`). Props are fine as vector shapes; people are not. Use `armor_dye` in the look to bring a set's colors into the NPC's own (the Timeline Manager wears the Archivist hood dyed purple over the arcane robe).

## 3. A new courtyard stop (an NPC with a page)
Everything a stop touches, as the Timeline Manager did (2026-11-07):
- `CourtyardLayout`: the counter or stand rect (in `walls()` if solid), any solid prop beside it, a `spawn_<id>` inside the spot's area and clear of the walls by a body radius, and a row in `spots()`.
- `courtyard.gd`: the page node (`_ready`), `start_point`, `use_spot` (pause, hide touch, open), `_menu_up`, `_on_<id>_closed` (save, unpause, cooldown) and `_spot_text`.
- `online_courtyard.gd`: its own `use_spot` branch (the room goes on, no pause) and `_on_<id>_closed` calling `link.update_sheet` when the page changes the character; `ServerCourtyard.SPOTS`.
- `StopReveal.RULES` if it opens later, `QuestGuide.NAMES`, a card in `data/tutorial/kingdom_tour.tres` (raise `load_steps`), the Glossary's "Your Kingdom" line and the part of the system it serves.
- The painter: the NPC, its counter and props in `props()` sorted by their ground y; the page built like `weapon_master.gd` (CanvasLayer, `MenuHeader`, `MenuHints`, a Close button; build on first `open` too, so a test can open it at once).
- `tests/test_courtyard.gd` (the spot list, spawns clear of walls, the return spot), a test of its own for the rules and the page, and screenshots of the stop and the page.

## 4. Check
- `godot --headless --path . --script res://tests/test_npc_figures.gd` and `test_npc_motion.gd` (every cast entry loads, every courtyard NPC has a figure and its own outfit, acts are real moves, turning steps, glances are short, pacing stays in its beat).
- A contact sheet of the whole cast: `xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/npc_sheet.gd -- out=npcs.png [ids=a,b] [facing=2|all] [act=0.5]` (`facing=all` shows one NPC's five drawn facings).
- Shoot it: `tools/courtyard_shots.gd at=x,y`, `tools/dungeon_shots.gd hall`, or the Scrapmoor scenes of [look-book](../look-book/SKILL.md). Look at it facing the camera and turned toward the character.
- Run [add-anything](../add-anything/SKILL.md) for a new NPC (quest guide stop, Glossary, tour card if it is a stop).

## Crowds and children

A crowd that shares one figure passes a variant to `NpcFigures.draw_as(..., job, variant)` (the thing's seed): `NpcFigures.VARIANTS` gives each a size and width of its own and some go bare headed. A child's entry (`<id>_kid`) has `head` (percent, about 128) and a slight `width` so it reads as a child and not a small adult.

## The Kingdom's folk at the outposts (2026-11-12)

Every land's outpost has three humans beside the Quartermaster (`WorldAlive.FOLK`: id, offset from the outpost, the prop it works at), drawn by `WorldAlive._draw_folk` with `figures.draw`, `NpcMotion` rows of the same id (glances, looks, act). A new one is a row there, a cast entry and an outfit. **Art budget:** art/ is near its 160 MB cap; a new outfit's legs are the costly part (every walk frame), so borrow an existing NPC's pants unless the legs are the NPC's mark.

## The courtyard's quarters (2026-12-04)
The courtyard is six quarters around a square ([castle.md](../../../docs/design/castle.md#the-courtyard-in-quarters-built-2026-12-04-positions-proposed)): put a new stop in the quarter of its job, with its rect inside that quarter's rect in `CourtyardLayout.quarters`, its spawn inside the spot's area and 24 px clear of walls, and no solid building touching another (`tests/test_courtyard.gd` checks all of it). The hearth and the feast table are in the Work yards, not the great hall.
