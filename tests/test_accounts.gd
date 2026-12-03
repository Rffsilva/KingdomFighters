extends SceneTree
## Headless tests for the game server's accounts and Kingdoms (AccountBook,
## KingdomBook, ServerState, Passwords): invite links (single use, expiry,
## limits), roles (admins invite and kick players, only the owner touches
## admins, the owner can't be kicked), email and password accounts, recovery
## by key and by mailed code, and saving. Run with:
##   godot --headless --path . --script res://tests/test_accounts.gd

const BASE_RULES: ServerRules = preload("res://data/server_rules.tres")
const DIR := "user://test_accounts"

var RULES: ServerRules
var _failures: Array[String] = []
var _now := 1000000


func _initialize() -> void:
	_clean(DIR)
	# Few rounds, so the passwords hash quickly here.
	RULES = BASE_RULES.duplicate()
	RULES.password_rounds = 20
	_test_passwords()
	_test_books()
	_test_invites()
	_test_roles()
	_test_state()
	_test_kingdom_register()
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


func _test_passwords() -> void:
	var record := Passwords.make("correct horse", 20)
	_check(Passwords.check("correct horse", record), "the right password passes")
	_check(not Passwords.check("correct horsf", record) and not Passwords.check("", record), "a wrong one fails")
	_check(not Passwords.check("x", {}), "no record never passes")
	_check(record.hash != "correct horse" and record.salt != "", "the text is not kept")
	_check(Passwords.make("correct horse", 20).hash != record.hash, "each record has its own salt")
	_check(AccountBook.is_email("ann@example.com", 120) and not AccountBook.is_email("ann", 120), "an email needs an @")
	_check(not AccountBook.is_email("a b@example.com", 120) and not AccountBook.is_email("@example.com", 120), "and no spaces or empty name")
	_check(not AccountBook.is_email("ann@example", 120) and not AccountBook.is_email("a@@b.com", 120), "and a dot after it, one @")
	_check(AccountBook.clean_email("  Ann@Example.COM ") == "ann@example.com", "emails are compared in lower case")
	var key := ServerState.new_recovery_key()
	_check(key.length() == 19 and ServerState.clean_secret(key).length() == 16, "a recovery key is 16 letters in four groups")
	_check(ServerState.clean_secret(key.to_lower().replace("-", " ")) == ServerState.clean_secret(key), "and is read in any case with spaces")


func _test_books() -> void:
	var accounts := AccountBook.new()
	accounts.clock = _clock
	var a := accounts.create("ann@x.com", "Ann", {})
	var b := accounts.create("bob@x.com", "Bob", {})
	_check(a.owner and not b.owner, "the first account is the owner")
	_check(accounts.find_email("BOB@x.com").id == b.id and accounts.find_email("zz@x.com").is_empty(), "accounts are found by email")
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
	var multi := RULES.duplicate()
	multi.invite_uses = 3
	var k := KingdomBook.new(multi)
	k.clock = _clock
	var solo := _kingdoms()
	var single: String = solo.create(1, "Single").code
	var once := solo.make_invite(single, 1)
	_check(once.uses == 1 and solo.redeem(once.token, 2).ok and not solo.redeem(once.token, 3).ok, "a link works for one person only")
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
	_check(inv.ok and inv.uses == multi.invite_uses, "an admin makes a link")
	_check(k.invite_info(inv.token).valid and k.invite_info(inv.token).kingdom_name == "Home", "a link says where it leads")
	var joined := k.redeem(inv.token, 2)
	_check(joined.ok and joined.kingdom == code and k.role_of(code, 2) == "player", "using a link joins as a player")
	_check(k.invites[inv.token].uses == multi.invite_uses - 1, "a use is counted")
	k.redeem(inv.token, 2)
	_check(k.invites[inv.token].uses == multi.invite_uses - 1, "a member using the link again costs no use")
	for i in multi.invite_uses - 1:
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
	small.invite_uses = 5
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
	var s := ServerState.new(SaveStore.new(dir), RULES)
	s.accounts.clock = _clock
	s.kingdoms.clock = _clock
	return s


