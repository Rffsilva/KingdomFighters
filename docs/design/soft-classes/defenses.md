# Defenses

Part of the [Soft Class System](README.md). **Defenses come from armor, not from stats** (decided 2026-10-14, similar to Path of Exile). There are four defenses, one per combat stat, and **one armor type per stat** that gives it. Every fighter can have any of them (players, enemies and bosses alike, so PvP stays symmetric). At no armor, a fighter has only base Health.

**Built** (2026-10-14): **Plate** and **Arcane** armor (with the Barrier) are in the sim, as `ArmorData.armor_type`, `requirement` and `barrier`. **Duelist**, **Vestments** and the hybrid armor types are not built. Untyped pieces from before the armor types (the Normal leather set, the Brigand Chief's Iron Helm) have no requirement and keep their defense.

| Armor type | Requires | Defense it gives | Good against | Weak against |
|---|---|---|---|---|
| **Plate** (**Proposed** name) | **Strength** | **Armor** | Everything, a steady cut on every hit | Nothing in particular, but it's the heaviest |
| **Arcane** (**Proposed** name) | **Intelligence** | **Barrier** | Pokes and chip damage (it recharges fast) | Big hits (they go straight through) and constant pressure |
| **Duelist** (**Proposed** name) | **Precision** | **Glancing Blows** | Trading, if you hit back | Playing passively (gray health decays) |
| **Vestments** (**Proposed** name) | **Spirit** | **Health and regeneration** | Many small hits (regenerated between exchanges) | Big hits and burst |

## Armor types (decided)
- **4 pure armor types**, one per combat stat, each with **a requirement in its stat** and giving **that stat's defense**. Example: armor that gives Barrier requires Intelligence.
- **6 hybrid armor types**, one per hybrid, requiring **both stats** and giving **both defenses** (see the table below).
- **Weight matters**: every armor type comes in light to heavy pieces. **Light armor gives a little of its defense; heavy armor gives much more.** Wearing heavy armor takes carry capacity, so going tankier costs points in the **Carry Weight** stat.
- This makes **defense an active choice** (spend points on Carry Weight to be tankier) while keeping each defense's identity.
- **Proposed**: a piece's stat requirement grows with its weight and material tier (e.g. light Arcane gloves need Int 10, a heavy Arcane robe Int 40). Meeting the requirement is a gate only: the stat doesn't make the defense stronger.
- **Proposed**: a set mixes freely, so a fighter can wear a Barrier helm with Plate pants if they meet both requirements.
- **Built**: a piece below its requirement gives nothing (no defense, no Barrier), but its weight still counts. The two built sets are **Warlord** (Plate, worn by the Barbarian preset) and **Arcane** (worn by the Wizard preset); see [equipment-and-loot.md](../equipment-and-loot.md).

| Hybrid armor (**Proposed** name) | Archetype | Requires | Defenses | Look |
|---|---|---|---|---|
| **Brigandine** | Gladiator | Strength / Precision | Armor + Glancing Blows | Riveted leather and plates, arena straps |
| **Templar Mail** | Crusader | Strength / Spirit | Armor + Health regeneration | Chainmail under a holy tabard |
| **Barkhide** | Druid | Strength / Intelligence | Armor + Barrier | Hardened bark and hide, living vines |
| **Shadowweave** | Assassin | Intelligence / Precision | Barrier + Glancing Blows | Close-fitting dark cloth with frost runes |
| **Runecloth** | Scholar | Intelligence / Spirit | Barrier + Health regeneration | Layered robes inked with sacred script |
| **Pilgrim Wraps** | Monk | Precision / Spirit | Glancing Blows + Health regeneration | Bound cloth wraps and prayer beads |

Hybrid armor gives both defenses at about half strength each, so it feels like a middle ground.

## Armor (Plate, Strength)
- **Already in the game**: armor pieces have defense, and damage taken is multiplied by `50 / (50 + total defense)` (the scale was 100 until the 2026-10-14 balancing pass; the Warlord set's 30 defense now cuts about 38%) (see [equipment-and-loot.md](../equipment-and-loot.md)). In this design, only Plate (and its hybrids) gives this defense. Built: Plate pieces need Strength (the Warlord set needs Str 10 to 40 per piece).
- The most reliable defense: it works on every hit, all the time, with no timing or upkeep.

## Barrier (Arcane armor, Intelligence)
The user's definition: **a fast-recharging shield on top of Health that recovers when you don't take damage for a while. It doesn't protect from big hits: a hit bigger than the Barrier breaks it and the rest goes into Health, so a Wizard can still be one-shot.**
- **Built** (2026-10-14) with the numbers below. Every one is a variable in `StatRules` (Barrier group).
- Shown as a separate bar **over the Health bar** (built: a violet band over the Health bars, `ArtStyle.barrier`).
- **Max Barrier** is the total from the armor worn. **Proposed**: e.g. 5 per light piece, up to 20 per heavy piece. Built: the Arcane set gives 40 / 25 / 100 / 60 (225 in all; 45 before the 2026-10-14 balancing pass, which made Health about 4 times bigger).
- Damage hits the **Barrier first**; Health only once the Barrier is empty.
- **Regeneration**: after a delay with **no damage taken** (**Proposed**: 4 seconds, 240 ticks), the Barrier refills quickly (**Proposed**: full in 2 seconds). Any damage, even 1 point, resets the delay.
- **Overflow**: the hit that **breaks** the Barrier passes the rest of its damage into Health (a variable: overflow %, default 100%). The Barrier soaks pokes and chip damage, not big hits.
- **Proposed**: the Barrier keeps regenerating during the fighter's own actions. Casting from range is the Wizard's game, so only taking damage stops it.

## Glancing Blows (Duelist armor, Precision)
The user's definition: **part of the damage taken becomes gray health. Gray health decays rapidly but can be recovered by dealing damage.**
- When a hit lands, Health drops by the full amount, but **a share of it is shown as gray health** (a gray part of the Health bar above the current value).
- **Conversion %** is the total from the armor worn, up to **40%** in full heavy Duelist armor (carried over from the earlier "40% at max Precision" decision). **Proposed**: e.g. 2% per light piece, up to 10% per heavy piece.
- **Decay**: gray health drains away fast. **Proposed**: after 0.5 seconds, 20 gray health per second.
- **Recovery**: dealing damage turns gray health back into real Health. **Proposed**: 1 Health per point of damage dealt (a variable), up to the gray amount.
- New hits add to the gray amount (it stacks); taking a hit doesn't wipe the gray already there.
- This is what makes Precision **active**: after getting hit, going back on the offensive gets the damage back. Paired with Precision's extra dodge i-frames and cheaper Stamina, it rewards staying in the fight.

## Health and Health Regeneration (Vestments, Spirit)
- **Max Health** and **Health regeneration** are the totals from the armor worn. **Proposed**: e.g. +5 Health and +0.5 Health per second per light piece, up to +20 Health and +2 per second per heavy piece.
- Regeneration **never stops**: no delay after damage (unlike the Barrier).
- **The battery**: small hits are regenerated between exchanges; a big hit or a long combo takes a chunk that regeneration only slowly refills. Burst damage is its weakness.
- **Proposed**: regeneration also refills a gray part of the bar first (it sits right above current Health), so Glancing Blows and regeneration don't double-count.

## How they stack (order of a hit)
**Proposed** order, for every hit (attack, Special, Super, Ultimate, projectile):
1. Base damage, with the attacker's scaling (see [weapons.md](weapons.md)), plus Strength's flat bonus on the melee hits of Melee weapons.
2. **Damage type** modifier, if types get resistances (open question in [damage-types.md](damage-types.md)).
3. **Armor**: `× 50 / (50 + defense)`.
4. **Barrier** absorbs what's left; if it breaks, the rest goes on.
5. **Health** takes the rest; **Glancing Blows** turns a share of it into gray health.
6. **Health regeneration** keeps running in the background.

## Blocking, parrying and dodging
- Unchanged: **parry** and **block** stop a hit (blockstun, no damage), the **dodge** is immune during its AF.
- **Proposed**: a blocked hit triggers nothing (no Barrier delay reset, no gray health), since no damage was taken. Built that way for the Barrier.

## Open questions
1. **Armor type names**: Plate, Arcane, Duelist and Vestments, and the hybrid names, are proposals.
2. **Barrier delay**: what counts as "a while" (my proposal: 4 seconds)? Does the Wizard's own casting pause it?
3. **Glancing recovery**: which damage recovers gray health: all damage, or only weapon attacks (like Mana)? 1 Health per point of damage dealt?
4. **Gray vs regeneration**: does Health regeneration refill gray health first, or are they separate?
5. **Enemies**: do enemies wear armor types too, or get their defenses directly (e.g. a mage enemy with a Barrier)?
6. **UI**: Barrier on top of the Health bar, gray health inside it: is that the look you want?
