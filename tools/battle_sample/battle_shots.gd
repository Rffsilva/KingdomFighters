extends SceneTree
## SAMPLE ONLY (Battles step 1, task B3, 2026-11-11): shots of a siege for Ricardo's sample sheet, made with the
## game's own view (ArenaView, SceneLight, CharacterPainter, NpcFigures) and a sample painter of the field
## (battle_sample_painter.gd). Needs a display:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --script res://tools/battle_sample/battle_shots.gd -- <shot> out=<png> [key=value ...]
## Shots:
##   field   mood=dusk|night  view=overview|gate|mid   the field, the wall, the lanes and the camp
##   allies  mark=a|b|c                                Kingdom soldiers beside orcs: a gold ring, a back pennant, a gold tint
##   gate    bar=a|b|c strength=0..100                 the gate as the thing to protect: a HUD bar, a plaque, a beacon and pointer
##   marshal                                           the Marshal at his map table (both looks)
## Allies are on team 0 with the soldier AI; nothing here changes the sim's rules.

const ArenaView := preload("res://scripts/game/arena_view.gd")
const Painter := preload("res://tools/battle_sample/battle_sample_painter.gd")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const ORC: RaceData = preload("res://data/races/orc.tres")
const HUMAN: RaceData = preload("res://data/races/human.tres")
const LEVEL := 13

var args := {}
var shot := "field"
var view: ArenaView
var painter
var sim: CombatSim
var frames := 0
var shoot_at := 90
var focus := Vector2i.ZERO
var allies: Array[int] = []
var mark := "a"
var overlay: Node2D


class Overlay extends Node2D:
	## The gate's strength in the HUD (bar a) and the pointer at the screen's edge toward a gate out of sight (c).
	var shots
	var font: Font
	func _draw() -> void:
		var v: ArenaView = shots.view
		var screen := ArenaView.screen_rect(self).size
		var p = shots.painter
		var strength: int = p.gate_strength
		var gate := v.window_pos(Vector2i(Vector2(0, Painter.WALL_Y - 60.0) * CombatSim.UNITS_PER_PX))
		var bar: String = shots.args.get("bar", "")
		if bar == "a" or bar == "c":
			_hud_bar(Vector2(screen.x / 2.0, 30.0), strength, 440.0)
		if bar == "c" and not Rect2(Vector2.ZERO, screen).grow(-30).has_point(gate):
			_pointer(gate, screen, strength)

	func _gate_glyph(c: Vector2, s: float, color: Color) -> void:
		# A little gatehouse: two towers and an arch.
		for side in [-1.0, 1.0]:
			draw_rect(Rect2(c + Vector2(side * s * 0.62 - s * 0.22, -s * 0.9), Vector2(s * 0.44, s * 1.5)), color)
		draw_rect(Rect2(c + Vector2(-s * 0.45, -s * 0.5), Vector2(s * 0.9, s * 1.1)), color)
		draw_circle(c + Vector2(0, s * 0.25), s * 0.26, STYLE.ink)
		draw_rect(Rect2(c + Vector2(-s * 0.26, s * 0.25), Vector2(s * 0.52, s * 0.35)), STYLE.ink)

	func _hud_bar(top_mid: Vector2, strength: int, w: float) -> void:
		var r := Rect2(top_mid - Vector2(w / 2.0, 0), Vector2(w, 18))
		draw_rect(r.grow(4), STYLE.ink)
		draw_rect(r.grow(2), STYLE.grace_dark)
		draw_rect(r, STYLE.stone_dark)
		var fill := STYLE.grace if strength > 35 else STYLE.health
		draw_rect(Rect2(r.position, Vector2(w * strength / 100.0, r.size.y)), fill)
		draw_rect(Rect2(r.position, Vector2(w * strength / 100.0, 5)), Color(STYLE.grace_pale, 0.5))
		for k in range(1, 10):
			var x := r.position.x + w * k / 10.0
			draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(STYLE.ink, 0.5), 1.5)
		_gate_glyph(Vector2(r.position.x - 24, r.get_center().y), 20.0, STYLE.bone)
		var title := "THE GATE  %d%%" % strength
		var tf: Font = STYLE.title_font
		var tw := tf.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		draw_string(tf, Vector2(top_mid.x - tw / 2.0 + 1, r.end.y + 22), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, STYLE.ink)
		draw_string(tf, Vector2(top_mid.x - tw / 2.0, r.end.y + 21), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, STYLE.bone)

	func _pointer(gate: Vector2, screen: Vector2, strength: int) -> void:
		var c := screen / 2.0
		var d := (gate - c).normalized()
		# Where the line from the middle to the gate leaves the screen (a margin in).
		var m := Rect2(Vector2(70, 90), screen - Vector2(140, 170))
		var t := INF
		for k in 2:
			if absf(d[k]) > 0.001:
				var edge: float = (m.end[k] if d[k] > 0.0 else m.position[k])
				t = minf(t, (edge - c[k]) / d[k])
		var at := c + d * t
		var tip := at + d * 34.0
		var side := d.orthogonal() * 16.0
		draw_colored_polygon(PackedVector2Array([tip, at + side, at - side]), STYLE.grace)
		draw_polyline(PackedVector2Array([tip, at + side, at - side, tip]), STYLE.ink, 2.0)
		draw_circle(at - d * 8.0, 26.0, STYLE.ink)
		draw_circle(at - d * 8.0, 23.0, STYLE.stone_dark)
		draw_arc(at - d * 8.0, 23.0, -PI / 2.0, -PI / 2.0 + TAU * strength / 100.0, 32, STYLE.grace if strength > 35 else STYLE.health, 4.0)
		_gate_glyph(at - d * 8.0 + Vector2(0, -2), 14.0, STYLE.bone)


