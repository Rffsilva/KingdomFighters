---
name: create-super
description: Create a new Super (a 1 to 3 bar Super gauge move on RT) for Kingdom Fighters, with frame data, super poise, invulnerability, projectiles, multi-hits, finishers, arm motions, Training Room Character tab entry, tests and docs. Builds it from an archetype (Barbarian, Wizard, Ranger, Cleric, Gladiator, Crusader, Druid, Assassin, Scholar, Monk), picking its Skill type, stat requirements by tier and flavor. Use this whenever the user wants to add, design or prototype a Super (e.g. "a Druid Super where roots grab the enemy"), a super move, a 1-bar move, or a flashy fighting-game super (a beam, a rush, a flurry, a big uppercut), even if they don't say "Super" explicitly. Ultimates are retired: a 2 or 3 bar move is a Super with `super_cost` 2 or 3.
---

# New Super

A Super is an `ActionData` that costs **1 to 3 bars** of the Super gauge (the usual one is 1) and nothing else (no Mana, no Stamina). It has **super poise**, is **invulnerable during its SF**, and keeps its own poise inside a chain. It's an extravagant, game-changing move. You'll turn an idea into frame data that sits next to Super Fireball and Barrage, and build it so the user can try it in the Training Room.

Follow the shared workflow in `docs/content/workflow.md` and the archetype rules in `docs/content/skill-archetypes.md`. Read them first, along with `docs/content/balance.md`, `docs/content/data-reference.md` and the "Super Gauge, Supers and Ultimates" section of `docs/design/skills.md`. Chart it first with the **create-skill** skill (the Skill star chart and budget from `docs/design/skill-design-guide.md`), and record its values in `docs/content/skill-charts.md`. This file covers what is specific to Supers.

**Before you call it done, run the `add-anything` skill** ([checklist](../add-anything/SKILL.md)): the icon, sound, text and other systems a new Super must be hooked into.

## Super rules (keep them; changing one is a design decision for the user)
- **Archetype, type and requirements**: follow [docs/content/skill-archetypes.md](../../../docs/content/skill-archetypes.md). Pick the archetype (the one the user named, or inferred from the idea), the Skill's type (`required_class`: Melee 1, Magic 2, Holy 3, Ranged 4 from the archetype's weapon types, or Neutral 0 with its own `own_scaling` from the archetype's stats), and its base requirement (a quarter of the old tier numbers, the rest from its Skill tree nodes and the shared Skill budget) (`requires_strength`, `requires_intelligence`, `requires_dexterity`, `requires_spirit`). Follow-ups (`next_action`) keep the type. Attacks (Melee, Ranged) set `damage_percent` of the held weapon's damage; spells (Magic, Holy) and Neutral Skills set `damage`.
- `super_cost = 1` (2 or 3 for a bigger Super), `is_special = false`, no `cooldown_ticks` (the gauge is its cost).
- `is_gauge_move = true`, `poise = 3` (SUPER), `gatling_slot = 0`, `cancels_anything = false`.
- **Invulnerable during SF**: `invulnerable_from = 0`, `invulnerable_frames = startup`.
- **Follow-ups** (`next_action`, e.g. a finisher) are also `is_gauge_move = true` and `poise = 3`, with `super_cost = 0`. They start by themselves, free, when the Super ends.
- How the sim already treats Supers (no data needed): a Super cancels a dodge at any point, a heavy on contact, and any action still in its SF (refunding it). Its damage builds no gauge.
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
- **A Block stops one hit, not the whole Super.** The defender (a shield weapon's Block on Y; there is no parry) goes into blockstun and the later hits of a multi-hit Super still connect. State what happens on Block in the proposal.

## Balancing
- Total damage 30–45 (Super Fireball 35, Barrage 38). SF 6–20: a fast Super is a reversal and combo ender, a slow one is a ranged punisher.
- RF after the last hit 20–35: **punishable on block**, but not by everything.
- A **melee Super should combo after a heavy**: its SF (plus any step-in) stays under the heavy's hitstun (Fists 32, Club 30). Check it in the proposal.
- The player has one Super slot (RT); each class pool holds 5 Supers (`docs/content/skill-cut.md`, `tools/gen_skill_pools.py`), so a new Super replaces a cut one. Say which role the new Super fills.
- A Super gets a Skill tree (`python3 tools/gen_skill_trees.py`, `data/skill_trees.json`) and earns Skill experience from its damage; the old Super modifiers are gone.

## Art
- Add the id (and each follow-up's id) to `attack_motions` in `art/human/rig.tres`: pick a motion from its `motions` library (`beam`, `barrage`, `spin`, `uppercut`, `slam`, `dash`, `grab`, `sky`, ...). If none fits, add a new entry to `motions` (data, no code).
- **The picture is where it hits**: an effect is placed and sized by the hit (`HitShape`, the stage helpers `hit_center` / `hit_radius` / `hit_spot`), never by a constant; after adding or changing a Skill, its stage or its hitbox, run the `hit-look-audit` skill and commit `data/hit_look_audit.json` (`tests/test_hit_look.gd` fails on a missing, flagged or stale row).
- **Give it a look of its own** in `art/style/effects.tres`: its element in `elements` (every stage), and the shape of its projectile (`projectile_shapes`) or area (`area_shapes`) from the lists in `docs/design/art-style.md` (Skill effects), picked for what the Skill is (a thrown axe is an `axe`, a magic circle a `rune`), not reused from a Skill that only shares its numbers. Pick an arm motion in `attack_motions` (`art/human/rig.tres`) that acts it out. If no shape fits, propose a new one (art only). `tests/test_effect_looks.gd` checks it. Shapes that share a drawing stay alike: every crack in the floor goes through `_draw_floor_crack` in `arena_view.gd`, and the glow and floor light come from `EffectGlow` by themselves (see the `art-bible` skill, Effects). A new shape that looks like an existing one reuses its helper.

## Tests to add
Base them on `test_super_*`, `test_supers_invulnerable_during_startup` and `test_barrage_ends_in_a_finisher_with_pushback`:
- It needs its bars and spends exactly `super_cost` of them.
- It's invulnerable during SF, and hittable after.
- What makes it special (hit count, total damage, the finisher, the push, the carry).
- It combos after a heavy, if that's claimed.

## Finish
Follow workflow steps 6–10:
- Add the Super to the Training Room catalog's `supers`, so it can go on the Super slot (RT).
- Add it to the Supers table in `skills.md`.
- Add a decisions-log entry.
- Add it to the mapped Skills table in `docs/design/soft-classes/archetypes.md` (type, archetype, requirement).
- Open the PR and merge it once checks pass (project instructions).
- Offer to give it to the Brigand. The AI picks Supers by whether they fire a projectile (ranged) or not (melee, after a heavy or as a reversal) in `scripts/sim/enemy_ai.gd`. Check that the new Super fits one of those uses.

- A Super is rung 4 (1 bar) or 5 (2 or 3 bars) of the impact ladder, with a Super beat: check it with [impact-pass](../impact-pass/SKILL.md).