## Runs a request on the state and returns the answer (they all answer at once).
func _ask(s: ServerState, op: Dictionary) -> Dictionary:
	var got := [{"ok": false, "error": "no answer"}]
	s.handle(op, func(answer: Dictionary): got[0] = answer)
	return got[0]


## A fake mailer that keeps what it was asked to send.
class FakeMailer:
	extends Mailer
	var sent: Array[Dictionary] = []

	func enabled() -> bool:
		return true

	func send(to: String, subject: String, body: String, done: Callable) -> void:
		sent.append({"to": to, "subject": subject, "body": body})
		done.call(true)


## A Kingdom invite alone makes an account (2026-12-03): the account joins in
## the same step, the code is spent, bad codes and full Kingdoms make nothing.
func _test_kingdom_register() -> void:
	_now = 1000000
	var s := _state(DIR + "/kingdom_register")
	var ann := _register(s, "ann@x.com", "Ann", s.ensure_bootstrap())
	var home := _ask(s, {"op": "create_kingdom", "token": ann.token, "name": "Home"})
	var inv := _link(s, ann.token, home.code)
	var bob := _register(s, "bob@x.com", "Bob", inv)
	_check(bob.ok and bob.kingdom == home.code and bob.kingdom_name == "Home", "a Kingdom invite makes the account")
	var mine: Array = _ask(s, {"op": "kingdoms", "token": bob.token}).get("kingdoms", [])
	_check(mine.size() == 1 and mine[0].code == home.code and mine[0].role == "player", "and joins the Kingdom as a player")
	_check(_register(s, "cat@x.com", "Cat", inv).error == "not_invited", "the code is spent by the registration")
	_check(_ask(s, {"op": "login", "email": "cat@x.com", "password": "longpassword"}).error == "bad_login", "a refused code makes no account")
	var late := _link(s, ann.token, home.code)
	_now += RULES.invite_days * 86400 + 1
	_check(_register(s, "dan@x.com", "Dan", late).error == "not_invited", "an expired Kingdom invite is refused")
	_now = 1000000
	var last := _link(s, ann.token, home.code)
	var old_max := RULES.max_members
	RULES.max_members = 2
	var eve := _register(s, "eve@x.com", "Eve", last)
	RULES.max_members = old_max
	_check(eve.error == "full", "a full Kingdom is refused")
	_check(_ask(s, {"op": "login", "email": "eve@x.com", "password": "longpassword"}).error == "bad_login", "and makes no account")
	_check(_ask(s, {"op": "invite_info", "invite": last}).valid, "and keeps the invite")


func _register(s: ServerState, email: String, name: String, invite: String, password := "longpassword") -> Dictionary:
	return _ask(s, {"op": "register", "email": email, "name": name, "password": password, "invite": invite})


## A Kingdom invite code made by an admin.
func _link(s: ServerState, token: String, kingdom: String) -> String:
	return _ask(s, {"op": "make_invite", "token": token, "kingdom": kingdom}).token


## An access invite made by the server owner.
func _access(s: ServerState, token: String) -> String:
	return _ask(s, {"op": "make_access", "token": token}).token


