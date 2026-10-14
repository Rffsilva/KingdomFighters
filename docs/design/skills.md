# Skills

**Skills** is the group name for a fighter's **Specials** (X / B / Y, cost Mana and Stamina), **Supers** (1 bar of the Super gauge) and **Ultimates** (3 bars).

## Loadout
- Each character equips **3 Specials** (X, B, Y), **2 Supers** (A + X, B + Y) and **1 Ultimate** (RB + LB) **per weapon set**: switching weapon sets (RT + LT) also switches the Skills, so a fighter carries up to 6 Specials, 4 Supers and 2 Ultimates. An empty set 2 slot keeps set 1's Skill in that slot (**Proposed**, built in the prototype).

## Acquisition (roguelike offers)
- At each unlock, the player is **offered 3 random choices and picks 1** (3 is a variable). Offers are drawn from a pool, and each option's chance to appear comes from a **formula based on the character's stats**.

| Unlock | Every | Total by level 60 | Rerolls (whole character life) |
|---|---|---|---|
| **Special** | 3 levels | 20 | 5 |
| **Super** | 5 levels | 12 | 2 |
| **Ultimate** | 10 levels | 6 | 1 |

## Mentoring
- Each character can **be mentored once** (a variable). Mentoring makes a **specific Special, Super or Ultimate appear** in the student's next offer of that type.
- Mentors can only pass on **Specials, Supers and Ultimates they unlocked themselves**.
- Kept flexible on purpose. Idea: a **family trait** that grants one extra mentorship.

## Classes
> **Being replaced** by the [Soft Class System](soft-classes/README.md) (designed 2026-10-13, not built yet). This section describes the game as it is today.

- Every Special, Super and Ultimate has a **class** that matches a weapon class: **Martial** (Melee weapons), **Magic** (staves and wands), **Incantation** (Holy weapons) or **Ranged** (bows). Or it is **Neutral**: it works with any weapon.
- A class Skill **needs a weapon of its class in hand**. **Proposed**: in either hand of the current weapon set; the Fists count as a Melee weapon. Swapping weapon sets (RT + LT) changes what can be used.
- A class Skill **scales with the held weapon of its class**; a Neutral one with the main-hand weapon (see Scaling in [combat.md](combat.md)).
- The Training Room's Character tab shows each Skill's class, and the HUD marks the ones the weapons in hand can't use.

| Class | Specials | Supers | Ultimates |
|---|---|---|---|
| **Martial** | Dragon Punch, Ground Slam, Lunge, Cyclone Slash | Barrage, Whirlwind | |
| **Magic** | Fireball, Arcane Orb, Arcane Nova | Super Fireball | |
| **Incantation** | Holy Pillar, Heal | | Thunder God |
| **Ranged** | Retreating Shot, Pinning Shot | | |
| **Neutral** | Lightning Dash | | Rage Grab |

## Specials (X / B / Y)
- Cost Mana and Stamina. Deal Special damage.
- Poise level: light, medium or heavy, set per Special.
- Scope: action-RPG abilities plus fighting-game special moves. Examples: Fireball, Firestorm, Freeze Target, Decimation Strike, Whirlwind Strike, Teleport, Summon Demon.
- Specials are Actions like everything else (SF / AF / RF) and follow the same rules: Stamina, buffer, cancels, poise, push. **A heavy attack cancels into a Special on contact**, and the Special continues the chain (its poise and the +20% Stamina).
- Specials can **move the character**, **pass through enemies**, fire **projectiles**, and have **invulnerable frames**.

### First Specials (prototype)
In the prototype the player starts with Fireball, Lightning Dash and Dragon Punch on X, B and Y (keys 1, 2, 3); any Special can be put on any button in the Training Room's Character tab. With the starting Spear (and sword and shield), Fireball is locked until a Magic weapon is equipped. Numbers are a first pass.

