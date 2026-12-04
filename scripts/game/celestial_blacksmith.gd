extends "res://scripts/game/gear_menu.gd"
## The Celestial Blacksmith, the NPC at his own counter in the castle courtyard,
## west of the forge: he raises upgrade levels with jewels from the account's
## pouch (docs/design/equipment-and-loot.md, Gear tiers, rarity and gear
## level). One page, built on gear_menu.gd: every piece (the
## character's worn pieces and the Armory's); picking one shows the jewel its next
## upgrade level takes, the chance and what a failure does; from +10 more jewels
## of any kind can be added to raise the chance, and a try that can fail asks
## for a second press. Pieces and jewels are icon tiles (see gear_menu.gd).
## Every change is saved at once.
## Gamepad: D-pad or left stick, A to pick, Start closes, B steps back. Keyboard:
## arrows or WASD, Enter, Esc. Touch: tap.

## The one tab (Tab is gear_menu.gd's own).
const UPGRADE_TAB := 0
const ATTRIBUTE_TAB := 1
const RECUT_TAB := 2

var forge: GearUpgrade
var craft: GearCraft
var recutter: GearRecut
## The Kingdom's tempered steel (Trades step 4): the device's own Kingdom, or the server's Online (TradeDesk).
var desk: TradeDesk
## The extra jewels (by kind) added to the picked piece's next try, and the
## dice of the tries (tests seed it).
var extras: Array[int] = [0, 0, 0]
## Whether the next try pays the insurance (JewelTable.insurance_gold): a failure then keeps the piece.
var insured := false
var rng := RandomNumberGenerator.new()


func tab_names() -> Array:
	return ["Upgrade", "Attributes", "Recut"]


func _make_shops() -> void:
	super()
	forge = GearUpgrade.new(JEWELS, account)
	forge.ranks = KingdomDues.my_ranks(account)
	craft = GearCraft.new(account)
	recutter = GearRecut.new(account)
	desk = TradeDesk.current()
	desk.account_path = account_path
	if desk.is_online():
		desk.refresh(func(): if visible: _refresh(false))
	rng.randomize()


func show_tab(t: Tab) -> void:
	extras = [0, 0, 0]
	super(t)


func _select(piece) -> void:
	extras = [0, 0, 0]
	insured = false
	super(piece)


func help_topic_name() -> StringName:
	return &"gear_levels"


func _title_text() -> String:
	return "Celestial Blacksmith"


func _fill_tab() -> Button:
	if tab == RECUT_TAB:
		var chosen := _recut_list()
		_recut_detail()
		return chosen
	if tab == ATTRIBUTE_TAB:
		var picked := _attribute_list()
		_attribute_detail()
		return picked
	var first := _upgrade_list()
	_upgrade_detail()
	return first


func _hint() -> String:
	if tab == RECUT_TAB:
		return "Recut: another cut of the same class for %d gold a tier, or free with a tempered steel from the forge. Attributes, rarity and level stay." % GearRecut.TABLE.recut_gold_per_tier
	if tab == ATTRIBUTE_TAB:
		return "Jewel of Upgrade: adds an attribute, raises the rarity. Jewel of Shuffle: rerolls one attribute."
	return "+%d%% a level. From +%d a failure can destroy the piece, unless insured." % [
		JEWELS.percent_per_level, JEWELS.extra_jewels_from_level]


## Every piece: the character's worn ones, then the Armory's.
func all_pieces() -> Array:
	var out: Array = []
	out.append_array(sheet.owned)
	out.append_array(account.pieces)
	return out


## What a try at `piece`'s next level does on a failure.
func failure_text(piece) -> String:
	var to := JEWELS.failed_level(piece.gear_level)
	if to < 0:
		return "the piece is destroyed"
	if to == piece.gear_level:
		return "it stays +%d" % to
	return "it goes back to +%d" % to


## "Next: +4 with a Jewel of Power, 100%", or that it is at the top.
func next_step_text(piece) -> String:
	var kind := forge.next_jewel(piece)
	if kind < 0:
		return "At the top: +%d" % piece.gear_level
	var none: Array[int] = []
	return "Next: +%d with a %s, %d%%" % [piece.gear_level + 1, JEWEL_NAMES[kind], forge.chance(piece, extras if piece == selected else none)]


