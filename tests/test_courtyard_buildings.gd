extends SceneTree
## Headless test for castle management part 4, the courtyard's stops as buildings (docs/design/castle-management.md,
## section 4): levels 1 to 5, the 2L Keep rule, costs and times, admins only on the server, every perk through
## CastleEffects (Forge, Vault, Training yard, School of arms, Library, Dice table), the cap with the passive tree, old
## saves. Run with:
##   godot --headless --path . --script res://tests/test_courtyard_buildings.gd

const K: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const C: CastleConfig = preload("res://data/kingdom/castle_config.tres")
const JEWELS: JewelTable = preload("res://data/loot/jewel_table.tres")
const HAMMER: WeaponData = preload("res://data/weapons/war_hammer/war_hammer.tres")
const CHEST: ChestConfig = preload("res://data/loot/chest_config.tres")
const BASE_RULES: ServerRules = preload("res://data/server_rules.tres")
const DIR := "user://test_courtyard_server"
const T0 := 1000

var _failures: Array[String] = []
var _state: ServerState


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _initialize() -> void:
	_test_config()
	_test_orders()
	_test_saves()
	_test_perks()
	_test_cap()
	_test_xp_and_progress()
	_test_server()
	if _failures.is_empty():
		print("test_courtyard_buildings: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _rich(keep: int) -> KingdomState:
	var s := KingdomState.new()
	s.settle(T0, C)
	s.renown = 1 << 40
	s.treasury = 1 << 40
	for id in CastleConfig.BUILDINGS:
		s.buildings[str(id)] = keep
	for good in CastleConfig.GOODS:
		s.goods[str(good)] = 1 << 28
	return s


func _test_config() -> void:
	_check(CastleConfig.YARD.size() == 6, "six courtyard buildings")
	for id in CastleConfig.YARD:
		_check(C.has_yard(id) and C.yard_name(id) != str(id) and C.yard_stop(id) != "", "%s has a name and a stop" % id)
	_check(C.yard_level_cost(2, &"gold") == 2000 and C.yard_level_cost(3, &"gold") == 6000 and C.yard_level_cost(4, &"gold") == 18000
		and C.yard_level_cost(5, &"gold") == 50000, "gold 2000, 6000, 18000, 50000")
	_check(C.yard_level_cost(2, &"gold") + C.yard_level_cost(3, &"gold") + C.yard_level_cost(4, &"gold") + C.yard_level_cost(5, &"gold") == 76000, "76000 for one building")
	_check(C.yard_level_cost(2, &"timber") == C.out_cost(2, &"timber") and C.yard_level_cost(5, &"stone") == C.out_cost(5, &"stone"), "goods as an outbuilding of the same level")
	_check(C.yard_level_cost(1, &"gold") == 0 and C.yard_level_cost(6, &"gold") == 0, "level 1 is free, no level 6")
	_check(C.yard_needs(2) == 4 and C.yard_needs(5) == 10, "level L needs Keep 2L")
	_check(C.yard_build_seconds(2) == 1800 and C.yard_build_seconds(5) == 43200, "30 min to 12 h")
	_check(C.perk_cap_percent == 50, "the cap is 50 percent")


func _test_orders() -> void:
	var s := _rich(3)
	_check(s.yard_level(&"forge") == 1, "every stop begins at level 1")
	_check(s.yard_problem(&"forge", C, K) == "The Keep must reach level 4 first.", "level 2 needs Keep 4")
	s.buildings["keep"] = 4
	var gold := s.treasury
	_check(s.yard_build("a", &"forge", T0, K, C) == "" and s.yard_level(&"forge") == 1 and s.orders.size() == 1, "level 2 is an order")
	_check(s.orders[0].kind == "yard" and s.orders[0].level == 2 and s.treasury == gold - 2000, "paid when placed")
	_check(s.yard_problem(&"forge", C, K) == "The Keep must reach level 6 first.", "the next level counts the order and needs Keep 6")
	s.settle(T0 + 1800, C)
	_check(s.yard_level(&"forge") == 2 and s.orders.is_empty(), "the order finishes after 30 minutes")
	_check(s.to_dict().yard == {"forge": 2}, "the level is saved")
	# Called off before it starts: all back.
	s.buildings["keep"] = 6
	s.yard_build("a", &"vault", T0 + 2000, K, C)
	s.yard_build("a", &"forge", T0 + 2000, K, C)
	s.yard_build("a", &"library", T0 + 2000, K, C)
	var before := s.treasury
	_check(s.order_cancel(1, T0 + 2000, C) == "" and s.treasury == before + 6000 and s.orders.size() == 2, "a waiting order pays everything back")
	# Workshop shortens it like any order.
	var w := _rich(10)
	w.estate = [{"id": "workshop", "level": 5}, {}, {}, {}, {}, {}]
	w.yard_build("a", &"dice_table", T0, K, C)
	_check(int(w.orders[0].end) - int(w.orders[0].start) == 1800 * 60 / 100, "the Workshop shortens it")
	var top := _rich(10)
	for k in 4:
		top.yard_build("a", &"vault", T0 + k * 100000, K, C)
		top.settle(T0 + k * 100000 + 50000, C)
	_check(top.yard_level(&"vault") == 5 and top.yard_build("a", &"vault", T0 + 999999, K, C) == "It is at its highest level.", "level 5 is the top")
	var poor := _rich(10)
	poor.treasury = 1999
	_check(poor.yard_problem(&"forge", C, K) == "Short of 1 gold.", "gold must be there")
	_check(poor.yard_problem(&"nope", C, K) == "There is no such building.", "unknown building")
	var full := _rich(10)
	full.yard_build("a", &"forge", T0, K, C)
	full.yard_build("a", &"vault", T0, K, C)
	full.yard_build("a", &"library", T0, K, C)
	full.yard_build("a", &"dice_table", T0, K, C)
	full.yard_build("a", &"training_yard", T0, K, C)
	_check(full.order_room(C) == 0 and full.yard_problem(&"school_of_arms", C, K) == "The queue is full.", "the same queue")


func _test_saves() -> void:
	var old := KingdomState.from_dict({"treasury": 5})
	_check(old.yard.is_empty() and old.yard_level(&"forge") == 1, "old saves load at level 1")
	_check(not old.to_dict().has("yard"), "nothing written when empty")
	var s := KingdomState.from_dict({"yard": {"forge": 3, "vault": 9, "library": 1, "bogus": 4}})
	_check(s.yard_level(&"forge") == 3 and s.yard_level(&"vault") == 5 and s.yard_level(&"library") == 1 and not s.yard.has("bogus"), "levels are clamped, junk dropped")
	var back := KingdomState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	_check(back.yard == s.yard, "round trip")
	var queued := KingdomState.from_dict({"orders": [{"kind": "yard", "id": "forge", "level": 2, "plot": -1, "base": 1800, "start": 5, "end": 1805, "paid": {"gold": 2000}}]})
	_check(queued.orders.size() == 1 and queued.queued_levels("yard", &"forge", -1) == 1, "a yard order loads")
	var account := AccountChest.new()
	account.realm.yard = {"forge": 2}
	_check(AccountStore.to_dict(account).has("realm"), "a Kingdom with only a courtyard level is written")


func _test_perks() -> void:
	var s := KingdomState.new()
	_check(CastleEffects.forge_percent(s, C) == 0 and CastleEffects.vault_slots(s, C) == 0 and CastleEffects.training_tenths(s, C) == 0
		and CastleEffects.school_percent(s, C) == 0 and CastleEffects.library_percent(s, C) == 0 and CastleEffects.dice_percent(s, C) == 0, "level 1 gives nothing")
	for id in CastleConfig.YARD:
		s.yard[str(id)] = 5
	_check(CastleEffects.forge_percent(s, C) == 20, "Forge -20% at 5")
	_check(CastleEffects.vault_slots(s, C) == 40, "Vault +40 slots at 5")
	_check(CastleEffects.training_tenths(s, C) == 100, "Training yard +10% at 5")
	_check(CastleEffects.school_percent(s, C) == 20 and CastleEffects.library_percent(s, C) == 20 and CastleEffects.dice_percent(s, C) == 20, "School, Library, Dice 20% at 5")
	s.yard["forge"] = 3
	_check(CastleEffects.forge_percent(s, C) == 10, "Forge -10% at 3")
	_check(CastleEffects.yard_perk_at({"vault": 2}, &"vault", C) == 10 and CastleEffects.yard_perk_at({}, &"vault", C) == 0, "by plain levels")
	# The Forge's insurance.
	var chest := AccountChest.new()
	var forge := GearUpgrade.new(JEWELS, chest)
	var chaos: WeaponData = GearInstance.make(HAMMER, 0, [], 11)
	var full := forge.insurance_cost(chaos)
	forge.forge_percent = 20
	_check(forge.insurance_cost(chaos) == full * 80 / 100, "the Forge makes the insurance 20% cheaper")
	# Pack mule (the old Haggler's id): 4% more goods in a dungeon chest's cart a rank.
	_check(PassiveEffects.dungeon_perks({"delver_potion": 5}).cart == 20 and PassiveEffects.dungeon_perks({}).cart == 0, "Pack mule: +20% cart goods at rank 5")
	# The Vault's slots.
	var bank := AccountChest.new()
	_check(bank.kingdom_free_slots(CHEST, 40) == CHEST.kingdom_capacity + 40, "the Vault adds Bank slots")
	# The Gambler.
	_check(KingdomDues.perk({"dice_table": 5}, &"dice_table") / 10 == 20, "the Dice table through KingdomDues")


func _test_cap() -> void:
	_check(CastleEffects.less_total(1000, 20, 0, C) == 800, "a building alone")
	_check(CastleEffects.less_total(1000, 20, 20, C) == 600, "a building and a passive add")
	_check(CastleEffects.less_total(1000, 20, 40, C) == 500, "capped at half off")
	_check(CastleEffects.less_total(1000, 0, 90, C) == 500, "a passive alone is capped too")
	_check(CastleEffects.more_total(1000, 30, 30, C) == 1500, "capped at half more")
	# The Gambler's real price: Dice table 5 (-20) with 5 ranks of Salesman (-20) is 40% off.
	var price := 1200
	_check(CastleEffects.less_total(price, 20, PassiveEffects.percent({"artisan_price": 5}, &"artisan_price"), C) == 720, "Dice table 5 and four ranks stack")
	# The Forge's real insurance: Forge 5 (-20) with Fair premium 5 (-30) is capped at -50.
	var chest := AccountChest.new()
	var forge := GearUpgrade.new(JEWELS, chest)
	var chaos: WeaponData = GearInstance.make(HAMMER, 0, [], 11)
	var full := forge.insurance_cost(chaos)
	forge.ranks = {"artisan_insure": 5}
	forge.forge_percent = 20
	_check(forge.insurance_cost(chaos) == full * 50 / 100, "Forge and Fair premium are capped at half")


func _test_xp_and_progress() -> void:
	var rules := StatRules.new()
	var xp: XpConfig = load("res://data/xp_config.tres")
	var plain := CharacterSheet.new()
	var boosted := CharacterSheet.new()
	plain.gain_xp(1000, rules, xp)
	boosted.gain_xp(1000, rules, xp, 100)
	_check(XpRules.add_xp(xp, 1, 0, 1100, rules.max_level) == [boosted.level, boosted.xp], "+10% of 1000 is 100 more")
	var top := CharacterSheet.new()
	top.level = rules.max_level
	top.gain_xp(1000, rules, xp, 100)
	var cap := CharacterSheet.new()
	cap.level = rules.max_level
	var cap_plain := CharacterSheet.new()
	cap_plain.level = rules.max_level
	cap.gain_xp(5000, rules, xp, 100)
	cap_plain.gain_xp(5000, rules, xp)
	_check(cap.renown_owed == cap_plain.renown_owed, "no bonus Renown past level 30 either")
	# What a run's end screen shows is what is paid, with the yard at level 3 (one helper, CharacterSheet.xp_with_bonus).
	var tenths := CastleEffects.yard_perk_at({"training_yard": 3}, &"training_yard", load("res://data/kingdom/castle_config.tres"))
	_check(tenths == 50, "the Training yard at level 3 is +5%%: %d" % tenths)
	var shown := CharacterSheet.new()
	var paid := CharacterSheet.new()
	var preview := shown.xp_with_bonus(1000, rules, tenths)
	paid.gain_xp(1000, rules, xp, tenths)
	var plain_sheet := CharacterSheet.new()
	plain_sheet.gain_xp(preview, rules, xp)
	_check(preview == 1050 and [paid.level, paid.xp] == [plain_sheet.level, plain_sheet.xp], "the preview equals the payment with the yard at level 3")
	_check(top.xp_with_bonus(1000, rules, tenths) == 1000, "no preview bonus at level 30")
	# Carried parts: 5% of 1 point is nothing, twenty of them make one.
	var flags := {}
	var total := 0
	for k in 20:
		total += YardPerks.boosted(1, 5, flags, "k")
	_check(total == 21, "20 points at +5% make 21")
	_check(YardPerks.boosted(10, 0, flags, "z") == 10, "no perk, no change")
	YardPerks.set_from({"school_of_arms": 5, "library": 3})
	_check(YardPerks.school_percent == 20 and YardPerks.library_percent == 10, "YardPerks reads the levels")
	var sheet := CharacterSheet.new()
	SkillQuests.add(sheet, "kills_test", 10)
	_check(int(sheet.quest_flags.get(SkillQuests.PREFIX + "kills_test", 0)) == 11, "the Library counts 10 more at 10%")
	YardPerks.set_from({})
	SkillQuests.add(sheet, "kills_test", 10)
	_check(int(sheet.quest_flags.get(SkillQuests.PREFIX + "kills_test", 0)) == 21, "...and nothing at level 1")


func _ask(op: Dictionary) -> Dictionary:
	var got := [{}]
	_state.handle(op, func(a: Dictionary): got[0] = a)
	return got[0]


func _test_server() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for old in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + old))
	var rules: ServerRules = BASE_RULES.duplicate()
	rules.password_rounds = 20
	_state = ServerState.new(SaveStore.new(DIR), rules)
	var now := [100000]
	_state.kingdoms.clock = func() -> int: return now[0]
	var ann := _ask({"op": "register", "email": "a@x.com", "name": "Ann", "password": "longpassword", "invite": _state.ensure_bootstrap()})
	var bob := _ask({"op": "register", "email": "b@x.com", "name": "Bob", "password": "longpassword",
		"invite": _ask({"op": "make_access", "token": ann.token}).token})
	var code: String = _ask({"op": "create_kingdom", "token": ann.token, "name": "Ember"}).code
	_ask({"op": "join", "token": bob.token, "invite": _ask({"op": "make_invite", "token": ann.token, "kingdom": code}).token})
	var k := _state.realm(code)
	k.settle(now[0], C)
	k.renown = 1 << 40
	k.treasury = 1 << 30
	k.buildings = {"keep": 4, "farm": 4, "lumber_camp": 4, "quarry": 4, "storehouse": 4}
	for good in CastleConfig.GOODS:
		k.goods[str(good)] = 100000
	_check(_ask({"op": "realm_yard_build", "token": bob.token, "kingdom": code, "building": "forge"}).get("error") == "not_admin", "a member may not order a courtyard building")
	var order := _ask({"op": "realm_yard_build", "token": ann.token, "kingdom": code, "building": "training_yard"})
	_check(order.get("ok", false) and KingdomState.from_dict(order.realm).orders.size() == 1, "an admin orders Training yard 2")
	_check(_ask({"op": "realm_yard_build", "token": ann.token, "kingdom": code, "building": "nope"}).get("error") == "cannot_build", "an unknown building is refused")
	_check(_state.xp_tenths(code) == 0, "not built yet: no bonus")
	now[0] += 1800
	var after := KingdomState.from_dict(_ask({"op": "realm_get", "token": bob.token, "kingdom": code}).realm)
	_check(after.yard_level(&"training_yard") == 2 and after.orders.is_empty(), "the server's clock finishes it")
	_check(_state.xp_tenths(code) == 25 and _state.xp_tenths("") == 0, "the server pays the Kingdom's Training yard, none without a Kingdom")
	# The server's rewards read the server's Kingdom, not what a device holds.
	var vault := {"roster": {"slots": [CharacterSheet.new().to_dict()]}, "chest": AccountStore.to_dict(AccountChest.new())}
	var plain: int = DungeonRewards.grant(vault.duplicate(true), 0, 1000, 0)
	var paid: int = DungeonRewards.grant(vault.duplicate(true), 0, 1000, 0, _state.xp_tenths(code))
	_check(plain >= 0 and paid >= plain, "grant takes the Kingdom's tenths")
	# The Vault's slots on the server's Bank.
	k.yard["vault"] = 3
	_check(CastleEffects.vault_slots(_state.realm(code), C) == 20, "the server's Vault at 3 holds 20 more")
