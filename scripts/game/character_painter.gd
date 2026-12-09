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
## all 8 facings and follows the action's frame data. Each attack plays an arm
## motion from the rig's library (`SpriteRig.motions`). Two-handed weapons
## are held with both hands: the off hand grips the shaft below the main
## hand (a bow is held in the off hand while the main hand draws).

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
## How far a bow tips toward a vertical aim (1 = follows the arm, 0 = always upright) and how much a vertical reach counts as sideways.
const BOW_TILT := 0.6
const BOW_FLATTEN := 1.0
const BLOCK := Vector3(0.6, -0.15, 0.6)
const TUCK := Vector3(0.2, 0.3, -0.9)
const REELING := Vector3(-0.5, 0.4, -0.5)

## The main hand (right) and the off hand (left).
const RIGHT := 1
const LEFT := -1
## The tints of the fighter being drawn, by layer suffix (TINT_LAYERS):
## its skin, clothes, hair (brows and beards too), eyes and markings.
var _tints := {}
## The looks of the named race Fighters drawn so far, by id (_fighter_look).
var _fighter_looks := {}
## The armor dye's tint of the fighter being drawn (alpha 0: none).
var _dye := Color(0, 0, 0, 0)
## The tinted layers of a part (<file><suffix>.png), in drawing order, and
## the rig's tones and the Appearance property picking each one's color.
const TINT_LAYERS := [
	["_skin", &"skin_tones", &"skin"],
	["_cloth", &"clothes_tones", &"clothes_color"],
	["_hair", &"hair_tones", &"hair_color"],
	["_eyes", &"eye_tones", &"eye_color"],
	["_mark", &"marking_tones", &"marking_color"],
	["_metal", &"metal_tones", &"jewelry_color"],
]
## The races' looks (a goblin's green skin and head, a skeleton's bones).
const RACE_LOOKS: RaceLooks = preload("res://art/style/races.tres")
## px of crouch through a wind-up per point of RaceLook.windup_scale above 1.
const RACE_WINDUP_CROUCH := 12.0
## Radians per tick of a race's skitter.
const RACE_SKITTER_SPEED := 1.1
## A rattling race shivers for RACE_RATTLE_TICKS out of every RACE_RATTLE_EVERY ticks while idle.
const RACE_RATTLE_EVERY := 90
const RACE_RATTLE_TICKS := 12
## The look of a fighter with none (FighterStats.appearance unset).
static var DEFAULT_LOOK := Appearance.new()

var rig: SpriteRig
## The pile of bones: how far its canvas reaches below its middle (screen
## pixels, tools/gen_lowpoly_art.py PILE), and how it trembles before rising.
const BONES_DROP := 11.0
const BONES_STIR_TICKS := 60
const BONES_SHAKE_PX := 1.6
const BONES_SHAKE_SPEED := 1.9
## The folder of the body the fighter being drawn has when its race has one of
## its own (skeletons); empty for the humans' (RaceLook.own_body).
var _body_folder := ""
## The swing smear's color for the next fighter drawn (the view sets it from
## the move's element); the rig's trail color when left unset.
var trail_color := Color(0, 0, 0, 0)
var _textures := {}
## Per fighter (instance id): {tick, poses, lean}, eased from tick to tick.
var _anim_state := {}
## The rung (ImpactWeight) of the biggest blow each fighter took since it was last drawn, by instance id:
## the view tells it (note_hit) and the next drawn tick spends it on the knock.
var _pending_hits := {}
## Kicking leg colors per legs art folder (see _leg_colors).
var _leg_color_cache := {}
## The hand holding the butt of a two-handed weapon in the fighter being
## drawn: the main hand, or the off hand when it is nearer the camera.
var _lead := RIGHT
## Where each bow's string is tied (its two tips, from weapon.png), by path.
var _bow_tips := {}
## The facing art direction and mirror of the fighter being drawn (books
## that turn with the fighter pick their art by it).
var _dir := "S"
## The fall of the fighter being drawn when it is down (IDENTITY otherwise).
var _ko_xf := Transform2D.IDENTITY
## A build for the whole figure (NPCs, 2026-11-08): x and y stretch about the feet, and `lean` slants the head forward in
## screen x (a stoop). View only; ONE and 0 leave the figure as it is.
var build := Vector2.ONE
var lean := 0.0
## How much bigger the head is drawn than the body's scale (an NPC child's: `NpcFigures`).
var head_grow := 1.0
var _mirror := 1.0
## The upgrade level of the piece being drawn (0 for the body), the tick it is
## drawn on, and the art made for upgrade levels: the piece's art with more
## intense colors ("path@steps"), its silhouettes ("path#grow") and the part
## of each art file that isn't clear (the shine sweeps across it).
var _level := 0
var _tick := 0
var _leveled := {}
var _silhouettes := {}
var _used_rects := {}
## Kept answers the painter asked for on every frame: what a stem's art is (`_stem_art`, below
## `_draw_layers`) and the plain shape of a file.
const LAYER_INK := "ink"
const LAYER_PLAIN := ""
var _shapes := {}
## True while only the glows are drawn (behind the figure), and their alpha.
var _glow_pass := false
## The figure's one walk when it has a rim (performance 2026-11-14): each part's rim shape is drawn at once
## (`_rim_too`, under `_rim_ko`), and the body's own draws are kept in `_ops` (`_defer`) and played after the
## rim and the glows, so the picture is the old one (rim, glows, body) for one walk of the figure instead of two.
var _rim_too := false
var _defer := false
var _rim_ko := Transform2D.IDENTITY
## The kept draws, flat: an OP_* kind then its values.
var _ops := []
const OP_XF := 0
const OP_XTEX := 1
const OP_TEX := 2
const OP_POLY := 3
const OP_PRIM := 4
const OP_LINE := 5
const OP_POLYLINE := 6
var _glow_alpha := 1.0
const LEVELS: JewelTable = preload("res://data/loot/jewel_table.tres")


func _init(sprite_rig: SpriteRig) -> void:
	rig = sprite_rig
	ContentPacks.the().pack_loaded.connect(_on_pack_loaded)


## A content pack arrived (ContentPacks): the art looked for and not found is looked for again, and what was
## worked out from a missing file (a stem's layers, a weapon's facing art, a body folder) is worked out again.
func _on_pack_loaded(_id: StringName) -> void:
	for path in _textures.keys():
		if _textures[path] == null:
			_textures.erase(path)
	_stem_art.clear()
	_art_by.clear()
	_facing_arts.clear()
	_unit_bodies.clear()


## Forgets the eased poses: call it when the fighters are replaced (a new
## round or a reset), or one entry per fighter ever drawn piles up.
func forget_fighters() -> void:
	_anim_state.clear()
	_pending_hits.clear()


## The view saw `f` hit by a blow of rung `rung_` (ImpactWeight, 1 to 5): its next knock is sized by it
## (rig.victim_*). Render only; several blows before one draw keep the biggest.
## The impact hold (view only, since the sim no longer freezes on a hit): the
## frames the drawn body keeps its hit pose (squash, shake, the attacker's bite)
## for each fighter, by instance id. Counted down once a sim step.
var _holds := {}
var _held_pose := {}


func note_hold(f: FighterState, frames: int) -> void:
	if frames > 0:
		var key := f.get_instance_id()
		_holds[key] = maxi(int(_holds.get(key, 0)), frames)
		_held_pose.erase(key)


func hold_of(f: FighterState) -> int:
	return int(_holds.get(f.get_instance_id(), 0))


func step_holds() -> void:
	for key in _holds.keys():
		_holds[key] = int(_holds[key]) - 1
		if int(_holds[key]) <= 0:
			_holds.erase(key)
			_held_pose.erase(key)


func note_hit(f: FighterState, rung_: int) -> void:
	var key := f.get_instance_id()
	_pending_hits[key] = maxi(int(_pending_hits.get(key, 0)), rung_)


## The rung of the attack `f` is in (ImpactWeight, 1 to 5) for the body's commitment (rig.rung_*), 0 when
## it is in none or is a boss (bosses keep their own tuned motion).
func _rung_now(f: FighterState) -> int:
	if f.status != FighterState.Status.ACTION or f.action == null or f.action.kind != ActionData.Kind.ATTACK:
		return 0
	if BossRules.is_boss(f):
		return 0
	return ImpactWeight.rung(f.action)


## A rung's entry of a rig table (rig.rung_*, gather_*, victim_*); `none` for rung 0.
static func _by_rung(table: Array, rung_: int, none := 1.0) -> float:
	if rung_ <= 0 or table.is_empty():
		return none
	return float(table[clampi(rung_, 1, table.size()) - 1])


## Whether `f`'s move is a cast that plants the caster (rig.cast_*): rung cast_from_rung or more, no
## weapon reach, not a Melee Skill.
func _is_cast(f: FighterState, rung_: int) -> bool:
	if rung_ < rig.cast_from_rung or f.action == null:
		return false
	return f.action.reach == 0 and f.action.required_class != ActionData.WeaponClass.MELEE


## The share of the step a long AF still holds at AF tick `since` (rig.long_active_ticks,
## active_step_hold, active_step_rest): 1 for an ordinary AF.
func _active_step_share(a: ActionData, since: int) -> float:
	if a.active < rig.long_active_ticks:
		return 1.0
	var from := rig.attack_step_ticks + rig.active_step_hold
	var u := clampf(float(since + 1 - from) / float(maxi(a.active - from, 1)), 0.0, 1.0)
	u = u * u * (3.0 - 2.0 * u)
	return lerpf(1.0, rig.active_step_rest, u)


## How far into the return to guard an attack's RF is (0 to 1): it holds the end pose for the rung's
## share of RF first (rig.rung_hold).
func _return_of(f: FighterState, rung_: int) -> float:
	var a := f.action
	var t := float(f.action_tick - a.startup - a.active) / float(maxi(a.recovery, 1))
	var hold := _by_rung(rig.rung_hold, rung_, 0.0)
	return clampf((t - hold) / maxf(1.0 - hold, 0.01), 0.0, 1.0)


## How gathered a Super's fighter is (0 to 1) through its SF: it crouches and draws in up to the rung's
## gather_part of SF, then rises toward the release. 0 outside a Super's SF.
func _gather_of(f: FighterState, rung_: int) -> float:
	if _by_rung(rig.gather_crouch, rung_, 0.0) <= 0.0 or f.phase() != FighterState.Phase.STARTUP:
		return 0.0
	var t := float(f.action_tick + 1) / float(maxi(f.action.startup, 1))
	var part := _by_rung(rig.gather_part, rung_, 0.5)
	if t < part:
		var c := t / part
		return c * c * (3.0 - 2.0 * c)
	return clampf(1.0 - (t - part) / maxf(1.0 - part, 0.01), 0.0, 1.0)


## Draws `f` with its feet at `feet`. `y_scale` is the view's vertical squash,
## `walk_ticks` how long it has been walking (0 = standing) and `tick` the
## sim's tick, which drives breathing and eases poses from tick to tick.
func draw(canvas: CanvasItem, f: FighterState, feet: Vector2,
		y_scale: float, walk_ticks: int, tick: int, tint: Color) -> void:
	var posed := _posed(f, feet, y_scale, walk_ticks, tick)
	posed.walk_ticks = walk_ticks
	posed.y_scale = y_scale
	var facing: int = posed.facing
	var dir: String = DIRECTIONS[facing][0]
	var mirror := -1.0 if DIRECTIONS[facing][1] else 1.0
	_dir = dir
	_mirror = mirror
	_tick = tick
	_level = 0
	var s := f.stats
	var look: Appearance = s.appearance as Appearance if s.appearance is Appearance else DEFAULT_LOOK
	var race_look := RACE_LOOKS.look_of(s.race)
	var fighter: RaceFighterData = null
	if race_look:
		look = DEFAULT_LOOK
		fighter = RaceFighters.find(s.race_fighter) if s.race_fighter != &"" else null
		if fighter:
			look = _fighter_look(fighter)
	_keep_tints(look, race_look, fighter)
	if f.is_bones() and race_look:
		_ko_xf = Transform2D.IDENTITY
		_draw_bones(canvas, f, feet, posed.squash, tint, race_look)
		return
	# Down (KO): the whole figure topples over backward around its feet and lies
	# on the floor, its weapons with it (art revamp 2026-11-06: no weapon floats).
	var fall: float = posed.get("fall", 0.0)
	_ko_xf = Transform2D(fall, feet) * Transform2D(0.0, -feet) if fall != 0.0 else Transform2D.IDENTITY
	if fall == 0.0 and (build != Vector2.ONE or lean != 0.0):
		_ko_xf = Transform2D(Vector2(build.x, 0.0), Vector2(lean * build.y, build.y), feet - Vector2(build.x * feet.x + lean * build.y * feet.y, build.y * feet.y))
	# Gear at its glow level: the glows of every piece first, behind the whole
	# figure, so they ring it like an aura.
	if fall == 0.0 and not ViewSettings.reduced_effects_on():
		# Afterimages of a dodge, oldest first, each where the body was.
		var base := _ko_xf
		for g in _anim_state.get(f.get_instance_id(), {}).get("ghosts", []):
			var age := float(tick - int(g.tick)) / float(maxi(int(g.get("life", rig.dodge_ghost_life)), 1))
			if age <= 0.0 or age >= 1.0:
				continue
			var d := Vector2(g.pos - f.pos) / float(CombatSim.UNITS_PER_PX)
			_ko_xf = Transform2D(0.0, Vector2(d.x, d.y * y_scale)) * base
			var shade: Color = g.get("color", rig.dodge_ghost_color)
			var ghost := Color(shade, shade.a * (1.0 - age))
			_draw_figure(canvas, f, posed, look, race_look, ghost, ghost.a)
		_ko_xf = base
	var rimmed := fall == 0.0 and rig.rim_color.a > 0.0 and tint.a >= 1.0 and not ViewSettings.reduced_effects_on()
	if rimmed:
		# One walk: the rim's shapes go on the canvas now, the body's draws are kept for after the glows.
		_rim_ko = Transform2D(0.0, rig.rim_offset) * _ko_xf
		_ops.clear()
		_rim_too = true
		_defer = true
		_draw_figure(canvas, f, posed, look, race_look, tint, tint.a)
		_rim_too = false
		_defer = false
	if _glows(f):
		_glow_pass = true
		_draw_figure(canvas, f, posed, look, race_look, Color(tint, 0.0), tint.a)
		_glow_pass = false
	if rimmed:
		_play_ops(canvas)
	else:
		_draw_figure(canvas, f, posed, look, race_look, tint, tint.a)
	_ko_xf = Transform2D.IDENTITY
	_xf(canvas, Transform2D.IDENTITY)
	if fall == 0.0 and not ViewSettings.reduced_effects_on():
		_draw_sparks(canvas, f, feet, tick, tint.a)
	_draw_trail(canvas, f, posed.arms, posed.feet, tick)


## The pile of bones a defeated fighter of a race that comes back leaves
## (the look's folder, pile): it trembles for its last BONES_STIR_TICKS
## before the bones pull together and it gets up.
func _draw_bones(canvas: CanvasItem, f: FighterState, feet: Vector2, squash: Vector2, tint: Color,
		race_look: RaceLook) -> void:
	var shake := Vector2.ZERO
	if f.bones_ticks < BONES_STIR_TICKS:
		shake.x = sin(f.bones_ticks * BONES_SHAKE_SPEED) * BONES_SHAKE_PX
	_draw_layers(canvas, race_look.folder + "/pile", _part_transform(feet + shake, 1.0, squash), BONES_DROP, tint)
	_xf(canvas, Transform2D.IDENTITY)


## Sparks rising round a fighter whose best piece is at its glow level, in that level's color.
func _draw_sparks(canvas: CanvasItem, f: FighterState, feet: Vector2, tick: int, alpha: float) -> void:
	var s := f.stats
	var best := 0
	for piece in [s.helm, s.gloves, s.chest, s.pants, _held_in(f, LEFT), _held_in(f, RIGHT)]:
		if piece:
			best = maxi(best, piece.gear_level)
	if best < LEVELS.glow_from_level or rig.glow_colors.is_empty() or rig.spark_ticks <= 0:
		return
	var color := rig.glow_colors[mini(best - LEVELS.glow_from_level, rig.glow_colors.size() - 1)]
	var size := s.size_percent() / 100.0
	var seed_of := f.get_instance_id() % 97
	for k in rig.spark_count:
		var age := fposmod(float(tick + seed_of) / rig.spark_ticks + float(k) / rig.spark_count, 1.0)
		var side := sin(float(k * 7 + seed_of) * 2.4) * rig.spark_spread + sin(age * TAU + k) * 3.0
		var at := feet + Vector2(side, -6.0 - age * rig.spark_rise) * size
		var a := alpha * sin(age * PI)
		canvas.draw_rect(Rect2(at - Vector2(rig.spark_size, rig.spark_size) * 0.5, Vector2(rig.spark_size, rig.spark_size) * (1.0 + (1.0 - age))),
			Color(color.lerp(Color.WHITE, 0.45), a))


