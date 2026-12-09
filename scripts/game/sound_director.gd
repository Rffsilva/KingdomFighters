class_name SoundDirector
extends RefCounted
## Turns what the sim did into sounds, on the view's side: the sim only
## reports events and its state, it never plays anything, so rollback and
## replays stay deterministic. Called once after each step the game takes
## (ArenaView.on_step). A sound is played once per action and per event: an
## action that a rollback plays again keeps its serial number and stays quiet.

## Gold coins taken within this many ticks of each other lift the pitch.
const COIN_STREAK_TICKS := 20
const MAP: SoundMap = preload("res://data/audio/sound_map.tres")
## Levels measured on the sound bank (see docs/design/audio.md, "Levels"): a weapon swing is
## about 3 dB louder than a hit at the same volume, so swings are trimmed and hits lifted (HIT_MIX below),
## and the quiet defense feedback is brought up to a swing's level.
const SWING_VOLUME := 0.7
const BARRIER_VOLUME := 1.3
const ARMOR_VOLUME := 1.1
const THORNS_VOLUME := 1.2
const STAGGER_VOLUME := 1.3
## Cast start, cast release and Interrupted (online combat, step 5): low in the mix.
const CAST_VOLUME := 0.6
## The Perfect parry's tuned ring, over its clang.
const RING_VOLUME := 0.9
const DOT_VOLUME := 1.0
## A telegraphed move (a boss's slow, heavy blow) with at least this much
## startup gets a wind-up cue as it starts, so the danger is heard before it
## lands: windup_s, _m or _l (0.3, 0.6 and 1.0 s; the longest that fits the
## startup), louder than a swing.
const WINDUP_MIN_TICKS := 14
const WINDUP_LENGTHS := {&"windup_l": 60, &"windup_m": 36, &"windup_s": 18}
const WINDUP_VOLUME := 1.1

## Variety (mastering pass, 2026-11-07): the same swing or hit twice in a row was the same bytes at the same
## pitch and volume. Swings, hits and cries now spread a little: the pitch by up to +/- this many percent and the
## volume by up to +/- this many percent, from the director's own random numbers (view side, so rollback is not
## involved). Deflects, defense and UI sounds stay exact: they are signals.
const PITCH_SPREAD_PERCENT := 6
const VOLUME_SPREAD_PERCENT := 10
## The hit the player you play takes lands in the chest too: `hit_taken` plays under the hit, from this
## share of the fighter's Health up to a full-volume blow at HIT_TAKEN_FULL_PERCENT.
const HIT_TAKEN_MIN_PERCENT := 2
const HIT_TAKEN_FULL_PERCENT := 25
const HIT_TAKEN_VOLUME := 1.1

