# Defenses

Part of the [Soft Class System](README.md). Each combat stat has a **main defense**. Every fighter has all four (players, enemies and bosses alike, so PvP stays symmetric); the stats decide how much each one does. At 0 in every stat, a fighter has only armor from gear and base Health.

| Stat | Main defense | Good against | Weak against |
|---|---|---|---|
| **Strength** | **Armor** | Everything, a steady cut on every hit | Nothing in particular, but costs carry weight |
| **Intelligence** | **Barrier** | Pokes and chip damage (it recharges fast) | Big hits (they go straight through) and constant pressure |
| **Precision** | **Glancing Blows** | Trading, if you hit back | Playing passively (gray health decays) |
| **Spirit** | **Health and regeneration** | Many small hits (regenerated between exchanges) | Big hits and burst |

## Armor (Strength)
- **Already in the game**: armor pieces have defense, and damage taken is multiplied by `100 / (100 + total defense)` (see [equipment-and-loot.md](../equipment-and-loot.md)).
- Heavy armor has more defense and more weight. **Strength raises carry weight**, which is what lets a fighter wear it.
- The most reliable defense: it works on every hit, all the time, with no timing or upkeep.
- **Decided**: Strength gives **only carry weight**, no armor bonus of its own. Defense comes from the armor it lets you wear.

## Barrier (Intelligence)
The user's definition: **a fast-recharging shield on top of Health that recovers when you don't take damage for a while. It scales with Intelligence. It doesn't protect from big hits: a hit bigger than the Barrier breaks it and the rest goes into Health, so a Wizard can still be one-shot.**
- Shown as a separate bar **over the Health bar**.
- **Max Barrier** scales with Intelligence. **Proposed**: 0 at 0 Intelligence, +1 Barrier per point (so at 60 Intelligence a Wizard has 60 Barrier on top of 100 base Health).
- Damage hits the **Barrier first**; Health only once the Barrier is empty.
- **Regeneration**: after a delay with **no damage taken** (**Proposed**: 4 seconds, 240 ticks), the Barrier refills quickly (**Proposed**: full in 2 seconds). Any damage, even 1 point, resets the delay.
- **Overflow**: the hit that **breaks** the Barrier passes the rest of its damage into Health (a variable: overflow %, default 100%). The Barrier soaks pokes and chip damage, not big hits.
- **Proposed**: the Barrier keeps regenerating during the fighter's own actions. Casting from range is the Wizard's game, so only taking damage stops it.

## Glancing Blows (Precision)
The user's definition: **part of the damage taken becomes gray health. Gray health decays rapidly but can be recovered by dealing damage. The percentage converted is based on Precision.**
- When a hit lands, Health drops by the full amount, but **a share of it is shown as gray health** (a gray part of the Health bar above the current value).
- **Conversion %** scales with Precision, up to **40% at max Precision** (a scaling curve, not a separate cap). **Proposed**: +0.4% per point, reaching 40% at 100 Precision.
- **Decay**: gray health drains away fast. **Proposed**: after 0.5 seconds, 20 gray health per second.
- **Recovery**: dealing damage turns gray health back into real Health. **Proposed**: 1 Health per point of damage dealt (a variable), up to the gray amount.
- New hits add to the gray amount (it stacks); taking a hit doesn't wipe the gray already there.
- This is what makes Precision **active**: after getting hit, going back on the offensive gets the damage back. Paired with Precision's extra dodge i-frames and cheaper resources, it rewards staying in the fight.

## Health and Health Regeneration (Spirit)
- **Max Health** scales with Spirit. **Proposed**: +1 Health per point.
- **Health regeneration** scales with Spirit. **Proposed**: +0.1 Health per second per point (so 60 Spirit regenerates 6 per second), and **it never stops**: no delay after damage (unlike the Barrier).
- **The battery**: small hits are regenerated between exchanges; a big hit or a long combo takes a chunk that regeneration only slowly refills. Burst damage is the Spirit fighter's weakness.
- **Proposed**: regeneration also refills a gray part of the bar first (it sits right above current Health), so Glancing Blows and regeneration don't double-count.

## How they stack (order of a hit)
**Proposed** order, for every hit (attack, Special, Super, Ultimate, projectile):
1. Base damage, with the attacker's scaling (see [weapons.md](weapons.md)).
2. **Damage type** modifier, if types get resistances (open question in [damage-types.md](damage-types.md)).
3. **Armor**: `× 100 / (100 + defense)`.
4. **Barrier** absorbs what's left; if it breaks, the rest goes on.
5. **Health** takes the rest; **Glancing Blows** turns a share of it into gray health.
6. **Health regeneration** keeps running in the background.

## Hybrids
A hybrid build has both parents' defenses at roughly half strength each. They are meant to feel like middle grounds:

| Archetype | Defenses | Feel |
|---|---|---|
| **Gladiator** (Str / Prec) | Armor + Glancing Blows | Armored brawler who wins trades and gets health back by pressing |
| **Crusader** (Str / Spirit) | Armor + Health regeneration | The wall: hard to chip down, hard to wear out |
| **Druid** (Str / Int) | Armor + Barrier | A caster that can stand in melee, then reset behind the Barrier |
| **Assassin** (Int / Prec) | Barrier + Glancing Blows | Shrugs off a poke, then must win the next exchange |
| **Scholar** (Int / Spirit) | Barrier + Health regeneration | Two kinds of recovery: Barrier after a pause, Health always |
| **Monk** (Prec / Spirit) | Glancing Blows + Health regeneration | Sustain in the fight: regains health by hitting and by surviving |

## Blocking, parrying and dodging
- Unchanged: **parry** and **block** stop a hit (blockstun, no damage), the **dodge** is immune during its AF.
- **Proposed**: a blocked hit triggers nothing (no Barrier delay reset, no gray health), since no damage was taken.

## Open questions
1. **Barrier delay**: what counts as "a while" (my proposal: 4 seconds)? Does the Wizard's own casting pause it?
2. **Glancing recovery**: which damage recovers gray health: all damage, or only weapon attacks (like Mana)? 1 Health per point of damage dealt?
3. **Gray vs regeneration**: does Health regeneration refill gray health first, or are they separate?
4. **Enemies**: should every enemy have all four defenses from their own stats, or only some (e.g. a mage enemy with a Barrier)?
5. **UI**: Barrier on top of the Health bar, gray health inside it: is that the look you want?
