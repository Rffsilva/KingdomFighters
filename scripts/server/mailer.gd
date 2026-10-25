class_name Mailer
extends RefCounted
## Sends an email for the game server (password reset codes). The base class
## is "no mail set up": `enabled()` is false and `send` does nothing.
## `BrevoMailer` is the real one.


func enabled() -> bool:
	return false


## Sends `body` as plain text to `to`; `done` gets true or false.
func send(_to: String, _subject: String, _body: String, done: Callable) -> void:
	done.call(false)
