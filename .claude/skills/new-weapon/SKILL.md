---
name: new-weapon
description: Create a new weapon (or shield) for Kingdom Fighters, including its light, medium and heavy attacks, its parry, placeholder art, arm motions, Training Room Character tab entry, tests and docs. Use this whenever the user wants to add, design, make or prototype a weapon or weapon type (sword, spear, axe, dagger, hammer, staff, shield, etc.), even if they only describe it loosely ("something fast with short reach") or don't say the word "weapon".
---

# New Weapon

A weapon is a `WeaponData` with exactly 4 Actions: light (RB), medium (LB), heavy (RT) and a defense (LT). You'll take a loose idea, turn it into frame data that fits next to the Fists and the Club, and build it so the user can try it in the Training Room.

Follow the shared workflow in `docs/content/workflow.md`. Read it first, along with `docs/content/balance.md`, `docs/content/data-reference.md` and the Weapons section of `docs/design/equipment-and-loot.md`. This file covers what is specific to weapons.

## Weapon rules
- **Types and scaling**: a weapon has one or more types (Melee, Ranged, Magic, Holy), one for each scaling it sets: `melee_scaling`, `ranged_scaling`, `magic_scaling`, `holy_scaling` (each a `StatScaling` sub-resource; current weights in `docs/content/balance.md` and `docs/content/data-reference.md`). Its types set which Skills it unlocks. Its own attacks use its first type's scaling unless an attack sets `scaling_type`. One-handed casters scale lower, since both hands' scalings add up when dual wielded. Ask only if the types aren't obvious from the idea.
- **Weight** (`weight`): counts toward equip weight. Propose it from the weapon's size (see the weights in `balance.md`: Wand 1, one-handed weapons and shields 4 to 6, Greatmaul 14).
- **Always all 4 moves**: light, medium and heavy attacks plus a defense. A weapon's defense is a **parry** (`kind` 1). A **shield**'s defense is a **block** (`kind` 3): set `is_shield = true` on the weapon, and `block_stamina_drain_per_second`, `block_arc`, `guard_cancel_frames` and `guard_counter` on its block. The guard counter is its own action (`is_guard_counter = true`, invulnerable frames), usually the shield's bash made invulnerable. See the Round Shield and the Block section of `docs/design/combat.md`. Shields are one-handed and go in the off hand.
- **One-handed or two-handed** is part of the weapon's nature (no toggle). Ask if the user didn't say and it isn't obvious.
  - A one-handed weapon can go in either hand. When dual wielding, the main hand gives the light and heavy, and the **off hand gives the medium and the defense**. A one-handed weapon used alone gives all 4 of its moves.
  - So design a one-handed weapon's **medium and parry as moves that also work from the off hand**, next to any other main-hand weapon.
  - Set `two_handed` on two-handed weapons. Dual wielding is in the sim (`FighterStats.off_hand`), and the Character tab has a main hand and an off hand.
  - **Check the off-hand combos**: a shield's bash must combo with every one-handed main-hand weapon (main light hitstun ≥ bash SF + 2, bash hitstun ≥ main heavy SF + 2); the catalog test enforces it. For a one-handed weapon's medium used from the off hand, check the same pairs and say in the proposal which ones combo.
- **Damage**: set the weapon's base `damage` and each attack's `damage_percent` (defaults light 60, medium 100, heavy 150; the parry 0). Caster weapons get a low base damage, Melee and Ranged weapons a higher one (their Skills inherit it).
- **Gatling slots**: light = 1, medium = 2, heavy = 3. Poise: light = 0, medium = 1, heavy = 2.
- **Only the light gets a proximity lock** (`auto_face_range`, 40–60).
- Ids: `<weapon>_light`, `<weapon>_medium`, `<weapon>_heavy`, `<weapon>_parry`. Files go in `data/weapons/<weapon>/`.

## Designing the moveset
Start from the Fists or the Club, whichever is closer (both are in the weapon table in `docs/content/balance.md`; the Club is one-handed), and push the numbers in the direction of the weapon's identity:
- **Fast and short** (dagger): low SF and RF, short reach, low damage, small push.
- **Long reach** (spear): reach well past the Club's (light 50–60, heavy 85–95), paid for with SF or damage. Thrusts use the `thrust` motion.
- **Heavy and slow** (hammer, greataxe): big SF and RF, high damage and hitstop, big push back on the heavy.
- A medium can **move** the fighter (the Fists hook steps in 20 px), and a heavy can **pull in** (negative push) to keep combos going.

**Check the gatling combos** in the proposal: light `hitstun ≥ medium startup + 2`, and medium `hitstun ≥ heavy startup + 2`. Also check that the heavy's hitstun covers the Specials' SF (heavy → Special cancel) and a melee Super's SF.

## Art
- **Arm motions** in `art/human/rig.tres`: map each attack id in `attack_motions` to a motion. Give the weapon its own motions in `motions` (copy the closest, e.g. `club_bash` / `club_swing` / `chop`, `thrust` / `spear_lunge`, `slash_down` / `slash_flat`, `staff_jab` / `staff_sweep`, `bow_shot`), so each weapon moves its own way. A two-handed weapon is gripped with both hands automatically; a bow-like weapon held in the off hand goes in `off_hand_held`.
- **Sprite**: add a `draw_<weapon>()` to `tools/gen_placeholder_art.py` on its own canvas in screen pixels (grip at the top, held in the right hand; the painter draws the texture at its own size). Weapons are oversized: make the length roughly the heavy attack's reach (e.g. the war hammer is 38×72, the spear 20×98, both drawn `WEAPON_SCALE` bigger) and the head chunky; after drawing, check the drawn tip against the reach in the Training Room with hitboxes on, saved to `art/weapons/<weapon id>/weapon.png`. Keep the placeholder style of [art-style.md](../../../docs/design/art-style.md) (draw with `Pen`: a flat color plus one shade, chunky shapes; `finish()` adds the ink outline). Look at `draw_club()`.

## Tests to add
- The weapon loads with all 4 moves, and they have the right kinds, poise and gatling slots (the catalog design-rules test covers this once the weapon is in the catalog).
- Its **full gatling is a true combo** (based on `test_full_gatling_is_a_true_combo`, using a fighter with the new weapon).
- Anything unusual: a reach far from the others (hits at max reach, misses just past it), movement on an attack, a pull-in.

## Finish
Follow workflow steps 6–10:
- Add the weapon to the Training Room catalog.
- Add it to the Weapons section of `equipment-and-loot.md` with a frame data table like the Fists one, plus its handedness, and add a column for it to the weapon table in `balance.md`.
- Add a decisions-log entry, and update `balance.md` if the weapon sets new benchmarks.
- Open a draft PR.
- Offer to give the weapon to the Brigand or another enemy.
