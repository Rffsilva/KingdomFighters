class_name SkillStaging
extends RefCounted
## Skill staging (skill look pass 2026-11-12, project files specs/skill-look-pass.md, requirements 2, 4, 6):
## what a Skill looks like besides its projectile or area. View only: the sim, hitboxes and frame data never
## read this. Every size comes from the rung (ImpactWeight) or the action's data, never from one Skill.
##
## - **Strike shapes** for weapon Skills that had none (no projectile, no area, no melee look): chosen from the
##   data by `strike_shape` (a rush leaves an afterimage chain, then the hit draws as a ghost weapon arc, a
##   phantom slam or a thrust lance at the hitbox's reach times the rung's STRIKE_SCALE).
## - **Cast marks**: through a Skill's startup (rung 3 and up) a mark on the floor and an aura on the caster
##   in the caster's archetype's signature (docs/design/art-style.md, the archetype table).
## - **Aftermath**: when a Skill's active frames end, a decal where it struck, lingering by rung
##   (ImpactFx.add_aftermath: crater, frost, scorched glyph, wet stain, burnt line, pale sigil).
## - **Sky moment**: a big (rung 5) area or rain Super of the followed fighter washes the dimmed world in its
##   element and pulls the camera out, springing back as its first hit lands.
## Reduced effects keeps the shapes and drops the wash, the camera move and the decals.

const ArenaView := preload("res://scripts/game/arena_view.gd")

## Strike shapes (the look of a shapeless weapon Skill) and the cast-only look of a Skill with no hitbox.
const ARC := &"arc"
const RUSH := &"rush"
const SLAM := &"slam"
const LANCE := &"lance"
const CAST := &"cast"
const STRIKE_SHAPES := [ARC, RUSH, SLAM, LANCE]

## A Skill that carries its user this far (px) or more is a rush.
const RUSH_MIN_PX := 100
## A hitbox this long (px) or more is drawn as a lance whatever its element (breaths, long lunges).
const LANCE_MIN_REACH := 150
## Elements whose strike is a phantom slam (a blunt blow comes down) and a thrust lance.
const SLAM_ELEMENTS := [&"blunt"]
const LANCE_ELEMENTS := [&"pierce"]

## The arc: how far it opens past the hitbox's own width (radians), the most it opens, and the crescent's
## thickness as a share of its radius.
const ARC_OPEN := 0.85
const ARC_OPEN_MAX := 1.7
const ARC_THICK := 0.3
const ARC_STEPS := 18
## The slam: ticks the phantom head falls before the first active frame, the height it falls from at
## rung 3 (grown by the rung's scale) and the head's size.
const SLAM_LEAD := 8
const SLAM_DROP := 90.0
const SLAM_HEAD := 26.0
## The lance: its length past the reach, the root's width as a share of the hitbox's width, ticks it shoots out.
const LANCE_LENGTH := 1.6
const LANCE_ROOT := 0.9
const LANCE_GROW := 3
## Reach effects (a weapon move whose box is longer than its weapon): the width of the lance and the hook's
## line (px), ticks the effect shows before the first active frame (it is full by then), ticks it lingers
## after the last (a hook drags back over them), the hook's waves and its claw's size as a share of the
## reach, and how far a hook has dragged back by the end of its linger (share of its length).
const REACH_WIDTH := 12.0
const REACH_LEAD := 3
const REACH_LINGER := 8
const HOOK_WAVES := 1.5
const HOOK_WAVE_SIZE := 0.05
const HOOK_CLAW := 0.12
const HOOK_DRAG := 0.55
## The wave: its crescent's radius as a share of the reach, how far it opens (radians), its thickness.
const WAVE_SIZE := 0.3
const WAVE_OPEN := 1.3
const WAVE_THICK := 0.35
## The rush streak behind a rushing fighter: lines and their length per rung scale.
const RUSH_LINES := 5
const RUSH_STREAK := 70.0
## Afterimage alpha of a rush (the colour is the Skill's glow).
const RUSH_GHOST_ALPHA := 0.62

## The Cleric's aura: its halo's radius at rung 3 and its column of light's opacity; the Scholar's runes
## written in the air: each rune's half size and the ring they turn on (V6 join pass: both read too faint).
const CLERIC_HALO := 21.0
const CLERIC_COLUMN_ALPHA := 0.3
const SCHOLAR_RUNE := 8.0
const SCHOLAR_RUNE_RING := 42.0
## Cast mark: ticks it fades out into the active frames, and how much of its size it starts at.
const CAST_FADE := 6
const CAST_START := 0.55
## While a boss shows a telegraph, players' staging yields: drawn at this share of its opacity.
const TELEGRAPH_YIELD := 0.4

## The sky moment: ticks the pull eases in and out, the most it holds waiting for the first hit.
const SKY_IN := 8
const SKY_OUT := 14
const SKY_HOLD_MAX := 90
## Aftermath decals merge into a scar this close (px) laid this recently (ticks), instead of doubling it.
const AFTERMATH_MERGE_PX := 50
const AFTERMATH_MERGE_TICKS := 40

## A Skill's archetype and colours come from SkillShapes (`archetype_of`, `colors_of`): one rule for both files.
## Area looks that are themselves a mark on the floor: the cast mark hands over to them at the first
## active frame instead of fading on top of them.
const FLOOR_MARK_AREAS := [&"rune_ring", &"clock", &"holy_light", &"frost", &"bloom"]
## Area looks whose cracks already linger on the floor (SkillShapes.note_quake): no aftermath decal on top.
const OWN_AFTERMATH_AREAS := [&"quake"]

## Off (a look-book switch for before and after shots): nothing staged, every Skill as before the pass.
static var off := false

var v: ArenaView
## Per fighter: the serial whose aftermath was laid.
var _after_serial := {}
## The sky moment: {fighter, serial, rung, colors, age, out (ticks into the return, -1 holding)} or {}.
var sky := {}
## Share of opacity players' staging is drawn at this step (TELEGRAPH_YIELD while a boss telegraphs).
var yield_share := 1.0


func _init(view: ArenaView) -> void:
	v = view


func clear() -> void:
	_after_serial.clear()
	sky = {}


# --- From the data ---

