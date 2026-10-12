class_name CharacterPainter
extends RefCounted
## Draws a fighter as a paper doll: a base human in 4 parts (legs, body, head,
## arms), each armor piece drawn on top of its part, the main-hand weapon in
## the right hand and the off-hand weapon or shield in the left. Reads the sim
## state, never changes it.
##
## Legs, body and head are drawn for 5 directions; W, SW and NW mirror E, SE
## and NE. Arms are posed by code: each pose is a direction in 3D (forward,
## outward, up) projected into the isometric view, so one animation works in
## all 8 facings and follows the action's frame data.

## Facing index -> [drawn direction, mirrored].
const DIRECTIONS := [
	["E", false], ["SE", false], ["S", false], ["SE", true],
	["E", true], ["NE", true], ["N", false], ["NE", false],
]

# Arm poses as (forward, outward, up). Outward points away from the body on
# that arm's side.
const GUARD := Vector3(0.6, 0.15, -0.6)
const REST := Vector3(0.1, 0.25, -1.0)
const WIND_BACK := Vector3(-0.4, 0.2, -0.6)
const EXTENDED := Vector3(1.0, 0.0, 0.05)
const OUT_WIDE := Vector3(0.1, 1.0, 0.0)
const ACROSS := Vector3(0.9, -0.35, 0.0)
const RAISED := Vector3(-0.2, 0.1, 1.0)
const DOWN_SWING := Vector3(0.9, 0.0, -0.45)
const BLOCK := Vector3(0.6, -0.15, 0.6)
const TUCK := Vector3(0.2, 0.3, -0.9)
const REELING := Vector3(-0.5, 0.4, -0.5)
const LOW := Vector3(0.3, 0.15, -1.0)
const OVERHEAD := Vector3(0.35, 0.0, 1.0)
const TRAILING := Vector3(-0.8, 0.3, -0.25)

## The main hand (right) and the off hand (left).
const RIGHT := 1
const LEFT := -1

var rig: SpriteRig
var _textures := {}


func _init(sprite_rig: SpriteRig) -> void:
	rig = sprite_rig


## Draws `f` with its feet at `feet`. `y_scale` is the view's vertical squash
## and `walk_frame` the legs' frame.
func draw(canvas: CanvasItem, f: FighterState, feet: Vector2,
		y_scale: float, walk_frame: int, tint: Color) -> void:
	var dir: String = DIRECTIONS[f.facing][0]
	var mirror := -1.0 if DIRECTIONS[f.facing][1] else 1.0
	var s := f.stats

	var arms := []
	for side in [LEFT, RIGHT]:
		arms.append(_arm_geometry(f, side, feet, y_scale))
	# Arms reaching away from the camera go behind the body.
	for arm in arms:
		if arm.depth < 0.0:
			_draw_arm(canvas, arm, s, _held_in(f, arm.side), tint)

	var legs := "legs_%s_%d" % [dir, walk_frame]
	_draw_part(canvas, legs, s.pants, feet, mirror, tint)
	_draw_part(canvas, "body_" + dir, s.chest, feet - Vector2(0, rig.hip_height), mirror, tint)
	_draw_part(canvas, "head_" + dir, s.helm, feet - Vector2(0, rig.neck_height), mirror, tint)

	for arm in arms:
		if arm.depth >= 0.0:
			_draw_arm(canvas, arm, s, _held_in(f, arm.side), tint)
	canvas.draw_set_transform(Vector2.ZERO)


## The weapon or shield held on `side` in the current weapon set: the
## main-hand weapon on the right, the off-hand one on the left (none next to a
## two-handed weapon).
static func _held_in(f: FighterState, side: int) -> WeaponData:
	var main := f.main_hand()
	if side == RIGHT:
		return main
	if main and main.two_handed:
		return null
	return f.off_hand()


