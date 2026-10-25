class_name BrevoMailer
extends Mailer
## Mail through Brevo's transactional email API (free: 300 a day, one verified
## sender address, no domain needed). Settings are environment variables of
## the server: BREVO_API_KEY, MAIL_FROM (the verified sender address) and
## optionally MAIL_FROM_NAME. See docs/design/server.md.

const URL := "https://api.brevo.com/v3/smtp/email"

var api_key: String
var from_email: String
var from_name: String
var _host: Node


## `host` is a node in the tree that owns the HTTP requests.
func _init(host: Node, key: String, sender: String, sender_name := "Kingdom Fighters") -> void:
	_host = host
	api_key = key
	from_email = sender
	from_name = sender_name


func enabled() -> bool:
	return api_key != "" and from_email != ""


## The JSON Brevo's API takes.
func payload(to: String, subject: String, body: String) -> String:
	return JSON.stringify({"sender": {"name": from_name, "email": from_email}, "to": [{"email": to}],
			"subject": subject, "textContent": body})


func send(to: String, subject: String, body: String, done: Callable) -> void:
	if not enabled():
		done.call(false)
		return
	var http := HTTPRequest.new()
	http.timeout = 15.0
	_host.add_child(http)
	http.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray):
		http.queue_free()
		var ok := result == HTTPRequest.RESULT_SUCCESS and code >= 200 and code < 300
		if not ok:
			printerr("mail to a player failed: result %d, http %d" % [result, code])
		done.call(ok))
	var err := http.request(URL, PackedStringArray(["accept: application/json", "content-type: application/json",
			"api-key: " + api_key]), HTTPClient.METHOD_POST, payload(to, subject, body))
	if err != OK:
		http.queue_free()
		done.call(false)
