---
name: create-spirit-fists
description: Create a new Spirit Fists for Kingdom Fighters (Monk, Dexterity / Spirit; Ranged and Holy; one-handed) from a plain description, including its base damage, scaling, weight, the Spirit Fists' shared move set, art, Training Room entry, tests and docs. Use this whenever the user wants to add, make or design spirit fists, knuckles, cestus, hand wraps, gauntlets for a monk or any fist weapon, even with loose wording like "higher scaling", "heavier" or "slightly lower damage".
---

# Create a Spirit Fists

Turns a request like "create a spirit fists with higher scaling, heavier weight and slightly lower base damage called X" into a finished weapon of the **Spirit Fists** family.

Read [docs/content/weapon-classes.md](../../../docs/content/weapon-classes.md) first: it has the rules every weapon class follows (what a weapon is, base damage, scaling, how to read the user's words, the files to touch, tests and docs). Then follow [docs/content/workflow.md](../../../docs/content/workflow.md) (propose, build, test, ship). The family's design is under its archetype in [docs/design/soft-classes/weapons.md](../../../docs/design/soft-classes/weapons.md#the-families); if it changed since this skill was written, the doc wins.

**Before you call it done, run the `add-anything` skill** ([checklist](../add-anything/SKILL.md)): the icon, sound, text and other systems a new weapon must be hooked into.

## The Spirit Fists family

| | |
|---|---|
| Archetype | Monk (Dexterity / Spirit) |
| Types | Ranged and Holy |
| Hands | One-handed |
| Base damage | 13 (12.5 rounded up) |
| Scaling (default) | Ranged: Prec 60, Spirit 60. Holy: Prec 60, Spirit 60 |
| Weight (default) | 3 / 4 / 5 / 6 by tier: it counts toward carry capacity (weapon step, 2026-12-04); the Armory locks a weapon that is too heavy |
| Spell power (default) | 6 / 12 / 18 / 24 by tier (a hybrid weapon: weapon damage and a smaller Spell power): a Spell, Incantation or heal is x (1 + Spell power x 1.5%); `tools/gen_gear_tiers.py` owns the numbers |

A hybrid: every type scales with both stats equally, so it needs both. A user's "more X scaling" raises X in every type.

## Move set (shared by every Spirit Fists)

- **Decided**: shoots waves of light as projectiles.
- **Proposed**: light a jab, medium a hook, heavy a palm strike that releases a wave of light (each projectile with its melee hitbox); Y its Unique (no parry, no LT move).

**Not built yet.** The first Spirit Fists builds the family's move set in `data/weapons/<its id>/` (see "The move set" in weapon-classes.md); every later Spirit Fists reuses those files. Start from the Fists (`data/weapons/fists/`) and the Staff's Arcane Bolt for a weapon attack with a projectile. Propose the frame data and wait for the OK before building.

## Family notes

- Replaced Fist Weapons (2026-10-15). The plain Fists stay the unarmed weapon, outside the families.

## Steps

1. Read the request: name and id, then each change from the family defaults (the word table in weapon-classes.md: "slightly" 10%, plain 20%, "much" 40%).
2. Propose: a table of types, base damage, every scaling weight and the weight, next to the family defaults and the family's built weapon (if any), with each change and any exception from the family rules. If the family's move set is built, the weapon is only numbers: show the proposal and build straight away (the user can change a number later). If this weapon builds the family's move set, add its frame data and combo checks and wait for the OK.
3. Build the `WeaponData` (and the move set if it's the family's first), the art, the Training Room catalog entry, the tests and the docs, as weapon-classes.md lists.
4. Run every test, commit, push, open the PR, and merge it once checks pass (project instructions).
5. Tell the user what was built, the numbers, and how to try it (Esc → Character).
