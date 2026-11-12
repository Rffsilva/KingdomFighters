---
name: monster-art
description: The look and motion of regular monsters (soldiers of every race, Grunt, Champion, Elite) in Kingdom Fighters - per-race motion numbers in RaceLook, rank floor marks, race bodies and soldier armor, and how to review and fix them. Use when you add or change a race, a soldier rank, a monster's motion or silhouette, or when Ricardo says monsters look or move like the players. Bosses and gods are a separate thread's work; share the rig, never fork it.
---

# Monster art

Read [art-bible](../art-bible/SKILL.md) first (rules, levers). Monsters are drawn by the **same painter and rig as the players** (`character_painter.gd`, `art/human/rig.tres`), so every whole-body motion of the animation revamp already reaches them. What makes a race feel different is **data on the race**, never a second rig.

## Levers (change the lever, not each monster)
| What | Where |
|---|---|
| How a race moves: walk bob (heavy or gliding), breathing depth and speed, lean into blows, wind-up lean and crouch (`windup_scale`, `RACE_WINDUP_CROUCH` px per point over 1), the step into a blow (`step_scale`), posture (`hunch`, negative is upright), `skitter` while walking, an idle `rattle` | `RaceLook` fields in `art/style/races.tres` (`scripts/game/race_look.gd`), read in `CharacterPainter._animate` |
| Body language: arm carriage at rest (`rest_arms`, added to the guard pose: x forward, y out, z up), arm swing while walking (`arm_swing_scale`), the arms' wind-up pushed further in SF only (`windup_arm_scale`) | `RaceLook` in `races.tres`, read in `CharacterPainter._animate` |
| Race effects, view only and off with Reduced effects: footfall dust (`footfall_dust`), a small shake near the player (`footfall_shake`), motes (`motes`: embers, bone_dust, breath; `mote_color`), floor heat (`heat_glow`) | `ArenaView._race_effects` / `_draw_race_motes`, `RACE_MOTE_*` |
| Rank silhouette: soldiers are drawn broader by rank | `SpriteRig.rank_width` (Grunt, Champion, Elite), view only |
| Rank at a glance: a bone ring for a Champion, a gold doubled ring with spikes and a faint wash for an Elite, outside the red enemy ring and never red (view only) | `ArenaView._draw_rank_mark`, `RANK_MARK_*` |
| Boss crown mark | `ArenaView._draw_boss_mark` (bosses only, not this skill) |
| Race bodies, heads, soldier armor, weapons | `tools/lowpoly/race_bodies.py`, `race_heads.py`, `race_soldier_armor.py`, `race_weapons.py` (then `python3 tools/gen_lowpoly_art.py <race>`) |
| Size | `RaceData.size_percent` (sim: scales reach, so a size change is a design call, ask Ricardo) |

## Current motion by race (2026-11-07, third pass adds body language and effects)
goblin hunched and skittering, quick breath; skeleton stiff, shivers now and then (`rattle`), short steps; orc heavy and hunched, deep breath; troll stomps (bob x2.3, breath x3.5 slow, wind-up x2.2, lunge x1.6); demon glides upright (hunch -2.5); dragonkin slow and weighty. Third pass: trolls hang their arms low and wide, kick up dust and shake the screen a little; orcs carry wide and stomp; goblins reach forward and swing their arms; skeletons hold stiff and shed bone dust; demons spread their arms, shed embers and heat the floor; dragonkin puff breath.

**Scale lesson (2026-11-07):** the first pass used multipliers of 1.1 to 1.8 and Ricardo could not see a difference in the pictures. A body is about 100 px tall: a change under about 4 px does not read. Use numbers on the bosses' scale (`SpriteRig.boss_*`: breathe x5, bob x2.2) and judge it in the `monsters` video, not in strips.

**Bosses stack on top:** `CharacterPainter._animate` multiplies a boss's lean, bob, breath and step by `SpriteRig.boss_*` after its race's numbers. A race change reaches its bosses too; check them in the boss clips. Every race has its own combination (`tests/test_race_motion.gd` fails if two match or a number leaves its range).

## Adding a race or changing motion
1. Give the race a `RaceLook` in `art/style/races.tres` with all motion fields (defaults 1 and 0 are the human's motion).
2. Every race needs something of its own beyond color (a carriage, an effect or both: the test checks). Keep `windup_scale` at 1 or more: the wind-up cue is for the player to read a soldier's blow. The telegraph must arrive early and hold (`SpriteRig.windup_peak` 0.6 of SF, `windup_follow` 0.8; Ricardo 2026-11-07 found it too slow when it only peaked as the hit landed); a bigger wind-up is fine, a later one is not. Animation must never change frame data (SF/AF/RF come from the action).
3. `tests/test_race_motion.gd`, `tests/test_animation_hitbox.gd` (any motion change), `tests/test_races.gd`.
4. Shoot: `python3 tools/look_book.py shoot <dir> --group monsters` (stills, rank marks) and the `monsters` clip: `python3 tools/look_video.py record <dir> --only monsters` (a Champion of each race on Full AI in the Training Room), before and after, then `look_video.py compare`. For a quick before, strip the motion lines from `races.tres`, record, and restore it.
5. Check bosses of the race (they share the RaceLook): a boss's own epic motion lives in the boss thread's rig work; keep to shared numbers.

## Review checklist (art-review step for monsters)
- Does each race read by silhouette and motion, not only color?
- Are ranks readable without their size (rank mark, helm, plate)?
- Does a soldier telegraph a blow (lean back and dip in SF)?
- Are the biggest races and their weapons still on screen in a room?
Known open (2026-11-12): troll weapons are huge in rooms (race size 140%, a design number); models of ranks are still the same body at different size (a body pass would go through `race_bodies.py`, but a body set costs MBs and art/ is near its 160 MB budget). The skeleton Grunt shows its bones since 2026-11-12: a piece in `race_soldier_armor.BONE_SHOWING` replaces the shared rag base for that race and rank, so its own body shows through. Per race clips: `look_video.py record <dir> --only monsters_<race>` (Grunt, Champion, Elite).

Boss bodies (2026-11-07): every boss draws `art/human/<unit id>/` instead of its race's body (`tools/lowpoly/boss_bodies.py`, `troll_boss_bodies.py`; see create-boss). The painter used to look the folder up by the bare unit id, so the troll bosses' bodies never showed; it is now `res://art/human/<unit id>` and a skeleton's folder counts when it has `arm_skin.png` (skeleton art has no `arm.png`).


## Ranked soldiers keep their race (art review 2026-11-10)

A soldier's helm never closes over the face: the race's head is how the player knows what it fights. The Elite's helm is `elite_open_helm` in `tools/lowpoly/race_soldier_armor.py`; races in `NO_CAPE` wear no cape so Elites differ in outline, not only in cape color. After changing soldier armor run `python3 tools/gen_lowpoly_art.py <race>_elite ...`, then `godot --headless --path . --import` before shooting (the game reads the imported textures).

## The god's mark on a soldier (2026-11-12)

Every race's soldiers wear one small mark of their god, painted on Grunts, made on Champions, clearest on Elites (`echo_extra` in `race_soldier_armor.py`, table in [races.md](../../../docs/design/races.md#a-mark-of-each-god-on-its-races-soldiers-built-2026-11-12-ricardo)). Keep it on the helm, belt or back, never on the chest or one glove, and never let it hide the rank or race read. A new god brings its race's mark ([create-boss](../create-boss/SKILL.md)).
