class_name KingdomState
extends RefCounted
## What a Kingdom owns besides its Bank (docs/design/kingdom.md): the treasury's gold with its ledger, and Renown,
## which is the Kingdom's level. Every member adds to both; a player alone has a Kingdom of one. Plain data: the
## device keeps it in the account's save, the game server keeps one per Kingdom (ServerState.realm).

## Ledger kinds.
const GIFT := "gift"
const SPEND := "spend"
const INCOME := "income"

## The treasury: gold for soldiers, repairs and buildings. It never goes back to a purse.
var treasury := 0
## All the Renown ever earned.
var renown := 0
## The treasury's ledger, newest last: {who, kind, amount, what, at}.
var ledger: Array = []
## The highest level each member has taken its reward for, by member key.
var claimed: Dictionary = {}
## The Kingdom's army (docs/design/battles.md): soldiers owned by kind ("grunt", "archer", "champion", "elite"). Hired
## with the treasury, lost in sieges, the survivors stay.
var army: Dictionary = {}
## The highest siege threat that is open (1 to BattleConfig.max_threat): winning a threat opens the next.
var siege_open := 1


## The Kingdom's level (from 1) for its Renown.
func level(config: KingdomConfig) -> int:
	var lvl := 1
	var left := renown
	while lvl < config.max_level and left >= config.renown_to_next(lvl):
		left -= config.renown_to_next(lvl)
		lvl += 1
	return lvl


## Renown held toward the next level.
func progress(config: KingdomConfig) -> int:
	var lvl := 1
	var left := renown
	while lvl < config.max_level and left >= config.renown_to_next(lvl):
		left -= config.renown_to_next(lvl)
		lvl += 1
	return 0 if lvl >= config.max_level else left


## Adds Renown (never more than a report's cap). Returns the levels gained.
func add_renown(amount: int, config: KingdomConfig) -> int:
	var before := level(config)
	renown += clampi(amount, 0, config.report_cap)
	return level(config) - before


## `who` gives `amount` gold to the treasury. The caller takes it from the purse. False when it is not positive.
func give(who: String, amount: int, at: int, config: KingdomConfig) -> bool:
	if amount <= 0:
		return false
	treasury += amount
	_note(who, GIFT, amount, "", at, config)
	return true


## Gold that comes in by itself (tribute, spoils).
func earn(what: String, amount: int, at: int, config: KingdomConfig) -> void:
	if amount <= 0:
		return
	treasury += amount
	_note("", INCOME, amount, what, at, config)


## `who` spends `amount` of the treasury on `what`. False when it holds less.
func spend(who: String, amount: int, what: String, at: int, config: KingdomConfig) -> bool:
	if amount <= 0 or amount > treasury:
		return false
	treasury -= amount
	_note(who, SPEND, amount, what, at, config)
	return true


func _note(who: String, kind: String, amount: int, what: String, at: int, config: KingdomConfig) -> void:
	ledger.append({"who": who, "kind": kind, "amount": amount, "what": what, "at": at})
	while ledger.size() > config.ledger_lines:
		ledger.pop_front()


## The level whose reward `member` takes next, or 0 when none waits (level 1 pays nothing).
func reward_waiting(member: String, config: KingdomConfig) -> int:
	var next := maxi(int(claimed.get(member, 1)), 1) + 1
	return next if next <= level(config) else 0


## `member` takes jewel `kind` for the level that waits. False when none waits or the kind was not offered.
func claim(member: String, kind: int, config: KingdomConfig) -> bool:
	var lvl := reward_waiting(member, config)
	if lvl == 0 or kind not in config.reward_options(lvl):
		return false
	claimed[member] = lvl
	return true


# --- The army (docs/design/battles.md) ---

## Soldiers of `kind` the army holds.
func army_count(kind: StringName) -> int:
	return int(army.get(str(kind), 0))


func army_total() -> int:
	var n := 0
	for kind in army:
		n += int(army[kind])
	return n


