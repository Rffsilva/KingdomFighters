extends SceneTree
## One contact sheet of the courtyard buildings (castle management part 4), 1280 wide: the castle table's Courtyard page, and
## the Celestial Blacksmith's stop at the Forge's looks 1, 3 and 5. Needs a display (not --headless):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --script res://tools/courtyard_buildings_shots.gd -- out.png

const CastleTable := preload("res://scripts/game/castle_table.gd")
const Courtyard := preload("res://scripts/game/courtyard.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const ROSTER := "user://yard_shots_roster.json"
const ACCOUNT := "user://yard_shots_account.json"
const NOW := 2000000
const LEVELS := [1, 3, 5]

var _out := "courtyard_buildings.png"
var _menu
var _roster: CharacterRoster
var _scene: Node
var _frames := 0
var _table: Image
var _crops: Array[Image] = []
var _phase := 0


func _initialize() -> void:
	var user := OS.get_cmdline_user_args()
	_out = user[0] if user.size() > 0 else _out
	get_root().size = Vector2i(1280, 720)
	var roster := CharacterRoster.new(ROSTER)
	var c := SurvivorCards.sample_character(&"barbarian", 30)
	c.name = "Ivo"
	roster.slots[0] = c
	roster.save()
	var account := AccountChest.new()
	var k := account.realm
	k.renown = 1 << 30
	k.treasury = 200000
	k.produced_at = NOW
	k.buildings = {"keep": 8, "farm": 8, "lumber_camp": 8, "quarry": 8, "storehouse": 8, "barracks": 8, "walls": 8, "watchtower": 8}
	k.goods = {"food": 3000, "timber": 90000, "stone": 90000}
	k.yard = {"forge": 3, "vault": 5, "training_yard": 2, "school_of_arms": 4}
	var cfg: CastleConfig = k.CASTLE_CFG
	k.yard_build("Ivo", &"library", NOW - 600, KingdomDues.CONFIG, cfg)
	AccountStore.save(account, ACCOUNT)
	AutoSettings.mark_asked()
	_menu = CastleTable.new()
	_menu.account_path = ACCOUNT
	_menu.clock = func() -> int: return NOW
	get_root().add_child(_menu)
	_roster = roster


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 2 and _scene == null:
		_menu.open(_roster, 0)
	if _frames == 24 and _table == null:
		_menu.show_tab(2)
		_menu.picked_yard = &"school_of_arms"
		_menu._fill_detail()
		return false
	if _frames == 36 and _table == null:
		for tile in _menu._yards.values():
			tile.queue_redraw()
	if _frames == 60 and _table == null:
		_table = get_root().get_texture().get_image()
		_menu.queue_free()
		Screen.courtyard_slot = 0
		KingdomTour.mark_offered()
		Courtyard.roster_path = ROSTER
		_scene = load("res://scenes/courtyard.tscn").instantiate()
		get_root().add_child(_scene)
		return false
	if _scene == null or _frames < 72:
		return false
	var spot := Vector2i(-900, 700)
	if _frames == 72:
		_scene.sim.fighters[0].pos = spot * CombatSim.UNITS_PER_PX
		_scene.view.center_on(_scene.sim.fighters[0].pos)
	var step := (_frames - 72) % 30
	if step == 2:
		_scene.painter.yard_levels = {"forge": LEVELS[_phase]}
		_scene.view._floor_key = []
	if step == 20:
		var img: Image = get_root().get_texture().get_image()
		var focus: Vector2 = _scene.painter.at(Vector2(Courtyard.LAYOUT.blacksmith.get_center()))
		var crop := Rect2i(int(focus.x) - 213, int(focus.y) - 190, 426, 300)
		crop = crop.intersection(Rect2i(0, 0, 1280, 720))
		var piece := Image.create(426, 300, false, Image.FORMAT_RGBA8)
		piece.blit_rect(img, crop, Vector2i.ZERO)
		_crops.append(piece)
		_phase += 1
		if _phase >= LEVELS.size():
			var sheet := Image.create(1280, 1020, false, Image.FORMAT_RGBA8)
			sheet.blit_rect(_table, Rect2i(0, 0, 1280, 720), Vector2i.ZERO)
			for k in _crops.size():
				sheet.blit_rect(_crops[k], Rect2i(0, 0, 426, 300), Vector2i(k * 427, 720))
			sheet.save_png(_out)
			print("saved ", _out)
			quit(0)
	return false
