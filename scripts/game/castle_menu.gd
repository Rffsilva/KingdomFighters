extends "res://scripts/game/kingdom_bank.gd"
## What the throne room's three menus share (The castle, step 1): they are built on the Kingdom Bank's menu (the
## Kingdom's own things, on the device or on the game server) but have no bank of their own. The Kingdom's goods, who
## is an admin, building and swearing in fighters, each done on the device or asked of the server. Rules are
## KingdomState's; this only asks and draws. Gamepad: D-pad or stick, A, Start closes. Keyboard: arrows, Enter, Esc.

const CASTLE: CastleConfig = preload("res://data/kingdom/castle_config.tres")
## The sound a raised building makes: castle_build_<family> by what it is made of.
const BUILD_FAMILY := {"keep": "stone", "walls": "stone", "watchtower": "stone", "quarry": "stone", "storehouse": "wood",
	"farm": "wood", "lumber_camp": "wood", "barracks": "iron"}
## Whether this member is an admin of the server's Kingdom, and the Kingdom's name, as the server last said.
var shared_admin := false
var shared_name := ""


func uses_bank() -> bool:
	return false


func _take_realm(a: Dictionary) -> void:
	super(a)
	shared_admin = bool(a.get("admin", false))
	shared_name = str(a.get("name", ""))
	_loaded = true


## A solo Kingdom's one member is its admin; an Online member is one only when the server says so.
func is_admin() -> bool:
	return shared_admin if remote_kingdom != "" else true


func kingdom_name() -> String:
	return shared_name if remote_kingdom != "" and shared_name != "" else "Your Kingdom"


func open(character_roster: CharacterRoster, at: int) -> void:
	super(character_roster, at)
	if remote_kingdom == "":
		account.realm.settle(int(clock.call()), CASTLE)
		AccountStore.save(account, account_path)
		_refresh(true)


func _fill_tab() -> Button:
	return null


func _save_and_show(text: String, focus := false) -> void:
	message = text
	_save()
	if visible:
		_refresh(focus)


## Raises building `id` one level. False when it was refused before it was asked.
func build(id: StringName) -> bool:
	if not is_admin():
		return _refused("Only the Kingdom's admins build.")
	var state := realm()
	if remote_kingdom == "":
		state.settle(int(clock.call()), CASTLE)
	var why := state.build_problem(id, CASTLE, KINGDOM)
	if why != "":
		return _refused(why)
	if remote_kingdom != "":
		if _busy or not _loaded:
			return _refused("Wait a moment: the castle is answering.")
		_busy = true
		_ask({"op": "realm_build", "building": str(id)}, func(a: Dictionary):
			_busy = false
			if not a.get("ok", false):
				_refused("Only the Kingdom's admins build." if a.get("error", "") == "not_admin" else "That can't be built now.")
				return
			_take_realm(a)
			SoundPlayer.sfx(build_sound(id))
			message = "%s is now level %d." % [CASTLE.name_of(id), realm().building_level(id)]
			if visible:
				_refresh(true))
		return true
	account.realm.build(sheet.name, id, int(clock.call()), KINGDOM, CASTLE)
	SoundPlayer.sfx(build_sound(id))
	_save_and_show("%s is now level %d." % [CASTLE.name_of(id), account.realm.building_level(id)], true)
	return true


static func build_sound(id: StringName) -> StringName:
	return StringName("castle_build_" + str(BUILD_FAMILY.get(str(id), "stone")))


## The name inside a saved character code ("" when it is not one).
static func name_in(code: String) -> String:
	var json := JSON.new()
	if json.parse(code) != OK or not json.data is Dictionary:
		return ""
	return str(json.data.get("name", ""))


## The code `member` swore for the character named `char_name` ("" when none).
func sworn_code(char_name: String) -> String:
	for code in realm().sworn_of(member()):
		if name_in(str(code)) == char_name:
			return str(code)
	return ""


## Swears in (or renews the oath of) the character `c`. False when refused before it was asked.
func swear(c: CharacterSheet) -> bool:
	if c.level < CASTLE.sworn_min_level:
		return _refused("A fighter must reach level %d to be sworn in." % CASTLE.sworn_min_level)
	var old := sworn_code(c.name)
	if old == "" and realm().sworn_of(member()).size() >= CASTLE.sworn_limit:
		return _refused("You have sworn in %d fighters already." % CASTLE.sworn_limit)
	var code := c.to_code()
	if remote_kingdom != "":
		if _busy or not _loaded:
			return _refused("Wait a moment: the roll is being read.")
		_busy = true
		if old != "":
			_ask({"op": "realm_unswear", "code": old}, func(_a): pass)
		_ask({"op": "realm_swear", "code": code}, func(a: Dictionary):
			_busy = false
			if not a.get("ok", false):
				_refused("That fighter can't be sworn in.")
				return
			_take_realm(a)
			SoundPlayer.sfx(&"castle_oath")
			message = "%s is sworn in." % c.name
			if visible:
				_refresh(true))
		return true
	if old != "":
		account.realm.unswear(member(), old)
	var why := account.realm.swear(member(), code, c.level, CASTLE)
	if why != "":
		return _refused("That fighter can't be sworn in.")
	SoundPlayer.sfx(&"castle_oath")
	_save_and_show("%s is sworn in." % c.name, true)
	return true


## Takes `c` off the roll.
func unswear(c: CharacterSheet) -> bool:
	var old := sworn_code(c.name)
	if old == "":
		return _refused("%s is not on the roll." % c.name)
	if remote_kingdom != "":
		if _busy or not _loaded:
			return _refused("Wait a moment: the roll is being read.")
		_busy = true
		_ask({"op": "realm_unswear", "code": old}, func(a: Dictionary):
			_busy = false
			if a.get("ok", false):
				_take_realm(a)
				message = "%s is off the roll." % c.name
			if visible:
				_refresh(true))
		return true
	account.realm.unswear(member(), old)
	_save_and_show("%s is off the roll." % c.name, true)
	return true


# --- Drawing helpers ---

## An icon with a number (red when `short`).
func chip(parent: Control, texture: Texture2D, text: String, short := false, size := 22) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	parent.add_child(row)
	var icon := TextureRect.new()
	icon.texture = texture
	icon.custom_minimum_size = Vector2(size + 6, size + 6)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	if short:
		label.add_theme_color_override("font_color", STYLE.health.lightened(0.15))
	row.add_child(label)


## The Kingdom's stores: each good as an icon with what it holds out of what the Storehouse can hold.
func goods_row(parent: Control) -> void:
	var state := realm()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	parent.add_child(row)
	for good in CastleConfig.GOODS:
		chip(row, GoodIcons.texture(good), "%d / %d" % [state.goods_of(good), state.storage_of(good, CASTLE)])
	var gold := HBoxContainer.new()
	row.add_child(gold)
	chip(gold, ItemIcons.gold_texture(), str(state.treasury))