func _test_state() -> void:
	var s := _state(DIR + "/state")
	_check(_ask(s, {"op": "kingdoms", "token": "x"}).error == "bad_token", "asking without a sign-in is refused")
	_check(_register(s, "ann@x.com", "Ann", "").error == "not_invited", "an account needs an invite")
	_check(_register(s, "ann@x.com", "Ann", "nonsense").error == "not_invited", "a made-up invite fails")
	var boot := s.ensure_bootstrap()
	_check(boot != "" and s.ensure_bootstrap() == boot, "the bootstrap link is made once")
	_check(_register(s, "ann.x.com", "Ann", boot).error == "bad_email", "a bad email is refused")
	_check(_register(s, "ann@x.com", "  ", boot).error == "invalid_name", "a name is needed")
	_check(_register(s, "ann@x.com", "Ann", boot, "short").error == "weak_password", "a short password is refused")
	_check(s.kingdoms.invite_info(boot).valid, "and none of those used the invite up")
	var ann := _register(s, "Ann@X.com", "Ann", boot)
	_check(ann.ok and ann.account.owner and ann.account.name == "Ann" and ann.recovery_key.length() == 19, "the first account is the owner and gets a recovery key")
	_check(s.ensure_bootstrap() == "", "no bootstrap link once there is an account")
	_check(_register(s, "ann@x.com", "Other", boot).error == "not_invited", "the first invite works once")
	var t: String = ann.token
	var home := _ask(s, {"op": "create_kingdom", "token": t, "name": "Home"})
	_check(home.ok, "Ann makes a Kingdom")
	var inv := _link(s, t, home.code)
	var info := _ask(s, {"op": "invite_info", "invite": inv})
	_check(info.kingdom_name == "Home" and info.type == "kingdom" and inv.length() == 8, "a Kingdom invite is a short code that says where it leads")
	_check(_ask(s, {"op": "invite_info", "invite": ServerState.clean_secret(inv).insert(4, "-").to_lower()}).valid, "typed in any case with a dash it still works")
	var access := _access(s, t)
	_check(_ask(s, {"op": "invite_info", "invite": access}).type == "access", "an access invite says what it is")
	_check(_register(s, "ANN@x.com", "Twin", access).error == "email_taken", "an email has one account, whatever its case")
	var bob := _register(s, "bob@x.com", "Bob", access)
	_check(bob.ok and not bob.account.owner, "Bob makes his account with the access invite")
	_check(_register(s, "cat@x.com", "Cat", access).error == "not_invited", "an access invite brings one person")
	_check(_ask(s, {"op": "make_access", "token": bob.token}).error == "forbidden", "only the owner makes access invites")
	_check(_ask(s, {"op": "make_invite", "token": bob.token, "kingdom": ""}).error == "forbidden", "a Kingdom invite can't pass for one")
	_check(_ask(s, {"op": "join", "token": bob.token, "invite": _access(s, t)}).error == "bad_invite", "an access invite does not join a Kingdom")
	_check(_ask(s, {"op": "join", "token": bob.token, "invite": inv}).ok, "Bob joins the Kingdom with its code")
	var open: Array = _ask(s, {"op": "access_invites", "token": t}).invites
	_check(open.size() == 1 and _ask(s, {"op": "access_invites", "token": bob.token}).error == "forbidden", "the owner lists open access invites")
	_check(_ask(s, {"op": "revoke_access", "token": t, "invite": open[0].token}).ok and _ask(s, {"op": "access_invites", "token": t}).invites.is_empty(), "and takes one back")
	var everyone: Array = _ask(s, {"op": "accounts", "token": t}).accounts
	_check(everyone.size() == 2 and _ask(s, {"op": "accounts", "token": bob.token}).error == "forbidden", "the owner lists the accounts")
	_check(_ask(s, {"op": "login", "email": "bob@x.com", "password": "wrong password"}).error == "bad_login", "a wrong password fails")
	_check(_ask(s, {"op": "login", "email": "nobody@x.com", "password": "longpassword"}).error == "bad_login", "so does an unknown email, the same way")
	var again := _ask(s, {"op": "login", "email": " Bob@X.com", "password": "longpassword"})
	_check(again.ok and again.account.id == bob.account.id and again.token != bob.token, "Bob signs in again with his email and password")
	_check(_ask(s, {"op": "login", "token": bob.token}).ok, "a saved sign-in resumes")
	var list: Array = _ask(s, {"op": "kingdoms", "token": bob.token}).kingdoms
	_check(list.size() == 1 and list[0].role == "player" and list[0].members == 2, "Bob sees his Kingdom as a player")
	var members: Array = _ask(s, {"op": "members", "token": bob.token, "kingdom": home.code}).members
	_check(members.size() == 2 and members[0].name == "Ann", "members are listed with their names")
	_check(not str(members).contains("x.com") and not str(members).contains("hash"), "and show no emails or hashes")
	_check(_ask(s, {"op": "members", "token": t, "kingdom": "ZZZZZ"}).error == "forbidden", "a stranger sees no members")
	_check(_ask(s, {"op": "make_invite", "token": bob.token, "kingdom": home.code}).error == "forbidden", "a player makes no link")
	var ended := []
	s.membership_ended.connect(func(k: String, a: int): ended.append([k, a]))
	_check(_ask(s, {"op": "kick", "token": t, "kingdom": home.code, "account": bob.account.id}).ok, "Ann kicks Bob")
	_check(ended == [[home.code, bob.account.id]], "the gateway is told")
	_check(_ask(s, {"op": "kingdoms", "token": bob.token}).kingdoms.is_empty(), "Bob has no Kingdom now")
	var cat := _register(s, "cat@x.com", "Cat", _access(s, t))
	_check(_ask(s, {"op": "join", "token": bob.token, "invite": _link(s, t, home.code)}).ok, "Bob rejoins with a new code")
	var disabled := []
	s.account_disabled.connect(func(a: int): disabled.append(a))
	_check(_ask(s, {"op": "disable", "token": bob.token, "account": cat.account.id}).error == "forbidden", "only the owner disables accounts")
	_check(_ask(s, {"op": "disable", "token": t, "account": cat.account.id}).ok and disabled == [cat.account.id], "the owner disables Cat")
	_check(_ask(s, {"op": "kingdoms", "token": cat.token}).error == "bad_token", "a disabled account is signed out")
	_check(_ask(s, {"op": "login", "email": "cat@x.com", "password": "longpassword"}).error == "disabled", "and can't sign in again")
	_check(_ask(s, {"op": "enable", "token": bob.token, "account": cat.account.id}).error == "forbidden", "only the owner enables accounts")
	_check(_ask(s, {"op": "enable", "token": t, "account": cat.account.id}).ok, "the owner enables Cat again")
	var cat_in := _ask(s, {"op": "login", "email": "cat@x.com", "password": "longpassword"})
	_check(cat_in.ok, "and Cat signs in")
	_check(_ask(s, {"op": "hand_over", "token": bob.token, "account": cat.account.id}).error == "forbidden", "only the owner hands the server over")
	_check(_ask(s, {"op": "hand_over", "token": t, "account": cat.account.id}).ok, "Ann hands the server to Cat")
	_check(_ask(s, {"op": "make_access", "token": t}).error == "forbidden", "Ann is no longer the owner")
	_check(_ask(s, {"op": "make_access", "token": cat_in.token}).ok, "Cat is")
	_check(_ask(s, {"op": "hand_over", "token": cat_in.token, "account": cat.account.id}).error == "forbidden", "nobody hands it to themselves")
	_check(_ask(s, {"op": "hand_over", "token": cat_in.token, "account": 99999}).error == "forbidden", "or to nobody")
	_check(_ask(s, {"op": "hand_over", "token": cat_in.token, "account": _ask(s, {"op": "resume", "token": t}).account.id}).ok, "Cat hands it back to Ann")
	_test_address_lock(s)
	_test_passwords_in_state(s, bob)
	_test_recovery(s, bob)
	_test_delete(s, t)


