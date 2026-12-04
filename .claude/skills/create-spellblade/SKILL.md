---
name: create-spellblade
description: Create a new Spellblade for Kingdom Fighters (Assassin, Intelligence / Dexterity; Magic and Ranged; two-handed) from a plain description, including its base damage, scaling, weight, the Spellblades' shared move set, art, Training Room entry, tests and docs. Use this whenever the user wants to add, make or design a sword, a spellblade, a magic sword, a katana, a greatsword or any blade (swords exist only as Spellblades), even with loose wording like "higher scaling", "heavier" or "slightly lower damage".
---

# Create a Spellblade

Turns a request like "create a spellblade with higher scaling, heavier weight and slightly lower base damage called X" into a finished weapon of the **Spellblades** family.

Read [docs/content/weapon-classes.md](../../../docs/content/weapon-classes.md) first: it has the rules every weapon class follows (what a weapon is, base damage, scaling, how to read the user's words, the files to touch, tests and docs). Then follow [docs/content/workflow.md](../../../docs/content/workflow.md) (propose, build, test, ship). The family's design is under its archetype in [docs/design/soft-classes/weapons.md](../../../docs/design/soft-classes/weapons.md#the-families); if it changed since this skill was written, the doc wins.

**Before you call it done, run the `add-anything` skill** ([checklist](../add-anything/SKILL.md)): the icon, sound, text and other systems a new weapon must be hooked into.

## The Spellblades family

| | |
|---|---|
| Archetype | Assassin (Intelligence / Dexterity) |
| Types | Magic and Ranged |
| Hands | Two-handed |
| Base damage | 12 |
| Scaling (default) | Ranged: Int 60, Prec 60. Magic: Int 60, Prec 60 |
| Weight (default) | 3 / 4 / 5 / 6 by tier: it counts toward carry capacity (weapon step, 2026-12-04); the Armory locks a weapon that is too heavy |
| Spell power (default) | 6 / 12 / 18 / 24 by tier (a hybrid weapon: weapon damage and a smaller Spell power): a Spell, Incantation or heal is x (1 + Spell power x 1.5%); `tools/gen_gear_tiers.py` owns the numbers |

A hybrid: every type scales with both stats equally, so it needs both. A user's "more X scaling" raises X in every type.

## Move set (shared by every Spellblade)

- **Proposed**: light a quick slash, medium a thrust, heavy a slash that fires a blade wave of magic; Y its Unique (no parry, no LT move).

**Not built yet.** The first Spellblade builds the family's move set in `data/weapons/<its id>/` (see "The move set" in weapon-classes.md); every later Spellblade reuses those files. Start from the Spear (`data/weapons/spear/`, two-handed) for the slash and thrust, and the Staff's Arcane Bolt for the blade wave. Propose the frame data and wait for the OK before building.

## Family notes

- **The only swords in the game** (2026-10-15: the Arming Sword is deleted). Any request for a sword lands here; say so if the user wanted a one-handed sword.
- Its first type is Ranged (Melee, Ranged, Magic, Holy order): the slashes are typed Ranged unless an attack sets `scaling_type`; the blade wave sets Magic.

## Steps

1. Read the request: name and id, then each change from the family defaults (the word table in weapon-classes.md: "slightly" 10%, plain 20%, "much" 40%).
2. Propose: a table of types, base damage, every scaling weight and the weight, next to the family defaults and the family's built weapon (if any), with each change and any exception from the family rules. If the family's move set is built, the weapon is only numbers: show the proposal and build straight away (the user can change a number later). If this weapon builds the family's move set, add its frame data and combo checks and wait for the OK.
3. Build the `WeaponData` (and the move set if it's the family's first), the art, the Training Room catalog entry, the tests and the docs, as weapon-classes.md lists.
4. Run every test, commit, push, open the PR, and merge it once checks pass (project instructions).
5. Tell the user what was built, the numbers, and how to try it (Esc → Character).
