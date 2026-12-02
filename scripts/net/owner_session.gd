class_name OwnerSession
extends RefCounted
## Party netcode probe (Combat for online play, step 6; docs/design/online-combat.md "Party netcode: the owner
## decides"): ONE machine's side of a party that never rewinds and never waits. Replaces nothing: no menu or mode
## uses it, tools/owner_net_probe.gd and tests/test_owner_session.gd drive it.
##
## Every machine steps its own DungeonGame every tick with its own input only (no saved states, no replays).
## - Your fighter is simulated here and nobody moves it. Other players' fighters are replicas (`FighterStats.replica`:
##   they neither strike nor are struck on this machine) that follow the snapshot their owner sends every
##   `send_every` ticks, shown `render_delay` ticks in the past, interpolated. An action's start travels as an
##   event so a swing, a cast bar and a painted zone start when the owner's did.
## - Machine 0 (the host) runs the monsters' AI and the dungeon's runner and is authoritative for their Health, poise,
##   stun and actions. The others do not think for monsters (`CombatSim.scripted_monsters`): they follow the host's
##   snapshots and play each action the host starts (a START event), so a monster's hit on YOUR fighter is decided
##   on YOUR machine (were you in the painted zone on your screen); its hit on a replica is ignored here.
## - Your hit on a monster lands on your screen at once; the Health it took goes to the host as a HIT event
##   (damage, poise damage; the host adds the threat), and the host's snapshots carry the result back. A guest keeps
##   the lower of its own and the host's Health, so a bar never climbs.
## - Snapshots go out unreliably. Events carry a number, are acknowledged (the contiguous prefix rides on every
##   datagram) and are sent again until they are.
## Not covered (step 7): late joining, the host leaving, rooms and gates on guests, loot, ambushes and bosses (they
## add or script fighters), heals and buffs on an ally, Survivors, sieges. Fighters must be the same list everywhere.
## The sim stays free of networking: the only hook is `CombatSim.scripted_monsters`.

const KIND_HIT := 1
const KIND_START := 2
const SNAP := 1
const EVENTS := 2
## Every this many snapshots the host also lists the monsters that still sleep.
const SWEEP_EVERY := 10
const HISTORY := 24
const OFFSET_WINDOW := 20

## Snapshots go out every this many ticks (3 = twenty a second).
var send_every := 3
## Remote fighters are shown this many ticks behind the newest news of them.
var render_delay := 6
## The first guess for how long an event waits for its ack before it is sent again (it learns the round trip).
var resend_ticks := 24

var game: DungeonGame
var seat: int
var seats: int
var link: OwnerTransport
## The fighter this machine owns.
var own: int

## Everything below is the probe's evidence.
var bytes_sent := 0
var datagrams_sent := 0
var events_sent := 0
var events_resent := 0
var hits_reported := 0
var hits_applied := 0
## How many ticks after the host's tick an action start of a monster reached this machine.
var start_lateness: Array[int] = []
var unknown_fighters := 0
var ticks_played := 0

var _out: Array = []
var _next_seq: Array[int] = []
var _contig: Array[int] = []
var _beyond: Array = []
var _defined: Array = []
var _rto := 24.0
var _srtt := -1.0
## fighter index -> samples [tick, x, y, facing, status, health, poise, stun, dormant], oldest first.
var _buf := {}
## sender -> the recent (their tick - my tick on arrival); the largest is the quickest news.
var _offsets: Array = []
var _actions := {}
var _paths := {}
var _serial_seen := {}
var _snap_count := 0
var _before := {}


## A game for machine `my_seat`: each fighter of `presets` is a copy, and everyone else's is a replica. Machine 0
## runs the monsters; the others play them from news.
static func make_game(run: DungeonRun, presets: Array[FighterStats], my_seat: int) -> DungeonGame:
	var copies: Array[FighterStats] = []
	for i in presets.size():
		var c := presets[i].duplicate()
		c.replica = i != my_seat
		copies.append(c)
	var g := DungeonGame.new(run, copies)
	g.sim.scripted_monsters = my_seat != 0
	return g


func _init(dungeon_game: DungeonGame, my_seat: int, party_size: int, transport: OwnerTransport) -> void:
	game = dungeon_game
	seat = my_seat
	seats = party_size
	link = transport
	own = game.runner.players[seat]
	_rto = float(resend_ticks)
	for p in seats:
		_out.append([])
		_next_seq.append(1)
		_contig.append(0)
		_beyond.append({})
		_defined.append({})
		_offsets.append([])
	for i in game.sim.fighters.size():
		_serial_seen[i] = game.sim.fighters[i].action_serial


