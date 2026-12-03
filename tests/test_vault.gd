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
	_check(fresh.roster.slots == [null, null, null, null, null], "with no characters")
	_check(CharacterRoster.SLOTS == 5 and fresh.roster.slots.size() == 5, "an account has 5 character slots")
	_check(fresh.chest.pieces.is_empty() and fresh.chest.gold == 0, "and an empty chest")

	var una := CharacterSheet.new()
	una.name = "Una"
	una.level = 99
	una.stats[0] = 5000
	var roster := {"slots": [una.to_dict(), {"name": ""}, "garbage"]}
	var chest := {"gold": 250, "attributes": [0, 2], "jewels": [1, 2, 3],
			"pieces": [{"path": "res://nothing.tres"}, {"path": "res://scripts/sim/combat_sim.gd"}]}
	var stale := _ask(s, {"op": "vault_put", "token": ann.token, "rev": 2, "roster": roster, "chest": chest})
	_check(stale.error == "stale" and stale.rev == 0 and stale.roster.slots == [null, null, null, null, null], "a device that is behind is told the server's copy")
	var put := _ask(s, {"op": "vault_put", "token": ann.token, "rev": 0, "roster": roster, "chest": chest})
	_check(put.ok and put.rev == 1, "a put at the right revision is kept")
	var got := _ask(s, {"op": "vault_get", "token": ann.token})
	_check(got.rev == 1 and got.roster.slots[0].name == "Una", "and read back")
	var rules_max: int = AccountVault.rules().max_level
	_check(got.roster.slots[0].level == rules_max, "a level past the maximum is cut to it")
	_check(got.roster.slots[0].stats[0] <= rules_max * 6, "and so are the stats")
	_check(got.roster.slots[1] == null and got.roster.slots[2] == null, "a slot without a name or a character is empty")
	_check(got.chest.gold == 250 and not got.chest.has("attributes") and got.chest.jewels == [1, 2, 3, 0, 0], "the chest's gold and jewels are kept, an old attribute pouch is dropped")
	_check(got.chest.pieces.is_empty(), "pieces that are not gear are dropped")
	_check(_ask(s, {"op": "vault_put", "token": ann.token, "rev": 0, "roster": roster}).error == "stale", "an old revision is refused after a put")

	# A put without a chest keeps the chest, and the other way round.
	var only_roster := _ask(s, {"op": "vault_put", "token": ann.token, "rev": 1, "roster": {"slots": []}})
	_check(only_roster.ok and _ask(s, {"op": "vault_get", "token": ann.token}).chest.gold == 250, "a put without a chest keeps the chest")

	_check(_ask(s, {"op": "vault_get", "token": bob.token}).roster.slots == [null, null, null, null, null], "another account's vault is its own")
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

	# Settings (the Combat options) ride along, cleaned, and a put without them keeps them.
	_check(_ask(again, {"op": "vault_get", "token": login.token}).settings == {}, "a new vault holds no settings")
	var with_settings := _ask(again, {"op": "vault_put", "token": login.token, "rev": 2, "roster": {"slots": []},
			"settings": {"auto_flags": 7, "asked": true, "junk": 1}})
	_check(with_settings.ok and _ask(again, {"op": "vault_get", "token": login.token}).settings == {"auto_flags": 7, "asked": true}, "settings are kept, unknown keys dropped")
	_check(_ask(again, {"op": "vault_put", "token": login.token, "rev": 3, "roster": {"slots": []}}).ok and _ask(again, {"op": "vault_get", "token": login.token}).settings.auto_flags == 7, "a put without settings keeps them")
	_check(_ask(again, {"op": "vault_get", "token": bob.token}).settings == {}, "and they are the account's own")

	# A solo run in progress: one per kind, the account's own, bounded.
	_check(_ask(again, {"op": "run_get", "token": login.token}).runs == {"dungeon": "", "survivor": ""}, "an account starts with no run in progress")
	_check(_ask(again, {"op": "run_put", "token": login.token, "kind": "dungeon", "text": "abc"}).ok, "a run is kept")
	_check(_ask(again, {"op": "run_get", "token": login.token}).runs == {"dungeon": "abc", "survivor": ""}, "and given back")
	_check(_ask(again, {"op": "run_get", "token": bob.token}).runs.dungeon == "", "to its own account only")
	_check(_ask(again, {"op": "run_put", "token": login.token, "kind": "arena", "text": "abc"}).error == "invalid_run", "an unknown kind is refused")
	_check(_ask(again, {"op": "run_put", "token": login.token, "kind": "dungeon", "text": "x".repeat(rules.run_max_bytes + 1)}).error == "too_big", "a run that is too big is refused")
	_check(_ask(again, {"op": "run_put", "token": login.token, "kind": "dungeon", "text": ""}).ok and _ask(again, {"op": "run_get", "token": login.token}).runs.dungeon == "", "an empty text takes it off")

	# What the player was taught rides in the settings: names only ever add, a put without progress keeps it.
	var rev_p := int(_ask(again, {"op": "vault_get", "token": login.token}).rev)
	_check(_ask(again, {"op": "vault_put", "token": login.token, "rev": rev_p, "roster": {"slots": []},
			"settings": {"auto_flags": 7, "progress": {"lessons": ["move", "combo", 5, "x".repeat(200)], "tour_offered": true,
				"tips": ["dodge"], "gate": [2, 3], "junk": 1}}}).ok, "progress is taken")
	var kept: Dictionary = _ask(again, {"op": "vault_get", "token": login.token}).settings.progress
	_check(kept == {"lessons": ["combo", "move"], "tour_offered": true, "tips": ["dodge"], "gate": [2, 3]}, "progress is cleaned: %s" % kept)
	_check(_ask(again, {"op": "vault_put", "token": login.token, "rev": rev_p + 1, "roster": {"slots": []},
			"settings": {"auto_flags": 7}}).ok, "an older build sends settings without progress")
	_check(_ask(again, {"op": "vault_get", "token": login.token}).settings.progress == kept, "and the progress stays")
	_check(_ask(again, {"op": "vault_put", "token": login.token, "rev": rev_p + 2, "roster": {"slots": []},
			"settings": {"progress": {"lessons": ["parry"], "gate": [1, 0]}}}).ok, "another device knows other lessons")
	var joined: Dictionary = _ask(again, {"op": "vault_get", "token": login.token}).settings.progress
	_check(joined.lessons == ["combo", "move", "parry"] and joined.gate == [1, 0] and joined.tips == ["dodge"], "lessons join, the gate is the last one: %s" % joined)



	# The Tutorial's feedback inbox: any signed-in player writes, only the owner reads.
	var note := _ask(again, {"op": "send_feedback", "token": bob.token, "text": "  the dodge is too fast  ", "where": "Beginner, lesson 2, step 1"})
	_check(note.ok, "a signed-in player sends a note")
	_check(_ask(again, {"op": "send_feedback", "token": "nope", "text": "x"}).error == "bad_token", "a note needs a sign-in")
	_check(_ask(again, {"op": "send_feedback", "token": bob.token, "text": "   "}).error == "empty", "an empty note is refused")
	_check(_ask(again, {"op": "feedback_list", "token": bob.token}).error == "forbidden", "only the owner reads the inbox")
	var inbox := _ask(again, {"op": "feedback_list", "token": login.token})
	_check(inbox.ok and inbox.notes.size() == 1 and inbox.notes[0].text == "the dodge is too fast" and inbox.notes[0].name == "Bob" and inbox.notes[0].where == "Beginner, lesson 2, step 1", "the owner reads it with the sender")
	_ask(again, {"op": "send_feedback", "token": bob.token, "text": "x".repeat(2000)})
	_check(_ask(again, {"op": "feedback_list", "token": login.token}).notes[1].text.length() == rules.feedback_text_max, "a long note is cut")
	var last := {}
	for i in rules.feedback_per_account:
		last = _ask(again, {"op": "send_feedback", "token": bob.token, "text": "n%d" % i})
	_check(last.get("error", "") == "too_many", "one account keeps only so many notes")

	_test_allowance(rules)
	_test_trusted(rules)

	if _failures.is_empty():
		print("test_vault: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


var _now := 1000000


## The vault check: what a save may add beyond what the server granted. Off by
## default since 2026-11-01 (the device is trusted); the check is turned on here.
func _test_allowance(base: ServerRules) -> void:
	var rules: ServerRules = base.duplicate()
	rules.vault_check = true
	rules.allow_xp_start = 3000
	rules.allow_xp_cap = 6000
	rules.allow_xp_per_minute = 30
	rules.allow_gold_start = 500
	rules.allow_gold_cap = 800
	rules.allow_gold_per_minute = 5
	var dir := DIR + "_allow"
	var d := DirAccess.open(dir)
	if d != null:
		for f in d.get_files():
			d.remove(f)
	var s := ServerState.new(SaveStore.new(dir), rules)
	s.kingdoms.clock = func() -> int: return _now
	var cat := _register(s, "cat@x.com", "Cat", s.ensure_bootstrap())
	var token: String = cat.token
	var rev := [0]
	var top: int = AccountVault.rules().max_level
	var rules_of := AccountVault.rules()
	var barb := CharacterSheet.new()
	barb.name = "Barb"
	barb.archetype = &"barbarian"
	barb.stats[0] = 6
	var put := func(sheet: CharacterSheet, gold := 0) -> Dictionary:
		var answer := _ask(s, {"op": "vault_put", "token": token, "rev": rev[0], "roster": {"slots": [sheet.to_dict(), null, null]}, "chest": {"gold": gold}})
		if answer.ok:
			rev[0] = int(answer.rev)
		return _ask(s, {"op": "vault_get", "token": token})
	var held: Dictionary = put.call(barb)
	_check(held.roster.slots[0].level == 1, "a new level 1 character costs nothing")
	# A level 5 character: 450 + 1350 + 2700 + 3600 = 8100 XP.
	var claimed := CharacterSheet.from_dict(barb.to_dict())
	claimed.level = 5
	claimed.stats[0] = 30
	var cut: Dictionary = put.call(claimed)
	var kept := CharacterSheet.from_dict(cut.roster.slots[0])
	_check(AccountVault.total_xp(kept.level, kept.xp) == 3000 and kept.level == 3, "a level past the allowance is cut back to what it pays for (level 3 and 1200 XP)")
	_check(kept.spent_points() <= CharacterSheet.points_at(kept.picked(), rules_of), "and its stat points to the levels handled")
	var again: Dictionary = put.call(claimed)
	_check(CharacterSheet.from_dict(again.roster.slots[0]).level == 3, "the allowance is spent: the same claim gets nothing more")
	_now += 60 * 30
	var later: Dictionary = put.call(claimed)
	_check(AccountVault.total_xp(CharacterSheet.from_dict(later.roster.slots[0]).level, CharacterSheet.from_dict(later.roster.slots[0]).xp) == 3000 + 900,
			"it refills with time (30 XP a minute)")
	_now += 60 * 100000
	var full: Dictionary = put.call(claimed)
	_check(CharacterSheet.from_dict(full.roster.slots[0]).level == 5, "and a long wait pays for the level")
	# Gold.
	var rich: Dictionary = put.call(claimed, 100000)
	_check(int(rich.chest.gold) == 800, "gold is cut to the held gold plus the allowance (the cap, 800)")
	var spent: Dictionary = put.call(claimed, 100)
	_check(int(spent.chest.gold) == 100, "spending gold is always fine")
	# A server grant is not charged to the allowance.
	s.grant(cat.account.id, func(vault: Dictionary):
		var sheet := CharacterSheet.from_dict(vault.roster.slots[0])
		sheet.level = 8
		vault.roster.slots[0] = sheet.to_dict())
	var after := _ask(s, {"op": "vault_get", "token": token})
	rev[0] = int(after.rev)
	var granted: Dictionary = put.call(CharacterSheet.from_dict(after.roster.slots[0]))
	_check(CharacterSheet.from_dict(granted.roster.slots[0]).level == 8, "what the server granted is kept when the device saves it back")
	# Another archetype in the slot starts from nothing.
	var wiz := CharacterSheet.new()
	wiz.name = "Wiz"
	wiz.archetype = &"wizard"
	wiz.level = top
	var swapped: Dictionary = put.call(wiz)
	_check(CharacterSheet.from_dict(swapped.roster.slots[0]).level < top, "a different character in a slot is charged in full")


## Without the vault check (the default) a save is kept as the device sends it.
func _test_trusted(base: ServerRules) -> void:
	var rules: ServerRules = base.duplicate()
	rules.vault_check = false
	var dir := DIR + "_trusted"
	var d := DirAccess.open(dir)
	if d != null:
		for f in d.get_files():
			d.remove(f)
	var s := ServerState.new(SaveStore.new(dir), rules)
	var dee := _register(s, "dee@x.com", "Dee", s.ensure_bootstrap())
	var top: int = AccountVault.rules().max_level
	var hero := CharacterSheet.new()
	hero.name = "Hero"
	hero.archetype = &"barbarian"
	hero.level = top
	hero.stats[0] = 60
	var answer := _ask(s, {"op": "vault_put", "token": dee.token, "rev": 0, "roster": {"slots": [hero.to_dict(), null, null]}, "chest": {"gold": 1000000}})
	var held := _ask(s, {"op": "vault_get", "token": dee.token})
	_check(answer.ok and CharacterSheet.from_dict(held.roster.slots[0]).level == top, "a trusted save keeps a level %d character made offline" % top)
	_check(int(held.chest.gold) == 1000000, "and all its gold")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _ask(s: ServerState, op: Dictionary) -> Dictionary:
	var got := [{"ok": false, "error": "no answer"}]
	s.handle(op, func(answer: Dictionary): got[0] = answer)
	return got[0]


func _register(s: ServerState, email: String, name: String, invite: String) -> Dictionary:
	return _ask(s, {"op": "register", "email": email, "name": name, "password": "longpassword", "invite": invite})
