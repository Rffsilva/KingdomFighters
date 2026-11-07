class_name WorldBounties
extends RefCounted
## The outpost's bounty board (docs/design/open-world.md): a few standing jobs, seeded from the map, no setup: "clear
## this camp", "beat the Race Fighter", "light the Mast", "break a patrol", "beat a field boss". Progress is read from
## the WorldRunner (nothing of its own to save); a done bounty is claimed at the board for gold and a jewel. Integer
## math, DungeonRng. Numbers Proposed (WorldRegion.bounty_*).

const PURPOSE := {&"cook": "the cook's camp", &"gambling": "the gambling den", &"smithy": "the scrap smithy",
	&"bomb_shed": "the bomb shed", &"pig_pen": "the pig pen"}
const BOSS_NAME := {&"snaggle": "Snaggle the Pit Queen", &"fenwick": "Old Fenwick", &"gutrot": "Gutrot the Cart Baron",
	&"mazka": "Mazka Flamecaller"}
const PATROLS_WANTED := 2
## A field boss's bounty pays this many times a plain one.
const BOSS_TIMES := 3


## The board for `map`: [{kind, camp | count | boss, gold, text}], always starting with a camp to clear.
static func roll(map: WorldMap) -> Array[Dictionary]:
	var rng := DungeonRng.new(map.seed_value * 613 + 7)
	var out: Array[Dictionary] = []
	var plain: Array = []
	var fighter := -1
	for k in map.camps.size():
		var c: Dictionary = map.camps[k]
		if c.has("boss"):
			continue
		if c.fighter:
			fighter = k
		else:
			plain.append(k)
	var gold: int = map.region.bounty_gold_per_level * map.monster_level
	if not plain.is_empty():
		var k: int = plain[rng.range_int(0, plain.size() - 1)]
		out.append(_make(map, &"clear_camp", {"camp": k}, gold))
	var pool: Array = []
	if fighter >= 0:
		pool.append({"kind": &"beat_fighter", "camp": fighter})
	pool.append({"kind": &"light_mast"})
	if not map.patrols.is_empty():
		pool.append({"kind": &"patrols", "count": mini(PATROLS_WANTED, map.patrols.size())})
	var unbeaten: Array[StringName] = []
	for id in map.region.boss_camps:
		if not map.beaten.has(id):
			unbeaten.append(id)
	if not unbeaten.is_empty():
		pool.append({"kind": &"field_boss", "boss": unbeaten[rng.range_int(0, unbeaten.size() - 1)]})
	pool = rng.shuffled(pool)
	for p in pool:
		if out.size() >= map.region.bounty_count:
			break
		var times := BOSS_TIMES if p.kind == &"field_boss" else 1
		out.append(_make(map, p.kind, p, gold * times))
	return out


static func _make(map: WorldMap, kind: StringName, extra: Dictionary, gold: int) -> Dictionary:
	var b := {"kind": kind, "gold": gold}
	b.merge(extra)
	b["text"] = text(map, b)
	return b


## A camp's name in a line: the Scrapmoor's, or the region's own ("The stew pit" is "the stew pit" mid line).
static func _place(map: WorldMap, b: Dictionary) -> String:
	var purpose: StringName = map.camps[b.camp].purpose
	if PURPOSE.has(purpose):
		return PURPOSE[purpose]
	var own: String = map.region.purpose_names.get(purpose, "")
	return own.substr(0, 1).to_lower() + own.substr(1) if own != "" else "a camp"


static func text(map: WorldMap, b: Dictionary) -> String:
	match b.kind:
		&"clear_camp":
			return "Clear %s" % _place(map, b)
		&"beat_fighter":
			return "Beat the Fighter at %s" % _place(map, b)
		&"light_mast":
			return "Climb the Beacon Mast"
		&"patrols":
			return "Break %d patrols" % int(b.count)
		&"field_boss":
			return "Beat %s" % BOSS_NAME.get(b.boss, map.region.boss_names.get(b.boss, "a field boss"))
	return "A job"


## Whether bounty `b` is done in `runner`.
static func done(runner: WorldRunner, b: Dictionary) -> bool:
	match b.kind:
		&"clear_camp":
			return runner.camps[b.camp].state == WorldRunner.Camp.CLEARED
		&"beat_fighter":
			return runner.camps[b.camp].state == WorldRunner.Camp.CLEARED
		&"light_mast":
			return runner.mast_lit
		&"patrols":
			return runner.patrols_cleared >= int(b.count)
		&"field_boss":
			return runner.beaten.has(b.boss)
	return false