func _initialize() -> void:
	var user := OS.get_cmdline_user_args()
	shot = user[0] if user.size() > 0 else shot
	for a in user.slice(1):
		var kv := a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var size := Vector2i(1280, 720)
	if args.has("size"):
		var wh: PackedStringArray = args.size.split("x")
		size = Vector2i(int(wh[0]), int(wh[1]))
	DisplayServer.window_set_size(size)
	root.size = size
	var config: SimConfig = CONFIG.duplicate()
	config.arena_half_width = 1400
	config.arena_half_height = 1400
	sim = CombatSim.new(config, 11)
	view = ArenaView.new()
	view.play_sounds = false
	view.show_hitboxes = false
	view.plain_hud = true
	view.show_opponent = false
	view.scroll_vertical = true
	view.top_margin = 420.0
	view.zoom = ArenaView.CLOSE_ZOOM
	painter = Painter.new(STYLE, view)
	painter.mood = StringName(args.get("mood", "dusk"))
	view.live_floor = painter.draw_floor
	view.bounds = Rect2i(-Painter.FIELD_HALF_X, Painter.FIELD_TOP, Painter.FIELD_HALF_X * 2, Painter.FIELD_BOTTOM - Painter.FIELD_TOP)
	view.ring_color_of = _ring_color
	view.tint_of = _tint
	view.over_fighter = _over_fighter
	view.under_fighter = _under_fighter
	mark = args.get("mark", "a")
	match shot:
		"field":
			_field()
		"allies":
			_allies()
		"gate":
			_gate()
		"marshal":
			_marshal()
	if shot != "marshal":
		view.props = painter.field_props()
	view.sim = sim
	view.hud_fighter = 0
	root.add_child(view)
	view.light_scene(painter.ambient())
	overlay = Overlay.new()
	overlay.shots = self
	view.add_overlay(overlay)
	view.center_on(focus)
	physics_frame.connect(_tick)


# --- Who stands where ---

func _player(at: Vector2i) -> int:
	var stats: FighterStats = load("res://data/presets/barbarian_war_hammer.tres").duplicate()
	stats.ai = load("res://data/ai/soldier_elite.tres")
	stats.team = 0
	var i := sim.add_fighter(stats, at, 2)
	allies.append(i)
	return i


## A Kingdom soldier: the game's unit type, on the players' team, in the Kingdom's crimson.
func _ally(unit: String, at: Vector2i, k: int, archer := false) -> int:
	var stats: FighterStats = DungeonRunner.BASE.with_race(HUMAN, load("res://data/units/%s.tres" % unit)).equipped_as_soldier()
	match unit:
		"grunt":
			stats.weapon = load("res://data/weapons/hunting_bow/hunting_bow.tres") if archer else load("res://data/weapons/spear/spear.tres")
			stats.off_hand = null
		"champion":
			stats.weapon = load("res://data/weapons/war_hammer/war_hammer.tres")
			stats.off_hand = load("res://data/weapons/round_shield/round_shield.tres")
		"elite":
			stats.weapon = load("res://data/weapons/greatmaul/greatmaul.tres")
			stats.off_hand = null
	stats.level = LEVEL
	stats.team = 0
	stats.refill_on_ko = false
	if args.get("kit", "kingdom") == "kingdom":
		# The Kingdom's own soldier set (tools/lowpoly/race_soldier_armor.py "kingdom", sample art only):
		# made here at run time so no game data changes.
		for slot in ["helm", "gloves", "chest", "pants"]:
			var piece := ArmorData.new()
			piece.id = StringName("kingdom_%s_%s" % [unit, slot])
			piece.slot = ["helm", "gloves", "chest", "pants"].find(slot)
			piece.soldier_gear = true
			stats.set(slot, piece)
	var look := Appearance.new()
	look.sex = k % 3 == 2
	look.face = k % 10
	look.hair = (k * 3) % 10
	look.hair_color = 1 + (k * 7) % 9
	look.skin = 1 + (k * 5) % 8
	look.facial_hair = 0 if look.sex else (k * 3) % 10
	look.armor_dye = int(args.get("dye", "1"))
	look.clothes_color = 5
	stats.appearance = look
	var i := sim.add_fighter(stats, at, 2)
	allies.append(i)
	return i


