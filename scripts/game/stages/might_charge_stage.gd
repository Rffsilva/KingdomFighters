extends "res://scripts/game/stages/might_parts.gd"
## The Barbarian's charges: Berserker Rush, Glory Charge, Raging Bull, Stampede and Feral Rampage. A furrow is
## torn along the floor behind the charger and an emblem leads it in the air at its height, over its shadow.
## Variants (VARIANTS in group_might.gd):
## - `berserk`: a horned skull leads, red war-paint streaks trail; red streaks stay on the floor.
## - `glory`: a laurel wreath stands round the charger; at the end a brick wall rises ahead and bursts into
##   tumbling bricks.
## - `bull`: a giant bull's head in profile leads with its horns, hoof dust bursts behind.
## - `herd`: beasts run in lanes beside the charger, bobbing, hoof prints stay in their lanes.
## - `feral`: three claw rakes tear the air at every hit and stay scored on the floor; the leap ends in great
##   jaws snapping shut over the landing.

const LOOK := &"might_charge"
## Glory Charge: the gold trail's width, the banner carried behind the charger (height, distance).
const GLORY_BANNER_H := 130.0
const GLORY_BANNER_BACK := 46.0
const AFTER_TICKS := 110
## The furrow's width.
const FURROW := 16.0
## The emblem: how far ahead of the caster, its height over the floor and its size.
const LEAD := 46.0
const BERSERK_BEHIND := 70.0
const BERSERK_SKULL := 0.8
const LEAD_LIFT := 62.0
const EMBLEM := 150.0
## The emblem is at most this many times the hit's half width wide, and the trail behind the caster at most this long (px).
const EMBLEM_PER_HALF := 2.4
const TRAIL_MAX := 50.0
## The glory wall stands this share of the hit's reach ahead and its bricks fly this share further.
const WALL_AT_SHARE := 0.3
const WALL_FLY_SHARE := 0.55
## The herd's lanes: this share of the hit's half width.
const LANE_SHARE := 0.7
## The herd's stagger between lanes is only this share of HERD_LAG, so no beast runs far behind the caster.
const HERD_LAG_SHARE := 0.25
## The bull head's size against the emblem.
const BULL_SCALE := 0.8
## The war paint: streaks, their spacing and length.
const STREAKS := 3
const STREAK_GAP := 12.0
## The laurel round the charger and its leaves; the wall: bricks across and up, a brick's size.
const WREATH := 58.0
const WREATH_LEAVES := 7
const WALL_COLS := 4
const WALL_ROWS := 4
const BRICK := 24.0
const WALL_TICKS := 22
## A brick's depth (share of its size).
const BRICK_DEPTH := 0.6
## The herd: beasts, lane offset (flat px), their size and bob.
const HERD := 3
const LANE := 120.0
const BEAST := 104.0
## The run: lane spacing, how far behind the caster it starts and how far past it ends (flat px), the stagger
## between lanes, ticks after the active frames it keeps running, fade-in and fade-out shares of the run.
const HERD_LANE := 95.0
const HERD_FROM := 160.0
const HERD_SPAN := 420.0
const HERD_LAG := 45.0
const HERD_RUN_TAIL := 8
const HERD_FADE_IN := 0.15
const HERD_FADE_OUT := 0.3
## The bull's length over the old beast's size, and its stride (cycles a tick).
const BEAST_LEN := 0.85
const BEAST_STRIDE := 0.1
## Claw rakes: marks a rake, their length and spacing, ticks they show.
const RAKE_CLAWS := 3
const RAKE_LEN := 130.0
const RAKE_GAP := 22.0
const RAKE_TICKS := 6
## The jaws: their width and ticks to snap shut.
const JAWS := 150.0
const JAW_TICKS := 6


func after_ticks() -> int:
	return AFTER_TICKS


