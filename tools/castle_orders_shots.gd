extends SceneTree
## One contact sheet of the castle table's queue and Estate page (castle management), 1280 wide, the two pages one over the
## other. Needs a display (not --headless):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --script res://tools/castle_orders_shots.gd -- castle_orders.png

const CastleTable := preload("res://scripts/game/castle_table.gd")
const ROSTER := "user://orders_shots_roster.json"
const ACCOUNT := "user://orders_shots_account.json"
const NOW := 2000000

var _out := "castle_orders.png"
var _menu
var _roster: CharacterRoster
var _frames := 0
var _shots: Array[Image] = []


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
	k.buildings = {"keep": 5, "farm": 5, "lumber_camp": 4, "quarry": 4, "storehouse": 5, "barracks": 3, "walls": 3, "watchtower": 2}
	k.goods = {"food": 3000, "timber": 9000, "stone": 9000}
	k.estate = [{"id": "mill", "level": 2}, {"id": "stables", "level": 1}, {"id": "market", "level": 3}, {}, {}, {}]
	var cfg: CastleConfig = k.CASTLE_CFG
	k.order_castle("Ivo", &"keep", NOW - 1500, KingdomDues.CONFIG, cfg)
	k.order_castle("Ivo", &"lumber_camp", NOW - 1500, KingdomDues.CONFIG, cfg)
	k.estate_build("Ivo", 0, &"mill", NOW - 1500, KingdomDues.CONFIG, cfg)
	AccountStore.save(account, ACCOUNT)
	AutoSettings.mark_asked()
	_menu = CastleTable.new()
	_menu.account_path = ACCOUNT
	_menu.clock = func() -> int: return NOW
	get_root().add_child(_menu)
	_roster = roster


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 2:
		_menu.open(_roster, 0)
	if _frames < 20 or _frames % 20 != 0:
		return false
	_shots.append(get_root().get_texture().get_image())
	if _shots.size() == 1:
		_menu.picked_order = 0
		_menu.show_tab(1)
		_menu.picked_plot = 2
		_menu._fill_detail()
		return false
	var sheet := Image.create(1280, 1440, false, Image.FORMAT_RGBA8)
	sheet.blit_rect(_shots[0], Rect2i(0, 0, 1280, 720), Vector2i.ZERO)
	sheet.blit_rect(_shots[1], Rect2i(0, 0, 1280, 720), Vector2i(0, 720))
	sheet.save_png(_out)
	print("saved ", _out)
	quit(0)
	return true
