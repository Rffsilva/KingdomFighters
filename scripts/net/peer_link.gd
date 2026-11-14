class_name PeerLink
extends RefCounted
## One direct link between two players of a party (docs/design/online.md, "Direct
## links"): an unordered channel that may lose a packet, opened by trading a few
## short texts (`signal_out` / `take_signal`) through the room's host, who only
## passes them on. `PeerMesh` owns the links and never touches a network itself,
## so it is tested with a fake link; the real one is `WebRtcPeerLink`.

## A text for the other end, to be carried by the room.
signal signal_out(text: String)
## A packet from the other end.
signal message(text: String)


## Begins: the side that `offers` speaks first.
func start(_offers: bool) -> void:
	pass


## A text the other end's `signal_out` gave.
func take_signal(_text: String) -> void:
	pass


## Whether packets can be sent now.
func is_open() -> bool:
	return false


## Whether the link can never open any more (refused, or dropped).
func is_dead() -> bool:
	return false


func send(_text: String) -> void:
	pass


## Called every frame to pass on what arrived.
func poll() -> void:
	pass


func close() -> void:
	pass