## Whether any piece the fighter wears or holds is at its glow level.
func _glows(f: FighterState) -> bool:
	var s := f.stats
	for piece in [s.helm, s.gloves, s.chest, s.pants, _held_in(f, LEFT), _held_in(f, RIGHT)]:
		if piece and piece.gear_level >= mini(LEVELS.glow_from_level, rig.preglow_level):
			return true
	return false


## The posed fighter's parts, from the back to the front. On the glow pass
## (`tint` clear) only the gear's glows show, at `alpha`.
func _draw_figure(canvas: CanvasItem, f: FighterState, posed: Dictionary, look: Appearance, race_look: RaceLook,
		tint: Color, alpha: float) -> void:
	_glow_alpha = alpha
	var facing: int = posed.facing
	var dir: String = DIRECTIONS[facing][0]
	var mirror := -1.0 if DIRECTIONS[facing][1] else 1.0
	var s := f.stats
	var feet: Vector2 = posed.feet
	var walk_ticks: int = posed.walk_ticks
	var y_scale: float = posed.y_scale
	var squash: Vector2 = posed.squash
	var body_shift: Vector2 = posed.body_shift
	var head_shift: Vector2 = posed.head_shift
	var arms: Array = posed.arms
	var order: Array = posed.order
	# Arms reaching away from the camera go behind the body.
	# A tome held in both hands is drawn between them, in front of the body
	# unless both hands are behind it.
	var tome := _two_hand_book(f)
	var tome_behind: bool = tome != null and arms[0].depth < 0.0 and arms[1].depth < 0.0
	for arm in order:
		if arm.depth < 0.0:
			_draw_arm(canvas, arm, s, null if tome else _held_in(f, arm.side), tint)
	if tome_behind:
		_draw_tome(canvas, tome, arms, tint)

	var frame := _leg_frame(f, walk_ticks, posed.lunge)
	var own := race_look.folder if race_look and race_look.own_body else ""
	own = _unit_body_folder(f, own)
	_body_folder = own
	# A god that sits wide on the ground reaches further below its feet (data/boss_builds.json "ground_drop"), a
	# length of the body like the rig's own drops, so it grows with the unit's size.
	var ground := float(boss_build(f.stats.unit).get("ground_drop", 0.0)) * s.size_percent() / 100.0
	# A body that is one mass with its legs (the "fused_head" build: Ulgrim's toad, whose belly runs across the chest
	# and the pants pieces) carries the legs with it, or a heave of the body would open a seam at the join.
	var legs_at := feet
	if bool(boss_build(f.stats.unit).get("fused_head", false)):
		legs_at += body_shift
	_draw_part(canvas, "legs_%s_%d" % [dir, frame], s.pants, legs_at, mirror, squash, tint, rig.legs_drop + ground, own)
	var kick := _kick_leg(f, facing, feet + body_shift, y_scale)
	if not kick.is_empty() and kick.behind:
		_draw_kick_leg(canvas, kick, tint)
	var folder: String = rig.sex_folders[look.sex]
	# The torso and head turn with the twist (the next facing's art past 22.5
	# degrees) and tilt around the hips with the lean.
	var tilt: float = posed.tilt
	var hip: Vector2 = posed.hip
	var body_dir: String = DIRECTIONS[posed.body_facing][0]
	var body_mirror := -1.0 if DIRECTIONS[posed.body_facing][1] else 1.0
	_draw_part(canvas, "body_" + body_dir, s.chest, hip, body_mirror, squash, tint, rig.body_drop,
		own if own != "" else folder, tilt)
	var token := _echo_of(s)
	if token != "":
		_draw_layers(canvas, "%s/%s/body_%s" % [rig.armor_folder, token, body_dir],
			_part_transform(hip, body_mirror, squash, tilt), rig.body_drop, tint)
	_draw_sash(canvas, look, race_look, body_dir, _part_transform(hip, body_mirror, squash, tilt), tint)
	var head_squash := squash * head_grow
	var head_folder := folder
	if race_look:
		head_squash = squash * race_look.head_scale * head_grow
		if race_look.folder != "":
			head_folder = race_look.folder
	var neck := feet - Vector2(0, rig.neck_height * squash.y) + head_shift
	var head_dir: String = DIRECTIONS[posed.head_facing][0]
	var head_mirror := -1.0 if DIRECTIONS[posed.head_facing][1] else 1.0
	_draw_head(canvas, head_dir, null if BossRules.unbound(f) else helm_of(f), look, head_folder, hip + (neck - hip).rotated(tilt),
		head_mirror, head_squash, tint, tilt, posed.get("hair_shift", Vector2.ZERO))

	if not kick.is_empty() and not kick.behind:
		_draw_kick_leg(canvas, kick, tint)
	if tome and not tome_behind:
		_draw_tome(canvas, tome, arms, tint)
	for arm in order:
		if arm.depth >= 0.0:
			_draw_arm(canvas, arm, s, null if tome else _held_in(f, arm.side), tint)


## The legs' frame: 0 standing, 1.. the walk cycle, 2 the stride of a lunge or of a motion that strides.
func _leg_frame(f: FighterState, walk_ticks: int, lunge: bool) -> int:
	var frame := 0
	if walk_ticks > 0:
		frame = 1 + (walk_ticks / rig.walk_frame_ticks) % rig.walk_frames
	if (_motion_of(f).get("stride", false) and f.phase() != FighterState.Phase.RECOVERY) or lunge:
		frame = 2
	return frame


## The family sash (art/human/sash, one grey-white set) over the chest armor, dyed the family color
## (Appearance.family, docs/design/art-style.md Family color). Only a human fighter wears one; no color, no sash.
func _draw_sash(canvas: CanvasItem, look: Appearance, race_look: RaceLook, body_dir: String, xf: Transform2D,
		tint: Color) -> void:
	if race_look or look.family.a <= 0.0 or _glow_pass:
		return
	var stem := "%s/sash/sash_%s" % [rig.base_folder.get_base_dir(), body_dir]
	_draw_file(canvas, stem + "_ink.png", xf, rig.body_drop, tint)
	_draw_file(canvas, stem + ".png", xf, rig.body_drop, tint * look.family)


## The two-handed book the fighter holds in both hands (the rig's books with
## both_hands), or null.
func _two_hand_book(f: FighterState) -> WeaponData:
	var main := f.main_hand()
	if main and main.two_handed and rig.books.has(main.family_id()) and rig.books[main.family_id()].get("both_hands", false):
		return main
	return null


## A book held in both hands: upright, between the hands.
func _draw_tome(canvas: CanvasItem, book: WeaponData, arms: Array, tint: Color) -> void:
	var hands: Vector2 = (arms[0].shoulder + arms[0].reach + arms[1].shoulder + arms[1].reach) * 0.5
	_draw_book(canvas, book, hands, tint)


## A book (the rig's books) upright at `at`. One that turns with the fighter
## has art for each facing (weapon_<dir>.png), mirrored like the body.
func _draw_book(canvas: CanvasItem, book: WeaponData, at: Vector2, tint: Color) -> void:
	var entry: Dictionary = rig.books[book.family_id()]
	var turns: bool = entry.get("turns", false)
	var path := "%s/%s/weapon%s.png" % [rig.weapon_folder, book.id, "_" + _dir if turns else ""]
	var tex := _texture(path)
	if tex == null:
		return
	var anchor: Vector2 = entry.get("anchor", Vector2(0.5, 0.5))
	var flip := _mirror if turns else 1.0
	_xf_at(canvas, at, 0.0, Vector2(rig.art_scale * flip, rig.art_scale))
	_draw_gear(canvas, path, -tex.get_size() * anchor, book.gear_level, tint)


## Runs the fighter's animation for this tick without drawing: the eased
## poses, and the swinging chains and lashes of dangling weapons. Call it
## each tick for a fighter that isn't drawn every tick (screenshots).
func simulate(f: FighterState, feet: Vector2, y_scale: float, walk_ticks: int, tick: int) -> void:
	_posed(f, feet, y_scale, walk_ticks, tick)


## The fighter's pose this tick: facing, feet (lifted by a hop), squash,
## body and head offsets, and both arms (in drawing order too).
func _posed(f: FighterState, feet: Vector2, y_scale: float, walk_ticks: int, tick: int) -> Dictionary:
	# The impact hold (the sim no longer freezes on a hit): the pose of the hold's
	# first tick is drawn until the hold ends.
	var key := f.get_instance_id()
	if hold_of(f) > 0:
		if _held_pose.has(key):
			return _held_pose[key]
		var held := _posed_now(f, feet, y_scale, walk_ticks, tick)
		_held_pose[key] = held
		return held
	return _posed_now(f, feet, y_scale, walk_ticks, tick)


func _posed_now(f: FighterState, feet: Vector2, y_scale: float, walk_ticks: int, tick: int) -> Dictionary:
	var facing := _draw_facing(f)
	var anim := _animate(f, facing, walk_ticks, tick)
	# A hop lifts the whole fighter (the shadow stays on the floor); an attack steps into it.
	feet -= Vector2(0, anim.lift)
	feet += anim.step
	var wrist: float = anim.wrist
	var squash: Vector2 = anim.squash
	# Body and head move together; the head leans a bit further.
	var body_shift: Vector2 = anim.body
	var head_shift: Vector2 = anim.head
	# A boss whose head is one mass with its body (data/boss_builds.json "fused_head": Ulgrim's toad, split across
	# the helm and the chest piece) never trails or turns its head apart from the body, or the join would show.
	var fused := bool(boss_build(f.stats.unit).get("fused_head", false))
	if fused:
		head_shift = body_shift

	# A two-handed weapon is held at the butt by the hand nearer the camera,
	# so both hands stay in view: facing left, the hands swap roles.
	var gripping := _grips_with_both_hands(f)
	_lead = RIGHT
	if gripping and Facing.VECTORS[facing].x < 0:
		_lead = LEFT
	var arms := []
	var rest_w: float = anim.rest
	var hold := _hold_for(f)
	for side in [LEFT, RIGHT]:
		var pose: Vector3 = anim.poses[side * _lead]
		arms.append(_arm_geometry(facing, side, pose, feet + body_shift, squash, y_scale, wrist,
			anim.aim if side * _lead == RIGHT else Vector3.ZERO, rest_w, anim.sway, anim.twist))
		arms[-1]["released"] = side * _lead == RIGHT and _thrown(f)
	# The shoulders ride the torso's tilt around the hips.
	var tilt: float = anim.tilt
	var hip := feet - Vector2(0, rig.hip_height * squash.y) + body_shift
	if not is_zero_approx(tilt):
		for arm in arms:
			arm.shoulder = hip + (arm.shoulder - hip).rotated(tilt)
	# A bow's string follows the drawing hand through a shot.
	var main := f.main_hand()
	if main and main.family_id() in rig.off_hand_held:
		var bow_arm: Dictionary = arms[0] if _held_in(f, LEFT) == main else arms[1]
		var hand_arm: Dictionary = arms[1] if bow_arm == arms[0] else arms[0]
		bow_arm["draw_hand"] = hand_arm.shoulder + hand_arm.reach
		var shot := _shot_of(f)
		bow_arm["pull"] = shot.pull
		bow_arm["arrow"] = shot.arrow
	# Drawing order: a two-handed grip draws the butt hand (and the shaft)
	# first, so the front hand closes over the shaft.
	var order := arms
	if gripping:
		var lead_arm: Dictionary = arms[1] if _lead == RIGHT else arms[0]
		var front_arm: Dictionary = arms[0] if _lead == RIGHT else arms[1]
		_grip_shaft(front_arm, lead_arm, y_scale, wrist, rest_w, hold.get("free_off", false))
		order = [lead_arm, front_arm]
	# A shield in use (a bash, a block, a parry) is brought in front of the
	# body, so it reads even on the far side.
	if f.status == FighterState.Status.ACTION or f.status == FighterState.Status.BLOCKSTUN:
		for arm in arms:
			var held := _held_in(f, arm.side)
			if held and held.is_shield_prop() and (f.status == FighterState.Status.BLOCKSTUN
					or _swing_side(f, f.action) * _lead == arm.side):
				arm.depth = maxf(arm.depth, 0.0)
	# A held weapon (and the hand on it) is drawn in front of the body unless the
	# fighter faces away from the camera: facing sideways or toward it, a weapon
	# in the far arm would be hidden behind the torso, as if held behind the back.
	if Facing.VECTORS[facing].y >= 0:
		for arm in arms:
			var held := _held_in(f, arm.side)
			if held and not held.is_shield_prop() and not _thrown(f):
				arm.depth = maxf(arm.depth, 0.0)
	_update_chains(f, arms, feet, tick)
	var step_45 := PI / 4.0
	return {"facing": facing, "feet": feet, "squash": squash, "body_shift": body_shift,
		"head_shift": head_shift, "arms": arms, "order": order, "tilt": tilt, "hip": hip,
		"body_facing": posmod(facing + roundi(anim.twist / step_45), 8),
		# The head keeps to the plain twist of the move: a big blow's deeper coil turns the body, not the eyes.
		"head_facing": posmod(facing + roundi(anim.twist / step_45), 8) if fused else
			posmod(facing + roundi(anim.twist * rig.head_twist_follow / _by_rung(rig.rung_twist, _rung_now(f)) / step_45), 8),
		"lunge": anim.lunge, "fall": anim.fall, "hair_shift": anim.hair}


## Dangling weapons (flails, whips): a chain of points from the end of the
## handle, swung by verlet physics once per tick (render only, kept per
## fighter), falling under gravity and pulled toward the straight weapon by
## how hard it is being swung: barely at rest (it dangles), more in SF, hard
## in AF (flung out to its full reach). A whip pulls harder near the handle
## than at the tip, so the tip trails and cracks. Links rest on the floor
## (a little below the feet) rather than sinking through it.
func _update_chains(f: FighterState, arms: Array, feet: Vector2, tick: int) -> void:
	var st: Dictionary = _anim_state[f.get_instance_id()]
	var chains: Dictionary = st.get("chains", {})
	var stepping: bool = st.get("chain_tick", -1) != tick
	st.chain_tick = tick
	var pull_key := "pull_rest"
	if f.status == FighterState.Status.ACTION and f.action.kind == ActionData.Kind.ATTACK:
		match f.phase():
			FighterState.Phase.STARTUP:
				pull_key = "pull_startup"
			FighterState.Phase.ACTIVE:
				pull_key = "pull_active"
	for arm in arms:
		var weapon := _held_in(f, arm.side)
		if weapon == null or not rig.dangling.has(weapon.family_id()):
			continue
		var spec: Dictionary = rig.dangling[weapon.family_id()]
		var variants: Dictionary = spec.get("variants", {})
		if variants.has(weapon.id):
			spec = spec.duplicate()
			spec.merge(variants[weapon.id], true)
		var tex := _texture("%s/%s/weapon.png" % [rig.weapon_folder, weapon.id])
		var aim: Vector2 = arm.weapon
		var fore := maxf(aim.length() / rig.arm_length, 0.25)
		var dir := aim.normalized()
		var grip: Vector2 = arm.shoulder + arm.reach * 0.85
		var handle := (tex.get_height() * rig.art_scale if tex else 10.0) * fore
		var start := grip + dir * handle
		var links: int = spec.get("links", 6)
		var link: float = spec.get("link", 5.0)
		# Carried, the lash is coiled short.
		link *= lerpf(1.0, float(spec.get("rest_scale", 1.0)), float(st.get("carry", 0.0)))
		link *= _chain_stretch(f, spec)
		var targets: Array[Vector2] = []
		for k in links + 1:
			targets.append(start + dir * link * k * fore)
		var key: int = arm.side
		var nodes: Array = chains.get(key, [])
		if nodes.size() != (links + 1) * 2:
			nodes = []
			for k in links + 1:
				nodes.append(targets[k])
				nodes.append(targets[k])
		if stepping:
			var pull: float = spec.get(pull_key, 0.05)
			var whip: bool = spec.get("whip", false)
			# How much less the tip is pulled than the handle (it trails and cracks).
			var taper: float = spec.get("taper", 0.6)
			var gravity := Vector2(0, spec.get("gravity", 0.6))
			var damping: float = spec.get("damping", 0.9)
			# Flung out in AF, it may pass below the feet (ahead, toward the camera).
			var floor_y := INF if pull_key == "pull_active" else feet.y + rig.chain_floor
			for k in range(1, links + 1):
				var p: Vector2 = nodes[k * 2]
				var prev: Vector2 = nodes[k * 2 + 1]
				var next := p + (p - prev) * damping + gravity
				var weight := pull * (1.0 - taper * float(k) / links) if whip else pull
				next = next.lerp(targets[k], weight)
				if next.y >= floor_y:
					# Resting on the floor: it slides less.
					next.y = floor_y
					next.x = lerpf(p.x, next.x, 1.0 - rig.chain_floor_friction)
				nodes[k * 2 + 1] = p
				nodes[k * 2] = next
			nodes[0] = start
			nodes[1] = start
			# Keep the links their length (a few passes, from the handle out).
			for _pass in 4:
				for k in range(1, links + 1):
					var a: Vector2 = nodes[(k - 1) * 2]
					var b: Vector2 = nodes[k * 2]
					var d := b - a
					var length := d.length()
					if length > link:
						nodes[k * 2] = a + d / length * link
						nodes[k * 2].y = minf(nodes[k * 2].y, floor_y)
		else:
			nodes[0] = start
		chains[key] = nodes
		var points := PackedVector2Array()
		for k in links + 1:
			points.append(nodes[k * 2])
		arm["chain"] = points
		arm["chain_spec"] = spec
	st.chains = chains


