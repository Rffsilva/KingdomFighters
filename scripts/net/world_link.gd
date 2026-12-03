class_name WorldLink
extends RefCounted
## Online mode's side of the network: the people in a shared courtyard. The
## host runs the room and passes on what the others need (a star, so a guest
## never has to reach another guest). Nobody simulates anyone else's
## character for real: every player runs their own character on their own
## screen, and the others are replicas (FighterStats.replica) that press the
## buttons the player pressed, a few ticks late. Every packet also says where
## the player stood after those inputs, and the replica is eased onto it, so
## a lost packet or a crowd pushing never drifts far.
##
## Lobby (ctl, reliable): a guest says hello with its character (H|code); the
## host answers with the guest's id (W|id) and who is already there
## (J|id|x|y|facing|code), and tells the others about the newcomer. Leaving
## is L|id, a changed character U|id|code (U|code from a guest to the host).
## Walking (inp, unordered): every SEND_EVERY ticks a player sends its last
## WINDOW inputs, repeated until sure, with the frame of the first, then
## where it stood (P|start|x|y|facing|i:i:i); the host sends each guest a
## bundle of everybody else's latest (B|entry;entry, entry =
## id,start,x,y,facing,i:i:i). Positions are in sim units.
##
## Duels (the dueling ground): a player standing on a mark says so (Y|mark,
## Y|-1 takes it back); the host keeps who stands on each mark and tells
## everybody (M|id0|id1). With a player on both it picks a seed and starts
## the duel (D|seed|id0|id1, seed unused by the ones watching). The two then
## play a real match (Duel, rollback netcode) whose packets the host passes
## from one to the other (K|packet, on inp), and to everybody else, who
## watch from the stands (V|side|packet, DuelWatcher). The first of them to see it end
## says who won (E|id), and the host tells everybody (E|winner|id0|id1; the
## winner is -1 when no one won). A duelist who leaves loses.
##
## Challenges (the Duel Pit yard, Online): a player standing in the yard asks another standing there for a duel
## (dc|id); the host tells the one asked (dc|from) and, when they accept (da|from|1), puts both on the dueling
## ground's marks, so the duel is the one above. A decline or a player gone is told back (da|id|0, da|id|2). ("c|" is the join called off, below.)
##
## Descents (the gate hall): a player at the Gatekeeper asks the host to go
## down (S|theme|level|monster_level|mode|daily). The host takes everyone
## standing in the hall (`hall`), picks the seed and tells everybody
## (G|seed|theme|level|monster_level|mode|id,id,...); the ones named play the
## dungeon together (PartySession, rollback netcode, DungeonGame) whose
## packets the host passes on to the others of the party (Q|packet, on inp;
## it only reads how many frames each sent). A player who leaves the dungeon
## (O, or a dropped connection) is announced to everybody with the frame their
## inputs end at (O|id|frame). N|id,id,... tells a newcomer who is down there.
## A refused start is F|reason.
##
## Continue dungeons (the game server): a party that went down and was lost (a
## dropped connection, a release of the server) left its dungeon kept on the
## server. `set_saved` tells everybody which can be continued (z|id,theme,level,
## monster_level,mode,name+name;...), a player in the hall asks for one (j|id),
## and the host opens it as a run with four empty seats: the first player is
## seated at the frame it was kept at and handed the game as text by the host
## itself (`kept_game`), the next ones join that run like any other.
##
## Joining a descent in progress: the host keeps every run under way
## (`_runs`, four seats each) and tells everybody which have a free seat
## (Z|run|theme|level|monster_level|mode|free|name,name, Z|run|- when it is
## over). A player in the hall asks to join one (I|run); the host picks the
## seat (the one the character left, else the first free), the frame it
## starts at (a little ahead of every game) and the player whose game is
## handed over, tells everybody (A|run|seat|id|frame|provider) and tells the
## newcomer the run (G, with the frame, the seat and the provider at its end).
## The provider sends the game as text in pieces (T|to|index|count|text, the
## host passes it on as T|index|count|text). The party waits at that frame
## until the newcomer's first packet; with none in time the host calls it off
## (C|run|seat|id).
##
## Direct links (2026-11-13): the players of a party, and two duelists, also open
## a link straight to each other (`mesh`, a PeerMesh; the room only carries the
## few texts that open it: w|to|text from a guest, w|from|text to the other).
## A packet goes straight to every player whose link is healthy, and the host
## still gets it, with the players it must pass it on to, the ones not reached
## straight (q|id,id|packet instead of Q|packet; k|packet for a duel: only the
## stands). So the host keeps counting frames and following the game, a pair
## that can't connect plays through it as before, and a room without `mesh` (an
## older build, a desktop build without WebRTC) is unchanged.
##
## A dedicated host (the game server) is a room with no player of its own:
## `character` is null, there is no player 0, it passes on everybody's state
## and decides marks and duels, and calls `tick_room()` every tick. Guests
## can't tell the difference but for the missing player 0.

## What `ended` says when the connection to the server dropped (not when the
## server sent the player away): Online mode tries to get back in.
const LOST := "The server closed."
const DEEP: DeepConfig = preload("res://data/dungeons/deep_config.tres")

## A player who joined (not this one): read `remotes[id]`.
signal joined(id: int)
signal left(id: int)
## The character of a player changed (the chest).
signal updated(id: int)
## Guest: the host accepted this player, `my_id` is set.
signal welcomed
## The link is over: a message for the player.
signal ended(reason: String)
## Who stands on the dueling ground's marks changed (`marks`).
signal marks_changed
## Another player challenges this one to a duel from the Duel Pit yard.
signal challenged(from: int)
## Player `id` did not take this player's challenge: `result` is CHALLENGE_DECLINED or CHALLENGE_GONE.
signal challenge_answered(id: int, result: int)
## A duel started: its seed and the players (ids of P1 and P2).
signal duel_started(match_seed: int, ids: Array)
## The duel is over: the winner's id (-1 for none) and the players.
signal duel_ended(winner: int, ids: Array)
## The other duelist's packet (the rollback session's).
signal duel_packet(packet: String)
## A duelist's packet (side 0 or 1), for those watching the duel.
signal duel_watch_packet(side: int, packet: String)
## A descent started: its setup ({seed, theme, level, monster_level, mode, daily})
## and the players who go (ids, in party order). Everybody gets it.
signal descent_started(setup: Dictionary, ids: Array)
## The host refused this player's start.
signal descent_refused(reason: String)
## Another player's packet of the descent this player is in.
signal descent_packet(packet: String)
## Another player's datagram of the party netcode where the owner decides (OwnerSession): `from` is the sender's player id,
## `text` what `send_owner_packet` was given (OwnerRoomTransport reads it).
signal owner_packet(from: int, text: String)
## Host (the game server): a packet of a descent passed through, from player
## `from`; the server's referee follows the party's game from these.
signal descent_relayed(from: int, packet: String)
## Host: a guest wrote to the server itself ("R|..." texts, what the room's
## referee takes; the text after "R|").
signal server_asked(id: int, text: String)
## Guest: the server wrote to this player ("R|..." texts; the text after "R|").
signal server_said(text: String)
## Host: a guest says its character was put at a spot of the courtyard
## (`Courtyard.start_point`'s names); the server's courtyard decides.
signal teleport_asked(id: int, spot: String)
## A player left the dungeon: their inputs end at frame `last`.
signal descent_left(id: int, last: int)
## A player joined run `run` in `seat` from frame `frame` on; `provider` is the
## player whose game is handed to them.
signal descent_joined(run: int, seat: int, id: int, frame: int, provider: int)
## The newcomer's join was called off.
signal descent_join_cancelled(run: int, seat: int, id: int)
## A piece of the game this player is being handed.
signal descent_state(index: int, count: int, text: String)
## The runs with a free seat changed (`runs`).
signal runs_changed
## Host (the game server): the first player to continue the kept game `kept`
## (a DungeonSaves entry) opens it as run `run`; the server's referee follows it.
signal descent_resumed(run: int, kept: Dictionary)
## Host (the game server): player `id` asks to close the Kingdom's live dungeon
## at the Gatekeeper (`request_close`).
signal live_close_asked(id: int)

const MAX_PLAYERS := 8
## Ticks between packets (20 a second).
const SEND_EVERY := 3
## Inputs in a packet: a few packets' worth, so a lost one costs nothing.
const WINDOW := 9
## Inputs a replica waits for before it starts, and the most it holds; past
## that it skips ahead to the newest.
const JITTER_TICKS := 4
const MAX_QUEUE := 30
## Ticks of nothing from the sender after which a replica stops walking.
const STARVE_STOP := 12
## Ticks with no packet (30 seconds) after which a player is gone. A hidden
## browser tab stops running the game, so it can't be much shorter.
const TIMEOUT_TICKS := 1800
## The host sends every guest a "~" this often (a second) so a guest alone in
## the room, who gets no positions to hear, doesn't take the quiet for a lost
## connection.
const KEEPALIVE_TICKS := 60
## A player down a dungeon who goes silent this long is dropped: the whole
## party waits for their inputs, so it can't wait as long as the courtyard.
const DESCENT_TIMEOUT_TICKS := 240
## A newcomer joins this many frames ahead of the furthest game, rounded up to
## a multiple of JOIN_ROUND (the games save every third frame).
const JOIN_LEAD_FRAMES := 60
const JOIN_ROUND := 30
## Frames taken off the end of a leaver who sent straight to its party: the
## others may have lost its very last packets, which only the host saw, so its
## inputs end a little earlier, at a frame everybody surely holds. (The host sees
## only one packet in `thin_every` of such a player, so its count is already a few
## frames behind: earlier is the safe side.)
const DIRECT_LEAVE_MARGIN := 8
## Ticks a player keeps sending through the room to one who said it does not hear
## it straight (a link can lose packets one way only); each such packet starts it again.
const UNHEARD_TICKS := 120
## Ticks the host waits for a newcomer's first packet.
const JOIN_TIMEOUT_TICKS := 1500
## Characters of the game text in one message.
const STATE_PIECE := 8000
## Missing inputs filled in with a guess at most, past that the replica jumps.
const MAX_GAP := 30
## A replica further than this (in sim units, 60 pixels) from where it should
## be jumps there; closer, it moves half of the way each tick.
const SNAP_UNITS := 30000
const CHALLENGE_DECLINED := 0
const CHALLENGE_GONE := 2
## Another player, as this side knows them.
class Remote:
	extends RefCounted
	var id: int
	var sheet: CharacterSheet
	var code: String
	## Where they were last seen (sim units), for those who join later.
	var pos := Vector2i.ZERO
	var facing := 0
	## Inputs received and not yet played, and the frame the next one would have.
	var queue: Array[int] = []
	var next_frame := -1
	## Frame of the input played last.
	var applied := -1
	var last_input := 0
	var starved := 0
	var buffering := true
	## Frame -> where they stood after it (Vector3i x, y, facing).
	var checks := {}
	var resync := false
	var silent := 0
	## Their last packet as the host passes it on: "id,start,x,y,facing,i:i:i".
	var entry := ""
	## Host with a courtyard sim: their reported position is off the sim's.
	var diverged := false

	func _init(player_id: int, character: CharacterSheet, character_code: String, at: Vector2i, face: int) -> void:
		id = player_id
		sheet = character
		code = character_code
		pos = at
		facing = face


