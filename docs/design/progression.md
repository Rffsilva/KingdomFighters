# Progression: Stats, Leveling and Family

## Stats

> The [Soft Class System](soft-classes/README.md) replaced the old stat list. Its stats and levels are **built** (2026-10-14); see [stats.md](soft-classes/stats.md) for what each stat does.

| Stat | Kind | Governs |
|---|---|---|
| **Strength** | Combat | Flat bonus to melee damage |
| **Intelligence** | Combat | Max Mana, Mana regeneration |
| **Precision** | Combat | Dodge i-frames (capped), Stamina cost reduction |
| **Spirit** | Combat | Super gauge gain and capacity |
| **Dexterity** | Secondary | Speed of attacks and Specials, movement speed |
| **Endurance** | Secondary | Max Stamina, Stamina regeneration |
| **Carry Weight** | Secondary | Carry capacity (equip weight) |

- Stats drive weapon and Skill scaling (see [weapons.md](soft-classes/weapons.md)) and the odds of each option appearing in offers (see [skills.md](skills.md)). Every stat has diminishing returns.
- **Weapon types** scale with stats per type: each weapon has its own Melee, Ranged, Magic and/or Holy scaling. See [equipment-and-loot.md](equipment-and-loot.md).
- **In the prototype**, fighters have a level (1 to 30) and the 7 stats (0 by default). The Training Room's Character tab sets the level and the stats (in steps of 5). The ten archetype presets (one per archetype) are level 30, the max.

## Leveling
- **Max level is 30** (decided 2026-10-16, was 60; `StatRules.max_level`). A higher `level` counts as 30.
- Each level gives **stat points (5 to start)** plus base **Health, Mana, Stamina and carry capacity**. **Proposed** (built): per level past 1, +16 Health (raised from 2 in the 2026-10-14 balancing pass), +1 Mana, +1 Stamina, +1 carry capacity and 5 stat points (see [stats.md](soft-classes/stats.md#levels-and-stat-points)).
- Specials, Supers and Ultimates unlock on a level schedule (see [skills.md](skills.md)).
- **Age is not a factor.**

## Family
- The player **names their family**.
- The family has **multiple characters**, each with their own stats and Skills.
- **New family members start at level 1.**
- Family members can **mentor** each other (see [skills.md](skills.md)).
