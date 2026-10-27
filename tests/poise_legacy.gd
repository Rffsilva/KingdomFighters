extends RefCounted
## The old all-or-nothing poise, for the tests of combat mechanics that
## assume a hit flinches by its level (combat rework stage 3 made poise a
## filling bar: tests/test_poise.gd tests the bar with the real numbers).
## Each level deals a thousand times the one below it and each rank's bar is
## the damage of the level it flinches from: a Normal fighter flinches from
## everything, a Champion from a medium up, an Elite from a heavy up, a Boss
## from an Ultimate.


static func apply(config: SimConfig) -> void:
	no_uniques()
	config.poise_damage = [1, 1000, 1000000, 1000000000, 1000000000000]
	config.player_poise_max = 1
	config.rank_poise_max = [1, 1000, 1000000, 1000000000000]
	config.poise_buff_step = 999


## The tests of the old heavy attack press Unique (Y) and expect the heavy: with
## no Unique set, every weapon's Unique is its heavy (combat rework stage 5
## gave each family its own: tests/test_uniques.gd tests them).
static func no_uniques() -> void:
	var stack: Array[String] = ["res://data/weapons"]
	while not stack.is_empty():
		var dir: String = stack.pop_back()
		for sub in DirAccess.get_directories_at(dir):
			stack.append(dir + "/" + sub)
		for file in DirAccess.get_files_at(dir):
			if file.ends_with(".tres"):
				var w := load(dir + "/" + file) as WeaponData
				if w:
					w.unique = null
