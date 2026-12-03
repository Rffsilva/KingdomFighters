class_name AccountSession
extends RefCounted
## The player's side of signing in to the game server (docs/design/server.md):
## the session token kept on this device, what the page's address says (an
## access link `?access=TOKEN` or a Kingdom's `?join=CODE`), the links the game
## hands out and the words for the server's error codes.

const PATH := "user://session.cfg"
## Query keys the game reads and then removes from the page's address.
const PAGE_KEYS: Array[String] = ["access", "join", "confirm"]


## The saved sign-in for this server, or "".
static func saved_token(server_url: String, path := PATH) -> String:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return ""
	return str(cfg.get_value(server_url, "token", ""))


static func save_token(server_url: String, token: String, path := PATH) -> void:
	var cfg := ConfigFile.new()
	cfg.load(path)
	if token == "":
		if cfg.has_section(server_url):
			cfg.erase_section(server_url)
	else:
		cfg.set_value(server_url, "token", token)
	cfg.save(path)


## A page parameter ("" outside the browser or when absent).
static func page_param(key: String) -> String:
	if not OS.has_feature("web"):
		return ""
	return str(JavaScriptBridge.eval("(new URLSearchParams(location.search).get(%s) || '')" % JSON.stringify(key), true))


## Takes the invites out of the page's address so a reload doesn't use a spent
## link again. Other parameters (the server's address) stay.
static func clean_page_address() -> void:
	if not OS.has_feature("web"):
		return
	var keys := JSON.stringify(PAGE_KEYS)
	JavaScriptBridge.eval("(function () { const q = new URLSearchParams(location.search); %s.forEach(k => q.delete(k)); const s = q.toString(); history.replaceState(null, '', location.pathname + (s ? '?' + s : '')); })()" % keys, true)


## A link on this page with one parameter (`access` or `join`), keeping the
## server's address. Outside the browser it is the bare value.
static func link(key: String, value: String) -> String:
	if not OS.has_feature("web"):
		return value
	return str(JavaScriptBridge.eval(
			"(function () { const q = new URLSearchParams(location.search); %s.forEach(k => q.delete(k)); q.set(%s, %s); return location.origin + location.pathname + '?' + q.toString(); })()"
			% [JSON.stringify(PAGE_KEYS), JSON.stringify(key), JSON.stringify(value)], true))


## Plain words for the server's error codes.
static func error_text(code: String) -> String:
	match code:
		"unreachable": return "Could not reach the game server."
		"refused": return "The game server refused the request."
		"bad_token": return "Your sign-in ended. Sign in again."
		"not_invited": return "Kingdom Fighters is in a private test. You need an invite link from a friend's Kingdom to make an account."
		"bad_login": return "That email and password don't match."
		"locked": return "Too many tries. Wait ten minutes, or reset your password."
		"bad_email": return "That doesn't look like an email address."
		"email_taken": return "That email already has an account. Sign in instead."
		"stale": return "Your characters changed on another device. Taking the newer copy."
		"too_big": return "Your characters and chest are too big for the server to keep."
		"invalid_vault": return "The server could not read your characters."
		"weak_password": return "The password needs at least 8 characters."
		"bad_recovery": return "That recovery key or code is wrong or has expired."
		"bad_confirmation": return "That confirmation link is wrong or has expired. Ask for a new mail on your Kingdoms page."
		"no_mail": return "This server can't send mail. Use your recovery key."
		"disabled": return "This account has been disabled."
		"owns_kingdom": return "You own a Kingdom. Delete it first, or ask the server owner to remove your account."
		"forbidden": return "You are not allowed to do that."
		"limit": return "That is more than the limit allows."
		"invalid_name": return "Type a name."
		"invalid": return "That is not allowed."
		"bad_invite": return "That invite has expired, was already used, or is not for this."
		"full": return "That Kingdom is full."
	return "Something went wrong (%s)." % code