var transport: HubTransport
## The direct links to the party's players (null: every packet goes through the host).
var mesh: PeerMesh
var is_host: bool
## A host with no player of its own: the game server's room.
var dedicated := false
var my_id := -1
var my_sheet: CharacterSheet
var my_code := ""
## Everybody else, by player id (the host is 0).
var remotes := {}
## Where a newcomer appears (sim units): set by the host.
var spawn := Vector2i.ZERO
## The player id standing on each of the dueling ground's marks, or -1.
var marks: Array[int] = [-1, -1]
## The ids of the two players in the duel under way (P1, P2), or empty.
var duelists: Array[int] = []
## The gate hall (pixels): the host takes whoever stands in it down.
var hall := Rect2i()
## The Survive door's yard (pixels): the host takes whoever stands in it onto the field.
var arena_yard := Rect2i()
## The Duel Pit yard (pixels): challenges are made and taken only inside it.
var pit_yard := Rect2i()
## Host: the challenge each player was given: asked id -> challenger id.
var _challenges := {}
## The Open World gate's spot (pixels): the host takes whoever stands in it out onto the moor together.
var world_yard := Rect2i()
## The Marshal's staging area (pixels): the host takes whoever stands in it out to a siege together (BattleGame).
var siege_yard := Rect2i()
## Host (the game server): builds the siege's kit for the Kingdom, `(requester id, threat) -> {"ok", "kit"} or {"ok": false,
## "error"}`: the soldiers and the castle's effects, sent with the start so every game agrees. Unset: no sieges here.
var siege_kit := Callable()
## The map table in the keep's great hall in pixels (the courtyard's ground): the members standing at it march together
## on a territory (an attack siege, docs/design/realm.md, Friends in an attack).
var map_yard := Rect2i()
## Host (the game server): begins the Kingdom's attack on a territory and builds its kit, `(requester id, territory) ->
## {"ok", "kit", "threat"} or {"ok": false, "error"}` (RealmState.can_attack's reasons). Unset: no attacks here.
var attack_kit := Callable()
## Host (the game server): begins the played defence of the Kingdom's raid in the air and builds its kit, `(requester id)
## -> {"ok", "kit", "threat"} or {"ok": false, "error"}` (no_raid). Unset: no defences here.
var defence_kit := Callable()
## The players who are down a dungeon now, by player id.
var delving := {}
## Host: the room's positions come from a sim (ServerCourtyard), which sets
## `Remote.pos` itself; what a player reports is only compared with it.
var simulated := false
## The runs under way, by run id, as every player knows them: {theme, level,
## monster_level, mode, free (seats a newcomer could take now), names}.
var runs := {}
## The dungeons that can be continued, by save id, as every player knows them:
## {theme, level, monster_level, mode, names}.
var saved_runs := {}
## Host: gives the kept game `id` (a DungeonSaves entry with its text), or {}.
var kept_game := Callable()

var _rules: StatRules
## Host: transport peer -> player id, and guests that haven't said hello (ticks waited).
var _peers := {}
var _waiting := {}
var _next_id := 1
var _frame := 0
var _history: Array[int] = []
var _my_pos := Vector2i.ZERO
var _my_facing := 0
var _host_silent := 0
var _over := false
## Host: the runs under way, by run id: {seats (player id per seat, -1 none),
## names (who last sat in each seat), joining ({id, seat, frame, ticks} while a
## newcomer is on the way in)}; the run each player is in; and the frames of
## input each has sent (where it ends if they leave).
var _runs := {}
var _run_of := {}
var _next_run := 1
## Host: the kit a refusal check just built, for the start that follows.
var _kit := {}
var _frames := {}
## Guest: the others of this player's own descent, and its run.
## Host: the players whose packets go straight to their party (id -> true), and
## the frame each joiner was seated at (id -> frame).
var _straight := {}
var _seated_at := {}
var _party: Array[int] = []
var _my_run := -1
## Guest: with every party member reached straight, only one packet in this many goes
## to the host too. The host needs them only to count the frames a player sent (where a
## leaver ends, where a newcomer sits), not to play: a referee that plays a copy needs 1.
var thin_every := 6
var _thin := 0
## Guest: player id -> the tick until which it is known not to hear this player straight.
var _unheard := {}
## Host: the kept games on offer (what `set_saved` was given).
var _saved_list: Array[Dictionary] = []


## `link` is open already: a host whose room is open, or a guest that is connected.
func _init(link: HubTransport, host: bool, character: CharacterSheet, stat_rules: StatRules) -> void:
	transport = link
	is_host = host
	dedicated = host and character == null
	my_sheet = character
	my_code = character.to_code() if character else ""
	_rules = stat_rules
	transport.message.connect(_on_message)
	if is_host:
		my_id = -1 if dedicated else 0
		transport.peer_joined.connect(_on_peer_joined)
		transport.peer_left.connect(_on_peer_left)
	else:
		transport.closed.connect(func(): _end(LOST))
		transport.send("", "ctl", "H|" + my_code)


func poll() -> void:
	transport.poll()
	if mesh:
		mesh.poll()


## Gives this player direct links to its party (a guest's; the host passes on).
func use_mesh(links: PeerMesh) -> void:
	if is_host:
		return
	mesh = links
	mesh.signal_out.connect(func(to: int, text: String):
		if not _over:
			transport.send("", "ctl", "w|%d|%s" % [to, text]))
	mesh.packet.connect(_on_direct)
	_link_party()


## The players this one holds a direct link with: its party and its duel's other side.
func _link_party() -> void:
	if mesh == null or my_id < 0:
		return
	var ids: Array = _party.duplicate()
	if duelists.size() == 2 and duelists.has(my_id):
		ids.append(duelists[1 - duelists.find(my_id)])
	mesh.set_peers(my_id, ids)


## A packet that came straight from player `from`.
func _on_direct(from: int, text: String) -> void:
	if _over:
		return
	if text.begins_with("O|") and _party.has(from):
		owner_packet.emit(from, text.substr(2))
	elif text.begins_with("Q|") and _party.has(from):
		descent_packet.emit(text.substr(2))
	elif text.begins_with("K|") and duelists.size() == 2 and duelists.has(my_id) and duelists.has(from):
		duel_packet.emit(text.substr(2))


## Guest: whether player `id` said lately that it does not hear this one straight.
func _is_unheard(id: int) -> bool:
	return _frame < int(_unheard.get(id, 0))


## Players in the room, this one included.
func count() -> int:
	return remotes.size() + (0 if dedicated else 1)


## Where this player stands (read by the host for newcomers).
func set_position(pos: Vector2i, facing: int) -> void:
	_my_pos = pos
	_my_facing = facing




## The character of this player changed.
func update_sheet(character: CharacterSheet) -> void:
	my_sheet = character
	my_code = character.to_code()
	if is_host:
		_to_all("U|0|" + my_code)
	else:
		transport.send("", "ctl", "U|" + my_code)


## The players (not this one) standing in the Duel Pit yard, for the challenge card.
func players_in_pit() -> Array[int]:
	var out: Array[int] = []
	for id in remotes:
		if _stands_in(id, pit_yard):
			out.append(id)
	return out


## This player challenges `target` to a duel (both must stand in the Duel Pit yard).
func challenge(target: int) -> void:
	if _over or my_id < 0:
		return
	if is_host:
		_challenge(0, target)
	else:
		transport.send("", "ctl", "dc|%d" % target)


## This player answers the challenge of `from`.
func answer_challenge(from: int, accept: bool) -> void:
	if _over or my_id < 0:
		return
	if is_host:
		_answer_challenge(0, from, accept)
	else:
		transport.send("", "ctl", "da|%d|%d" % [from, 1 if accept else 0])


## The mark this player stands ready on, or -1.
func my_mark() -> int:
	return marks.find(my_id) if my_id >= 0 else -1


## Whether a duel is under way.
func dueling() -> bool:
	return not duelists.is_empty()


## This player stands ready on `mark` (0 or 1), or takes it back with -1.
## The host decides: a taken mark, or a duel under way, changes nothing.
func ready_at(mark: int) -> void:
	if _over:
		return
	if is_host:
		_set_mark(0, mark)
	elif my_id >= 0:
		transport.send("", "ctl", "Y|%d" % mark)


