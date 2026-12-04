extends Control
## The loot summary: shown in the courtyard when a run is left (the dungeon's gate,
## Survivor mode, the Arena). First the warning at the gate when the Armory
## is nearly full (`ask`), then what the run brought (`show_loot`): gear,
## jewels and attributes as tiles with the name of the focused one, the gold, the
## pieces that were sold because the Armory was full, and the XP the
## run gave. Shown over the courtyard, which waits behind it.
## Opens with Continue focused (A / Enter / E leaves); the tiles are above it.
## Gamepad: D-pad or stick, A to press. Keyboard: arrows or WASD, Enter.
## Touch: tap.

signal broken
signal closed

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const ATTRIBUTES: AttributeTable = preload("res://data/attributes/attribute_table.tres")
const CHEST_CONFIG: ChestConfig = preload("res://data/loot/chest_config.tres")
const RULES: StatRules = preload("res://data/sim_config.tres").stat_rules
const PANEL_SIZE := Vector2(980, 400)
const RARITY_NAMES := ["Normal", "Uncommon", "Rare", "Unique"]
const JEWEL_NAMES := ["Jewel of Power", "Jewel of Chance", "Jewel of Chaos", "Jewel of Upgrade", "Jewel of Shuffle"]
const PIECE_TILE := 84
const JEWEL_TILE := 72
const PIECE_COLUMNS := 8

## The sting of the best piece's rarity plays as the summary opens (sting_normal ... sting_unique).
const STING_NAMES: Array[StringName] = [&"sting_normal", &"sting_uncommon", &"sting_rare", &"sting_unique"]

var _column: VBoxContainer
var _title: Label
var _focus: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.build(STYLE)
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(STYLE.void_color, 0.8)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := PanelContainer.new()
	ViewFit.attach(box)
	box.custom_minimum_size = PANEL_SIZE
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	box.add_child(margin)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	margin.add_child(outer)
	_title = Label.new()
	_title.theme_type_variation = &"TitleLabel"
	_title.add_theme_font_size_override("font_size", 26)
	outer.add_child(_title)
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 10)
	_column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(_column)


## Fills the screen (a Control in a CanvasLayer is not sized until something resizes it).
func _fit() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size = get_viewport_rect().size


func _clear() -> void:
	_fit()
	for child in _column.get_children():
		_column.remove_child(child)
		child.queue_free()


func _text(s: String, color := Color.WHITE) -> Label:
	var label := Label.new()
	label.text = s
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.modulate = color
	_column.add_child(label)
	return label


func _button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 48)
	b.pressed.connect(on_press)
	_column.add_child(b)
	return b


## The warning before the chest is broken: the Armory has few free
## places, and a piece that doesn't fit is sold for gold.
func ask(account: AccountChest) -> void:
	_clear()
	_title.text = "The exit gate"
	visible = true
	var free := account.free_slots(CHEST_CONFIG)
	_text("Your Armory has %d free place%s left. A piece that does not fit when you leave is sold for gold on the spot. Make room first by moving pieces to the Kingdom Bank to keep everything." % [
		free, "" if free == 1 else "s"], STYLE.grace_pale)
	var go := _button("Leave through the gate", func(): broken.emit())
	_button("Not yet", func(): close())
	go.grab_focus()


## What the run brought. `result` is AccountChest.receive's answer; `xp` the
## run's XP for this player and `levels` the levels it gave; `note` a line under the tiles.
## The sting for a run's loot: by the rarest piece of gear in it (only gold and jewels: the plainest).
static func sting_for(loot: ChestLoot) -> StringName:
	var best := 0
	for piece in loot.gear:
		best = maxi(best, piece.rarity)
	return STING_NAMES[clampi(best, 0, STING_NAMES.size() - 1)]


func show_loot(loot: ChestLoot, result: Dictionary, xp: int, levels: int, note := "", lesson := "", wearer: CharacterSheet = null) -> void:
	_clear()
	_title.text = "Loot from your run"
	visible = true
	_focus = Label.new()
	_focus.custom_minimum_size = Vector2(0, 44)
	_focus.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var grid := GridContainer.new()
	grid.columns = PIECE_COLUMNS
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_column.add_child(grid)
	for piece in loot.gear:
		var sold: bool = piece in result.sold
		var plus := "" if piece.gear_level == 0 else ", +%d" % piece.gear_level
		var t := ItemTile.of(piece, 0, "", PIECE_TILE)
		# Better than what the character wears, and it can wear it.
		var up: bool = not sold and wearer != null and wearer.owns_gear() and GearBest.upgrades(wearer, RULES, piece)
		t.icon_view.set_better(up)
		var cut_chip := CutView.cut_of(piece)
		var cut_text := "" if cut_chip == null else "\n%s: %s" % [CutView.chip_name(cut_chip), CutView.lines_text(piece)]
		_note(t, "%s  (tier %d, %s%s)%s%s%s" % [piece.display_name(), piece.tier(), RARITY_NAMES[clampi(piece.rarity, 0, 3)], plus, cut_text,
			"\nSold for %d gold: the Armory was full." % CHEST_CONFIG.sale_value(piece.tier(), piece.rarity) if sold
			else "\nIn the Armory.",
			"\nBetter than what you wear: press Equip best in the Armory." if up else ""])
		if sold:
			t.modulate = Color(1, 1, 1, 0.45)
		grid.add_child(t)
	for k in loot.jewels.size():
		if loot.jewels[k] > 0:
			var t := ItemTile.of_jewel(k, loot.jewels[k], "", JEWEL_TILE)
			_note(t, "%s x%d" % [JEWEL_NAMES[k], loot.jewels[k]])
			grid.add_child(t)
	_column.add_child(_focus)
	_goods_row(loot.cart)
	var gold := "%d gold" % result.gold
	if not result.sold.is_empty():
		gold += " (%d from %d sold piece%s)" % [result.gold - loot.gold, result.sold.size(),
			"" if result.sold.size() == 1 else "s"]
	_text("Gold: " + gold, STYLE.grace)
	var words := "Experience: +%d" % xp
	if levels > 0:
		words += "   Level up! %d new level%s: visit the Trainer." % [levels, "" if levels == 1 else "s"]
	_text(words, STYLE.grace_pale)
	if note != "":
		_text(note, STYLE.bone)
	if lesson != "":
		_text("Lesson: " + lesson, STYLE.grace)
	var done := _button("Continue", func(): close())
	# Focus starts on Continue, so Interact (P / Enter / A) leaves right away;
	# up reaches the tiles, whose names show on the focus line.
	done.grab_focus()
	done.focus_entered.connect(func(): _focus.text = "")


## The cart of goods the run brings home to the Kingdom, as icons with numbers (nothing when it carries none).
func _goods_row(cart: Dictionary) -> void:
	if cart.is_empty():
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	for good in CastleConfig.GOODS:
		var n := int(cart.get(str(good), 0))
		if n <= 0:
			continue
		var icon := TextureRect.new()
		icon.texture = GoodIcons.texture(good)
		icon.custom_minimum_size = Vector2(24, 24)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var label := Label.new()
		label.text = "+%d" % n
		label.add_theme_color_override("font_color", STYLE.grace_pale)
		var pair := HBoxContainer.new()
		pair.add_theme_constant_override("separation", 4)
		pair.add_child(icon)
		pair.add_child(label)
		row.add_child(pair)
	_column.add_child(row)


func _note(tile: ItemTile, text: String) -> void:
	tile.set_meta("note", text)
	tile.tooltip_text = text.get_slice("\n", 0)
	tile.focus_entered.connect(func(): _focus.text = text)


func close() -> void:
	visible = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
