# Stats

> **No diminishing returns since 2026-12-02** (Ricardo): every diminishing returns line below is history; effective points are raw points, pure actions grow by one stat at 3.4% a point, hybrid actions by both at 2.5% a point on a 126% base. See [roles-and-stats.md](../roles-and-stats.md).

> **History, superseded 2026-11-26** (the trinity rework, step 2 built): see [roles-and-stats.md](../roles-and-stats.md). Precision (the `dexterity` key) replaced Dexterity and Speed, four schools each grow damage by one stat (no per-weapon scaling weights, no Power), Spirit grows heals, Precision amplifies all damage and healing, Strength gives poise. Mana and Stamina go in step 3. Everything below that says Speed, Power, scaling weights or two-handed scaling is history.

> **Reworked 2026-11-01** (Ricardo): Strength Increases Combo and Unique damage (no flat bonus, no Stamina); **Precision was renamed Dexterity** (it gives max Stamina only: no cost cut, no extra dodge i-frames) and **Dexterity was renamed Speed**; Spirit gives gauge capacity only and the gauge fills in proportion to its size. Older lines below that say Precision, i-frames, cost reduction or a flat melee bonus are history. Every character was reset.

Part of the [Soft Class System](README.md). Numbers are examples unless stated otherwise; every one of them is a variable.