## A packet of this player's duel, for the other duelist.
func send_duel_packet(packet: String) -> void:
	if _over or duelists.size() != 2 or not duelists.has(my_id):
		return
	if is_host:
		_relay_duel(duelists[1 - duelists.find(0)], "K|" + packet)
		_to_watchers(duelists.find(0), packet)
	else:
		var other: int = duelists[1 - duelists.find(my_id)]
		var straight := mesh != null and mesh.send(other, "K|" + packet)
		# The host passes it to the stands only when the other side is reached straight;
		# "x|" says this side does not hear the other straight, so the other answers through the room.
		if not straight:
			transport.send("", "inp", "K|" + packet)
		elif not mesh.healthy(other):
			transport.send("", "inp", "x|" + packet)
		else:
			transport.send("", "inp", ("K|" if _is_unheard(other) else "k|") + packet)


## This player's duel is over: `winner` is a player id, or -1 for no one.
func report_duel(winner: int) -> void:
	if _over or not dueling():
		return
	if is_host:
		_finish_duel(winner)
	else:
		transport.send("", "ctl", "E|%d" % winner)


## Whether player `id` is down a dungeon.
func is_delving(id: int) -> bool:
	return delving.has(id)


## This player asks to go down with whoever stands in the hall: the dungeon
## `theme` (an index of DungeonRun.THEMES) at `level`, the monsters at
## `monster_level`, the retired `mode` int (always 0 on the wire), today's seed or a fresh one.
func request_descent(theme: int, level: int, monster_level: int, mode: int, daily: bool, weekly := false) -> void:
	if _over:
		return
	var setup := {"theme": theme, "level": level, "monster_level": monster_level, "mode": mode, "daily": daily, "weekly": weekly}
	if is_host:
		_start_descent(0, setup)
	elif my_id >= 0:
		transport.send("", "ctl", "S|%d|%d|%d|%d|%d" % [theme, level, monster_level, mode, 2 if weekly else (1 if daily else 0)])


## This player asks the Warden to take the party in the Survive yard onto the
## field: a Survivors party (SurvivorGame), its run seeded by the host.
func request_survivors() -> void:
	request_descent(SurvivorGame.SURVIVOR_KIND, 0, 1, 0, false)


## This player asks the road's gate to take the party standing at it out into the Open World: `region` is
## an index of WorldRun.ALL (WorldGame.REGION_*), the monsters at `monster_level`. The host seeds the outing.
func request_world(region: int, monster_level: int) -> void:
	request_descent(WorldGame.WORLD_KIND, region, monster_level, 0, false)


## This player asks the Marshal to ride out with whoever stands at his map table to defend the Kingdom at `threat`
## (an online siege, BattleGame): the starter takes the middle lane, the others the side lanes.
func request_siege(threat: int) -> void:
	request_descent(BattleGame.SIEGE_KIND, 0, threat, 0, false)


## This player asks the Marshal's map table to march with whoever stands at it on `territory` of the realm map (an
## attack siege). The territory rides at the end of the siege request; older hosts read a defence and refuse it.
func request_attack(territory: int) -> void:
	if _over:
		return
	var setup := {"theme": BattleGame.SIEGE_KIND, "level": 0, "monster_level": 1, "mode": 0, "daily": false, "weekly": false,
		"territory": territory}
	if is_host:
		_start_descent(0, setup)
	elif my_id >= 0:
		transport.send("", "ctl", "S|%d|0|1|0|0|%d" % [BattleGame.SIEGE_KIND, territory])


## This player asks the map table to ride out with whoever stands at it and play the defence of the raid in the air
## (docs/design/realm.md, step 2). The 8th field of the siege request is 1; older hosts read a plain defence.
func request_defence() -> void:
	if _over:
		return
	var setup := {"theme": BattleGame.SIEGE_KIND, "level": 0, "monster_level": 1, "mode": 0, "daily": false, "weekly": false,
		"defend": true}
	if is_host:
		_start_descent(0, setup)
	elif my_id >= 0:
		transport.send("", "ctl", "S|%d|0|1|0|0|-1|1" % BattleGame.SIEGE_KIND)


## This player asks to join run `run` (one of `runs`) in progress.
func request_join(run: int) -> void:
	if _over:
		return
	if is_host:
		_join_run(0, run)
	elif my_id >= 0:
		transport.send("", "ctl", "I|%d" % run)


## This player asks to continue the kept dungeon `id` (one of `saved_runs`).
func request_resume(id: int) -> void:
	if _over:
		return
	if is_host:
		_resume_saved(0, id)
	elif my_id >= 0:
		transport.send("", "ctl", "j|%d" % id)


## This player asks to close the live dungeon (its unopened chests are paid to
## their players' Armories); the answer comes as a refusal-style notice.
func request_close() -> void:
	if _over:
		return
	if is_host:
		live_close_asked.emit(0)
	elif my_id >= 0:
		transport.send("", "ctl", "X")


## Host: tells player `id` something about their request (shown like a refusal).
func notice(id: int, text: String) -> void:
	if id == 0:
		descent_refused.emit(text)
		return
	var peer := _peer_of(id)
	if peer != "":
		transport.send(peer, "ctl", "F|" + text)


## Whether a dungeon is live in this room: a party down there, or a kept one.
func live_dungeon() -> bool:
	return runs.values().any(func(r): return not is_party_theme(int(r.theme))) \
			or saved_runs.values().any(func(r): return not is_party_theme(int(r.theme)))


## Host: the dungeons that can be continued now (DungeonSaves.listing: {id,
## theme, level, monster_level, mode, names}); tells everybody.
func set_saved(list: Array[Dictionary]) -> void:
	_saved_list = list
	var text := _saved_text()
	_to_all(text)
	_note_saved(text)


## The kept dungeons nobody has continued yet, by save id.
func continuable() -> Array[int]:
	return _continuable(false)


## The kept Survivors run, if any (same list).
func continuable_arena() -> Array[int]:
	return _continuable(true)


func _continuable(arena: bool) -> Array[int]:
	var out: Array[int] = []
	for id in saved_runs:
		if is_party_theme(int(saved_runs[id].theme)) == arena:
			out.append(id)
	out.sort()
	return out


## The dungeon runs a player standing in the hall could join now, oldest first.
func joinable_runs() -> Array[int]:
	return _joinable(false)


## The Open World outings a player standing at the Open World gate could join now, oldest first.
func joinable_world_runs() -> Array[int]:
	var out: Array[int] = []
	for run in runs:
		if runs[run].free > 0 and int(runs[run].theme) == WorldGame.WORLD_KIND:
			out.append(run)
	out.sort()
	return out


## The Survivors runs a player standing in the Survive yard could join now, oldest first.
func joinable_arena_runs() -> Array[int]:
	return _joinable(true)


func _joinable(arena: bool) -> Array[int]:
	var out: Array[int] = []
	for run in runs:
		if runs[run].free > 0 and is_party_theme(int(runs[run].theme)) == arena and int(runs[run].theme) != WorldGame.WORLD_KIND:
			out.append(run)
	out.sort()
	return out


## The provider of a descent hands the game to player `to`, as pieces of text.
func send_descent_state(to: int, text: String) -> void:
	if _over:
		return
	var pieces: Array[String] = []
	for at in range(0, maxi(text.length(), 1), STATE_PIECE):
		pieces.append(text.substr(at, STATE_PIECE))
	for k in pieces.size():
		if is_host:
			_pass_state(to, k, pieces.size(), pieces[k])
		else:
			transport.send("", "ctl", "t|%d|%d|%d|%s" % [to, k, pieces.size(), pieces[k]])


## Guest: writes to the game server itself (the referee of the descent, the
## character slot played): the host reads it as `server_asked`.
func ask_server(text: String) -> void:
	if not _over and not is_host and my_id >= 0:
		transport.send("", "ctl", "R|" + text)


## Guest: this player's character was put at the spot `name` (a door, the
## courtyard starting again after a menu): the server's courtyard follows if
## the player stood where that is allowed.
func ask_teleport(name: String) -> void:
	if not _over and not is_host and my_id >= 0:
		transport.send("", "ctl", "T|" + name)


## Host: writes to player `id` as the server (`server_said` there).
func tell(id: int, text: String) -> void:
	var peer := _peer_of(id)
	if peer != "":
		transport.send(peer, "ctl", "R|" + text)


## A packet of this player's descent, for the others of the party.
func send_descent_packet(packet: String) -> void:
	if _over or not delving.has(my_id):
		return
	if is_host:
		_relay_descent(my_id, "Q|" + packet)
	elif mesh == null or not mesh.ever_open:
		transport.send("", "inp", "Q|" + packet)
	else:
		# Straight to whoever is reached; the host follows the game and passes it to the rest.
		# `deaf`: this player does not hear them; `asked`: they said they do not hear this player.
		var deaf: Array[String] = []
		var asked: Array[String] = []
		for id in _party:
			if not delving.has(id):
				continue
			mesh.send(id, "Q|" + packet)
			if not mesh.healthy(id):
				deaf.append(str(id))
			elif _is_unheard(id):
				asked.append(str(id))
		if deaf.is_empty() and asked.is_empty():
			_thin += 1
			if (_thin - 1) % maxi(thin_every, 1) != 0:
				return
		else:
			_thin = 0
		transport.send("", "inp", "q|%s%s|%s" % [",".join(deaf), "/" + ",".join(asked) if not asked.is_empty() else "", packet])


## A datagram of OwnerSession for player `to` of this player's own descent. `reliable`: the ordered, resent channel
## of the room (the game as text for a newcomer, a leaver's goodbye); otherwise it goes straight to `to` when their
## direct link is healthy (`direct`), else through the room's unordered channel. The direct links have one kind only,
## unordered and never resent: OwnerSession resends its own events.
func send_owner_packet(to: int, text: String, reliable := false, direct := true) -> void:
	if _over or to == my_id or not delving.has(my_id):
		return
	if is_host:
		_pass_owner(my_id, to, text, reliable)
		return
	if direct and not reliable and mesh != null and mesh.healthy(to) and mesh.send(to, "O|" + text):
		return
	transport.send("", "ctl" if reliable else "inp", "o|%d|%s" % [to, text])


