extends "res://scripts/game/stages/wild_parts.gd"
## The Druid's spirit beasts (Bear Form, Grizzly Rampage and its maul, Primal Hunt, Spirit Stampede, Primal
## Ascension). Bear: a giant spirit bear's head looms over the caster, its jaw dropping, and roars rings onto the
## floor, then sinks into the caster as a mantle; a paw print stays. Grizzly: a spirit bear stands up beside the
## caster and rakes three claws across each hit, then slams a paw. Wolf: a spirit wolf leaps along the pounce
## ahead of the caster; claw gashes stay where it lands. Herd: spirit stags gallop with the stampede, dust under
## their hooves. Antlers: great antlers rise from the caster's head and a stag's spirit stands over it, leaves
## burst out in a ring.

const LOOK := &"wild_beast"
const AFTER_TICKS := 300
const LOCK_PX := 260.0
const AHEAD_PX := 80.0
## The bear's head: size a unit (px), how high over the feet, how far behind.
const BEAR_HEAD := 62.0
const BEAR_HEIGHT := 150.0
## The spirit bear: how far up-screen its torso stands, shoulder radius, torso height, the head's side offset and height, paws (gap, ahead, down-screen).
const BEAR_BACK := 34.0
const BEAR_SHOULDER := 52.0
const BEAR_BODY_H := 120.0
const BEAR_HEAD_SIDE := 58.0
const BEAR_HEAD_H := 104.0
const BEAR_PAW_GAP := 40.0
const BEAR_PAW_AHEAD := 14.0
const BEAR_PAW_FRONT := 16.0
## The creature kit's lengths in fighter heights: the bear, the grizzly, the wolf, a stag of the herd and the spirit's scale over it.
## The bear stays over the caster as a spirit for the whole buff: how much it fades and shrinks when it settles.
const BEAR_HOLD_FADE := 0.5
const BEAR_HOLD_SHRINK := 0.62
## The spirit bear's lingering pose: ticks to settle after the arrival, how far behind and to the side of the caster it stands (px).
const BEAR_SETTLE_TICKS := 20.0
const BEAR_ARRIVE_TICKS := 20
const BEAR_HOLD_BACK := Vector2(46.0, 26.0)
## The spirit bear's fur: how far the element colour is pulled to the wood brown, the ear size, the snout size (fractions of its length).
const FUR_MIX := 0.9
const FUR_EAR := 0.075
const FUR_SNOUT := 0.07
const FUR_HEAD := Vector2(0.5, 0.7)
const FUR_EAR_GAP := 0.07
const BEAR_LEN := 2.6
const GRIZZLY_LEN := 1.7
const WOLF_LEN := 1.2
const STAG_LEN := 1.4
## The grizzly: its height (px), how far to the caster's side and behind it stands; a rake's length.
const GRIZZLY_H := 170.0
const GRIZZLY_SIDE := 70.0
## How far ahead of the caster the grizzly stands, inside the reach of its rakes (px).
const GRIZZLY_AHEAD := 50.0
const RAKE := 80.0
const RAKE_TICKS := 8
## The wolf: head size a unit (px), its body's length.
const WOLF_HEAD := 40.0
const WOLF_BODY := 100.0
const WOLF_THICK := 44.0
## How far ahead of the caster's feet the wolf's body stands (px).
const WOLF_AHEAD := 10.0
## The herd: stags, their head's size a unit (px), how far apart they run.
const STAGS := 3
const STAG_HEAD := 26.0
const STAG_GAP := 46.0
## The antlers: their size (px); the stag spirit's head size and height.
const ANTLERS := 86.0
const STAG_SPIRIT := 56.0
const SPIRIT_HEIGHT := 120.0
## The ascension's stag spirit: its scale over the herd's stag, how far beside the caster it stands.
const SPIRIT_SCALE := 1.0
const SPIRIT_SIDE := 80.0
const LEAVES := 14


func after_ticks() -> int:
	return AFTER_TICKS


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super.start(run, sim, i, f)
	lock_prey(run, sim, i, f, LOCK_PX, AHEAD_PX)


func ghost(f: FighterState, colors: Array) -> Dictionary:
	# Only a beast that carries the caster along (the pounce, the stampede) leaves afterimages; a standing one would
	# wrap the caster in a grey capsule.
	if f.action == null or f.action.move_frames <= 0:
		return {}
	return {"color": Color(colors[0], 0.5 * yield_share()), "every": 2, "most": 5, "life": 14}