func _upgrade_list() -> Button:
	var list := all_pieces()
	# The jewel pouch: what the upgrades are paid with (it left the Armory).
	_jewel_tiles(_list)
	if list.is_empty():
		_small(_list, "No gear yet. Keep the dungeon's chests.")
	return _piece_grid(_list, list, func(piece): return "%s\n%s\n%s" % [piece_title(piece), next_step_text(piece), _where(piece)],
		func(piece): _select(piece))


## The picked piece one upgrade level up (a copy), or null at the top.
func piece_after(piece) -> Resource:
	if forge.next_jewel(piece) < 0:
		return null
	var base = piece.to_instance() if piece is LootItem else piece
	var up: Resource = base.duplicate()
	up.gear_level += 1
	return up


## "Fails: back to +6", "Fails: the piece is destroyed", "Fails: stays +9", for the line under the chance.
func failure_line(piece) -> String:
	return "Fails: %s" % failure_text(piece)


func _upgrade_detail() -> void:
	if selected == null or selected not in all_pieces():
		selected = null
		_small(_detail, "Pick a piece on the left.")
		return
	var piece = selected
	var up := piece_after(piece)
	var stats := sheet.fighter_stats()
	var card := CompareCard.new()
	card.name = "UpgradeCard"
	card.set_compact()
	_detail.add_child(card)
	if up == null:
		card.show_plain(piece, stats, "It is at the top upgrade level.", false, rules)
		return
	# Now -> after: the same number rows as the Armory's card, the piece at +N against +N+1.
	var base = piece.to_instance() if piece is LootItem else piece
	card.show_gear(up, base, stats, stats, "", false, rules, false)
	var kind := forge.next_jewel(piece)
	var odds := forge.chance(piece, extras)
	var chance := HBoxContainer.new()
	chance.name = "Chance"
	chance.add_theme_constant_override("separation", 14)
	_detail.add_child(chance)
	var big := Label.new()
	big.name = "ChancePercent"
	big.text = "%d%%" % odds
	big.add_theme_font_size_override("font_size", 40)
	big.add_theme_color_override("font_color", STYLE.stamina if odds >= 100 else STYLE.grace_pale if odds >= 50 else STYLE.health)
	chance.add_child(big)
	var words := VBoxContainer.new()
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chance.add_child(words)
	var cost := HBoxContainer.new()
	cost.add_theme_constant_override("separation", 6)
	words.add_child(cost)
	var next_jewel := ItemTile.of_jewel(kind, account.jewels[kind], "%s: %d in the Armory" % [JEWEL_NAMES[kind], account.jewels[kind]], 44)
	next_jewel.focus_mode = Control.FOCUS_NONE
	next_jewel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cost.add_child(next_jewel)
	var cost_label := Label.new()
	cost_label.text = "+%d: 1 %s" % [piece.gear_level + 1, JEWEL_NAMES[kind]]
	cost_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cost.add_child(cost_label)
	_small(words, failure_line(piece) if odds < 100 else "It cannot fail.")
	if JEWELS.takes_extras(piece.gear_level):
		_small(_detail, "Add jewels, up to %d%%: %s" % [JEWELS.max_success_percent, ", ".join(range(JEWELS.extra_jewel_percent.size()).map(
			func(k): return "%s +%d%%" % [JEWEL_NAMES[k].trim_prefix("Jewel of "), JEWELS.extra_jewel_percent[k]]))])
		var extra_row := HBoxContainer.new()
		extra_row.add_theme_constant_override("separation", 14)
		_detail.add_child(extra_row)
		for k in JEWELS.extra_jewel_percent.size():
			var group := HBoxContainer.new()
			group.add_theme_constant_override("separation", 4)
			extra_row.add_child(group)
			var jewel := ItemIcon.new()
			jewel.custom_minimum_size = Vector2(40, 44)
			jewel.set_jewel(k)
			jewel.set_count(extras[k])
			jewel.tooltip_text = "%s: +%d%% each" % [JEWEL_NAMES[k], JEWELS.extra_jewel_percent[k]]
			group.add_child(jewel)
			var less := _button(group, " - ", func(): add_extra(k, -1))
			less.disabled = extras[k] == 0
			var more := _button(group, " + ", func(): add_extra(k, 1))
			var with_more := extras.duplicate()
			with_more[k] += 1
			more.disabled = forge.can_upgrade(piece, with_more) != GearUpgrade.Result.OK \
				or forge.chance(piece, extras) >= JEWELS.max_success_percent
	var premium := forge.insurance_cost(piece)
	if premium > 0:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_detail.add_child(row)
		var coin := TextureRect.new()
		coin.texture = ItemIcons.gold_texture()
		coin.custom_minimum_size = Vector2(30, 30)
		coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(coin)
		var insure := CheckBox.new()
		insure.text = "Insure for %d gold: a failure keeps the piece" % premium
		insure.button_pressed = insured
		insure.toggled.connect(func(on: bool): set_insured(on))
		insure.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(insure)
		if account.gold < premium:
			insured = false
			insure.set_pressed_no_signal(false)
			insure.disabled = true
			insure.text = "Insure for %d gold (you have %d)" % [premium, account.gold]
	var r := forge.can_upgrade(piece, extras, insured)
	var text := "Upgrade to +%d   %d%%" % [piece.gear_level + 1, odds]
	var warning := "Really? On a failure %s. Press again to try." % failure_text(piece)
	if premium > 0 and insured:
		text += "   insured"
		warning = "On a failure (%d%%) the jewels and the %d gold are spent and the piece stays +%d. Press again to try." % [100 - odds, premium, piece.gear_level]
	elif JEWELS.failed_level(piece.gear_level) < 0:
		warning = "WARNING: on a failure (%d%%) %s. Press again to try." % [100 - odds, failure_text(piece)]
	if odds >= 100:
		var b := _button(_detail, text, func(): upgrade(selected))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = r != GearUpgrade.Result.OK
		if r != GearUpgrade.Result.OK:
			b.text += "\n" + _upgrade_why(r)
	else:
		_confirm_upgrade(text, warning, r)


