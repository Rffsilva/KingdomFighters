extends SceneTree
## Headless tests for the view of gear cuts (docs/content/gear-cuts-spec.md, bundle B): the compare card's cut chip
## and numbers, the set bonuses a swap gains or loses, the Character panel's rows, the Recut rule and the Blacksmith's
## Recut tab, Equip best's tie rule. Run with:
##   godot --headless --path . --script res://tests/test_cut_menus.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const Blacksmith := preload("res://scripts/game/celestial_blacksmith.gd")
const BARBARIAN: ArchetypeData = preload("res://data/archetypes/barbarian.tres")
const TEST_ROSTER := "user://test_cut_menus_roster.json"
const TEST_ACCOUNT := "user://test_cut_menus_account.json"

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_chip_and_lines,
		test_compare_numbers_with_a_cut_swap,
		test_set_bonus_gained_and_lost,
		test_character_rows,
		test_recut_rule,
		test_blacksmith_recut_tab,
		test_equip_best_tie_rule,
		test_equip_best_keeps_defense,
		test_chest_reveal_note,
	]
	for t in tests:
		_current = t.get_method()
		await t.call()
	DirAccess.remove_absolute(TEST_ACCOUNT)
	DirAccess.remove_absolute(TEST_ROSTER)
	if _failures.is_empty():
		print("test_cut_menus: all %d tests passed." % tests.size())
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


# --- Helpers ---

## The pool's armor piece of `archetype` at `tier` and `slot`, owned, with `cut` ("" = the default one).
func _piece(archetype: StringName, tier: int, slot: int, cut: StringName = &"", level := 0, rarity := 0) -> ArmorData:
	for p in POOL.entry_of(archetype).armor:
		if p.tier == tier and p.slot == slot:
			return GearInstance.make(p, rarity, [] as Array[int], level, cut)
	return null


## A fighter wearing `pieces` (helm, gloves, chest, pants), every stat high enough.
func _stats(pieces: Array) -> FighterStats:
	var s: FighterStats = PLAYER.duplicate()
	s.helm = pieces[0]
	s.gloves = pieces[1]
	s.chest = pieces[2]
	s.pants = pieces[3]
	for k in [&"strength", &"intelligence", &"dexterity", &"spirit"]:
		s.set(k, 300)
	return s


func _row(card: CompareCard, key: String) -> Dictionary:
	for r in card.rows():
		if r.key == key:
			return r
	return {}


func _cleric_set(cuts: Array) -> Array:
	var out := []
	for s in 4:
		out.append(_piece(&"cleric", 2, s, cuts[s]))
	return out


# --- Tests ---

func test_chip_and_lines() -> void:
	var p := _piece(&"cleric", 2, 2, &"shepherd")
	_check(CutView.chip_name(CutView.cut_of(p)) == "Shepherd", "a Cleric cut shows its play style name")
	var barb := _piece(&"barbarian", 2, 2, &"wall")
	_check(CutView.chip_name(CutView.cut_of(barb)) == "Wall", "a cut with no style shows its own name")
	var lines := CutView.piece_lines(p)
	_check(lines.size() == 2 and lines[0].line == &"healing" and lines[1].line == &"mana", "main then small line")
	_check(lines[0].hundredths == 2 * lines[1].hundredths and lines[0].hundredths > 0, "the small line is half the main")
	_check(CutView.lines_text(p).begins_with("Healing +") and CutView.lines_text(p).contains("Mana +"), "the lines read as numbers")
	var chip := CutView.chip(p)
	_check(chip != null and chip.text == "Shepherd", "the chip is a label")
	chip.free()
	_check(CutView.chip(POOL.entry_of(&"cleric").weapons[0]) == null, "a weapon has no chip")