func _s(run: Dictionary) -> float:
	return 1.0 if screen_dir(int(run.facing)).x >= 0.0 else -1.0


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	if mode(run) == &"bear":
		_bear(run, feet, al, false)
	match mode(run):
		&"bear", &"antlers":
			var reach := maxf(float(run.reach), 64.0)
			wash(feet, reach * 1.2, Color(colors[0], 0.18 * al))
			var since := since_active(run)
			if since >= 0:
				var u := clampf(float(since) / 18.0, 0.0, 1.0)
				for k in 3:
					var uk := clampf(u * 1.4 - k * 0.2, 0.0, 1.0)
					if uk > 0.0 and uk < 1.0:
						floor_ring(feet, reach * 1.6 * ease_out(uk), Color(colors[0], al * (1.0 - uk)), 6.0 - k)
				if since == 0:
					light(feet, reach * 2.0, colors[0])
				if mode(run) == &"antlers":
					for k in count(LEAVES):
						var ang := TAU * k / LEAVES
						var c := ground(feet, Vector2.from_angle(ang) * reach * 1.2 * ease_out(u))
						plate(c, LEAF_PTS, 14.0 * g, colors[k % 2], al * (1.0 - u), ang + u * 2.0, ArenaView.Y_SCALE)
		&"grizzly":
			_grizzly(run, feet, al)
			if part(run) != &"":
				_paw(run, prey_feet(run), al, 1.4)
		&"herd":
			for p in run_projectiles(run):
				var c := to_screen(p.pos)
				for k in STAGS:
					var foot := _stag_foot(run, c, k)
					shadow(foot, 20.0 * g, al)
					var puff := fmod(tick() * 0.1 + k * 0.3, 1.0)
					solid_ball(foot - screen_dir(int(run.facing)) * 30.0 * puff - Vector2(0, 6.0 * puff), 8.0 * g * (1.0 - puff), style().dirt, 0.7 * al, false)
			if int(run.at) < (run.action as ActionData).startup:
				antlers(feet + Vector2(0, -4.0), 40.0 * g * startup_share(run), _s(run), colors, al * 0.6)
		&"wolf":
			shadow(feet + screen_dir(int(run.facing)) * 40.0, 24.0 * g, al * 0.6)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	if mode(run) == &"bear":
		_bear(run, feet, al, true)


func draw_air(run: Dictionary, al: float) -> void:
	var feet := to_screen(run.pos)
	match mode(run):
		&"bear":
			pass
		&"antlers":
			_antlers(run, feet, al)
		&"grizzly":
			_rakes(run, al)
		&"wolf":
			_wolf(run, feet, al)
		&"herd":
			for p in run_projectiles(run):
				var c := to_screen(p.pos)
				for k in STAGS:
					_stag(run, _stag_foot(run, c, k), al, k)


# --- The bear (Bear Form) ---

func _bear(run: Dictionary, feet: Vector2, al: float, front: bool) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var a: ActionData = run.action
	var rise := ease_out(startup_share(run)) if int(run.ended) < 0 else 1.0
	var since := since_active(run) if int(run.ended) < 0 else a.active + a.recovery + since_end(run)
	# After the arrival the spirit settles to a fighter's size, half see-through, behind the caster.
	var sink := clampf(float(since) / BEAR_SETTLE_TICKS, 0.0, 1.0)
	var fade := al * (1.0 - sink * BEAR_HOLD_FADE)
	var s := _s(run)
	var k := g * rise * (1.0 - BEAR_HOLD_SHRINK * sink)
	var open := clampf(startup_share(run) * 1.2 - 0.2, 0.0, 1.0) * (1.0 - sink)
	if front:
		return
	var arrive := Vector2(-s * BEAR_BACK * g, -BEAR_BACK * 0.5 * g)
	var hold := Vector2(-s * BEAR_HOLD_BACK.x * g, -BEAR_HOLD_BACK.y * g)
	_spirit_bear(feet + arrive.lerp(hold, sink), s, BEAR_LEN * k, run.colors[0], fade, tick() * 0.02 * open)