## Host: an owner datagram of player `from` for player `to` (this one, or one of the room's).
func _pass_owner(from: int, to: int, text: String, reliable: bool) -> void:
	if to == my_id and not dedicated:
		owner_packet.emit(from, text)
		return
	var peer := _peer_of(to)
	if peer != "":
		transport.send(peer, "ctl" if reliable else "inp", "o|%d|%s" % [from, text])


## Host: a guest's owner datagram, passed on only inside one run. The newcomer's first packet means they are in.
func _relay_owner(from: int, text: String, reliable: bool) -> void:
	var o := text.split("|", true, 2)
	if o.size() < 3 or not _run_of.has(from) or not delving.has(from):
		return
	var to := int(o[1])
	var run: int = _run_of[from]
	if not delving.has(to) or int(_run_of.get(to, -1)) != run:
		return
	var joining: Dictionary = _runs[run].joining
	if not joining.is_empty() and joining.id == from:
		_runs[run].joining = {}
		_announce_run(run)
	_pass_owner(from, to, o[2], reliable)


## This player leaves the dungeon (done, or giving up): the party plays on.
func leave_descent() -> void:
	if _over or not delving.has(my_id):
		return
	if is_host:
		_leave_descent(my_id)
	else:
		delving.erase(my_id)
		_party.clear()
		_my_run = -1
		_link_party()
		transport.send("", "ctl", "O")


func close() -> void:
	_over = true
	if mesh:
		mesh.close()
	if is_host:
		for peer in _peers:
			transport.send(peer, "ctl", "X|The host closed the server.")
	transport.close()


# --- Every tick ---

## A dedicated host's tick: passes on everybody's state and times players out.
func tick_room() -> void:
	if _over:
		return
	_frame += 1
	if _frame % SEND_EVERY == 0:
		_send_state()
	_watch()


## Once per physics tick, after the sim stepped: `input` is what this
## player's character was given (NetInput.pack), `pos` and `facing` where it
## stands now.
func tick(input: int, pos: Vector2i, facing: int) -> void:
	if _over:
		return
	_my_pos = pos
	_my_facing = facing
	_history.append(input)
	if _history.size() > WINDOW:
		_history.pop_front()
	_frame += 1
	if _frame % SEND_EVERY == 0 and (is_host or my_id >= 0):
		_send_state()
	_watch()


## A tick with nothing pressed, standing where the player last was: the
## dungeon scene keeps the room's link alive with it.
func idle_tick() -> void:
	tick(0, _my_pos, _my_facing)


## Lets go of everybody listening to this link (a scene that is going away);
## the next scene connects its own.
func release_listeners() -> void:
	for sig in get_signal_list():
		for c in get_signal_connection_list(sig.name):
			c.signal.disconnect(c.callable)


## "start,x,y,facing,i:i:i": this player's last inputs and where it stands.
func _state_fields() -> String:
	return "%d,%d,%d,%d,%s" % [_frame - _history.size(), _my_pos.x, _my_pos.y, _my_facing, _inputs_text(_history)]


static func _inputs_text(values: Array) -> String:
	var parts := PackedStringArray()
	for v in values:
		parts.append(str(v))
	return ":".join(parts)


func _send_state() -> void:
	if not is_host:
		transport.send("", "inp", "P|" + _state_fields().replace(",", "|"))
		return
	var mine := "" if dedicated else "0," + _state_fields()
	for peer in _peers:
		var entries: Array[String] = []
		if mine != "":
			entries.append(mine)
		for id in remotes:
			if id != _peers[peer] and remotes[id].entry != "":
				entries.append(remotes[id].entry)
		if not entries.is_empty():
			transport.send(peer, "inp", "B|" + ";".join(entries))


func _watch() -> void:
	if is_host:
		if _frame % KEEPALIVE_TICKS == 0:
			for peer in _peers:
				transport.send(peer, "ctl", "~")
		for id in remotes.keys():
			var r: Remote = remotes[id]
			r.silent += 1
			if r.silent > (DESCENT_TIMEOUT_TICKS if delving.has(id) else TIMEOUT_TICKS):
				_drop(_peer_of(id))
		for run in _runs.keys():
			var joining: Dictionary = _runs[run].joining
			if not joining.is_empty():
				joining.ticks += 1
				if joining.ticks > JOIN_TIMEOUT_TICKS:
					_cancel_join(run)
		for peer in _waiting.keys():
			_waiting[peer] += 1
			if _waiting[peer] > TIMEOUT_TICKS:
				_waiting.erase(peer)
				transport.kick(peer)
	else:
		_host_silent += 1
		if _host_silent > TIMEOUT_TICKS:
			_end("Lost the connection to the server.")


# --- What the replicas play ---

## The input replica `id` presses this tick (NetInput.pack): the next one
## received, or a guess while nothing arrives.
func pull_input(id: int) -> int:
	var r: Remote = remotes.get(id)
	if r == null:
		return 0
	if r.buffering:
		if r.queue.size() < JITTER_TICKS:
			return 0
		r.buffering = false
	if r.queue.is_empty():
		r.starved += 1
		r.buffering = r.starved > STARVE_STOP
		return NetInput.predict(r.last_input) if r.starved <= STARVE_STOP else 0
	r.starved = 0
	r.last_input = r.queue.pop_front()
	r.applied = r.next_frame - r.queue.size() - 1
	return r.last_input


## Where replica `id` should stand after the input just pulled, as
## {pos: Vector2i, facing: int, snap: bool}, or null when nothing is known for
## that frame.
func take_correction(id: int) -> Variant:
	var r: Remote = remotes.get(id)
	if r == null:
		return null
	var found: Variant = null
	if r.checks.has(r.applied):
		var c: Vector3i = r.checks[r.applied]
		found = {"pos": Vector2i(c.x, c.y), "facing": c.z, "snap": r.resync}
		r.resync = false
	for frame in r.checks.keys():
		if frame <= r.applied:
			r.checks.erase(frame)
	return found


# --- Receiving ---

func _on_message(peer: String, channel: String, text: String) -> void:
	if _over:
		return
	if is_host:
		_host_gets(peer, channel, text)
	else:
		_guest_gets(channel, text)


func _host_gets(peer: String, channel: String, text: String) -> void:
	if channel == "ctl" and text.begins_with("H|"):
		_hello(peer, text.substr(2))
		return
	var id: int = _peers.get(peer, -1)
	if id < 0:
		return
	var r: Remote = remotes[id]
	r.silent = 0
	if text.begins_with("o|"):
		_relay_owner(id, text, channel == "ctl")
	elif channel == "ctl" and text.begins_with("U|"):
		_change(id, text.substr(2))
		_to_all("U|%d|%s" % [id, text.substr(2)], id)
	elif channel == "ctl" and text.begins_with("Y|"):
		_set_mark(id, int(text.substr(2)))
	elif channel == "ctl" and text.begins_with("dc|"):
		_challenge(id, int(text.substr(3)))
	elif channel == "ctl" and text.begins_with("da|"):
		var a := text.split("|")
		if a.size() >= 3:
			_answer_challenge(id, int(a[1]), a[2] == "1")
	elif channel == "ctl" and text.begins_with("S|"):
		var f := text.split("|")
		if f.size() >= 6:
			var asked := {"theme": int(f[1]), "level": int(f[2]), "monster_level": int(f[3]),
				"mode": int(f[4]), "daily": f[5] == "1", "weekly": f[5] == "2"}
			if f.size() >= 7 and int(f[6]) >= 0:
				asked["territory"] = int(f[6])
			if f.size() >= 8 and int(f[7]) == 1:
				asked["defend"] = true
			_start_descent(id, asked)
	elif channel == "ctl" and text.begins_with("I|"):
		_join_run(id, int(text.substr(2)))
	elif channel == "ctl" and text == "X":
		live_close_asked.emit(id)
	elif channel == "ctl" and text.begins_with("j|"):
		_resume_saved(id, int(text.substr(2)))
	elif channel == "ctl" and text.begins_with("t|"):
		var t := text.split("|", true, 4)
		if t.size() == 5:
			_pass_state(int(t[1]), int(t[2]), int(t[3]), t[4])
	elif channel == "ctl" and text == "O":
		_leave_descent(id)
	elif channel == "ctl" and text.begins_with("R|"):
		server_asked.emit(id, text.substr(2))
	elif channel == "ctl" and text.begins_with("T|"):
		teleport_asked.emit(id, text.substr(2))
	elif channel == "inp" and text.begins_with("Q|"):
		_relay_descent(id, text)
	elif channel == "inp" and text.begins_with("q|"):
		var q := text.split("|", true, 2)
		if q.size() == 3:
			_straight[id] = true
			var lists := q[1].split("/")
			# Those the sender does not hear are told so ("n|"): they answer through the room.
			var deaf := _ids_of(lists[0])
			_relay_descent(id, "Q|" + q[2], deaf + (_ids_of(lists[1]) if lists.size() > 1 else ([] as Array[int])), deaf)
	elif channel == "ctl" and text.begins_with("w|"):
		var w := text.split("|", true, 2)
		# Only between two players of one run, or the two of a duel.
		if w.size() == 3 and _may_link(id, int(w[1])):
			transport.send(_peer_of(int(w[1])), "ctl", "w|%d|%s" % [id, w[2]])
	elif channel == "inp" and text.begins_with("k|"):
		if duelists.size() == 2 and duelists.has(id):
			_to_watchers(duelists.find(id), text.substr(2))
	elif channel == "ctl" and text.begins_with("E|"):
		if duelists.has(id):
			_finish_duel(int(text.substr(2)))
	elif channel == "inp" and text.begins_with("x|"):
		if duelists.size() == 2 and duelists.has(id):
			var other: int = duelists[1 - duelists.find(id)]
			_relay_duel(other, ("K|" if other == 0 else "m|") + text.substr(2))
			_to_watchers(duelists.find(id), text.substr(2))
	elif channel == "inp" and text.begins_with("K|"):
		if duelists.size() == 2 and duelists.has(id):
			_relay_duel(duelists[1 - duelists.find(id)], text)
			_to_watchers(duelists.find(id), text.substr(2))
	elif channel == "inp" and text.begins_with("P|"):
		var parts := text.split("|")
		if parts.size() >= 6:
			r.entry = "%d,%s,%s,%s,%s,%s" % [id, parts[1], parts[2], parts[3], parts[4], parts[5]]
			_ingest(r, int(parts[1]), parts[5], Vector2i(int(parts[2]), int(parts[3])), int(parts[4]))
			if simulated and r.diverged:
				r.entry = "%d,%s,%d,%d,%d,%s" % [id, parts[1], r.pos.x, r.pos.y, r.facing, parts[5]]


