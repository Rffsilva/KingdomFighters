class_name KingdomsScreen
extends Control
## Online mode's account pages when the game server is used (docs/design/server.md):
## sign in with an email and password (a new account needs an invite link),
## recovering a lost password with the recovery key or a mailed code, the
## Kingdoms the player belongs to, creating one, and a Kingdom's page with its
## members, invite links, kicking and promoting. Entering a Kingdom hands
## over to Online mode, which asks for the character. Every page is rebuilt
## from the server's latest answer; nothing is kept here but the sign-in.

signal enter_requested(kingdom: Dictionary)
signal closed
## The Online lobby's second button: a 1 vs 1 room with a friend (no account).

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")

## The width of a page's column, and what the panel leaves free of the screen's height.
const PAGE_WIDTH := 560
const SCREEN_MARGIN := 110

enum Page { BUSY, SIGN_IN, REGISTER, FORGOT, RESET, RECOVER, KEY, LIST, KINGDOM, ACCESS, PASSWORD, DELETE, FEEDBACK }

var server_url := ""
## Where the sign-in is kept (tests use their own file).
var session_path := AccountSession.PATH
var token := ""
## Where the account's characters are kept in step with the server; set by
## the Online screen. While signed in, the game saves to the account's.
var vault: VaultSync
var account := {}
var page := Page.BUSY
## The Kingdom whose page is open: {code, name, role, owner, members}.
var kingdom := {}
## A line shown at the top of the next page (what just happened).
var notice := ""
var client: AccountClient

var _column: VBoxContainer
var _scroll: ScrollContainer
## The access link's token that opened the page, if it is still good.
var _access := ""
## A Kingdom code to join as soon as the player is signed in.
var _join := ""
## The Kingdom a join link leads to, once the server said it is good ("" if not).
var _join_name := ""
## The Kingdom the new account joined with its invite: entered after the key page.
var _enter_after_key := {}
## The recovery key to show once, and the page it goes on to.
var _key_to_show := ""
## Text fields of the page being shown, by name.
var _fields := {}
## The email typed on the sign-in or forgot page, carried to the next one.
var _email := ""
## The name typed on the register page, kept when the page comes back with an error.
var _name := ""
var _members: Array = []
var _name_edit: LineEdit
## The Kingdom invite code just made, and the access link just made.
var _invite_code := ""
var _access_link := ""
## The account the owner asked to hand the server to, until they confirm.
var _handing_to := -1
var _deleting := false
var _removing := -1


## Set by Online mode when the player came through Play: the first time the list loads with
## exactly one Kingdom, `enter_requested` is emitted for it at once.
var skip_single := false


func _init(url := "") -> void:
	server_url = url
	client = AccountClient.new(url)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.build(STYLE)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	MenuHints.attach(self, [MenuHints.MOVE, MenuHints.SELECT, MenuHints.BACK])
	var box := PanelContainer.new()
	ViewFit.attach(box)
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	box.add_child(margin)
	# The page scrolls when it is taller than the screen (a phone held sideways).
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(_scroll)
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 10)
	_column.custom_minimum_size = Vector2(PAGE_WIDTH, 0)
	_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_column)
	_column.minimum_size_changed.connect(_fit_scroll)
	resized.connect(_fit_scroll)


## The scroll is as tall as the page, up to what the screen leaves.
func _fit_scroll() -> void:
	_scroll.custom_minimum_size.y = minf(_column.get_combined_minimum_size().y, maxf(size.y - SCREEN_MARGIN, 200.0))


func _physics_process(_delta: float) -> void:
	client.poll()


## Starts the pages. `access` and `join` come from the page's address: an
## access link's token (to make an account) and a Kingdom's invite code.
func start(access := "", join := "", confirm := "") -> void:
	if confirm != "":
		_busy("Confirming your email...")
		_request({"op": "confirm", "link": confirm}, func(a: Dictionary):
			notice = "Your email is confirmed." if a.get("ok", false) else AccountSession.error_text(str(a.get("error", "")))
			start(access, join))
		return
	_access = access
	_join = join
	_join_name = ""
	_enter_after_key = {}
	token = AccountSession.saved_token(server_url, session_path)
	if token != "":
		_busy("Signing in...")
		_request({"op": "login", "token": token}, _on_login)
	else:
		_load_access(_show_sign_in)


