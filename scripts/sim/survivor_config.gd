class_name SurvivorConfig
extends Resource
## The numbers of a Survivor mode run (docs/design/survivors.md, all
## Proposed): how long it lasts, its acts, how many monsters come and how
## fast, their levels, the soul shards they drop and the run levels those buy.
## SurvivorRun plays them.

@export_group("The run")
## Frames the run lasts before the last boss comes (20 minutes).
@export var run_ticks := 72000
## The acts, in order: dungeon themes (data/dungeons/themes/), which bring
## their race, bosses, floor look and music. Each lasts run_ticks / acts.
@export var acts: Array[StringName] = [&"crypt", &"graveyard", &"warcamp", &"troll_caverns", &"ember_forge",
	&"dragons_roost"]
## Half the field's width and height, in pixels (open ground, no walls).
@export var field_half_px := 3000

@export_group("Monsters")
## Monsters alive at the start and at the end of the run (Grunts fill it up).
@export var alive_start := 14
@export var alive_end := 50
## Most new Grunts a frame, so a wave comes in over a moment.
@export var spawns_per_tick := 2
## They come in a ring this far from the player (pixels), plus up to `ring_spread`.
@export var ring_px := 760
@export var ring_spread_px := 160
## A monster farther than this from the player is moved back into the ring.
@export var recycle_px := 1150
## Packs and Elites start coming after this many frames.
@export var packs_from := 3600
## A pack of Champions this often (frames), of this many, plus one per
## `pack_growth_acts` acts gone by.
@export var champion_every := 2700
@export var champion_pack := 2
@export var pack_growth_acts := 2
## An Elite this often, plus one more from act `second_elite_act` (0-based).
@export var elite_every := 3600
@export var second_elite_act := 3
## A horde is many and weak: each rank's Health and damage, in percent of
## the same monster in a dungeon (its unit type's numbers are scaled).
@export var health_percent := {&"grunt": 40, &"champion": 65, &"elite": 70, &"fighter": 70, &"boss": 100}
@export var damage_percent := {&"grunt": 50, &"champion": 65, &"elite": 60, &"fighter": 40, &"boss": 80}
## Gold coins a kill drops by rank, each worth `coin_value_per_level` x its level.
@export var coins := {&"champion": 1, &"elite": 3, &"fighter": 5, &"boss": 12}
@export var coin_value_per_level := 2
## A soldiers' boss calls at most this many of its own at once.
@export var max_summons := 8
## A fallen monster's slot is used again after this many frames (its corpse
## has faded by then).
@export var corpse_ticks := 150

@export_group("Levels")
## Monster level: the character's level plus this, plus one per
## `level_every` frames played, plus the theme's offset for the rank,
## between 1 and 30.
@export var level_offset := -3
@export var level_every := 6000
## A Race Fighter comes this many levels under the monster level.
@export var fighter_level_offset := -2

@export_group("Soul shards and run levels")
## Shards a kill drops, by rank.
@export var shards := {&"grunt": 1, &"champion": 3, &"elite": 8, &"fighter": 25, &"boss": 60}
## Run level n costs shard_base + shard_step x n shards.
@export var shard_base := 4
@export var shard_step := 3
## Shards fly to the player within this many pixels (the Magnet card adds
## `magnet_step_px`) at `shard_speed_px` a second, and are taken on touch.
@export var pull_px := 90
@export var magnet_step_px := 40
@export var shard_speed_px := 600
@export var take_px := 24
## At most this many shards lie on the field: a new one past it joins the last.
@export var max_shards := 300

@export_group("Party (Online)")
## A bigger party kills more: each extra player makes the field hold this
## percent more monsters and every run level cost this percent more shards.
@export var party_alive_percent := 60
@export var party_shard_percent := 50

@export_group("Cards")
## Cards shown at a run level, and the most Specials a run can carry.
@export var cards := 3
@export var max_specials := 6
## A stat card's points, and how much of max Health Second Breath heals.
@export var stat_points := 4
@export var heal_percent := 50
## Run boons: percent a card adds (move speed, every area's radius, Special
## recharge and Super gauge gain) and how many of each a run takes.
@export var speed_boon_percent := 8
@export var area_boon_percent := 10
@export var recovery_boon_percent := 15
@export var boon_max := 5
## Boons a class starts a run with (boon id -> count, under boon_max): the classes that fall first in the horde, so every class can reach the later acts.
## Ranger and Barbarian (2026-12-06, Ricardo): they fell in about two minutes where the Crusader won the run; their kits have no crowd Special and no defence.
@export var class_start_boons := {&"ranger": {"speed": 3, "recovery": 3, "area": 2}, &"barbarian": {"speed": 2, "recovery": 3, "area": 2}}
## Evolution: a Skill with its upgrade tree finished, this many Empower cards
## and a stat card in a stat it needs turns into a stronger version.
@export var evolve_empower_cards := 3

@export_group("Rewards")
## Character XP: the dungeon kill XP of each kill, at this percent.
@export var xp_percent := 15
## What a Survivor run's kills and chest pay on top of a dungeon's (the dungeon's XP times this percent), and its
## chest's own bonus: more gear and jewel rolls, and the gold lump at this percent.
@export var kill_xp_bonus_percent := 150
@export var chest_extra_gear_rolls := 1
@export var chest_extra_jewel_rolls := 1
@export var chest_gold_percent := 150
## A run that lasted this long (frames) rolls a chest when it ends.
@export var chest_after_ticks := 18000
## The chest's loot depth (ChestConfig, 1 to 4: rarity, jewels and the gold's share) is this plus one for each act
## boss that fell, 4 at most; its gear's tier follows the run's top monster level.
@export var chest_depth_base := 1


## The chest's own pay on top (ChestRoller.roll's `bonus`).
func chest_bonus() -> Dictionary:
	return {"gear_rolls": chest_extra_gear_rolls, "jewel_rolls": chest_extra_jewel_rolls, "gold_percent": chest_gold_percent}


func chest_depth(bosses_killed: int) -> int:
	return clampi(chest_depth_base + bosses_killed, 1, 4)
