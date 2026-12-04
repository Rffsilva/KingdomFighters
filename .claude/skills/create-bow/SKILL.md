---
name: create-bow
description: Create a new Bow for Kingdom Fighters (Ranger, Dexterity; Ranged; two-handed) from a plain description, including its base damage, scaling, weight, the Bows' shared move set, art, Training Room entry, tests and docs. Use this whenever the user wants to add, make or design a bow, a longbow, a shortbow, a recurve or any two-handed arrow shooter, even with loose wording like "higher scaling", "heavier" or "slightly lower damage".
---

# Create a Bow

Turns a request like "create a bow with higher scaling, heavier weight and slightly lower base damage called X" into a finished weapon of the **Bows** family.

Read [docs/content/weapon-classes.md](../../../docs/content/weapon-classes.md) first: it has the rules every weapon class follows (what a weapon is, base damage, scaling, how to read the user's words, the files to touch, tests and docs). Then follow [docs/content/workflow.md](../../../docs/content/workflow.md) (propose, build, test, ship). The family's design is under its archetype in [docs/design/soft-classes/weapons.md](../../../docs/design/soft-classes/weapons.md#the-families); if it changed since this skill was written, the doc wins.

**Before you call it done, run the `add-anything` skill** ([checklist](../add-anything/SKILL.md)): the icon, sound, text and other systems a new weapon must be hooked into.

## The Bows family

| | |
|---|---|
| Archetype | Ranger (Dexterity) |
| Types | Ranged |
| Hands | Two-handed |
| Base damage | 18 |
| Scaling (default) | Ranged: Prec 100, Dex 30 (as the Hunting Bow) |
| Weight (default) | 3 / 4 / 5 / 6 by tier: it counts toward carry capacity (weapon step, 2026-12-04); the Armory locks a weapon that is too heavy |
| Spell power | none (a weapon of this class carries none) |

## Move set (shared by every Bow)

- **Proposed**: the built Hunting Bow's three shots (Quick, Aimed, Power), each with a short bash as its melee hitbox; Y its Unique (no parry, no LT move).

**Built**: The Hunting Bow's moves (Quick Shot, Aimed Shot, Power Shot with `quick_arrow.tres`, `aimed_arrow.tres`, `power_arrow.tres`) are the family's move set.
A new Bow reuses them: point its four moves at `res://data/weapons/hunting_bow/` (copy `data/weapons/galewing_recurve/galewing_recurve.tres`, the tier 2 Bow; the old Hunting Bow item is gone, only its moves stay and change only id, name, damage, weight, hands if needed and the scalings). No new actions, motions or AI work.

## Family notes

- Bows are held in the off hand: add the new id to `off_hand_held` in `art/human/rig.tres`.
- The built Hunting Bow still has base damage 10; a new bow at 18 hits 80% harder until the retune. Show it in the proposal.

## Steps

1. Read the request: name and id, then each change from the family defaults (the word table in weapon-classes.md: "slightly" 10%, plain 20%, "much" 40%).
2. Propose: a table of types, base damage, every scaling weight and the weight, next to the family defaults and the family's built weapon (if any), with each change and any exception from the family rules. If the family's move set is built, the weapon is only numbers: show the proposal and build straight away (the user can change a number later). If this weapon builds the family's move set, add its frame data and combo checks and wait for the OK.
3. Build the `WeaponData` (and the move set if it's the family's first), the art, the Training Room catalog entry, the tests and the docs, as weapon-classes.md lists.
4. Run every test, commit, push, open the PR, and merge it once checks pass (project instructions).
5. Tell the user what was built, the numbers, and how to try it (Esc → Character).
