class_name BarrowBoss
extends FieldBoss
## The signature mechanic of one Barrowfields field boss (docs/design/barrowfields.md, section 3), run by WorldRunner
## once a tick while the boss's yard is awake, like FieldBoss (which it extends; the goblins' bosses live there):
##   choir:         the Hollow Choir. Four skulls sing in turn; the song names a kind of hit (Melee, Ranged, Magic,
##                  Holy) and a hit of any other kind is sung back: the Choir heals most of what it did;
##   knell:         Knell the Gravedigger. Open graves (three hits to fill) that raise a Champion when their bell rings;
##   marrow:        Sir Marrow-and-Wren. A hit of the kind that last hit him from the same player, after a pause, is
##                  parried and ripostes (Combo, Unique, Special, Super: change your attack);
##   cartographer:  the Bone Cartographer. The floor is a map of 5 x 5 tiles; some are ink and burn whoever stands on
##                  them, the pattern changes on a beat and flickers one beat before.
## Integer math, DungeonRng, no engine time. Numbers Proposed (the CONSTANTS below).

# Hollow Choir
const SONGS: Array[int] = [ActionData.WeaponClass.MELEE, ActionData.WeaponClass.RANGED,
	ActionData.WeaponClass.MAGIC, ActionData.WeaponClass.HOLY]
const SKULL_RING := 300
const SONG_TICKS := 600
const SONG_TICKS_LOW := 420
const SONG_WARN := 90
## The share of a wrong hit the Choir heals back (percent), and the health below which the songs quicken (percent).
const SONG_REFUND_PERCENT := 85
const SONG_LOW_PERCENT := 35
# Knell
const GRAVE_EVERY := 420
const GRAVE_EVERY_LOW := 300
const GRAVE_TICKS := 480
const GRAVE_HITS := 3
const MAX_GRAVES := 4
const MAX_RISEN := 4
const GRAVE_RING := 250
# Marrow
const KIND_COMBO := 0
const KIND_UNIQUE := 1
const KIND_SPECIAL := 2
const KIND_SUPER := 3
const KIND_NONE := -1
## A hit of the same kind within this many ticks of the last one from that player is the same attack going on.
const COMBO_GAP := 50
const RIPOSTE_PERCENT := 14
const RIPOSTE_REFUND_PERCENT := 100
# Cartographer
const GRID := 5
const TILE_PX := 150
const BEAT_TICKS := 300
const BEAT_TICKS_LOW := 220
const BEAT_WARN := 70
const INK_EVERY := 30
const INK_PERCENT := 4
const PATTERNS := 7
const BOSS_LOW_PERCENT := 50

## Choir: whose song it is (an index into SONGS), the ticks left of it, the order of the songs.
var song := 0
var song_order: Array[int] = [0, 1, 2, 3]
var song_at := 0
var wrong_notes := 0
var skulls: Array[Vector2i] = []
## Knell: [{slot, pos, hits, ticks}] and the ticks to the next dig.
var graves: Array[Dictionary] = []
var dig_in := 0
## Marrow: each player's last kind of hit on him and when it landed; the kind that last hit him.
var kinds := {}
var kind_ticks := {}
var plume := KIND_NONE
var ripostes := 0
## Cartographer: the ink on the floor (a flag a tile, row by row), the next pattern and its number.
var ink: Array[int] = []
var next_ink: Array[int] = []
var pattern := 0
var next_pattern := 0
var beat := 0


func _init(run: WorldRunner, camp_index: int, boss_slot: int) -> void:
	super(run, camp_index, boss_slot)
	match id:
		&"choir":
			var order: Array = _rng.shuffled([0, 1, 2, 3])
			song_order.clear()
			for k in order:
				song_order.append(int(k))
			song = song_order[0]
			beat = SONG_TICKS
			for k in 4:
				skulls.append(_ring(center, k, 4, SKULL_RING))
		&"knell":
			dig_in = GRAVE_EVERY
		&"cartographer":
			pattern = 0
			ink = _pattern_ink(pattern)
			next_pattern = 1
			next_ink = _pattern_ink(next_pattern)
			beat = BEAT_TICKS


func step() -> void:
	tick += 1
	var f := _boss()
	if f.status == FighterState.Status.KO:
		done = true
		return
	match id:
		&"choir":
			_choir(f)
		&"knell":
			_knell(f)
		&"marrow":
			_marrow(f)
		&"cartographer":
			_cartographer(f)


func _low(f: FighterState, percent: int) -> bool:
	return f.health_milli * 100 < f.max_health() * 1000 * percent


