class_name PeerJsTransport
extends NetTransport
## WebRTC data channels through PeerJS, driven from the browser with
## JavaScriptBridge (web build only). PeerJS's free public cloud server does
## the signaling (the host's peer id is "kf-" + the room code); once the two
## browsers have found each other the game data goes straight between them.
## No game server, so GitHub Pages is enough.
##
## Tradeoff: with no TURN relay, two players whose NATs can't be punched
## through (some mobile carriers, strict corporate networks) can't connect.
##
## For tests and self-hosting, the page URL can point elsewhere:
##   ?kf_peerjs=<script url>&kf_peer_host=localhost&kf_peer_port=9000
##   &kf_peer_path=/&kf_peer_secure=0
## The page side lives in a small script (GLUE) that queues events; poll()
## drains them once per frame.

const PEERJS_URL := "https://cdn.jsdelivr.net/npm/peerjs@1.5.4/dist/peerjs.min.js"
const PEER_PREFIX := "kf-"
## Tries before giving up on a free room code (a code taken by someone else).
const CODE_TRIES := 5

const GLUE := """
(function () {
  if (window.kfNet && window.kfNet.version === 2) return;
  const q = new URLSearchParams(location.search);
  const net = window.kfNet = {
    version: 2, events: [], peer: null, conns: {}, open: {}, role: '',
    push(e) { net.events.push(e); },
    drain() { const s = JSON.stringify(net.events); net.events = []; return s; },
    room() { return (q.get('room') || '').toUpperCase(); },
    link(code) { return location.origin + location.pathname + '?room=' + code; },
    options() {
      const o = { debug: parseInt(q.get('kf_debug') || '0', 10) };
      if (q.get('kf_peer_host')) {
        o.host = q.get('kf_peer_host');
        o.port = parseInt(q.get('kf_peer_port') || '9000', 10);
        o.path = q.get('kf_peer_path') || '/';
        o.secure = q.get('kf_peer_secure') === '1';
      }
      return o;
    },
    load(url, then) {
      if (window.Peer) { then(); return; }
      const s = document.createElement('script');
      s.src = q.get('kf_peerjs') || url;
      s.onload = then;
      s.onerror = () => net.push({ t: 'failed', m: 'Could not load the online play library. Check your connection.' });
      document.head.appendChild(s);
    },
    wire(conn) {
      const label = conn.label;
      net.conns[label] = conn;
      conn.on('open', () => {
        net.open[label] = true;
        if (net.open.ctl && net.open.inp) net.push({ t: 'connected' });
      });
      conn.on('data', (d) => net.push({ t: 'msg', c: label, d: String(d) }));
      conn.on('close', () => net.push({ t: 'closed' }));
      conn.on('error', () => net.push({ t: 'closed' }));
    },
    host(url, code) {
      net.role = 'host';
      net.load(url, () => {
        const peer = net.peer = new Peer('kf-' + code, net.options());
        peer.on('open', () => net.push({ t: 'hosting', code }));
        peer.on('connection', (conn) => {
          if (net.conns[conn.label]) { conn.close(); return; }
          net.wire(conn);
        });
        peer.on('error', (e) => {
          if (e.type === 'unavailable-id') net.push({ t: 'taken' });
          else net.push({ t: 'failed', m: 'Could not open a room (' + e.type + ').' });
        });
        peer.on('disconnected', () => { if (!peer.destroyed) peer.reconnect(); });
      });
    },
    join(url, code) {
      net.role = 'guest';
      net.load(url, () => {
        const peer = net.peer = new Peer(net.options());
        peer.on('open', () => {
          net.wire(peer.connect('kf-' + code, { label: 'ctl', reliable: true, serialization: 'raw' }));
          net.wire(peer.connect('kf-' + code, { label: 'inp', reliable: false, serialization: 'raw' }));
        });
        peer.on('error', (e) => {
          if (e.type === 'peer-unavailable') net.push({ t: 'failed', m: 'No room with that code. Check it and try again.' });
          else net.push({ t: 'failed', m: 'Could not join (' + e.type + ').' });
        });
        peer.on('disconnected', () => { if (!peer.destroyed) peer.reconnect(); });
      });
    },
    send(label, text) {
      const c = net.conns[label];
      if (c && c.open) c.send(text);
    },
    close() {
      if (net.peer) net.peer.destroy();
      net.peer = null; net.conns = {}; net.open = {}; net.events = [];
    },
  };
})();
"""

var _tries := 0
var _code := ""


func is_supported() -> bool:
	return OS.has_feature("web")


func _eval(js: String) -> Variant:
	return JavaScriptBridge.eval(js, true)


func host() -> void:
	_eval(GLUE)
	_tries = 0
	_open_room()


func _open_room() -> void:
	_code = NetTransport.random_code()
	_tries += 1
	_eval("kfNet.host(%s, %s)" % [JSON.stringify(PEERJS_URL), JSON.stringify(_code)])


func join(code: String) -> void:
	_eval(GLUE)
	_eval("kfNet.join(%s, %s)" % [JSON.stringify(PEERJS_URL), JSON.stringify(code)])


func send(channel: String, text: String) -> void:
	_eval("kfNet.send(%s, %s)" % [JSON.stringify(channel), JSON.stringify(text)])


func poll() -> void:
	var raw: Variant = _eval("window.kfNet ? kfNet.drain() : '[]'")
	if not raw is String or raw == "[]":
		return
	var events: Variant = JSON.parse_string(raw)
	if not events is Array:
		return
	for e in events:
		match e.get("t", ""):
			"hosting":
				hosting.emit(e.code)
			"taken":
				if _tries < CODE_TRIES:
					_eval("kfNet.close()")
					_eval(GLUE)
					_open_room()
				else:
					failed.emit("Could not find a free room code. Try again.")
			"connected":
				connected.emit()
			"closed":
				closed.emit()
			"failed":
				failed.emit(e.m)
			"msg":
				message.emit(e.c, e.d)


func close() -> void:
	if OS.has_feature("web"):
		_eval("window.kfNet && kfNet.close()")


func invite_link(code: String) -> String:
	return str(_eval("kfNet.link(%s)" % JSON.stringify(code)))


## The room code in the page address (?room=CODE), or "".
static func room_in_url() -> String:
	if not OS.has_feature("web"):
		return ""
	var raw: Variant = JavaScriptBridge.eval("(new URLSearchParams(location.search).get('room') || '')", true)
	return NetTransport.clean_code(str(raw))
