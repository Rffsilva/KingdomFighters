extends SceneTree
## Generates one dungeon and writes it for the preview script. Run with:
##   godot --headless --path . --script res://tools/gen_dungeon.gd -- theme=crypt level=2 seed=17 party=2 plevel=10 json=/tmp/d.json [save=res://data/dungeons/samples/x.tres]
## `tools/dungeon_preview.py` wraps this and draws the PNG.


func _init() -> void:
	var args := {"theme": "crypt", "level": "1", "seed": "1", "party": "1", "plevel": "1", "json": "", "save": ""}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	var theme: DungeonTheme = load("res://data/dungeons/themes/%s.tres" % args.theme)
	var map := DungeonGenerator.generate(theme, int(args.level), int(args.seed), int(args.party), int(args.plevel))
	if map == null:
		quit(1)
		return
	if args.json != "":
		var f := FileAccess.open(args.json, FileAccess.WRITE)
		f.store_string(JSON.stringify(map.to_dict()))
	if args.save != "":
		ResourceSaver.save(map, args.save)
	print("%s level %d seed %s: %d rooms, %d enemies, %d features (try %d)" % [map.theme, map.level, args.seed,
		map.rooms.size(), map.spawns.size(), map.features.size(), map.attempt])
	quit(0)
