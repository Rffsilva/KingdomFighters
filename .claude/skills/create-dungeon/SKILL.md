---
name: create-dungeon
description: Generate, preview, tune or extend procedurally generated Kingdom Fighters dungeons (maps from the start room to the chest, with rooms, enemies, gates, traps and one chest per player). Use this whenever the user wants a dungeon or dungeon map made, shown or tested for a seed, level or party size, a new dungeon theme or level, a new room kind, trap or gate type, or changes to how dungeons generate, even with loose wording like "make me a crypt map", "a harder level 3" or "show me seed 12".
---

# Create a Dungeon

Dungeons are built by `scripts/sim/dungeon_generator.gd` from a **theme**, a **level** (1 to 4), a **seed**, the **party's size** and the **monster level**: the same five inputs always give the same map (online co-op sends only those). Read [docs/design/dungeons.md](../../../docs/design/dungeons.md) first: it has the level rules (decided with the user), the map format and what isn't built yet. The map's fields are documented in `scripts/sim/dungeon_map.gd`. Follow [docs/content/workflow.md](../../../docs/content/workflow.md) for tests, docs and the PR.

**Before you call it done, run the `add-anything` skill** ([checklist](../add-anything/SKILL.md)): the icon, sound, text and other systems a new dungeon theme or room kind must be hooked into.

Playing a dungeon (the gate hall and the Gatekeeper, `DungeonRunner`, `dungeon.gd`) is built for a solo player, see "Playing a dungeon" in the design doc; gates, chests and co-op are follow-ups. This skill makes the maps. After a change to the generator, run `tests/test_dungeon_run.gd` too, and look at a run with `tools/dungeon_shots.gd`.

## Generate and look at a map
```
python3 tools/dungeon_preview.py crypt 3 12 --party 2 --mlevel 10      # writes docs/screenshots/dungeons/crypt_3_seed12.png
python3 tools/dungeon_preview.py crypt 4 7 --party 2 --mlevel 10 --save # also data/dungeons/samples/crypt_4_seed7.tres
```
It needs Godot 4 (`GODOT` env var, `~/godot/godot` or `godot` on the PATH; cloud sessions download it as `.github/workflows/deploy-web.yml` does, then `godot --headless --path . --import` once). **Open the PNG and look at it**: rooms by kind, a white border on rooms whose doors lock, enemies by rank (white grunt, yellow champion, orange elite, magenta fighter, red boss), red spikes, blue lever, cyan plate, brown gate, gold chests, green start.

Try several seeds and party sizes (1 and 4) before showing the user one. Tell them the seed, so they can ask for it again. Keep previews for the PR under `docs/screenshots/dungeons/`.

## What the user can ask for
- **A map**: pick a theme and level (ask only if missing; default the Crypt), a seed (pick one, show it), party size and level (default 1 and 1). Show the preview and the numbers (rooms, enemies, gates).
- **Tune a level or theme** (more enemies, a different mix, bigger rooms, more gates): numbers live in `data/dungeons/themes/<theme>.tres` and `.../<theme>/level_<n>.tres`. Change data, never hard-code in the generator. The four crypt levels' rules (what each level holds and ends with) were decided by the user: don't change them without asking.
- **A new theme**: copy `crypt.tres` and its four levels, set `id`, `race` and `bosses`. A theme needs its race in `data/races/` (see [docs/design/races.md](../../../docs/design/races.md)) and the unit types in `data/units/`; check them before promising a theme. Bosses of a race aren't built yet: say the theme's `bosses` ids are placeholders until they exist. Add the theme to `DungeonRun.THEMES` and the test's `THEMES` list, save its samples (`dungeon_preview.py <theme> <level> 7 --party 2 --mlevel 10 --save`), add a menu emblem (`m_dungeon_<id>` in `tools/lowpoly/menu_glyphs.py`, then `python3 tools/gen_item_icons.py menu`) and a look with a **dressing set** (every theme gets one: wall art, torches, floor decals and rugs that fit it, drawn by `scripts/game/dungeon_dressing.gd`): add an entry to `LOOKS` in `tools/gen_dungeon_looks.py` (copy the Crypt's or Graveyard's, change colors and densities, keep room-specific props first), run `python3 tools/gen_dungeon_looks.py`, add the theme to `tests/test_dungeon_dressing.gd`'s `THEMES`, and screenshot a few rooms (`tools/dungeon_shots.gd -- dungeon out.png theme=<id> room=<kind>`) for the PR. New prop kinds are drawn in `DungeonDressing` (art only, hash placement from the seed, never the engine's random).
- **A new room kind, trap or gate type**: the generator needs a code change. Keep it integer-only, deterministic (use `DungeonRng`, never the engine's random numbers or float math) and symmetric (no player-only rules). Add the kind to `DungeonMap`'s documented list, the preview's colors (`tools/dungeon_preview.py`) and a test. Overview rules still hold: no loot on the floor, no interact button (levers are attacked, plates are stepped on).
- **A new level**: add `level_<n>.tres`, list it in the theme's `levels`, and extend the level table in `docs/design/dungeons.md` and `test_dungeons.gd`.

## Rules the generator keeps (tests enforce them)
- Same inputs, same map; the layout doesn't depend on the party.
- Every floor tile is connected; rooms don't touch; spawns and features are on the floor of their room; no enemy shares a tile; the start room has no enemies.
- One chest per player in the chest room, slot = player; the boss room is optional and off the chest room.
- Gates can't be bypassed, and each one's switch is reachable before it.
- Mini-bosses (and only they) carry a gold `drop`, the same whatever the party; gold is shared and picked up by walking over the coins.
- Walls cover every tile that touches the floor, never the floor, and a fighter can't walk out of the map.

## After changing the generator
1. `godot --headless --path . --import`, then `godot --headless --path . --script res://tests/test_dungeons.gd` and every other `tests/test_*.gd`.
2. If the generator's output changed, regenerate the samples (`--save`, party 2, level 10, seed 7, levels 1 to 4) and the screenshots; `test_samples` fails until you do.
3. Update `docs/design/dungeons.md`, add a dated entry to `docs/decisions.md`, then commit, push, open the PR and merge it once checks pass (project instructions).
