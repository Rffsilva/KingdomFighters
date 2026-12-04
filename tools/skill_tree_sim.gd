extends SceneTree
## What every Skill does with each of its capstones, measured in the sim (docs/content/skill-tree-balance.md): a level 30
## preset of each class casts the Skill once at five training dummies (one 100 px ahead, four packed behind it; and again with the pack 50 px
## nearer, for melee reach: the better cast counts) with a
## wounded ally at its side, and the sim runs 15 seconds. One line a variant (`plain` = the four plain nodes maxed, no
## capstone; then each capstone on top of them):
##   class, kind, skill, variant, style, default, Mana, cooldown s, bars, cast frames, damage on the first dummy,
##   damage on all five, healing (ally and self), dummies hit.
## The dummies never hit back, so guards, taunts and thorns measure as nothing here: read those by hand.
## Run with: godot --headless --path . --script res://tools/skill_tree_sim.gd [-- class=wizard] > out.tsv

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const FighterLoadout := preload("res://scripts/game/fighter_loadout.gd")
const SOUTH := 2
const TICKS := 900
const PRESS_AT := 5
const BIG_HEALTH := 1000000
## The dummies: the first is the one aimed at.
const SPOTS: Array[Vector2i] = [Vector2i(0, 100), Vector2i(-45, 130), Vector2i(45, 130), Vector2i(-25, 170), Vector2i(25, 170)]
const ALLY_AT := Vector2i(60, 0)
## How far the pack is pulled in for the near cast (the first dummy then stands 50 px ahead).
const NEAR := 50


func _init() -> void:
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("class="):
			only = arg.substr(6)
	var pools: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/skill_pools.json"))
	print("class\tkind\tskill\tvariant\tstyle\tdefault\tmana\tcooldown\tbars\tcast\tsingle\ttotal\theal\thit")
	var files := DirAccess.get_files_at("res://data/presets")
	for arch in pools:
		if only != "" and arch != only:
			continue
		var preset: FighterStats = null
		for f in files:
			if f.begins_with(arch + "_") and f.ends_with(".tres"):
				preset = load("res://data/presets/" + f)
				break
		if preset == null:
			continue
		for kind in pools[arch]:
			for path in pools[arch][kind]:
				_skill(arch, "special" if kind == "special" else "super", load(path), preset)
	quit(0)


func _skill(arch: String, kind: String, skill: ActionData, preset: FighterStats) -> void:
	var plain: Array = []
	for n in SkillUpgrades.nodes(skill):
		if not SkillUpgrades.is_capstone(n):
			for r in int(n.ranks):
				plain.append(str(n.id))
	_variant(arch, kind, skill, preset, plain, "plain", "", false)
	var chosen := SkillUpgrades.default_capstone(skill)
	for n in SkillUpgrades.capstones(skill):
		_variant(arch, kind, skill, preset, plain + [str(n.id)], str(n.id), str(n.get("style", "")), str(n.id) == chosen)


func _variant(arch: String, kind: String, skill: ActionData, preset: FighterStats, picks: Array, label: String,
		style: String, is_default: bool) -> void:
	var baked := SkillUpgrades.bake(skill, picks)
	# Twice: the pack near (melee reach) and far; the better cast counts.
	var best := {}
	for near in [NEAR, 0]:
		var got := _cast(kind, baked, preset, near)
		if best.is_empty() or got.single + got.total + got.heal > best.single + best.total + best.heal:
			best = got
	print("%s\t%s\t%s\t%s\t%s\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d" % [arch, kind, skill.id, label, style, int(is_default),
		best.mana, baked.cooldown_ticks / 60, baked.super_cost, baked.total_frames(), best.single, best.total, best.heal, best.hit])


## One cast of `baked` with the pack pulled `near` px toward the caster: {mana, single, total, heal, hit}.
func _cast(kind: String, baked: ActionData, preset: FighterStats, near: int) -> Dictionary:
	var me: FighterStats = PLAYER.duplicate()
	FighterLoadout.dress(me, preset)
	for stat in [&"level", &"strength", &"precision", &"intelligence", &"spirit", &"max_health"]:
		if stat in preset:
			me.set(stat, preset.get(stat))
	if kind == "super":
		me.specials = [null, null]
		me.supers = [baked]
	else:
		me.specials = [baked, null]
		me.supers = []
	me.team = 1
	me.health_regen = false
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(me, Vector2i.ZERO, 4)
	var ally: FighterStats = PLAYER.duplicate()
	ally.team = 1
	ally.health_regen = false
	ally.max_health = BIG_HEALTH
	sim.add_fighter(ally, ALLY_AT, 4)
	for at in SPOTS:
		var d: FighterStats = DUMMY.duplicate()
		d.team = 2
		d.health_regen = false
		d.ai_attack_interval = 0
		d.max_health = BIG_HEALTH
		sim.add_fighter(d, at - Vector2i(0, near), 4)
	var caster: FighterState = sim.fighters[0]
	caster.super_milli = sim.super_max_milli(caster)
	caster.mana_milli = caster.max_mana() * 1000
	caster.health_milli = caster.max_health() * 500
	sim.fighters[1].health_milli = BIG_HEALTH * 500
	var before: Array[int] = []
	for f in sim.fighters:
		before.append(f.health_milli)
	var mana0 := caster.mana_milli
	var mana_low := mana0
	for i in TICKS:
		var p := SimInput.new()
		if i == PRESS_AT:
			p.move_dir = SOUTH
			if kind == "super":
				p.super_move = true
			else:
				p.special_1 = true
		var inputs: Array[SimInput] = [p]
		for k in sim.fighters.size() - 1:
			inputs.append(SimInput.new())
		sim.step(inputs)
		if i < PRESS_AT + 120:
			mana_low = mini(mana_low, caster.mana_milli)
	var heal := 0
	for i in 2:
		heal += maxi(sim.fighters[i].health_milli - before[i], 0)
	var single := 0
	var total := 0
	var hit := 0
	for i in range(2, sim.fighters.size()):
		var lost := maxi(before[i] - sim.fighters[i].health_milli, 0)
		total += lost
		if i == 2:
			single = lost
		if lost > 0:
			hit += 1
	return {"mana": (mana0 - mana_low) / 1000, "single": single / 1000, "total": total / 1000, "heal": heal / 1000, "hit": hit}
