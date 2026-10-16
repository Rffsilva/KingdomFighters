# Soft Class System

Status: **partly built** (2026-10-14: stats, levels, diminishing returns, weapon types, Plate and Arcane armor, Skill requirements shown but not enforced; see "In the game today"). Decided by the user on 2026-10-13, reworked on 2026-10-14 (defenses on armor, secondary stats, diminishing returns). Items marked **Proposed** are Claude's suggestions, not confirmed.

This replaces the weapon classes (Melee, Magic, Holy, Ranged) and the old stat list (see "What it replaces" below).

## The idea in one paragraph
There are no classes to pick. A fighter's **class is what their stats and weapons make them**. There are **4 combat stats**: **Strength, Intelligence, Precision and Spirit**. Each one has its own **weapons, damage type, resource influence, armor type and archetype** (a fantasy direction). Every pair of combat stats makes a **hybrid** with its own archetype, damage type, weapons and armor, so there are **10 archetypes** in all (4 pure, 6 hybrid). **Secondary stats** (Dexterity, Carry Weight and Endurance) help every build equally. **Defenses come from armor, not stats**: each armor type requires its stat and gives its defense, and heavier armor gives more of it, so tankiness costs Carry Weight. Every stat has **diminishing returns** (120% per point up to 20, 100% to 60, 75% to 80, 50% after), so a build chooses between one damage stat plus utility, or two damage stats and less utility. Every stat starts at **0**, and there is **no restriction** on where points go.

## The diagram

The user's diagram puts the 4 stats at the corners of a square: Strength top left, Precision top right, Intelligence bottom left, Spirit bottom right. Each side and each diagonal is a hybrid of the two stats it joins.

- **Sides**: Strength–Precision (Gladiator), Precision–Spirit (Monk), Spirit–Intelligence (Scholar), Intelligence–Strength (Druid).
- **Diagonals**: Strength–Spirit (Crusader), Intelligence–Precision (Assassin).

| | Strength | Intelligence | Precision | Spirit |
|---|---|---|---|---|
| **Strength** | Barbarian | Druid | Gladiator | Crusader |
| **Intelligence** | Druid | Wizard | Assassin | Scholar |
| **Precision** | Gladiator | Assassin | Fencer | Monk |
| **Spirit** | Crusader | Scholar | Monk | Cleric |

## The 4 combat stats at a glance

| Stat | Archetype | Influences | Its armor's defense | Common weapons |
|---|---|---|---|---|
| **Strength** | The Barbarian | Flat melee damage bonus | **Armor** | Colossal Weapons, Hammers, Shields |
| **Intelligence** | The Wizard | Mana, Mana regeneration | **Barrier** | Staves, Wands, Catalysts |
| **Precision** | The Fencer | Invulnerability frames, Stamina cost reduction | **Glancing Blows** | Crossbows, Rapiers, Bows |
| **Spirit** | The Cleric | Super gauge generation and capacity (more than 3 bars) | **Health and Health regeneration** | Sceptres, Seals, Ceremonial Whips |

## The 6 hybrids

| Stats | Archetype | Weapons |
|---|---|---|
| Strength / Precision | The Gladiator | Axes, Halberds |
| Strength / Spirit | The Crusader | Flails, Morning Stars |
| Strength / Intelligence | The Druid | Clubs, Spears |
| Intelligence / Precision | The Assassin | Spellblades, Ritual Daggers |
| Intelligence / Spirit | The Scholar | Tomes, Scrolls |
| Precision / Spirit | The Monk | Spirit Fists, Scythes |

Hybrids are **middle grounds**: they take the resource influences and play style of both parents, and their armor gives both defenses at about half strength each (see [archetypes.md](archetypes.md) and [defenses.md](defenses.md)).

## Identities (the user's words, lightly edited)
- **Strength**: the best melee damage dealer. Big weapons, brutish.
- **Intelligence**: the primordial Special user. Plays from afar. Its armor's fast-recharging Barrier soaks pokes, but a big hit goes straight through.
- **Spirit**: the big Super and Ultimate fighter. Good with Specials, but focused on big effects: big AoEs, big AoE heals, things to trigger in clutch moments. A battery play style: builds the Super gauge faster than anyone, holds more than 3 bars, and spends it.
- **Precision**: the active play style. Damage is mitigated by going back on the offensive. Risky play relying on dodge immunity. Reduced Stamina costs make it feel more active than the others.
- **Secondary stats**: Dexterity, Carry Weight and Endurance, outside the diagram (see [stats.md](stats.md)).

