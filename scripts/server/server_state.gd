class_name ServerState
extends RefCounted
## The game server's accounts, Kingdoms and invite links, and what players can
## ask of them (docs/design/server.md, phase 2). `handle` takes one request, a
## dictionary with an "op" (and a sign-in "token" for everything but logging
## in), and calls `reply` with a dictionary: {"ok": true, ...} or
## {"ok": false, "error": code}. Sign-in is asynchronous (Discord), the rest
## answers at once. Every change is saved at once through the SaveStore.
##
## The first account is made through a one-time invite link the server prints
## in its log when it starts with no accounts ("bootstrap invite").

## A Kingdom's member was removed (kicked, left) or the Kingdom deleted
## (account_id 0): the gateway drops them from the live room.
signal membership_ended(kingdom: String, account_id: int)
## An account was disabled.
signal account_disabled(account_id: int)

var rules: ServerRules
var accounts: AccountBook
var kingdoms: KingdomBook
var identity: Identity
var store: SaveStore
## Whether an account is in a Kingdom's room right now: (account_id, kingdom).
var is_online: Callable = func(_account: int, _kingdom: String) -> bool: return false
## Where the page may send the player back from Discord, for the sign-in.
var redirect_uri := ""


func _init(save_store: SaveStore, who: Identity, server_rules: ServerRules = null) -> void:
	store = save_store
	identity = who
	rules = server_rules if server_rules else ServerRules.new()
	accounts = AccountBook.new()
	kingdoms = KingdomBook.new(rules)
	accounts.load_dict(store.read("accounts"))
	kingdoms.load_dict(store.read("kingdoms"))


## The one-time link that creates the first account, or "" when accounts exist.
func ensure_bootstrap() -> String:
	if not accounts.is_empty():
		return ""
	for inv in kingdoms.invites.values():
		if inv.kingdom == "" and inv.by == 0 and inv.uses > 0 and inv.expires >= kingdoms.clock.call():
			return inv.token
	var made := kingdoms.make_invite("", 0)
	_save()
	return made.token


func _save() -> void:
	store.write("accounts", accounts.to_dict())
	store.write("kingdoms", kingdoms.to_dict())


static func fail(error: String) -> Dictionary:
	return {"ok": false, "error": error}


func _account(op: Dictionary) -> Dictionary:
	return accounts.account_for(str(op.get("token", "")), rules.session_days)


func _view(account: Dictionary) -> Dictionary:
	return {"id": account.id, "name": account.name, "owner": account.owner}


func handle(op: Dictionary, reply: Callable) -> void:
	var name := str(op.get("op", ""))
	match name:
		"config":
			reply.call({"ok": true, "discord_client_id": identity.client_id(), "redirect_uri": redirect_uri})
		"login":
			_login(op, reply)
		"invite_info":
			var info := kingdoms.invite_info(str(op.get("invite", "")))
			info["ok"] = true
			reply.call(info)
		_:
			var account := _account(op)
			if account.is_empty():
				reply.call(fail("bad_token"))
				return
			reply.call(_signed_in(name, op, account))


func _login(op: Dictionary, reply: Callable) -> void:
	if op.has("token") and str(op.token) != "":
		var resumed := _account(op)
		if resumed.is_empty():
			reply.call(fail("bad_token"))
		else:
			reply.call({"ok": true, "account": _view(resumed), "token": str(op.token)})
		return
	identity.exchange(str(op.get("code", "")), str(op.get("redirect", redirect_uri)), func(who: Dictionary):
		if not who.get("ok", false):
			reply.call(fail("login_failed"))
			return
		var account := accounts.find_discord(who.id)
		var invite := str(op.get("invite", ""))
		if account.is_empty():
			if not kingdoms.invite_info(invite).get("valid", false):
				reply.call(fail("not_invited"))
				return
			account = accounts.create(who.id, kingdoms.clean_name(who.name))
		elif account.disabled:
			reply.call(fail("disabled"))
			return
		var joined := ""
		if invite != "":
			var redeemed := kingdoms.redeem(invite, account.id)
			if redeemed.ok:
				joined = redeemed.kingdom
		var token := accounts.open_session(account.id, rules.session_days)
		_save()
		reply.call({"ok": true, "token": token, "account": _view(account), "joined": joined}))


func _signed_in(name: String, op: Dictionary, account: Dictionary) -> Dictionary:
	var id: int = account.id
	var code := str(op.get("kingdom", ""))
	match name:
		"resume":
			return {"ok": true, "account": _view(account)}
		"logout":
			accounts.close_session(str(op.token))
			_save()
			return {"ok": true}
		"accept":
			var redeemed := kingdoms.redeem(str(op.get("invite", "")), id)
			if redeemed.ok:
				_save()
			return redeemed
		"kingdoms":
			return {"ok": true, "kingdoms": kingdoms.of_account(id)}
		"create_kingdom":
			var made := kingdoms.create(id, str(op.get("name", "")))
			if made.ok:
				_save()
			return made
		"delete_kingdom":
			var deleted := kingdoms.delete(code, id)
			if deleted.ok:
				membership_ended.emit(code, 0)
				_save()
			return deleted
		"members":
			if kingdoms.role_of(code, id) == "":
				return fail("forbidden")
			var out := []
			for m in kingdoms.members(code):
				var who: Dictionary = accounts.accounts.get(m.id, {})
				out.append({"id": m.id, "name": who.get("name", "?"), "role": m.role, "owner": m.owner,
						"online": is_online.call(m.id, code)})
			return {"ok": true, "members": out}
		"make_invite":
			var made_invite := kingdoms.make_invite(code, id)
			if made_invite.ok:
				_save()
			return made_invite
		"invites":
			return {"ok": true, "invites": kingdoms.open_invites(code, id)}
		"revoke_invite":
			var revoked := kingdoms.revoke_invite(str(op.get("invite", "")), id)
			if revoked.ok:
				_save()
			return revoked
		"kick":
			var target := int(op.get("account", 0))
			var kicked := kingdoms.kick(code, id, target)
			if kicked.ok:
				membership_ended.emit(code, target)
				_save()
			return kicked
		"set_role":
			var changed := kingdoms.set_role(code, id, int(op.get("account", 0)), str(op.get("role", "")))
			if changed.ok:
				_save()
			return changed
		"leave":
			var left := kingdoms.leave(code, id)
			if left.ok:
				membership_ended.emit(code, id)
				_save()
			return left
		"disable":
			if not account.owner:
				return fail("forbidden")
			var target_id := int(op.get("account", 0))
			if target_id == id or not accounts.accounts.has(target_id):
				return fail("forbidden")
			accounts.disable(target_id)
			account_disabled.emit(target_id)
			_save()
			return {"ok": true}
	return fail("unknown_op")
