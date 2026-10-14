# Stats

Part of the [Soft Class System](README.md). Numbers are examples unless stated otherwise; every one of them is a variable.

## The stats
- **4 combat stats**: **Strength, Intelligence, Precision, Spirit**. Each has a weapon family, a damage type, a resource influence and an archetype. **None of them gives a defense**: defenses come from **armor** (see [defenses.md](defenses.md)).
- **Secondary stats** (decided 2026-10-14): **Dexterity**, **Carry Weight** and a **third one still to choose**. They give no damage type or archetype. Each helps **every build equally**.
- **Every stat starts at 0.** A fresh family member (level 1) is a blank shell.
- **No restriction** on where points go. The game is designed around the identities below, but any mix is allowed.

| Stat | Kind | Influences | Scales |
|---|---|---|---|
| **Strength** | Combat | **Flat bonus to melee damage**, max Stamina | Blunt damage, Strength weapons and Skills |
| **Intelligence** | Combat | Max Mana, Mana regeneration | Arcane damage, Intelligence weapons and Skills |
| **Precision** | Combat | Dodge i-frames, **Stamina** cost reduction | Pierce damage, Precision weapons and Skills |
| **Spirit** | Combat | Super gauge generation and capacity | Holy damage, Spirit weapons and Skills |
| **Dexterity** | Secondary | Speed of attacks and Specials, movement speed | Nothing directly (**Proposed**) |
| **Carry Weight** | Secondary | Carry capacity (how heavy the armor and weapons you can wear) | Nothing |
| **(third, to choose)** | Secondary | | |

## Build choices (the intent)
- **Diminishing returns** make spreading points a good strategy: past each threshold a stat point is worth less.
- **Single damage stat + utility**: one combat stat plus secondary stats (speed, heavier armor, ...).
- **Dual damage stats**: a hybrid (two combat stats) for more damage and hybrid weapons and Skills, giving up utility.
- **Defense is an active choice**: tankier armor is heavier, so it costs points in Carry Weight (see [defenses.md](defenses.md)).

## Diminishing returns (decided)
- Every stat has the same thresholds: **20, 40 and 80**. Each point past a threshold is worth less than the one before it.
- It applies to everything a stat does (scaling, flat bonuses, resources, i-frames, gauge, carry capacity).
- **Proposed** values per point: **100%** up to 20, **75%** from 21 to 40, **50%** from 41 to 80, **25%** past 80. So 40 points give the effect of 35, and 80 give 55.

## Strength: the Barbarian
**Identity**: the best melee damage dealer. Big weapons, brutish.
- **Flat melee damage** (decided): every **melee** hit gets a flat bonus on top of its weapon or Skill scaling, so Strength users deal the most melee damage. **Proposed**: +0.1 damage per point (+10 at 100 Strength, before diminishing returns).
- **Melee or ranged** (decided): every attack (weapon attacks, Specials, Supers, Ultimates, projectiles) is tagged **melee** or **ranged**. Only melee hits get Strength's bonus.
- **Stamina**: raises max Stamina, so a Strength fighter can swing, block and dodge longer.
- **No carry weight** (decided): that's the Carry Weight stat now.

## Intelligence: the Wizard
**Identity**: the primordial Special user. Plays from afar.
- **Mana**: raises max Mana.
- **Mana regeneration**: raises passive Mana regeneration (today a flat number, prototype 3 per second).

## Precision: the Fencer
**Identity**: the active play style. Risky, relies on dodge immunity. Cheaper Stamina makes it feel more active than the others.
- **Invulnerability frames**: adds dodge i-frames (AF) up to a cap; the dodge's total length stays fixed (see Dodge in [combat.md](../combat.md)).
- **Stamina cost reduction** (decided: Stamina only, not Mana): lowers the Stamina cost of every action (attacks, Specials, dodges, parries, blocks). **Proposed**: −0.3% per point, capped at −30%.

## Spirit: the Cleric
**Identity**: the big Super and Ultimate fighter, with a **battery play style**: build the Super gauge faster than anyone, hold more of it than anyone (more than 3 bars), then spend it on big effects (big AoEs, big AoE heals, clutch moments). Good with Specials.
- **Super gauge generation** (decided): the Super gauge fills faster (today 1 point per point of damage dealt, 100 per bar). **Proposed**: +1% gauge gain per point.
- **Super gauge capacity** (decided): Spirit raises the Super gauge's capacity **gradually**, so a Spirit fighter can hold **more than 3 bars**, including partial bars (e.g. 3.5). **Proposed**: +2.5 gauge points per Spirit point (100 per bar), so 20 Spirit = 3.5 bars (with diminishing returns, more Spirit is needed for 4 and 5). See [skills.md](../skills.md#super-gauge-supers-and-ultimates) for how the gauge shows it. Supers still cost 1 bar and Ultimates 3, so the extra bars mean more Supers in a row or an Ultimate with a Super ready behind it.

## Dexterity (secondary)
- **Keeps its current role**: speeds up attacks and Specials as a whole (SF, AF and RF shrink together), not Supers, Ultimates or defense; and movement speed (see Scaling in [combat.md](../combat.md)).
- **Proposed**: Dexterity gives no damage scaling of its own. Today the Hunting Bow has a small Dexterity weight (30); see the open question in [weapons.md](weapons.md).

## Carry Weight (secondary)
- Its own stat again (decided). Raises **carry capacity** (equip weight): heavier armor gives much more defense (see [defenses.md](defenses.md)), and heavy weapons need capacity too.
- Today carry capacity only limits what can be equipped, with no other penalty (see [equipment-and-loot.md](../equipment-and-loot.md)).

## The third secondary stat
To choose. It must help every build equally, like Dexterity and Carry Weight.

## Levels and stat points
- Unchanged: **max level 60**, each level gives **stat points (5 to start)** plus base Health, Mana, Stamina and carry capacity (see [progression.md](../progression.md)).
- **Proposed** budget check: 5 points × 59 levels = 295 points. With diminishing returns past 20, 40 and 80, pushing one stat past 80 pays little, so most builds spread across a combat stat or two and the secondary stats.
- Base Health, Mana and Stamina from levels keep a fighter with 0 in a stat playable (a Strength build still has some Mana, a Wizard still has some Health).

## Removed or moved
- **Endurance** is removed. Its Stamina moved to **Strength**; its carry capacity is now the **Carry Weight** stat. Its role scaling Holy weapons goes to **Spirit**.
- **Defenses** no longer come from stats (2026-10-14): Armor, Barrier, Glancing Blows and Health regeneration come from **armor types** (see [defenses.md](defenses.md)). Spirit no longer gives Health.
- **Strength → physical attack damage** becomes **Strength → Blunt damage** plus the flat melee bonus.
- **Precision → Mana cost reduction** is removed (Stamina only).
- **Precision → critical hit chance** is not in the diagram. **Proposed**: removed (open question).

## Open questions
1. **Third secondary stat**: which one?
2. **Precision and critical hits**: drop critical hits, or keep them on Precision on top of i-frames and Stamina reduction?
3. **Carry weight penalties**: today there are none (you can carry it or you can't). Should being near the limit slow the dodge (souls-like equip load)?
4. **Dexterity**: should it scale any weapon's damage (e.g. bows, knives), or stay purely speed?
5. **Strength's Stamina**: does Strength keep max Stamina, or does that move to a secondary stat?
6. **Respec**: can a family member reassign stat points (e.g. at the castle), or are points final?
