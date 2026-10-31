# Skills

> **Combat rework (built 2026-10-26):** this document was written for light / medium / heavy attacks, the Gatling and two weapon sets. Normal and Unique attacks, off hands, the poise bar and 2 + 1 + 1 Skills replaced them: where the two differ, [combat-rework.md](combat-rework.md) is right.

**Skills** is the group name for a fighter's **Specials** (X / B / Y, cost Mana and Stamina), **Supers** (1 bar of the Super gauge) and **Ultimates** (3 bars).

Every Skill is designed with the [Skill design guide](skill-design-guide.md): its **star chart** (Damage, Cast time, Range, Area, Hitstun, Duration, Displacement, Utility (CC, buffs and heals), plus Poise for Specials) and the **budget** rules.

The numbers in the Skill lists below are from when each Skill was built. The star chart redo (2026-10-16) retuned almost every Skill's damage, frame data, CC and Mana: the current numbers are in the data (`data/specials/`, `data/supers/`) and each Skill's scores in [skill-charts.md](../content/skill-charts.md).

## Loadout
- Each character equips **3 Specials** (X, B, Y), **2 Supers** (A + X, B + Y) and **1 Ultimate** (RB + LB) **per weapon set**: switching weapon sets (RT + LT) also switches the Skills, so a fighter carries up to 6 Specials, 4 Supers and 2 Ultimates. An empty set 2 slot keeps set 1's Skill in that slot (**Proposed**, built in the prototype).

## Acquisition (roguelike offers)
- At each unlock, the player is **offered 3 random choices and picks 1** (3 is a variable). Offers are drawn from a pool, and each option's chance to appear comes from a **formula based on the character's stats**.

| Unlock | Every | Total by level 30 | Rerolls (whole character life) |
|---|---|---|---|
| **Special** | 3 levels | 10 | 5 |
| **Super** | 5 levels | 6 | 2 |
| **Ultimate** | 10 levels | 3 | 1 |

The cadence stayed the same when the max level went from 60 to 30 (2026-10-16), so the totals halved; still enough to fill both weapon sets (6 Specials, 4 Supers, 2 Ultimates). **Proposed**: keeping the cadence and the rerolls.

### The offer raffle (decided 2026-10-16, reworked 2026-10-18, built on the Characters screen)
The user's formula for which Skills appear in an offer (`scripts/game/skill_offers.gd`). Think of it as a **raffle**:
1. List every Skill of the kind (Special, Super or Ultimate), in the catalog's order, leaving out the ones already learned.
2. Each Skill gets **raffle tickets**: the character's points in the stats it requires, added up, **minus 2 for every point the character is short** of its requirements (`StatRules.offer_missing_point_penalty`). The missing points of a two-stat Skill add up (Str 18 / Int 15 against Str 20 / Int 20 is 2 + 5 = 7 short).
3. A Skill **more than 9 points short** (`StatRules.offer_lookahead_points`: the next 3 levels, spending 3 points a level on its stats) or left with **0 tickets or fewer** can't be drawn.
4. Going down the list, each Skill takes the next tickets: a first Skill of 20 tickets holds 1 to 20, a second of 10 holds 21 to 30, and so on. Draw a number from 1 to the total; the Skill holding it is offered. Draw again without it until the offer has 3 (`StatRules.offer_choices`), so no Skill appears twice.

Examples with Int 21: an Int 10 Skill gets 21 tickets; an Int 30 Skill is 9 short, 21 − 18 = **3 tickets**; an Int 31 Skill is 10 short and can't be drawn. With Int 15, an Int 24 Skill (15 − 18) can't be drawn either, so the look-ahead mostly helps characters already invested in a stat.

**Skills on the cusp** (the user asked, 2026-10-18): a Skill whose requirements aren't met yet can be offered and **learned**; it stays **locked** (not equipped, not pickable on a weapon set: `CharacterSheet.usable` with the character's stats) until the character meets them. Its offer card shows how many points it still needs. Replaces the 2026-10-16 rule that only Skills whose requirements are met are offered.