## --- The impact ladder (the impact pass, 2026-11-11; docs/design/audio.md "The impact ladder") ---
## What lands is layered by the rung of the attack (ImpactWeight.rung_of_event, 1 Combo hit .. 5 big Super).
## One table per layer, index 0 is rung 1. The multipliers are the volumes of tools/audio/impact_ladder.py's
## reference mix (each layer's gain after the script solved the blow of every rung onto -18 / -15 / -12 / -10 /
## -8 dB): they are played as they stand, so a rung 1 hit (x1.13) is the old HIT_VOLUME and each rung above it is
## a clear step louder. 0 is no such layer at that rung.
const HIT_MIX := [1.13, 0.97, 0.77, 0.57, 0.70]
## `blast_<element>`: what a Skill adds as it lands (rung 3 and up), 8 ms behind the hit.
const BLAST_MIX := [0.0, 0.0, 0.70, 0.52, 0.63]
const BLAST_DELAY_MS := 8
## `hit_super`: the hardest crack in the game, a Super's own (rung 4 and 5), 16 ms behind the hit.
const SUPER_MIX := [0.0, 0.0, 0.0, 0.57, 0.70]
const SUPER_DELAY_MS := 16
## `blast_boom`: the low blow under a Super, together with the hit.
const BOOM_MIX := [0.0, 0.0, 0.0, 0.52, 0.84]
const BOOM_DELAY_MS := 0
## `aftermath_<kind>`: what settles after a Special (rung 3) or a big Super (rung 5).
const AFTERMATH_MIX := [0.0, 0.0, 0.70, 0.0, 0.70]
const AFTERMATH_DELAY_MS := [0, 0, 60, 0, 80]
## The victim's pain cry under a Super (rung 4; the big one's silence is part of its weight).
const CRY_MIX := [0.0, 0.0, 0.0, 0.40, 0.0]
const CRY_DELAY_MS := 30
## `kill_flesh` / `kill_bone` when the blow kills (rung 2 and up), a hair behind the hit.
const KILL_MIX := [0.0, 0.56, 0.56, 0.56, 0.56]
const KILL_DELAY_MS := 10
## The caster's own voice on a Super (rung 4) and a big Super (rung 5): `effort_<race>`, a heave from the chest on
## the first active frame, the big one a third lower and louder. A skeleton has only a hollow rush and bones.
const EFFORT_MIX := [0.0, 0.0, 0.0, 0.55, 0.75]
const EFFORT_PITCH := [1.0, 1.0, 1.0, 1.0, 0.8]
## The designer measured rung 5's sum at +1.5 dBFS at these multipliers: every rung 5 layer comes down this much.
const BIG_SUPER_TRIM_DB := -1.0
## The aftermath that settles after an element's blast (the others are debris).
const AFTERMATH_OF := {&"fire": &"embers", &"lightning": &"embers", &"ice": &"shards"}
const AFTERMATH_DEFAULT := &"debris"
const SKELETON := &"skeleton"
## The music steps back this long under a rung 5 blow (SoundPlayer.dip).
const BIG_SUPER_DIP_SECONDS := 0.35
## Rationing. A multi-hit Skill plays its blast layers (blast, boom, hit_super, cry, aftermath) once per action
## and attacker; and in a crowd (Survivor mode) at most this many blasts and this many aftermaths a tick, hits on
## the fighters you play first (SoundDirector.local_fighters), then first come.
const MAX_BLASTS_PER_TICK := 2
const MAX_AFTERMATHS_PER_TICK := 1
## A Super's start (an inhale ending in a hard cut, `super_start` 479 ms, `ultimate_start` 770 ms; tests check
## these against the bank) must end this many ticks before the first active frame. A longer startup delays the
## sound, a shorter one starts it from an offset; under SUPER_START_MIN_MS of inhale left it is left out.
const START_MS := {&"super_start": 479, &"ultimate_start": 770}
const START_CUT_LEAD_TICKS := 2
const SUPER_START_MIN_MS := 120
const MS_PER_TICK := 1000.0 / 60.0

var map: SoundMap = MAP
## Fighters (indexes) the person at this screen plays: a hit on one of them also thuds in the chest.
var local_fighters: Array[int] = [0]
var spread := true
var _rng := RandomNumberGenerator.new()
var _sim_id := 0
var _tick := -1
## Fighter index -> serial of the last action whose start sound played, and
## of the last whose active-frames sound played.
var _started := {}
var _swung := {}
## Fighter index -> serial of the last cast whose release sound played.
var _released := {}
var _coin_tick := -1000
var _coin_streak := 0
## Fighter index -> the rung of the attack it started last (a projectile outlives its action).
var _rung_of := {}
## Fighter index -> [serial, action id] of the last blow whose blast layers played.
var _blasted := {}
## Targets killed in the step being read, and what has been rationed in it.
var _killed := {}
var _blasts := 0
var _aftermaths := 0


