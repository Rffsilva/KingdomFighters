extends RefCounted
## A pretend desk for the realm map screen (tests and shots): the same methods the real desk has, over a local
## KingdomState (its `map` is the RealmState). Time is `now` seconds, moved by the test. Every answer comes at once.
## Step 2 adds upgrade, govern, ungovern, begin_defence, settle_defence, sworn_fighters, stores, raid (and now).

const CFG: RealmConfig = preload("res://data/kingdom/realm_config.tres")
const KCFG: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const CASTLE: CastleConfig = preload("res://data/kingdom/castle_config.tres")
const BATTLES: BattleConfig = preload("res://data/battles/battle_config.tres")
const MEMBER := "Ann"

var kingdom := KingdomState.new()
var state: RealmState
var now := 0
## The Keep's level (the Keep building of the pretend Kingdom).
var keep: int:
	get:
		return kingdom.keep_level()
	set(value):
		kingdom.buildings["keep"] = value
## Gold the pretend treasury holds (collect() fills it).
var treasury: int:
	get:
		return kingdom.treasury
	set(value):
		kingdom.treasury = value
## What begin_attack answers when set ("" lets the attack start), and the pretend defenders.
var refuse_with := ""
var kit := {"race": "goblin", "soldiers": 6, "leaders": 1}
var log: Array = []
## The sworn fighters' names and levels (swear() puts their codes on the roll).
var fighters: Array = []


func _init() -> void:
	state = kingdom.map
	keep = 1


func realm() -> RealmState:
	return state


func config() -> RealmConfig:
	return CFG


func keep_level() -> int:
	return keep


func now_seconds() -> int:
	return now


func refresh(done: Callable) -> void:
	log.append("refresh")
	kingdom.realm_settle(now, CFG, CASTLE)
	done.call()


func collect(done: Callable) -> void:
	log.append("collect")
	var gold := kingdom.realm_collect(MEMBER, now, CFG, KCFG, CASTLE)
	done.call(gold)


func begin_attack(territory: int, done: Callable) -> void:
	log.append("begin_attack:%d" % territory)
	var why := refuse_with if refuse_with != "" else state.begin_attack(territory, keep, CFG)
	done.call(why, kit if why == "" else {})


func settle_attack(won: bool, lost: Dictionary, done: Callable) -> void:
	log.append("settle_attack:%s" % won)
	state.end_attack(won, now, CFG)
	done.call()


# --- Step 2 ---

func upgrade(territory: int, track: String, done: Callable) -> void:
	log.append("upgrade:%d:%s" % [territory, track])
	done.call(kingdom.realm_upgrade(territory, track, MEMBER, now, CFG, KCFG, CASTLE))


func govern(territory: int, code: String, done: Callable) -> void:
	log.append("govern:%d" % territory)
	done.call(kingdom.realm_govern(territory, MEMBER, code, now, CFG, CASTLE))


func ungovern(territory: int, done: Callable) -> void:
	log.append("ungovern:%d" % territory)
	done.call(kingdom.realm_ungovern(territory, MEMBER, now, CFG, CASTLE))


func begin_defence(done: Callable) -> void:
	log.append("begin_defence")
	var defence_kit := kingdom.realm_begin_defence(now, CFG, CASTLE)
	done.call("" if not defence_kit.is_empty() else "none", defence_kit)


func settle_defence(won: bool, lost: Dictionary, done: Callable) -> void:
	log.append("settle_defence:%s" % won)
	done.call(kingdom.realm_settle_defence(won, lost, MEMBER, now, CFG, KCFG, BATTLES, CASTLE))


func sworn_fighters() -> Array:
	var out := []
	for code in kingdom.sworn_of(MEMBER):
		var json := JSON.new()
		var level := 1
		if json.parse(str(code)) == OK and json.data is Dictionary:
			level = int(json.data.get("level", 1))
		out.append({"code": str(code), "name": KingdomState.code_name(str(code)), "level": level})
	return out


func stores() -> Dictionary:
	return {"gold": kingdom.treasury, "food": kingdom.goods_of(&"food"), "timber": kingdom.goods_of(&"timber"), "stone": kingdom.goods_of(&"stone")}


func raid() -> Dictionary:
	return state.raid


## A sworn fighter on the roll: its code is a small JSON text with the name and level.
func swear(fighter_name: String, level := 12, archetype := "barbarian") -> String:
	var code := JSON.stringify({"name": fighter_name, "level": level, "archetype": archetype})
	kingdom.swear(MEMBER, code, level, CASTLE)
	return code


## Holds `ids` from second 0 and lets `hours` pass, so their chests fill.
func hold(ids: Array, hours := 0) -> void:
	for id in ids:
		state.held.append(int(id))
		state.chest_gold[int(id)] = 0
		state.chest_at[int(id)] = now
	now += hours * RealmState.HOUR
	kingdom.realm_settle(now, CFG, CASTLE)
