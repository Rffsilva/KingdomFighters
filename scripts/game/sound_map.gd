class_name SoundMap
extends Resource
## Which sound each action makes, from its data: its type of damage and the
## shape of its projectile, strike or area (EffectLooks), its weight (poise)
## and what it does. A new weapon or Skill gets a sound without being
## listed; the lists below only tune the exceptions. The sounds themselves
## are in audio/sfx.bank (tools/gen_audio.py, docs/content/sound-list.md).
## Data in data/audio/sound_map.tres, see docs/design/audio.md.

const LOOKS: EffectLooks = preload("res://art/style/effects.tres")

## Flying projectile shapes that sound like their own thing; any other shape
## sounds like a cast of the action's element (cast_<type>).
const FLYING_SOUNDS := {
	&"arrow": &"shot_arrow", &"knife": &"shot_throw", &"twin_knife": &"shot_throw", &"shuriken": &"shot_spin",
	&"chakram": &"shot_spin", &"axe": &"shot_axe", &"spear": &"shot_spear", &"chain": &"shot_chain",
	&"vine": &"shot_chain", &"boulder": &"shot_boulder", &"beam": &"shot_beam", &"bolt": &"shot_beam", &"tornado": &"shot_tornado",
	&"crescent": &"shot_crescent", &"ki": &"shot_ki", &"palm": &"shot_ki", &"roar": &"shot_roar",
	&"missile": &"shot_missile",
}
## Melee hit flashes of body Skills: which swing they make.
const MELEE_SWINGS := {&"fist": &"fist", &"palm": &"fist", &"kick": &"kick", &"knee": &"kick", &"crash": &"kick"}
## Damage types with a swing of their own; the others (the elements) swing as
## swing_<type>.
const PLAIN_SWINGS := [&"slash", &"blunt", &"pierce"]
## The weight of a sound by poise (ActionData.Poise): light, medium, heavy;
## Supers are heavy.
const TIERS := ["l", "m", "h", "h", "h"]

## Sound of an action's start, by action id, for the ones the rules get wrong.
@export var start_overrides := {}
## Sound of a hit, by id of the action that hit.
@export var hit_overrides := {}
## How a weapon swings, by weapon id (the part of its moves' ids before
## _light, _medium or _heavy): fist, kick, whip, slash, blunt or pierce.
@export var weapon_swings := {}
## Semitones the sound of a weapon's extra Combo ender or Unique (weapon
## customization, `<family>_ender_<kind>`, `<family>_unique_<kind>`) is moved
## by, by kind, so each new move sounds like what it is for: a breaker or a
## bolt lower and heavier, a rush, a lunge or a volley higher and quicker.
## The family's own moves keep their pitch.
const MOVE_KIND_PITCH := {
	&"breaker": -2, &"rush": 2, &"shot": 1, &"smite": -1,
	&"impale": -2, &"lunge": 2, &"cleave": -1, &"nova": -3,
	&"hook": 1, &"volley": 3, &"bolt": -3, &"repel": -1,
}
## Semitones a Skill's sound is moved by (-pitch_range to pitch_range), by
## action id, instead of the one its id gives it.
@export var pitch_overrides := {}
## The most a Skill's sound is moved by, so Skills of one category sound alike
## but not the same.
@export var pitch_range := 3
## The sound of each status effect, by status id.
@export var status_sounds := {}
## The races with a voice (pain_<race> and death_<race> in the bank). A race
## not listed cries like a human; the tests fail until each race has its own.
@export var voiced_races: Array[StringName] = [&"human", &"goblin", &"skeleton", &"orc", &"troll", &"demon", &"dragonkin"]
## Sounds that need no data: a status with none here plays this.
@export var default_status := &"status_generic"


## The sound an action makes when it starts, or &"" for none.
func start_sound(a: ActionData) -> StringName:
	if start_overrides.has(a.id):
		return start_overrides[a.id]
	match a.kind:
		ActionData.Kind.PARRY, ActionData.Kind.BLOCK:
			return &"guard_raise"
		ActionData.Kind.DODGE:
			return &"dodge"
	var type := LOOKS.element(a.id)
	if a.projectile:
		return _projectile_sound(a, type)
	if a.area_radius > 0:
		return StringName("area_" + LOOKS.area_shape(a.id))
	if a.no_hitbox:
		if a.heal > 0:
			return &"heal"
		if a.move_distance != 0:
			return &"blink" if type == &"arcane" else &"dash"
		return _buff_sound(type)
	return StringName("swing_%s_%s" % [_swing_kind(a, type), tier(a.poise)])


## A second sound laid over the start of a Super (a big one with the old Ultimate sound).
func start_extra(a: ActionData) -> StringName:
	if a.kind != ActionData.Kind.ATTACK or a.super_cost <= 0:
		return &""
	return &"ultimate_start" if ImpactWeight.rung(a) >= ImpactWeight.RUNG_BIG_SUPER else &"super_start"


## The sound of a hit, by the action that hit and its poise.
func hit_sound(action_id: StringName, poise: int) -> StringName:
	if hit_overrides.has(action_id):
		return hit_overrides[action_id]
	return StringName("hit_%s_%s" % [LOOKS.element(action_id), TIERS[clampi(poise, 0, 4)]])