## Esc: one page back; from the first page, leave.
func go_back() -> void:
	match page:
		Page.KINGDOM:
			_show_list()
		Page.ACCESS, Page.PASSWORD, Page.DELETE, Page.FEEDBACK:
			_show_list()
		Page.REGISTER, Page.FORGOT:
			_show_sign_in()
		Page.RESET, Page.RECOVER:
			_show_forgot()
		Page.KEY:
			_after_key()
		_:
			closed.emit()


## Back to the Kingdoms list (after a room ended, with `notice` set).
func reopen() -> void:
	if token == "":
		_show_sign_in()
	else:
		_show_list()


## An invite link token for the Kingdom, for the room's own button.
func make_invite(code: String, done: Callable) -> void:
	_request({"op": "make_invite", "kingdom": code}, done)


func _request(op: Dictionary, done: Callable) -> void:
	if token != "":
		op["token"] = token
	client.request(op, done)


# --- Building pages ---

func _clear(title_text: String) -> void:
	_fields.clear()
	for c in _column.get_children():
		c.queue_free()
		_column.remove_child(c)
	var title := Label.new()
	title.text = title_text
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", UiTheme.TITLE_SIZE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size = Vector2(PAGE_WIDTH, 0)
	_column.add_child(title)
	if notice != "":
		_label(notice)
		notice = ""


func _label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(PAGE_WIDTH, 0)
	_column.add_child(l)
	return l


func _button(text: String, on_press: Callable, parent: Control = null) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(320, 44)
	b.pressed.connect(on_press)
	(parent if parent else _column).add_child(b)
	return b


func _focus_first() -> void:
	for b in _column.find_children("*", "Button", true, false):
		if not b.disabled:
			_grab.call_deferred(b)
			return


func _grab(b: Button) -> void:
	if is_instance_valid(b) and b.is_inside_tree():
		b.grab_focus()


func _busy(text: String) -> void:
	page = Page.BUSY
	_clear("Online")
	_label(text)
	_button(UiTheme.back_text(), go_back)


func _login_failed(answer: Dictionary) -> void:
	token = ""
	if vault:
		vault.end()
	AccountSession.save_token(server_url, "", session_path)
	notice = AccountSession.error_text(str(answer.get("error", "")))
	_show_sign_in()


# --- Signing in ---

func _on_login(answer: Dictionary) -> void:
	if not answer.get("ok", false):
		_login_failed(answer)
		return
	_signed_in(answer)
	_access = ""
	if _join != "":
		var code := _join
		_join = ""
		_join_with(code)
	else:
		_show_list()


## Joins the Kingdom a code leads to, then shows the list.
func _join_with(code: String) -> void:
	_busy("Joining the Kingdom...")
	_request({"op": "join", "invite": code}, func(a: Dictionary):
		notice = "You joined a Kingdom." if a.get("ok", false) else AccountSession.error_text(str(a.get("error", "")))
		_show_list())


## Keeps the sign-in an answer carries.
func _signed_in(answer: Dictionary) -> void:
	token = str(answer.token)
	account = answer.account
	AccountSession.save_token(server_url, token, session_path)
	if vault:
		vault.begin(server_url, token, int(account.id))


## Looks the access link up, so the pages can say whether it is good.
func _load_access(then: Callable) -> void:
	if _access == "" and _join != "":
		# A Kingdom invite alone makes the account (Proposed 2026-12-03).
		_busy("Reaching the server...")
		_request({"op": "invite_info", "invite": _join}, func(info: Dictionary):
			if info.get("ok", false) and info.get("valid", false) and info.get("type", "") == "kingdom":
				_join_name = str(info.get("kingdom_name", ""))
				_show_register()
				return
			_join = ""
			notice = AccountSession.error_text("bad_invite" if info.get("ok", false) else str(info.get("error", "")))
			then.call())
		return
	if _access == "":
		then.call()
		return
	_busy("Reaching the server...")
	_request({"op": "invite_info", "invite": _access}, func(info: Dictionary):
		if not info.get("ok", false):
			notice = AccountSession.error_text(str(info.get("error", "")))
		elif not info.get("valid", false) or info.get("type", "") != "access":
			_access = ""
			notice = AccountSession.error_text("bad_invite")
		then.call())


