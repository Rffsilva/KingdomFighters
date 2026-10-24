class_name HubTransport
extends RefCounted
## A link between one host and any number of guests (Online mode): the host
## opens a room and guests join it by its code, each with its own link to the
## host. Like NetTransport there are two channels: "ctl" is reliable and
## ordered (who is in the room, characters), "inp" is unordered (the walking
## inputs, repeated until they are surely there). Guests only talk to the
## host, who passes on what the others need, so no guest has to reach another.
## The world code never touches a transport directly, only these signals and
## `send`, so it can be tested with a fake one.

## The room is open: share `code`.
signal hosting(code: String)
## Guest: the link to the host is open on both channels.
signal connected
## Guest: the link to the host dropped.
signal closed
## Something failed to start or join: a message for the player.
signal failed(message: String)
## Host: a guest's link is open on both channels / went away. `peer` names the guest.
signal peer_joined(peer: String)
signal peer_left(peer: String)
## A text from `peer` (the host sees which guest; a guest gets "" for the host).
signal message(peer: String, channel: String, text: String)


func is_supported() -> bool:
	return false


func host() -> void:
	pass


func join(_code: String) -> void:
	pass


## Host: to guest `peer`. Guest: to the host (`peer` is ignored).
func send(_peer: String, _channel: String, _text: String) -> void:
	pass


## Host: drops a guest.
func kick(_peer: String) -> void:
	pass


## Called every frame to pass on what arrived.
func poll() -> void:
	pass


func close() -> void:
	pass


## The link a guest opens to join `code`, or "" when unknown.
func invite_link(_code: String) -> String:
	return ""
