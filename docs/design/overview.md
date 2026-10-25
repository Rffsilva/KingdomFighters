# Overview

## Concept
Kingdom Fighters is an **action RPG** with a **roguelike** layer. The player names their **family of fighters**, like the Belmonts in Castlevania. Each family member starts as a blank **shell** at level 1 and is built up to their **peak** at max level, with their own stats and specials.

Combat is **Souls-like** with the **frame data of a fighting game**, seen from a **2D isometric** view like Diablo. From their **castle**, players go on missions (dungeons, battles) alone or with friends.

## Design Pillars
- **Frame-precise combat**: Souls-like stakes and pacing, with the frame-level precision of a fighting game. Combat must stay **crisp**: no loot, pickups or interaction buttons during a mission.
- **Blank-slate characters**: every fighter starts as a shell and grows to their peak, shaped by their stat choices and the Skills they draft.
- **Roguelike builds**: Specials, Supers and Ultimates are offered at random, weighted by stats, so every family member turns out different.
- **A family, not a single hero**: the player builds a family of fighters who can mentor each other.

## Setting
- A **single kingdom**, medieval with fantasy elements such as magic.
- The **story** comes later. At first, the game is mission-based.

## Game Loop
1. **Castle**: customize the character, review loot, equip and prepare.
2. **Mission**: a dungeon, or a battle somewhere in the kingdom.
   - **No loot during a mission**, to keep combat crisp. There are **no items on the floor**, with one exception: **gold coins** that mini-bosses drop (walk over them to take them, shared by the party, see [dungeons.md](dungeons.md)).
   - Loot is in **chests at the end of the dungeon: one per player**, each in that **player's color** (or other indicator). A player **breaks their own chest by dealing damage to it**. Breaking it is how that player says **"I'm out"**: they leave, and the others can keep fighting. It should feel epic.
3. **Return** to the castle with the loot.

## Missions and Dungeons
- Dungeons come in **multiple levels** (tiers). Each level has its own **pool of enemies** and **pool of bosses**. The map generator and the Crypt's 4 levels are in [dungeons.md](dungeons.md).
- **No interaction button.** The world reacts to movement and attacks instead: e.g. **floor triggers** open doors, and **levers are attacked** to move them.

## Death and Difficulty
3 difficulty modes, which differ in what happens on death:

| Mode | On death |
|---|---|
| **Easy** | Nothing. The player only loses the time |
| **Medium** | **All items** (equipped gear included) are left in the dungeon. They come back if the player **wins the next run** of it. Dying on that next run loses them for good, Dark Souls style |
| **Hardcore** | The character dies (permadeath) |

- In an online group, **each player can be on a different mode**.
- **Medium and Hardcore give bigger rewards**: more loot, more XP, and possibly other bonuses.

## Multiplayer
- The whole game can be played **solo or with friends**, like Diablo. **Each player keeps their own castle.**
- **Local co-op**: several members of the family go on a mission together. **At least 2 players, ideally 4** (4 on one screen may be hard).
- **Online co-op**: **up to 4 players**.
- Players might see each other in a multiplayer lobby (to be decided).
- **PvP is planned for later.** Combat rules must work the same whether a player fights a monster or another player. For most stats and rules, a player is treated as a **Normal-rank enemy**.
