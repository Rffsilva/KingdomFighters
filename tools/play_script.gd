extends SceneTree
## Plays a scene from a script of key presses and saves screenshots, so a
## change can be play-tested on a Mac without anyone at the keyboard. The keys
## go through Godot's own input (Input.parse_input_event), the same path as a
## real keyboard: no window focus, no macOS permissions, same result every run.
## Needs a display (not --headless), it opens a window while it plays:
##   godot --path . --script res://tools/play_script.gd -- <steps file> <out dir> [scene=res://scenes/training_room.tscn]
## The steps file, one step per line (# starts a comment), counted in physics
## ticks (60 a second, one per sim step):
##   scene res://scenes/main_menu.tscn   the scene to play (default: the Training Room)
##   character Ivo 30 res://data/presets/barbarian_war_hammer.tres   seeds a saved character (name, level, optional preset whose gear, stats and Skills it gets) in slot 0 and picks it, before the scene
##                                       loads; run with HOME=$(mktemp -d) so the real saves stay untouched
##   set dummy_type 2                    sets a property on the scene's root (ints, floats, true / false, text)
##   call reset                          calls a method on the scene's root, no arguments
##   view show_hitboxes false            sets a property on the root's `view` (ArenaView)
##   timing 31                           the attack timing overlay's checkboxes (ViewSettings bits)
##   preset res://data/presets/monk_dawnfist_wraps.tres   Training Room: loads a preset as the player, then resets
##                                       (add special=<id> and / or super=<id> to swap in the first Special or the Super)
##   waituntil 1 STARTUP 16              waits until fighter 1 is in that phase of an action at that tick or later (max 900 ticks)
##   subset run tick 19000               sets a property on an object the root holds (here Survivors' run clock: a debug jump past the 5 minute loot mark)
##   dungeon crypt 1 7 1                 the run the dungeon scene plays: theme, floor, seed, party level (before the scene, with scene res://scenes/dungeon.tscn)
##   static res://scripts/game/characters_screen.gd trainer_slot 0   sets a static variable of a script (before the scene: put it above the scene line)
##   wait 30                             lets 30 ticks pass
##   tap J                               presses and releases a key on the next tick (also tap J 3: hold 3 ticks)
##   hold D 40                           holds a key for 40 ticks, then lets go (time passes)
##   press L / release L                 holds a key until released (time does not pass)
##   shot parry_start                    saves <out dir>/<NN>_parry_start.png after this tick is drawn
##   log fighters                        prints each fighter's status, action, phase and Health
##   perf 600 fight                      measures the next 600 ticks: frames drawn per second, ms a frame, draw calls
##                                       and the share of one CPU core the game used (prints a `perf fight:` line);
##                                       `perf 600 fight raw` turns the frame cap off first (the cost of one frame)
##   room combat 0                       dungeon scene: stands the player in the first (or nth) room of that kind
## Record a video of it with Godot's Movie Maker: add `--write-movie out.avi --fixed-fps 60` before --script
## (tools/look_video.sh does it for the look book's clips).
## Key names are Godot's (J, Space, Escape, Enter, Up, Shift, ...). The
## keyboard defaults: J Combo, K Unique, L Block/Parry, Q and E Specials,
## I Super, P Interact, Space dodge, W A S D move, Escape menu.

var _steps: Array[PackedStringArray] = []
var _out := "play_out"
var _scene_path := "res://scenes/training_room.tscn"
var _root: Node
var _next := 0
var _wait := 0
var _releases := {}
var _shots: Array[String] = []
var _shot_count := 0
var _started := false
var _until := PackedStringArray()
var _until_ticks := 0
const FRAME_PACE := "res://scripts/game/frame_pace.gd"
var _perf_label := ""
var _perf_frames := 0
var _perf_start_usec := 0
var _perf_start_cpu := 0.0
var _perf_draws := 0.0
var _perf_drawn := 0