## The strike shape a Skill is drawn with: &"" when its projectile, area or melee look already shows it.
static func strike_shape(a: ActionData, looks: EffectLooks) -> StringName:
	if a == null or a.projectile != null or a.area_radius > 0 or looks.melee_shape(a.id) != &"":
		return &""
	if absi(a.move_distance) >= RUSH_MIN_PX:
		return RUSH
	if a.no_hitbox or a.reach <= 0:
		return &""
	return hit_form(a, looks)


## How a Skill's hit is drawn, ignoring how it moves: a thrust lance, a phantom slam or a ghost arc.
static func hit_form(a: ActionData, looks: EffectLooks) -> StringName:
	var element := looks.element(a.id)
	if element in LANCE_ELEMENTS or a.reach >= LANCE_MIN_REACH:
		return LANCE
	if element in SLAM_ELEMENTS:
		return SLAM
	# A long straight rush lands as a thrust whatever element its name earned it (Wraith Thrust is arcane).
	if absi(a.move_distance) >= LANCE_MIN_REACH:
		return LANCE
	return ARC


## What shows a Skill on screen, for the check that none is left shapeless: projectile, area, melee,
## one of the strike shapes, or cast (a Skill with no hitbox: its cast mark and its buff's or heal's aura).
static func look_kind(a: ActionData, looks: EffectLooks) -> StringName:
	if a.projectile != null:
		return &"projectile"
	if a.area_radius > 0:
		return &"area"
	if looks.melee_shape(a.id) != &"":
		return &"melee"
	var shape := strike_shape(a, looks)
	if shape != &"":
		return shape
	return CAST if a.no_hitbox or a.reach <= 0 else &""


## Whether a Skill gets the sky moment: a big Super whose blow falls on an area (an area, a rain or a
## strike from above).
static func sky_worthy(a: ActionData) -> bool:
	if a == null or ImpactWeight.rung(a) < ImpactWeight.RUNG_BIG_SUPER:
		return false
	if a.area_radius > 0:
		return true
	return a.projectile != null and (a.projectile.rain_count > 0 or a.projectile.speed == 0)


## The afterimages a rushing Skill leaves this tick ({} for none), for CharacterPainter.rush_ghost.
func rush_ghost(f: FighterState) -> Dictionary:
	if off:
		return {}
	if f.status != FighterState.Status.ACTION or f.action == null:
		return {}
	var a := f.action
	if SuperStages.owns(a):
		return v._supers.ghost(f)
	if strike_shape(a, ArenaView.LOOKS) != RUSH:
		return {}
	var k := f.action_tick - a.move_start
	if k < 0 or k >= a.move_frames:
		return {}
	var r := ImpactWeight.rung(a)
	if ImpactWeight.rush_ghosts(r) <= 0:
		return {}
	var colors: Array = SkillShapes.colors_of(a, f.stats)
	return {"color": Color(colors[0], RUSH_GHOST_ALPHA * yield_share), "every": ImpactWeight.rush_ghost_every(r),
		"most": ImpactWeight.rush_ghosts(r), "life": ImpactWeight.rush_ghost_life(r)}


# --- Each sim step ---

## Lays aftermath decals as Skills' active frames end, follows the sky moment and checks for a boss's
## telegraph (players' staging yields to it).
func step(sim: CombatSim, events: Array[Dictionary]) -> void:
	if off:
		return
	yield_share = 1.0
	for i in sim.fighters.size():
		var f := sim.fighters[i]
		if f.status != FighterState.Status.ACTION or f.action == null:
			continue
		if f.action.telegraphed and f.phase() == FighterState.Phase.STARTUP:
			yield_share = TELEGRAPH_YIELD
		if f.phase() == FighterState.Phase.RECOVERY and _after_serial.get(i, -1) != f.action_serial:
			_after_serial[i] = f.action_serial
			_lay_aftermath(sim, f)
	_step_sky(sim, events)


func _lay_aftermath(sim: CombatSim, f: FighterState) -> void:
	var a := f.action
	var r := ImpactWeight.rung(a)
	if r < ImpactWeight.RUNG_SPECIAL or a.no_hitbox or BossRules.is_boss(f):
		return
	if a.projectile != null and a.area_radius <= 0:
		return  # A projectile's aftermath is its hits' scars.
	if a.area_radius > 0 and ArenaView.LOOKS.area_shape(a.id) in OWN_AFTERMATH_AREAS:
		return  # Its own cracks linger (SkillShapes.draw_marks): one decal, not two.
	if SuperStages.owns(a):
		return  # A restaged Super lays its own after (SuperStages).
	var at := f.pos
	if a.area_radius <= 0:
		var reach := float(f.stats.radius() + f.stats.scaled(a.reach)) * 0.8
		at += Vector2i(Vector2(Facing.VECTORS[f.facing]) / Facing.SCALE * reach * CombatSim.UNITS_PER_PX)
	v._fx.add_aftermath(at, aftermath_type(a), r, f.facing, sim.tick)


## The decal a Skill leaves: a poison's wet stain, else its element's.
static func aftermath_type(a: ActionData) -> StringName:
	if a.hit_status != null and String(a.hit_status.id).contains("poison"):
		return &"poison"
	return ArenaView.LOOKS.element(a.id)


func _step_sky(sim: CombatSim, events: Array[Dictionary]) -> void:
	var reduced := ViewSettings.reduced_effects_on()
	if v.super_beat_active():
		var i := v.super_beat_fighter()
		if i >= 0 and i < sim.fighters.size():
			var f := sim.fighters[i]
			if f.action != null and sky_worthy(f.action) and (sky.is_empty() or sky.serial != f.action_serial) \
					and not reduced:
				sky = {"fighter": i, "serial": f.action_serial, "rung": ImpactWeight.rung(f.action),
					"colors": SkillShapes.colors_of(f.action, f.stats), "age": 0, "out": -1}
	if sky.is_empty():
		return
	sky.age += 1
	if int(sky.out) < 0:
		var f := sim.fighters[int(sky.fighter)] if int(sky.fighter) < sim.fighters.size() else null
		var landed := false
		for e in events:
			if e.type == "hit" and int(e.get("attacker", -1)) == int(sky.fighter):
				landed = true
		var gone: bool = f == null or f.status != FighterState.Status.ACTION or f.action_serial != int(sky.serial)
		if landed or gone or int(sky.age) >= SKY_HOLD_MAX:
			sky.out = 0
	else:
		sky.out += 1
		if int(sky.out) >= SKY_OUT:
			sky = {}


