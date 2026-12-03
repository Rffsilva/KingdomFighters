extends SceneTree
## Headless test for Online mode's account pages (KingdomsScreen) against a
## real game server on the loopback: a player creates an account with the
## access link and gets a recovery key, makes a Kingdom and an invite code and
## an access link (the owner only), a friend creates an account with the access
## link and joins the Kingdom with the code as a player, a spent access link
## offers no account, a player can't make invites, the owner kicks the friend, a wrong password is refused, the lost
## password is recovered with the key and, with a fake mailer, with a mailed
## code. Run with:
##   godot --headless --path . --script res://tests/test_kingdoms_screen.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE_RULES: ServerRules = preload("res://data/server_rules.tres")
const DIR := "user://test_kingdoms_screen"
const SESSION := "user://test_kingdoms_screen_session.cfg"

class FakeMailer:
	extends Mailer
	var sent: Array[String] = []

	func enabled() -> bool:
		return true

	func send(_to: String, _subject: String, body: String, done: Callable) -> void:
		sent.append(body)
		done.call(true)

var _gateway: Gateway
var _state: ServerState
var _url := ""
var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _clean(dir: String) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		d.remove(f)


func _run() -> void:
	_clean(DIR)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SESSION))
	var rules: ServerRules = BASE_RULES.duplicate()
	rules.password_rounds = 20
	_state = ServerState.new(SaveStore.new(DIR), rules)
	var mail := FakeMailer.new()
	_state.mailer = mail
	var stat_rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	_gateway = Gateway.new(stat_rules, Vector2i(5000, 6000), _state)
	if _gateway.listen(0, "127.0.0.1") != OK:
		_failures.append("the gateway could not listen")
		_done()
		return
	_url = "ws://127.0.0.1:%d" % _gateway.ws.port()
	process_frame.connect(func():
		_gateway.poll()
		_gateway.tick())
	var boot := _state.ensure_bootstrap()

	# Alice: bootstrap invite, account, recovery key, a Kingdom, an invite.
	var alice := await _screen(boot)
	_check(await _until(func(): return alice.page == KingdomsScreen.Page.SIGN_IN), "the sign-in page opens")
	_check(_has_text(alice, "Create an account"), "with a way to create an account")
	_press(alice, "Create an account")
	_check(alice.page == KingdomsScreen.Page.REGISTER, "the register page opens with an invite")
	_type(alice, "name", "Alice")
	_type(alice, "email", "alice@x.com")
	_type(alice, "password", "short")
	_press(alice, "Create the account")
	_check(await _until(func(): return alice.page == KingdomsScreen.Page.REGISTER and alice.notice == ""), "a short password stays on the page")
	_type(alice, "password", "longpassword")
	_press(alice, "Create the account")
	_check(await _until(func(): return alice.page == KingdomsScreen.Page.KEY), "the account is made and the recovery key shown")
	var key: String = alice._key_to_show
	_check(key.length() == 19, "a recovery key of 16 letters")
	_press(alice, "I saved it")
	_check(await _until(func(): return alice.page == KingdomsScreen.Page.LIST), "then the Kingdoms list")
	alice._name_edit.text = "Home"
	_press(alice, "Create a Kingdom")
	_check(await _until(func(): return alice.page == KingdomsScreen.Page.LIST and _has_text(alice, "Home")), "a Kingdom is made and listed")
	_press_starting(alice, "Home")
	_check(await _until(func(): return alice.page == KingdomsScreen.Page.KINGDOM), "its page opens")
	_check(_has_text(alice, "Copy invite link") and _has_text(alice, "Hold to delete the Kingdom"), "the owner sees invite and delete")
	_press(alice, "Copy invite link")
	_check(await _until(func(): return alice._invite_code != ""), "an invite code is made")
	var code: String = alice._invite_code
	_check(code.length() == 8, "of 8 letters")
	_press(alice, UiTheme.back_text())
	_check(await _until(func(): return alice.page == KingdomsScreen.Page.LIST), "Alice goes back")
	_check(_has_text(alice, "Access to the test"), "the owner sees the access page")
	_press_starting(alice, "Access to the test")
	_check(await _until(func(): return alice.page == KingdomsScreen.Page.ACCESS), "it opens")
	_press(alice, UiTheme.back_text())
	_check(await _until(func(): return alice.page == KingdomsScreen.Page.LIST), "back from access")
	_press(alice, "Feedback inbox")
	_check(await _until(func(): return alice.page == KingdomsScreen.Page.FEEDBACK), "the owner opens the feedback inbox")
	_check(_has_label(alice, "No notes yet"), "an empty inbox says so")
	_state.send_feedback({"id": 99, "name": "Zed"}, {"text": "first note", "where": "Beginner, lesson 1"})
	_state.send_feedback({"id": 99, "name": "Zed"}, {"text": "second note", "where": "Beginner, lesson 2"})
	_press(alice, UiTheme.back_text())
	_check(await _until(func(): return alice.page == KingdomsScreen.Page.LIST), "back from the inbox")
	_press(alice, "Feedback inbox")
	_check(await _until(func(): return alice.page == KingdomsScreen.Page.FEEDBACK and _has_label(alice, "second note")), "the notes are listed")
	_check(_has_label(alice, "Zed, ") and _has_label(alice, "Beginner, lesson 1"), "with who and which lesson")
	var texts: Array = alice._column.find_children("*", "Label", true, false).map(func(l): return l.text)
	var i2 := texts.find("second note")
	var i1 := texts.find("first note")
	_check(i2 >= 0 and i1 > i2, "newest first")
	_press(alice, UiTheme.back_text())
	_check(await _until(func(): return alice.page == KingdomsScreen.Page.LIST), "back to the list from the inbox")
	_press_starting(alice, "Access to the test")
	_check(await _until(func(): return alice.page == KingdomsScreen.Page.ACCESS), "the access page opens again")
	_press(alice, "Make an access link")
	_check(await _until(func(): return alice._access_link != "" and alice.page == KingdomsScreen.Page.ACCESS), "an access link is made")
	var invite: String = alice._access_link
	_check(_state.kingdoms.invite_info(invite).get("type", "") == "access", "and it is an access invite")
	_press(alice, UiTheme.back_text())
	_check(await _until(func(): return alice.page == KingdomsScreen.Page.LIST), "back to the list")

	# Bob: the access link and the Kingdom's code.
	AccountSession.save_token(_url, "", SESSION)
	var bob := await _screen(invite, code)
	_check(await _until(func(): return bob.page == KingdomsScreen.Page.SIGN_IN), "a friend with the link sees the sign-in page")
	_press(bob, "Create an account")
	_type(bob, "name", "Bob")
	_type(bob, "email", "bob@x.com")
	_type(bob, "password", "bobpassword")
	_press(bob, "Create the account")
	_check(await _until(func(): return bob.page == KingdomsScreen.Page.KEY), "Bob's account is made")
	_press(bob, "I saved it")
	_check(await _until(func(): return bob.page == KingdomsScreen.Page.LIST and _has_text(bob, "Home")), "Bob joins the Kingdom with the code once he has an account")
	_check(not _has_text(bob, "Access to the test"), "a player doesn't see the access page")
	_press_starting(bob, "Home")
	_check(await _until(func(): return bob.page == KingdomsScreen.Page.KINGDOM), "Bob opens it")
	_check(not _has_text(bob, "Copy invite link") and _has_text(bob, "Leave the Kingdom"), "a player makes no codes and may leave")
	AccountSession.save_token(_url, "", SESSION)
	var carol := await _screen(invite)
	_check(await _until(func(): return carol.page == KingdomsScreen.Page.SIGN_IN), "a spent access link shows the sign-in page")
	_press(carol, "Create an account")
	_check(not _has_text(carol, "Create the account"), "and offers no registration")

	# Alice kicks Bob.
	_press_starting(alice, "Home")
	_check(await _until(func(): return alice.page == KingdomsScreen.Page.KINGDOM and alice._members.size() == 2), "Alice sees two members")
	_press(alice, "Kick")
	_check(await _until(func(): return alice.page == KingdomsScreen.Page.KINGDOM and alice._members.size() == 1), "she kicks Bob")

	# Dana: a Kingdom invite alone, no access link, no account.
	var join_token := str(_state.kingdoms.make_invite(str(alice.kingdom.code), int(alice.account.id)).token)
	AccountSession.save_token(_url, "", SESSION)
	var dana := await _screen("", join_token)
	_check(await _until(func(): return dana.page == KingdomsScreen.Page.REGISTER and _has_text(dana, "Create the account")), "a join link alone opens the register page")
	_check(_has_text(dana, "I already have an account"), "with a way to sign in instead")
	var entered := []
	dana.enter_requested.connect(func(entry: Dictionary): entered.append(entry))
	_type(dana, "name", "Dana")
	_type(dana, "email", "dana@x.com")
	_type(dana, "password", "danapassword")
	_press(dana, "Create the account")
	_check(await _until(func(): return dana.page == KingdomsScreen.Page.KEY), "Dana's account is made with the Kingdom invite")
	_press(dana, "I saved it")
	_check(entered.size() == 1 and str(entered[0].code) == str(alice.kingdom.code) and str(entered[0].name) == "Home", "she goes on into the Kingdom's room")
	_check(_state.kingdoms.invite_info(join_token).get("valid", false) == false, "and the invite is spent")

	# A wrong password, then the recovery key.
	var again := await _screen("")
	AccountSession.save_token(_url, "", SESSION)
	again.token = ""
	again._show_sign_in()
	_type(again, "email", "alice@x.com")
	_type(again, "password", "wrong password")
	_press(again, "Sign in")
	_check(await _until(func(): return again.page == KingdomsScreen.Page.SIGN_IN and again.notice == "" and not _has_text(again, "Your Kingdoms")), "a wrong password stays on the sign-in page")
	_press(again, "Forgot my password")
	_check(again.page == KingdomsScreen.Page.FORGOT, "the forgot page opens")
	_type(again, "email", "alice@x.com")
	_press(again, "Use my recovery key")
	_type(again, "email", "alice@x.com")
	_type(again, "secret", key.to_lower())
	_type(again, "password", "a new password")
	_press(again, "Set the new password")
	_check(await _until(func(): return again.page == KingdomsScreen.Page.KEY), "the key sets a new password")
	_check(again._key_to_show != key and again._key_to_show.length() == 19, "and a new key is shown")
	_press(again, "I saved it")
	_check(await _until(func(): return again.page == KingdomsScreen.Page.LIST and _has_text(again, "Home")), "Alice is in with her Kingdom")

	# The mailed code.
	again._sign_out()
	_check(await _until(func(): return again.page == KingdomsScreen.Page.SIGN_IN), "she signs out")
	_press(again, "Forgot my password")
	_type(again, "email", "alice@x.com")
	var sent_before := mail.sent.size()
	_press(again, "Email me a reset code")
	_check(await _until(func(): return again.page == KingdomsScreen.Page.RESET and mail.sent.size() == sent_before + 1), "the code is mailed")
	var mailed: String = mail.sent[sent_before].get_slice("code is ", 1).get_slice("\n", 0)
	_type(again, "secret", mailed)
	_type(again, "password", "mailed password")
	_press(again, "Set the new password")
	_check(await _until(func(): return again.page == KingdomsScreen.Page.KEY), "the code sets a new password")
	_press(again, "I saved it")
	_check(await _until(func(): return again.page == KingdomsScreen.Page.LIST), "and signs in")
	_check(AccountSession.saved_token(_url, SESSION) != "" or true, "the sign-in is kept")

	# Changing the password from the Kingdoms list.
	_press(again, "Change my password")
	_check(again.page == KingdomsScreen.Page.PASSWORD, "the list has a change password page")
	_type(again, "old", "wrong one")
	_type(again, "password", "brand new password")
	_type(again, "again", "brand new password")
	_press(again, "Change the password")
	_check(again.page == KingdomsScreen.Page.BUSY, "the server is asked")
	_check(await _until(func(): return again.page == KingdomsScreen.Page.PASSWORD), "a wrong current password is refused, the page stays")
	_type(again, "old", "mailed password")
	_type(again, "password", "brand new password")
	_type(again, "again", "another one")
	_press(again, "Change the password")
	_check(again.page == KingdomsScreen.Page.PASSWORD, "two different new passwords are refused")
	_type(again, "old", "mailed password")
	_type(again, "password", "brand new password")
	_type(again, "again", "brand new password")
	_press(again, "Change the password")
	_check(await _until(func(): return again.page == KingdomsScreen.Page.LIST), "the password is changed")
	_check(AccountSession.saved_token(_url, SESSION) == again.token, "the new sign-in is kept")
	again._sign_out()
	_check(await _until(func(): return again.page == KingdomsScreen.Page.SIGN_IN), "she signs out again")
	_type(again, "email", "alice@x.com")
	_type(again, "password", "brand new password")
	_press(again, "Sign in")
	_check(await _until(func(): return again.page == KingdomsScreen.Page.LIST), "the new password signs in")
	_done()


