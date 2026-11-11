class_name XpConfig
extends Resource
## What experience a kill and a chest give and how fast levels come
## (docs/design/experience.md, decided 2026-10-25). Baselines, expected to be
## tuned: every number is here. All percents are whole numbers.

@export_group("Kills")
## XP per level of the enemy, by rank (unit type id). A level 10 grunt gives 50.
@export var rank_xp_per_level := {&"grunt": 5, &"champion": 15, &"elite": 40, &"fighter": 60, &"boss": 250}
## A mini-boss gives its rank's XP times this percent.
@export var mini_boss_percent := 300
## A named race Fighter gives its rank's XP times this percent (Proposed,
## 2026-10-28: the hardest enemy after the bosses, so it pays more than a
## plain Fighter).
@export var race_fighter_percent := 150

@export_group("Level difference")
## Added to the XP for each level the enemy is above the player (taken away
## for each level below), in percent.
@export var difference_percent_per_level := 10
## The factor never goes below or above these, in percent.
@export var difference_min_percent := 25
@export var difference_max_percent := 150

@export_group("Difficulty")
## By Easy, Medium and Hardcore (the same order as the gold in ChestConfig).
@export var mode_percent: Array[int] = [100, 150, 200]

@export_group("End chest")
## Breaking a chest gives this much XP per monster level and per dungeon
## level, to the player whose chest it is (not shared).
@export var chest_xp_per_level := 125

@export_group("Levels")
## XP to go from level L to L + 1 is this times L.
@export var xp_to_next_per_level := 900
## The first levels cost a share of that, in percent, from level 1 on (a level past the list costs all of it),
## so a first run still ends on a level.
@export var early_need_percent: Array[int] = [50, 75]
