extends SceneTree
## Renders screenshots of the art for reviews and PRs. Needs a display (run it
## under xvfb-run on a headless machine):
##   xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/art_shots.gd -- <mode> out=<file.png> ...
##
## Modes:
##   sheet: every preset (and the Brigand) idle in the 5 drawn facings.
##     Options: only=barbarian prace=goblin (the fighter's race) punit=grunt.
##     Options: set=2 (each preset's second weapon set), family=#rrggbb (the family sash in that color).
##   moves: one fighter's moves as a strip of frames, a row per move.
##     preset=<name> set=1|2 moves=light,medium,heavy,special_x,... facing=0..7 special=<id> super=<id>
##     weapon=<id> (that weapon alone in the main hand, set 1)
##     frames=<n> per row, spread from the press to the end of the move.
##     tier=1..4 puts all the gear in that tier. moves also takes skill:<id> (a Special or Super entered directly) and hit1, hit2, hit3: the Combo's three hits, entered directly (a chain
##     needs a connecting hit), and defense, dodge (block or parry, dash); act:<action id> enters any
##     weapon move directly (a Weapon Master move set's ender or Unique; pair it with weapon=<family weapon>).
##     clear=1: a see-through back, no checker and no labels (the Weapon Master's move poses,
##     tools/gen_move_poses.py); zoom=<x> sets the scale (default 1.6), cellw=<px> the cell's width.
##     opponent=dummy|brigand puts a target gap=<units> (60) each side of the middle (the hit freeze plays); who=1 draws that target
##     instead (how it takes the blow, sized by the hit's rung).
##   poses: the non-attack poses (a column each: idle, walk, parry, dodge, block hit, hit, KO) of
##     each weapon (a row each): weapons=<id>,<id>,... (default: one per preset), or only=<preset>,...;
##     facing=0..7, set=2 for the second weapon set.
##   holds: a row per weapon, a column per facing (all 8), idle; weapons=<id>,... preset=<name>
##     tick=<n> plays a move instead (move=light, at action tick `at`): how every weapon sits in the hands.
##   arena: the arena as the game draws it, `preset` against the dummy,
##     `press` pressed and `ticks` ticks played after it (opponent=brigand
##     for the AI, gap=<px> between them; race=goblin unit=grunt|champion|elite
##     make the opponent a soldier of that race, in its gear; variant=<n> for
##     the nth weapon of its unit type).
##   bossmove: a boss in the arena doing one of its moves: race=orc unit=orc_warchief move=<res path of the
##     action> phase=<n> (its boss phase) health=<percent> ticks=<n> gap=<px>; corpse=1 adds a dead grunt of its side; molt=<cracks>
##     molthits=<n> set Skarn's molt; then=<action> thenat=<tick> queues a second move.
##     size=WxH sets the window, zoom=<x> the camera's zoom; playerpress=<light|medium|heavy|...> playerat=<tick> has the player press
##     that button at that tick (the number of hits it lands is printed: BOSSMOVE_HITS n); tier=1..4 the player's gear tier.
##   drops: a mini-boss dummy dies (10 coins and 2 potions), `ticks` ticks (default 60)
##     later; `preset` is the player.
##   tiers: a preset in each of its gear tiers 1 to 4 (a row each; only=<preset>,
##     default barbarian): the 5 facings with weapon set 1, then set 2.
##   levels: a preset (only=<preset>, tier=1..4, default 4) with all its gear
##     at upgrade levels +0, +3, +5, +7, +9, +10, +11 and +12 (a row each), in 4
##     facings; tick=<n> picks the shine's and glow's moment.
##   hair: every hair style of one sex (rows) in the 5 facings; sex=0|1, only=<preset>
##     for that preset's gear (default: bare), hairs=0,1,.. to pick styles, face=<n>, helm=none
##     to take the preset's helm off.
##   forms: each archetype's preset in its transformation (its form buff on, the form's crown, 2026-11-12) in
##     the 5 drawn facings, a row per form; off=1 draws them without the buff (the before), only=<form id>,...
##   lineup: the player, then a Grunt, Champion and Elite of each race, standing
##     in a row in their soldier gear (to compare sizes). races=human,goblin,skeleton
##     picks the races; bare=1 leaves the soldier gear off; facing=0..7.
##   bosses: the bosses of ids=<unit id>,... in a row in their gear and bodies (or race:unit, e.g. orc:elite, for a
##     soldier of that race and rank in its soldier armor; step=<px>, facing=0..7;
##     press=hit3 ticks=<n> for a pose of a move, walk=<ticks> for a walk frame).
##   uniques: the boss uniques (data/loot/uniques.tres), a row each: the item icon, then the archetype's preset
##     wearing or holding the piece in the S, E and N facings. family=goblin,skeleton (the boss unit id's race,
##     default all), ids=<unique id>,... picks some; bare=1 takes the preset's other armor off.
##   fighters: the named race Fighters in a row, level=<n> (default 30), facing=0..7,
##     races=goblin,skeleton,... (default all).

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const BRIGAND: FighterStats = preload("res://data/fighters/brigand.tres")
const RIG: SpriteRig = preload("res://art/human/rig.tres")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const ArenaView := preload("res://scripts/game/arena_view.gd")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const PRESETS := ["barbarian", "wizard", "ranger", "cleric", "gladiator", "crusader", "druid",
	"assassin", "scholar", "monk"]
