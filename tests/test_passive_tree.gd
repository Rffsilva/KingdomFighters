extends SceneTree
## Headless test for the castle's passive tree (docs/design/castle-management.md, section 5): the config, points from
## Renown, buying with the gate, refund, Recommended, the save, each family of hooks (chests, world, hires and sieges,
## the Blacksmith and the Gambler, carts) and the server's ops. Run with:
##   godot --headless --path . --script res://tests/test_passive_tree.gd

const T: PassiveTreeConfig = preload("res://data/kingdom/passive_tree.tres")
const K: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const C: CastleConfig = preload("res://data/kingdom/castle_config.tres")
const B: BattleConfig = preload("res://data/battles/battle_config.tres")
const CHEST_CONFIG: ChestConfig = preload("res://data/loot/chest_config.tres")
const GEAR_POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const JEWELS: JewelTable = preload("res://data/loot/jewel_table.tres")
const HAMMER: WeaponData = preload("res://data/weapons/war_hammer/war_hammer.tres")
const BASE_RULES: ServerRules = preload("res://data/server_rules.tres")
const DIR := "user://test_passive_tree_server"

var _failures: Array[String] = []
var _state: ServerState


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _initialize() -> void:
	_test_config()
	_test_points_and_buying()
	_test_save()
	_test_effects()
	_test_chest_hooks()
	_test_world_hooks()
	_test_warlord()
	_test_artisan()
	_test_cart_and_dues()
	_test_quick_study()
	_test_server()
	if _failures.is_empty():
		print("test_passive_tree: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


## A Kingdom at Kingdom level `lvl` (so 5 x (lvl - 1) points).
func _at_level(lvl: int) -> KingdomState:
	var s := KingdomState.new()
	for l in range(1, lvl):
		s.renown += K.renown_to_next(l)
	return s


func _test_config() -> void:
	_check(T.points_per_kingdom_level == 5, "five points a Kingdom level")
	_check(T.branches.size() == 5 and T.passives.size() == 27, "five branches, 27 passives")
	for b in T.branch_ids():
		_check(T.passives_of(b).size() == (6 if str(b) in ["delver", "artisan"] else 5), "%s has its passives" % b)
	_check(T.above(&"delver_rare") == &"" and T.above(&"delver_jewel") == &"delver_rare", "a passive needs the one above")
	_check(T.per_rank(&"delver_potion") == 4 and T.per_rank(&"survivor_chest") == 20, "per-rank numbers come from the data")
	var style: ArtStyle = load("res://art/style/kingdom.tres")
	for b in T.branches:
		_check(style.get(str(b.color)) is Color, "branch %s takes its colour from ArtStyle" % b.id)


func _test_points_and_buying() -> void:
	var s := _at_level(1)
	_check(s.tree_points_total(T) == 0 and s.tree_buy(&"delver_rare", T) == "points", "a level 1 Kingdom has no point")
	s = _at_level(2)
	_check(s.tree_points_total(T) == 5 and s.tree_points(T) == 5, "Kingdom level 2 gives 5 points")
	_check(_at_level(30).tree_points_total(T) == 145, "level 30 gives 145 points, more than the tree's 135")
	_check(s.tree_buy(&"delver_rare", T) == "" and s.tree_rank(&"delver_rare") == 1 and s.tree_points(T) == 4, "a point buys a rank")
	_check(s.tree_buy(&"delver_jewel", T) == "locked", "the next passive waits for 3 ranks above")
	_check(s.tree_buy(&"nonsense", T) == "unknown", "unknown passive")
	var r := _at_level(10)
	for i in 3:
		r.tree_buy(&"delver_rare", T)
	_check(r.tree_buy(&"delver_jewel", T) == "", "three ranks open the next")
	for i in 2:
		r.tree_buy(&"delver_rare", T)
	_check(r.tree_buy(&"delver_rare", T) == "max" and r.tree_rank(&"delver_rare") == 5, "a passive stops at rank 5")
	_check(r.tree_refund() == 6 and r.tree_points(T) == 45 and r.tree_ranks().is_empty(), "refund gives every point back")
	# Recommended spreads evenly, top passive first.
	var d := _at_level(2)
	_check(d.tree_recommend(T) == 5 and d.tree_points(T) == 0, "Recommended spends every point")
	var heads := 0
	for b in T.branch_ids():
		heads += d.tree_rank(T.passives_of(b)[0])
	_check(heads == 5, "...one in each branch's top passive")
	var full := _at_level(30)
	_check(full.tree_recommend(T) == 135 and full.tree_points(T) == 10, "the whole tree takes 135 points")


func _test_save() -> void:
	var s := _at_level(2)
	s.tree_buy(&"delver_rare", T)
	var back := KingdomState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	_check(back.tree_rank(&"delver_rare") == 1 and back.tree_points(T) == 4, "the tree survives a save")
	_check(KingdomState.new().to_dict().has("tree") == false, "an empty tree is not written")
	_check(KingdomState.from_dict({"treasury": 5}).tree.is_empty(), "an old save loads with an empty tree")
	var cheat := KingdomState.from_dict({"tree": {"ranks": {"delver_rare": 5, "bogus": 3}}})
	_check(cheat.tree_ranks().is_empty(), "a save with more ranks than the level pays for is taken back")
	# Drill master (warlord_drill, removed 2026-12-03): the unknown id is dropped on load and its ranks are points again.
	var old := _at_level(5).to_dict()
	old["tree"] = {"ranks": {"warlord_drill": 5, "delver_rare": 2}}
	var drilled := KingdomState.from_dict(JSON.parse_string(JSON.stringify(old)))
	_check(drilled.tree_ranks() == {"delver_rare": 2} and drilled.tree_points(T) == drilled.tree_points_total(T) - 2, "a removed passive's ranks are dropped and refunded on load")


func _test_effects() -> void:
	var ranks := {"delver_gold": 5, "warlord_food": 5}
	_check(PassiveEffects.percent(ranks, &"delver_gold") == 25, "rank 5 of +5% is 25")
	_check(PassiveEffects.more(ranks, &"delver_gold", 1000) == 1250, "more() raises")
	_check(PassiveEffects.less(ranks, &"warlord_food", 100) == 70, "less() lowers")
	_check(PassiveEffects.more({}, &"delver_gold", 1000) == 1000, "no ranks, no change")
	_check(PassiveEffects.percent({"delver_gold": 99}, &"delver_gold") == 25, "ranks are clamped to 5")


func _roll(perks: Dictionary, seed_value: int, depth := 3) -> ChestLoot:
	return ChestRoller.roll(CHEST_CONFIG, GEAR_POOL, depth, 20, 0, &"barbarian", seed_value, 0, true, null, 0, &"", 0, [], {}, false, 0, false, perks)


func _test_chest_hooks() -> void:
	var plain := _roll({}, 7)
	var same := _roll({"rare": 0, "jewel": 0, "gold": 0}, 7)
	_check(plain.gold == same.gold and plain.gear.size() == same.gear.size() and plain.jewels == same.jewels, "zero perks change nothing")
	var rich := _roll(PassiveEffects.dungeon_perks({"delver_gold": 5}), 7)
	_check(rich.gold == plain.gold * 125 / 100, "Deep pockets: gold +25%")
	var rare_plain := 0
	var rare_perk := 0
	var jewels_plain := 0
	var jewels_perk := 0
	var perks := {"rare": 200, "jewel": 100}   # large on purpose: the odds table moves, the sample is small
	for sd in 200:
		var a := _roll({}, sd)
		var b := _roll(perks, sd)
		_check(a.gear.size() == b.gear.size(), "gear count does not change (seed %d)" % sd)
		for p in a.gear:
			rare_plain += 1 if p.rarity >= 2 else 0
		for p in b.gear:
			rare_perk += 1 if p.rarity >= 2 else 0
		for j in a.jewels:
			jewels_plain += j
		for j in b.jewels:
			jewels_perk += j
	_check(rare_perk >= rare_plain, "Keen eye never lowers the Rare count (%d vs %d)" % [rare_perk, rare_plain])
	_check(jewels_perk >= jewels_plain, "Jewel hunter never lowers the jewels (%d vs %d)" % [jewels_perk, jewels_plain])
	var deep := PassiveEffects.dungeon_perks({"delver_sand": 5}, true)
	_check(int(deep.gold) == 20 and int(PassiveEffects.dungeon_perks({"delver_sand": 5}, false).gold) == 0, "the Deep's pay is for the Deep only")
	_check(int(PassiveEffects.survivor_perks({"survivor_rarity": 5}).rare) == 15, "Lucky find: +15% on the rarity roll")
	var weights := ChestRoller.lean_rare({0: 10, 1: 5, 2: 1}, 15)
	_check(weights[2] == 115 and weights[0] == 1000, "the Rare weight is raised against the others")


func _test_world_hooks() -> void:
	var perks := PassiveEffects.world_perks({"wanderer_camp": 5, "wanderer_unique": 5, "wanderer_boss_jewel": 5})
	_check(int(perks.gold) == 25 and int(perks.unique) == 10 and int(perks.jewel) == 25, "Wanderer perks read the ranks")
	var region: WorldRegion = WorldRun.ALL[0]
	var base := WorldLoot.camp_chest(region, CHEST_CONFIG, GEAR_POOL, 10, &"barbarian", 5, 1, false)
	var rich := WorldLoot.camp_chest(region, CHEST_CONFIG, GEAR_POOL, 10, &"barbarian", 5, 1, false, null, false, &"", 0, false, perks)
	_check(rich.gold == base.gold * 125 / 100, "Camp raider: a camp's gold +25%")
	var boss_base := WorldLoot.camp_chest(region, CHEST_CONFIG, GEAR_POOL, 10, &"barbarian", 5, 1, false, null, true)
	var boss_rich := WorldLoot.camp_chest(region, CHEST_CONFIG, GEAR_POOL, 10, &"barbarian", 5, 1, false, null, true, &"", 0, false, perks)
	_check(boss_rich.gold == boss_base.gold, "a boss's chest gold is not a camp's")
	var j0 := 0
	var j1 := 0
	for k in 40:
		var a := WorldLoot.camp_chest(region, CHEST_CONFIG, GEAR_POOL, 10, &"barbarian", k, 1, false, null, true)
		var b := WorldLoot.camp_chest(region, CHEST_CONFIG, GEAR_POOL, 10, &"barbarian", k, 1, false, null, true, &"", 0, false, perks)
		for n in a.jewels:
			j0 += n
		for n in b.jewels:
			j1 += n
	_check(j1 >= j0, "Hoard breaker never lowers a field boss's jewels")
	_check(PassiveEffects.more({"wanderer_renown": 5}, &"wanderer_renown", 1500) == 1875, "Herald: Renown +25%")


func _test_warlord() -> void:
	var s := KingdomState.new()
	s.settle(1, C)
	var ranks := {"warlord_gold": 5, "warlord_food": 5, "warlord_repair": 5, "warlord_spoils": 5, "warlord_fallen": 5}
	var base := s.hire_price(&"grunt", B, C)
	_check(s.hire_price(&"grunt", B, C, ranks) == base * 80 / 100, "Cheap recruits: 20% off gold")
	_check(s.hire_food(&"grunt", C, ranks) == C.food_of(&"grunt") * 70 / 100, "Lean rations: 30% off Food")
	s.buildings["barracks"] = 10
	_check(s.hire_price(&"grunt", B, C, ranks) >= B.price_of(&"grunt") / 2, "a building and a passive together cut at most half")
	s.buildings.clear()
	s.treasury = 100000
	s.goods["food"] = 1000
	var food_before := s.goods_of(&"food")
	_check(s.hire("me", &"grunt", 2, 1, K, B, C, ranks) == "", "a hire with ranks works")
	_check(food_before - s.goods_of(&"food") == 2 * s.hire_food(&"grunt", C, ranks), "...and pays the cheaper Food")
	s.army = {"grunt": 20}
	var won := s.apply_battle({"won": true, "threat": 1, "lost": {"grunt": 10}}, "me", 1, K, B, ranks)
	_check(int(won.spoils) == B.spoils_of(1) * 125 / 100, "Plunder: spoils +25%")
	_check(int(won.returned.get("grunt", 0)) == 2 and s.army_count(&"grunt") == 12, "Field surgeons: 20% of the 10 fallen return")
	var plain := KingdomState.new()
	plain.army = {"grunt": 20}
	var p := plain.apply_battle({"won": true, "threat": 1, "lost": {"grunt": 10}}, "me", 1, K, B)
	_check(plain.army_count(&"grunt") == 10 and int(p.spoils) == B.spoils_of(1), "no ranks, no change")
	var lost := KingdomState.new()
	lost.treasury = 100000
	var l := lost.apply_battle({"won": false, "threat": 3, "lost": {}}, "me", 1, K, B, ranks)
	_check(int(l.repair) == B.repair_of(3) * 60 / 100, "Mason's pride: repairs 40% cheaper")
	var l2 := lost.apply_battle({"won": false, "threat": 3, "lost": {"grunt": 5}}, "me", 1, K, B, ranks)
	_check(int(l2.returned.size()) == 0, "nobody returns from a lost siege")


func _test_artisan() -> void:
	var chest := AccountChest.new()
	chest.jewels = [0, 5, 5, 0, 0]
	chest.gold = 100000
	var forge := GearUpgrade.new(JEWELS, chest)
	var piece: WeaponData = GearInstance.make(HAMMER, 0, [], 5)
	var base := forge.chance(piece)
	forge.ranks = {"artisan_success": 5}
	_check(forge.chance(piece) == base + 5, "Steady hand: +5 on a step that can fail")
	var safe: WeaponData = GearInstance.make(HAMMER, 0, [], 2)
	_check(forge.chance(safe) == 100, "a step that cannot fail stays 100")
	var chaos: WeaponData = GearInstance.make(HAMMER, 0, [], 11)
	forge.ranks = {}
	var full := forge.insurance_cost(chaos)
	forge.ranks = {"artisan_insure": 5, "artisan_salvage": 5}
	_check(forge.insurance_cost(chaos) == full * 70 / 100, "Fair premium: insurance 30% cheaper")
	var before := chest.gold
	var r := forge.upgrade(chaos, [], 99, true)
	_check(r == GearUpgrade.Result.SAVED, "an insured failed Chaos try is saved")
	var premium := forge.insurance_cost(chaos)
	_check(chest.gold == before - premium + premium * 50 / 100, "Salvage: half the premium comes back")
	# The Gambler.
	var plain := ChestRoller.gamble(CHEST_CONFIG, GEAR_POOL, &"barbarian", ChestRoller.Gamble.CHEST, 12, 3)
	var same := ChestRoller.gamble(CHEST_CONFIG, GEAR_POOL, &"barbarian", ChestRoller.Gamble.CHEST, 12, 3, null, 0)
	_check(plain != null and same != null and plain.rarity == same.rarity, "no rank, the same piece")
	var hi := 0
	var lo := 0
	for sd in 150:
		lo += 1 if ChestRoller.gamble(CHEST_CONFIG, GEAR_POOL, &"barbarian", ChestRoller.Gamble.CHEST, 12, sd).rarity >= 2 else 0
		hi += 1 if ChestRoller.gamble(CHEST_CONFIG, GEAR_POOL, &"barbarian", ChestRoller.Gamble.CHEST, 12, sd, null, 15).rarity >= 2 else 0
	_check(hi >= lo, "the Gambler's rarity roll never lowers Rare pieces")
	_check(PassiveEffects.less({"artisan_price": 5}, &"artisan_price", 1000) == 800, "the Gambler 20% cheaper")


func _test_cart_and_dues() -> void:
	var loot := ChestLoot.new()
	loot.cart = {"timber": 100}
	var entries := [{"loot": loot}]
	_check(int(KingdomDues.cart_of(entries).get("timber", 0)) == 100, "a cart without ranks is as it was")
	_check(int(KingdomDues.cart_of(entries, {"wanderer_cart": 5}).get("timber", 0)) == 130, "Caravan: carts +30%")
	var sheet := CharacterSheet.new()
	sheet.renown_owed = K.renown_to_next(1)
	var account := AccountChest.new()
	var paid := KingdomDues.pay_local(sheet, account)
	_check(int(paid.points) == 5 and account.realm.tree_points() == 5, "Renown that raises the Kingdom's level pays points")


func _ask(op: Dictionary) -> Dictionary:
	var got := [{}]
	_state.handle(op, func(a: Dictionary): got[0] = a)
	return got[0]


func _test_quick_study() -> void:
	var per := PassiveEffects.CONFIG.per_rank(&"survivor_quest")
	var r := {"survivor_quest": 2}
	_check(PassiveEffects.quick_study(r, per * 2 - 1) and not PassiveEffects.quick_study(r, per * 2), "Quick study: seed under the percent counts")
	_check(not PassiveEffects.quick_study({}, 0), "no rank, no extra count")


func _test_server() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for old in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + old))
	var rules: ServerRules = BASE_RULES.duplicate()
	rules.password_rounds = 20
	_state = ServerState.new(SaveStore.new(DIR), rules)
	_state.kingdoms.clock = func() -> int: return 100000
	var ann := _ask({"op": "register", "email": "a@x.com", "name": "Ann", "password": "longpassword", "invite": _state.ensure_bootstrap()})
	var bob := _ask({"op": "register", "email": "b@x.com", "name": "Bob", "password": "longpassword",
		"invite": _ask({"op": "make_access", "token": ann.token}).token})
	var code: String = _ask({"op": "create_kingdom", "token": ann.token, "name": "Ember"}).code
	_ask({"op": "join", "token": bob.token, "invite": _ask({"op": "make_invite", "token": ann.token, "kingdom": code}).token})
	_check(_ask({"op": "realm_tree_buy", "token": ann.token, "kingdom": code, "passive": "delver_rare"}).get("error") == "points", "no points, no rank")
	_ask({"op": "realm_renown", "token": bob.token, "kingdom": code, "amount": K.renown_to_next(1)})
	_check(_ask({"op": "realm_tree_buy", "token": bob.token, "kingdom": code, "passive": "delver_rare"}).get("ok", false), "a member spends a point")
	_check(_ask({"op": "realm_tree_refund", "token": bob.token, "kingdom": code}).get("error") == "not_admin", "a member may not take the points back")
	var bought := _ask({"op": "realm_tree_buy", "token": ann.token, "kingdom": code, "passive": "delver_rare"})
	var view := KingdomState.from_dict(bought.realm)
	_check(view.tree_rank(&"delver_rare") == 2 and view.tree_points() == 3, "an admin spends, and the server keeps the Kingdom's ranks")
	var bob_view := KingdomState.from_dict(_ask({"op": "realm_get", "token": bob.token, "kingdom": code}).realm)
	_check(bob_view.tree_rank(&"delver_rare") == 2, "every member reads the same tree")
	_check(_ask({"op": "realm_tree_buy", "token": ann.token, "kingdom": code, "passive": "delver_jewel"}).get("error") == "locked", "the gate holds on the server")
	_check(_ask({"op": "realm_tree_recommend", "token": bob.token, "kingdom": code}).get("error") == "not_admin", "Recommended is for admins")
	var rec := KingdomState.from_dict(_ask({"op": "realm_tree_recommend", "token": ann.token, "kingdom": code}).realm)
	_check(rec.tree_points() == 0, "the server spends waiting points on Recommended")
	var refunded := KingdomState.from_dict(_ask({"op": "realm_tree_refund", "token": ann.token, "kingdom": code}).realm)
	_check(refunded.tree_points() == 5 and refunded.tree_ranks().is_empty(), "the server refunds")
	_check(_ask({"op": "realm_tree_buy", "token": "nope", "kingdom": code, "passive": "delver_rare"}).get("ok", false) == false, "a stranger cannot buy")
