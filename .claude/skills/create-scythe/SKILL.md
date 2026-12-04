---
name: create-scythe
description: Create a new Scythe for Kingdom Fighters (Monk, Dexterity / Spirit; Ranged and Holy; two-handed) from a plain description, including its base damage, scaling, weight, the Scythes' shared move set, art, Training Room entry, tests and docs. Use this whenever the user wants to add, make or design a scythe, a war scythe, a reaper's blade or a sickle on a pole, even with loose wording like "higher scaling", "heavier" or "slightly lower damage".
---

# Create a Scythe

Turns a request like "create a scythe with higher scaling, heavier weight and slightly lower base damage called X" into a finished weapon of the **Scythes** family.

Read [docs/content/weapon-classes.md](../../../docs/content/weapon-classes.md) first: it has the rules every weapon class follows (what a weapon is, base damage, scaling, how to read the user's words, the files to touch, tests and docs). Then follow [docs/content/workflow.md](../../../docs/content/workflow.md) (propose, build, test, ship). The family's design is under its archetype in [docs/design/soft-classes/weapons.md](../../../docs/design/soft-classes/weapons.md#the-families); if it changed since this skill was written, the doc wins.

**Before you call it done, run the `add-anything` skill** ([checklist](../add-anything/SKILL.md)): the icon, sound, text and other systems a new weapon must be hooked into.

## The Scythes family

| | |
|---|---|
| Archetype | Monk (Dexterity / Spirit) |
| Types | Ranged and Holy |
| Hands | Two-handed (**Proposed**) |
| Base damage | 15 |
| Scaling (default) | Ranged: Prec 60, Spirit 60. Holy: Prec 60, Spirit 60 |
| Weight (default) | 3 / 4 / 5 / 6 by tier: it counts toward carry capacity (weapon step, 2026-12-04); the Armory locks a weapon that is too heavy |
| Spell power (default) | 6 / 12 / 18 / 24 by tier (a hybrid weapon: weapon damage and a smaller Spell power): a Spell, Incantation or heal is x (1 + Spell power x 1.5%); `tools/gen_gear_tiers.py` owns the numbers |

A hybrid: every type scales with both stats equally, so it needs both. A user's "more X scaling" raises X in every type.

## Move set (shared by every Scythe)

- **Decided**: shoots waves of wind as projectiles.
- **Proposed**: light a quick reaping cut, medium a spinning sweep that sends a wave of wind forward, heavy a leaping reap that moves forward (`move_distance`) and releases a big gust; Y its Unique (no parry, no LT move).

**Not built yet.** The first Scythe builds the family's move set in `data/weapons/<its id>/` (see "The move set" in weapon-classes.md); every later Scythe reuses those files. Start from the Spear (`data/weapons/spear/`, two-handed reach) and the Staff's Arcane Bolt for the waves. Propose the frame data and wait for the OK before building.

## Family notes

- Moved from the Wizard to the Monk (2026-10-15).

## Steps

1. Read the request: name and id, then each change from the family defaults (the word table in weapon-classes.md: "slightly" 10%, plain 20%, "much" 40%).
2. Propose: a table of types, base damage, every scaling weight and the weight, next to the family defaults and the family's built weapon (if any), with each change and any exception from the family rules. If the family's move set is built, the weapon is only numbers: show the proposal and build straight away (the user can change a number later). If this weapon builds the family's move set, add its frame data and combo checks and wait for the OK.
3. Build the `WeaponData` (and the move set if it's the family's first), the art, the Training Room catalog entry, the tests and the docs, as weapon-classes.md lists.
4. Run every test, commit, push, open the PR, and merge it once checks pass (project instructions).
5. Tell the user what was built, the numbers, and how to try it (Esc → Character).
