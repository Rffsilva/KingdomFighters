# Skill quest rates (measured)

Written by `tools/skill_quest_rates.gd` for the Skill quests v3 ([docs/design/skill-quests.md](../design/skill-quests.md)). **Every number is per 10 minutes of play.** The quests count a Survivor run at a quarter (`SuperTally.SURVIVOR_SHARE`), so the generator's RATES (per minute, `tools/gen_skill_quests.gd`) come from the dungeon floors below.

## Survivor runs

300 s Survivor runs at level 10, the bot of the dungeon floors below (`Player`: Combo, Unique and Super automatic, Specials by hand, chains finished, Defend and Dodge timed; a Survivor horde is denser than a dungeon floor: read these as upper bounds).

| Counter | barbarian | wizard | ranger | cleric | crusader | gladiator | druid | assassin | scholar | monk | **mean** |
|---|---|---|---|---|---|---|---|---|---|---|---|
| played (s) | 228 | 211 | 134 | 239 | 243 | 237 | 228 | 160 | 254 | 235 | |
| hits_melee | 786 | 0 | 0 | 0 | 765 | 924 | 884 | 0 | 0 | 0 | **839** |
| hits_ranged | 0 | 0 | 671 | 0 | 0 | 924 | 0 | 851 | 0 | 1011 | **864** |
| hits_magic | 0 | 747 | 0 | 0 | 0 | 0 | 952 | 1031 | 999 | 0 | **932** |
| hits_holy | 0 | 0 | 0 | 911 | 753 | 0 | 0 | 0 | 900 | 990 | **888** |
| hits_bare | 744 | 93 | 443 | 1174 | 483 | 860 | 721 | 52 | 1159 | 163 | **589** |
| armored_hits | 0 | 0 | 0 | 0 | 7 | 2 | 5 | 0 | 0 | 0 | **4** |
| mark_hits | 0 | 0 | 40 | 0 | 0 | 22 | 0 | 15 | 0 | 7 | **21** |
| familiar_hits | 0 | 0 | 0 | 0 | 0 | 0 | 73 | 198 | 99 | 0 | **123** |
| healed | 0 | 0 | 0 | 386 | 0 | 0 | 0 | 0 | 188 | 117 | **230** |
| kills | 760 | 528 | 573 | 1433 | 562 | 1351 | 800 | 397 | 1422 | 600 | **842** |
| kills_elite | 21 | 17 | 4 | 22 | 14 | 20 | 18 | 0 | 23 | 15 | **17** |
| hits_taken | 705 | 545 | 595 | 461 | 508 | 407 | 578 | 465 | 349 | 352 | **496** |
| guards | 134 | 62 | 71 | 105 | 88 | 172 | 160 | 135 | 99 | 84 | **111** |
| parries | 0 | 0 | 0 | 0 | 88 | 172 | 160 | 135 | 99 | 84 | **123** |
| perfect_parries | 0 | 0 | 0 | 0 | 27 | 53 | 50 | 56 | 23 | 17 | **37** |
| evades | 89 | 88 | 17 | 72 | 279 | 194 | 281 | 213 | 106 | 165 | **150** |
| comebacks | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **0** |
| chains | 18 | 8 | 0 | 55 | 32 | 50 | 34 | 45 | 56 | 48 | **38** |
| chain_kills | 26 | 14 | 0 | 140 | 24 | 75 | 50 | 37 | 25 | 74 | **51** |
| poise_breaks | 57 | 31 | 31 | 72 | 32 | 53 | 42 | 18 | 85 | 35 | **45** |
| multi_hits | 150 | 39 | 89 | 215 | 76 | 151 | 160 | 18 | 165 | 127 | **119** |
| far_hits | 7 | 5 | 22 | 2 | 2 | 20 | 5 | 0 | 0 | 0 | **9** |
| status | 460 | 65 | 259 | 150 | 88 | 98 | 463 | 93 | 160 | 5 | **184** |
| specials_cast | 42 | 90 | 76 | 52 | 32 | 27 | 26 | 45 | 75 | 33 | **49** |
| special_hits | 23 | 193 | 76 | 22 | 51 | 30 | 78 | 217 | 99 | 20 | **80** |
| supers_used | 144 | 147 | 89 | 215 | 143 | 169 | 144 | 93 | 172 | 194 | **151** |
| use_special | 10 | 96 | 35 | 10 | 24 | 15 | 39 | 108 | 49 | 10 | **39** |
| cast_special | 21 | 45 | 35 | 25 | 14 | 12 | 13 | 22 | 37 | 15 | **23** |
| use_super | 721 | 93 | 443 | 1174 | 483 | 860 | 721 | 52 | 1159 | 163 | **586** |
| cast_super | 144 | 147 | 89 | 215 | 143 | 169 | 144 | 93 | 172 | 194 | **151** |
| super_kills | 244 | 5 | 183 | 1036 | 93 | 739 | 281 | 18 | 1015 | 10 | **362** |
| max_super_cast_kills | 4 | 1 | 4 | 18 | 3 | 17 | 4 | 1 | 17 | 1 | **7** |
| bot_attacks_near | 1089 | 1205 | 1186 | 815 | 1081 | 972 | 1131 | 1372 | 781 | 1136 | **1076** |
| bot_parry_presses | 342 | 378 | 353 | 251 | 335 | 303 | 350 | 438 | 250 | 357 | **335** |
| bot_dodge_presses | 134 | 142 | 147 | 82 | 128 | 121 | 144 | 176 | 87 | 140 | **130** |

