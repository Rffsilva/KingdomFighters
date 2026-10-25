class_name ServerEndpoint
extends RefCounted
## Where the game server is. Online mode uses it when the address is known and
## falls back to the browsers hosting each other (PeerJS) when it isn't. The
## address comes from the page (?kf_server=wss://host) or, in a desktop build,
## from `--server=ws://host:port` on the command line; `DEFAULT_URL` is the
## hosted server once there is one.

const DEFAULT_URL := ""


static func url() -> String:
	if OS.has_feature("web"):
		var raw: Variant = JavaScriptBridge.eval("(new URLSearchParams(location.search).get('kf_server') || '')", true)
		if str(raw) != "":
			return str(raw)
	for arg in OS.get_cmdline_args():
		if arg.begins_with("--server="):
			return arg.substr(9)
	return DEFAULT_URL


## The transport Online mode uses: the game server's when it has an address.
static func make_transport(address := "") -> HubTransport:
	if address == "":
		address = url()
	if address != "":
		return WsHubTransport.new(address)
	return PeerJsHubTransport.new()