## The 5 drawn facings: S, SE, E, NE, N.
const SHEET_FACINGS := [2, 1, 0, 7, 6]
const Y_SCALE := 0.8

var args := {}
## Everything is drawn in here, at the shot's own size.
var _vp := SubViewport.new()
var _cells: Array[Dictionary] = []
var _cell_size := Vector2(150, 170)
## Room under the feet in a cell; the moves strips leave more, so a hammer's head isn't cut off.
var _feet_margin := 22.0
var _zoom := 1.6
## Shared by every cell (each cell's fighter keeps its own animation state).
var _painter := CharacterPainter.new(RIG)
## Ticks played before the press, so swinging chains settle.
const WARMUP := 40


func _initialize() -> void:
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.disable_3d = true
	root.add_child(_vp)
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var mode: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "sheet"
	match mode:
		"sheet":
			_sheet()
		"forms":
			_forms()
		"moves":
			_moves()
		"poses":
			_poses()
		"holds":
			_holds()
		"arena":
			_arena()
		"lineup":
			_lineup()
		"fighters":
			_fighters()
		"bosses":
			_bosses()
		"drops":
			_drops()
		"bossmove":
			_bossmove()
		"tiers":
			_tiers()
		"levels":
			_levels()
		"hair":
			_hair()
		"uniques":
			_uniques()
	_capture.call_deferred()


func _player(preset: String) -> FighterStats:
	var p: FighterStats = load(_preset_path(preset))
	var s: FighterStats = PLAYER.duplicate()
	for key in ["weapon", "off_hand", "helm", "gloves", "chest", "pants",
			"specials", "supers", "strength",
			"intelligence", "dexterity", "spirit", "speed", "carry_weight", "vitality", "level"]:
		s.set(key, p.get(key))
	# weapon=<id>: that weapon alone in the main hand (data/weapons/<id>/<id>.tres).
	var weapon: String = args.get("weapon", "")
	if weapon != "":
		s.weapon = load("res://data/weapons/%s/%s.tres" % [weapon, weapon])
		s.off_hand = null
	# offweapon=<id>: that one-handed weapon in the off hand (dual wield).
	var offweapon: String = args.get("offweapon", "")
	if offweapon != "":
		s.off_hand = load("res://data/weapons/%s/%s.tres" % [offweapon, offweapon])
	# special=<id>: puts that Special in the first slot (data/specials/<id>.tres).
	var special: String = args.get("special", "")
	if special != "":
		var list: Array[ActionData] = s.specials.duplicate()
		list[0] = load("res://data/specials/%s.tres" % special)
		s.specials = list
	# super=<id>: puts that Super in the Super slot (data/supers/<id>.tres).
	var super_id: String = args.get("super", "")
	if super_id != "":
		var supers: Array[ActionData] = [load("res://data/supers/%s.tres" % super_id)]
		s.supers = supers
	s.infinite_mana = true
	s.infinite_stamina = true
	s.infinite_super = true
	# prace=goblin punit=grunt: the fighter is of that race and unit.
	if args.has("prace") or args.has("punit"):
		s = s.with_race(_race(args.get("prace", "human")), _unit(args.get("punit", "")))
		# pgear=<n>: wearing the unit's soldier gear, the race's nth weapon of the unit type.
		if args.has("pgear"):
			s = s.equipped_as_soldier(int(args.pgear))
	return s


func _new_sim(stats: FighterStats, facing: int, gap := 60, opponent := "") -> CombatSim:
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(stats, Vector2i(-gap, 0), facing)
	if opponent != "":
		var o: FighterStats = (BRIGAND if opponent == "brigand" else DUMMY).with_race(
			_race(args.get("race", "human")), _unit(args.get("unit", ""))).equipped_as_soldier(
			int(args.get("variant", "0")))
		if opponent != "brigand":
			o.ai_attack_interval = 0
		sim.add_fighter(o, Vector2i(gap, 0), 4)
	for f in sim.fighters:
		f.super_milli = sim.super_max_milli(f)
	return sim


func _race(id: String) -> RaceData:
	return load("res://data/races/%s.tres" % id)


func _unit(id: String) -> UnitData:
	return load("res://data/units/%s.tres" % id) if id != "" else null


