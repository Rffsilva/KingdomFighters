extends SceneTree
## Headless test for the courtyard stops (docs/design/castle-management.md, sections 4 and 5): they have NO levels since
## 2026-12-03; their perks live in the Great Tree (Deep vault, Eager pupil, Drill master, and the Fair premium and Sweet
## talker that were already there). An old save with levels, or queued "yard" orders, loads without error and is refunded
## once ("Courtyard levels refunded"). Run with:
##   godot --headless --path . --script res://tests/test_courtyard_buildings.gd

const K: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const C: CastleConfig = preload("res://data/kingdom/castle_config.tres")
const T: PassiveTreeConfig = preload("res://data/kingdom/passive_tree.tres")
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
	_test_tree()
	_test_refund()
	_test_perks()
	_test_xp_and_mastery()
	_test_server()
	if _failures.is_empty():
		print("test_courtyard_buildings: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _test_tree() -> void:
	# The three perks no passive covered became passives, each with the total yard level 5 gave.
	_check(T.passives.size() == 28 and T.passives_of(&"delver").size() == 6 and T.passives_of(&"warlord").size() == 6 and T.passives_of(&"artisan").size() == 6, "three new passives")
	_check(PassiveEffects.bank_slots({"artisan_vault": 5}) == 40, "Deep vault +40 slots at rank 5 (the Vault at level 5)")
	_check(PassiveEffects.xp_tenths({"delver_study": 5}) == 100, "Eager pupil +10% XP at rank 5 (the Training yard at level 5)")
	_check(PassiveEffects.mastery_percent({"warlord_drill": 5}) == 20, "Drill master +20% mastery at rank 5 (the School of arms at level 5)")
	_check(PassiveEffects.percent({"artisan_insure": 5}, &"artisan_insure") == 30 and PassiveEffects.percent({"artisan_price": 5}, &"artisan_price") == 20, "Fair premium and Sweet talker already cover the Forge and the Dice table")
	_check(PassiveEffects.bank_slots({}) == 0 and PassiveEffects.xp_tenths({}) == 0 and PassiveEffects.mastery_percent({}) == 0, "no ranks, no perk")
	_check(T.passive(&"wanderer_boss_jewel").name == "Hoard breaker", "the passive with no gems in its name")
	_check(load("res://scripts/game/great_tree.gd").value_text(&"artisan_vault", 5) == "+40", "slots read as a number")


func _rich(keep: int) -> KingdomState:
	var s := KingdomState.new()
	s.settle(T0, C)
	for id in CastleConfig.BUILDINGS:
		s.buildings[str(id)] = keep
	return s


func _test_refund() -> void:
	var fresh := KingdomState.from_dict(_rich(4).to_dict())
	_check(not fresh.to_dict().has("yard") and not fresh.ledger.any(func(e): return str(e.what) == "Courtyard levels refunded"), "a Kingdom without yard levels has nothing to refund")
	# An old save: forge at 3, vault at 5, one queued Training yard 2 order that paid in full.
	var d := _rich(8).to_dict()
	d["yard"] = {"forge": 3, "vault": 5}
	d["treasury"] = 500
	d["goods"] = {"food": 10, "timber": 100, "stone": 200}
	d["orders"] = [{"kind": "yard", "id": "training_yard", "level": 2, "plot": -1, "base": 1800, "start": 0, "end": 0,
		"paid": {"timber": 380, "stone": 253, "gold": 2000}}]
	var s := KingdomState.from_dict(d)
	var gold := C.yard_refund_total(3, &"gold") + C.yard_refund_total(5, &"gold") + 2000
	var timber := C.yard_refund_total(3, &"timber") + C.yard_refund_total(5, &"timber") + 380
	var stone := C.yard_refund_total(3, &"stone") + C.yard_refund_total(5, &"stone") + 253
	_check(C.yard_refund_total(5, &"gold") == 76000 and C.yard_refund_total(3, &"gold") == 8000, "the old price table: 2000, 6000, 18000, 50000")
	_check(s.treasury == 500 + gold, "the gold comes back once: %d" % s.treasury)
	_check(s.goods_of(&"timber") == 100 + timber and s.goods_of(&"stone") == 200 + stone, "the Timber and Stone come back")
	_check(s.orders.is_empty(), "the queued yard order is cancelled")
	_check(s.ledger.any(func(e): return str(e.what) == "Courtyard levels refunded" and int(e.amount) == gold), "one ledger line")
	_check(s.ledger.filter(func(e): return str(e.what) == "Courtyard levels refunded").size() == 1, "exactly one")
	var again := KingdomState.from_dict(s.to_dict())
	_check(not s.to_dict().has("yard") and again.treasury == s.treasury and again.goods_of(&"timber") == s.goods_of(&"timber"), "saved again it is not refunded twice")
	var other := _rich(4).to_dict()
	other["orders"] = [{"kind": "castle", "id": "farm", "level": 4, "plot": -1, "base": 100, "start": 0, "end": 0, "paid": {"timber": 1, "stone": 1, "gold": 1}}]
	_check(KingdomState.from_dict(other).orders.size() == 1, "other orders stay")


func _test_perks() -> void:
	# The Blacksmith's insurance and the Gambler's price read the tree only.
	var chest := AccountChest.new()
	var forge := GearUpgrade.new(JEWELS, chest)
	var chaos: WeaponData = GearInstance.make(HAMMER, 0, [], 11)
	var full := forge.insurance_cost(chaos)
	forge.ranks = {"artisan_insure": 5}
	_check(forge.insurance_cost(chaos) == full * 70 / 100, "Fair premium alone: 30% off")
	var bank := AccountChest.new()
	_check(KingdomState.from_dict({"treasury": 5}).to_dict().has("yard") == false, "old saves load without courtyard levels")
	var junk := KingdomState.from_dict({"yard": {"forge": 9, "bogus": 4, "library": 1}})
	_check(junk.treasury == C.yard_refund_total(5, &"gold") and junk.ledger.size() == 1, "levels are clamped to 5 and junk is dropped")
	_check(bank.kingdom_free_slots(CHEST, PassiveEffects.bank_slots({"artisan_vault": 5})) == CHEST.kingdom_capacity + 40, "the Deep vault adds Bank slots")


func _test_xp_and_mastery() -> void:
	var rules := StatRules.new()
	var xp: XpConfig = load("res://data/xp_config.tres")
	var plain := CharacterSheet.new()
	var boosted := CharacterSheet.new()
	plain.gain_xp(1000, rules, xp)
	boosted.gain_xp(1000, rules, xp, PassiveEffects.xp_tenths({"delver_study": 5}))
	_check(XpRules.add_xp(xp, 1, 0, 1100, rules.max_level) == [boosted.level, boosted.xp], "Eager pupil: +10% of 1000 is 100 more")
	var top := CharacterSheet.new()
	top.level = rules.max_level
	_check(top.xp_with_bonus(1000, rules, 100) == 1000, "no bonus at level 30")
	var flags := {}
	var total := 0
	for k in 20:
		total += TreePerks.boosted(1, 5, flags, "k")
	_check(total == 21, "20 points at +5% make 21")
	_check(TreePerks.boosted(10, 0, flags, "z") == 10, "no perk, no change")
	TreePerks.set_from({"warlord_drill": 5})
	_check(TreePerks.mastery_percent == 20, "TreePerks reads the Drill master")
	TreePerks.set_from({})
	_check(TreePerks.mastery_percent == 0, "...and nothing without ranks")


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
	# Any member buys the tree's perks; the server reads its own Kingdom's ranks.
	_check(_state.xp_tenths(code) == 0, "no Eager pupil yet")
	k.tree = {"ranks": {"delver_study": 3, "artisan_vault": 2}}
	_check(_state.xp_tenths(code) == 60 and _state.xp_tenths("") == 0, "the server pays the Kingdom's Eager pupil, none without a Kingdom")
	var vault := {"roster": {"slots": [CharacterSheet.new().to_dict()]}, "chest": AccountStore.to_dict(AccountChest.new())}
	var plain: int = DungeonRewards.grant(vault.duplicate(true), 0, 1000, 0)
	var paid: int = DungeonRewards.grant(vault.duplicate(true), 0, 1000, 0, _state.xp_tenths(code))
	_check(plain >= 0 and paid >= plain, "grant takes the Kingdom's tenths")
	_check(PassiveEffects.bank_slots(_state.realm(code).tree_ranks()) == 16, "the server's Deep vault at rank 2 holds 16 more")
	_check(_ask({"op": "realm_yard_build", "token": ann.token, "kingdom": code, "building": "forge"}).get("ok", true) == false, "the courtyard op is gone")