## Wrong passwords from one address lock the address, whatever the emails.
func _test_address_lock(s: ServerState) -> void:
	for i in RULES.address_tries:
		_ask(s, {"op": "login", "email": "nobody%d@x.com" % i, "password": "guess", "_from": "9.9.9.9"})
	_check(_ask(s, {"op": "login", "email": "ann@x.com", "password": "longpassword", "_from": "9.9.9.9"}).error == "locked",
		"too many wrong passwords from one address lock it")
	_check(_ask(s, {"op": "login", "email": "ann@x.com", "password": "longpassword", "_from": "1.1.1.1"}).ok, "other addresses are fine")
	_now += RULES.login_lock_seconds + 1


func _test_passwords_in_state(s: ServerState, bob: Dictionary) -> void:
	var failed := _ask(s, {"op": "change_password", "token": bob.token, "old": "nope nope", "new": "brand new one"})
	_check(failed.error == "bad_login", "changing a password needs the old one")
	_check(_ask(s, {"op": "change_password", "token": bob.token, "old": "longpassword", "new": "short"}).error == "weak_password", "and a long enough new one")
	var changed := _ask(s, {"op": "change_password", "token": bob.token, "old": "longpassword", "new": "brand new one"})
	_check(changed.ok and _ask(s, {"op": "kingdoms", "token": bob.token}).error == "bad_token", "a new password ends the old sign-ins")
	_check(_ask(s, {"op": "kingdoms", "token": changed.token}).ok, "and gives a fresh one")
	_check(_ask(s, {"op": "login", "email": "bob@x.com", "password": "longpassword"}).error == "bad_login", "the old password is gone")
	var ok := _ask(s, {"op": "login", "email": "bob@x.com", "password": "brand new one"})
	_check(ok.ok, "the new one works")
	# Wrong passwords lock the email for a while.
	for i in RULES.login_tries:
		_ask(s, {"op": "login", "email": "bob@x.com", "password": "guess %d" % i})
	_check(_ask(s, {"op": "login", "email": "bob@x.com", "password": "brand new one"}).error == "locked", "too many wrong passwords lock the email")
	_now += RULES.login_lock_seconds + 1
	_check(_ask(s, {"op": "login", "email": "bob@x.com", "password": "brand new one"}).ok, "the lock ends")


