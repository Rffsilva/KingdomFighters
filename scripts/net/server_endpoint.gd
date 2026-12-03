class_name ServerEndpoint
extends RefCounted
## Where the game server is. Online mode always uses it (the serverless PeerJS
## rooms were deleted 2026-12-03). The address comes from the page
## (?kf_server=wss://host) or, in a desktop build, from `--server=ws://host:port`
## on the command line; `DEFAULT_URL` is the hosted server (Amsterdam, Fly.io)
## when neither says otherwise. `?kf_server=none` (the old serverless switch) is
## ignored, as if the page had no ?kf_server=.

const DEFAULT_URL := "wss://kingdom-fighters-server.fly.dev"
const OFF := "none"

## Set by tests to get an empty address (no accounts) whatever the default is.
static var forced_off := false


static func url() -> String:
	if forced_off:
		return ""
	if OS.has_feature("web"):
		var raw: Variant = JavaScriptBridge.eval("(new URLSearchParams(location.search).get('kf_server') || '')", true)
		if str(raw) != "" and str(raw) != OFF:
			return str(raw)
	for arg in OS.get_cmdline_args():
		if arg.begins_with("--server="):
			return arg.substr(9)
	return DEFAULT_URL


## The transport Online mode uses: the game server's.
static func make_transport(address := "") -> HubTransport:
	if address == "":
		address = url()
	if address == "":
		address = DEFAULT_URL
	return WsHubTransport.new(address)