**Balancing pass** (2026-10-14): the user found the stats did too little (the Wizard's Mana and Mana regeneration especially) and asked to crank every stat's effect way up. The numbers below are the new ones: about 4× for the resource stats (Intelligence, Endurance), 2 to 3× for Dexterity, Spirit and Speed, 1.5× for Strength's flat bonus (its weapon scaling already grows its damage). Carry Weight is unchanged, since carry capacity only gates equipment. Base Health is now 200, +16 per level (a level 30 fighter has 664); +22 per level since 2026-10-24 (838 at level 30).

**Built** (2026-10-14): all 7 stats, levels and diminishing returns are in the sim. Every number is a variable in `StatRules` (`scripts/sim/stat_rules.gd`); the ones below marked **Proposed** are Claude's first pass. Effects count effective points (after diminishing returns) in thousandths, so no floats are needed.

## The stats
- **4 combat stats**: **Strength, Intelligence, Dexterity, Spirit**. Each has a weapon family, a resource influence and an archetype. **None of them gives a defense**: defenses come from **armor** (see [defenses.md](defenses.md)).
- **Secondary stats** (decided 2026-10-14): **Speed** and **Carry Weight**. They give no element or archetype. Each helps **every build equally**. **Endurance was removed 2026-10-27** (Ricardo): non-damage stats have to stay real alternatives to damage, so Speed stays its own stat, and Stamina, which high attack builds need (Strength and Dexterity), now comes from Strength.
- **Every stat starts at 0.** A fresh family member (level 1) is a blank shell.
- **No restriction** on where points go. The game is designed around the identities below, but any mix is allowed.

| Stat | Kind | Influences | Scales |
|---|---|---|---|
| **Strength** | Combat | **Increase to Combo and Unique damage** | Blunt damage, Strength weapons and Skills |
| **Intelligence** | Combat | Shorter Special cooldowns | Arcane damage, Intelligence weapons and Skills |
| **Dexterity** | Combat | Max **Stamina** | Pierce damage, Dexterity weapons and Skills |
| **Spirit** | Combat | Super gauge capacity (gain scales with its size) | Holy damage, Spirit weapons and Skills |
| **Speed** | Secondary | Speed of attacks and Specials, movement speed | Nothing directly (**Proposed**) |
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
- **Attack damage** (decided 2026-11-01, Ricardo; was a flat melee bonus from 2026-10-14): Strength **Increases the damage of your weapon's own moves, its Combo hits and its Unique**, whatever the weapon's types (a staff swing or a bow's shot gets it too). Skills (Specials, Supers, Ultimates) get none. **Proposed**: +0.5% per effective point (`attack_damage_tenths_per_point` 5; 60 Strength counts as 60 and gives +30%), applied after Power.
- **Melee or ranged** (decided): attacks are still tagged melee or ranged for Skills and hitboxes, but Strength's bonus no longer cares.
- **Stamina** moved to Dexterity (2026-11-01). Strength gives no Stamina.
- **Stamina comes from levels and gems, plus Dexterity** (decided 2026-10-28, Ricardo; Dexterity since 2026-11-01): every character gets base Stamina per level (150, +4 a level); more comes from armor gems that Add Stamina, and Dexterity is the only stat that also gives it (+3 per point). A Barbarian with no Dexterity relies on its levels and gems.
- **No carry weight** (decided): that's the Carry Weight stat now.

## Intelligence: the Wizard
**Identity**: the primordial Special user. Plays from afar.
- **Special cooldowns** (built 2026-11-26, step 3; Mana is gone): each effective point shortens every Special's cooldown by 0.3% (`StatRules.cooldown_cut_tenths_per_point`), applied when the cooldown is set. Never cast time, never the Super.

## Dexterity: the Ranger
**Identity**: the active play style. Risky, relies on dodge immunity. Cheaper Stamina makes it feel more active than the others.
- **Dodge i-frames removed** (2026-11-01, Ricardo): the dodge is invulnerable only in its own active frames.
- **Stamina** (decided 2026-11-01, Ricardo): Dexterity gives max Stamina, **+3 per effective point** (it was Strength's). The Stamina cost reduction was removed. Dexterity gives only Stamina.

## Spirit: the Cleric
**Identity**: the big Super and Ultimate fighter, with a **battery play style**: build the Super gauge faster than anyone, hold more of it than anyone (more than 3 bars), then spend it on big effects (big AoEs, big AoE heals, clutch moments). Good with Specials.
- **Super gauge generation** (reworked 2026-11-01, Ricardo): Spirit has no gain multiplier of its own. Gauge gained is the damage times the base rates, times the level factor, **times the gauge's size over the base size** (3 bars): a 4 bar gauge counts damage 4/3 times, so every gauge fills in the same fighting and a bigger one holds more bars.
- **Super gauge capacity** (decided): Spirit raises the Super gauge's capacity **gradually**, so a Spirit fighter can hold **more than 3 bars**, including partial bars (e.g. 3.5). **Proposed**: +4 gauge points per Spirit point (100 per bar), so 20 Spirit (worth 24) holds about 4 bars and 60 Spirit about 5.5. Built with these numbers, gain and capacity both. See [skills.md](../skills.md#super-gauge-supers-and-ultimates) for how the gauge shows it. Supers still cost 1 bar and Ultimates 3, so the extra bars mean more Supers in a row or an Ultimate with a Super ready behind it.

## Speed (secondary)
- **Keeps its current role**: speeds up attacks and Skills (Specials, Supers and Ultimates) as a whole, not defense (parry, block) or the dash (2026-11-01: Supers and Ultimates joined); and movement speed (see Scaling in [combat.md](../combat.md)).
- **Proposed** (built): +0.4% action speed and +0.4% movement speed per point. Like the speed buffs, the faster speed skips SF and RF frames only, never AF frames, so hits and cancel windows stay the same.
- **Proposed**: Speed gives no damage scaling of its own. Today the Hunting Bow has a small Speed weight (30); see the open question in [weapons.md](weapons.md).

## Carry Weight (secondary)
- Its own stat again (decided). Raises **carry capacity** (equip weight): heavier armor gives much more defense (see [defenses.md](defenses.md)), and heavy weapons need capacity too.
- Today carry capacity only limits what can be equipped, with no other penalty (see [equipment-and-loot.md](../equipment-and-loot.md)).
- **Proposed** (built): base capacity 20 at level 1, +1 per level past 1, +1 per Carry Weight point. Equip weight counts the armor only (weapons lost their weight 2026-10-27). The sim counts and shows it. **Binary** (2026-11-06, Ricardo): armor that would pass the capacity can't be equipped, there is no slowdown, and when Reset points lowers the capacity the worn armor over it comes off from the top down (helm, gloves, chest, pants).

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
- **Dexterity → Mana cost reduction** is removed (Stamina only).
- **Dexterity → critical hit chance** is not in the diagram. **Proposed**: removed (open question).

## Open questions
1. **Strength's uniqueness**: Stamina is back on Strength (2026-10-27) next to the flat melee bonus.
2. **Dexterity and critical hits**: drop critical hits, or keep them on Dexterity on top of i-frames and Stamina reduction?
3. **Carry weight penalties**: today there are none (you can carry it or you can't). Should being near the limit slow the dodge (souls-like equip load)?
4. **Speed**: should it scale any weapon's damage (e.g. bows, knives), or stay purely speed?
5. **Respec**: can a family member reassign stat points (e.g. at the castle), or are points final?