func is_host() -> bool:
	return seat == 0


## One tick with this player's input: read the news, show the others, play the tick, tell the others.
func update(input: SimInput) -> void:
	var sim := game.sim
	_receive()
	_show_remote()
	var inputs: Array[SimInput] = []
	for i in sim.fighters.size():
		inputs.append(input if i == own else null)
	_before.clear()
	if not is_host():
		for i in range(seats, sim.fighters.size()):
			var m := sim.fighters[i]
			if m.status != FighterState.Status.KO:
				_before[i] = Vector2i(m.health_milli, m.poise_milli)
	if is_host():
		game.runner.step()
	sim.step(inputs)
	ticks_played += 1
	if not is_host():
		_report_hits()
	_pin_remote()
	_note_starts()
	_flush()


# --- Sending ---

func _note_starts() -> void:
	var sim := game.sim
	var watch: Array[int] = [own]
	if is_host():
		for i in range(seats, sim.fighters.size()):
			watch.append(i)
	for i in watch:
		var f := sim.fighters[i]
		if f.action_serial == _serial_seen[i]:
			continue
		_serial_seen[i] = f.action_serial
		if f.status != FighterState.Status.ACTION or f.action == null:
			continue
		var h := _hash_of(f.action)
		for p in seats:
			if p != seat:
				_queue({"kind": KIND_START, "idx": i, "hash": h, "facing": f.facing, "ax": f.aim_dir.x,
					"ay": f.aim_dir.y, "tick": sim.tick - 1}, p)


func _report_hits() -> void:
	var sim := game.sim
	for i in _before:
		var m := sim.fighters[i]
		var b: Vector2i = _before[i]
		var dmg := b.x - m.health_milli
		if dmg > 0:
			hits_reported += 1
			_queue({"kind": KIND_HIT, "idx": i, "dmg": dmg, "poise": maxi(0, m.poise_milli - b.y)}, 0)


func _queue(e: Dictionary, to: int) -> void:
	e["seq"] = _next_seq[to]
	_next_seq[to] += 1
	e["sent"] = -1
	e["first"] = -1
	e["carried"] = false
	e["resends"] = 0
	_out[to].append(e)


func _hash_of(a: ActionData) -> int:
	var h := a.resource_path.hash()
	_actions[h] = a
	_paths[h] = a.resource_path
	return h


## One datagram a tick at most to each machine: the snapshot when it is due, plus the events that are new or waited
## too long for an ack.
func _flush() -> void:
	var now := game.sim.tick
	var with_snap := now % send_every == 0
	if with_snap:
		_snap_count += 1
	for p in seats:
		if p == seat:
			continue
		var due: Array = []
		for e in _out[p]:
			if e.sent < 0:
				due.append(e)
			elif now - e.sent >= int(_rto):
				e.resends += 1
				events_resent += 1
				due.append(e)
		if with_snap or not due.is_empty():
			_send(p, with_snap, due)


func _send(to: int, with_snap: bool, due: Array) -> void:
	var sim := game.sim
	var b := StreamPeerBuffer.new()
	b.put_u8(seat)
	b.put_u32(sim.tick)
	b.put_u32(_contig[to])
	b.put_u8((SNAP if with_snap else 0) | (EVENTS if not due.is_empty() else 0))
	if with_snap:
		_put_snapshot(b)
	if not due.is_empty():
		b.put_u8(due.size())
		for e in due:
			_put_event(b, e, to)
			if e.first < 0:
				e.first = sim.tick
			e.sent = sim.tick
			events_sent += 1
	var bytes := b.data_array
	bytes_sent += bytes.size()
	datagrams_sent += 1
	link.send(to, bytes, false)


func _put_fighter(b: StreamPeerBuffer, f: FighterState) -> void:
	b.put_32(f.pos.x)
	b.put_32(f.pos.y)
	b.put_8(f.facing)
	b.put_u8(f.status)
	b.put_32(f.health_milli)
	b.put_u16(clampi(f.stun_ticks, 0, 65535))