func _test_recovery(s: ServerState, bob: Dictionary) -> void:
	# Recovery key: also needs a fresh account, whose key we know.
	var boot := _access(s, _ask(s, {"op": "login", "email": "ann@x.com", "password": "longpassword"}).token)
	var dan := _register(s, "dan@x.com", "Dan", boot)
	_check(_ask(s, {"op": "recover", "email": "dan@x.com", "key": "AAAA-BBBB-CCCC-DDDD", "password": "another one"}).error == "bad_recovery", "a wrong recovery key fails")
	var key: String = dan.recovery_key
	var weak := _ask(s, {"op": "recover", "email": "dan@x.com", "key": key, "password": "x"})
	_check(weak.error == "weak_password", "a recovery needs a long enough password")
	var recovered := _ask(s, {"op": "recover", "email": "DAN@x.com", "key": key.to_lower(), "password": "another one"})
	_check(recovered.ok and recovered.recovery_key != key and recovered.recovery_key.length() == 19, "the key resets the password and a new key comes back")
	_check(_ask(s, {"op": "login", "email": "dan@x.com", "password": "another one"}).ok, "the new password works")
	_check(_ask(s, {"op": "kingdoms", "token": dan.token}).error == "bad_token", "and the old sign-in ended")
	_check(_ask(s, {"op": "recover", "email": "dan@x.com", "key": key, "password": "third try ok"}).error == "bad_recovery", "a spent key is spent")
	# Mailed code.
	_check(_ask(s, {"op": "forgot", "email": "dan@x.com"}).error == "no_mail", "no mail set up is said plainly")
	var mail := FakeMailer.new()
	s.mailer = mail
	_check(_ask(s, {"op": "forgot", "email": "nobody@x.com"}).ok and mail.sent.is_empty(), "an unknown email gets the same answer and no mail")
	_check(_ask(s, {"op": "forgot", "email": "dan@x.com"}).ok and mail.sent.size() == 1 and mail.sent[0].to == "dan@x.com", "a known email gets a mail")
	_check(_ask(s, {"op": "forgot", "email": "dan@x.com"}).ok and mail.sent.size() == 1, "but only one every few minutes")
	var body: String = mail.sent[0].body
	var code := body.get_slice("code is ", 1).get_slice("\n", 0)
	_check(code.length() == 8, "the mail carries an 8 letter code")
	_check(_ask(s, {"op": "reset", "email": "dan@x.com", "code": "ZZZZZZZZ", "password": "reset with mail"}).error == "bad_recovery", "a wrong code fails")
	var reset := _ask(s, {"op": "reset", "email": "dan@x.com", "code": code.to_lower(), "password": "reset with mail"})
	_check(reset.ok and _ask(s, {"op": "login", "email": "dan@x.com", "password": "reset with mail"}).ok, "the code resets the password")
	_check(_ask(s, {"op": "reset", "email": "dan@x.com", "code": code, "password": "again again"}).error == "bad_recovery", "a code works once")
	_now += 130
	_ask(s, {"op": "forgot", "email": "dan@x.com"})
	var late: String = mail.sent[1].body.get_slice("code is ", 1).get_slice("\n", 0)
	_now += RULES.reset_minutes * 60 + 1
	_check(_ask(s, {"op": "reset", "email": "dan@x.com", "code": late, "password": "too late now"}).error == "bad_recovery", "a code expires")
	_test_confirmation(s, mail)