## Why `count` soldiers of `kind` cannot be hired now, "" when they can: unknown (not a kind or count), full (past the
## army's battalions), archers (past one in five), elite (past one a battalion), gold (the treasury holds less).
func hire_problem(kind: StringName, count: int, battles: BattleConfig) -> String:
	if kind not in BattleConfig.KINDS or count <= 0:
		return "unknown"
	var after := army_total() + count
	if after > battles.army_cap():
		return "full"
	if kind in [&"archer", &"elite"] and army_count(kind) + count > battles.allowed_of(kind, after):
		return "archers" if kind == &"archer" else "elite"
	if battles.price_of(kind) * count > treasury:
		return "gold"
	return ""


## `who` hires `count` soldiers of `kind` with the treasury, with a ledger line. Returns "" or the problem.
func hire(who: String, kind: StringName, count: int, at: int, config: KingdomConfig, battles: BattleConfig) -> String:
	var problem := hire_problem(kind, count, battles)
	if problem != "":
		return problem
	spend(who, battles.price_of(kind) * count, "Hired %d %s" % [count, kind], at, config)
	army[str(kind)] = army_count(kind) + count
	return ""


## What a battle's result does to the Kingdom: the dead leave the army, a win pays spoils into the treasury and
## Renown and opens the next threat, a loss costs a repair bill (what the treasury holds, at most). `result` is
## {won, threat, lost: {kind: count}}; the pay is the config's, never the result's. Returns {spoils, renown, repair,
## levels, lost}.
func apply_battle(result: Dictionary, who: String, at: int, config: KingdomConfig, battles: BattleConfig) -> Dictionary:
	var threat := clampi(int(result.get("threat", 1)), 1, battles.max_threat)
	var out := {"spoils": 0, "renown": 0, "repair": 0, "levels": 0, "lost": {}}
	var lost: Variant = result.get("lost", {})
	if lost is Dictionary:
		for kind in lost:
			var gone := clampi(int(lost[kind]), 0, army_count(StringName(str(kind))))
			if gone > 0 and str(kind) in army:
				army[str(kind)] = army_count(StringName(str(kind))) - gone
				out.lost[str(kind)] = gone
	if bool(result.get("won", false)):
		out.spoils = battles.spoils_of(threat)
		earn("Siege spoils", out.spoils, at, config)
		out.renown = battles.renown_of(threat)
		out.levels = add_renown(out.renown, config)
		siege_open = clampi(maxi(siege_open, threat + 1), 1, battles.max_threat)
	else:
		out.repair = mini(battles.repair_of(threat), treasury)
		spend(who, out.repair, "Repairs", at, config)
	return out


func to_dict() -> Dictionary:
	var out := {"treasury": treasury, "renown": renown, "ledger": ledger.duplicate(true), "claimed": claimed.duplicate()}
	if not army.is_empty():
		out["army"] = army.duplicate()
	if siege_open > 1:
		out["siege_open"] = siege_open
	return out


static func from_dict(d: Variant) -> KingdomState:
	var s := KingdomState.new()
	if not d is Dictionary:
		return s
	s.treasury = maxi(int(d.get("treasury", 0)), 0)
	s.renown = maxi(int(d.get("renown", 0)), 0)
	var lines: Variant = d.get("ledger", [])
	if lines is Array:
		for e in lines:
			if e is Dictionary:
				s.ledger.append({"who": str(e.get("who", "")), "kind": str(e.get("kind", "")),
					"amount": maxi(int(e.get("amount", 0)), 0), "what": str(e.get("what", "")), "at": int(e.get("at", 0))})
	var took: Variant = d.get("claimed", {})
	if took is Dictionary:
		for member in took:
			s.claimed[str(member)] = maxi(int(took[member]), 1)
	# Saves from before the army have neither key: no soldiers, the first threat.
	var soldiers: Variant = d.get("army", {})
	if soldiers is Dictionary:
		for kind in soldiers:
			if str(kind) in BattleConfig.KINDS and int(soldiers[kind]) > 0:
				s.army[str(kind)] = int(soldiers[kind])
	s.siege_open = maxi(int(d.get("siege_open", 1)), 1)
	return s
