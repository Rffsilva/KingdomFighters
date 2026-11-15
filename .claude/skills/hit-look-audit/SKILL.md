---
name: hit-look-audit
description: Measures whether what a Skill, weapon move or boss move draws agrees with where it really hits (tools/hit_look.sh under xvfb), reads the flags (FAR, DECOY, BACK, WIDE, SHORT), fixes the stage with the hit helpers and refreshes data/hit_look_audit.json. Use whenever a Skill stage, a Skill's hitbox, area or projectile, or an effect's size changes, when test_hit_look fails, and when someone says an effect looks bigger, smaller or elsewhere than what it hits.
---

# Hit look audit

Ricardo's rule (2026-11-15: "The hitboxes of the skills and their animations have nothing to do with each other"): **a picture lands where the blow lands and is as big as what it hits.** The hit is the design (sim, data); the picture follows it. Never change a hitbox to match a picture unless Ricardo asks.

## Run it
```
tools/hit_look.sh /tmp/hla 1 ids=morning_star_crush,axe_storm shots=1   # a few Skills (about 7 s each)
tools/hit_look.sh /tmp/hla 4 group=might                                # a group: might, hunt, arcane, faith, wild
tools/hit_look.sh /tmp/hla 4                                            # every Skill, about 20 minutes on 4 cores
tools/hit_look.sh /tmp/hla 4 set=weapons     # weapon attacks, Uniques and move sets, each with its weapon
tools/hit_look.sh /tmp/hla 4 set=bosses      # every unit's special moves, cast by that unit
python3 tools/hit_look_report.py /tmp/hla --write            # merge the rows into data/hit_look_audit.json (commit it)
python3 tools/hit_look_report.py /tmp/hla --table t.md       # the flagged rows as a table
```
Needs `xvfb-run`, Godot (`GODOT=` or `godot` on the path) and a first `godot --headless --path . --import`. `shots=1` saves the busiest frame of each scene to `<out>/shots/<id>_<scene>.png` with the hit's span (green, top half) and the picture's span (red, bottom half).

## What it measures
The Skill is cast bare-handed in an empty arena and drawn by the real `ArenaView`; every 4th tick is compared with a still twin arena, and the columns that changed are the picture's span left and right of where the caster stood (screen x is world x, so height never counts). The sim gives the hit's span over the same ticks: the melee box or area on its active frames, every projectile it owns, bursts; widened by a body radius (20 px). Three scenes: `e` (faces East: ahead and behind), `decoy` (East, a dummy 90 px past the hit's far end), `s` (faces South: the width).

Free: anything within 60 px of the caster, a difference up to max(40 px, 35% of the hit's span), whole-screen tints, the light map, camera moves, the hit counter, bodies.

| Flag | Means | Usual fix |
|---|---|---|
| FAR | drawn past the hit's far end | place by `hit_center`, lengths from `hit_far` |
| DECOY | drawn out to a target the hit cannot reach | pull the prey through `hit_spot` |
| BACK | drawn over 60 px behind the caster where nothing hits | keep cast marks, auras and gathers within about 55 px |
| WIDE | wider than the hit | radius and widths from `hit_radius` / `hit_half` |
| SHORT, NARROW, NOBACK | the hit reaches where nothing is drawn | draw the true reach (`reach_ring`, the shot to its real end) |
| NOTHING | it hits and nothing is drawn | give it a look |

## Fix
The helpers are in `scripts/game/stages/stage_base.gd` ("Where the Skill hits") and the README of that folder; the shape is `scripts/game/hit_shape.gd`. Fix a group's shared helper first (`*_parts.gd`), then the stage. A Super stays big by height, brightness, density and the sky. Unstaged moves (weapon attacks, boss moves) are drawn by `SkillStaging`, `SkillShapes` and `ArenaView` from the hitbox already; a flag there is a size constant in those files.

## Close
1. Rerun the audit for the ids you touched (a stage file serves several Skills: `stage=<look>`), then `hit_look_report.py --write` and commit `data/hit_look_audit.json`.
2. `tools/run_test.sh tests/test_hit_look.gd`: every Skill has a row, none is flagged outside `KNOWN_FLAGGED` (only shrinks), and no row is stale. A row is stale when the Skill's hit shape, frames or its stage file changed after it was measured (`tools/hit_look_rows.gd`, the fingerprint).
3. Look at one or two shots, or a strip (`tools/stage_strip/stage_strip.py <id>`), before calling it done.

## Gotchas
- A projectile with nobody left to hit is removed after 5 ticks, so the audit keeps a dummy at the wall behind the caster.
- A stage that flies its own missile (the sim's shot lands in a few ticks) must stop it at the shot's real end: `HitShape` `far`, or `hit_spot`.
- An area round the caster is centred on the caster: a ring "at a spot ahead" reads as ranged (Morning Star Crush).
- Design doc: [docs/design/art-style.md](../../../docs/design/art-style.md#skill-effects).