func _initialize() -> void:
	var user := OS.get_cmdline_user_args()
	if user.size() < 1:
		push_error("usage: play_script.gd -- <steps file> [out dir] [scene=res://...]")
		quit(1)
		return
	_out = user[1] if user.size() > 1 else _out
	for a in user.slice(2):
		if a.begins_with("scene="):
			_scene_path = a.trim_prefix("scene=")
	var text := FileAccess.get_file_as_string(user[0])
	if text.is_empty():
		push_error("play_script: cannot read %s" % user[0])
		quit(1)
		return
	for line in text.split("\n"):
		var code := line.split("#")[0].strip_edges()
		if code.is_empty():
			continue
		var words := code.split(" ", false)
		if words[0] == "scene":
			_scene_path = words[1]
		elif words[0] == "static":
			load(words[1]).set(words[2], _value(words[3]))
		elif words[0] == "dungeon":
			# The run the dungeon scene plays (scene res://scenes/dungeon.tscn after it).
			var theme: DungeonTheme = load("res://data/dungeons/themes/%s.tres" % words[1])
			var number := int(words[2]) if words.size() > 2 else 1
			var party: Array[Dictionary] = [{"name": "Test", "level": int(words[4]) if words.size() > 4 else 1}]
			DungeonRun.current = DungeonRun.new(theme, theme.level_of_floor(number), int(words[3]) if words.size() > 3 else 7, party)
		elif words[0] == "character":
			_seed_character(words[1] if words.size() > 1 else "Test", int(words[2]) if words.size() > 2 else 1, words[3] if words.size() > 3 else "")
		else:
			_steps.append(words)
	DirAccess.make_dir_recursive_absolute(_out)
	get_root().size = Vector2i(1280, 720)
	_root = load(_scene_path).instantiate()
	get_root().add_child(_root)


func _seed_character(char_name: String, level: int, preset := "") -> void:
	var roster = load("res://scripts/game/character_roster.gd").new()
	var c = load("res://scripts/game/character_sheet.gd").new()
	c.name = char_name
	c.level = level
	if preset != "":
		var p = load(preset)
		c.weapons.assign([p.weapon, p.off_hand])
		c.armor.assign([p.helm, p.gloves, p.chest, p.pants])
		c.weapons_chosen = true
		c.armor_chosen = true
		c.stats.assign([p.strength, p.intelligence, p.dexterity, p.spirit, p.speed, p.carry_weight, p.vitality])
		c.specials.assign(p.specials)
		c.supers.assign(p.supers)
		c.set_skills.resize(CharacterSheet.SET_SIZE)
		c.pick_skills_from(p)
		c.skills_chosen = true
		for item in [p.weapon, p.off_hand, p.helm, p.gloves, p.chest, p.pants]:
			if item != null:
				c.owned.append(item)
	roster.slots[0] = c
	roster.save()
	load("res://scripts/game/characters_screen.gd").courtyard_slot = 0


func _physics_process(_delta: float) -> bool:
	if not _started:
		# Let the scene's _ready() run before the first step.
		_started = true
		return false
	for key in _releases.keys():
		_releases[key] -= 1
		if _releases[key] <= 0:
			_key(key, false)
			_releases.erase(key)
	if _wait > 0:
		_wait -= 1
		return false
	if _perf_label != "":
		_perf_report()
	if not _until.is_empty():
		if not _until_met():
			return false
		_until = PackedStringArray()
	while _next < _steps.size() and _wait == 0 and _until.is_empty():
		_run(_steps[_next])
		_next += 1
	if _next >= _steps.size() and _wait == 0 and _releases.is_empty() and _shots.is_empty():
		print("play_script: done, %d shots in %s" % [_shot_count, _out])
		return true
	return false


func _process(_delta: float) -> bool:
	# Shots are taken here, after the tick they were asked on has been drawn.
	for shot in _shots:
		var image := get_root().get_texture().get_image()
		if image == null:
			# A headless run draws nothing (a `perf` script run for its numbers only).
			print("shot skipped (headless) ", shot)
			continue
		image.save_png(shot)
		print("shot ", shot)
	_shots.clear()
	if _perf_label != "":
		_perf_frames += 1
		_perf_draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	return false