## The sounds of the step the sim just took: dictionaries with `sound`,
## `pitch`, `volume` and `pos` (where it happened, in sim units).
func cues(sim: CombatSim, events: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if sim.get_instance_id() != _sim_id:
		_sim_id = sim.get_instance_id()
		_tick = -1
		_started.clear()
		_swung.clear()
		_released.clear()
		_rung_of.clear()
		_blasted.clear()
	if sim.tick <= _tick:
		return out
	_tick = sim.tick
	_blasts = 0
	_aftermaths = 0
	_killed.clear()
	for e in events:
		if e.type == "ko":
			_killed[e.target] = true
	for i in sim.fighters.size():
		_action_cues(out, i, sim.fighters[i])
	for e in _listener_first(events):
		_event_cues(out, sim, e)
	return out


## The events with the hits of the fighters you play first, so a crowd's rationing keeps what you are in.
func _listener_first(events: Array[Dictionary]) -> Array[Dictionary]:
	if events.size() < 2:
		return events
	var near: Array[Dictionary] = []
	var rest: Array[Dictionary] = []
	for e in events:
		if e.type == "hit" and (int(e.attacker) in local_fighters or int(e.target) in local_fighters):
			near.append(e)
		else:
			rest.append(e)
	return near + rest if not near.is_empty() and not rest.is_empty() else events


## An attack, Skill or move makes its sound as it comes out (its first
## active frame, when the swing or the projectile appears); a parry, dodge or
## weapon swap and the flash of a Super, as it starts.
func _action_cues(out: Array[Dictionary], i: int, f: FighterState) -> void:
	if f.status != FighterState.Status.ACTION or f.action == null:
		return
	var a := f.action
	if _started.get(i, 0) < f.action_serial:
		_started[i] = f.action_serial
		_rung_of[i] = ImpactWeight.rung(a)
		if a.kind != ActionData.Kind.ATTACK:
			_add(out, map.start_sound(a), f.pos, 0.6 if a.kind != ActionData.Kind.DODGE else 0.9)
		_super_start(out, map.start_extra(a), f.pos, a)
		_effort(out, f, a)
		_add(out, windup_sound(a), f.pos, WINDUP_VOLUME)
		if a.cast_shape != ActionData.CastShape.INSTANT:
			_add(out, &"cast_start", f.pos, CAST_VOLUME)
	if a.cast_shape == ActionData.CastShape.CAST and f.action_tick >= a.startup and _released.get(i, 0) < f.action_serial:
		_released[i] = f.action_serial
		_add(out, &"cast_release", f.pos, CAST_VOLUME)
	if a.kind == ActionData.Kind.ATTACK and f.action_tick >= a.startup and _swung.get(i, 0) < f.action_serial:
		_swung[i] = f.action_serial
		var swing := map.start_sound(a)
		_add(out, swing, f.pos, SWING_VOLUME if String(swing).begins_with("swing_") else 1.0, map.pitch_for(a), true)


func _event_cues(out: Array[Dictionary], sim: CombatSim, e: Dictionary) -> void:
	if e.type == "drop":
		if e.kind == &"gold":
			_add(out, &"gold_drop", e.pos, 0.9)
		return
	if e.type == "burst":
		_add(out, &"strike_flames", e.pos, 1.0, 0.8)
		return
	if e.type == "ice_shatter":
		_add(out, &"barrier_break", e.pos, 1.0, 0.7)
		return
	if e.type == "frenzy_pool":
		_add(out, &"strike_thorns", e.pos, 0.5, 0.7)
		return
	if e.type == "heal_wave":
		# A party heal's wave, or a healing zone's pulse.
		_add(out, &"area_holy_light", e.pos, 0.55, 1.15)
		return
	if e.type == "blink":
		_add(out, &"strike_flames", e.from, 0.8, 1.3)
		return
	# The shield Uniques (Bundle S4): reused cues, quiet.
	match e.type:
		"bless":
			_add(out, &"area_holy_light", sim.fighters[e.fighter].pos, 0.5, 1.3)
			return
		"link":
			_add(out, &"barrier_hit", sim.fighters[e.fighter].pos, 0.6, 0.8)
			return
		"link_share":
			_add(out, &"barrier_hit", sim.fighters[e.fighter].pos, 0.5, 1.1)
			return
		"barrier_gift":
			_add(out, &"barrier_hit", sim.fighters[e.fighter].pos, 0.6, 1.4)
			return
		"weaken", "briar", "ring_root":
			_add(out, &"strike_thorns", sim.fighters[e.target].pos, 0.5, 1.0)
			return
	if e.type == "summon":
		if e.has("at"):
			return
		_add(out, &"area_roar", sim.fighters[e.fighter].pos, 0.9, 0.75)
		return
	match e.type:
		"fighter_wakes":
			_add(out, &"area_roar", sim.fighters[e.fighter].pos, 0.5, 1.2)
			return
		"reinforcement":
			_add(out, &"area_roar", sim.fighters[e.fighter].pos, 0.7, 0.9)
			return
		"dash_attack":
			_add(out, &"dash", sim.fighters[e.attacker].pos, 0.7)
			return
	if not e.has("target"):
		return
	var target: FighterState = sim.fighters[e.target]
	match e.type:
		"hit":
			_hit_cues(out, sim, e, target)
			_hit_taken(out, sim, e, target)
			if e.get("barrier", 0) > 0:
				_add(out, &"barrier_break" if target.barrier() <= 0 else &"barrier_hit", target.pos, BARRIER_VOLUME)
			elif e.get("damage", 0) > 0 and target.stats.total_defense(sim.rules) > 0:
				_add(out, &"armor_clang", target.pos, ARMOR_VOLUME)
		"thorns":
			_add(out, &"thorns_hit", sim.fighters[e.attacker].pos, THORNS_VOLUME)
		"block":
			_add(out, map.defense_sound(e.defense, false), target.pos)
		"parry":
			_add(out, map.defense_sound(e.defense, true), target.pos)
		"evade":
			_add(out, &"evade", target.pos, 0.8)
		"ko":
			_add(out, &"ko", target.pos)
			_add(out, map.death_sound(_race_of(target)), target.pos, 1.0, _voice_pitch(target))
		"rise":
			_add(out, &"bones_rise", target.pos, 0.9)
		"bones_broken":
			_add(out, &"bones_broken", target.pos)
		"tombstone_hit":
			_add(out, &"tombstone_hit", target.pos, 0.9, 1.0, true)
		"revive":
			# A player pulled back from a tombstone (a skeleton's bones getting up is the `rise` event).
			_add(out, &"tombstone_revive", target.pos)
		"bones_hit":
			_add(out, &"bones_broken", target.pos, 0.6)
		"status":
			_add(out, &"stunned" if e.status == &"stunned" else map.status_sound(e.status), target.pos, 0.8)
		"interrupted":
			_add(out, &"interrupted", target.pos, CAST_VOLUME)
		"dot":
			_add(out, &"dot_tick", target.pos, DOT_VOLUME)
		"stagger":
			_add(out, &"stagger", target.pos, STAGGER_VOLUME)
		"boss_phase":
			_add(out, &"area_roar", target.pos, 1.0, 0.7)
		"floor_start":
			_add(out, &"area_roar", target.pos, 1.0, 0.55)
		"ring_start":
			_add(out, &"strike_flames", target.pos, 1.0, 0.6)
		"molt":
			_add(out, &"area_roar", target.pos, 0.7, 1.35)
		"boss_ramp":
			_add(out, &"area_roar", target.pos, 0.6, 1.2)
		"raise_fallen":
			_add(out, &"bones_rise", target.pos, 0.9, 0.7)
		"sacrifice":
			_add(out, &"bones_rise", target.pos, 0.8, 1.5)
		"hazard":
			_add(out, &"strike_thorns", target.pos, 0.9)
		"tombstone":
			_add(out, &"tombstone_fall", target.pos)
		"pickup":
			if e.kind == &"gold":
				_coin_streak = _coin_streak + 1 if sim.tick - _coin_tick <= COIN_STREAK_TICKS else 0
				_coin_tick = sim.tick
				_add(out, &"gold_pickup", target.pos, 0.8, pow(2.0, mini(_coin_streak, SoundPlayer.COIN_STREAK_MAX) / 12.0))
			else:
				_add(out, &"potion_pickup", target.pos, 0.8)
		"heal":
			# A heal that is the whole action already sounded as it started;
			# an ally healed by a party heal or a zone chimes softly.
			if e.has("healer"):
				_add(out, &"heal", target.pos, 0.45, 1.2)
			elif target.action == null or not target.action.no_hitbox:
				_add(out, &"heal", target.pos, 0.8)


static func _race_of(f: FighterState) -> StringName:
	return f.stats.race.id if f.stats.race else &"human"


static func _voice_pitch(f: FighterState) -> float:
	return SoundMap.voice_pitch(f.stats.size_percent())


## The wind-up cue for a telegraphed move, by its startup (none for a short
## or untelegraphed one).
static func windup_sound(a: ActionData) -> StringName:
	if a == null or not a.telegraphed or a.startup < WINDUP_MIN_TICKS:
		return &""
	for sound: StringName in WINDUP_LENGTHS:
		if a.startup >= WINDUP_LENGTHS[sound]:
			return sound
	return &"windup_s"


## The volume of a layer at a rung (rung 5 comes down BIG_SUPER_TRIM_DB).
static func mix(table: Array, rung: int) -> float:
	var r := ImpactWeight.clamp_rung(rung)
	var v := float(table[r - 1])
	return v * db_to_linear(BIG_SUPER_TRIM_DB) if r == ImpactWeight.RUNG_BIG_SUPER else v


## The aftermath that settles after a blow of this element.
static func aftermath_of(element: StringName) -> StringName:
	return StringName("aftermath_%s" % AFTERMATH_OF.get(element, AFTERMATH_DEFAULT))


## How a Super's start sound is played so its cut lands START_CUT_LEAD_TICKS before the first active frame:
## {delay_ms, from_ms}, or {} when the startup leaves too little of the inhale.
static func start_timing(sound: StringName, startup: int) -> Dictionary:
	var length := int(START_MS.get(sound, 0))
	var room := int(round((startup - START_CUT_LEAD_TICKS) * MS_PER_TICK))
	if room >= length:
		return {"delay_ms": room - length, "from_ms": 0}
	if room >= SUPER_START_MIN_MS:
		return {"delay_ms": 0, "from_ms": length - room}
	return {}


## The caster's effort as a Super comes out, timed to its first active frame (rungs 4 and 5 only).
func _effort(out: Array[Dictionary], f: FighterState, a: ActionData) -> void:
	var rung := ImpactWeight.rung(a)
	if rung < ImpactWeight.RUNG_SUPER:
		return
	_add(out, map.effort_sound(_race_of(f)), f.pos, mix(EFFORT_MIX, rung), _voice_pitch(f) * float(EFFORT_PITCH[rung - 1]),
		false, int(a.startup * MS_PER_TICK))


func _super_start(out: Array[Dictionary], sound: StringName, pos: Vector2i, a: ActionData) -> void:
	if sound == &"":
		return
	var timing := start_timing(sound, a.startup)
	if timing.is_empty():
		return
	_add(out, sound, pos, 1.0, 1.0, false, timing.delay_ms, timing.from_ms)


## What a hit sounds like, by its rung: the hit, and for a Skill the blast of its element, a Super's crack and
## boom and the victim's cry, an aftermath, and the kill when the blow kills (see the tables above).
func _hit_cues(out: Array[Dictionary], sim: CombatSim, e: Dictionary, target: FighterState) -> void:
	var attacker := int(e.attacker)
	var rung := ImpactWeight.rung_of_event(sim, e, int(_rung_of.get(attacker, 0)))
	var main := _add(out, map.hit_sound_for_rung(e.action, e.poise, rung), target.pos, mix(HIT_MIX, rung), 1.0, true)
	if rung >= ImpactWeight.RUNG_BIG_SUPER and not main.is_empty():
		main["dip"] = BIG_SUPER_DIP_SECONDS
	if rung >= ImpactWeight.RUNG_SPECIAL and _blast_allowed(sim, attacker, e.action):
		var element := map.element_of(e.action)
		_add(out, StringName("blast_%s" % element), target.pos, mix(BLAST_MIX, rung), 1.0, false, BLAST_DELAY_MS)
		_add(out, &"hit_super", target.pos, mix(SUPER_MIX, rung), 1.0, false, SUPER_DELAY_MS)
		_add(out, &"blast_boom", target.pos, mix(BOOM_MIX, rung), 1.0, false, BOOM_DELAY_MS)
		_add(out, map.pain_sound(_race_of(target), ActionData.Poise.SUPER), target.pos, mix(CRY_MIX, rung),
			_voice_pitch(target), false, CRY_DELAY_MS)
		if _aftermaths < MAX_AFTERMATHS_PER_TICK and mix(AFTERMATH_MIX, rung) > 0.0:
			_aftermaths += 1
			_add(out, aftermath_of(element), target.pos, mix(AFTERMATH_MIX, rung), 1.0, false,
				int(AFTERMATH_DELAY_MS[rung - 1]))
	if rung >= ImpactWeight.RUNG_ENDER and _killed.has(e.target):
		_killed.erase(e.target)
		var kill := &"kill_bone" if _race_of(target) == SKELETON else &"kill_flesh"
		_add(out, kill, target.pos, mix(KILL_MIX, rung), 1.0, false, KILL_DELAY_MS)


## Whether this blow plays its blast layers: once per action of an attacker (a Skill that hits ten times blasts
## once), and no more than MAX_BLASTS_PER_TICK in a tick.
func _blast_allowed(sim: CombatSim, attacker: int, action_id: StringName) -> bool:
	if _blasts >= MAX_BLASTS_PER_TICK:
		return false
	var serial := 0
	if attacker >= 0 and attacker < sim.fighters.size():
		serial = sim.fighters[attacker].action_serial
	var key := [serial, action_id]
	if _blasted.get(attacker, []) == key:
		return false
	_blasted[attacker] = key
	_blasts += 1
	return true


func _add(out: Array[Dictionary], sound: StringName, pos: Vector2i, volume := 1.0, pitch := 1.0, vary := false,
		delay_ms := 0, from_ms := 0) -> Dictionary:
	if sound == &"" or volume <= 0.0:
		return {}
	if vary and spread:
		pitch *= 1.0 + _rng.randf_range(-PITCH_SPREAD_PERCENT, PITCH_SPREAD_PERCENT) / 100.0
		volume *= 1.0 + _rng.randf_range(-VOLUME_SPREAD_PERCENT, VOLUME_SPREAD_PERCENT) / 100.0
	var cue := {"sound": sound, "pos": pos, "volume": volume, "pitch": pitch}
	if delay_ms > 0:
		cue["delay_ms"] = delay_ms
	if from_ms > 0:
		cue["from_ms"] = from_ms
	out.append(cue)
	return cue


## A thud in the chest for a hit on a fighter this screen plays, louder the bigger the share of Health it took.
func _hit_taken(out: Array[Dictionary], sim: CombatSim, e: Dictionary, target: FighterState) -> void:
	if e.get("damage", 0) <= 0 or not sim.fighters.find(target) in local_fighters:
		return
	var max_health := maxi(target.max_health(), 1)
	var percent := 100 * int(e.damage) / max_health
	if percent < HIT_TAKEN_MIN_PERCENT:
		return
	var share := clampf(float(percent) / HIT_TAKEN_FULL_PERCENT, 0.35, 1.0)
	_add(out, &"hit_taken", target.pos, HIT_TAKEN_VOLUME * share)
