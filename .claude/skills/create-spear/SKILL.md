---
name: create-spear
description: Create a new Spear for Kingdom Fighters (Druid, Strength / Intelligence; Melee and Magic; two-handed) from a plain description, including its base damage, scaling, weight, the Spears' shared move set, art, Training Room entry, tests and docs. Use this whenever the user wants to add, make or design a spear, a pike, a lance, a javelin or a trident, even with loose wording like "higher scaling", "heavier" or "slightly lower damage".
---

# Create a Spear

Turns a request like "create a spear with higher scaling, heavier weight and slightly lower base damage called X" into a finished weapon of the **Spears** family.

Read [docs/content/weapon-classes.md](../../../docs/content/weapon-classes.md) first: it has the rules every weapon class follows (what a weapon is, base damage, scaling, how to read the user's words, the files to touch, tests and docs). Then follow [docs/content/workflow.md](../../../docs/content/workflow.md) (propose, build, test, ship). The family's design is under its archetype in [docs/design/soft-classes/weapons.md](../../../docs/design/soft-classes/weapons.md#the-families); if it changed since this skill was written, the doc wins.

**Before you call it done, run the `add-anything` skill** ([checklist](../add-anything/SKILL.md)): the icon, sound, text and other systems a new weapon must be hooked into.

## The Spears family

| | |
|---|---|
| Archetype | Druid (Strength / Intelligence) |
| Types | Melee and Magic |
| Hands | Two-handed, no shield or second weapon |
| Base damage | 15 |
| Scaling (default) | Melee: Str 60, Int 60. Magic: Str 60, Int 60 |
| Weight (default) | 6 / 8 / 10 / 12 by tier (a shield class: the shield or the size): it counts toward carry capacity (weapon step, 2026-12-04); the Armory locks a weapon that is too heavy |
| Spell power (default) | 6 / 12 / 18 / 24 by tier (a hybrid weapon: weapon damage and a smaller Spell power): a Spell, Incantation or heal is x (1 + Spell power x 1.5%); `tools/gen_gear_tiers.py` owns the numbers |

A hybrid: every type scales with both stats equally, so it needs both. A user's "more X scaling" raises X in every type.

## Move set (shared by every Spear)

- **Decided**: medium a spear swipe, slower but good against groups.
- **Proposed**: light a quick thrust, heavy a long thrust ending in a burst of thorns at its tip (Magic); Y its Unique (no parry, no LT move).

**Built**: The Spear's moves (Spear Light, Spear Medium, Spear Heavy) are the family's move set. Its heavy has no thorn burst yet, and the built Spear is still Melee only (base 11, Melee Str 100). A new Spear follows the family rule (Melee and Magic, 60 / 60).
A new Spear reuses them: point its four moves at `res://data/weapons/spear/` (copy `data/weapons/elderthorn_spear/elderthorn_spear.tres`, the tier 2 Spear; the old Spear item is gone, only its moves stay and change only id, name, damage, weight, hands if needed and the scalings). No new actions, motions or AI work.

## Steps

1. Read the request: name and id, then each change from the family defaults (the word table in weapon-classes.md: "slightly" 10%, plain 20%, "much" 40%).
2. Propose: a table of types, base damage, every scaling weight and the weight, next to the family defaults and the family's built weapon (if any), with each change and any exception from the family rules. If the family's move set is built, the weapon is only numbers: show the proposal and build straight away (the user can change a number later). If this weapon builds the family's move set, add its frame data and combo checks and wait for the OK.
3. Build the `WeaponData` (and the move set if it's the family's first), the art, the Training Room catalog entry, the tests and the docs, as weapon-classes.md lists.
4. Run every test, commit, push, open the PR, and merge it once checks pass (project instructions).
5. Tell the user what was built, the numbers, and how to try it (Esc → Character).
