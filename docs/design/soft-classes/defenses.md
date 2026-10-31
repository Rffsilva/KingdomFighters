# Defenses

Part of the [Soft Class System](README.md). **Defenses come from armor, not from stats** (decided 2026-10-14, similar to Path of Exile). There are four defenses, one per combat stat, and **one armor type per stat** that gives it. Every fighter can have any of them (players, enemies and bosses alike, so PvP stays symmetric). At no armor, a fighter has only base Health.

**Built** (2026-10-14): **Plate** and **Arcane** armor (with the Barrier) are in the sim, as `ArmorData.armor_type`, `requirement` and `barrier`. **Built** (2026-10-16): **Delayed damage** (`glancing_percent`, reworked into Delayed damage the same day), armor **Health and Health regeneration** (`health`, `health_regen_milli`) and the **hybrid armor types** (one `requirement` needed in both stats). Every armor type has a set, worn by its archetype's preset: **Duelist** (the Ranger), **Vestments** (the Cleric's Dawn Vestments), **Brigandine** (the Gladiator), **Templar Mail** (the Crusader), **Barkhide** (the Druid), **Shadowweave** (the Assassin), **Runecloth** (the Scholar's Runescribe set) and **Pilgrim Wraps** (the Monk). Untyped pieces from before the armor types (the Normal leather set, the Brigand Chief's Iron Helm) have no requirement and keep their defense.

| Armor type | Requires | Defense it gives | Good against | Weak against |
|---|---|---|---|---|
| **Plate** (**Proposed** name) | **Strength** | **Armor** | Everything, a steady cut on every hit | Nothing in particular, but it's the heaviest |
| **Arcane** (**Proposed** name) | **Intelligence** | **Barrier** | Pokes and chip damage (it recharges fast) | Big hits (they go straight through) and constant pressure |
| **Duelist** (**Proposed** name) | **Precision** | **Delayed damage** | Trading, if you hit back | Playing passively (Delayed damage keeps ticking) |
| **Vestments** (**Proposed** name) | **Spirit** | **Health** | Chip damage (a bigger Health bar to wear down) | Big hits and burst |

## Armor types (decided)
- **4 pure armor types**, one per combat stat, each with **a requirement in its stat** and giving **that stat's defense**. Example: armor that gives Barrier requires Intelligence.
- **6 hybrid armor types**, one per hybrid, requiring **both stats** and giving **both defenses** (see the table below).
- **Weight matters**: every armor type comes in light to heavy pieces. **Light armor gives a little of its defense; heavy armor gives much more.** Wearing heavy armor takes carry capacity, so going tankier costs points in the **Carry Weight** stat.
- This makes **defense an active choice** (spend points on Carry Weight to be tankier) while keeping each defense's identity.
- **Proposed**: a piece's stat requirement grows with its weight and material tier (e.g. light Arcane gloves need Int 10, a heavy Arcane robe Int 40). Meeting the requirement is a gate only: the stat doesn't make the defense stronger.
- **Proposed**: a set mixes freely, so a fighter can wear a Barrier helm with Plate pants if they meet both requirements.
- ~~**Built**: a piece below its requirement gives nothing (no defense, no Barrier), but its weight still counts.~~ **Changed 2026-10-24** (the user: "Let have no requirements for the weapons and armors. The only requirement is the weight for armor."): every piece gives its defenses whatever the wearer's stats; the `requirement` data stays but isn't checked. The armor worn can't weigh more than the carry capacity (weapons don't count). The two built sets are **Warlord** (Plate, worn by the Barbarian preset) and **Arcane** (worn by the Wizard preset); see [equipment-and-loot.md](../equipment-and-loot.md).

| Hybrid armor (**Proposed** name) | Archetype | Requires | Defenses | Look |
|---|---|---|---|---|
| **Brigandine** | Gladiator | Strength / Precision | Armor + Delayed damage | Riveted leather and plates, arena straps |
| **Templar Mail** | Crusader | Strength / Spirit | Armor + Health | Chainmail under a holy tabard |
| **Barkhide** | Druid | Strength / Intelligence | Armor + Barrier | Hardened bark and hide, living vines |
| **Shadowweave** | Assassin | Intelligence / Precision | Barrier + Delayed damage | Close-fitting dark cloth with frost runes |
| **Runecloth** | Scholar | Intelligence / Spirit | Barrier + Health | Layered robes inked with sacred script |
| **Pilgrim Wraps** | Monk | Precision / Spirit | Delayed damage + Health | Bound cloth wraps and prayer beads |