func _orc(unit: String, at: Vector2i, k: int, archer := false) -> int:
	var stats := DungeonRunner.soldier_stats(ORC, StringName(unit), LEVEL, k, false, archer)
	return sim.add_fighter(stats, at, 6)


func _squad(origin: Vector2i, allied: bool, k0: int, rows := 2) -> void:
	# A battalion's worth in two loose ranks: grunts in front, archers, a champion, an elite.
	var kinds := ["grunt", "grunt", "grunt", "champion", "grunt", "grunt", "archer", "elite", "archer", "grunt", "grunt", "champion"]
	var dir := 1 if allied else -1
	for k in kinds.size():
		var row := k / 6
		var col := k % 6
		var p := origin + Vector2i(-150 + col * 60 + (row * 30), -dir * row * 70 + (k * 37 % 23) - 11)
		var unit: String = kinds[k]
		var archer := unit == "archer"
		if archer:
			unit = "grunt"
			p.y -= dir * 70
		if allied:
			_ally(unit, p, k0 + k, archer)
		else:
			_orc(unit, p, k0 + k, archer)


func _field() -> void:
	var where: String = args.get("view", "overview")
	_player(Vector2i(0, -340))
	_squad(Vector2i(0, -260), true, 0)
	_squad(Vector2i(-850, -100), true, 20)
	_squad(Vector2i(850, -100), true, 40)
	_squad(Vector2i(0, 20), false, 0)
	_squad(Vector2i(-860, 210), false, 20)
	_squad(Vector2i(860, 210), false, 40)
	_squad(Vector2i(0, 700), false, 60)
	painter.gate_beacon = args.get("beacon", "0") == "1"
	match where:
		"overview":
			view.zoom = float(args.get("zoom", "0.3"))
			view.show_hud = false
			view.bounds = Rect2i(-2400, Painter.FIELD_TOP, 4800, Painter.FIELD_BOTTOM - Painter.FIELD_TOP)
			focus = Vector2i(0, int(args.get("y", "-130"))) * CombatSim.UNITS_PER_PX
		"gate":
			_gate_scrum()
			focus = Vector2i(0, int(args.get("y", "-960"))) * CombatSim.UNITS_PER_PX
		"camp":
			focus = Vector2i(-200, 1000) * CombatSim.UNITS_PER_PX
		_:
			focus = Vector2i(0, -150) * CombatSim.UNITS_PER_PX
	shoot_at = int(args.get("ticks", "50"))


func _allies() -> void:
	_player(Vector2i(0, -70))
	for k in 6:
		var units := ["grunt", "grunt", "champion", "grunt", "elite", "grunt"]
		_ally(units[k], Vector2i(-260 + k * 104, -120 + (k % 2) * 40), k)
	_ally("grunt", Vector2i(-120, -230), 7, true)
	_ally("grunt", Vector2i(140, -230), 8, true)
	for k in 7:
		var units := ["grunt", "champion", "grunt", "grunt", "elite", "grunt", "grunt"]
		_orc(units[k], Vector2i(-290 + k * 96, 110 + (k % 2) * 50), k)
	_orc("grunt", Vector2i(-160, 260), 1, true)
	_orc("grunt", Vector2i(200, 250), 2, true)
	focus = Vector2i(0, 10) * CombatSim.UNITS_PER_PX
	shoot_at = int(args.get("ticks", "70"))


func _gate() -> void:
	var bar: String = args.get("bar", "a")
	painter.gate_strength = int(args.get("strength", "60"))
	painter.gate_plaque = bar == "b"
	painter.gate_beacon = bar == "c"
	if bar == "c":
		# Mid-field, the gate out of sight above: the beacon and the edge pointer find it.
		_player(Vector2i(-40, -120))
		_squad(Vector2i(0, -60), true, 0)
		_squad(Vector2i(0, 160), false, 0)
		focus = Vector2i(0, -40) * CombatSim.UNITS_PER_PX
	else:
		_player(Vector2i(-60, -930))
		_gate_scrum()
		focus = Vector2i(0, int(args.get("y", "-960"))) * CombatSim.UNITS_PER_PX
	shoot_at = int(args.get("ticks", "60"))


