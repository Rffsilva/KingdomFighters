# Races and Unit Types

Races add variety to enemies, missions and dungeons (decided 2026-10-24, from the user's Races definition document). The **humans** are who the player is: the first race, **100% on every stat**, jacks of all trades and the frame of reference for every other race. For now races are **enemy only**: the player is a human. They can be unlocked later.

Built so far (2026-10-24): the race data, the star chart and its budget tracker, the multipliers in the sim, the **Goblins**, the soldier unit types (**Grunt, Champion, Elite**) and a race and unit picker for the Training Room's dummy. Not built yet: Fighters and Bosses of a race (data hooks only), Civilians, more races.

## The race star chart

A race is **8 multipliers on a human** of the same level, stats and gear, in percent (`RaceData`, `data/races/`):

| Stat | What it multiplies |
|---|---|
| **Health** | the amount of Health |
| **Mana** | the amount of Mana and its regeneration |
| **Endurance** | the amount of Stamina and its regeneration |
| **Spirit** | the Super gauge's capacity and how fast it fills |
| **Damage** | all damage dealt (attacks, Skills, projectiles) |
| **Speed** | movement speed and action speed, on top of Dexterity |
| **Size** | the hitbox, the drawn body, and the **reach of attacks and Skills** |
| **Carry Weight** | carry capacity: how heavy an armor the race can carry |

**Size changes reach** (decided 2026-10-24): a weapon attack's reach, an area attack's circle and a hitbox's width scale with the body, so a goblin (80%) reaches 72 px where a human reaches 90, and an Elite human (130%) reaches 117. Humans keep the fixed **90 / 135 / 180 px** rule ([combat.md](combat.md)). Projectiles (their flight, size and where they start) don't scale.

**Speed** is a straight multiplier on movement and action speed that stacks with Dexterity (0 Dexterity times 120% would be nothing, so it is read as a multiplier on the total, **Proposed**). A faster action skips startup and recovery frames, a slower one plays them again (the same mechanism as Dexterity and Slow).

### The budget

The budget is **flexible** (decided 2026-10-24): the stats are not worth the same, so each has a weight in points per percent away from 100%, a race's **net** is the sum, and the net stays within a tolerance of the humans' 0. Every benefit has a con: a race with any stat over 100% needs a stat under 100%. The weights and the tolerance are **Proposed** and live in `data/races/budget.tres` (`RaceBudget`); the tracker is the generated page [race-charts.md](../content/race-charts.md) (`python3 tools/race_chart.py`, `--check` fails on a race out of budget) and `tests/test_races.gd`, which checks every race in `data/races/`.

### Passives

Each race has one **passive**, a unique ability that is flavor and sits **outside** the budget (decided 2026-10-24). The goblins' is **Slippery**: their dash (the dodge) goes 20% farther in the same frames (`RaceData.dodge_distance_percent`). Later passives can be code, like skeletons that leave bones and come back to life after 5 seconds unless the bones are destroyed.

## Goblins

Faster, smaller and frailer than humans, with more Mana: **Health 90%, Mana 130%, Endurance 100%, Spirit 80%, Damage 90%, Speed 120%, Size 80%, Carry Weight 100%** (**Proposed** numbers, net -20 points, in budget).

### The goblin look

Goblins are drawn on the humans' body, arms and legs (so every armor and weapon fits them) with **green skin**, **brown leather clothes**, and a head of their own: a flat, wide skull with a pointed chin, long pointed ears, a hooked nose, heavy brows, big yellow slit-pupil eyes, a wide mouth with two tusks and a tuft of coarse hair, drawn 20% bigger than a human's head. The head is a low-poly model (`tools/lowpoly/goblin.py`, rendered into `art/human/goblin/` by `python3 tools/gen_lowpoly_art.py goblin`); the colors and the head size are the goblin's `RaceLook` in `art/style/races.tres` (`RaceLooks`, read by `CharacterPainter`). A race with no look is drawn as a human. Helms and hats go over the goblin head, with the ears sticking out. Art only: the sim never reads it. **Proposed** (Claude's design).

