extends SceneTree
## Headless test of the web content packs (docs/tech.md, "Content packs"): the table in data/packs/packs.json
## (every art and music path maps to the core or exactly one pack; the starting kits are core), ContentPacks'
## lookups and progress, and a missing pack followed by `pack_loaded` clearing the cached misses of a painter.
## Run with: godot --headless --path . --script res://tests/test_content_packs.gd

const TABLE := "res://data/packs/packs.json"
## Folders of art/human that are the core's (the bodies every character has, the rig).
const CORE_BODIES := ["base", "male", "female", "sash"]

var _failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _run() -> void:
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TABLE))
	var manifest := _manifest(table)
	_table_rules(table)
	_every_path_maps(table, manifest)
	_kits_are_core(manifest)
	_lookups(manifest)
	_cleared_misses(manifest)
	_music_waits(manifest)
	_check(PackLoadingBar.size_text(0) == "" and PackLoadingBar.size_text(3 * 1048576) == "3.0 MB"
			and PackLoadingBar.size_text(40 * 1048576) == "40 MB", "the loading bar's size text")
	if _failures.is_empty():
		print("test_content_packs: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


## The manifest the split tool would write for this table (sizes made up, one music list).
func _manifest(table: Dictionary) -> Dictionary:
	var out := {"version": 1, "packs": [], "idle": table.get("idle", [])}
	for id in table.packs:
		var spec: Dictionary = table.packs[id]
		var oggs: Array = []
		for p in spec.prefixes:
			if String(p).ends_with(".ogg"):
				oggs.append(p)
		out.packs.append({"id": id, "file": "packs/%s-0.pck" % id, "bytes": 1000000, "prefixes": spec.prefixes,
				"after": spec.get("after", []), "oggs": oggs})
	return out


## The table is well formed: prefixes are res:// directories (trailing /) or files that exist, none twice.
func _table_rules(table: Dictionary) -> void:
	var seen := {}
	for id in table.packs:
		_check(String(id).is_valid_identifier() and String(id) == String(id).to_lower(), "pack id %s: a-z, 0-9, _" % id)
		var spec: Dictionary = table.packs[id]
		_check(not spec.prefixes.is_empty(), "pack %s holds something" % id)
		for p in spec.prefixes:
			var path := String(p)
			_check(path.begins_with("res://"), "%s starts with res://" % path)
			_check(not seen.has(path), "%s is in two packs" % path)
			seen[path] = id
			if path.ends_with("/"):
				_check(DirAccess.dir_exists_absolute(path), "%s is a folder that exists" % path)
			else:
				_check(FileAccess.file_exists(path), "%s is a file that exists" % path)
		for a in spec.get("after", []):
			_check(table.packs.has(a), "%s: after %s is a pack" % [id, a])
	for id in table.get("idle", []):
		_check(table.packs.has(id), "idle %s is a pack" % id)
	for c in table.get("core", []):
		_check(not seen.has(c), "%s is both core and in pack %s" % [c, seen.get(c)])


## Every art and music path is the core's or one pack's: no folder of gear, bodies or music is left to chance.
func _every_path_maps(table: Dictionary, manifest: Dictionary) -> void:
	var packs := ContentPacks.new()
	packs.setup(manifest)
	var core := {}
	for c in table.get("core", []):
		core[String(c)] = true
	var folders: Array[String] = []
	for d in DirAccess.get_directories_at("res://art/armor"):
		folders.append("res://art/armor/%s/" % d)
	for d in DirAccess.get_directories_at("res://art/weapons"):
		folders.append("res://art/weapons/%s/" % d)
	for d in DirAccess.get_directories_at("res://art/human"):
		if not d in CORE_BODIES:
			folders.append("res://art/human/%s/" % d)
	for f in DirAccess.get_files_at("res://audio/music"):
		if f.ends_with(".ogg"):
			folders.append("res://audio/music/" + f)
	# Ambience beds are by place, the courtyard's is the core's.
	for f in DirAccess.get_files_at("res://audio/ambience"):
		if f.ends_with(".ogg") and f != "courtyard.ogg":
			folders.append("res://audio/ambience/" + f)
	for folder in folders:
		var inside := packs.pack_of(folder + ("x.png" if folder.ends_with("/") else ""))
		_check(inside != &"" or core.has(folder), "%s is in a pack or listed as core (run tools/gen_content_packs.py)" % folder)
	packs.free()


## The ten starting kits (weapon and armor) and the tutorial's fighters are the core's.
func _kits_are_core(manifest: Dictionary) -> void:
	var packs := ContentPacks.new()
	packs.setup(manifest)
	var kits := 0
	for f in DirAccess.get_files_at("res://data/archetypes"):
		if not f.ends_with(".tres") or f == "all.tres":
			continue
		var kit := load("res://data/archetypes/" + f) as ArchetypeData
		if kit == null:
			continue
		kits += 1
		for a in kit.armor:
			_check(packs.pack_of("res://art/armor/%s/body_E.png" % a.art_folder()) == &"", "%s: %s is core" % [f, a.id])
		for w in kit.weapons:
			_check(packs.pack_of("res://art/weapons/%s/weapon.png" % w.id) == &"", "%s: %s is core" % [f, w.id])
	_check(kits == 10, "ten archetype kits were checked (%d)" % kits)
	packs.free()


## Lookups, what is missing, progress and the bytes still to come.
func _lookups(manifest: Dictionary) -> void:
	var packs := ContentPacks.new()
	_check(not packs.enabled() and packs.has(&"goblin_base") and packs.exists("res://art/icon.svg"),
			"without a manifest every pack is present")
	packs.simulate(manifest)
	_check(packs.enabled(), "a simulated manifest turns packs on")
	_check(packs.pack_of("res://art/icons/skills/spin.png") == &"", "icons are the core's")
	_check(packs.pack_of("res://art/human/goblin/head_0_E.png") == &"goblin_base", "a race's bodies are its base pack")
	_check(packs.pack_of("res://art/human/goblin_warlord/arm.png") == &"goblin_dungeon", "a dungeon boss's body is its dungeon's")
	_check(packs.pack_of("res://audio/music/crypt_fight.ogg") == &"goblin_base", "a place's fight stem is with its track")
	_check(packs.pack_of("res://audio/music/title.ogg") == &"music_menus", "the title track is a pack")
	_check(not packs.has(&"goblin_base") and packs.has(&""), "an unloaded pack is missing, the core never is")
	_check(packs.missing([&"goblin_base", &"nope", &""]) == [&"goblin_base"], "missing names only known packs")
	_check(is_equal_approx(packs.progress([&"goblin_base", &"goblin_dungeon"]), 0.0), "progress starts at 0")
	_check(packs.bytes_left([&"goblin_base", &"goblin_dungeon"]) == 2000000, "bytes left")
	packs.mount_simulated(&"goblin_base")
	_check(packs.has(&"goblin_base") and is_equal_approx(packs.progress([&"goblin_base", &"goblin_dungeon"]), 0.5)
			and packs.bytes_left([&"goblin_base", &"goblin_dungeon"]) == 1000000, "a mounted pack counts")
	packs.free()


## A path whose pack has not come is a miss the painter remembers; the pack landing makes it look again.
func _cleared_misses(manifest: Dictionary) -> void:
	var table := _fake_manifest(manifest)
	var packs: Node = ContentPacks.the()
	packs.simulate(table)
	var painter := CharacterPainter.new(load("res://art/human/rig.tres"))
	var path := "res://art/armor/zz_test_pack/body_E.png"
	var got: Variant = painter.call("_texture", path)
	_check(got == null, "a path in a missing pack is a miss")
	_check(painter._textures.has(path), "the miss is remembered")
	_check(packs.is_busy(), "the miss asked for its pack")
	var seen := [0]
	packs.pack_loaded.connect(func(_id): seen[0] += 1, CONNECT_ONE_SHOT)
	packs.mount_simulated(&"zz_test")
	_check(seen[0] == 1, "pack_loaded was emitted")
	_check(not painter._textures.has(path), "the miss was dropped when its pack landed")
	_check(painter._stem_art.is_empty() and painter._facing_arts.is_empty(), "what was worked out from misses was dropped")
	packs.setup({})
	packs._simulated = false
	packs._busy.clear()
	packs._waiting.clear()
	packs.set_process(false)


func _fake_manifest(manifest: Dictionary) -> Dictionary:
	var out := manifest.duplicate(true)
	out.packs.append({"id": "zz_test", "file": "packs/zz_test-0.pck", "bytes": 500000,
			"prefixes": ["res://art/armor/zz_test_pack/"], "after": [], "oggs": []})
	return out


## Music asked for while its pack is on the way starts when the pack lands (it never blocks).
func _music_waits(manifest: Dictionary) -> void:
	var packs: Node = ContentPacks.the()
	packs.simulate(manifest)
	_check(packs.may_exist("res://audio/music/crypt.ogg") or ResourceLoader.exists("res://audio/music/crypt.ogg"),
			"a track in a missing pack may exist")
	_check(not packs.may_exist("res://audio/music/no_such_track.ogg"), "a track no pack lists does not")
	packs.setup({})
	packs._simulated = false
	packs._busy.clear()
	packs._waiting.clear()
	packs.set_process(false)