func _guest_gets(channel: String, text: String) -> void:
	_host_silent = 0
	if text.begins_with("o|"):
		var o := text.split("|", true, 2)
		if o.size() == 3:
			owner_packet.emit(int(o[1]), o[2])
		return
	if channel == "inp":
		if text.begins_with("K|"):
			duel_packet.emit(text.substr(2))
		elif text.begins_with("Q|"):
			descent_packet.emit(text.substr(2))
		elif text.begins_with("n|"):
			# A party packet from a player who does not hear this one straight.
			var n := text.split("|", true, 2)
			if n.size() == 3:
				_unheard[int(n[1])] = _frame + UNHEARD_TICKS
				descent_packet.emit(n[2])
		elif text.begins_with("m|"):
			# The same in a duel.
			if duelists.size() == 2 and duelists.has(my_id):
				_unheard[duelists[1 - duelists.find(my_id)]] = _frame + UNHEARD_TICKS
			duel_packet.emit(text.substr(2))
		elif text.begins_with("V|"):
			var v := text.split("|", true, 2)
			if v.size() == 3:
				duel_watch_packet.emit(int(v[1]), v[2])
		elif text.begins_with("B|"):
			for entry in text.substr(2).split(";"):
				var f := entry.split(",")
				if f.size() >= 6 and remotes.has(int(f[0])):
					_ingest(remotes[int(f[0])], int(f[1]), f[5], Vector2i(int(f[2]), int(f[3])), int(f[4]))
		return
	var parts := text.split("|", true, 5)
	match parts[0]:
		"~":
			pass
		"R":
			server_said.emit(text.substr(2))
		"M":
			if parts.size() >= 3:
				marks = [int(parts[1]), int(parts[2])]
				marks_changed.emit()
		"dc":
			if parts.size() >= 2:
				challenged.emit(int(parts[1]))
		"da":
			if parts.size() >= 3:
				challenge_answered.emit(int(parts[1]), int(parts[2]))
		"D":
			if parts.size() >= 4:
				marks = [-1, -1]
				duelists = [int(parts[2]), int(parts[3])]
				_link_party()
				marks_changed.emit()
				# A seed of -1: the duel began before this player came in.
				if int(parts[1]) >= 0:
					duel_started.emit(int(parts[1]), duelists)
		"E":
			if parts.size() >= 4 and dueling():
				duelists = []
				_link_party()
				duel_ended.emit(int(parts[1]), [int(parts[2]), int(parts[3])])
		"G":
			var g := text.split("|")
			if g.size() >= 7:
				var setup := {"seed": int(g[1]), "theme": int(g[2]), "level": int(g[3]),
					"monster_level": int(g[4]), "mode": int(g[5]), "daily": false,
					"run": 0, "made_for": 0, "join_frame": -1, "seat": -1, "provider": -1}
				if g.size() >= 12:
					setup.run = int(g[7])
					setup.made_for = int(g[8])
					setup.join_frame = int(g[9])
					setup.seat = int(g[10])
					setup.provider = int(g[11])
				if g.size() >= 13 and int(setup.theme) == BattleGame.SIEGE_KIND:
					var kit: Variant = JSON.parse_string(Marshalls.base64_to_utf8(g[12]))
					setup["kit"] = kit if kit is Dictionary else {}
				var ids := _ids_of(g[6])
				if ids.has(my_id):
					_my_run = int(setup.run)
					_party.clear()
					for id in ids:
						if id >= 0 and id != my_id:
							_party.append(id)
					_link_party()
				_note_descent(setup, ids)
		"A":
			var a := text.split("|")
			if a.size() >= 6:
				delving[int(a[3])] = true
				if int(a[1]) == _my_run and delving.has(my_id) and int(a[3]) != my_id and not _party.has(int(a[3])):
					_party.append(int(a[3]))
					_link_party()
				descent_joined.emit(int(a[1]), int(a[2]), int(a[3]), int(a[4]), int(a[5]))
		"c":
			var c := text.split("|")
			if c.size() >= 4:
				delving.erase(int(c[3]))
				_unlink(int(c[3]))
				descent_join_cancelled.emit(int(c[1]), int(c[2]), int(c[3]))
		"t":
			var t := text.split("|", true, 3)
			if t.size() == 4:
				descent_state.emit(int(t[1]), int(t[2]), t[3])
		"Z":
			_note_run(text)
		"z":
			_note_saved(text)
		"F":
			descent_refused.emit(parts[1] if parts.size() > 1 else "")
		"O":
			if parts.size() >= 3:
				_unlink(int(parts[1]))
				_note_left(int(parts[1]), int(parts[2]))
		"w":
			var w := text.split("|", true, 2)
			if w.size() == 3 and mesh:
				mesh.take_signal(int(w[1]), w[2])
		"N":
			delving.clear()
			if parts.size() > 1:
				for id in _ids_of(parts[1]):
					delving[id] = true
		"W":
			my_id = int(parts[1])
			_link_party()
			welcomed.emit()
		"J":
			if parts.size() == 6 and int(parts[1]) != my_id:
				_add(int(parts[1]), parts[5], Vector2i(int(parts[2]), int(parts[3])), int(parts[4]))
		"L":
			_remove(int(parts[1]))
		"U":
			if parts.size() >= 3:
				_change(int(parts[1]), text.substr(text.find("|", 2) + 1))
		"X":
			_end(parts[1] if parts.size() > 1 else "The server closed.")


func _ingest(r: Remote, start: int, values: String, pos: Vector2i, facing: int) -> void:
	var inputs := values.split(":")
	var end := start + inputs.size()
	if not simulated:
		r.pos = pos
		r.facing = facing
	if r.next_frame < 0:
		r.next_frame = start
		r.applied = start - 1
	elif start > r.next_frame:
		# Frames got lost beyond what the packet repeats: guess them, or
		# jump when it's too many.
		var gap := start - r.next_frame
		if gap > MAX_GAP:
			r.queue.clear()
			r.applied = start - 1
			r.resync = true
		else:
			for k in gap:
				r.queue.append(NetInput.predict(r.queue.back() if not r.queue.is_empty() else r.last_input))
		r.next_frame = start
	for k in inputs.size():
		if start + k >= r.next_frame:
			r.queue.append(int(inputs[k]))
			r.next_frame = start + k + 1
	if r.queue.size() > MAX_QUEUE:
		r.queue = r.queue.slice(r.queue.size() - JITTER_TICKS)
		r.applied = r.next_frame - r.queue.size() - 1
		# Skipping ahead is eased onto, not jumped: a screen at a low frame
		# rate gets its inputs in bunches and would otherwise leap.
	# Where they stood after their newest input, if it's still to be played.
	if end - 1 > r.applied and end <= r.next_frame:
		r.checks[end - 1] = Vector3i(pos.x, pos.y, facing)
	while r.checks.size() > 12:
		r.checks.erase(r.checks.keys().min())


# --- The room ---

func _hello(peer: String, code: String) -> void:
	if _peers.has(peer):
		return
	_waiting.erase(peer)
	var sheet := CharacterSheet.from_code(code, _rules)
	if sheet == null:
		transport.kick(peer)
		return
	if count() >= MAX_PLAYERS:
		transport.send(peer, "ctl", "X|The server is full.")
		transport.kick(peer)
		return
	var id := _next_id
	_next_id += 1
	_peers[peer] = id
	transport.send(peer, "ctl", "W|%d" % id)
	if not dedicated:
		transport.send(peer, "ctl", "J|0|%d|%d|%d|%s" % [_my_pos.x, _my_pos.y, _my_facing, my_code])
	for other in remotes:
		var o: Remote = remotes[other]
		transport.send(peer, "ctl", "J|%d|%d|%d|%d|%s" % [other, o.pos.x, o.pos.y, o.facing, o.code])
	transport.send(peer, "ctl", "M|%d|%d" % [marks[0], marks[1]])
	if dueling():
		transport.send(peer, "ctl", "D|-1|%d|%d" % [duelists[0], duelists[1]])
	if not delving.is_empty():
		transport.send(peer, "ctl", "N|" + ",".join(PackedStringArray(delving.keys().map(str))))
	for run in _runs:
		transport.send(peer, "ctl", _run_text(run))
	if not _saved_list.is_empty():
		transport.send(peer, "ctl", _saved_text())
	_to_all("J|%d|%d|%d|0|%s" % [id, spawn.x, spawn.y, code], id)
	remotes[id] = Remote.new(id, sheet, code, spawn, 0)
	joined.emit(id)


func _on_peer_joined(peer: String) -> void:
	_waiting[peer] = 0


func _on_peer_left(peer: String) -> void:
	_waiting.erase(peer)
	_drop(peer)


## Host: the transport peer of player `id`, or "".
func peer_of(id: int) -> String:
	return _peer_of(id)