func test_compare_numbers_with_a_cut_swap() -> void:
	var worn := _piece(&"barbarian", 2, 2, &"reaver")
	var item := _piece(&"barbarian", 2, 2, &"wall")
	var s := _stats([null, null, worn, null])
	var after := _stats([null, null, item, null])
	var card := CompareCard.new()
	card.show_gear(item, worn, s, after, "A: wear", false, null)
	_check(card.cut_chip_text() == "Wall", "the card shows the chip of the piece")
	var guard := _row(card, "cut_guard")
	var damage := _row(card, "cut_damage")
	_check(not guard.is_empty() and guard.old_value == 0 and guard.new_value == GearCuts.piece_line(item, &"guard") and guard.better == 1,
		"a line the swap gains is green")
	_check(guard.new.begins_with("+") and guard.delta_text.ends_with("%"), "as a percent")
	_check(not damage.is_empty() and damage.new_value == 0 and damage.better == -1, "a line it loses is red")
	_check(_row(card, "cut_threat").better == 1 and _row(card, "cut_haste").better == -1, "the small lines too")
	# Plain card: the numbers alone.
	var plain := CompareCard.new()
	plain.show_plain(item, s, "", false, null)
	_check(_row(plain, "cut_guard").plain and _row(plain, "cut_guard").new_value > 0, "plain numbers on a plain card")
	# A recut piece against itself: the same rows, no marks.
	var same := CompareCard.new()
	same.show_gear(item, item, after, after, "Worn", false, null)
	_check(_row(same, "cut_guard").better == 0, "the worn piece has no marks")
	for c in [card, plain, same]:
		c.free()


func test_set_bonus_gained_and_lost() -> void:
	# Helm and gloves shepherd, chest and pants battle priest: Shepherd 2 and Battle priest 2 are on.
	var set := _cleric_set([&"shepherd", &"shepherd", &"battle_priest", &"battle_priest"])
	var now := _stats(set)
	_check(CutView.active_bonuses(now.active_armor()).size() == 2, "two 2-piece bonuses are on")
	# Swap the chest for a warden piece: Battle priest 2 is lost, Warden 1 gains nothing.
	var warden := _piece(&"cleric", 2, 2, &"warden")
	var card := CompareCard.new()
	card.show_gear(warden, set[2], now, _stats([set[0], set[1], warden, set[3]]), "", false, null)
	var changes := card.bonus_changes()
	_check(changes.size() == 1 and changes[0].cut.id == &"battle_priest" and changes[0].need == 2 and not changes[0].gained,
		"the swap loses Battle priest 2")
	_check(card.find_child("Bonus_battle_priest_2", true, false) != null, "and says so")
	# One shepherd piece and three battle priest: a second shepherd piece gains Shepherd 2.
	var set2 := _cleric_set([&"shepherd", &"battle_priest", &"battle_priest", &"battle_priest"])
	var now2 := _stats(set2)
	var shep := _piece(&"cleric", 2, 1, &"shepherd")
	var card2 := CompareCard.new()
	card2.show_gear(shep, set2[1], now2, _stats([set2[0], shep, set2[2], set2[3]]), "", false, null)
	var gained := card2.bonus_changes()
	_check(gained.size() == 1 and gained[0].cut.id == &"shepherd" and gained[0].gained, "the swap gains Shepherd 2")
	_check(gained[0].text.begins_with("Specials that heal"), "with the cut's sentence")
	var label: Label = card2.find_child("Bonus_shepherd_2", true, false)
	_check(label != null and label.text.begins_with("Gains Shepherd 2"), "the card says Gains")
	# A swap that changes nothing in the sets has no line.
	var card3 := CompareCard.new()
	var other_bp := _piece(&"cleric", 3, 2, &"battle_priest")
	card3.show_gear(other_bp, set[2], now, _stats([set[0], set[1], other_bp, set[3]]), "", false, null)
	_check(card3.bonus_changes().is_empty(), "same cut, no bonus change")
	for c in [card, card2, card3]:
		c.free()


