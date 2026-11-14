class_name Gambler
extends CanvasLayer
## The Gambler (2026-11-11, gameplay review, numbers Proposed; docs/design/loot-drops.md): the courtyard NPC at her
## dice table who sells one piece of the character's own archetype for gold. The character picks the slot (main
## hand, off hand, helm, gloves, chest, pants) and she picks the piece: its tier follows the character's level the
## way a chest's follows its monsters, its rarity rolls like a dungeon's first floor (ChestRoller.gamble). The piece
## goes to the Armory. Never a unique: those are the bosses'. Nothing here is needed to play; it is what gold is for.
## Gamepad: D-pad or left stick, A to pick, Start closes. Keyboard: arrows or WASD, Enter, Esc. Touch: tap.

signal closed
## A gamble changed the account: the courtyard saves and tells the room.
signal changed

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const CHEST_CONFIG: ChestConfig = preload("res://data/loot/chest_config.tres")
const GEAR_POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const ATTRIBUTES: AttributeTable = preload("res://data/attributes/attribute_table.tres")
## The slots in the order of ChestRoller.Gamble: their names and the empty-slot icon each shows (ItemIcons.slot_texture).
const SLOT_NAMES: Array[String] = ["Main hand", "Off hand", "Helm", "Gloves", "Chest", "Pants"]
const SLOT_ICONS: Array[int] = [0, 1, 4, 5, 6, 7]
const RARITY_NAMES: Array[String] = ["Normal", "Uncommon", "Rare", "Unique"]
const TILE := 92
const WON_TILE := 110

## Where the account is saved (the courtyard sets it; tests point it elsewhere).
var account_path := ""
var sheet: CharacterSheet
var account: AccountChest
## The last piece won (null before the first gamble of a visit) and the slot it was for.
var won: LootItem
var won_slot := -1
var message := ""
var rng := RandomNumberGenerator.new()
var _panel: Control
var _header: MenuHeader
var _body: VBoxContainer
var _focus_line: Label
var _tiles: Array[ItemTile] = []


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _panel == null:
		_build()
		_panel.visible = false


func is_open() -> bool:
	return _panel != null and _panel.visible


func open(character: CharacterSheet) -> void:
	if _panel == null:
		_build()
	sheet = character
	account = AccountStore.load_saved(account_path)
	won = null
	won_slot = -1
	message = ""
	_panel.visible = true
	SoundPlayer.window_opened()
	_fill(0)


func close() -> void:
	if not is_open():
		return
	_panel.visible = false
	SoundPlayer.window_closed()
	closed.emit()


func price() -> int:
	return CastleEffects.less_total(CHEST_CONFIG.gamble_price(sheet.level), KingdomDues.perk(KingdomDues.my_yard(account), &"dice_table") / 10,
		PassiveEffects.percent(KingdomDues.my_ranks(account), &"artisan_price"), KingdomDues.CASTLE)


## Pays for a piece in `slot` (a ChestRoller.Gamble) and puts it in the Armory. False when the gold is short or
## the slot has nothing. `seed_value` decides the piece (a random one when negative).
func gamble(slot: int, seed_value := -1) -> bool:
	if sheet == null or account == null or account.gold < price():
		message = "Not enough gold."
		_fill(slot)
		return false
	var piece := ChestRoller.gamble(CHEST_CONFIG, GEAR_POOL, sheet.archetype, slot, sheet.level,
		seed_value if seed_value >= 0 else int(rng.randi() & 0x3FFFFFFF), sheet.fighter_stats(),
		PassiveEffects.percent(KingdomDues.my_ranks(account), &"artisan_gamble"))
	if piece == null:
		message = "Nothing for that slot today."
		_fill(slot)
		return false
	account.gold -= price()
	var loot := ChestLoot.new()
	loot.gear.append(piece)
	var result := account.receive(loot, CHEST_CONFIG)
	won = piece
	won_slot = slot
	message = "It is in your Armory." if result.sold.is_empty() else "Your Armory was full: it was sold for %d gold." % int(result.gold)
	AccountStore.save(account, account_path)
	sheet.bump_quest("gambles_done")
	SoundPlayer.sfx([&"sting_normal", &"sting_uncommon", &"sting_rare"][clampi(piece.rarity, 0, 2)])
	changed.emit()
	_fill(slot)
	return true


func _input(event: InputEvent) -> void:
	if not is_open():
		return
	var back: bool = (event is InputEventKey and event.pressed and not event.echo
			and event.physical_keycode == KEY_ESCAPE)
	back = back or (event is InputEventJoypadButton and event.pressed
			and event.button_index == JOY_BUTTON_START)
	if back:
		close()
		get_viewport().set_input_as_handled()


