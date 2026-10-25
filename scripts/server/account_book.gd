class_name AccountBook
extends RefCounted
## The game server's accounts and their sign-ins (docs/design/server.md). An
## account belongs to one Discord user. A sign-in is a random token the
## player's device keeps; it names the account and expires if unused.
## Plain data with no network, saved as a dictionary.

var accounts := {}
var _by_discord := {}
var sessions := {}
var next_id := 1
## Seconds since 1970; replaced in tests.
var clock: Callable = func() -> int: return int(Time.get_unix_time_from_system())


func is_empty() -> bool:
	return accounts.is_empty()


func find_discord(discord_id: String) -> Dictionary:
	var id: int = _by_discord.get(discord_id, 0)
	return accounts.get(id, {})


## A new account; the first one is the server's owner.
func create(discord_id: String, name: String) -> Dictionary:
	var account := {"id": next_id, "discord": discord_id, "name": name, "owner": accounts.is_empty(),
			"disabled": false, "created": clock.call()}
	accounts[next_id] = account
	_by_discord[discord_id] = next_id
	next_id += 1
	return account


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


func disable(account_id: int) -> void:
	if not accounts.has(account_id):
		return
	accounts[account_id].disabled = true
	for token in sessions.keys():
		if sessions[token].account == account_id:
			sessions.erase(token)


func to_dict() -> Dictionary:
	return {"accounts": accounts.values(), "sessions": sessions, "next_id": next_id}


func load_dict(data: Dictionary) -> void:
	accounts.clear()
	_by_discord.clear()
	sessions.clear()
	for a in data.get("accounts", []):
		var id := int(a.id)
		accounts[id] = {"id": id, "discord": str(a.discord), "name": str(a.name), "owner": bool(a.owner),
				"disabled": bool(a.disabled), "created": int(a.created)}
		_by_discord[str(a.discord)] = id
	var saved: Dictionary = data.get("sessions", {})
	for token in saved:
		sessions[token] = {"account": int(saved[token].account), "expires": int(saved[token].expires)}
	next_id = int(data.get("next_id", accounts.size() + 1))
