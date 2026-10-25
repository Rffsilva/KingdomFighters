class_name DiscordIdentity
extends Identity
## Signs players in with Discord (OAuth2 "authorization code" flow). The page
## sends the player to Discord, which sends them back with `?code=...`; here
## the server trades that code for an access token (with the Discord
## application's secret) and asks Discord who the token belongs to. The
## application's id and secret come from the environment (DISCORD_CLIENT_ID,
## DISCORD_CLIENT_SECRET), never from the repository.

const TOKEN_URL := "https://discord.com/api/oauth2/token"
const USER_URL := "https://discord.com/api/users/@me"

var _host: Node
var _client_id: String
var _secret: String


## `host` is a node in the scene tree that can hold the HTTP requests.
func _init(host: Node, id: String, secret: String) -> void:
	_host = host
	_client_id = id
	_secret = secret


func client_id() -> String:
	return _client_id


func exchange(code: String, redirect: String, done: Callable) -> void:
	var form := "&".join([
		"client_id=" + _client_id.uri_encode(),
		"client_secret=" + _secret.uri_encode(),
		"grant_type=authorization_code",
		"code=" + code.uri_encode(),
		"redirect_uri=" + redirect.uri_encode()])
	_request(TOKEN_URL, ["Content-Type: application/x-www-form-urlencoded"], HTTPClient.METHOD_POST, form,
			func(status: int, body: String):
				var token := parse_token(status, body)
				if token == "":
					done.call({"ok": false})
					return
				_request(USER_URL, ["Authorization: Bearer " + token], HTTPClient.METHOD_GET, "",
						func(user_status: int, user_body: String): done.call(parse_user(user_status, user_body))))


func _request(url: String, headers: Array, method: HTTPClient.Method, body: String, done: Callable) -> void:
	var http := HTTPRequest.new()
	http.timeout = 10.0
	_host.add_child(http)
	http.request_completed.connect(func(_result: int, status: int, _headers: PackedStringArray, data: PackedByteArray):
		http.queue_free()
		done.call(status, data.get_string_from_utf8()))
	if http.request(url, PackedStringArray(headers), method, body) != OK:
		http.queue_free()
		done.call(0, "")


## The access token in Discord's answer to the code, or "".
static func parse_token(status: int, body: String) -> String:
	if status != 200:
		return ""
	var data: Variant = _parse(body)
	return str(data.get("access_token", "")) if data is Dictionary else ""


## {ok, id, name} from Discord's answer about the user; the name is the
## display name when there is one, else the username.
static func parse_user(status: int, body: String) -> Dictionary:
	if status != 200:
		return {"ok": false}
	var data: Variant = _parse(body)
	if not data is Dictionary or str(data.get("id", "")) == "":
		return {"ok": false}
	var shown := str(data.get("global_name", "")) if data.get("global_name") != null else ""
	return {"ok": true, "id": str(data.id), "name": shown if shown != "" else str(data.get("username", "player"))}


## The JSON in `body`, or null (without the engine logging an error).
static func _parse(body: String) -> Variant:
	var json := JSON.new()
	return json.data if json.parse(body) == OK else null