## A text field on the page, remembered by `key`.
## A text field under a small caption (`placeholder` is both: the caption, and
## the typing dialog's title). `parent` is the column, or a row's cell.
func _field(key: String, placeholder: String, secret := false, text := "", parent: Control = null) -> LineEdit:
	var holder: Control = parent if parent else _column
	if parent == null:
		holder.add_child(_caption(placeholder))
	var e := LineEdit.new()
	e.secret = secret
	e.text = text
	e.max_length = 120
	e.custom_minimum_size = Vector2(0, 44)
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	TextPrompt.attach(e, placeholder)
	holder.add_child(e)
	_fields[key] = e
	return e


## The small muted label over a field.
func _caption(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 15)
	l.modulate = Color(STYLE.bone, 0.7)
	return l


## A heading that opens a group of a page.
func _heading(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = &"TitleLabel"
	l.add_theme_font_size_override("font_size", 20)
	l.modulate = Color(STYLE.grace_dark.lightened(0.3))
	_column.add_child(l)
	return l


## A field with its button beside it, under a caption: type, then press.
func _field_row(key: String, caption: String, button_text: String, on_press: Callable) -> void:
	_column.add_child(_caption(caption))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_column.add_child(row)
	_field(key, caption, false, "", row).text_submitted.connect(func(_t): on_press.call())
	var b := _button(button_text, on_press, row)
	b.custom_minimum_size = Vector2(220, 44)


## Buttons side by side, two to a row.
func _button_row(labels: Array, handlers: Array) -> void:
	var row: HBoxContainer
	for i in labels.size():
		if i % 2 == 0:
			row = HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			_column.add_child(row)
		var b := _button(labels[i], handlers[i], row)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 44)


func _value(key: String) -> String:
	return _fields[key].text.strip_edges() if _fields.has(key) else ""


func _sign_in_page() -> void:
	page = Page.SIGN_IN
	_fields.clear()
	_clear("Online")
	if _access != "":
		_label("You have been given access to the test. Create your account to play.")
	elif _join_name != "":
		_label("Sign in to join %s." % _join_name)
	else:
		_label("Private test: a new account needs an invite link from a friend's Kingdom.")
	_field("email", "Email", false, _email).text_submitted.connect(func(_t): _fields.password.grab_focus())
	_field("password", "Password", true).text_submitted.connect(func(_t): _sign_in())
	_button("Sign in", _sign_in)
	_button("Create an account", _show_register)
	_button("Forgot my password", func():
		_email = _value("email")
		_show_forgot())
	_button(UiTheme.back_text(), func(): closed.emit())
	_focus_first()


func _show_sign_in() -> void:
	_sign_in_page()


func _sign_in() -> void:
	_email = _value("email")
	var password: String = _fields.password.text
	if _email == "" or password == "":
		notice = AccountSession.error_text("bad_login")
		_sign_in_page()
		return
	_busy("Signing in...")
	_request({"op": "login", "email": _email, "password": password}, func(a: Dictionary):
		if a.get("ok", false):
			_on_login(a)
		else:
			notice = AccountSession.error_text(str(a.get("error", "")))
			_sign_in_page())


func _show_register() -> void:
	page = Page.REGISTER
	_fields.clear()
	_clear("Join %s" % _join_name if _join_name != "" and _access == "" else "Create an account")
	if _access == "" and _join_name == "":
		_label("Open the invite link a friend gave you.")
		_button(UiTheme.back_text(), _show_sign_in)
		_focus_first()
		return
	_field("name", "Your name (others see it)", false, _name)
	_field("email", "Email", false, _email)
	_field("password", "Password (8 or more characters)", true)
	_button("Create the account", _register)
	_button("I already have an account" if _join_name != "" and _access == "" else UiTheme.back_text(), _show_sign_in)
	_focus_first()


