class_name NetTransport
extends RefCounted
## A link to the other player: a room the host opens and the guest joins by
## its code. Two channels: "ctl" is reliable and ordered (the lobby: picks, the
## start, rematch), "inp" is unordered (one packet per tick, which repeats the
## inputs the other side hasn't acknowledged, so a late or lost one is fine).
## The match code never touches a transport directly, only these signals and
## `send`, so it can be tested with a fake one.

## The room is open: share `code`.
signal hosting(code: String)
## The other player is in, on both channels.
signal connected
## The link dropped, or the other player left.
signal closed
## Something failed to start or join: a message for the player.
signal failed(message: String)
signal message(channel: String, text: String)

const CODE_LETTERS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const CODE_LENGTH := 5


func is_supported() -> bool:
	return false


func host() -> void:
	pass


func join(_code: String) -> void:
	pass


func send(_channel: String, _text: String) -> void:
	pass


## Called every frame to pass on what arrived.
func poll() -> void:
	pass


func close() -> void:
	pass


## The link a guest opens to join `code`, or "" when unknown.
func invite_link(_code: String) -> String:
	return ""


static func random_code() -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var code := ""
	for i in CODE_LENGTH:
		code += CODE_LETTERS[rng.randi_range(0, CODE_LETTERS.length() - 1)]
	return code


## Letters typed by a player, tidied up: upper case, only valid letters.
static func clean_code(text: String) -> String:
	var out := ""
	for c in text.to_upper():
		if CODE_LETTERS.contains(c):
			out += c
	return out.substr(0, CODE_LENGTH)
