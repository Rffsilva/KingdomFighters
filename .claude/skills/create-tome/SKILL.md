---
name: create-tome
description: Create a new Tome for Kingdom Fighters (Scholar, Intelligence / Spirit; Magic and Holy; two-handed) from a plain description, including its base damage, scaling, weight, the Tomes' shared move set, art, Training Room entry, tests and docs. Use this whenever the user wants to add, make or design a tome, a book, a grimoire, a codex or a holy book, even with loose wording like "higher scaling", "heavier" or "slightly lower damage".
---

# Create a Tome

Turns a request like "create a tome with higher scaling, heavier weight and slightly lower base damage called X" into a finished weapon of the **Tomes** family.

Read [docs/content/weapon-classes.md](../../../docs/content/weapon-classes.md) first: it has the rules every weapon class follows (what a weapon is, base damage, scaling, how to read the user's words, the files to touch, tests and docs). Then follow [docs/content/workflow.md](../../../docs/content/workflow.md) (propose, build, test, ship). The family's design is under its archetype in [docs/design/soft-classes/weapons.md](../../../docs/design/soft-classes/weapons.md#the-families); if it changed since this skill was written, the doc wins.

**Before you call it done, run the `add-anything` skill** ([checklist](../add-anything/SKILL.md)): the icon, sound, text and other systems a new weapon must be hooked into.

## The Tomes family

| | |
|---|---|
| Archetype | Scholar (Intelligence / Spirit) |
| Types | Magic and Holy |
| Hands | Two-handed (the Scholar's two-handed weapon; Scrolls are the one-handed one) |
| Base damage | 9 (two-handed Magic and Holy) |
| Scaling (default) | Magic: Int 60, Spirit 60. Holy: Int 60, Spirit 60 |
| Weight (default) | 3 / 4 / 5 / 6 by tier: it counts toward carry capacity (weapon step, 2026-12-04); the Armory locks a weapon that is too heavy |
| Spell power (default) | 10 / 20 / 30 / 40 by tier (a pure caster weapon): a Spell, Incantation or heal is x (1 + Spell power x 1.5%); `tools/gen_gear_tiers.py` owns the numbers |

A hybrid: every type scales with both stats equally, so it needs both. A user's "more X scaling" raises X in every type.

## Move set (shared by every Tome)

- **Proposed**: light a page flick (short melee), medium a short arcane bolt (Magic), heavy a sacred glyph that bursts around the user (Holy); Y its Unique (no parry, no LT move).

**Not built yet.** The first Tome builds the family's move set in `data/weapons/<its id>/` (see "The move set" in weapon-classes.md); every later Tome reuses those files. Start from a built caster family's moves (the Staff's, `data/weapons/`). Propose the frame data and wait for the OK before building.

## Family notes

- The glyph sets `scaling_type` Holy; the bolt uses Magic (the first type).
- Two-handed: set `two_handed = true`. There is no off hand and no dual wield; the sim adds the two-handed +20% to its scalings.

## Steps

1. Read the request: name and id, then each change from the family defaults (the word table in weapon-classes.md: "slightly" 10%, plain 20%, "much" 40%).
2. Propose: a table of types, base damage, every scaling weight and the weight, next to the family defaults and the family's built weapon (if any), with each change and any exception from the family rules. If the family's move set is built, the weapon is only numbers: show the proposal and build straight away (the user can change a number later). If this weapon builds the family's move set, add its frame data and combo checks and wait for the OK.
3. Build the `WeaponData` (and the move set if it's the family's first), the art, the Training Room catalog entry, the tests and the docs, as weapon-classes.md lists.
4. Run every test, commit, push, open the PR, and merge it once checks pass (project instructions).
5. Tell the user what was built, the numbers, and how to try it (Esc → Character).
