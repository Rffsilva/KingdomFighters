# Stats

Part of the [Soft Class System](README.md). Numbers are examples unless stated otherwise; every one of them is a variable.

## The 5 stats
- **4 combat stats**: **Strength, Intelligence, Precision, Spirit**. Each has a weapon family, a damage type, a defense, a resource influence and an archetype.
- **1 neutral stat**: **Dexterity**. No damage type, defense or archetype of its own.
- **Every stat starts at 0.** A fresh family member (level 1) is a blank shell.
- **No restriction** on where points go. The game is designed around the identities below, but any mix is allowed.
- **No other stat exists.** Endurance is removed.

| Stat | Influences | Main defense | Scales |
|---|---|---|---|
| **Strength** | Carry weight, max Stamina | Armor | Blunt damage, Strength weapons and Skills |
| **Intelligence** | Max Mana, Mana regeneration | Barrier | Arcane damage, Intelligence weapons and Skills |
| **Precision** | Dodge i-frames, Mana and Stamina cost reduction | Glancing Blows | Pierce damage, Precision weapons and Skills |
| **Spirit** | Super gauge generation and capacity (its main identity) | Max Health, Health regeneration | Holy damage, Spirit weapons and Skills |
| **Dexterity** | Speed of attacks and Specials, movement speed | None | Nothing directly (**Proposed**) |

## Strength: the Barbarian
**Identity**: strong, heavily armored, carries a lot of weight. Big weapons, big armor, brutish. **Decided**: Strength's defense is only carry weight; it has no armor bonus of its own.
- **Carry weight**: raises carry capacity (equip weight), so heavy armor and big weapons can be worn. Today carry capacity only limits what can be equipped, with no other penalty (see [equipment-and-loot.md](../equipment-and-loot.md)).
- **Stamina**: raises max Stamina, so a Strength fighter can swing, block and dodge longer.
- **Defense: Armor** (see [defenses.md](defenses.md)). Strength doesn't give defense by itself: it lets the fighter wear the heavy armor that does.

## Intelligence: the Wizard
**Identity**: the primordial Special user. Plays from afar. A fast-recharging Barrier soaks pokes, but a big hit goes straight through, so the Wizard must stay out of harm.
- **Mana**: raises max Mana.
- **Mana regeneration**: raises passive Mana regeneration (today a flat number, prototype 3 per second).
- **Defense: Barrier**, a shield bar on top of Health whose size scales with Intelligence (see [defenses.md](defenses.md)).

## Precision: the Fencer
**Identity**: the active play style. Damage is mitigated by going back on the offensive. Risky, relies on dodge immunity. Cheaper resources make it feel more active than the others.
- **Invulnerability frames**: adds dodge i-frames (AF) up to a cap; the dodge's total length stays fixed (see Dodge in [combat.md](../combat.md)).
- **Resource reduction**: lowers the **Mana and Stamina** cost of every action (attacks, Specials, dodges, parries, blocks). **Proposed**: a percentage with a cap, e.g. −0.3% per point, capped at −30%.
- **Defense: Glancing Blows**: part of the damage taken becomes **gray health**, recovered by dealing damage (see [defenses.md](defenses.md)).

## Spirit: the Cleric
**Identity**: the big Super and Ultimate fighter, with a **battery play style**: build the Super gauge faster than anyone, hold more of it than anyone (more than 3 bars), then spend it on big effects (big AoEs, big AoE heals, clutch moments). Good with Specials. Defensively it recovers fast from small hits but is vulnerable to big ones.
- **Super gauge generation** (**Decided**, Spirit's main bonus): the Super gauge fills faster (today 1 point per point of damage dealt, 100 per bar). **Proposed**: +1% gauge gain per point.
- **Super gauge capacity** (**Decided**): Spirit raises the Super gauge's capacity **gradually**, so a Spirit fighter can hold **more than 3 bars**, including partial bars (e.g. 3.5). **Proposed**: +2.5 gauge points per Spirit point (100 per bar), so 20 Spirit = 3.5 bars, 40 = 4, 80 = 5. See [skills.md](../skills.md#super-gauge-supers-and-ultimates) for how the gauge shows it. Supers still cost 1 bar and Ultimates 3, so the extra bars mean more Supers in a row or an Ultimate with a Super ready behind it.
- **Defense: Health and Health regeneration**: raises max Health and Health regeneration (see [defenses.md](defenses.md)).

## Dexterity (neutral)
- **Keeps its current role**: speeds up attacks and Specials as a whole (SF, AF and RF shrink together), not Supers, Ultimates or defense; and movement speed (see Scaling in [combat.md](../combat.md)).
- **Proposed**: Dexterity gives no damage scaling of its own. It fits every archetype as a secondary stat. Today the Hunting Bow has a small Dexterity weight (30); see the open question in [weapons.md](weapons.md).

## Levels and stat points
- Unchanged: **max level 60**, each level gives **stat points (5 to start)** plus base Health, Mana, Stamina and carry capacity (see [progression.md](../progression.md)).
- **Proposed** budget check: 5 points × 59 levels = 295 points. A pure build can push one combat stat past 100; a hybrid gets two stats to about 60–70 each; Dexterity competes for the same points.
- Base Health, Mana and Stamina from levels keep a fighter with 0 in a stat playable (a Strength build still has some Mana, a Wizard still has some Health).

## Removed stats
- **Endurance** is removed. Its Stamina moves to **Strength**; its carry capacity moves to **Strength**. In the old weapon classes it scaled Holy weapons; that role goes to **Spirit**.
- **Strength → Health** moves to **Spirit → Health**.
- **Strength → physical attack damage** becomes **Strength → Blunt damage** (and the Strength weapons and hybrids).
- **Precision → critical hit chance** is not in the diagram. **Proposed**: removed (open question).

## Open questions
1. **Precision and critical hits**: drop critical hits, or keep them on Precision on top of i-frames and cost reduction?
2. **Carry weight penalties**: today there are none (you can carry it or you can't). Should being near the limit slow the dodge (souls-like equip load), so Strength matters past the threshold?
3. **Soft caps**: should each stat have diminishing returns past a point (e.g. 40 and 80), to reward hybrids?
4. **Dexterity**: should it scale any weapon's damage (e.g. bows, knives), or stay purely speed?
5. **Respec**: can a family member reassign stat points (e.g. at the castle), or are points final?