func _register() -> void:
	_email = _value("email")
	var name_text := _value("name")
	_name = name_text
	var password: String = _fields.password.text
	_busy("Creating your account...")
	var by_join := _access == "" and _join != ""
	_request({"op": "register", "invite": _join if by_join else _access, "email": _email, "name": name_text, "password": password}, func(a: Dictionary):
		if not a.get("ok", false):
			notice = AccountSession.error_text(str(a.get("error", "")))
			_show_register()
			return
		_access = ""
		if by_join:
			# The account joined the Kingdom in the same step: go on into it.
			_enter_after_key = {"code": str(a.get("kingdom", _join)), "name": str(a.get("kingdom_name", _join_name)),
					"role": "player", "owner": false}
			_join = ""
		_signed_in(a)
		notice = "Welcome, %s." % account.name
		_show_key(str(a.recovery_key)))


## The recovery key is shown once, after sign-up and after every reset.
func _show_key(key: String) -> void:
	page = Page.KEY
	_key_to_show = key
	_clear("Your recovery key")
	_label("If you ever lose your password, this key lets you set a new one. It is shown only now. Write it down or copy it somewhere safe.")
	var big := _label(key)
	big.add_theme_font_size_override("font_size", 28)
	_button("Copy the key", func(): DisplayServer.clipboard_set(_key_to_show))
	_button("I saved it", _after_key)
	_focus_first()


func _after_key() -> void:
	_key_to_show = ""
	if not _enter_after_key.is_empty():
		var entry := _enter_after_key
		_enter_after_key = {}
		_join_name = ""
		enter_requested.emit(entry)
	elif _join != "":
		var code := _join
		_join = ""
		_join_with(code)
	else:
		_show_list()


func _show_forgot() -> void:
	page = Page.FORGOT
	_fields.clear()
	_clear("Forgot my password")
	_label("Ask for a code by mail, or use your recovery key.")
	_field("email", "Email", false, _email)
	_button("Email me a reset code", _forgot)
	_button("I have a code from the mail", func():
		_email = _value("email")
		_show_reset())
	_button("Use my recovery key", func():
		_email = _value("email")
		_show_recover())
	_button(UiTheme.back_text(), _show_sign_in)
	_focus_first()


func _forgot() -> void:
	_email = _value("email")
	if _email == "":
		notice = AccountSession.error_text("bad_email")
		_show_forgot()
		return
	_busy("Sending the code...")
	_request({"op": "forgot", "email": _email}, func(a: Dictionary):
		if a.get("ok", false):
			notice = "If that email has an account, a code is on its way. It works for half an hour."
			_show_reset()
		else:
			notice = AccountSession.error_text(str(a.get("error", "")))
			_show_forgot())


func _show_reset() -> void:
	page = Page.RESET
	_fields.clear()
	_clear("Reset with a code")
	_field("email", "Email", false, _email)
	_field("secret", "Code from the mail")
	_field("password", "New password (8 or more characters)", true)
	_button("Set the new password", func(): _reset_with("reset", "code"))
	_button(UiTheme.back_text(), _show_forgot)
	_focus_first()


func _show_recover() -> void:
	page = Page.RECOVER
	_fields.clear()
	_clear("Reset with the recovery key")
	_field("email", "Email", false, _email)
	_field("secret", "Recovery key")
	_field("password", "New password (8 or more characters)", true)
	_button("Set the new password", func(): _reset_with("recover", "key"))
	_button(UiTheme.back_text(), _show_forgot)
	_focus_first()


## `op` is "reset" (with the mailed code) or "recover" (with the key); the
## secret goes in the request under `secret_key`.
func _reset_with(op: String, secret_key: String) -> void:
	_email = _value("email")
	var request := {"op": op, "email": _email, "password": _fields.password.text}
	request[secret_key] = _value("secret")
	var back := _show_reset if op == "reset" else _show_recover
	_busy("Setting the new password...")
	_request(request, func(a: Dictionary):
		if not a.get("ok", false):
			notice = AccountSession.error_text(str(a.get("error", "")))
			back.call()
			return
		_signed_in(a)
		notice = "Your password is changed. Here is a new recovery key."
		_show_key(str(a.recovery_key)))