func ghost(_f: FighterState, colors: Array) -> Dictionary:
	return {"color": Color(colors[0], 0.55 * yield_share()), "every": 2, "most": 5, "life": 14}


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var origin := to_screen(run.origin)
	var colors: Array = run.colors
	if part(run) == 0 and int(run.at) >= a.move_start and origin.distance_to(feet) > 8.0:
		var tint: Color = style().health if run.v == &"berserk" else colors[0]
		band_line(origin, feet, Color(style().ink.lerp(tint, 0.35), 0.7 * al), FURROW, 4.0, 0.5)
		if run.v == &"feral":
			_scored_path(run, origin, feet, al)
	if int(run.at) < a.startup and part(run) == 0:
		ring(feet, minf(50.0 * (1.4 - 0.4 * startup_share(run)), TRAIL_MAX), colors, al * startup_share(run), 3.0)
	match run.v:
		&"herd":
			_herd(run, feet, al, true)
		&"glory":
			_wreath(run, feet, al, true)
		&"feral":
			_jaws_floor(run, feet, al)
	if run.v == &"bull" and part(run) == 0 and int(run.at) >= a.move_start:
		dust(feet, 40.0, fmod(float(int(run.at)) / 8.0, 1.0), al, int(run.at) / 8, 5)


func draw_over(run: Dictionary, f: FighterState, feet: Vector2, al: float) -> void:
	match run.v:
		&"berserk":
			_streaks(run, feet, al)
			_lead(run, f, feet, al)
		&"bull":
			_lead(run, f, feet, al)
		&"herd":
			_herd(run, feet, al, false)
		&"glory":
			_wreath(run, feet, al, false)
			if part(run) == 0 and int(run.at) >= run.action.startup * 0.5:
				var back := ground(feet, -flat_dir(run) * GLORY_BANNER_BACK)
				banner(back + Vector2(0, 8.0), GLORY_BANNER_H, 1.0 if ahead(run).x < 0.0 else -1.0, run.colors, al, float(tick()) * 0.3)
		&"feral":
			_rakes(run, feet, al)


