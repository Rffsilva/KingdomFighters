---
name: create-throwing-weapon
description: Create a new Throwing Weapon for Kingdom Fighters (Ranger, Dexterity; Ranged; one-handed) from a plain description, including its base damage, scaling, weight, its kind's move set (knives, shurikens, chakrams or kunai), art, Training Room entry, tests and docs. Use this whenever the user wants to add, make or design throwing knives, chakrams, shurikens, kunai or any small thrown weapon (not throwing axes or javelins: those are the Gladiator's Axes and Halberds), even with loose wording like "higher scaling", "heavier" or "slightly lower damage".
---

# Create a Throwing Weapon

Turns a request like "create a shuriken with higher scaling, heavier weight and slightly lower base damage called X" into a finished weapon of the **Throwing Weapons** family.

Read [docs/content/weapon-classes.md](../../../docs/content/weapon-classes.md) first: it has the rules every weapon class follows (what a weapon is, base damage, scaling, how to read the user's words, the files to touch, tests and docs). Then follow [docs/content/workflow.md](../../../docs/content/workflow.md) (propose, build, test, ship). The family's design is under its archetype in [docs/design/soft-classes/weapons.md](../../../docs/design/soft-classes/weapons.md#the-families); if it changed since this skill was written, the doc wins.

**Before you call it done, run the `add-anything` skill** ([checklist](../add-anything/SKILL.md)): the icon, sound, text and other systems a new weapon must be hooked into.

## The Throwing Weapons family

| | |
|---|---|
| Archetype | Ranger (Dexterity) |
| Types | Ranged |
| Hands | One-handed |
| Base damage | 15 |
| Scaling (default) | Ranged: Prec 100, Dex 30 (as the Kestrel Throwing Knives) |
| Weight (default) | 3 (like the Kestrel Throwing Knives) |

## Move sets (one per kind)

- **Decided** (2026-10-21): the family replaced the Rapiers; quick throws, every attack Ranged. Its kinds are **throwing knives, chakrams, shurikens and kunai** (no throwing axes or javelins: the Gladiator throws its axes and halberds).
- **Proposed**: every throw is one projectile (one hit) with a melee hitbox at the button's range (90 / 135 / 180) and no step-in (the kunai's stab steps in instead); LT the **improved parry** 1 / 11 / 7 (**Decided** 2026-10-21: 1 SF, the saved SF added to its AF; drawn as a yellow flash, `defense_shapes` `flash`; a new weapon reusing a kind's parry gets it). Each kind has **its own move set** (unlike other families), already built:

| Kind | Built weapon (its files are the kind's move set) | Light / medium / heavy |
|---|---|---|
| Throwing knives | Kestrel Throwing Knives, `data/weapons/kestrel_knives/` | Flick Knife, Twin Knives (two side by side, wide), Spinning Hurl (knocks back) |
| Shurikens | Ironleaf Shuriken, `data/weapons/ironleaf_shuriken/` | Flick Star (SF 5), Star Volley, Great Shuriken |
| Chakrams | Moonring Chakram, `data/weapons/moonring_chakram/` | Ring Toss, Wide Arc, Reaping Ring (wide, slow, 3 AF) |
| Kunai | Nightfang Kunai, `data/weapons/nightfang_kunai/` | Kunai Stab (melee, steps in), Kunai Throw, Chain Kunai (pulls in) |

A new Throwing Weapon picks its kind and reuses that kind's moves: point its four moves at the kind's folder (copy the built weapon's `.tres` and change only id, name, damage, weight and the scalings). No new actions, motions or AI work. A request that fits no kind (an axe, a javelin) belongs to another family: say which and ask.

## Family notes

- Its attacks are Ranged-typed: they unlock Ranged Skills, not Melee ones, and get no Strength flat bonus (that goes only to Melee weapons).
- Projectile looks are per move (`projectile_shapes` in `art/style/effects.tres`): `knife` for knives and kunai, `twin_knife` for the knives' medium, `shuriken` and `chakram` for those kinds.

## Steps

1. Read the request: name and id, then each change from the family defaults (the word table in weapon-classes.md: "slightly" 10%, plain 20%, "much" 40%).
2. Propose: a table of types, base damage, every scaling weight and the weight, next to the family defaults and the kind's built weapon, with each change and any exception from the family rules. The kind's move set is built, so the weapon is only numbers: show the proposal and build straight away (the user can change a number later).
3. Build the `WeaponData`, the art, the Training Room catalog entry, the tests and the docs, as weapon-classes.md lists.
4. Run every test, commit, push, open the PR, and merge it once checks pass (project instructions).
5. Tell the user what was built, the numbers, and how to try it (Esc → Character).