func _press(sim: CombatSim, button: String, ticks: int) -> void:
	var feet := Vector2(_cell_size.x * 0.5, _cell_size.y - _feet_margin)
	for t in WARMUP:
		var idle: Array[SimInput] = [SimInput.new()]
		sim.step(idle)
		_simulate_all(sim, feet)
	if button.begins_with("hit"):
		# hit1, hit2, hit3: the Combo's hits (a chain needs a hit to connect, so enter them directly).
		var w := sim.weapon_of(sim.fighters[0])
		var chain: Array[ActionData] = [w.light_attack, w.medium_attack, w.heavy_attack]
		sim._enter_action(sim.fighters[0], chain[clampi(int(button.substr(3)), 1, 3) - 1])
		button = ""
	elif button.begins_with("act:"):
		# act:<action id>: any weapon move (a Weapon Master move set's ender or Unique), entered directly.
		sim._enter_action(sim.fighters[0], _weapon_action(button.substr(4)))
		button = ""
	elif button.begins_with("skill:"):
		# skill:<id>: a Special or Super (data/specials or data/supers), entered directly, to see its body motion.
		var id := button.substr(6)
		var path := "res://data/specials/%s.tres" % id
		if not ResourceLoader.exists(path):
			path = "res://data/supers/%s.tres" % id
		sim._enter_action(sim.fighters[0], load(path))
		button = ""
	for t in ticks + 1:
		var input := SimInput.new()
		if t == 0 and button != "":
			input.set(_button_field(button), true)
		var inputs: Array[SimInput] = [input]
		sim.step(inputs)
		_simulate_all(sim, feet)


## Eases every fighter's pose one tick (the one drawn is `who`), telling the painter the rung of each
## hit as the arena view does (CharacterPainter.note_hit).
func _simulate_all(sim: CombatSim, feet: Vector2) -> void:
	for e in sim.events:
		if e.get("type", "") == "hit" and e.has("target") and _painter.has_method("note_hit"):
			_painter.note_hit(sim.fighters[e.target], ImpactWeight.rung_of_event(sim, e))
	for f in sim.fighters:
		_painter.simulate(f, feet, Y_SCALE, 0, sim.tick)



## The weapon move (data/weapons/<weapon>/<id>.tres) with this action id.
func _weapon_action(id: String) -> ActionData:
	for d in DirAccess.open("res://data/weapons").get_directories():
		var path := "res://data/weapons/%s/%s.tres" % [d, id]
		if ResourceLoader.exists(path):
			return load(path)
	push_error("no weapon move " + id)
	return null

## Idles, then walks the fighter toward `facing` for `ticks` ticks (a walk frame of a contact sheet).
func _walk(sim: CombatSim, facing: int, ticks: int) -> void:
	var feet := Vector2(_cell_size.x * 0.5, _cell_size.y - _feet_margin)
	for t in WARMUP + ticks:
		var input := SimInput.new()
		if t >= WARMUP:
			input.move_dir = facing
		var inputs: Array[SimInput] = [input]
		sim.step(inputs)
		_painter.simulate(sim.fighters[0], feet, Y_SCALE, 0, sim.tick)


func _sheet() -> void:
	_cell_size = Vector2(120, 150)
	var names: Array = PRESETS.duplicate()
	names.append("brigand")
	if args.has("only"):
		names = args.only.split(",")
	for row in names.size():
		for col in SHEET_FACINGS.size():
			var stats: FighterStats = BRIGAND.duplicate() if names[row] == "brigand" else _player(names[row])
			if args.has("bare"):
				for slot in ["helm", "gloves", "chest", "pants"]:
					stats.set(slot, null)
			if args.has("family"):
				# family=#rrggbb: the family sash in that color (docs/design/art-style.md, Family color).
				var look := Appearance.new()
				look.family = Color(args.family)
				stats.appearance = look
			var sim := _new_sim(stats, SHEET_FACINGS[col])
			_press(sim, "", -1)
			_cells.append({"sim": sim, "col": col, "row": row, "label": names[row] if col == 0 else ""})
	_show(SHEET_FACINGS.size(), names.size())


const FORM_ARCHETYPES := {"jotun_wrath": "barbarian", "archon": "wizard", "wild_hunt": "ranger",
	"avatar_of_light": "cleric", "umbral_ascension": "assassin", "sun_champion": "crusader", "primal_ascension": "druid",
	"champion_of_the_sands": "gladiator", "thousand_palms": "monk", "living_grimoire": "scholar"}


func _forms() -> void:
	_cell_size = Vector2(120, 150)
	var forms: Array = FORM_ARCHETYPES.keys()
	if args.has("only"):
		forms = args.only.split(",")
	for row in forms.size():
		for col in SHEET_FACINGS.size():
			var sim := _new_sim(_player(FORM_ARCHETYPES[forms[row]]), SHEET_FACINGS[col])
			_press(sim, "", -1)
			if not args.has("off"):
				sim.fighters[0].buff = load("res://data/supers/forms/%s_buff.tres" % forms[row])
				sim.fighters[0].buff_ticks = 600
			_cells.append({"sim": sim, "col": col, "row": row, "label": forms[row] if col == 0 else ""})
	_show(SHEET_FACINGS.size(), forms.size())


