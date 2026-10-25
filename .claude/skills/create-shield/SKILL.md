---
name: create-shield
description: Create a new Shield for Kingdom Fighters (Barbarian, Strength; Melee; one-handed) from a plain description, including its base damage, scaling, weight, the Shields' shared move set, art, Training Room entry, tests and docs. Use this whenever the user wants to add, make or design a shield, a buckler, a kite shield, a tower shield or anything that blocks, even with loose wording like "higher scaling", "heavier" or "slightly lower damage".
---

# Create a Shield

Turns a request like "create a shield with higher scaling, heavier weight and slightly lower base damage called X" into a finished weapon of the **Shields** family.

Read [docs/content/weapon-classes.md](../../../docs/content/weapon-classes.md) first: it has the rules every weapon class follows (what a weapon is, base damage, scaling, how to read the user's words, the files to touch, tests and docs). Then follow [docs/content/workflow.md](../../../docs/content/workflow.md) (propose, build, test, ship). The family's design is under its archetype in [docs/design/soft-classes/weapons.md](../../../docs/design/soft-classes/weapons.md#the-families); if it changed since this skill was written, the doc wins.

**Before you call it done, run the `add-anything` skill** ([checklist](../add-anything/SKILL.md)): the icon, sound, text and other systems a new weapon must be hooked into.

## The Shields family

| | |
|---|---|
| Archetype | Barbarian (Strength) |
| Types | Melee |
| Hands | One-handed, main or off hand |
| Base damage | 20 |
| Scaling (default) | Melee: Str 100 (as the Round Shield) |
| Weight (default) | 5 (like the Round Shield) |

## Move set (shared by every Shield)

- **Decided**: a full weapon with its own gatling; LT is a **block** (`is_shield = true`, `kind` 3, with a guard counter). Hefty physical offense.
- **Proposed**: light a shield bash, medium a shield rush (moves forward), heavy a shield throw (a projectile with its melee hitbox).

**Built**: The Round Shield's moves (Shield Jab, Shield Bash, Shield Slam, Shield Block with its guard counter `counter.tres`) are the family's move set. They predate the Proposed rush and throw: the built heavy is a melee slam. Reuse them and say so.
A new Shield reuses them: point its four moves at `res://data/weapons/round_shield/` (copy `data/weapons/round_shield/round_shield.tres` and change only id, name, damage, weight, hands if needed and the scalings). No new actions, motions or AI work.

## Family notes

- Shields are Strength only: Holy Shields were removed (2026-10-15).
- A shield's bash (its medium) must combo with every one-handed main hand: `test_training_catalog_follows_design_rules` checks it.

## Steps

1. Read the request: name and id, then each change from the family defaults (the word table in weapon-classes.md: "slightly" 10%, plain 20%, "much" 40%).
2. Propose: a table of types, base damage, every scaling weight and the weight, next to the family defaults and the family's built weapon (if any), with each change and any exception from the family rules. If the family's move set is built, the weapon is only numbers: show the proposal and build straight away (the user can change a number later). If this weapon builds the family's move set, add its frame data and combo checks and wait for the OK.
3. Build the `WeaponData` (and the move set if it's the family's first), the art, the Training Room catalog entry, the tests and the docs, as weapon-classes.md lists.
4. Run every test, commit, push, open the PR, and merge it once checks pass (project instructions).
5. Tell the user what was built, the numbers, and how to try it (Esc → Character).
