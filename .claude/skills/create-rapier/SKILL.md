---
name: create-rapier
description: Create a new Rapier for Kingdom Fighters (Fencer, Precision; Ranged; one-handed) from a plain description, including its base damage, scaling, weight, the Rapiers' shared move set, art, Training Room entry, tests and docs. Use this whenever the user wants to add, make or design a rapier, an estoc, a foil, a smallsword or any thin dueling blade, even with loose wording like "higher scaling", "heavier" or "slightly lower damage".
---

# Create a Rapier

Turns a request like "create a rapier with higher scaling, heavier weight and slightly lower base damage called X" into a finished weapon of the **Rapiers** family.

Read [docs/content/weapon-classes.md](../../../docs/content/weapon-classes.md) first: it has the rules every weapon class follows (what a weapon is, base damage, scaling, how to read the user's words, the files to touch, tests and docs). Then follow [docs/content/workflow.md](../../../docs/content/workflow.md) (propose, build, test, ship). The family's design is under its archetype in [docs/design/soft-classes/weapons.md](../../../docs/design/soft-classes/weapons.md#the-families); if it changed since this skill was written, the doc wins.

## The Rapiers family

| | |
|---|---|
| Archetype | Fencer (Precision) |
| Types | Ranged (Precision's category, even though it's a blade) |
| Hands | One-handed |
| Base damage | 15 |
| Scaling (default) | Ranged: Prec 100, Dex 30 (**Proposed**, as the Hunting Bow) |
| Weight (default) | 3 (**Proposed**) |

## Move set (shared by every Rapier)

- **Decided**: fast, with an **improved parry** (fewer startup, more active and fewer recovery frames than other parries); no riposte, no bonus out of a dodge.
- **Proposed**: light a quick thrust, medium a lunge (moves forward), heavy a flurry of thrusts (multi-hit, `rehit_interval`).

**Not built yet.** The first Rapier builds the family's move set in `data/weapons/<its id>/` (see "The move set" in weapon-classes.md); every later Rapier reuses those files. Start from the Fists (`data/weapons/fists/`, fast) and the Spear's thrusts (`thrust` motion); compare the parry with every built parry. Propose the frame data and wait for the OK before building.

## Family notes

- Its attacks are Ranged-typed: they use the Ranged scaling (the first type) and unlock Ranged Skills, not Melee ones. Their hits are still melee hits (Strength's flat bonus applies).
- Swords exist only as Spellblades: a rapier is the Fencer's thrusting blade, not a sword family.

## Steps

1. Read the request: name and id, then each change from the family defaults (the word table in weapon-classes.md: "slightly" 10%, plain 20%, "much" 40%).
2. Propose: a table of types, base damage, every scaling weight and the weight, next to the family defaults and the family's built weapon (if any), with each change and any exception from the family rules. If the family's move set is built, the weapon is only numbers: show the proposal and build straight away (the user can change a number later). If this weapon builds the family's move set, add its frame data and combo checks and wait for the OK.
3. Build the `WeaponData` (and the move set if it's the family's first), the art, the Training Room catalog entry, the tests and the docs, as weapon-classes.md lists.
4. Run every test, commit, push, open the PR, and merge it once checks pass (project instructions).
5. Tell the user what was built, the numbers, and how to try it (Esc → Character).
