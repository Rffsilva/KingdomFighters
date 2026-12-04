---
name: create-colossal-weapon
description: Create a new Colossal Weapon for Kingdom Fighters (Barbarian, Strength; Melee; two-handed) from a plain description, including its base damage, scaling, weight, the Colossal Weapons' shared move set, art, Training Room entry, tests and docs. Use this whenever the user wants to add, make or design a colossal weapon, a greatmaul, a giant club, a huge two-handed hammer or any oversized Strength weapon, even with loose wording like "higher scaling", "heavier" or "slightly lower damage".
---

# Create a Colossal Weapon

Turns a request like "create a colossal weapon with higher scaling, heavier weight and slightly lower base damage called X" into a finished weapon of the **Colossal Weapons** family.

Read [docs/content/weapon-classes.md](../../../docs/content/weapon-classes.md) first: it has the rules every weapon class follows (what a weapon is, base damage, scaling, how to read the user's words, the files to touch, tests and docs). Then follow [docs/content/workflow.md](../../../docs/content/workflow.md) (propose, build, test, ship). The family's design is under its archetype in [docs/design/soft-classes/weapons.md](../../../docs/design/soft-classes/weapons.md#the-families); if it changed since this skill was written, the doc wins.

**Before you call it done, run the `add-anything` skill** ([checklist](../add-anything/SKILL.md)): the icon, sound, text and other systems a new weapon must be hooked into.

## The Colossal Weapons family

| | |
|---|---|
| Archetype | Barbarian (Strength) |
| Types | Melee |
| Hands | Two-handed |
| Base damage | 24 |
| Scaling (default) | Melee: Str **120** (**Proposed**: decided to scale higher than other Melee weapons; the built Greatmaul still has Str 100) |
| Weight (default) | 6 / 8 / 10 / 12 by tier (a shield class: the shield or the size): it counts toward carry capacity (weapon step, 2026-12-04); the Armory locks a weapon that is too heavy |
| Spell power | none (a weapon of this class carries none) |

## Move set (shared by every Colossal Weapon)

- **Decided**: big reach, slower startup and recovery than any other family, the highest hitstun and blockstun.
- **Proposed**: light an overhead slam, medium a wide horizontal swing, heavy a charged slam; Y its Unique (no parry, no LT move).

**Built**: The Greatmaul's moves (Maul Shove, Maul Sweep, Maul Smash) are the family's move set.
A new Colossal Weapon reuses them: point its four moves at `res://data/weapons/greatmaul/` (copy `data/weapons/greatmaul/greatmaul.tres` and change only id, name, damage, weight, hands if needed and the scalings). No new actions, motions or AI work.

## Steps

1. Read the request: name and id, then each change from the family defaults (the word table in weapon-classes.md: "slightly" 10%, plain 20%, "much" 40%).
2. Propose: a table of types, base damage, every scaling weight and the weight, next to the family defaults and the family's built weapon (if any), with each change and any exception from the family rules. If the family's move set is built, the weapon is only numbers: show the proposal and build straight away (the user can change a number later). If this weapon builds the family's move set, add its frame data and combo checks and wait for the OK.
3. Build the `WeaponData` (and the move set if it's the family's first), the art, the Training Room catalog entry, the tests and the docs, as weapon-classes.md lists.
4. Run every test, commit, push, open the PR, and merge it once checks pass (project instructions).
5. Tell the user what was built, the numbers, and how to try it (Esc → Character).
