class_name RealmState
extends RefCounted
## One Kingdom's realm (docs/specs realm-map-step-1, revision 2026-11-13): the 36 territories, held by the Kingdom or
## by the race of their land. Integer math, time is an `at` seconds argument (like KingdomState). Plain ints, strings,
## arrays and dictionaries, so it saves as is.

const HOUR := 3600

## Territory ids the Kingdom holds, in the order taken.
var held: Array = []
## territory id -> gold waiting in its chest; territory id -> the second its chest was settled to.
var chest_gold: Dictionary = {}
var chest_at: Dictionary = {}
## The territory under attack (-1 for none): one attack at a time, and nobody else may attack it meanwhile.
var attacking := -1
## The second the open attack began (for the timeout).
var attack_at := 0
## Newest last: {kind: "taken" | "collected", territory, gold, at}, capped by RealmConfig.news_lines.
var news: Array = []


func is_held(territory: int) -> bool:
	return held.has(territory)


func held_count() -> int:
	return held.size()


## Gold an hour all the held territories pay.
func pay_per_hour(cfg: RealmConfig) -> int:
	var sum := 0
	for t in held:
		sum += cfg.pay_of(int(t))
	return sum


## Fills the chests of held territories up to `at`: whole gold only, the fraction waits, a full chest stops.
func settle(at: int, cfg: RealmConfig) -> void:
	for t in held:
		var id := int(t)
		var last := int(chest_at.get(id, at))
		var pay := cfg.pay_of(id)
		var cap := cfg.chest_cap(id)
		var gold := int(chest_gold.get(id, 0))
		if at <= last or pay <= 0:
			continue
		var whole := pay * (at - last) / HOUR
		if gold + whole >= cap:
			gold = cap
			chest_at[id] = at
		else:
			gold += whole
			chest_at[id] = last + whole * HOUR / pay
		chest_gold[id] = gold


## "" when the Kingdom may attack `territory`, else why not: own (already held), attacking (a fight is on),
## not_adjacent (touches neither the home site nor held land), limit (the land limit is reached).
func can_attack(territory: int, keep_level: int, cfg: RealmConfig) -> String:
	if territory < 0 or territory >= cfg.territory_count():
		return "not_adjacent"
	if is_held(territory):
		return "own"
	if attacking >= 0:
		return "attacking"
	if not _reaches(territory, cfg):
		return "not_adjacent"
	if held.size() >= cfg.land_limit(keep_level):
		return "limit"
	return ""


func _reaches(territory: int, cfg: RealmConfig) -> bool:
	if cfg.home_touches.has(territory):
		return true
	for n in cfg.neighbours_of(territory):
		if is_held(int(n)):
			return true
	return false


## Locks `territory` for an attack. Returns "" or the reason from can_attack.
func begin_attack(territory: int, keep_level: int, cfg: RealmConfig, at := 0) -> String:
	var why := can_attack(territory, keep_level, cfg)
	if why == "":
		attacking = territory
		attack_at = at
	return why


## Ends the attack: a win makes the land the Kingdom's (its chest starts empty at `at`) and logs it; a loss only
## unlocks. Returns the territory fought for, -1 when no attack was on.
func end_attack(won: bool, at: int, cfg: RealmConfig) -> int:
	var t := attacking
	if t < 0:
		return -1
	attacking = -1
	attack_at = 0
	if won and not is_held(t):
		held.append(t)
		chest_gold[t] = 0
		chest_at[t] = at
		_log("taken", t, 0, at, cfg)
	return t


## An attack left open for cfg.attack_timeout seconds ends as lost. True when it did.
func expire_attack(at: int, cfg: RealmConfig) -> bool:
	if attacking >= 0 and at - attack_at >= cfg.attack_timeout:
		end_attack(false, at, cfg)
		return true
	return false


## Gold waiting in every chest right now (settle first).
func waiting() -> int:
	var sum := 0
	for t in held:
		sum += int(chest_gold.get(int(t), 0))
	return sum


## Opens every chest: returns the gold (the caller puts it in the treasury with a ledger line).
func collect(at: int, cfg: RealmConfig) -> int:
	settle(at, cfg)
	var sum := waiting()
	for t in held:
		chest_gold[int(t)] = 0
	if sum > 0:
		_log("collected", -1, sum, at, cfg)
	return sum


func _log(kind: String, territory: int, gold: int, at: int, cfg: RealmConfig) -> void:
	news.append({"kind": kind, "territory": territory, "gold": gold, "at": at})
	while news.size() > cfg.news_lines:
		news.pop_front()


func to_dict() -> Dictionary:
	var gold := {}
	var secs := {}
	for t in held:
		gold[str(t)] = int(chest_gold.get(int(t), 0))
		secs[str(t)] = int(chest_at.get(int(t), 0))
	return {"held": held.duplicate(), "gold": gold, "at": secs, "attacking": attacking, "attack_at": attack_at, "news": news.duplicate(true)}


static func from_dict(d: Dictionary) -> RealmState:
	var s := RealmState.new()
	for t in d.get("held", []):
		s.held.append(int(t))
	var gold: Dictionary = d.get("gold", {})
	var secs: Dictionary = d.get("at", {})
	for t in s.held:
		s.chest_gold[t] = int(gold.get(str(t), 0))
		s.chest_at[t] = int(secs.get(str(t), 0))
	s.attacking = int(d.get("attacking", -1))
	s.attack_at = int(d.get("attack_at", 0))
	for e in d.get("news", []):
		s.news.append({"kind": str(e.get("kind", "")), "territory": int(e.get("territory", -1)),
			"gold": int(e.get("gold", 0)), "at": int(e.get("at", 0))})
	return s
