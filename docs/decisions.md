# Decisions, Open Questions and Later

## Open Questions
_(None right now. Add new ones here as they come up.)_

## Later
- **Perfect parry / block**: a bonus for defending within the first few AF.
- **Family skill tree**, leveled across all family members.
- **Large multiplayer modes** (battlefields, wars): 8 players, then 16.
- **Story**, **training**, **tournaments**, **reputation**.
- Map details (Select button).
- Seeing other players' castles in a multiplayer lobby.
- Content lists: weapon types, Skills, Supers, Ultimates, enemies, bosses, enchants.

## Decisions Log
Entries marked _(Revised)_ or _(Replaced)_ were changed by a later entry. The design docs always reflect the latest decision.

- 2026-10-11: 2D top-down, Zelda-inspired presentation. _(Replaced by the isometric view.)_
- 2026-10-11: Souls-like combat with fighting-game-style frame data.
- 2026-10-11: Characters start as a shell. 5 initial stats: Strength, Dexterity, Endurance, Intelligence, Precision.
- 2026-10-11: Everything except movement is an Action with startup, active and recovery frames.
- 2026-10-11: Two arms, 2 weapon sets. Each weapon type has a unique off-hand attack.
- 2026-10-11: Xbox control layout defined. _(Revised below.)_
- 2026-10-11: No lock-on. Actions go in the moving/facing direction.
- 2026-10-11: Weapons are inherently one- or two-handed (no toggle). Weapons change only in the menu. In combat you can only swap between the 2 sets.
- 2026-10-11: Special gauge has 3 bars. B+Y = Level 1 Special (1 bar), X+Y = Level 3 Special (3 bars). _(Revised below.)_
- 2026-10-11: Level 3 Special input changed to A+X for ergonomics. _(Revised below.)_
- 2026-10-11: 8-direction movement, facing and attacks (no free 360°). Chosen for the fighting-game feel.
- 2026-10-11: Hitstun and blockstun. Block is held indefinitely. A parry acts as a block during its weapon-dependent active window.
- 2026-10-11: Parry is the default defense for most weapons. Block is exclusive to shields, which is the shield's defensive benefit.
- 2026-10-11: Shields have their own unique off-hand attack, like weapons (e.g. shield bash, shield throw).
- 2026-10-11: Visual style is 2D isometric like Diablo 3/4, with a slightly more horizontal view. _(Camera angle changed below.)_
- 2026-10-11: 4 resources: Health, Stamina (attacks, dodges), Mana (skills), Special (Specials). _(Stamina costs extended below.)_
- 2026-10-11: Attack damage restores Mana and builds Special. Skill damage builds Special only.
- 2026-10-11: Every weapon, skill and Special scales with stats.
- 2026-10-11: Arcade sticks are not supported. Gamepad is the target.
- 2026-10-11: Frame notation is SF / AF / RF.
- 2026-10-11: Setting is a single kingdom, medieval with fantasy elements (magic).
- 2026-10-11: Every weapon has 3 attacks and 1 defense. One-handed weapons go in either hand. Dual wielding: light and heavy from the main hand, off-hand attack and defense from the off hand. Single weapon: all four from it.
- 2026-10-11: Parry and block put the defender in blockstun instead of hitstun. Perfect parry/block parked for later.
- 2026-10-11: Camera angle is steeper than Diablo, to fight in all directions.
- 2026-10-11: Parry has a fixed Stamina cost. Block costs Stamina to start, drains Stamina per frame held, and has a minimum AF.
- 2026-10-11: No poise for players. Monsters have poise. Hyperarmor on certain attacks and Specials.
- 2026-10-11: Cancels: all attacks dodge-cancel on hit; heavy attacks cancel into skills and Specials; some skills cancel into Specials. _(Revised below.)_
- 2026-10-11: Health and Stamina regenerate at flat rates (variables). Skills cost Stamina as well as Mana. Specials cost no Stamina.
- 2026-10-11: X+B and X+Y stay unused.
- 2026-10-11: A+X input buffer is the dodge's SF. The dodge can be canceled into the A+X move.
- 2026-10-11: Scaling uses formulas, not letter grades.
- 2026-10-11: Right stick unused. Start opens the main menu. Select opens the map (to be defined).
- 2026-10-11: Skills and Specials are roguelike offers (pick 1 of 3, weighted by stats).
- 2026-10-11: Each level gives 5 stat points plus Health, Mana, Stamina and carry capacity.
- 2026-10-11: The player names a family of characters, each with their own stats and skills. Mentors can teach skills.
- 2026-10-11: Precision adds dodge AF up to a cap. The dodge's total length and SF are fixed.
- 2026-10-11: Age is not a factor. Progression is by level, from shell to peak.
- 2026-10-11: Mission loop: castle → mission → loot at the end → castle. Dungeons have levels with enemy and boss pools. Story comes later.
- 2026-10-11: Sprite-based, customizable art. Sprites have 3 parts (legs, torso and head, arms with 3 motion types). Attacks are combinations of arm motions.
- 2026-10-11: Platforms: Mac and Windows first, then consoles and mobile (with a controller).
- 2026-10-11: Solo or co-op with friends. Each player has their own castle.
- 2026-10-11: No items on the floor. All loot is in one big chest at the end of the dungeon, opened before returning to the castle. _(One chest per player, see below.)_
- 2026-10-11: Attack poise levels: light = RB, medium = off-hand attack, heavy = RT. Monster ranks: Normal (flinches from all), Champion (medium+), Elite (heavy only), Boss (never). _(Revised below.)_
- 2026-10-11: "Contact" = hit or block. All attacks, Skills, Supers and Ultimates dodge-cancel on hit. Heavy attacks cancel into Skills, Supers and Ultimates on contact. Nothing cancels on whiff. _(Ultimate exception below.)_
- 2026-10-11: Actions need their full Stamina cost to start, paid upfront. Block drops at 0 Stamina. Movement, Supers and Ultimates cost no Stamina.
- 2026-10-11: The SF-window rule applies to every two-button input.
- 2026-10-11: No interact button. Floor triggers and attackable levers instead. A is dodge only.
- 2026-10-11: Dexterity speeds up attacks and Skills as a whole (SF, AF and RF). Defense, Supers and Ultimates stay fixed.
- 2026-10-11: Naming: Skill, Super (1 bar), Ultimate (3 bars).
- 2026-10-11: Inputs changed: LT = defense, LB = off-hand/medium attack. Supers on A+X and B+Y, Ultimate on RB+LB. Some shields allow attacking while blocking.
- 2026-10-11: Loadout: 3 Skills, 2 Supers, 1 Ultimate. Unlocks: Skill every 3 levels, Super every 5, Ultimate every 10. Rerolls: 5 Skill, 2 Super, 1 Ultimate.
- 2026-10-11: Max level is 60.
- 2026-10-11: On death, items stay in the dungeon until it's replayed and won. Optional hardcore mode with permadeath. _(Replaced by difficulty modes below.)_
- 2026-10-11: New family members start at level 1. Family skill tree parked for later.
- 2026-10-11: Mentoring: once per character, makes a chosen Skill, Super or Ultimate appear in the next offer of that type. _(Clarified below.)_
- 2026-10-11: Local co-op with family members, 2 to ideally 4 players. Online co-op up to 4. Larger modes (8, 16) later.
- 2026-10-11: Carry capacity only limits equip weight.
- 2026-10-11: Loot rarities: Normal (0 enchant slots), Uncommon (1), Rare (3), Legendary (premade, 1 slot + up to 3 unique enchants). Armor slots: helm, gloves, chest, pants.
- 2026-10-11: Engine is Godot 4 with GDScript. Technical foundations confirmed (60 ticks, deterministic sim, data-driven content).
- 2026-10-11: Art mood is grim but colorful (refs: MU Online, No Rest for the Wicked, Cult of the Lamb), iterated during development.
- 2026-10-11: Anything can be canceled into the Ultimate, including on whiff.
- 2026-10-11: 3 difficulty modes: Easy (nothing lost on death), Medium (all items left in the dungeon; recovered by winning the next run, lost if you die again), Hardcore (permadeath). Each online player can pick their own mode.
- 2026-10-11: The end chest is broken by dealing damage to it, and breaking it finishes the level.
- 2026-10-11: Rerolls are for the character's whole life.
- 2026-10-11: Mentoring is once per student. Mentors can only pass on what they unlocked.
- 2026-10-11: Hand-drawn art style, kept flexible (switchable art styles possible later).
- 2026-10-11: Poise levels: light, medium, heavy, super, ultimate. Skills are light, medium or heavy. Elite monsters flinch from heavy and above. Bosses flinch only from Ultimates.
- 2026-10-11: Supers are invulnerable during SF. Ultimates are invulnerable during SF and AF.
- 2026-10-11: Enchants are gems. Crafting: Salvage (break item, keep gems), Prime (destroy gems, open slots), Enchant (add gem to open slot).
- 2026-10-11: One end chest per player, in the player's color. Breaking your own chest is how you leave the dungeon.
- 2026-10-11: Medium and Hardcore give bigger rewards (more loot, more XP, possibly more).
- 2026-10-11: Legendary enchants are fixed to the item, not gems. Legendaries have 1 open slot and can only be Enchanted, once.
- 2026-10-11: Gems come in small, medium and large. 3 of one size combine into 1 of the next. Gems drop inside items and on their own.
- 2026-10-11: In co-op, breaking your chest means you leave. The others can keep fighting.
- 2026-10-11: Design moved from CLAUDE.md into docs/. CLAUDE.md is now a short summary with links.