func _put_snapshot(b: StreamPeerBuffer) -> void:
	_put_fighter(b, game.sim.fighters[own])
	if not is_host():
		return
	var sweep := _snap_count % SWEEP_EVERY == 0
	var list: Array[int] = []
	for i in range(seats, game.sim.fighters.size()):
		if sweep or not game.sim.fighters[i].dormant:
			list.append(i)
	b.put_u16(list.size())
	for i in list:
		var f := game.sim.fighters[i]
		b.put_u16(i)
		_put_fighter(b, f)
		b.put_32(f.poise_milli)
		b.put_u8(1 if f.dormant else 0)


func _put_event(b: StreamPeerBuffer, e: Dictionary, to: int) -> void:
	b.put_u32(e.seq)
	b.put_u8(e.kind)
	b.put_u16(e.idx)
	if e.kind == KIND_HIT:
		b.put_32(e.dmg)
		b.put_32(e.poise)
		return
	b.put_u32(e.hash)
	b.put_8(e.facing)
	b.put_16(e.ax)
	b.put_16(e.ay)
	b.put_u32(e.tick)
	var with_path: bool = not _defined[to].has(e.hash)
	b.put_u8(1 if with_path else 0)
	if with_path:
		b.put_utf8_string(_paths[e.hash])
		e.carried = true


# --- Receiving ---

func _receive() -> void:
	for m in link.poll():
		_read(m.bytes)


func _read(bytes: PackedByteArray) -> void:
	var b := StreamPeerBuffer.new()
	b.data_array = bytes
	var from := b.get_u8()
	if from == seat or from >= seats:
		# Nobody else speaks for this machine's fighter.
		return
	var their_tick := b.get_u32()
	var ack := b.get_u32()
	var flags := b.get_u8()
	_acked(from, ack)
	if flags & SNAP:
		_read_snapshot(b, from, their_tick)
	if flags & EVENTS:
		var n := b.get_u8()
		for k in n:
			_read_event(b, from)


func _acked(from: int, ack: int) -> void:
	var now := game.sim.tick
	var rest: Array = []
	for e in _out[from]:
		if e.seq <= ack:
			if e.carried:
				_defined[from][e.hash] = true
			if e.resends == 0 and e.first >= 0:
				var sample := float(now - e.first)
				_srtt = sample if _srtt < 0.0 else (_srtt * 7.0 + sample) / 8.0
				_rto = clampf(_srtt * 1.5 + 4.0, 6.0, 90.0)
		else:
			rest.append(e)
	_out[from] = rest


func _read_fighter(b: StreamPeerBuffer, tick: int) -> Array:
	var x := b.get_32()
	var y := b.get_32()
	var facing := b.get_8()
	var status := b.get_u8()
	var hp := b.get_32()
	var stun := b.get_u16()
	return [tick, x, y, facing, status, hp, 0, stun, 0]


func _keep(idx: int, sample: Array) -> void:
	if not _buf.has(idx):
		_buf[idx] = []
	var list: Array = _buf[idx]
	if list.is_empty() or list[-1][0] < sample[0]:
		list.append(sample)
		if list.size() > HISTORY:
			list.pop_front()
		return
	# Arrived out of order: slot it in, or drop a repeat.
	for k in list.size():
		if list[k][0] == sample[0]:
			return
		if list[k][0] > sample[0]:
			list.insert(k, sample)
			return


func _read_snapshot(b: StreamPeerBuffer, from: int, their_tick: int) -> void:
	var offs: Array = _offsets[from]
	offs.append(their_tick - game.sim.tick)
	if offs.size() > OFFSET_WINDOW:
		offs.pop_front()
	_keep(game.runner.players[from], _read_fighter(b, their_tick))
	if from != 0:
		return
	var n := b.get_u16()
	for k in n:
		var i := b.get_u16()
		var m := _read_fighter(b, their_tick)
		m[6] = b.get_32()
		m[8] = b.get_u8()
		if i >= game.sim.fighters.size():
			unknown_fighters += 1
			continue
		_keep(i, m)