func test_character_rows() -> void:
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	var set := _cleric_set([&"shepherd", &"shepherd", &"battle_priest", &"battle_priest"])
	var rows := CharacterStats.rows(_stats(set), rules, CONFIG)
	var lines := rows.filter(func(r): return r.group == "Gear cuts")
	var bonuses := rows.filter(func(r): return r.group == "Set bonuses")
	_check(lines.size() >= 3, "line totals are listed")
	var healing: Array = lines.filter(func(r): return r.label == "Healing")
	_check(healing.size() == 1 and healing[0].value == GearCuts.line_total(set, &"healing"), "a line shows its total in hundredths of a percent")
	_check(bonuses.size() == 2 and bonuses.all(func(r): return r.get("sentence", "") != "" and r.value == 1), "each active bonus has its sentence")
	_check(bonuses.any(func(r): return r.label == "Shepherd 2"), "named by the cut and the count")
	# A bare fighter has no cut rows.
	var bare := CharacterStats.rows(_stats([null, null, null, null]), rules, CONFIG)
	_check(not bare.any(func(r): return r.group == "Gear cuts" or r.group == "Set bonuses"), "none without cut armor")
	# Wearing a piece that gains a line: the compare shows it from nothing, in green.
	var cmp := CharacterStats.compare(bare, rows)
	var h := cmp.filter(func(r): return r.label == "Healing")
	_check(h.size() == 1 and h[0].mood == 1 and h[0].delta == healing[0].value and h[0].delta_text.begins_with("+"), "a gained line is +")
	var back := CharacterStats.compare(rows, bare)
	var lost := back.filter(func(r): return r.label == "Shepherd 2")
	_check(lost.size() == 1 and lost[0].delta == -1 and lost[0].mood == -1, "a lost bonus is -")


func test_recut_rule() -> void:
	var account := AccountChest.new()
	var rule := GearRecut.new(account)
	var attrs: Array[int] = [GearAttributes.TABLE.code(GearAttributes.TABLE.kinds_of_face(AttributeData.Face.ARMOR)[0], 1)]
	var base: ArmorData
	for p in POOL.entry_of(&"cleric").armor:
		if p.tier == 3 and p.slot == 2:
			base = p
	var piece: ArmorData = GearInstance.make(base, 1, attrs, 4, &"")
	var cost := GearRecut.TABLE.recut_gold_per_tier * 3
	_check(GearRecut.cost(piece) == cost, "the cost is gold per tier")
	_check(GearRecut.cut_of(piece) == &"battle_priest" and GearRecut.options(piece).size() == 3, "its class's three cuts")
	_check(GearRecut.options(piece)[0].id == &"battle_priest", "the cut it has first")
	_check(rule.can_recut(piece, &"warden") == GearRecut.Result.NO_GOLD, "no gold, no recut")
	account.gold = cost + 50
	_check(rule.can_recut(piece, &"battle_priest") == GearRecut.Result.SAME, "the same cut is refused")
	_check(rule.can_recut(piece, &"wall") == GearRecut.Result.NOT_YOUR_CLASS, "another class's cut is refused")
	_check(rule.can_recut(piece, &"nonsense") == GearRecut.Result.NOT_YOUR_CLASS, "an unknown cut is refused")
	var weapon: WeaponData = POOL.entry_of(&"cleric").weapons[0]
	_check(rule.can_recut(weapon, &"warden") == GearRecut.Result.NO_CUT, "a weapon has no cut")
	var unique: ArmorData = piece.duplicate()
	unique.rarity = 3
	_check(rule.can_recut(unique, &"warden") == GearRecut.Result.UNIQUE, "a unique keeps its cut")
	_check(account.gold == cost + 50, "refusals cost nothing")
	_check(rule.recut(piece, &"warden") == GearRecut.Result.OK, "it works")
	_check(account.gold == 50, "the gold was spent")
	_check(piece.cut == &"warden" and piece.rarity == 1 and piece.gear_level == 4 and piece.attributes == attrs, "attributes, rarity and level stay")
	# A chest piece (LootItem) recuts too.
	var loot := LootItem.new(base, 2, &"cleric")
	loot.gear_level = 2
	account.gold = 1000
	_check(rule.recut(loot, &"shepherd") == GearRecut.Result.OK and loot.effective_cut() == &"shepherd" and loot.gear_level == 2, "a chest piece takes the cut")
	_check(loot.to_instance().cut == &"shepherd", "and keeps it as an instance")


