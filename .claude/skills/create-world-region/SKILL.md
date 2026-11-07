---
name: create-world-region
description: Add a race's Open World region end to end: its zone, camps, four field bosses, god and arena, view and tests. Use when asked to build the skeleton, troll, demon or dragonkin lands, or to redo the orcs'.
---

# Create an Open World region (one race per PR)

The goblins' Scrapmoor and the orcs' Bloodfields are the models: read [orc-lands.md](../../../docs/design/orc-lands.md) (shortest), [goblin-lands.md](../../../docs/design/goblin-lands.md) and [open-world.md](../../../docs/design/open-world.md) (the race's bosses and god are sketched in "The 24 field bosses" and "The six gods"). Follow [create-boss](../create-boss/SKILL.md) and [boss-animation](../boss-animation/SKILL.md) for every boss; frame data is Proposed until Ricardo agrees ([workflow.md](../../../docs/content/workflow.md)).

## What a region is made of
1. **Zone and arena regions** (`data/world/regions/<id>.tres`, `<id>_arena.tres`, copy `warcamp*.tres`): `theme` (the dungeon theme: race, soldiers), `levels`, `camp_purposes` (new purposes need a row in `WorldGenerator.PACKS` and `CAMP_DECOR`), `boss_camps` (the four boss ids), `unit_prefix` (`data/units/<prefix><boss>.tres`), `gate_name`, `dungeon_name`, `purpose_names`, `boss_music` (boss id to track; `boss` until the sound thread has the track, brief in the design doc), `boss_script` (your `FieldBoss` subclass), `arena` (zone only) and the palette (recolor the ground kinds, the generator keeps the same kind names).
2. **Register it**: add the zone and then its arena at the END of `WorldRun.ALL` (the Online region number is the index; `WorldRun.zone_for(level)` picks the zone whose `levels.x` is the highest at or below the character's level, so levels with no zone fall to the one below). Nothing else names a race: `world.gd`, `WorldRunner`, `WorldLink` and `OnlineOuting` read the region.
3. **Bosses**: a `FieldBoss` subclass (copy `OrcBoss`): constructor makes helpers with `runner.add_minion(camp, unit, at, rank)` (guard `_restoring` is handled inside), `step()` is the mechanic, `yard_won()` / `holds(slot)` for a fall that is not final, events may carry a `"say"` line the scene shows. Helper unit ids go in `WorldRunner.HELPERS`. All state is ints, vectors, arrays or dictionaries (`WorldSnap` saves it). Event names are global in `world.gd`: do not reuse another boss's (`charge_aim`, `charge_end`, `jam`...) and do not reuse a `FieldBoss` constant name (the parser rejects it).
4. **The god**: a class extending `GodFight` (hooks `_arm`, `_run_phase`, `_phase_finished`, `_reset_phase`; `strikes`, `_burst`, `_nearest_to` are shared), a `RaceGod` .tres (`fight_script`, `phase_lines` five, `down_line`, `phase_music`), the unit, and the helper units. A god is untouchable by setting `parry_immunity_ticks = 3` each tick.
5. **Kits and units**: one generator per race (`tools/gen_orc_field_bosses.py`, built on `gen_goblin_bosses.py` helpers); `python3 tools/gen_boss_motions.py` after adding every move to its `MAP` (a different motion for each boss's signature) and `--check`.
6. **View**: a painter helper class like `OrcYards` (floor under the fighters, air over them), called from `WorldPainter._draw_yards` / `_draw_yard_air` by `is` checks; helpers whose body you draw yourself go in `ArenaView.SCENE_DRAWN`; a flame color per boss in `WorldPainter._flame_color`. Every mechanic needs a visible cause and a warning, never only a mark.
7. **Tests**: copy `tests/test_orc_bosses.gd` and `tests/test_gorthak.gd` (a map with a yard per boss, each mechanic, the win, determinism); update `tests/test_world_scene.gd` if levels now go to your zone; shots: `tools/world_shots.gd ... zone=<index in REGIONS>` (`camp5`..`camp8` the yards, `god1`..`god5`).
8. **Docs**: `docs/design/<race>-lands.md` with a **music brief per boss and god**, `open-world.md`, CLAUDE.md Project Status, `docs/todo.md`, the dependency map; then [add-anything](../add-anything/SKILL.md) and [todo-on-close](../todo-on-close/SKILL.md).

## Gotchas
- Python generators write `data/` only: run `godot --headless --path . --import` after adding a `class_name` script.
- A fighter has ONE buff slot (`FighterState.buff`): a later buff replaces the earlier.
- `FieldBoss.step` is not called while a yard sleeps; a boss that is KO still runs your `step` if you override it (Gorrek's twin does), so handle KO yourself.
- Screenshots under xvfb need `--rendering-driver opengl3`; the ALSA errors are noise.