## A spirit bear in fur brown with round ears, a snout and a heavy shoulder hump added to the creature kit's bear.
func _spirit_bear(foot: Vector2, s: float, size: float, tone: Color, al: float, stride: float) -> void:
	var fur := tone.lerp(style().wood, FUR_MIX)
	StageCreatures.quadruped(self, foot, s, size, &"bear", fur, al, stride)
	var L := size * StageCreatures.FIGHTER_H * 0.95
	if L < 8.0 or al <= 0.01:
		return
	var head := foot + Vector2(s * L * FUR_HEAD.x, -L * FUR_HEAD.y)
	for e in [-1.0, 1.0]:
		solid_ball(head + Vector2(s * L * (FUR_EAR_GAP * e * 0.8 + 0.04), -L * 0.28 + e * L * 0.02), L * FUR_EAR, style().wood_dark.lerp(fur, 0.4), al)
	solid_ball(head + Vector2(s * L * 0.3, -L * 0.1), L * FUR_SNOUT, style().wood_light.lerp(fur, 0.3), al)


func _bear_paws(run: Dictionary, feet: Vector2, back: Vector2, k: float, fade: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var s := _s(run)
	for side: float in [-1.0, 1.0]:
		var paw := feet + Vector2(side * BEAR_PAW_GAP * g + s * BEAR_PAW_AHEAD * g, BEAR_PAW_FRONT * g)
		var arm_top := back + Vector2(side * BEAR_SHOULDER * 0.7 * k, -BEAR_BODY_H * 0.55 * k)
		solid_blade(arm_top, paw - Vector2(0, 8.0 * g), 22.0 * g * k, colors[0], fade)
		solid_box(paw, 26.0 * g * k, 18.0 * g * k, 8.0 * g * k, colors[0].lerp(colors[1], 0.15), fade)
		for c in 3:
			var at := paw + Vector2((c - 1) * 8.0 * g, 8.0 * g)
			solid_spike(at, 8.0 * g * k, 4.0 * g, style().bone, fade)




## A bear's paw print on the floor at `c`, `scale` times a rake.
func _paw(run: Dictionary, c: Vector2, al: float, scale: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var s := RAKE * 0.4 * g * scale
	floor_pit(c, s, s * ArenaView.Y_SCALE, 3.0, colors[0], al)
	for k in 4:
		var toe := c + Vector2((k - 1.5) * s * 0.55, -s * 1.05 * ArenaView.Y_SCALE)
		floor_pit(toe, s * 0.3, s * 0.3 * ArenaView.Y_SCALE, 2.0, colors[0], al)


# --- The grizzly (Grizzly Rampage) ---

func _grizzly_foot(run: Dictionary, feet: Vector2) -> Vector2:
	return feet + screen_dir(int(run.facing)) * GRIZZLY_AHEAD + Vector2(-_s(run) * GRIZZLY_SIDE * 0.3, -GRIZZLY_SIDE * 0.3)


## A spirit bear standing on its hind legs beside and behind the caster (under its body).
func _grizzly(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var rise := ease_out(clampf(float(run_tick(run) + 1) / 8.0, 0.0, 1.0))
	var settle := clampf(float(run_tick(run) - BEAR_ARRIVE_TICKS) / BEAR_SETTLE_TICKS, 0.0, 1.0)
	var foot := _grizzly_foot(run, feet).lerp(feet + Vector2(-_s(run) * BEAR_HOLD_BACK.x * g, -BEAR_HOLD_BACK.y * g), settle)
	var s := _s(run)
	_spirit_bear(foot, s, GRIZZLY_LEN * g * rise * (1.0 - BEAR_HOLD_SHRINK * settle), colors[0], al * (1.0 - BEAR_HOLD_FADE * settle), tick() * 0.1)


## Three-claw rakes across the prey with each hit.
func _rakes(run: Dictionary, al: float) -> void:
	if int(run.ended) >= 0 or part(run) != &"":
		return
	var colors: Array = run.colors
	var a: ActionData = run.action
	var g := grand(run)
	var since := since_active(run)
	if since < 0:
		return
	var every := maxi(a.rehit_interval, 2)
	var target := chest(prey_feet(run))
	for k in range(maxi(0, since / every - 1), since / every + 1):
		var age := since - k * every
		if age < 0 or age >= RAKE_TICKS:
			continue
		var u := float(age) / RAKE_TICKS
		var ang := -0.8 + 1.6 * noise(k, int(run.seed))
		var dir := Vector2.from_angle(ang + PI * 0.5)
		for n in 3:
			var off := dir.orthogonal() * (n - 1) * 14.0 * g
			var from := target - dir * RAKE * g * 0.5 + off
			var to := from + dir * RAKE * g * ease_out(minf(u * 2.0, 1.0))
			solid_blade(from, to, 7.0, colors[0], al * (1.0 - u))
			solid_blade(from.lerp(to, 0.2), to, 2.5, colors[1], al * (1.0 - u))


# --- The wolf (Primal Hunt) ---

func _wolf(run: Dictionary, feet: Vector2, al: float) -> void:
	if int(run.ended) >= 0:
		return
	var colors: Array = run.colors
	var a: ActionData = run.action
	var g := grand(run)
	var dir := screen_dir(int(run.facing))
	var s := _s(run)
	var k := int(run.at) - a.move_start
	var leap := clampf(float(k) / maxf(a.move_frames, 1.0), 0.0, 1.0)
	var fade := al * (1.0 - clampf(float(int(run.at) - a.move_start - a.move_frames) / 10.0, 0.0, 1.0))
	if int(run.at) < a.move_start:
		fade = al * startup_share(run)
	var hop := sin(leap * PI) * 40.0 * g
	var head := chest(feet) + dir * 36.0 * g - Vector2(0, hop)
	drop_shadow(feet + dir * 20.0, hop + 40.0, 44.0 * g, fade * 0.8)
	StageCreatures.quadruped(self, feet + dir * WOLF_AHEAD * g - Vector2(0, hop), s, WOLF_LEN * g, &"wolf", colors[0], fade, tick() * 0.12)


# --- The herd (Spirit Stampede) ---

func _stag_foot(run: Dictionary, c: Vector2, k: int) -> Vector2:
	var dir := screen_dir(int(run.facing))
	return c - dir * STAG_GAP * k * grand(run) + dir.orthogonal() * (k - 1) * 26.0 * grand(run)


func _stag(run: Dictionary, foot: Vector2, al: float, k: int) -> void:
	_stag_at(run, foot, al, k, 1.0, false)


func _stag_at(run: Dictionary, foot: Vector2, al: float, k: int, scale: float, still: bool) -> void:
	var colors: Array = run.colors
	var g := grand(run) * scale
	var s := _s(run)
	var dir := screen_dir(int(run.facing))
	StageCreatures.quadruped(self, foot, s, STAG_LEN * scale * g, &"stag", colors[0], al, 0.0 if still else tick() * 0.1 + k * 0.3)


# --- The antlers (Primal Ascension) ---

func _antlers(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var a: ActionData = run.action
	var rise := ease_out(startup_share(run)) if int(run.ended) < 0 else 1.0
	var since := since_active(run) if int(run.ended) < 0 else a.active + a.recovery + since_end(run)
	var fade := al * (1.0 - clampf(float(since - a.active - 20) / 60.0, 0.0, 0.8))
	var s := _s(run)
	# The stag's spirit: a whole stag standing on the floor beside the caster, in front of it as it rises.
	var foot := feet + Vector2(-s * SPIRIT_SIDE * g, SPIRIT_SIDE * 0.35 * g)
	shadow(foot, 46.0 * g * rise, fade * 0.7)
	_stag_at(run, foot, fade * 0.9 * rise, 0, SPIRIT_SCALE * rise, true)
	# Antlers crown the caster's head.
	var crown := feet - Vector2(0, ArenaView.RIG.neck_height + 24.0)
	antlers(crown, ANTLERS * 0.55 * g * rise, s, colors, fade, 1.0)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	match mode(run):
		&"bear", &"grizzly":
			if mode(run) == &"bear":
				# The spirit bear stays over the caster for the whole buff (the run's floor hook stops at the end of the cast).
				_bear(run, to_screen(run.pos), al, false)
			_paw(run, to_screen(run.pos) + screen_dir(int(run.facing)) * 40.0, al * 0.7, 1.0)
		&"wolf":
			var at := to_screen(run.hit_pos if int(run.hit_tick) >= 0 else run.pos)
			for n in 3:
				var off := Vector2((n - 1) * 14.0, 0)
				floor_crack(PackedVector2Array([at + off + Vector2(-16, -10) * g, at + off + Vector2(10, 12) * g]), 4.0, 3.0, colors[0], 0.8 * al, 0.5)
		_:
			floor_ring(to_screen(run.pos), maxf(float(run.reach), 60.0) * 0.8, Color(colors[0].darkened(0.4), 0.5 * al), 3.0)
