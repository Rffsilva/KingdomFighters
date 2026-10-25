# Stats

Part of the [Soft Class System](README.md). Numbers are examples unless stated otherwise; every one of them is a variable.

**Balancing pass** (2026-10-14): the user found the stats did too little (the Wizard's Mana and Mana regeneration especially) and asked to crank every stat's effect way up. The numbers below are the new ones: about 4× for the resource stats (Intelligence, Endurance), 2 to 3× for Precision, Spirit and Dexterity, 1.5× for Strength's flat bonus (its weapon scaling already grows its damage). Carry Weight is unchanged, since carry capacity only gates equipment. Base Health is now 200, +16 per level (a level 30 fighter has 664); +22 per level since 2026-10-24 (838 at level 30).

**Built** (2026-10-14): all 7 stats, levels and diminishing returns are in the sim. Every number is a variable in `StatRules` (`scripts/sim/stat_rules.gd`); the ones below marked **Proposed** are Claude's first pass. Effects count effective points (after diminishing returns) in thousandths, so no floats are needed.

## The stats
- **4 combat stats**: **Strength, Intelligence, Precision, Spirit**. Each has a weapon family, a damage type, a resource influence and an archetype. **None of them gives a defense**: defenses come from **armor** (see [defenses.md](defenses.md)).
- **Secondary stats** (decided 2026-10-14): **Dexterity**, **Carry Weight** and **Endurance**. They give no damage type or archetype. Each helps **every build equally**.
- **Every stat starts at 0.** A fresh family member (level 1) is a blank shell.
- **No restriction** on where points go. The game is designed around the identities below, but any mix is allowed.

| Stat | Kind | Influences | Scales |
|---|---|---|---|
| **Strength** | Combat | **Flat bonus to melee damage** | Blunt damage, Strength weapons and Skills |
| **Intelligence** | Combat | Max Mana, Mana regeneration | Arcane damage, Intelligence weapons and Skills |
| **Precision** | Combat | Dodge i-frames, **Stamina** cost reduction | Pierce damage, Precision weapons and Skills |
| **Spirit** | Combat | Super gauge generation and capacity | Holy damage, Spirit weapons and Skills |
| **Dexterity** | Secondary | Speed of attacks and Specials, movement speed | Nothing directly (**Proposed**) |
| **Carry Weight** | Secondary | Carry capacity (how heavy the armor and weapons you can wear) | Nothing |
| **Endurance** | Secondary | Max Stamina, Stamina regeneration | Nothing |

## Build choices (the intent)
- **Diminishing returns** make spreading points a good strategy: past each threshold a stat point is worth less.
- **Single damage stat + utility**: one combat stat plus secondary stats (speed, heavier armor, ...).
- **Dual damage stats**: a hybrid (two combat stats) for more damage and hybrid weapons and Skills, giving up utility.
- **Defense is an active choice**: tankier armor is heavier, so it costs points in Carry Weight (see [defenses.md](defenses.md)).

## Diminishing returns (decided)
- Every stat has the same thresholds. Values per point (decided 2026-10-14, **gentle on purpose** so small dips into other stats pay off and hybrids aren't punished):

| Points | Value per point |
|---|---|
| 1 to 20 | **120%** |
| 21 to 60 | **100%** |
| 61 to 80 | **75%** |
| 81 and up | **50%** |

- So 20 points give the effect of 24, 60 give 64, and 80 give 79.
- It applies to everything a stat does (scaling, flat bonuses, resources, i-frames, gauge, carry capacity). Built that way.
- **The thresholds and percentages are flexible**: they are variables to tune in balancing.

## Strength: the Barbarian
**Identity**: the best melee damage dealer. Big weapons, brutish. (The user's note: with Endurance taking Stamina, Strength may feel less unique; to revisit later.)
- **Flat melee damage** (decided; 2026-10-14: **added to the weapon's base damage** before the attack's percent and scaling, see [weapons.md](weapons.md#damage-and-scaling-decided-and-built-2026-10-14)): every **melee** hit gets a flat bonus on top of its weapon or Skill scaling, so Strength users deal the most melee damage. **Proposed**: +0.125 damage per point (+11 at 100 Strength, which counts as 89), on the weapon's base before the attack's percent and scaling (was +0.15 added after them). Built: it goes only on Melee weapons (decided 2026-10-16): the melee hits (a melee hitbox or an area) of their attacks and of Melee Skills they power. Other weapons, Ranged Skills, Neutral Skills, projectiles and spells get none.
- **Melee or ranged** (decided): every attack (weapon attacks, Specials, Supers, Ultimates, projectiles) is tagged **melee** or **ranged**. Only melee hits get Strength's bonus, whatever the weapon (a staff's melee swing gets it too).
- **No Stamina** (decided 2026-10-14): max Stamina moved to **Endurance**.
- **No carry weight** (decided): that's the Carry Weight stat now.

## Intelligence: the Wizard
**Identity**: the primordial Special user. Plays from afar.
- **Mana**: raises max Mana. **Proposed** (built): +4 max Mana per point (the Wizard preset: 400 Mana).
- **Mana regeneration**: raises passive Mana regeneration (base 3 per second in the prototype). **Proposed** (built): +0.2 Mana per second per point (the Wizard preset: 16.6 per second).

## Precision: the Ranger
**Identity**: the active play style. Risky, relies on dodge immunity. Cheaper Stamina makes it feel more active than the others.
- **Invulnerability frames**: adds dodge i-frames (AF) up to a cap; the dodge's total length stays fixed (see Dodge in [combat.md](../combat.md)). **Proposed** (built): +1 i-frame per 6 effective points, up to 6 (15 Precision: +3). The extra frames come from the start of the dodge's RF.
- **Stamina cost reduction** (decided: Stamina only, not Mana): lowers the Stamina cost of every action (attacks, Specials, dodges, parries, blocks). **Proposed** (built): −0.8% per point, capped at −50%. It also lowers a held block's Stamina drain.

## Spirit: the Cleric
**Identity**: the big Super and Ultimate fighter, with a **battery play style**: build the Super gauge faster than anyone, hold more of it than anyone (more than 3 bars), then spend it on big effects (big AoEs, big AoE heals, clutch moments). Good with Specials.
- **Super gauge generation** (decided): the Super gauge fills faster (see [skills.md](../skills.md#super-gauge-supers-and-ultimates) for the base rates). **Proposed**: +3% gauge gain per point, on gauge from damage dealt and taken.
- **Super gauge capacity** (decided): Spirit raises the Super gauge's capacity **gradually**, so a Spirit fighter can hold **more than 3 bars**, including partial bars (e.g. 3.5). **Proposed**: +4 gauge points per Spirit point (100 per bar), so 20 Spirit (worth 24) holds about 4 bars and 60 Spirit about 5.5. Built with these numbers, gain and capacity both. See [skills.md](../skills.md#super-gauge-supers-and-ultimates) for how the gauge shows it. Supers still cost 1 bar and Ultimates 3, so the extra bars mean more Supers in a row or an Ultimate with a Super ready behind it.

## Dexterity (secondary)
- **Keeps its current role**: speeds up attacks and Specials as a whole (SF, AF and RF shrink together), not Supers, Ultimates or defense; and movement speed (see Scaling in [combat.md](../combat.md)).
- **Proposed** (built): +0.4% action speed and +0.4% movement speed per point. Like the speed buffs, the faster speed skips SF and RF frames only, never AF frames, so hits and cancel windows stay the same.
- **Proposed**: Dexterity gives no damage scaling of its own. Today the Hunting Bow has a small Dexterity weight (30); see the open question in [weapons.md](weapons.md).

## Carry Weight (secondary)
- Its own stat again (decided). Raises **carry capacity** (equip weight): heavier armor gives much more defense (see [defenses.md](defenses.md)), and heavy weapons need capacity too.
- Today carry capacity only limits what can be equipped, with no other penalty (see [equipment-and-loot.md](../equipment-and-loot.md)).
- **Proposed** (built): base capacity 20 at level 1, +1 per level past 1, +1 per Carry Weight point. Equip weight counts the armor and the weapons in all 4 hand slots (both weapon sets). The sim counts and shows it but doesn't penalize going over yet.

## Endurance (secondary)
- Decided 2026-10-14. Raises **max Stamina** and **Stamina regeneration**. Every build spends Stamina on attacks, dodges, parries and blocks, so it helps everyone equally.
- **Proposed** (built): +3 max Stamina and +0.3 Stamina per second per point (before diminishing returns).

## Levels and stat points
- **Max level 30** (was 60 until 2026-10-16), each level gives **6 stat points**, level 1 included (decided 2026-10-25, was 5 from level 2: 145 at 30; the archetype spends level 1's), so a level 30 fighter has **180 points**. **Proposed** (built): each level past 1 also gives +22 Health, +1 Mana, +1 Stamina and +1 carry capacity (see [progression.md](../progression.md)).
- **Proposed** budget check: 5 points × 59 levels = 295 points. The first 20 points of any stat are worth the most, and points past 80 are worth half, so most builds spread across a combat stat or two and the secondary stats.
- Base Health, Mana and Stamina from levels keep a fighter with 0 in a stat playable (a Strength build still has some Mana, a Wizard still has some Health).

## Removed or moved
- **Endurance** came back on 2026-10-14 as a **secondary stat** (Stamina). Its old carry capacity is now the **Carry Weight** stat, and its old role scaling Holy weapons goes to **Spirit**.
- **Defenses** no longer come from stats (2026-10-14): Armor, Barrier, Glancing Blows and Health regeneration come from **armor types** (see [defenses.md](defenses.md)). Spirit no longer gives Health.
- **Strength → physical attack damage** becomes **Strength → Blunt damage** plus the flat melee bonus.
- **Precision → Mana cost reduction** is removed (Stamina only).
- **Precision → critical hit chance** is not in the diagram. **Proposed**: removed (open question).

## Open questions
1. **Strength's uniqueness**: with Stamina on Endurance, does Strength need something more than the flat melee bonus?
2. **Precision and critical hits**: drop critical hits, or keep them on Precision on top of i-frames and Stamina reduction?
3. **Carry weight penalties**: today there are none (you can carry it or you can't). Should being near the limit slow the dodge (souls-like equip load)?
4. **Dexterity**: should it scale any weapon's damage (e.g. bows, knives), or stay purely speed?
5. **Respec**: can a family member reassign stat points (e.g. at the castle), or are points final?
