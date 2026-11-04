# Skill quest rates (measured)

Written by `tools/skill_quest_rates.gd` for the Skill quests v3 ([docs/design/skill-quests.md](../design/skill-quests.md)). **Every number is per 10 minutes of play.** The quests count a Survivor run at a quarter (`SuperTally.SURVIVOR_SHARE`), so the generator's RATES (per minute, `tools/gen_skill_quests.gd`) come from the dungeon floors below.

## Survivor runs

300 s Survivor runs at level 10, fully automatic Combat options (a Survivor horde is denser than a dungeon floor: read these as upper bounds). The bot never presses Defend or Dodge, so guards, parries and evades read 0.

| Counter | barbarian | wizard | ranger | cleric | crusader | gladiator | druid | assassin | scholar | monk | **mean** |
|---|---|---|---|---|---|---|---|---|---|---|---|
| played (s) | 238 | 242 | 129 | 300 | 299 | 300 | 228 | 177 | 300 | 131 | |
| hits_melee | 456 | 0 | 0 | 0 | 909 | 736 | 255 | 0 | 0 | 0 | **589** |
| hits_ranged | 0 | 0 | 1106 | 0 | 0 | 118 | 0 | 1037 | 0 | 806 | **766** |
| hits_magic | 0 | 1085 | 0 | 0 | 0 | 0 | 1831 | 30 | 770 | 0 | **929** |
| hits_holy | 0 | 0 | 0 | 632 | 6 | 0 | 0 | 0 | 6 | 0 | **214** |
| hits_bare | 1532 | 114 | 790 | 1546 | 260 | 1278 | 1394 | 47 | 1090 | 238 | **828** |
| armored_hits | 0 | 0 | 0 | 0 | 164 | 80 | 2 | 0 | 0 | 0 | **82** |
| mark_hits | 0 | 0 | 781 | 0 | 0 | 86 | 0 | 532 | 0 | 18 | **354** |
| familiar_hits | 0 | 0 | 0 | 0 | 0 | 0 | 1831 | 30 | 270 | 0 | **710** |
| healed | 0 | 0 | 0 | 2728 | 0 | 0 | 0 | 0 | 2856 | 577 | **2053** |
| kills | 1136 | 850 | 953 | 1814 | 694 | 1868 | 1534 | 461 | 1328 | 741 | **1137** |
| kills_elite | 25 | 24 | 9 | 36 | 20 | 28 | 23 | 13 | 24 | 0 | **22** |
| hits_taken | 405 | 225 | 581 | 254 | 377 | 204 | 365 | 433 | 298 | 430 | **357** |
| guards | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **0** |
| parries | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **0** |
| perfect_parries | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **0** |
| evades | 40 | 86 | 27 | 64 | 192 | 50 | 50 | 77 | 114 | 233 | **93** |
| comebacks | 0 | 0 | 0 | 0 | 2 | 0 | 0 | 0 | 0 | 0 | **2** |
| chains | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 2 | 0 | **2** |
| chain_kills | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **0** |
| poise_breaks | 47 | 34 | 37 | 58 | 62 | 58 | 39 | 27 | 64 | 18 | **44** |
| multi_hits | 226 | 22 | 153 | 184 | 144 | 200 | 250 | 20 | 182 | 109 | **149** |
| far_hits | 15 | 14 | 27 | 30 | 0 | 42 | 21 | 3 | 0 | 0 | **21** |
| status | 663 | 215 | 418 | 218 | 26 | 122 | 1786 | 345 | 288 | 22 | **410** |
| specials_cast | 486 | 520 | 697 | 460 | 359 | 488 | 505 | 555 | 644 | 380 | **509** |
| special_hits | 393 | 917 | 651 | 378 | 555 | 552 | 1836 | 542 | 276 | 403 | **650** |
| supers_used | 242 | 225 | 158 | 318 | 242 | 296 | 281 | 94 | 166 | 242 | **226** |
| use_special | 196 | 458 | 325 | 188 | 276 | 276 | 918 | 271 | 138 | 201 | **324** |
| cast_special | 242 | 260 | 348 | 230 | 178 | 244 | 252 | 277 | 322 | 187 | **254** |
| use_super | 1184 | 114 | 790 | 1546 | 260 | 1278 | 1394 | 47 | 1090 | 238 | **794** |
| cast_super | 242 | 225 | 158 | 318 | 242 | 296 | 281 | 94 | 166 | 242 | **226** |

## Dungeon floors