## Host: the player id of a transport peer, or -1.
func player_of(peer: String) -> int:
	return int(_peers.get(peer, -1))


func _peer_of(id: int) -> String:
	for peer in _peers:
		if _peers[peer] == id:
			return peer
	return ""


## Host: a guest is gone (left or went quiet).
func _drop(peer: String) -> void:
	if not _peers.has(peer):
		return
	var id: int = _peers[peer]
	_peers.erase(peer)
	transport.kick(peer)
	_remove(id)
	_to_all("L|%d" % id)
	_forget_in_duels(id)
	_leave_descent(id)


## Host: player `id` stands ready on `mark` (-1 takes it back). Once both
## marks are taken the duel starts.
func _set_mark(id: int, mark: int) -> void:
	if dueling():
		return
	var changed := false
	for m in marks.size():
		if marks[m] == id and m != mark:
			marks[m] = -1
			changed = true
	if mark >= 0 and mark < marks.size() and marks[mark] == -1:
		marks[mark] = id
		changed = true
	if not changed:
		return
	if marks[0] >= 0 and marks[1] >= 0:
		var match_seed := randi()
		duelists = [marks[0], marks[1]]
		marks = [-1, -1]
		_to_all("D|%d|%d|%d" % [match_seed, duelists[0], duelists[1]])
		marks_changed.emit()
		duel_started.emit(match_seed, duelists)
		return
	_to_all("M|%d|%d" % [marks[0], marks[1]])
	marks_changed.emit()


## Host: player `from` asks `target` for a duel. Both stand in the pit yard and no duel is under way, else the
## challenger hears it is not possible. One challenge stands for each player asked.
func _challenge(from: int, target: int) -> void:
	if from == target or dueling() or not _stands_in(from, pit_yard) or not _stands_in(target, pit_yard):
		_tell(from, target, CHALLENGE_GONE)
		return
	_challenges[target] = from
	if target == 0:
		challenged.emit(from)
	else:
		_send_id(target, "dc|%d" % from)


## Host: `who` answers the challenge of `from`. Accepting puts both on the dueling ground's marks, which starts
## the ordinary duel (a mark someone else stood on is cleared).
func _answer_challenge(who: int, from: int, accept: bool) -> void:
	if _challenges.get(who, -2) != from:
		return
	_challenges.erase(who)
	if not accept:
		_tell(from, who, CHALLENGE_DECLINED)
		return
	if dueling() or not _stands_in(from, pit_yard) or not _stands_in(who, pit_yard):
		_tell(from, who, CHALLENGE_GONE)
		return
	if marks[0] >= 0 or marks[1] >= 0:
		marks = [-1, -1]
		_to_all("M|-1|-1")
		marks_changed.emit()
	_set_mark(from, 0)
	_set_mark(who, 1)


## Host: tells player `to` that player `about` did not take their challenge (`result`).
func _tell(to: int, about: int, result: int) -> void:
	if to == 0:
		challenge_answered.emit(about, result)
	else:
		_send_id(to, "da|%d|%d" % [about, result])


func _send_id(id: int, text: String) -> void:
	for peer in _peers:
		if _peers[peer] == id:
			transport.send(peer, "ctl", text)


## Host: the duel is over, `winner` is a duelist or -1.
func _finish_duel(winner: int) -> void:
	if not dueling():
		return
	var ids := duelists
	duelists = []
	if not ids.has(winner):
		winner = -1
	_to_all("E|%d|%d|%d" % [winner, ids[0], ids[1]])
	duel_ended.emit(winner, ids)


## Host: a player is gone; they leave their mark, or lose their duel.
func _forget_in_duels(id: int) -> void:
	_challenges.erase(id)
	for asked in _challenges.keys():
		if _challenges[asked] == id:
			_challenges.erase(asked)
	if duelists.has(id):
		_finish_duel(duelists[1 - duelists.find(id)])
	elif marks.has(id):
		_set_mark(id, -1)


## Host: a duel packet to duelist `to` (host-side, `text` is "K|packet").
func _relay_duel(to: int, text: String) -> void:
	if to == 0:
		duel_packet.emit(text.substr(2))
	else:
		var peer := _peer_of(to)
		if peer != "":
			transport.send(peer, "inp", text)


## Host: a duelist's packet to everybody who isn't in the duel.
func _to_watchers(side: int, packet: String) -> void:
	for peer in _peers:
		if not duelists.has(_peers[peer]):
			transport.send(peer, "inp", "V|%d|%s" % [side, packet])
	if not duelists.has(my_id):
		duel_watch_packet.emit(side, packet)


# --- Descents ---

func _ids_of(text: String) -> Array[int]:
	var out: Array[int] = []
	for part in text.split(",", false):
		out.append(int(part))
	return out


## Host: whether player `id` stands in `area` (pixels).
func _stands_in(id: int, area: Rect2i) -> bool:
	var at := _my_pos
	if id != 0:
		if not remotes.has(id):
			return false
		at = remotes[id].pos
	return area.has_point(at / CombatSim.UNITS_PER_PX)


func _stands_in_hall(id: int) -> bool:
	return _stands_in(id, hall)


## Whether a run's setup is a Survivors party (its `theme` is SurvivorGame.SURVIVOR_KIND)
## and not a dungeon.
static func is_survivor_setup(setup: Dictionary) -> bool:
	return is_party_theme(int(setup.get("theme", 0)))


## Whether a run's setup is an Open World outing (its `theme` is WorldGame.WORLD_KIND).
static func is_world_setup(setup: Dictionary) -> bool:
	return int(setup.get("theme", 0)) == WorldGame.WORLD_KIND


## Whether a siege's setup is an attack on a territory of the realm map (it names one).
static func is_attack_setup(setup: Dictionary) -> bool:
	return is_siege_setup(setup) and int(setup.get("territory", -1)) >= 0


const DEFENCE_REFUSALS := {"no_raid": "No raid is in the air, or it has landed."}


## Whether a siege's setup is the defence of a raid on the realm map (its `defend` is set).
static func is_defence_setup(setup: Dictionary) -> bool:
	return is_siege_setup(setup) and bool(setup.get("defend", false)) and int(setup.get("territory", -1)) < 0


## Why an attack on the realm map was refused, by RealmState.can_attack's reason.
const ATTACK_REFUSALS := {"own": "That land is yours already.", "attacking": "A fight is on already.",
	"not_adjacent": "Too far: take land beside yours.", "limit": "Land limit reached: raise the Keep."}


## Whether a run's setup is an online siege (its `theme` is BattleGame.SIEGE_KIND).
static func is_siege_setup(setup: Dictionary) -> bool:
	return int(setup.get("theme", 0)) == BattleGame.SIEGE_KIND


## Whether a run's `theme` is a Survivors party, the game of the Survive yard and
## its slot (a dungeon's is an index of DungeonRun.THEMES).
static func is_party_theme(theme: int) -> bool:
	return theme == SurvivorGame.SURVIVOR_KIND


## Host: `requester` asks to go down. The party is everyone in the hall who
## isn't down a dungeon already.
func _start_descent(requester: int, setup: Dictionary) -> void:
	var refusal := _refusal(requester, setup)
	var ids: Array[int] = []
	if refusal == "":
		var everyone: Array[int] = []
		if not dedicated:
			everyone.append(0)
		var others: Array = remotes.keys()
		others.sort()
		for id in others:
			everyone.append(id)
		var arena := is_survivor_setup(setup)
		var world := is_world_setup(setup)
		var siege := is_siege_setup(setup)
		var attack := is_attack_setup(setup) or is_defence_setup(setup)
		var yard: Rect2i = map_yard if attack else (siege_yard if siege else (world_yard if world else (arena_yard if arena else hall)))
		for id in everyone:
			if not delving.has(id) and _stands_in(id, yard):
				ids.append(id)
		if siege and ids.has(requester):
			# The one who pressed Defend takes the middle lane: seat 0.
			ids.erase(requester)
			ids.push_front(requester)
		if not arena and not world and not siege:
			refusal = _deep_refusal(setup, ids)
		var most: int = BattleGame.SEATS if siege else DungeonRun.MAX_PARTY
		if ids.size() > most:
			refusal = "%s takes %d at most: %d are standing at the %s." % [
				"A siege" if siege else ("The Open World" if world else ("The Survive field" if arena else "A dungeon")), most, ids.size(),
				"map table" if siege else ("gate" if world else ("yard" if arena else "hall"))]
	if refusal == "" and is_attack_setup(setup):
		# The Kingdom's one attack is locked only now, when the party is known to be fit to march.
		var made: Dictionary = attack_kit.call(requester, int(setup.territory))
		if made.get("ok", false):
			_kit = made.kit
			setup.monster_level = int(made.threat)
		else:
			refusal = ATTACK_REFUSALS.get(str(made.get("error", "")), "The Marshal cannot march now.")
	if refusal == "" and is_defence_setup(setup):
		# The raid in the air is locked only now, when the party is known to be fit to ride out.
		var held: Dictionary = defence_kit.call(requester)
		if held.get("ok", false):
			_kit = held.kit
			setup.monster_level = int(held.threat)
		else:
			refusal = DEFENCE_REFUSALS.get(str(held.get("error", "")), "The Marshal cannot ride out now.")
	if refusal != "":
		if requester == 0:
			descent_refused.emit(refusal)
		else:
			var peer := _peer_of(requester)
			if peer != "":
				transport.send(peer, "ctl", "F|" + refusal)
		return
	setup.seed = DungeonRun.todays_seed() if setup.daily and not is_survivor_setup(setup) else DungeonRun.random_seed()
	if bool(setup.get("weekly", false)) and DEEP.depth_of(int(setup.monster_level)) == DEEP.weekly_depth:
		# This week's Depth: the week's seed, by this host's clock (the server's in an Online Kingdom).
		setup.seed = DEEP.weekly_seed(DeepRules.this_week())
	if is_siege_setup(setup):
		setup["kit"] = _kit
	if not is_survivor_setup(setup) and not is_world_setup(setup) and not is_siege_setup(setup) and DEEP.depth_of(int(setup.monster_level)) > 0:
		# The Deep: the host draws the theme from the seed and plays its boss floor (everyone reads it from the setup).
		var drawn := DEEP.theme_index(int(setup.seed), DungeonRun.THEMES.size())
		setup.theme = drawn
		setup.level = DungeonRun.THEMES[drawn].level_of_floor(DEEP.floor_number if DEEP.floor_number > 0 else DungeonRun.THEMES[drawn].floor_count())
	var run := _next_run
	_next_run += 1
	var seats: Array[int] = [-1, -1, -1, -1]
	var names: Array[String] = ["", "", "", ""]
	for k in ids.size():
		seats[k] = ids[k]
		names[k] = _name_of(ids[k])
		_run_of[ids[k]] = run
		_frames[ids[k]] = 0
	_runs[run] = {"setup": setup, "seats": seats, "names": names, "joining": {}}
	setup.run = run
	setup.made_for = ids.size()
	_to_all("G|%d|%d|%d|%d|%d|%s|%d|%d|-1|-1|-1%s" % [setup.seed, setup.theme, setup.level, setup.monster_level,
		setup.mode, ",".join(PackedStringArray(ids.map(str))), run, ids.size(),
		"|" + Marshalls.utf8_to_base64(JSON.stringify(setup.kit)) if is_siege_setup(setup) else ""])
	setup.join_frame = -1
	setup.seat = -1
	setup.provider = -1
	_note_descent(setup, ids)
	_announce_run(run)


