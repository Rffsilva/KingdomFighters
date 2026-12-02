---
name: create-ultimate
description: RETIRED (Ultimates became 2 and 3 bar Supers on RT, 2026-11-03): only for reading how the old 3-bar moves were built; to make a big Super use create-super with `super_cost` 2 or 3. Was: create a new Ultimate (the 3-bar Super gauge move) for Kingdom Fighters, with frame data, ultimate poise, invulnerability through SF and AF, cancel-anything, buffs, grabs, follow-ups, arm motions, Training Room Character tab entry, tests and docs. Builds it from an archetype (Barbarian, Wizard, Ranger, Cleric, Gladiator, Crusader, Druid, Assassin, Scholar, Monk), picking its Skill type, stat requirements by tier and flavor. Use this whenever the user wants to add, design or prototype an Ultimate (e.g. "a Druid Ultimate where roots grab the enemy"), a 3-bar move, a level 3 super, a finishing move or a game-changing power (a rage mode, a devastating grab, a giant strike), even if they don't say "Ultimate" explicitly.
---

# New Ultimate

**Retired.** There is no Ultimate button or slot: the kit is Combo, Unique, three Specials and one Super (RT, 1 to 3 bars). Build a 2 or 3 bar move with [create-super](../create-super/SKILL.md) (`super_cost = 2` or `3`); this page only records the old rules for the existing 3-bar Supers' data.

An Ultimate is an `ActionData` that costs **3 bars**, has **ultimate poise** (the only poise that makes Bosses flinch), is **invulnerable during SF and AF**, and **cancels anything**, even on whiff. It's the most extravagant, game-changing move a character has. You'll turn an idea into frame data that sits next to Rage Grab, and build it so the user can try it in the Training Room.

Follow the shared workflow in `docs/content/workflow.md` and the archetype rules in `docs/content/skill-archetypes.md`. Read them first, along with `docs/content/balance.md`, `docs/content/data-reference.md` and the "Super Gauge, Supers and Ultimates" section of `docs/design/skills.md`. Chart it first with the **create-skill** skill (the Skill star chart and budget from `docs/design/skill-design-guide.md`), and record its values in `docs/content/skill-charts.md`. This file covers what is specific to Ultimates.

**Before you call it done, run the `add-anything` skill** ([checklist](../add-anything/SKILL.md)): the icon, sound, text and other systems a new Ultimate must be hooked into.

## Ultimate rules (keep them; changing one is a design decision for the user)
- **Archetype, type and requirements**: follow [docs/content/skill-archetypes.md](../../../docs/content/skill-archetypes.md). Pick the archetype (the one the user named, or inferred from the idea), the Skill's type (`required_class`: Melee 1, Magic 2, Holy 3, Ranged 4 from the archetype's weapon types, or Neutral 0 with its own `own_scaling` from the archetype's stats), and its base requirement (a quarter of the old tier numbers, the rest from its Skill tree nodes and the shared Skill budget) (`requires_strength`, `requires_intelligence`, `requires_dexterity`, `requires_spirit`). Follow-ups (`next_action`) keep the type. Attacks (Melee, Ranged) set `damage_percent` of the held weapon's damage; spells (Magic, Holy) and Neutral Skills set `damage`.
- `super_cost = 3`, `is_special = false` (no Mana, no Stamina, no cooldown).
- `is_gauge_move = true`, `poise = 4` (ULTIMATE), `gatling_slot = 0`, `cancels_anything = true`.
- **Invulnerable during SF and AF**: `invulnerable_from = 0`, `invulnerable_frames = startup + active`.
- **Follow-ups** (`next_action`) are also `is_gauge_move = true` and `poise = 4`, with `super_cost = 0`. Decide with the user whether they stay invulnerable. The design only says the Ultimate itself is invulnerable during SF and AF.
- Files go in `data/supers/<id>.tres` (Supers and Ultimates share the folder), plus any follow-up, projectile or buff (`data/supers/<buff id>.tres`).

