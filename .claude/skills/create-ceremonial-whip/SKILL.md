---
name: create-ceremonial-whip
description: Create a new Ceremonial Whip for Kingdom Fighters (Cleric, Spirit; Holy; one-handed) from a plain description, including its base damage, scaling, weight, the Ceremonial Whips' shared move set, art, Training Room entry, tests and docs. Use this whenever the user wants to add, make or design a whip, a ceremonial whip, a lash, a flagellum or a chain whip, even with loose wording like "higher scaling", "heavier" or "slightly lower damage".
---

# Create a Ceremonial Whip

Turns a request like "create a ceremonial whip with higher scaling, heavier weight and slightly lower base damage called X" into a finished weapon of the **Ceremonial Whips** family.

Read [docs/content/weapon-classes.md](../../../docs/content/weapon-classes.md) first: it has the rules every weapon class follows (what a weapon is, base damage, scaling, how to read the user's words, the files to touch, tests and docs). Then follow [docs/content/workflow.md](../../../docs/content/workflow.md) (propose, build, test, ship). The family's design is under its archetype in [docs/design/soft-classes/weapons.md](../../../docs/design/soft-classes/weapons.md#the-families); if it changed since this skill was written, the doc wins.

**Before you call it done, run the `add-anything` skill** ([checklist](../add-anything/SKILL.md)): the icon, sound, text and other systems a new weapon must be hooked into.

## The Ceremonial Whips family

| | |
|---|---|
| Archetype | Cleric (Spirit) |
| Types | Holy |
| Hands | One-handed |
| Base damage | 10 |
| Scaling (default) | Holy: Spirit **80** (**Proposed**: decided to have the lowest Holy scaling of the Cleric's weapons) |
| Weight (default) | 3 / 4 / 5 / 6 by tier: it counts toward carry capacity (weapon step, 2026-12-04); the Armory locks a weapon that is too heavy |
| Spell power (default) | 10 / 20 / 30 / 40 by tier (a pure caster weapon): a Spell, Incantation or heal is x (1 + Spell power x 1.5%); `tools/gen_gear_tiers.py` owns the numbers |

## Move set (shared by every Ceremonial Whip)

- **Decided**: the attack-oriented Cleric weapon.
- **Proposed**: long-reach lashes: light a quick crack, medium a wide sweeping lash, heavy an overhead lash with the longest reach; Y its Unique (no parry, no LT move).

**Not built yet.** The first Ceremonial Whip builds the family's move set in `data/weapons/<its id>/` (see "The move set" in weapon-classes.md); every later Ceremonial Whip reuses those files. Start from the Spear (`data/weapons/spear/`) for reach and the War Hammer for one-handed timing. Propose the frame data and wait for the OK before building.

## Family notes

- Keep its Holy scaling below every Sceptre.
- Its lashes are melee hits typed Holy (`scaling_type` Holy, the weapon's only type).

## Steps

1. Read the request: name and id, then each change from the family defaults (the word table in weapon-classes.md: "slightly" 10%, plain 20%, "much" 40%).
2. Propose: a table of types, base damage, every scaling weight and the weight, next to the family defaults and the family's built weapon (if any), with each change and any exception from the family rules. If the family's move set is built, the weapon is only numbers: show the proposal and build straight away (the user can change a number later). If this weapon builds the family's move set, add its frame data and combo checks and wait for the OK.
3. Build the `WeaponData` (and the move set if it's the family's first), the art, the Training Room catalog entry, the tests and the docs, as weapon-classes.md lists.
4. Run every test, commit, push, open the PR, and merge it once checks pass (project instructions).
5. Tell the user what was built, the numbers, and how to try it (Esc → Character).
