extends SceneTree
## Screenshots of menus that show item icons. Needs a display:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --script res://tools/icon_shots.gd -- <chest|chest_armor|sheet|training> out.png [archetype=barbarian] [stats=30]
## training: the Training Room's menu on the Character tab;
## chest: the courtyard's gear chest on the Equipment tab with a character
## that owns a mix of gear (every tier of its archetype, a few with gems);
## chest_armor: the same on its Chest slot; sheet: every weapon and armor
## icon in its frame, as a contact sheet.

const GearChest := preload("res://scripts/game/gear_chest.gd")
const SAVE := "user://shots_roster.json"
const GEAR_POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const ARCHETYPES: ArchetypeList = preload("res://data/archetypes/all.tres")

var _mode := "chest"
var _out := "shot.png"
var _args := {}
var _chest: Control
var _roster: CharacterRoster
var _room: Node
var _frames := 0


func _initialize() -> void:
	var user := OS.get_cmdline_user_args()
	_mode = user[0] if user.size() > 0 else "chest"
	_out = user[1] if user.size() > 1 else "shot.png"
	for a in user.slice(2):
		var kv := a.split("=", true, 1)
		_args[kv[0]] = kv[1]
	get_root().size = Vector2i(1280, 720)
	if _mode == "sheet":
		_sheet()
		return
	if _mode == "training":
		_room = load("res://scenes/training_room.tscn").instantiate()
		get_root().add_child(_room)
		return
	var roster := CharacterRoster.new(SAVE)
	var c := CharacterSheet.new()
	c.name = "Brann"
	var id := StringName(_args.get("archetype", "barbarian"))
	for a in ARCHETYPES.archetypes:
		if a.id == id:
			c.start_as(a)
	var entry := GEAR_POOL.entry_of(id)
	var n := 0
	for item in entry.weapons + entry.armor:
		var copy: Resource = item
		if n % 5 == 2:
			copy = GearInstance.make(item, 2 if n % 2 == 0 else 1, [], 3 + n % 9)
		c.owned.append(copy)
		n += 1
	var level := int(_args.get("stats", "30"))
	for k in c.stats.size():
		c.stats[k] = level
	roster.slots[0] = c
	roster.save()
	_chest = GearChest.new()
	get_root().add_child(_chest)
	_roster = roster


func _sheet() -> void:
	var catalog: TrainingCatalog = load("res://data/training_catalog.tres")
	var grid := GridContainer.new()
	grid.columns = 16
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	var bg := ColorRect.new()
	bg.color = Color("120f16")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(bg)
	get_root().add_child(grid)
	for item in catalog.weapons + catalog.armor:
		var tile := ItemTile.of(item, 0, "", 64)
		grid.add_child(tile)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 5 and _room:
		_room.menu.open()
		_room.menu._tabs.current_tab = _room.menu._tabs.get_tab_idx_from_control(_room.menu._tabs.get_node("Character"))
	if _frames == 3 and _chest:
		_chest.open(_roster, 0)
		if _mode == "chest_armor":
			_chest.show_tab(GearChest.Tab.EQUIPMENT, GearChest.HANDS + ArmorData.Slot.CHEST)
	if _frames == 30:
		get_root().get_texture().get_image().save_png(_out)
		quit(0)
	return false