func _hair() -> void:
	_cell_size = Vector2(120, 150)
	_zoom = float(args.get("zoom", "1.6"))
	var sex := int(args.get("sex", "0"))
	var styles: Array = args.get("hairs", "0,1,2,3,4,5,6,7,8,9").split(",")
	for row in styles.size():
		for col in SHEET_FACINGS.size():
			var stats: FighterStats = _player(args.only) if args.has("only") else PLAYER.duplicate()
			if not args.has("only"):
				for slot in ["helm", "gloves", "chest", "pants"]:
					stats.set(slot, null)
			if args.get("helm", "") == "none":
				stats.helm = null
			var look := Appearance.new()
			# "<sex>:<hair>" picks the sex of a row.
			var pick: PackedStringArray = str(styles[row]).split(":")
			look.sex = int(pick[0]) if pick.size() > 1 else sex
			look.face = int(args.get("face", "0"))
			look.hair = int(pick[-1])
			stats.appearance = look
			var sim := _new_sim(stats, SHEET_FACINGS[col])
			_press(sim, "", -1)
			_cells.append({"sim": sim, "col": col, "row": row, "label": "hair %s" % styles[row] if col == 0 else ""})
	_show(SHEET_FACINGS.size(), styles.size())


func _tiers() -> void:
	_cell_size = Vector2(120, 150)
	var preset: String = args.get("only", "barbarian")
	for row in 4:
		for col in SHEET_FACINGS.size() + 1:
			var stats := _in_tier(_player(preset), row + 1)
			var sim := _new_sim(stats, SHEET_FACINGS[col] if col < SHEET_FACINGS.size() else 1)
			_press(sim, "", -1)
			_cells.append({"sim": sim, "col": col, "row": row, "label": "Tier %d" % (row + 1) if col == 0 else ""})
	_show(SHEET_FACINGS.size() + 1, 4)


func _levels() -> void:
	_cell_size = Vector2(120, 150)
	var preset: String = args.get("only", "barbarian")
	var levels := [0, 3, 5, 7, 9, 10, 11, 12]
	var facings := [2, 1, 0, 7]
	for row in levels.size():
		for col in facings.size():
			var stats := _in_tier(_player(preset), int(args.get("tier", "4")))
			for key in ["weapon", "off_hand", "helm", "gloves", "chest", "pants"]:
				var piece: Resource = stats.get(key)
				if piece:
					stats.set(key, GearInstance.make(piece, 0, [], levels[row]))
			var sim := _new_sim(stats, facings[col])
			_press(sim, "", -1)
			_cells.append({"sim": sim, "col": col, "row": row, "label": "+%d" % levels[row] if col == 0 else "",
				"tick": int(args.get("tick", "22"))})
	_show(facings.size(), levels.size())


## `s` with each weapon and armor piece swapped for the catalog's of tier
## `tier` in its line: a weapon with the same moves, a piece of the same armor
## type and slot.
func _in_tier(s: FighterStats, tier: int) -> FighterStats:
	for key in ["weapon", "off_hand"]:
		var w: WeaponData = s.get(key)
		for other in CATALOG.weapons:
			if w and other.tier == tier and other.light_attack == w.light_attack:
				s.set(key, other)
	for key in ["helm", "gloves", "chest", "pants"]:
		var piece: ArmorData = s.get(key)
		for other in CATALOG.armor:
			if piece and other.tier == tier and other.armor_type == piece.armor_type and other.slot == piece.slot:
				s.set(key, other)
	return s


func _player_tier(preset: String) -> FighterStats:
	var s := _player(preset)
	return _in_tier(s, int(args.tier)) if args.has("tier") else s


func _moves() -> void:
	_cell_size = Vector2(float(args.get("cellw", "170")), 215)
	_feet_margin = 48.0
	_zoom = float(args.get("zoom", str(_zoom)))
	var preset: String = args.get("preset", "barbarian")
	var moves: Array = args.get("moves", "light,medium,heavy").split(",")
	var frames := int(args.get("frames", "6"))
	if args.has("ticks"):
		frames = args.ticks.split(",").size()
	var facing := int(args.get("facing", "1"))
	for row in moves.size():
		var probe := _new_sim(_player_tier(preset), facing, int(args.get("gap", "60")), args.get("opponent", ""))
		_press(probe, moves[row], 0)
		var a := probe.fighters[0].action
		var length := (a.startup + a.active + a.recovery) if a else 20
		for col in frames:
			var at := int(round(float(col) * (length - 1) / maxf(frames - 1, 1)))
			if args.has("ticks"):
				at = int(args.ticks.split(",")[col])
			var sim := _new_sim(_player_tier(preset), facing, int(args.get("gap", "60")), args.get("opponent", ""))
			_press(sim, moves[row], at)
			_cells.append({"sim": sim, "col": col, "row": row,
				"label": "%s %d" % [moves[row], at] if a else moves[row]})
	_show(frames, moves.size())


