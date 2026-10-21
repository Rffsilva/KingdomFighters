---
name: create-throwing-weapon
description: Create a new Throwing Weapon for Kingdom Fighters (Ranger, Precision; Ranged; one-handed) from a plain description, including its base damage, scaling, weight, the Throwing Weapons' shared move set, art, Training Room entry, tests and docs. Use this whenever the user wants to add, make or design throwing knives, throwing axes, javelins, chakrams, shuriken or any thrown weapon, even with loose wording like "higher scaling", "heavier" or "slightly lower damage".
---

# Create a Throwing Weapon

Turns a request like "create throwing axes with higher scaling, heavier weight and slightly lower base damage called X" into a finished weapon of the **Throwing Weapons** family.

Read [docs/content/weapon-classes.md](../../../docs/content/weapon-classes.md) first: it has the rules every weapon class follows (what a weapon is, base damage, scaling, how to read the user's words, the files to touch, tests and docs). Then follow [docs/content/workflow.md](../../../docs/content/workflow.md) (propose, build, test, ship). The family's design is under its archetype in [docs/design/soft-classes/weapons.md](../../../docs/design/soft-classes/weapons.md#the-families); if it changed since this skill was written, the doc wins.

## The Throwing Weapons family

| | |
|---|---|
| Archetype | Ranger (Precision) |
| Types | Ranged |
| Hands | One-handed |
| Base damage | 15 |
| Scaling (default) | Ranged: Prec 100, Dex 30 (as the Kestrel Throwing Knives) |
| Weight (default) | 3 (like the Kestrel Throwing Knives) |

## Move set (shared by every Throwing Weapon)

- **Decided** (2026-10-21): the family replaced the Rapiers; quick throws, every attack Ranged.
- **Proposed**: light a flicked knife, medium a wide fan of blades (a much bigger projectile), heavy a spinning hurl that knocks back; each throw is one projectile (one hit) with a melee hitbox at the button's range (90 / 135 / 180) and no step-in; LT a parry.

**Built**: The Kestrel Throwing Knives' moves (Flick Knife, Knife Fan, Spinning Hurl with `flick_knife.tres`, `knife_fan.tres`, `spinning_knife.tres`, Knife Parry) are the family's move set.
A new Throwing Weapon reuses them: point its four moves at `res://data/weapons/kestrel_knives/` (copy `data/weapons/kestrel_knives/kestrel_knives.tres` and change only id, name, damage, weight and the scalings). No new actions, motions or AI work.

## Family notes

- Its attacks are Ranged-typed: they unlock Ranged Skills, not Melee ones, and get no Strength flat bonus (that goes only to Melee weapons).
- The projectiles' looks are per move (`projectile_shapes` in `art/style/effects.tres`: `knife` for the light and heavy, `crescent` for the fan), so a throwing axe or a chakram still shows knives. To give a new weapon its own look, ask: it needs its own moves (copies of the family's with new ids), which is a bigger change.

## Steps

1. Read the request: name and id, then each change from the family defaults (the word table in weapon-classes.md: "slightly" 10%, plain 20%, "much" 40%).
2. Propose: a table of types, base damage, every scaling weight and the weight, next to the family defaults and the family's built weapon, with each change and any exception from the family rules. The family's move set is built, so the weapon is only numbers: show the proposal and build straight away (the user can change a number later).
3. Build the `WeaponData`, the art, the Training Room catalog entry, the tests and the docs, as weapon-classes.md lists.
4. Run every test, commit, push, open the PR, and merge it once checks pass (project instructions).
5. Tell the user what was built, the numbers, and how to try it (Esc → Character).
