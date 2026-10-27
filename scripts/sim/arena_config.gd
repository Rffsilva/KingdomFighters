class_name ArenaConfig
extends Resource
## The Arena's waves (docs/design/arena.md, decided 2026-10-27): every number
## the wave Arena uses. Baselines, expected to be tuned.
## A round is `waves_per_round` waves; the last wave of a round is its hard wave.

## The races a player can pick; each fights with the soldiers and bosses of
## the dungeon theme that has it.
@export var races: Array[StringName] = [&"goblin", &"skeleton"]
@export var waves_per_round := 5
## Rounds 1 to this have their own rules; deeper rounds repeat the last one.
@export var scripted_rounds := 3

@export_group("Wave size")
## Soldiers in wave 1 for one player, and how many more each next wave adds.
@export var base_count := 4
@export var count_per_wave := 1
## Each player past the first adds this percent of the wave.
@export var party_extra_percent := 60
## The hard wave also brings this percent of an ordinary wave as escort.
@export var escort_percent := 50

@export_group("Who comes")
## Round 1 (grunts and champions): the percent of champions in waves 1 to 5
## (the hard wave's escort uses the last).
@export var round1_champion_percent: Array[int] = [0, 20, 30, 40, 40]
## Rounds 2 and up (all soldiers): grunt, champion and elite weights, three per
## wave, waves 1 to 5.
@export var soldier_weights: Array[int] = [60, 30, 10, 50, 35, 15, 40, 40, 20, 30, 40, 30, 30, 40, 30]
## Round 3 and up: Fighters in every ordinary wave, per player, and the extra
## ones per round past the scripted ones.
@export var fighters_per_player := 1
@export var extra_fighters_per_round := 1
## Rounds past the scripted ones: a boss comes again at the hard wave, and one
## more boss per this many rounds past.
@export var rounds_per_extra_boss := 3

@export_group("Levels")
## Added to the monster level by rank, and per round after the first.
@export var rank_level_offset := {&"grunt": -2, &"champion": 0, &"elite": 2, &"fighter": 0, &"boss": 3}
@export var level_per_round := 1
@export var max_level := 40

@export_group("Pace")
## Ticks before the first wave, and between a cleared wave and the next.
@export var start_ticks := 120
@export var pause_ticks := 150
## Bosses' summoned soldiers alive at once (shared with the dungeons).
@export var max_reinforcements := 8

@export_group("Rewards")
## The chest of a cleared round is rolled as a dungeon of this level: the round
## itself (rounds past the chest table's last row use that row).
@export var chest_level_per_round := 1
## Health a player gets back when they go on to the next round, in percent
## of their maximum.
@export var round_heal_percent := 100