Skills with **no requirements** (the [Neutral body Skills](#neutral-body-skills-2026-10-16)) are always in the list with **1 ticket** (`StatRules.free_skill_weight`, the user asked, 2026-10-16), so every offer can be filled even with no points in a Skill stat; they stay rare next to Skills that share the character's stats. An offer can still hold fewer than 3 Skills when fewer can be drawn.

**Every character starts with them** (the user asked, 2026-10-25): a character knows all the Skills with no requirements (the 12 Specials, 9 Supers and 6 Ultimates of the Neutral body Skills) from level 1, granted by `CharacterSheet.start_as`; saved characters (local files and the server's vaults) get the ones they lack when they are loaded (`CharacterSheet.grant_free_skills`, after the Skills they had, none twice). They are no longer offered, a pending offer drops them, and the automatic loadout equips Skills with requirements first.

**Descriptions and star charts** (built 2026-10-16): every Skill has a `description` (`ActionData.description`, a sentence or two written from its data), and the Characters screen's offers show it with the Skill's **star chart** ([skill-design-guide.md](skill-design-guide.md)), drawn from `data/skill_charts.json`, which `tools/skill_chart.py` writes along with [skill-charts.md](../content/skill-charts.md).

**Rerolls** (built 2026-10-16): the table's counts, per kind, for the character's whole life (`StatRules.special_rerolls`, `super_rerolls`, `ultimate_rerolls`). A reroll replaces the offer with 3 Skills rolled the same way, leaving out the ones just shown (unless nothing else is left). **Proposed** (built): an offer is saved as soon as it is rolled, and a reroll as soon as it is spent, so leaving the level and coming back shows the same offer and doesn't give rerolls back.

### Skill pools (decided 2026-10-18)
The user asked for each archetype's pool to hold about **4 times the Skills a full run picks**, so every run is different and a Skill rarely repeats: **40 Specials, 24 Supers and 12 Ultimates** per archetype, **counting the 27 Neutral body Skills** (12 / 9 / 6) that every character can draw. On top of its preset's 19 Skills, each archetype got about 18 Specials, 10 Supers and 3 Ultimates of its own (309 in all), picked to fill the weak axes of its star chart. They are all in the Training Room catalog, the pool the level-up offers draw from.
- **Early Skills**: at least **3 Specials per archetype need 10 points or fewer** in its stats, so the level 3 offer has real choices, and 2 or 3 Supers need 20 to 25 (level 5).
- **Leaning to the high end** (the user): the Neutral Skills already cover the first levels, so the archetype Skills lean toward the top of the stat range (about 4 tier I, 4 tier II, 5 tier III and 4 tier IV Specials).
- **Capstones** (the user): every archetype has a **capstone Special, Super and Ultimate at 108 points** in its stats (54 / 54 for a hybrid; 90 and 45 / 45 until every Skill requirement was raised by 20% with the 6 stat points a level, 2026-10-25), for a character who puts 3 to 4 points a level into the archetype. They have "incredible power": budgets above their category's (Specials about 46 to 50 with up to 60 Mana, Supers about 45 to 48, Ultimates about 52 to 56).
- Every pool Skill, with its numbers and star chart, is listed in [skill-pools.md](../content/skill-pools.md). The data comes from `tools/skill_pools/<archetype>.py` through `python3 tools/gen_skill_pools.py` (then `python3 tools/skill_chart.py`); `tests/test_skill_pools.gd` checks the counts, early Skills and capstones, and casts every pool Skill against a dummy.

### Buff tiers (decided 2026-10-18)
The user asked to standardise buffs: every buff is made of up to **7 effects**, each at **tier 1, 2 or 3**. The steps live in `data/buff_tiers.tres` (`BuffTiers`), and `test_every_buff_is_on_a_tier` checks that every buff's numbers are one of them.

| Effect | Tier 1 | Tier 2 | Tier 3 |
|---|---|---|---|
| Poise | +1 | +2 | +3 |
| Cheaper costs (Stamina and Mana) | −20% | −35% | −50% |
| Movement speed | +10% | +20% | +30% |
| Attack speed (SF and RF of attacks and Specials) | +10% | +20% | +30% |
| Bonus damage on hit | +2 | +3 | +4 |
| Stamina refill (once, when it starts) | 33% | 66% | 100% |
| Mana refill (once, when it starts) | 33% | 66% | 100% |

- **Shown as icons**: while a buff lasts, each of its effects shows as an icon next to Health and Mana with 1 to 3 arrows up for its tier (the opponent's on the left of its bars). A drawback (the few buffs that slow you down, at −10% movement) shows red arrows down. The Glossary has the icons and this table.
- **Snapped**: the existing buffs were moved to the nearest tier (ties to the lower one: 115% became 110%), the few above tier 3 came down to it (Enraged's costs × 25% became × 50%, Time Slip's 140% attack speed 130%), and every refill is tier 3 (the whole bar). Buff numbers quoted elsewhere in the docs from before this date are the old ones; the data is the reference.
- A fighter holds one buff at a time; a new one replaces the old one.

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
| **Arcane Orb** | Magic | 18 / 2 / 20 | 30 | 10 | 3 × 13 | Light | A **slow orb** (150 px/s, 375 px) that hits **up to 3 times** (every 10 frames), as one combo. Zoning. |
| **Arcane Nova** | Magic | 4 / 4 / 36 | 35 | 15 | 16 | Medium | A burst **all around** (radius 64), **invulnerable during its SF**, pushes **70 px** away. The mage's reversal; RF 36. |
| **Holy Pillar** | Holy | 16 / 6 / 18 | 30 | 12 | 14 | Medium | A **pillar of light** comes down on a spot **100 px ahead** (radius 22). Misses anything closer. Hitstun 32. |
| **Heal** | Holy | 24 / 4 / 24 | 40 | 10 | | | Restores **20 Health** on its first AF (scales like damage). Hits nothing; slow enough to be interrupted. |
| **Retreating Shot** | Ranged | 10 / 2 / 14 | 20 | 14 | 7 | Light | **Hops back 70 px** during its SF, then fires an arrow (650 px/s, 488 px). |
| **Pinning Shot** | Ranged | 22 / 2 / 18 | 32 | 16 | 14 | Heavy | A heavy arrow (700 px/s, 583 px) with **hitstun 44**: time to follow with a Quick Shot. **Roots** the target (status effect). |

### Neutral body Skills (2026-10-16)
The user asked for Skills that need nothing but the body (punches, kicks, shouts, ki, inspired by martial arts games), so early offers are never empty: **12 Specials, 9 Supers and 6 Ultimates**, all **Neutral** (any weapon or none) with **no stat requirements** (weight 1 in the offer roll). They scale with every stat but Carry Weight at +0.3% per effective point (a third of a weapon's usual +1%, `own_scaling`), so they carry an early character and fall behind focused builds later. Each spreads its star chart over 7 or 8 axes. Data in `data/specials/` and `data/supers/`, all in the Training Room's Character tab; animations add kicking legs, hops and crouches to the rig ([data-reference.md](../content/data-reference.md)). Two new statuses: **Staggered** (30% slower walk, 1 s) and **Staggered** (25% slower walk, 15% slower attacks, 1.5 s).

Chart columns: Dmg, Cast, Rng, Area, Hit (hitstun), CC, Disp (displacement), Util, Poise (Specials only), then the budget.

#### Body Specials

| Skill | What it does | SF / AF / RF | Damage | Cost | Dmg | Cast | Rng | Area | Hit | CC | Disp | Util | Poise | Budget |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Tiger Knuckle | Steps in with a straight punch that knocks the target back and leaves them staggered. | 8 / 3 / 18 | 15 | Mana 30, Stamina 12 | 3 | 7 | 1 | 2 | 4 | 2 | 5 | 0 | 3 | 27 |
| Force Palm | Thrusts an open palm that sends a short wave of force, shoving the target far back and dazing them. | 12 / 2 / 18 | 12 | Mana 35, Stamina 12 | 3 | 6 | 3 | 3 | 4 | 4 | 7 | 0 | 3 | 33 |
| Hurricane Kick | Spins forward through enemies with whirling kicks, hitting everyone close around you three times. | 10 / 18 / 18 | 6×3 | Mana 30, Stamina 15 | 4 | 7 | 2 | 5 | 2 | 2 | 2 | 2 | 3 | 29 |
| Flying Knee | Leaps forward knee first, stopping on the first enemy it meets with a crushing, heavy blow that leaves them staggered. | 7 / 6 / 22 | 14 | Mana 35, Stamina 14 | 3 | 6 | 2 | 2 | 6 | 2 | 3 | 0 | 6 | 30 |
| Leg Sweep | Slides in low and sweeps a leg all around you, tripping everyone it hits so they can't walk for a moment. | 9 / 4 / 20 | 10 | Mana 30, Stamina 13 | 2 | 6 | 1 | 6 | 5 | 4 | 2 | 0 | 3 | 29 |
| Battle Cry | Lets out a mighty shout that blasts nearby enemies back and dazes them, and steels you with extra poise for a few seconds. | 14 / 3 / 16 | 4 | Mana 30, Stamina 12 | 1 | 6 | 0 | 7 | 2 | 4 | 6 | 3 | 0 | 29 |
| Headbutt | Slams your forehead into an enemy right in front of you: a heavy blow that leaves them reeling. | 6 / 2 / 24 | 18 | Mana 35, Stamina 12 | 4 | 6 | 1 | 2 | 7 | 4 | 3 | 0 | 6 | 33 |
| Ki Wave | Gathers your inner energy in both hands and pushes it out as a slow ball of ki that flies a long way and leaves whoever it hits staggered. | 15 / 2 / 17 | 11 | Mana 30, Stamina 10 | 2 | 6 | 6 | 2 | 3 | 2 | 3 | 0 | 0 | 24 |
| Axe Kick | Raises a leg high and brings the heel crashing down, a slow, heavy kick that staggers whoever it hits. | 16 / 3 / 20 | 22 | Mana 35, Stamina 15 | 5 | 5 | 1 | 3 | 6 | 7 | 1 | 0 | 6 | 34 |
| Somersault Kick | Flips backward with a rising kick, untouchable as it starts: a reversal that knocks attackers away, staggered. | 4 / 8 / 30 | 13 | Mana 30, Stamina 14 | 3 | 5 | 0 | 3 | 5 | 2 | 5 | 1 | 3 | 27 |
| Thunder Clap | Claps your hands with a boom that bursts a step ahead of you, dazing and pushing back everyone caught in it. | 12 / 2 / 18 | 10 | Mana 35, Stamina 12 | 2 | 6 | 1 | 6 | 4 | 4 | 5 | 0 | 3 | 31 |
| Second Wind | Takes a deep breath to heal yourself, letting out a burst of ki that pushes close enemies away. | 18 / 3 / 14 | 4 | Mana 30, Stamina 10 | 1 | 6 | 0 | 6 | 2 | 2 | 4 | 6 | 0 | 27 |

#### Body Supers (1 bar, super poise, invulnerable during SF)

| Skill | What it does | SF / AF / RF | Damage | Cost | Dmg | Cast | Rng | Area | Hit | CC | Disp | Util | Budget |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Hundred Hand Slap | A blur of open-hand slaps that hits many times, ending in a palm strike that sends the target flying and staggered. Invulnerable at the start. | 8 / 24 / 0 + 3 / 4 / 28 | 4×6 + 14 | 1 bar | 7 | 5 | 1 | 4 | 6 | 4 | 8 | 1 | 36 |
| Lion's Roar | Roars a huge wave of sound that rolls forward, hitting three times, pushing enemies back and staggering them. Invulnerable at the start. | 14 / 4 / 30 | 11×3 | 1 bar | 6 | 3 | 6 | 6 | 4 | 7 | 4 | 2 | 38 |
| Spinning Bird Kick | Flips upside down and spins forward through enemies with whirling kicks, hitting everyone around you five times. Invulnerable at the start. | 10 / 30 / 24 | 6×5 | 1 bar | 6 | 5 | 5 | 5 | 3 | 2 | 2 | 4 | 32 |
| Spirit Cannon | Pours your ki into a huge beam that blasts far ahead, hitting five times and carrying the target with it, staggered. Invulnerable at the start. | 18 / 3 / 24 | 7×5 | 1 bar | 7 | 3 | 8 | 4 | 3 | 2 | 1 | 3 | 31 |
| Giant Swing | Rushes in and grabs the first enemy it reaches, then swings them around, hitting everyone close and hurling them away staggered. Invulnerable at the start. | 6 / 14 / 0 + 2 / 24 / 26 | 8 + 8×3 | 1 bar | 6 | 6 | 3 | 6 | 9 | 4 | 9 | 1 | 44 |
| Lightning Legs | Kicks so fast the legs blur, hitting everything in front of you ten times, then a last kick knocks the target away, staggered. Invulnerable at the start. | 9 / 30 / 0 + 3 / 4 / 26 | 3×10 + 10 | 1 bar | 7 | 5 | 1 | 5 | 5 | 2 | 8 | 1 | 34 |
| Iron Body | Tenses every muscle with a shout that blasts enemies around you back, then fights on with much more poise and faster attacks for a while. Invulnerable at the start. | 12 / 4 / 20 | 12 | 1 bar | 3 | 6 | 0 | 7 | 5 | 2 | 7 | 8 | 38 |
| Pressure Points | Steps in with quick jabs to the target's pressure points, ending in a strike that binds them in place. Invulnerable at the start. | 6 / 12 / 0 + 4 / 3 / 30 | 6×3 + 16 | 1 bar | 7 | 5 | 1 | 3 | 7 | 7 | 2 | 1 | 33 |
| Meteor Drop Kick | Leaps a long way feet first and crashes into the first enemy it reaches, sending them flying and staggered. Invulnerable at the start. | 12 / 10 / 28 | 36 | 1 bar | 7 | 4 | 6 | 3 | 6 | 7 | 9 | 2 | 44 |

#### Body Ultimates (3 bars, ultimate poise, invulnerable during SF and AF, cancel anything)

| Skill | What it does | SF / AF / RF | Damage | Cost | Dmg | Cast | Rng | Area | Hit | CC | Disp | Util | Budget |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Raging Demon | Glides forward and seizes the first enemy it reaches, unleashing a storm of blows that ends in a staggering final strike. | 8 / 20 / 0 + 2 / 30 / 0 + 4 / 3 / 20 | 10 + 2×10 + 20 | 3 bars | 8 | 7 | 5 | 6 | 10 | 7 | 6 | 4 | 53 |
| Inner Awakening | Releases your inner energy in a burst that blasts enemies around you away, staggered; if it touches one, you awaken: refilled Stamina and Mana, faster attacks and movement, more poise and cheaper costs for a long while. | 12 / 6 / 20 | 14 | 3 bars | 3 | 6 | 0 | 8 | 7 | 4 | 8 | 10 | 46 |
| One-Inch Finale | A point-blank punch with the whole body behind it, launching the target across the arena, staggered, with a huge hitstun. | 10 / 3 / 24 | 40 | 3 bars | 7 | 5 | 0 | 3 | 10 | 4 | 10 | 2 | 41 |
| Cyclone Ascension | Rises in a whirlwind of spinning kicks that hits everything around you six times, ending in a kick that sends the target flying. | 8 / 30 / 0 + 3 / 4 / 24 | 5×6 + 16 | 3 bars | 8 | 6 | 1 | 6 | 7 | 2 | 10 | 5 | 45 |
| Heaven-Splitting Roar | A roar that shakes the whole arena, blasting away and staggering every enemy in a huge area around you. | 20 / 8 / 30 | 18 | 3 bars | 4 | 1 | 0 | 10 | 7 | 7 | 10 | 4 | 43 |
| Phoenix Dive | Leaps high and far, crashing down in a burst of ki that hits everything around the landing and binds enemies in place. | 10 / 20 / 0 + 2 / 4 / 24 | 10 + 30 | 3 bars | 7 | 5 | 6 | 8 | 8 | 7 | 7 | 5 | 53 |

## Super Gauge, Supers and Ultimates
- The gauge has **3 bars**, like Street Fighter's super meter. With the soft class system, **Spirit** raises the capacity gradually, so a fighter can hold more than 3 bars, partial bars included (e.g. 3.5; see [stats.md](soft-classes/stats.md#spirit-the-cleric)). Filled by attack and Special damage, **dealt and taken** (decided 2026-10-14: taking damage fills it too, less than dealing it). Counted per point of damage: **0.3 gauge points per point dealt and 0.15 per point taken** (100 points per bar; dealing fills twice as fast as taking). Decided 2026-10-18 (the user's target): the average duel round of the level 30 presets without Supers and Ultimates, about 775 damage dealt and 775 taken per fighter, builds 3 to 4 bars at 0 Spirit (775 × 0.3 + 775 × 0.15 ≈ 349 points, 3.5 bars). Replaces the 2026-10-14 rule of 80% of Health each way for 3 bars. **Level factor** (decided 2026-10-18): low levels deal and take less damage, so a fighter's gauge gain is multiplied by ×1.75 at level 1, sliding down evenly to ×1.0 at level 30 (`StatRules.super_gain_percent_at_first_level`). An average round builds about 1.4 bars at level 1 (0.8 without it), 3.1 at level 15 (2.3) and 3.5 at level 30, so leveling still feels like growing. All variables (`SimConfig`). Supers and Ultimates fill nobody's gauge. It starts empty.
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
The Training Room's **Presets** tab (and Versus) offers **ten ready-made characters, one per archetype** (2026-10-15; the Barbarian and Wizard came first); the Training Room starts as the **Barbarian**. Rebuilt on 2026-10-14 on the new stats: each is a **level 30** fighter with **180 stat points** (145 until 2026-10-25, when levels went to 6 points: every preset's stats were raised by 20% and its archetype's 6 starting points added; the per-preset stat lines below may still show the old numbers), its archetype's armor set and the Skills it would have learned on the way: **10 Specials, 6 Supers and 3 Ultimates** (one Special every 3 levels, a Super every 5, an Ultimate every 10). It equips 3 Specials, 2 Supers and 1 Ultimate per weapon set; the Presets tab lists the rest under "Also learned". The stat spreads, armor and new Skills are **Proposed** first passes. Data: `data/presets/`.

### All ten presets
**Default weapon set (decided 2026-10-22)**: every pure archetype starts dual wielding (set 1), with its defensive weapon (a shield, a Seal, or a weapon with an improved or magic parry) in the left hand, the off hand that gives the defense; its two-handed weapon is set 2. Every hybrid starts with its archetype's two-handed weapon (set 1) and carries two of its one-handed weapon in set 2. Main hand first in the table. Skills are listed as Specials; Supers; Ultimate. Armor for the Ranger, Cleric and Monk is untyped, and the other new sets use Plate or Arcane as stand-ins, until their own armor types (Duelist, Vestments, Brigandine, ...) are built. Each new archetype's weapons, Skills and armor are detailed in its own section below.

| Preset | Stats | Armor (chest) | Set 1 | Set 1 Skills | Set 2 | Set 2 Skills |
|---|---|---|---|---|---|---|
| **Barbarian** | Str 60, Prec 15, Dex 20, End 30, CW 20 | Fur Mantle | War Hammer + Round Shield | Boulder Toss, Shoulder Charge, Earthquake; Earthsplitter, Whirlwind; Rage Grab | Greatmaul | Skull Splitter, Leap Slam, War Cry; Bone Crusher, Mountain Breaker; Cataclysm |
| **Wizard** | Int 65, Prec 20, Dex 30, End 30 | Arcane Robe | Wand + Catalyst | Magic Missile, Blink, Arcane Nova; Prismatic Ray, Mirror Step; Singularity | Staff | Arcane Lance, Arcane Rune, Repulse; Meteor, Arcane Storm; Archmage |
| **Ranger** | Prec 65, Dex 40, End 30, CW 10 | Duelist's Doublet | Wasp Hand Crossbow + Kestrel Throwing Knives | Snap Shot, Skirmish Throw, Counter Shot; Thousand Knives, Bolt Storm; Hunt's End | Galewing Recurve | Pinning Shot, Arrow Rain, Retreating Shot; Arrow Storm, Gale Arrow; Arrow Eclipse |
| **Cleric** | Spirit 80, Dex 20, End 45 | Chasuble of the Dawn | Penitent's Lash + Sunward Seal | Chains of Penance, Holy Pillar, Benediction; Flagellant's Fury, Ray of Absolution; Heaven's Verdict | Sceptre of the Last Rite | Lumen Shard, Sacred Rebuke, Miracle of Mending; Sanctuary, Triune Pillars; Divine Intervention |
| **Gladiator** | Str 55, Prec 45, Dex 25, End 15, CW 5 | Gladiator's Half-Plate | Colosseum Halberd | Reaping Hook, Crimson Gash, Crowd's Roar; Impaler, Earthsplitter; Pollice Verso | Bloodsand Axe + Bloodsand Axe | Hurled Hatchet, Cyclone Slash, Lunge; Whirlwind, Axe Storm; Execution |
| **Crusader** | Str 50, Spirit 50, End 25, CW 20 | Templar Tabard | Dawnbreaker | Falling Star, Hallowed Embers, Heal; Cleansing Fire, Divine Verdict; Pyre | Censer Flail + Censer Flail | Burning Charge, Censer Storm, Holy Pillar; Zealot's Fury, Earthsplitter; Crusade |
| **Druid** | Str 50, Int 50, Dex 15, End 30 | Barkhide Hauberk | Elderthorn Spear | Feral Pounce, Boulder Toss, Briar Ward; Bear Form, Heartwood Impaler; Primal Hunt | Thornroot Cudgel + Thornroot Cudgel | Entangling Roots, Blightspore, Earthquake; Spirit Stampede, Strangling Briars; Wrath of the Wild |
| **Assassin** | Int 55, Prec 45, Dex 30, End 15 | Shadowweave Coat | Gloamfrost Spellblade | Frost Crescent, Wraith Thrust, Hoarfrost Sigil; Winter Moon, Mirror Step; Nightfall Execution | Rimeblood Kris + Rimeblood Kris | Rime Knife, Shadow Step, Shatter; Frost Flurry, Hail of Knives; Absolute Zero |
| **Scholar** | Int 60, Spirit 60, End 25 | Runescribe Robe | Codex of Ages | Creeping Sigil, Circle of Warding, Holy Pillar; Sigil of Judgment, Scripture; Time Warp | Litany Scroll + Litany Scroll | Glyph Bolt, Sacred Rune, Inscribed Ward; Thousand Verses, Binding Litany; The Forbidden Chapter |
| **Monk** | Prec 55, Spirit 50, Dex 25, End 15 | Pilgrim's Wraps | Windreaper | Reaping Gale, Whirling Reap, Zephyr Step; Mantra of the Thunder King, Gale of the Ninth Heaven; Eye of the Storm | Dawnfist Wraps + Dawnfist Wraps | Lightning Dash, Ascending Dragon, Thunderclap Palm; Hundred Hands of Heaven, Sunfall Palm; Thunder God |

**Loadout picks (2026-10-16, the user asked for more rounded and varied presets)**: each weapon set equips a kit that covers the star chart's axes on its own: a Special that reaches far (a throw, a shot or a missile), one that hits an area, at least one with crowd control, and a way to move or defend (a dash, a buff, a counter or a heal). The two sets share no Skill and have different Ultimates, so swapping weapons swaps the playstyle (e.g. the Barbarian's hammer and shield throw boulders, charge and quake; the Greatmaul cleaves, leaps and roars). Skills a preset learns but doesn't equip stay learned, ready in the Characters screen. The archetype sections below describe each Skill as first built, with the loadout it shipped in (before 2026-10-22 the hybrids' dual-wield set was set 1 and the Ranger held the knives in the main hand).

### Barbarian and Wizard

| | Barbarian | Wizard |
|---|---|---|
| **Stats** | Str 60, Prec 15, Dex 20, End 30, Carry Weight 20 | Int 65, Prec 20, Dex 30, End 30 |
| **Totals** | Health 158, Mana 129, Stamina 163 | Health 158, Mana 196, Stamina 163 |
| **Armor** | Warlord set (Plate): defense 30 | Arcane set: Barrier 225 |
| **Weight / capacity** | 65 / 73 | 19 / 49 |
| **Set 1** | War Hammer + Round Shield | Wand + Catalyst |
| Specials | Ground Slam, Shoulder Charge, War Cry | Magic Missile, Blink, Arcane Orb |
| Supers, Ultimate | Earthsplitter, Avalanche; Rage Grab | Arcane Barrage, **Prismatic Ray**; Singularity |
| **Set 2** | Greatmaul | Staff |
| Specials | Skull Splitter, **Leap Slam**, Earthquake | **Arcane Lance**, Arcane Nova, Arcane Rune |
| Supers, Ultimate | Bone Crusher, Mountain Breaker; Titan's Wrath | Meteor, Arcane Storm; Archmage |
| **Also learned** | **Stomp**, Cyclone Slash, **Boulder Toss**, **Iron Skin**; Whirlwind, **Berserker Rush**; **Cataclysm** | **Spark**, **Repulse**, **Mana Surge**, **Arcane Beam**; **Mirror Step**, **Time Slip**; **Starfall** |

New Skills from this rebuild are in bold. The Wizard no longer has Fireball and Super Fireball: they're Crusader Skills (Strength / Spirit). The Barbarian's War Hammer and Greatmaul, the Wizard's Wand, Catalyst and Staff are in [equipment-and-loot.md](equipment-and-loot.md); the armor sets too.

### Preset Specials
| Special | Type | SF / AF / RF | Mana | Stamina | Damage | Poise | What it does |
|---|---|---|---|---|---|---|---|
| **Shoulder Charge** | Melee | 10 / 6 / 20 | 25 | 15 | 14 | Medium | Charges **120 px**, stops on contact, push 60. Hitstun 28. (No hyperarmor yet: that would be a new mechanic.) |
| **War Cry** | Melee | 20 / 4 / 20 | 35 | 10 | | | A roar: **War Cry** buff for 8 s, **+1 poise** (lights no longer make the user flinch) and +10% movement. Hits nothing. |
| **Skull Splitter** | Melee | 20 / 4 / 26 | 30 | 20 | 31 (170%) | Heavy | Leaps **110 px** into an overhead smash (reach 50), push 40, and leaves the target **Bleeding**. |
| **Earthquake** | Melee | 16 / 6 / 30 | 40 | 18 | 18 | Medium | The ground shakes **all around** (radius 96), **hitstun 40**, push 20. |
| **Stomp** | Neutral | 8 / 3 / 16 | 20 | 12 | 10 | Medium | A quick stomp **all around** (radius 44), push 30. Scales with Strength on its own (Str 100), so it works with any weapon. |
| **Boulder Toss** | Neutral | 20 / 2 / 22 | 30 | 20 | 20 | Heavy | Throws a boulder (300 px/s, 300 px, radius 14), push 40. Own Strength scaling (Str 100); a projectile, so no flat melee bonus. |
| **Leap Slam** | Melee | 16 / 5 / 26 | 35 | 25 | 25 | Heavy | Leaps **140 px** into a slam **all around** where it lands (radius 56), push 40. |
| **Iron Skin** | Neutral | 16 / 4 / 18 | 40 | 10 | | | Hardens the skin: **Iron Skin** buff for 6 s, **+2 poise** (lights and mediums don't flinch). Hits nothing. |
| **Magic Missile** | Magic | 8 / 2 / 14 | 20 | 8 | 14 | Light | A fast, cheap bolt (720 px/s, 480 px). |
| **Blink** | Magic | 3 / 6 / 14 | 25 | 10 | | | Flashes **160 px** along the stick, **through fighters**, **invulnerable** for its SF and AF. Hits nothing. The closest fit to a teleport. |
| **Arcane Rune** | Magic | 18 / 2 / 18 | 30 | 12 | 14 | Medium | A **rune trap** on a spot **120 px ahead** that lasts **2 s** (radius 20) and goes off on the first fighter to step in and **Roots** them. Hitstun 34. |
| **Spark** | Magic | 6 / 2 / 12 | 12 | 5 | 4 | Light | The Wizard's first spell: a tiny, very fast bolt (820 px/s, 328 px). |
| **Repulse** | Magic | 10 / 3 / 20 | 30 | 10 | 6 | Medium | A burst **all around** (radius 64) that pushes **80 px** away. Space, not damage. |
| **Mana Surge** | Magic | 18 / 4 / 18 | 20 | 8 | | | **Mana Surge** buff for 6 s: costs **−40%**. Hits nothing. |
| **Arcane Beam** | Magic | 14 / 4 / 22 | 40 | 12 | 4 × 5 | Medium | A short beam (500 px/s, 250 px, radius 12) that hits **up to 4 times** (every 6 frames). |
| **Arcane Lance** | Magic | 22 / 2 / 26 | 55 | 15 | 2 × 22 | Heavy | A heavy lance (520 px/s, 433 px) that **pierces**: it keeps flying after a hit and hits up to 2 times (12 frames apart). Push 36. |

### Preset Supers (1 bar, super poise, invulnerable during SF)
| Super | Type | SF / AF / RF | Damage | What it does |
|---|---|---|---|---|
| **Earthsplitter** | Melee | 16 / 2 / 30 | 3 × 12 | A **quake runs along the ground** (360 px/s, 300 px, radius 24), hitting up to 3 times. |
| **Bone Crusher** | Melee | 10 / 4 / 0 → 6 / 4 / 0 → 8 / 5 / 32 | 14 + 10 + 20 | Three blows, each a follow-up of the last, as one combo; the last sends the target 100 px away. |
| **Mountain Breaker** | Melee | 22 / 6 / 30 | 45 | Leaps **120 px** (through fighters) into a slam **all around** (radius 80), push 60. |
| **Avalanche** | Melee | 14 / 2 / 30 | 3 × 12 | **Rolling rocks** (240 px/s, 280 px, radius 24) that hit up to 3 times (every 8 frames). |
| **Berserker Rush** | Melee | 8 / 30 / 24 | 5 × 6 | A **charge of 200 px** that hits again every 6 frames (reach 30), carrying the target along. |
| **Arcane Barrage** | Magic | 14 / 2 / 4 → 4 / 2 / 4 → 4 / 2 / 26 | 15 + 11 + 13 | Three arcane bolts in a row (540 px/s, 450 px). |
| **Meteor** | Magic | 24 / 8 / 26 | 40 | A meteor comes down on a spot **180 px ahead** (radius 48), push 50. Misses anything close. |
| **Arcane Storm** | Magic | 10 / 24 / 26 | 5 × 7 | A storm **all around** the Wizard (radius 90), hitting every 5 frames. |
| **Prismatic Ray** | Magic | 12 / 2 / 34 | 6 × 11 | A wide **beam** (700 px/s, 467 px, radius 20) that hits up to 6 times (every 4 frames). |
| **Mirror Step** | Magic | 12 / 4 / 24 | 26 | **Blinks 180 px** during its SF, **through fighters**, into a burst **all around** (radius 70), push 50. |
| **Time Slip** | Magic | 10 / 4 / 14 | | **Time Slip** buff for 8 s: attacks and Specials **40% faster** (SF and RF), **+25% movement**. Hits nothing. |

### Preset Ultimates (3 bars, ultimate poise, invulnerable during SF and AF, cancel anything)
| Ultimate | Type | SF / AF / RF | Damage | What it does |
|---|---|---|---|---|
| **Titan's Wrath** | Melee | 12 / 8 / 28 | 30 | A giant slam **all around** (radius 120) that **pulls targets in** (−20) with **hitstun 56** for a follow-up. Then the **Titan** buff, hit or miss: 15 s, **+2 poise** (lights and mediums don't flinch), costs −50%, +15% movement, Stamina refilled. |
| **Cataclysm** | Melee | 16 / 30 / 30 | 5 × 10 | The ground breaks in a **huge area** around the user (radius 140), hitting every 6 frames and **pulling targets in** (−10). |
| **Singularity** | Magic | 16 / 30 / 0, then the burst 2 / 4 / 30 | 5 × 3 + 30 | A void **pulls everything in** (radius 140, every 6 frames), then **explodes** (radius 120, push 120), **Rooting** whoever it hits. |
| **Archmage** | Magic | 12 / 6 / 24 | 22 | An arcane burst **all around** (radius 110, push 70), then the **Archmage** buff, hit or miss: 20 s, costs −50%, attacks and Specials 20% faster, Mana refilled. |
| **Starfall** | Magic | 16 / 36 / 30 | 6 × 9 | Stars rain on a **huge area** around the Wizard (radius 150), hitting every 6 frames. |

### The Monk preset
A martial artist charged with lightning, throwing waves of light with the fists and waves of wind with the scythe (added 2026-10-15; stats, armor and new Skills **Proposed**). Data: `data/presets/monk_windreaper.tres`. Every Skill is **Ranged, Holy or Neutral**, the types its weapons (Ranged and Holy) can use. Dragon Punch and Barrage stay the Fists' Melee moves; the Monk has its own Ranged versions (Ascending Dragon, Hundred Hands of Heaven).

| | Monk |
|---|---|
| **Stats** | Prec 55, Spirit 50, Dex 25, End 15 |
| **Totals** | Health 838, Mana 129, Stamina 183, Super gauge 5.2 bars (Spirit) |
| **Armor** | Pilgrim set (Pilgrim Wraps): 12% Delayed damage, +30 Health, +2 Health a second |
| **Weight / capacity** | 20 / 49 |
| **Set 1** | Dawnfist Wraps + Dawnfist Wraps (Spirit Fists) |
| Specials | Lightning Dash, **Ascending Dragon**, **Thunderclap Palm** |
| Supers, Ultimate | **Hundred Hands of Heaven**, **Sunfall Palm**; Thunder God |
| **Set 2** | Windreaper (Scythe) |
| Specials | **Reaping Gale**, **Whirling Reap**, **Zephyr Step** |
| Supers, Ultimate | **Reaper's Tempest**, **Gale of the Ninth Heaven**; **Eye of the Storm** |
| **Also learned** | Heal, Holy Pillar, Retreating Shot, Pinning Shot; **Skyward Dragon**, **Mantra of the Thunder King**; **Nirvana Rush** |

New Skills in bold. Attack Skills (Ranged) deal a percent of the held weapon's damage: the numbers below are with the Dawnfist Wraps (13) or the Windreaper (15) at 0 stats.

| Skill | Kind, type | SF / AF / RF | Cost | Damage | What it does | Requires |
|---|---|---|---|---|---|---|
| **Ascending Dragon** | Special, Ranged | 3 / 8 / 40 | 35 Mana, 18 Stamina | 300% (39) | The Monk's dragon punch: a rising lightning uppercut, **invulnerable during SF**, push 90, heavy poise. RF 40: punishable even on hit | Prec 15 / Spirit 10 |
| **Thunderclap Palm** | Special, Holy | 8 / 4 / 24 | 30 Mana, 14 Stamina | 35 | A palm that bursts with lightning **all around** (radius 56), push 70. Gets them off you | Prec 10 / Spirit 15 |
| **Reaping Gale** | Special, Ranged | 16 / 2 / 18 | 25 Mana, 14 Stamina | 120% (18) | A scythe swing that sends a **crescent of wind** (480 px/s, 50 frames: 436 px, radius 14), push 20 | Prec 5 / Spirit 5 |
| **Whirling Reap** | Special, Ranged | 12 / 12 / 22 | 30 Mana, 18 Stamina | 2 × 75% (2 × 11) | A spinning reap **all around** (radius 70), hitting twice (6 frames apart), heavy poise | Prec 15 / Spirit 10 |
| **Zephyr Step** | Special, Neutral | 3 / 8 / 16 | 20 Mana, 10 Stamina | | Slips **110 px back** on the wind, **invulnerable** for its SF and AF. Hits nothing | Prec 15 / Spirit 10 |
| **Hundred Hands of Heaven** | Super, Ranged | 8 / 24 / 0 → 3 / 4 / 28 | 1 bar | 6 × 50% + 150% (6 × 7 + 20 = 62) | Steps in 20 px into a flurry of palms (every 4 frames), then **Heaven's Palm** sends the target 110 px away. Combos after the Palm of Dawn | Prec 15 / Spirit 10 |
| **Sunfall Palm** | Super, Holy | 16 / 2 / 30 | 1 bar | 5 × 12 | A **beam of sunlight** from both palms (600 px/s, 45 frames, radius 22), 5 hits every 4 frames, carrying the target | Prec 20 / Spirit 25 |
| **Reaper's Tempest** | Super, Ranged | 8 / 20 / 24 | 1 bar | 5 × 55% (5 × 8) | A spinning scythe rush **120 px through the target**, hitting every 4 frames and carrying it along. Combos after the Leaping Reap | Prec 25 / Spirit 20 |
| **Gale of the Ninth Heaven** | Super, Holy | 18 / 2 / 30 | 1 bar | 6 × 9 | A slow **tornado** (210 px/s, 90 frames: 355 px, radius 30) that hits 6 times (every 8 frames) and **carries the target** (push 28 per hit) | Prec 15 / Spirit 30 |
| **Skyward Dragon** | Super, Ranged | 6 / 10 / 32 | 1 bar | 2 × 120% (2 × 16) | A two-hit rising uppercut (5 frames apart) that steps in 16 px | Prec 15 / Spirit 10 |
| **Mantra of the Thunder King** | Super, Holy | 20 / 6 / 28 | 1 bar | 36 | Calls lightning down on a spot **140 px ahead** (radius 44), hitstun 40, push 40. Misses anything close | Prec 20 / Spirit 25 |
| **Eye of the Storm** | Ultimate, Holy | 14 / 30 / 0 → 2 / 4 / 30 | 3 bars | 5 × 4 + 30 | A storm whirls around the Monk and **pulls everything in** (radius 140, −12 every 6 frames), then **Harvest of Heaven** reaps all around (radius 120, push 120) | Prec 35 / Spirit 35 |
| **Nirvana Rush** | Ultimate, Ranged | 6 / 20 / 30 | 3 bars | 5 × 55% (5 × 7) | **Dashes up to 180 px**, stops on contact, into a flurry every 4 frames; on contact, **Nirvana** for 10 s: **+1 poise**, costs −25% | Prec 25 / Spirit 20 |


### Ranger preset (Proposed, 2026-10-15)
The third preset: a hunter who is **never where the hit lands** (the Fencer until 2026-10-21, when its attacks had all become Ranged: renamed the Ranger, the rapier became throwing knives and every Skill was re-themed as a throw or a shot). Light armor, throwing knives and a hand crossbow for close quarters, a recurve for the hunt; cheap, fast, repeatable Skills, reversals and rolls and dashes past the prey with shots fired point-blank. Every Skill is **Ranged** (it needs the Throwing Knives, Crossbow or Bow in hand) or **Neutral**. Everything here is **Proposed**.

| | Ranger |
|---|---|
| **Stats** | Prec 65, Dex 40, End 30, Carry Weight 10 |
| **Totals** | Health, Mana and Stamina like the Barbarian (same Endurance) |
| **Armor** | Duelist set (Duelist): 24% Delayed damage |
| **Weight / capacity** | 18 / 61 |
| **Set 1** | Kestrel Throwing Knives + Wasp Hand Crossbow (close quarters) |
| Specials | **Skirmish Throw**, **Counter Shot**, **Vaulting Shot** |
| Supers, Ultimate | **Thousand Knives**, **Bolt Storm**; **Hunt's End** |
| **Set 2** | Galewing Recurve (the hunt) |
| Specials | Retreating Shot, **Heartseeker**, **Arrow Rain** |
| Supers, Ultimate | **Arrow Storm**, **Gale Arrow**; **Deadeye** |
| **Also learned** | **Snap Shot**, Pinning Shot, **Disengage**, **Eagle Eye**; **Twin Fangs**, **Strafing Run**; **Arrow Eclipse** |

Damage below is at 0 stats with the Ranger's weapons (15 for set 1, 18 for the bow); Ranged Skills deal a percent of the weapon in hand, and set 1's two Ranged weapons combine for its Skills.

| Special | Type | SF / AF / RF | Mana | Stamina | Damage | Poise | What it does |
|---|---|---|---|---|---|---|---|
| **Skirmish Throw** | Ranged | 7 / 3 / 16 | 15 | 10 | 60% (9) | Medium | Darts in **100 px** (stops on contact) and flicks a knife (700 px/s, 140 px) on the way. Hitstun 26 = +8 on hit, **links a Flick Knife**. Cheap and repeatable |
| **Counter Shot** | Ranged | 4 / 3 / 30 | 25 | 14 | 100% (15) | Heavy | The counter: **invulnerable during its SF** (5 frames), a crossbow bolt fired point-blank (melee reach 46, the bolt flies 60 px more), push 60. RF 30: punished if it whiffs. The closest fit to a counter stance (a stance that waits for a hit would be a new mechanic) |
| **Vaulting Shot** | Ranged | 6 / 10 / 18 | 30 | 14 | 75% (11) | Medium | Rolls low **through** the target (120 px, invulnerable frames 4 to 11) and shoots into it on the way; ends behind it, hitstun 32 (+7) |
| **Snap Shot** | Ranged | 6 / 2 / 12 | 12 | 8 | 70% (11) | Light | A quick bolt (900 px/s, 450 px). The cheapest shot |
| **Disengage** | Neutral | 2 / 8 / 10 | 15 | 8 | | | Leaps **90 px back**, **invulnerable** for its SF and AF, then the **Disengage** buff (faster attacks and movement). Hits nothing |
| **Eagle Eye** | Neutral | 14 / 4 / 14 | 35 | 10 | | | **Eagle Eye** buff for 8 s: attacks and Specials **20% faster** (SF and RF), **+15% movement**. Hits nothing |
| **Heartseeker** | Ranged | 20 / 2 / 24 | 40 | 15 | 2 × 60% (2 × 11) | Heavy | A piercing arrow (780 px/s, 585 px): hits **twice**, 4 frames apart. Push 30 |
| **Arrow Rain** | Ranged | 18 / 2 / 20 | 30 | 12 | 3 × 30% (3 × 5) | Medium | Arrows fall on a spot **150 px ahead** (radius 34), 3 hits every 8 frames. Misses anything close |

| Super | Type | SF / AF / RF | Damage | What it does |
|---|---|---|---|---|
| **Thousand Knives** | Ranged | 8 / 24 / 0 → 3 / 4 / 30 | 6 × 20% + 100% (6 × 3 + 15) | Steps in 30 px and throws a knife point-blank every 4 frames, then a heavy last throw that sends the target **100 px** away |
| **Strafing Run** | Ranged | 8 / 18 / 24 | up to 3 × 70% (3 × 11) | Sprints **140 px through** the target, flinging a knife every 6 frames, and ends behind it |
| **Bolt Storm** | Ranged | 14 / 2 / 30 | 6 × 40% (6 × 6) | A **stream of bolts** (800 px/s, 533 px, radius 14) that hits up to 6 times (every 3 frames), push 40 |
| **Twin Fangs** | Ranged | 10 / 2 / 4 → 4 / 2 / 26 | 2 × 120% (2 × 18) | Two arrows in a row (800 px/s, 533 px); the second pushes 40 |
| **Arrow Storm** | Ranged | 16 / 2 / 28 | 5 × 30% (5 × 5) | A volley comes down on a spot **170 px ahead** (radius 56), hitting every 6 frames |
| **Gale Arrow** | Ranged | 12 / 2 / 32 | 4 × 40% (4 × 7) | A **wind-wrapped arrow** (700 px/s, 525 px, radius 18) that hits up to 4 times (every 4 frames), push 60 |

| Ultimate | Type | SF / AF / RF | Damage | What it does |
|---|---|---|---|---|
| **Hunt's End** | Ranged | 6 / 14 / 0 → 2 / 30 / 0 → 4 / 4 / 30 | 60% + 6 × 30% + 120% (9 + 30 + 18) | A **170 px dash-in** that stops on contact (hitstun 60), then a cinematic **volley** of knives thrown point-blank (every 5 frames) and a **finishing throw** (push 120). The closest fit to the planned timed counter (a counter that triggers on being hit is a new mechanic) |
| **Deadeye** | Ranged | 12 / 4 / 24 | 90% (16) | One perfect arrow (1000 px/s, 667 px, hitstun 50, push 80), then the **Deadeye** buff, hit or miss: 20 s, costs −50%, attacks and Specials **25% faster**, +10% movement, **+3 damage** on every hit |
| **Arrow Eclipse** | Ranged | 16 / 4 / 30 | 6 × 50% (6 × 9) | Arrows blot out the sky over a **huge area** 160 px ahead (radius 100), hitting every 6 frames |

Arm motions: `crossbow_swipe`, `crossbow_shot`, `crossbow_heavy` and `bow_sky`, and since the 2026-10-21 re-theme `knife_fan`, `knife_flurry`, `duck_shot` and `take_aim` (the rapier's thrusts were removed), in `art/human/rig.tres`. The Ranger's buffs show the default (Rage) aura until their colors are picked.

Requirements of every Skill are in [balance.md](../content/balance.md).

### Crusader preset (2026-10-15)
A holy knight who burns the wicked and shrugs off wounds. Level 30, 180 points: **Str 63, Spirit 63, End 30, Carry Weight 24** (Health as the Barbarian, Stamina 216, a Super gauge of 516 points thanks to Spirit). Armor: the **Templar set** (Plate stand-in for Templar Mail, defense 25). Weight 52 / 73. Every Skill below is Melee or Holy (Fireball and Super Fireball are Magic, which the Crusader's weapons can't cast, so it doesn't carry them). New Skills and all their numbers are **Proposed**.

| | Set 1: two Censer Flails (fast, fire-charged) | Set 2: Dawnbreaker (slow, holy) |
|---|---|---|
| Specials | **Burning Charge**, **Censer Storm**, **Hallowed Embers** | **Falling Star**, Holy Pillar, Shoulder Charge |
| Supers | **Zealot's Fury**, **Aegis of Flame** | **Cleansing Fire**, **Divine Verdict** |
| Ultimate | **Crusade** | **Pyre** |
| Also learned | Heal, Stomp, Ground Slam, War Cry; Earthsplitter, Bone Crusher; **Sunfall** | |

#### Crusader Specials
| Special | Type | SF / AF / RF | Mana | Stamina | Damage | Poise | What it does | Requires |
|---|---|---|---|---|---|---|---|---|
| **Burning Charge** | Melee | 10 / 6 / 20 | 25 | 15 | 100% (15 with a Flail) | Medium | Charges **130 px** wreathed in fire, stops on contact, push 50. Hitstun 28. Sets the target **burning**. | Str 15 / Spirit 10 |
| **Censer Storm** | Melee | 12 / 18 / 22 | 32 | 18 | 3 × 60% (3 × 9) | Medium | Whirls the flails **all around** (radius 60), hitting every 6 frames. | Str 25 / Spirit 20 |
| **Hallowed Embers** | Holy | 16 / 2 / 18 | 30 | 12 | 3 × 8 | Light | **Burning ground** on a spot 90 px ahead (radius 34) for 1.5 s: burns whoever stands in it every 30 frames, up to 3 times, and sets them **burning**. | Str 20 / Spirit 25 |
| **Falling Star** | Melee | 18 / 5 / 26 | 34 | 22 | 210% (38 with Dawnbreaker) | Heavy | Leaps **130 px** into a smite **all around** where it lands (radius 60), push 40. | Str 25 / Spirit 20 |

#### Crusader Supers (1 bar, super poise, invulnerable during SF)
| Super | Type | SF / AF / RF | Damage | What it does | Requires |
|---|---|---|---|---|---|
| **Zealot's Fury** | Melee | 8 / 24 / 0 → 3 / 4 / 28 | 6 × 27% + 107% (6 × 4 + 16 = 40 with a Flail) | Steps in 24 px and flails away every 4 frames, then a burning finisher that throws the target 110 px. Combos after the Smite (SF 8 vs hitstun 32). | Str 25 / Spirit 20 |
| **Aegis of Flame** | Holy | 8 / 20 / 24 | 4 × 8 | A shield of holy fire **all around** (radius 70), hitting every 5 frames; then the **Aegis of Flame** buff, hit or miss: 8 s, **+1 poise**, +2 burn damage on weapon attacks and Specials. | Str 20 / Spirit 25 |
| **Cleansing Fire** | Holy | 16 / 2 / 30 | 4 × 16 | A wave of holy fire (420 px/s, 420 px, radius 28) that hits up to 4 times (every 5 frames) and carries the target. | Str 20 / Spirit 25 |
| **Divine Verdict** | Melee | 12 / 4 / 0 → 4 / 4 / 30 | 160% + 117% (29 + 21 with Dawnbreaker) | Steps in 30 px into an overhead smash that pulls the target in, then a burst of holy light **all around** (radius 90), push 90. Combos after the Dawn Smite. | Str 35 / Spirit 35 |

#### Crusader Ultimates (3 bars, ultimate poise, invulnerable during SF and AF, cancel anything)
| Ultimate | Type | SF / AF / RF | Damage | What it does | Requires |
|---|---|---|---|---|---|
| **Crusade** | Melee | 6 / 16 / 14 | 160% (24 with a Flail) | Charges up to **180 px**, stops on contact, pulls in (−20), **hitstun 50** (a light links after it). On contact, the **Crusade** buff: 20 s, **+1 poise**, costs −50%, **+3 burn damage** on weapon attacks and Specials, Stamina refilled. | Str 35 / Spirit 35 |
| **Pyre** | Holy | 14 / 36 / 18 | 6 × 12 | The Crusader becomes a **pyre**: holy fire burns a **huge area** around them (radius 130), hitting every 6 frames and setting targets **Burning**, and **heals** them 30 Health on its first AF frame (scaled by Holy scaling: about 53 at the preset's stats). The closest fit to "heals the Crusader inside it" (one heal, not a heal over time). | Str 50 / Spirit 50 |
| **Sunfall** | Holy | 16 / 2 / 30 | 4 × 11 | A column of holy fire falls on a spot **150 px ahead** (radius 50) and burns 4 times (every 6 frames), hitstun 40, leaving targets **Burning**. Misses anything close. | Str 20 / Spirit 25 |

Buffs use the default aura (no HUD color of their own yet).

### Gladiator preset (2026-10-15)
The arena showman: a level 30 **Gladiator** (Strength / Precision) built for the Presets tab. Every new number is **Proposed**. Data: `data/presets/gladiator_colosseum_halberd.tres`.

| | Gladiator |
|---|---|
| **Stats** | Str 55, Prec 45, Dex 25, End 15, Carry Weight 5 |
| **Totals** | Health 838, Mana 129, Stamina 183 |
| **Armor** | Gladiator set (Brigandine): defense 10, 16% Delayed damage |
| **Weight / capacity** | 48 / 55 |
| **Set 1** | Bloodsand Axe + Bloodsand Axe (dual wielded) |
| Specials | Cyclone Slash, **Hurled Hatchet**, **Crowd's Roar** |
| Supers, Ultimate | Whirlwind, **Axe Storm**; **Execution** |
| **Set 2** | Colosseum Halberd |
| Specials | **Reaping Hook**, **Crimson Gash**, **Headsman's Cleave** |
| Supers, Ultimate | Berserker Rush, **Impaler**; **Pollice Verso** |
| **Also learned** | Stomp, Lunge, Pinning Shot, Shoulder Charge; Earthsplitter, Bone Crusher; Titan's Wrath |

Set 1 is the agile showman (spins, throws, playing to the crowd); set 2 the halberdier executioner (reach, hooks, cleaves). Crimson Gash and Reaping Hook make the target **bleed** (a status effect since 2026-10-15, see [combat.md](combat.md#status-effects-crowd-control)).

| Skill | Kind | Type | SF / AF / RF | Cost | Damage | Poise | What it does |
|---|---|---|---|---|---|---|---|
| **Hurled Hatchet** | Special | Ranged | 12 / 2 / 16 | 20 Mana, 12 Stamina | 120% | Medium | Throws a hatchet (450 px/s, 60 frames: 450 px, radius 10), hitstun 24, push 16. The cheap poke. |
| **Crowd's Roar** | Special | Neutral | 24 / 4 / 20 | 30 Mana, 10 Stamina | | | A taunt to the crowd: **Crowd's Roar** buff for 8 s, attacks and Specials **15% faster** (SF and RF), +15% movement. Hits nothing; a long, risky startup. |
| **Reaping Hook** | Special | Melee | 14 / 4 / 18 | 25 Mana, 14 Stamina | 60% | Medium | Hooks with the halberd's beard at **110 px** and **yanks the target in** (−50). Hitstun 34: +13 on hit, links a Halberd Thrust. |
| **Crimson Gash** | Special | Melee | 12 / 9 / 20 | 30 Mana, 16 Stamina | 3 × 40% | Medium | A lacerating sweep (reach 75, half width 26) that cuts **3 times** (every 4 frames). |
| **Headsman's Cleave** | Special | Melee | 20 / 4 / 26 | 35 Mana, 20 Stamina | 140% | Heavy | Leaps **90 px** into an overhead cleave (reach 60), hitstop 14, push 40. |
| **Axe Storm** | Super | Ranged | 14 / 2 / 30 | 1 bar | 5 × 45% | Super | A whirling axe that saws through (420 px/s, 54 frames: 378 px, radius 20), hitting up to 5 times (every 5 frames) and carrying the target (push 36, hitstop 0). |
| **Impaler** | Super | Melee | 10 / 4 / 0 → 6 / 4 / 0 → 8 / 4 / 32 | 1 bar | 60% + 50% + 70% | Super | Skewers at **100 px** (pulling in 20), lifts the target on the blade, then **hurls it 110 px** away, **Bleeding**. Each part a follow-up of the last. |
| **Execution** | Ultimate | Melee | 8 / 14 / 0 → 16 / 4 / 30 | 3 bars | 60% + 220% | Ultimate | An invulnerable **dash of up to 160 px** that stops on contact and seizes the target (pull −20, hitstun 60), then the **Death Blow** (reach 60, push 80) lands inside the hitstun. On contact: **Crowd's Favor**. Whiffed, the Death Blow plays anyway (not invulnerable): the punish window. |
| **Pollice Verso** | Ultimate | Ranged | 14 / 2 / 34 | 3 bars | 6 × 45% | Ultimate | "Thumbs down": the halberd is hurled as a spinning **beam** (540 px/s, 50 frames: 450 px, radius 24) that skewers up to 6 times (every 5 frames), carrying the target. On contact: **Crowd's Favor**. |

**Crowd's Favor** (buff, on contact only): 900 frames (15 s), +1 poise, costs −50%, attacks and Specials 15% faster, +15% movement, Stamina refilled.

Damage at 0 stats: the Axes' 18 or the Halberd's 21 times the percent (Execution with axes: 11 + 40; with the Halberd 13 + 46). Requirements are in [balance.md](../content/balance.md#gladiator-preset-skills).

### Cleric preset (2026-10-15)
The **Cleric** (Spirit) joins the Presets tab: a priest who holds the line with heals and smites and saves the day at the last second. Spirit fills the Super gauge fastest and raises its capacity (6.2 bars at Spirit 80), so the kit leans on big Supers and Ultimates. Every Skill is **Holy** (needs a Holy weapon: the Lash, the Seal or the Sceptre) and requires Spirit only. Stat spread, armor, Skills and every number are **Proposed**.

| | Cleric |
|---|---|
| **Stats** | Spirit 102, Endurance 54, Dex 24 (180 points) |
| **Totals** | Health 838, Mana 129, Stamina 276, Super gauge 6.2 bars |
| **Armor** | Dawn Vestments (Vestments): +100 Health, +6 Health a second |
| **Weight / capacity** | 27 / 49 |
| **Set 1: the Inquisitor** | Penitent's Lash + Sunward Seal |
| Specials | **Chains of Penance**, Holy Pillar, **Benediction** |
| Supers, Ultimate | **Flagellant's Fury**, **Ray of Absolution**; **Heaven's Verdict** |
| **Set 2: the Shepherd** | Sceptre of the Last Rite |
| Specials | Heal, **Consecrated Ground**, **Pillar of Judgment** |
| Supers, Ultimate | **Sanctuary**, **Triune Pillars**; **Divine Intervention** |
| **Also learned** | **Lumen Shard**, **Aegis of Faith**, **Sacred Rebuke**, **Miracle of Mending**; **Hymn of the Faithful**, **Seraph's Descent**; **Requiem of Light** |

New Skills in bold. Set 1 hunts: it drags targets into whip range and punishes with lashes and a holy verdict. Set 2 keeps the line: heals, sanctified ground, pillars at range and the Ultimate that turns a lost round around.

#### Cleric Specials
| Special | SF / AF / RF | Mana | Stamina | Damage | Poise | What it does | Requires |
|---|---|---|---|---|---|---|---|
| **Lumen Shard** | 10 / 2 / 14 | 20 | 10 | 8 | Light | A shard of light (480 px/s, 400 px). The first prayer. | Spirit 10 |
| **Chains of Penance** | 14 / 2 / 20 | 30 | 12 | 20 | Medium | Holy chains (540 px/s, 324 px) that **drag the target 90 px in**; hitstun 34 links a Lash Crack. | Spirit 25 |
| **Benediction** | 16 / 4 / 22 | 35 | 12 | 12 | Medium | A blessing **all around** (radius 60): **heals 12** (scales) and pushes 60 away. | Spirit 25 |
| **Aegis of Faith** | 18 / 4 / 18 | 30 | 10 | | | **Aegis of Faith** buff for 8 s: **+1 poise**. Hits nothing. | Spirit 25 |
| **Consecrated Ground** | 18 / 2 / 20 | 35 | 12 | 3 × 4 | Light | Sanctified ground **40 px ahead** (radius 56) that **lasts 2 s** and burns up to 3 times (40 frames apart). | Spirit 45 |
| **Sacred Rebuke** | 5 / 4 / 36 | 35 | 15 | 16 | Medium | A reversal: **invulnerable during SF**, a burst all around (radius 64), push 80. RF 36. | Spirit 45 |
| **Pillar of Judgment** | 22 / 6 / 24 | 38 | 15 | 15 | Heavy | A great pillar **150 px ahead** (radius 32), hitstun 36, push 30. Misses anything close. | Spirit 45 |
| **Miracle of Mending** | 30 / 4 / 30 | 55 | 15 | | | **Heals 40** (scales). Slow and costly. Hits nothing. | Spirit 70 |

#### Cleric Supers (1 bar, super poise, invulnerable during SF)
| Super | SF / AF / RF | Damage | What it does | Requires |
|---|---|---|---|---|
| **Flagellant's Fury** | 8 / 24 / 0 → 3 / 4 / 28 | 6 × 8 + 16 | Steps in 24 px and lashes every 4 frames (reach 70), then the **Final Lash** (reach 80, push 110). Combos after the Overhead Lash (hitstun 31). | Spirit 45 |
| **Ray of Absolution** | 16 / 2 / 30 | 5 × 10 | A beam of light (640 px/s, 448 px, radius 22), 5 hits, carries the target. | Spirit 25 |
| **Sanctuary** | 10 / 6 / 26 | 18 | A dome of light **all around** (radius 96): **heals 8** (scales) and blasts 80 px away. The clutch save. | Spirit 70 |
| **Triune Pillars** | 14 / 2 / 0 → 6 / 2 / 0 → 6 / 2 / 28 | 10 + 12 + 14 | Three pillars marching out (**70, 130 and 190 px** ahead, radius 30); a target between two is struck twice. | Spirit 45 |
| **Hymn of the Faithful** | 12 / 4 / 16 | | **Hymn** buff for 10 s: **+1 poise**, costs **−40%**, Stamina refilled. Hits nothing. | Spirit 25 |
| **Seraph's Descent** | 16 / 6 / 30 | 34 | Leaps **150 px** through fighters into a burst all around (radius 80), push 60. | Spirit 45 |

#### Cleric Ultimates (3 bars, ultimate poise, invulnerable during SF and AF, cancel anything)
| Ultimate | SF / AF / RF | Damage | What it does | Requires |
|---|---|---|---|---|
| **Divine Intervention** | 10 / 8 / 28 | 20 | The heavens answer: a burst **all around** (radius 130, push 100), **heals 20** (scales), then the **Divine Grace** buff, hit or miss: 20 s, +1 poise, costs −50%, Stamina and Mana refilled. | Spirit 70 |
| **Heaven's Verdict** | 14 / 6 / 30 | 6 × 10 | A column of judgment **130 px ahead** (radius 60) for 36 frames, 6 hits; **on contact**, the **Zealous Fervor** buff: 20 s, attacks and Specials 20% faster, +3 holy damage a hit. | Spirit 60 |
| **Requiem of Light** | 16 / 30 / 30 | 5 × 9 | Light floods a **huge area** around the Cleric (radius 130), hitting every 6 frames, pulling in (−8) and setting targets **Burning**. | Spirit 45 |

Buff auras of Aegis of Faith, Hymn, Divine Grace and Zealous Fervor are holy (`buff_types` in `art/style/effects.tres`).

### Scholar preset
Added 2026-10-15: the **Scholar** (Intelligence / Spirit), a sage of tomes and scrolls who wins the long game: written wards, sacred runes, spells that arrive late, buffs, and a huge Super gauge (Spirit). Level 30, 145 points, **Proposed** like the other presets. Set 1 is the nimble scribe (two scrolls: bolts, a rune trap, a ward), set 2 the sage with the book (slow sigils, warding circles, Scripture and Time Warp).

| | Scholar |
|---|---|
| **Stats** | Int 60, Spirit 60, End 25 |
| **Armor** | Runescribe set (Runecloth): Barrier 70, +30 Health, +2 Health a second, 9 weight |
| **Set 1** | Litany Scroll + Litany Scroll |
| Specials | **Glyph Bolt**, **Sacred Rune**, **Inscribed Ward** |
| Supers, Ultimate | **Thousand Verses**, **Binding Litany**; **The Forbidden Chapter** |
| **Set 2** | Codex of Ages |
| Specials | **Creeping Sigil**, **Circle of Warding**, Holy Pillar |
| Supers, Ultimate | **Sigil of Judgment**, **Scripture**; **Time Warp** |
| **Also learned** | Heal, Magic Missile, Arcane Rune, Spark; Arcane Barrage, Meteor; Singularity |

New Skills in bold (all **Proposed**). Damage at 0 stats; Magic and Holy Skills scale with the held Scrolls' or Codex's Int 60 / Spirit 60 scaling (+77% at the preset's stats with the Scrolls, +92% with the Codex).

| Skill | Type | SF / AF / RF | Cost | Damage | Poise | What it does |
|---|---|---|---|---|---|---|
| **Glyph Bolt** (Special) | Magic | 10 / 2 / 14 | 22 Mana, 10 Stamina | 2 × 6 | Light | A glyph flung forward (480 px/s, 400 px, radius 10) that strikes **twice** (6 frames apart) and sets the target **Burning**. |
| **Sacred Rune** (Special) | Holy | 14 / 2 / 16 | 25 Mana, 10 Stamina | 10 | Medium | Writes a **rune trap** on a spot **110 px ahead** (radius 22) that waits **3 s** for the first fighter to step on it. Hitstun 30. Closer, longer-lived and cheaper than Arcane Rune. |
| **Inscribed Ward** (Special) | Holy | 14 / 4 / 20 | 35 Mana, 12 Stamina | 8 | Medium | Script flares **all around** (radius 56, push 40), then the **Inscribed Ward** buff, hit or miss: 8 s, **+1 poise**. The closest fit to "Ward" (Barrier for allies would be a new mechanic). |
| **Creeping Sigil** (Special) | Magic | 16 / 2 / 18 | 30 Mana, 12 Stamina | 2 × 12 | Medium | A **delayed spell**: a sigil that **crawls** forward (75 px/s, 4 s, 300 px, radius 18) and hits up to twice, 30 frames apart. Cast it and fight while it arrives. |
| **Circle of Warding** (Special) | Holy | 12 / 4 / 20 | 35 Mana, 14 Stamina | 3 × 11 | Medium | A **ward written on the ground** around where the Scholar stands (radius 52, 100 frames) that hits anyone inside every 30 frames, up to 3 times. |
| **Thousand Verses** (Super) | Magic | 14 / 2 / 30 | 1 bar | 6 × 8 | Super | A beam of scripture (360 px/s, 78 frames: 468 px, radius 20), 6 hits every 5 frames, carrying the target (push 30 per hit, no hitstop). |
| **Binding Litany** (Super) | Holy | 8 / 24 / 0 → **Amen** 3 / 4 / 28 | 1 bar | 6 × 5 + 14 | Super | Steps in 20 px and lashes with scroll ribbons (reach 44, half width 26) every 4 frames, then **Amen** sends the target 100 px away, **Rooted**. The melee Super (combos after the Sacred Glyph or a scroll heavy's hit). |
| **Sigil of Judgment** (Super) | Holy | 20 / 6 / 28 | 1 bar | 3 × 17 | Super | A judgment sigil burns on a spot **170 px ahead** (radius 48, 30 frames), 3 hits 10 frames apart. Misses anything close. |
| **Scripture** (Super) | Holy | 10 / 20 / 24 | 1 bar | 4 × 9 | Super | Pages of glowing script whirl **all around** (radius 84, every 6 frames), then the **Scripture** buff, hit or miss: 10 s, **costs −50%**, **+2 damage** on every weapon attack and Special hit. The closest fit to "a zone that powers Specials" (zones and team buffs are new mechanics). |
| **The Forbidden Chapter** (Ultimate) | Holy | 16 / 8 / 30 | 3 bars | 5 × 9 | Ultimate | A forbidden seal opens on a spot **150 px ahead** (radius 72, 48 frames), hitting every 10 frames, hitstun 40. **On contact**: the **Enlightened** buff, 20 s: costs −50%, attacks and Specials 15% faster, +2 damage per hit, Mana refilled. |
| **Time Warp** (Ultimate) | Magic | 14 / 6 / 28 | 3 bars | 22 | Ultimate | The closest fit to "rewind 5 seconds" (a real rewind is a new mechanic): the Scholar **slips 40 px back** through its SF, a clock-burst **all around** (radius 110, push 60, hitstun 40), **heals 40** (scales), then the **Time Warp** buff, hit or miss: 10 s, **Stamina and Mana refilled**, attacks and Specials 25% faster, +20% movement. |

### Druid preset (Strength / Intelligence)
Added 2026-10-15: a wild caster of roots, thorns, blight and beasts. Set 1 (two cudgels) is the **grove warden**: roots and thorns that drag, hold and ward. Set 2 (the spear) is the **wild hunt**: pounces, a blight cloud, bark skin and a stampede of spirit beasts. Every number is **Proposed**. Data: `data/presets/druid_elderthorn_spear.tres`.

| | Druid |
|---|---|
| **Stats** | Str 63, Int 63, Dex 18, End 36 (180 points) |
| **Totals** | Health 838, Mana 345 (+13.8/s), Stamina 231 |
| **Armor** | Barkhide set (Barkhide): defense 15, Barrier 80 |
| **Weight / capacity** | 39 / 49 |
| **Set 1** | Thornroot Cudgel + Thornroot Cudgel |
| Specials | **Thorn Lash**, **Entangling Roots**, **Briar Ward** |
| Supers, Ultimate | **Bear Form**, **Strangling Briars**; **Wrath of the Wild** |
| **Set 2** | Elderthorn Spear |
| Specials | **Feral Pounce**, **Blightspore**, **Barkskin** |
| Supers, Ultimate | **Spirit Stampede**, **Heartwood Impaler**; **Primal Hunt** |
| **Also learned** | Stomp, Ground Slam, Boulder Toss, Earthquake; Earthsplitter, Avalanche; **Rebirth of the Grove** |

New Skills in bold. The earth Skills it also learned are the Barbarian's (Strength), fitting a Druid who moves stone as well as roots. Shapeshifting is a **look only**: Bear Form is a buff (no new move set). Since 2026-10-15, Blightspore **poisons** and Entangling Roots and Strangling Briars **root** (status effects, see [combat.md](combat.md#status-effects-crowd-control)). Their damage looks are Nature (green).

| Special | Type | SF / AF / RF | Mana | Stamina | Damage | Poise | What it does | Requires |
|---|---|---|---|---|---|---|---|---|
| **Thorn Lash** | Magic | 12 / 3 / 16 | 25 | 10 | 6 | Light | A thorned vine lashes out (720 px/s, 168 px, radius 12) and **drags the target 30 px in**. Hitstun 22 | Str 5 / Int 5 |
| **Entangling Roots** | Magic | 16 / 4 / 20 | 35 | 12 | 8 | Medium | Roots race along the ground (300 px/s, 220 px, radius 20) and hold the target: **hitstun 36**, so a Thorn Lash links after it | Str 10 / Int 15 |
| **Briar Ward** | Magic | 8 / 13 / 24 | 35 | 16 | 3 × 6 | Medium | A ring of thorns **all around** (radius 80) that hits every 6 frames while the Druid strides 40 px forward, push 10 | Str 20 / Int 25 |
| **Feral Pounce** | Melee | 8 / 5 / 20 | 25 | 15 | 65% | Medium | Pounces **110 px**, stops on contact (reach 28), push 30. Hitstun 28: +4 on hit. 10 with the Elderthorn Spear | Str 15 / Int 10 |
| **Blightspore** | Magic | 16 / 2 / 18 | 30 | 10 | 4 × 4 | Light | A slow **blight cloud** (120 px/s, 300 px, radius 20) that hits up to 4 times, 12 frames apart. Zoning | Str 10 / Int 15 |
| **Barkskin** | Magic | 14 / 4 / 16 | 35 | 10 | | | Bark grows over the skin: **Barkskin** buff for 8 s, **+1 poise**, −10% movement. Hits nothing | Str 25 / Int 20 |

| Super | Type | SF / AF / RF | Damage | What it does | Requires |
|---|---|---|---|---|---|
| **Bear Form** | Magic | 12 / 6 / 22 | 16 | A roaring maul **all around** (radius 64, push 50), then the **Bear Form** buff, hit or miss: 10 s, **+1 poise**, **+3 damage on every hit** (claws), −10% movement. The closest fit to a transformation | Str 25 / Int 20 |
| **Strangling Briars** | Magic | 14 / 2 / 30 | 5 × 7 | A thicket bursts on a spot **130 px ahead** (radius 56) and hits every 6 frames, **pulling the target in** (−6 per hit). Misses anything close | Str 35 / Int 35 |
| **Spirit Stampede** | Magic | 14 / 2 / 30 | 4 × 6 | A herd of spirit beasts charges (420 px/s, 350 px, radius 26), hitting up to 4 times and **carrying the target** (push 30 over 4, hitstop 0) | Str 20 / Int 25 |
| **Heartwood Impaler** | Melee | 10 / 4 / 0 → 4 / 13 / 30 | 70% + 3 × 60% | Lunges **80 px** (stops on contact, reach 60, hitstun 40), then the **Thornburst** follow-up: thorns erupt along the spear (reach 100) 3 times, 6 frames apart. 11 + 27 = 38 with the Elderthorn Spear | Str 15 / Int 10 |

| Ultimate | Type | SF / AF / RF | Damage | What it does | Requires |
|---|---|---|---|---|---|
| **Wrath of the Wild** | Magic | 16 / 36 / 30 | 6 × 8 | The forest erupts in a **huge area** around the Druid (radius 160), hitting every 6 frames, **dragging targets in** (−6) and **Poisoning** them. On contact: **Wild Heart**, 15 s, **+1 poise**, costs −50%, Stamina and Mana refilled | Str 50 / Int 50 |
| **Primal Hunt** | Melee | 6 / 18 / 14 | 85% | The Druid hunts like a beast: dashes in up to **200 px**, stops on contact, **pulls in** (−20), **hitstun 52** for a heavy follow-up (13 with the Elderthorn Spear). On contact: **Alpha's Fury**, 20 s, +25% movement, attacks and Specials 20% faster, +2 damage per hit | Str 40 / Int 30 |
| **Rebirth of the Grove** | Magic | 12 / 6 / 26 | 22 | Learned, not equipped. A burst of new growth **all around** (radius 110, push 70) that **heals 40 Health** | Str 20 / Int 25 |

### Assassin preset (prototype)
A third preset (2026-10-15): the **Assassin**, a magic assassin who freezes, strikes and vanishes. Level 30, 180 stat points, every number **Proposed**. Data: `data/presets/assassin_gloamfrost_spellblade.tres`.

| | Assassin |
|---|---|
| **Stats** | Int 55, Prec 45, Dex 30, End 15 |
| **Armor** | Shadowweave set (Shadowweave): Barrier 100, 17% Delayed damage |
| **Weight / capacity** | 17 / 49 |
| **Set 1** | Rimeblood Kris + Rimeblood Kris (Ritual Daggers) |
| Specials | **Rime Knife**, **Shadow Step**, **Hoarfrost Sigil** |
| Supers, Ultimate | **Frost Flurry**, **Hail of Knives**; **Absolute Zero** |
| **Set 2** | Gloamfrost Spellblade |
| Specials | **Frost Crescent**, **Wraith Thrust**, **Shatter** |
| Supers, Ultimate | **Frozen Waltz**, **Winter Moon**; **Nightfall Execution** |
| **Also learned** | Spark, Magic Missile, Retreating Shot, Blink; Mirror Step, Time Slip; Singularity |

Set 1 is the knife-thrower and trickster (throws, a vanishing strike, a freezing trap); set 2 the spell-swordsman (blade waves, a teleport thrust, a shattering burst). New Skills are in bold. Freezes are their **look** (Ice) and long hitstuns; since 2026-10-15, Rime Knife, Hoarfrost Sigil and Frost Crescent also **chill** (Slow, a status effect, see [combat.md](combat.md#status-effects-crowd-control)).

| Special | Type | SF / AF / RF | Mana | Stamina | Damage | Poise | What it does |
|---|---|---|---|---|---|---|---|
| **Rime Knife** | Ranged | 10 / 2 / 14 | 25 | 10 | 62% of the weapon | Light | A thrown ice knife (780 px/s, 24 frames: 312 px). |
| **Shadow Step** | Magic | 4 / 10 / 18 | 30 | 12 | 8 | Medium | Vanishes **150 px** forward **through fighters**, cutting on the way (reach 14, half width 22); **invulnerable for 6 frames** (SF + 2). Ends behind the target. Hitstun 24. |
| **Hoarfrost Sigil** | Magic | 16 / 2 / 18 | 30 | 12 | 9 | Medium | A frost sigil on a spot **110 px ahead** (radius 20) for 1.5 s; it **freezes** whoever steps in (hitstun 34, no push). |
| **Frost Crescent** | Magic | 14 / 2 / 18 | 28 | 12 | 2 × 7 | Medium | A crescent of ice off the blade (480 px/s, 40 frames: 320 px, radius 16) that hits **twice** (8 frames apart). |
| **Wraith Thrust** | Ranged | 8 / 4 / 22 | 30 | 14 | 160% of the weapon | Medium | A teleport thrust: rushes **150 px**, stops on contact, **invulnerable during SF**; push 40. |
| **Shatter** | Magic | 12 / 4 / 24 | 35 | 14 | 22 | Heavy | Ice bursts **all around** (radius 60), push 50. |

| Super | Type | SF / AF / RF | Damage | What it does |
|---|---|---|---|---|
| **Frost Flurry** | Ranged | 6 / 20 / 0 → 3 / 4 / 28 | 5 × 40% + 150% (Kris: 5 × 4 + 15) | Steps in 30 px and stabs every 4 frames, then the **Shattering Stab** finisher sends the target 100 px away. |
| **Hail of Knives** | Magic | 14 / 2 / 30 | 6 × 6 | A stream of ice knives (640 px/s, 42 frames: 448 px, radius 18), 6 hits every 4 frames, carrying the target. |
| **Frozen Waltz** | Ranged | 10 / 4 / 0 → 6 / 4 / 0 → 8 / 5 / 30 | 95% + 80% + 150% (Spellblade: 11 + 10 + 18) | Steps in 40 px into three sword cuts chained by follow-ups; the last pushes 100. |
| **Winter Moon** | Magic | 16 / 2 / 32 | 4 × 10 | A huge crescent wave (520 px/s, 48 frames: 416 px, radius 28), 4 hits every 5 frames. |

| Ultimate | Type | SF / AF / RF | Damage | What it does |
|---|---|---|---|---|
| **Absolute Zero** | Magic | 12 / 6 / 22 | 24 | Everything **around** the user freezes (radius 130, no push, **Slowed**) with **hitstun 70**: from up close, time to walk in and land a full gatling. |
| **Nightfall Execution** | Ranged | 6 / 14 / 14 | 250% of the weapon (Spellblade 30) | Dashes up to **220 px**, stops on contact, pulls in (−20), **hitstun 52** for a heavy follow-up; on contact, the **Wraith Veil** buff: 15 s, attacks and Specials 25% faster (SF and RF), +30% movement, costs −40%. |
