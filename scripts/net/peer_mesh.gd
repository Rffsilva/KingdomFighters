class_name PeerMesh
extends RefCounted
## The direct links of one player to the others of its party or duel
## (docs/design/online.md, "Direct links"). `WorldLink` says who the others are
## (`set_peers`), carries the opening texts through the room (`signal_out`,
## `take_signal`) and sends a packet straight to a player whose link is healthy;
## everybody else still gets it through the room's host. No network or engine in
## here: the links come from `make_link` (`WebRtcPeerLink`, or a fake in tests).

## A text for player `to`, to be carried by the room.
signal signal_out(to: int, text: String)
## A packet that came straight from player `from`.
signal packet(from: int, text: String)

## Ticks a link may take to open before it is given up (the room carries the
## packets meanwhile and after), 10 seconds.
var open_timeout_ticks := 600
## Ticks without a packet after which an open link is not trusted alone: the
## room carries the packets too until it speaks again.
var quiet_ticks := 90
## Ticks between two tries with a player whose link failed.
var retry_ticks := 1800

## () -> PeerLink.
var make_link: Callable
var my_id := -1
## Whether any link ever opened: the room then knows how to pass the texts on.
var ever_open := false

## Player id -> {link, age (ticks since it began), quiet (ticks since it spoke), wait (ticks until a new try)}.
var _links := {}
## Texts from a player this one does not know as a party member yet (the room
## tells the players one after the other): player id -> texts, given to the link
## when it begins.
var _early := {}
const MAX_EARLY := 40


func _init(link_maker: Callable) -> void:
	make_link = link_maker


## The players to hold a link with from now on (this player's id left out or not).
func set_peers(me: int, ids: Array) -> void:
	my_id = me
	for id in _links.keys():
		if not ids.has(id):
			_drop(id)
	for id in _early.keys():
		if not ids.has(id):
			_early.erase(id)
	for id in ids:
		if id != me and id >= 0 and not _links.has(id):
			_begin(id)
			var waiting: Array = _early.get(id, [])
			_early.erase(id)
			for text in waiting:
				take_signal(id, text)


func peers() -> Array:
	return _links.keys()


func _begin(id: int) -> void:
	var link: PeerLink = make_link.call()
	_links[id] = {"link": link, "age": 0, "quiet": 0, "wait": 0}
	link.signal_out.connect(func(text: String): signal_out.emit(id, text))
	link.message.connect(func(text: String): _heard(id, link, text))
	# The lower id speaks first, so the two never both offer.
	link.start(my_id < id)


func _heard(id: int, link: PeerLink, text: String) -> void:
	if _links.has(id) and _links[id].link == link:
		_links[id].quiet = 0
		packet.emit(id, text)


func _drop(id: int) -> void:
	var entry: Dictionary = _links[id]
	if entry.link:
		entry.link.close()
	_links.erase(id)


## A text player `from`'s mesh gave for this one.
func take_signal(from: int, text: String) -> void:
	if not _links.has(from):
		if not _early.has(from):
			_early[from] = []
		if _early[from].size() < MAX_EARLY:
			_early[from].append(text)
		return
	var entry: Dictionary = _links[from]
	# The other end began again (its offer arrives on a link that already had one): so does this one.
	if entry.link == null or (text.begins_with("o|") and entry.get("offered", false)):
		if entry.link:
			entry.link.close()
		_links.erase(from)
		_begin(from)
		entry = _links[from]
	if text.begins_with("o|"):
		entry["offered"] = true
	entry.link.take_signal(text)


## Sends straight to `to` when its link is open; false when the room must carry it.
func send(to: int, text: String) -> bool:
	if not _links.has(to) or _links[to].link == null or not _links[to].link.is_open():
		return false
	_links[to].link.send(text)
	return true


## Whether `to` gets this player's packets straight, with no need for the room.
func healthy(to: int) -> bool:
	if not _links.has(to) or _links[to].link == null:
		return false
	return _links[to].link.is_open() and _links[to].quiet < quiet_ticks


## Called every tick.
func poll() -> void:
	for id in _links.keys():
		var entry: Dictionary = _links[id]
		if entry.link == null:
			entry.wait -= 1
			# Only the side that speaks first tries again; the other follows its offer.
			if entry.wait <= 0 and my_id < id:
				_links.erase(id)
				_begin(id)
			continue
		entry.link.poll()
		if not _links.has(id) or _links[id] != entry:
			continue
		entry.age += 1
		if entry.link.is_open():
			ever_open = true
			entry.quiet += 1
		elif entry.link.is_dead() or entry.age >= open_timeout_ticks:
			entry.link.close()
			entry.link = null
			entry.wait = retry_ticks


func close() -> void:
	_early.clear()
	for id in _links.keys():
		_drop(id)
