class_name DemonBoss
extends FieldBoss
## The signature mechanic of one Ember Marches field boss (docs/design/ember-marches.md), run by WorldRunner once a
## tick while the boss's yard is awake. The boss itself is an ordinary Boss unit (data/units/demon_*.tres); what no
## other boss does lives here:
##   cinderwick: Contracts (he names a player; pay the contract with 8 blows in 10 s or it falls due, and if the player
##               dies or it falls due he grows stronger);
##   brimstone:  Lava Tide (the floor floods on a clock; only the two lit islands stay dry, and the lit pair shifts);
##   magistrate: Judgement (he reads a verdict, stand still, lower your weapons or put your guard down, for 3 seconds;
##               everyone who breaks it pays, a court that keeps it is overruled);
##   axel:       Reforge (his armor cools; when the anvil rings, six blows in the window reforge it, or it comes back
##               twice as hard).
## Integer math, DungeonRng, no engine time. Numbers Proposed.

# Cinderwick
const CONTRACT_EVERY := 840
const CONTRACT_TICKS := 600
const CONTRACT_HITS := 8
const INTEREST_EVERY := 60
const INTEREST_PERCENT := 1
const DUE_PERCENT := 25
const POWER_MAX := 3
const POWER_HEAL_PERCENT := 4
const EXPOSED_PERCENT := 30
const EXPOSED_TICKS := 300
# Lady Brimstone
const ISLANDS := 4
const SAFE_ISLANDS := 2
const ISLAND_RING := 330
const ISLAND_RADIUS := 105
const EBB_TICKS := 480
const EBB_TICKS_ENRAGED := 300
const WARN_TICKS := 150
const FLOOD_TICKS := 330
const TIDE_EVERY := 30
const TIDE_PERCENT := 6
# The Ashen Magistrate
const VERDICT_EVERY := 720
const VERDICT_WARN := 60
const VERDICT_HOLD := 180
const VERDICT_HOLD_ENRAGED := 240
const GUILTY_PERCENT := 14
const OVERRULED_PERCENT := 30
const OVERRULED_TICKS := 300
const VERDICT_RULES: Array[StringName] = [ClauseRules.STILL, ClauseRules.ATTACK, ClauseRules.DEFEND]
# Forgeborn Axel
const COLD_TICKS := 480
const GLOW_TICKS := 150
const OPEN_TICKS := 300
const REFORGE_HITS := 6
const COLD_TAKEN_PERCENT := 50
const DOUBLED_TAKEN_PERCENT := 25
const OPEN_MARK_PERCENT := 35
const RING_PX := 300

# Cinderwick
## The player bound by the contract (a fighter slot, -1 for none), the blows paid, ticks left, how many were named, and
## how strong he has grown (0 to POWER_MAX).
var marked := -1
var paid := 0
var contract_left := 0
var contracts := 0
var power := 0
var _power_buffs: Array[BuffData] = []
# Brimstone: &"ebb" | &"warn" | &"flood"; the islands' places; the dry ones (indexes).
var tide := &"ebb"
var islands: Array[Vector2i] = []
var dry: Array[int] = []
# The Magistrate: &"idle" | &"warn" | &"hold"; the rule read out; who broke it this verdict.
var verdict := &"idle"
var rule := &""
var guilty := {}
var verdicts := 0
# Axel: &"cold" | &"glow" | &"open"; blows struck in the window; whether the armor came back doubled.
var armor := &"cold"
var reforged := 0
var doubled := false
var _cold: Array[BuffData] = []


func _init(run: WorldRunner, camp_index: int, boss_slot: int) -> void:
	super(run, camp_index, boss_slot)
	match id:
		&"cinderwick":
			timer = CONTRACT_EVERY
			for k in POWER_MAX:
				_power_buffs.append(load("res://data/bosses/cinderwick/debt_%d.tres" % (k + 1)))
		&"brimstone":
			timer = EBB_TICKS
			var offset := _rng.range_int(0, ORBIT / 8)
			for k in ISLANDS:
				islands.append(_ring(center, k * ORBIT / ISLANDS + offset, ORBIT, ISLAND_RING))
		&"magistrate":
			timer = VERDICT_EVERY
		&"axel":
			timer = COLD_TICKS
			_cold.append(load("res://data/bosses/axel/cold_armor.tres"))
			_cold.append(load("res://data/bosses/axel/cold_armor_2.tres"))


