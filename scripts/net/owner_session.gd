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
## Step 7a grows it from one room to a whole dungeon run (docs/design/online-combat.md "What the host owns"):
## - The host's runner decides the shared world; `DungeonGame.owner_world_state()` goes to every guest as a reliable
##   event when it changes and as a slow heartbeat, and the guests apply it (rooms entered and cleared, the fighters an
##   ambush, a boss or its soldiers add, kills and XP, seats). A guest's own runner only hurts its own player on spikes.
## - A boss on a guest keeps what can hurt a player (its ring, floor, beam, pools) and follows the host for the rest.
## - Announce ahead (`announce_ahead`): a painted attack, a cast or a slow boss move holds `owner_lead_ticks` longer
##   on the host; the guest starts the same action at the same point of it, from its guess of the host's clock.
## - A hit on a monster that is already dead on the host is dropped there. A monster's Health is the host's.
## - Joining: HELLO to the host, the game as text on the transport's reliable channel, then the seat in the next world
##   state. Leaving: BYE, or silence (`silence_ticks`); the host frees the seat. The host leaving: the lowest seat still
##   heard becomes host (`epoch` counts the hosts; a datagram with a higher epoch wins) and its own picture is the truth.
## Not covered: loot (pickups and chests are each machine's own), heals and buffs on an ally, bosses that raise the
## fallen (Barrowfields), Survivors, Open World, sieges. Fighters must be the same list everywhere.
## The sim stays free of networking: the hooks are `CombatSim.scripted_monsters`, `owner_net`, `owner_lead_ticks`,
## `BossRules.step_follower` and `DungeonRunner.step_victim`.

const KIND_HIT := 1
const KIND_START := 2
const KIND_WORLD := 3
const KIND_HELLO := 4
## A hit on the tombstone of the player that owns the target fighter (to that player; `dmg` carries the attacker).
const KIND_REVIVE := 5
## News of the game's own that must arrive (a spawn the host made, a card a player picked, a hazard that hurt a player):
## a list of small dictionaries (`owner_drain_notes`), applied by `owner_apply_note`, in any order.
const KIND_NOTE := 6
## What a Skill with its tree baked in travels as (see `_key_of`).
const BAKED_MARK := "@baked|"
const SNAP := 1
const EVENTS := 2
const JOIN := 4
const BYE := 8
## A pile of bones on a guest follows a monster standing on the host only after this many ticks as a pile.
const BONES_SETTLE_TICKS := 90
## Every this many snapshots the host also lists the monsters that still sleep.
const SWEEP_EVERY := 10
const HISTORY := 24
const OFFSET_WINDOW := 20
## A monster that fell stays in the host's snapshots this many more snapshots.
const KO_LISTED_SNAPSHOTS := 6
## The head start a host gives a telegraphed monster action (Proposed 12 ticks, 200 ms), for `make_game`.
const DEFAULT_LEAD := 12
## A guest shows a monster the host has not described for a while where it was going (ticks, at most).
const EXTRAPOLATE_TICKS := 24

## Snapshots go out every this many ticks (3 = twenty a second).
var send_every := 3
## Remote fighters are shown this many ticks behind the newest news of them.
var render_delay := 6
## The first guess for how long an event waits for its ack before it is sent again (it learns the round trip).
var resend_ticks := 24
## The host sends the whole world state again after this many ticks of quiet (late news for a guest, the state a new
## host starts from).
var world_every := 90
## A machine nobody hears from for this many ticks has left (the host frees its seat; the guests choose a new host
## when it was the host). 4 seconds: a bad link (10% loss, 20 snapshots a second) never gets near.
var silence_ticks := 240
## Whether a started monster action is aligned to the host's clock (see the header). Off: it starts when the news
## arrives, as in step 6.
var announce_ahead := false
## Most monsters one snapshot lists (0: every awake one). With a limit, the monsters nearest the machine it goes to
## and the ones it heard of longest ago come first (a horde of a hundred does not fit a snapshot).
var snapshot_budget := 0
## A monster's attack start goes only to the machines whose fighter is within this many pixels of it (0: to all).
var relevance_px := 0
## Every this many world states the host sends the whole of it, the ones between are `owner_world_state(false)`
## (0: all whole). Only for a game with `owner_light_states`.
var full_every := 0
## The characters of the seats (a Callable: seat -> FighterStats), for a player who sits down in a game in progress.
var roster: Callable

## The game this machine plays: a DungeonGame (tests read it by this name), a SurvivorGame or a WorldGame (`_g`, the same
## contract, see the header).
var game: DungeonGame
var _g
## `game.sim`, typed.
var _sim: CombatSim
var seat: int
var seats: int
var link: OwnerTransport
## The fighter this machine owns.
var own: int
## The seat whose machine decides the shared world, and how many hosts there have been (a datagram with a higher
## epoch makes every machine follow its host).
var host := 0
var epoch := 0
## The machines in the party now (seat -> bool).
var present: Array[bool] = []
## True while this machine waits for the game from the host (it came late).
var joining := false
var left := false

## Everything below is the probe's evidence.
var bytes_sent := 0
var datagrams_sent := 0
var events_sent := 0
var events_resent := 0
var hits_reported := 0
var hits_applied := 0
## Hits that reached the host after the monster was dead there (dropped).
var hits_dropped_dead := 0
## How many ticks after the host's tick an action start of a monster reached this machine.
var start_lateness: Array[int] = []
## When the hit began (the first tick of the action's active frames, on this machine's tick) of each monster action
## this machine saw start: key Vector2i(monster, the host's tick the action began), value [tick, announced (it had a
## wind-up: painted, cast, or a slow boss move)]. `hit_lateness(host_session)` sets two machines' side by side.
var hit_log := {}
## Announced starts whose news came after their wind-up was over.
var late_starts := 0
var unknown_fighters := 0
var ticks_played := 0
var world_sent := 0
var world_applied := 0
var world_rejected := 0
var world_bytes := 0
var join_bytes := 0
var took_over := 0
var notes_sent := 0
var notes_applied := 0

