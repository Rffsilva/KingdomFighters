class_name VaultSync
extends Node
## Keeps the signed-in account's characters and chest in step with the game
## server (docs/design/server.md, the account's vault). While a player is
## signed in the game saves to a folder of its own (`SavePaths`), a mirror of
## the vault: this node fills it from the server when the player signs in,
## watches the two files and sends a changed one to the server. Loaded as the
## VaultService autoload; tests make their own.
##
## The server counts revisions. The mirror remembers the revision and the
## content it last agreed with the server on (`vault.json`), so:
## - the server is ahead: its copy replaces the mirror's;
## - the server is where the mirror left it: a changed file is sent;
## - the server is behind (it lost its data): the mirror is sent.
## A send that finds the server ahead (another device saved first) is
## answered with the server's copy, which replaces the mirror's. Without the
## server the game carries on from the mirror and sends what changed when it
## is back.

signal status_changed

const CHECK_SECONDS := 2.0
const RETRY_SECONDS := 15.0
const SYNC_FILE := "vault.json"
const STATE_PATH := "user://vault_state.cfg"

## A line for the Online page: how the saves stand.
var status := ""
var signed_in := false
var token := ""

var _client: AccountClient
var _server_url := ""
var _synced := {"rev": 0, "roster": "", "chest": ""}
var _ready_to_send := false
var _busy := false
var _wait := 0.0


## The autoload, or null where there is none (tests).
static func service() -> VaultSync:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("VaultService") as VaultSync if tree else null


## Starts keeping the account's saves: switches the game's saves to the
## account's mirror and asks the server for its copy.
func begin(server_url: String, session_token: String, account_id: int) -> void:
	end()
	_server_url = server_url
	token = session_token
	signed_in = true
	_client = AccountClient.new(server_url)
	SavePaths.use_account(account_id)
	_remember(account_id)
	_synced = _load_synced()
	_set_status("Loading your characters...")
	_pull()


## The player signed out: the game goes back to the device's own saves.
func end() -> void:
	signed_in = false
	token = ""
	_ready_to_send = false
	_busy = false
	_client = null
	SavePaths.use_device()
	_set_status("")


## At start-up: a player who signed in earlier is back on their account's
## saves at once (offline too), and the server is asked for the newer copy.
func resume(server_url: String, session_token: String) -> void:
	var cfg := ConfigFile.new()
	if session_token == "" or cfg.load(STATE_PATH) != OK or not cfg.has_section_key(server_url, "account"):
		return
	begin(server_url, session_token, int(cfg.get_value(server_url, "account")))


func _remember(account_id: int) -> void:
	var cfg := ConfigFile.new()
	cfg.load(STATE_PATH)
	cfg.set_value(_server_url, "account", account_id)
	cfg.save(STATE_PATH)


func _process(delta: float) -> void:
	if _client == null:
		return
	_client.poll()
	_wait -= delta
	if _wait > 0.0 or _busy:
		return
	_wait = CHECK_SECONDS
	if not _ready_to_send:
		_pull()
	elif _hash(SavePaths.characters()) != _synced.roster or _hash(SavePaths.account()) != _synced.chest:
		_send()


func _pull() -> void:
	_busy = true
	_client.request({"op": "vault_get", "token": token}, _on_pull)


func _on_pull(a: Dictionary) -> void:
	_busy = false
	if not signed_in:
		return
	if not a.get("ok", false):
		_failed(a)
		return
	var rev := int(a.rev)
	if rev == 0 and int(_synced.rev) == 0:
		_adopt_device_saves()
	var changed: bool = _hash(SavePaths.characters()) != _synced.roster or _hash(SavePaths.account()) != _synced.chest
	_ready_to_send = true
	if rev > int(_synced.rev):
		_take(a)
		_set_status("Your characters are kept on your account.")
	elif changed:
		_send(rev)
	else:
		_set_status("Your characters are kept on your account.")


## A new account has no characters yet. The ones this device already has come
## with the player into it (the first device to sign in to an empty account
## brings its characters and chest; the files on the device stay as they are).
func _adopt_device_saves() -> void:
	for pair in [[SavePaths.DEVICE_CHARACTERS, SavePaths.characters()], [SavePaths.DEVICE_ACCOUNT, SavePaths.account()]]:
		if FileAccess.file_exists(pair[0]) and not FileAccess.file_exists(pair[1]):
			_write(pair[1], _read(pair[0]))


## Sends the files as they are, on top of revision `base` (the one the mirror
## last agreed on unless the server says otherwise).
func _send(base := -1) -> void:
	_busy = true
	var rev := int(_synced.rev) if base < 0 else base
	var roster_text := _read(SavePaths.characters())
	var chest_text := _read(SavePaths.account())
	var op := {"op": "vault_put", "token": token, "rev": rev,
			"roster": _parse(roster_text), "chest": _parse(chest_text)}
	_client.request(op, func(a: Dictionary):
		_busy = false
		if not signed_in:
			return
		if a.get("ok", false):
			_synced = {"rev": int(a.rev), "roster": roster_text.md5_text() if roster_text != "" else "",
					"chest": chest_text.md5_text() if chest_text != "" else ""}
			_save_synced()
			_set_status("Your characters are kept on your account.")
		elif a.get("error", "") == "stale":
			_take(a)
			_set_status("Another device saved first. Your characters are now the newer copy.")
		else:
			_failed(a))


func _failed(a: Dictionary) -> void:
	var error := str(a.get("error", ""))
	if error == "bad_token":
		_ready_to_send = false
		_client = null
		_set_status("Your sign-in ended. Sign in again to keep your characters on your account.")
		return
	if error == "unknown_op":
		_wait = RETRY_SECONDS * 4
		_set_status("The server is an older version and can't keep your characters yet. They are saved on this device.")
		return
	_wait = RETRY_SECONDS
	_set_status("The server can't be reached. Your characters are saved on this device and will follow.")


## The server's copy replaces the mirror's.
func _take(a: Dictionary) -> void:
	var roster_text := JSON.stringify(a.roster, "\t")
	var chest_text := JSON.stringify(a.chest, "\t")
	_write(SavePaths.characters(), roster_text)
	_write(SavePaths.account(), chest_text)
	_synced = {"rev": int(a.rev), "roster": roster_text.md5_text(), "chest": chest_text.md5_text()}
	_save_synced()


func _set_status(text: String) -> void:
	if text != status:
		status = text
		status_changed.emit()


func _hash(path: String) -> String:
	var text := _read(path)
	return text.md5_text() if text != "" else ""


static func _read(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


static func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(text)


static func _parse(text: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(text) if text != "" else {}
	return parsed if parsed is Dictionary else {}


func _load_synced() -> Dictionary:
	var saved := _parse(_read(SavePaths.folder + "/" + SYNC_FILE))
	return {"rev": int(saved.get("rev", 0)), "roster": str(saved.get("roster", "")), "chest": str(saved.get("chest", ""))}


func _save_synced() -> void:
	_write(SavePaths.folder + "/" + SYNC_FILE, JSON.stringify(_synced))