## Non-attack poses, a row per weapon (or preset) and a column per state. Hit, block hit and
## KO are set on the fighter directly: the painter only reads them.
func _poses() -> void:
	_cell_size = Vector2(120, 150)
	var facing := int(args.get("facing", "2"))
	var rows: Array = []
	if args.has("weapons"):
		for w in args.weapons.split(","):
			rows.append({"label": w, "weapon": w})
	else:
		for n in args.get("only", ",".join(PRESETS)).split(","):
			rows.append({"label": n, "preset": n})
	var states := ["idle", "walk", "parry", "dodge", "block hit", "hit", "KO"]
	for row in rows.size():
		for col in states.size():
			var saved := args.duplicate()
			var stats: FighterStats
			if rows[row].has("weapon"):
				args["weapon"] = rows[row].weapon
				stats = _player(args.get("preset", "barbarian"))
			else:
				args.erase("weapon")
				stats = _player(rows[row].preset)
			args = saved
			var sim := _new_sim(stats, facing)
			var f := sim.fighters[0]
			var walk := 0
			match states[col]:
				"parry":
					_press(sim, "defense", 3)
				"dodge":
					_press(sim, "dodge", 4)
				_:
					_press(sim, "", -1)
			match states[col]:
				"walk":
					walk = 7
				"block hit":
					f.status = FighterState.Status.BLOCKSTUN
				"hit":
					f.status = FighterState.Status.HITSTUN
				"KO":
					f.status = FighterState.Status.KO
			for t in 8:
				_painter.simulate(f, Vector2(_cell_size.x * 0.5, _cell_size.y - _feet_margin), Y_SCALE, walk, sim.tick + t + 1)
			_cells.append({"sim": sim, "col": col, "row": row, "walk": walk, "tick": sim.tick + 8,
				"label": ("%s" % rows[row].label if col == 0 else states[col])})
	_show(states.size(), rows.size())


## A row per weapon, a column per facing (all 8), idle or `move` at tick `at`.
func _holds() -> void:
	_cell_size = Vector2(120, 150)
	var rows: Array = args.get("weapons", "").split(",")
	for row in rows.size():
		for facing in 8:
			var saved := args.duplicate()
			args["weapon"] = rows[row]
			var stats := _player(args.get("preset", "barbarian"))
			args = saved
			var sim := _new_sim(stats, facing)
			if args.has("move"):
				_press(sim, args.move, int(args.get("at", "6")))
			else:
				_press(sim, "", -1)
			var f := sim.fighters[0]
			for t in 8:
				_painter.simulate(f, Vector2(_cell_size.x * 0.5, _cell_size.y - _feet_margin), Y_SCALE, 0, sim.tick + t + 1)
			_cells.append({"sim": sim, "col": facing, "row": row, "tick": sim.tick + 8,
				"label": rows[row] if facing == 0 else str(facing)})
	_show(8, rows.size())


func _show(cols: int, rows: int) -> void:
	var size := Vector2i(Vector2(cols, rows) * _cell_size * _zoom)
	_vp.size = size
	var back := Node2D.new()
	if args.get("clear", "0") == "1":
		_vp.transparent_bg = true
	else:
		back.draw.connect(func(): back.draw_rect(Rect2(Vector2.ZERO, Vector2(size)), STYLE.stone))
	_vp.add_child(back)
	var painter := _painter
	for c in _cells:
		var node := Node2D.new()
		node.position = Vector2(c.col, c.row) * _cell_size * _zoom
		node.scale = Vector2(_zoom, _zoom)
		node.draw.connect(_draw_cell.bind(node, c, painter))
		_vp.add_child(node)


func _draw_cell(node: Node2D, c: Dictionary, painter: CharacterPainter) -> void:
	var clear: bool = args.get("clear", "0") == "1"
	if (c.col + c.row) % 2 == 0 and not clear:
		node.draw_rect(Rect2(Vector2.ZERO, _cell_size), STYLE.stone_light)
	if c.has("icon"):
		if c.icon:
			var side := minf(_cell_size.x, _cell_size.y) - 24.0
			node.draw_texture_rect(c.icon, Rect2((_cell_size.x - side) * 0.5, 18, side, side), false)
		else:
			node.draw_string(ThemeDB.fallback_font, Vector2(20, 70), "NO ICON", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.RED)
		node.draw_string(ThemeDB.fallback_font, Vector2(4, 12), c.label, HORIZONTAL_ALIGNMENT_LEFT, _cell_size.x - 8, 9, STYLE.bone)
		return
	var sim: CombatSim = c.sim
	var feet := Vector2(_cell_size.x * 0.5, _cell_size.y - _feet_margin)
	var f: FighterState = sim.fighters[mini(int(args.get("who", "0")), sim.fighters.size() - 1)]
	node.draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
	node.draw_circle(Vector2.ZERO, f.stats.body_radius * RIG.shadow_scale, Color(STYLE.ink, 0.5))
	node.draw_set_transform(Vector2.ZERO)
	painter.draw(node, f, feet, Y_SCALE, c.get("walk", 0), c.get("tick", sim.tick), Color.WHITE)
	node.draw_set_transform(Vector2.ZERO)
	if args.get("hitboxes", "0") == "1":
		_draw_hitbox(node, sim, f, feet)
	if c.label != "" and not clear:
		node.draw_string(ThemeDB.fallback_font, Vector2(4, 12), c.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, STYLE.bone)