var _out: Array = []
var _next_seq: Array[int] = []
var _contig: Array[int] = []
var _beyond: Array = []
var _defined: Array = []
var _rto: Array[float] = []
var _srtt: Array[float] = []
var _heard: Array[int] = []
## fighter index -> samples [tick, x, y, facing, status, health, poise, stun, dormant, boss extras or null],
## oldest first.
var _buf := {}
## sender -> the recent (their tick - my tick on arrival); the largest is the quickest news.
var _offsets: Array = []
var _actions := {}
var _paths := {}
var _serial_seen := {}
var _snap_count := 0
var _before := {}
var _now := 0
var _world_sig := -1
var _world_at := -100000
var _world_events: Array = []
var _world_applied_serial := -1
var _deferred: Array = []
var _expect := {}
var _hello_at := 0
var _hello_sent_at := -100000
var _extras_tick := {}
var _ko_seen := {}
var _note_out: Array = []
var _hazards: Array = []
var _force_full := true
var _beats := 0
## peer -> {fighter index: the snapshot number it was last listed in}
var _listed: Array = []
## The sample each remote fighter was shown at this tick (the pin after the step reuses it).
var _shown := {}
var _game_notes := false
var _game_hooks := false
var _game_pause := false
## Updates in which the game stood still (a hand of cards held the party).
var paused_ticks := 0


## A game for machine `my_seat`: each fighter of `presets` is a copy, and everyone else's is a replica. Machine 0
## runs the monsters; the others play them from news. `every_seat`: a game with a seat for each player a descent can
## take, those nobody sits in yet being empty (late joining). `lead`: CombatSim.owner_lead_ticks (see DEFAULT_LEAD).
static func make_game(run: DungeonRun, presets: Array[FighterStats], my_seat: int, every_seat := false, lead := 0) -> DungeonGame:
	var copies: Array[FighterStats] = []
	for i in presets.size():
		var c := presets[i].duplicate()
		c.replica = i != my_seat
		copies.append(c)
	var g := DungeonGame.new(run, copies, every_seat)
	g.sim.scripted_monsters = my_seat != 0
	g.sim.owner_net = true
	g.sim.owner_lead_ticks = lead
	return g


## `members`: the seats that have a machine now (empty: all of them). `newcomer`: this machine comes late, its game
## was built with the others' seats and waits for the host's game (`host_seat` is told by whoever invited it).
func _init(dungeon_game, my_seat: int, party_size: int, transport: OwnerTransport, members: Array = [],
		newcomer := false, host_seat := 0) -> void:
	_g = dungeon_game
	game = dungeon_game as DungeonGame
	_sim = _g.sim
	seat = my_seat
	seats = party_size
	link = transport
	own = _g.runner.players[seat]
	host = host_seat
	announce_ahead = _sim.owner_lead_ticks > 0
	joining = newcomer
	_game_notes = _g.has_method("owner_drain_notes")
	_game_hooks = _g.has_method("owner_before_step")
	_game_pause = _g.has_method("owner_paused")
	for p in seats:
		_out.append([])
		_next_seq.append(1)
		_contig.append(0)
		_beyond.append({})
		_defined.append({})
		_offsets.append([])
		_rto.append(float(resend_ticks))
		_srtt.append(-1.0)
		_heard.append(0)
		_listed.append({})
		present.append(members.is_empty() or p in members or p == seat)
	for i in _sim.fighters.size():
		_serial_seen[i] = _sim.fighters[i].action_serial
	if joining:
		present[seat] = true
	if is_host():
		_sim.owner_hazard_sink = Callable(self, "_hazard")
		_sim.owner_push_sink = Callable(self, "_push")


func is_host() -> bool:
	return seat == host


## One tick with this player's input: read the news, show the others, play the tick, tell the others.
func update(input: SimInput) -> void:
	if left:
		return
	var sim := _sim
	if not is_host():
		_g.runner.events.clear()
	_now += 1
	_receive()
	if joining:
		_hello()
		ticks_played += 1
		return
	_check_silence()
	_show_remote()
	if _game_hooks:
		_g.owner_before_step(is_host(), seat, input)
		if _game_pause and _g.owner_paused():
			# A hand of cards holds the party (Survivors): nothing is played, the news goes on.
			paused_ticks += 1
			_note_notes()
			_flush()
			return
	var inputs: Array[SimInput] = []
	for i in sim.fighters.size():
		inputs.append(input if i == own else null)
	_before.clear()
	if not is_host():
		for i in range(seats, sim.fighters.size()):
			var m := sim.fighters[i]
			if m.status != FighterState.Status.KO:
				_before[i] = Vector3i(m.health_milli, m.poise_milli, m.barrier_milli)
	if is_host():
		_g.runner.step()
		_world_events.append_array(_g.runner.events)
	else:
		_g.runner.step_victim()
	sim.step(inputs)
	ticks_played += 1
	if not is_host():
		_report_hits()
		_note_hit_starts()
	if _game_hooks:
		_g.owner_after_step(is_host(), seat)
	_pin_remote()
	_note_starts()
	_report_pokes()
	_report_bones()
	if is_host():
		_note_world()
		_note_hit_starts()
	_note_notes()
	_flush()


## This machine goes: the others are told at once (and would notice the silence anyway).
func leave() -> void:
	if left:
		return
	left = true
	for p in seats:
		if p != seat and present[p]:
			var b := StreamPeerBuffer.new()
			_put_header(b, 0, BYE)
			bytes_sent += b.data_array.size()
			datagrams_sent += 1
			link.send(p, b.data_array, true)


# --- Sending ---

func _put_header(b: StreamPeerBuffer, to: int, flags: int) -> void:
	b.put_u8(seat)
	b.put_u32(_sim.tick)
	b.put_u32(_contig[to] if to < seats else 0)
	b.put_u8(flags)
	b.put_u8(epoch)
	b.put_u8(host)


