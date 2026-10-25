extends SceneTree
## Headless test for the Kingdom Bank the game server keeps for each Kingdom
## (ServerState.bank_move, ops bank_get / bank_put / bank_take): every member
## of the Kingdom puts pieces in from their Armory (the vault's chest) and
## takes them out, a piece is only ever in one place, outsiders and pieces that
## aren't there are refused, both chests have their limits, and the bank is
## kept across a server restart. Run with:
##   godot --headless --path . --script res://tests/test_kingdom_bank_server.gd

const BASE_RULES: ServerRules = preload("res://data/server_rules.tres")
# The checked-in config has no Armory limit; these tests check the limit mechanism (the game reads this same resource).
var CONFIG: ChestConfig = load("res://data/loot/chest_config.tres")
const POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const DIR := "user://test_kingdom_bank_server"

var _failures: Array[String] = []
var _state: ServerState


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _ask(op: Dictionary) -> Dictionary:
	var got := [{}]
	_state.handle(op, func(a: Dictionary): got[0] = a)
	return got[0]


func _piece(k: int) -> Dictionary:
	var entry := POOL.entry_of(&"barbarian")
	return AccountStore._pieces_to_array([LootItem.new(entry.weapons[k % entry.weapons.size()], k % 3, &"barbarian")])[0]


func _vault(token: String) -> Dictionary:
	return _ask({"op": "vault_get", "token": token})


## Puts `pieces` in the account's Armory on the server.
func _give(token: String, pieces: Array) -> void:
	var held := _vault(token)
	var chest: Dictionary = held.chest
	chest["pieces"] = pieces
	_ask({"op": "vault_put", "token": token, "rev": held.rev, "roster": held.roster, "chest": chest})


func _initialize() -> void:
	CONFIG.armory_capacity = 150
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for old in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + old))
	var rules: ServerRules = BASE_RULES.duplicate()
	rules.password_rounds = 20
	_state = ServerState.new(SaveStore.new(DIR), rules)
	var ann := _ask({"op": "register", "email": "a@x.com", "name": "Ann", "password": "longpassword", "invite": _state.ensure_bootstrap()})
	var bob := _ask({"op": "register", "email": "b@x.com", "name": "Bob", "password": "longpassword",
		"invite": _ask({"op": "make_access", "token": ann.token}).token})
	var eve := _ask({"op": "register", "email": "e@x.com", "name": "Eve", "password": "longpassword",
		"invite": _ask({"op": "make_access", "token": ann.token}).token})
	var code: String = _ask({"op": "create_kingdom", "token": ann.token, "name": "Ember"}).code
	var invite: String = _ask({"op": "make_invite", "token": ann.token, "kingdom": code}).token
	_check(_ask({"op": "join", "token": bob.token, "invite": invite}).get("ok", false), "Bob joins the Kingdom")
	var a := _piece(0)
	var b := _piece(1)
	_give(ann.token, [a, b])
	var ann_rev := int(_vault(ann.token).rev)

	_check(_ask({"op": "bank_get", "token": ann.token, "kingdom": code}).pieces.is_empty(), "the bank starts empty")
	var put := _ask({"op": "bank_put", "token": ann.token, "kingdom": code, "piece": a})
	_check(put.get("ok", false) and put.pieces.size() == 1, "a member puts a piece in the bank")
	_check(_vault(ann.token).chest.pieces.size() == 1 and int(_vault(ann.token).rev) > ann_rev,
		"it leaves their Armory (the vault moves on)")
	_check(_ask({"op": "bank_put", "token": ann.token, "kingdom": code, "piece": a}).get("error") == "not_found",
		"the same piece can't go in twice")
	_check(_ask({"op": "bank_get", "token": bob.token, "kingdom": code}).pieces.size() == 1, "another member sees it")
	_check(_ask({"op": "bank_get", "token": eve.token, "kingdom": code}).get("error") == "forbidden", "an outsider sees nothing")
	_check(_ask({"op": "bank_take", "token": eve.token, "kingdom": code, "piece": a}).get("error") == "forbidden", "and takes nothing")
	_check(_ask({"op": "bank_put", "token": bob.token, "kingdom": code, "piece": b}).get("error") == "not_found",
		"a member can't put in a piece that is another's")
	_check(_ask({"op": "bank_put", "token": bob.token, "kingdom": code, "piece": "junk"}).get("error") == "invalid", "junk is refused")

	# Another member takes it out: it lands in their Armory, not Ann's.
	var took := _ask({"op": "bank_take", "token": bob.token, "kingdom": code, "piece": a})
	_check(took.get("ok", false) and took.pieces.is_empty(), "another member takes it out")
	_check(_vault(bob.token).chest.pieces.size() == 1, "into their own Armory")
	_check(_ask({"op": "bank_take", "token": ann.token, "kingdom": code, "piece": a}).get("error") == "not_found",
		"it can't be taken twice")

	# A full Armory refuses a take, a full bank a put.
	_ask({"op": "bank_put", "token": bob.token, "kingdom": code, "piece": a})
	var full := []
	for k in CONFIG.armory_capacity:
		full.append(_piece(k + 2))
	_give(bob.token, full)
	_check(_ask({"op": "bank_take", "token": bob.token, "kingdom": code, "piece": a}).get("error") == "armory_full", "a full Armory refuses")
	_check(_ask({"op": "bank_get", "token": bob.token, "kingdom": code}).pieces.size() == 1, "and the piece stays in the bank")
	var held: Array = _state.bank(code).pieces
	while held.size() < CONFIG.kingdom_capacity:
		held.append(_piece(held.size()))
	_check(_ask({"op": "bank_put", "token": ann.token, "kingdom": code, "piece": b}).get("error") == "bank_full", "a full bank refuses")

	# Kept across a restart.
	_state.store.write("bank_%s" % code, _state.bank(code))
	var again := ServerState.new(SaveStore.new(DIR), rules)
	_check(again.bank(code).pieces.size() == CONFIG.kingdom_capacity, "the bank is kept")

	# Deleting the Kingdom hands its pieces to the owner's Armory, past the limit if need be.
	var before: int = _vault(ann.token).chest.pieces.size()
	var in_bank: int = _state.bank(code).pieces.size()
	_check(_ask({"op": "delete_kingdom", "token": bob.token, "kingdom": code}).get("error") == "forbidden", "only the owner deletes the Kingdom")
	_check(_ask({"op": "delete_kingdom", "token": ann.token, "kingdom": code}).get("ok", false), "the owner deletes the Kingdom")
	_check(_vault(ann.token).chest.pieces.size() == before + in_bank, "its bank's %d pieces went to the owner's Armory" % in_bank)
	_check(_state.bank(code).pieces.is_empty(), "and the bank is empty")
	if _failures.is_empty():
		print("test_kingdom_bank_server: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)