| Special | Button | SF / AF / RF | Mana | Stamina | Damage | Poise | What it does |
|---|---|---|---|---|---|---|---|
| **Fireball** (Magic) | X | 14 / 2 / 16 | 25 | 10 | 10 | Light | Fires a projectile on its first AF (330 px/s, 100 frames). Parried like any attack, passes through dodges. |
| **Lightning Dash** (Neutral) | B | 6 / 12 / 14 | 30 | 15 | 12 | Medium | Dashes a fixed 132 px **through** enemies, hitting on the way. Long hitstun (34): turn around and link a light if the dash ends close enough. |
| **Dragon Punch** (Martial) | Y | 3 / 8 / 40 | 35 | 18 | 26 | Heavy | Fast reversal, **invulnerable during its SF**. Big knockback (90 px). Huge RF: punishable even on hit. |
| **Ground Slam** (Martial) | (Character tab) | 18 / 4 / 24 | 32 | 18 | 24 | Heavy | **Leaps 64 px forward** during its SF (stops at the target), then **slams a wide area** in front (reach 40, 36 px to each side). Push 50. Slow but hits hard: combos after a heavy, punishable if parried. |

### Class Specials (prototype)
Two per class, picked in the Training Room's Character tab. Numbers are a first pass (**Proposed**).

| Special | Class | SF / AF / RF | Mana | Stamina | Damage | Poise | What it does |
|---|---|---|---|---|---|---|---|
| **Lunge** | Martial | 8 / 4 / 16 | 20 | 12 | 12 | Medium | Dashes **90 px** forward and **stops when it connects**. Hitstun 26: +7 on hit, **links into a light**. |
| **Cyclone Slash** | Martial | 12 / 6 / 22 | 30 | 18 | 18 | Heavy | Spins, hitting **all around** (radius 60), push 40. −15 on parry. |
| **Arcane Orb** | Magic | 18 / 2 / 20 | 30 | 10 | 3 × 6 | Light | A **slow orb** (150 px/s, 375 px) that hits **up to 3 times** (every 10 frames), as one combo. Zoning. |
| **Arcane Nova** | Magic | 4 / 4 / 36 | 35 | 15 | 16 | Medium | A burst **all around** (radius 64), **invulnerable during its SF**, pushes **70 px** away. The mage's reversal; RF 36. |
| **Holy Pillar** | Incantation | 16 / 6 / 18 | 30 | 12 | 14 | Medium | A **pillar of light** comes down on a spot **100 px ahead** (radius 22). Misses anything closer. Hitstun 32. |
| **Heal** | Incantation | 24 / 4 / 24 | 40 | 10 | | | Restores **20 Health** on its first AF (scales like damage). Hits nothing; slow enough to be interrupted. |
| **Retreating Shot** | Ranged | 10 / 2 / 14 | 20 | 14 | 10 | Light | **Hops back 70 px** during its SF, then fires an arrow (650 px/s, 488 px). |
| **Pinning Shot** | Ranged | 22 / 2 / 18 | 32 | 16 | 14 | Heavy | A heavy arrow (700 px/s, 583 px) with **hitstun 44**: time to follow with a Quick Shot. |

## Super Gauge, Supers and Ultimates
- The gauge has **3 bars**, like Street Fighter's super meter. With the soft class system, **Spirit** raises the capacity gradually, so a fighter can hold more than 3 bars, partial bars included (e.g. 3.5; see [stats.md](soft-classes/stats.md#spirit-the-cleric)). Filled by attack and Special damage (prototype: 100 points per bar, 1 point per point of damage dealt, both variables). Supers and Ultimates don't fill it. It starts empty.
- **How it looks** (like Street Fighter 6): **a single bar** with **a number next to it** counting the full bars stored. The bar shows the progress of the bar being filled. When the fighter reaches their **last, partial bar** (capacity not a whole number), a **vertical line** on the bar marks how far it can fill. Example, a 3.5-bar capacity at full gauge: the number reads **3** and the bar is filled up to the line at its halfway point.
- **Supers** (A + X, B + Y) cost **1 bar**. **Ultimates** (RB + LB) cost **3 bars**. Neither costs Stamina.
- Supers have **super** poise and are invulnerable during SF. Ultimates have **ultimate** poise and are invulnerable during SF and AF. Only Ultimates make Bosses flinch.
- **Supers and Ultimates keep their own poise inside a chain** and restore no Mana.
- Extravagant, game-changing moves. Examples:
  - **Demon Install**: a temporary transformation or power-up state.
  - **Time Warp**: rewind to 5 seconds ago, recovering all health and mana spent since then.

