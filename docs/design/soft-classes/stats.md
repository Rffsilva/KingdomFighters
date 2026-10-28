# Stats

Part of the [Soft Class System](README.md). Numbers are examples unless stated otherwise; every one of them is a variable.

**Balancing pass** (2026-10-14): the user found the stats did too little (the Wizard's Mana and Mana regeneration especially) and asked to crank every stat's effect way up. The numbers below are the new ones: about 4× for the resource stats (Intelligence, Endurance), 2 to 3× for Precision, Spirit and Dexterity, 1.5× for Strength's flat bonus (its weapon scaling already grows its damage). Carry Weight is unchanged, since carry capacity only gates equipment. Base Health is now 200, +16 per level (a level 30 fighter has 664); +22 per level since 2026-10-24 (838 at level 30).

**Built** (2026-10-14): all 7 stats, levels and diminishing returns are in the sim. Every number is a variable in `StatRules` (`scripts/sim/stat_rules.gd`); the ones below marked **Proposed** are Claude's first pass. Effects count effective points (after diminishing returns) in thousandths, so no floats are needed.

## The stats
- **4 combat stats**: **Strength, Intelligence, Precision, Spirit**. Each has a weapon family, a resource influence and an archetype. **None of them gives a defense**: defenses come from **armor** (see [defenses.md](defenses.md)).
- **Secondary stats** (decided 2026-10-14): **Dexterity** and **Carry Weight**. They give no element or archetype. Each helps **every build equally**. **Endurance was removed 2026-10-27** (Ricardo): non-damage stats have to stay real alternatives to damage, so Dexterity stays its own stat, and Stamina, which high attack builds need (Strength and Precision), now comes from Strength.
- **Every stat starts at 0.** A fresh family member (level 1) is a blank shell.
- **No restriction** on where points go. The game is designed around the identities below, but any mix is allowed.

| Stat | Kind | Influences | Scales |
|---|---|---|---|
| **Strength** | Combat | **Flat bonus to melee damage**, max Stamina | Blunt damage, Strength weapons and Skills |
| **Intelligence** | Combat | Max Mana | Arcane damage, Intelligence weapons and Skills |
| **Precision** | Combat | Dodge i-frames, **Stamina** cost reduction | Pierce damage, Precision weapons and Skills |
| **Spirit** | Combat | Super gauge generation and capacity | Holy damage, Spirit weapons and Skills |
| **Dexterity** | Secondary | Speed of attacks and Specials, movement speed | Nothing directly (**Proposed**) |
| **Carry Weight** | Secondary | Carry capacity (how heavy the armor and weapons you can wear) | Nothing |

## Build choices (the intent)
- **Diminishing returns** make spreading points a good strategy: past each threshold a stat point is worth less.
- **Single damage stat + utility**: one combat stat plus secondary stats (speed, heavier armor, ...).
- **Dual damage stats**: a hybrid (two combat stats) for more damage and hybrid weapons and Skills, giving up utility.
- **Defense is an active choice**: tankier armor is heavier, so it costs points in Carry Weight (see [defenses.md](defenses.md)).

## Diminishing returns (decided)
- Every stat has the same thresholds. Values per point (decided 2026-10-14, **gentle on purpose** so small dips into other stats pay off and hybrids aren't punished):

| Points | Value per point |
|---|---|
| 1 to 60 | **100%** (the 120% start to 20 went 2026-10-27) |
| 61 to 80 | **75%** |
| 81 and up | **50%** |

- So 60 points give the effect of 60, and 80 give 75.
- It applies to everything a stat does (scaling, flat bonuses, resources, i-frames, gauge, carry capacity). Built that way.
- **The thresholds and percentages are flexible**: they are variables to tune in balancing.

## Strength: the Barbarian
**Identity**: the best melee damage dealer. Big weapons, brutish. (The user's note: with Endurance taking Stamina, Strength may feel less unique; to revisit later.)
- **Flat melee damage** (decided; 2026-10-14: **added to the weapon's base damage** before the attack's percent and scaling, see [weapons.md](weapons.md#damage-and-scaling-decided-and-built-2026-10-14)): every **melee** hit gets a flat bonus on top of its weapon or Skill scaling, so Strength users deal the most melee damage. **Proposed**: +0.125 damage per point (+11 at 100 Strength, which counts as 89), on the weapon's base before the attack's percent and scaling (was +0.15 added after them). Built: it goes only on Melee weapons (decided 2026-10-16): the melee hits (a melee hitbox or an area) of their attacks and of Melee Skills they power. Other weapons, Ranged Skills, Neutral Skills, projectiles and spells get none.
- **Melee or ranged** (decided): every attack (weapon attacks, Specials, Supers, Ultimates, projectiles) is tagged **melee** or **ranged**. Only melee hits get Strength's bonus, whatever the weapon (a staff's melee swing gets it too).
- **Stamina** (decided 2026-10-27): max Stamina is Strength's, +3 per point (it was Endurance's from 2026-10-14). Strength's poise damage went (Endurance's removal replaced it).
- **Stamina comes from levels and gems, plus Strength** (decided 2026-10-28, Ricardo): every character gets base Stamina per level (150, +4 a level; 130 until 2026-10-28); more comes from armor gems that Add Stamina, and Strength is the only stat that also gives it. A caster with no Strength relies on its levels and gems. The Wizard, Scholar and Cleric presets hold no Strength points; the former Endurance points went to their own stats (Wizard: Intelligence and Dexterity; Scholar: Intelligence and Spirit; Cleric: Spirit and Dexterity).
- **No carry weight** (decided): that's the Carry Weight stat now.

## Intelligence: the Wizard
**Identity**: the primordial Special user. Plays from afar.
- **Mana**: raises max Mana. **Proposed** (built): +4 max Mana per point (the Wizard preset: 400 Mana).
- **Mana regeneration** is no longer a stat effect (2026-10-27): Mana refills from empty in 30 seconds, whatever the stats.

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
- **Proposed** (built): base capacity 20 at level 1, +1 per level past 1, +1 per Carry Weight point. Equip weight counts the armor only (weapons lost their weight 2026-10-27). The sim counts and shows it but doesn't penalize going over yet.

## Regeneration (decided 2026-10-27)
- No stat or armor changes it. A fighter that regenerates refills Stamina from empty in **10 seconds**, Mana in **30** and Health in **60** (`StatRules.stamina_regen_seconds`, `mana_regen_seconds`, `health_regen_seconds`), so regeneration grows with the maximum. Ricardo: "we can alter this later".

## Levels and stat points
- **Max level 30** (was 60 until 2026-10-16), each level gives **6 stat points**, level 1 included (decided 2026-10-25, was 5 from level 2: 145 at 30; the archetype spends level 1's), so a level 30 fighter has **180 points**. **Proposed** (built): each level past 1 also gives +22 Health, +1 Mana, +1 Stamina and +1 carry capacity (see [progression.md](../progression.md)).
- **Proposed** budget check: 5 points × 59 levels = 295 points. The first 20 points of any stat are worth the most, and points past 80 are worth half, so most builds spread across a combat stat or two and the secondary stats.
- Base Health, Mana and Stamina from levels keep a fighter with 0 in a stat playable (a Strength build still has some Mana, a Wizard still has some Health).

## Removed or moved
- **Endurance** came back on 2026-10-14 as a **secondary stat** (Stamina). Its old carry capacity is now the **Carry Weight** stat, and its old role scaling Holy weapons goes to **Spirit**.
- **Defenses** no longer come from stats (2026-10-14): Armor, Barrier, Delayed damage and Health regeneration come from **armor types** (see [defenses.md](defenses.md)). Spirit no longer gives Health.
- **Strength → physical attack damage** becomes **Strength → Blunt damage** plus the flat melee bonus.
- **Precision → Mana cost reduction** is removed (Stamina only).
- **Precision → critical hit chance** is not in the diagram. **Proposed**: removed (open question).

## Open questions
1. **Strength's uniqueness**: Stamina is back on Strength (2026-10-27) next to the flat melee bonus.
2. **Precision and critical hits**: drop critical hits, or keep them on Precision on top of i-frames and Stamina reduction?
3. **Carry weight penalties**: today there are none (you can carry it or you can't). Should being near the limit slow the dodge (souls-like equip load)?
4. **Dexterity**: should it scale any weapon's damage (e.g. bows, knives), or stay purely speed?
5. **Respec**: can a family member reassign stat points (e.g. at the castle), or are points final?