func step() -> void:
	tick += 1
	var f := _boss()
	if f.status == FighterState.Status.KO:
		done = true
		return
	match id:
		&"cinderwick":
			_cinderwick(f)
		&"brimstone":
			_brimstone(f)
		&"magistrate":
			_magistrate(f)
		&"axel":
			_axel(f)


## Blows a player struck at the boss this tick.
func _blows_on_boss(p: int) -> int:
	var n := 0
	for e in sim.events:
		if e.type == "hit" and e.attacker == p and e.target == boss:
			n += 1
	return n


# --- Cinderwick: Contracts ---

func _cinderwick(f: FighterState) -> void:
	if power > 0 and tick % 30 == 0:
		sim.apply_buff(f, _power_buffs[power - 1])
	if marked < 0:
		timer -= 1
		if timer <= 0:
			var living := _living_players()
			if not living.is_empty():
				marked = living[contracts % living.size()]
				contracts += 1
				paid = 0
				contract_left = CONTRACT_TICKS
				runner.events.append({"type": "contract_named", "camp": camp, "fighter": marked, "say": "Cinderwick names a contract! Land %d blows on him in 10 seconds, or it falls due." % CONTRACT_HITS})
			else:
				timer = 60
		return
	contract_left -= 1
	var who := sim.fighters[marked]
	if who.status == FighterState.Status.KO:
		_grow(f)
		runner.events.append({"type": "contract_lost", "camp": camp, "fighter": marked, "say": "The contract is lost. Cinderwick grows stronger."})
		_end_contract()
		return
	paid += _blows_on_boss(marked)
	if contract_left % INTEREST_EVERY == 0:
		_hurt(marked, INTEREST_PERCENT)
	if paid >= CONTRACT_HITS:
		sim.mark(f, EXPOSED_PERCENT, EXPOSED_TICKS)
		runner.events.append({"type": "contract_paid", "camp": camp, "fighter": marked, "say": "Paid in full! Cinderwick is exposed."})
		_end_contract()
	elif contract_left <= 0:
		_hurt(marked, DUE_PERCENT)
		_grow(f)
		runner.events.append({"type": "contract_due", "camp": camp, "fighter": marked, "say": "The contract falls due. Cinderwick grows stronger."})
		_end_contract()


func _end_contract() -> void:
	marked = -1
	paid = 0
	contract_left = 0
	timer = CONTRACT_EVERY


## He grows stronger (a stack of the debt buff, up to POWER_MAX) and mends a little.
func _grow(f: FighterState) -> void:
	power = mini(POWER_MAX, power + 1)
	sim.heal(f, f.max_health() * 1000 * POWER_HEAL_PERCENT / 100)
	sim.apply_buff(f, _power_buffs[power - 1])
	runner.events.append({"type": "debt_grows", "camp": camp, "power": power})


# --- Lady Brimstone: Lava Tide ---

func _brimstone(f: FighterState) -> void:
	timer -= 1
	match tide:
		&"ebb":
			if timer <= 0:
				tide = &"warn"
				timer = WARN_TICKS
				dry = _pick_dry()
				runner.events.append({"type": "tide_warn", "camp": camp, "dry": dry.duplicate(), "say": "The floor glows! Run to a lit island."})
		&"warn":
			if timer <= 0:
				tide = &"flood"
				timer = FLOOD_TICKS
				runner.events.append({"type": "tide_flood", "camp": camp, "say": "The tide floods the yard!"})
		_:
			if timer % TIDE_EVERY == 0:
				for p in _living_players():
					if not on_dry(_px(p)):
						_hurt(p, TIDE_PERCENT)
			if timer <= 0:
				tide = &"ebb"
				timer = EBB_TICKS_ENRAGED if f.health_milli * 100 < f.max_health() * 1000 * 40 else EBB_TICKS
				runner.events.append({"type": "tide_ebb", "camp": camp})