## The arm that throws `a`: the left one for moves of the off-hand weapon or
## shield that the main hand doesn't provide, else the right one.
static func _swing_side(f: FighterState, a: ActionData) -> int:
	var off := _held_in(f, LEFT)
	var main := f.main_hand()
	if off and _has_move(off, a) and not (main and _has_move(main, a)):
		return LEFT
	return RIGHT


static func _has_move(w: WeaponData, a: ActionData) -> bool:
	var counter: ActionData = w.defense.guard_counter if w.defense else null
	return a in [w.light_attack, w.medium_attack, w.heavy_attack, w.defense, counter]


## Height of the top of the head above the feet, for things drawn above it.
func head_top() -> float:
	var head := _texture("%s/head_S.png" % rig.base_folder)
	return rig.neck_height + (head.get_height() * rig.art_scale if head else 20.0)


# --- Parts ---

## Draws a base part and, on top of it, the armor piece covering it (if any).
## Both are anchored at their bottom center.
func _draw_part(canvas: CanvasItem, file: String, armor: ArmorData, bottom: Vector2,
		mirror: float, tint: Color) -> void:
	var paths := ["%s/%s.png" % [rig.base_folder, file]]
	if armor:
		paths.append("%s/%s/%s.png" % [rig.armor_folder, armor.id, file])
	for path in paths:
		var tex := _texture(path)
		if tex == null:
			continue
		canvas.draw_set_transform(bottom, 0.0, Vector2(rig.art_scale * mirror, rig.art_scale))
		canvas.draw_texture(tex, Vector2(-tex.get_width() / 2.0, -tex.get_height()), tint)


# --- Arms ---

func _arm_geometry(f: FighterState, side: int, feet: Vector2, y_scale: float) -> Dictionary:
	var facing := Vector2(Facing.VECTORS[f.facing]) / Facing.SCALE
	var forward := Vector3(facing.x, facing.y, 0.0)
	# The fighter's right, on the ground plane (y points toward the camera).
	var right := Vector3(-facing.y, facing.x, 0.0)
	var up := Vector3(0, 0, 1)

	var pose := _pose(f, side)
	var reach := (forward * pose.x + right * side * pose.y + up * pose.z).normalized() * rig.arm_length
	var shoulder := right * side * rig.shoulder_half_width + up * rig.shoulder_height
	return {
		"side": side,
		"shoulder": feet + _project(shoulder, y_scale),
		"reach": _project(reach, y_scale),
		# How close to the camera the arm is, compared with the body's center.
		"depth": shoulder.y + reach.y * 0.5,
	}


func _draw_arm(canvas: CanvasItem, arm: Dictionary, s: FighterStats, weapon: WeaponData,
		tint: Color) -> void:
	var reach: Vector2 = arm.reach
	# Arm art hangs straight down; turn it to the arm's direction and shorten
	# it when it points toward or away from the camera.
	var angle := reach.angle() - PI / 2.0
	var foreshorten := maxf(reach.length() / rig.arm_length, 0.2)
	var scale := Vector2(rig.art_scale, rig.art_scale * foreshorten)
	var origin: Vector2 = arm.shoulder

	var layers := ["%s/arm.png" % rig.base_folder]
	if s.gloves:
		layers.append("%s/%s/arm.png" % [rig.armor_folder, s.gloves.id])
	for path in layers:
		var tex := _texture(path)
		if tex:
			canvas.draw_set_transform(origin, angle, scale)
			canvas.draw_texture(tex, Vector2(-tex.get_width() / 2.0, 0), tint)

	if weapon and weapon.is_shield:
		# A shield is strapped to the forearm: drawn upright, centered on the hand.
		var tex := _texture("%s/%s/weapon.png" % [rig.weapon_folder, weapon.id])
		if tex:
			canvas.draw_set_transform(origin + reach * 0.8, 0.0, Vector2(rig.art_scale, rig.art_scale))
			canvas.draw_texture(tex, -tex.get_size() / 2.0, tint)
	elif weapon:
		var tex := _texture("%s/%s/weapon.png" % [rig.weapon_folder, weapon.id])
		if tex:
			# The grip sits in the hand, so the weapon starts a little before it.
			canvas.draw_set_transform(origin + reach * 0.85, angle, scale)
			canvas.draw_texture(tex, Vector2(-tex.get_width() / 2.0, 0), tint)