## The kind of hit event `e` was: Melee, Ranged, Magic or Holy (ActionData.WeaponClass), by the Skill's own type,
## else by the attacker's main hand. NONE when the attacker is gone.
func hit_class(e: Dictionary) -> int:
	var attacker := int(e.attacker)
	if attacker < 0 or attacker >= sim.fighters.size():
		return ActionData.WeaponClass.NONE
	var a := sim.fighters[attacker]
	if a.action != null and a.action.id == e.action and a.action.required_class != ActionData.WeaponClass.NONE:
		return int(a.action.required_class)
	var weapon: WeaponData = a.stats.weapon if a.stats.weapon != null else sim.config.default_weapon
	return weapon.primary_type() if weapon != null else ActionData.WeaponClass.NONE


## The kind of attack event `e` was for Marrow: Combo, Unique, Special or Super; NONE when it cannot be told (a
## projectile that outlived the move that threw it).
func attack_kind(e: Dictionary) -> int:
	var attacker := int(e.attacker)
	if attacker < 0 or attacker >= sim.fighters.size():
		return KIND_NONE
	var a := sim.fighters[attacker]
	if bool(e.get("gauge", false)):
		return KIND_SUPER
	if a.action == null or a.action.id != e.action:
		return KIND_NONE
	if a.action.is_gauge_move:
		return KIND_SUPER
	if a.action.is_special:
		return KIND_SPECIAL
	if sim.weapon_of(a).unique_action() == a.action:
		return KIND_UNIQUE
	return KIND_COMBO


## The hits on the boss this tick: [{event, attacker, damage}].
func _hits_on_boss() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in sim.events:
		if e.type == "hit" and e.target == boss and runner.players.has(int(e.attacker)):
			out.append({"event": e, "attacker": int(e.attacker), "damage": int(e.get("damage", 0))})
	return out


func _refund(f: FighterState, damage: int, percent: int) -> void:
	if f.status != FighterState.Status.KO:
		sim.heal(f, damage * 1000 * percent / 100)


# --- The Hollow Choir: songs ---

## The kind the skulls sing now.
func song_kind() -> int:
	return SONGS[song]


func _choir(f: FighterState) -> void:
	beat -= 1
	if beat == SONG_WARN:
		runner.events.append({"type": "song_warn", "camp": camp, "next": song_order[(song_at + 1) % 4]})
	if beat <= 0:
		song_at = (song_at + 1) % 4
		song = song_order[song_at]
		beat = SONG_TICKS_LOW if _low(f, SONG_LOW_PERCENT) else SONG_TICKS
		runner.events.append({"type": "song", "camp": camp, "song": song})
	for h in _hits_on_boss():
		if hit_class(h.event) != song_kind():
			wrong_notes += 1
			_refund(f, h.damage, SONG_REFUND_PERCENT)
			runner.events.append({"type": "wrong_note", "camp": camp, "fighter": h.attacker})


# --- Knell: graves ---

func _knell(f: FighterState) -> void:
	dig_in -= 1
	if dig_in <= 0:
		dig_in = GRAVE_EVERY_LOW if _low(f, SONG_LOW_PERCENT) else GRAVE_EVERY
		if graves.size() < MAX_GRAVES and not _living_players().is_empty():
			_dig(f)
	for e in sim.events:
		if e.type != "hit":
			continue
		for g in graves:
			if e.target == g.slot:
				g.hits += 1
				runner.events.append({"type": "grave_hit", "camp": camp, "slot": g.slot, "hits": g.hits})
	for i in range(graves.size() - 1, -1, -1):
		var g: Dictionary = graves[i]
		g.ticks -= 1
		if g.hits >= GRAVE_HITS:
			runner.events.append({"type": "grave_filled", "camp": camp, "pos": g.pos})
			_close(i)
		elif g.ticks <= 0:
			runner.events.append({"type": "grave_bell", "camp": camp, "pos": g.pos})
			var at: Vector2i = g.pos
			_close(i)
			if _alive_minions(&"champion") < MAX_RISEN:
				runner.add_minion(camp, &"champion", at)


## He digs where a player stands (a grave opens under their feet's edge, not on them).
func _dig(f: FighterState) -> void:
	var living := _living_players()
	var who: int = living[_rng.range_int(0, living.size() - 1)]
	var at := _px(who) + Vector2i(_rng.range_int(-GRAVE_RING, GRAVE_RING), _rng.range_int(-GRAVE_RING, GRAVE_RING)) / 2
	if _dist_sq(at, center) > (radius - 90) * (radius - 90):
		at = _ring(center, _rng.range_int(0, 7), 8, GRAVE_RING)
	var slot := runner.add_minion(camp, &"open_grave", at)
	graves.append({"slot": slot, "pos": at, "hits": 0, "ticks": GRAVE_TICKS})
	runner.events.append({"type": "grave_dug", "camp": camp, "pos": at})