### First Supers and Ultimate (prototype)
Numbers are a first pass.

| Move | Input | Cost | SF / AF / RF | What it does |
|---|---|---|---|---|
| **Super Fireball** (Super 1, Magic) | A + X | 1 bar | 18 / 2 / 30 | A Kamehameha-style **beam**: a big, fast projectile that hits **5 times** (7 damage each) and carries the target with it. Super poise. Invulnerable during SF. |
| **Barrage** (Super 2, Martial) | B + Y | 1 bar | 8 / 24 / 0, then the finisher 3 / 4 / 28 | Steps in and throws a **flurry of 6 hits** (3 damage each, keeps the target close), then a **finishing blow** (20 damage) with **big pushback** (110 px). Super poise. Invulnerable during SF. |
| **Whirlwind** (Martial, Character tab) | A + X or B + Y | 1 bar | 8 / 20 / 24 | **Spins forward through the target** (100 px, passes through fighters), hitting **up to 5 times** (7 damage each, a small push carries the target along), and ends **behind it** at +2 on hit. A melee Super: combos after a heavy, or a reversal. Super poise. Invulnerable during SF. Not on the default loadout: pick it in the Training Room's Character tab. |
| **Rage Grab** (Ultimate, Neutral) | RB + LB | 3 bars | 6 / 16 / 12 | A **dash-in grab** (up to 176 px, stops when it connects) that **pulls the target in** and leaves it in **long hitstun** (52), enough to **follow up with a heavy**. Ultimate poise. Invulnerable during SF and AF. **On contact** (hit or block), the player becomes **Enraged**. |

| **Thunder God** (Ultimate, Incantation) | RB + LB | 3 bars | 14 / 6 / 26 | **Lightning strikes the user**, hitting everything **in a large area around them** (radius 110 px, 20 damage, pushed away 60 px). Ultimate poise. Invulnerable during SF and AF. Then the user is **charged for 20 seconds** (hit or miss): **30% faster movement and attacks** (attacks and Specials: SF and RF), and **every hit calls down a small lightning strike** for **+4 damage**. |

Each character equips one Ultimate; the Training Room's Character tab picks between them (the player starts with Rage Grab).

**Thunder God** (a buff, from the Ultimate):
- Lasts **20 seconds**, starting on the Ultimate's first AF frame, **hit or miss**.
- **+30% movement speed.**
- **Attacks and Specials 30% faster**: their SF and RF play faster. AF is unchanged, so hits and cancel windows keep their length. Supers, Ultimates and defense aren't affected.
- **Every hit of a weapon attack or Special calls down a small lightning strike: +4 damage** (through armor).

**Enraged** (a buff):
- Lasts **20 seconds**.
- **+1 poise defense**: the player reacts as one rank tougher (a Normal-rank player stops flinching from light attacks).
- **Stamina and Mana costs are 75% lower.**
- **Stamina and Mana refill to full** when it starts.
- Only starts **on contact**: a whiffed Rage Grab gives nothing.

## Preset characters (prototype)
The Training Room's **Presets** tab loads two ready-made characters; the Training Room starts as the **Barbarian**. Each has its class's three weapons (the two one-handed ones together in set 1, the two-handed one in set 2), 30 in its stat, and 6 Specials, 4 Supers and 2 Ultimates (3 / 2 / 1 per weapon set). New Skills below are **Proposed** first passes. Data: `data/presets/`.

| | Barbarian (Strength 30) | Wizard (Intelligence 30) |
|---|---|---|
| **Set 1** | War Hammer + Round Shield | Wand + Catalyst |
| Specials | Ground Slam, **Shoulder Charge**, **War Cry** | **Magic Missile**, **Blink**, Arcane Orb |
| Supers, Ultimate | **Earthsplitter**, Whirlwind; Rage Grab | **Arcane Barrage**, Super Fireball; **Singularity** |
| **Set 2** | Greatmaul | Staff |
| Specials | **Skull Splitter**, Cyclone Slash, **Earthquake** | Fireball, Arcane Nova, **Arcane Rune** |
| Supers, Ultimate | **Bone Crusher**, **Mountain Breaker**; **Titan's Wrath** | **Meteor**, **Arcane Storm**; **Archmage** |