func _note_starts() -> void:
	var sim := _sim
	var watch: Array[int] = [own]
	if is_host():
		for i in range(seats, sim.fighters.size()):
			watch.append(i)
	for i in watch:
		var f := sim.fighters[i]
		if f.action_serial == _serial_seen.get(i, 0):
			continue
		_serial_seen[i] = f.action_serial
		if f.status != FighterState.Status.ACTION or f.action == null:
			continue
		var h := _hash_of(f.action)
		if i >= seats:
			_expect[i] = [f.action_serial, sim.tick - 1, f.windup_total > 0]
		for p in seats:
			if p != seat and present[p] and (relevance_px <= 0 or i < seats or _near_seat(i, p)):
				_queue({"kind": KIND_START, "idx": i, "hash": h, "facing": f.facing, "ax": f.aim_dir.x,
					"ay": f.aim_dir.y, "tick": sim.tick - 1}, p)


## Whether monster `i` is within `relevance_px` of seat `p`'s fighter on this machine.
func _near_seat(i: int, p: int) -> bool:
	var d: Vector2i = _sim.fighters[i].pos - _sim.fighters[_g.runner.players[p]].pos
	var far := relevance_px * CombatSim.UNITS_PER_PX
	return absi(d.x) <= far and absi(d.y) <= far


## A hit on another player's tombstone goes to that player.
func _report_pokes() -> void:
	for e in _sim.events:
		if e.type != &"tombstone_poke":
			continue
		var p: int = _g.runner.players.find(e.target)
		if p >= 0 and p != seat and present[p]:
			_queue({"kind": KIND_REVIVE, "idx": e.target, "dmg": e.attacker, "bar": 0, "poise": 0}, p)


func _report_hits() -> void:
	var sim := _sim
	for i in _before:
		var m := sim.fighters[i]
		var b: Vector3i = _before[i]
		var dmg := b.x - m.health_milli
		var bar := b.z - m.barrier_milli
		if dmg > 0 or bar > 0:
			hits_reported += 1
			_queue({"kind": KIND_HIT, "idx": i, "dmg": maxi(0, dmg), "bar": maxi(0, bar),
				"poise": maxi(0, m.poise_milli - b.y)}, host)


## A blow of this machine on a monster's pile of bones goes to the host (a hit that took nothing).
func _report_bones() -> void:
	if is_host():
		return
	for e in _sim.events:
		if (e.type == &"bones_broken" or e.type == &"bones_hit") and e.target >= seats and e.get("attacker", -1) == own:
			_queue({"kind": KIND_HIT, "idx": e.target, "dmg": 0, "bar": 0, "poise": 0}, host)


## The host tells the guests the world when it changed (at once) and now and then (a heartbeat).
func _note_world() -> void:
	var sig: int = _g.owner_world_signature()
	if sig == _world_sig and _now - _world_at < world_every:
		return
	_world_sig = sig
	_world_at = _now
	_beats += 1
	var w: Dictionary
	if _g.get("owner_light_states") == true:
		var full := _force_full or full_every <= 0 or _beats % full_every == 0
		_force_full = false
		w = _g.owner_world_state(full)
	else:
		w = _g.owner_world_state()
	w["events"] = _world_events
	_world_events = []
	var raw := var_to_bytes(w)
	var blob := raw.compress(FileAccess.COMPRESSION_ZSTD)
	world_sent += 1
	for p in seats:
		if p == seat or not present[p]:
			continue
		var carried: Array = []
		# An older world state still waiting for its ack is stale: it keeps its number (the acks count in order) and
		# its news of events is handed on, its state goes.
		for old in _out[p]:
			if old.kind == KIND_WORLD and not old.blob.is_empty():
				# (only what was never sent: a sent one may have arrived, and its events would show twice)
				if old.sent < 0:
					carried.append_array(old.evs)
				old.blob = PackedByteArray()
				old.raw = 0
				old.evs = []
		var entry := {"kind": KIND_WORLD, "idx": 0, "wserial": _sim.tick, "raw": raw.size(), "blob": blob, "evs": w.events}
		if not carried.is_empty():
			# The carried events travel inside the dictionary: rebuild it for this peer.
			var w2 := w.duplicate()
			var all: Array = carried.duplicate()
			all.append_array(w.events)
			w2["events"] = all
			entry.evs = all
			var raw2 := var_to_bytes(w2)
			entry.raw = raw2.size()
			entry.blob = raw2.compress(FileAccess.COMPRESSION_ZSTD)
		_queue(entry, p)


## The game's own news (`owner_drain_notes`) and the hazards that hurt other players go out, each to its machines.
func _note_notes() -> void:
	var list: Array = []
	if _game_notes:
		list.append_array(_g.owner_drain_notes(is_host()))
	if not _hazards.is_empty():
		list.append_array(_hazards)
		_hazards = []
	if list.is_empty():
		return
	for p in seats:
		if p == seat or not present[p]:
			continue
		var mine: Array = []
		for n in list:
			var to: int = n.get("to", -1)
			if to < 0 or to == p:
				mine.append(n)
		if mine.is_empty():
			continue
		var raw := var_to_bytes(mine)
		_queue({"kind": KIND_NOTE, "idx": 0, "wserial": 0, "raw": raw.size(), "blob": raw.compress(FileAccess.COMPRESSION_ZSTD),
			"evs": []}, p)
		notes_sent += 1


## The sim's hazard of the world would hurt the fighter `idx`, another player's here: its machine is told.
func _hazard(idx: int, damage: int, status_path: String) -> void:
	var p: int = _g.runner.players.find(idx)
	if p >= 0 and p != seat and present[p]:
		_hazards.append({"k": "hazard", "to": p, "dmg": damage, "st": status_path})


