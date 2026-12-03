extends Node
## A web run without the menus, for tools/web_measure.mjs and the pack checks (docs/tech.md, "Content packs").
## Open the built game with `?dev=1&kf_scene=res://tools/web_scene.tscn&ws=courtyard|crypt|world|world_back|world_loop[&lvl=10]`.
## It seeds a real character (a Barbarian with a war hammer) in slot 0, opens the Kingdom's courtyard and, for
## `crypt` and `world`, takes the real descent / outing path of the courtyard (`_on_descend`, `_go_out`: the
## loading bar waits for the packs there). It writes what happened to `window.__ws` (lines) and sets
## `window.__wsScene` to the scene's name once it stands (`ws=menu`: the main menu only). Works on builds before the content packs too.

const PRESET := "res://data/presets/barbarian_war_hammer.tres"

var _lines: Array[String] = []
var _next_mon := 0


func _say(text: String) -> void:
	_lines.append("%d ms %s" % [Time.get_ticks_msec(), text])
	if not OS.has_feature("web"):
		print(_lines[-1])
	else:
		JavaScriptBridge.eval("window.__ws = %s" % JSON.stringify(_lines), true)


func _arg(key: String, fallback: String) -> String:
	if not OS.has_feature("web"):
		var env := OS.get_environment("KF_" + key.to_upper())
		return env if env != "" else fallback
	return str(JavaScriptBridge.eval("(new URLSearchParams(location.search).get('%s') || '%s')" % [key, fallback], true))


func _ready() -> void:
	# The scene is freed by the first scene change: a copy on the root plays the run.
	if get_tree().current_scene == self:
		var twin := duplicate()
		twin.name = "WebSceneRun" 
		get_tree().root.add_child.call_deferred(twin)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS # the courtyard's first-visit card and the loading bar pause the tree
	var mode := _arg("ws", "courtyard")
	if mode == "menu":
		get_tree().change_scene_to_file.call_deferred("res://scenes/main_menu.tscn")
		_say("menu")
		return
	var level := int(_arg("lvl", "10"))
	_seed_character(level)
	_say("seeded %s level %d" % [mode, level])
	get_tree().change_scene_to_file.call_deferred("res://scenes/courtyard.tscn")
	if mode == "courtyard":
		await _stands("courtyard")
		return
	await _wait_ms(1500)
	var yard := get_tree().current_scene
	if yard == null or not yard.has_method("_on_descend"):
		_say("no courtyard: %s" % [yard])
		return
	if mode == "crypt":
		var theme: DungeonTheme = load("res://data/dungeons/themes/crypt.tres")
		var party: Array[Dictionary] = [{"name": "Ivo", "level": level}]
		var run := DungeonRun.new(theme, theme.level_of_floor(2), 7, party)
		_say("descend")
		yard.call("_on_descend", run)
		await _stands("dungeon")
		_to_first_room("combat")
	elif mode == "world" or mode == "world_back" or mode == "world_loop":
		# world_loop: three outings in a row, as a tab that plays a while does (memory must not climb each time).
		for round in (3 if mode == "world_loop" else 1):
			_say("go out %d" % round)
			yard.call("_go_out", load("res://data/world/regions/scrapmoor.tres"))
			await _stands("world")
			if mode == "world":
				return
			# Walks out of the land the way the waypoint does: the courtyard must stand again (the tab must not crash).
			_say("leave the land")
			var land := get_tree().current_scene
			# A real outing pays something: XP, coins and a chest, so the courtyard opens the loot summary on arrival.
			var camp: Dictionary = land.map.camps[0]
			land.runner.camps[0].chest = WorldRunner.Chest.READY
			land.sim.fighters[0].pos = camp.chest * CombatSim.UNITS_PER_PX
			land.call("_open_chest", 0)
			land.sim.gold = 50
			land.runner.xp = 400
			land.call("finish", "left")
			await _stands("courtyard")
			yard = get_tree().current_scene
			_say("memory %d MB static, tex %d MB, video %d MB" % [OS.get_static_memory_usage() / 1048576,
				int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)) / 1048576, int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / 1048576])


## Every second: the renderer's texture and video memory, for tools/web_measure.mjs (`window.__wsMon`).
func _process(_delta: float) -> void:
	if not OS.has_feature("web") or Time.get_ticks_msec() < _next_mon:
		return
	_next_mon = Time.get_ticks_msec() + 1000
	JavaScriptBridge.eval("window.__wsMon = {tex: %d, vid: %d}" % [
		int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)), int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))], true)


## A wait that frames end, whatever the tree is doing (a card or the loading bar pauses it; timers can stall).
func _wait_ms(ms: int) -> void:
	var until := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame


## Dungeon scene: stands the player in the first room of that kind (what tools/play_script.gd's `room` step does).
func _to_first_room(kind: String) -> void:
	var scene := get_tree().current_scene
	var map = scene.get("map")
	var sim = scene.get("sim")
	if map == null or sim == null:
		return
	for r in map.rooms:
		if str(r.kind) == kind:
			sim.fighters[0].pos = map.tile_to_px(r.rect.get_center()) * CombatSim.UNITS_PER_PX
			_say("in the first %s room" % kind)
			return
	_say("no %s room" % kind)


## Waits until the current scene is the one named (a scene change behind a loading bar takes a while).
func _stands(scene_name: String) -> void:
	for i in 1800:
		await get_tree().process_frame
		var cur := get_tree().current_scene
		if cur != null and str(cur.scene_file_path).get_file().get_basename() == scene_name:
			break
	_say("standing in %s" % scene_name)
	await _wait_ms(3000)
	var sp = load("res://scripts/game/sound_player.gd").instance() if ResourceLoader.exists("res://scripts/game/sound_player.gd") else null
	if sp != null:
		# Music never blocks: it starts when its pack has landed and the page was touched (a browser keeps sound
		# locked until then; web_check presses a key). Wait for the stream, up to 30 s, then report.
		for i in 60:
			var m = sp.get("_music")
			if m != null and m.stream != null:
				break
			await _wait_ms(500)
		var track = sp.get("current_music")
		var player = sp.get("_music")
		_say("music=%s playing=%s stream=%s" % [track, player.playing if player != null else false, player.stream != null if player != null else false])
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.__wsScene = '%s'" % scene_name, true)


func _seed_character(level: int) -> void:
	var roster = load("res://scripts/game/character_roster.gd").new()
	var c = load("res://scripts/game/character_sheet.gd").new()
	c.name = "Ivo"
	c.level = level
	var p = load(PRESET)
	c.weapons.assign([p.weapon])
	c.armor.assign([p.helm, p.gloves, p.chest, p.pants])
	c.weapons_chosen = true
	c.armor_chosen = true
	c.stats.assign([p.strength, p.intelligence, p.dexterity, p.spirit, p.carry_weight, p.vitality])
	c.specials.assign(p.specials)
	c.supers.assign(p.supers)
	c.set_skills.resize(CharacterSheet.SET_SIZE)
	c.pick_skills_from(p)
	c.skills_chosen = true
	for item in [p.weapon, p.helm, p.gloves, p.chest, p.pants]:
		if item != null:
			c.owned.append(item)
	roster.slots[0] = c
	roster.save()
	load("res://scripts/game/characters_screen.gd").courtyard_slot = 0