func _sign_out(ask_server := true) -> void:
	if ask_server and token != "":
		_request({"op": "logout"}, func(_a): pass)
	token = ""
	account = {}
	AccountSession.save_token(server_url, "", session_path)
	if vault:
		vault.end()
	if ask_server:
		_show_sign_in()


# --- Your Kingdoms ---

func _show_list() -> void:
	page = Page.BUSY
	_busy("Loading your Kingdoms...")
	_request({"op": "kingdoms"}, func(a: Dictionary):
		if not a.get("ok", false):
			if a.get("error", "") == "bad_token":
				_sign_out(false)
				notice = AccountSession.error_text("bad_token")
				_load_access(_show_sign_in)
			else:
				notice = AccountSession.error_text(str(a.get("error", "")))
				_list_page([])
			return
		_list_page(a.kingdoms)
		# One front door (2026-12-03): an account with exactly one Kingdom goes on to it; the list
		# stays behind it (Back).
		if skip_single and a.kingdoms.size() == 1:
			skip_single = false
			enter_requested.emit(a.kingdoms[0]))


func _list_page(kingdoms: Array) -> void:
	page = Page.LIST
	_fields.clear()
	_clear("Your Kingdoms")
	_label("Signed in as %s." % account.get("name", "?"))
	if vault and vault.status != "":
		_label(vault.status)
	if kingdoms.is_empty():
		_label("You are in no Kingdom yet. Create one, or open an invite link from a friend.")
	if not kingdoms.is_empty():
		_heading("Enter a Kingdom")
	for k in kingdoms:
		var entry: Dictionary = k
		_button("%s  (%s, %d members)" % [entry.name, "owner" if entry.owner else str(entry.role), int(entry.members)],
				func(): _show_kingdom(entry))
	_heading("Make or join one")
	_field_row("name", "New Kingdom's name", "Create a Kingdom", _create)
	_fields.name.max_length = 24
	_name_edit = _fields.name
	_field_row("code", "Invite code of a Kingdom", "Join a Kingdom", _join_typed)
	_heading("Your account")
	var labels := ["Change my password", "Delete my account", "Sign out"]
	var handlers := [_show_password, _show_delete, _sign_out]
	if account.get("owner", false):
		labels.insert(0, "Feedback inbox")
		handlers.insert(0, _show_feedback)
		labels.insert(0, "Access to the test")
		handlers.insert(0, _show_access)
	if account.get("mail", false) and not account.get("confirmed", true):
		labels.insert(0, "Confirm my email")
		handlers.insert(0, _send_confirmation)
	_button_row(labels, handlers)
	_button(UiTheme.back_text(), func(): closed.emit())
	_focus_first()


## Mails the link that confirms the account's email.
func _send_confirmation() -> void:
	_busy("Sending the mail...")
	_request({"op": "send_confirmation"}, func(a: Dictionary):
		notice = "Check your email for the confirmation link." if a.get("ok", false) else AccountSession.error_text(str(a.get("error", "")))
		_show_list())


func _join_typed() -> void:
	var code := _value("code")
	if code == "":
		return
	_join_with(code)


func _create() -> void:
	var text := _name_edit.text.strip_edges()
	if text == "":
		notice = AccountSession.error_text("invalid_name")
		_show_list()
		return
	_busy("Creating the Kingdom...")
	_request({"op": "create_kingdom", "name": text}, func(a: Dictionary):
		notice = ("%s is yours." % text) if a.get("ok", false) else AccountSession.error_text(str(a.get("error", "")))
		_show_list())


# --- Change the password ---

func _show_password() -> void:
	page = Page.PASSWORD
	_fields.clear()
	_clear("Change my password")
	_field("old", "Current password", true)
	_field("password", "New password (8 or more characters)", true)
	_field("again", "The new password again", true)
	_button("Change the password", _change_password)
	_button(UiTheme.back_text(), _show_list)
	_focus_first()


