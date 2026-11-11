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
## about 3 dB louder than a hit at the same volume, so swings are trimmed and hits lifted,
## and the quiet defense feedback is brought up to a swing's level.
const SWING_VOLUME := 0.7
const HIT_VOLUME := 1.15
const BARRIER_VOLUME := 1.3
const ARMOR_VOLUME := 1.1
const THORNS_VOLUME := 1.2
const STAGGER_VOLUME := 1.3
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
var _coin_tick := -1000
var _coin_streak := 0


## The sounds of the step the sim just took: dictionaries with `sound`,
## `pitch`, `volume` and `pos` (where it happened, in sim units).
func cues(sim: CombatSim, events: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if sim.get_instance_id() != _sim_id:
		_sim_id = sim.get_instance_id()
		_tick = -1
		_started.clear()
		_swung.clear()
	if sim.tick <= _tick:
		return out
	_tick = sim.tick
	for i in sim.fighters.size():
		_action_cues(out, i, sim.fighters[i])
	for e in events:
		_event_cues(out, sim, e)
	return out


## An attack, Skill or move makes its sound as it comes out (its first
## active frame, when the swing or the projectile appears); a parry, dodge or
## weapon swap and the flash of a Super, as it starts.
func _action_cues(out: Array[Dictionary], i: int, f: FighterState) -> void:
	if f.status != FighterState.Status.ACTION or f.action == null:
		return
	var a := f.action
	if _started.get(i, 0) < f.action_serial:
		_started[i] = f.action_serial
		if a.kind != ActionData.Kind.ATTACK:
			_add(out, map.start_sound(a), f.pos, 0.6 if a.kind != ActionData.Kind.DODGE else 0.9)
		_add(out, map.start_extra(a), f.pos)
		_add(out, windup_sound(a), f.pos, WINDUP_VOLUME)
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
			_add(out, map.hit_sound(e.action, e.poise), target.pos, HIT_VOLUME, 1.0, true)
			_hit_taken(out, sim, e, target)
			_add(out, map.hit_extra(e.gauge, e.poise), target.pos)
			if e.get("barrier", 0) > 0:
				_add(out, &"barrier_break" if target.barrier() <= 0 else &"barrier_hit", target.pos, BARRIER_VOLUME)
			elif e.get("damage", 0) > 0 and target.stats.total_defense(sim.rules) > 0:
				_add(out, &"armor_clang", target.pos, ARMOR_VOLUME)
			_add(out, map.pain_sound(_race_of(target), e.poise), target.pos, 0.9, _voice_pitch(target), true)
		"thorns":
			_add(out, &"thorns_hit", sim.fighters[e.attacker].pos, THORNS_VOLUME)
		"block":
			_add(out, map.defense_sound(e.defense, false), target.pos)
		"parry":
			if e.get("perfect", false):
				_add(out, &"parry_perfect", target.pos)
				# Its ring, in the music's key, a step higher with each Perfect parry of the streak (SoundScore.tone).
				_add(out, StringName(SoundPlayer.RING_PREFIX + str(maxi(target.perfect_streak, 1))), target.pos, RING_VOLUME)
			else:
				_add(out, map.defense_sound(e.defense, true), target.pos)
		"deflect":
			_add(out, &"deflect", sim.fighters[e.attacker].pos, 0.9)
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
			_add(out, map.status_sound(e.status), target.pos, 0.8)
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


func _add(out: Array[Dictionary], sound: StringName, pos: Vector2i, volume := 1.0, pitch := 1.0, vary := false) -> void:
	if sound == &"":
		return
	if vary and spread:
		pitch *= 1.0 + _rng.randf_range(-PITCH_SPREAD_PERCENT, PITCH_SPREAD_PERCENT) / 100.0
		volume *= 1.0 + _rng.randf_range(-VOLUME_SPREAD_PERCENT, VOLUME_SPREAD_PERCENT) / 100.0
	out.append({"sound": sound, "pos": pos, "volume": volume, "pitch": pitch})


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