## A plate of the world pushes the fighter `idx`, another player's here: its machine is told and moves it.
func _push(idx: int, dx: int, dy: int) -> void:
	var p: int = _g.runner.players.find(idx)
	if p >= 0 and p != seat and present[p]:
		_hazards.append({"k": "push", "to": p, "dx": dx, "dy": dy})


func _queue(e: Dictionary, to: int) -> void:
	if to == seat or to < 0 or to >= seats:
		return
	e["seq"] = _next_seq[to]
	_next_seq[to] += 1
	e["sent"] = -1
	e["first"] = -1
	e["carried"] = false
	e["resends"] = 0
	_out[to].append(e)


func _hash_of(a: ActionData) -> int:
	var key := _key_of(a)
	var h := key.hash()
	_actions[h] = a
	_paths[h] = key
	return h


## How an action travels: its file, or for a Skill with its tree baked in (a copy made at run time, no file of its own)
## the file it was made from and the effects baked in, as StateCodec does for a saved _g.
func _key_of(a: ActionData) -> String:
	if a.resource_path == "" and a.baked_from != "":
		return "%s%s|%s" % [BAKED_MARK, a.baked_from, var_to_str(a.baked_fx)]
	return a.resource_path if a.resource_path != "" else a.shown_as


func _action_of(key: String) -> ActionData:
	if key.begins_with(BAKED_MARK):
		var f := key.substr(BAKED_MARK.length()).split("|", true, 1)
		var base := load(f[0]) as ActionData
		return SkillUpgrades.from_fx(base, str_to_var(f[1])) if base != null and f.size() == 2 else null
	return load(key) as ActionData


func _hello() -> void:
	if _now - _hello_sent_at < 20:
		return
	_hello_sent_at = _now
	if _hello_at == 0:
		_hello_at = _now
	# Whoever is the host now answers; a newcomer cannot know who that is, so everybody in the party hears it.
	for p in seats:
		if p == seat or not present[p]:
			continue
		var b := StreamPeerBuffer.new()
		_put_header(b, p, EVENTS)
		b.put_u8(1)
		b.put_u32(1)
		b.put_u8(KIND_HELLO)
		b.put_u16(0)
		bytes_sent += b.data_array.size()
		datagrams_sent += 1
		events_sent += 1
		link.send(p, b.data_array, false)


## One datagram a tick at most to each machine: the snapshot when it is due, plus the events that are new or waited
## too long for an ack.
func _flush() -> void:
	var now := _now
	var with_snap := (_now if _game_pause and _g.owner_paused() else _sim.tick) % send_every == 0
	if with_snap:
		_snap_count += 1
	for p in seats:
		if p == seat or not present[p]:
			continue
		var due: Array = []
		for e in _out[p]:
			if e.sent < 0:
				due.append(e)
			elif now - e.sent >= int(_rto[p]):
				e.resends += 1
				events_resent += 1
				due.append(e)
		if with_snap or not due.is_empty():
			_send(p, with_snap, due)


func _send(to: int, with_snap: bool, due: Array) -> void:
	var b := StreamPeerBuffer.new()
	_put_header(b, to, (SNAP if with_snap else 0) | (EVENTS if not due.is_empty() else 0))
	if with_snap:
		_put_snapshot(b, to)
	if not due.is_empty():
		b.put_u8(due.size())
		for e in due:
			_put_event(b, e, to)
			if e.first < 0:
				e.first = _now
			e.sent = _now
			events_sent += 1
	var bytes := b.data_array
	bytes_sent += bytes.size()
	if due.any(func(e): return e.kind == KIND_WORLD):
		for e in due:
			if e.kind == KIND_WORLD:
				world_bytes += e.blob.size()
	datagrams_sent += 1
	link.send(to, bytes, false)


func _put_fighter(b: StreamPeerBuffer, f: FighterState) -> void:
	b.put_32(f.pos.x)
	b.put_32(f.pos.y)
	b.put_8(f.facing)
	b.put_u8(f.status)
	b.put_32(f.health_milli)
	b.put_u16(clampi(f.stun_ticks, 0, 65535))


func _put_snapshot(b: StreamPeerBuffer, to: int) -> void:
	_put_fighter(b, _sim.fighters[own])
	if not is_host():
		return
	var sweep := _snap_count % SWEEP_EVERY == 0
	var list: Array[int] = []
	for i in range(seats, _sim.fighters.size()):
		var f := _sim.fighters[i]
		# Sleepers and the fallen are only listed now and then (the fallen for a few snapshots after they fall, so
		# the kill shows at once): they change rarely, and the sweep tells whoever missed it.
		var fresh_ko := false
		if f.status == FighterState.Status.KO:
			if not _ko_seen.has(i):
				_ko_seen[i] = _snap_count
			fresh_ko = _snap_count - _ko_seen[i] < KO_LISTED_SNAPSHOTS
		elif _ko_seen.has(i):
			_ko_seen.erase(i)
		var listed := sweep or fresh_ko or not (f.dormant or f.status == FighterState.Status.KO)
		if snapshot_budget > 0 and f.status == FighterState.Status.KO and not fresh_ko:
			# (a horde's fallen are told by `fresh_ko`: a sweep would list every corpse)
			listed = false
		if listed:
			list.append(i)
	if snapshot_budget > 0 and list.size() > snapshot_budget:
		list = _within_budget(list, to)
	b.put_u16(list.size())
	for i in list:
		var f := _sim.fighters[i]
		b.put_u16(i)
		_put_fighter(b, f)
		b.put_32(f.poise_milli)
		var boss := BossRules.is_boss(f)
		b.put_u8((1 if f.dormant else 0) | (2 if boss else 0) | (4 if f.raised else 0) | (8 if f.is_bones() else 0))
		if boss:
			b.put_32(f.barrier_milli)
			b.put_u8(f.boss_phase)
			b.put_u8((1 if f.ring_on else 0) | (2 if f.floor_on else 0))
			b.put_32(f.ring_center.x)
			b.put_32(f.ring_center.y)
			b.put_u16(clampi(f.ring_ticks, 0, 65535))
			b.put_32(f.floor_center.x)
			b.put_32(f.floor_center.y)
			b.put_u16(clampi(f.floor_ticks, 0, 65535))