## The sim's melee hitbox of the fighter's action over the strip (box and cone; filled in
## the active frames, an outline otherwise), in the same projection the painter uses.
func _draw_hitbox(node: Node2D, sim: CombatSim, f: FighterState, feet: Vector2) -> void:
	if f.status != FighterState.Status.ACTION or not f.action.has_melee_hitbox() or f.action.area_radius > 0:
		return
	var to_px := func(p: Vector2i) -> Vector2:
		return feet + Vector2(p - f.pos).x / CombatSim.UNITS_PER_PX * Vector2.RIGHT \
			+ Vector2(0.0, float((p - f.pos).y) / CombatSim.UNITS_PER_PX * Y_SCALE)
	var pts := PackedVector2Array()
	for corner in sim.hitbox_corners(f):
		pts.append(to_px.call(corner))
	var active := f.phase() == FighterState.Phase.ACTIVE
	if active:
		node.draw_colored_polygon(pts, STYLE.hitbox_active)
	pts.append(pts[0])
	node.draw_polyline(pts, STYLE.hitbox_active if active else STYLE.hitbox_startup, 1.5)
	var cone := sim.cone_percent_of(f.action)
	if cone > 0:
		var length := (f.stats.radius() + f.stats.scaled(f.action.reach)) * CombatSim.UNITS_PER_PX
		var dir := Facing.VECTORS[f.facing]
		var tip := Vector2(dir) * length / Facing.SCALE
		var side := Vector2(-dir.y, dir.x).normalized()
		var spread := side * tip.length() * cone / 100.0
		for sgn in [-1.0, 1.0]:
			var end: Vector2 = tip + spread * sgn
			node.draw_line(feet, feet + Vector2(end.x, end.y * Y_SCALE) / CombatSim.UNITS_PER_PX,
				STYLE.hitbox_active, 1.0)


func _arena() -> void:
	_vp.size = Vector2i(1280, 720)
	var stats := _player(args.get("preset", "barbarian"))
	var sim: CombatSim
	if args.has("rival"):
		# rival=<preset> family=#rrggbb family2=#rrggbb: two players of two families (Versus, Online).
		var look := Appearance.new()
		look.family = Color(args.get("family", "#3f78d0"))
		stats.appearance = look
		var other := _player(args.rival)
		var look2 := Appearance.new()
		look2.family = Color(args.get("family2", "#c23a3f"))
		other.appearance = look2
		sim = CombatSim.new(CONFIG, 1)
		sim.add_fighter(stats, Vector2i(-int(args.get("gap", "90")), 0), 0)
		sim.add_fighter(other, Vector2i(int(args.get("gap", "90")), 0), 4)
	else:
		sim = _new_sim(stats, 0, int(args.get("gap", "60")), args.get("opponent", "dummy"))
	var view := ArenaView.new()
	view.sim = sim
	view.show_hitboxes = args.get("hitboxes", "0") == "1"
	_vp.add_child(view)
	var press: String = args.get("press", "")
	var ticks := int(args.get("ticks", "0"))
	# act=<weapon move id>: that move (a move set's ender or Unique) entered directly, drawn by the arena view
	# with its effects (ticks=<n> steps into it; ticks = startup is the first active frame).
	if args.has("act"):
		sim.step([SimInput.new()] as Array[SimInput])
		sim._enter_action(sim.fighters[0], _weapon_action(args.act))
	for t in ticks + 1:
		var input := SimInput.new()
		if t == 0 and press != "":
			input.set(_button_field(press), true)
		var inputs: Array[SimInput] = [input]
		sim.step(inputs)
		view.on_step(sim.events)


func _drops() -> void:
	_vp.size = Vector2i(1280, 720)
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(_player(args.get("preset", "barbarian")), Vector2i(-200, 0), 0)
	var boss: FighterStats = DUMMY.with_race(_race(args.get("race", "goblin")), _unit(args.get("unit", "elite")))
	boss.ai_attack_interval = 0
	boss.refill_on_ko = false
	boss.drop_coins = 10
	boss.coin_value = 8
	boss.drop_potions = 2
	sim.add_fighter(boss, Vector2i(120, 0), 4)
	var view := ArenaView.new()
	view.sim = sim
	_vp.add_child(view)
	sim.fighters[1].health_milli = 0
	sim._check_ko(sim.fighters[1], 1)
	for t in int(args.get("ticks", "60")):
		sim.step([SimInput.new()] as Array[SimInput])
		view.on_step(sim.events)


