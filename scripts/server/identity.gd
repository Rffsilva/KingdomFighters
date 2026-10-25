class_name Identity
extends RefCounted
## Who a player is, as the game server learns it: the player signs in with
## Discord in the browser, which hands the page a one-time `code`; the server
## trades it for the Discord user. `exchange` calls `done` with
## {ok: true, id, name} or {ok: false}. The server's own accounts are in
## AccountBook; this only proves who is at the other end.

func exchange(_code: String, _redirect: String, done: Callable) -> void:
	done.call({"ok": false})


## What the page needs to start the sign-in (the Discord application's id).
func client_id() -> String:
	return ""