## Host: the name of player `id`'s character.
func _name_of(id: int) -> String:
	if id == 0:
		return my_sheet.name if my_sheet else ""
	var r: Remote = remotes.get(id)
	return r.sheet.name if r and r.sheet else ""


## Why the descent can't start, or "".
func _refusal(requester: int, setup: Dictionary) -> String:
	if is_defence_setup(setup):
		if delving.has(requester):
			return "You are out already."
		if not _stands_in(requester, map_yard):
			return "Stand at the map table to ride out."
		if setup.level != 0:
			return "The Marshal doesn't know that march."
		if not defence_kit.is_valid():
			return "The map table rides out only with the Kingdom's server."
		if _runs.values().any(func(r): return is_siege_setup(r.setup)):
			return "A siege is under way already: the Kingdom has one army."
		return ""
	if is_attack_setup(setup):
		if delving.has(requester):
			return "You are out already."
		if not _stands_in(requester, map_yard):
			return "Stand at the map table to march."
		if setup.level != 0:
			return "The Marshal doesn't know that march."
		if not attack_kit.is_valid():
			return "The map table marches only with the Kingdom's server."
		if _runs.values().any(func(r): return is_siege_setup(r.setup)):
			return "A siege is under way already: the Kingdom has one army."
		return ""
	if is_siege_setup(setup):
		if delving.has(requester):
			return "You are out already."
		if not _stands_in(requester, siege_yard):
			return "Stand at the Marshal's map table to ride out."
		if setup.level != 0 or setup.monster_level < 1 or setup.monster_level > BattleGame.BATTLE.max_threat:
			return "The Marshal doesn't know that siege."
		if not siege_kit.is_valid():
			return "The Marshal rides out only with the Kingdom's server."
		if _runs.values().any(func(r): return is_siege_setup(r.setup)):
			return "A siege is under way already: the Kingdom has one army."
		var made: Dictionary = siege_kit.call(requester, int(setup.monster_level))
		if not made.get("ok", false):
			return "That threat is not open yet." if made.get("error", "") == "locked" else "The Marshal cannot ride out now."
		_kit = made.kit
		return ""
	if is_world_setup(setup):
		if delving.has(requester):
			return "You are out in the world already."
		if not _stands_in(requester, world_yard):
			return "Stand at the Open World gate to go out."
		if setup.level < WorldGame.REGION_SCRAPMOOR or setup.level >= WorldRun.ALL.size() or setup.monster_level < 1 or setup.monster_level > 30:
			return "The gate doesn't know that road."
		return ""
	if is_survivor_setup(setup):
		if delving.has(requester):
			return "You are in a run already."
		if not _stands_in(requester, arena_yard):
			return "Stand in the Survive yard to go in."
		return "" if setup.level == 0 and setup.monster_level == 1 and setup.mode == 0 else "The Warden doesn't know that run."
	if delving.has(requester):
		return "You are down a dungeon already."
	if not _stands_in_hall(requester):
		return "Stand in the gate hall to go down."
	# A kept Survivors run has its own slot: only a kept dungeon (or one under way) is "live" here,
	# otherwise a run nobody can close from the Gatekeeper would lock the dungeons for ever.
	if dedicated and (_runs.values().any(func(r): return not is_survivor_setup(r.setup)) or _has_kept_dungeon()):
		return "A dungeon is live already. Enter it, or close it at the Gatekeeper, to start another."
	if setup.theme < 0 or setup.theme >= DungeonRun.THEMES.size() or setup.level < 1 or setup.level > 4:
		return "The Gatekeeper doesn't know that dungeon."
	var depth: int = DEEP.depth_of(setup.monster_level)
	if setup.monster_level < 1 or setup.monster_level > DungeonRun.max_level(depth > 0) or setup.mode != 0:
		return "The Gatekeeper doesn't know those monsters."
	if depth > 0 and not DEEP.is_built(depth):
		return "The Deep goes no deeper yet."
	return ""


## Why a Deep descent can't take `ids` down, or "": every one of them needs the asked Depth open (the party plays the
## lowest of its members' open Depths, so the Gatekeeper asked for that or lower).
func _deep_refusal(setup: Dictionary, ids: Array[int]) -> String:
	var depth: int = DEEP.depth_of(int(setup.get("monster_level", 0)))
	if depth <= 0:
		return ""
	if bool(setup.get("weekly", false)) and depth != DEEP.weekly_depth:
		return "This week's Depth is Depth %d." % DEEP.weekly_depth
	for id in ids:
		var sheet: CharacterSheet = my_sheet if id == 0 else (remotes[id].sheet if remotes.has(id) else null)
		if sheet == null or DeepRules.open_depth(sheet) < depth:
			return "%s has not opened Depth %d of the Deep." % [_name_of(id) if _name_of(id) != "" else "Someone", depth]
	return ""


func _note_descent(setup: Dictionary, ids: Array) -> void:
	for id in ids:
		if id >= 0:
			delving[id] = true
	descent_started.emit(setup, ids)


## Host: a passing packet of a descent goes to the rest of the sender's party
## (those still down there), and counts the frames the sender has sent. A
## newcomer's first packet means they are in.
func _relay_descent(from: int, text: String, only: Variant = null, unheard: Array[int] = []) -> void:
	if not _run_of.has(from) or not delving.has(from):
		return
	var run: int = _run_of[from]
	var parts := text.split(";")
	if parts.size() >= 7:
		# A game with places has a frame only once its place came too.
		_frames[from] = maxi(_frames.get(from, 0), PartySession.frames_sent(parts))
	var joining: Dictionary = _runs[run].joining
	if not joining.is_empty() and joining.id == from:
		_runs[run].joining = {}
		_announce_run(run)
	descent_relayed.emit(from, text.substr(2))
	for id in _runs[run].seats:
		if id < 0 or id == from or not delving.has(id):
			continue
		# The sender reached the others straight.
		if only != null and not only.has(id):
			continue
		if id == 0:
			descent_packet.emit(text.substr(2))
		else:
			var peer := _peer_of(id)
			if peer != "":
				transport.send(peer, "inp", "n|%d|%s" % [from, text.substr(2)] if unheard.has(id) else text)


## Host: player `id` is out of the dungeon (left, or gone).
func _leave_descent(id: int) -> void:
	if not delving.has(id):
		return
	var last: int = _frames.get(id, 0)
	if _straight.has(id):
		last = maxi(last - DIRECT_LEAVE_MARGIN, _seated_at.get(id, 0))
	var run: int = _run_of.get(id, 0)
	_run_of.erase(id)
	_frames.erase(id)
	_straight.erase(id)
	_seated_at.erase(id)
	if _runs.has(run):
		var seats: Array = _runs[run].seats
		if seats.has(id):
			seats[seats.find(id)] = -1
		var joining: Dictionary = _runs[run].joining
		if not joining.is_empty() and joining.id == id:
			_runs[run].joining = {}
			_to_all("c|%d|%d|%d" % [run, joining.seat, id])
			descent_join_cancelled.emit(run, joining.seat, id)
		if seats.all(func(x): return x < 0):
			_runs.erase(run)
			runs.erase(run)
			_to_all("Z|%d|-" % run)
			runs_changed.emit()
		else:
			_announce_run(run)
	_to_all("O|%d|%d" % [id, last])
	_note_left(id, last)


## Guest: player `id` is out of this player's party (or this player is out of the dungeon).
func _unlink(id: int) -> void:
	if id == my_id:
		_party.clear()
		_my_run = -1
	else:
		_party.erase(id)
	_link_party()


## Host: whether players `a` and `b` may open a direct link: one run's party, or a duel's two.
func _may_link(a: int, b: int) -> bool:
	if a == b or _peer_of(a) == "" or _peer_of(b) == "":
		return false
	if _run_of.has(a) and _run_of.has(b) and _run_of[a] == _run_of[b]:
		return true
	return duelists.size() == 2 and duelists.has(a) and duelists.has(b)


func _note_left(id: int, last: int) -> void:
	delving.erase(id)
	descent_left.emit(id, last)


