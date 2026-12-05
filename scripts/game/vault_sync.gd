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
##
## The characters and chest the device holds on its own (from before the
## player signed in) are brought together with the account's once per change
## of the device's files (`VaultMerge`): a slot only one side has is kept, and
## when both sides have a different character in a slot the player is shown
## both (`VaultConflicts`), the newer one chosen, and picks.

signal status_changed
## One answer of the server's copy came back (or failed): the account's files are as new as they will be for now.
signal pulled

const CHECK_SECONDS := 2.0
const RETRY_SECONDS := 15.0
## How often the server is asked whether it changed the vault on its own
## (a dungeon run paid into it).
const POLL_SECONDS := 10.0
const SYNC_FILE := "vault.json"
const STATE_PATH := "user://vault_state.cfg"

## A line for the Online page: how the saves stand.
var status := ""
var signed_in := false
var token := ""

var _client: AccountClient
var _server_url := ""
var _synced := {"rev": 0, "roster": "", "chest": "", "settings": ""}
var _ready_to_send := false
var _busy := false
var _wait := 0.0
var _poll := 0.0
## The merge waiting for the player's choices (VaultMerge.plan), or empty.
var pending := {}
var _dialog: Node
## The solo runs in progress, kept on the account too (RunSync).
var _runs: RunSync


## The autoload, or null where there is none (tests).
## Whether the server keeps this player's saves: only a signed-in account has a vault there to pay into.
## A guest in an Online room is paid on the device (XP, gold, loot), as in a solo run.
static func server_keeps() -> bool:
	var v := service()
	return v != null and v.signed_in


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
	_runs = RunSync.new(request)
	_set_status("Loading your characters...")
	_pull()


## The player signed out: the game goes back to the device's own saves.
func end() -> void:
	_close_dialog()
	pending = {}
	signed_in = false
	token = ""
	_ready_to_send = false
	_busy = false
	_client = null
	_runs = null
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
	if _wait > 0.0 or _busy or not pending.is_empty():
		return
	_wait = CHECK_SECONDS
	_poll += CHECK_SECONDS
	if _ready_to_send and _runs:
		_runs.tick(CHECK_SECONDS)
	if not _ready_to_send:
		_pull()
	elif _changed():
		_send()
	elif _poll >= POLL_SECONDS:
		_pull()


## Asks the server now whether it holds a newer copy (the player came back
## from a dungeon run, which the server paid).
func refresh() -> void:
	if signed_in and _client != null and not _busy and pending.is_empty():
		_wait = CHECK_SECONDS
		_pull()


## Asks the server for its copy and waits for the answer (at most `timeout` seconds): the Online courtyard
## uses it after a run the server paid, so the character it shows has the XP, level and loot it earned.
func refreshed(timeout := 4.0) -> void:
	if not signed_in or _client == null:
		return
	if _busy:
		await _pulled_or_late(timeout)
	if not signed_in or _client == null or _busy or not pending.is_empty():
		return
	_wait = CHECK_SECONDS
	_pull()
	await _pulled_or_late(timeout)


func _pulled_or_late(timeout: float) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var done := [false]
	var finish := func(): done[0] = true
	pulled.connect(finish, CONNECT_ONE_SHOT)
	tree.create_timer(timeout).timeout.connect(finish, CONNECT_ONE_SHOT)
	while not done[0]:
		await tree.process_frame
	if pulled.is_connected(finish):
		pulled.disconnect(finish)


## Asks the server something on the account's behalf (the Kingdom Bank): the
## sign-in token goes along. `done` gets the answer, or {"ok": false, "error":
## "unreachable"} when there is no sign-in.
func request(op: Dictionary, done: Callable) -> void:
	if not signed_in or _client == null:
		done.call({"ok": false, "error": "unreachable"})
		return
	op["token"] = token
	_client.request(op, done)


func _pull() -> void:
	_poll = 0.0
	_busy = true
	_client.request({"op": "vault_get", "token": token}, _on_pull)


func _on_pull(a: Dictionary) -> void:
	_busy = false
	if not signed_in:
		pulled.emit()
		return
	if not a.get("ok", false):
		_failed(a)
		pulled.emit()
		return
	_apply_pull(a)
	pulled.emit()


func _apply_pull(a: Dictionary) -> void:
	var rev := int(a.rev)
	if rev > int(_synced.rev):
		_take(a)
	if not _merge_device_saves(rev):
		return
	_ready_to_send = true
	if _changed():
		_send(rev)
	else:
		_set_status("Your characters are kept on your account.")