## Dungeon floors

Written by `tools/skill_quest_rates.gd -- mode=dungeon` (180 solo floors: each archetype on every floor of every dungeon, at the floor's level, at most 900 s a floor; 145 cleared, 13 fell, 22 timed out; a bot that walks to the nearest room not cleared, the chest room last, and fights what wakes, the `Player` bot: Combo, Unique and Super automatic, a Special by hand every 2.5 s, a started chain finished, Defend pressed at 30% of the melee attacks that start near it and Dodge at 15% (the `bot_` rows), a ranged player backing off when close; Health filled again under 25%, 437 times in all, so every floor plays to its end; each refill reads as a comeback, as a potion would). Per 10 minutes of dungeon play, walking included. **Mean** is over the archetypes that count it (more than 0), the line to compare with the RATES (per minute, so a tenth of these).

| Counter | barbarian | wizard | ranger | cleric | crusader | gladiator | druid | assassin | scholar | monk | **mean** | **in use** |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| played (s) | 7212 | 7225 | 6255 | 8474 | 9096 | 8533 | 6941 | 7697 | 11756 | 9306 | | |
| hits_melee | 273 | 0 | 0 | 0 | 249 | 331 | 251 | 0 | 0 | 0 | **276** | 276 |
| hits_ranged | 0 | 0 | 394 | 0 | 0 | 334 | 0 | 254 | 0 | 275 | **314** | 314 |
| hits_magic | 0 | 408 | 0 | 0 | 0 | 0 | 317 | 443 | 229 | 0 | **349** | 349 |
| hits_holy | 0 | 0 | 0 | 349 | 260 | 0 | 0 | 0 | 227 | 258 | **273** | 273 |
| hits_bare | 357 | 18 | 387 | 153 | 395 | 83 | 323 | 67 | 89 | 135 | **200** | 200 |
| armored_hits | 0 | 0 | 0 | 0 | 2 | 4 | 2 | 0 | 0 | 0 | **2** | 10 |
| mark_hits | 0 | 0 | 288 | 0 | 0 | 122 | 0 | 150 | 0 | 63 | **155** | 155 |
| familiar_hits | 0 | 0 | 0 | 0 | 0 | 0 | 74 | 217 | 2 | 0 | **97** | 97 |
| healed | 0 | 0 | 0 | 679 | 0 | 0 | 0 | 0 | 335 | 297 | **437** | 437 |
| kills | 54 | 42 | 47 | 52 | 55 | 60 | 63 | 40 | 28 | 46 | **48** | 48 |
| kills_elite | 17 | 17 | 20 | 16 | 13 | 13 | 17 | 16 | 9 | 12 | **15** | 15 |
| hits_taken | 121 | 133 | 93 | 111 | 98 | 91 | 102 | 144 | 176 | 120 | **118** | 118 |
| guards | 17 | 16 | 9 | 20 | 7 | 11 | 10 | 19 | 25 | 10 | **14** | 14 |
| parries | 4 | 8 | 0 | 0 | 7 | 3 | 10 | 18 | 25 | 10 | **10** | 10 |
| perfect_parries | 1 | 2 | 0 | 0 | 2 | 1 | 2 | 4 | 7 | 2 | **2** | 2 |
| evades | 19 | 17 | 12 | 19 | 34 | 15 | 18 | 32 | 22 | 47 | **23** | 23 |
| comebacks | 2 | 3 | 2 | 2 | 1 | 1 | 1 | 5 | 5 | 3 | **2** | 2 |
| chains | 31 | 33 | 0 | 38 | 12 | 16 | 19 | 2 | 5 | 4 | **17** | 17 |
| chain_kills | 4 | 2 | 0 | 4 | 0 | 1 | 2 | 0 | 0 | 1 | **2** | 2 |
| poise_breaks | 58 | 65 | 96 | 89 | 62 | 76 | 56 | 56 | 73 | 59 | **69** | 69 |
| multi_hits | 1 | 1 | 1 | 7 | 7 | 7 | 0 | 0 | 8 | 6 | **4** | 4 |
| far_hits | 0 | 1 | 33 | 0 | 0 | 3 | 0 | 0 | 0 | 0 | **12** | 12 |
| status | 252 | 10 | 282 | 254 | 75 | 80 | 410 | 323 | 77 | 13 | **177** | 89 |
| specials_cast | 31 | 72 | 84 | 45 | 25 | 48 | 27 | 62 | 49 | 43 | **48** | 48 |
| special_hits | 16 | 44 | 80 | 21 | 32 | 45 | 83 | 246 | 2 | 19 | **58** | 58 |
| supers_used | 71 | 12 | 80 | 120 | 77 | 64 | 66 | 74 | 72 | 103 | **73** | 73 |
| use_special | 7 | 21 | 39 | 10 | 16 | 22 | 41 | 123 | 1 | 9 | **28** | 28 |
| cast_special | 15 | 35 | 41 | 22 | 12 | 23 | 13 | 30 | 24 | 21 | **23** | 23 |
| use_super | 342 | 18 | 387 | 153 | 395 | 83 | 323 | 67 | 89 | 135 | **199** | 199 |
| cast_super | 71 | 12 | 80 | 120 | 77 | 64 | 66 | 74 | 72 | 103 | **73** | 73 |
| super_kills | 15 | 1 | 15 | 12 | 8 | 7 | 11 | 1 | 5 | 2 | **7** | - |
| max_super_cast_kills | 2 | 2 | 2 | 3 | 3 | 2 | 2 | 1 | 2 | 1 | **2** | - |
| bot_attacks_near | 204 | 238 | 198 | 215 | 193 | 177 | 183 | 280 | 285 | 242 | **221** | - |
| bot_parry_presses | 54 | 65 | 50 | 54 | 52 | 44 | 49 | 76 | 77 | 67 | **58** | - |
| bot_dodge_presses | 27 | 30 | 23 | 23 | 23 | 18 | 24 | 34 | 36 | 30 | **26** | - |

**Reading the bot** (`Player` in the tool): of the melee attacks that started within 150 px of it (about 22 a minute in a dungeon, the `bot_attacks_near` row is per 10 minutes) it pressed Defend at 30% (2 to 14 frames before the hit) and Dodge at 15% (1 to 3 frames before), the rest it took. Many presses land while it is busy attacking, as a person's would: about 1 in 4 Defend presses became a guard (a block with an off hand, a parry without one; the archetypes whose sample character holds an off hand read 0 parries), about 1 in 5 of its parries was Perfect, and about 1 in 1.2 Dodge presses passed through an attack (evades also count a Super's invulnerability). `max_super_cast_kills` is the most one Super cast defeated on any one floor (in a Survivor run, any one run), not a rate.

**How the RATES were set** (2026-11-05, Proposed; per minute in `tools/gen_skill_quests.gd`, times 10 in the **in use** column): the dungeon mean, with two corrections. `status` is one Skill's statuses, about half of what a kit inflicts (8.9 a minute). `armored_hits` is 1 a minute, not the measured 0.2: the bot's sample kits barely hold a Hyperarmor Skill, while the player on a Hyperarmor ladder carries its Skills. Holy is now its measure (27 a minute, was 7): a two-type weapon's hit counts for both its types since 2026-11-04 (the Crusader's Flail 26, the Scholar's Tome 23, the Monk's Scythe 26). Familiars are their measure (9.7: the Assassin 22, the Druid 7). The feats with a count of their own: one Super cast's kills at 4 (the dungeon best per floor is 1 to 3, a Survivor run's 1 to 18), two clean floors.
