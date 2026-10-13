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
| **Strength** | Carry weight, max Stamina | Armor | Blunt damage, Strength weapons and abilities |
| **Intelligence** | Max Mana, Mana regeneration | Barrier | Arcane damage, Intelligence weapons and abilities |
| **Precision** | Dodge i-frames, Mana and Stamina cost reduction | Glancing Blows | Pierce damage, Precision weapons and abilities |
| **Spirit** | Special gauge generation | Max Health, Health regeneration | Holy damage, Spirit weapons and abilities |
| **Dexterity** | Speed of attacks and Skills, movement speed | None | Nothing directly (**Proposed**) |

## Strength: the Barbarian
**Identity**: strong, heavily armored, carries a lot of weight. Big weapons, big armor, brutish.
- **Carry weight**: raises carry capacity (equip weight), so heavy armor and big weapons can be worn. Today carry capacity only limits what can be equipped, with no other penalty (see [equipment-and-loot.md](../equipment-and-loot.md)).
- **Stamina**: raises max Stamina, so a Strength fighter can swing, block and dodge longer.
- **Defense: Armor** (see [defenses.md](defenses.md)). Strength doesn't give defense by itself: it lets the fighter wear the heavy armor that does.
- **Proposed**: Strength also scales the armor's effect a little, so a weak fighter in heavy plate isn't as good as a strong one (open question below).

## Intelligence: the Wizard
**Identity**: the primordial Skill user. Plays from afar. Can take one big hit, but must stay out of harm to recover.
- **Mana**: raises max Mana.
- **Mana regeneration**: raises passive Mana regeneration (today a flat number, prototype 3 per second).
- **Defense: Barrier**, a shield bar on top of Health whose size scales with Intelligence (see [defenses.md](defenses.md)).

## Precision: the Fencer
**Identity**: the active play style. Damage is mitigated by going back on the offensive. Risky, relies on dodge immunity. Cheaper resources make it feel more active than the others.
- **Invulnerability frames**: adds dodge i-frames (AF) up to a cap; the dodge's total length stays fixed (see Dodge in [combat.md](../combat.md)).
- **Resource reduction**: lowers the **Mana and Stamina** cost of every action (attacks, Skills, dodges, parries, blocks). **Proposed**: a percentage with a cap, e.g. −0.3% per point, capped at −30%.
- **Defense: Glancing Blows**: part of the damage taken becomes **gray health**, recovered by dealing damage (see [defenses.md](defenses.md)).

## Spirit: the Cleric
**Identity**: the big Super and Ultimate fighter. Good with Skills, but built around big effects: big AoEs, big AoE heals, clutch moments. A big damage battery: recovers fast from small hits, vulnerable to big ones.
- **Special gauge generation**: the Special gauge fills faster (today 1 point per point of damage dealt, 100 per bar). **Proposed**: +1% gauge gain per point.
- **Defense: Health and Health regeneration**: raises max Health and Health regeneration (see [defenses.md](defenses.md)).

## Dexterity (neutral)
- **Keeps its current role**: speeds up attacks and Skills as a whole (SF, AF and RF shrink together), not Supers, Ultimates or defense; and movement speed (see Scaling in [combat.md](../combat.md)).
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
2. **Strength and armor**: does Strength only allow heavier armor (carry weight), or does it also make armor stronger?
3. **Carry weight penalties**: today there are none (you can carry it or you can't). Should being near the limit slow the dodge (souls-like equip load), so Strength matters past the threshold?
4. **Soft caps**: should each stat have diminishing returns past a point (e.g. 40 and 80), to reward hybrids?
5. **Dexterity**: should it scale any weapon's damage (e.g. bows, knives), or stay purely speed?
6. **Respec**: can a family member reassign stat points (e.g. at the castle), or are points final?
