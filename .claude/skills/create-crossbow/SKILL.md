---
name: create-crossbow
description: Create a new Crossbow for Kingdom Fighters (Ranger, Precision; Ranged; one-handed) from a plain description, including its base damage, scaling, weight, the Crossbows' shared move set, art, Training Room entry, tests and docs. Use this whenever the user wants to add, make or design a crossbow, an arbalest, a hand crossbow or any one-handed bolt shooter, even with loose wording like "higher scaling", "heavier" or "slightly lower damage".
---

# Create a Crossbow

Turns a request like "create a crossbow with higher scaling, heavier weight and slightly lower base damage called X" into a finished weapon of the **Crossbows** family.

Read [docs/content/weapon-classes.md](../../../docs/content/weapon-classes.md) first: it has the rules every weapon class follows (what a weapon is, base damage, scaling, how to read the user's words, the files to touch, tests and docs). Then follow [docs/content/workflow.md](../../../docs/content/workflow.md) (propose, build, test, ship). The family's design is under its archetype in [docs/design/soft-classes/weapons.md](../../../docs/design/soft-classes/weapons.md#the-families); if it changed since this skill was written, the doc wins.

**Before you call it done, run the `add-anything` skill** ([checklist](../add-anything/SKILL.md)): the icon, sound, text and other systems a new weapon must be hooked into.

## The Crossbows family

| | |
|---|---|
| Archetype | Ranger (Precision) |
| Types | Ranged |
| Hands | One-handed |
| Base damage | 15 |
| Scaling (default) | Ranged: Prec 100, Dex 30 (**Proposed**, as the Hunting Bow) |
| Weight (default) | 4 (**Proposed**) |

## Move set (shared by every Crossbow)

- **Decided**: fast and linear, no reload. Light a fast short-range melee swipe, medium a fast shot, heavy a heavy shot, each firing a single bolt.
- **Proposed**: LT a parry; bolts don't pierce.

**Not built yet.** The first Crossbow builds the family's move set in `data/weapons/<its id>/` (see "The move set" in weapon-classes.md); every later Crossbow reuses those files. Start from the Hunting Bow (`data/weapons/hunting_bow/`: arrows with a short bash hitbox, `quick_arrow.tres`) for the shots and the Fists light for the swipe. Propose the frame data and wait for the OK before building.

## Family notes

- Give the bolt-firing action ids the `arrow` shape in `projectile_shapes` of `art/style/effects.tres` so they're drawn as bolts.

## Steps

1. Read the request: name and id, then each change from the family defaults (the word table in weapon-classes.md: "slightly" 10%, plain 20%, "much" 40%).
2. Propose: a table of types, base damage, every scaling weight and the weight, next to the family defaults and the family's built weapon (if any), with each change and any exception from the family rules. If the family's move set is built, the weapon is only numbers: show the proposal and build straight away (the user can change a number later). If this weapon builds the family's move set, add its frame data and combo checks and wait for the OK.
3. Build the `WeaponData` (and the move set if it's the family's first), the art, the Training Room catalog entry, the tests and the docs, as weapon-classes.md lists.
4. Run every test, commit, push, open the PR, and merge it once checks pass (project instructions).
5. Tell the user what was built, the numbers, and how to try it (Esc → Character).