## How far the sky moment is on, 0 to 1 (eases in, holds, eases out).
func sky_envelope() -> float:
	if sky.is_empty():
		return 0.0
	var inn := clampf(float(sky.age) / SKY_IN, 0.0, 1.0)
	if int(sky.out) < 0:
		return inn * inn * (3.0 - 2.0 * inn)
	var o := 1.0 - clampf(float(sky.out) / SKY_OUT, 0.0, 1.0)
	return minf(inn, o * o)


## How much the sky moment scales the world (1.0: none; under 1: pulled out).
func pull_factor() -> float:
	if off:
		return 1.0
	if sky.is_empty():
		return 1.0
	var pct := ImpactWeight.sky_pull_percent(int(sky.rung), ViewSettings.reduced_effects_on())
	return 1.0 - pct / 100.0 * sky_envelope()


# --- Drawing ---

## The element wash of the sky moment over the dimmed world (drawn after the dim, before the caster).
func draw_sky_wash(rect: Rect2) -> void:
	if off:
		return
	if sky.is_empty():
		return
	var a := ImpactWeight.sky_wash(int(sky.rung), ViewSettings.reduced_effects_on()) * sky_envelope()
	if a <= 0.0:
		return
	var colors: Array = sky.colors
	# A wash from the top, strongest above (the sky), thinning to the floor; a pale band of the core colour.
	var top := rect.position
	var size := rect.size
	var deep := Color(colors[0], a)
	var thin := Color(colors[0], a * 0.35)
	v.draw_primitive(PackedVector2Array([top, top + Vector2(size.x, 0), top + size]),
		PackedColorArray([deep, deep, thin]), PackedVector2Array())
	v.draw_primitive(PackedVector2Array([top, top + size, top + Vector2(0, size.y)]),
		PackedColorArray([deep, thin, thin]), PackedVector2Array())
	var band := top.y + size.y * 0.18
	v.draw_line(Vector2(top.x, band), Vector2(top.x + size.x, band), Color(colors[1], a * 0.5), 3.0)


