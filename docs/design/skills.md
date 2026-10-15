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

## Skill types
> Built 2026-10-14 as part of the [Soft Class System](soft-classes/README.md) (weapon types). The old class names **Martial** and **Incantation** are now **Melee** and **Holy**.

- Every Special, Super and Ultimate has a **type** that matches a weapon type: **Melee**, **Magic**, **Holy** or **Ranged**. Or it is **Neutral**: it needs no weapon.
- A typed Skill **needs a weapon of its type in hand**, in either hand of the current weapon set; the Fists count as a Melee weapon. Swapping weapon sets (RT + LT) changes what can be used.
- A typed Skill **scales with the held weapons' scaling of its type**, added together when both hands hold one (dual wielding). A Neutral Skill scales with its own scaling (`own_scaling`), or not at all (see [weapons.md](soft-classes/weapons.md)).
- Every Skill also has **stat requirements** (see [archetypes.md](soft-classes/archetypes.md)). They are set and shown, but the sim doesn't enforce them yet.
- The Training Room's Character tab shows each Skill's type and requirements, and the HUD marks the ones the weapons in hand can't use.

| Type | Specials | Supers | Ultimates |
|---|---|---|---|
| **Melee** | Dragon Punch, Ground Slam, Lunge, Cyclone Slash, Shoulder Charge, War Cry, Skull Splitter, Earthquake, Leap Slam | Barrage, Whirlwind, Earthsplitter, Bone Crusher, Mountain Breaker, Avalanche, Berserker Rush | Titan's Wrath, Cataclysm |
| **Magic** | Fireball, Arcane Orb, Arcane Nova, Magic Missile, Blink, Arcane Rune, Spark, Repulse, Mana Surge, Arcane Beam, Arcane Lance | Super Fireball, Arcane Barrage, Meteor, Arcane Storm, Prismatic Ray, Mirror Step, Time Slip | Singularity, Archmage, Starfall |
| **Holy** | Holy Pillar, Heal | | Thunder God |
| **Ranged** | Retreating Shot, Pinning Shot | | |
| **Neutral** | Lightning Dash, Stomp (Str scaling), Boulder Toss (Str scaling), Iron Skin | | Rage Grab (Str scaling) |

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
| **Dragon Punch** (Melee) | Y | 3 / 8 / 40 | 35 | 18 | 26 | Heavy | Fast reversal, **invulnerable during its SF**. Big knockback (90 px). Huge RF: punishable even on hit. |
| **Ground Slam** (Melee) | (Character tab) | 18 / 4 / 24 | 32 | 18 | 24 | Heavy | **Leaps 64 px forward** during its SF (stops at the target), then **slams a wide area** in front (reach 40, 36 px to each side). Push 50. Slow but hits hard: combos after a heavy, punishable if parried. |

### Type Specials (prototype)
Two per type, picked in the Training Room's Character tab. Numbers are a first pass (**Proposed**).

| Special | Type | SF / AF / RF | Mana | Stamina | Damage | Poise | What it does |
|---|---|---|---|---|---|---|---|
| **Lunge** | Melee | 8 / 4 / 16 | 20 | 12 | 12 | Medium | Dashes **90 px** forward and **stops when it connects**. Hitstun 26: +7 on hit, **links into a light**. |
| **Cyclone Slash** | Melee | 12 / 6 / 22 | 30 | 18 | 18 | Heavy | Spins, hitting **all around** (radius 60), push 40. −15 on parry. |
| **Arcane Orb** | Magic | 18 / 2 / 20 | 30 | 10 | 3 × 6 | Light | A **slow orb** (150 px/s, 375 px) that hits **up to 3 times** (every 10 frames), as one combo. Zoning. |
| **Arcane Nova** | Magic | 4 / 4 / 36 | 35 | 15 | 16 | Medium | A burst **all around** (radius 64), **invulnerable during its SF**, pushes **70 px** away. The mage's reversal; RF 36. |
| **Holy Pillar** | Holy | 16 / 6 / 18 | 30 | 12 | 14 | Medium | A **pillar of light** comes down on a spot **100 px ahead** (radius 22). Misses anything closer. Hitstun 32. |
| **Heal** | Holy | 24 / 4 / 24 | 40 | 10 | | | Restores **20 Health** on its first AF (scales like damage). Hits nothing; slow enough to be interrupted. |
| **Retreating Shot** | Ranged | 10 / 2 / 14 | 20 | 14 | 10 | Light | **Hops back 70 px** during its SF, then fires an arrow (650 px/s, 488 px). |
| **Pinning Shot** | Ranged | 22 / 2 / 18 | 32 | 16 | 14 | Heavy | A heavy arrow (700 px/s, 583 px) with **hitstun 44**: time to follow with a Quick Shot. |