Hybrid armor gives both defenses at about half strength each (half of each parent's set at the same weight tier), so it feels like a middle ground. Built (2026-10-16): a hybrid piece has one `requirement` that it needs in **both** of its stats.
- **Shadowweave gets more** (the user, 2026-10-16): Delayed damage only stagger Health damage, and the Barrier soaks damage before Health, so the Assassin's two defenses don't help each other. Shadowweave gives **about 40% more than half** of each parent (a 100 Barrier and 17% Delayed damage instead of 70 and 12% at the light tier) to stay in line with the other hybrids.

## Armor (Plate, Strength)
- **Already in the game**: armor pieces have defense, and damage taken is multiplied by `50 / (50 + total defense)` (the scale was 100 until the 2026-10-14 balancing pass; the Warlord set's 30 defense now cuts about 38%) (see [equipment-and-loot.md](../equipment-and-loot.md)). In this design, only Plate (and its hybrids) gives this defense. Built: Plate pieces need Strength (the Warlord set needs Str 10 to 40 per piece).
- The most reliable defense: it works on every hit, all the time, with no timing or upkeep.

## Barrier (Arcane armor, Intelligence)
The user's definition: **a fast-recharging shield on top of Health that recovers when you don't take damage for a while. It doesn't protect from big hits: a hit bigger than the Barrier breaks it and the rest goes into Health, so a Wizard can still be one-shot.**
- **Built** (2026-10-14) with the numbers below. Every one is a variable in `StatRules` (Barrier group).
- Shown as a separate bar **over the Health bar** (built: a violet band over the Health bars, `ArtStyle.barrier`).
- **Max Barrier** is the total from the armor worn. **Proposed**: e.g. 5 per light piece, up to 20 per heavy piece. Built: the Arcane set gives 40 / 25 / 100 / 60 (225 in all; 45 before the 2026-10-14 balancing pass, which made Health about 4 times bigger).
- Damage hits the **Barrier first**; Health only once the Barrier is empty.
- **Regeneration**: after a delay with **no damage taken** (**Proposed**: 4 seconds, 240 ticks), the Barrier refills quickly (**Proposed**: full in 2 seconds). Any damage, even 1 point, resets the delay, except Delayed damage ticks (the user, 2026-10-16).
- **Overflow**: the hit that **breaks** the Barrier passes the rest of its damage into Health (a variable: overflow %, default 100%). The Barrier soaks pokes and chip damage, not big hits.
- **Proposed**: the Barrier keeps regenerating during the fighter's own actions. Casting from range is the Wizard's game, so only taking damage stops it.

## Delayed damage (Duelist armor, Precision)
The user's definition (reworked 2026-10-16): **a share of the damage you would take from hits becomes Delayed damage. Every second you take 10% of it as direct damage, and the damage you deal takes it down.**
- **Built** (2026-10-16). Every number is a variable in `StatRules` (Delayed damage group) or on the armor.
- When a hit lands, Health takes only part of it: **the Delayed damage share goes to Delayed damage** (`FighterState.stagger_milli`), a pending amount drawn as a pale segment at the end of current Health (`ArtStyle.staggered`) with a "Staggered N" label.
- **Only Health damage from hits counts** (the user): what the Barrier soaks is never staggered, and neither is damage over time.
- **Conversion %** is the total from the armor worn (`ArmorData.glancing_percent`), up to **40%** in full heavy Duelist armor (carried over from the earlier "40% at max Precision" decision). Built: the light Duelist set gives 24% (5 / 3 / 10 / 6); **Proposed** tiers: light 24%, medium about 32%, heavy 40%.
- **Ticks**: every **60 ticks (1 second)** (`stagger_interval_ticks`), the fighter takes **10%** of the Delayed damage left (`stagger_tick_percent`) past armor: **the Barrier takes it first, then Health** (the user, 2026-10-16; a tick **doesn't delay the Barrier's refill**, the user, same day), and **at least 10** (`stagger_min_tick_damage`, never more than what's left). The first tick comes a second after the first hit that starts the pool; new hits add to it without moving the timer. Like damage over time, the timer waits out hit freeze. Example (the user's): 400 Staggered deals 40 after a second, 360 left.
- **Reduction**: every point of damage the fighter deals (attacks and Skills, after the target's armor, Barrier included) takes **1 point** off it (`stagger_recovery_percent` 100). With 360 left, dealing 60 leaves 300, and the next tick deals 30. Damage over time doesn't count.
- A KO clears it. Health regeneration and heals don't touch it.
- This is what makes Precision **active**: after getting hit, going back on the offensive cancels damage still to come. Paired with Precision's extra dodge i-frames and cheaper Stamina, it rewards staying in the fight.

## Health (Vestments, Spirit)
- **Percent Health** (decided and built 2026-10-31, replacing the flat Health these sets gave; Ricardo: no armor gives flat Health): Vestments, Templar Mail, Pilgrim Wraps and Runecloth give a share of the wearer's max Health (`ArmorData.health_percent`, split over the slots 20 / 10 / 40 / 30 like every value). **Proposed** full set per tier: **15 / 30 / 45 / 60%** for a pure Vestments set, hybrids about half (8 / 15 / 23 / 30%). Gear scaling, the Bulwark gem and the Upgrade level grow it like the other values. Max Health = (base + levels + Add Health gems) x (1 + Percent Health) x race x co-op (`StatRules.max_health`). Flat Health, Mana and Stamina come from stats and the Add gems; a flat Health stat is still to come (see the to-do list). Reason: a flat +60 to +180 was diluted by the 22 Health a level (x1.3 at level 1, x1.07 to x1.21 at level 30).
- **Health regeneration is no longer armor's** (decided 2026-10-27): every fighter that regenerates refills Health in 60 seconds, a share of max Health, so more max Health also means more Health regenerated a second.
- Regeneration **never stops**: no delay after damage (unlike the Barrier).
- **The battery**: small hits are regenerated between exchanges; a big hit or a long combo takes a chunk that regeneration only slowly refills. Burst damage is its weakness.

## How they stack (order of a hit)
**Proposed** order, for every hit (attack, Special, Super, Ultimate, projectile):
1. Base damage, with the attacker's scaling (see [weapons.md](weapons.md)), plus Strength's flat bonus on the melee hits of Melee weapons.
2. **Armor**: `× 50 / (50 + defense)`.
3. **Barrier** absorbs what's left; if it breaks, the rest goes on.
4. **Health** takes the rest; **Delayed damage** puts a share of it off as Delayed damage (built).
5. **Health regeneration** (refills in 60 seconds, for everyone) keeps running in the background.

## Blocking, parrying and dodging
- Unchanged: **parry** and **block** stop a hit (blockstun, no damage), the **dodge** is immune during its AF.
- **Proposed**: a blocked hit triggers nothing (no Barrier delay reset, no Delayed damage), since no damage was taken. Built that way for the Barrier.

## Open questions
1. **Armor type names**: Plate, Arcane, Duelist and Vestments, and the hybrid names, are proposals.
2. **Barrier delay**: what counts as "a while" (my proposal: 4 seconds)? Does the Wizard's own casting pause it?
3. ~~**Glancing recovery**~~: built 2026-10-16 as every hit (attacks and Skills), 1 point of Delayed damage off per point of damage dealt. Open: should only weapon attacks count (like Mana)?
4. ~~**Gray vs regeneration**~~: gone with gray health (2026-10-16): regeneration and Delayed damage don't interact.
5. **Enemies**: do enemies wear armor types too, or get their defenses directly (e.g. a mage enemy with a Barrier)?
6. **UI**: Barrier on top of the Health bar, Delayed damage as a pale segment at the end of Health: is that the look you want?
