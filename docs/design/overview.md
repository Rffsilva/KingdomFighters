# Overview

Rewritten 2026-11-11 to the game as it is built (gameplay review). The first version (2026-10-11) promised drafted roguelike builds, a mentoring family, no interaction button, no loot in a mission and loss on death; [What changed](#what-changed-since-the-first-overview) says where each went. Where this page and a system's own doc differ, the system's doc wins.

## The pitch (decided 2026-12-02)
Ricardo, 2026-12-02: "Lets move away from the pitch. I think the new pitch for the game is an online kingdom you build with yours friends that people can contribute in different ways and no matter how many friends you have you can always do stuff together. It should be a wide game with each subgame having some depth but not infinite progression. We are talking more of an horizontal progression game. Where everybody can contribute differently and share things."

- **The Kingdom is the game**; fighting is one of its subgames, beside building, the realm, Battles and the rest.
- **Any number of friends**: everything can be done alone, and friends of any number can always do something together.
- **Wide and simple**: each subgame has some depth but bounded **complexity**, so a new player is on board fast. Ricardo, 2026-12-02: "Not infinite progression was incorrect. Was referring to complexity. One of the things that I realized playing wow forever just how much simpler is to on-board new players than retail and how fun wise and gameplay wise it's almost the same". Progression itself is not capped by this; it is horizontal (more ways to contribute and things to share).
- The Concept and Pillars below were rewritten 2026-12-02 to this pitch and to the combat of [online-combat.md](online-combat.md) (Half A built).

## Concept
Kingdom Fighters is an **online Kingdom you build with your friends**. Everybody contributes in a different way, and any number of friends can always do something together. The game is wide: many subgames, each with some depth, growing sideways instead of up an endless ladder.

Its combat subgame is an **action RPG** seen from a **2D isometric** view like Diablo with a steeper camera. The player names a **family of fighters** (up to 5 characters on one account, sharing one Armory, one wallet and one Kingdom). Each starts as a blank **shell** at level 1 and grows to a **peak** at level 30. From the castle's **courtyard** a character goes out alone or with friends: down into a dungeon, out into the lands, or into a Survivor run.

Combat is **simple to learn, like classic WoW**. A hit deals damage and never interrupts. A fighter is stopped only when its **poise bar** fills (a stun) or by a named control Skill. Risk is **time**: strong Skills have cast times with a cast bar, and strong enemy attacks are painted on the ground before they land. The same rules hold for every fighter; only the data differs. See [online-combat.md](online-combat.md).

## Design Pillars
- **Readable combat.** Everything but movement is an Action with startup, active and recovery frames, so every commitment has a visible length: a swing, a cast bar, a painted wind-up. Hits do not interrupt, a full poise bar stuns, Dodge (two charges) and Block are judged on your own screen. A new player learns the rules in minutes. See [online-combat.md](online-combat.md), [combat.md](combat.md).
- **A shell you shape.** A character is an archetype's starting kit plus what the player does with it: 6 stat points a level, freely respent at the Trainer, and gear and Skills equipped by stat requirements. Nothing is locked to a class; the ten archetypes are starting points. See [soft-classes/](soft-classes/README.md), [progression.md](progression.md).
- **Skills are earned by playing, not drawn.** Every Skill past the starting kit is learned by a themed quest that asks for the way of fighting the Skill belongs to; bosses and races give trophy Skills. See [skill-rework.md](skill-rework.md), [skill-quests.md](skill-quests.md).
- **Zero configuration, optional depth.** A new player can go from level 1 to 30 pressing Go and never opening a menu to configure anything. Every system past that (Weapon Master, Super modifiers, Combat options, the Blacksmith, the Gambler) is depth for whoever wants it. See [first-hour.md](first-hour.md), [guidance.md](guidance.md).
- **Bosses are the peaks.** Every boss has a mechanic no other boss has, a model and a theme of its own, and a unique piece only it drops. A boss is never stunned and never moved. See [bosses.md](bosses.md), [boss-uniques.md](boss-uniques.md).
- **Solo or with friends, always.** Nothing needs other players and everything accepts them: a Kingdom shared by its members, parties on rollback netcode today (the lag-tolerant party netcode is Half B of [online-combat.md](online-combat.md)). See [online.md](online.md), [server.md](server.md).

## Setting
- A **single kingdom**, medieval with fantasy. Beyond its walls lie six lands, one per race, in the order a character meets them: goblins, skeletons, orcs, trolls, demons and dragonkin, each ruled by a **god**.
- There is no written story yet. The world tells its own through its lands, bosses and one family tune every land bends its own way ([audio.md](audio.md)).

## Game Loop
1. **Courtyard.** The character walks the castle's courtyard: the Armory (the account's gear and the Skill book), the Trainer (levels and stats), the Weapon Master, the Celestial Blacksmith, the Kingdom Bank (storage, and the Treasury: the Kingdom's gold, Renown, level and jewel rewards, [kingdom.md](kingdom.md)), the Gambler, the Helper (quests and tutorials), and the gates. A guide arrow points at the tracked quest's stop.
2. **Go out**, by one of the gates:
   - **Dungeon**: six themed dungeons of three floors, five levels each, ending on an Elite, a Race Fighter and a boss ([dungeons.md](dungeons.md)).
   - **Open World**: the same six races' lands, each with camps, four field bosses and a god's five phase fight ([open-world.md](open-world.md)).
   - **Survive**: a 20 minute run against hordes through six acts, building a run-only kit from cards. This is the roguelike layer ([survivors.md](survivors.md)).
   - **Duel Pit, Versus and Online Versus**: player against player.
3. **Fight.** Potions and gold coins lie on the floor and are taken by walking over them; gear never drops mid fight. The run's loot is paid when you leave: through a dungeon's exit gate, as a land's chests open, or when a Survivor run ends.
4. **Return.** The courtyard shows the loot summary and one lesson from the run. XP becomes levels at the Trainer, gear goes to the Armory, jewels to the Blacksmith, gold to the Gambler or insurance.

One dungeon and its land played once cover that dungeon's five levels ([experience.md](experience.md#the-curve)). The gear's tier follows the monsters' level in every mode ([loot-drops.md](loot-drops.md#one-loot-level-2026-11-11)).

## What a character chases
- **To level 30**: the main quest chain (62 quests) walks every system in order; levels give stats, quests give Skills, chests give gear in four tiers.
- **At level 30**: Rare pieces with the right attributes, upgrade levels to +12, the 18 dungeon bosses' and the gods' uniques, Super modifiers, weapon mastery, the gods' titles.
- **After that: Kingdom and friends** (Ricardo, 2026-11-14). The hook after level 30 is growing the Kingdom and playing with friends: the castle and its management ([castle.md](castle.md), [castle-management.md](castle-management.md)), the realm map ([realm.md](realm.md)), Battles ([battles.md](battles.md)), and doing all of it together in one Kingdom. A level 30 character's XP keeps counting: it is the Kingdom's Renown and, once built, the points of the castle's passive tree. Around that hook: the Deep is the climb for a character ([the-deep.md](the-deep.md)), Survivor mode is the chill mode, and PvP-minded features are played against AI until there are players. Everything that grows besides a character belongs to the Kingdom.

## Death and Difficulty
- **One difficulty** (Ricardo, 2026-11-13: "For now lets keep the game at a single difficulty. No medium or hardcore"; the Gatekeeper has no Difficulty row). A fall costs the run's unopened loot and the time, nothing else: in a dungeon the run is lost, in a land the character wakes at the outpost, in a party a fallen player is a tombstone teammates can break to bring them back.
- **Medium and Hardcore are parked** (see [decisions.md](../decisions.md), Later). The first design had Medium leave all carried items in the dungeon until the next run of it is won, and Hardcore kill the character, each player on their own mode with bigger rewards (the chest's data still holds their bonuses, [loot-drops.md](loot-drops.md#difficulty)). Whether they are the right answer for the endgame is an open question.

## Multiplayer
- **A Kingdom** is a courtyard shared by up to 8 members on the game's server, with one shared Bank. Each account keeps its own characters and Armory.
- **Online co-op of up to 4** in dungeons, the lands and Survivor runs, on rollback netcode, with joining a run under way.
- **PvP**: the Duel Pit and Versus on one machine, Online Versus and the Kingdom's dueling ground. Combat is symmetric: a player counts as a Normal-rank enemy, and no rule in the sim is for players only.
- **Local co-op is not built** (only local Versus and the Duel Pit share a screen).

## What changed since the first overview
| The first overview said | The game now |
|---|---|
| Skills are drafted at random at each level-up, weighted by stats | Levels give stats only; Skills are earned by themed quests (2026-11-03). The roguelike draft lives in Survivor runs' cards |
| Family members mentor each other | Not built. The family shares the Armory, the wallet and the Kingdom; mentoring is parked in [skills.md](skills.md) |
| No interaction button; the world reacts to movement and attacks | A is **Interact** (2026-11-03): stops, levers, waypoints, chests |
| No items on the floor in a mission | Potions and gold coins drop (2026-10-25); gear is still paid only on leaving |
| A chest per player at the dungeon's end, broken to say "I'm out" | An exit gate, and a loot summary in the courtyard (2026-11-01) |
| Three difficulty modes | One difficulty; Medium and Hardcore parked (2026-11-13) |
| Each player keeps their own castle | Members share a Kingdom's courtyard |
| Local co-op of 2 to 4 | Not built; co-op is online |