func _read_event(b: StreamPeerBuffer, from: int) -> void:
	var seq := b.get_u32()
	var kind := b.get_u8()
	var idx := b.get_u16()
	var e := {"seq": seq, "kind": kind, "idx": idx}
	if kind == KIND_HIT:
		e["dmg"] = b.get_32()
		e["poise"] = b.get_32()
	else:
		e["hash"] = b.get_u32()
		e["facing"] = b.get_8()
		e["ax"] = b.get_16()
		e["ay"] = b.get_16()
		e["tick"] = b.get_u32()
		if b.get_u8() == 1:
			var path := b.get_utf8_string()
			_paths[e.hash] = path
			if not _actions.has(e.hash):
				_actions[e.hash] = load(path)
	if seq <= _contig[from] or _beyond[from].has(seq):
		return
	_beyond[from][seq] = true
	while _beyond[from].has(_contig[from] + 1):
		_beyond[from].erase(_contig[from] + 1)
		_contig[from] += 1
	_apply_event(e, from)


func _apply_event(e: Dictionary, from: int) -> void:
	var sim := game.sim
	if e.idx >= sim.fighters.size():
		unknown_fighters += 1
		return
	var f := sim.fighters[e.idx]
	if e.kind == KIND_HIT:
		if not is_host() or f.status == FighterState.Status.KO:
			return
		hits_applied += 1
		f.health_milli = maxi(0, f.health_milli - e.dmg)
		if f.stun_immunity_ticks <= 0 and not BossRules.is_boss(f):
			f.poise_milli += e.poise
			if f.poise_milli >= sim.poise_max_of(f) * 1000:
				sim._stun(f, e.idx)
		sim.add_threat(f, game.runner.players[from], sim.threat_of_hit(e.dmg, e.poise))
		sim._check_ko(f, e.idx)
		return
	if e.idx == own or f.status == FighterState.Status.KO or not _actions.has(e.hash):
		return
	if e.idx >= seats:
		start_lateness.append(sim.tick - 1 - e.tick)
	f.facing = e.facing
	sim._enter_action(f, _actions[e.hash])
	f.aim_dir = Vector2i(e.ax, e.ay)
	f.aim_serial = f.action_serial
	_serial_seen[e.idx] = f.action_serial


# --- Showing the others ---

## Where in the sender's time this machine shows its fighters: the quickest news plus the time since, less the delay.
func _target_of(sender: int) -> int:
	var offs: Array = _offsets[sender]
	if offs.is_empty():
		return -1
	var best: int = offs[0]
	for v in offs:
		best = maxi(best, v)
	return game.sim.tick + best - render_delay


func _show_remote() -> void:
	for idx in _buf:
		var s := _sample_at(_buf[idx], _target_of(0 if idx >= seats else idx))
		if s.is_empty():
			continue
		var f := game.sim.fighters[idx]
		_adopt(f, idx, s)
		f.pos = Vector2i(s[1], s[2])
		f.facing = s[3]


func _pin_remote() -> void:
	for idx in _buf:
		var s := _sample_at(_buf[idx], _target_of(0 if idx >= seats else idx))
		if not s.is_empty():
			game.sim.fighters[idx].pos = Vector2i(s[1], s[2])


## The state of a fighter at their tick `t`: positions interpolated, the rest from the sample before.
func _sample_at(list: Array, t: int) -> Array:
	if list.is_empty() or t < 0:
		return []
	var before: Array = list[0]
	var after: Array = []
	for s in list:
		if s[0] <= t:
			before = s
		else:
			after = s
			break
	var out := before.duplicate()
	if not after.is_empty() and after[0] > before[0] and t > before[0]:
		var span: int = after[0] - before[0]
		var at: int = t - before[0]
		out[1] = before[1] + (after[1] - before[1]) * at / span
		out[2] = before[2] + (after[2] - before[2]) * at / span
	return out


func _adopt(f: FighterState, idx: int, s: Array) -> void:
	if idx >= seats:
		f.dormant = s[8] == 1
		# A bar never climbs: the lower of what this screen saw and what the host says.
		if s[5] < f.health_milli:
			f.health_milli = s[5]
		f.poise_milli = s[6]
	else:
		f.health_milli = s[5]
	if f.health_milli <= 0 and f.status != FighterState.Status.KO:
		f.health_milli = 0
		game.sim._check_ko(f, idx)
		return
	if f.status == FighterState.Status.KO:
		return
	var st: int = s[4]
	if st == FighterState.Status.HITSTUN or st == FighterState.Status.BLOCKSTUN:
		if f.status != st:
			f.clear_action()
			f.status = st
			f.stun_ticks = s[7]
	elif st == FighterState.Status.FREE and (f.status == FighterState.Status.HITSTUN or f.status == FighterState.Status.BLOCKSTUN):
		f.status = FighterState.Status.FREE
		f.stun_ticks = 0