## The sound of a hit on the impact ladder: rung 1 is the hit of the move's own weight (l or m), every
## rung above it the heavy hit (an override still wins).
func hit_sound_for_rung(action_id: StringName, poise: int, rung: int) -> StringName:
	if hit_overrides.has(action_id):
		return hit_overrides[action_id]
	if rung <= ImpactWeight.RUNG_COMBO:
		return hit_sound(action_id, poise)
	return StringName("hit_%s_h" % LOOKS.element(action_id))


## The element a hit of this action has (the blast of a Skill that lands is `blast_<element>`).
func element_of(action_id: StringName) -> StringName:
	return LOOKS.element(action_id)


## The sound of a parry or block that worked, by the defender's action id.
func defense_sound(defense_id: StringName, parry: bool) -> StringName:
	var look := LOOKS.defense_shape(defense_id)
	if parry:
		return StringName("parry_ok_" + look)
	return &"block_holy" if look == &"holy" else &"block_ok"


## The cry of a fighter of race `race_id` (&"" = human) hurt by a hit of
## `poise`: only Super hits make one.
func pain_sound(race_id: StringName, poise: int) -> StringName:
	if poise < ActionData.Poise.SUPER:
		return &""
	return StringName("pain_" + _voice_of(race_id))


## The effort of a fighter of race `race_id` putting a Super out (rung 4 and 5).
func effort_sound(race_id: StringName) -> StringName:
	return StringName("effort_" + _voice_of(race_id))


## The death cry of a fighter of race `race_id`.
func death_sound(race_id: StringName) -> StringName:
	return StringName("death_" + _voice_of(race_id))


## A voice sounds lower from a bigger body and higher from a smaller one.
static func voice_pitch(size_percent: int) -> float:
	return clampf(100.0 / maxf(size_percent, 1.0), 0.7, 1.4)


func _voice_of(race_id: StringName) -> String:
	return String(race_id) if race_id in voiced_races else "human"


func status_sound(status_id: StringName) -> StringName:
	return status_sounds.get(status_id, default_status)


## Pitch multiplier of a Skill's sound: its id moves it up or down a few
## semitones, the same every time. Weapon attacks keep their pitch.
func pitch_for(a: ActionData) -> float:
	var steps := 0
	if pitch_overrides.has(a.id):
		steps = pitch_overrides[a.id]
	elif MOVE_KIND_PITCH.has(move_kind(a.id)):
		steps = MOVE_KIND_PITCH[move_kind(a.id)]
	elif a.is_special or a.is_gauge_move:
		steps = int(String(a.id).hash() % (2 * pitch_range + 1)) - pitch_range
	return pow(2.0, steps / 12.0)


## The kind of a weapon's extra ender or Unique from its id (`war_hammer_ender_rush`
## is &"rush"), or &"" for any other action.
static func move_kind(action_id: StringName) -> StringName:
	var s := String(action_id)
	for marker in ["_ender_", "_unique_"]:
		var i := s.rfind(marker)
		if i >= 0:
			return StringName(s.substr(i + marker.length()))
	return &""


static func tier(poise: int) -> String:
	return TIERS[clampi(poise, 0, 4)]


## Every sound the data names (the tests check the bank has them).
func names_in_data() -> Array:
	var out := []
	for v in start_overrides.values() + hit_overrides.values() + status_sounds.values():
		if not out.has(v):
			out.append(v)
	out.append(default_status)
	for race in voiced_races:
		out.append(StringName("pain_" + race))
		out.append(StringName("death_" + race))
		out.append(StringName("effort_" + race))
	return out


func _projectile_sound(a: ActionData, type: StringName) -> StringName:
	var shape := LOOKS.projectile_shape(a.id, a.projectile.speed)
	if a.projectile.speed == 0:
		return StringName("strike_" + shape)
	if shape in EffectLooks.GROUND_SHAPES:
		return StringName("ground_" + shape)
	return FLYING_SOUNDS.get(shape, StringName("cast_" + type))


func _buff_sound(type: StringName) -> StringName:
	match type:
		&"holy", &"sacred":
			return &"buff_ward"
		&"nature":
			return &"buff_nature"
		&"arcane", &"ice":
			return &"buff_arcane"
		&"lightning":
			return &"buff_haste"
	return &"buff_power"


## fist, kick, whip, slash, blunt, pierce or an element.
func _swing_kind(a: ActionData, type: StringName) -> String:
	var weapon := _weapon_of(a.id)
	if weapon_swings.has(weapon):
		return weapon_swings[weapon]
	var shape := LOOKS.melee_shape(a.id)
	if MELEE_SWINGS.has(shape):
		return MELEE_SWINGS[shape]
	return String(type)


## The weapon a move belongs to: its id without _light, _medium or _heavy.
static func _weapon_of(action_id: StringName) -> String:
	var s := String(action_id)
	for suffix in ["_light", "_medium", "_heavy"]:
		if s.ends_with(suffix):
			return s.trim_suffix(suffix)
	# An extra ender is a Combo hit of its weapon and swings like it.
	var i := s.rfind("_ender_")
	if i >= 0:
		return s.substr(0, i)
	return ""
