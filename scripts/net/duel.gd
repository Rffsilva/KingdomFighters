class_name Duel
extends RefCounted
## A duel on the castle's dueling ground (Online mode): the two players fight
## a real 1 vs 1 match (OnlineMatch: rounds, the Super gauge carried over) on
## rollback netcode (RollbackSession), like Online Versus, but in the
## castle's own arena (its walls and fences) with the marks as the start
## positions. Its packets travel through the host (WorldLink.send_duel_packet),
## so two guests can duel each other. Pure game code: the courtyard draws it.

## No packet for this many ticks (5 s) means the other player is gone.
const TIMEOUT_TICKS := 300
## Rounds a duel is played to, as in Versus.
const ROUNDS := 2

var match_state: OnlineMatch
var session: RollbackSession
## This player's side: 0 (P1, the left mark) or 1 (P2).
var side: int
## Player ids of P1 and P2.
var ids: Array[int]
## The message the duel ended with, or "" while it goes on.
var result := ""
## Whether the result was reported to the room already.
var reported := false


## `presets`: each side's fighter (P1, P2); `starts`: where each stands, in
## pixels; `arena`: the sim config to fight in (the castle's).
func _init(match_seed: int, my_side: int, player_ids: Array, presets: Array[FighterStats],
		starts: Array, arena: SimConfig) -> void:
	side = my_side
	ids.assign(player_ids)
	var start_sets: Array[int] = [0, 0]
	match_state = OnlineMatch.new(match_seed, presets, ROUNDS, start_sets, arena, starts)
	session = RollbackSession.new(match_state, side)


func me() -> int:
	return ids[side]


func opponent() -> int:
	return ids[1 - side]


## One tick: `local` is this player's packed input. Returns true when the
## match advanced. The packets to send are in `session.outgoing`.
func step(local: int, now_ms: int) -> bool:
	return session.update(local, now_ms)


func receive(packet: String, now_ms: int) -> void:
	session.receive(packet, now_ms)


## The side that won, once the match is over or can't go on: this player's
## id, the other's, or -1 for no one (the two games disagreed).
func winner_id() -> int:
	if session.desync_frame >= 0:
		return -1
	var w := match_state.match_winner()
	if w != -1:
		return ids[w]
	return opponent() if session.silent_ticks > TIMEOUT_TICKS else -2


## Whether the duel is over: the match is finished, or it can't go on.
func over() -> bool:
	return match_state.finished or session.desync_frame >= 0 or session.silent_ticks > TIMEOUT_TICKS
