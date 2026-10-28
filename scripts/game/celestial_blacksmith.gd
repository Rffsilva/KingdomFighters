extends "res://scripts/game/gem_smith.gd"
## The Celestial Blacksmith, the NPC at his own counter in the castle courtyard,
## east of the Gemsmith: he raises upgrade levels with jewels from the account's
## pouch (docs/design/equipment-and-loot.md, Gear tiers, rarity and gear
## level). One page, built on the Gemsmith's menu: every piece (the
## character's worn pieces and the Armory's); picking one shows the jewel its next
## upgrade level takes, the chance and what a failure does; from +10 more jewels
## of any kind can be added to raise the chance, and a try that can fail asks
## for a second press. Pieces and jewels are icon tiles (see the Gemsmith).
## Every change is saved at once.
## Gamepad: D-pad or left stick, A to pick, Start closes, B steps back. Keyboard:
## arrows or WASD, Enter, Esc. Touch: tap.

const MERGE: MergeTable = preload("res://data/loot/merge_table.tres")
## The tabs (Tab is the Gemsmith's own).
const UPGRADE_TAB := 0
const MERGE_TAB := 1

var forge: GearUpgrade
var merger: GearMerge
## The Merge group picked (base file and rarity, "" for none).
var merge_key := ""
## The extra jewels (by kind) added to the picked piece's next try, and the
## dice of the tries (tests seed it).
var extras: Array[int] = [0, 0, 0]
var rng := RandomNumberGenerator.new()


func tab_names() -> Array:
	return ["Upgrade", "Merge"]


func _make_shops() -> void:
	super()
	forge = GearUpgrade.new(JEWELS, account)
	merger = GearMerge.new(MERGE, account)
	merge_key = ""
	rng.randomize()


func show_tab(t: Tab) -> void:
	extras = [0, 0, 0]
	merge_key = ""
	super(t)


func _select(piece) -> void:
	extras = [0, 0, 0]
	super(piece)


func _title_text() -> String:
	return "Celestial Blacksmith: %s" % sheet.name


func _fill_tab() -> Button:
	if tab == MERGE_TAB:
		var picked := _merge_list()
		_merge_detail()
		return picked
	var first := _upgrade_list()
	_upgrade_detail()
	return first


func _hint() -> String:
	if tab == MERGE_TAB:
		return "%d equal pieces of the Armory make 1 piece one rarity up (Normal to Uncommon to Rare), +0 with empty gem slots. The gems come back to your pouch; the upgrade levels are lost." % MERGE.pieces_needed
	return ("Each upgrade level is worth %d%% more of everything the piece gives. Jewels of Power raise it to +%d, "
		+ "Jewels of Chance to +%d (a failure goes back to +%d), Jewels of Chaos to +%d (a failure destroys it).") % [
		JEWELS.percent_per_level, JEWELS.intensity_until_level, JEWELS.extra_jewels_from_level - 1,
		JEWELS.fail_to[JEWELS.intensity_until_level], JEWELS.max_level]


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
		return "the piece is destroyed and its gems are lost"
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
	if list.is_empty():
		_small(_list, "No gear yet. Keep the dungeon's chests.")
	return _piece_grid(_list, list, func(piece): return "%s\n%s\n%s" % [piece_title(piece), next_step_text(piece), _where(piece)],
		func(piece): _select(piece))