func _bossmove() -> void:
	var wh: PackedStringArray = args.get("size", "1280x720").split("x")
	_vp.size = Vector2i(int(wh[0]), int(wh[1]))
	var sim := CombatSim.new(CONFIG, 1)
	var player := _player(args.get("preset", "barbarian"))
	if args.has("tier"):
		player = _in_tier(player, int(args.tier))
	player.max_health = 100000
	sim.add_fighter(player, Vector2i(-int(args.get("gap", "260")), 0), 0)
	var race := _race(args.get("race", "orc"))
	var boss := DungeonRunner.soldier_stats(race, StringName(args.get("unit", "orc_warchief")), int(args.get("level", "15")))
	var b := sim.add_fighter(boss, Vector2i(160, 0), 4)
	var f := sim.fighters[b]
	f.health_milli = f.max_health() * 10 * int(args.get("health", "100"))
	f.boss_phase = int(args.get("phase", "0"))
	f.molt_cracks = int(args.get("molt", "0"))
	f.molt_count = int(args.get("molthits", "0"))
	if args.has("corpse"):
		var grunt := DungeonRunner.soldier_stats(race, &"grunt", 12)
		grunt.team = boss.team
		var g := sim.add_fighter(grunt, Vector2i(20, 110), 4)
		sim.hazard_hit(g, 99999999)
	var view := ArenaView.new()
	view.sim = sim
	if args.has("zoom"):
		view.zoom = float(args.zoom)
	_vp.add_child(view)
	if args.has("move"):
		f.boss_queue.append(load(args["move"]))
	var hits := 0
	for t in int(args.get("ticks", "60")):
		f.ai_cooldown = 100000
		if args.has("then") and t == int(args.get("thenat", "200")):
			f.boss_queue.append(load(args["then"]))
		var inputs: Array[SimInput] = []
		for i in sim.fighters.size():
			inputs.append(SimInput.new())
		if args.has("playerpress") and t == int(args.get("playerat", "10")):
			inputs[0].set(_button_field(args.playerpress), true)
		sim.step(inputs)
		view.on_step(sim.events)
		for e in sim.events:
			if e.get("type", "") == "hit" and e.get("attacker", -1) == 0:
				hits += 1
		# The soldiers a boss calls stand round it (or where the call says).
		for e in sim.events.duplicate():
			if e.type != "summon":
				continue
			for k in e.count:
				var called := DungeonRunner.soldier_stats(race, e.unit, maxi(1, boss.level - 3), k)
				called.team = boss.team
				var at: Vector2i = e.at + Vector2i(k * 48, 0) if e.has("at") else f.pos / CombatSim.UNITS_PER_PX + Vector2i(-120 + 80 * k, 130)
				sim.add_fighter(called, at, 4)
	print("BOSSMOVE_HITS ", hits)


func _lineup() -> void:
	_vp.size = Vector2i(1280, 720)
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(_player(args.get("preset", "barbarian")), Vector2i(-540, 0), 0)
	var x := -440
	var races: Array = args.get("races", "human,goblin,skeleton").split(",")
	# Fit the row in the arena: more races than 3 get closer together.
	var step := mini(90, int(1000.0 / (races.size() * 3.4)))
	for race in races:
		for unit in ["grunt", "champion", "elite"]:
			var o: FighterStats = DUMMY.with_race(_race(race), _unit(unit))
			if not args.has("bare"):
				o = o.equipped_as_soldier()
			o.ai_attack_interval = 0
			sim.add_fighter(o, Vector2i(x, 0), int(args.get("facing", "0")))
			# mini=1: a mini-boss of the same rank stands in front of each Champion and Elite.
			if args.has("mini") and unit != "grunt":
				var m: FighterStats = o.duplicate()
				m.drop_coins = 10
				sim.add_fighter(m, Vector2i(x, 170), int(args.get("facing", "0")))
			x += step
		x += step / 3
	var view := ArenaView.new()
	view.sim = sim
	_vp.add_child(view)
	sim.step([SimInput.new()] as Array[SimInput])
	view.on_step(sim.events)


func _fighters() -> void:
	_vp.size = Vector2i(1280, 720)
	var sim := CombatSim.new(CONFIG, 1)
	var races: Array = args.get("races", "goblin,skeleton,orc,troll,demon,dragonkin").split(",")
	var list: Array[RaceFighterData] = []
	for race in races:
		list.append_array(RaceFighters.of_race(StringName(race)))
	var step := mini(110, int(1000.0 / maxi(list.size(), 1)))
	var x := -(list.size() - 1) * step / 2
	for f in list:
		var o := DungeonRunner.named_fighter_stats(f.id, _race(f.race), int(args.get("level", "30")))
		o.ai_attack_interval = 0
		sim.add_fighter(o, Vector2i(x, 0), int(args.get("facing", "2")))
		x += step
	var view := ArenaView.new()
	view.sim = sim
	_vp.add_child(view)
	sim.step([SimInput.new()] as Array[SimInput])
	view.on_step(sim.events)