Written by `tools/skill_quest_rates.gd -- mode=dungeon` (60 solo floors (floor 2 of each dungeon only, a reduced sample), at the floor's level, at most 600 s a floor; 49 cleared, 10 fell, 1 timed out; a bot that walks to the nearest room not cleared, the chest room last, and fights what wakes, fully automatic Combat options; Health filled again under 25%, 133 times in all, so every floor plays to its end; each refill reads as a comeback, as a potion would). Per 10 minutes of dungeon play, walking included. **Mean** is over the archetypes that count it (more than 0), the line to compare with the RATES (per minute, so a tenth of these). The bot never presses Defend or Dodge: guards, parries, Perfect parries and evades are guesses (see below the table).

| Counter | barbarian | wizard | ranger | cleric | crusader | gladiator | druid | assassin | scholar | monk | **mean** | **in use** |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| played (s) | 1356 | 1791 | 1557 | 1602 | 2140 | 1775 | 1272 | 1868 | 2592 | 1907 | | |
| hits_melee | 79 | 0 | 0 | 0 | 251 | 324 | 39 | 0 | 0 | 0 | **173** | 170 |
| hits_ranged | 0 | 0 | 398 | 0 | 0 | 46 | 0 | 364 | 0 | 187 | **248** | 250 |
| hits_magic | 0 | 437 | 0 | 0 | 0 | 0 | 576 | 35 | 298 | 0 | **336** | 340 |
| hits_holy | 0 | 0 | 0 | 261 | 19 | 0 | 0 | 0 | 2 | 17 | **74** | 150 |
| hits_bare | 624 | 236 | 356 | 189 | 466 | 118 | 444 | 375 | 119 | 566 | **349** | 350 |
| armored_hits | 0 | 0 | 0 | 0 | 72 | 39 | 3 | 0 | 0 | 0 | **38** | 38 |
| mark_hits | 0 | 0 | 639 | 0 | 0 | 196 | 0 | 691 | 0 | 478 | **501** | 500 |
| familiar_hits | 0 | 0 | 0 | 0 | 0 | 0 | 576 | 35 | 42 | 0 | **217** | 300 |
| healed | 0 | 0 | 0 | 931 | 0 | 0 | 0 | 0 | 1679 | 687 | **1099** | 1100 |
| kills | 72 | 55 | 61 | 59 | 46 | 55 | 77 | 51 | 36 | 52 | **56** | 56 |
| kills_elite | 24 | 19 | 20 | 19 | 15 | 18 | 26 | 17 | 12 | 17 | **18** | 18 |
| hits_taken | 128 | 156 | 148 | 115 | 146 | 91 | 105 | 186 | 222 | 136 | **143** | 140 |
| guards | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **0** | 30 |
| parries | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **0** | 20 |
| perfect_parries | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **0** | 5 |
| evades | 18 | 25 | 16 | 21 | 33 | 9 | 28 | 28 | 26 | 51 | **25** | 25 |
| comebacks | 2 | 3 | 6 | 2 | 3 | 1 | 2 | 9 | 3 | 6 | **3** | 3 |
| chains | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 1 | 1 | 0 | **1** | 30 |
| chain_kills | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **0** | 10 |
| poise_breaks | 77 | 71 | 77 | 96 | 90 | 108 | 71 | 78 | 98 | 79 | **84** | 84 |
| multi_hits | 2 | 0 | 0 | 10 | 2 | 8 | 0 | 0 | 12 | 1 | **5** | 5 |
| far_hits | 0 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **1** | 10 |
| status | 404 | 348 | 335 | 372 | 90 | 279 | 977 | 325 | 143 | 81 | **335** | 80 |
| specials_cast | 207 | 257 | 279 | 216 | 188 | 264 | 185 | 268 | 473 | 182 | **251** | 125 |
| special_hits | 195 | 387 | 269 | 164 | 180 | 247 | 581 | 287 | 44 | 130 | **248** | 125 |
| supers_used | 90 | 87 | 74 | 141 | 91 | 85 | 93 | 71 | 90 | 103 | **92** | 45 |
| use_special | 96 | 193 | 134 | 81 | 89 | 123 | 289 | 143 | 21 | 65 | **123** | 60 |
| cast_special | 103 | 128 | 139 | 107 | 94 | 132 | 91 | 133 | 236 | 90 | **125** | 60 |
| use_super | 431 | 236 | 356 | 189 | 466 | 118 | 444 | 375 | 119 | 566 | **330** | 160 |
| cast_super | 90 | 87 | 74 | 141 | 91 | 85 | 93 | 71 | 90 | 103 | **92** | 45 |

**How the RATES were set** (2026-11-04, Skill quests v3, Proposed; per minute in `tools/gen_skill_quests.gd`, times 10 in the **in use** column): the dungeon mean, with four corrections. (1) A Skill's own counters (`use_*`, `cast_*`, `specials_cast`, `special_hits`, `supers_used`) at half the measure: the bot plays Fully automatic and fires every Skill the moment it can, and Manual is the default. (2) `status` is one Skill's statuses, about half of what a kit inflicts, halved again for automation (8 a minute). (3) Guesses where the bot cannot show it: it never presses Defend or Dodge (guards 3, parries 2, Perfect parries 0.5 a minute; its evades are Super invulnerability), its automatic Combo rarely reaches the chain's last hit (chains 3, chain kills 1), and it fights up close (the table's far hits were counted at 300 px; `SuperTally.FAR_PX` is now 200, where a Ranger bot lands 0.75 a minute: 1 a minute). (4) Holy at 15 (the mean, 7, is low because a two-type weapon counts only its first type; the Cleric alone lands 26) and familiars at 30 (mean 22, the Druid 58). A sample of floor 2 only (60 floors, not the full 180): its weapon type rates are within 10% of the full measure of 2026-11-04 (Melee 17 vs 18, Ranged 25 vs 26, Magic 34 vs 35, Mark 50 vs 60, healing 110 vs 124).