## Under the fighter: the cast mark on the floor through the startup of a Skill (rung 3 and up).
func draw_cast_floor(f: FighterState, feet: Vector2) -> void:
	if off:
		return
	var c := _cast(f)
	if c.is_empty():
		return
	var r: float = c.radius
	var colors: Array = c.colors
	var al: float = c.alpha
	var cp: float = c.p
	var tick: int = v.sim.tick
	var seed: int = f.action_serial % 97
	var ink := ArenaView.STYLE.ink
	match c.archetype:
		&"barbarian":
			# Floor cracks splitting out from the feet, a dust ring rolling out.
			v.draw_set_transform(feet, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
			v._floor_wash(r * 0.8, Color(ink, 0.6 * al))
			var dust := r * (0.6 + 0.5 * cp)
			v._arc(Vector2.ZERO, dust, 0.0, TAU, 24, Color(ink, 0.55 * al), 9.0)
			v._arc(Vector2.ZERO, dust, 0.0, TAU, 24, Color(colors[0], 0.9 * al), 5.0)
			v._arc(Vector2.ZERO, dust, 0.0, TAU, 24, Color(ArenaView.STYLE.bone, 0.6 * al), 2.0)
			v.draw_set_transform(Vector2.ZERO)
			v._fx._scar_cracks(feet, r * (0.6 + 0.7 * cp), seed, colors, al, 7)
			for n in 6:
				var ang := TAU * (n + v._hash(n + seed, 31)) / 6.0
				var at: Vector2 = v._ground(feet, Vector2.from_angle(ang) * dust)
				v._facet(at - Vector2(0, 4.0 * cp), 4.0 + 3.0 * v._hash(n, seed), Color(ArenaView.STYLE.bone, 0.7 * al))
		&"wizard":
			# A glyph circle: a double ring, a six-point star and ticks, turning slowly.
			v.draw_set_transform(feet, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
			v._floor_wash(r, Color(colors[0], 0.25 * al))
			v._arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(ink, 0.7 * al), 5.0)
			v._arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(colors[0], al), 2.5)
			v._arc(Vector2.ZERO, r * 0.78, 0.0, TAU, 28, Color(colors[1], 0.8 * al), 1.5)
			var turn := tick * 0.02
			for k in 2:
				var tri := PackedVector2Array()
				for n in 4:
					var ang := turn + TAU * n / 3.0 + PI / 3.0 * k
					tri.append(Vector2.from_angle(ang) * r * 0.74)
				v.draw_polyline(tri, Color(colors[1], 0.85 * al), 2.0)
			for n in 12:
				var ang := -turn * 1.5 + TAU * n / 12.0
				v.draw_line(Vector2.from_angle(ang) * r * 0.82, Vector2.from_angle(ang) * r * 0.94, Color(colors[1], al), 2.0)
			v.draw_set_transform(Vector2.ZERO)
		&"ranger":
			# White streaks drawn in to the feet, and a reticle where the shot will land.
			for n in 6:
				var ang := TAU * (n + v._hash(n + seed, 3)) / 6.0
				var out := r * (1.3 - cp * 0.5)
				var from: Vector2 = v._ground(feet, Vector2.from_angle(ang) * out)
				var to: Vector2 = v._ground(feet, Vector2.from_angle(ang) * out * 0.45)
				v.draw_line(from, to, Color(ArenaView.STYLE.flash, 0.7 * al), 3.0)
			var spot: Vector2 = v._ground(feet, Vector2(Facing.VECTORS[f.facing]) / Facing.SCALE * (r * 1.4))
			v.draw_set_transform(spot, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
			v._arc(Vector2.ZERO, r * 0.35, 0.0, TAU, 16, Color(ink, 0.6 * al), 4.0)
			v._arc(Vector2.ZERO, r * 0.35, 0.0, TAU, 16, Color(colors[1], al), 2.0)
			for n in 4:
				var d := Vector2.from_angle(PI * 0.5 * n)
				v.draw_line(d * r * 0.2, d * r * 0.5, Color(colors[1], al), 2.0)
			v.draw_set_transform(Vector2.ZERO)
		&"cleric":
			# A ring of light with rays standing round the caster.
			v.draw_set_transform(feet, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
			v._floor_wash(r, Color(colors[1], 0.3 * al))
			v._arc(Vector2.ZERO, r, 0.0, TAU, 28, Color(colors[0], al), 3.0)
			for n in 8:
				var d := Vector2.from_angle(TAU * n / 8.0 + tick * 0.01)
				v.draw_line(d * r * 0.55, d * r * 0.95, Color(colors[1], 0.7 * al), 3.0)
			v.draw_set_transform(Vector2.ZERO)
		&"gladiator":
			# Ink splashes round the feet and a crescent smear half round them.
			for n in 5:
				var ang := TAU * (n + v._hash(n + seed, 5)) / 5.0
				var at: Vector2 = v._ground(feet, Vector2.from_angle(ang) * r * (0.6 + 0.4 * v._hash(n + seed, 7)))
				v._facet(at, 6.0 + 7.0 * v._hash(n + seed, 9) * (0.5 + 0.5 * cp), Color(ink, 0.6 * al))
			var face := (Vector2(Facing.VECTORS[f.facing]) / Facing.SCALE).angle()
			v.draw_set_transform(feet, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
			v._arc(Vector2.ZERO, r * 0.85, face - 1.4 * cp, face + 1.4 * cp, 16, Color(ink, 0.6 * al), 10.0)
			v._arc(Vector2.ZERO, r * 0.85, face - 1.4 * cp, face + 1.4 * cp, 16, Color(colors[0], al), 6.0)
			v.draw_set_transform(Vector2.ZERO)
		&"crusader":
			# The ground catches fire round the caster: a ring of small flames and a scorched wash.
			v.draw_set_transform(feet, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
			v._floor_wash(r, Color(ink, 0.4 * al))
			v.draw_set_transform(Vector2.ZERO)
			var fire: Array = ArenaView.STYLE.type_colors(&"fire")
			var flames := 7
			for n in flames:
				var ang := TAU * n / flames + seed
				var base: Vector2 = v._ground(feet, Vector2.from_angle(ang) * r * 0.8)
				v._draw_flame(base, 10.0 + 10.0 * cp, fire, al, n + seed)
		&"druid":
			# Vines curling out over the floor, spores lifting off them.
			for n in 5:
				var ang := TAU * n / 5.0 + seed
				var vine := PackedVector2Array()
				for k in 9:
					var u := float(k) / 8.0 * cp
					var curl := ang + u * 1.6
					vine.append(v._ground(feet, Vector2.from_angle(curl) * r * (0.25 + 0.85 * u)))
				v.draw_polyline(vine, Color(ink, 0.6 * al), 5.0)
				v.draw_polyline(vine, Color(colors[0], al), 3.0)
				v._facet(vine[vine.size() - 1], 3.0, Color(colors[1], al))
				var rise := fmod(tick / 30.0 + v._hash(n + seed, 11), 1.0)
				v._facet(vine[4] - Vector2(0, 30.0 * rise), 2.0, Color(colors[1], al * (1.0 - rise)))
		&"assassin":
			# A frost ring closing in, shards pointing at the feet.
			var ice: Array = ArenaView.STYLE.type_colors(&"ice")
			var rr := r * (1.25 - 0.45 * cp)
			v.draw_set_transform(feet, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
			v._arc(Vector2.ZERO, rr, 0.0, TAU, 28, Color(ink, 0.6 * al), 5.0)
			v._arc(Vector2.ZERO, rr, 0.0, TAU, 28, Color(ice[1], al), 2.5)
			v.draw_set_transform(Vector2.ZERO)
			for n in 6:
				var d := Vector2.from_angle(TAU * n / 6.0 + seed)
				var tip: Vector2 = v._ground(feet, d * rr * 0.7)
				var base: Vector2 = v._ground(feet, d * rr * 1.05)
				var s := d.orthogonal() * 4.0
				v._inked(PackedVector2Array([tip, base + s, base - s]), Color(ice[0], al), 1.5)
		&"scholar":
			# A rune ring on the floor; the runes themselves are written in the air (the aura).
			v.draw_set_transform(feet, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
			v._arc(Vector2.ZERO, r * 0.9, 0.0, TAU, 28, Color(ink, 0.6 * al), 4.0)
			v._arc(Vector2.ZERO, r * 0.9, 0.0, TAU * cp, 28, Color(colors[1], al), 2.0)
			v.draw_set_transform(Vector2.ZERO)
		&"monk":
			# A pulse ring rolling out and a few sparks of lightning on the floor.
			var bolt: Array = ArenaView.STYLE.type_colors(&"lightning")
			v.draw_set_transform(feet, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
			var pulse := fmod(cp * 2.0, 1.0)
			v._arc(Vector2.ZERO, r * (0.4 + 0.8 * pulse), 0.0, TAU, 24, Color(bolt[1], al * (1.0 - pulse)), 3.0)
			v.draw_set_transform(Vector2.ZERO)
			for n in 3:
				var ang := TAU * v._hash(tick / 3 + n, seed)
				v._draw_bolt(v._ground(feet, Vector2.from_angle(ang) * r * 0.3), v._ground(feet, Vector2.from_angle(ang) * r),
					Color(bolt[1], al), 2.0, tick + n)
		_:
			v.draw_set_transform(feet, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
			v._arc(Vector2.ZERO, r * 0.8, 0.0, TAU, 24, Color(colors[0], 0.8 * al), 3.0)
			v.draw_set_transform(Vector2.ZERO)


## Over the fighter: the caster's aura through the startup, in its archetype's signature.
func draw_cast_aura(f: FighterState, feet: Vector2) -> void:
	if off:
		return
	var c := _cast(f)
	if c.is_empty():
		return
	var colors: Array = c.colors
	var al: float = c.alpha
	var cp: float = c.p
	var tick: int = v.sim.tick
	var head: float = v._head_top(f)
	var chest := feet - Vector2(0, head * 0.55)
	var scale: float = c.radius / ImpactWeight.cast_radius(ImpactWeight.RUNG_SPECIAL)
	match c.archetype:
		&"barbarian":
			# Dust and grit rising off the body as it braces.
			for n in 6:
				var rise := fmod(tick / 20.0 + v._hash(n, 13), 1.0)
				var at := feet + Vector2((v._hash(n, 15) - 0.5) * 50.0 * scale, -head * rise)
				v._facet(at, 3.0 * scale * (1.0 - rise), Color(ArenaView.STYLE.bone, 0.6 * al * (1.0 - rise)))
		&"wizard":
			# Motes spiralling up round the caster.
			for n in 6:
				var ang := tick * 0.12 + TAU * n / 6.0
				var up := fmod(tick / 40.0 + n / 6.0, 1.0)
				var at := feet + Vector2(cos(ang) * 26.0 * scale, sin(ang) * 8.0 - head * up)
				v._facet(at, 3.0, Color(colors[1], al))
		&"cleric":
			# A halo over the head and a soft column of light.
			var top := feet - Vector2(0, head + 10.0)
			v.draw_line(feet, top - Vector2(0, 40.0 * scale), Color(colors[1], CLERIC_COLUMN_ALPHA * al), 38.0 * scale)
			v.draw_set_transform(top, 0.0, Vector2(1.0, 0.35))
			v._arc(Vector2.ZERO, CLERIC_HALO * scale, 0.0, TAU, 20, Color(ArenaView.STYLE.ink, 0.6 * al), 8.0)
			v._arc(Vector2.ZERO, CLERIC_HALO * scale, 0.0, TAU, 20, Color(ArenaView.STYLE.grace, al), 5.0)
			v._arc(Vector2.ZERO, CLERIC_HALO * scale, 0.0, TAU, 20, Color(ArenaView.STYLE.grace_pale, al), 2.0)
			v.draw_set_transform(Vector2.ZERO)
		&"gladiator":
			# A crescent smear swept across the chest.
			var face := (Vector2(Facing.VECTORS[f.facing]) / Facing.SCALE).angle()
			v._arc(chest, 30.0 * scale, face + 2.0, face + 2.0 + 2.2 * cp, 14, Color(colors[0], 0.7 * al), 4.0)
		&"crusader":
			# Embers rising off the body.
			var fire: Array = ArenaView.STYLE.type_colors(&"fire")
			for n in 7:
				var rise := fmod(tick / 25.0 + v._hash(n, 17), 1.0)
				var at := feet + Vector2((v._hash(n, 19) - 0.5) * 44.0 * scale + sin(tick * 0.1 + n) * 4.0, -head * 1.2 * rise)
				v._facet(at, 2.5 * (1.0 - rise * 0.5), Color(fire[1], al * (1.0 - rise)))
		&"druid":
			# Spores drifting up.
			for n in 6:
				var rise := fmod(tick / 45.0 + v._hash(n, 21), 1.0)
				var at := feet + Vector2((v._hash(n, 23) - 0.5) * 60.0 * scale + sin(tick * 0.05 + n) * 8.0, -head * rise)
				v._facet(at, 3.0, Color(colors[1], al * (1.0 - rise)))
		&"assassin":
			# Frost shards turning round the body.
			var ice: Array = ArenaView.STYLE.type_colors(&"ice")
			for n in 4:
				var ang := -tick * 0.15 + TAU * n / 4.0
				var at := chest + Vector2(cos(ang) * 26.0 * scale, sin(ang) * 10.0)
				var d := Vector2.from_angle(ang + PI * 0.5) * 7.0
				v._inked(PackedVector2Array([at + d, at + d.orthogonal() * 0.35, at - d * 0.4]), Color(ice[1], al), 1.2)
		&"scholar":
			# Runes written in the air: short strokes in a ring at chest height, turning.
			for n in 5:
				var ang := tick * 0.04 + TAU * n / 5.0
				var at := chest + Vector2(cos(ang) * SCHOLAR_RUNE_RING * scale, sin(ang) * 14.0 - 8.0)
				var w := SCHOLAR_RUNE
				var glyph := PackedVector2Array([at + Vector2(-w, -w), at + Vector2(w, -w * 0.2), at + Vector2(-w * 0.4, w * 0.4),
					at + Vector2(w * 0.6, w)])
				v.draw_polyline(glyph, Color(ArenaView.STYLE.ink, 0.7 * al), 6.0)
				v.draw_polyline(glyph, Color(colors[1], al), 3.0)
		&"monk":
			# Lightning crackling round the body.
			var bolt: Array = ArenaView.STYLE.type_colors(&"lightning")
			for n in 2:
				var ang := TAU * v._hash(tick / 2 + n * 5, 29)
				var from := chest + Vector2.from_angle(ang) * 10.0
				v._draw_bolt(from, from + Vector2.from_angle(ang) * 26.0 * scale, Color(bolt[1], al), 2.0, tick + n)


## Whether a cast mark is drawn under this fighter now (the area's own charge then keeps only its reach ring).
func casting(f: FighterState) -> bool:
	return not off and not _cast(f).is_empty()


## What the cast mark draws now ({} for none): its archetype, colours, radius, opacity and progress 0 to 1.
func _cast(f: FighterState) -> Dictionary:
	if f.status != FighterState.Status.ACTION or f.action == null or BossRules.is_boss(f):
		return {}
	var a := f.action
	if a.kind != ActionData.Kind.ATTACK or SuperStages.owns(a):
		return {}  # A restaged Super draws its own before (SuperStages).
	var r := ImpactWeight.rung(a)
	var radius := ImpactWeight.cast_radius(r)
	if radius <= 0.0 or a.startup <= 1:
		return {}
	var t := f.action_tick
	var alpha := ImpactWeight.cast_alpha(r) * yield_share
	var p := clampf(float(t) / float(a.startup), 0.0, 1.0)
	if t >= a.startup:
		if a.area_radius > 0 and ArenaView.LOOKS.area_shape(a.id) in FLOOR_MARK_AREAS:
			return {}  # Its area is itself a mark on the floor: the cast mark hands over, no double circle.
		var out := t - a.startup
		if out >= CAST_FADE:
			return {}
		alpha *= 1.0 - float(out) / CAST_FADE
	else:
		alpha *= clampf(p * 3.0, 0.0, 1.0)
	return {"archetype": SkillShapes.archetype_of(a, f.stats), "colors": SkillShapes.colors_of(a, f.stats),
		"radius": radius * (CAST_START + (1.0 - CAST_START) * p), "alpha": alpha, "p": p}


## The strike shape of a shapeless weapon Skill, in front of its user through AF and the linger.
func draw_strike(f: FighterState, feet: Vector2) -> void:
	if off:
		return
	if f.status != FighterState.Status.ACTION or f.action == null:
		return
	var a := f.action
	var shape := strike_shape(a, ArenaView.LOOKS)
	if shape == &"" or SuperStages.owns(a):
		return
	var r := ImpactWeight.rung(a)
	if ImpactWeight.strike_scale(r) <= 0.0:
		return
	var colors: Array = SkillShapes.colors_of(a, f.stats)
	if shape == RUSH:
		_draw_rush_streak(f, feet, r, colors)
		if a.no_hitbox or a.reach <= 0:
			return
		shape = hit_form(a, ArenaView.LOOKS)
	var since := f.action_tick - a.startup
	var linger := ImpactWeight.strike_linger(r)
	var lead := SLAM_LEAD if shape == SLAM else 0
	if since < -lead or since >= a.active + linger:
		return
	var alpha := 1.0 if since < a.active else 1.0 - float(since - a.active) / maxf(linger, 1.0)
	alpha *= yield_share
	var t := clampf(float(since + 1) / maxf(a.active, 1.0), 0.0, 1.0)
	# A flurry re-sweeps on every rehit, turning the other way each time.
	var turn := 1.0
	if a.rehit_interval > 0 and since >= 0 and since < a.active:
		var n := since / a.rehit_interval
		t = clampf(float(since % a.rehit_interval + 1) / a.rehit_interval, 0.0, 1.0)
		turn = 1.0 if n % 2 == 0 else -1.0
	var front := float(f.stats.radius()) + float(f.stats.scaled(maxi(a.reach, 12))) * 0.8
	var scale := ImpactWeight.strike_scale(r)
	var width := ImpactWeight.strike_width(r)
	match shape:
		ARC:
			_draw_arc(f, feet, front * scale, width, a, colors, alpha, t, turn, since)
		LANCE:
			_draw_lance(f, feet, front * scale * LANCE_LENGTH, width, a, colors, alpha, since)
		SLAM:
			_draw_slam(f, feet, front, scale, width, colors, alpha, since)


## --- Reach effects: a weapon move's box drawn to its far end ---

## The reach effect of a weapon move (&"" for none): its shape in EffectLooks.reach_shapes.
static func reach_shape(a: ActionData, looks: EffectLooks) -> StringName:
	return looks.reach_shape(a.id) if a != null else &""


## How far from the fighter's center (px) the effect reaches: the hit box's far end, from its data.
static func reach_length(a: ActionData, stats: FighterStats) -> float:
	return float(stats.radius() + stats.scaled(a.reach))


## The effect's far end on the floor (px from the fighter's center, sim axes) at a facing.
static func reach_end(a: ActionData, stats: FighterStats, facing: int) -> Vector2:
	return Vector2(Facing.VECTORS[facing]).normalized() * reach_length(a, stats)


## The ticks of the action the effect is drawn in: from REACH_LEAD before the first active frame to the end
## of the linger. Returns [first, last) as action ticks.
static func reach_window(a: ActionData) -> Vector2i:
	return Vector2i(a.startup - REACH_LEAD, a.startup + a.active + REACH_LINGER)


## Whether the effect covers the hit box at a facing: it is drawn through every active frame and its far end
## is within `slack` px of the box's far end, along the box's line.
static func reach_covers(a: ActionData, stats: FighterStats, looks: EffectLooks, facing: int, box_end: Vector2, slack := 4.0) -> bool:
	if reach_shape(a, looks) == &"":
		return false
	var w := reach_window(a)
	if w.x > a.startup or w.y < a.startup + a.active:
		return false
	return reach_end(a, stats, facing).distance_to(box_end) <= slack


## Draws a weapon move's reach effect through its active frames, in its element's colours.
func draw_reach(f: FighterState, feet: Vector2) -> void:
	if off:
		return
	if f.status != FighterState.Status.ACTION or f.action == null or BossRules.is_boss(f):
		return
	var a := f.action
	var shape := reach_shape(a, ArenaView.LOOKS)
	if shape == &"":
		return
	var since := f.action_tick - a.startup
	var w := reach_window(a)
	if f.action_tick < w.x or f.action_tick >= w.y:
		return
	var colors: Array = ArenaView.STYLE.type_colors(ArenaView.LOOKS.element(a.id))
	var alpha := (1.0 if since < a.active else 1.0 - float(since - a.active) / maxf(REACH_LINGER, 1.0)) * yield_share
	var length := reach_length(a, f.stats) - float(f.stats.radius())
	match shape:
		&"lance":
			_draw_lance(f, feet, length, REACH_WIDTH, a, colors, alpha, since + LANCE_GROW)
		&"wave":
			_draw_wave(f, feet, length, since, a, colors, alpha)
		&"hook":
			_draw_hook(f, feet, length, since, a, colors, alpha)


## A mana wave off the weapon's tip: a streak running out along the box and a crescent on the floor whose
## leading edge is the box's far end, its horns trailing back toward the fighter.
func _draw_wave(f: FighterState, feet: Vector2, length: float, since: int, a: ActionData, colors: Array, alpha: float) -> void:
	var along: Vector2 = v._screen_dir(f.facing)
	var dir: Vector2i = Facing.VECTORS[f.facing]
	var side: Vector2 = v._screen_vector(Vector2i(-dir.y, dir.x))
	var radius := length * WAVE_SIZE
	var out := clampf(float(since + REACH_LEAD + 1) / (REACH_LEAD + 1), 0.0, 1.0)
	var far := feet + along * (float(f.stats.radius()) + length * out)
	var center := far - along * radius
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for k in 17:
		var ang := lerpf(-WAVE_OPEN, WAVE_OPEN, float(k) / 16.0)
		var d := along * cos(ang) + side * sin(ang)
		outer.append(center + d * radius)
		inner.append(center + d * radius * (1.0 - WAVE_THICK) - along * radius * 0.1 * (1.0 - absf(sin(ang))))
	var poly := outer.duplicate()
	for k in range(inner.size() - 1, -1, -1):
		poly.append(inner[k])
	v.draw_colored_polygon(poly, Color(colors[0], 0.55 * alpha))
	v.draw_polyline(outer, Color(ArenaView.STYLE.ink, 0.7 * alpha), REACH_WIDTH * 0.5)
	v.draw_polyline(outer, Color(colors[0], 0.95 * alpha), REACH_WIDTH * 0.3)
	v.draw_polyline(outer, Color(colors[1], alpha), 2.5)
	var root := feet - Vector2(0, v._painter_of(f).rig.shoulder_height - 4.0) + along * float(f.stats.radius())
	v.draw_line(root, center + along * radius * 0.2 - Vector2(0, 14.0), Color(colors[1], 0.6 * alpha), 2.5)
	if since >= 0 and since < a.active:
		v._draw_star(far - Vector2(0, 8.0), REACH_WIDTH * 1.1, 5, colors, alpha, v.sim.tick)


## A pulling hook: a wavy tendril out from the body to the box's end with a claw curling at its tip, that
## drags back toward the body through the linger.
func _draw_hook(f: FighterState, feet: Vector2, length: float, since: int, a: ActionData, colors: Array, alpha: float) -> void:
	var along: Vector2 = v._screen_dir(f.facing)
	var side := along.orthogonal()
	var root := feet - Vector2(0, v._painter_of(f).rig.shoulder_height - 4.0) + along * float(f.stats.radius())
	var out := clampf(float(since + REACH_LEAD + 1) / (REACH_LEAD + 1), 0.0, 1.0)
	var drag := clampf(float(since - a.active) / maxf(REACH_LINGER, 1.0), 0.0, 1.0) * HOOK_DRAG if since >= a.active else 0.0
	var reach := length * out * (1.0 - drag)
	var pts := PackedVector2Array()
	for k in 17:
		var u := float(k) / 16.0
		var sway := sin(u * TAU * HOOK_WAVES + float(since) * 0.5) * length * HOOK_WAVE_SIZE * sin(u * PI)
		pts.append(root + along * reach * u + side * sway)
	var tip := pts[pts.size() - 1]
	# The claw: the line curls over to one side at the tip and back along itself.
	var claw := length * HOOK_CLAW
	for k in range(1, 7):
		var ang := float(k) / 6.0 * PI
		pts.append(tip + along * sin(ang) * claw * 0.6 - side * (1.0 - cos(ang)) * claw * 0.5)
	var ink := ArenaView.STYLE.ink
	v.draw_polyline(pts, Color(ink, 0.7 * alpha), REACH_WIDTH * 0.8)
	v.draw_polyline(pts, Color(colors[0], 0.95 * alpha), REACH_WIDTH * 0.5)
	v.draw_polyline(pts, Color(colors[1], alpha), maxf(2.0, REACH_WIDTH * 0.18))
	if since >= 0 and since < a.active:
		v._draw_star(tip, REACH_WIDTH * 1.2, 5, colors, alpha, v.sim.tick)


## A ghost weapon arc: a big inked crescent in the Skill's colours sweeping across the front at the reach,
## its leading edge bright, lingering as it fades.
func _draw_arc(f: FighterState, feet: Vector2, radius: float, width: float, a: ActionData, colors: Array,
		alpha: float, t: float, turn: float, since: int) -> void:
	var along: Vector2 = v._screen_dir(f.facing)
	var face := (Vector2(Facing.VECTORS[f.facing]) / Facing.SCALE).angle()
	var open := minf(ARC_OPEN + atan2(float(a.half_width), maxf(a.reach, 1.0)), ARC_OPEN_MAX)
	var center := feet - Vector2(0, ArenaView.RIG.hip_height + 10.0)
	var from := face - open * turn
	var to := face - open * turn + 2.0 * open * turn * (t if since < a.active else 1.0)
	var grow := 1.0 + (0.12 * float(since - a.active) / 10.0 if since >= a.active else 0.0)
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for k in ARC_STEPS + 1:
		var u := float(k) / ARC_STEPS
		var ang := lerpf(from, to, u)
		# The crescent is thickest just behind its leading edge and thins to a point at the tail.
		var thick := ARC_THICK * sin(PI * clampf(u * 0.85 + 0.1, 0.0, 1.0)) * (0.4 + 0.6 * u)
		var d := Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE)
		outer.append(center + d * radius * grow)
		inner.append(center + d * radius * grow * (1.0 - thick))
	var poly := outer.duplicate()
	for k in range(inner.size() - 1, -1, -1):
		poly.append(inner[k])
	if poly.size() >= 3 and absf(to - from) > 0.05:
		v.draw_colored_polygon(poly, Color(colors[0], 0.5 * alpha))
		v.draw_polyline(outer, Color(ArenaView.STYLE.ink, 0.7 * alpha), width * 0.55)
		v.draw_polyline(outer, Color(colors[0], 0.95 * alpha), width * 0.3)
		v.draw_polyline(outer, Color(colors[1], alpha), maxf(2.0, width * 0.12))
	if since >= 0 and since < a.active:
		v._draw_star(outer[outer.size() - 1], width * 1.4, 6, colors, alpha, v.sim.tick)


## A thrust lance: a long tapered streak from the body out past the reach, speed lines beside it.
func _draw_lance(f: FighterState, feet: Vector2, length: float, width: float, a: ActionData, colors: Array,
		alpha: float, since: int) -> void:
	var along: Vector2 = v._screen_dir(f.facing)
	var side := along.orthogonal()
	var root := feet - Vector2(0, v._painter_of(f).rig.shoulder_height - 4.0) + along * float(f.stats.radius())
	var shoot := clampf(float(since + 1) / LANCE_GROW, 0.0, 1.0)
	var tip := root + along * length * shoot
	var half := maxf(width * 0.6, float(f.stats.scaled(a.half_width)) * LANCE_ROOT * 0.5)
	var body := PackedVector2Array([root + side * half, tip + along * half * 0.6, root - side * half,
		root - along * half * 0.8])
	v.draw_colored_polygon(body, Color(colors[0], 0.45 * alpha))
	var edge := body.duplicate()
	edge.append(body[0])
	v.draw_polyline(edge, Color(ArenaView.STYLE.ink, 0.7 * alpha), width * 0.35)
	v.draw_line(root, tip, Color(colors[1], alpha), maxf(2.5, width * 0.22))
	for k in 4:
		var lane := side * half * (1.4 + 0.5 * (k % 2)) * (1.0 if k < 2 else -1.0)
		var s0 := root + along * length * (0.25 + 0.15 * k) * shoot + lane
		v.draw_line(s0, s0 + along * length * 0.35 * shoot, Color(colors[1], 0.6 * alpha), 2.0)
	if since >= 0 and since < a.active:
		v._draw_star(tip, width * 1.3, 5, colors, alpha, v.sim.tick)
		v.draw_set_transform(tip, 0.0, Vector2(0.45, 1.0))
		v._arc(Vector2.ZERO, half * 1.6, 0.0, TAU, 16, Color(colors[1], 0.7 * alpha), 2.5)
		v.draw_set_transform(Vector2.ZERO)


## A phantom slam: a big translucent hammer head comes down on the hit point, and a ring runs out on the floor.
func _draw_slam(f: FighterState, feet: Vector2, front: float, scale: float, width: float, colors: Array,
		alpha: float, since: int) -> void:
	var along: Vector2 = v._screen_dir(f.facing)
	var spot := feet + along * front * 0.85
	var size := SLAM_HEAD * scale
	var ink := ArenaView.STYLE.ink
	if since < 0:
		# Falling: from high above the spot down to it at the first active frame, a shadow growing under it.
		var u := 1.0 - float(-since) / SLAM_LEAD
		var drop := SLAM_DROP * scale * (1.0 - u * u)
		v.draw_set_transform(spot, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
		v._floor_wash(size * (0.6 + 0.6 * u), Color(ink, 0.45 * alpha * u))
		v.draw_set_transform(Vector2.ZERO)
		_slam_head(spot - Vector2(0, drop + size * 0.6), size, colors, alpha * (0.4 + 0.6 * u))
		v.draw_line(spot - Vector2(0, drop + size * 1.6), spot - Vector2(0, drop + size * 2.6), Color(colors[1], 0.5 * alpha), width * 0.4)
		return
	# Landed: the head sinks into a crater, a double ring runs out, cracks split from it.
	var after := float(since) / 14.0
	_slam_head(spot - Vector2(0, size * 0.55 * maxf(0.0, 1.0 - after * 2.0)), size, colors, alpha * maxf(0.0, 1.0 - after))
	var ring := size * (1.2 + 2.2 * minf(after, 1.0))
	v.draw_set_transform(spot, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	v._arc(Vector2.ZERO, ring, 0.0, TAU, 28, Color(ink, 0.6 * alpha), width * 0.5)
	v._arc(Vector2.ZERO, ring, 0.0, TAU, 28, Color(colors[0], alpha), width * 0.25)
	v._arc(Vector2.ZERO, ring * 0.65, 0.0, TAU, 24, Color(colors[1], 0.7 * alpha), 2.5)
	v.draw_set_transform(Vector2.ZERO)
	if since < 3:
		v._draw_star(spot - Vector2(0, size * 0.4), size * 1.4, 8, colors, alpha, v.sim.tick)


## The phantom head: an inked block with a bright face, as wide as `size`.
func _slam_head(c: Vector2, size: float, colors: Array, alpha: float) -> void:
	var w := size
	var h := size * 0.7
	var ink := ArenaView.STYLE.ink
	# The haft first (behind), then a heavy faceted head: dark ink body, a coloured face, a bright striking rim.
	var haft_top := c - Vector2(0, h + size * 1.5)
	v.draw_line(c - Vector2(0, h), haft_top, Color(ink, 0.8 * alpha), size * 0.36)
	v.draw_line(c - Vector2(0, h), haft_top, Color(colors[0], 0.7 * alpha), size * 0.2)
	var block := PackedVector2Array([c + Vector2(-w * 0.85, -h), c + Vector2(w * 0.85, -h), c + Vector2(w * 1.1, -h * 0.3),
		c + Vector2(w * 1.1, h), c + Vector2(-w * 1.1, h), c + Vector2(-w * 1.1, -h * 0.3)])
	v._inked(block, Color(ink.lerp(colors[0], 0.35), 0.85 * alpha), 4.0)
	var face := PackedVector2Array([c + Vector2(-w * 0.95, -h * 0.15), c + Vector2(w * 0.95, -h * 0.15),
		c + Vector2(w * 0.95, h * 0.75), c + Vector2(-w * 0.95, h * 0.75)])
	v.draw_colored_polygon(face, Color(colors[0], 0.8 * alpha))
	v.draw_line(c + Vector2(-w * 1.1, h), c + Vector2(w * 1.1, h), Color(colors[1], alpha), 4.0)


## The rush: speed lines streaming back from the body along the path, by rung.
func _draw_rush_streak(f: FighterState, feet: Vector2, r: int, colors: Array) -> void:
	var a := f.action
	var k := f.action_tick - a.move_start
	if k < 0 or k >= a.move_frames + 4:
		return
	if a.pass_through and ArenaView.LOOKS.element(a.id) == &"lightning":
		return  # ArenaView._draw_dash_streak draws a lightning dash's zigzag.
	var alpha := (1.0 if k < a.move_frames else 1.0 - float(k - a.move_frames) / 4.0) * yield_share
	var along: Vector2 = v._screen_dir(f.facing) * (1.0 if a.move_distance >= 0 else -1.0)
	var side := along.orthogonal()
	var mid := feet - Vector2(0, ArenaView.RIG.hip_height)
	var length := RUSH_STREAK * ImpactWeight.strike_scale(r)
	for n in RUSH_LINES:
		var lane := side * (float(n) - (RUSH_LINES - 1) * 0.5) * 9.0 + Vector2(0, (float(n) - 2.0) * 8.0)
		var l := length * (1.0 - absf(float(n) - 2.0) * 0.18) * (0.8 + 0.2 * v._hash(n, f.action_tick))
		v.draw_line(mid + lane - along * 10.0, mid + lane - along * l, Color(colors[0], 0.5 * alpha), 6.0)
		v.draw_line(mid + lane - along * 10.0, mid + lane - along * l * 0.65, Color(colors[1], alpha), 2.0)