func test_blacksmith_recut_tab() -> void:
	var roster := CharacterRoster.new(TEST_ROSTER)
	var c := CharacterSheet.new()
	c.name = "Ivo"
	c.start_as(BARBARIAN)
	roster.slots[0] = c
	DirAccess.remove_absolute(TEST_ACCOUNT)
	var smith: Blacksmith = Blacksmith.new()
	smith.account_path = TEST_ACCOUNT
	root.add_child(smith)
	await process_frame
	smith.open(roster, 0)
	_check(smith.tab_names().has("Recut"), "the Blacksmith has a Recut tab")
	var chest_piece: ArmorData = c.armor[ArmorData.Slot.CHEST]
	_check(chest_piece != null and chest_piece.cut == &"reaver", "the starting chest carries the default cut")
	smith.account.gold = 5000
	smith.show_tab(Blacksmith.RECUT_TAB)
	_check(smith.recut_pieces().size() >= 4 and not smith.recut_pieces().any(func(p): return p is WeaponData), "only armor with a cut is listed")
	smith._select(chest_piece)
	smith._refresh(false)
	_check(smith._detail.find_child("Cut_wall", true, false) != null and smith._detail.find_child("Cut_quake", true, false) != null, "the other cuts are buttons")
	_check((smith._detail.find_child("Cut_reaver", true, false) as Button).disabled, "its own cut is disabled")
	_check(not (smith._detail.find_child("Cut_wall", true, false) as Button).disabled, "another is open")
	var changes := [0]
	smith.gear_changed.connect(func(): changes[0] += 1)
	var gold := int(smith.account.gold)
	_check(smith.recut(chest_piece, &"wall") == GearRecut.Result.OK, "recut works")
	var mine: ArmorData = c.armor[ArmorData.Slot.CHEST]
	_check(mine != chest_piece and mine.cut == &"wall" and GearInstance.is_instance(mine) and mine in c.owned, "the shared piece became the character's own copy")
	_check(chest_piece.cut == &"reaver", "the shared data piece is not changed")
	_check(smith.account.gold == gold - GearRecut.cost(mine), "gold was paid")
	_check(changes[0] == 1, "the change is announced")
	# Saved: the account file and the roster load it back.
	var back := AccountStore.load_saved(TEST_ACCOUNT)
	_check(back.gold == smith.account.gold, "the gold is saved")
	# Refusals show a message and cost nothing.
	smith.account.gold = 0
	_check(smith.recut(mine, &"quake") == GearRecut.Result.NO_GOLD and smith.message == "Not enough gold.", "no gold says so")
	smith.account.gold = 5000
	_check(smith.recut(mine, &"wall") == GearRecut.Result.SAME, "same cut refused")
	smith.queue_free()