## The `snapshot_budget` monsters of `list` this snapshot to machine `to` carries: the fallen first (the kill shows at
## once), then by how long since each was last listed to it, the ones near that machine's fighter counting more.
func _within_budget(list: Array[int], to: int) -> Array[int]:
	var sim: CombatSim = _sim
	var at: Vector2i = sim.fighters[_g.runner.players[to]].pos if to < seats else Vector2i.ZERO
	var heard: Dictionary = _listed[to] if to < seats else {}
	var scored: Array = []
	for i in list:
		var f := sim.fighters[i]
		var age: int = _snap_count - heard.get(i, -1000)
		var d := f.pos - at
		var px := maxi(absi(d.x), absi(d.y)) / CombatSim.UNITS_PER_PX
		var weight := 4 if px < 300 else (2 if px < 700 else 1)
		var score := age * weight
		if f.status == FighterState.Status.KO:
			score += 100000 - (_snap_count - _ko_seen.get(i, _snap_count)) * 1000
		scored.append([score, i])
	scored.sort_custom(func(a, c): return a[0] > c[0])
	var out: Array[int] = []
	for k in snapshot_budget:
		out.append(scored[k][1])
		heard[scored[k][1]] = _snap_count
	return out


func _put_event(b: StreamPeerBuffer, e: Dictionary, to: int) -> void:
	b.put_u32(e.seq)
	b.put_u8(e.kind)
	b.put_u16(e.idx)
	if e.kind == KIND_HIT or e.kind == KIND_REVIVE:
		b.put_32(e.dmg)
		b.put_32(e.poise)
		b.put_32(e.bar)
		return
	if e.kind == KIND_WORLD or e.kind == KIND_NOTE:
		b.put_u32(e.wserial)
		b.put_u32(e.raw)
		b.put_u32(e.blob.size())
		b.put_data(e.blob)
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
	var their_epoch := b.get_u8()
	var their_host := b.get_u8()
	if joining:
		# Nothing is taken in (and so nothing is acknowledged) before the game from the host.
		if flags & JOIN:
			_read_join(b, from, their_epoch, their_host)
		return
	if flags & JOIN:
		return
	if not present[from]:
		# Only a host hears a stranger, and only a HELLO.
		if is_host() and flags & EVENTS:
			var n0 := b.get_u8()
			for k in n0:
				var seq := b.get_u32()
				var kind := b.get_u8()
				b.get_u16()
				if kind == KIND_HELLO and k == 0 and seq == 1:
					_welcome(from)
		return
	_heard[from] = _now
	if their_epoch > epoch:
		_follow(their_epoch, their_host)
	if flags & BYE:
		if is_host():
			_drop_peer(from)
		elif from == host:
			_drop_peer(from)
		return
	_acked(from, ack)
	if flags & SNAP:
		_read_snapshot(b, from, their_tick)
	if flags & EVENTS:
		var n := b.get_u8()
		for k in n:
			_read_event(b, from)


func _acked(from: int, ack: int) -> void:
	var now := _now
	var rest: Array = []
	for e in _out[from]:
		if e.seq <= ack:
			if e.carried:
				_defined[from][e.hash] = true
			if e.resends == 0 and e.first >= 0:
				var sample := float(now - e.first)
				_srtt[from] = sample if _srtt[from] < 0.0 else (_srtt[from] * 7.0 + sample) / 8.0
				_rto[from] = clampf(_srtt[from] * 1.5 + 4.0, 6.0, 90.0)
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
	return [tick, x, y, facing, status, hp, 0, stun, 0, null]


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
	offs.append(their_tick - _sim.tick)
	if offs.size() > OFFSET_WINDOW:
		offs.pop_front()
	_keep(_g.runner.players[from], _read_fighter(b, their_tick))
	if from != host:
		return
	var n := b.get_u16()
	for k in n:
		var i := b.get_u16()
		var m := _read_fighter(b, their_tick)
		m[6] = b.get_32()
		var flags := b.get_u8()
		m[8] = flags & 5
		if flags & 2:
			m[9] = {"barrier": b.get_32(), "phase": b.get_u8(), "on": b.get_u8(), "rx": b.get_32(), "ry": b.get_32(),
				"rt": b.get_u16(), "fx": b.get_32(), "fy": b.get_32(), "ft": b.get_u16()}
		if i >= _sim.fighters.size():
			unknown_fighters += 1
			continue
		_keep(i, m)
		if m[9] != null and not is_host():
			_boss_extras(i, m[9], their_tick)


## What the host decides about a boss that its own hazards need: the barrier, the phase, where its ring and its floor
## were lit and for how long. A guest's own copy runs on from there (BossRules.step_follower).
func _boss_extras(i: int, x: Dictionary, their_tick: int) -> void:
	if _extras_tick.get(i, -1) >= their_tick:
		return
	_extras_tick[i] = their_tick
	var f := _sim.fighters[i]
	f.barrier_milli = x.barrier
	f.boss_phase = maxi(f.boss_phase, x.phase)
	var age := clampi(_sim.tick + _clock_offset() - their_tick, 0, 600)
	if x.on & 1 and (not f.ring_on or absi(f.ring_ticks - (x.rt + age)) > 6):
		f.ring_on = true
		f.ring_center = Vector2i(x.rx, x.ry)
		f.ring_ticks = x.rt + age
	if x.on & 2 and (not f.floor_on or absi(f.floor_ticks - (x.ft + age)) > 6):
		f.floor_on = true
		f.floor_center = Vector2i(x.fx, x.fy)
		f.floor_ticks = x.ft + age