## Super Gauge, Supers and Ultimates
- The gauge has **3 bars**, like Street Fighter's super meter. With the soft class system, **Spirit** raises the capacity gradually, so a fighter can hold more than 3 bars, partial bars included (e.g. 3.5; see [stats.md](soft-classes/stats.md#spirit-the-cleric)). Filled by attack and Special damage, **dealt and taken** (decided 2026-10-14: taking damage fills it too, less than dealing it). Counted in percent of the max Health of the fighter hit: 2.5 gauge points per 1% dealt and 1.25 per 1% taken (100 points per bar), so dealing 80% of a fighter's Health and taking 80% of your own builds 3 bars (decided 2026-10-14, the user's target; 2 bars from dealing, 1 from taking is _Proposed_). All variables (`SimConfig`). Supers and Ultimates fill nobody's gauge. It starts empty.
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
| **Barrage** (Super 2, Melee) | B + Y | 1 bar | 8 / 24 / 0, then the finisher 3 / 4 / 28 | Steps in and throws a **flurry of 6 hits** (3 damage each, keeps the target close), then a **finishing blow** (20 damage) with **big pushback** (110 px). Super poise. Invulnerable during SF. |
| **Whirlwind** (Melee, Character tab) | A + X or B + Y | 1 bar | 8 / 20 / 24 | **Spins forward through the target** (100 px, passes through fighters), hitting **up to 5 times** (7 damage each, a small push carries the target along), and ends **behind it** at +2 on hit. A melee Super: combos after a heavy, or a reversal. Super poise. Invulnerable during SF. Not on the default loadout: pick it in the Training Room's Character tab. |
| **Rage Grab** (Ultimate, Neutral) | RB + LB | 3 bars | 6 / 16 / 12 | A **dash-in grab** (up to 176 px, stops when it connects) that **pulls the target in** and leaves it in **long hitstun** (52), enough to **follow up with a heavy**. Ultimate poise. Invulnerable during SF and AF. **On contact** (hit or block), the player becomes **Enraged**. |

| **Thunder God** (Ultimate, Holy) | RB + LB | 3 bars | 14 / 6 / 26 | **Lightning strikes the user**, hitting everything **in a large area around them** (radius 110 px, 20 damage, pushed away 60 px). Ultimate poise. Invulnerable during SF and AF. Then the user is **charged for 20 seconds** (hit or miss): **30% faster movement and attacks** (attacks and Specials: SF and RF), and **every hit calls down a small lightning strike** for **+4 damage**. |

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
The Training Room's **Presets** tab loads two ready-made characters; the Training Room starts as the **Barbarian**. Rebuilt on 2026-10-14 on the new stats: each is a **level 30** fighter with **145 stat points**, its archetype's armor set and the Skills it would have learned on the way: **10 Specials, 6 Supers and 3 Ultimates** (one Special every 3 levels, a Super every 5, an Ultimate every 10). It equips 3 Specials, 2 Supers and 1 Ultimate per weapon set; the Presets tab lists the rest under "Also learned". The stat spreads, armor and new Skills are **Proposed** first passes. Data: `data/presets/`.

| | Barbarian | Wizard |
|---|---|---|
| **Stats** | Str 60, Prec 15, Dex 20, End 30, Carry Weight 20 | Int 65, Prec 20, Dex 30, End 30 |
| **Totals** | Health 158, Mana 129, Stamina 163 | Health 158, Mana 196, Stamina 163 |
| **Armor** | Warlord set (Plate): defense 30 | Arcane set: Barrier 225 |
| **Weight / capacity** | 65 / 73 | 19 / 49 |
| **Set 1** | War Hammer + Round Shield | Wand + Catalyst |
| Specials | Ground Slam, Shoulder Charge, War Cry | Magic Missile, Blink, Arcane Orb |
| Supers, Ultimate | Earthsplitter, Whirlwind; Rage Grab | Arcane Barrage, **Prismatic Ray**; Singularity |
| **Set 2** | Greatmaul | Staff |
| Specials | Skull Splitter, **Leap Slam**, Earthquake | **Arcane Lance**, Arcane Nova, Arcane Rune |
| Supers, Ultimate | Bone Crusher, Mountain Breaker; Titan's Wrath | Meteor, Arcane Storm; Archmage |
| **Also learned** | **Stomp**, Cyclone Slash, **Boulder Toss**, **Iron Skin**; **Avalanche**, **Berserker Rush**; **Cataclysm** | **Spark**, **Repulse**, **Mana Surge**, **Arcane Beam**; **Mirror Step**, **Time Slip**; **Starfall** |

New Skills from this rebuild are in bold. The Wizard no longer has Fireball and Super Fireball: they're Crusader Skills (Strength / Spirit). The Barbarian's War Hammer and Greatmaul, the Wizard's Wand, Catalyst and Staff are in [equipment-and-loot.md](equipment-and-loot.md); the armor sets too.

### Preset Specials
| Special | Type | SF / AF / RF | Mana | Stamina | Damage | Poise | What it does |
|---|---|---|---|---|---|---|---|
| **Shoulder Charge** | Melee | 10 / 6 / 20 | 25 | 15 | 14 | Medium | Charges **120 px**, stops on contact, push 60. Hitstun 28. (No hyperarmor yet: that would be a new mechanic.) |
| **War Cry** | Melee | 20 / 4 / 20 | 35 | 10 | | | A roar: **War Cry** buff for 8 s, **+1 poise** (lights no longer make the user flinch) and +10% movement. Hits nothing. |
| **Skull Splitter** | Melee | 20 / 4 / 26 | 30 | 20 | 26 | Heavy | Leaps **110 px** into an overhead smash (reach 50), push 40. |
| **Earthquake** | Melee | 16 / 6 / 30 | 40 | 18 | 14 | Medium | The ground shakes **all around** (radius 96), **hitstun 40**, push 20. |
| **Stomp** | Neutral | 8 / 3 / 16 | 20 | 12 | 10 | Medium | A quick stomp **all around** (radius 44), push 30. Scales with Strength on its own (Str 100), so it works with any weapon. |
| **Boulder Toss** | Neutral | 20 / 2 / 22 | 30 | 20 | 20 | Heavy | Throws a boulder (300 px/s, 300 px, radius 14), push 40. Own Strength scaling (Str 100); a projectile, so no flat melee bonus. |
| **Leap Slam** | Melee | 16 / 5 / 26 | 35 | 25 | 22 | Heavy | Leaps **140 px** into a slam **all around** where it lands (radius 56), push 40. |
| **Iron Skin** | Neutral | 16 / 4 / 18 | 40 | 10 | | | Hardens the skin: **Iron Skin** buff for 6 s, **+2 poise** (lights and mediums don't flinch). Hits nothing. |
| **Magic Missile** | Magic | 8 / 2 / 14 | 20 | 8 | 7 | Light | A fast, cheap bolt (720 px/s, 480 px). |
| **Blink** | Magic | 3 / 6 / 14 | 25 | 10 | | | Flashes **160 px** along the stick, **through fighters**, **invulnerable** for its SF and AF. Hits nothing. The closest fit to a teleport. |
| **Arcane Rune** | Magic | 18 / 2 / 18 | 30 | 12 | 14 | Medium | A **rune trap** on a spot **120 px ahead** that lasts **2 s** (radius 20) and goes off on the first fighter to step in. Hitstun 34. |
| **Spark** | Magic | 6 / 2 / 12 | 12 | 5 | 4 | Light | The Wizard's first spell: a tiny, very fast bolt (820 px/s, 328 px). |
| **Repulse** | Magic | 10 / 3 / 20 | 30 | 10 | 6 | Medium | A burst **all around** (radius 64) that pushes **80 px** away. Space, not damage. |
| **Mana Surge** | Magic | 18 / 4 / 18 | 20 | 8 | | | **Mana Surge** buff for 6 s: costs **−40%**. Hits nothing. |
| **Arcane Beam** | Magic | 14 / 4 / 22 | 40 | 12 | 4 × 5 | Medium | A short beam (500 px/s, 250 px, radius 12) that hits **up to 4 times** (every 6 frames). |
| **Arcane Lance** | Magic | 22 / 2 / 26 | 55 | 15 | 2 × 22 | Heavy | A heavy lance (520 px/s, 433 px) that **pierces**: it keeps flying after a hit and hits up to 2 times (12 frames apart). Push 36. |

### Preset Supers (1 bar, super poise, invulnerable during SF)
| Super | Type | SF / AF / RF | Damage | What it does |
|---|---|---|---|---|
| **Earthsplitter** | Melee | 16 / 2 / 30 | 3 × 12 | A **quake runs along the ground** (360 px/s, 300 px, radius 24), hitting up to 3 times. |
| **Bone Crusher** | Melee | 10 / 4 / 0 → 6 / 4 / 0 → 8 / 5 / 32 | 10 + 10 + 20 | Three blows, each a follow-up of the last, as one combo; the last sends the target 100 px away. |
| **Mountain Breaker** | Melee | 22 / 6 / 30 | 34 | Leaps **120 px** (through fighters) into a slam **all around** (radius 80), push 60. |
| **Avalanche** | Melee | 14 / 2 / 30 | 3 × 12 | **Rolling rocks** (240 px/s, 280 px, radius 24) that hit up to 3 times (every 8 frames). |
| **Berserker Rush** | Melee | 8 / 30 / 24 | 5 × 7 | A **charge of 200 px** that hits again every 6 frames (reach 30), carrying the target along. |
| **Arcane Barrage** | Magic | 14 / 2 / 4 → 4 / 2 / 4 → 4 / 2 / 26 | 11 + 11 + 13 | Three arcane bolts in a row (540 px/s, 450 px). |
| **Meteor** | Magic | 24 / 8 / 26 | 40 | A meteor comes down on a spot **180 px ahead** (radius 48), push 50. Misses anything close. |
| **Arcane Storm** | Magic | 10 / 24 / 26 | 5 × 7 | A storm **all around** the Wizard (radius 90), hitting every 5 frames. |
| **Prismatic Ray** | Magic | 12 / 2 / 34 | 6 × 7 | A wide **beam** (700 px/s, 467 px, radius 20) that hits up to 6 times (every 4 frames). |
| **Mirror Step** | Magic | 12 / 4 / 24 | 26 | **Blinks 180 px** during its SF, **through fighters**, into a burst **all around** (radius 70), push 50. |
| **Time Slip** | Magic | 10 / 4 / 14 | | **Time Slip** buff for 8 s: attacks and Specials **40% faster** (SF and RF), **+25% movement**. Hits nothing. |

### Preset Ultimates (3 bars, ultimate poise, invulnerable during SF and AF, cancel anything)
| Ultimate | Type | SF / AF / RF | Damage | What it does |
|---|---|---|---|---|
| **Titan's Wrath** | Melee | 12 / 8 / 28 | 30 | A giant slam **all around** (radius 120) that **pulls targets in** (−20) with **hitstun 56** for a follow-up. Then the **Titan** buff, hit or miss: 15 s, **+2 poise** (lights and mediums don't flinch), costs −50%, +15% movement, Stamina refilled. |
| **Cataclysm** | Melee | 16 / 30 / 30 | 5 × 10 | The ground breaks in a **huge area** around the user (radius 140), hitting every 6 frames and **pulling targets in** (−10). |
| **Singularity** | Magic | 16 / 30 / 0, then the burst 2 / 4 / 30 | 5 × 3 + 30 | A void **pulls everything in** (radius 140, every 6 frames), then **explodes** (radius 120, push 120). |
| **Archmage** | Magic | 12 / 6 / 24 | 22 | An arcane burst **all around** (radius 110, push 70), then the **Archmage** buff, hit or miss: 20 s, costs −50%, attacks and Specials 20% faster, Mana refilled. |
| **Starfall** | Magic | 16 / 36 / 30 | 6 × 9 | Stars rain on a **huge area** around the Wizard (radius 150), hitting every 6 frames. |

Requirements of every Skill are in [balance.md](../content/balance.md).

### Druid preset (Strength / Intelligence)
Added 2026-10-15: a wild caster of roots, thorns, blight and beasts. Set 1 (two cudgels) is the **grove warden**: roots and thorns that drag, hold and ward. Set 2 (the spear) is the **wild hunt**: pounces, a blight cloud, bark skin and a stampede of spirit beasts. Every number is **Proposed**. Data: `data/presets/druid.tres`.

| | Druid |
|---|---|
| **Stats** | Str 50, Int 50, Dex 15, End 30 (145 points) |
| **Totals** | Health 664, Mana 345 (+13.8/s), Stamina 231 |
| **Armor** | Barkhide set (stand-in: helm and chest Plate, gloves and pants Arcane): defense 15, Barrier 110 |
| **Weight / capacity** | 39 / 49 |
| **Set 1** | Thornroot Cudgel + Thornroot Cudgel |
| Specials | **Thorn Lash**, **Entangling Roots**, **Briar Ward** |
| Supers, Ultimate | **Bear Form**, **Strangling Briars**; **Wrath of the Wild** |
| **Set 2** | Elderthorn Spear |
| Specials | **Feral Pounce**, **Blightspore**, **Barkskin** |
| Supers, Ultimate | **Spirit Stampede**, **Heartwood Impaler**; **Primal Hunt** |
| **Also learned** | Stomp, Ground Slam, Boulder Toss, Earthquake; Earthsplitter, Avalanche; **Rebirth of the Grove** |

New Skills in bold. The earth Skills it also learned are the Barbarian's (Strength), fitting a Druid who moves stone as well as roots. Poison and shapeshifting are **looks only**: Blightspore is a slow, multi-hit cloud (no poison status), Bear Form a buff (no new move set), both closest fits to today's data. Their damage looks are Nature (green).

| Special | Type | SF / AF / RF | Mana | Stamina | Damage | Poise | What it does | Requires |
|---|---|---|---|---|---|---|---|---|
| **Thorn Lash** | Magic | 12 / 3 / 16 | 25 | 10 | 8 | Light | A thorned vine lashes out (720 px/s, 168 px, radius 12) and **drags the target 30 px in**. Hitstun 22 | Str 5 / Int 5 |
| **Entangling Roots** | Magic | 16 / 4 / 20 | 35 | 12 | 10 | Medium | Roots race along the ground (300 px/s, 220 px, radius 20) and hold the target: **hitstun 36**, so a Thorn Lash links after it | Str 10 / Int 15 |
| **Briar Ward** | Magic | 8 / 13 / 24 | 35 | 16 | 3 × 6 | Medium | A ring of thorns **all around** (radius 80) that hits every 6 frames while the Druid strides 40 px forward, push 10 | Str 20 / Int 25 |
| **Feral Pounce** | Melee | 8 / 5 / 20 | 25 | 15 | 120% | Medium | Pounces **110 px**, stops on contact (reach 28), push 30. Hitstun 28: +4 on hit. 18 with the Elderthorn Spear | Str 15 / Int 10 |
| **Blightspore** | Magic | 16 / 2 / 18 | 30 | 10 | 4 × 5 | Light | A slow **blight cloud** (120 px/s, 300 px, radius 20) that hits up to 4 times, 12 frames apart. Zoning | Str 10 / Int 15 |
| **Barkskin** | Magic | 14 / 4 / 16 | 35 | 10 | | | Bark grows over the skin: **Barkskin** buff for 8 s, **+1 poise**, −10% movement. Hits nothing | Str 25 / Int 20 |

| Super | Type | SF / AF / RF | Damage | What it does | Requires |
|---|---|---|---|---|---|
| **Bear Form** | Magic | 12 / 6 / 22 | 16 | A roaring maul **all around** (radius 64, push 50), then the **Bear Form** buff, hit or miss: 10 s, **+1 poise**, **+3 damage on every hit** (claws), −10% movement. The closest fit to a transformation | Str 25 / Int 20 |
| **Strangling Briars** | Magic | 14 / 2 / 30 | 5 × 7 | A thicket bursts on a spot **130 px ahead** (radius 56) and hits every 6 frames, **pulling the target in** (−6 per hit). Misses anything close | Str 35 / Int 35 |
| **Spirit Stampede** | Magic | 14 / 2 / 30 | 4 × 9 | A herd of spirit beasts charges (420 px/s, 350 px, radius 26), hitting up to 4 times and **carrying the target** (push 30 over 4, hitstop 0) | Str 20 / Int 25 |
| **Heartwood Impaler** | Melee | 10 / 4 / 0 → 4 / 13 / 30 | 100% + 3 × 60% | Lunges **80 px** (stops on contact, reach 60, hitstun 40), then the **Thornburst** follow-up: thorns erupt along the spear (reach 100) 3 times, 6 frames apart. 15 + 27 = 42 with the Elderthorn Spear | Str 15 / Int 10 |

| Ultimate | Type | SF / AF / RF | Damage | What it does | Requires |
|---|---|---|---|---|---|
| **Wrath of the Wild** | Magic | 16 / 36 / 30 | 6 × 9 | The forest erupts in a **huge area** around the Druid (radius 160), hitting every 6 frames and **dragging targets in** (−6). On contact: **Wild Heart**, 15 s, **+1 poise**, costs −50%, Stamina and Mana refilled | Str 50 / Int 50 |
| **Primal Hunt** | Melee | 6 / 18 / 14 | 150% | The Druid hunts like a beast: dashes in up to **200 px**, stops on contact, **pulls in** (−20), **hitstun 52** for a heavy follow-up (23 with the Elderthorn Spear). On contact: **Alpha's Fury**, 20 s, +25% movement, attacks and Specials 20% faster, +2 damage per hit | Str 40 / Int 30 |
| **Rebirth of the Grove** | Magic | 12 / 6 / 26 | 22 | Learned, not equipped. A burst of new growth **all around** (radius 110, push 70) that **heals 40 Health** | Str 20 / Int 25 |
