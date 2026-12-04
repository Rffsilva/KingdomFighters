extends SceneTree
## Headless test for Trades step 4 (docs/design/trades.md): the Smith's forge (tempered steel: cost, cap, no goods, shifts, the
## week's column, old saves), the Celestial Blacksmith's free Recut (steel taken, gold never, no steel pays gold, a unique refused),
## the server's realm_temper_use, the forge's spot, and a feast's gold on the server's siege spoils. Run with:
##   godot --headless --path . --script res://tests/test_smith.gd

const T: TradeConfig = preload("res://data/kingdom/trade_config.tres")
const C: CastleConfig = preload("res://data/kingdom/castle_config.tres")
const K: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const B: BattleConfig = preload("res://data/battles/battle_config.tres")
const BASE_RULES: ServerRules = preload("res://data/server_rules.tres")
const DIR := "user://test_smith"
const ACCOUNT := "user://test_smith_account.json"
const ROSTER := "user://test_smith_roster.json"
const START := 1000000
const BARBARIAN: ArchetypeData = preload("res://data/archetypes/barbarian.tres")

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _initialize() -> void:
	_test_config()
	_test_forge()
	_test_shift_week_save()
	_test_recut_rule()
	await _test_blacksmith()
	_test_server()
	_test_layout()
	if _failures.is_empty():
		print("test_smith: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _kingdom() -> KingdomState:
	var s := KingdomState.new()
	s.settle(START, C)
	return s


func _work(s: KingdomState, strokes: int, clean := 0, level := 1, others := 0, at := START) -> Dictionary:
	return s.work_stroke("m1", &"work_forge", strokes, clean, level, others, at, C, K, T, "Ann")


func _test_config() -> void:
	_check(T.trade_of(&"work_forge") == &"smith" and T.has_yard(&"work_forge") and TradeConfig.SMITH in TradeConfig.TRADES, "the forge is the Smith's yard")
	_check(T.temper_minutes == 10 and T.temper_cost_minutes == 5 and T.tempered_cap == 5, "the Proposed numbers")
	_check(T.temper_full() == 300 * 1000000, "a steel is 300 plain strokes")


func _test_forge() -> void:
	var s := _kingdom()
	s.goods["timber"] = 0
	s.goods["stone"] = 0
	var empty := _work(s, 300)
	_check(int(empty.strokes) == 0 and empty.blocked == "goods" and s.tempered == 0 and s.forge_blocked("m1", C, T) == "goods", "no Timber or Stone: the stroke stops")
	s.goods["timber"] = 60
	s.goods["stone"] = 60
	var ct := (T.temper_cost_micro(&"timber", s.building_level(CastleConfig.producer_of(&"timber")), C) + 999999) / 1000000
	var cs := (T.temper_cost_micro(&"stone", s.building_level(CastleConfig.producer_of(&"stone")), C) + 999999) / 1000000
	var got := _work(s, 300)
	_check(s.tempered == 1 and int(got.steel) == 1 and int(got.strokes) == 300 and s.siege_kits == 0, "300 strokes make one tempered steel (and no siege kit)")
	_check(int(got.timber) == ct and int(got.stone) == cs and ct == 4 and cs == 3, "a steel costs what 5 minutes of Lumber and Quarry gather (4 Timber, 3 Stone)")
	var more := _work(s, 3000)
	_check(s.tempered == 5 and int(more.steel) == 4 and int(more.strokes) == 1200, "the rack holds five: the other strokes are not taken")
	_check(s.forge_blocked("m1", C, T) == "rack" and _work(s, 50).blocked == "rack" and int(_work(s, 50).strokes) == 0, "a full rack stops with its picture")
	_check(s.use_tempered() and s.tempered == 4, "a Recut takes one")
	_check(s.treasury == 0 and s.renown > 0, "the forge pays Renown, never gold")
	var part := _kingdom()
	part.goods["timber"] = 1
	part.goods["stone"] = 1
	var bit := _work(part, 300)
	_check(part.tempered == 0 and int(bit.strokes) > 0 and int(bit.strokes) < 300, "goods for part of a steel pay part of it")
	var none := _kingdom()
	_check(not none.use_tempered() and none.tempered == 0, "no steel, none taken")
	# Millionths: single strokes add up, the party and the level add to the pay's rate.
	var drip := _kingdom()
	drip.goods["timber"] = 60
	drip.goods["stone"] = 60
	for i in 300:
		_work(drip, 1)
	_check(drip.tempered == 1, "300 single strokes also make one steel")
	var fast := _kingdom()
	fast.goods["timber"] = 60
	fast.goods["stone"] = 60
	_work(fast, 250, 0, 1, 1)
	_check(fast.tempered == 1, "a friend at the forge (+20%) shortens it: 250 strokes make a steel")


func _test_shift_week_save() -> void:
	var a := _kingdom()
	a.goods["timber"] = 100
	a.goods["stone"] = 100
	a.shift_start("m1", &"work_forge", START, 1, C, K, T, "Ann")
	var paid := a.shift_settle("m1", START + 5 * 3600, 1, C, K, T, "Ann", true)
	_check(a.tempered == 3 and int(paid.get("steel", 0)) == 3 and a.goods_of(&"timber") < 100, "a shift (10%) spends goods too: five hours make three steel")
	_check(a.tally(START / T.week_seconds)[0].steel == 3, "the week's Steel column")
	var back := KingdomState.from_dict(a.to_dict())
	_check(back.tempered == 3 and back.forge_fill == a.forge_fill, "steel and the forge's fill survive a save")
	var old := KingdomState.from_dict({})
	_check(old.tempered == 0 and old.forge_fill == 0, "an old save has no steel")
	var big := KingdomState.from_dict({"tempered": 99})
	_check(big.tempered == T.tempered_cap, "a save over the cap is clamped")
	var ledger := false
	for l in a.ledger:
		if str(l.kind) == "work" and str(l.what) == "The forge":
			ledger = true
	_check(ledger, "a ledger line for the forge")


func _test_recut_rule() -> void:
	var account := AccountChest.new()
	var rule := GearRecut.new(account)
	var piece: ArmorData = null
	var sheet := CharacterSheet.new()
	sheet.start_as(BARBARIAN)
	for p in sheet.armor:
		if p != null and GearRecut.archetype_of(p) != &"":
			piece = p
			break
	_check(piece != null, "a piece with a cut")
	if piece == null:
		return
	var other: StringName = GearRecut.options(piece)[1].id
	account.gold = 0
	_check(rule.can_recut(piece, other) == GearRecut.Result.NO_GOLD and rule.can_recut(piece, other, true) == GearRecut.Result.OK, "with steel it asks no gold")
	var copy: ArmorData = piece.duplicate()
	_check(rule.recut(copy, other, true) == GearRecut.Result.OK and copy.cut == other and account.gold == 0, "a free recut takes no gold")
	account.gold = 1000
	var again: ArmorData = piece.duplicate()
	_check(rule.recut(again, other) == GearRecut.Result.OK and account.gold == 1000 - GearRecut.cost(again), "without steel it pays gold")


func _test_blacksmith() -> void:
	DirAccess.remove_absolute(ACCOUNT)
	var roster := CharacterRoster.new(ROSTER)
	var c := CharacterSheet.new()
	c.name = "Ivo"
	c.start_as(BARBARIAN)
	roster.slots[0] = c
	var seed_account := AccountChest.new()
	seed_account.gold = 5000
	seed_account.realm.goods["timber"] = 100
	seed_account.realm.goods["stone"] = 100
	_work(seed_account.realm, 600)
	AccountStore.save(seed_account, ACCOUNT)
	var smith = load("res://scripts/game/celestial_blacksmith.gd").new()
	smith.account_path = ACCOUNT
	root.add_child(smith)
	await process_frame
	smith.open(roster, 0)
	smith.show_tab(2)
	var piece: ArmorData = c.armor[ArmorData.Slot.CHEST]
	smith._select(piece)
	smith._refresh(false)
	_check(smith.steel_count() == 2, "the Blacksmith sees the Kingdom's steel")
	var cost_label := smith._detail.find_child("RecutCost", true, false) as Label
	_check(cost_label != null and cost_label.text.begins_with("Free"), "the Recut page says free with steel")
	var shown := smith._detail.find_child("RecutSteel", true, false) as Label
	_check(shown != null and shown.text.find("2") >= 0, "the steel count is on the page")
	var gold := int(smith.account.gold)
	_check(smith.recut(piece, &"wall") == GearRecut.Result.OK, "recut with steel")
	_check(smith.account.gold == gold and smith.account.realm.tempered == 1, "one steel spent, not a coin of gold")
	var back := AccountStore.load_saved(ACCOUNT)
	_check(back.realm.tempered == 1 and back.gold == gold, "the steel and gold are saved")
	var mine: ArmorData = c.armor[ArmorData.Slot.CHEST]
	_check(smith.recut(mine, &"quake") == GearRecut.Result.OK and smith.account.realm.tempered == 0 and smith.account.gold == gold, "the second steel")
	_check(smith.recut(mine, &"wall") == GearRecut.Result.OK and smith.account.gold == gold - GearRecut.cost(mine), "no steel left: gold is paid")
	smith._select(mine)
	smith._refresh(false)
	cost_label = smith._detail.find_child("RecutCost", true, false) as Label
	_check(cost_label != null and not cost_label.text.begins_with("Free"), "the gold price shows again")
	var unique: ArmorData = mine.duplicate()
	unique.rarity = GearRecut.UNIQUE
	smith.account.realm.tempered = 1
	_check(smith.recut(unique, &"quake") == GearRecut.Result.UNIQUE and smith.account.realm.tempered == 1, "a unique is refused and keeps the steel")
	smith.queue_free()
	await process_frame


func _ask(state: ServerState, op: Dictionary) -> Dictionary:
	var got := [{}]
	state.handle(op, func(a: Dictionary): got[0] = a)
	return got[0]


func _test_server() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for old in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + old))
	var rules := BASE_RULES.duplicate()
	rules.password_rounds = 20
	rules.vault_check = true
	var st := ServerState.new(SaveStore.new(DIR), rules)
	var now := [5000000]
	st.kingdoms.clock = func() -> int: return now[0]
	var ann := _ask(st, {"op": "register", "email": "a@x.com", "name": "Ann", "password": "longpassword", "invite": st.ensure_bootstrap()})
	var code: String = _ask(st, {"op": "create_kingdom", "token": ann.token, "name": "Ember"}).code
	_ask(st, {"op": "realm_get", "token": ann.token, "kingdom": code})
	var op := {"op": "realm_temper_use", "token": ann.token, "kingdom": code}
	var none := _ask(st, op.duplicate())
	_check(not none.get("ok", true) and none.get("error") == "none", "no steel: the server answers none")
	st.realm(code).tempered = 2
	var ok := _ask(st, op.duplicate())
	_check(ok.get("ok", false) and st.realm(code).tempered == 1 and int(ok.realm.get("tempered", 0)) == 1, "one steel taken, the view says so")
	_check(_ask(st, op.duplicate()).get("ok", false) and not _ask(st, op.duplicate()).get("ok", true), "the last steel, then none")
	# The forge on the server.
	st.realm(code).goods["timber"] = 50
	st.realm(code).goods["stone"] = 50
	_ask(st, {"op": "realm_work", "token": ann.token, "kingdom": code, "yard": "work_forge", "strokes": 1, "clean": 0})
	now[0] += 120
	var forged := _ask(st, {"op": "realm_work", "token": ann.token, "kingdom": code, "yard": "work_forge", "strokes": 9999, "clean": 0})
	_check(forged.get("ok", false) and int(forged.paid.strokes) == 120 and int(forged.paid.get("timber", 0)) > 0 and int(st.realm(code).goods_of(&"timber")) < 50, "the forge spends goods on the server, clamped")
	_check(not _ask(st, {"op": "realm_temper_use", "token": "nope", "kingdom": code}).get("ok", true), "a stranger cannot spend steel")
	# A feast's gold counts on the siege spoils the server pays.
	var id := int(st.accounts.accounts.keys()[0])
	var spoils := func(fed: bool) -> int:
		var s := st.realm(code)
		s.fed = {str(id): "stew"} if fed else {}
		var r := st.settle_siege(code, id, 1, 0, true, {})
		return int(r.paid.spoils) if r.get("ok", false) else -1
	var base: int = spoils.call(false)
	var fed: int = spoils.call(true)
	_check(base > 0 and fed == base * 110 / 100 and fed > base, "Stew's gold counts on the siege spoils (%d, %d)" % [base, fed])


func _test_layout() -> void:
	var layout := CourtyardLayout.new()
	var ids: Array = []
	for spot in layout.spots():
		ids.append(spot.id)
	_check(&"work_forge" in ids and layout.quarter_at(layout.work_forge.get_center()) == &"work", "the forge stands in the Work yards")
	_check(TradeDesk.new().yards().has(&"work_forge") and TradeDesk.new().trade_of(&"work_forge") == &"smith", "the desk lists the forge")
	_check(Tips.TEXTS.has(&"first_forge"), "the forge has its tip")