func _read_event(b: StreamPeerBuffer, from: int) -> void:
	var seq := b.get_u32()
	var kind := b.get_u8()
	var idx := b.get_u16()
	var e := {"seq": seq, "kind": kind, "idx": idx}
	if kind == KIND_HIT or kind == KIND_REVIVE:
		e["dmg"] = b.get_32()
		e["poise"] = b.get_32()
		e["bar"] = b.get_32()
	elif kind == KIND_WORLD or kind == KIND_NOTE:
		e["wserial"] = b.get_u32()
		e["raw"] = b.get_u32()
		var size := b.get_u32()
		e["blob"] = b.get_data(size)[1]
	elif kind == KIND_HELLO:
		pass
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
				var loaded := _action_of(path)
				if loaded != null:
					_actions[e.hash] = loaded
	if seq <= _contig[from] or _beyond[from].has(seq):
		return
	_beyond[from][seq] = true
	while _beyond[from].has(_contig[from] + 1):
		_beyond[from].erase(_contig[from] + 1)
		_contig[from] += 1
	_apply_event(e, from)


func _apply_event(e: Dictionary, from: int) -> void:
	var sim := _sim
	if e.kind == KIND_WORLD:
		_apply_world(e, from)
		return
	if e.kind == KIND_NOTE:
		_apply_note(e, from)
		return
	if e.kind == KIND_HELLO:
		return
	if e.idx >= sim.fighters.size():
		# News of a fighter the world state has not brought yet: wait for it.
		if e.kind == KIND_START and e.idx >= seats and from == host:
			_deferred.append({"e": e, "from": from, "until": _now + 300})
		else:
			unknown_fighters += 1
		return
	var f := sim.fighters[e.idx]
	if e.kind == KIND_REVIVE:
		# Somebody struck the tombstone of this machine's fighter: the fifth hit gets the fighter up.
		if e.idx == own and f.is_tombstone():
			sim._hit_tombstone(f, e.idx, e.dmg)
		return
	if e.kind == KIND_HIT:
		if not is_host():
			return
		if f.is_bones() and e.dmg == 0 and e.bar == 0:
			# A guest struck the pile of bones on its screen: the blow counts here.
			sim._break_bones(f, e.idx, _g.runner.players[from])
			return
		if f.status == FighterState.Status.KO:
			hits_dropped_dead += 1
			return
		hits_applied += 1
		f.barrier_milli = maxi(0, f.barrier_milli - e.bar)
		f.health_milli = maxi(0, f.health_milli - e.dmg)
		if f.stun_immunity_ticks <= 0 and not BossRules.is_boss(f):
			f.poise_milli += e.poise
			if f.poise_milli >= sim.poise_max_of(f) * 1000:
				sim._stun(f, e.idx)
		sim.add_threat(f, _g.runner.players[from], sim.threat_of_hit(e.dmg + e.bar, e.poise))
		sim._check_ko(f, e.idx)
		return
	if e.idx == own or f.status == FighterState.Status.KO or not _actions.has(e.hash):
		return
	if e.idx >= seats and (from != host or is_host()):
		return
	if e.idx >= seats:
		start_lateness.append(sim.tick - 1 - e.tick)
	f.facing = e.facing
	sim._enter_action(f, _actions[e.hash])
	f.aim_dir = Vector2i(e.ax, e.ay)
	f.aim_serial = f.action_serial
	_serial_seen[e.idx] = f.action_serial
	if e.idx >= seats:
		var a: ActionData = _actions[e.hash]
		_expect[e.idx] = [f.action_serial, e.tick, f.windup_total > 0]
		if announce_ahead:
			# The host's wind-up began `elapsed` ticks ago on its clock: this one has that much less to go.
			var elapsed := clampi(sim.tick + _clock_offset() - e.tick, 0, 600)
			if f.windup_total > 0 and elapsed >= f.windup_total:
				late_starts += 1
			f.windup_ticks = maxi(0, f.windup_total - elapsed)
			f.action_tick = mini(maxi(0, elapsed - f.windup_total), maxi(0, a.startup - 1))


func _apply_world(e: Dictionary, from: int) -> void:
	if from != host or is_host() or e.blob.is_empty():
		return
	var w: Dictionary = {}
	var bytes: PackedByteArray = e.blob.decompress(e.raw, FileAccess.COMPRESSION_ZSTD)
	var back: Variant = bytes_to_var(bytes)
	if back is Dictionary:
		w = back
	if w.is_empty():
		world_rejected += 1
		return
	if e.wserial <= _world_applied_serial:
		_g.runner.events.append_array(w.events)
		return
	var before: Array = _g.runner.seated.duplicate()
	var cb := roster if roster.is_valid() else Callable(self, "_roster_default")
	if not _g.owner_apply_world_state(w, seat, cb):
		world_rejected += 1
		return
	_world_applied_serial = e.wserial
	world_applied += 1
	# (the runner's `load` clears its events: the host's go in after it)
	_g.runner.events.append_array(w.events)
	for k in seats:
		if k != seat and _g.runner.seated[k] != before[k]:
			if _g.runner.seated[k]:
				present[k] = true
				_heard[k] = _now
			else:
				_forget_fighter(k)
	_retry_deferred()


func _apply_note(e: Dictionary, from: int) -> void:
	var bytes: PackedByteArray = e.blob.decompress(e.raw, FileAccess.COMPRESSION_ZSTD)
	var back: Variant = bytes_to_var(bytes)
	if not back is Array:
		return
	for n in back:
		if not n is Dictionary:
			continue
		notes_applied += 1
		if n.get("k", "") == "push":
			var pushed: FighterState = _sim.fighters[own]
			if pushed.status != FighterState.Status.KO:
				pushed.pos += Vector2i(int(n.dx), int(n.dy)) * CombatSim.UNITS_PER_PX
		elif n.get("k", "") == "hazard":
			var f: FighterState = _sim.fighters[own]
			if f.status != FighterState.Status.KO:
				if n.st != "":
					var buff := load(n.st) as BuffData
					if buff != null:
						_sim.apply_status(f, buff)
				else:
					_sim.hazard_hit(own, n.dmg)
		elif _game_notes:
			var made: Variant = _g.owner_apply_note(from, n)
			if made is Array:
				for i in made:
					_buf.erase(i)


