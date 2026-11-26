extends SceneTree
## A party's role icons and a taunted monster (trinity step 5a). Run with:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --script res://tools/threat_hud_shot.gd -- out.png

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const ArenaView := preload("res://scripts/game/arena_view.gd")


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "threat_hud.png"
	for a in OS.get_cmdline_user_args():
		out = a
	var view := ArenaView.new()
	view.bindings = InputBindings.new()
	var sim := CombatSim.new(CONFIG, 1)
	var tank: FighterStats = load("res://data/presets/barbarian_war_hammer.tres").duplicate()
	tank.off_hand = load("res://data/weapons/round_shield/round_shield.tres")
	tank.weapon = load("res://data/weapons/war_hammer/war_hammer.tres")
	var healer: FighterStats = load("res://data/presets/cleric_last_rite_sceptre.tres").duplicate()
	var dps: FighterStats = load("res://data/presets/assassin_rimeblood_kris.tres").duplicate()
	var seats: Array[FighterStats] = [tank, healer, dps]
	for k in 3:
		seats[k].team = 1
		sim.add_fighter(seats[k], Vector2i(-220, -120 + k * 120), 1)
	var m: FighterStats = load("res://data/units/champion.tres").duplicate() if false else load("res://data/fighters/brigand.tres").duplicate()
	m.team = 2
	var mi := sim.add_fighter(m, Vector2i(120, 0), 5)
	sim.fighters[mi].taunt_ticks = 200
	sim.fighters[mi].taunt_by = 0
	view.sim = sim
	view.party_names.assign(["Brann", "Maud", "Rook"])
	get_root().add_child(view)
	for i in 20:
		await process_frame
	get_root().get_viewport().get_texture().get_image().save_png(out)
	print("saved ", out)
	quit(0)