func _upgrade_detail() -> void:
	_small(_detail, "Jewels in the Armory:")
	_jewel_tiles(_detail)
	if selected == null or selected not in all_pieces():
		selected = null
		_small(_detail, "Pick a piece on the left.")
		return
	var piece = selected
	var worth := "At +%d it is worth %d%% of what it gives at +0." % [piece.gear_level,
		JEWELS.level_percent(piece.gear_level)]
	_piece_header(piece, _damage_change(piece) if piece is WeaponData else worth, 64, false)
	var kind := forge.next_jewel(piece)
	if kind < 0:
		_small(_detail, "It is at the top upgrade level.")
		return
	var odds := forge.chance(piece, extras)
	var next_jewel := ItemIcon.new()
	next_jewel.custom_minimum_size = Vector2(36, 36)
	next_jewel.set_jewel(kind)
	var cost := HBoxContainer.new()
	cost.add_theme_constant_override("separation", 8)
	_detail.add_child(cost)
	cost.add_child(next_jewel)
	var cost_label := Label.new()
	cost_label.text = "+%d takes 1 %s (%d in the Armory)" % [piece.gear_level + 1, JEWEL_NAMES[kind], account.jewels[kind]]
	cost_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cost.add_child(cost_label)
	var gauge := OddsGauge.new()
	var to := JEWELS.failed_level(piece.gear_level)
	gauge.set_odds(odds, OddsGauge.Fail.DESTROYED if to < 0 else OddsGauge.Fail.STAYS if to == piece.gear_level else OddsGauge.Fail.DROPS, to)
	_detail.add_child(gauge)
	if odds < 100:
		_small(_detail, "On a failure %s." % failure_text(piece))
	if JEWELS.takes_extras(piece.gear_level):
		_small(_detail, "Add jewels, up to %d%%: %s" % [JEWELS.max_success_percent, ", ".join(range(JEWEL_NAMES.size()).map(
			func(k): return "%s +%d%%" % [JEWEL_NAMES[k].trim_prefix("Jewel of "), JEWELS.extra_jewel_percent[k]]))])
		var extra_row := HBoxContainer.new()
		extra_row.add_theme_constant_override("separation", 14)
		_detail.add_child(extra_row)
		for k in JEWEL_NAMES.size():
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
	var r := forge.can_upgrade(piece, extras)
	var text := "Upgrade to +%d   %d%%" % [piece.gear_level + 1, odds]
	var warning := "Really? On a failure %s. Press again to try." % failure_text(piece)
	if JEWELS.failed_level(piece.gear_level) < 0:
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
	return ""


## Tries the next upgrade level of `piece` with the extras added, rolling `roll`
## (0 to 99; a random one when negative). The character's own shared piece
## becomes its own copy first; a destroyed piece is taken off and removed.
func upgrade(piece, roll := -1) -> GearUpgrade.Result:
	if forge.can_upgrade(piece, extras) != GearUpgrade.Result.OK:
		var why := forge.can_upgrade(piece, extras)
		message = _upgrade_why(why)
		if visible:
			_refresh(false)
		return why
	piece = _own_level_copy(piece)
	var name := piece_name(piece)
	var r := forge.upgrade(piece, extras, roll if roll >= 0 else rng.randi_range(0, 99))
	extras = [0, 0, 0]
	selected = piece
	match r:
		GearUpgrade.Result.UPGRADED:
			message = "Success: %s is now +%d." % [name, piece.gear_level]
		GearUpgrade.Result.FAILED:
			message = "The jewel failed: %s is +%d." % [name, piece.gear_level]
		GearUpgrade.Result.DESTROYED:
			if place_of(piece) == Place.ACCOUNT:
				account.pieces.erase(piece)
			else:
				_unequip(piece)
				sheet.owned.erase(piece)
			selected = null
			message = "The Jewel of Chaos failed: %s was destroyed, its gems with it." % name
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
	var now := WeaponReadout.attack_damages(piece, stats, rules, _partner_of(piece))
	if forge.next_jewel(piece) < 0:
		return "+%d: damage (Light/Medium/Heavy) %s" % [piece.gear_level, now]
	return "+%d: damage (L/M/H) %s, +%d: %s" % [piece.gear_level, now, up.gear_level,
		WeaponReadout.attack_damages(up, stats, rules, _partner_of(piece))]


# --- Merge ---

func _rarity_name(rarity: int) -> String:
	return RARITY_NAMES[clampi(rarity, 0, RARITY_NAMES.size() - 1)]


func _group_key(group: Array) -> String:
	return "%s#%d" % [GearMerge.base_key(group[0]), group[0].rarity]


func _picked_group() -> Array:
	for group in merger.groups():
		if _group_key(group) == merge_key:
			return group
	return []