## The Upgrade button when a try can fail: the first press shows `warning`.
func _confirm_upgrade(text: String, warning: String, r: GearUpgrade.Result) -> void:
	var asking := pending == "upgrade"
	var b := _button(_detail, warning if asking else text, func(): _press_upgrade())
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.disabled = r != GearUpgrade.Result.OK
	if asking:
		b.add_theme_color_override("font_color", STYLE.health)
	if r != GearUpgrade.Result.OK:
		b.text += "\n" + _upgrade_why(r)


func _press_upgrade() -> void:
	if pending != "upgrade":
		pending = "upgrade"
		message = ""
		_refresh(false)
		return
	pending = ""
	upgrade(selected)


## Turns the insurance of the next try on or off.
func set_insured(on: bool) -> void:
	insured = on and selected != null and forge.insurance_cost(selected) > 0 and account.gold >= forge.insurance_cost(selected)
	pending = ""
	if visible:
		_refresh(false)


## Changes the extra jewels of kind `k` on the next try by `by`.
func add_extra(k: int, by: int) -> void:
	var next := extras.duplicate()
	next[k] = maxi(next[k] + by, 0)
	if by > 0 and (selected == null or forge.can_upgrade(selected, next) != GearUpgrade.Result.OK):
		return
	extras = next
	pending = ""
	if visible:
		_refresh(false)


func _upgrade_why(r: GearUpgrade.Result) -> String:
	match r:
		GearUpgrade.Result.MAXED:
			return "It is at the top upgrade level."
		GearUpgrade.Result.NO_JEWEL:
			return "No such jewel in the Armory."
		GearUpgrade.Result.NO_EXTRA:
			return "Not enough jewels for the extras."
		GearUpgrade.Result.NO_GOLD:
			return "Not enough gold for the insurance."
	return ""