func _change_password() -> void:
	if _fields.password.text != _fields.again.text:
		notice = "The two new passwords are not the same."
		_show_password()
		return
	var old: String = _fields.old.text
	var new: String = _fields.password.text
	_busy("Changing the password...")
	_request({"op": "change_password", "old": old, "new": new}, func(a: Dictionary):
		if a.get("ok", false):
			token = str(a.token)
			AccountSession.save_token(server_url, token, session_path)
			if vault:
				vault.token = token
			notice = "Your password is changed. You are signed out on your other devices."
			_show_list()
		else:
			notice = AccountSession.error_text(str(a.get("error", "")))
			_show_password())


# --- Delete the account ---

func _show_delete() -> void:
	page = Page.DELETE
	_fields.clear()
	_clear("Delete my account")
	_label("Your account, characters and Armory are gone for good. Pieces in a Kingdom's bank stay there.")
	_field("password", "Your password", true)
	var sure := _deleting
	_button("Press again to delete everything" if sure else "Delete my account", _delete_account)
	_button(UiTheme.back_text(), func():
		_deleting = false
		_show_list())
	_focus_first()


## The first press asks to be sure; the second deletes.
func _delete_account() -> void:
	var password: String = _fields.password.text
	if not _deleting:
		_deleting = true
		notice = "Press again to delete your account. This can't be undone."
		_show_delete()
		_fields.password.text = password
		return
	_deleting = false
	_busy("Deleting the account...")
	_request({"op": "delete_account", "password": password}, func(a: Dictionary):
		if a.get("ok", false):
			_sign_out(false)
			notice = "Your account is deleted."
			_load_access(_show_sign_in)
		else:
			notice = AccountSession.error_text(str(a.get("error", "")))
			_show_delete())


# --- Access to the test (the server owner) ---

func _show_access() -> void:
	_busy("Loading...")
	_request({"op": "access_invites"}, func(links: Dictionary):
		if not links.get("ok", false):
			notice = AccountSession.error_text(str(links.get("error", "")))
			_show_list()
			return
		_request({"op": "accounts"}, func(who: Dictionary):
			if not who.get("ok", false):
				notice = AccountSession.error_text(str(who.get("error", "")))
				_show_list()
				return
			_access_page(links.invites, who.accounts)))


func _access_page(links: Array, accounts: Array) -> void:
	page = Page.ACCESS
	_clear("Access to the test")
	_label("Only people you give an access link can make an account. Each link works once, for two weeks.")
	_button("Make an access link", _make_access)
	_heading("Links not used yet")
	if _access_link != "":
		_label("Copied to your clipboard:\n%s" % _access_link)
	for l in links:
		var open: Dictionary = l
		var row := HBoxContainer.new()
		_column.add_child(row)
		var text := Label.new()
		text.text = "Link %s..." % str(open.token).substr(0, 6)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		var take := _button("Take back", func(): _revoke_access(open), row)
		take.custom_minimum_size = Vector2(120, 44)
	_heading("Accounts (%d)" % accounts.size())
	for a in accounts:
		var entry: Dictionary = a
		var row := HBoxContainer.new()
		_column.add_child(row)
		var text := Label.new()
		text.text = "%s  %s%s" % [entry.name, entry.email, "  (disabled)" if entry.disabled else ""]
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		if entry.disabled:
			var back := _button("Enable", func(): _enable(entry), row)
			back.custom_minimum_size = Vector2(100, 44)
		elif not entry.owner:
			var off := _button("Disable", func(): _disable(entry), row)
			off.custom_minimum_size = Vector2(100, 44)
			var sure: bool = _handing_to == int(entry.id)
			var give := _button("Press again to hand over" if sure else "Make owner", func(): _hand_over(entry), row)
			give.custom_minimum_size = Vector2(sure and 240 or 130, 36)
		if not entry.owner:
			var fresh := _button("New password", func(): _temp_password(entry), row)
			fresh.custom_minimum_size = Vector2(150, 44)
			var doomed: bool = _removing == int(entry.id)
			var gone := _button("Press again to remove" if doomed else "Remove", func(): _remove_account(entry), row)
			gone.custom_minimum_size = Vector2(doomed and 220 or 100, 44)
	_button(UiTheme.back_text(), _show_list)
	_focus_first()


