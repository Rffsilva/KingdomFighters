---
name: new-super
description: Create a new Super (a 1-bar Super gauge move on A + X or B + Y) for Kingdom Fighters, with frame data, super poise, invulnerability, projectiles, multi-hits, finishers, arm motions, Training Room Character tab entry, tests and docs. Use this whenever the user wants to add, design or prototype a Super, a super move, a 1-bar move, or a flashy fighting-game super (a beam, a rush, a flurry, a big uppercut), even if they don't say "Super" explicitly. For 3-bar moves use new-ultimate.
---

# New Super

A Super is an `ActionData` that costs **1 bar** of the Super gauge and no Stamina. It has **super poise**, is **invulnerable during its SF**, and keeps its own poise inside a chain. It's an extravagant, game-changing move. You'll turn an idea into frame data that sits next to Super Fireball and Barrage, and build it so the user can try it in the Training Room.

Follow the shared workflow in `docs/content/workflow.md`. Read it first, along with `docs/content/balance.md`, `docs/content/data-reference.md` and the "Super Gauge, Supers and Ultimates" section of `docs/design/skills.md`. This file covers what is specific to Supers.

## Super rules (keep them; changing one is a design decision for the user)
- **Type** (`required_class`): Melee (1), Magic (2), Holy (3) or Ranged (4) needs a weapon of that type in hand and scales with the held weapons' scaling of that type (both hands added when both hold one); Neutral (0) needs no weapon and scales with its own `own_scaling` (a `StatScaling` sub-resource, e.g. Str 100 for a brute's move; leave it empty for no scaling). Pick the type from the idea (a spell is Magic, a prayer or holy light Holy, a weapon technique Melee, a shot Ranged, a shout or body move Neutral) and say it in the proposal. Follow-ups (`next_action`) get the same type. See the Skill types section of `docs/design/skills.md`.
- **Stat requirements** (`requires_strength`, `requires_intelligence`, `requires_precision`, `requires_spirit`, `requires_dexterity`): propose them from the archetype and the tiers in `docs/design/soft-classes/archetypes.md` (the stronger the Skill, the higher). Add them to the Skill's row in `docs/content/balance.md`. The sim doesn't enforce them yet; the Character tab shows them.
- `super_cost = 1`, `stamina_cost = 0`, `mana_cost = 0`, `is_special = false`.
- `is_gauge_move = true`, `poise = 3` (SUPER), `gatling_slot = 0`, `cancels_anything = false`.
- **Invulnerable during SF**: `invulnerable_from = 0`, `invulnerable_frames = startup`.
- **Follow-ups** (`next_action`, e.g. a finisher) are also `is_gauge_move = true` and `poise = 3`, with `super_cost = 0`. They start by themselves, free, when the Super ends.
- How the sim already treats Supers (no data needed): a Super cancels a dodge at any point, a heavy on contact, and any action still in its SF (refunding it). Its damage builds no gauge and restores no Mana.
- Files go in `data/supers/<id>.tres`, plus `<id>_<part>.tres` for its projectile or follow-ups.

## What a Super can do with today's data
- A **beam** or big projectile (`projectile` with `max_hits` > 1 and a `hit_interval`). Use a small `push_distance` over few frames and `hitstop = 0` so it carries the target with it (see Super Fireball).
- A **flurry** (`rehit_interval` during a long AF, a small negative push to keep the target close), then a **finisher** (`next_action`) with big push back (see Barrage).
- **Movement**: step or rush in (`move_distance`), through enemies (`pass_through`) or stopping on contact (`stop_on_contact`).
- A **buff on contact** (`contact_buff`, a `BuffData`).

Transformations (Demon Install), time rewinds (Time Warp), buffs that start without contact, summons, teleports or screen-wide attacks are **new mechanics**: stop and explain (workflow step 2), with the closest version that fits today.

## Things that are easy to get wrong
- **Only the SF is invulnerable.** A Super can be hit during its AF and RF, so test invulnerability inside the SF only.
- **Multi-hit counts depend on spacing.** With `rehit_interval` plus movement (`pass_through`, push), the number of hits changes with the starting distance. Check the hit count at point blank and at max range, and give the range in the proposal.
- **A parry stops one hit, not the whole Super.** The defender goes into blockstun and the later hits of a multi-hit Super still connect. State what happens on parry in the proposal.

## Balancing
- Total damage 30–45 (Super Fireball 35, Barrage 38). SF 6–20: a fast Super is a reversal and combo ender, a slow one is a ranged punisher.
- RF after the last hit 20–35: **punishable on block**, but not by everything.
- A **melee Super should combo after a heavy**: its SF (plus any step-in) stays under the heavy's hitstun (Fists 32, Club 30). Check it in the proposal.
- The player has two Super slots, usually one ranged and one melee. Say which role the new Super fills.

## Art
- Add the id (and each follow-up's id) to `attack_motions` in `art/human/rig.tres`: pick a motion from its `motions` library (`beam`, `barrage`, `spin`, `uppercut`, `slam`, `dash`, `grab`, `sky`, ...). If none fits, add a new entry to `motions` (data, no code).
- Projectiles and beams are drawn by `scripts/game/arena_view.gd` (`_draw_projectiles`).

## Tests to add
Base them on `test_super_*`, `test_supers_invulnerable_during_startup` and `test_barrage_ends_in_a_finisher_with_pushback`:
- It needs a bar, costs no Stamina, and spends exactly 1 bar.
- It's invulnerable during SF, and hittable after.
- What makes it special (hit count, total damage, the finisher, the push, the carry).
- It combos after a heavy, if that's claimed.

## Finish
Follow workflow steps 6–10:
- Add the Super to the Training Room catalog's `supers`, so it can go on Super 1 or Super 2.
- Add it to the Supers table in `skills.md`.
- Add a decisions-log entry.
- Open a draft PR.
- Offer to give it to the Brigand. The AI picks Supers by whether they fire a projectile (ranged) or not (melee, after a heavy or as a reversal) in `scripts/sim/enemy_ai.gd`. Check that the new Super fits one of those uses.
