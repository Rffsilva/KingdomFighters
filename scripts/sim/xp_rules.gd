class_name XpRules
extends RefCounted
## Experience from kills and chests, and the level curve (docs/design/
## experience.md). Integer math only; every number is in an XpConfig.
## The sim only reports kills: this turns them into XP.


## XP a kill is worth before it is shared: the rank's XP per level times the
## enemy's level, times the mini-boss percent for a mini-boss and the race
## Fighter percent for a named race Fighter.
static func kill_pool(config: XpConfig, rank: StringName, enemy_level: int, mini_boss := false,
		race_fighter := false) -> int:
	var xp := int(config.rank_xp_per_level.get(rank, 0)) * maxi(enemy_level, 1)
	if mini_boss:
		xp = xp * config.mini_boss_percent / 100
	if race_fighter:
		xp = xp * config.race_fighter_percent / 100
	return xp


## The factor for an enemy of this level against a player of that level, in
## percent: 100 plus the step per level of difference, kept between the min
## and max.
static func difference_percent(config: XpConfig, enemy_level: int, player_level: int) -> int:
	var percent := 100 + config.difference_percent_per_level * (enemy_level - player_level)
	return clampi(percent, config.difference_min_percent, config.difference_max_percent)


static func mode_percent(config: XpConfig, mode: int) -> int:
	return int(config.mode_percent[clampi(mode, 0, config.mode_percent.size() - 1)])


## What one player gets from a kill: the pool split evenly between the party
## (every player counts, near or far), times that player's own level
## difference and mode.
static func kill_xp(config: XpConfig, pool: int, enemy_level: int, player_level: int, party_size: int,
		mode := 0) -> int:
	return pool * difference_percent(config, enemy_level, player_level) * mode_percent(config, mode) \
			/ (maxi(party_size, 1) * 10000)


## What a player's end chest gives: not shared, so no split. The monster
## level stands in for the enemy's level in the difference.
static func chest_xp(config: XpConfig, monster_level: int, dungeon_level: int, player_level: int,
		mode := 0) -> int:
	return config.chest_xp_per_level * maxi(monster_level, 1) * maxi(dungeon_level, 1) \
			* difference_percent(config, monster_level, player_level) * mode_percent(config, mode) / 10000


## XP to go from this level to the next (0 at the highest level): the level times the XP per level, the first
## levels a share of it.
static func xp_to_next(config: XpConfig, level: int, max_level: int) -> int:
	if level >= max_level:
		return 0
	var need := config.xp_to_next_per_level * maxi(level, 1)
	if level >= 1 and level <= config.early_need_percent.size():
		need = need * config.early_need_percent[level - 1] / 100
	return need


## The monster level to suggest: the party's average level, rounded to the
## nearest (halves up), between 1 and max_level. Players can change it.
static func suggested_monster_level(levels: Array, max_level: int) -> int:
	if levels.is_empty():
		return 1
	var sum := 0
	for l in levels:
		sum += int(l)
	return clampi((sum * 2 + levels.size()) / (levels.size() * 2), 1, max_level)


## A level and the XP held toward the next after gaining `gained`:
## [level, xp]. Levels stop at max_level, where XP is dropped.
static func add_xp(config: XpConfig, level: int, xp: int, gained: int, max_level: int) -> Array:
	xp += maxi(gained, 0)
	while level < max_level and xp >= xp_to_next(config, level, max_level):
		xp -= xp_to_next(config, level, max_level)
		level += 1
	if level >= max_level:
		xp = 0
	return [level, xp]


## The XP of `gained` that add_xp drops because the highest level is reached: what a Kingdom takes as Renown.
static func spill(config: XpConfig, level: int, xp: int, gained: int, max_level: int) -> int:
	xp += maxi(gained, 0)
	while level < max_level and xp >= xp_to_next(config, level, max_level):
		xp -= xp_to_next(config, level, max_level)
		level += 1
	return xp if level >= max_level else 0