## What makes it an Ultimate
It should **change the fight**, not just deal more damage than a Super. With today's data that means:
- A **buff on contact** (`contact_buff` with a `BuffData`: duration, extra poise, cheaper costs, refills). See Enraged.
- A **long hitstun** that sets up a guaranteed follow-up (Rage Grab: hitstun 52, then a heavy).
- A **pull-in** or **dash-in** that reaches from far away (`move_distance`, `stop_on_contact`, negative push).
- A multi-part sequence (`next_action` chains), a huge beam, or a barrage.

Buffs that need new fields (faster attacks, lifesteal, damage boosts, a transformation with a new moveset) or effects like time rewinds are **new mechanics**: stop and explain (workflow step 2). Small new `BuffData` fields are fine as a small addition if the user agrees, with a test.

## Ranged and area Ultimates
- An **area strike** on a spot in front of the user is a projectile with `speed = 0`, placed by `spawn_distance` and sized by `radius`.
- **Projectile hits don't freeze the attacker** (no hitstop on the user), and the user may need to **walk in** before following up. Count the walk-in time in any follow-up claim, and check it from the far edge of the area too.
- If the user asks for a "full combo" afterwards and doesn't say which, take it to mean the weapon's light → medium → heavy gatling, and say so in the proposal.
- Damage ranges count the Ultimate plus its guaranteed follow-up, not optional cancels after it.

## Balancing
- Damage 20–60, counting its guaranteed follow-up.
- Since it's invulnerable through SF and AF, its **RF is the only punish window**. On a whiff, it should be punishable by a heavy (RF ≥ about 12–20 depending on reach).
- A buff should last long enough to matter (Enraged: 20 s) and should only start **on contact**, so a whiff costs 3 bars for nothing.
- Check every combo claim in the proposal (e.g. "hitstun 52 − RF 12 leaves 40 frames: the Fists heavy SF 12 connects").

## Art
- Add the id (and follow-ups) to `attack_motions` in `art/human/rig.tres`. `grab`, `beam`, `barrage`, `dash`, `sky` and `uppercut` from its `motions` library fit most Ultimates. If none fits, add a new entry to `motions` (data, no code).
- **The picture is where it hits**: an effect is placed and sized by the hit (`HitShape`, the stage helpers `hit_center` / `hit_radius` / `hit_spot`), never by a constant; after adding or changing a Skill, its stage or its hitbox, run the `hit-look-audit` skill and commit `data/hit_look_audit.json` (`tests/test_hit_look.gd` fails on a missing, flagged or stale row).
- **Give it a look of its own** in `art/style/effects.tres`: its element in `elements` (every stage), and the shape of its projectile (`projectile_shapes`) or area (`area_shapes`) from the lists in `docs/design/art-style.md` (Skill effects), picked for what the Skill is (a thrown axe is an `axe`, a magic circle a `rune`), not reused from a Skill that only shares its numbers. Pick an arm motion in `attack_motions` (`art/human/rig.tres`) that acts it out. If no shape fits, propose a new one (art only). `tests/test_effect_looks.gd` checks it.
- Buffs already show on the HUD for any buff (name, timer and an aura); give the buff an aura type in `buff_types` of `art/style/effects.tres` if its id isn't the Skill's.

## Tests to add
Base them on `test_ultimate_needs_three_bars_and_cancels_anything`, `test_ultimate_grab_pulls_in_and_enrages_on_contact`, `test_ultimate_whiff_does_not_enrage`, `test_heavy_follows_up_after_the_grab` and `test_enraged_cuts_costs_and_adds_poise`:
- It needs 3 bars and cancels another action.
- It's invulnerable through SF and AF, and hittable in RF.
- It makes a Boss-rank target flinch.
- Its effect (the buff and its numbers, only on contact; the pull-in; the follow-up connecting).

## Finish
Follow workflow steps 6–10:
- Add the Ultimate to the Training Room catalog's `ultimates`.
- Add it to the Ultimates table in `skills.md` (and its buff, if it has one).
- Add a decisions-log entry.
- Add it to the mapped Skills table in `docs/design/soft-classes/archetypes.md` (type, archetype, requirement).
- Open the PR and merge it once checks pass (project instructions).
- Offer to give it to the Brigand. The AI uses the Ultimate within `ultimate_max_gap` and follows up after it (`scripts/sim/enemy_ai.gd`, `data/ai/brigand.tres`); check that still fits the new move.