## A contact sheet of the bosses named in ids=<unit id>,<unit id>... in their own gear and bodies: cols=<n> a row
## (default 8), cell=<w>,<h> (default 190,250), facing=0..7 (default 2, facing the camera), zoom=<f>, bare=1 (no armor: the bodies alone),
## press=<button> ticks=<n> (a move: hit1..hit3 enter the weapon's chain directly), walk=<ticks> (walking toward `facing`). The race is
## the unit id's first word. An id written race:unit (goblin:elite, orc:grunt) is a soldier of that race and rank in its race's
## soldier armor instead (the gods' echoes: ids=goblin:grunt,goblin:champion,goblin:elite facing=6 shows their backs).
func _bosses() -> void:
	var cell: PackedStringArray = args.get("cell", "190,250").split(",")
	_cell_size = Vector2(float(cell[0]), float(cell[1]))
	_zoom = float(args.get("zoom", "1.0"))
	_feet_margin = 30.0
	var ids: Array = args.get("ids", "").split(",")
	var cols := int(args.get("cols", "8"))
	for i in ids.size():
		# race:unit (goblin:elite): a soldier of that race and rank in its race's soldier gear.
		var parts := String(ids[i]).split(":")
		var u := _unit(parts[-1])
		var race_id: String = parts[0] if parts.size() > 1 else String(ids[i]).split("_")[0]
		var o: FighterStats = DUMMY.with_race(_race(race_id), u).equipped_as_soldier()
		o.ai_attack_interval = 0
		if args.has("bare"):
			# An armor piece with no art folder: the body shows bare.
			var none := ArmorData.new()
			none.id = &"none"
			for slot in ["helm", "gloves", "chest", "pants"]:
				var piece := none.duplicate()
				piece.slot = ["helm", "gloves", "chest", "pants"].find(slot)
				o.set(slot, piece)
		var sim := CombatSim.new(CONFIG, 1)
		sim.add_fighter(o, Vector2i(0, 0), int(args.get("facing", "2")))
		if args.has("walk"):
			_walk(sim, int(args.get("facing", "2")), int(args["walk"]))
		else:
			_press(sim, args.get("press", ""), int(args.get("ticks", "-1")))
		_cells.append({"sim": sim, "col": i % cols, "row": i / cols, "label": u.display_name})
	_show(mini(cols, ids.size()), (ids.size() + cols - 1) / cols)


func _uniques() -> void:
	_cell_size = Vector2(120, 150)
	_zoom = float(args.get("zoom", "1.6"))
	var table: UniqueTable = load("res://data/loot/uniques.tres")
	var families: PackedStringArray = args.get("family", "").split(",", false)
	var ids: PackedStringArray = args.get("ids", "").split(",", false)
	var facings := [2, 0, 6]
	var row := 0
	for u in table.uniques:
		if not families.is_empty() and not String(u.boss).split("_")[0] in families:
			continue
		if not ids.is_empty() and not String(u.id) in ids:
			continue
		_cells.append({"icon": ItemIcons.texture(u.piece), "col": 0, "row": row, "label": u.display_name})
		for col in facings.size():
			var s := _player(String(u.archetype))
			if args.has("bare"):
				for slot in ["helm", "gloves", "chest", "pants"]:
					s.set(slot, null)
			if u.piece is WeaponData:
				if u.piece.off_hand_kind != WeaponData.OffHand.NONE:
					s.off_hand = u.piece
					if s.weapon and s.weapon.two_handed:
						s.weapon = null
				else:
					s.weapon = u.piece
					if u.piece.two_handed:
						s.off_hand = null
			else:
				s.set(["helm", "gloves", "chest", "pants"][u.piece.slot], u.piece)
			var sim := _new_sim(s, facings[col])
			_press(sim, "", -1)
			_cells.append({"sim": sim, "col": col + 1, "row": row, "label": ""})
		row += 1
	_show(facings.size() + 1, row)


func _capture() -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	var crop: String = args.get("crop", "")
	if crop != "":
		var r := crop.split(",")
		img = img.get_region(Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3])))
	img.save_png(args.get("out", "user://shot.png"))
	quit()


## The SimInput field a screenshot's button name presses: light, medium and
## normal are the Normal, heavy and unique the Unique, the rest are the fields.
static func _button_field(name: String) -> String:
	match name:
		"light", "medium", "normal", "light_attack", "medium_attack":
			return "normal"
		"heavy", "unique", "heavy_attack":
			return "unique"
		"super":
			return "super_move"
	return name


## The first preset of an archetype (data/presets/<archetype>_<weapon>.tres).
func _preset_path(archetype) -> String:
	for f in DirAccess.get_files_at("res://data/presets"):
		if f.begins_with(str(archetype) + "_") and f.ends_with(".tres"):
			return "res://data/presets/" + f
	return ""