## How much longer a lash is drawn than at rest so its tip lands on the hitbox of the
## attack in hand: the chain grows through the startup, holds through the active frames and
## shrinks back over the recovery. `stretch_ref` is the reach the chain draws at rest (px).
func _chain_stretch(f: FighterState, spec: Dictionary) -> float:
	var ref: float = spec.get("stretch_ref", 0.0)
	if ref <= 0.0 or f.status != FighterState.Status.ACTION or f.action.kind != ActionData.Kind.ATTACK \
			or not f.action.has_melee_hitbox() or f.action.area_radius > 0:
		return 1.0
	var want := maxf(float(f.stats.radius() + f.stats.scaled(f.action.reach)) / ref, 1.0)
	var amount := 1.0
	match f.phase():
		FighterState.Phase.STARTUP:
			amount = _windup_curve(float(f.action_tick + 1) / float(maxi(f.action.startup - 1, 1)))
		FighterState.Phase.RECOVERY:
			amount = 1.0 - clampf(float(f.action_tick - f.action.startup - f.action.active) / float(maxi(f.action.recovery, 1)), 0.0, 1.0)
	return lerpf(1.0, want, amount)


## A smear behind the swinging weapon (or fist) through AF, fading after it:
## the band swept between grip and tip over the last few ticks.
func _draw_trail(canvas: CanvasItem, f: FighterState, arms: Array, feet: Vector2, tick: int) -> void:
	var st: Dictionary = _anim_state[f.get_instance_id()]
	var trail: Array = st.get("trail", [])
	st.trail_feet = feet
	if st.get("trail_tick", -1) != tick:
		st.trail_tick = tick
		# Sampled from the wind-up on, so the first AF frame sweeps the whole swing.
		var swinging := (f.status == FighterState.Status.ACTION and f.phase() != FighterState.Phase.RECOVERY
				and f.action.kind == ActionData.Kind.ATTACK
				and (f.action.has_melee_hitbox() or f.action.area_radius > 0))
		var held := _held_in(f, _swing_side(f, f.action) * _lead) if swinging else null
		if swinging and not (held and rig.books.has(held.family_id())):
			var side := _swing_side(f, f.action) * _lead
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
		var base := trail_color if trail_color.a > 0.0 else rig.trail_color
		var color := Color(base, base.a * k / trail.size())
		# Two triangles: a swept quad can twist, which a polygon can't take.
		var colors := PackedColorArray([color, color, color])
		canvas.draw_primitive(PackedVector2Array([feet + a[0], feet + a[1], feet + b[1]]), colors, PackedVector2Array())
		canvas.draw_primitive(PackedVector2Array([feet + a[0], feet + b[1], feet + b[0]]), colors, PackedVector2Array())


## Read only, for the view's swing arcs (impact pass 2026-11-11): the swing smear's samples, oldest
## first, as [grip, tip] in canvas pixels where the fighter was last drawn; empty when none.
func swing_samples(f: FighterState) -> Array:
	var st: Dictionary = _anim_state.get(f.get_instance_id(), {})
	var feet: Vector2 = st.get("trail_feet", Vector2.ZERO)
	var out := []
	for sample in st.get("trail", []):
		out.append([feet + sample[0], feet + sample[1]])
	return out


## Grip and tip of what the arm swings, relative to the feet.
func _grip_and_tip(arm: Dictionary, weapon: WeaponData, feet: Vector2) -> Array:
	var reach: Vector2 = arm.reach
	var shoulder: Vector2 = arm.shoulder - feet
	if arm.has("chain"):
		var chain: PackedVector2Array = arm.chain
		return [chain[chain.size() / 2] - feet, chain[chain.size() - 1] - feet]
	if weapon and not weapon.is_shield_prop():
		var tex := _texture("%s/%s/weapon.png" % [rig.weapon_folder, weapon.id])
		if tex:
			var aim: Vector2 = arm.weapon
			var grip := shoulder + reach * 0.85
			var ahead := 1.0 - float(rig.grip_behind.get(weapon.family_id(), 0.0))
			var length := tex.get_height() * rig.art_scale * maxf(aim.length() / rig.arm_length, 0.25) * ahead
			return [grip + aim.normalized() * length * 0.3, grip + aim.normalized() * length]
	return [shoulder + reach * 0.6, shoulder + reach * 1.1]


