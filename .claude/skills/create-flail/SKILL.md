---
name: create-flail
description: Create a new Flail for Kingdom Fighters (Crusader, Strength / Spirit; Melee and Holy; one-handed) from a plain description, including its base damage, scaling, weight, the Flails' shared move set, art, Training Room entry, tests and docs. Use this whenever the user wants to add, make or design a flail, a mace, a holy mace or a chain-and-ball weapon, even with loose wording like "higher scaling", "heavier" or "slightly lower damage".
---

# Create a Flail

Turns a request like "create a flail with higher scaling, heavier weight and slightly lower base damage called X" into a finished weapon of the **Flails** family.

Read [docs/content/weapon-classes.md](../../../docs/content/weapon-classes.md) first: it has the rules every weapon class follows (what a weapon is, base damage, scaling, how to read the user's words, the files to touch, tests and docs). Then follow [docs/content/workflow.md](../../../docs/content/workflow.md) (propose, build, test, ship). The family's design is under its archetype in [docs/design/soft-classes/weapons.md](../../../docs/design/soft-classes/weapons.md#the-families); if it changed since this skill was written, the doc wins.

**Before you call it done, run the `add-anything` skill** ([checklist](../add-anything/SKILL.md)): the icon, sound, text and other systems a new weapon must be hooked into.

## The Flails family

| | |
|---|---|
| Archetype | Crusader (Strength / Spirit) |
| Types | Melee and Holy |
| Hands | One-handed |
| Base damage | 15 |
| Scaling (default) | Melee: Str 60, Spirit 60. Holy: Str 60, Spirit 60 |
| Weight (default) | 6 / 8 / 10 / 12 by tier (a shield class: the shield or the size): it counts toward carry capacity (weapon step, 2026-12-04); the Armory locks a weapon that is too heavy |
| Spell power (default) | 6 / 12 / 18 / 24 by tier (a hybrid weapon: weapon damage and a smaller Spell power): a Spell, Incantation or heal is x (1 + Spell power x 1.5%); `tools/gen_gear_tiers.py` owns the numbers |

A hybrid: every type scales with both stats equally, so it needs both. A user's "more X scaling" raises X in every type.

## Move set (shared by every Flail)

- **Decided**: its attacks don't go over blocks (no special block rule: they're blocked like any other).
- **Proposed**: light a quick swing, medium an overhead swing, heavy a spin that hits all around and ends in a burst of holy fire (Holy).

**Built**: The Sacred Mace is mapped to this family: its moves (Mace Strike, Mace Swing, Smite all around) are the family's move set. Its heavy is an all-around smite, not yet the Proposed spin ending in holy fire; reuse it and say so. It still has its old scaling (Melee Str 50, Spirit 50; Holy Spirit 100), so a new Flail follows the family rule (60 / 60 on both types), not the Mace.
A new Flail reuses them: point its four moves at `res://data/weapons/sacred_mace/` (copy `data/weapons/censer_flail/censer_flail.tres`, the tier 2 Flail; the old Sacred Mace item is gone, only its moves stay and change only id, name, damage, weight, hands if needed and the scalings). No new actions, motions or AI work.

## Family notes

- The Smite uses `scaling_type` Holy if the user wants the burst to be Holy.

## Shield variant

A shield weapon (`WeaponData.shield = true`) comes with its shield attached: one item, no off hand, no dual wield. Y is **Block** (the shared guard `data/weapons/shield_guard/guard.tres`, set as the weapon's `defense`; `WeaponData.blocks()`), not a Unique, and the weapon's threat counts double. The shield is drawn on the off arm from `shield_look` (an art id under `art/weapons/`, view only; `ShieldProp`). `tools/gen_gear_tiers.py` sets all three (`SHIELD_FAMILIES`, `SHIELD_LOOKS`: hide, round, bloodbear and jotun shields for the Strength classes, a holy shield for the Flail, a bark shield for the Club), so a new weapon of this family copies a sibling's `shield`, `shield_look` and `defense` and is added to the generator's tables. Block is a short timed window (`2 / 14 / 6`); there is no parry and no Stamina.

## Steps

1. Read the request: name and id, then each change from the family defaults (the word table in weapon-classes.md: "slightly" 10%, plain 20%, "much" 40%).
2. Propose: a table of types, base damage, every scaling weight and the weight, next to the family defaults and the family's built weapon (if any), with each change and any exception from the family rules. If the family's move set is built, the weapon is only numbers: show the proposal and build straight away (the user can change a number later). If this weapon builds the family's move set, add its frame data and combo checks and wait for the OK.
3. Build the `WeaponData` (and the move set if it's the family's first), the art, the Training Room catalog entry, the tests and the docs, as weapon-classes.md lists.
4. Run every test, commit, push, open the PR, and merge it once checks pass (project instructions).
5. Tell the user what was built, the numbers, and how to try it (Esc → Character).
