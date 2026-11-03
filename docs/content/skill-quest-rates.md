# Skill quest rates (measured)

Written by `tools/skill_quest_rates.gd` (60 s Survivor runs at level 10, fully automatic Combat options; a Survivor horde is denser than a dungeon floor, so these are upper bounds). Per minute of play, per counter; **guess** is `tools/gen_skill_quests.gd` RATES.

| Archetype | Played (s) | hits_melee | hits_ranged | hits_magic | hits_holy | hits_bare | supers_used | armored_hits | mark_hits | familiar_hits | healed |
|---|---|---|---|---|---|---|---|---|---|---|---|
| barbarian | 60 | 43 | 0 | 0 | 0 | 161 | 240 | 0 | 0 | 0 | 0 |
| **guess** | | 40 | 40 | 40 | 40 | 6 | 1 | 5 | 15 | 15 | 100 |

A counter reads 0 for an archetype that never does that thing (a Barbarian lands no Magic hits). Supers used is per minute times 10 (so 5 is 0.5 a minute).