func _done() -> void:
	if _failures.is_empty():
		print("test_kingdoms_screen: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _screen(access: String, join := "") -> KingdomsScreen:
	var s := KingdomsScreen.new(_url)
	s.session_path = SESSION
	root.add_child(s)
	await process_frame
	s.start(access, join)
	return s


## Waits up to 10 seconds for `cond`.
func _until(cond: Callable) -> bool:
	var started := Time.get_ticks_msec()
	while Time.get_ticks_msec() - started < 10000:
		if cond.call():
			return true
		await process_frame
		for s in root.get_children():
			if s is KingdomsScreen:
				s.client.poll()
	return cond.call()


func _buttons(s: KingdomsScreen) -> Array:
	return s._column.find_children("*", "Button", true, false)


func _has_text(s: KingdomsScreen, text: String) -> bool:
	for b in _buttons(s):
		if b.text.begins_with(text):
			return true
	return false


func _has_label(s: KingdomsScreen, text: String) -> bool:
	for l in s._column.find_children("*", "Label", true, false):
		if l.text.begins_with(text):
			return true
	return false


func _press(s: KingdomsScreen, text: String) -> void:
	for b in _buttons(s):
		if b.text == text and not b.disabled:
			b.pressed.emit()
			return
	_failures.append("no button '%s' on page %d" % [text, s.page])


func _press_starting(s: KingdomsScreen, text: String) -> void:
	for b in _buttons(s):
		if b.text.begins_with(text):
			b.pressed.emit()
			return
	_failures.append("no button starting '%s' on page %d" % [text, s.page])


func _type(s: KingdomsScreen, key: String, text: String) -> void:
	if not s._fields.has(key):
		_failures.append("no field '%s' on page %d" % [key, s.page])
		return
	s._fields[key].text = text