## Tries the next upgrade level of `piece` with the extras added, rolling `roll`
## (0 to 99; a random one when negative). The character's own shared piece
## becomes its own copy first; a destroyed piece is taken off and removed.
func upgrade(piece, roll := -1) -> GearUpgrade.Result:
	if forge.can_upgrade(piece, extras, insured) != GearUpgrade.Result.OK:
		var why := forge.can_upgrade(piece, extras, insured)
		message = _upgrade_why(why)
		if visible:
			_refresh(false)
		return why
	piece = _own_level_copy(piece)
	var name := piece_name(piece)
	var r := forge.upgrade(piece, extras, roll if roll >= 0 else rng.randi_range(0, 99), insured)
	extras = [0, 0, 0]
	insured = false
	selected = piece
	match r:
		GearUpgrade.Result.UPGRADED:
			message = "Success: %s is now +%d." % [name, piece.gear_level]
			sheet.bump_quest("upgrades_done")
			SoundPlayer.sfx(&"gem_upgrade")
		GearUpgrade.Result.FAILED:
			message = "The jewel failed: %s is +%d." % [name, piece.gear_level]
			sheet.note_quest("upgrade_failed")
			SoundPlayer.sfx(&"gem_upgrade_fail")
		GearUpgrade.Result.SAVED:
			message = "The Jewel of Chaos failed, and the insurance paid: %s is still +%d." % [name, piece.gear_level]
			sheet.note_quest("upgrade_failed")
			SoundPlayer.sfx(&"gem_upgrade_fail")
		GearUpgrade.Result.DESTROYED:
			if place_of(piece) == Place.ACCOUNT:
				account.pieces.erase(piece)
			else:
				_unequip(piece)
				sheet.owned.erase(piece)
			selected = null
			message = "The Jewel of Chaos failed: %s was destroyed." % name
			SoundPlayer.sfx(&"gem_destroyed")
	_save()
	if visible:
		_refresh(false)
	return r


## A character's piece that is still the shared data turns into its own copy,
## so its upgrade level isn't everyone's.
func _own_level_copy(piece):
	if piece is LootItem or GearInstance.is_instance(piece):
		return piece
	var copy: Resource = GearInstance.own(piece)
	sheet.replace_item(piece, copy)
	return copy


## "Damage L/M/H 25/40/60, 26/42/62 at +11" for a weapon: its Light, Medium and
## Heavy damage now and one upgrade level up (WeaponReadout, the character's own numbers).
func _damage_change(piece) -> String:
	var up: WeaponData = piece.duplicate()
	up.gear_level += 1
	var stats := sheet.fighter_stats()
	var now := WeaponReadout.attack_damages(piece, stats, rules)
	if forge.next_jewel(piece) < 0:
		return "+%d: damage (Light/Medium/Heavy) %s" % [piece.gear_level, now]
	return "+%d: damage (L/M/H) %s, +%d: %s" % [piece.gear_level, now, up.gear_level,
		WeaponReadout.attack_damages(up, stats, rules)]


# --- Attributes: the Jewels of Upgrade and Shuffle ---

func _attribute_list() -> Button:
	var list := all_pieces()
	if list.is_empty():
		_small(_list, "No gear yet. Keep the dungeon's chests.")
	return _piece_grid(_list, list, func(piece): return "%s\n%s\n%s" % [piece_title(piece), slot_text(piece), _where(piece)],
		func(piece): _select(piece))


func _attribute_detail() -> void:
	_small(_detail, "Jewels in the Armory:")
	_jewel_tiles(_detail)
	if selected == null or selected not in all_pieces():
		selected = null
		_small(_detail, "Pick a piece on the left.")
		return
	var piece = selected
	_piece_header(piece, "", 64, false)
	var up := craft.can_upgrade(piece)
	var text := "Jewel of Upgrade: add an attribute, %s" % ("make it %s" % RARITY_NAMES[mini(piece.rarity + 1, 2)] if piece.rarity < 2 else "Rare can't take it")
	var b := _button(_detail, text, func(): add_attribute(selected))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.disabled = up != GearCraft.Result.OK
	if up != GearCraft.Result.OK:
		b.text += "\n" + _craft_why(up)
	if piece.attributes.is_empty():
		_small(_detail, "No attributes to shuffle.")
	for i in piece.attributes.size():
		var sh := craft.can_shuffle(piece, i)
		var s := _button(_detail, "Jewel of Shuffle: reroll  %s" % AttributeChips.value_of_code(piece.attributes[i]), func(): shuffle_attribute(selected, i))
		AttributeChips.icon_button(s, piece.attributes[i])
		s.alignment = HORIZONTAL_ALIGNMENT_LEFT
		s.disabled = sh != GearCraft.Result.OK
		if sh != GearCraft.Result.OK:
			s.text += "\n" + _craft_why(sh)


