extends RefCounted
## A pretend desk for the realm map screen (tests and shots): the same seven methods the real desk has, over a local
## RealmState. Time is `now` seconds, moved by the test. Every answer comes at once.

const CFG: RealmConfig = preload("res://data/kingdom/realm_config.tres")

var state := RealmState.new()
var keep := 1
var now := 0
## Gold the pretend treasury has been given by collect().
var treasury := 0
## What begin_attack answers when set ("" lets the attack start), and the pretend defenders.
var refuse_with := ""
var kit := {"race": "goblin", "soldiers": 6, "leaders": 1}
var log: Array = []


func realm() -> RealmState:
	return state


func config() -> RealmConfig:
	return CFG


func keep_level() -> int:
	return keep


func refresh(done: Callable) -> void:
	log.append("refresh")
	state.settle(now, CFG)
	done.call()


func collect(done: Callable) -> void:
	log.append("collect")
	var gold := state.collect(now, CFG)
	treasury += gold
	done.call(gold)


func begin_attack(territory: int, done: Callable) -> void:
	log.append("begin_attack:%d" % territory)
	var why := refuse_with if refuse_with != "" else state.begin_attack(territory, keep, CFG)
	done.call(why, kit if why == "" else {})


func settle_attack(won: bool, lost: Dictionary, done: Callable) -> void:
	log.append("settle_attack:%s" % won)
	state.end_attack(won, now, CFG)
	done.call()


## Holds `ids` from second 0 and lets `hours` pass, so their chests fill.
func hold(ids: Array, hours := 0) -> void:
	for id in ids:
		state.held.append(int(id))
		state.chest_gold[int(id)] = 0
		state.chest_at[int(id)] = now
	now += hours * RealmState.HOUR
	state.settle(now, CFG)
