class_name KingdomBook
extends RefCounted
## The game server's Kingdoms and their invite links (docs/design/server.md).
## A Kingdom has a name, an owner (who made it), and members who are admins
## or players. Admins make invite links and kick players; only the owner
## makes or removes admins, and the owner can't be kicked. There are two kinds
## of invite, both expiring and used a limited number of times: a Kingdom
## invite (a short code an admin makes, adds an existing account to the
## Kingdom) and an access invite (a long token the server owner makes, with
## no Kingdom: it lets one person create an account).
## Plain data with no network, saved as a dictionary. Every method that can
## be refused returns {"ok": false, "error": code} and changes nothing.

const ADMIN := "admin"
const PLAYER := "player"

var rules: ServerRules
var kingdoms := {}
var invites := {}
## Per Kingdom code: {week, times: [{name, ticks}]}, the best times of the week at the Deep's weekly Depth
## (DeepConfig.board_size of them, best first). A new week starts the board again.
var boards := {}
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


## An invite for `code` made by an admin; `code` "" is an access invite
## (the caller checks `by` may make it; 0 is the server itself, for the first
## account).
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
	var token := Crypto.new().generate_random_bytes(16).hex_encode() if code == "" else new_code()
	while invites.has(token):
		token = new_code()
	var uses := rules.invite_uses if code != "" else rules.access_uses
	var days := rules.invite_days if code != "" else rules.access_days
	invites[token] = {"token": token, "kingdom": code, "by": by, "made": clock.call(),
			"expires": clock.call() + days * 86400, "uses": uses}
	return {"ok": true, "token": token, "expires": invites[token].expires, "uses": uses}


## A Kingdom invite code: 8 letters and digits without look-alikes, shown as
## two groups of four (ABCD-EFGH). Stored without the dash.
static func new_code() -> String:
	var letters := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	var bytes := Crypto.new().generate_random_bytes(8)
	var out := ""
	for b in bytes:
		out += letters[b % letters.length()]
	return out


static func show_code(code: String) -> String:
	return code.substr(0, 4) + "-" + code.substr(4) if code.length() == 8 else code


## The stored key for what a player typed: access tokens as they are, Kingdom
## codes in capitals without dashes or spaces.
func find_key(typed: String) -> String:
	typed = typed.strip_edges()
	if invites.has(typed):
		return typed
	return typed.to_upper().replace("-", "").replace(" ", "")


func _usable(inv: Dictionary) -> bool:
	return inv.uses > 0 and inv.expires >= clock.call()


## Whether the link can be used now, with where it leads.
func invite_info(token: String) -> Dictionary:
	var inv: Dictionary = invites.get(find_key(token), {})
	if inv.is_empty() or not _usable(inv):
		return {"valid": false}
	var k: Dictionary = kingdoms.get(inv.kingdom, {})
	if inv.kingdom != "" and k.is_empty():
		return {"valid": false}
	return {"valid": true, "type": "access" if inv.kingdom == "" else "kingdom", "kingdom": inv.kingdom,
			"kingdom_name": k.get("name", ""), "by": inv.by}


## Whether the Kingdom can take one more member.
func has_room(code: String) -> bool:
	return kingdoms.has(code) and kingdoms[code].members.size() < rules.max_members


func open_invites(code: String, by: int) -> Array:
	if not is_admin(code, by):
		return []
	var out := []
	for inv in invites.values():
		if inv.kingdom == code and _usable(inv):
			out.append({"token": inv.token, "expires": inv.expires, "uses": inv.uses})
	return out


## The open access invites.
func open_access() -> Array:
	var out := []
	for inv in invites.values():
		if inv.kingdom == "" and _usable(inv):
			out.append({"token": inv.token, "expires": inv.expires, "uses": inv.uses})
	out.sort_custom(func(a, b): return a.expires < b.expires)
	return out


func revoke_invite(token: String, by: int) -> Dictionary:
	token = find_key(token)
	var inv: Dictionary = invites.get(token, {})
	if inv.is_empty() or not is_admin(inv.kingdom, by):
		return fail("forbidden")
	invites.erase(token)
	return {"ok": true}


## The server owner takes back an access invite (the caller checks that).
func revoke_access(token: String) -> Dictionary:
	var inv: Dictionary = invites.get(token, {})
	if inv.is_empty() or inv.kingdom != "":
		return fail("forbidden")
	invites.erase(token)
	return {"ok": true}


## Uses one go of the link for `account_id`: they join its Kingdom as a
## player. Returns {ok, kingdom} (kingdom "" for an account-only link).
func redeem(token: String, account_id: int) -> Dictionary:
	token = find_key(token)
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


## An account is gone: it leaves every Kingdom it was in and its open
## invites are dropped. Kingdoms it owns stay (the caller deletes or refuses
## them first). Returns the codes of the Kingdoms it left.
func remove_account(account_id: int) -> Array:
	var left := []
	for k in kingdoms.values():
		if k.members.erase(account_id):
			left.append(k.code)
	for token in invites.keys():
		if invites[token].by == account_id:
			invites.erase(token)
	return left


## Writes a clear time of `week` ("ticks" of the sand clock) by `name` on Kingdom `code`'s board: a player keeps their
## best, the board keeps `size` entries. Returns whether it is on the board now.
func post_time(code: String, week: int, name: String, ticks: int, size: int) -> bool:
	if not kingdoms.has(code) or ticks <= 0 or name == "":
		return false
	var board: Dictionary = boards.get(code, {})
	if int(board.get("week", -1)) != week:
		board = {"week": week, "times": []}
	var times: Array = board.times
	for k in times.size():
		if times[k].name == name:
			if int(times[k].ticks) <= ticks:
				boards[code] = board
				return true
			times.remove_at(k)
			break
	times.append({"name": name, "ticks": ticks})
	times.sort_custom(func(a, b): return int(a.ticks) < int(b.ticks) or (int(a.ticks) == int(b.ticks) and str(a.name) < str(b.name)))
	if times.size() > size:
		times.resize(size)
	boards[code] = board
	for t in times:
		if t.name == name:
			return true
	return false


## The best times of `week` on Kingdom `code`'s board ([{name, ticks}], best first), empty for another week.
func times_of(code: String, week: int) -> Array:
	var board: Dictionary = boards.get(code, {})
	return board.times.duplicate(true) if int(board.get("week", -1)) == week else []


func to_dict() -> Dictionary:
	var rows := []
	for code in boards:
		rows.append({"code": code, "week": boards[code].week, "times": boards[code].times})
	return {"kingdoms": kingdoms.values(), "invites": invites.values(), "boards": rows}


func load_dict(data: Dictionary) -> void:
	kingdoms.clear()
	invites.clear()
	boards.clear()
	for row in data.get("boards", []):
		var times := []
		for t in row.get("times", []):
			times.append({"name": str(t.name), "ticks": int(t.ticks)})
		boards[str(row.code)] = {"week": int(row.week), "times": times}
	for k in data.get("kingdoms", []):
		var members := {}
		for id in k.members:
			members[int(id)] = str(k.members[id])
		kingdoms[str(k.code)] = {"code": str(k.code), "name": str(k.name), "owner": int(k.owner),
				"members": members, "created": int(k.created)}
	for inv in data.get("invites", []):
		invites[str(inv.token)] = {"token": str(inv.token), "kingdom": str(inv.kingdom), "by": int(inv.by),
				"made": int(inv.made), "expires": int(inv.expires), "uses": int(inv.uses)}
