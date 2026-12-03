# Skill design guide

The philosophy behind every Skill (Specials, Supers and Ultimates) in Kingdom Fighters, written by the user (2026-10-16). It is the base for designing all the game's Skills, so they come out balanced and meaningful. The Skills themselves are listed in [skills.md](skills.md).

## The Skill star chart

![The Skill star chart: an octagon with eight axes (Range, Area, Hitstun, Duration, Displacement, Utility, Damage, Cast time; the picture still shows CC, redrawn later), showing the beam example](images/skill-star-chart.svg)

The star chart is the main tool for understanding a Skill: every Skill is charted inside this octagon, with a value on each of its eight axes. The sum of all the points on the chart is the Skill's **budget**. The budget sets how much a Skill costs to cast and how many stat requirements it has: the more budget it spends, the more it costs and the more stats a fighter needs to unlock it.

### The axes

- **Damage**: the Skill's base damage. For spells this is a flat number; for Skills that are attacks it is a percent of the weapon's base damage, like the light, medium and heavy attacks.
- **Cast time**: how fast the Skill comes out, and how few recovery frames it has. The faster the Skill, the more points it has in Cast time.
- **Range**: the distance the Skill travels: how far a beam reaches, or how far a melee Skill moves its user.
- **Area**: the Skill's area of effect, how big its hitbox is. The bigger the hitbox, the more points in Area.
- **Hitstun**: how much hitstun the Skill deals. This matters for Skills meant to combo, and it also tells how safe the Skill is to throw out.
- **Duration** (changed 2026-10-31, replaces CC): how long the Skill itself stays on the field and keeps acting after the cast: a zone, a carpet of fire, energy balls orbiting the user, a familiar. A one-hit strike scores 0. Seconds past a 15 frame grace: 0.5, 1, 1.5, 2, 3, 4, 5, 6, 8, 10 for points 1 to 10. Buff and status lengths are not counted here, they count in Utility.
- **Displacement**: how much the Skill moves the targets it hits: how far it pulls enemies in (to group them up for a big damage Skill next) or pushes them back (to keep them away).
- **Utility**: everything the Skill does that is not damage: crowd control (status strength x seconds, times 1.5), buffs, healing, invulnerable frames and passing through enemies. Breakpoints 1, 3, 5, 8, 12, 17, 24, 32, 42, 55. The Skill card shows its CC, Buff and Heal parts. See [class-identity.md](class-identity.md).

### Range vs Area

Range is how far a Skill travels; Area is how much space its effect covers. A small fireball has high Range and low Area. An earthquake around the player has high Area and low Range. A thick beam that crosses the whole screen has high Area and high Range.

**Ground casts have a spell range, not a fixed distance** (decided 2026-10-30, built): an area planted where it is cast (Static Shock, Hailstorm, Pillar of Judgment and the like; a projectile with speed 0 and no fuse, spawning farther than 60 px, `CombatSim.is_ground_cast`) does not land a fixed distance ahead. Its `spawn_distance` is the **spell range**: it lands on the nearest opponent inside that range, in the cone of the held direction, not behind a wall; with nobody there it lands at the full distance. Every new area Skill that is cast at a distance follows this.

### Poise (Specials only)

A **Special** also spends budget on its **Poise**: light, medium or heavy. Supers and Ultimates have their own poise levels (super and ultimate poise), so Poise is not part of their budget; only Specials define it. Poise is worth **light 0, medium 3, heavy 6** points (the user, 2026-10-16), so a heavier Poise takes a big share of a Special's budget.

## Cast time as a lever

Decided with Ricardo 2026-12-03, numbers **Proposed**. The cast bar is a lever of a Skill's strength, and **Cast time stays one of the eight axes** (faster = more points).

- **What is scored.** A CAST Special is scored on its real cast bar: its startup alone (a bar is a wait the player chose to stand through; the recovery after it no longer counts). Every other Skill is scored on startup plus the last follow-up's recovery, as before. The breakpoints are the same (`CAST_FRAMES` in `tools/skill_chart.py`: 54 frames or less is 1 point, 16 or less is 10). With the 2026-12-03 shorter casts (x0.75) a 1.2 s bar (72 frames) scores 0 and a 0.4 s bar (23 frames) scores 7.
- **The two nodes.** Patient cast (bar +50%, damage and healing +10% on top of the cast power rule) lowers the score: it spends Cast time points to buy Damage. Snap cast (an instant start in 10 frames, damage and healing -25%) raises it: it sells Damage for Cast time. Read both off the table "Cast nodes" in [skill-charts.md](../content/skill-charts.md) (raw frames and score for the base Skill and for each node).
- **Cost.** A Special's cost is its `mana_cost`; the retired `cooldown_ticks` line is no longer read as cost. A control Special's cooldown (a rooting or slowing status, or Interrupt) counts as part of its cost as well. Both are in the `--json` dump of `tools/skill_chart.py` as `cost`.

## Purposes

Every Skill also has a **primary purpose** (combo starter, extender or finisher, reversal, mobility, control, ...) read from its chart and data: see [skill-purposes.md](skill-purposes.md). Design a Skill for a purpose first, then check the chart shows it.

## Recording the chart

Most of the axes are objective, some are not, but a Skill designer should always keep the chart in mind when designing a new Skill. Each axis scores **0 to 10** (the user, 2026-10-16). Estimate how many points the Skill has on each axis and **save the values with the Skill** (in [skill-charts.md](../content/skill-charts.md), which `tools/skill_chart.py` fills from the Skills' data; the chart itself is a visualization), so anyone (or any AI) designing the next one knows what kind of Skills an archetype already has.

Example: the beam Skill (a Special) from the Range vs Area note:

| Axis | Points |
|---|---|
| Damage | 3 |
| Cast time | 4 |
| Range | 6 |
| Area | 3 |
| Hitstun | 2 |
| Duration | 0 |
| Displacement | 4 |
| Utility | 0 |
| Poise | 3 (medium) |
| **Total budget** | **25** |

## Budget rules

- **Diversity**: each archetype should have a good balance of every axis within each category (Specials, Supers, Ultimates): not every Special of a class should be, say, a long-range projectile.
- **Budgets balanced within a category**: Skills of the same category should have comparable budgets.
- **Supers and Ultimates sit at the same budget**: they don't have a cost as such (they spend the Super gauge: 1 bar for a Super, 3 for an Ultimate), so every Super is around the same budget, and every Ultimate too.
- **Specials pay for their budget**: a Special that spends more budget costs more Mana and Stamina, and needs more stats (a higher tier of requirements, see [skill-archetypes.md](../content/skill-archetypes.md)).

## Open questions

- **Budget targets**: the budget a Super and an Ultimate should sit at, and how a Special's budget maps to its requirement tier. A Special's Mana follows its budget since the 2026-10-16 redo (**Proposed**: 10 + 0.75 × budget, rounded to 5, 20 to 40; buffs and heals keep theirs).
- **Shapes no number can fix**: Range on most Ultimates and on the Barbarian's and Crusader's Specials, and Area on the Ranger's Specials, stay low after the redo, which only changed numbers. Filling them takes new Skill shapes (a long-range Ultimate, a wide Ranger sweep).
