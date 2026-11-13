class_name RunSync
extends RefCounted
## Keeps a solo run in progress on the account (docs/design/server.md, "A run in
## progress"): the dungeon run and the Survivors run a device saves so a closed
## game does not lose them (`DungeonSave`, `SurvivorSave`) are sent to the server
## while the player is signed in, so another device can continue them. `VaultSync`
## drives it. Per kind it remembers the content it last agreed with the server on:
## - the device's copy changed since (a newer save, or gone: the run ended or the
##   character fell): the device's is sent, a deletion at once;
## - the device's copy is as agreed and the server's differs: the server's
##   replaces it (another device played on, or ended the run).
## So a run that ended on one device is never brought back from the server.

const KINDS := ["dungeon", "survivor"]
const SYNC_FILE := "runs.json"
## Seconds between two sends of a run that goes on (it is saved every 10).
const SEND_SECONDS := 30.0
## Seconds between two looks at the server's copies.
const POLL_SECONDS := 60.0

## (op: Dictionary, done: Callable): asks the server on the account's behalf.
var ask: Callable
## Kind -> the md5 of the content last agreed on ("" for none).
var _synced := {}
var _busy := false
var _since_send := SEND_SECONDS
var _since_poll := POLL_SECONDS
## Whether the server's copies were looked at since signing in.
var _pulled := false
## False once the server said it does not know runs (an older server).
var _on := true


func _init(asker: Callable) -> void:
	ask = asker
	var saved: Variant = JSON.parse_string(_read(_state_path()))
	for kind in KINDS:
		_synced[kind] = str(saved.get(kind, "")) if saved is Dictionary else ""


static func path_of(kind: String) -> String:
	return DungeonSave.file_path() if kind == "dungeon" else SurvivorSave.file_path()


func _state_path() -> String:
	return SavePaths.folder + "/" + SYNC_FILE


## Called by VaultSync every check (`delta` seconds since the last one).
func tick(delta: float) -> void:
	if _busy or not _on:
		return
	_since_send += delta
	_since_poll += delta
	if not _pulled or _since_poll >= POLL_SECONDS:
		_pull()
		return
	for kind in KINDS:
		var text := _read(path_of(kind))
		var now := _md5(text)
		if now == _synced[kind]:
			continue
		# A run that ended is told at once; one that goes on, now and then.
		if text == "" or _since_send >= SEND_SECONDS:
			_send(kind, text, now)
			return


func _pull() -> void:
	_busy = true
	_since_poll = 0.0
	ask.call({"op": "run_get"}, func(a: Dictionary):
		_busy = false
		if not a.get("ok", false):
			if a.get("error", "") == "unknown_op":
				_on = false
			return
		_pulled = true
		var runs: Variant = a.get("runs", {})
		for kind in KINDS:
			var theirs := str(runs.get(kind, "")) if runs is Dictionary else ""
			var path := path_of(kind)
			# Only a copy this device has not touched since the last agreement is replaced.
			if _md5(_read(path)) != _synced[kind] or _md5(theirs) == _synced[kind]:
				continue
			if theirs == "":
				if FileAccess.file_exists(path):
					DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
			else:
				_write(path, theirs)
			_synced[kind] = _md5(theirs)
		_save())


func _send(kind: String, text: String, now: String) -> void:
	_busy = true
	_since_send = 0.0
	ask.call({"op": "run_put", "kind": kind, "text": text}, func(a: Dictionary):
		_busy = false
		if a.get("ok", false):
			_synced[kind] = now
			_save()
		elif a.get("error", "") == "unknown_op":
			_on = false
		elif a.get("error", "") == "too_big":
			# Never sent again as it is: the run stays on this device.
			_synced[kind] = now
			_save())


func _save() -> void:
	_write(_state_path(), JSON.stringify(_synced))


static func _md5(text: String) -> String:
	return text.md5_text() if text != "" else ""


static func _read(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


static func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(text)