## Two islands, never the pair that was dry last time.
func _pick_dry() -> Array[int]:
	var order: Array = []
	for k in ISLANDS:
		order.append(k)
	var pick: Array[int] = []
	for tries in 6:
		order = _rng.shuffled(order)
		pick = [int(order[0]), int(order[1])]
		pick.sort()
		if pick != dry:
			break
	return pick


## Whether pixel `at` is on a dry island (the tide cannot touch it).
func on_dry(at: Vector2i) -> bool:
	for k in dry:
		if _dist_sq(at, islands[k]) <= ISLAND_RADIUS * ISLAND_RADIUS:
			return true
	return false


# --- The Ashen Magistrate: Judgement ---

func _magistrate(f: FighterState) -> void:
	_track_still()
	match verdict:
		&"idle":
			timer -= 1
			if timer <= 0 and not _living_players().is_empty():
				verdict = &"warn"
				timer = VERDICT_WARN
				rule = VERDICT_RULES[(verdicts + _rng.range_int(0, VERDICT_RULES.size() - 1)) % VERDICT_RULES.size()]
				verdicts += 1
				guilty.clear()
				runner.events.append({"type": "verdict_read", "camp": camp, "rule": rule, "say": ClauseRules.LINES[rule]})
		&"warn":
			timer -= 1
			if timer <= 0:
				verdict = &"hold"
				timer = VERDICT_HOLD_ENRAGED if f.health_milli * 100 < f.max_health() * 1000 * 50 else VERDICT_HOLD
				for p in runner.players:
					_still[p] = 1
		_:
			timer -= 1
			for p in _living_players():
				if guilty.has(p):
					continue
				if ClauseRules.broken(sim.fighters[p], rule, false, int(_still.get(p, 1)) == 0):
					guilty[p] = true
					_hurt(p, GUILTY_PERCENT)
					runner.events.append({"type": "verdict_guilty", "camp": camp, "fighter": p, "rule": rule})
			if timer <= 0:
				if guilty.is_empty():
					sim.mark(f, OVERRULED_PERCENT, OVERRULED_TICKS)
					runner.events.append({"type": "verdict_overruled", "camp": camp, "say": "Overruled! The Magistrate is exposed."})
				verdict = &"idle"
				timer = VERDICT_EVERY
				rule = &""


# --- Forgeborn Axel: Reforge ---

func _axel(f: FighterState) -> void:
	timer -= 1
	match armor:
		&"cold":
			if tick % 30 == 0:
				sim.apply_buff(f, _cold[1 if doubled else 0])
			if timer <= 0:
				armor = &"glow"
				timer = GLOW_TICKS
				reforged = 0
				_clear_buff(f)
				runner.events.append({"type": "anvil_rings", "camp": camp, "say": "The anvil rings! Strike him now: %d blows reforge his armor." % REFORGE_HITS})
		&"glow":
			reforged += _count_party_blows()
			if timer <= 0:
				if reforged >= REFORGE_HITS:
					armor = &"open"
					timer = OPEN_TICKS
					doubled = false
					sim.mark(f, OPEN_MARK_PERCENT, OPEN_TICKS)
					runner.events.append({"type": "reforged", "camp": camp, "hits": reforged, "say": "Reforged! His armor is open."})
				else:
					armor = &"cold"
					timer = COLD_TICKS
					doubled = true
					runner.events.append({"type": "armor_doubled", "camp": camp, "hits": reforged, "say": "Too few blows: his armor comes back twice as hard."})
		_:
			if timer <= 0:
				armor = &"cold"
				timer = COLD_TICKS


func _count_party_blows() -> int:
	var n := 0
	for p in runner.players:
		n += _blows_on_boss(p)
	return n


func _clear_buff(f: FighterState) -> void:
	f.buff = null
	f.buff_ticks = 0


func checksum() -> int:
	var parts: Array[String] = [str(id), str(timer), str(marked), str(paid), str(power), str(tide), str(dry),
		str(verdict), str(rule), str(guilty.size()), str(armor), str(reforged), str(int(doubled)), str(tick)]
	return ("|".join(parts)).hash()