## Grave `i` is closed (filled or risen): its slot is put away.
func _close(i: int) -> void:
	var slot: int = graves[i].slot
	graves.remove_at(i)
	sim.hazard_hit(slot, 999999)
	runner.park(slot)


# --- Sir Marrow-and-Wren: the plume ---

func _marrow(f: FighterState) -> void:
	for h in _hits_on_boss():
		var kind := attack_kind(h.event)
		if kind == KIND_NONE:
			continue
		var who: int = h.attacker
		var again := int(kinds.get(who, KIND_NONE)) == kind and tick - int(kind_ticks.get(who, -1000)) > COMBO_GAP
		kinds[who] = kind
		kind_ticks[who] = tick
		plume = kind
		if again:
			ripostes += 1
			_refund(f, h.damage, RIPOSTE_REFUND_PERCENT)
			if sim.fighters[who].status != FighterState.Status.KO:
				_hurt(who, RIPOSTE_PERCENT)
			runner.events.append({"type": "riposte", "camp": camp, "fighter": who, "kind": kind})


# --- The Bone Cartographer: the map ---

## Tile (tx, ty) of the grid under pixel `at`, or (-1, -1) outside the map.
func tile_of(at: Vector2i) -> Vector2i:
	var o := center - Vector2i(GRID, GRID) * TILE_PX / 2
	var d := at - o
	if d.x < 0 or d.y < 0 or d.x >= GRID * TILE_PX or d.y >= GRID * TILE_PX:
		return Vector2i(-1, -1)
	return Vector2i(d.x / TILE_PX, d.y / TILE_PX)


## The middle of tile (tx, ty), pixels.
func tile_center(t: Vector2i) -> Vector2i:
	return center - Vector2i(GRID, GRID) * TILE_PX / 2 + t * TILE_PX + Vector2i(TILE_PX, TILE_PX) / 2


## A pattern's ink: 1 on a tile that burns. The middle tile is always white (the Cartographer stands there).
static func _pattern_ink(n: int) -> Array[int]:
	var out: Array[int] = []
	for y in GRID:
		for x in GRID:
			var burn := false
			match n % PATTERNS:
				0:
					burn = (x + y) % 2 == 0
				1:
					burn = (x + y) % 2 == 1
				2:
					burn = y % 2 == 1
				3:
					burn = x % 2 == 1
				4:
					burn = x == 0 or y == 0 or x == GRID - 1 or y == GRID - 1
				5:
					burn = x == GRID / 2 or y == GRID / 2
				6:
					burn = x == y or x + y == GRID - 1
			if x == GRID / 2 and y == GRID / 2:
				burn = false
			out.append(1 if burn else 0)
	return out


func inked(t: Vector2i) -> bool:
	return t.x >= 0 and ink[t.y * GRID + t.x] == 1


## The next pattern flickers (the warning).
func warning() -> bool:
	return beat <= BEAT_WARN


func _cartographer(f: FighterState) -> void:
	beat -= 1
	if beat == BEAT_WARN:
		runner.events.append({"type": "ink_warn", "camp": camp, "pattern": next_pattern})
	if beat <= 0:
		pattern = next_pattern
		ink = next_ink
		next_pattern = (pattern + 1 + _rng.range_int(0, PATTERNS - 2)) % PATTERNS
		next_ink = _pattern_ink(next_pattern)
		beat = BEAT_TICKS_LOW if _low(f, BOSS_LOW_PERCENT) else BEAT_TICKS
		runner.events.append({"type": "ink_flip", "camp": camp, "pattern": pattern})
	if tick % INK_EVERY == 0:
		for p in _living_players():
			if inked(tile_of(_px(p))):
				_hurt(p, INK_PERCENT)


func checksum() -> int:
	var parts: Array[String] = [str(id), str(song), str(song_at), str(beat), str(wrong_notes), str(plume), str(ripostes),
		str(pattern), str(next_pattern), str(dig_in), str(graves.size()), str(tick)]
	for g in graves:
		parts.append("%d:%d:%d" % [g.slot, g.hits, g.ticks])
	for k in kinds:
		parts.append("%d=%d@%d" % [k, kinds[k], kind_ticks[k]])
	return ("|".join(parts)).hash()
