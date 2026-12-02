class_name OwnerTransport
extends RefCounted
## What OwnerSession needs from a network: send bytes to one machine and read what arrived. The probe uses
## OwnerFakeNet; the game would use PeerMesh. `reliable` asks for delivery (a real channel resends by itself);
## OwnerSession sends everything unreliably and resends its own events, so a link may drop any of it.

## Sends `bytes` to machine `to`.
func send(_to: int, _bytes: PackedByteArray, _reliable := false) -> void:
	pass


## The datagrams that arrived since the last call: [{from, bytes}].
func poll() -> Array[Dictionary]:
	return []