## The arm's pose for the fighter's current state, as (forward, outward, up).
func _pose(f: FighterState, side: int) -> Vector3:
	match f.status:
		FighterState.Status.HITSTUN:
			return REELING
		FighterState.Status.BLOCKSTUN:
			return BLOCK
		FighterState.Status.KO:
			return REST
		FighterState.Status.FREE:
			return GUARD
	var a := f.action
	var p := f.phase()
	var t := _phase_progress(f)
	match a.kind:
		ActionData.Kind.DODGE, ActionData.Kind.WEAPON_SWAP:
			return TUCK
		ActionData.Kind.PARRY, ActionData.Kind.BLOCK:
			# A shield in the off hand guards alone; the weapon arm stays ready.
			if _swing_side(f, a) == LEFT and side == RIGHT:
				return GUARD
			match p:
				FighterState.Phase.STARTUP:
					return GUARD.lerp(BLOCK, t)
				FighterState.Phase.ACTIVE:
					return BLOCK
				_:
					return BLOCK.lerp(GUARD, t)
	var motion: String = rig.attack_motions.get(a.id, "forward")
	# Both hands pushed out together (a beam), or reaching out to grab.
	if motion == "beam" or motion == "grab":
		var start := WIND_BACK if motion == "beam" else GUARD
		match p:
			FighterState.Phase.STARTUP:
				return GUARD.lerp(start, t)
			FighterState.Phase.ACTIVE:
				return EXTENDED
			_:
				return EXTENDED.lerp(GUARD, t)
	# A barrage: the arms take turns punching, a few frames each.
	if motion == "barrage" and p == FighterState.Phase.ACTIVE:
		var turn := ((f.action_tick - a.startup) / 2) % 2
		var punching := RIGHT if turn == 0 else LEFT
		return EXTENDED if side == punching else WIND_BACK
	# A dash sweeps both arms back while it moves.
	if motion == "dash":
		match p:
			FighterState.Phase.STARTUP:
				return GUARD.lerp(TRAILING, t)
			FighterState.Phase.ACTIVE:
				return TRAILING
			_:
				return TRAILING.lerp(GUARD, t)
	# Attacks: one arm swings (the off hand for its own moves), the other
	# keeps its guard.
	if side != _swing_side(f, a):
		return GUARD
	var keys: Array[Vector3]
	match motion:
		"outward":
			keys = [OUT_WIDE, ACROSS]
		"updown":
			keys = [RAISED, DOWN_SWING]
		"uppercut":
			keys = [LOW, OVERHEAD]
		_:
			keys = [WIND_BACK, EXTENDED]
	match p:
		FighterState.Phase.STARTUP:
			return GUARD.lerp(keys[0], t)
		FighterState.Phase.ACTIVE:
			# The swing is mostly done on the first active frame.
			return keys[0].lerp(keys[1], minf(1.0, 0.6 + t))
		_:
			return keys[1].lerp(GUARD, t)


## 0 to 1 through the current phase of the action.
func _phase_progress(f: FighterState) -> float:
	var a := f.action
	match f.phase():
		FighterState.Phase.STARTUP:
			return float(f.action_tick + 1) / maxi(1, a.startup)
		FighterState.Phase.ACTIVE:
			return float(f.action_tick - a.startup + 1) / maxi(1, a.active)
		_:
			return float(f.action_tick - a.startup - a.active + 1) / maxi(1, a.recovery)


## World offset (x east, y south, z up) to screen offset.
static func _project(v: Vector3, y_scale: float) -> Vector2:
	return Vector2(v.x, v.y * y_scale - v.z)


func _texture(path: String) -> Texture2D:
	if not _textures.has(path):
		_textures[path] = load(path) if ResourceLoader.exists(path) else null
	return _textures[path]