func draw_air(run: Dictionary, al: float) -> void:
	if run.v == &"glory":
		_wall(run, al)
	elif run.v == &"feral":
		_jaws(run, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var origin := to_screen(run.origin)
	var feet := to_screen(run.pos)
	match run.v:
		&"berserk":
			var side := (feet - origin).normalized().orthogonal() if feet.distance_to(origin) > 4.0 else Vector2.UP
			for k in STREAKS:
				var o := side * (k - 1) * STREAK_GAP * ArenaView.Y_SCALE
				band_line(origin + o, feet + o, Color(style().health.darkened(0.2), 0.6 * al), 5.0, 3.0, 0.5)
		&"herd":
			_herd_prints(run, origin, feet, al)
		&"feral":
			_scored_path(run, origin, feet, al)
		_:
			band_line(origin, feet, Color(style().ink, 0.35 * al), FURROW, 0.0, 0.0)


# --- The emblem leading the charge ---

func _lead(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	if part(run) != 0:
		return
	var a: ActionData = run.action
	var at := int(run.at)
	var grow := ease_out(startup_share(run))
	var out := 1.0 if at < a.startup + a.active else clampf(1.0 - float(at - a.startup - a.active) / 8.0, 0.0, 1.0)
	var foot := ground(feet, flat_dir(run) * LEAD)
	var c := foot - Vector2(0, LEAD_LIFT)
	var size := minf(EMBLEM * size_of(run), hit_half(run, EMBLEM) * EMBLEM_PER_HALF) * (0.5 + 0.5 * grow)
	drop_shadow(foot, LEAD_LIFT, size * 0.35, al * out)
	if run.v == &"berserk":
		# A small horned skull standing on the floor ahead of the caster, inside the hit, with its shadow.
		var bfoot := foot
		var bsz := size * BERSERK_SKULL
		cast(bfoot, bsz * 0.25, bsz * 0.6, al * out)
		skull(bfoot - Vector2(0, bsz * 0.45), bsz, al * out, true, bfoot)
	else:
		_bull(c, size, ahead(run), al * out, run.colors)


## A bull's head leading the charge as a solid (a head ball, a snout, curved horns, ears), red eyes and steam from the
## nostrils, a gold ring in the nose.
func _bull(c: Vector2, size: float, dir: Vector2, al: float, colors: Array) -> void:
	if al <= 0.01:
		return
	var st := style()
	var hide := st.stone_dark.lerp(colors[0], 0.4)
	bull_head(c, size * BULL_SCALE, dir, hide, al, st.bone)
	var puff := fmod(tick() / 10.0, 1.0)
	var nose := c + dir.normalized() * size * BULL_SCALE * 0.4
	facet(nose + dir.normalized() * size * 0.2 * puff - Vector2(0, size * 0.04), size * 0.06 * (1.0 - puff) + 2.0,
		Color(st.bone, 0.6 * al * (1.0 - puff)))


## Red war-paint streaks trailing the berserker at hip height.
func _streaks(run: Dictionary, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	if part(run) != 0 or int(run.at) < a.move_start:
		return
	var origin := to_screen(run.origin)
	if origin.distance_to(feet) < 8.0:
		return
	var dir := (feet - origin).normalized()
	var side := dir.orthogonal()
	var lift := Vector2(0, ArenaView.RIG.hip_height + 10.0)
	var tail := maxf(0.0, origin.distance_to(feet) - TRAIL_MAX)
	for k in STREAKS:
		var o := side * (k - 1) * STREAK_GAP
		var b := feet - lift + o - dir * 18.0
		var a2 := origin + dir * tail - lift + o
		band_line(a2, b, Color(style().health, 0.85 * al), 6.0, 4.0, 0.7)


# --- Glory Charge ---

## A laurel wreath standing round the charger: its back half behind, its front half before it.
func _wreath(run: Dictionary, feet: Vector2, al: float, back: bool) -> void:
	if part(run) != 0:
		return
	var a: ActionData = run.action
	var at := int(run.at)
	var grow := ease_out(startup_share(run))
	var out := 1.0 if at < a.startup + a.active else clampf(1.0 - float(at - a.startup - a.active) / 8.0, 0.0, 1.0)
	var c := feet - Vector2(0, ArenaView.RIG.hip_height + 6.0)
	var r := WREATH * size_of(run) * grow
	var from := PI if back else 0.0
	laurel(c, r, from, from + PI, WREATH_LEAVES, run.colors, al * out, ArenaView.Y_SCALE)
	if not back:
		shadow(feet, r * 0.8, al * out * 0.6)


## The wall: it rises ahead where the charge ends and bursts into bricks as the charger hits it.
func _wall(run: Dictionary, al: float) -> void:
	var a: ActionData = run.action
	var since := int(run.at) - (a.startup + a.active - 10)
	if ended(run):
		since = a.active + a.recovery + after_t(run) - (a.active - 10)
	if since < -12 or since > WALL_TICKS + 30:
		return
	var feet := to_screen(run.pos)
	var dir := flat_dir(run)
	var side := dir.orthogonal()
	var reach := hit_far(run, 140.0)
	var foot0 := ground(feet, dir * reach * WALL_AT_SHARE)
	var rise := ease_out(clampf(float(since + 12) / 10.0, 0.0, 1.0))
	var burst := clampf(float(since) / WALL_TICKS, 0.0, 1.0)
	var st := style()
	var fade := clampf(1.0 - float(since - WALL_TICKS) / 30.0, 0.0, 1.0)
	for row in WALL_ROWS:
		for col in WALL_COLS:
			var k := row * WALL_COLS + col
			var along := (col - (WALL_COLS - 1) * 0.5 + (0.5 if row % 2 == 1 else 0.0)) * BRICK * 1.05
			var foot := ground(foot0, side * along)
			var h := (row + 0.5) * BRICK * 0.62 * rise
			# Bursting: each brick flies on, tumbling, and falls to the floor.
			var fly := burst * (0.8 + 0.4 * noise(k, 9))
			foot = ground(foot, (dir * reach * WALL_FLY_SHARE * (0.7 + 0.3 * noise(k, 5)) + side * (noise(k, 7) - 0.5) * minf(120.0, hit_half(run, 60.0) * 1.6)) * fly)
			h = h * (1.0 - fly) + 50.0 * sin(PI * minf(fly, 1.0)) * (1.0 - fly * 0.5)
			var c := foot - Vector2(0, h)
			var turn := fly * (noise(k, 3) - 0.5) * 6.0
			shadow(foot, BRICK * 0.4, al * fade * (0.4 if burst <= 0.0 else 1.0))
			solid_box(c + Vector2(0, BRICK * 0.3), BRICK, BRICK * BRICK_DEPTH, BRICK * 0.6, (st.health.lerp(st.stone_light, 0.3) if run.v == &"glory" else lit_tone(st.grace.lerp(st.stone_light, 0.35))), al * fade, turn)


# --- Stampede ---

func _herd(run: Dictionary, feet: Vector2, al: float, back: bool) -> void:
	if part(run) != 0:
		return
	var a: ActionData = run.action
	var at := int(run.at)
	var t0 := a.move_start - 4
	var t1 := a.startup + a.active + HERD_RUN_TAIL
	if at < t0 or at > t1:
		return
	# The herd runs: from behind the caster, across the prey, out of the picture; it fades in and out.
	var u := clampf(float(at - t0) / float(t1 - t0), 0.0, 1.0)
	var out := minf(u / HERD_FADE_IN, 1.0) * minf((1.0 - u) / HERD_FADE_OUT, 1.0)
	var dir := flat_dir(run)
	var side := dir.orthogonal()
	var sdir := ahead(run)
	for k in HERD:
		var lane := (float(k) - float(HERD - 1) * 0.5) * minf(HERD_LANE, hit_half(run, HERD_LANE) * LANE_SHARE)
		var lag := -float(k) * HERD_LAG * HERD_LAG_SHARE + 20.0 * noise(k, 3)
		var foot := ground(feet, side * lane + dir * (lerpf(-TRAIL_MAX, hit_far(run, HERD_SPAN), u) + lag))
		if behind(foot, feet) != back:
			continue
		var bob := absf(sin(float(at) * 0.5 + k)) * 8.0
		shadow(foot, BEAST * 0.5, al * out)
		_beast(foot - Vector2(0, bob), BEAST * size_of(run), sdir, al * out, run.colors, at + k * 3)
		dust(foot - ground(Vector2.ZERO, dir * BEAST * 0.6), 20.0, fmod(float(at + k * 3) / 8.0, 1.0), al * out, k, 3)


## A charging bull standing on `foot`, from the creature kit (StageCreatures).
func _beast(foot: Vector2, size: float, dir: Vector2, al: float, colors: Array, t: int) -> void:
	var sx := -1.0 if dir.x < -0.05 else 1.0
	StageCreatures.quadruped(self, foot, sx, size * BEAST_LEN / StageCreatures.FIGHTER_H, &"bull", Color(colors[0], 1.0), al, float(t) * BEAST_STRIDE)


func _herd_prints(run: Dictionary, origin: Vector2, feet: Vector2, al: float) -> void:
	var dir := flat_dir(run)
	var side := dir.orthogonal()
	var span := feet.distance_to(origin)
	var n := int(span / 30.0)
	for k in HERD:
		var lane := (float(k % 2) * 2.0 - 1.0) * minf(LANE, hit_half(run, LANE) * LANE_SHARE) * (1.0 + float(k / 2) * 0.9)
		for m in n:
			var p := ground(origin.lerp(feet, (m + 0.5) / maxf(n, 1)), side * (lane + (8.0 if m % 2 == 0 else -8.0)))
			floor_pit(p, 5.0, 5.0 * ArenaView.Y_SCALE, 2.0, style().ink, 0.7 * al)


# --- Feral Rampage ---

## Claw marks scored along the path on the floor: one rake every few steps.
func _scored_path(run: Dictionary, origin: Vector2, feet: Vector2, al: float) -> void:
	var span := origin.distance_to(feet)
	var n := int(span / 60.0)
	var dir := flat_dir(run)
	for m in n:
		var c := origin.lerp(feet, (m + 0.5) / maxf(n, 1))
		var turn := 0.6 if m % 2 == 0 else -0.6
		var d := dir.rotated(turn)
		for k in RAKE_CLAWS:
			var o := d.orthogonal() * (k - 1) * 10.0
			var a := ground(c, -d * 24.0 + o)
			var b := ground(c, d * 24.0 + o)
			floor_crack(PackedVector2Array([a, b]), 3.0, 2.0, style().ink.lerp(run.colors[0], 0.3), 0.8 * al)


## Three claw rakes tear the air in front of the beast at every hit of the rampage.
func _rakes(run: Dictionary, feet: Vector2, al: float) -> void:
	if part(run) != 0:
		return
	var a: ActionData = run.action
	var since := since_active(run)
	if since < 0 or since >= a.active:
		return
	var every := maxi(a.rehit_interval, 1)
	var t := since % every
	var u := clampf(float(t) / RAKE_TICKS, 0.0, 1.0)
	if u >= 1.0:
		return
	var n := since / every
	var c := ground(feet, flat_dir(run) * 40.0) - Vector2(0, ArenaView.RIG.hip_height + 12.0)
	var d := Vector2(0.55 if n % 2 == 0 else -0.55, 1.0).normalized()
	var side := d.orthogonal()
	var len := RAKE_LEN * size_of(run)
	for k in RAKE_CLAWS:
		var o := side * (k - 1) * RAKE_GAP
		var a2 := c - d * len * 0.5 + o
		var b := a2 + d * len * ease_out(u * 1.6)
		band_line(a2, b, Color(style().bone, al * (1.0 - u)), 9.0, 5.0, 0.9)
		v.draw_line(a2, b, Color(style().health, al * (1.0 - u)), 3.0)


func _jaws_floor(run: Dictionary, feet: Vector2, al: float) -> void:
	if part(run) != 1:
		return
	var u := startup_share(run)
	if int(run.at) < run.action.startup:
		ring(feet, maxf(float(run.reach), 100.0) * (1.3 - 0.3 * u), run.colors, al * u, 3.0)
	else:
		var hit := clampf(float(since_active(run)) / 14.0, 0.0, 1.0)
		ring(feet, maxf(float(run.reach), 100.0) * (0.7 + 0.5 * ease_out(hit)), run.colors, al * (1.0 - hit), 6.0)
		dust(feet, maxf(float(run.reach), 100.0), hit, al, int(run.seed), 10)


## Great jaws over the landing: upper and lower rows of fangs closing as the leap comes down.
func _jaws(run: Dictionary, al: float) -> void:
	if part(run) != 1 or ended(run):
		return
	var a: ActionData = run.action
	var feet := to_screen(run.pos)
	var at := int(run.at)
	var shut := clampf(float(at - a.startup + JAW_TICKS) / JAW_TICKS, 0.0, 1.0)
	var fade := clampf(1.0 - float(at - a.startup - 6) / 10.0, 0.0, 1.0)
	var c := feet - Vector2(0, ArenaView.RIG.hip_height + 10.0)
	var w := JAWS * size_of(run)
	var gap := w * 0.4 * (1.0 - ease_in(shut))
	shadow(feet, w * 0.35, al * fade)
	var st := style()
	for sgn in [-1.0, 1.0]:
		# A jaw: a curved band (corners low, middle high for the upper jaw), fangs along its inner edge.
		var inner := []
		var band := PackedVector2Array()
		for k in 11:
			var u := float(k) / 10.0
			var p := c + Vector2(-w * 0.5 + w * u, sgn * (gap + w * 0.04) + sgn * w * 0.16 * sin(PI * u))
			inner.append(p)
			band.append(p)
		for k in range(10, -1, -1):
			var u := float(k) / 10.0
			band.append(c + Vector2(-w * 0.55 + w * 1.1 * u, sgn * (gap + w * 0.04) + sgn * w * (0.16 * sin(PI * u) + 0.14)))
		inked(band, Color(st.ink.lerp(st.health, 0.45), al * fade), INK)
		for k in range(1, 10):
			var p: Vector2 = inner[k]
			var fang := w * (0.15 if k == 2 or k == 8 else 0.09)
			solid_blade(p, p - Vector2(0, sgn * fang), w * 0.06, st.bone, al * fade)
