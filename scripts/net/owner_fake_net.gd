class_name OwnerFakeNet
extends RefCounted
## A bad network for tests and the netcode probe: every ordered pair of machines has its own direction with a delay,
## jitter and loss in ticks and percent, from a seeded generator (the same run always loses the same packets).
## `endpoint(i)` is machine i's OwnerTransport. Counts every byte sent.

class Direction:
	var delay := 2
	var jitter := 0
	var loss_percent := 0
	## When true nothing at all arrives (a cut cable).
	var cut := false
	var rng := RandomNumberGenerator.new()
	## [due tick, from, bytes]
	var queue: Array = []


class Endpoint extends OwnerTransport:
	var net: OwnerFakeNet
	var me := 0

	func send(to: int, bytes: PackedByteArray, reliable := false) -> void:
		net._push(me, to, bytes, reliable)

	func poll() -> Array[Dictionary]:
		return net._take(me)


var machines: int
var now := 0
var directions := {}
var endpoints: Array[Endpoint] = []
## Machine -> bytes it sent, and datagrams it sent.
var bytes_sent: Array[int] = []
var datagrams_sent: Array[int] = []
var dropped := 0
var _inbox: Array = []


func _init(count: int, seed := 1, delay := 2, jitter := 0, loss_percent := 0) -> void:
	machines = count
	for i in count:
		var e := Endpoint.new()
		e.net = self
		e.me = i
		endpoints.append(e)
		bytes_sent.append(0)
		datagrams_sent.append(0)
		_inbox.append([])
	var n := 0
	for a in count:
		for b in count:
			if a != b:
				var d := Direction.new()
				d.delay = delay
				d.jitter = jitter
				d.loss_percent = loss_percent
				d.rng.seed = seed * 7919 + n
				n += 1
				directions[Vector2i(a, b)] = d


func endpoint(i: int) -> OwnerTransport:
	return endpoints[i]


## Machine `m`'s links, both ways, get these numbers (one bad player among good ones).
func set_machine(m: int, delay: int, jitter: int, loss_percent: int) -> void:
	for key in directions:
		if key.x == m or key.y == m:
			var d: Direction = directions[key]
			d.delay = delay
			d.jitter = jitter
			d.loss_percent = loss_percent


func direction(a: int, b: int) -> Direction:
	return directions[Vector2i(a, b)]


func _push(from: int, to: int, bytes: PackedByteArray, reliable: bool) -> void:
	bytes_sent[from] += bytes.size()
	datagrams_sent[from] += 1
	var d: Direction = directions[Vector2i(from, to)]
	if d.cut:
		dropped += 1
		return
	var extra := 0
	if d.rng.randi_range(0, 99) < d.loss_percent:
		if not reliable:
			dropped += 1
			return
		# A reliable channel resends after about a round trip.
		extra = 3 * d.delay
	var due := now + d.delay + extra + (d.rng.randi_range(0, d.jitter) if d.jitter > 0 else 0)
	_inbox[to].append([due, from, bytes])


func _take(me: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rest: Array = []
	for entry in _inbox[me]:
		if entry[0] <= now:
			out.append({"from": entry[1], "bytes": entry[2]})
		else:
			rest.append(entry)
	_inbox[me] = rest
	return out
