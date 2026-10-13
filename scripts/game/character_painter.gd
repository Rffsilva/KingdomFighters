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
## Per fighter (instance id): {tick, poses, lean}, eased from tick to tick.
var _anim_state := {}


func _init(sprite_rig: SpriteRig) -> void:
	rig = sprite_rig


## Draws `f` with its feet at `feet`. `y_scale` is the view's vertical squash,
## `walk_ticks` how long it has been walking (0 = standing) and `tick` the
## sim's tick, which drives breathing and eases poses from tick to tick.
func draw(canvas: CanvasItem, f: FighterState, feet: Vector2,
		y_scale: float, walk_ticks: int, tick: int, tint: Color) -> void:
	var dir: String = DIRECTIONS[f.facing][0]
	var mirror := -1.0 if DIRECTIONS[f.facing][1] else 1.0
	var s := f.stats
	var anim := _animate(f, walk_ticks, tick)
	var squash: Vector2 = anim.squash
	# Body and head move together; the head leans a bit further.
	var body_shift: Vector2 = anim.body
	var head_shift: Vector2 = anim.head

	var arms := []
	for side in [LEFT, RIGHT]:
		arms.append(_arm_geometry(f, side, anim.poses[side], feet + body_shift, squash, y_scale))
	# Arms reaching away from the camera go behind the body.
	for arm in arms:
		if arm.depth < 0.0:
			_draw_arm(canvas, arm, s, _held_in(f, arm.side), tint)

	var frame := 0
	if walk_ticks > 0:
		frame = 1 + (walk_ticks / rig.walk_frame_ticks) % rig.walk_frames
	_draw_part(canvas, "legs_%s_%d" % [dir, frame], s.pants, feet, mirror, squash, tint)
	_draw_part(canvas, "body_" + dir, s.chest, feet - Vector2(0, rig.hip_height * squash.y) + body_shift,
		mirror, squash, tint)
	_draw_part(canvas, "head_" + dir, s.helm, feet - Vector2(0, rig.neck_height * squash.y) + head_shift,
		mirror, squash, tint)

	for arm in arms:
		if arm.depth >= 0.0:
			_draw_arm(canvas, arm, s, _held_in(f, arm.side), tint)
	canvas.draw_set_transform(Vector2.ZERO)
	_draw_trail(canvas, f, arms, feet, tick)


## A smear behind the swinging weapon (or fist) through AF, fading after it:
## the band swept between grip and tip over the last few ticks.
func _draw_trail(canvas: CanvasItem, f: FighterState, arms: Array, feet: Vector2, tick: int) -> void:
	var st: Dictionary = _anim_state[f.get_instance_id()]
	var trail: Array = st.get("trail", [])
	if st.get("trail_tick", -1) != tick:
		st.trail_tick = tick
		# Sampled from the wind-up on, so the first AF frame sweeps the whole swing.
		var swinging := (f.status == FighterState.Status.ACTION and f.phase() != FighterState.Phase.RECOVERY
				and f.action.kind not in [ActionData.Kind.DODGE, ActionData.Kind.PARRY, ActionData.Kind.BLOCK,
					ActionData.Kind.WEAPON_SWAP])
		if swinging:
			var side := _swing_side(f, f.action)
			var arm: Dictionary = arms[0] if arms[0].side == side else arms[1]
			trail.append(_grip_and_tip(arm, _held_in(f, side), feet))
			if trail.size() > rig.trail_length:
				trail.pop_front()
		elif not trail.is_empty():
			trail.pop_front()
		st.trail = trail
	if f.status == FighterState.Status.ACTION and f.phase() == FighterState.Phase.STARTUP:
		return
	for k in range(1, trail.size()):
		var a: Array = trail[k - 1]
		var b: Array = trail[k]
		var color := Color(rig.trail_color, rig.trail_color.a * k / trail.size())
		canvas.draw_colored_polygon(PackedVector2Array([feet + a[0], feet + a[1], feet + b[1], feet + b[0]]),
			color)


## Grip and tip of what the arm swings, relative to the feet.
func _grip_and_tip(arm: Dictionary, weapon: WeaponData, feet: Vector2) -> Array:
	var reach: Vector2 = arm.reach
	var shoulder: Vector2 = arm.shoulder - feet
	if weapon and not weapon.is_shield:
		var tex := _texture("%s/%s/weapon.png" % [rig.weapon_folder, weapon.id])
		if tex:
			var aim: Vector2 = arm.weapon
			var grip := shoulder + reach * 0.85
			var length := tex.get_height() * rig.art_scale * maxf(aim.length() / rig.arm_length, 0.25)
			return [grip + aim.normalized() * length * 0.3, grip + aim.normalized() * length]
	return [shoulder + reach * 0.6, shoulder + reach * 1.1]


