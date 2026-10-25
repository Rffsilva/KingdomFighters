class_name DevIdentity
extends Identity
## A sign-in for tests and local play with no Discord: the code is
## "dev:<id>:<name>" and that is who you are. Only used when the server is
## started with `dev_login=1`; the hosted server never is.

func exchange(code: String, _redirect: String, done: Callable) -> void:
	var parts := code.split(":", true, 2)
	if parts.size() == 3 and parts[0] == "dev" and parts[1] != "":
		done.call({"ok": true, "id": "dev-" + parts[1], "name": parts[2]})
	else:
		done.call({"ok": false})


func client_id() -> String:
	return "dev"