## The fighter's motion this tick: arm poses, body and head offsets and
## squash. Poses and lean ease toward their targets from one sim tick to
## the next (snapping in AF), so state changes don't pop.
func _animate(f: FighterState, facing_index: int, walk_ticks: int, tick: int) -> Dictionary:
	var facing := Vector2(Facing.VECTORS[facing_index]) / Facing.SCALE
	var along := Vector2(facing.x, facing.y * 0.5)
	var p := f.phase() if f.status == FighterState.Status.ACTION else -1
	var active := p == FighterState.Phase.ACTIVE
	# How big the attack is (ImpactWeight): the body commits by it (rig.rung_*).
	var rung_ := _rung_now(f)

	var targets := {LEFT: _pose(f, LEFT), RIGHT: _pose(f, RIGHT)}
	var race_arms := RACE_LOOKS.look_of(f.stats.race)
	if race_arms:
		# The race's body language: its arm carriage at rest, and a wind-up pushed further.
		if f.status == FighterState.Status.FREE:
			for side in targets:
				targets[side] += race_arms.rest_arms
		elif p == FighterState.Phase.STARTUP and race_arms.windup_arm_scale != 1.0 \
				and not f.action.kind in [ActionData.Kind.DODGE, ActionData.Kind.BLOCK]:
			for side in targets:
				targets[side] = GUARD + (targets[side] - GUARD) * race_arms.windup_arm_scale
	# A boss's own stance while it waits (data/boss_builds.json).
	var stance := boss_stance(f.stats.unit)
	if not stance.is_empty() and f.status == FighterState.Status.FREE:
		targets[LEFT] += _vec3(stance.get("left", []))
		targets[RIGHT] += _vec3(stance.get("right", []))
	# A Super gathers: the arms draw in through the first part of SF and rise to the wind-up for the release.
	var gather := _gather_of(f, rung_)
	if gather > 0.0:
		for side in targets:
			targets[side] = _blend(targets[side], rig.gather_pose, gather * rig.gather_arms)
	# A rest hold applies while free (idle and walking): its weight eases in
	# and out with the pose, and the aim sways with the stride.
	var hold_now := _hold_for(f)
	var resting := 0.0 if hold_now.is_empty() else 1.0
	var sway := 0.0
	# How much the wrist turns the weapon ahead: the motion's own value
	# through SF and AF, back to normal over RF.
	var wrist := 1.0
	var motion := _motion_of(f)
	if motion.has("wrist") and p != FighterState.Phase.RECOVERY:
		wrist = motion.wrist
	if f.status == FighterState.Status.FREE and walk_ticks > 0:
		# Arms swing opposite each other while walking.
		var swing := sin(PI * (walk_ticks + rig.walk_frame_ticks * 0.5) / (2.0 * rig.walk_frame_ticks)) * rig.walk_arm_swing \
			* (race_arms.arm_swing_scale if race_arms else 1.0)
		targets[LEFT] += Vector3(swing, 0, 0)
		targets[RIGHT] -= Vector3(swing, 0, 0)
		sway = swing / maxf(rig.walk_arm_swing, 0.001) * float(hold_now.get("sway", rig.rest_sway))

	var boss := BossRules.is_boss(f)
	var race_look := RACE_LOOKS.look_of(f.stats.race)
	var lean := 0.0
	match f.status:
		FighterState.Status.HITSTUN:
			lean = rig.lean_hit
		FighterState.Status.FREE:
			if walk_ticks > 0:
				lean = rig.walk_lean
		FighterState.Status.KO:
			lean = rig.ko_lean
		FighterState.Status.BLOCKSTUN:
			lean = rig.lean_block
		FighterState.Status.ACTION:
			if f.action.kind == ActionData.Kind.DODGE:
				lean = rig.dodge_lean
			elif f.action.kind in [ActionData.Kind.BLOCK]:
				lean = rig.lean_block
			elif p == FighterState.Phase.STARTUP:
				lean = rig.lean_startup * (race_look.windup_scale if race_look else 1.0)
			elif active:
				lean = float(_motion_of(f).get("lean", rig.lean_active)) * (race_look.lean_scale if race_look else 1.0)
	if rung_ > 0 and (p == FighterState.Phase.STARTUP or active):
		lean *= _by_rung(rig.rung_lean, rung_)
	if boss and f.status == FighterState.Status.ACTION:
		# A boss rears back far in SF and throws its whole weight into AF (on top of its race's numbers).
		lean *= rig.boss_lean_mult
	# The attacker bites into a hit that lands: its lean grows through the hit freeze.
	var hold := hold_of(f)
	var biting := active and hold > 0
	if biting:
		lean *= rig.impact_lean
	# The way a hit pushed this fighter, on screen (away from the facing when the hit did not push).
	var pushed := Vector2(f.push_total.x, f.push_total.y * 0.5)
	pushed = pushed.normalized() if pushed.length_squared() > 0.0 else -along.normalized()

	var twist := _twist_target(f, facing_index, walk_ticks)

	var carry := 1.0 if _carrying(f) else 0.0
	var advanced := false
	var sprung := false
	# Ease from last tick's state (render-only, kept per fighter).
	var key := f.get_instance_id()
	var st: Dictionary = _anim_state.get(key, {})
	if st.is_empty() or st.tick > tick:
		st = {"tick": tick, "poses": targets.duplicate(), "lean": lean, "wrist": wrist, "rest": resting,
			"aim": hold_now.get("aim", Vector3.ZERO), "carry": carry, "twist": twist}
	elif st.tick != tick:
		advanced = true
		# A new hit: how heavy it is (its hitstun) and a jolt the way it pushed.
		var stunned := f.stun_ticks if f.status == FighterState.Status.HITSTUN else 0
		# The rung of the blow (the view's word, note_hit; 0 when none came: the plain numbers).
		var blow := int(_pending_hits.get(key, 0))
		_pending_hits.erase(key)
		if stunned > int(st.get("stun", 0)):
			st.weight = clampf(float(stunned) / float(maxi(rig.hit_weight_ticks, 1)), rig.hit_weight_min, rig.hit_weight_max)
			st.hit_rung = blow
			st.stun_from = stunned
			st.knock_v = (st.get("knock_v", Vector2.ZERO) as Vector2) + pushed * rig.hit_knock * float(st.weight) * _by_rung(rig.victim_knock, blow)
			# Hit from behind, the body pitches forward instead of back.
			st.hit_side = -1.0 if pushed.dot(along) > 0.0 else 1.0
		elif blow > 0:
			# A blow that does not stagger (poise, hyperarmor, a boss) still jolts the upper body a little;
			# a boss, never moved, only gives a little and never more than a rung 2 jolt.
			st.hit_rung = 0
			var give := rig.boss_knock * minf(_by_rung(rig.victim_knock, blow), 1.0) if boss \
				else rig.unflinched_knock * _by_rung(rig.victim_knock, blow)
			st.knock_v = (st.get("knock_v", Vector2.ZERO) as Vector2) + pushed * rig.hit_knock * give
		st.stun = stunned
		var took := int(st.get("hit_rung", 0))
		var damping := minf(rig.hit_knock_damping * _by_rung(rig.victim_settle, took), 0.9)
		st.knock_v = (st.get("knock_v", Vector2.ZERO) as Vector2) * damping - (st.get("knock", Vector2.ZERO) as Vector2) * rig.hit_knock_stiffness
		st.knock = ((st.get("knock", Vector2.ZERO) as Vector2) + (st.knock_v as Vector2)).limit_length(rig.hit_knock_max * _by_rung(rig.victim_knock_max, took))
		if f.status == FighterState.Status.HITSTUN:
			lean *= float(st.get("weight", 1.0)) * float(st.get("hit_side", 1.0)) * _by_rung(rig.victim_lean, took)
		# Hair trails the head: it lags behind the fighter's own motion on screen.
		var here := Vector2(f.pos) / float(CombatSim.UNITS_PER_PX)
		var moved_px: Vector2 = here - (st.get("at", here) as Vector2)
		st.at = here
		var trail := (-Vector2(moved_px.x, moved_px.y * 0.5) * rig.hair_trail).limit_length(rig.hair_trail_max)
		st.hair = (st.get("hair", Vector2.ZERO) as Vector2).lerp(trail, rig.head_stiffness)
		var winding := f.status == FighterState.Status.ACTION and p == FighterState.Phase.STARTUP
		var k := 1.0 if active else (rig.windup_follow if winding else rig.pose_follow) * (rig.boss_windup_follow if boss else 1.0)
		# Outside SF and AF the pose rides a spring: it overshoots and settles (rig.spring_*).
		sprung = not active and not winding and rig.spring_stiffness > 0.0 and f.status != FighterState.Status.KO
		var vel: Dictionary = st.get("vel", {})
		for side in targets:
			var before: Vector3 = st.poses[side]
			if sprung:
				var v: Vector3 = vel.get(side, Vector3.ZERO) * rig.spring_damping + (targets[side].normalized() - before.normalized()) * rig.spring_stiffness
				var moved := before.normalized() + v
				st.poses[side] = moved.normalized() if moved.length_squared() > 0.01 else targets[side]
				vel[side] = v
			else:
				st.poses[side] = _blend(before, targets[side], k)
				vel[side] = ((st.poses[side] as Vector3).normalized() - before.normalized()).limit_length(rig.spring_max_speed / maxf(rig.spring_carry, 0.01)) * rig.spring_carry
		st.vel = vel
		if sprung:
			st.lean_v = float(st.get("lean_v", 0.0)) * rig.spring_damping + (lean - st.lean) * rig.spring_stiffness * (2.0 if f.status == FighterState.Status.HITSTUN else 1.0)
			st.lean += st.lean_v
		else:
			var lean_before: float = st.lean
			st.lean = lerpf(st.lean, lean, k)
			st.lean_v = (st.lean - lean_before) * rig.spring_carry
		# A move or a hit sets the twist itself (its curve is already smooth);
		# walking and settling back ease into it.
		var twist_k := 1.0 if f.status in [FighterState.Status.ACTION, FighterState.Status.HITSTUN] else rig.pose_follow
		st.twist = lerpf(st.get("twist", twist), twist, twist_k)
		st.wrist = lerpf(st.get("wrist", wrist), wrist, k)
		st.rest = lerpf(st.get("rest", resting), resting, k)
		st.carry = lerpf(st.get("carry", carry), carry, k)
		# The aim eases between holds (a body move lowers the weapon).
		var aim_to: Vector3 = hold_now.get("aim", Vector3.ZERO)
		if not aim_to.is_zero_approx():
			st.aim = aim_to if st.get("aim", Vector3.ZERO).is_zero_approx() else st.aim.lerp(aim_to, k)
		st.tick = tick
	# Down: topple over backward through rig.ko_fall_ticks, a small bounce as it lands.
	var fall := 0.0
	if f.status == FighterState.Status.KO:
		if not st.has("ko_from"):
			st.ko_from = tick
		var u := clampf(float(tick - int(st.ko_from)) / float(maxi(rig.ko_fall_ticks, 1)), 0.0, 1.0)
		var drop := (u / 0.75) * (u / 0.75) if u < 0.75 else 1.0 - sin((u - 0.75) / 0.25 * PI) * 0.08
		var away := -signf(along.x) if absf(along.x) > 0.1 else 1.0
		fall = away * rig.ko_fall_angle * drop
	else:
		st.erase("ko_from")
	_anim_state[key] = st

	var bob := 0.0
	if walk_ticks > 0:
		# Highest mid-step, lowest as each foot lands.
		bob = rig.walk_bob * (race_look.walk_bob_scale if race_look else 1.0) * absf(sin(PI * (walk_ticks - rig.walk_frame_ticks * 0.5) / (2.0 * rig.walk_frame_ticks)))
		if boss:
			bob *= rig.boss_walk_bob_mult
	elif f.status == FighterState.Status.FREE:
		bob = rig.breathe_amount * (race_look.breathe_scale if race_look else 1.0) * (0.5 + 0.5 * sin(
				tick * rig.breathe_speed * (race_look.breathe_speed_scale if race_look else 1.0)))
		if boss:
			# Slow, deep breaths.
			bob = rig.breathe_amount * (race_look.breathe_scale if race_look else 1.0) * rig.boss_breathe_mult * (0.5 + 0.5 * sin(
					tick * rig.breathe_speed * (race_look.breathe_speed_scale if race_look else 1.0) * rig.boss_breathe_speed_mult))
			bob *= float(stance.get("breath", 1.0))

	var squash := Vector2.ONE
	if hold_of(f) > 0 and f.status != FighterState.Status.ACTION:
		var crush := rig.hit_squash * _by_rung(rig.victim_squash, int(st.get("hit_rung", 0)))
		squash = Vector2(1.0 + crush, 1.0 - crush)
	elif f.status == FighterState.Status.KO:
		squash = rig.ko_squash
	elif p != -1 and f.action.kind == ActionData.Kind.DODGE:
		squash = rig.dodge_squash
	elif active and (f.action_tick - f.action.startup < rig.stretch_ticks or biting):
		squash = Vector2(1.0 - rig.attack_stretch, 1.0 + rig.attack_stretch)
	elif gather > 0.0:
		# Gathering: the body sets low and wide.
		squash = Vector2(1.0 + rig.gather_squash * gather, 1.0 - rig.gather_squash * gather)

	# A Champion's and an Elite's body is broader than a Grunt's (rig.rank_width), so rank reads from the silhouette.
	var unit := f.stats.unit
	if unit != null and unit.category == UnitData.Category.SOLDIER and unit.rank > 0:
		squash.x *= rig.rank_width[mini(unit.rank, rig.rank_width.size() - 1)]

	# A boss's own build (data/boss_builds.json): wide, squat, tall or thin.
	var own := boss_build(unit)
	if not own.is_empty() and f.status != FighterState.Status.KO:
		squash *= Vector2(own.get("width", 1.0), own.get("height", 1.0))

	# A Race Fighter's own frame and a mini-boss's bigger one (data/boss_builds.json).
	var frame := side_build(f.stats)
	if not frame.is_empty() and f.status != FighterState.Status.KO:
		squash *= Vector2(frame.get("width", 1.0), frame.get("height", 1.0))

	# Body moves: a lean of their own, a crouch through SF and AF, a hop.
	var crouch := 0.0
	var lift := 0.0
	if p != -1 and p != FighterState.Phase.RECOVERY:
		crouch = float(motion.get("crouch", 0.0))
		if f.action.kind == ActionData.Kind.DODGE:
			crouch = maxf(crouch, rig.dodge_crouch)
	var step := 0.0
	if p != -1 and _steps_in(f.action):
		var a := f.action
		var since := f.action_tick - a.startup
		var stride := rig.attack_step * (rig.boss_step_mult if boss else 1.0) * (race_look.step_scale if race_look else 1.0) \
			* _by_rung(rig.rung_step, rung_)
		var plant := rig.cast_step if _is_cast(f, rung_) else 1.0
		stride *= plant
		# Driving on into the target through the hit freeze (the push stays until RF takes the step back).
		var push := 0.0
		if biting:
			if int(st.get("bite_serial", -1)) != f.action_serial:
				st.bite_serial = f.action_serial
				st.bite_total = 0
				st.bite_done = 0.0
			st.bite_total = maxi(int(st.bite_total), hold + 1)
			var u := 1.0 - float(hold) / float(maxi(int(st.bite_total), 1))
			st.bite_done = maxf(float(st.bite_done), 1.0 - (1.0 - u) * (1.0 - u))
		if int(st.get("bite_serial", -1)) == f.action_serial:
			push = _by_rung(rig.rung_freeze_push, rung_, 0.0) * float(st.get("bite_done", 0.0)) * plant
		if p == FighterState.Phase.STARTUP:
			# The wind-up: a dip that gets there early and holds until the strike.
			crouch = maxf(crouch, rig.attack_dip * _by_rung(rig.rung_dip, rung_) * _windup_curve(float(f.action_tick + 1) / float(maxi(a.startup, 1))))
		elif active:
			# A long AF eases the step back toward the shadow after it lands (rig.long_active_ticks).
			step = (stride * minf(float(since + 1) / float(maxi(rig.attack_step_ticks, 1)), 1.0) + push) \
				* _active_step_share(a, since)
		else:
			var back := _return_of(f, rung_)
			step = (stride + push) * _active_step_share(a, a.active - 1) * (1.0 - back) * (1.0 - back)
	# The Super's gather: a deep crouch, then a slow rise onto the toes for the release.
	if p == FighterState.Phase.STARTUP and _by_rung(rig.gather_crouch, rung_, 0.0) > 0.0:
		crouch = maxf(crouch, rig.attack_dip * _by_rung(rig.gather_crouch, rung_, 0.0) * gather)
		var t := float(f.action_tick + 1) / float(maxi(f.action.startup, 1))
		var part := _by_rung(rig.gather_part, rung_, 0.5)
		var rise := clampf((t - part) / maxf(1.0 - part, 0.01), 0.0, 1.0)
		lift += _by_rung(rig.gather_rise, rung_, 0.0) * rise * rise
	if race_look and p == FighterState.Phase.STARTUP:
		crouch = maxf(crouch, (race_look.windup_scale - 1.0) * RACE_WINDUP_CROUCH)
	if p != -1 and motion.has("hop"):
		lift = float(motion.hop) * _hop_curve(f)
	var lunge := false
	if p != -1 and f.action.kind == ActionData.Kind.DODGE:
		lunge = true
	elif p != -1 and _steps_in(f.action):
		var a := f.action
		lunge = active or (p == FighterState.Phase.RECOVERY and float(f.action_tick - a.startup - a.active)
			< float(a.recovery) * maxf(rig.lunge_recovery_part, _by_rung(rig.rung_hold, rung_, 0.0)))
	var lean_px: Vector2 = along * st.lean
	if boss and f.status == FighterState.Status.FREE and walk_ticks == 0:
		# Weight shifting from foot to foot while it waits.
		lean_px += Vector2(sin(float(tick) * rig.breathe_speed * rig.boss_breathe_speed_mult * 0.5) * rig.boss_sway * float(stance.get("sway", 1.0)), 0.0)
	if not own.is_empty() and f.status != FighterState.Status.KO:
		lean_px += along * float(own.get("hunch", 0.0))
	var side_px := Vector2.ZERO
	if race_look and f.status != FighterState.Status.KO:
		# The race's posture, and a skitter across the stride while it walks.
		lean_px += along * race_look.hunch
		if walk_ticks > 0 and race_look.skitter != 0.0:
			side_px.x = sin(walk_ticks * RACE_SKITTER_SPEED) * race_look.skitter
		elif race_look.rattle != 0.0 and f.status == FighterState.Status.FREE:
			# Bones shiver now and then: a burst every RACE_RATTLE_EVERY ticks.
			if tick % RACE_RATTLE_EVERY < RACE_RATTLE_TICKS:
				side_px.x = (1.0 if tick % 2 == 0 else -1.0) * race_look.rattle
	lean_px += side_px
	var head_lean := lean_px * (rig.hit_head_snap * _by_rung(rig.victim_head, int(st.get("hit_rung", 0)))
		if f.status == FighterState.Status.HITSTUN else 1.5)
	# A big blow: the head leads the body into it, through the wind-up's second half and the strike.
	if rung_ > 0 and (active or p == FighterState.Phase.STARTUP):
		var lead := 1.0
		if p == FighterState.Phase.STARTUP:
			lead = clampf(float(f.action_tick + 1) / float(maxi(f.action.startup, 1)) * 2.0 - 1.0, 0.0, 1.0)
		head_lean += along * _by_rung(rig.rung_head_lead, rung_, 0.0) * lead
	# A heavy blow folds the one it hits: the body and head drop, easing out through the hitstun.
	if f.status == FighterState.Status.HITSTUN:
		var fold := _by_rung(rig.victim_fold, int(st.get("hit_rung", 0)), 0.0)
		if fold > 0.0:
			var left := float(f.stun_ticks) / float(maxi(int(st.get("stun_from", 1)), 1))
			crouch = maxf(crouch, fold * clampf(left, 0.0, 1.0))
	# The dip rides the body's spring (the body pops up out of a wind-up and settles) and the
	# head trails the body on a softer one. Once a tick; the view may draw a fighter twice.
	if not st.has("head"):
		st.head = head_lean
		st.dip = crouch
	elif advanced:
		if biting:
			# The strike pose is held at full extension through the hit freeze: no spring relaxes or overshoots.
			st.dip = crouch
			st.dip_v = 0.0
			st.head = head_lean
			st.head_v = Vector2.ZERO
		elif rig.spring_stiffness > 0.0 and f.status != FighterState.Status.KO:
			st.dip_v = float(st.get("dip_v", 0.0)) * rig.spring_damping + (crouch - float(st.dip)) * rig.spring_stiffness * 1.6
			st.dip = float(st.dip) + float(st.dip_v)
			st.head_v = (st.get("head_v", Vector2.ZERO) as Vector2) * rig.head_damping + (head_lean - (st.head as Vector2)) * rig.head_stiffness
			st.head = (st.head as Vector2) + (st.head_v as Vector2)
		else:
			st.dip = crouch
			st.head = head_lean
		# A dodge leaves afterimages where the body was (rig.dodge_ghosts).
		var ghosts: Array = st.get("ghosts", [])
		ghosts = ghosts.filter(func(g): return tick - int(g.tick) < int(g.get("life", rig.dodge_ghost_life)))
		if p != -1 and p != FighterState.Phase.RECOVERY and f.action.kind == ActionData.Kind.DODGE \
				and f.action_tick % maxi(rig.dodge_ghost_every, 1) == 0 and ghosts.size() < rig.dodge_ghosts * 2:
			ghosts.append({"pos": f.pos, "tick": tick})
		# A rushing Skill leaves a chain of them in its colours (SkillStaging.rush_ghost, set by the view).
		elif not rush_ghost.is_empty() and f.action_tick % maxi(int(rush_ghost.every), 1) == 0 \
				and ghosts.size() < int(rush_ghost.most):
			ghosts.append({"pos": f.pos, "tick": tick, "life": int(rush_ghost.life), "color": rush_ghost.color})
		st.ghosts = ghosts
	crouch = float(st.dip)
	head_lean = st.head
	var knock: Vector2 = st.get("knock", Vector2.ZERO)
	# However hard the lean and the knock, the torso stays over the hips (rig.body_reach_max): past that
	# the tilt around the hips carries the blow.
	var body := (lean_px + knock).limit_length(rig.body_reach_max) - Vector2(0, bob * 0.6 - crouch)
	var head := head_lean + knock * rig.hit_knock_head - Vector2(0, bob - crouch)
	return {
		"poses": st.poses,
		"body": body,
		# The head snaps and leads, but stays on the neck (rig.head_reach_max).
		"head": body + (head - body).limit_length(rig.head_reach_max),
		"hair": st.get("hair", Vector2.ZERO) - knock * 0.25,
		"squash": squash,
		"wrist": st.get("wrist", wrist),
		"rest": st.get("rest", resting),
		"aim": st.get("aim", Vector3.ZERO),
		"carry": st.get("carry", carry),
		"sway": sway,
		"lift": lift,
		"step": along * step,
		"twist": st.get("twist", twist),
		"tilt": st.lean * rig.tilt_per_lean * facing.x,
		"lunge": lunge,
		"fall": fall,
		"ghosts": st.get("ghosts", []),
	}


## The torso's twist this tick (radians, positive turns the facing clockwise
## on screen): a swing coils away from its arm through SF, unwinds past the
## facing through AF and settles in RF; a hit snaps it away; a walk counters
## the stride. Render only.
func _twist_target(f: FighterState, facing_index: int, walk_ticks: int) -> float:
	match f.status:
		FighterState.Status.HITSTUN:
			return rig.hit_twist * (1.0 if f.get_instance_id() % 2 == 0 else -1.0)
		FighterState.Status.KO:
			return rig.hit_twist * 0.6
		FighterState.Status.FREE:
			if walk_ticks > 0:
				return rig.walk_twist * sin(PI * (walk_ticks + rig.walk_frame_ticks * 0.5) / (2.0 * rig.walk_frame_ticks))
			return 0.0
		FighterState.Status.ACTION:
			pass
		_:
			return 0.0
	var a := f.action
	if a == null or a.kind in [ActionData.Kind.DODGE, ActionData.Kind.BLOCK]:
		return 0.0
	var motion := _motion_of(f)
	if motion.get("spin", false):
		return 0.0
	# The swinging arm, on the body (a two-handed grip facing left swaps the hands).
	var lead := RIGHT
	if _grips_with_both_hands(f) and Facing.VECTORS[facing_index].x < 0:
		lead = LEFT
	var side := float(_swing_side(f, a) * lead)
	var r := _rung_now(f)
	var coil := side * float(motion.get("twist", rig.twist_swing * _sweep_of(motion))) * _by_rung(rig.rung_twist, r)
	if _is_cast(f, r):
		# A caster keeps its chest to the target: neither the coil nor the unwind turns it a facing away.
		var most := rig.cast_twist_max / maxf(rig.twist_release, 1.0)
		coil = clampf(coil, -most, most)
	var p := f.phase()
	if p == FighterState.Phase.STARTUP:
		# Coil through most of SF, then unwind so the body is square to the
		# facing as AF starts (the weapon reaches its hitbox on time).
		var t := float(f.action_tick + 1) / float(maxi(a.startup, 1))
		if t < rig.twist_coil_part:
			var c := t / rig.twist_coil_part
			return coil * c * c * (3.0 - 2.0 * c)
		return coil * (1.0 - (t - rig.twist_coil_part) / (1.0 - rig.twist_coil_part))
	if p == FighterState.Phase.ACTIVE:
		var u := minf(float(f.action_tick - a.startup + 1) / float(maxi(mini(a.active, rig.attack_step_ticks + 2), 1)), 1.0)
		u = 1.0 - (1.0 - u) * (1.0 - u)
		return -coil * rig.twist_release * u
	var back := _return_of(f, r)
	return -coil * rig.twist_release * (1.0 - back) * (1.0 - back)


## How much of a sweep a motion is (0.5 a straight thrust, 1 a wide swing):
## the sideways and up-down travel from its wind-up to its last strike pose.
func _sweep_of(motion: Dictionary) -> float:
	var windup: Vector3 = motion.get("windup", Vector3.ZERO)
	var strike: Array = motion.get("strike", [])
	if strike.is_empty():
		return 0.5
	var last: Vector3 = strike[-1]
	var travel := absf(windup.y - last.y) + 0.5 * absf(windup.z - last.z)
	return clampf(0.5 + 0.5 * travel, 0.5, 1.0)


## Whether an action moves the whole body (a step into it): attacks and Skills
## that hit, not dodges, parries, blocks or moves that already travel.
func _steps_in(a: ActionData) -> bool:
	if a == null or a.kind in [ActionData.Kind.DODGE, ActionData.Kind.BLOCK]:
		return false
	return a.move_distance == 0


## How high a hopping move is (0 to 1): an arc over its travel (move_start for
## move_frames), or over its AF when it doesn't move.
func _hop_curve(f: FighterState) -> float:
	var a := f.action
	var from := a.startup
	var length := a.active
	if a.move_frames > 0:
		from = a.move_start
		length = a.move_frames
	var k := f.action_tick - from
	if k < 0 or k >= length:
		return 0.0
	return sin(PI * (k + 1) / (length + 1))