## Documents

| File | Covers |
|---|---|
| [stats.md](stats.md) | Combat and secondary stats, diminishing returns, what each one influences, removed stats |
| [defenses.md](defenses.md) | Armor types, and the defenses they give (Armor, Barrier, Glancing Blows, Health regeneration) |
| [damage-types.md](damage-types.md) | The 10 damage types, now design identities (damage works through the 4 weapon types) |
| [weapons.md](weapons.md) | Weapon types (Melee, Ranged, Magic, Holy) and their scaling, weapon families per stat and hybrid, and **open questions for each weapon** |
| [archetypes.md](archetypes.md) | The 10 archetypes as fantasy direction, stat requirements on Specials, Supers and Ultimates |

## What it replaces
- **Stats**: Strength, Dexterity, Endurance, Intelligence, Precision becomes **Strength, Intelligence, Precision, Spirit** plus the secondary stats **Dexterity, Carry Weight and Endurance** (Endurance now only gives Stamina; its carry capacity became Carry Weight). **Spirit is new.**
- **Weapon classes** (Melee, Magic, Holy, Ranged) **stay as weapon types** (decided 2026-10-14), with two changes: a weapon can have **several types**, with **one scaling** for all of them that converts into the wielder's **Power** (2026-10-16; per-type scalings are gone). **Skill classes** become the same four types plus **Neutral** (Martial becomes Melee, Incantation becomes Holy). Each weapon and Skill also belongs to a stat or hybrid as its design identity.
- **Precision → critical hit chance** is not in the diagram. **Proposed**: drop it (open question in [stats.md](stats.md)).
- **Strength → Health** is removed: Health comes from levels and Spirit armor.

## In the game today (for whoever implements the rest)
**Built** (2026-10-14):
- `FighterStats` has `level` (1 to 30, `StatRules.max_level`) and the 7 stats: `strength`, `intelligence`, `precision`, `spirit`, `dexterity`, `endurance`, `carry_weight`. Every number for what levels and stats do is in `scripts/sim/stat_rules.gd` (`StatRules`, set on `SimConfig.stat_rules`), with diminishing returns applied to every stat effect (see [stats.md](stats.md)).
- Weapon types: `WeaponData` has the type flags `melee`, `ranged`, `magic` and `holy`, one `scaling` (2026-10-16), a base `damage` and a `weight`. Attacks deal `ActionData.damage_percent` of the weapon's damage, spells their own `damage`; everything scales with Power (both hands' scalings, stat-weighted), two-handed weapons get +20% scaling (see [weapons.md](weapons.md#damage-and-scaling-decided-and-built-2026-10-14)). `weapon_class` is gone. Skills use `ActionData.required_class` (shown as Neutral, Melee, Magic, Holy, Ranged) and Neutral Skills use `own_scaling` (see [weapons.md](weapons.md)).
- Armor types: `ArmorData` has `armor_type` (`NONE`, the 4 pure types and the 6 hybrids), `requirement` (in each of a hybrid's two stats), `defense`, `barrier`, `glancing_percent`, `health` and `health_regen_milli`. Plate (Strength) gives defense, Arcane (Intelligence) Barrier, Duelist (Precision) Glancing Blows and gray health (2026-10-16), Vestments (Spirit) Health and Health regeneration (2026-10-16); hybrids give both (see [defenses.md](defenses.md)).
- Skill stat requirements: `ActionData.requires_strength`, `requires_intelligence`, `requires_precision`, `requires_spirit`, `requires_dexterity`. Shown in the Character tab, **not enforced** by the sim yet.
- The ten archetype presets (Barbarian, Wizard, Fencer, Cleric, Gladiator, Crusader, Druid, Assassin, Scholar, Monk) are level 30 fighters built on these rules (see [skills.md](../skills.md)).

**Not built yet**:
- Pure Vestments pieces, and the Templar Mail, Barkhide and Runecloth hybrids as their own types (their presets still wear stand-ins; the mechanics exist since 2026-10-16).
- Damage types, the hybrid weapon families, and any carry capacity penalty (equip weight is counted and shown only).
