---
name: create-wand
description: Create a new Wand for Kingdom Fighters (Wizard, Intelligence; Magic; one-handed) from a plain description, including its base damage, scaling, weight, the Wands' shared move set, art, Training Room entry, tests and docs. Use this whenever the user wants to add, make or design a wand, a rod or any small one-handed Intelligence catalyst, even with loose wording like "higher scaling", "heavier" or "slightly lower damage".
---

# Create a Wand

Turns a request like "create a wand with higher scaling, heavier weight and slightly lower base damage called X" into a finished weapon of the **Wands** family.

Read [docs/content/weapon-classes.md](../../../docs/content/weapon-classes.md) first: it has the rules every weapon class follows (what a weapon is, base damage, scaling, how to read the user's words, the files to touch, tests and docs). Then follow [docs/content/workflow.md](../../../docs/content/workflow.md) (propose, build, test, ship). The family's design is under its archetype in [docs/design/soft-classes/weapons.md](../../../docs/design/soft-classes/weapons.md#the-families); if it changed since this skill was written, the doc wins.

**Before you call it done, run the `add-anything` skill** ([checklist](../add-anything/SKILL.md)): the icon, sound, text and other systems a new weapon must be hooked into.

## The Wands family

| | |
|---|---|
| Archetype | Wizard (Intelligence) |
| Types | Magic |
| Hands | One-handed |
| Base damage | 5 |
| Scaling (default) | Magic: Int 100, Prec 20 (as the Wand) |
| Weight (default) | 3 / 4 / 5 / 6 by tier: it counts toward carry capacity (weapon step, 2026-12-04); the Armory locks a weapon that is too heavy |
| Spell power (default) | 10 / 20 / 30 / 40 by tier (a pure caster weapon): a Spell, Incantation or heal is x (1 + Spell power x 1.5%); `tools/gen_gear_tiers.py` owns the numbers |

## Move set (shared by every Wand)

- **Decided**: light melee, medium a hybrid of melee and ranged, heavy a strong ranged attack; Y its Unique (no parry, no LT move).

**Built**: The Wand's moves (Wand Flick, Arcane Lash, Wand Blast with `wand_blast_projectile.tres`) are the family's move set.
A new Wand reuses them: point its four moves at `res://data/weapons/wand/` (copy `data/weapons/wand/wand.tres` and change only id, name, damage, weight, hands if needed and the scalings). No new actions, motions or AI work.

## Family notes

- One weapon slot, no off hand and no dual wield (the Catalyst family is retired).

## Steps

1. Read the request: name and id, then each change from the family defaults (the word table in weapon-classes.md: "slightly" 10%, plain 20%, "much" 40%).
2. Propose: a table of types, base damage, every scaling weight and the weight, next to the family defaults and the family's built weapon (if any), with each change and any exception from the family rules. If the family's move set is built, the weapon is only numbers: show the proposal and build straight away (the user can change a number later). If this weapon builds the family's move set, add its frame data and combo checks and wait for the OK.
3. Build the `WeaponData` (and the move set if it's the family's first), the art, the Training Room catalog entry, the tests and the docs, as weapon-classes.md lists.
4. Run every test, commit, push, open the PR, and merge it once checks pass (project instructions).
5. Tell the user what was built, the numbers, and how to try it (Esc → Character).