## A kicking leg ({} when not kicking): through the AF of a motion with
## "kick" (and the last SF frames, chambered, and the first RF frames,
## pulled back), from the hip out along the
## facing, rising from `kick_low` to the motion's "kick" height (radians up
## from level). A "kick_flurry" motion snaps kicks out high and low by turns.
func _kick_leg(f: FighterState, facing_index: int, feet: Vector2, y_scale: float) -> Dictionary:
	var motion := _motion_of(f)
	if not motion.has("kick") or f.status != FighterState.Status.ACTION:
		return {}
	var a := f.action
	var since := f.action_tick - a.startup
	if since < -2 or since >= a.active + rig.kick_retract_ticks:
		return {}
	var high := float(motion.kick)
	var angle := rig.kick_low
	var reach := rig.kick_length * (0.6 if since < 0 else 1.0)
	if since >= a.active:
		# Pulled back in over the first RF frames.
		var back := float(since - a.active + 1) / (rig.kick_retract_ticks + 1)
		angle = lerpf(high, rig.kick_low, back)
		reach = rig.kick_length * lerpf(1.0, 0.6, back)
	elif since >= 0:
		var t := float(since + 1) / maxi(a.active, 1)
		if motion.get("kick_flurry", false):
			angle = high if (since / 3) % 2 == 0 else (high + rig.kick_low) * 0.5
		else:
			angle = lerpf(rig.kick_low, high, minf(t * 2.0, 1.0))
	var facing := Vector2(Facing.VECTORS[facing_index]) / Facing.SCALE
	var flat := Vector2(facing.x, facing.y * y_scale).normalized()
	var hip := feet - Vector2(0, rig.hip_height)
	var foot := hip + flat * cos(angle) * reach - Vector2(0, sin(angle) * reach)
	var colors := _leg_colors(f.stats.pants)
	return {"hip": hip, "foot": foot, "lift": sin(angle) * reach, "behind": facing.y < 0.0, "leg": colors[0], "boot": colors[1]}


## The kicking leg's colors, read off the legs art the fighter wears (the
## armor's, else the base legs): the average of the thighs and of the boots,
## so a kick matches the trousers. Falls back to the rig's colors.
func _leg_colors(pants: ArmorData) -> Array:
	var folder := "%s/%s" % [rig.armor_folder, pants.art_folder()] if pants else _base_folder()
	if _leg_color_cache.has(folder):
		return _leg_color_cache[folder]
	var colors := [rig.kick_leg_color, rig.kick_foot_color]
	var tex := _texture("%s/legs_S_0.png" % folder)
	var img := tex.get_image() if tex else null
	if img:
		if img.is_compressed():
			img.decompress()
		var bands := [[0.15, 0.45], [0.8, 0.95]]
		for b in 2:
			var sum := Color(0, 0, 0, 0)
			var n := 0
			for y in range(int(img.get_height() * bands[b][0]), int(img.get_height() * bands[b][1])):
				for x in img.get_width():
					var c := img.get_pixel(x, y)
					if c.a > 0.9 and c.get_luminance() > 0.08:
						sum += c
						n += 1
			if n > 0:
				colors[b] = Color(sum.r / n, sum.g / n, sum.b / n)
	_leg_color_cache[folder] = colors
	return colors


func _draw_kick_leg(canvas: CanvasItem, kick: Dictionary, tint: Color) -> void:
	var hip: Vector2 = kick.hip
	var foot: Vector2 = kick.foot
	var knee := hip.lerp(foot, 0.5) - Vector2(0, 2)
	_xf(canvas, Transform2D.IDENTITY)
	_polyline(canvas, PackedVector2Array([hip, knee, foot]), rig.kick_outline, rig.kick_width + 3.0)
	# Low poly: thigh and shin as flat facets, lit on top and shaded below,
	# and a six-sided boot.
	var leg: Color = kick.leg * tint
	var lit := leg.lightened(rig.kick_facet_contrast)
	var shade := leg.darkened(rig.kick_facet_contrast)
	for seg in [[hip, knee, 1.0, 0.85], [knee, foot, 0.85, 0.7]]:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		if a.distance_squared_to(b) < 0.01:
			continue
		var side := (b - a).orthogonal().normalized()
		if side.y > 0.0:
			side = -side
		var wa: float = rig.kick_width * 0.5 * seg[2]
		var wb: float = rig.kick_width * 0.5 * seg[3]
		_draw_quad(canvas, a + side * wa, b + side * wb, b, a, lit)
		_draw_quad(canvas, a, b, b - side * wb, a - side * wa, shade)
	var r := rig.kick_width * 0.7
	var boot := PackedVector2Array()
	var rim := PackedVector2Array()
	for k in 6:
		var ang := TAU * k / 6.0 + 0.3
		boot.append(foot + Vector2(cos(ang), sin(ang)) * r)
		rim.append(foot + Vector2(cos(ang), sin(ang)) * (r + 1.5))
	_poly(canvas, rim, rig.kick_outline)
	var shoe: Color = kick.boot * tint
	for k in 6:
		var mid := (boot[k] + boot[(k + 1) % 6]) * 0.5 - foot
		var c := shoe.lightened(rig.kick_facet_contrast) if mid.y < 0.0 else shoe
		_prim(canvas, PackedVector2Array([foot, boot[k], boot[(k + 1) % 6]]), PackedColorArray([c, c, c]))


## The weapon or shield held on `side`: the main-hand weapon on the right, the shield a shield weapon
## carries (ShieldProp) on the left.
func _held_in(f: FighterState, side: int) -> WeaponData:
	var main := f.main_hand()
	if main and main.two_handed and _grips_with_both_hands(f):
		return main if side == _lead else null
	if main and main.two_handed and (main.family_id() in rig.off_hand_held or rig.books.has(main.family_id())):
		# A bow or a tome is held in the off hand; the main hand draws the
		# string or casts.
		return main if side == LEFT else null
	if side == RIGHT:
		return main
	return ShieldProp.of(main)


## True while the off hand grips the main-hand weapon: a two-handed weapon
## (not a bow), unless the current move uses both hands on its own.
func _grips_with_both_hands(f: FighterState) -> bool:
	var main := f.main_hand()
	if main == null or not main.two_handed or main.family_id() in rig.off_hand_held or rig.books.has(main.family_id()):
		return false
	var motion := _motion_of(f)
	return motion.is_empty() or not motion.get("both", false)


## Moves the off arm so its hand grips the weapon's shaft, up the shaft from
## the main hand. Worked out in 3D, so both hands stay on the shaft from
## every facing; the main hand is pulled back toward the hip to make room.
func _grip_shaft(off: Dictionary, main: Dictionary, y_scale: float, wrist: float, rest_w := 0.0,
		free_off := false) -> void:
	# A shaft held in both hands stays nearer level, pointing ahead (less so
	# in a swing that lets the weapon follow the arms, and not at all in a
	# rest hold, which sets the aim itself).
	var aim: Vector3 = (main.weapon_3d + main.forward_3d * rig.two_hand_level * wrist * (1.0 - rest_w)).normalized()
	main.weapon = _project(aim * rig.arm_length, y_scale)
	var main_hand: Vector3 = main.shoulder_3d + main.reach_3d * rig.two_hand_main_reach
	var grip := main_hand + aim * rig.two_hand_grip
	var off_reach: Vector3 = (grip - off.shoulder_3d).limit_length(rig.arm_length * rig.grip_stretch)
	main.reach = _project(main.reach_3d * rig.two_hand_main_reach * lerpf(1.0, 1.0 / rig.two_hand_main_reach, rest_w if free_off else 0.0), y_scale)
	# A hold with a free off hand lets it go of the shaft (its own pose stays).
	off.reach = off.reach.lerp(_project(off_reach, y_scale), 1.0 - (rest_w if free_off else 0.0))
	off.weapon = main.weapon
	off.depth = off.shoulder_3d.y + off_reach.y * 0.5


## The arm that throws `a`: the left one for moves of the off-hand weapon or
## shield that the main hand doesn't provide, else the right one.
func _swing_side(f: FighterState, a: ActionData) -> int:
	var main := f.main_hand()
	if main and main.two_handed:
		return RIGHT
	# The Block is raised with the shield arm.
	if a.kind == ActionData.Kind.BLOCK and ShieldProp.of(main) != null:
		return LEFT
	return RIGHT


## Height of the top of the head above the feet, for things drawn above it.
func head_top() -> float:
	if rig.head_top_height > 0.0:
		return rig.neck_height + rig.head_top_height
	var head := _texture("%s/head_0_S.png" % rig.sex_folders[0])
	return rig.neck_height + (head.get_height() * rig.art_scale - rig.head_drop if head else 20.0)


# --- Parts ---

## Draws a base part and, on top of it, the armor piece covering it (if any).
## Both are anchored at their bottom center, `drop` px above the canvas's
## bottom. The base part is in `folder` (the rig's base folder by default).
func _draw_part(canvas: CanvasItem, file: String, armor: ArmorData, bottom: Vector2,
		mirror: float, squash: Vector2, tint: Color, drop: float, folder := "", rotation := 0.0) -> void:
	var xf := _part_transform(bottom, mirror, squash, rotation)
	_draw_art(canvas, _art_in(folder if folder != "" else rig.base_folder, file), xf, drop, tint)
	if armor:
		_draw_piece_art(canvas, _art_in(_gear_dir(armor), file), xf, drop, tint, armor.gear_level)


## The head: the face, its markings, facial hair, the hair (unless the helm
## covers it) and the helm. Their outlines go under all of them, so none
## crosses the face.
func _draw_head(canvas: CanvasItem, dir: String, helm: ArmorData, look: Appearance, folder: String,
		bottom: Vector2, mirror: float, squash: Vector2, tint: Color, rotation := 0.0, hair_shift := Vector2.ZERO) -> void:
	var xf := _part_transform(bottom, mirror, squash, rotation)
	# Hair trails the head by a few px.
	var hair_xf := xf.translated(hair_shift)
	var hidden := helm != null and helm.art_folder() in rig.hair_hidden_by
	var parts := _head_parts(folder, dir, look, hidden)
	for part: Array in parts:
		_draw_ink_art(canvas, part[0], hair_xf if part[2] else xf, part[1], tint)
	for part: Array in parts:
		_draw_art(canvas, part[0], hair_xf if part[2] else xf, part[1], tint, false)
	if helm:
		_draw_piece_art(canvas, _art_in(_gear_dir(helm), "head_" + dir), xf, rig.head_drop, tint, helm.gear_level)


## The head's parts for a look, a facing and a helm that hides the hair or not, kept (`_heads`): each
## [its art, its drop, whether it is the hair].
func _head_parts(folder: String, dir: String, look: Appearance, hidden: bool) -> Array:
	var key := ((((look.face * 1000 + look.markings) * 1000 + look.facial_hair) * 1000 + look.jewelry) * 1000
		+ look.hair) * 2 + (1 if hidden else 0)
	var by_dir: Dictionary = _heads.get(folder, NO_DICT)
	if by_dir.is_empty():
		by_dir = {dir: {}}
		_heads[folder] = by_dir
	var by_look: Dictionary = by_dir.get(dir, NO_DICT)
	if by_look.is_empty():
		by_look = {key: null}
		by_dir[dir] = by_look
	var kept: Variant = by_look.get(key)
	if kept != null:
		return kept
	var parts := [[_art("%s/head_%d_%s" % [folder, look.face, dir]), rig.head_drop, false]]
	if look.markings > 0:
		parts.append([_art("%s/mark_%d_%s" % [folder, look.markings, dir]), rig.head_drop, false])
	if look.facial_hair > 0:
		parts.append([_art("%s/beard_%d_%s" % [folder, look.facial_hair, dir]), rig.head_drop, false])
	if look.jewelry > 0:
		parts.append([_art("%s/jewel_%d_%s" % [folder, look.jewelry, dir]), rig.head_drop, false])
	if not hidden:
		parts.append([_art("%s/hair_%d_%s" % [folder, look.hair, dir]), rig.hair_drop, true])
	by_look[key] = parts
	return parts


## Where a part's canvas goes: its bottom center at `bottom`, mirrored and
## squashed.
## Sets the canvas transform to `t`, under the fall of a fighter that is down.
func _xf(canvas: CanvasItem, t: Transform2D) -> void:
	if _defer:
		_ops.append(OP_XF)
		_ops.append(_ko_xf * t)
		if _rim_too:
			canvas.draw_set_transform_matrix(_rim_ko * t)
		return
	canvas.draw_set_transform_matrix(_ko_xf * t)


## The canvas's own draws, kept for `_play_ops` on the figure's one walk (`_defer`), else made at once.
func _tex(canvas: CanvasItem, tex: Texture2D, at: Vector2, color: Color) -> void:
	if _defer:
		_ops.append(OP_TEX)
		_ops.append(tex)
		_ops.append(at)
		_ops.append(color)
		return
	canvas.draw_texture(tex, at, color)


func _poly(canvas: CanvasItem, points: PackedVector2Array, color: Color, uvs := PackedVector2Array(),
		tex: Texture2D = null) -> void:
	if _defer:
		_ops.append(OP_POLY)
		_ops.append(points)
		_ops.append(color)
		_ops.append(uvs)
		_ops.append(tex)
		return
	canvas.draw_colored_polygon(points, color, uvs, tex)


func _prim(canvas: CanvasItem, points: PackedVector2Array, colors: PackedColorArray) -> void:
	if _defer:
		_ops.append(OP_PRIM)
		_ops.append(points)
		_ops.append(colors)
		return
	canvas.draw_primitive(points, colors, PackedVector2Array())


func _line(canvas: CanvasItem, a: Vector2, b: Vector2, color: Color, width: float) -> void:
	if _defer:
		_ops.append(OP_LINE)
		_ops.append(a)
		_ops.append(b)
		_ops.append(color)
		_ops.append(width)
		return
	canvas.draw_line(a, b, color, width)


func _polyline(canvas: CanvasItem, points: PackedVector2Array, color: Color, width: float) -> void:
	if _defer:
		_ops.append(OP_POLYLINE)
		_ops.append(points)
		_ops.append(color)
		_ops.append(width)
		return
	canvas.draw_polyline(points, color, width)


## Makes the kept draws, in the order the walk met them.
func _play_ops(canvas: CanvasItem) -> void:
	var ops := _ops
	var n := ops.size()
	var i := 0
	while i < n:
		match ops[i]:
			OP_XTEX:
				canvas.draw_set_transform_matrix(ops[i + 1])
				canvas.draw_texture(ops[i + 2], ops[i + 3], ops[i + 4])
				i += 5
			OP_XF:
				canvas.draw_set_transform_matrix(ops[i + 1])
				i += 2
			OP_TEX:
				canvas.draw_texture(ops[i + 1], ops[i + 2], ops[i + 3])
				i += 4
			OP_PRIM:
				canvas.draw_primitive(ops[i + 1], ops[i + 2], PackedVector2Array())
				i += 3
			OP_POLY:
				canvas.draw_colored_polygon(ops[i + 1], ops[i + 2], ops[i + 3], ops[i + 4])
				i += 5
			OP_LINE:
				canvas.draw_line(ops[i + 1], ops[i + 2], ops[i + 3], ops[i + 4])
				i += 5
			OP_POLYLINE:
				canvas.draw_polyline(ops[i + 1], ops[i + 2], ops[i + 3])
				i += 4
	ops.clear()


func _xf_at(canvas: CanvasItem, pos: Vector2, rot := 0.0, scale := Vector2.ONE) -> void:
	_xf(canvas, Transform2D(rot, scale, 0.0, pos))


func _part_transform(bottom: Vector2, mirror: float, squash: Vector2, rotation := 0.0) -> Transform2D:
	return Transform2D(rotation, Vector2(rig.art_scale * mirror, rig.art_scale) * squash, 0.0, bottom)


## Draws the art at `stem` (a path without .png), those layers that exist:
## its outline (<stem>_ink, unless `ink` is false), each tinted layer
## (TINT_LAYERS) in the fighter's colors, then the rest. `drop` is how far
## the canvas reaches below its anchor; a negative one hangs the canvas
## from its top (arms).
func _draw_layers(canvas: CanvasItem, stem: String, xf: Transform2D, drop: float, tint: Color,
		ink := true) -> void:
	_draw_art(canvas, _art(stem), xf, drop, tint, ink)


