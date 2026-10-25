# Experience

How a character earns levels (1 to 30) in a dungeon. **Decided 2026-10-25** with the user; every number is a baseline in `data/xp_config.tres` (`XpConfig`), expected to be tuned. The rules are `scripts/sim/xp_rules.gd` (integer math, no engine); the sim only reports kills. Test: `tests/test_xp.gd`.

The Gatekeeper's menu picks the two levels below and a solo run plays ([dungeons.md](dungeons.md#playing-a-dungeon-built-2026-10-25-solo)). **Built 2026-10-25**: kills give XP as they happen (`DungeonRunner`), the end chest gives its XP, both are added to the character at the end (`CharacterSheet.gain_xp`), the "Level up" pages open after the run when levels were earned (see below) and the Glossary explains it (Dungeons, experience and chests). Arena XP is built too (below). Co-op descents in Online mode play it too (everyone's game counts the same kills, so the split is the same; each player's chest is their own). Not built: difficulty modes other than Easy.

## Two dials for a dungeon
- **Dungeon level** (1 to 4 in the Crypt): the layout and **which ranks appear** (see [dungeons.md](dungeons.md)). It also sets the loot odds ([loot-drops.md](loot-drops.md)) and the chest's XP.
- **Monster level**: the level of the monsters inside. **Suggested as the party's average level** (rounded, halves up, 1 to 30: `XpRules.suggested_monster_level`), and the players can **change it at will**. Each enemy is the monster level plus its rank's offset (grunt -2, champion 0, elite +2, fighter 0, boss +3, kept between 1 and 30). The level-3 and level-4 Fighter at the end is at the monster level.

The two are independent: a level 1 dungeon with level 25 monsters is a valid pick. The generator takes the monster level (`DungeonGenerator.generate(theme, level, seed, party_size, monster_level)`) and it never changes the layout or who appears.

## XP from a kill
1. **The kill's pool** = the rank's XP per level x the enemy's level (x 3 for a mini-boss).

| Rank | XP per enemy level | A level 10 enemy |
|---|---|---|
| Grunt | 5 | 50 |
| Champion | 15 | 150 |
| Elite | 40 | 400 |
| Fighter | 60 | 600 |
| Boss (boss room) | 250 | 2500 |
| Mini-boss | its rank x 3 | Champion 450, Elite 1200 |

2. **Shared by the whole party, evenly**: the pool is divided by the number of players, near or far (a mob worth 100 gives 25 to each of 4 players).
3. **Then each player's own level difference**: +10% for each level the enemy is above that player, -10% for each below, never under 25% or over 150%. A level 15 player gets 50% from level 10 enemies, a level 5 player 150%. In the example, the level 10 player gets 25, the level 15 gets 12 and the level 5 gets 37.
4. **Then the player's mode**: Easy x100%, Medium x150%, Hardcore x200% (the gold multipliers).

Because each extra player adds 35% more enemies to a room but the pool is shared, a party's members each earn less per run than a solo player; the **end chest** below is what is not shared.

## The end chest's XP
Each player's chest gives **125 x monster level x dungeon level** XP (then that player's level difference, using the monster level, and mode). It is **not shared and only comes if you reach the chest**: dying before it, you keep the XP of the kills but not the chest's. The chest is the biggest single chunk of a run.

## Death
The XP of kills is **kept** on any death (Hardcore's permadeath ends the character anyway). Medium's penalty stays the items.

## The curve
XP from level L to L + 1 is **300 x L**: level 1 to 2 takes 300, 29 to 30 takes 8,700, **130,500** in all. XP past level 30 is dropped. With these baselines an on-level run is worth about one level (roughly 35 grunts, 6 champions, the end guard and the chest), so **30 to 40 runs from 1 to 30**, fewer at higher dungeon levels or monster levels above the player's.

Gaining XP raises `CharacterSheet.level` as it fills, so a fight never opens a menu: the level-up pages (stat points, Skill offers) are shown after the run (built 2026-10-25). The sheet keeps `picked_level`, the highest level whose stat points and Skill offers were handled; `levels_to_pick()` is the gap. Since 2026-10-25 the pages are the **Trainer's** (see [progression.md](progression.md#the-trainer-built-2026-10-25)): the courtyard's Trainer opens them (`CharactersScreen.trainer_slot`), one level at a time as before (stat points, then the level's Special, Super or Ultimate offer), and back at his page when the last is picked; neither the dungeon's end nor the Arena nor the Kingdom slots open them any more (a "Visit the Trainer" line says so), and stopping halfway loses nothing. Until picked, the character fights at the new level (more Health) with the old stats. A save from before this has all its levels picked.

## The Arena (built 2026-10-25, door closed)
**Parked 2026-10-25**: the user kept the Arena door "coming soon" (`Courtyard.arena_blocked()` returns a reason); everything below is built and tested but not reachable. The courtyard's Arena door (`arena.gd`, Kingdom mode only) opens a menu: pick a **rival** (one of the archetype presets) and the rival's **level** (the character's by default), then fight a best-of-3 against the AI in the Versus arena (`Versus.dress`, the Versus AI profile). The rival has the preset's gear and Skills and its stats in proportion to the level (the preset is a level 30 build). A **win** gives the XP of a Fighter-rank kill at the rival's level (`XpRules.kill_pool` x level difference, not shared, Easy), **no loot**; a loss gives nothing; Esc forfeits. Levels earned send the player to the Level up pages like a dungeon. _Proposed_ (Claude's picks): the duel is repeatable and unlimited, so it can be farmed. Test: `tests/test_arena.gd`.

## Not designed yet
XP for Fighter-rank enemies' Skills, a rested or catch-up bonus, limits on Arena farming.

## The experience bar (built 2026-10-25)
A thin bar along the bottom of the courtyard (Kingdom and Online) and of a dungeon (solo and co-op) shows `Lv N`, the XP toward the next level and, when earned levels wait, "Level up! Visit the Trainer". A gain pops up as "+N XP" for 2.5 seconds. In a dungeon it includes the kills' XP not banked yet. `XpBar` (`scripts/game/xp_bar.gd`) redraws only when a number changes or a popup fades. Not in the Training Room, Versus or the Tutorial.