![A goblin bare-headed from three sides](../screenshots/races/goblin_head.png)

![Goblins in the Barbarian, Ranger and Wizard armor](../screenshots/races/goblin_armored.png)

## Unit types

Each race can have 4 categories of units (`UnitData`, `data/units/`). A unit's modifiers are **inside the race** and **stack** with it: an Elite human is 130% of a human's size, an Elite goblin 130% of a goblin's.

**Soldiers** are the basic units, the brunt of an army (the mobs of Diablo). They have **no Mana and no Spirit gauge**, so no Skills and no Super gauge, and they fight with weapon attacks (and wear armor like anyone). Armor still counts; "can't defend" means they **can't block or parry**.

| Unit | Size | Speed | Health | Poise breaks on | Attacks | Defense |
|---|---|---|---|---|---|---|
| **Grunt** | 85% | 110% (fastest) | 50% | any attack (staggered by all) | lights only, no gatling | can't block, can't dodge |
| **Champion** | 115% | 100% | 150% | mediums and up | light, medium, heavy, with gatlings | dodges, can't block |
| **Elite** | 130% | 80% (slowest) | 300% (a big Health pool) | heavies and up | all attacks | blocks and dodges |

The Grunt, Champion and size numbers come from the document; the Health numbers, the Elite's poise and the Elite's defenses are **Proposed** (the document doesn't say). Damage is 100% for all three (the knob is there, `UnitData.damage_percent`). The poise levels reuse the fighter rank (`FighterStats.Rank`: Normal, Champion, Elite), so statuses also wear off faster on tougher units.

How a unit is held back: `UnitData` flags (`allow_medium`, `allow_heavy`, `can_block`, `can_dodge`, `uses_skills`, `has_mana`, `has_super_gauge`) are read by the sim, whatever the loadout: a Grunt with a spear and shield still only has the light, and the AI never presses what a unit can't do. Data in `data/units/`.

**Fighters** are the same as players: they have stats, Skills and the archetypes of their race, are named and show their resources. The unit exists (`data/units/fighter.tres`, everything on at 100%); building them (picking an archetype of the race, naming them, drawing their bars over their head) is next.

**Civilians** (blacksmiths, farmers, medics) come later. **Bosses** are a class of their own with their own sizes, abilities and definition (for example the goblin god as a huge goblin with floor-wide area attacks and rocks to hide behind); each is built on its own.

## In the game

![The player (Barbarian), then a Human Grunt, Champion and Elite, then a Goblin Grunt, Champion and Elite](../screenshots/races/lineup.png)

In the **Training Room** menu's Training tab, **Dummy race** (Human, Goblin) and **Dummy unit** (Fighter, Grunt, Champion, Elite) change the dummy, whatever its type (Standing, every 2 seconds, or the Brigand's full AI). The dummy is drawn at its size, its bar shows "Goblin Grunt" and its poise, and the Super gauge shows only on units that have one. **Dummy rank** still works for a dummy with no unit.

In the sim a fighter's `FighterStats.race` and `unit` hold them (empty is a human Fighter); the totals come out of `FighterStats` (`size_percent()`, `damage_percent()`, `speed_percent()`...), `StatRules` (Health, Mana, Stamina, carry capacity) and `CombatSim` (damage, speed, Super gauge, reach and hitboxes).

## Voices

Each race has a cry for heavy hits and a death cry (`pain_<race>`, `death_<race>`, see [audio.md](audio.md)): humans grunt low and breathy, goblins screech high with a fast wobble; a bigger body (Champion, Elite) plays its voice lower. A new race needs its voice in `tools/audio/sfx_lib.py` and in `voiced_races` (`data/audio/sound_map.tres`); `tests/test_sound.gd` fails until it has one.
