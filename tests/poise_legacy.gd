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
	# Every hit breaks the bar here, and a break stuns for a flat 150 frames with no immunity
	# (no flinch since 2026-12-02: the stun is the only stop a hit can cause).
	config.player_stun_frames = 150
	config.player_stun_immunity_frames = 0
	config.rank_stun_frames = [150, 150, 150, 0]
	config.rank_stun_immunity_frames = [0, 0, 0, 0]


## The tests of the old heavy attack press Unique (Y) and expect the heavy: with
## no Unique set, every weapon's Unique is its heavy (combat rework stage 5
## gave each family its own: tests/test_uniques.gd tests them). The Combo
## chain is melee since 2026-10-28, so a family whose old heavy fired a
## projectile gets that heavy back here: its melee heavy with the Unique's
## projectile and hitbox.
## The weapons loaded here, kept alive so the changes stay (the resource cache
## only holds them weakly).
static var _kept: Array = []
## The legacy heavy of each melee heavy, so a family's tiers share one.
static var _legacy := {}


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
					_kept.append(w)
					if w.unique and w.unique.projectile != null and w.heavy_attack and w.heavy_attack.projectile == null:
						if not _legacy.has(w.heavy_attack):
							var old: ActionData = w.heavy_attack.duplicate()
							old.projectile = w.unique.projectile
							old.reach = w.unique.reach
							old.half_width = w.unique.half_width
							_legacy[w.heavy_attack] = old
						w.heavy_attack = _legacy[w.heavy_attack]
					w.unique = null
