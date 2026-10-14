---
name: new-ultimate
description: Create a new Ultimate (the 3-bar Super gauge move on RB + LB) for Kingdom Fighters, with frame data, ultimate poise, invulnerability through SF and AF, cancel-anything, buffs, grabs, follow-ups, arm motions, Training Room Character tab entry, tests and docs. Use this whenever the user wants to add, design or prototype an Ultimate, a 3-bar move, a level 3 super, a finishing move or a game-changing power (a rage mode, a devastating grab, a giant strike), even if they don't say "Ultimate" explicitly.
---

# New Ultimate

An Ultimate is an `ActionData` that costs **3 bars**, has **ultimate poise** (the only poise that makes Bosses flinch), is **invulnerable during SF and AF**, and **cancels anything**, even on whiff. It's the most extravagant, game-changing move a character has. You'll turn an idea into frame data that sits next to Rage Grab, and build it so the user can try it in the Training Room.

Follow the shared workflow in `docs/content/workflow.md`. Read it first, along with `docs/content/balance.md`, `docs/content/data-reference.md` and the "Super Gauge, Supers and Ultimates" section of `docs/design/skills.md`. This file covers what is specific to Ultimates.

## Ultimate rules (keep them; changing one is a design decision for the user)
- **Type** (`required_class`): Melee (1), Magic (2), Holy (3) or Ranged (4) needs a weapon of that type in hand and scales with the held weapons' scaling of that type (both hands added when both hold one); Neutral (0) needs no weapon and scales with its own `own_scaling` (a `StatScaling` sub-resource, e.g. Str 100 for a brute's move; leave it empty for no scaling). Pick the type from the idea (a spell is Magic, a prayer or holy light Holy, a weapon technique Melee, a shot Ranged, a shout or body move Neutral) and say it in the proposal. Follow-ups (`next_action`) get the same type. See the Skill types section of `docs/design/skills.md`.
- **Stat requirements** (`requires_strength`, `requires_intelligence`, `requires_precision`, `requires_spirit`, `requires_dexterity`): propose them from the archetype and the tiers in `docs/design/soft-classes/archetypes.md` (the stronger the Skill, the higher). Add them to the Skill's row in `docs/content/balance.md`. The sim doesn't enforce them yet; the Character tab shows them.
- `super_cost = 3`, `stamina_cost = 0`, `mana_cost = 0`, `is_special = false`.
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
- Buffs already show on the HUD for any buff (name, timer and a pulsing aura, in `scripts/game/arena_view.gd`). Nothing to add unless the user wants a different look.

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
- Open a draft PR.
- Offer to give it to the Brigand. The AI uses the Ultimate within `ultimate_max_gap` and follows up after it (`scripts/sim/enemy_ai.gd`, `data/ai/brigand.tres`); check that still fits the new move.