func _roster_default(slot: int) -> FighterStats:
	return _sim.fighters[_g.runner.players[slot]].stats


func _retry_deferred() -> void:
	var rest: Array = []
	for d in _deferred:
		if d.e.idx < _sim.fighters.size():
			_apply_event(d.e, d.from)
		elif d.until > _now:
			rest.append(d)
	_deferred = rest


# --- Joining, leaving, the host leaving ---

## The host takes a newcomer in: the game as text on the transport's reliable channel, then the seat for everyone.
func _welcome(from: int) -> void:
	_reset_pair(from)
	present[from] = true
	_heard[from] = _now
	var text: String = _g.owner_join_text()
	var b := StreamPeerBuffer.new()
	_put_header(b, from, JOIN)
	var data := text.to_utf8_buffer()
	b.put_u32(data.size())
	b.put_data(data)
	join_bytes += b.data_array.size()
	bytes_sent += b.data_array.size()
	datagrams_sent += 1
	link.send(from, b.data_array, true)
	var cb := roster if roster.is_valid() else Callable(self, "_roster_default")
	_g.owner_seat(from, cb.call(from), seat)
	_world_sig = -1
	_force_full = true


## A game that did not come from the host but from the room (a kept dungeon the room hands its first player): this
## machine plays it as the host.
func start_from(text: String) -> bool:
	if not joining:
		return false
	var cb := roster if roster.is_valid() else Callable(self, "_roster_default")
	if not _g.owner_join(text, seat, cb):
		return false
	joining = false
	host = seat
	_sim.owner_hazard_sink = Callable(self, "_hazard")
	_sim.owner_push_sink = Callable(self, "_push")
	_sim.scripted_monsters = false
	for i in _sim.fighters.size():
		_serial_seen[i] = _sim.fighters[i].action_serial
	return true


func _read_join(b: StreamPeerBuffer, from: int, their_epoch: int, their_host: int) -> void:
	var size := b.get_u32()
	var text: String = b.get_data(size)[1].get_string_from_utf8()
	var cb := roster if roster.is_valid() else Callable(self, "_roster_default")
	if not _g.owner_join(text, seat, cb):
		return
	_sim.tick += (_now - _hello_at) / 2
	joining = false
	host = their_host
	epoch = their_epoch
	present[from] = true
	_heard[from] = _now
	for i in _sim.fighters.size():
		_serial_seen[i] = _sim.fighters[i].action_serial
	for p in seats:
		_out[p].clear()
		if present[p]:
			_heard[p] = _now


func _reset_pair(p: int) -> void:
	_out[p].clear()
	_next_seq[p] = 1
	_contig[p] = 0
	_beyond[p].clear()
	_defined[p].clear()
	_offsets[p].clear()
	_srtt[p] = -1.0
	_rto[p] = float(resend_ticks)


## The fighter of a seat that is empty now stops being shown.
func _forget_fighter(p: int) -> void:
	_buf.erase(_g.runner.players[p])
	present[p] = false
	_reset_pair(p)


## The room says machine `p` left (WorldLink's goodbye reaches everybody): its seat is freed now, not after the silence.
func peer_left(p: int) -> void:
	if p != seat and p >= 0 and p < seats:
		_drop_peer(p)


func _check_silence() -> void:
	for p in seats:
		if p != seat and present[p] and _now - _heard[p] > silence_ticks:
			_drop_peer(p)


## Machine `p` is gone. The host frees its seat; when it was the host, the lowest seat still here is the host now.
func _drop_peer(p: int) -> void:
	if not present[p]:
		return
	var was_host := p == host
	var unheard := _unheard_hits(p) if was_host and not is_host() else []
	_forget_fighter(p)
	if is_host():
		if _g.runner.seated[p]:
			_g.owner_unseat(p)
		return
	if was_host:
		var next := -1
		for k in seats:
			if present[k] and k != p and next < 0:
				next = k
		host = next
		for e in unheard:
			_queue(e, next)
		if next == seat:
			_become_host(p)
		elif _g.runner.seated[p] and false:
			pass


## The hits on monsters the host `p` never acknowledged, taken out of its queue: the next host must hear of them, or a
## monster this machine saw fall would live on there (the lower Health wins here, so it would never come back).
func _unheard_hits(p: int) -> Array:
	var hits: Array = []
	if p < 0 or p >= seats:
		return hits
	var rest: Array = []
	for e in _out[p]:
		if e["kind"] == KIND_HIT:
			hits.append({"kind": KIND_HIT, "idx": e["idx"], "dmg": e["dmg"], "bar": e["bar"], "poise": e["poise"]})
		else:
			rest.append(e)
	_out[p].assign(rest)
	return hits


func _become_host(old: int) -> void:
	took_over += 1
	host = seat
	epoch += 1
	var sim := _sim
	sim.scripted_monsters = false
	for i in range(seats, sim.fighters.size()):
		_buf.erase(i)
		_serial_seen[i] = sim.fighters[i].action_serial
	_expect.clear()
	_deferred.clear()
	if _g.runner.seated[old]:
		_g.owner_unseat(old)
	_world_sig = -1
	_force_full = true
	_world_events.clear()
	_sim.owner_hazard_sink = Callable(self, "_hazard")
	_sim.owner_push_sink = Callable(self, "_push")