## Host: player `id` asks to join run `run` in progress.
func _join_run(id: int, run: int) -> void:
	var refusal := ""
	var info: Dictionary = _runs.get(run, {})
	if info.is_empty():
		refusal = "That party is not down there any more."
	elif delving.has(id):
		refusal = "You are down a dungeon already."
	elif is_siege_setup(info.setup):
		refusal = "A siege cannot be joined once it has begun."
	elif is_world_setup(info.setup) and not _stands_in(id, world_yard):
		refusal = "Stand at the Open World gate to join."
	elif not is_world_setup(info.setup) and not _stands_in(id, arena_yard if is_survivor_setup(info.setup) else hall):
		refusal = "Stand in the Survive yard to join." if is_survivor_setup(info.setup) else "Stand in the gate hall to join."
	elif not info.joining.is_empty():
		refusal = "Someone is joining that party: try again in a moment."
	elif not info.seats.has(-1):
		refusal = "That party is full."
	if refusal != "":
		if id == 0:
			descent_refused.emit(refusal)
		else:
			var peer := _peer_of(id)
			if peer != "":
				transport.send(peer, "ctl", "F|" + refusal)
		return
	var seats: Array = info.seats
	var name := _name_of(id)
	var seat := -1
	for k in seats.size():
		if seats[k] < 0 and info.names[k] == name:
			seat = k
			break
	if seat < 0:
		seat = seats.find(-1)
	var furthest := 0
	var provider := -1
	for k in seats.size():
		if seats[k] >= 0:
			furthest = maxi(furthest, _frames.get(seats[k], 0))
			if provider < 0:
				provider = seats[k]
	var frame := (furthest + JOIN_LEAD_FRAMES + JOIN_ROUND - 1) / JOIN_ROUND * JOIN_ROUND
	# A kept game nobody is in yet: its own frame, and the host hands it over.
	var kept_start: bool = provider < 0 and info.has("sid")
	if kept_start:
		frame = int(info.frame)
	seats[seat] = id
	info.names[seat] = name
	info.joining = {"id": id, "seat": seat, "frame": frame, "ticks": 0}
	_run_of[id] = run
	_frames[id] = frame
	_seated_at[id] = frame
	var setup: Dictionary = info.setup
	var holders := ",".join(PackedStringArray(seats.map(str)))
	var told := "G|%d|%d|%d|%d|%d|%s|%d|%d|%d|%d|%d" % [setup.seed, setup.theme, setup.level, setup.monster_level,
		setup.mode, holders, run, setup.made_for, frame, seat, provider]
	var peer := _peer_of(id)
	if peer != "":
		transport.send(peer, "ctl", told)
	_to_all("A|%d|%d|%d|%d|%d" % [run, seat, id, frame, provider])
	delving[id] = true
	if id == 0:
		var mine := setup.duplicate()
		mine.join_frame = frame
		mine.seat = seat
		mine.provider = provider
		descent_started.emit(mine, seats.duplicate())
	descent_joined.emit(run, seat, id, frame, provider)
	if kept_start:
		send_descent_state(id, str(info.text))
		info.erase("text")
	_announce_run(run)


## Host: player `id` asks to continue the kept dungeon `sid`. When someone has
## already, that run is joined instead.
func _resume_saved(id: int, sid: int) -> void:
	for run in _runs:
		if _runs[run].get("sid", 0) == sid:
			_join_run(id, run)
			return
	var kept: Dictionary = kept_game.call(sid) if kept_game.is_valid() else {}
	var refusal := ""
	if kept.is_empty():
		refusal = "That dungeon can't be continued any more."
	elif str(kept.get("text", "")) == "":
		refusal = "That dungeon has no game left to enter (it was won). Close it to get the chests."
	elif delving.has(id):
		refusal = "You are down a dungeon already."
	elif is_party_theme(int(kept.setup.get("theme", 0))):
		if not _stands_in(id, arena_yard):
			refusal = "Stand in the Survive yard to continue."
	elif not _stands_in_hall(id):
		refusal = "Stand in the gate hall to continue."
	if refusal != "":
		if id == 0:
			descent_refused.emit(refusal)
		else:
			var peer := _peer_of(id)
			if peer != "":
				transport.send(peer, "ctl", "F|" + refusal)
		return
	var run := _next_run
	_next_run += 1
	var setup: Dictionary = kept.setup.duplicate()
	setup.daily = false
	setup.run = run
	var names: Array[String] = ["", "", "", ""]
	for k in mini(kept.names.size(), names.size()):
		names[k] = str(kept.names[k])
	_runs[run] = {"setup": setup, "seats": [-1, -1, -1, -1], "names": names, "joining": {}, "sid": sid,
		"frame": int(kept.frame), "text": str(kept.text)}
	descent_resumed.emit(run, kept)
	_join_run(id, run)
	_to_all(_saved_text())
	_note_saved(_saved_text())


## Whether a kept dungeon (not a Survivors run) waits that nobody is down in.
func _has_kept_dungeon() -> bool:
	var taken := []
	for run in _runs:
		if _runs[run].has("sid"):
			taken.append(_runs[run].sid)
	return _saved_list.any(func(s): return not s.id in taken and not is_party_theme(int(s.theme)))


func _saved_text() -> String:
	return "z|" + ";".join(PackedStringArray(_saved_text_entries()))


## The kept dungeons nobody is down in, as the z message lists them.
func _saved_text_entries() -> Array[String]:
	var taken := []
	for run in _runs:
		if _runs[run].has("sid"):
			taken.append(_runs[run].sid)
	var entries: Array[String] = []
	for save in _saved_list:
		if save.id in taken:
			continue
		var names := "+".join(PackedStringArray(save.names.map(func(n): return str(n).replace(",", " ").replace(";", " ").replace("|", " ").replace("+", " "))))
		entries.append("%d,%d,%d,%d,%d,%s,%d,%d" % [save.id, save.theme, save.level, save.monster_level, save.mode, names,
			1 if save.get("cleared", false) else 0, int(save.get("closes_in", -1))])
	return entries


## Every player: the kept dungeons (z).
func _note_saved(text: String) -> void:
	saved_runs.clear()
	for entry in text.substr(2).split(";", false):
		var f := entry.split(",")
		if f.size() >= 6:
			saved_runs[int(f[0])] = {"theme": int(f[1]), "level": int(f[2]), "monster_level": int(f[3]),
				"mode": int(f[4]), "names": Array(f[5].split("+", false)), "cleared": f.size() > 6 and f[6] == "1",
				"closes_in": int(f[7]) if f.size() > 7 else -1}
	runs_changed.emit()


## Host: the newcomer of run `run` didn't make it.
func _cancel_join(run: int) -> void:
	var info: Dictionary = _runs.get(run, {})
	if info.is_empty() or info.joining.is_empty():
		return
	var joining: Dictionary = info.joining
	info.joining = {}
	var seats: Array = info.seats
	if seats[joining.seat] == joining.id:
		seats[joining.seat] = -1
	_run_of.erase(joining.id)
	_frames.erase(joining.id)
	delving.erase(joining.id)
	_to_all("c|%d|%d|%d" % [run, joining.seat, joining.id])
	descent_join_cancelled.emit(run, joining.seat, joining.id)
	if info.has("sid") and seats.all(func(x): return x < 0):
		# Nobody came to the kept dungeon: it is on offer again.
		_runs.erase(run)
		runs.erase(run)
		_to_all("Z|%d|-" % run)
		runs_changed.emit()
		_to_all(_saved_text())
		_note_saved(_saved_text())
		return
	_announce_run(run)


## Host: a piece of the game on its way to player `to`.
func _pass_state(to: int, index: int, count: int, text: String) -> void:
	if to == my_id and not dedicated:
		descent_state.emit(index, count, text)
		return
	var peer := _peer_of(to)
	if peer != "":
		transport.send(peer, "ctl", "t|%d|%d|%s" % [index, count, text])


## Host: tells everybody about run `run` as it stands now.
func _announce_run(run: int) -> void:
	_to_all(_run_text(run))
	_note_run(_run_text(run))


func _run_text(run: int) -> String:
	var info: Dictionary = _runs[run]
	var setup: Dictionary = info.setup
	var names: Array[String] = []
	for k in info.seats.size():
		if info.seats[k] >= 0:
			names.append(info.names[k])
	return "Z|%d|%d|%d|%d|%d|%d|%s" % [run, setup.theme, setup.level, setup.monster_level, setup.mode,
		0 if not info.joining.is_empty() or is_siege_setup(setup) else info.seats.count(-1), ",".join(PackedStringArray(names))]


## Every player: run information from the host (Z).
func _note_run(text: String) -> void:
	var z := text.split("|")
	if z.size() < 3:
		return
	var run := int(z[1])
	if z[2] == "-":
		runs.erase(run)
	elif z.size() >= 8:
		runs[run] = {"theme": int(z[2]), "level": int(z[3]), "monster_level": int(z[4]), "mode": int(z[5]),
			"free": int(z[6]), "names": Array(z[7].split(",", false))}
	runs_changed.emit()


## Host: to every guest (but `except`, a player id).
func _to_all(text: String, except := -1) -> void:
	for peer in _peers:
		if _peers[peer] != except:
			transport.send(peer, "ctl", text)


func _add(id: int, code: String, pos: Vector2i, facing: int) -> void:
	var sheet := CharacterSheet.from_code(code, _rules)
	if sheet == null:
		return
	remotes[id] = Remote.new(id, sheet, code, pos, facing)
	joined.emit(id)


func _remove(id: int) -> void:
	if remotes.erase(id):
		left.emit(id)


func _change(id: int, code: String) -> void:
	var sheet := CharacterSheet.from_code(code, _rules)
	if sheet == null or not remotes.has(id):
		return
	remotes[id].sheet = sheet
	remotes[id].code = code
	updated.emit(id)


func _end(reason: String) -> void:
	if _over:
		return
	_over = true
	if mesh:
		mesh.close()
	transport.close()
	ended.emit(reason)
