class_name KingdomBook
extends RefCounted
## The game server's Kingdoms and their invite links (docs/design/server.md).
## A Kingdom has a name, an owner (who made it), and members who are admins
## or players. Admins make invite links and kick players; only the owner
## makes or removes admins, and the owner can't be kicked. An invite link is a
## token that expires and works a limited number of times; a link with no
## Kingdom only creates an account (the server's first one).
## Plain data with no network, saved as a dictionary. Every method that can
## be refused returns {"ok": false, "error": code} and changes nothing.

const ADMIN := "admin"
const PLAYER := "player"

var rules: ServerRules
var kingdoms := {}
var invites := {}
## Seconds since 1970; replaced in tests.
var clock: Callable = func() -> int: return int(Time.get_unix_time_from_system())


func _init(server_rules: ServerRules) -> void:
	rules = server_rules


static func fail(error: String) -> Dictionary:
	return {"ok": false, "error": error}


func role_of(code: String, account_id: int) -> String:
	return kingdoms.get(code, {}).get("members", {}).get(account_id, "")


func is_admin(code: String, account_id: int) -> bool:
	return role_of(code, account_id) == ADMIN


func is_owner(code: String, account_id: int) -> bool:
	return kingdoms.get(code, {}).get("owner", 0) == account_id


func clean_name(text: String) -> String:
	return text.strip_edges().replace("\n", " ").substr(0, rules.name_max)


func owned_count(account_id: int) -> int:
	var n := 0
	for k in kingdoms.values():
		if k.owner == account_id:
			n += 1
	return n


## A new Kingdom owned by `account_id`, who is its admin. Its code is five
## letters, the same as an Online room's.
func create(account_id: int, name: String) -> Dictionary:
	name = clean_name(name)
	if name.is_empty():
		return fail("invalid_name")
	if owned_count(account_id) >= rules.max_owned_kingdoms:
		return fail("limit")
	var code := NetTransport.random_code()
	while kingdoms.has(code):
		code = NetTransport.random_code()
	kingdoms[code] = {"code": code, "name": name, "owner": account_id, "members": {account_id: ADMIN},
			"created": clock.call()}
	return {"ok": true, "code": code}


func delete(code: String, account_id: int) -> Dictionary:
	if not is_owner(code, account_id):
		return fail("forbidden")
	kingdoms.erase(code)
	for token in invites.keys():
		if invites[token].kingdom == code:
			invites.erase(token)
	return {"ok": true}


## Kingdoms `account_id` belongs to, as [{code, name, role, owner, members}].
func of_account(account_id: int) -> Array:
	var out := []
	for k in kingdoms.values():
		if k.members.has(account_id):
			out.append({"code": k.code, "name": k.name, "role": k.members[account_id],
					"owner": k.owner == account_id, "members": k.members.size()})
	out.sort_custom(func(a, b): return a.name.naturalnocasecmp_to(b.name) < 0)
	return out


## A link for `code` made by an admin. `code` "" is the first account's link,
## made by the server (`by` 0).
func make_invite(code: String, by: int) -> Dictionary:
	if code != "":
		if not is_admin(code, by):
			return fail("forbidden")
		var open := 0
		for inv in invites.values():
			if inv.kingdom == code and _usable(inv):
				open += 1
		if open >= rules.max_open_invites:
			return fail("limit")
	var today := 0
	for inv in invites.values():
		if inv.by == by and inv.made > clock.call() - 86400:
			today += 1
	if by != 0 and today >= rules.invites_per_day:
		return fail("limit")
	var token := Crypto.new().generate_random_bytes(16).hex_encode()
	var uses := rules.invite_uses if code != "" else 1
	invites[token] = {"token": token, "kingdom": code, "by": by, "made": clock.call(),
			"expires": clock.call() + rules.invite_days * 86400, "uses": uses}
	return {"ok": true, "token": token, "expires": invites[token].expires, "uses": uses}


func _usable(inv: Dictionary) -> bool:
	return inv.uses > 0 and inv.expires >= clock.call()