# --- The feedback inbox (the server owner) ---

func _show_feedback() -> void:
	_busy("Loading...")
	_request({"op": "feedback_list"}, func(a: Dictionary):
		if not a.get("ok", false):
			notice = AccountSession.error_text(str(a.get("error", "")))
			_show_list()
			return
		_feedback_page(a.notes))


## The Tutorial's Send feedback notes, newest first: who, when, which lesson, the text. The column scrolls.
func _feedback_page(notes: Array) -> void:
	page = Page.FEEDBACK
	_clear("Feedback inbox")
	if notes.is_empty():
		_label("No notes yet. Players send them from the Tutorial's Send feedback button.")
	else:
		_label("%d notes, the newest first." % notes.size())
	for k in range(notes.size() - 1, -1, -1):
		var n: Dictionary = notes[k]
		var when := Time.get_datetime_string_from_unix_time(int(n.get("at", 0)), true).left(16)
		_heading("%s, %s UTC" % [str(n.get("name", "?")), when])
		var where := str(n.get("where", ""))
		if where != "":
			_column.add_child(_caption(where))
		_label(str(n.get("text", "")))
	_button(UiTheme.back_text(), _show_list)
	_focus_first()


func _make_access() -> void:
	_request({"op": "make_access"}, func(a: Dictionary):
		if a.get("ok", false):
			_access_link = AccountSession.link("access", str(a.token))
			DisplayServer.clipboard_set(_access_link)
		else:
			notice = AccountSession.error_text(str(a.get("error", "")))
		_show_access())


func _revoke_access(open: Dictionary) -> void:
	_request({"op": "revoke_access", "invite": open.token}, func(_a): _show_access())


func _disable(entry: Dictionary) -> void:
	_request({"op": "disable", "account": int(entry.id)}, func(a: Dictionary):
		notice = ("%s is disabled." % entry.name) if a.get("ok", false) else AccountSession.error_text(str(a.get("error", "")))
		_show_access())


func _enable(entry: Dictionary) -> void:
	_request({"op": "enable", "account": int(entry.id)}, func(a: Dictionary):
		notice = ("%s is enabled again." % entry.name) if a.get("ok", false) else AccountSession.error_text(str(a.get("error", "")))
		_show_access())


## The owner gives an account a temporary password (shown once) when its
## player lost theirs; they change it after signing in.
func _temp_password(entry: Dictionary) -> void:
	_request({"op": "temp_password", "account": int(entry.id)}, func(a: Dictionary):
		if a.get("ok", false):
			DisplayServer.clipboard_set(str(a.password))
			notice = "%s's temporary password is %s (copied). Send it to them and ask them to change it." % [entry.name, str(a.password)]
		else:
			notice = AccountSession.error_text(str(a.get("error", "")))
		_show_access())


## The first press asks to be sure; the second deletes the account for good.
func _remove_account(entry: Dictionary) -> void:
	if _removing != int(entry.id):
		_removing = int(entry.id)
		notice = "Press again to delete %s's account, characters and Armory for good." % entry.name
		_show_access()
		return
	_removing = -1
	_request({"op": "remove_account", "account": int(entry.id)}, func(a: Dictionary):
		notice = ("%s's account is deleted." % entry.name) if a.get("ok", false) else AccountSession.error_text(str(a.get("error", "")))
		_show_access())


## The first press asks to be sure; the second gives the server away.
func _hand_over(entry: Dictionary) -> void:
	if _handing_to != int(entry.id):
		_handing_to = int(entry.id)
		notice = "Press again to make %s the owner of the server. You stop being the owner." % entry.name
		_show_access()
		return
	_handing_to = -1
	_request({"op": "hand_over", "account": int(entry.id)}, func(a: Dictionary):
		if a.get("ok", false):
			account["owner"] = false
			notice = "%s is the owner now." % entry.name
			_show_list()
		else:
			notice = AccountSession.error_text(str(a.get("error", "")))
			_show_access())


# --- A Kingdom ---