func test_equip_best_tie_rule() -> void:
	var wall := _piece(&"barbarian", 2, 2, &"wall")
	var reaver := _piece(&"barbarian", 2, 2, &"reaver")
	# Tied tier and level: the preferred cut wins, though the other has an attribute more.
	var with_attr: ArmorData = wall.duplicate()
	with_attr.attributes = [GearAttributes.TABLE.code(GearAttributes.TABLE.kinds_of_face(AttributeData.Face.ARMOR)[0], 0)] as Array[int]
	_check(GearBest.score(with_attr) > GearBest.score(reaver), "without a preference the attribute wins")
	_check(GearBest.score(reaver, &"reaver") > GearBest.score(with_attr, &"reaver"), "the cut worn most wins a tie of tier and level")
	_check(GearBest.is_better(reaver, with_attr, &"reaver") and not GearBest.is_better(with_attr, reaver, &"reaver"), "is_better agrees")
	# Never a higher tier for a cut, nor a higher level.
	var tier3_wall := _piece(&"barbarian", 3, 2, &"wall")
	_check(GearBest.is_better(tier3_wall, reaver, &"reaver"), "a higher tier beats the preferred cut")
	var lvl := _piece(&"barbarian", 2, 2, &"wall", 1)
	_check(GearBest.is_better(lvl, reaver, &"reaver"), "a higher upgrade level beats the preferred cut")
	# The preferred cut: the majority worn; the class default when none.
	var sheet := CharacterSheet.new()
	sheet.start_as(BARBARIAN)
	_check(GearBest.preferred_cut(sheet) == &"reaver", "starting gear: the class default")
	sheet.armor[0] = _piece(&"barbarian", 1, 0, &"wall")
	sheet.armor[1] = _piece(&"barbarian", 1, 1, &"wall")
	_check(GearBest.preferred_cut(sheet) == &"wall", "two wall, two reaver is gone: wall leads")
	sheet.armor[2] = _piece(&"barbarian", 1, 2, &"wall")
	_check(GearBest.preferred_cut(sheet) == &"wall", "the majority cut")
	for k in 4:
		sheet.armor[k] = null
	_check(GearBest.preferred_cut(sheet) == &"reaver", "nothing worn: the class default")
	# Through the Armory's plan: a bare chest slot picks the preferred cut among equal pieces.
	var roster := CharacterRoster.new(TEST_ROSTER)
	var c := CharacterSheet.new()
	c.name = "Tie"
	c.start_as(BARBARIAN)
	c.stats[0] = 100
	c.stats[4] = 100
	roster.slots[0] = c
	DirAccess.remove_absolute(TEST_ACCOUNT)
	var menu: Control = preload("res://scripts/game/gear_chest.gd").new()
	menu.account_path = TEST_ACCOUNT
	root.add_child(menu)
	await process_frame
	menu.open(roster, 0)
	var chest_slot := ArmorData.Slot.CHEST
	c.owned.erase(c.armor[chest_slot])
	c.armor[chest_slot] = null
	menu.account.pieces.clear()
	var base: ArmorData = GearInstance.base_of(_piece(&"barbarian", 2, 2, &"reaver"))
	var quake := LootItem.new(base, 0, &"barbarian")
	quake.cut = &"quake"
	var rv := LootItem.new(base, 0, &"barbarian")
	menu.account.pieces.append(quake)
	menu.account.pieces.append(rv)
	var plan: Dictionary = menu.best_plan()
	var k: int = 1 + chest_slot
	_check(plan.has(k), "the bare chest has a piece to wear")
	var picked = plan.get(k)
	_check(picked != null and GearRecut.cut_of(picked) == &"reaver", "Equip best takes the class default cut on a tie")
	menu.queue_free()


func test_equip_best_keeps_defense() -> void:
	# A higher tier piece of another armor kind (less Barrier) is not "best" for a Wizard.
	var arcane := _piece(&"wizard", 1, 2)
	var plate := _piece(&"barbarian", 3, 2)
	_check(arcane.barrier > plate.barrier, "the Wizard's chest has more Barrier than the Barbarian's higher tier (%d vs %d)" % [arcane.barrier, plate.barrier])
	_check(GearBest.is_better(plate, arcane), "by tier alone the plate would win")
	_check(not GearBest.keeps_defense(arcane, plate), "but it gives up Barrier")
	_check(GearBest.keeps_defense(arcane, _piece(&"wizard", 3, 2)), "a higher tier of the same kind keeps it")
	_check(GearBest.keeps_defense(null, plate), "a bare slot takes anything")
	var roster := CharacterRoster.new(TEST_ROSTER)
	var c := CharacterSheet.new()
	c.name = "Mage"
	c.start_as(preload("res://data/archetypes/wizard.tres"))
	for i in 4:
		c.stats[i] = 200
	roster.slots[0] = c
	DirAccess.remove_absolute(TEST_ACCOUNT)
	var menu: Control = preload("res://scripts/game/gear_chest.gd").new()
	menu.account_path = TEST_ACCOUNT
	root.add_child(menu)
	await process_frame
	menu.open(roster, 0)
	var chest_slot := ArmorData.Slot.CHEST
	c.armor[chest_slot] = arcane
	menu.account.pieces.clear()
	menu.account.pieces.append(LootItem.new(GearInstance.base_of(plate), 0, &"barbarian"))
	_check(not menu.best_plan().has(1 + chest_slot), "Equip best leaves the Barrier chest on")
	menu.queue_free()


func test_chest_reveal_note() -> void:
	var piece := LootItem.new(_piece(&"cleric", 2, 2, &"warden"), 1, &"cleric")
	piece.cut = &"warden"
	var text := CutView.lines_text(piece)
	_check(text.begins_with("Control +") and text.contains("Guard +"), "a chest piece's lines read from its rolled cut")
	_check(CutView.chip_name(CutView.cut_of(piece)) == "Warden", "and its chip")