## Whether the link can be used now, with where it leads.
func invite_info(token: String) -> Dictionary:
	var inv: Dictionary = invites.get(token, {})
	if inv.is_empty() or not _usable(inv):
		return {"valid": false}
	var k: Dictionary = kingdoms.get(inv.kingdom, {})
	if inv.kingdom != "" and k.is_empty():
		return {"valid": false}
	return {"valid": true, "kingdom": inv.kingdom, "kingdom_name": k.get("name", ""), "by": inv.by}


func open_invites(code: String, by: int) -> Array:
	if not is_admin(code, by):
		return []
	var out := []
	for inv in invites.values():
		if inv.kingdom == code and _usable(inv):
			out.append({"token": inv.token, "expires": inv.expires, "uses": inv.uses})
	return out


func revoke_invite(token: String, by: int) -> Dictionary:
	var inv: Dictionary = invites.get(token, {})
	if inv.is_empty() or not is_admin(inv.kingdom, by):
		return fail("forbidden")
	invites.erase(token)
	return {"ok": true}


## Uses one go of the link for `account_id`: they join its Kingdom as a
## player. Returns {ok, kingdom} (kingdom "" for an account-only link).
func redeem(token: String, account_id: int) -> Dictionary:
	var inv: Dictionary = invites.get(token, {})
	if inv.is_empty() or not _usable(inv):
		return fail("bad_invite")
	var code: String = inv.kingdom
	if code != "":
		if not kingdoms.has(code):
			return fail("bad_invite")
		var members: Dictionary = kingdoms[code].members
		if members.has(account_id):
			return {"ok": true, "kingdom": code}
		if members.size() >= rules.max_members:
			return fail("full")
		members[account_id] = PLAYER
	inv.uses -= 1
	if inv.uses <= 0:
		invites.erase(token)
	return {"ok": true, "kingdom": code}


## Members as [{id, role, owner}].
func members(code: String) -> Array:
	var out := []
	var k: Dictionary = kingdoms.get(code, {})
	for id in k.get("members", {}):
		out.append({"id": id, "role": k.members[id], "owner": k.owner == id})
	return out


## An admin removes a player; only the owner removes an admin; nobody
## removes the owner.
func kick(code: String, by: int, target: int) -> Dictionary:
	if not is_admin(code, by) or role_of(code, target) == "":
		return fail("forbidden")
	if is_owner(code, target) or target == by:
		return fail("forbidden")
	if role_of(code, target) == ADMIN and not is_owner(code, by):
		return fail("forbidden")
	kingdoms[code].members.erase(target)
	return {"ok": true}


## The owner makes a member an admin, or a player again.
func set_role(code: String, by: int, target: int, role: String) -> Dictionary:
	if not is_owner(code, by) or role_of(code, target) == "" or is_owner(code, target):
		return fail("forbidden")
	if role != ADMIN and role != PLAYER:
		return fail("invalid")
	kingdoms[code].members[target] = role
	return {"ok": true}


## A member leaves; the owner can't (they delete the Kingdom instead).
func leave(code: String, account_id: int) -> Dictionary:
	if role_of(code, account_id) == "" or is_owner(code, account_id):
		return fail("forbidden")
	kingdoms[code].members.erase(account_id)
	return {"ok": true}


func to_dict() -> Dictionary:
	return {"kingdoms": kingdoms.values(), "invites": invites.values()}


func load_dict(data: Dictionary) -> void:
	kingdoms.clear()
	invites.clear()
	for k in data.get("kingdoms", []):
		var members := {}
		for id in k.members:
			members[int(id)] = str(k.members[id])
		kingdoms[str(k.code)] = {"code": str(k.code), "name": str(k.name), "owner": int(k.owner),
				"members": members, "created": int(k.created)}
	for inv in data.get("invites", []):
		invites[str(inv.token)] = {"token": str(inv.token), "kingdom": str(inv.kingdom), "by": int(inv.by),
				"made": int(inv.made), "expires": int(inv.expires), "uses": int(inv.uses)}