func _build() -> void:
	_panel = Control.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.theme = UiTheme.build(STYLE)
	add_child(_panel)
	MenuHints.attach(_panel, [MenuHints.MOVE, MenuHints.SELECT, MenuHints.MENU])
	var dim := ColorRect.new()
	dim.color = Color(STYLE.void_color, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(center)
	var box := PanelContainer.new()
	ViewFit.attach(box)
	box.custom_minimum_size = Vector2(820, 0)
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	_header = MenuHeader.new()
	_header.overlay_parent = _panel
	_header.title.text = "Gambler"
	column.add_child(_header)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)
	column.add_child(_body)
	var leave := Button.new()
	leave.text = UiTheme.close_text()
	leave.custom_minimum_size = Vector2(0, 44)
	leave.add_theme_font_size_override("font_size", 19)
	leave.pressed.connect(close)
	column.add_child(leave)


func _line(text: String, size := 16, color := Color(0, 0, 0, 0)) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	if color.a > 0:
		l.add_theme_color_override("font_color", color)
	_body.add_child(l)
	return l


## A gold coin and an amount, side by side.
func _coins(parent: Control, amount: int, size := 20, color := Color(0, 0, 0, 0)) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	parent.add_child(row)
	var coin := TextureRect.new()
	coin.texture = ItemIcons.gold_texture()
	coin.custom_minimum_size = Vector2(size + 6, size + 6)
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(coin)
	var l := Label.new()
	l.text = str(amount)
	l.add_theme_font_size_override("font_size", size)
	if color.a > 0:
		l.add_theme_color_override("font_color", color)
	row.add_child(l)


## Rebuilds the page and focuses the tile of `focus_slot`.
func _fill(focus_slot: int) -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	_tiles.clear()
	_header.show_character(sheet, account.gold)
	_header.show_yard(&"dice_table", KingdomDues.my_yard(account))
	var cost := price()
	var short := account.gold < cost
	_line("The dice pick a piece of your kind and level.")
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	_body.add_child(row)
	for slot in SLOT_NAMES.size():
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 2)
		row.add_child(cell)
		var tile := ItemTile.of(null, SLOT_ICONS[slot], "%s: %d gold" % [SLOT_NAMES[slot], cost], TILE)
		tile.disabled = short
		tile.pressed.connect(func(): gamble(slot))
		tile.focus_entered.connect(func(): _focus_line.text = "%s for %d gold" % [SLOT_NAMES[slot], cost])
		cell.add_child(tile)
		_tiles.append(tile)
		_coins(cell, cost, 15, STYLE.health if short else Color(0, 0, 0, 0))
	_focus_line = _line("", 17, STYLE.grace)
	_focus_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if short:
		_line("You have %d gold. A piece costs %d at your level." % [account.gold, cost], 16, STYLE.health)
	if won != null:
		_won_row()
	elif message != "":
		_line(message, 16, STYLE.grace)
	var target := _tiles[clampi(focus_slot, 0, _tiles.size() - 1)]
	if short:
		# Nothing to buy: the Close button takes the focus (the last child of the column).
		var column := _body.get_parent()
		(column.get_child(column.get_child_count() - 1) as Control).grab_focus.call_deferred()
	else:
		target.grab_focus.call_deferred()


## The piece just won: its tile, its name, tier and rarity, its attributes, and where it went.
func _won_row() -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	_body.add_child(row)
	var icon := ItemIcon.new()
	icon.custom_minimum_size = Vector2(WON_TILE, WON_TILE)
	icon.set_item(won)
	row.add_child(icon)
	var text := VBoxContainer.new()
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(text)
	var name := Label.new()
	name.text = won.display_name()
	name.add_theme_font_size_override("font_size", 20)
	name.add_theme_color_override("font_color", STYLE.grace if won.rarity >= 1 else STYLE.bone)
	text.add_child(name)
	var kind := Label.new()
	kind.text = "Tier %d, %s" % [won.tier(), RARITY_NAMES[clampi(won.rarity, 0, 3)]]
	text.add_child(kind)
	var chips := AttributeChips.row()
	text.add_child(chips)
	AttributeChips.fill(chips, won.gems, 18, won.item)
	var where := Label.new()
	where.text = message
	where.add_theme_color_override("font_color", STYLE.bone.darkened(0.2))
	text.add_child(where)
