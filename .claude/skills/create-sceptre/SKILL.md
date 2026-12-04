---
name: create-sceptre
description: Create a new Sceptre for Kingdom Fighters (Cleric, Spirit; Holy; two-handed) from a plain description, including its base damage, scaling, weight, the Sceptres' shared move set, art, Training Room entry, tests and docs. Use this whenever the user wants to add, make or design a sceptre, a scepter, a holy staff, a crozier or any two-handed Spirit catalyst, even with loose wording like "higher scaling", "heavier" or "slightly lower damage".
---

# Create a Sceptre

Turns a request like "create a sceptre with higher scaling, heavier weight and slightly lower base damage called X" into a finished weapon of the **Sceptres** family.

Read [docs/content/weapon-classes.md](../../../docs/content/weapon-classes.md) first: it has the rules every weapon class follows (what a weapon is, base damage, scaling, how to read the user's words, the files to touch, tests and docs). Then follow [docs/content/workflow.md](../../../docs/content/workflow.md) (propose, build, test, ship). The family's design is under its archetype in [docs/design/soft-classes/weapons.md](../../../docs/design/soft-classes/weapons.md#the-families); if it changed since this skill was written, the doc wins.

**Before you call it done, run the `add-anything` skill** ([checklist](../add-anything/SKILL.md)): the icon, sound, text and other systems a new weapon must be hooked into.

## The Sceptres family

| | |
|---|---|
| Archetype | Cleric (Spirit) |
| Types | Holy |
| Hands | Two-handed |
| Base damage | 12 |
| Scaling (default) | Holy: Spirit 100 (**Proposed**) |
| Weight (default) | 3 / 4 / 5 / 6 by tier: it counts toward carry capacity (weapon step, 2026-12-04); the Armory locks a weapon that is too heavy |
| Spell power (default) | 10 / 20 / 30 / 40 by tier (a pure caster weapon): a Spell, Incantation or heal is x (1 + Spell power x 1.5%); `tools/gen_gear_tiers.py` owns the numbers |

## Move set (shared by every Sceptre)

- **Proposed**: light a sceptre knock (melee), medium a flash of light in a short cone, heavy a holy orb (projectile); Y its Unique (no parry, no LT move).

**Not built yet.** The first Sceptre builds the family's move set in `data/weapons/<its id>/` (see "The move set" in weapon-classes.md); every later Sceptre reuses those files. Start from the Staff (`data/weapons/staff/`, two-handed caster with a bolt) and the Sacred Mace (holy look). Propose the frame data and wait for the OK before building.

## Family notes

- Its melee light is typed Holy (`scaling_type`), like the Staff's jab is Magic. Its damage scales with Power, like every attack.

## Steps

1. Read the request: name and id, then each change from the family defaults (the word table in weapon-classes.md: "slightly" 10%, plain 20%, "much" 40%).
2. Propose: a table of types, base damage, every scaling weight and the weight, next to the family defaults and the family's built weapon (if any), with each change and any exception from the family rules. If the family's move set is built, the weapon is only numbers: show the proposal and build straight away (the user can change a number later). If this weapon builds the family's move set, add its frame data and combo checks and wait for the OK.
3. Build the `WeaponData` (and the move set if it's the family's first), the art, the Training Room catalog entry, the tests and the docs, as weapon-classes.md lists.
4. Run every test, commit, push, open the PR, and merge it once checks pass (project instructions).
5. Tell the user what was built, the numbers, and how to try it (Esc → Character).
