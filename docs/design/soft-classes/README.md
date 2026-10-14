# Soft Class System

Status: **design only, not built.** Decided by the user on 2026-10-13, reworked on 2026-10-14 (defenses on armor, secondary stats, diminishing returns). Items marked **Proposed** are Claude's suggestions, not confirmed.

This replaces the weapon classes (Melee, Magic, Holy, Ranged) and the old stat list (see "What it replaces" below).

## The idea in one paragraph
There are no classes to pick. A fighter's **class is what their stats and weapons make them**. There are **4 combat stats**: **Strength, Intelligence, Precision and Spirit**. Each one has its own **weapons, damage type, resource influence, armor type and archetype** (a fantasy direction). Every pair of combat stats makes a **hybrid** with its own archetype, damage type, weapons and armor, so there are **10 archetypes** in all (4 pure, 6 hybrid). **Secondary stats** (Dexterity, Carry Weight and a third to choose) help every build equally. **Defenses come from armor, not stats**: each armor type requires its stat and gives its defense, and heavier armor gives more of it, so tankiness costs Carry Weight. Every stat has **diminishing returns past 20, 40 and 80**, so a build chooses between one damage stat plus utility, or two damage stats and less utility. Every stat starts at **0**, and there is **no restriction** on where points go.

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

| Stat | Archetype | Damage type | Influences | Its armor's defense | Common weapons |
|---|---|---|---|---|---|
| **Strength** | The Barbarian | Blunt | Flat melee damage bonus, Stamina | **Armor** | Colossal Weapons, Hammers, Shields |
| **Intelligence** | The Wizard | Arcane | Mana, Mana regeneration | **Barrier** | Staffs, Wands, Catalysts |
| **Precision** | The Fencer | Pierce | Invulnerability frames, Stamina cost reduction | **Glancing Blows** | Crossbows, Rapiers, Spears |
| **Spirit** | The Cleric | Holy | Super gauge generation and capacity (more than 3 bars) | **Health and Health regeneration** | Sceptres, Seals, Morning Stars |

## The 6 hybrids

| Stats | Archetype | Damage type | Weapons |
|---|---|---|---|
| Strength / Precision | The Gladiator | Slash | Axes, Halberds |
| Strength / Spirit | The Crusader | Fire | Flails, Holy Shields |
| Strength / Intelligence | The Druid | Nature | Clubs, Scythes |
| Intelligence / Precision | The Assassin | Ice | Crystal Knives, Spellblades |
| Intelligence / Spirit | The Scholar | Sacred | Tomes, Scrolls |
| Precision / Spirit | The Monk | Lightning | Fist Weapons, Whips / Chains |

Hybrids are **middle grounds**: they take the resource influences and play style of both parents, and their armor gives both defenses at about half strength each (see [archetypes.md](archetypes.md) and [defenses.md](defenses.md)).

## Identities (the user's words, lightly edited)
- **Strength**: the best melee damage dealer. Big weapons, brutish.
- **Intelligence**: the primordial Special user. Plays from afar. Its armor's fast-recharging Barrier soaks pokes, but a big hit goes straight through.
- **Spirit**: the big Super and Ultimate fighter. Good with Specials, but focused on big effects: big AoEs, big AoE heals, things to trigger in clutch moments. A battery play style: builds the Super gauge faster than anyone, holds more than 3 bars, and spends it.
- **Precision**: the active play style. Damage is mitigated by going back on the offensive. Risky play relying on dodge immunity. Reduced Stamina costs make it feel more active than the others.
- **Secondary stats**: Dexterity, Carry Weight and a third to choose, outside the diagram (see [stats.md](stats.md)).

## Documents

| File | Covers |
|---|---|
| [stats.md](stats.md) | Combat and secondary stats, diminishing returns, what each one influences, removed stats |
| [defenses.md](defenses.md) | Armor types, and the defenses they give (Armor, Barrier, Glancing Blows, Health regeneration) |
| [damage-types.md](damage-types.md) | The 10 damage types, on weapons and on Specials, Supers and Ultimates |
| [weapons.md](weapons.md) | Weapon families per stat and hybrid, scaling, and **open questions for each weapon** |
| [archetypes.md](archetypes.md) | The 10 archetypes as fantasy direction, stat requirements on Specials, Supers and Ultimates |

## What it replaces
- **Stats**: Strength, Dexterity, Endurance, Intelligence, Precision becomes **Strength, Intelligence, Precision, Spirit** plus the secondary stats **Dexterity, Carry Weight** and a third. **Endurance is removed** (its Stamina moves to Strength, its carry capacity becomes Carry Weight). **Spirit is new.**
- **Weapon classes** (Melee, Magic, Holy, Ranged) and **Skill classes** (Martial, Magic, Incantation, Ranged, Neutral) are replaced by the stat each weapon or Skill belongs to. This supersedes the earlier plan in the project files (`plans/weapon-classes-plan.md`), which was built and merged; that code stays until this design is implemented.
- **Precision → critical hit chance** is not in the diagram. **Proposed**: drop it (open question in [stats.md](stats.md)).
- **Strength → Health** is removed: Health comes from levels and Spirit armor.

## In the game today (for whoever implements this)
- `scripts/sim/fighter_stats.gd` and `scripts/sim/stat_scaling.gd` hold `strength`, `dexterity`, `endurance`, `intelligence`, `precision`. Implementing this means removing `endurance` and adding `spirit`, `carry_weight` and the third secondary stat.
- `ActionData.WeaponClass` (`NONE, MELEE, MAGIC, HOLY, RANGED`), `WeaponData.weapon_class` and `ActionData.required_class` are the old class system. Stats only scale damage and heals today.
- Health regeneration, Mana regeneration and Stamina regeneration exist as flat numbers on `FighterStats`. Barrier, gray health and damage types don't exist yet.