func _run(words: PackedStringArray) -> void:
	match words[0]:
		"wait":
			_wait = int(words[1])
		"waituntil":
			_until = words
			_until_ticks = 0
		"subset":
			_root.get(words[1]).set(words[2], _value(words[3]))
		"static":
			load(words[1]).set(words[2], _value(words[3]))
		"preset":
			# Optional special=<id> (the first Special) and super=<id> (the Super) swap Skills in.
			var p: FighterStats = load(words[1]).duplicate()
			for w in words.slice(2):
				var kv: PackedStringArray = w.split("=")
				if kv[0] == "special":
					var list: Array[ActionData] = p.specials.duplicate()
					list[0] = load("res://data/specials/%s.tres" % kv[1])
					p.specials = list
				elif kv[0] == "super":
					var supers: Array[ActionData] = [load("res://data/supers/%s.tres" % kv[1])]
					p.supers = supers
			_root.call("load_preset", p)
			_root.call("reset")
		"tap":
			_key(words[1], true)
			_releases[words[1]] = int(words[2]) if words.size() > 2 else 1
		"hold":
			_key(words[1], true)
			_releases[words[1]] = int(words[2])
			_wait = int(words[2])
		"press":
			_key(words[1], true)
		"release":
			_key(words[1], false)
		"set":
			_root.set(words[1], _value(words[2]))
		"view":
			_root.get("view").set(words[1], _value(words[2]))
		"call":
			_root.call(words[1])
		"timing":
			ViewSettings.timing_overlay = int(words[1])
		"shot":
			_shot_count += 1
			_shots.append("%s/%02d_%s.png" % [_out, _shot_count, words[1]])
		"log":
			_log()
		"perf":
			_wait = int(words[1])
			_perf_label = words[2] if words.size() > 2 else "perf"
			if DisplayServer.get_name() == "headless":
				# No renderer: the scripts' own cost, at the 60 frames a second a player sees.
				Engine.max_fps = 60
			elif words.size() > 3 and words[3] == "raw" and ResourceLoader.exists(FRAME_PACE):
				load(FRAME_PACE).set_enabled(false)
			_perf_frames = 0
			_perf_draws = 0.0
			_perf_drawn = 0
			if not RenderingServer.frame_post_draw.is_connected(_perf_count_draw):
				RenderingServer.frame_post_draw.connect(_perf_count_draw)
			_perf_start_usec = Time.get_ticks_usec()
			_perf_start_cpu = _cpu_seconds()
		"room":
			# Dungeon scene: stands the player in the first room of that kind (nth for a later one).
			var nth := int(words[2]) if words.size() > 2 else 0
			for r in _root.get("map").rooms:
				if str(r.kind) == words[1]:
					if nth == 0:
						_root.get("sim").fighters[0].pos = _root.get("map").tile_to_px(r.rect.get_center()) * CombatSim.UNITS_PER_PX
						break
					nth -= 1
		_:
			push_error("play_script: unknown step '%s'" % " ".join(words))


## The line a `perf` step prints when its ticks have passed. `fps` is the frames the game
## stepped a second (with vsync and the frame cap as the game set them) and how many of them
## it drew again (a screen where nothing moves is not drawn again), `ms/frame` the wall time
## between frames, `draw calls` the last frame's, `cpu` the share of one core the whole game
## used (over 100% when the renderer's threads work too) and the CPU time one frame took.
func _perf_report() -> void:
	var seconds := (Time.get_ticks_usec() - _perf_start_usec) / 1000000.0
	var frames := maxi(_perf_frames, 1)
	var cpu := _cpu_seconds() - _perf_start_cpu
	print("perf %s: %.1f fps (%d of %d frames drawn), %.2f ms/frame, %d draw calls, cpu %d%% (%.1f ms a frame), %.1f s" % [
		_perf_label, frames / seconds, _perf_drawn, _perf_frames, seconds * 1000.0 / frames,
		int(_perf_draws / frames), int(cpu * 100.0 / seconds), cpu * 1000.0 / frames, seconds])
	_perf_label = ""


func _perf_count_draw() -> void:
	_perf_drawn += 1


## The CPU time this process has used so far, in seconds (Linux: /proc; macOS: ps).
func _cpu_seconds() -> float:
	var stat := FileAccess.get_file_as_string("/proc/self/stat")
	if stat != "":
		var fields := stat.substr(stat.rfind(")") + 2).split(" ")
		return (float(fields[11]) + float(fields[12])) / 100.0
	var out := []
	if OS.execute("ps", ["-o", "cputime=", "-p", str(OS.get_process_id())], out) != 0 or out.is_empty():
		return 0.0
	var total := 0.0
	for part in str(out[0]).strip_edges().replace("-", ":").split(":"):
		total = total * 60.0 + float(part)
	return total


func _until_met() -> bool:
	_until_ticks += 1
	if _until_ticks > 900:
		print("waituntil: gave up")
		return true
	var sim = _root.get("sim")
	var f: FighterState = sim.fighters[int(_until[1])]
	if f.status != FighterState.Status.ACTION or f.action == null:
		return false
	return FighterState.Phase.keys()[f.phase()] == _until[2] and f.action_tick >= (int(_until[3]) if _until.size() > 3 else 0)


func _key(name: String, down: bool) -> void:
	var code := OS.find_keycode_from_string(name)
	if code == KEY_NONE:
		push_error("play_script: unknown key '%s'" % name)
		return
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)


func _log() -> void:
	var sim = _root.get("sim")
	if sim == null:
		print("log: the scene has no sim")
		return
	for i in sim.fighters.size():
		var f: FighterState = sim.fighters[i]
		var action := "-"
		if f.status == FighterState.Status.ACTION and f.action:
			action = "%s %s %d" % [f.action.id, FighterState.Phase.keys()[f.phase()], f.action_tick]
		print("log fighter %d: %s %s hp %d" % [i, FighterState.Status.keys()[f.status], action, f.health_milli / 1000])


func _value(text: String) -> Variant:
	if text == "true" or text == "false":
		return text == "true"
	if text.is_valid_int():
		return int(text)
	if text.is_valid_float():
		return float(text)
	return text