## The characters and chest this device holds on its own come along into the
## account, once for each state of the device's files. Returns false while the
## player has to choose between two copies.
func _merge_device_saves(rev: int) -> bool:
	var device_hash := _hash(SavePaths.DEVICE_CHARACTERS) + "|" + _hash(SavePaths.DEVICE_ACCOUNT)
	if device_hash == "|" or device_hash == _merged():
		return true
	var plan := VaultMerge.plan(_parse(_read(SavePaths.DEVICE_CHARACTERS)), _parse(_read(SavePaths.characters())),
			_parse(_read(SavePaths.DEVICE_ACCOUNT)), _parse(_read(SavePaths.account())))
	if plan.conflicts.is_empty():
		_apply_merge(plan, {}, device_hash)
		return true
	pending = plan
	_set_status("Your device and your account differ. Choose which characters to keep.")
	_show_dialog()
	return false


## The player's choices (slot number or "chest" to "device" or "account"):
## the merged characters and chest replace the mirror's and are sent.
func resolve(choices: Dictionary) -> void:
	if pending.is_empty():
		return
	var device_hash := _hash(SavePaths.DEVICE_CHARACTERS) + "|" + _hash(SavePaths.DEVICE_ACCOUNT)
	_apply_merge(pending, choices, device_hash)
	pending = {}
	_close_dialog()
	_ready_to_send = true
	if _changed():
		_send()
	else:
		_set_status("Your characters are kept on your account.")


func _apply_merge(plan: Dictionary, choices: Dictionary, device_hash: String) -> void:
	var merged := VaultMerge.apply(plan, choices)
	if merged.roster_from_device:
		_write(SavePaths.characters(), JSON.stringify(merged.roster, "\t"))
	if merged.chest_from_device:
		_write(SavePaths.account(), JSON.stringify(merged.chest, "\t"))
	var cfg := ConfigFile.new()
	cfg.load(STATE_PATH)
	cfg.set_value(_server_url, "merged_%s" % SavePaths.folder, device_hash)
	cfg.save(STATE_PATH)


## The state of the device's files when they were last brought together with
## this account's.
func _merged() -> String:
	var cfg := ConfigFile.new()
	if cfg.load(STATE_PATH) != OK:
		return ""
	return str(cfg.get_value(_server_url, "merged_%s" % SavePaths.folder, ""))


func _show_dialog() -> void:
	_close_dialog()
	_dialog = VaultConflicts.new()
	add_child(_dialog)
	_dialog.show_plan(pending, resolve)


func _close_dialog() -> void:
	if _dialog:
		_dialog.queue_free()
		_dialog = null


## Sends the files as they are, on top of revision `base` (the one the mirror
## last agreed on unless the server says otherwise).
func _send(base := -1) -> void:
	_busy = true
	var rev := int(_synced.rev) if base < 0 else base
	var roster_text := _read(SavePaths.characters())
	var chest_text := _read(SavePaths.account())
	var op := {"op": "vault_put", "token": token, "rev": rev,
			"roster": _parse(roster_text), "chest": _parse(chest_text)}
	var settings := _settings()
	var settings_hash := _settings_hash()
	if not settings.is_empty():
		op["settings"] = settings
	_client.request(op, func(a: Dictionary):
		_busy = false
		if not signed_in:
			return
		if a.get("ok", false):
			_synced = {"rev": int(a.rev), "roster": roster_text.md5_text() if roster_text != "" else "",
					"chest": chest_text.md5_text() if chest_text != "" else "",
					"settings": settings_hash}
			_save_synced()
			_set_status("Your characters are kept on your account.")
		elif a.get("error", "") == "stale":
			_take(a)
			_set_status("Another device saved first. Your characters are now the newer copy.")
		else:
			_failed(a))


## Whether a file differs from what the server last agreed on.
func _changed() -> bool:
	return _hash(SavePaths.characters()) != _synced.roster or _hash(SavePaths.account()) != _synced.chest \
			or _settings_hash() != _synced.settings


## The Combat options (`combat.cfg`) and what the player was already taught
## (`ProgressSync`) travel in the vault as a small dictionary.
func _settings() -> Dictionary:
	var d := AutoSettings.export()
	var progress := ProgressSync.export()
	if not progress.is_empty():
		d["progress"] = progress
	return d


func _settings_hash() -> String:
	var d := _settings()
	return JSON.stringify(d).md5_text() if not d.is_empty() else ""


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
	# A server that never saved settings leaves this device's as they are.
	if a.get("settings") is Dictionary and not a.settings.is_empty():
		AutoSettings.import_settings(a.settings)
		if a.settings.get("progress") is Dictionary:
			ProgressSync.import_progress(a.settings.progress)
	_synced = {"rev": int(a.rev), "roster": roster_text.md5_text(), "chest": chest_text.md5_text(),
			"settings": _settings_hash()}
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
	return {"rev": int(saved.get("rev", 0)), "roster": str(saved.get("roster", "")), "chest": str(saved.get("chest", "")),
			"settings": str(saved.get("settings", ""))}


func _save_synced() -> void:
	_write(SavePaths.folder + "/" + SYNC_FILE, JSON.stringify(_synced))