## `_draw_layers` for art already looked up (`_art`, `_art_in`).
func _draw_art(canvas: CanvasItem, art: Array, xf: Transform2D, drop: float, tint: Color, ink := true) -> void:
	if _rim_too:
		# The rim: one shape for the whole stem (its outline's, else its plain layer's).
		if not art[ART_SHAPED]:
			_shape_art(art)
		var shape: Texture2D = art[ART_INK_SHAPE] if ink and art[ART_HAS_INK] else art[ART_PLAIN_SHAPE]
		if shape:
			canvas.draw_set_transform_matrix(_rim_ko * xf)
			canvas.draw_texture(shape, Vector2(-shape.get_width() / 2.0,
				0.0 if drop < 0.0 else drop / rig.art_scale - shape.get_height()), rig.rim_color)
	if _glow_pass:
		return
	var m := _ko_xf * xf
	for layer: Array in art[ART_LAYERS]:
		var kind: String = layer[1]
		var color := tint
		if kind == LAYER_INK:
			if not ink:
				continue
		elif kind != LAYER_PLAIN:
			color = tint * _tints.get(kind, Color.WHITE)
		var tex: Texture2D = layer[2] if _level <= 0 else _gear_texture(layer[0], _level)
		if tex == null:
			continue
		# Where the layer sits on its canvas, kept for the drop it is drawn at.
		if layer[3] != drop:
			layer[3] = drop
			layer[4] = Vector2(-tex.get_width() / 2.0, 0.0 if drop < 0.0 else drop / rig.art_scale - tex.get_height())
		if _defer:
			_ops.append(OP_XTEX)
			_ops.append(m)
			_ops.append(tex)
			_ops.append(layer[4])
			_ops.append(color)
		else:
			canvas.draw_set_transform_matrix(m)
			canvas.draw_texture(tex, layer[4], color)


## What is kept of the art at a stem, looked up once (`_stem_art`): its layers that exist, in the order they are
## drawn, each [path, what tints it (LAYER_INK, a TINT_LAYERS suffix or LAYER_PLAIN), its texture, the drop its
## place was worked out for, its place]; whether it has an outline; its plain layer's texture; once a rim asked for
## them (`_shape_art`), the shapes of its outline and of its plain layer; the stem; and its dye layer once asked
## for. A figure is some fifteen stems with eight possible layers each, most of them absent, and a lookup by path
## costs the path's whole length each time: per frame a stem is one lookup, or none where the caller keeps the
## art by folder and file (`_art_in`) or by look (`_head_parts`).
const ART_LAYERS := 0
const ART_HAS_INK := 1
const ART_PLAIN := 2
const ART_SHAPED := 3
const ART_INK_SHAPE := 4
const ART_PLAIN_SHAPE := 5
const ART_STEM := 6
const ART_DYE := 7
const NO_DICT := {}
const NO_ART := []
var _stem_art := {}
## Art by folder then file, the folder of a piece of gear by the piece, a held weapon's art by weapon then facing,
## and the head's parts (`_head_parts`): what `_draw_figure` built a path for on every frame.
var _art_by := {}
var _gear_dirs := {}
var _facing_arts := {}
var _heads := {}


func _art(stem: String) -> Array:
	var kept: Variant = _stem_art.get(stem)
	if kept != null:
		return kept
	var layers := []
	var ink_tex := _texture(stem + "_ink.png")
	if ink_tex:
		layers.append([stem + "_ink.png", LAYER_INK, ink_tex, NAN, Vector2.ZERO])
	for layer in TINT_LAYERS:
		var tex := _texture(stem + layer[0] + ".png")
		if tex:
			layers.append([stem + layer[0] + ".png", layer[0], tex, NAN, Vector2.ZERO])
	var plain := _texture(stem + ".png")
	if plain:
		layers.append([stem + ".png", LAYER_PLAIN, plain, NAN, Vector2.ZERO])
	var art := [layers, ContentPacks.the().exists(stem + "_ink.png"), plain, false, null, null, stem, false]
	_stem_art[stem] = art
	return art


## The art of `file` in `dir` (the stem "<dir>/<file>").
func _art_in(dir: String, file: String) -> Array:
	var files: Dictionary = _art_by.get(dir, NO_DICT)
	if files.is_empty():
		files = {file: _art("%s/%s" % [dir, file])}
		_art_by[dir] = files
	var kept: Variant = files.get(file)
	if kept == null:
		kept = _art("%s/%s" % [dir, file])
		files[file] = kept
	return kept


## The folder a piece of armor's or a weapon's layered art is in.
func _gear_dir(piece: Resource) -> String:
	var kept: Variant = _gear_dirs.get(piece)
	if kept == null:
		kept = "%s/%s" % [rig.armor_folder, (piece as ArmorData).art_folder()] if piece is ArmorData \
			else "%s/%s" % [rig.weapon_folder, (piece as WeaponData).id]
		_gear_dirs[piece] = kept
	return kept


## The files of the art at `stem` that exist, in the order they are drawn: [path, what tints it, its texture, ...].
func _layers_at(stem: String) -> Array:
	return _art(stem)[ART_LAYERS]


## The rim's shapes of a stem, made the first time a rim needs them.
func _shape_art(art: Array) -> void:
	var stem: String = art[ART_STEM]
	art[ART_SHAPED] = true
	art[ART_INK_SHAPE] = _silhouette(stem + "_ink.png", 0) if _texture(stem + "_ink.png") else null
	art[ART_PLAIN_SHAPE] = _silhouette(stem + ".png", 0) if art[ART_PLAIN] else null


## A stem's outline alone (the head's parts draw theirs under all of them): its rim shape, then the outline.
func _draw_ink_art(canvas: CanvasItem, art: Array, xf: Transform2D, drop: float, tint: Color) -> void:
	if _glow_pass:
		return
	if _rim_too:
		if not art[ART_SHAPED]:
			_shape_art(art)
		var shape: Texture2D = art[ART_INK_SHAPE]
		if shape:
			canvas.draw_set_transform_matrix(_rim_ko * xf)
			canvas.draw_texture(shape, Vector2(-shape.get_width() / 2.0,
				0.0 if drop < 0.0 else drop / rig.art_scale - shape.get_height()), rig.rim_color)
	var layers: Array = art[ART_LAYERS]
	if not layers.is_empty() and layers[0][1] == LAYER_INK:
		var tex: Texture2D = layers[0][2] if _level <= 0 else _gear_texture(layers[0][0], _level)
		if tex:
			_put_tex(canvas, tex, xf, drop, tint)


## An armor piece's dyeable colors (<stem>_dye), over it, in the fighter's
## armor dye (none for the armor's own colors).
func _draw_dye(canvas: CanvasItem, art: Array, xf: Transform2D, drop: float, tint: Color) -> void:
	if _dye.a <= 0.0 or _glow_pass:
		return
	if art[ART_DYE] is bool:
		art[ART_DYE] = _texture(art[ART_STEM] + "_dye.png")
	var tex: Texture2D = art[ART_DYE] if _level <= 0 else _gear_texture(art[ART_STEM] + "_dye.png", _level)
	if tex:
		_put_tex(canvas, tex, xf, drop, tint * _dye)


## The rim's draw (at once, under the rim's offset): the shape of the art at `path` in the rim's color.
func _draw_rim(canvas: CanvasItem, path: String, xf: Transform2D, drop: float) -> void:
	if _texture(path) == null:
		return
	var shape := _silhouette(path, 0)
	if shape == null:
		return
	canvas.draw_set_transform_matrix(_rim_ko * xf)
	var y := 0.0 if drop < 0.0 else drop / rig.art_scale - shape.get_height()
	canvas.draw_texture(shape, Vector2(-shape.get_width() / 2.0, y), rig.rim_color)


## One file of art on its own: its rim shape (on the walk that draws the rim), then the art.
func _draw_file(canvas: CanvasItem, path: String, xf: Transform2D, drop: float, tint: Color) -> void:
	if _glow_pass:
		return
	if _rim_too:
		_draw_rim(canvas, path, xf, drop)
	_put_file(canvas, path, xf, drop, tint)


## The art at `path` itself (never a rim: `_draw_layers` gives a stem one rim shape for all its layers).
func _put_file(canvas: CanvasItem, path: String, xf: Transform2D, drop: float, tint: Color) -> void:
	if _glow_pass:
		return
	var tex := _gear_texture(path, _level)
	if tex:
		_put_tex(canvas, tex, xf, drop, tint)


func _put_tex(canvas: CanvasItem, tex: Texture2D, xf: Transform2D, drop: float, tint: Color) -> void:
	var y := 0.0 if drop < 0.0 else drop / rig.art_scale - tex.get_height()
	if _defer:
		_ops.append(OP_XTEX)
		_ops.append(_ko_xf * xf)
		_ops.append(tex)
		_ops.append(Vector2(-tex.get_width() / 2.0, y))
		_ops.append(tint)
		return
	canvas.draw_set_transform_matrix(_ko_xf * xf)
	canvas.draw_texture(tex, Vector2(-tex.get_width() / 2.0, y), tint)


## A piece of gear drawn as layers at `stem` (armor, gloves, wraps), at gear
## `level` (docs/design/equipment-and-loot.md, Gear tiers, rarity and gear
## level): its layers and dye in more intense colors and its shine over them;
## its glow on the glow pass.
func _draw_piece(canvas: CanvasItem, stem: String, xf: Transform2D, drop: float, tint: Color, level: int,
		dye := true) -> void:
	_draw_piece_art(canvas, _art(stem), xf, drop, tint, level, dye)


## `_draw_piece` for art already looked up.
func _draw_piece_art(canvas: CanvasItem, art: Array, xf: Transform2D, drop: float, tint: Color, level: int,
		dye := true) -> void:
	var tex: Texture2D = art[ART_PLAIN]
	var at := Vector2.ZERO
	if tex and (_glow_pass or level >= LEVELS.shine_from_level):
		at = Vector2(-tex.get_width() / 2.0, 0.0 if drop < 0.0 else drop / rig.art_scale - tex.get_height())
	if _glow_pass:
		if tex:
			_xf(canvas, xf)
			_draw_glow(canvas, art[ART_STEM] + ".png", at, level)
		return
	_level = level
	_draw_art(canvas, art, xf, drop, tint)
	if dye:
		_draw_dye(canvas, art, xf, drop, tint)
	_level = 0
	if tex and level >= LEVELS.shine_from_level:
		_xf(canvas, xf)
		_draw_shine(canvas, art[ART_STEM] + ".png", at, level, tint)


## The art of a held weapon or shield for the fighter's facing
## (weapon_<dir>.png, mirrored like the body), else its single weapon.png.
func _facing_art(weapon: WeaponData) -> String:
	var by_dir: Dictionary = _facing_arts.get(weapon, NO_DICT)
	if by_dir.is_empty():
		by_dir = {}
		_facing_arts[weapon] = by_dir
	var kept: Variant = by_dir.get(_dir)
	if kept == null:
		kept = "%s/%s/weapon_%s.png" % [rig.weapon_folder, weapon.id, _dir]
		if not ContentPacks.the().exists(kept):
			kept = "%s/%s/weapon.png" % [rig.weapon_folder, weapon.id]
		by_dir[_dir] = kept
	return kept


## -1 when `path` is facing art on a mirrored (west) facing, else 1.
func _facing_flip(path: String) -> float:
	return _mirror if path.get_file().begins_with("weapon_") else 1.0


## A held piece of gear's art at `path` (weapons, shields, books), drawn at
## `at` in the canvas's current transform, at gear `level` (see _draw_piece).
func _draw_gear(canvas: CanvasItem, path: String, at: Vector2, level: int, tint: Color) -> void:
	if _glow_pass:
		_draw_glow(canvas, path, at, level)
		return
	if _rim_too:
		# The canvas is under the rim's transform on this walk (`_xf`).
		var shape := _silhouette(path, 0)
		if shape:
			canvas.draw_texture(shape, at, rig.rim_color)
	_tex(canvas, _gear_texture(path, level), at, tint)
	_draw_shine(canvas, path, at, level, tint)


## The art at `path` with its colors grown more intense for gear `level`
## (up to the jewel table's intensity level); the art itself at +0.
func _gear_texture(path: String, level: int) -> Texture2D:
	var steps := mini(level, LEVELS.intensity_until_level)
	if steps <= 0:
		return _texture(path)
	var key := "%s@%d" % [path, steps]
	if not _leveled.has(key):
		var img := _image_of(path)
		if img == null:
			_leveled[key] = _texture(path)
		else:
			img.adjust_bcs(1.0 + rig.level_brightness * steps, 1.0 + rig.level_contrast * steps,
				1.0 + rig.level_saturation * steps)
			_leveled[key] = ImageTexture.create_from_image(img)
	return _leveled[key]


## A glint sweeping across the piece from the shine level, brighter each
## level after; then a rest until the next.
func _draw_shine(canvas: CanvasItem, path: String, at: Vector2, level: int, tint: Color) -> void:
	if level < LEVELS.shine_from_level:
		return
	var silhouette := _silhouette(path, 0)
	if silhouette == null:
		return
	var used: Rect2i = _used_rects[path]
	var span := maxi(LEVELS.glow_from_level - LEVELS.shine_from_level, 1)
	var strength := minf(float(level - LEVELS.shine_from_level + 1) / span, 1.0)
	var sweep := float(_tick % rig.shine_period_ticks) / (rig.shine_period_ticks * rig.shine_sweep_part)
	if sweep > 1.0 or used.size.x <= 0:
		return
	# Three slanted strips, the middle one brightest, crossing the piece left
	# to right: the piece's silhouette drawn through each one.
	var size := Vector2(silhouette.get_size())
	var strip := maxf(used.size.x * rig.shine_width / 3.0, 1.0)
	var slant := used.size.y * rig.shine_slant
	var left := used.position.x - strip * 3.0 - slant + sweep * (used.size.x + strip * 3.0 + slant)
	for k in 3:
		var x0 := left + strip * k
		var corners := [Vector2(x0 + slant, used.position.y), Vector2(x0 + strip + slant, used.position.y),
			Vector2(x0 + strip, used.end.y), Vector2(x0, used.end.y)]
		var points := PackedVector2Array()
		var uvs := PackedVector2Array()
		for c in corners:
			var p := Vector2(clampf(c.x, 0.0, size.x), c.y)
			points.append(at + p)
			uvs.append(p / size)
		var a := rig.shine_alpha * strength * (1.0 if k == 1 else 0.5) * tint.a
		_poly(canvas, points, Color(rig.shine_color, a), uvs, silhouette)


## A ring of light round the piece from the glow level, in its level's color
## (on the glow pass, behind the figure): its shape grown wider and fainter,
## breathing.
func _draw_glow(canvas: CanvasItem, path: String, at: Vector2, level: int) -> void:
	if level < mini(LEVELS.glow_from_level, rig.preglow_level) or rig.glow_colors.is_empty():
		return
	var early := level < LEVELS.glow_from_level
	var color := rig.preglow_color if early else rig.glow_colors[mini(level - LEVELS.glow_from_level, rig.glow_colors.size() - 1)]
	var breath := 0.5 + 0.5 * sin(float(_tick) * TAU / rig.glow_period_ticks)
	var alpha := lerpf(rig.glow_alpha_min, rig.glow_alpha_max, breath) * _glow_alpha
	if early:
		# Fainter the further the piece is from its glow level.
		alpha *= rig.preglow_alpha * float(level - rig.preglow_level + 1) / float(maxi(LEVELS.glow_from_level - rig.preglow_level, 1))
	for k in rig.glow_rings.size():
		var ring := _silhouette(path, rig.glow_rings[k])
		if ring:
			canvas.draw_texture(ring, at, Color(color, alpha * rig.glow_ring_alpha[mini(k, rig.glow_ring_alpha.size() - 1)]))


## The shape of the art at `path` in white, grown by `grow` art px all round.
func _silhouette(path: String, grow: int) -> Texture2D:
	# The shape itself (no growth) is asked for by every part on every rim pass.
	if grow == 0 and _shapes.has(path):
		return _shapes[path]
	var key := "%s#%d" % [path, grow]
	if not _silhouettes.has(key):
		_silhouettes[key] = null
		var img := _image_of(path)
		if img:
			var size := img.get_size()
			var white := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
			white.fill(Color.WHITE)
			var out := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
			var offsets: Array[Vector2i] = [Vector2i.ZERO]
			for ring in [grow, grow / 2]:
				if ring > 0:
					for k in 12:
						offsets.append(Vector2i(Vector2.from_angle(k * TAU / 12) * ring))
			for o in offsets:
				out.blit_rect_mask(white, img, Rect2i(Vector2i.ZERO, size), o)
			_silhouettes[key] = ImageTexture.create_from_image(out)
			_used_rects[path] = img.get_used_rect()
	if grow == 0:
		_shapes[path] = _silhouettes[key]
	return _silhouettes[key]


## An RGBA copy of the art at `path`, or null.
func _image_of(path: String) -> Image:
	var tex := _texture(path)
	var img := tex.get_image() if tex else null
	if img == null or img.is_empty():
		return null
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img


## Sets `_tints` and `_dye` for a figure, from what was worked out the last time for the same look (`_look_tints`:
## a look's colors can change under the painter, in the character editor, so its colors are compared first) or for
## the same race and Race Fighter (`_race_tints_kept`: their colors never change).
var _look_tints := {}
var _race_tints_kept := {}