Armor: the Barbarian wears the Brigand Chief's Iron Helm, the Fur Mantle and the leather gloves and trousers; the Wizard the Wizard Hat, the Arcane Robe and the leather gloves and trousers.

### New Specials
| Special | Class | SF / AF / RF | Mana | Stamina | Damage | Poise | What it does |
|---|---|---|---|---|---|---|---|
| **Shoulder Charge** | Martial | 10 / 6 / 20 | 25 | 15 | 14 | Medium | Charges **120 px**, stops on contact, push 60. Hitstun 28. (No hyperarmor yet: that would be a new mechanic.) |
| **War Cry** | Martial | 20 / 4 / 20 | 35 | 10 | | | A roar: **War Cry** buff for 8 s, **+1 poise** (lights no longer make the user flinch) and +10% movement. Hits nothing. |
| **Skull Splitter** | Martial | 20 / 4 / 26 | 30 | 20 | 26 | Heavy | Leaps **110 px** into an overhead smash (reach 50), push 40. |
| **Earthquake** | Martial | 16 / 6 / 30 | 40 | 18 | 14 | Medium | The ground shakes **all around** (radius 96), **hitstun 40**, push 20. |
| **Magic Missile** | Magic | 8 / 2 / 14 | 20 | 8 | 7 | Light | A fast, cheap bolt (720 px/s, 480 px). |
| **Blink** | Magic | 3 / 6 / 14 | 25 | 10 | | | Flashes **160 px** along the stick, **through fighters**, **invulnerable** for its SF and AF. Hits nothing. The closest fit to a teleport. |
| **Arcane Rune** | Magic | 18 / 2 / 18 | 30 | 12 | 14 | Medium | A **rune trap** on a spot **120 px ahead** that lasts **2 s** (radius 20) and goes off on the first fighter to step in. Hitstun 34. |

### New Supers (1 bar, super poise, invulnerable during SF)
| Super | Class | SF / AF / RF | Damage | What it does |
|---|---|---|---|---|
| **Earthsplitter** | Martial | 16 / 2 / 30 | 3 × 12 | A **quake runs along the ground** (360 px/s, 300 px, radius 24), hitting up to 3 times. |
| **Bone Crusher** | Martial | 10 / 4 / 0 → 6 / 4 / 0 → 8 / 5 / 32 | 10 + 10 + 20 | Three blows, each a follow-up of the last, as one combo; the last sends the target 100 px away. |
| **Mountain Breaker** | Martial | 22 / 6 / 30 | 34 | Leaps **120 px** (through fighters) into a slam **all around** (radius 80), push 60. |
| **Arcane Barrage** | Magic | 14 / 2 / 4 → 4 / 2 / 4 → 4 / 2 / 26 | 11 + 11 + 13 | Three arcane bolts in a row (540 px/s, 450 px). |
| **Meteor** | Magic | 24 / 8 / 26 | 40 | A meteor comes down on a spot **180 px ahead** (radius 48), push 50. Misses anything close. |
| **Arcane Storm** | Magic | 10 / 24 / 26 | 5 × 7 | A storm **all around** the Wizard (radius 90), hitting every 5 frames. |

### New Ultimates (3 bars, ultimate poise, invulnerable during SF and AF, cancel anything)
| Ultimate | Class | SF / AF / RF | Damage | What it does |
|---|---|---|---|---|
| **Titan's Wrath** | Martial | 12 / 8 / 28 | 30 | A giant slam **all around** (radius 120) that **pulls targets in** (−20) with **hitstun 56** for a follow-up. Then the **Titan** buff, hit or miss: 15 s, **+2 poise** (lights and mediums don't flinch), costs −50%, +15% movement, Stamina refilled. |
| **Singularity** | Magic | 16 / 30 / 0, then the burst 2 / 4 / 30 | 5 × 3 + 30 | A void **pulls everything in** (radius 140, every 6 frames), then **explodes** (radius 120, push 120). |
| **Archmage** | Magic | 12 / 6 / 24 | 22 | An arcane burst **all around** (radius 110, push 70), then the **Archmage** buff, hit or miss: 20 s, costs −50%, attacks and Specials 20% faster, Mana refilled. |
