extends SceneTree
## Headless tests for the sieges' final art (Battles step 1, task B4, docs/design/battles.md): the Kingdom's soldiers
## wear their own armor and carry their own weapons, which are twins of the old stand-ins in every number and move
## (so the sim cannot tell), all of it soldier gear out of the training catalog, with art and icons; the siege's
## icons exist (the gate, the soldier kinds, the orders); the Marshal's cast entry resolves to his campaign outfit and
## baton and has his idle rows; the painter draws the field, the damaged gate and the pennants without errors and
## reads the gate's strength. Run with:
##   godot --headless --path . --script res://tests/test_battle_art.gd

const B: BattleConfig = preload("res://data/battles/battle_config.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const SIM_CONFIG: SimConfig = preload("res://data/sim_config.tres")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const ArenaView := preload("res://scripts/game/arena_view.gd")
const UNITS := ["grunt", "champion", "elite"]
const SLOTS := ["helm", "gloves", "chest", "pants"]
## Each Kingdom weapon and the soldier weapon it is the twin of.
const TWINS := {&"kingdom_levy_sword": "rusted_sword", &"kingdom_sergeant_blade": "grave_blade",
	&"kingdom_halberd": "bone_halberd", &"kingdom_longbow": "bone_bow"}
const ICONS := [&"siege_gate", &"soldier_grunt", &"soldier_archer", &"soldier_champion", &"soldier_elite",
	&"order_push", &"order_hold", &"order_fall_back"]

var _failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _run() -> void:
	_test_armor()
	_test_weapons()
	_test_icons()
	_test_marshal()
	await _test_painter()
	await _test_strongholds()
	if _failures.is_empty():
		print("test_battle_art: all passed")
		quit(0)
	else:
		for f in _failures:
			print("FAIL: ", f)
		quit(1)


func _test_armor() -> void:
	_check(B.soldier_armor.size() == 12, "the Kingdom has 12 soldier pieces (%d)" % B.soldier_armor.size())
	for unit_id in UNITS:
		var unit: UnitData = load("res://data/units/%s.tres" % unit_id)
		var pieces := B.armor_for(StringName(unit_id))
		_check(pieces.size() == 4, "%s: four Kingdom pieces" % unit_id)
		for piece in pieces:
			var slot: String = SLOTS[piece.slot]
			var shared: ArmorData = unit.get(slot)
			_check(piece.soldier_gear and piece.soldier_unit == StringName(unit_id), "%s is the %s's soldier gear" % [piece.id, unit_id])
			_check(not CATALOG.armor.has(piece), "%s stays out of the training catalog" % piece.id)
			_check(piece.defense == shared.defense and piece.weight == shared.weight,
				"%s has the shared %s's defense and weight" % [piece.id, shared.id])
			_check(ItemIcons.has_icon(piece), "%s has an icon" % piece.id)
			_check(DirAccess.dir_exists_absolute("res://art/armor/%s" % piece.id), "%s has art" % piece.id)


func _test_weapons() -> void:
	for kind in BattleConfig.KINDS:
		var w := B.weapon_of(kind)
		_check(w != null and TWINS.has(w.id), "the %s carries a Kingdom weapon (%s)" % [kind, w.id if w else "none"])
		if w == null or not TWINS.has(w.id):
			continue
		var twin: WeaponData = load("res://data/weapons/%s/%s.tres" % [TWINS[w.id], TWINS[w.id]])
		for field in ["damage", "requirement", "projectile_offset", "melee", "ranged", "two_handed", "archer",
				"shot_cooldown_ticks", "soldier_unit", "spawns_in_dungeons", "weight"]:
			if field in twin:
				_check(w.get(field) == twin.get(field), "%s's %s is its twin's" % [w.id, field])
		for move in ["light_attack", "medium_attack", "heavy_attack", "defense", "unique"]:
			if move in twin:
				_check(w.get(move) == twin.get(move), "%s's %s is its twin's very move" % [w.id, move])
		_check(w.scaling.strength == twin.scaling.strength and w.scaling.dexterity == twin.scaling.dexterity
			and w.scaling.speed == twin.scaling.speed, "%s scales like its twin" % w.id)
		_check(not CATALOG.weapons.has(w), "%s stays out of the training catalog" % w.id)
		_check(ItemIcons.has_icon(w), "%s has an icon" % w.id)
		_check(ResourceLoader.exists("res://art/weapons/%s/weapon.png" % w.id), "%s has art" % w.id)


func _test_icons() -> void:
	for key in ICONS:
		_check(ItemIcons.menu_texture(key) != null, "the %s icon exists" % key)
	for kind in BattleConfig.KINDS:
		_check(Marshal.kind_texture(kind) != null, "the Marshal shows the %s's icon" % kind)


func _test_marshal() -> void:
	var figures := NpcFigures.new()
	_check(figures.has(&"marshal"), "the Marshal's cast entry resolves")
	var f := figures.fighter(&"marshal")
	_check(f != null, "the Marshal has a figure")
	if f != null:
		_check(f.stats.helm == null, "the Marshal is bare headed")
		_check(f.stats.chest != null and f.stats.chest.id == &"npc_campaign_coat", "the Marshal wears his campaign coat")
		_check(f.stats.weapon != null and f.stats.weapon.id == &"campaign_baton", "the Marshal holds his baton")
	_check(NpcMotion.DEFS.has(&"marshal") and NpcMotion.LOOKS.has(&"marshal") and NpcMotion.REPEAT.has(&"marshal"),
		"the Marshal breathes, looks about and taps his map in bursts")


## The painter on a seeded siege: draws the floor and every prop at each damage stage and the pennants (headless, so
## nothing is shown), and reads the gate's strength.
func _test_painter() -> void:
	var config := BattleRunner.sim_config(SIM_CONFIG, B)
	var sim := CombatSim.new(config, 5)
	var player: FighterStats = load("res://data/fighters/player.tres")
	var index := sim.add_fighter(player.duplicate(), Vector2i.ZERO, 2)
	var army := {"grunt": 6, "archer": 2, "champion": 2, "elite": 1}
	var run := BattleRunner.new(B, sim, 5, 1, army, [index] as Array[int], &"troll")
	var view := ArenaView.new()
	view.sim = sim
	view.hud_fighter = 0
	view.team_rings = true
	root.add_child(view)
	var painter := BattlePainter.new(STYLE, view, run)
	_check(painter.region != null, "the camp takes its land's colors")
	_check(is_equal_approx(painter.gate_ratio(), 1.0), "a fresh gate is whole")
	_check(painter.lane_distance(Vector2(run.lane_x(0), 0)) < 1.0, "the left lane runs down its lane")
	_check(painter.lane_distance(Vector2(run.lane_x(2), 0)) < 1.0, "the right lane runs down its lane")
	_check(painter.lane_distance(Vector2((run.lane_x(0) + run.lane_x(1)) / 2.0, 0)) > BattlePainter.LANE_HALF,
		"turf between the lanes")
	view.live_floor = painter.draw_floor
	view.props = painter.props()
	view.fighter_marks = painter.draw_fighter_mark
	var canvas := Node2D.new()
	root.add_child(canvas)
	var drawn := {"frames": 0, "marks": 0}
	canvas.draw.connect(func():
		painter.draw_floor(canvas)
		for p in view.props:
			p.draw.call(canvas)
		for i in run.allies:
			painter.draw_fighter_mark(canvas, i, sim.fighters[i], Vector2(100, 100), true)
			painter.draw_fighter_mark(canvas, i, sim.fighters[i], Vector2(100, 100), false)
			drawn.marks += 1
		drawn.frames += 1)
	for percent in [100, 60, 40, 20, 0]:
		run.gate_milli = run.gate_max * 10 * percent
		_check(absf(painter.gate_ratio() - percent / 100.0) < 0.001, "the gate reads %d%%" % percent)
		canvas.queue_redraw()
		await process_frame
		await process_frame
	_check(drawn.frames >= 1, "the field was drawn (%d frames)" % drawn.frames)
	_check(drawn.marks > 0, "the allies get their pennants")
	canvas.queue_free()
	view.queue_free()
	await _test_castle_looks(config)


## The wall, gate and towers by the Kingdom's building levels: the looks, the towers by Watchtower level, the archers'
## posts, and every combination drawn at every gate strength without errors.
func _test_castle_looks(config: SimConfig) -> void:
	for pair in [[0, 1], [1, 1], [3, 4], [4, 5], [7, 8], [8, 9], [10, 10]]:
		var want := CastleArt.stage_of(pair[0])
		_check(want == (0 if pair[0] == 0 else (1 if pair[0] <= 3 else (2 if pair[0] <= 7 else 3))), "stage_of %d" % pair[0])
	var counts := {0: 0, 1: 1, 4: 2, 8: 3, 10: 3}
	for lvl in counts:
		var sim := CombatSim.new(config, 5)
		var player: FighterStats = load("res://data/fighters/player.tres")
		var index := sim.add_fighter(player.duplicate(), Vector2i.ZERO, 2)
		var run := BattleRunner.new(B, sim, 5, 1, {"grunt": 4}, [index] as Array[int], &"troll", {"wall_archers": 2})
		var view := ArenaView.new()
		view.sim = sim
		view.hud_fighter = 0
		root.add_child(view)
		var painter := BattlePainter.new(STYLE, view, run, {"walls": lvl, "watchtower": lvl})
		_check(painter.watch_towers_per_side() == counts[lvl], "Watchtower %d stands %d towers a side" % [lvl, counts[lvl]])
		_check(painter.wall_stage() == CastleArt.stage_of(lvl) and painter.watch_stage() == CastleArt.stage_of(lvl), "level %d looks" % lvl)
		var props := painter.props()
		_check(props.size() == BattlePainter.new(STYLE, view, run).props().size() + (2 if lvl > 0 else 0), "level %d: a post under each wall archer" % lvl)
		view.props = props
		var canvas := Node2D.new()
		root.add_child(canvas)
		var frames := {"n": 0}
		canvas.draw.connect(func():
			for p in props:
				p.draw.call(canvas)
			frames.n += 1)
		for percent in [100, 60, 30, 0]:
			run.gate_milli = run.gate_max * 10 * percent
			canvas.queue_redraw()
			await process_frame
			await process_frame
		_check(frames.n >= 1, "level %d drew" % lvl)
		canvas.queue_free()
		view.queue_free()
	var heights: Array = BattlePainter.WALL_STAGE_HEIGHT
	_check(heights[3] > heights[2] and heights[2] > heights[1], "the wall grows from timber to the tallest stone")
	_check(BattlePainter.WALL_STAGE_HEIGHT[0] == BattlePainter.WALL_HEIGHT, "level 0 keeps today's wall")


## The defenders' strongholds (attack sieges): each race picks its own look, a defence and an unknown race keep the
## stone castle, every look draws at every damage stage with the Watchtower's towers, the look never touches the sim
## (a checksum with and without a painter), and the ram only exists in an attack.
func _test_strongholds() -> void:
	var races := [&"goblin", &"skeleton", &"orc", &"troll", &"demon", &"dragonkin"]
	var config := BattleRunner.sim_config(SIM_CONFIG, B)
	var sums := {}
	for with_painter in [false, true]:
		for race in races:
			var sim := CombatSim.new(config, 5)
			var player: FighterStats = load("res://data/fighters/player.tres")
			var index := sim.add_fighter(player.duplicate(), Vector2i.ZERO, 2)
			var kit := {"race": str(race), "threat": 2, "level": 6, "soldiers": {"grunt": 3}, "walls": 4, "watchtower": 4}
			var run := BattleRunner.new(B, sim, 5, 2, {"grunt": 4}, [index] as Array[int], &"", {}, BattleRunner.MODE_ATTACK, BattleGame.defender_of({"defender": kit}))
			var view := ArenaView.new()
			view.sim = sim
			view.hud_fighter = 0
			root.add_child(view)
			var painter := BattlePainter.new(STYLE, view, run, {"walls": 4, "watchtower": 4})
			_check(painter.stronghold != null and painter.stronghold.look == race, "%s defends in its own stronghold" % race)
			_check(painter.props().size() > 0 and painter.ram_origin < 0, "%s: the ram waits for the army" % race)
			if with_painter:
				view.props = painter.props()
				var canvas := Node2D.new()
				root.add_child(canvas)
				var frames := {"n": 0}
				canvas.draw.connect(func():
					painter.draw_floor(canvas)
					for p in view.props:
						p.draw.call(canvas)
					frames.n += 1)
				for percent in [100, 60, 30, 0]:
					run.gate_milli = run.gate_max * 10 * percent
					painter.ram_origin = 0 if percent == 30 else -1
					canvas.queue_redraw()
					await process_frame
					await process_frame
				_check(frames.n >= 1, "%s's stronghold drew at every gate strength" % race)
				canvas.queue_free()
			run.gate_milli = run.gate_max * 1000
			for i in 120:
				run.step([SimInput.new()] as Array[SimInput])
				sim.step([SimInput.new()] as Array[SimInput])
			sums[[with_painter, race]] = run.checksum()
			view.queue_free()
	for race in races:
		_check(sums[[false, race]] == sums[[true, race]], "%s: the stronghold look never changes the sim" % race)
	# A defence keeps the stone castle (the race is the attackers'); a race without a look does too.
	var sim2 := CombatSim.new(config, 5)
	var idx := sim2.add_fighter((load("res://data/fighters/player.tres") as FighterStats).duplicate(), Vector2i.ZERO, 2)
	var defence := BattleRunner.new(B, sim2, 5, 1, {"grunt": 2}, [idx] as Array[int], &"troll")
	var view2 := ArenaView.new()
	view2.sim = sim2
	root.add_child(view2)
	var plain := BattlePainter.new(STYLE, view2, defence)
	_check(plain.stronghold == null, "a defence stays the plain stone castle")
	var attack_props := BattlePainter.new(STYLE, view2, BattleRunner.new(B, sim2, 5, 1, {"grunt": 2}, [idx] as Array[int], &"", {}, BattleRunner.MODE_ATTACK, BattleGame.defender_of({"defender": {"race": "orc", "threat": 1}}))).props().size()
	_check(attack_props > 0, "an attack draws the ram prop beside the field (%d, a defence %d)" % [attack_props, plain.props().size()])
	_check(BattlePainter.StrongholdArt.look_of(&"human") == &"", "a race without a look has none")
	var lo := 9.0
	var hi := -9.0
	for t in 60:
		lo = minf(lo, plain.ram_swing(t))
		hi = maxf(hi, plain.ram_swing(t))
	_check(lo < 0.0 and hi > 0.9, "the swing pulls back and thrusts past rest (%f..%f)" % [lo, hi])
	view2.queue_free()