func _keep_tints(look: Appearance, race_look: RaceLook, fighter: RaceFighterData) -> void:
	if race_look:
		var by_fighter: Dictionary = _race_tints_kept.get(race_look, NO_DICT)
		if by_fighter.is_empty():
			by_fighter = {}
			_race_tints_kept[race_look] = by_fighter
		var kept: Array = by_fighter.get(fighter, NO_ART)
		if kept.is_empty():
			_tints = look_tints(look)
			_race_tints(race_look, fighter)
			kept = [_tints, dye_tint(look)]
			by_fighter[fighter] = kept
		_tints = kept[0]
		_dye = kept[1]
		return
	var colors := ((((((look.skin * 64 + look.clothes_color) * 64 + look.hair_color) * 64 + look.eye_color) * 64
		+ look.marking_color) * 64 + look.jewelry_color) * 64 + look.armor_dye)
	var custom := 0 if look.custom.is_empty() else look.custom.hash()
	var mine: Array = _look_tints.get(look, NO_ART)
	if mine.is_empty() or mine[0] != colors or mine[1] != custom:
		mine = [colors, custom, look_tints(look), dye_tint(look)]
		_look_tints[look] = mine
	_tints = mine[2]
	_dye = mine[3]


## The colors a look's tinted layers are multiplied by, by layer suffix:
## each tone over the grey the layer is drawn in (`skin_key`).
func look_tints(look: Appearance) -> Dictionary:
	var out := {}
	for layer in TINT_LAYERS:
		var tones: PackedColorArray = rig.get(layer[1])
		var tone: Color = tones[clampi(int(look.get(layer[2])), 0, tones.size() - 1)]
		if look.is_custom(layer[2], rig.skin_tones.size()):
			tone = look.custom_color(layer[2])
		out[layer[0]] = Color(tone.r / rig.skin_key, tone.g / rig.skin_key, tone.b / rig.skin_key, 1.0)
	return out


## The builds of the bosses (data/boss_builds.json), by unit id: width, height, hunch.
const BOSS_BUILDS_PATH := "res://data/boss_builds.json"
## The fighter being drawn threw its weapon to come back and it has not yet (a ProjectileData.returns in the air):
## the view sets it before each fighter, the hand is drawn empty.
static var weapon_away := false
## A rush Skill's afterimages for the fighter being drawn ({} for none): {color, every, most, life}.
## Set by the view around each draw, like weapon_away (SkillStaging.rush_ghost).
static var rush_ghost := {}
static var _boss_builds := {}
static var _boss_stances := {}
static var _boss_builds_read := false
static var _fighter_builds := {}
static var _mini_boss_build := {}


static func boss_build(unit: UnitData) -> Dictionary:
	if unit == null:
		return {}
	if not _boss_builds_read:
		_boss_builds_read = true
		var text := FileAccess.get_file_as_string(BOSS_BUILDS_PATH)
		var parsed = JSON.parse_string(text) if text != "" else null
		if parsed is Dictionary:
			_boss_builds = parsed.get("builds", {})
			_boss_stances = parsed.get("stances", {})
			_fighter_builds = parsed.get("fighters", {})
			_mini_boss_build = parsed.get("mini_boss", {})
	return _boss_builds.get(String(unit.id), {})


## Whether these are the stats of a dungeon's mini-boss: a soldier that carries a side room's gold.
static func is_mini_boss(stats: FighterStats) -> bool:
	return (stats.unit != null and stats.unit.category == UnitData.Category.SOLDIER and stats.drop_coins > 0
		and stats.race_fighter == &"")


## The gods' echoes beyond the soldiers (specs/god-echoes.md step 2): a Race Fighter wears player gear, so it carries
## a small charm of its race's god at the belt, drawn over its chest piece (art/armor/<folder>/body_<dir>,
## tools/lowpoly/god_tokens.py). View only: read from the stats, never stored.
const ECHO_CHARMS := {&"goblin": "echo_goblin_charm", &"skeleton": "echo_skeleton_charm", &"orc": "echo_orc_charm",
	&"troll": "echo_troll_charm", &"demon": "echo_demon_charm", &"dragonkin": "echo_dragonkin_charm"}
## A token every figure this painter draws wears (a camp civilian's daub: NpcFigures), or empty.
var echo := ""


## The token folder drawn over `stats`' chest: the painter's own, a Race Fighter's charm, or none.
func _echo_of(stats: FighterStats) -> String:
	if echo != "":
		return echo
	if stats.race_fighter != &"" and stats.race != null:
		return ECHO_CHARMS.get(stats.race.id, "")
	return ""


## The build of a fighter that is no boss but not one of the crowd either: a Race Fighter's own frame (by its id) or
## a mini-boss's. Empty for everyone else.
static func side_build(stats: FighterStats) -> Dictionary:
	boss_build(stats.unit)
	if stats.race_fighter != &"":
		return _fighter_builds.get(String(stats.race_fighter), {})
	if is_mini_boss(stats):
		return _mini_boss_build
	return {}


## How a boss stands while it waits: its build's stance (arm offsets, breath and sway multipliers).
static func boss_stance(unit: UnitData) -> Dictionary:
	var named := String(boss_build(unit).get("stance", ""))
	return _boss_stances.get(named, {}) if named != "" else {}


static func _vec3(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2]) if a.size() == 3 else Vector3.ZERO


## A unit with a body of its own (a boss: art/human/<unit id>/, tools/lowpoly/troll_boss_bodies.py) draws that
## folder in place of its race's. Missing folders are remembered.
static var _unit_bodies := {}


func _unit_body_folder(f: FighterState, race_folder: String) -> String:
	if race_folder == "" or f.stats.unit == null:
		return race_folder
	var id := String(f.stats.unit.id)
	if not _unit_bodies.has(id):
		_unit_bodies[id] = ContentPacks.the().exists("res://art/human/%s/arm.png" % id) \
			or ContentPacks.the().exists("res://art/human/%s/arm_skin.png" % id)
	return "res://art/human/%s" % id if _unit_bodies[id] else race_folder


## The folder of the bare body's arms and legs: the race's own, else the humans'.
func _base_folder() -> String:
	return _body_folder if _body_folder != "" else rig.base_folder


## Puts a race's colors over the tints of the look being drawn.
func _race_tints(race_look: RaceLook, fighter: RaceFighterData = null) -> void:
	var pairs := [["_skin", race_look.skin_color], ["_eyes", race_look.eye_color], ["_hair", race_look.hair_color],
			["_cloth", race_look.clothes_color]]
	if fighter:
		pairs += [["_skin", fighter.skin_color], ["_eyes", fighter.eye_color], ["_hair", fighter.hair_color],
				["_cloth", fighter.clothes_color], ["_mark", fighter.mark_color]]
	for pair in pairs:
		var c: Color = pair[1]
		if c.a > 0.0:
			_tints[pair[0]] = Color(c.r / rig.skin_key, c.g / rig.skin_key, c.b / rig.skin_key, 1.0)


## The helm a fighter is drawn with: in a transformation (BuffData.form_moves) the form's own crown
## (data/form_gear/<form>_crown.tres, tools/lowpoly/form_armor.py, 2026-11-12), else what it wears. View only.
const FORM_CROWNS := "res://data/form_gear/%s_crown.tres"
static var _form_crowns := {}


static func form_crown(buff: BuffData) -> ArmorData:
	if buff == null or not buff.is_form():
		return null
	if not _form_crowns.has(buff.id):
		var path := FORM_CROWNS % buff.id
		_form_crowns[buff.id] = load(path) if ResourceLoader.exists(path) else null
	return _form_crowns[buff.id]


func helm_of(f: FighterState) -> ArmorData:
	if f.buff and f.status != FighterState.Status.KO:
		var crown := form_crown(f.buff)
		if crown:
			return crown
	return f.stats.helm


## The look a named race Fighter is drawn with: its race's head and hair
## pieces (RaceFighterData.face / hair) and its armor dye.
func _fighter_look(fighter: RaceFighterData) -> Appearance:
	if not _fighter_looks.has(fighter.id):
		var a := Appearance.new()
		a.face = fighter.face
		a.hair = fighter.hair
		a.armor_dye = fighter.armor_dye
		if fighter.armor_dye_color.a > 0.0:
			a.set_custom("armor_dye", fighter.armor_dye_color, rig.skin_tones.size())
		_fighter_looks[fighter.id] = a
	return _fighter_looks[fighter.id]


## The color a look's armor dye layers are multiplied by (the dye over the
## grey they're drawn in), or a clear color for the armor's own colors.
func dye_tint(look: Appearance) -> Color:
	var custom := look.is_custom("armor_dye", rig.skin_tones.size())
	if look.armor_dye <= 0 or (look.armor_dye > rig.dye_tones.size() and not custom):
		return Color(0, 0, 0, 0)
	var tone: Color = look.custom_color("armor_dye") if custom else rig.dye_tones[look.armor_dye - 1]
	return Color(tone.r / rig.dye_key, tone.g / rig.dye_key, tone.b / rig.dye_key, 1.0)


# --- Arms ---

