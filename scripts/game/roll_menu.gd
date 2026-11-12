extends "res://scripts/game/castle_menu.gd"
## The roll of fighters (The castle, step 1): the account's characters as tiles. A character of level 10 or more can be
## sworn in, two at most; in a siege the Kingdom's sworn fighters (not the one you play) lead the side lanes, played by
## the AI with their gear and Skills. A sworn fighter is not locked: its player may still play it. Press a tile to swear
## in or take off the roll.

const ARCHETYPES: ArchetypeList = preload("res://data/archetypes/all.tres")
const TILE := 96
const OATH_SIZE := 44.0


func tab_names() -> Array:
	return ["Roll"]


func help_topic_name() -> StringName:
	return &"kingdom"


func _title_text() -> String:
	return "Roll of fighters"


func _hint() -> String:
	return "Swear in up to %d fighters of level %d or more. They lead the side lanes in a siege." % [CASTLE.sworn_limit, CASTLE.sworn_min_level]


func archetype_of(c: CharacterSheet) -> ArchetypeData:
	for a in ARCHETYPES.archetypes:
		if a.id == c.archetype:
			return a
	return ARCHETYPES.archetypes[0]


func _fill_tab() -> Button:
	var mine := realm().sworn_of(member())
	_small(_list, "Sworn in: %d of %d" % [mine.size(), CASTLE.sworn_limit])
	var grid := _grid(_list, 5)
	var first: Button = null
	for c in roster.slots:
		if c == null:
			continue
		var sheet_c: CharacterSheet = c
		var sworn := sworn_code(sheet_c.name) != ""
		var tile := ItemTile.of_archetype(archetype_of(sheet_c), "", TILE)
		tile.icon_view.set_flags(sheet_c.level < CASTLE.sworn_min_level, false, false)
		if sworn:
			# The oath mark: a red wax seal with a sword across it, in the tile's corner.
			var seal := TextureRect.new()
			seal.texture = GoodIcons.oath()
			seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
			seal.size = Vector2(OATH_SIZE, OATH_SIZE)
			seal.position = Vector2(TILE - OATH_SIZE, TILE - OATH_SIZE)
			tile.add_child(seal)
		var line := "%s, level %d: %s" % [sheet_c.name, sheet_c.level,
			"sworn in. Press to take off the roll" if sworn else ("press to swear in" if sheet_c.level >= CASTLE.sworn_min_level
			else "reach level %d to swear in" % CASTLE.sworn_min_level)]
		_tile(grid, tile, line, func(): unswear(sheet_c) if sworn else swear(sheet_c))
		tile.set_meta("key", "fighter:%s" % sheet_c.name)
		if first == null:
			first = tile
	return first