## A datagram of a later epoch: its host is the host now. A host that hears it steps down.
func _follow(their_epoch: int, their_host: int) -> void:
	epoch = their_epoch
	if their_host == seat:
		return
	var was_host := is_host()
	var unheard := _unheard_hits(host) if not was_host and host != their_host else []
	host = their_host
	for e in unheard:
		_queue(e, their_host)
	_sim.scripted_monsters = true
	_sim.owner_hazard_sink = Callable()
	_sim.owner_push_sink = Callable()
	if was_host:
		for i in range(seats, _sim.fighters.size()):
			_serial_seen[i] = _sim.fighters[i].action_serial


# --- Showing the others ---

## Where in the sender's time this machine shows its fighters: the quickest news plus the time since, less the delay.
func _target_of(sender: int) -> int:
	var offs: Array = _offsets[sender]
	if offs.is_empty():
		return -1
	var best: int = offs[0]
	for v in offs:
		best = maxi(best, v)
	return _sim.tick + best - render_delay


## The host's tick now, as far as this machine can tell: the quickest news plus half a round trip (the news needs that
## long to come).
func _clock_offset() -> int:
	var offs: Array = _offsets[host]
	if offs.is_empty():
		return 0
	var best: int = offs[0]
	for v in offs:
		best = maxi(best, v)
	var one_way := int(_srtt[host] / 2.0) if _srtt[host] > 0.0 else -best
	return best + one_way


func _show_remote() -> void:
	_shown.clear()
	var targets := {}
	var host_here := is_host()
	for idx in _buf:
		if host_here and idx >= seats:
			continue
		var sender: int = host if idx >= seats else idx
		if not targets.has(sender):
			targets[sender] = _target_of(sender)
		var s := _sample_at(_buf[idx], targets[sender], idx >= seats and snapshot_budget > 0)
		if s.is_empty():
			continue
		var f := _sim.fighters[idx]
		_adopt(f, idx, s)
		f.pos = Vector2i(s[1], s[2])
		f.facing = s[3]
		_shown[idx] = f.pos


func _pin_remote() -> void:
	for idx in _shown:
		_sim.fighters[idx].pos = _shown[idx]


## The ticks a monster's hit began on this screen against the host's, for each started action.
## How many ticks later than `host_session`'s this machine's hits began on the monsters' actions both saw start:
## {"announced": [...], "swings": [...]} (negative: sooner).
func hit_lateness(host_session: OwnerSession) -> Dictionary:
	var out := {"announced": [] as Array[int], "swings": [] as Array[int]}
	for key in hit_log:
		if host_session.hit_log.has(key):
			var mine: Array = hit_log[key]
			var theirs: Array = host_session.hit_log[key]
			out["announced" if theirs[1] else "swings"].append(mine[0] - theirs[0])
	return out


func _note_hit_starts() -> void:
	for idx in _expect.keys():
		var f := _sim.fighters[idx]
		var x: Array = _expect[idx]
		if f.action_serial != x[0] or f.status != FighterState.Status.ACTION:
			_expect.erase(idx)
		elif f.phase() == FighterState.Phase.ACTIVE:
			hit_log[Vector2i(idx, x[1])] = [_sim.tick, x[2]]
			_expect.erase(idx)


## The state of a fighter at their tick `t`: positions interpolated, the rest from the sample before.
func _sample_at(list: Array, t: int, extrapolate := false) -> Array:
	if list.is_empty() or t < 0:
		return []
	var before: Array = list[0]
	var after: Array = []
	var k := list.size() - 1
	while k >= 0 and list[k][0] > t:
		after = list[k]
		k -= 1
	if k >= 0:
		before = list[k]
	var out := before
	if not after.is_empty() and after[0] > before[0] and t > before[0]:
		out = before.duplicate()
		var span: int = after[0] - before[0]
		var at: int = t - before[0]
		out[1] = before[1] + (after[1] - before[1]) * at / span
		out[2] = before[2] + (after[2] - before[2]) * at / span
	elif extrapolate and after.is_empty() and k >= 1 and t > before[0]:
		# A monster the host has not described lately goes on the way it was going.
		var prev: Array = list[k - 1]
		var dt: int = before[0] - prev[0]
		if dt > 0:
			out = before.duplicate()
			var ahead := mini(t - before[0], EXTRAPOLATE_TICKS)
			out[1] = before[1] + (before[1] - prev[1]) * ahead / dt
			out[2] = before[2] + (before[2] - prev[2]) * ahead / dt
	return out


func _adopt(f: FighterState, idx: int, s: Array) -> void:
	if idx >= seats:
		f.dormant = s[8] & 1 == 1
		if f.is_bones() and not f.bones_unique:
			# A pile of bones is the host's: broken there it breaks here, risen there it gets up here (not in the first
			# moments, when the host may not have heard of the blow that made the pile on this screen).
			if s[4] == FighterState.Status.KO:
				if s[8] & 8 == 0:
					f.bones_ticks = 0
					f.bones_hits_left = 0
			elif s[5] > 0 and f.stats.revive_ticks() - f.bones_ticks > mini(BONES_SETTLE_TICKS, f.stats.revive_ticks() / 2):
				_sim._rise(f, idx)
		if s[8] & 4 != 0 and f.status == FighterState.Status.KO and s[4] != FighterState.Status.KO and s[5] > 0:
			# A boss raised this one from the dead (Raise the Fallen): it gets up here too.
			f.raised = true
			_sim._stand_up(f, s[5])
		# A bar never climbs: the lower of what this screen saw and what the host says.
		if s[5] < f.health_milli:
			f.health_milli = s[5]
		f.poise_milli = s[6]
	else:
		f.health_milli = s[5]
	if f.health_milli <= 0 and f.status != FighterState.Status.KO:
		f.health_milli = 0
		_sim._check_ko(f, idx)
		return
	if f.status == FighterState.Status.KO:
		if idx < seats and s[4] != FighterState.Status.KO and f.health_milli > 0:
			# The player got up (a teammate broke their tombstone): so does their picture here.
			_sim._stand_up(f, f.health_milli)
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
