extends SceneTree
## Headless test for the server's account vault (AccountVault, the vault_get
## and vault_put requests): each account's characters and chest are kept by
## the server, cleaned on the way in, versioned so a device that is behind
## can't overwrite a newer copy, saved, and private to the account. Run with:
##   godot --headless --path . --script res://tests/test_vault.gd

const BASE_RULES: ServerRules = preload("res://data/server_rules.tres")
const DIR := "user://test_vault"

var _failures: Array[String] = []


func _initialize() -> void:
	var d := DirAccess.open(DIR)
	if d != null:
		for f in d.get_files():
			d.remove(f)
	var rules: ServerRules = BASE_RULES.duplicate()
	rules.password_rounds = 20
	var s := ServerState.new(SaveStore.new(DIR), rules)
	var ann := _register(s, "ann@x.com", "Ann", s.ensure_bootstrap())
	var bob := _register(s, "bob@x.com", "Bob", _ask(s, {"op": "make_access", "token": ann.token}).token)

	_check(_ask(s, {"op": "vault_get", "token": "nope"}).error == "bad_token", "the vault needs a sign-in")
	var fresh := _ask(s, {"op": "vault_get", "token": ann.token})
	_check(fresh.ok and fresh.rev == 0, "a new account's vault is at revision 0")
	_check(fresh.roster.slots == [null, null, null], "with no characters")
	_check(fresh.chest.pieces.is_empty() and fresh.chest.gold == 0, "and an empty chest")

	var una := CharacterSheet.new()
	una.name = "Una"
	una.level = 99
	una.stats[0] = 5000
	var roster := {"slots": [una.to_dict(), {"name": ""}, "garbage"]}
	var chest := {"gold": 250, "gems": [0, 2], "jewels": [1, 2, 3],
			"pieces": [{"path": "res://nothing.tres"}, {"path": "res://scripts/sim/combat_sim.gd"}]}
	var stale := _ask(s, {"op": "vault_put", "token": ann.token, "rev": 4, "roster": roster, "chest": chest})
	_check(stale.error == "stale" and stale.rev == 0 and stale.roster.slots == [null, null, null], "a device that is behind is told the server's copy")
	var put := _ask(s, {"op": "vault_put", "token": ann.token, "rev": 0, "roster": roster, "chest": chest})
	_check(put.ok and put.rev == 1, "a put at the right revision is kept")
	var got := _ask(s, {"op": "vault_get", "token": ann.token})
	_check(got.rev == 1 and got.roster.slots[0].name == "Una", "and read back")
	var rules_max: int = AccountVault.rules().max_level
	_check(got.roster.slots[0].level == rules_max, "a level past the maximum is cut to it")
	_check(got.roster.slots[0].stats[0] <= rules_max * 6, "and so are the stats")
	_check(got.roster.slots[1] == null and got.roster.slots[2] == null, "a slot without a name or a character is empty")
	_check(got.chest.gold == 250 and got.chest.gems == [0, 2] and got.chest.jewels == [1, 2, 3], "the chest's gold, gems and jewels are kept")
	_check(got.chest.pieces.is_empty(), "pieces that are not gear are dropped")
	_check(_ask(s, {"op": "vault_put", "token": ann.token, "rev": 0, "roster": roster}).error == "stale", "an old revision is refused after a put")

	# A put without a chest keeps the chest, and the other way round.
	var only_roster := _ask(s, {"op": "vault_put", "token": ann.token, "rev": 1, "roster": {"slots": []}})
	_check(only_roster.ok and _ask(s, {"op": "vault_get", "token": ann.token}).chest.gold == 250, "a put without a chest keeps the chest")

	_check(_ask(s, {"op": "vault_get", "token": bob.token}).roster.slots == [null, null, null], "another account's vault is its own")
	_check(_ask(s, {"op": "vault_put", "token": ann.token, "rev": 2, "roster": "x"}).error == "invalid_vault", "a roster that is not a dictionary is refused")
	var huge := {"slots": [], "pad": "x".repeat(AccountVault.MAX_BYTES)}
	_check(_ask(s, {"op": "vault_put", "token": ann.token, "rev": 2, "roster": huge}).error == "too_big", "a vault that is too big is refused")

	var before := SaveStore.new(DIR).read("vault_%d_before" % ann.account.id)
	_check(before.get("rev", -1) == 1 and before.chest.gold == 250, "the copy before the last put is kept too")

	# Kept across a restart.
	var again := ServerState.new(SaveStore.new(DIR), rules)
	var login := _ask(again, {"op": "login", "email": "ann@x.com", "password": "longpassword"})
	var back := _ask(again, {"op": "vault_get", "token": login.token})
	_check(back.rev == 2 and back.chest.gold == 250, "the vault survives a restart")

	if _failures.is_empty():
		print("test_vault: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _ask(s: ServerState, op: Dictionary) -> Dictionary:
	var got := [{"ok": false, "error": "no answer"}]
	s.handle(op, func(answer: Dictionary): got[0] = answer)
	return got[0]


func _register(s: ServerState, email: String, name: String, invite: String) -> Dictionary:
	return _ask(s, {"op": "register", "email": email, "name": name, "password": "longpassword", "invite": invite})
