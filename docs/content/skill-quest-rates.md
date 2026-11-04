# Skill quest rates (measured)

Written by `tools/skill_quest_rates.gd` (300 s Survivor runs at level 10, fully automatic Combat options; a Survivor horde is denser than a dungeon floor, so these are upper bounds). Per minute of play, per counter; **guess** is `tools/gen_skill_quests.gd` RATES.

| Archetype | Played (s) | hits_melee | hits_ranged | hits_magic | hits_holy | hits_bare | supers_used | armored_hits | mark_hits | familiar_hits | healed |
|---|---|---|---|---|---|---|---|---|---|---|---|
| barbarian | 235 | 42 | 0 | 0 | 0 | 159 | 246 | 0 | 0 | 0 | 0 |
| wizard | 233 | 0 | 0 | 117 | 0 | 12 | 244 | 0 | 0 | 0 | 0 |
| ranger | 131 | 0 | 111 | 0 | 0 | 79 | 159 | 0 | 79 | 0 | 0 |
| cleric | 300 | 0 | 0 | 0 | 66 | 158 | 334 | 0 | 0 | 0 | 124 |
| crusader | 231 | 95 | 0 | 0 | 0 | 25 | 240 | 14 | 0 | 0 | 0 |
| gladiator | 300 | 74 | 10 | 0 | 0 | 130 | 296 | 7 | 9 | 0 | 0 |
| druid | 227 | 25 | 0 | 182 | 0 | 138 | 282 | 0 | 0 | 182 | 0 |
| assassin | 145 | 0 | 101 | 3 | 0 | 4 | 94 | 0 | 56 | 3 | 0 |
| scholar | 300 | 0 | 0 | 83 | 0 | 122 | 172 | 0 | 0 | 32 | 140 |
| monk | 267 | 0 | 73 | 0 | 0 | 23 | 237 | 0 | 11 | 0 | 106 |
| **in use** (Survivor mean / 3, 2026-11-04) | | 20 | 25 | 30 | 20 | 25 | 1 | 4 | 13 | 35 | 40 |

A counter reads 0 for an archetype that never does that thing (a Barbarian lands no Magic hits). Supers used is per minute times 10 (so 5 is 0.5 a minute).

## Dungeon floors

Written by `tools/skill_quest_rates.gd -- mode=dungeon` (180 solo floors: each archetype on every floor of every dungeon, at the floor's level, at most 900 s a floor; 166 cleared, 11 fell, 3 timed out; a bot that walks to the nearest room not cleared, the chest room last, and fights what wakes, fully automatic Combat options; Health filled again under 25%, 307 times in all, so every floor plays to its end). Per minute of dungeon play, walking included. **Mean** is over the archetypes that count it (more than 0), the line to compare with the RATES.

| Archetype | Played (s) | hits_melee | hits_ranged | hits_magic | hits_holy | hits_bare | supers_used | armored_hits | mark_hits | familiar_hits | healed |
|---|---|---|---|---|---|---|---|---|---|---|---|
| barbarian | 4754 | 8 | 0 | 0 | 0 | 65 | 94 | 0 | 0 | 0 | 0 |
| wizard | 5613 | 0 | 0 | 49 | 0 | 30 | 92 | 0 | 0 | 0 | 0 |
| ranger | 5115 | 0 | 44 | 0 | 0 | 41 | 86 | 0 | 76 | 0 | 0 |
| cleric | 5309 | 0 | 0 | 0 | 29 | 21 | 168 | 0 | 0 | 0 | 124 |
| crusader | 7296 | 27 | 0 | 0 | 1 | 56 | 100 | 6 | 0 | 0 | 0 |
| gladiator | 6338 | 36 | 5 | 0 | 0 | 12 | 91 | 4 | 23 | 0 | 0 |
| druid | 4221 | 4 | 0 | 60 | 0 | 47 | 99 | 0 | 0 | 60 | 0 |
| assassin | 6359 | 0 | 38 | 2 | 0 | 46 | 82 | 0 | 79 | 2 | 0 |
| scholar | 8893 | 0 | 0 | 30 | 0 | 12 | 94 | 0 | 0 | 5 | 198 |
| monk | 6655 | 0 | 20 | 0 | 1 | 68 | 115 | 0 | 65 | 0 | 50 |
| **mean** | 60558 | 18 | 26 | 35 | 10 | 39 | 102 | 5 | 60 | 22 | 124 |
| **in use** (RATES) | | 20 | 25 | 30 | 20 | 25 | 1 | 4 | 13 | 35 | 40 |

Supers used is per minute times 10, as above.