## Defenders on the forecourt, orcs pushing up the centre lane at them.
func _gate_scrum() -> void:
	# Let the camera rise far enough to show the whole gatehouse.
	view.bounds = Rect2i(view.bounds.position.x, -1900, view.bounds.size.x, Painter.FIELD_BOTTOM + 1900)
	for k in 5:
		_ally(["grunt", "champion", "grunt", "grunt", "elite"][k], Vector2i(-220 + k * 100, -960 + (k % 2) * 30), 70 + k)
	_ally("grunt", Vector2i(-260, -1060), 76, true)
	_ally("grunt", Vector2i(240, -1060), 77, true)
	for k in 7:
		_orc(["grunt", "grunt", "champion", "grunt", "grunt", "grunt", "elite"][k], Vector2i(-300 + k * 95, -800 + (k % 3) * 40), 70 + k)


func _marshal() -> void:
	view.zoom = float(args.get("zoom", "2.2"))
	view.show_hud = false
	view.live_floor = painter.draw_marshal_stage
	view.props = painter.marshal_props(StringName(args.get("look", "both")))
	view.bounds = Rect2i(-400, -300, 800, 600)
	focus = Vector2i(0, int(args.get("y", "-60"))) * CombatSim.UNITS_PER_PX
	# The view wants a fighter; one stands far off stage.
	var stats: FighterStats = DungeonRunner.BASE.duplicate()
	sim.add_fighter(stats, Vector2i(5000, 5000), 2)
	shoot_at = 30


# --- The ally marks (view only) ---

func _is_ally(i: int, f: FighterState) -> bool:
	return f.stats.team == 0


func _ring_color(i: int, f: FighterState) -> Color:
	return STYLE.team_colors[0] if _is_ally(i, f) else STYLE.team_colors[1]


func _tint(i: int, f: FighterState, tint: Color) -> Color:
	if mark == "c" and _is_ally(i, f) and i != 0:
		return tint * Color(1.0, 0.93, 0.72).lerp(Color.WHITE, 0.15)
	return tint


func _under_fighter(canvas: CanvasItem, i: int, f: FighterState, feet: Vector2) -> void:
	if mark == "c" and _is_ally(i, f) and f.status != FighterState.Status.KO:
		canvas.draw_set_transform(feet, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
		canvas.draw_circle(Vector2.ZERO, 34.0, Color(STYLE.grace, 0.16))
		canvas.draw_set_transform(Vector2.ZERO)


func _over_fighter(canvas: CanvasItem, i: int, f: FighterState, feet: Vector2) -> void:
	if mark != "b" or not _is_ally(i, f) or i == 0 or f.status == FighterState.Status.KO:
		return
	# A small Kingdom pennant on a pole at the back: crimson with the gold diamond, a gold finial.
	var facing := Vector2(Facing.VECTORS[f.facing]) / Facing.SCALE
	var back := -signf(facing.x) if absf(facing.x) > 0.1 else 1.0
	var h := 112.0 * f.stats.size_percent() / 100.0
	var base := feet + Vector2(back * 14.0, -h * 0.45)
	var top := feet + Vector2(back * 16.0, -h - 26.0)
	canvas.draw_line(base, top, STYLE.ink, 4.0)
	canvas.draw_line(base, top, STYLE.wood_light, 2.0)
	var cloth := PackedVector2Array([top + Vector2(0, 2), top + Vector2(back * 22.0, 4), top + Vector2(back * 18.0, 13),
		top + Vector2(back * 22.0, 22), top + Vector2(0, 22)])
	canvas.draw_colored_polygon(cloth, STYLE.banner.lightened(0.08))
	canvas.draw_polyline(cloth + PackedVector2Array([cloth[0]]), STYLE.ink, 1.5)
	var d := top + Vector2(back * 9.0, 12)
	canvas.draw_colored_polygon(PackedVector2Array([d + Vector2(0, -5), d + Vector2(4, 0), d + Vector2(0, 5), d + Vector2(-4, 0)]), STYLE.grace)
	canvas.draw_circle(top, 3.0, STYLE.grace)


# --- Run and shoot ---

func _tick() -> void:
	frames += 1
	sim.step([])
	view.on_step(sim.events)
	view.center_on(focus)
	if frames == shoot_at:
		RenderingServer.force_draw(false)
		var img := root.get_texture().get_image()
		img.save_png(args.get("out", "user://battle.png"))
		print("saved ", args.get("out", ""))
		quit()
