class_name AccountBook
extends RefCounted
## The game server's accounts and their sign-ins (docs/design/server.md). An
## account has an email address (its login, kept in lower case), a password
## kept as a salted hash (`Passwords`) and a name other players see. A sign-in
## is a random token the player's device keeps; it names the account and
## expires if unused. Plain data with no network, saved as a dictionary.

var accounts := {}
var _by_email := {}
var sessions := {}
var next_id := 1
## Seconds since 1970; replaced in tests.
var clock: Callable = func() -> int: return int(Time.get_unix_time_from_system())


func is_empty() -> bool:
	return accounts.is_empty()


static func clean_email(text: String) -> String:
	return text.strip_edges().to_lower()


## Whether `text` (already cleaned) looks like an email address.
static func is_email(text: String, max_length: int) -> bool:
	if text.length() > max_length or text.contains(" "):
		return false
	var at := text.find("@")
	return at > 0 and at == text.rfind("@") and text.find(".", at) > at + 1 and not text.ends_with(".")


func find_email(email: String) -> Dictionary:
	var id: int = _by_email.get(clean_email(email), 0)
	return accounts.get(id, {})


## A new account; the first one is the server's owner. `password` is a
## `Passwords` record.
func create(email: String, name: String, password: Dictionary, recovery := {}) -> Dictionary:
	email = clean_email(email)
	var account := {"id": next_id, "email": email, "password": password, "recovery": recovery, "name": name,
			"owner": accounts.is_empty(), "disabled": false, "created": clock.call(), "confirmed": false, "confirm": {}}
	accounts[next_id] = account
	_by_email[email] = next_id
	next_id += 1
	return account


## A new password (a `Passwords` record) and optionally a new recovery key
## record; every sign-in of the account ends.
func set_password(account_id: int, password: Dictionary, recovery := {}) -> void:
	if not accounts.has(account_id):
		return
	accounts[account_id].password = password
	if not recovery.is_empty():
		accounts[account_id].recovery = recovery
	for token in sessions.keys():
		if sessions[token].account == account_id:
			sessions.erase(token)


func update_name(account_id: int, name: String) -> void:
	if accounts.has(account_id):
		accounts[account_id].name = name


## A fresh sign-in for the account: its token.
func open_session(account_id: int, session_days: int) -> String:
	var token := Crypto.new().generate_random_bytes(16).hex_encode()
	sessions[token] = {"account": account_id, "expires": clock.call() + session_days * 86400}
	return token


## The account a token signs in, or an empty dictionary when it is unknown,
## expired or the account is disabled. A use renews it.
func account_for(token: String, session_days: int) -> Dictionary:
	var session: Dictionary = sessions.get(token, {})
	if session.is_empty():
		return {}
	if session.expires < clock.call():
		sessions.erase(token)
		return {}
	var account: Dictionary = accounts.get(session.account, {})
	if account.is_empty() or account.disabled:
		return {}
	session.expires = clock.call() + session_days * 86400
	return account


func close_session(token: String) -> void:
	sessions.erase(token)


func enable(account_id: int) -> void:
	if accounts.has(account_id):
		accounts[account_id].disabled = false


## The server's ownership goes from one account to another (the old owner
## becomes an ordinary account).
func hand_over(from_id: int, to_id: int) -> void:
	if accounts.has(from_id) and accounts.has(to_id):
		accounts[from_id].owner = false
		accounts[to_id].owner = true
		accounts[to_id].disabled = false


func disable(account_id: int) -> void:
	if not accounts.has(account_id):
		return
	accounts[account_id].disabled = true
	for token in sessions.keys():
		if sessions[token].account == account_id:
			sessions.erase(token)


## The account and every sign-in of it are gone (the caller checks it may be).
func remove(account_id: int) -> void:
	var account: Dictionary = accounts.get(account_id, {})
	if account.is_empty():
		return
	_by_email.erase(account.email)
	accounts.erase(account_id)
	for token in sessions.keys():
		if sessions[token].account == account_id:
			sessions.erase(token)


func to_dict() -> Dictionary:
	return {"accounts": accounts.values(), "sessions": sessions, "next_id": next_id}


func load_dict(data: Dictionary) -> void:
	accounts.clear()
	_by_email.clear()
	sessions.clear()
	for a in data.get("accounts", []):
		var id := int(a.id)
		accounts[id] = {"id": id, "email": str(a.email), "password": a.get("password", {}), "recovery": a.get("recovery", {}), "name": str(a.name),
				"owner": bool(a.owner), "disabled": bool(a.disabled), "created": int(a.created),
				"confirmed": bool(a.get("confirmed", false)), "confirm": a.get("confirm", {})}
		_by_email[str(a.email)] = id
	var saved: Dictionary = data.get("sessions", {})
	for token in saved:
		sessions[token] = {"account": int(saved[token].account), "expires": int(saved[token].expires)}
	next_id = int(data.get("next_id", accounts.size() + 1))
