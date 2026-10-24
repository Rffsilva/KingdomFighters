class_name PeerJsHubTransport
extends HubTransport
## Online mode's rooms over PeerJS, like PeerJsTransport but with any number of
## guests: the host's peer id is "kfw-" + the room code (so a world room never
## answers an Online Versus code), every guest opens the two channels to it,
## and the page side (GLUE) keeps one link per guest. Web build only; the
## page URL options of PeerJsTransport (?kf_peerjs, ?kf_peer_host, ...) work
## here too. The page's invite link is ?world=CODE.

const PEERJS_URL := "https://cdn.jsdelivr.net/npm/peerjs@1.5.4/dist/peerjs.min.js"
## Tries before giving up on a free room code (a code taken by someone else).
const CODE_TRIES := 5

const GLUE := """
(function () {
  if (window.kfHub && window.kfHub.version === 1) return;
  const q = new URLSearchParams(location.search);
  const hub = window.kfHub = {
    version: 1, events: [], peer: null, role: '', links: {}, up: {}, upOpen: {},
    push(e) { hub.events.push(e); },
    drain() { const s = JSON.stringify(hub.events); hub.events = []; return s; },
    world() { return (q.get('world') || '').toUpperCase(); },
    link(code) { return location.origin + location.pathname + '?world=' + code; },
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
      s.onerror = () => hub.push({ t: 'failed', m: 'Could not load the online play library. Check your connection.' });
      document.head.appendChild(s);
    },
    wire(conn) {
      const id = conn.peer;
      const l = hub.links[id] || (hub.links[id] = { conns: {}, open: {}, joined: false, gone: false });
      if (l.conns[conn.label]) { conn.close(); return; }
      l.conns[conn.label] = conn;
      conn.on('open', () => {
        l.open[conn.label] = true;
        if (l.open.ctl && l.open.inp && !l.joined) { l.joined = true; hub.push({ t: 'joined', p: id }); }
      });
      conn.on('data', (d) => { if (l.joined) hub.push({ t: 'msg', p: id, c: conn.label, d: String(d) }); });
      const gone = () => hub.drop(id);
      conn.on('close', gone);
      conn.on('error', gone);
    },
    drop(id) {
      const l = hub.links[id];
      if (!l || l.gone) return;
      l.gone = true;
      for (const label in l.conns) { try { l.conns[label].close(); } catch (e) {} }
      if (l.joined) hub.push({ t: 'left', p: id });
    },
    host(url, code) {
      hub.role = 'host';
      hub.load(url, () => {
        const peer = hub.peer = new Peer('kfw-' + code, hub.options());
        peer.on('open', () => hub.push({ t: 'hosting', code }));
        peer.on('connection', (conn) => {
          if (conn.label !== 'ctl' && conn.label !== 'inp') { conn.close(); return; }
          hub.wire(conn);
        });
        peer.on('error', (e) => {
          if (e.type === 'unavailable-id') hub.push({ t: 'taken' });
          else hub.push({ t: 'failed', m: 'Could not open a server (' + e.type + ').' });
        });
        peer.on('disconnected', () => { if (!peer.destroyed) peer.reconnect(); });
      });
    },
    join(url, code) {
      hub.role = 'guest';
      hub.load(url, () => {
        const peer = hub.peer = new Peer(hub.options());
        peer.on('open', () => {
          for (const spec of [['ctl', true], ['inp', false]]) {
            const conn = peer.connect('kfw-' + code, { label: spec[0], reliable: spec[1], serialization: 'raw' });
            hub.up[spec[0]] = conn;
            conn.on('open', () => {
              hub.upOpen[spec[0]] = true;
              if (hub.upOpen.ctl && hub.upOpen.inp) hub.push({ t: 'connected' });
            });
            conn.on('data', (d) => hub.push({ t: 'msg', p: '', c: spec[0], d: String(d) }));
            conn.on('close', () => hub.push({ t: 'closed' }));
            conn.on('error', () => hub.push({ t: 'closed' }));
          }
        });
        peer.on('error', (e) => {
          if (e.type === 'peer-unavailable') hub.push({ t: 'failed', m: 'No server with that code. Check it and try again.' });
          else hub.push({ t: 'failed', m: 'Could not join (' + e.type + ').' });
        });
        peer.on('disconnected', () => { if (!peer.destroyed) peer.reconnect(); });
      });
    },
    send(id, label, text) {
      const c = hub.role === 'host' ? (hub.links[id] && hub.links[id].conns[label]) : hub.up[label];
      if (c && c.open) c.send(text);
    },
    close() {
      if (hub.peer) hub.peer.destroy();
      hub.peer = null; hub.links = {}; hub.up = {}; hub.upOpen = {}; hub.events = [];
    },
  };
  // Closing the tab says goodbye, so the room doesn't wait for a timeout.
  window.addEventListener('pagehide', () => hub.close());
})();
"""

var _tries := 0


func is_supported() -> bool:
	return OS.has_feature("web")


func _eval(js: String) -> Variant:
	return JavaScriptBridge.eval(js, true)


func host() -> void:
	_eval(GLUE)
	_tries = 0
	_open_room()


func _open_room() -> void:
	_tries += 1
	_eval("kfHub.host(%s, %s)" % [JSON.stringify(PEERJS_URL), JSON.stringify(NetTransport.random_code())])


func join(code: String) -> void:
	_eval(GLUE)
	_eval("kfHub.join(%s, %s)" % [JSON.stringify(PEERJS_URL), JSON.stringify(code)])


func send(peer: String, channel: String, text: String) -> void:
	_eval("kfHub.send(%s, %s, %s)" % [JSON.stringify(peer), JSON.stringify(channel), JSON.stringify(text)])


func kick(peer: String) -> void:
	_eval("kfHub.drop(%s)" % JSON.stringify(peer))


func poll() -> void:
	var raw: Variant = _eval("window.kfHub ? kfHub.drain() : '[]'")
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
					_eval("kfHub.close()")
					_eval(GLUE)
					_open_room()
				else:
					failed.emit("Could not find a free server code. Try again.")
			"connected":
				connected.emit()
			"closed":
				closed.emit()
			"failed":
				failed.emit(e.m)
			"joined":
				peer_joined.emit(e.p)
			"left":
				peer_left.emit(e.p)
			"msg":
				message.emit(e.p, e.c, e.d)


func close() -> void:
	if OS.has_feature("web"):
		_eval("window.kfHub && kfHub.close()")


func invite_link(code: String) -> String:
	return str(_eval("kfHub.link(%s)" % JSON.stringify(code)))


## The room code in the page address (?world=CODE), or "".
static func world_in_url() -> String:
	if not OS.has_feature("web"):
		return ""
	var raw: Variant = JavaScriptBridge.eval("(new URLSearchParams(location.search).get('world') || '')", true)
	return NetTransport.clean_code(str(raw))
