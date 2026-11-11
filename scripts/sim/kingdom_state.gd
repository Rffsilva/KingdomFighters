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


func to_dict() -> Dictionary:
	return {"treasury": treasury, "renown": renown, "ledger": ledger.duplicate(true), "claimed": claimed.duplicate()}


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
	return s
