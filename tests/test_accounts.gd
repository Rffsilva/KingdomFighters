extends SceneTree
## Headless tests for the game server's accounts and Kingdoms (AccountBook,
## KingdomBook, ServerState with the dev sign-in): invite links (uses,
## expiry, limits), roles (admins invite and kick players, only the owner
## touches admins, the owner can't be kicked), sign-ins and saving. Run with:
##   godot --headless --path . --script res://tests/test_accounts.gd

const RULES: ServerRules = preload("res://data/server_rules.tres")
const DIR := "user://test_accounts"

var _failures: Array[String] = []
var _now := 1000000


func _initialize() -> void:
	_clean(DIR)
	_test_discord_parsing()
	_test_books()
	_test_invites()
	_test_roles()
	_test_state()
	_test_saving()
	if _failures.is_empty():
		print("test_accounts: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


## Empties a folder of an earlier run.
func _clean(dir: String) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for sub in d.get_directories():
		_clean(dir + "/" + sub)
		d.remove(sub)
	for f in d.get_files():
		d.remove(f)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _clock() -> int:
	return _now


func _test_discord_parsing() -> void:
	_check(DiscordIdentity.parse_token(200, '{"access_token":"abc","token_type":"Bearer"}') == "abc", "the access token is read")
	_check(DiscordIdentity.parse_token(400, '{"error":"invalid_grant"}') == "", "a refused code gives no token")
	_check(DiscordIdentity.parse_token(200, "nonsense") == "", "nonsense gives no token")
	var user := DiscordIdentity.parse_user(200, '{"id":"123","username":"rick","global_name":"Ricardo"}')
	_check(user.ok and user.id == "123" and user.name == "Ricardo", "the display name is used")
	user = DiscordIdentity.parse_user(200, '{"id":"9","username":"rick","global_name":null}')
	_check(user.ok and user.name == "rick", "the username is used with no display name")
	_check(not DiscordIdentity.parse_user(401, "{}").ok, "an unauthorized answer is not a user")
	_check(not DiscordIdentity.parse_user(200, '{"username":"x"}').ok, "no id is not a user")


func _test_books() -> void:
	var accounts := AccountBook.new()
	accounts.clock = _clock
	var a := accounts.create("d1", "Ann")
	var b := accounts.create("d2", "Bob")
	_check(a.owner and not b.owner, "the first account is the owner")
	_check(accounts.find_discord("d2").id == b.id and accounts.find_discord("zz").is_empty(), "accounts are found by Discord id")
	var token := accounts.open_session(a.id, 90)
	_check(accounts.account_for(token, 90).id == a.id, "a sign-in names its account")
	_check(accounts.account_for("nope", 90).is_empty(), "an unknown sign-in names nobody")
	_now += 91 * 86400
	_check(accounts.account_for(token, 90).is_empty(), "an unused sign-in expires")
	_now = 1000000
	var token2 := accounts.open_session(b.id, 90)
	_now += 60 * 86400
	_check(not accounts.account_for(token2, 90).is_empty(), "a sign-in is still good after 60 days")
	_now += 60 * 86400
	_check(not accounts.account_for(token2, 90).is_empty(), "using a sign-in renews it")
	accounts.disable(b.id)
	_check(accounts.account_for(token2, 90).is_empty(), "a disabled account is signed out")
	_now = 1000000


func _kingdoms() -> KingdomBook:
	var k := KingdomBook.new(RULES)
	k.clock = _clock
	return k


func _test_invites() -> void:
	var k := _kingdoms()
	var made := k.create(1, "  Home  ")
	_check(made.ok and k.kingdoms[made.code].name == "Home", "a Kingdom is made with a tidy name")
	_check(not k.create(1, "   ").ok, "a Kingdom needs a name")
	for i in RULES.max_owned_kingdoms - 1:
		k.create(1, "K%d" % i)
	_check(not k.create(1, "one too many").ok, "an account owns only so many Kingdoms")
	var code: String = made.code
	_check(k.role_of(code, 1) == "admin", "the maker is an admin")
	_check(not k.make_invite(code, 2).ok, "a stranger can't make a link")
	var inv := k.make_invite(code, 1)
	_check(inv.ok and inv.uses == RULES.invite_uses, "an admin makes a link")
	_check(k.invite_info(inv.token).valid and k.invite_info(inv.token).kingdom_name == "Home", "a link says where it leads")
	var joined := k.redeem(inv.token, 2)
	_check(joined.ok and joined.kingdom == code and k.role_of(code, 2) == "player", "using a link joins as a player")
	_check(k.invites[inv.token].uses == RULES.invite_uses - 1, "a use is counted")
	k.redeem(inv.token, 2)
	_check(k.invites[inv.token].uses == RULES.invite_uses - 1, "a member using the link again costs no use")
	for i in RULES.invite_uses - 1:
		k.redeem(inv.token, 100 + i)
	_check(not k.redeem(inv.token, 999).ok, "a link stops working after its uses")
	var expiring := k.make_invite(code, 1)
	_now += RULES.invite_days * 86400 + 1
	_check(not k.invite_info(expiring.token).valid and not k.redeem(expiring.token, 50).ok, "a link expires")
	_now = 1000000
	var fresh := k.make_invite(code, 1)
	_check(k.revoke_invite(fresh.token, 2).get("ok", false) == false, "a player can't revoke a link")
	_check(k.revoke_invite(fresh.token, 1).ok and not k.invite_info(fresh.token).valid, "an admin revokes a link")
	# The server's own first link leads nowhere but account creation.
	var boot := k.make_invite("", 0)
	_check(k.invite_info(boot.token).valid and boot.uses == 1, "the first account's link works once")
	_check(k.redeem(boot.token, 7).kingdom == "" and not k.invite_info(boot.token).valid, "it creates no membership and is used up")
	var small := RULES.duplicate()
	small.max_members = 2
	var tiny := KingdomBook.new(small)
	tiny.clock = _clock
	var t: String = tiny.create(1, "Tiny").code
	var ti := tiny.make_invite(t, 1)
	_check(tiny.redeem(ti.token, 2).ok and tiny.redeem(ti.token, 3).get("error") == "full", "a full Kingdom takes nobody")
	var capped := RULES.duplicate()
	capped.invites_per_day = 2
	var limited := KingdomBook.new(capped)
	limited.clock = _clock
	var l: String = limited.create(1, "L").code
	limited.make_invite(l, 1)
	limited.make_invite(l, 1)
	_check(limited.make_invite(l, 1).get("error") == "limit", "an account makes only so many links a day")


func _test_roles() -> void:
	var k := _kingdoms()
	var code: String = k.create(1, "Roles").code
	for id in [2, 3, 4]:
		k.redeem(k.make_invite(code, 1).token, id)
	_check(k.set_role(code, 1, 2, "admin").ok and k.is_admin(code, 2), "the owner makes an admin")
	_check(not k.set_role(code, 2, 3, "admin").ok, "an admin can't make admins")
	_check(k.kick(code, 2, 3).ok and k.role_of(code, 3) == "", "an admin kicks a player")
	_check(not k.kick(code, 3, 4).ok, "a player can't kick")
	k.set_role(code, 1, 4, "admin")
	_check(not k.kick(code, 2, 4).ok, "an admin can't kick another admin")
	_check(k.kick(code, 1, 4).ok, "the owner kicks an admin")
	_check(not k.kick(code, 2, 1).ok, "nobody kicks the owner")
	_check(not k.kick(code, 2, 2).ok, "nobody kicks themselves (they leave)")
	_check(k.leave(code, 2).ok and k.role_of(code, 2) == "", "a member leaves")
	_check(not k.leave(code, 1).ok, "the owner can't leave")
	_check(not k.delete(code, 2).ok and k.delete(code, 1).ok and not k.kingdoms.has(code), "only the owner deletes a Kingdom")


func _state(dir: String) -> ServerState:
	var s := ServerState.new(SaveStore.new(dir), DevIdentity.new(), RULES)
	s.accounts.clock = _clock
	s.kingdoms.clock = _clock
	return s


## Runs a request on the state and returns the answer (they all answer at once).
func _ask(s: ServerState, op: Dictionary) -> Dictionary:
	var got := [{"ok": false, "error": "no answer"}]
	s.handle(op, func(answer: Dictionary): got[0] = answer)
	return got[0]


func _test_state() -> void:
	var s := _state(DIR + "/state")
	_check(_ask(s, {"op": "kingdoms", "token": "x"}).error == "bad_token", "asking without a sign-in is refused")
	_check(_ask(s, {"op": "login", "code": "dev:1:Ann"}).error == "not_invited", "an unknown player needs an invite")
	_check(_ask(s, {"op": "login", "code": "garbage"}).error == "login_failed", "a bad code fails")
	var boot := s.ensure_bootstrap()
	_check(boot != "" and s.ensure_bootstrap() == boot, "the bootstrap link is made once")
	var ann := _ask(s, {"op": "login", "code": "dev:1:Ann", "invite": boot})
	_check(ann.ok and ann.account.owner and ann.account.name == "Ann", "the first sign-in makes the owner")
	_check(s.ensure_bootstrap() == "", "no bootstrap link once there is an account")
	var t: String = ann.token
	var home := _ask(s, {"op": "create_kingdom", "token": t, "name": "Home"})
	_check(home.ok, "Ann makes a Kingdom")
	var inv := _ask(s, {"op": "make_invite", "token": t, "kingdom": home.code})
	_check(_ask(s, {"op": "invite_info", "invite": inv.token}).kingdom_name == "Home", "anyone can look at a link before signing in")
	var bob := _ask(s, {"op": "login", "code": "dev:2:Bob", "invite": inv.token})
	_check(bob.ok and bob.joined == home.code and not bob.account.owner, "Bob signs in with the link and joins")
	var again := _ask(s, {"op": "login", "code": "dev:2:Bob"})
	_check(again.ok and again.account.id == bob.account.id, "Bob signs in again with no link")
	_check(_ask(s, {"op": "login", "token": bob.token}).ok, "a saved sign-in resumes")
	var list: Array = _ask(s, {"op": "kingdoms", "token": bob.token}).kingdoms
	_check(list.size() == 1 and list[0].role == "player" and list[0].members == 2, "Bob sees his Kingdom as a player")
	var members: Array = _ask(s, {"op": "members", "token": bob.token, "kingdom": home.code}).members
	_check(members.size() == 2 and members[0].name == "Ann", "members are listed with their names")
	_check(_ask(s, {"op": "members", "token": t, "kingdom": "ZZZZZ"}).error == "forbidden", "a stranger sees no members")
	_check(_ask(s, {"op": "make_invite", "token": bob.token, "kingdom": home.code}).error == "forbidden", "a player makes no link")
	var ended := []
	s.membership_ended.connect(func(k: String, a: int): ended.append([k, a]))
	_check(_ask(s, {"op": "kick", "token": t, "kingdom": home.code, "account": bob.account.id}).ok, "Ann kicks Bob")
	_check(ended == [[home.code, bob.account.id]], "the gateway is told")
	_check(_ask(s, {"op": "kingdoms", "token": bob.token}).kingdoms.is_empty(), "Bob has no Kingdom now")
	var cat := _ask(s, {"op": "login", "code": "dev:3:Cat", "invite": _ask(s, {"op": "make_invite", "token": t, "kingdom": home.code}).token})
	_check(_ask(s, {"op": "accept", "token": bob.token, "invite": _ask(s, {"op": "make_invite", "token": t, "kingdom": home.code}).token}).ok, "Bob rejoins with a new link")
	var disabled := []
	s.account_disabled.connect(func(a: int): disabled.append(a))
	_check(_ask(s, {"op": "disable", "token": bob.token, "account": cat.account.id}).error == "forbidden", "only the owner disables accounts")
	_check(_ask(s, {"op": "disable", "token": t, "account": cat.account.id}).ok and disabled == [cat.account.id], "the owner disables Cat")
	_check(_ask(s, {"op": "kingdoms", "token": cat.token}).error == "bad_token", "a disabled account is signed out")
	_check(_ask(s, {"op": "login", "code": "dev:3:Cat"}).error == "disabled", "and can't sign in again")


func _test_saving() -> void:
	var s := _state(DIR + "/saving")
	var boot := s.ensure_bootstrap()
	var ann := _ask(s, {"op": "login", "code": "dev:1:Ann", "invite": boot})
	var home := _ask(s, {"op": "create_kingdom", "token": ann.token, "name": "Kept"})
	var inv := _ask(s, {"op": "make_invite", "token": ann.token, "kingdom": home.code})
	var reloaded := _state(DIR + "/saving")
	_check(_ask(reloaded, {"op": "kingdoms", "token": ann.token}).kingdoms.size() == 1, "accounts, sign-ins and Kingdoms survive a restart")
	_check(reloaded.kingdoms.invite_info(inv.token).valid, "so do invite links")
	_check(reloaded.accounts.next_id == 2 and reloaded.accounts.find_discord("dev-1").name == "Ann", "and Discord ids")
	var store := SaveStore.new(DIR + "/plain")
	_check(store.write("doc", {"a": 1}) and store.read("doc").get("a") == 1, "the store reads what it wrote")
	_check(store.read("missing").is_empty(), "a missing document is empty")
