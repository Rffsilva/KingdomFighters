---
name: create-seal
description: Create a new Seal for Kingdom Fighters (Cleric, Spirit; Holy; one-handed) from a plain description, including its base damage, scaling, weight, the Seals' shared move set, art, Training Room entry, tests and docs. Use this whenever the user wants to add, make or design a seal, a holy symbol, a talisman, a sacred sigil or any one-handed Spirit catalyst, even with loose wording like "higher scaling", "heavier" or "slightly lower damage".
---

# Create a Seal

Turns a request like "create a seal with higher scaling, heavier weight and slightly lower base damage called X" into a finished weapon of the **Seals** family.

Read [docs/content/weapon-classes.md](../../../docs/content/weapon-classes.md) first: it has the rules every weapon class follows (what a weapon is, base damage, scaling, how to read the user's words, the files to touch, tests and docs). Then follow [docs/content/workflow.md](../../../docs/content/workflow.md) (propose, build, test, ship). The family's design is under its archetype in [docs/design/soft-classes/weapons.md](../../../docs/design/soft-classes/weapons.md#the-families); if it changed since this skill was written, the doc wins.

**Before you call it done, run the `add-anything` skill** ([checklist](../add-anything/SKILL.md)): the icon, sound, text and other systems a new weapon must be hooked into.

## The Seals family

| | |
|---|---|
| Archetype | Cleric (Spirit) |
| Types | Holy |
| Hands | One-handed |
| Base damage | 10 |
| Scaling (default) | Holy: Spirit **120** (**Proposed**: decided to have the highest Holy scaling of the Cleric's weapons) |
| Weight (default) | 1 (**Proposed**) |

## Move set (shared by every Seal)

- **Proposed**: every attack is a spell, slow like the Catalyst: light a quick spark, medium a burst of light around the user, heavy a column of light at mid range. **Decided** (2026-10-21): LT the **holy block**, the Round Shield's block numbers with a golden ward of light (`defense_shapes` `holy`), its guard counter the Holy Counter (built with the Sunward Seal: `guard.tres`, `counter.tres`).

**Not built yet.** The first Seal builds the family's move set in `data/weapons/<its id>/` (see "The move set" in weapon-classes.md); every later Seal reuses those files. Start from the Catalyst (`data/weapons/catalyst/`, every attack magic); the column is a projectile with `speed = 0` placed by `spawn_distance`. Propose the frame data and wait for the OK before building.

## Family notes

- Keep its Holy scaling above every Sceptre and Ceremonial Whip.

## Steps

1. Read the request: name and id, then each change from the family defaults (the word table in weapon-classes.md: "slightly" 10%, plain 20%, "much" 40%).
2. Propose: a table of types, base damage, every scaling weight and the weight, next to the family defaults and the family's built weapon (if any), with each change and any exception from the family rules. If the family's move set is built, the weapon is only numbers: show the proposal and build straight away (the user can change a number later). If this weapon builds the family's move set, add its frame data and combo checks and wait for the OK.
3. Build the `WeaponData` (and the move set if it's the family's first), the art, the Training Room catalog entry, the tests and the docs, as weapon-classes.md lists.
4. Run every test, commit, push, open the PR, and merge it once checks pass (project instructions).
5. Tell the user what was built, the numbers, and how to try it (Esc → Character).