## Deleting an account: its own (with the password) or any (the owner).
func _test_delete(s: ServerState, owner_token: String) -> void:
	var pal := _register(s, "pal@x.com", "Pal", _access(s, owner_token))
	var kin := _register(s, "kin@x.com", "Kin", _access(s, owner_token))
	var home := _ask(s, {"op": "create_kingdom", "token": kin.token, "name": "KinHold"})
	var code: String = _link(s, kin.token, home.code)
	_check(_ask(s, {"op": "join", "token": pal.token, "invite": code}).ok, "Pal joins Kin's Kingdom")
	s.grant(pal.account.id, func(v: Dictionary): v.roster["slots"] = [{"name": "Gone"}])
	_check(FileAccess.file_exists(s.store.dir + "/vault_%d.json" % pal.account.id), "Pal has a vault file")
	var gone := []
	s.account_disabled.connect(func(a: int): gone.append(a))
	_check(_ask(s, {"op": "delete_account", "token": pal.token, "password": "wrong one"}).error == "bad_login", "deleting needs the password")
	_check(_ask(s, {"op": "delete_account", "token": owner_token, "password": "longpassword"}).error == "forbidden", "the server owner can't delete their own account")
	_check(_ask(s, {"op": "delete_account", "token": kin.token, "password": "longpassword"}).error == "owns_kingdom", "owning a Kingdom blocks it")
	var del := _ask(s, {"op": "delete_account", "token": pal.token, "password": "longpassword"})
	_check(del.ok and gone == [pal.account.id], "Pal deletes the account and the gateway is told")
	_check(_ask(s, {"op": "kingdoms", "token": pal.token}).error == "bad_token", "the sign-in is gone")
	_check(_ask(s, {"op": "login", "email": "pal@x.com", "password": "longpassword"}).error == "bad_login", "and the email has no account")
	_check(not FileAccess.file_exists(s.store.dir + "/vault_%d.json" % pal.account.id), "the vault file is deleted")
	_check(s.grant(pal.account.id, func(_v): return 1) == null, "the server writes no vault for a deleted account")
	_check(not FileAccess.file_exists(s.store.dir + "/vault_%d.json" % pal.account.id), "not even a late reward")
	_check(_ask(s, {"op": "members", "token": kin.token, "kingdom": home.code}).members.size() == 1, "Pal left Kin's Kingdom")
	_check(_register(s, "pal@x.com", "Pal", _access(s, owner_token)).ok, "the email can make an account again")
	_check(_ask(s, {"op": "remove_account", "token": kin.token, "account": pal.account.id}).error == "forbidden", "only the owner removes accounts")
	_check(_ask(s, {"op": "remove_account", "token": owner_token, "account": _ask(s, {"op": "resume", "token": owner_token}).account.id}).error == "forbidden", "the owner removes no one's account but others'")
	var ended := []
	s.membership_ended.connect(func(k: String, a: int): ended.append([k, a]))
	_check(_ask(s, {"op": "remove_account", "token": owner_token, "account": kin.account.id}).ok, "the owner removes Kin, who owned a Kingdom")
	_check(ended.has([home.code, 0]) and s.kingdoms.kingdoms.get(home.code, {}).is_empty(), "Kin's Kingdom is closed")
	_check(_ask(s, {"op": "kingdoms", "token": kin.token}).error == "bad_token", "and Kin is signed out")
	var lost := _register(s, "lost@x.com", "Lost", _access(s, owner_token))
	_check(_ask(s, {"op": "temp_password", "token": lost.token, "account": lost.account.id}).error == "forbidden", "only the owner gives a temporary password")
	var temp := _ask(s, {"op": "temp_password", "token": owner_token, "account": lost.account.id})
	_check(temp.ok and _ask(s, {"op": "kingdoms", "token": lost.token}).error == "bad_token", "a temporary password ends the old sign-ins")
	_check(_ask(s, {"op": "login", "email": "lost@x.com", "password": temp.password}).ok, "and she signs in with it, keeping her account")
	var again := ServerState.new(s.store, RULES)
	_check(again.accounts.find_email("kin@x.com").is_empty() and not again.accounts.find_email("ann@x.com").is_empty(), "the deletion is saved")


