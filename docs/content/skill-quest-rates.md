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