func _craft_why(r: GearCraft.Result) -> String:
	match r:
		GearCraft.Result.NO_JEWEL:
			return "No such jewel in the Armory."
		GearCraft.Result.MAXED:
			return "It is already Rare."
		GearCraft.Result.NO_ROOM:
			return "No attribute left to roll."
	return ""


## Adds a random attribute to `piece` and raises its rarity (Jewel of Upgrade).
func add_attribute(piece, seed_value := -1) -> GearCraft.Result:
	if craft.can_upgrade(piece) != GearCraft.Result.OK:
		var why := craft.can_upgrade(piece)
		message = _craft_why(why)
		if visible:
			_refresh(false)
		return why
	piece = _own_level_copy(piece)
	var r := craft.upgrade(piece, seed_value if seed_value >= 0 else rng.randi())
	selected = piece
	message = "%s is now %s, with %s." % [piece_name(piece), RARITY_NAMES[clampi(piece.rarity, 0, 2)], AttributeChips.words_of_code(piece.attributes[piece.attributes.size() - 1])]
	SoundPlayer.sfx(&"gem_upgrade")
	_save()
	if visible:
		_refresh(false)
	return r


## Rerolls attribute `index` of `piece` into a new random one (Jewel of Shuffle).
func shuffle_attribute(piece, index: int, seed_value := -1) -> GearCraft.Result:
	if craft.can_shuffle(piece, index) != GearCraft.Result.OK:
		var why := craft.can_shuffle(piece, index)
		message = _craft_why(why)
		if visible:
			_refresh(false)
		return why
	piece = _own_level_copy(piece)
	var was: String = AttributeChips.words_of_code(piece.attributes[index])
	var r := craft.shuffle(piece, index, seed_value if seed_value >= 0 else rng.randi())
	selected = piece
	message = "%s became %s." % [was, AttributeChips.words_of_code(piece.attributes[index])]
	SoundPlayer.sfx(&"jewel_shuffle")
	_save()
	if visible:
		_refresh(false)
	return r


# --- Recut: another cut of the piece's class ---

## The pieces that have a cut (armor), the character's then the Armory's.
func recut_pieces() -> Array:
	return all_pieces().filter(func(piece): return GearRecut.archetype_of(piece) != &"")


func _recut_list() -> Button:
	var list := recut_pieces()
	if list.is_empty():
		_small(_list, "No armor with a cut yet. Keep the dungeon's chests.")
	return _piece_grid(_list, list, func(piece): return "%s\n%s\n%s" % [piece_title(piece), _cut_line(piece), _where(piece)],
		func(piece): _select(piece))


## "Shepherd: Healing +4.0%, Mana +2.0%" for the cut the piece has.
func _cut_line(piece) -> String:
	var c := CutView.cut_of(piece)
	return "" if c == null else "%s: %s" % [CutView.chip_name(c), CutView.lines_text(piece)]


## `piece` as it would be with cut `id` (a copy, for the numbers on the buttons).
func piece_with_cut(piece, id: StringName) -> ArmorData:
	var copy: ArmorData = (piece.to_instance() if piece is LootItem else piece).duplicate()
	copy.cut = id
	return copy


