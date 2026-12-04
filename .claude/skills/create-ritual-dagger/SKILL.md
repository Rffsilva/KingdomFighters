---
name: create-ritual-dagger
description: Create a new Ritual Dagger for Kingdom Fighters (Assassin, Intelligence / Dexterity; Magic and Ranged; one-handed) from a plain description, including its base damage, scaling, weight, the Ritual Daggers' shared move set, art, Training Room entry, tests and docs. Use this whenever the user wants to add, make or design a dagger, a knife, a ritual dagger, a kris, a dirk or a stiletto, even with loose wording like "higher scaling", "heavier" or "slightly lower damage".
---

# Create a Ritual Dagger

Turns a request like "create a ritual dagger with higher scaling, heavier weight and slightly lower base damage called X" into a finished weapon of the **Ritual Daggers** family.

Read [docs/content/weapon-classes.md](../../../docs/content/weapon-classes.md) first: it has the rules every weapon class follows (what a weapon is, base damage, scaling, how to read the user's words, the files to touch, tests and docs). Then follow [docs/content/workflow.md](../../../docs/content/workflow.md) (propose, build, test, ship). The family's design is under its archetype in [docs/design/soft-classes/weapons.md](../../../docs/design/soft-classes/weapons.md#the-families); if it changed since this skill was written, the doc wins.

**Before you call it done, run the `add-anything` skill** ([checklist](../add-anything/SKILL.md)): the icon, sound, text and other systems a new weapon must be hooked into.

## The Ritual Daggers family

| | |
|---|---|
| Archetype | Assassin (Intelligence / Dexterity) |
| Types | Magic and Ranged |
| Hands | One-handed |
| Base damage | 10 |
| Scaling (default) | Ranged: Int 60, Prec 60. Magic: Int 60, Prec 60 |
| Weight (default) | 3 / 4 / 5 / 6 by tier: it counts toward carry capacity (weapon step, 2026-12-04); the Armory locks a weapon that is too heavy |
| Spell power (default) | 6 / 12 / 18 / 24 by tier (a hybrid weapon: weapon damage and a smaller Spell power): a Spell, Incantation or heal is x (1 + Spell power x 1.5%); `tools/gen_gear_tiers.py` owns the numbers |

A hybrid: every type scales with both stats equally, so it needs both. A user's "more X scaling" raises X in every type.

## Move set (shared by every Ritual Dagger)

- **Proposed**: the fastest weapon. Light a quick stab, medium a thrown magic dagger, heavy a stab that bursts with a spell at the target; Y its Unique (no parry, no LT move).

**Not built yet.** The first Ritual Dagger builds the family's move set in `data/weapons/<its id>/` (see "The move set" in weapon-classes.md); every later Ritual Dagger reuses those files. Start from the Fists (`data/weapons/fists/`, the fastest built weapon); the thrown dagger is a projectile with a melee hitbox, the burst a projectile with `speed = 0` placed by `spawn_distance`. Propose the frame data and wait for the OK before building.

## Family notes

- Replaced Crystal Knives (2026-10-15).
- Must stay the fastest family: its light SF and RF below the Fists'.

## Steps

1. Read the request: name and id, then each change from the family defaults (the word table in weapon-classes.md: "slightly" 10%, plain 20%, "much" 40%).
2. Propose: a table of types, base damage, every scaling weight and the weight, next to the family defaults and the family's built weapon (if any), with each change and any exception from the family rules. If the family's move set is built, the weapon is only numbers: show the proposal and build straight away (the user can change a number later). If this weapon builds the family's move set, add its frame data and combo checks and wait for the OK.
3. Build the `WeaponData` (and the move set if it's the family's first), the art, the Training Room catalog entry, the tests and the docs, as weapon-classes.md lists.
4. Run every test, commit, push, open the PR, and merge it once checks pass (project instructions).
5. Tell the user what was built, the numbers, and how to try it (Esc → Character).
