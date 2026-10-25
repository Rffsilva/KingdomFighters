---
name: create-axe
description: Create a new Axe for Kingdom Fighters (Gladiator, Strength / Precision; Melee and Ranged; one-handed) from a plain description, including its base damage, scaling, weight, the Axes' shared move set, art, Training Room entry, tests and docs. Use this whenever the user wants to add, make or design an axe, a hatchet, a throwing axe, a tomahawk or a one-handed battle axe, even with loose wording like "higher scaling", "heavier" or "slightly lower damage".
---

# Create a Axe

Turns a request like "create a axe with higher scaling, heavier weight and slightly lower base damage called X" into a finished weapon of the **Axes** family.

Read [docs/content/weapon-classes.md](../../../docs/content/weapon-classes.md) first: it has the rules every weapon class follows (what a weapon is, base damage, scaling, how to read the user's words, the files to touch, tests and docs). Then follow [docs/content/workflow.md](../../../docs/content/workflow.md) (propose, build, test, ship). The family's design is under its archetype in [docs/design/soft-classes/weapons.md](../../../docs/design/soft-classes/weapons.md#the-families); if it changed since this skill was written, the doc wins.

**Before you call it done, run the `add-anything` skill** ([checklist](../add-anything/SKILL.md)): the icon, sound, text and other systems a new weapon must be hooked into.

## The Axes family

| | |
|---|---|
| Archetype | Gladiator (Strength / Precision) |
| Types | Melee and Ranged |
| Hands | One-handed |
| Base damage | 18 (17.5 rounded up) |
| Scaling (default) | Melee: Str 60, Prec 60. Ranged: Str 60, Prec 60 |
| Weight (default) | 5 (**Proposed**) |

A hybrid: every type scales with both stats equally, so it needs both. A user's "more X scaling" raises X in every type.

## Move set (shared by every Axe)

- **Proposed**: light a quick slash, medium a wide slash, heavy a **throw** that flies straight and comes back (Ranged, with its melee hitbox); LT a parry.

**Not built yet.** The first Axe builds the family's move set in `data/weapons/<its id>/` (see "The move set" in weapon-classes.md); every later Axe reuses those files. Start from the War Hammer (`data/weapons/war_hammer/`) for the slashes and the Staff's Arcane Bolt for a weapon attack that fires a projectile. Propose the frame data and wait for the OK before building.

## Family notes

- A projectile that **comes back** is a new mechanic: build the throw flying straight out (`scaling_type` Ranged) and say the return needs new code.

## Steps

1. Read the request: name and id, then each change from the family defaults (the word table in weapon-classes.md: "slightly" 10%, plain 20%, "much" 40%).
2. Propose: a table of types, base damage, every scaling weight and the weight, next to the family defaults and the family's built weapon (if any), with each change and any exception from the family rules. If the family's move set is built, the weapon is only numbers: show the proposal and build straight away (the user can change a number later). If this weapon builds the family's move set, add its frame data and combo checks and wait for the OK.
3. Build the `WeaponData` (and the move set if it's the family's first), the art, the Training Room catalog entry, the tests and the docs, as weapon-classes.md lists.
4. Run every test, commit, push, open the PR, and merge it once checks pass (project instructions).
5. Tell the user what was built, the numbers, and how to try it (Esc → Character).
