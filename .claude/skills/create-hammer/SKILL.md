---
name: create-hammer
description: Create a new Hammer for Kingdom Fighters (Barbarian, Strength; Melee; one-handed) from a plain description, including its base damage, scaling, weight, the Hammers' shared move set, art, Training Room entry, tests and docs. Use this whenever the user wants to add, make or design a hammer, a war hammer, a warhammer, a maul or a one-handed blunt weapon, even with loose wording like "higher scaling", "heavier" or "slightly lower damage".
---

# Create a Hammer

Turns a request like "create a hammer with higher scaling, heavier weight and slightly lower base damage called X" into a finished weapon of the **Hammers** family.

Read [docs/content/weapon-classes.md](../../../docs/content/weapon-classes.md) first: it has the rules every weapon class follows (what a weapon is, base damage, scaling, how to read the user's words, the files to touch, tests and docs). Then follow [docs/content/workflow.md](../../../docs/content/workflow.md) (propose, build, test, ship). The family's design is under its archetype in [docs/design/soft-classes/weapons.md](../../../docs/design/soft-classes/weapons.md#the-families); if it changed since this skill was written, the doc wins.

**Before you call it done, run the `add-anything` skill** ([checklist](../add-anything/SKILL.md)): the icon, sound, text and other systems a new weapon must be hooked into.

## The Hammers family

| | |
|---|---|
| Archetype | Barbarian (Strength) |
| Types | Melee |
| Hands | One-handed |
| Base damage | 20 |
| Scaling (default) | Melee: Str 100 (as the War Hammer) |
| Weight (default) | 6 (like the War Hammer) |

## Move set (shared by every Hammer)

- **Decided**: smaller and faster than Colossal Weapons, but still hefty; every attack is a swing (blunt).
- **Proposed**: light a short knock, medium a side swing, heavy an overhead crush; LT a parry.

**Built**: The War Hammer's moves (Hammer Knock, Hammer Swing, Hammer Crush, Hammer Parry) are the family's move set.
A new Hammer reuses them: point its four moves at `res://data/weapons/war_hammer/` (copy `data/weapons/war_hammer/war_hammer.tres` and change only id, name, damage, weight, hands if needed and the scalings). No new actions, motions or AI work.

## Family notes

- The Barbarian's one-handed option: it pairs with a Shield in the off hand. The off-hand combo check with the Round Shield is enforced by the catalog test.

## Steps

1. Read the request: name and id, then each change from the family defaults (the word table in weapon-classes.md: "slightly" 10%, plain 20%, "much" 40%).
2. Propose: a table of types, base damage, every scaling weight and the weight, next to the family defaults and the family's built weapon (if any), with each change and any exception from the family rules. If the family's move set is built, the weapon is only numbers: show the proposal and build straight away (the user can change a number later). If this weapon builds the family's move set, add its frame data and combo checks and wait for the OK.
3. Build the `WeaponData` (and the move set if it's the family's first), the art, the Training Room catalog entry, the tests and the docs, as weapon-classes.md lists.
4. Run every test, commit, push, open the PR, and merge it once checks pass (project instructions).
5. Tell the user what was built, the numbers, and how to try it (Esc → Character).