## Email confirmation by a mailed link.
func _test_confirmation(s: ServerState, mail: FakeMailer) -> void:
	var boot := _access(s, _ask(s, {"op": "login", "email": "ann@x.com", "password": "longpassword"}).token)
	var before := mail.sent.size()
	var eve := _register(s, "eve@x.com", "Eve", boot)
	_check(mail.sent.size() == before + 1 and mail.sent[before].to == "eve@x.com", "a new account is mailed a confirmation link")
	_check(eve.account.confirmed == false and eve.account.mail == true, "and starts unconfirmed, with mail available")
	var body: String = mail.sent[before].body
	var link := body.get_slice("?confirm=", 1).get_slice("\n", 0)
	_check(link.begins_with("%d-" % eve.account.id) and link.length() == str(eve.account.id).length() + 9, "the link carries the account and an 8 letter code")
	_check(_ask(s, {"op": "confirm", "link": "%d-ZZZZZZZZ" % eve.account.id}).error == "bad_confirmation", "a wrong code fails")
	_check(_ask(s, {"op": "confirm", "link": "nonsense"}).error == "bad_confirmation", "so does nonsense")
	_check(_ask(s, {"op": "confirm", "link": link.to_lower()}).ok, "the link confirms the email")
	_check(_ask(s, {"op": "login", "email": "eve@x.com", "password": "longpassword"}).account.confirmed, "and the account says so")
	_check(_ask(s, {"op": "confirm", "link": link}).error == "bad_confirmation", "a link works once")
	_check(_ask(s, {"op": "send_confirmation", "token": eve.token}).ok and mail.sent.size() == before + 1, "a confirmed account is not mailed again")
	# A second account asks for the mail again, and the link expires.
	var fay := _register(s, "fay@x.com", "Fay", _access(s, _ask(s, {"op": "login", "email": "ann@x.com", "password": "longpassword"}).token))
	var count := mail.sent.size()
	_check(_ask(s, {"op": "send_confirmation", "token": fay.token}).ok and mail.sent.size() == count, "asking at once sends no second mail")
	_now += 130
	_check(_ask(s, {"op": "send_confirmation", "token": fay.token}).ok and mail.sent.size() == count + 1, "after a while it does")
	var late: String = mail.sent[count].body.get_slice("?confirm=", 1).get_slice("\n", 0)
	_now += RULES.confirm_hours * 3600 + 1
	_check(_ask(s, {"op": "confirm", "link": late}).error == "bad_confirmation", "a link expires")


func _test_saving() -> void:
	var s := _state(DIR + "/saving")
	var boot := s.ensure_bootstrap()
	var ann := _register(s, "ann@x.com", "Ann", boot)
	var home := _ask(s, {"op": "create_kingdom", "token": ann.token, "name": "Kept"})
	var inv := _ask(s, {"op": "make_invite", "token": ann.token, "kingdom": home.code})
	var reloaded := _state(DIR + "/saving")
	_check(_ask(reloaded, {"op": "kingdoms", "token": ann.token}).kingdoms.size() == 1, "accounts, sign-ins and Kingdoms survive a restart")
	_check(reloaded.kingdoms.invite_info(inv.token).valid, "so do invite links")
	_check(reloaded.accounts.next_id == 2 and reloaded.accounts.find_email("ann@x.com").name == "Ann", "and emails")
	_check(_ask(reloaded, {"op": "login", "email": "ann@x.com", "password": "longpassword"}).ok, "and passwords")
	var store := SaveStore.new(DIR + "/plain")
	_check(store.write("doc", {"a": 1}) and store.read("doc").get("a") == 1, "the store reads what it wrote")
	_check(store.read("missing").is_empty(), "a missing document is empty")