func _show_kingdom(entry: Dictionary) -> void:
	kingdom = entry
	_invite_code = ""
	_busy("Loading %s..." % entry.name)
	_load_members()


func _load_members() -> void:
	_request({"op": "members", "kingdom": kingdom.code}, func(a: Dictionary):
		if not a.get("ok", false):
			notice = AccountSession.error_text(str(a.get("error", "")))
			_show_list()
			return
		_members = a.members
		_kingdom_page())


func _is_admin() -> bool:
	return str(kingdom.get("role", "")) == "admin"


func _kingdom_page() -> void:
	page = Page.KINGDOM
	_clear(str(kingdom.name))
	var me := int(account.get("id", -1))
	var online := 0
	for m in _members:
		online += 1 if m.online else 0
	_heading("Members (%d, %d online)" % [_members.size(), online])
	for m in _members:
		var member: Dictionary = m
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_column.add_child(row)
		var role := "owner" if member.owner else str(member.role)
		var l := Label.new()
		l.text = "%s%s  (%s)%s" % ["> " if member.online else "   ", member.name, role, "  you" if int(member.id) == me else ""]
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		if _is_admin() and not member.owner and int(member.id) != me:
			if kingdom.owner:
				var promote := _button("Demote" if member.role == "admin" else "Make admin", func(): _set_role(member), row)
				promote.custom_minimum_size = Vector2(110, 44)
			if kingdom.owner or member.role == "player":
				var kick := _button("Kick", func(): _kick(member), row)
				kick.custom_minimum_size = Vector2(70, 44)
	_button("Enter the Kingdom", func(): enter_requested.emit(kingdom))
	if _is_admin():
		_heading("Invite someone")
		_button("Copy invite link", _make_invite)
		if _invite_code != "":
			_label("Link copied. One friend, within a week.\nCode: %s" % KingdomBook.show_code(_invite_code))
			_button("Copy the code", func(): DisplayServer.clipboard_set(KingdomBook.show_code(_invite_code)))
	_heading("Leave or close")
	if kingdom.owner:
		var gone := HoldButton.new()
		gone.text = "Hold to delete the Kingdom"
		gone.custom_minimum_size = Vector2(320, 44)
		gone.held.connect(_delete)
		_column.add_child(gone)
	else:
		_button("Leave the Kingdom", _leave)
	_button(UiTheme.back_text(), _show_list)
	_focus_first()


func _make_invite() -> void:
	_request({"op": "make_invite", "kingdom": kingdom.code}, func(a: Dictionary):
		if a.get("ok", false):
			_invite_code = str(a.token)
			DisplayServer.clipboard_set(AccountSession.link("join", _invite_code))
			_kingdom_page()
		else:
			notice = AccountSession.error_text(str(a.get("error", "")))
			_kingdom_page())


func _kick(member: Dictionary) -> void:
	_request({"op": "kick", "kingdom": kingdom.code, "account": int(member.id)}, func(a: Dictionary):
		notice = ("%s was kicked out." % member.name) if a.get("ok", false) else AccountSession.error_text(str(a.get("error", "")))
		_load_members())


func _set_role(member: Dictionary) -> void:
	var role := "player" if member.role == "admin" else "admin"
	_request({"op": "set_role", "kingdom": kingdom.code, "account": int(member.id), "role": role}, func(a: Dictionary):
		notice = ("%s is now %s." % [member.name, "an admin" if role == "admin" else "a player"]) if a.get("ok", false) else AccountSession.error_text(str(a.get("error", "")))
		_load_members())


func _delete() -> void:
	var name_text := str(kingdom.name)
	_request({"op": "delete_kingdom", "kingdom": kingdom.code}, func(a: Dictionary):
		notice = ("%s is gone." % name_text) if a.get("ok", false) else AccountSession.error_text(str(a.get("error", "")))
		_show_list())


func _leave() -> void:
	var name_text := str(kingdom.name)
	_request({"op": "leave", "kingdom": kingdom.code}, func(a: Dictionary):
		notice = ("You left %s." % name_text) if a.get("ok", false) else AccountSession.error_text(str(a.get("error", "")))
		_show_list())
