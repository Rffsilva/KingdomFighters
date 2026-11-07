---
name: create-boss
description: Add a boss, a field boss or a god end to end: the unit and its kit, its signature mechanic, its look and motions, its unique, the fight, tests and docs. Use when asked to add or redesign a boss, a yard boss in the open world, or a race's god.
---

# Create a boss (or a god)

Rules of a boss ([bosses.md](../../../docs/design/bosses.md), [boss-uniques.md](../../../docs/design/boss-uniques.md)): **slow, telegraphed, heavy hitting; never stunned and never moved; a signature mechanic no other boss has; one boss-only unique drop** (legendaries and uniques drop only from bosses). Frame numbers are Proposed until Ricardo agrees ([workflow.md](../../../docs/content/workflow.md)). A god is bigger than a boss: 5 phases, 10 to 15 minutes ([open-world.md](../../../docs/design/open-world.md), "The six gods", [goblin-lands.md](../../../docs/design/goblin-lands.md) for the goblins').

## Steps
1. **Design first** in the doc of its place (the dungeon, the zone, `boss-uniques.md`): the name, the story in one line, the mechanic and how a party wins it by reading and positioning, the phases. Check no other boss has the mechanic. Propose the numbers and wait when the frame data is new.
2. **The unit**: a `UnitData` (category Boss) with `weapon`, `specials`, `ai`, `phases`, `summon_unit`, `ward_unit` as needed, written by a generator (`tools/gen_goblin_bosses.py`, `gen_skeleton_bosses.py`, `gen_late_bosses.py`, `gen_field_bosses.py`: copy the closest one). Telegraph every move (`ActionData.telegraphed`). Health is solved from a target fight length.
3. **Mechanic**: sim rules in `scripts/sim/` (`BossRules`, `BossPhase`, `FieldBoss` for the Scrapmoor's field bosses; a region of another race has its own `FieldBoss` subclass named by `WorldRegion.boss_script`; a god extends `GodFight` (phases, rests, floors, checkpoints, `strikes`) and is named by `RaceGod.fight_script`, `SkrabbaFight` is the model), integer math only, deterministic, copyable by `StateUtil`; the Online game and rollback must agree.
4. **Look**: a model and armor/weapon in `tools/lowpoly/` (`boss_armor.py`, `boss_weapons.py`), then **motions** with [boss-animation](../boss-animation/SKILL.md): every move gets a `boss_*` motion in `tools/gen_boss_motions.py`, and `--check` must pass. Sounds: a wind-up and a hit sound that fit ([sound-list.md](../../../docs/content/sound-list.md)); a boss track when the place has one.
5. **Unique**: one rare boss-only piece through `tools/gen_boss_uniques.py` (requirements follow the dungeon's gear tier 6 / 30 / 60 / 90; hybrids half of each stat).
6. **Where it lives**: the dungeon or world data, the Training Room picker (`training_room.gd` `UNITS`), the minimap and boss bar, the quests (`tools/gen_quests.py`) and the trophy Skill (`tools/gen_trophy_skills.gd`) if it has one.
7. **Tests**: copy the nearest (`test_late_bosses`, `test_field_bosses`, `test_skrabba`, `test_boss_uniques`, `test_animation_hitbox`) and add one for the mechanic.
7b. **A new race's region**: add its zone and its god's arena at the end of `WorldRun.ALL` (the Online setup's region number is the index; the zone's `arena` points at the arena), its `unit_prefix`, `gate_name`, `dungeon_name`; nothing else in the scene or the Online code names a race.
8. **Docs and list**: the design doc, [dependency-map.md](../../../docs/dependency-map.md), CLAUDE.md Project Status, [todo.md](../../../docs/todo.md); then run [add-anything](../add-anything/SKILL.md) and [todo-on-close](../todo-on-close/SKILL.md).

## A field boss of a second region (Barrowfields pattern, 2026-11-07)
A region's yards are plain data plus one class: `WorldRegion.boss_script` (a `FieldBoss` subclass; copy `scripts/sim/barrow_boss.gd`: override `step` and `checksum`, keep state in ints, arrays and dictionaries so `WorldSnap` copies it), `unit_prefix`, `packs`, `decor`, `helper_units` (helpers that give no kill; put one away with `runner.park(slot)`), `civilians`, `boss_music`; add the zone and its arena at the end of `WorldRun.ALL`. Read hits from `sim.events` after the tick (`hit` carries attacker, target, action, damage); do not touch the sim core. Draw in a painter of its own (`barrow_painter.gd`), hooked from `WorldPainter._draw_yards`, `_draw_yard_air` and the decor default. Add every move to `tools/gen_boss_motions.py` (`--check`), write a music brief per boss in the doc, test with synthetic `hit` events like `tests/test_barrow_bosses.gd`, and shoot it with `tools/world_shots.gd <place> out.png region=N`.
A god of a second race (`MorwenFight`) extends `GodFight` and fills the four hooks; its numbers that Skrabba's `RaceGod` has no field for stay as constants of the class, its common ones (lines, phase ends, arena) are in its `RaceGod` file (`fight_script`). Death and rebirth, clock, lanterns and rain are all `strikes` plus a few lists: read the fight, never write it, in the painter (`BarrowPainter.god_ground`, `god_air`).
## Gotchas learned building the demon region (2026-11-07)
- A region's bosses are one `FieldBoss` subclass (`WorldRegion.boss_script`, `DemonBoss`) and its god a `GodFight` (`RaceGod.fight_script`); a god's own numbers go on a `RaceGod` subclass (`ZulGod`): **an export may not reuse a name RaceGod already has** (`hands`, `lane_half_px`, `hand_percent`: parse error), prefix yours.
- A mechanic that talks to the party puts `"say": "<line>"` on its runner event; world.gd shows it, no scene change. A rule on players (no dodging, stand still, no healing) goes through `ClauseRules`.
- Helpers a fight moves itself are inert units listed in `WorldRunner.HELPERS`; mechanics read `sim.events` (`hit` has `attacker` and `target`).
- The view for a region's bosses is its own painter called from `WorldPainter` (`EmberPainter`): it takes the painter untyped (WorldPainter and ArenaView have no `class_name`; preload ArenaView).
- Every boss gets a **music brief** in its design doc and a line in `WorldRegion.boss_music` (boss id to track, skipped while the .ogg is missing); the sound thread composes.
- After a new `class_name` run `godot --headless --path . --import`; shots: `tools/world_shots.gd` with `region=N` and `god1..god5`.