## One tile per base and rarity in the Armory, its count on it.
func _merge_list() -> Button:
	var groups := merger.groups()
	if groups.is_empty():
		_small(_list, "Nothing to merge. Keep the dungeon's chests.")
	var grid := _grid(_list, PIECE_COLUMNS)
	var first: Button = null
	for group in groups:
		var piece: LootItem = group[0]
		var enough: bool = group.size() >= MERGE.pieces_needed
		var text := "%s  (tier %d, %s)\n%d in the Armory%s" % [piece_name(piece), piece_tier(piece), _rarity_name(piece.rarity),
			group.size(), "" if enough else ", needs %d" % MERGE.pieces_needed]
		var key := _group_key(group)
		var t := _tile(grid, ItemTile.of(piece, 0, "", PIECE_TILE), text, func(): _pick_group(key))
		t.icon_view.set_count(group.size())
		t.icon_view.ghost = not enough
		t.set_meta("key", "merge:" + key)
		t.icon_view.selected = key == merge_key
		if key == merge_key or first == null:
			first = t
	return first


func _pick_group(key: String) -> void:
	merge_key = key
	pending = ""
	message = ""
	_refresh(false)


## The picked group: the pieces given up, an arrow and the piece made.
func _merge_detail() -> void:
	var group := _picked_group()
	if group.is_empty():
		merge_key = ""
		_small(_detail, "Pick a piece on the left.")
		return
	var used := merger.chosen(group)
	var made := merger.preview(group)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_detail.add_child(row)
	for piece in used:
		var t := ItemTile.of(piece, 0, piece_title(piece), 64)
		row.add_child(t)
	var arrow := Label.new()
	arrow.text = " > "
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(arrow)
	row.add_child(ItemTile.of(made, 0, "%s, %s" % [piece_name(made), _rarity_name(made.rarity)], 84))
	_small(_detail, "%s: %s to %s, +0, %d gem slots." % [piece_name(made), _rarity_name(made.rarity - 1),
		_rarity_name(made.rarity), GEMS.slots(made.rarity)])
	var enough := merger.can_merge(group) == GearMerge.Result.OK
	if not enough:
		_small(_detail, "Needs %d equal pieces, the Armory has %d." % [MERGE.pieces_needed, group.size()])
	var lost := _merge_losses(used)
	if lost != "":
		_small(_detail, lost)
	var asking := pending == "merge" and _merge_levels(used) > 0
	var b := _button(_detail, ("Really? " + lost + " Press again.") if asking else "Merge %d into 1 %s" % [
		MERGE.pieces_needed, _rarity_name(made.rarity)], func(): _press_merge())
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.disabled = not enough
	if asking:
		b.add_theme_color_override("font_color", STYLE.health)


## What giving up `used` costs: its upgrade levels (gems return), or "".
func _merge_losses(used: Array) -> String:
	var levels := 0
	var gems := 0
	for piece in used:
		levels += piece.gear_level
		gems += piece.gems.size()
	var parts := PackedStringArray()
	if levels > 0:
		parts.append("%d upgrade levels are lost." % levels)
	if gems > 0:
		parts.append("%d gems return to your pouch." % gems)
	return " ".join(parts)


## The upgrade levels `used` would lose.
func _merge_levels(used: Array) -> int:
	var levels := 0
	for piece in used:
		levels += piece.gear_level
	return levels


func _press_merge() -> void:
	var group := _picked_group()
	if group.is_empty():
		return
	if _merge_levels(merger.chosen(group)) > 0 and pending != "merge":
		pending = "merge"
		message = ""
		_refresh(false)
		return
	pending = ""
	merge(group)


## Merges `group` (pieces of one base and rarity in the Armory) and saves.
func merge(group: Array) -> GearMerge.Result:
	var name := piece_name(group[0]) if not group.is_empty() else ""
	var r := merger.merge(group)
	if r.result == GearMerge.Result.OK:
		message = "%s is now %s." % [name, _rarity_name(r.piece.rarity)]
		_save()
	elif r.result == GearMerge.Result.NOT_ENOUGH:
		message = "Needs %d equal pieces." % MERGE.pieces_needed
	if visible:
		_refresh(false)
	return r.result