func _arm_geometry(facing_index: int, side: int, pose: Vector3, feet: Vector2, squash: Vector2,
		y_scale: float, wrist := 1.0, rest_aim := Vector3.ZERO, rest_w := 0.0, sway := 0.0,
		twist := 0.0) -> Dictionary:
	var facing := Vector2(Facing.VECTORS[facing_index]) / Facing.SCALE
	var up := Vector3(0, 0, 1)
	# The shoulders turn with the torso's twist, the reach a part of it (the arm
	# pays out the rest), so the weapon still lands on the facing at the hit.
	var turned := facing.rotated(twist)
	var right_sh := Vector3(-turned.y, turned.x, 0.0)
	facing = facing.rotated(twist * rig.twist_arm_follow)
	var forward := Vector3(facing.x, facing.y, 0.0)
	# The fighter's right, on the ground plane (y points toward the camera).
	var right := Vector3(-facing.y, facing.x, 0.0)

	var reach := (forward * pose.x + right * side * pose.y + up * pose.z).normalized() * rig.arm_length
	var shoulder := right_sh * side * rig.shoulder_half_width * squash.x + up * rig.shoulder_height * squash.y
	# The wrist turns the weapon forward and up from the arm, so a weapon in
	# a lowered arm is held out in front, not dragged along the ground.
	var dir := reach.normalized()
	# An arm pulled back still points its weapon ahead (a cocked thrust).
	# `wrist` scales that turn: a swing that lets the weapon follow the arm
	# (an overhead smash) points it up in the wind-up and down at impact.
	var ahead := (rig.weapon_forward + maxf(0.0, -dir.dot(forward))) * wrist
	var weapon := (dir + forward * ahead + up * maxf(0.0, -dir.z) * rig.weapon_lift * wrist).normalized()
	# A rest hold turns the weapon to its carried direction (eased in and out
	# by rest_w, so a move starts from it without a pop).
	if rest_w > 0.0 and not rest_aim.is_zero_approx():
		var carried := (forward * (rest_aim.x + sway) + right * side * rest_aim.y + up * rest_aim.z).normalized()
		weapon = weapon.lerp(carried, rest_w).normalized()
	return {
		"side": side,
		"shoulder": feet + _project(shoulder, y_scale),
		"reach": _project(reach, y_scale),
		"weapon": _project(weapon * rig.arm_length, y_scale),
		# How close to the camera the arm is, compared with the body's center.
		"depth": shoulder.y + reach.y * 0.5,
		# The same in 3D (from the feet), for the two-handed grip.
		"shoulder_3d": shoulder,
		"reach_3d": reach,
		"weapon_3d": weapon,
		"forward_3d": forward,
		"feet": feet,
		"rest_w": rest_w,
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

	# A held weapon goes under the arm, so the mitten hand closes over its grip.
	if weapon and rig.books.has(weapon.family_id()):
		# A book: upright, held in the hand like a book, not swung.
		_draw_book(canvas, weapon, origin + reach, tint)
	elif weapon and not weapon.is_shield_prop() and not weapon.family_id() in rig.off_hand_held and not arm.get("released", false):
		var path := _facing_art(weapon)
		var tex := _texture(path)
		if tex:
			var aim: Vector2 = arm.weapon
			var aim_scale := Vector2(rig.art_scale * _facing_flip(path), rig.art_scale * clampf(aim.length() / rig.arm_length, rig.weapon_min_scale, 1.0))
			_xf_at(canvas, origin + reach * 0.85, aim.angle() - PI / 2.0, aim_scale)
			# The hand holds the weapon part-way along it (a staff, a spear):
			# the butt lies behind the hand.
			var behind := float(rig.grip_behind.get(weapon.family_id(), 0.0))
			_draw_gear(canvas, path, Vector2(-tex.get_width() / 2.0, -tex.get_height() * behind), weapon.gear_level, tint)
		if arm.has("chain"):
			_draw_chain(canvas, arm, weapon, tint)

	var arm_xf := Transform2D(angle, scale, 0.0, origin)
	_draw_art(canvas, _art_in(_base_folder(), "arm"), arm_xf, -1.0, tint)
	if s.gloves:
		_draw_piece_art(canvas, _art_in(_gear_dir(s.gloves), "arm"), arm_xf, -1.0, tint, s.gloves.gear_level)
	# Wraps and other weapons worn like gloves are drawn over the hand (their
	# arm.png), not held.
	if weapon and not weapon.is_shield_prop():
		_draw_piece_art(canvas, _art_in(_gear_dir(weapon), "arm"), arm_xf, -1.0, tint, weapon.gear_level, false)

	if weapon and weapon.family_id() in rig.off_hand_held:
		# A bow: centered on the hand, its stave across the aim, belly forward.
		var path := "%s/%s/weapon.png" % [rig.weapon_folder, weapon.id]
		var tex := _texture(path)
		if tex:
			# At rest the bow hangs upright in its hand, not across the body.
			# The stave stays near upright: aimed at or away from the camera it must not lie across the body.
			var side := -1.0 if reach.x < 0.0 else 1.0
			var bow_angle := atan2(reach.y * BOW_TILT, side * maxf(absf(reach.x), absf(reach.y) * BOW_FLATTEN))
			if arm.rest_w > 0.0:
				bow_angle = lerp_angle(bow_angle, 0.0 if reach.x >= 0.0 else PI, arm.rest_w)
			_xf_at(canvas, origin + reach, bow_angle, Vector2(rig.art_scale, rig.art_scale))
			_draw_gear(canvas, path, -tex.get_size() / 2.0, weapon.gear_level, tint)
			_draw_bow_string(canvas, weapon, path, Transform2D(bow_angle, Vector2(rig.art_scale, rig.art_scale), 0.0,
				origin + reach), arm, tint)
	elif weapon and weapon.is_shield_prop():
		# A shield is strapped to the forearm: drawn upright, centered on the hand.
		var path := _facing_art(weapon)
		var tex := _texture(path)
		if tex:
			_xf_at(canvas, origin + reach * 0.8, 0.0, Vector2(rig.art_scale * _facing_flip(path), rig.art_scale))
			_draw_gear(canvas, path, -tex.get_size() / 2.0, weapon.gear_level, tint)


## A dangling weapon's chain or lash, and its head (head.png, centered on
## the last link) or tip: faceted in two tones, with a dark rim.
func _draw_chain(canvas: CanvasItem, arm: Dictionary, weapon: WeaponData, tint: Color) -> void:
	var points: PackedVector2Array = arm.chain
	var spec: Dictionary = arm.chain_spec
	var light: Color = spec.get("color", Color.GRAY) * tint
	var dark: Color = spec.get("color_dark", Color.DIM_GRAY) * tint
	var width: float = spec.get("width", 2.0)
	var tip_width: float = spec.get("tip_width", width)
	var n := points.size() - 1
	_xf(canvas, Transform2D.IDENTITY)
	if spec.get("whip", false):
		# A braided lash, tapering: one quad per link, lit and shaded by turns.
		for k in n:
			var w := lerpf(width, tip_width, float(k) / n)
			_line(canvas, points[k], points[k + 1], rig.kick_outline, w + 1.6)
		for k in n:
			var a := points[k]
			var b := points[k + 1]
			if a.distance_squared_to(b) < 0.01:
				continue
			var side := (b - a).orthogonal().normalized()
			var wa := lerpf(width, tip_width, float(k) / n) * 0.5
			var wb := lerpf(width, tip_width, float(k + 1) / n) * 0.5
			_draw_quad(canvas, a + side * wa, b + side * wb, b, a, light if k % 2 == 0 else dark)
			_draw_quad(canvas, a, b, b - side * wb, a - side * wa, dark if k % 2 == 0 else light)
	else:
		# Chain links, seen face on and edge on by turns.
		for k in n:
			_line(canvas, points[k], points[k + 1], rig.kick_outline, width + 1.4)
		for k in n:
			var a := points[k]
			var b := points[k + 1]
			var along := b - a
			if along.length_squared() < 0.01:
				continue
			var mid := a + along * 0.5
			var side := along.orthogonal().normalized() * (width * (0.5 if k % 2 == 0 else 0.25))
			_draw_quad(canvas, a, mid + side, b, mid - side, light if k % 2 == 0 else dark)
	var last := points[n]
	var angle := (points[n] - points[n - 1]).angle() - PI / 2.0
	var head := _texture("%s/%s/head.png" % [rig.weapon_folder, weapon.id])
	if head:
		_xf_at(canvas, last, angle * float(spec.get("head_turn", 1.0)),
			Vector2(rig.art_scale, rig.art_scale))
		_tex(canvas, head, -head.get_size() / 2.0, tint)
	elif spec.has("tip_color"):
		var dir := (points[n] - points[n - 1]).normalized()
		var side := dir.orthogonal() * 2.0
		var c := (spec.tip_color as Color) * tint
		_prim(canvas, PackedVector2Array([last + side, last + dir * 5.0, last - side]), PackedColorArray([c, c, c]))
	_xf(canvas, Transform2D.IDENTITY)


## One flat quad as two triangles: never fails to triangulate, even when thin.
func _draw_quad(canvas: CanvasItem, a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color) -> void:
	var colors := PackedColorArray([color, color, color])
	_prim(canvas, PackedVector2Array([a, b, c]), colors)
	_prim(canvas, PackedVector2Array([a, c, d]), colors)


## The facing the sprite is drawn with: the fighter's, except in a spinning
## move's AF, where it turns a step every few ticks.
func _draw_facing(f: FighterState) -> int:
	var motion := _motion_of(f)
	if motion.get("spin", false) and f.phase() == FighterState.Phase.ACTIVE:
		var turned := (f.action_tick - f.action.startup) / maxi(1, rig.spin_ticks_per_step)
		return (f.facing + turned) % Facing.COUNT
	return f.facing


## True while the fighter's weapon is carried, not used: free (idle and
## walking), down, dodging or swapping weapons.
func _carrying(f: FighterState) -> bool:
	match f.status:
		FighterState.Status.FREE, FighterState.Status.KO, FighterState.Status.HITSTUN:
			return true
		FighterState.Status.ACTION:
			return f.action.kind in [ActionData.Kind.DODGE]
	return false


## The hold the main weapon is in now: lowered through a body move (a knee, a
## kick) and while down, its rest hold while carried, else {}.
func _hold_for(f: FighterState) -> Dictionary:
	var weapon := f.main_hand()
	if weapon == null or not _holdable(weapon):
		return {}
	if f.status == FighterState.Status.KO or _motion_of(f).get("unarmed", false):
		return rig.rest_holds.get(&"lowered", {})
	if _guarding(f):
		return _guard_hold(weapon)
	if not _carrying(f):
		return {}
	# A boss carries its weapon its own way while it waits (its stance's hold, data/boss_builds.json).
	var own := _boss_hold(f.stats.unit)
	return own if not own.is_empty() and f.status == FighterState.Status.FREE else _rest_hold(weapon)


## A boss's own rest hold from its stance, in the shape of a `SpriteRig.rest_holds` entry; {} without one.
static var _boss_holds := {}
static func _boss_hold(unit: UnitData) -> Dictionary:
	var named := String(boss_build(unit).get("stance", ""))
	if named == "":
		return {}
	if not _boss_holds.has(named):
		var raw: Dictionary = boss_stance(unit).get("hold", {})
		var hold := {}
		for key in raw:
			hold[key] = _vec3(raw[key]) if raw[key] is Array else raw[key]
		_boss_holds[named] = hold
	return _boss_holds[named]


## True when the weapon is carried as a plain shaft (not a shield, a book, a
## chain).
func _holdable(weapon: WeaponData) -> bool:
	return not (weapon.is_shield_prop() or rig.books.has(weapon.family_id()) or rig.dangling.has(weapon.family_id()))


## True while the main weapon has left the hand: thrown by the move playing,
## from AF to its end, when the weapon's own attack is the throw.
func _thrown(f: FighterState) -> bool:
	if weapon_away:
		return true
	var main := f.main_hand()
	return main != null and _motion_of(f).get("releases", false) and f.phase() != FighterState.Phase.STARTUP \
		and main.has_move(f.action)


## The rest hold (SpriteRig.rest_holds) of a weapon: its family's, else the
## default for one or two hands; {} for a weapon with a hold of its own (a
## book, a bow, a shield, a chain) or none.
func _rest_hold(weapon: WeaponData) -> Dictionary:
	if weapon == null or not _holdable(weapon):
		return {}
	var fam := weapon.family_id()
	var name: StringName
	if fam in rig.off_hand_held:
		name = &"bow"
	elif rig.rest_hold_of.has(fam):
		name = rig.rest_hold_of[fam]
	else:
		name = rig.rest_default_two if weapon.two_handed else rig.rest_default_one
	return rig.rest_holds.get(name, {})


## The guard hold (SpriteRig.guard_holds) of a weapon: its family's, else the
## default for one or two hands; {} for a weapon with a hold of its own.
func _guard_hold(weapon: WeaponData) -> Dictionary:
	if weapon == null or not _holdable(weapon):
		return {}
	var fam := weapon.family_id()
	var name: StringName
	if fam in rig.off_hand_held:
		name = &"bow"
	elif rig.guard_hold_of.has(fam):
		name = rig.guard_hold_of[fam]
	else:
		name = rig.guard_default_two if weapon.two_handed else rig.guard_default_one
	return rig.guard_holds.get(name, {})


## True while the fighter holds up a guard with the weapon: a parry or block
## (not one a shield makes alone) and blockstun.
func _guarding(f: FighterState) -> bool:
	if f.status == FighterState.Status.BLOCKSTUN:
		return true
	return f.status == FighterState.Status.ACTION and f.action.kind in [ActionData.Kind.BLOCK] \
		and _swing_side(f, f.action) != LEFT


## A bow shot's state: {pull, arrow}: how far the string is drawn (0 to 1,
## through SF) and the arrow's flight (-1 not nocked, 0 on the string, up to 1
## away through AF).
func _shot_of(f: FighterState) -> Dictionary:
	var out := {"pull": 0.0, "arrow": -1.0}
	if not _motion_of(f).get("draw", false):
		return out
	var t := _phase_progress(f)
	match f.phase():
		FighterState.Phase.STARTUP:
			out.pull = t * t
			out.arrow = 0.0
		FighterState.Phase.ACTIVE:
			out.arrow = t
	return out


## The two ends of a bow's string in its weapon.png, centered on the art
## (its topmost and lowest stave pixels).
func _tips_of(path: String) -> Array:
	if _bow_tips.has(path):
		return _bow_tips[path]
	var tips := []
	var img := _image_of(path)
	if img:
		var size := Vector2(img.get_size())
		for from_top in [true, false]:
			var rows := range(img.get_height()) if from_top else range(img.get_height() - 1, -1, -1)
			for y in rows:
				var sum := 0.0
				var count := 0
				for x in img.get_width():
					if img.get_pixel(x, y).a > 0.3:
						sum += x
						count += 1
				if count > 0:
					tips.append(Vector2(sum / count + 0.5, y + 0.5) - size / 2.0)
					break
	_bow_tips[path] = tips
	return tips


## A bow's string, straight or pulled to the drawing hand, and the nocked
## arrow, in `xf` (the bow art's transform).
func _draw_bow_string(canvas: CanvasItem, weapon: WeaponData, path: String, xf: Transform2D, arm: Dictionary, tint: Color) -> void:
	var tips := _tips_of(path)
	if tips.size() < 2:
		return
	_xf(canvas, Transform2D.IDENTITY)
	var a: Vector2 = xf * (tips[0] as Vector2)
	var b: Vector2 = xf * (tips[1] as Vector2)
	var mid := (a + b) / 2.0
	var pull: float = arm.get("pull", 0.0)
	var nock := mid.lerp(arm.get("draw_hand", mid), pull)
	var color: Color = rig.bow_string_of.get(weapon.family_id(), rig.bow_string_of.get(weapon.id, rig.bow_string))
	color *= tint
	_polyline(canvas, PackedVector2Array([a, nock, b]), color, rig.bow_string_width)
	var flight: float = arm.get("arrow", -1.0)
	if flight >= 0.0:
		var aim: Vector2 = xf.origin - nock
		if aim.length() < 1.0:
			return
		aim = aim.normalized()
		var tail := nock + aim * rig.bow_arrow_fly * flight
		var head := tail + aim * rig.bow_arrow_length
		var shaft_color := rig.bow_arrow_color
		shaft_color *= tint
		_line(canvas, tail, head, shaft_color, 1.4)
		var side := Vector2(-aim.y, aim.x) * 1.8
		var head_color := rig.bow_arrow_head
		head_color *= tint
		_poly(canvas, PackedVector2Array([head + aim * 3.5, head + side, head - side]), head_color)


## The motion the fighter's current attack plays ({} when not attacking).
func _motion_of(f: FighterState) -> Dictionary:
	if f.status != FighterState.Status.ACTION or f.action.kind != ActionData.Kind.ATTACK:
		return {}
	var name: String = rig.attack_motions.get(f.action.id, rig.default_motion)
	return rig.motions.get(name, rig.motions.get(rig.default_motion, {}))


## The pose of an arm holding up a guard: the weapon's own guard hold for the
## arm that holds it, else the plain raised arm.
func _guard_pose(f: FighterState, held: WeaponData) -> Vector3:
	var hold := _guard_hold(held) if held == f.main_hand() else {}
	return hold.get("pose", BLOCK)


## The arm's pose for the fighter's current state, as (forward, outward, up).
func _pose(f: FighterState, side: int) -> Vector3:
	# A hand holding a book keeps it up in front of the chest.
	var held := _held_in(f, side)
	if _two_hand_book(f):
		held = f.main_hand()
	var guard: Vector3 = rig.books[held.family_id()].get("guard", GUARD) if held and rig.books.has(held.family_id()) else GUARD
	match f.status:
		FighterState.Status.HITSTUN:
			return REELING
		FighterState.Status.BLOCKSTUN:
			return _guard_pose(f, held)
		FighterState.Status.KO:
			return REST
		FighterState.Status.FREE:
			# A weapon carried in a rest hold sets its hand's pose.
			var hold := _rest_hold(held)
			return hold.get("pose", guard) if not hold.is_empty() and held == f.main_hand() else guard
	var a := f.action
	var p := f.phase()
	var t := _phase_progress(f)
	# The wind-up gets there fast and holds (anticipation); the return eases.
	var wind := _windup_curve(t) if p == FighterState.Phase.STARTUP else 1.0 - (1.0 - t) * (1.0 - t)
	var back := t * t * (3.0 - 2.0 * t)
	match a.kind:
		ActionData.Kind.DODGE:
			return TUCK
		ActionData.Kind.BLOCK:
			# A shield in the off hand guards alone; the weapon arm stays ready.
			if _swing_side(f, a) == LEFT and side == RIGHT:
				return guard
			var raised := _guard_pose(f, held)
			match p:
				FighterState.Phase.STARTUP:
					return _blend(guard, raised, wind)
				FighterState.Phase.ACTIVE:
					return raised
				_:
					return _blend(raised, guard, back)
	var motion := _motion_of(f)
	# A barrage: the arms take turns punching, a few frames each.
	if motion.get("barrage", false) and p == FighterState.Phase.ACTIVE:
		var turn := ((f.action_tick - a.startup) / 2) % 2
		var punching := RIGHT if turn == 0 else LEFT
		return EXTENDED if side == punching else WIND_BACK
	# The arm that doesn't swing keeps its guard, or takes the motion's
	# off-hand pose (a bow held out) through the move.
	var r := _rung_now(f)
	if not motion.get("both", false) and side != _swing_side(f, a):
		var off: Vector3 = motion.get("off", guard)
		# A big blow throws the free off arm: out toward the target in SF, back for balance as it lands.
		var throw := _by_rung(rig.rung_off_throw, r, 0.0)
		if throw > 0.0 and not motion.has("off") and _off_arm_free(f, side):
			var reach := _blend(guard, rig.off_reach_pose, throw)
			var thrown := _blend(guard, rig.off_throw_pose, throw)
			match p:
				FighterState.Phase.STARTUP:
					return _blend(guard, reach, wind)
				FighterState.Phase.ACTIVE:
					return _blend(reach, thrown, minf(float(f.action_tick - a.startup + 1) / 2.0, 1.0))
				_:
					var home := _return_of(f, r)
					return _blend(thrown, guard, home * home * (3.0 - 2.0 * home))
		match p:
			FighterState.Phase.STARTUP:
				return _blend(guard, off, wind)
			FighterState.Phase.ACTIVE:
				return off
			_:
				return _blend(off, guard, back)
	# The swing: guard to the wind-up in SF, through the strike's poses in
	# AF (the first strike pose on its first frame, so hits read crisp), back in RF.
	var path: Array = [motion.get("windup", WIND_BACK)]
	path.append_array(motion.get("strike", [EXTENDED]))
	match p:
		FighterState.Phase.STARTUP:
			return _blend(guard, path[0], wind)
		FighterState.Phase.ACTIVE:
			# The first active frame is the first strike pose (the weapon is where the hitbox is
			# the moment it can hit); a longer path then sweeps through the rest by the last one.
			var first := 1.0 / (path.size() - 1)
			var swept := float(f.action_tick - a.startup) / maxi(1, a.active - 1)
			return _along(path, first + swept * (1.0 - first))
		_:
			# The follow-through: past the last strike pose along the swing (rig.rung_overshoot), held
			# for the rung's share of RF (rig.rung_hold), then back to guard.
			var last: Vector3 = path[-1]
			var over := last
			var carry := _by_rung(rig.rung_overshoot, r, 0.0)
			if carry > 0.0 and not last.is_zero_approx() and not (path[0] as Vector3).is_zero_approx():
				var pushed := last.normalized() + (last.normalized() - (path[0] as Vector3).normalized()) * carry
				if pushed.length_squared() > 0.01:
					over = pushed.normalized() * last.length()
			var hold := _by_rung(rig.rung_hold, r, 0.0)
			if hold > 0.0 and t < hold:
				var c := t / hold
				return _blend(last, over, 1.0 - (1.0 - c) * (1.0 - c))
			var home := _return_of(f, r)
			return _blend(over, guard, home * home * (3.0 - 2.0 * home))


## Whether `f`'s off arm (`side`) is free to swing for balance: empty or a shield, not on a two-handed
## shaft, a book or a second weapon.
func _off_arm_free(f: FighterState, side: int) -> bool:
	if _grips_with_both_hands(f) or _two_hand_book(f):
		return false
	var held := _held_in(f, side)
	return held == null or held.is_shield_prop()


## A point `u` (0 to 1) of the way along a path of poses.
static func _along(path: Array, u: float) -> Vector3:
	if path.size() == 1:
		return path[0]
	var x := u * (path.size() - 1)
	var k := mini(int(x), path.size() - 2)
	return _blend(path[k], path[k + 1], x - k)


## Turns pose `a` toward pose `b` by `t`, along the arc between their
## directions: a straight blend of two near-opposite poses would pass
## through a near-zero vector and flick the arm in between.
static func _blend(a: Vector3, b: Vector3, t: float) -> Vector3:
	if a.is_zero_approx() or b.is_zero_approx():
		return a.lerp(b, t)
	var from := a.normalized()
	var to := b.normalized()
	# Nearly the same or nearly opposite directions: slerp's rotation axis
	# comes out unnormalized there and the engine prints an error each time.
	if from.cross(to).length_squared() < 0.0001:
		if from.dot(to) > 0.0:
			return from.lerp(to, t).normalized()
		var axis := from.cross(Vector3.UP)
		if axis.is_zero_approx():
			axis = from.cross(Vector3.RIGHT)
		return from.rotated(axis.normalized(), PI * t)
	return from.slerp(to, t)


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


## How far into its wind-up pose a move is, `t` of the way through SF: it peaks
## by rig.windup_peak of SF (eased out) and holds there until AF.
func _windup_curve(t: float) -> float:
	var u := clampf(t / maxf(rig.windup_peak, 0.01), 0.0, 1.0)
	return 1.0 - (1.0 - u) * (1.0 - u)


## World offset (x east, y south, z up) to screen offset.
static func _project(v: Vector3, y_scale: float) -> Vector2:
	return Vector2(v.x, v.y * y_scale - v.z)


func _texture(path: String) -> Texture2D:
	if not _textures.has(path):
		_textures[path] = load(path) if ContentPacks.the().exists(path) else null
	return _textures[path]