## The fighter's motion this tick: arm poses, body and head offsets and
## squash. Poses and lean ease toward their targets from one sim tick to
## the next (snapping in AF), so state changes don't pop.
func _animate(f: FighterState, walk_ticks: int, tick: int) -> Dictionary:
	var facing := Vector2(Facing.VECTORS[f.facing]) / Facing.SCALE
	var along := Vector2(facing.x, facing.y * 0.5)
	var p := f.phase() if f.status == FighterState.Status.ACTION else -1
	var active := p == FighterState.Phase.ACTIVE

	var targets := {LEFT: _pose(f, LEFT), RIGHT: _pose(f, RIGHT)}
	if f.status == FighterState.Status.FREE and walk_ticks > 0:
		# Arms swing opposite each other while walking.
		var swing := sin(PI * (walk_ticks + rig.walk_frame_ticks * 0.5) / (2.0 * rig.walk_frame_ticks)) * rig.walk_arm_swing
		targets[LEFT] += Vector3(swing, 0, 0)
		targets[RIGHT] -= Vector3(swing, 0, 0)

	var lean := 0.0
	match f.status:
		FighterState.Status.HITSTUN:
			lean = rig.lean_hit
		FighterState.Status.BLOCKSTUN:
			lean = rig.lean_block
		FighterState.Status.ACTION:
			if f.action.kind == ActionData.Kind.DODGE:
				lean = rig.lean_active
			elif f.action.kind in [ActionData.Kind.PARRY, ActionData.Kind.BLOCK]:
				lean = rig.lean_block
			elif p == FighterState.Phase.STARTUP:
				lean = rig.lean_startup
			elif active:
				lean = rig.lean_active

	# Ease from last tick's state (render-only, kept per fighter).
	var key := f.get_instance_id()
	var st: Dictionary = _anim_state.get(key, {})
	if st.is_empty() or st.tick > tick:
		st = {"tick": tick, "poses": targets.duplicate(), "lean": lean}
	elif st.tick != tick:
		var k := 1.0 if active else rig.pose_follow
		for side in targets:
			st.poses[side] = (st.poses[side] as Vector3).lerp(targets[side], k)
		st.lean = lerpf(st.lean, lean, k)
		st.tick = tick
	_anim_state[key] = st

	var bob := 0.0
	if walk_ticks > 0:
		# Highest mid-step, lowest as each foot lands.
		bob = rig.walk_bob * absf(sin(PI * (walk_ticks - rig.walk_frame_ticks * 0.5) / (2.0 * rig.walk_frame_ticks)))
	elif f.status == FighterState.Status.FREE:
		bob = rig.breathe_amount * (0.5 + 0.5 * sin(tick * rig.breathe_speed))

	var squash := Vector2.ONE
	if f.status == FighterState.Status.HITSTUN and f.hitstop_ticks > 0:
		squash = Vector2(1.0 + rig.hit_squash, 1.0 - rig.hit_squash)
	elif active and f.action_tick - f.action.startup < rig.stretch_ticks:
		squash = Vector2(1.0 - rig.attack_stretch, 1.0 + rig.attack_stretch)

	var lean_px: Vector2 = along * st.lean
	return {
		"poses": st.poses,
		"body": lean_px - Vector2(0, bob * 0.6),
		"head": lean_px * 1.5 - Vector2(0, bob),
		"squash": squash,
	}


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
	if off and off.has_move(a) and not (main and main.has_move(a)):
		return LEFT
	return RIGHT


## Height of the top of the head above the feet, for things drawn above it.
func head_top() -> float:
	var head := _texture("%s/head_S.png" % rig.base_folder)
	return rig.neck_height + (head.get_height() * rig.art_scale if head else 20.0)


# --- Parts ---

## Draws a base part and, on top of it, the armor piece covering it (if any).
## Both are anchored at their bottom center.
func _draw_part(canvas: CanvasItem, file: String, armor: ArmorData, bottom: Vector2,
		mirror: float, squash: Vector2, tint: Color) -> void:
	var paths := ["%s/%s.png" % [rig.base_folder, file]]
	if armor:
		paths.append("%s/%s/%s.png" % [rig.armor_folder, armor.id, file])
	for path in paths:
		var tex := _texture(path)
		if tex == null:
			continue
		canvas.draw_set_transform(bottom, 0.0, Vector2(rig.art_scale * mirror, rig.art_scale) * squash)
		canvas.draw_texture(tex, Vector2(-tex.get_width() / 2.0, -tex.get_height()), tint)


# --- Arms ---

func _arm_geometry(f: FighterState, side: int, pose: Vector3, feet: Vector2, squash: Vector2,
		y_scale: float) -> Dictionary:
	var facing := Vector2(Facing.VECTORS[f.facing]) / Facing.SCALE
	var forward := Vector3(facing.x, facing.y, 0.0)
	# The fighter's right, on the ground plane (y points toward the camera).
	var right := Vector3(-facing.y, facing.x, 0.0)
	var up := Vector3(0, 0, 1)

	var reach := (forward * pose.x + right * side * pose.y + up * pose.z).normalized() * rig.arm_length
	var shoulder := right * side * rig.shoulder_half_width * squash.x + up * rig.shoulder_height * squash.y
	# The wrist turns the weapon forward and up from the arm, so a weapon in
	# a lowered arm is held out in front, not dragged along the ground.
	var dir := reach.normalized()
	var weapon := (dir + forward * rig.weapon_forward + up * maxf(0.0, -dir.z) * rig.weapon_lift).normalized()
	return {
		"side": side,
		"shoulder": feet + _project(shoulder, y_scale),
		"reach": _project(reach, y_scale),
		"weapon": _project(weapon * rig.arm_length, y_scale),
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
			var aim: Vector2 = arm.weapon
			var aim_scale := Vector2(rig.art_scale, rig.art_scale * maxf(aim.length() / rig.arm_length, 0.25))
			# The grip sits in the hand, so the weapon starts a little before it.
			canvas.draw_set_transform(origin + reach * 0.85, aim.angle() - PI / 2.0, aim_scale)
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
	# The wind-up gets there fast and holds (anticipation); the return eases.
	var wind := 1.0 - (1.0 - t) * (1.0 - t)
	var back := t * t * (3.0 - 2.0 * t)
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
			return GUARD.lerp(keys[0], wind)
		FighterState.Phase.ACTIVE:
			# The swing is mostly done on the first active frame.
			return keys[0].lerp(keys[1], minf(1.0, 0.6 + t))
		_:
			return keys[1].lerp(GUARD, back)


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