func _recut_detail() -> void:
	if selected == null or selected not in recut_pieces():
		selected = null
		_small(_detail, "Pick a piece on the left.")
		return
	var piece = selected
	_piece_header(piece, "", 64, false)
	var cost := GearRecut.cost(piece)
	var steel := steel_count()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_detail.add_child(row)
	if steel > 0:
		row.add_child(_steel_icon(steel > 0))
	else:
		var coin := TextureRect.new()
		coin.texture = ItemIcons.gold_texture()
		coin.custom_minimum_size = Vector2(30, 30)
		coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(coin)
	var price := Label.new()
	price.name = "RecutCost"
	price.text = "Free: 1 tempered steel" if steel > 0 else "%d  (you have %d)" % [cost, account.gold]
	price.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(price)
	var stock := HBoxContainer.new()
	stock.add_theme_constant_override("separation", 8)
	_detail.add_child(stock)
	stock.add_child(_steel_icon(steel > 0))
	var count := Label.new()
	count.name = "RecutSteel"
	count.text = "Tempered steel: %d" % steel
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stock.add_child(count)
	if GearRecut.is_unique(piece):
		_small(_detail, "A unique keeps its cut.")
		return
	for c in GearRecut.options(piece):
		var r := recutter.can_recut(piece, c.id, steel > 0)
		var text := "%s: %s" % [CutView.chip_name(c), CutView.lines_text(piece_with_cut(piece, c.id))]
		var sentence := c.two_text()
		if sentence != "":
			text += "\n2 pieces: %s" % sentence
		if r == GearRecut.Result.SAME:
			text += "\nThe cut it has"
		elif r != GearRecut.Result.OK:
			text += "\n" + recut_why(r)
		var b := _button(_detail, text, func(): recut(selected, c.id))
		b.name = "Cut_%s" % c.id
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_color_override("font_color", CutView.chip_color(c))
		b.disabled = r != GearRecut.Result.OK


## The Kingdom's tempered steel waiting (the device's own Kingdom, or the server's last answer Online).
func steel_count() -> int:
	if desk != null and desk.is_online():
		return desk.steel()
	return account.realm.tempered


func _steel_icon(lit: bool) -> Control:
	var art := Control.new()
	art.custom_minimum_size = Vector2(30, 30)
	art.draw.connect(func(): WorkMode.draw_steel(art, Vector2(15, 16), lit, STYLE))
	return art


func recut_why(r: GearRecut.Result) -> String:
	match r:
		GearRecut.Result.NO_GOLD:
			return "Not enough gold."
		GearRecut.Result.SAME:
			return "It has that cut already."
		GearRecut.Result.UNIQUE:
			return "A unique keeps its cut."
		GearRecut.Result.NO_CUT:
			return "This piece has no cut."
		GearRecut.Result.NOT_YOUR_CLASS:
			return "Not a cut of this class."
	return ""


## Gives `piece` the cut `id`; the character's own shared piece becomes its own copy first. With tempered steel in the
## Kingdom it is free: one steel is spent and no gold (the device takes it from its Kingdom; Online the server's
## `realm_temper_use` takes it first and, if it answers none, nothing is recut and the gold button shows again). Saved at once.
func recut(piece, id: StringName) -> GearRecut.Result:
	var with_steel := steel_count() > 0
	var why := recutter.can_recut(piece, id, with_steel)
	if why != GearRecut.Result.OK:
		message = recut_why(why)
		if visible:
			_refresh(false)
		return why
	if with_steel and desk.is_online():
		desk.use_steel(func(ok: bool):
			if ok:
				_finish_recut(piece, id, true)
			else:
				message = "No tempered steel left. The price is gold now."
				if visible:
					_refresh(false))
		return GearRecut.Result.OK
	if with_steel:
		account.realm.use_tempered()
	return _finish_recut(piece, id, with_steel)


func _finish_recut(piece, id: StringName, free: bool) -> GearRecut.Result:
	piece = _own_level_copy(piece)
	var r := recutter.recut(piece, id, free)
	selected = piece
	message = "%s is now a %s cut%s." % [piece_name(piece), CutView.chip_name(CutView.TABLE.of(id)), " (free, with tempered steel)" if free else ""]
	SoundPlayer.sfx(&"gem_upgrade")
	_save()
	if visible:
		_refresh(false)
	return r
