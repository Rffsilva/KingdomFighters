extends Node2D
## Draws the combat sim with placeholder shapes and a debug HUD.
## Read-only: it never changes the sim, so art can be replaced freely.

## Squashes the vertical axis to fake the angled isometric camera.
## Closer to 1.0 = steeper camera.
const Y_SCALE := 0.8
const ARENA_CENTER := Vector2(640, 390)
const GRID_STEP := 80
const POPUP_LIFE := 45
## Frames the combo counter stays on screen after the combo ends.
const COMBO_LINGER := 60
## The palette, damage type colors and title font (see docs/design/art-style.md).
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
## Each effect takes the colors of its damage type. Proposed types from
## docs/design/soft-classes/damage-types.md, until ActionData carries its own.
const ACTION_DAMAGE_TYPES := {
	&"fireball": &"fire", &"super_fireball": &"fire",
	&"thunder_god": &"lightning", &"lightning_dash": &"lightning",
	&"staff_heavy": &"arcane", &"arcane_orb": &"arcane", &"arcane_nova": &"arcane",
	&"holy_pillar": &"holy", &"sacred_mace_heavy": &"holy", &"heal": &"holy",
	&"cyclone_slash": &"slash", &"whirlwind": &"slash",
	&"ground_slam": &"blunt", &"rage_grab": &"blunt",
	&"wand_heavy": &"arcane", &"catalyst_medium": &"arcane", &"catalyst_heavy": &"arcane",
	&"magic_missile": &"arcane", &"blink": &"arcane", &"arcane_rune": &"arcane", &"arcane_barrage": &"arcane",
	&"arcane_barrage_second": &"arcane", &"arcane_barrage_third": &"arcane", &"arcane_storm": &"arcane",
	&"singularity": &"arcane", &"singularity_burst": &"arcane", &"archmage": &"arcane", &"meteor": &"fire",
	&"spear_light": &"pierce", &"spear_medium": &"pierce", &"spear_heavy": &"pierce", &"lunge": &"pierce",
	&"hunting_bow_light": &"pierce", &"hunting_bow_medium": &"pierce", &"hunting_bow_heavy": &"pierce",
	&"retreating_shot": &"pierce", &"pinning_shot": &"pierce", &"wand_medium": &"arcane",
	&"catalyst_light": &"arcane", &"barrage": &"lightning", &"barrage_finisher": &"lightning",
	&"dragon_punch": &"lightning",
	&"stomp": &"blunt", &"boulder_toss": &"blunt", &"leap_slam": &"blunt", &"avalanche": &"blunt",
	&"berserker_rush": &"blunt", &"cataclysm": &"blunt",
	&"spark": &"arcane", &"repulse": &"arcane", &"mana_surge": &"arcane", &"arcane_beam": &"arcane",
	&"arcane_lance": &"arcane", &"prismatic_ray": &"arcane", &"mirror_step": &"arcane", &"time_slip": &"arcane",
	&"starfall": &"arcane",
	&"dawnbreaker_light": &"blunt", &"dawnbreaker_medium": &"blunt", &"dawnbreaker_heavy": &"holy",
	&"burning_charge": &"fire", &"censer_storm": &"fire", &"hallowed_embers": &"fire", &"falling_star": &"holy",
	&"zealots_fury": &"fire", &"zealots_fury_finisher": &"fire", &"aegis_of_flame": &"fire",
	&"cleansing_fire": &"fire", &"divine_verdict": &"holy", &"divine_verdict_burst": &"holy",
	&"crusade": &"fire", &"pyre": &"fire", &"sunfall": &"holy",
	&"bloodsand_axe_light": &"slash", &"bloodsand_axe_medium": &"slash", &"bloodsand_axe_heavy": &"slash",
	&"colosseum_halberd_light": &"pierce", &"colosseum_halberd_medium": &"slash",
	&"colosseum_halberd_heavy": &"pierce", &"hurled_hatchet": &"slash", &"reaping_hook": &"slash",
	&"crimson_gash": &"slash", &"headsmans_cleave": &"slash", &"axe_storm": &"slash",
	&"arena_impaler": &"pierce", &"arena_impaler_lift": &"pierce", &"arena_impaler_hurl": &"pierce",
	&"execution": &"slash", &"execution_blow": &"slash", &"pollice_verso": &"pierce",
	&"dawnfist_wraps_heavy": &"holy", &"windreaper_medium": &"slash", &"windreaper_heavy": &"slash",
	&"ascending_dragon": &"lightning", &"thunderclap_palm": &"lightning", &"reaping_gale": &"slash",
	&"whirling_reap": &"slash", &"hundred_hands": &"lightning", &"hundred_hands_finisher": &"holy",
	&"sunfall_palm": &"holy", &"reapers_tempest": &"slash", &"ninth_heaven_gale": &"slash",
	&"skyward_dragon": &"lightning", &"thunder_mantra": &"lightning", &"eye_of_the_storm": &"slash",
	&"eye_of_the_storm_reap": &"holy", &"nirvana_rush": &"lightning",
	&"silverthorn_rapier_light": &"pierce", &"silverthorn_rapier_medium": &"pierce",
	&"silverthorn_rapier_heavy": &"pierce", &"wasp_crossbow_light": &"pierce",
	&"wasp_crossbow_medium": &"pierce", &"wasp_crossbow_heavy": &"pierce", &"fleche": &"pierce",
	&"riposte": &"pierce", &"passata_sotto": &"pierce", &"snap_shot": &"pierce", &"heartseeker": &"pierce",
	&"arrow_rain": &"pierce", &"thousand_cuts": &"pierce", &"thousand_cuts_finisher": &"pierce",
	&"afterimage": &"pierce", &"bolt_storm": &"pierce", &"twin_fangs": &"pierce",
	&"twin_fangs_second": &"pierce", &"arrow_storm": &"pierce", &"gale_arrow": &"pierce",
	&"perfect_duel": &"pierce", &"perfect_duel_flurry": &"pierce", &"perfect_duel_finisher": &"pierce",
	&"deadeye": &"pierce", &"arrow_eclipse": &"pierce",
	&"penitent_lash_light": &"slash", &"penitent_lash_medium": &"slash", &"penitent_lash_heavy": &"holy",
	&"sunward_seal_light": &"holy", &"sunward_seal_medium": &"holy", &"sunward_seal_heavy": &"holy",
	&"last_rite_sceptre_light": &"blunt", &"last_rite_sceptre_medium": &"holy", &"last_rite_sceptre_heavy": &"holy",
	&"lumen_shard": &"holy", &"chains_of_penance": &"holy", &"mending_benediction": &"holy",
	&"aegis_of_faith": &"holy", &"consecrated_ground": &"holy", &"sacred_rebuke": &"holy",
	&"pillar_of_judgment": &"holy", &"miracle_of_mending": &"holy", &"flagellants_fury": &"holy",
	&"flagellants_fury_finisher": &"holy", &"ray_of_absolution": &"holy", &"sanctuary_of_light": &"holy",
	&"triune_pillars": &"holy", &"triune_pillars_second": &"holy", &"triune_pillars_third": &"holy",
	&"hymn_of_the_faithful": &"holy", &"seraphs_descent": &"holy", &"divine_intervention": &"holy",
	&"heavens_verdict": &"holy", &"requiem_of_light": &"holy",
	&"litany_scroll_medium": &"holy", &"litany_scroll_heavy": &"holy", &"codex_of_ages_medium": &"arcane",
	&"codex_of_ages_heavy": &"holy", &"glyph_bolt": &"arcane", &"sacred_rune": &"holy", &"inscribed_ward": &"holy",
	&"creeping_sigil": &"arcane", &"circle_of_warding": &"holy", &"thousand_verses": &"arcane",
	&"binding_litany": &"holy", &"binding_litany_amen": &"holy", &"scripture": &"holy",
	&"sigil_of_judgment": &"holy", &"forbidden_chapter": &"holy", &"time_warp": &"arcane",
	&"thorn_lash": &"nature", &"entangling_roots": &"nature", &"briar_ward": &"nature",
	&"feral_pounce": &"slash", &"blightspore": &"nature", &"barkskin": &"nature", &"bear_form": &"slash",
	&"strangling_briars": &"nature", &"spirit_stampede": &"nature", &"heartwood_impaler": &"pierce",
	&"heartwood_impaler_thornburst": &"nature", &"wrath_of_the_wild": &"nature", &"primal_hunt": &"slash",
	&"rebirth_of_the_grove": &"nature",
	&"rimeblood_kris_light": &"pierce", &"rimeblood_kris_medium": &"ice", &"rimeblood_kris_heavy": &"ice",
	&"gloamfrost_spellblade_light": &"slash", &"gloamfrost_spellblade_medium": &"pierce",
	&"gloamfrost_spellblade_heavy": &"ice", &"rime_knife": &"ice", &"shadow_step": &"arcane",
	&"hoarfrost_sigil": &"ice", &"frost_crescent": &"ice", &"wraith_thrust": &"pierce", &"shatter": &"ice",
	&"frost_flurry": &"ice", &"frost_flurry_finisher": &"ice", &"hail_of_knives": &"ice",
	&"frozen_waltz": &"ice", &"frozen_waltz_second": &"ice", &"frozen_waltz_finale": &"ice",
	&"winter_moon": &"ice", &"absolute_zero": &"ice", &"nightfall_execution": &"slash",
}
## Projectiles drawn as arrows (a shaft and a head) instead of a glowing ball.
const ARROWS := [&"hunting_bow_light", &"hunting_bow_medium", &"hunting_bow_heavy", &"retreating_shot",
	&"pinning_shot", &"wasp_crossbow_medium", &"wasp_crossbow_heavy", &"snap_shot", &"heartseeker",
	&"twin_fangs", &"twin_fangs_second", &"deadeye", &"rimeblood_kris_medium", &"rime_knife"]
## Multi-hit projectiles at least this fast (px/s) are drawn as beams, with a trail.
const BEAM_MIN_SPEED := 300
## Buff auras by buff id: a damage type, or a buff color of the ArtStyle.
## Buffs not listed use Rage's.
## The look of each status effect (a damage type, or a buff color key).
const STATUS_TYPES := {&"chilled": &"ice", &"rooted": &"nature", &"burning": &"fire",
	&"poisoned": &"nature", &"bleeding": &"rage", &"staggered": &"blunt", &"bound": &"holy"}
const BUFF_TYPES := {&"thunder_god": &"lightning", &"archmage": &"arcane", &"enraged": &"rage",
	&"war_cry": &"blunt", &"titan": &"blunt", &"iron_skin": &"blunt", &"mana_surge": &"arcane",
	&"time_slip": &"arcane",
	# Archetype presets (2026-10-15).
	&"aegis_of_faith": &"holy", &"divine_grace": &"holy", &"hymn_of_the_faithful": &"holy",
	&"zealous_fervor": &"holy", &"aegis_of_flame": &"fire", &"crusade": &"fire",
	&"barkskin": &"nature", &"bear_form": &"nature", &"wild_heart": &"nature", &"alpha_fury": &"nature",
	&"crowds_roar": &"slash", &"crowds_favor": &"rage", &"en_garde": &"pierce", &"deadeye": &"pierce",
	&"inscribed_ward": &"sacred", &"scripture": &"sacred", &"enlightened": &"sacred", &"time_warp": &"sacred",
	&"nirvana": &"lightning", &"wraith_veil": &"ice"}
## Frames an impact burst stays on screen.
const IMPACT_LIFE := 12
## Motes rising through a buff's aura.
const AURA_MOTES := 7
## Area attacks that come down from the sky onto the user, by action id.
const SKY_STRIKES := [&"thunder_god"]
## Frames a lightning bolt on a hit stays on screen.
const BOLT_LIFE := 12
## Frames a strike from the sky (Holy Pillar) stays on screen.
const SKY_STRIKE_LIFE := 16
## Embers of grace drifting up over the arena.
const EMBERS := 36
## Flagstones per grid cell along each side.
const STONES_PER_CELL := 2
## The Skills bar: 6 slots (3 Specials, 2 Supers, the Ultimate) along the
## bottom of the 1280×720 view. Centered in the Training Room, between the
## stick on the left and the touch buttons on the right; in Versus each side
## has its own at its edge.
const SLOT_SIZE := Vector2(80, 56)
const SLOT_GAP := 6.0
const SKILL_BAR_WIDTH := 6 * 80.0 + 5 * 6.0
const RIG: SpriteRig = preload("res://art/human/rig.tres")

var sim: CombatSim
var show_hitboxes := true
## Shown in the header: the game only advances on "Step one frame".
var frame_by_frame := false
## The tutorial's plain HUD: no frame data, AI state, tick or controls text
## (the lesson's own panel tells the player what to do).
var plain_hud := false
## For button names in the HUD.
var bindings: InputBindings
## Versus: each side's name, shown over its bars (P1 left, P2 right) in place
## of the Training Room's HUD. Empty in the Training Room.
var versus_names: Array[String] = []
## Versus: each side's round wins, the wins that take the match, and the
## round being played.
var round_wins: Array[int] = []
var rounds_to_win := 0
var round_number := 0
## Big text across the middle of the arena (e.g. "P1 wins"), or "".
var banner := ""
var _popups: Array[Dictionary] = []
## Small lightning bolts on hits (a buff's bonus damage): {pos, age}.
var _bolts: Array[Dictionary] = []
## Strikes from the sky on a spot (projectiles that don't move, e.g. Holy
## Pillar): {pos, colors, age}. Drawn for a while even when they hit at once.
var _sky_strikes: Array[Dictionary] = []
## Impact bursts where hits land, shaped by damage type: {pos, type, facing, age}.
var _impacts: Array[Dictionary] = []
## Per fighter: the serial of the last action whose sky strike was added.
var _sky_strike_serials := {}
## Combo counter per defender index: {"hits": int, "age": int}. age counts
## frames since the combo ended (0 while it's still going).
var _combos := {}
var _font: Font
var _title_font: Font
var _painter := CharacterPainter.new(RIG)
## Per fighter: {"pos": last position, "ticks": ticks spent walking}.
var _walking := {}
## The floor is drawn once into its own texture (the stones alone were more
## than a thousand draw calls a frame), redrawn only when the screen or the
## arena changes, and shown behind everything else.
var _floor_viewport := SubViewport.new()
var _floor := Node2D.new()
var _floor_sprite := Sprite2D.new()
## The screen size, screen scale and arena the floor was last drawn for.
var _floor_key := []


func _ready() -> void:
	_font = ThemeDB.fallback_font
	_title_font = STYLE.title_font if STYLE.title_font else _font
	_floor_viewport.disable_3d = true
	_floor_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_floor.draw.connect(_draw_floor)
	_floor_viewport.add_child(_floor)
	add_child(_floor_viewport)
	_floor_sprite.centered = false
	_floor_sprite.show_behind_parent = true
	_floor_sprite.texture = _floor_viewport.get_texture()
	add_child(_floor_sprite)


func _process(_delta: float) -> void:
	_update_floor()
	queue_redraw()


## Redraws the floor's texture when the screen or the arena changed. It is
## drawn at the screen's real resolution, so it stays as sharp as the rest.
func _update_floor() -> void:
	var view := get_viewport_rect().size
	var k := get_viewport().get_final_transform().get_scale().x
	var key := [view, k, sim.config.arena_half_width, sim.config.arena_half_height] if sim else []
	if key == _floor_key:
		return
	_floor_key = key
	_floor_sprite.visible = sim != null
	if sim == null or k <= 0.0:
		return
	_floor_viewport.size = Vector2i((view * k).ceil())
	_floor_viewport.canvas_transform = Transform2D.IDENTITY.scaled(Vector2(k, k))
	_floor_sprite.scale = Vector2(1.0 / k, 1.0 / k)
	_floor.queue_redraw()
	_floor_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func clear_popups() -> void:
	_popups.clear()
	_bolts.clear()
	_sky_strikes.clear()
	_impacts.clear()
	_sky_strike_serials.clear()
	_combos.clear()
	_walking.clear()
	_painter.forget_fighters()


## Called after every sim step with that step's events.
func on_step(events: Array[Dictionary]) -> void:
	for p in _popups:
		p.age += 1
	_popups = _popups.filter(func(p): return p.age < POPUP_LIFE)
	for b in _bolts:
		b.age += 1
	_bolts = _bolts.filter(func(b): return b.age < BOLT_LIFE)
	for st in _sky_strikes:
		st.age += 1
	_sky_strikes = _sky_strikes.filter(func(st): return st.age < SKY_STRIKE_LIFE)
	for im in _impacts:
		im.age += 1
	_impacts = _impacts.filter(func(im): return im.age < IMPACT_LIFE)
	for i in sim.fighters.size():
		var f := sim.fighters[i]
		var proj := f.action.projectile if f.status == FighterState.Status.ACTION else null
		if (proj and proj.speed == 0 and f.action_tick > f.action.startup
				and _sky_strike_serials.get(i, -1) != f.action_serial):
			_sky_strike_serials[i] = f.action_serial
			var spot := f.pos + Facing.VECTORS[f.facing] * proj.spawn_distance * CombatSim.UNITS_PER_PX / Facing.SCALE
			_sky_strikes.append({"pos": spot, "radius": float(proj.radius), "age": 0,
				"colors": _effect_colors(f.action.id)})
	for i in sim.fighters.size():
		var f := sim.fighters[i]
		var w: Dictionary = _walking.get(i, {"pos": f.pos, "ticks": 0})
		var walking: bool = f.status == FighterState.Status.FREE and f.pos != w.pos
		w.ticks = w.ticks + 1 if walking else 0
		w.pos = f.pos
		_walking[i] = w
	for i in sim.fighters.size():
		var hits := sim.fighters[i].combo_hits
		if hits >= 2:
			_combos[i] = {"hits": hits, "age": 0}
		elif _combos.has(i):
			_combos[i].age += 1
			if _combos[i].age >= COMBO_LINGER:
				_combos.erase(i)
	for e in events:
		# Some events have no target (a dash attack starting).
		if not e.has("target"):
			continue
		var target: FighterState = sim.fighters[e.target]
		match e.type:
			"hit":
				_popups.append(_popup("-%d" % e.damage, target.pos, STYLE.bone))
				var attacker: FighterState = sim.fighters[e.attacker]
				_impacts.append({"pos": target.pos, "type": ACTION_DAMAGE_TYPES.get(e.get("action", &""), &"blunt"),
					"facing": attacker.facing, "age": 0, "big": e.damage >= 18})
				if e.get("lightning", false):
					_bolts.append({"pos": target.pos, "age": 0})
			"parry":
				_popups.append(_popup("PARRY", target.pos, STYLE.parry))
			"block":
				_popups.append(_popup("BLOCK", target.pos, STYLE.tint_blockstun))
			"evade":
				var text := "DODGED"
				if target.parry_immunity_ticks > 0:
					text = "IMMUNE"
				elif target.in_invulnerable_frames():
					text = "INVULNERABLE"
				_popups.append(_popup(text, target.pos, STYLE.bone))
			"ko":
				_popups.append(_popup("KO", target.pos, STYLE.grace))
			"dot":
				_popups.append(_popup("-%d" % e.damage, target.pos, _status_colors_by_id(e.status)[1]))
			"status":
				_popups.append(_popup(String(target.status_effect.display_name).to_upper(), target.pos,
					_status_colors_by_id(e.status)[1]))
			"heal":
				_popups.append(_popup("+%d" % e.amount, target.pos, STYLE.type_colors(&"holy")[1]))


func _popup(text: String, pos: Vector2i, color: Color) -> Dictionary:
	return {"text": text, "pos": pos, "color": color, "age": 0}


func to_screen(p: Vector2i) -> Vector2:
	return ARENA_CENTER + Vector2(p.x, p.y * Y_SCALE) / CombatSim.UNITS_PER_PX


func _draw() -> void:
	if sim == null:
		return
	_draw_embers(get_viewport_rect().size)
	var order := range(sim.fighters.size())
	order.sort_custom(func(a, b): return sim.fighters[a].pos.y < sim.fighters[b].pos.y)
	for i in order:
		_draw_fighter(i, sim.fighters[i])
	_draw_projectiles()
	_draw_sky_strikes()
	_draw_impacts()
	_draw_bolts()
	_draw_popups()
	if versus_names.is_empty():
		_draw_hud()
	else:
		_draw_versus_hud()
	_draw_combos()
	if banner != "":
		var size := 72
		var width := _title_font.get_string_size(banner, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		_title(Vector2(640 - width / 2, 330), banner, size, STYLE.grace)


## Worn flagstones lit by grace from the center, a ritual circle at the
## middle and mist closing in at the edges. Drawn on `_floor` (see
## _update_floor), not every frame.
func _draw_floor() -> void:
	if sim == null:
		return
	var view := get_viewport_rect().size
	_floor.draw_rect(Rect2(Vector2.ZERO, view), STYLE.void_color)
	var hw := sim.config.arena_half_width
	var hh := sim.config.arena_half_height
	var u := CombatSim.UNITS_PER_PX
	var stones := [STYLE.stone_dark, STYLE.stone, STYLE.stone_light]
	var step := GRID_STEP / STONES_PER_CELL
	var outline := Color(STYLE.ink, 0.45)
	for y in range(-hh, hh, step):
		# Every other row of stones is offset by half a stone, like laid bricks.
		var shift := step / 2 if ((y + hh) / step) % 2 == 1 else 0
		for xs in range(-hw - shift, hw, step):
			var x := maxi(xs, -hw)
			var x1 := mini(xs + step, hw)
			var y1 := mini(y + step, hh)
			var tile := PackedVector2Array([to_screen(Vector2i(x, y) * u), to_screen(Vector2i(x1, y) * u),
				to_screen(Vector2i(x1, y1) * u), to_screen(Vector2i(x, y1) * u)])
			# The same stone gets the same tone every frame.
			var pick := absi(xs * 73856093 ^ y * 19349663) % 7
			_floor.draw_colored_polygon(tile, stones[mini(pick, 2)])
			tile.append(tile[0])
			_floor.draw_polyline(tile, outline, 1.5)
	# Light of grace pooling at the center.
	_floor.draw_set_transform(ARENA_CENTER, 0.0, Vector2(1.0, Y_SCALE))
	for k in 16:
		_floor.draw_circle(Vector2.ZERO, 80.0 + k * 30.0, Color(STYLE.grace, 0.014))
	_floor.draw_set_transform(Vector2.ZERO)
	_draw_ritual_circle()
	# Mist: the edge of the arena fades into the dark.
	var edge := [to_screen(Vector2i(-hw, -hh) * u), to_screen(Vector2i(hw, -hh) * u),
		to_screen(Vector2i(hw, hh) * u), to_screen(Vector2i(-hw, hh) * u)]
	for k in 4:
		var pts := PackedVector2Array()
		for c in edge:
			pts.append(c)
		pts.append(edge[0])
		_floor.draw_polyline(pts, Color(STYLE.void_color, 0.35), 40.0 - k * 9.0)


## A faint golden circle of runes on the floor, the arena's center.
func _draw_ritual_circle() -> void:
	var gold := Color(STYLE.grace, 0.16)
	_floor.draw_set_transform(ARENA_CENTER, 0.0, Vector2(1.0, Y_SCALE))
	_floor.draw_arc(Vector2.ZERO, 150.0, 0.0, TAU, 96, gold, 3.0)
	_floor.draw_arc(Vector2.ZERO, 132.0, 0.0, TAU, 96, gold, 1.5)
	# Rune ticks between the two rings, and a five-pointed star inside.
	for k in 20:
		var a := TAU * k / 20.0
		var dir := Vector2(cos(a), sin(a))
		_floor.draw_line(dir * 135.0, dir * (147.0 if k % 2 == 0 else 141.0), gold, 2.0)
	var star := PackedVector2Array()
	for k in 6:
		var a := -PI / 2.0 + TAU * (k * 2 % 5) / 5.0
		star.append(Vector2(cos(a), sin(a)) * 128.0)
	_floor.draw_polyline(star, Color(STYLE.grace, 0.1), 2.0)
	_floor.draw_set_transform(Vector2.ZERO)


## Embers of grace drifting up and swaying. They follow the sim's tick, so
## they freeze in frame-by-frame mode.
func _draw_embers(view: Vector2) -> void:
	for k in EMBERS:
		var seed := float(k * 97 + 13)
		var speed := 0.25 + fmod(seed * 0.37, 0.5)
		var y := view.y - fmod(sim.tick * speed + seed * 23.0, view.y + 40.0)
		var x := fmod(seed * 61.0, view.x) + sin(sim.tick * 0.02 + seed) * 18.0
		var life := 1.0 - y / view.y
		var alpha := 0.55 * sin(clampf(1.0 - life, 0.0, 1.0) * PI)
		draw_circle(Vector2(x, y), 1.5 + fmod(seed, 2.0), Color(STYLE.grace_pale, alpha))


func _draw_fighter(i: int, f: FighterState) -> void:
	var feet := to_screen(f.pos)
	var r := float(f.stats.body_radius)
	# The fighter that got hit shakes during the hit freeze.
	if f.hitstop_ticks > 0 and f.status != FighterState.Status.ACTION:
		feet.x += 3.0 if f.hitstop_ticks % 2 == 0 else -3.0

	# Shadow, with a ring in the fighter's team color. Both are as wide as
	# the chunky sprite, not the (narrower) body in the sim.
	var ring := r * RIG.shadow_scale
	draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
	draw_circle(Vector2.ZERO, ring, Color(STYLE.ink, 0.5))
	draw_arc(Vector2.ZERO, ring, 0.0, TAU, 40, STYLE.ink, 4.5)
	draw_arc(Vector2.ZERO, ring, 0.0, TAU, 40, STYLE.team_colors[mini(i, STYLE.team_colors.size() - 1)], 2.5)
	draw_set_transform(Vector2.ZERO)

	var p := f.phase()
	if show_hitboxes and f.status == FighterState.Status.ACTION and f.action.area_radius > 0:
		var radius := float(f.action.area_radius)
		draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
		if p == FighterState.Phase.ACTIVE:
			draw_circle(Vector2.ZERO, radius, STYLE.hitbox_active)
		elif p == FighterState.Phase.STARTUP:
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, STYLE.hitbox_startup, 2.0)
		draw_set_transform(Vector2.ZERO)
	elif show_hitboxes and f.status == FighterState.Status.ACTION and f.action.has_melee_hitbox():
		var pts := PackedVector2Array()
		for c in sim.hitbox_corners(f):
			pts.append(to_screen(c))
		if p == FighterState.Phase.ACTIVE:
			draw_colored_polygon(pts, STYLE.hitbox_active)
		elif p == FighterState.Phase.STARTUP:
			pts.append(pts[0])
			draw_polyline(pts, STYLE.hitbox_startup, 2.0)

	_draw_dash_streak(f, feet)
	_draw_area_strike(f, feet)
	if f.status == FighterState.Status.ACTION and f.action.heal > 0 and p != FighterState.Phase.RECOVERY:
		# A heal: a soft glow of its damage type gathering in SF, bright in AF.
		var glow := 0.15 if p == FighterState.Phase.STARTUP else 0.4
		draw_circle(feet - Vector2(0, _painter.head_top() * 0.5), _painter.head_top() * 0.65,
			Color(_effect_colors(f.action.id)[0], glow))
	if f.buff:
		_draw_aura_back(f, feet)

	var tint := Color.WHITE
	if f.status == FighterState.Status.KO:
		tint = STYLE.ko
	elif f.is_invulnerable():
		tint = STYLE.tint_invulnerable
	elif f.status == FighterState.Status.HITSTUN:
		tint = STYLE.tint_hitstun if f.hitstop_ticks > 0 else STYLE.tint_hitstun_after
	elif f.status == FighterState.Status.BLOCKSTUN:
		tint = STYLE.tint_blockstun
	elif p == FighterState.Phase.STARTUP:
		tint = STYLE.tint_startup
	elif p == FighterState.Phase.RECOVERY:
		tint = STYLE.tint_recovery
	var walk: Dictionary = _walking.get(i, {})
	# Swing smears take the colors of the move's damage type.
	if f.status == FighterState.Status.ACTION:
		_painter.trail_color = Color(_effect_colors(f.action.id)[1], STYLE.trail_alpha)
	if f.status_effect and f.status != FighterState.Status.KO:
		tint = tint.lerp(_status_colors(f.status_effect)[0], 0.35)
	_painter.draw(self, f, feet, Y_SCALE, walk.get("ticks", 0), sim.tick, tint)
	if f.status_effect and f.status != FighterState.Status.KO:
		_draw_status(f, feet)
	if f.buff:
		_draw_aura_front(f, feet)

	var top := feet - Vector2(0, _painter.head_top())
	if f.is_parrying():
		var mid := feet - Vector2(0, _painter.head_top() * 0.55)
		draw_arc(mid, _painter.head_top() * 0.6, 0.0, TAU, 32, STYLE.parry, 4.0)
	_draw_block_arc(f, feet)

	var bar := Rect2(top + Vector2(-28, -10), Vector2(56, 6))
	draw_rect(bar.grow(1.0), STYLE.ink)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * f.health() / f.max_health(), bar.size.y)), STYLE.health)
	_draw_gray(bar, f)
	if f.max_barrier() > 0:
		var shield := Rect2(bar.position - Vector2(0, 4), Vector2(bar.size.x * f.barrier() / f.max_barrier(), 3))
		draw_rect(shield.grow(0.5), STYLE.ink)
		draw_rect(shield, STYLE.barrier)


## While blocking: an arc on the ground over the directions the block covers.
func _draw_block_arc(f: FighterState, feet: Vector2) -> void:
	var block := f.current_block()
	if block == null:
		return
	var facing := Vector2(Facing.VECTORS[f.facing]) / Facing.SCALE
	var half := (block.block_arc + 0.5) * TAU / Facing.COUNT
	var points := PackedVector2Array()
	for k in 13:
		var dir := facing.rotated(lerpf(-half, half, k / 12.0)) * 30.0
		points.append(feet + Vector2(dir.x, dir.y * Y_SCALE))
	draw_polyline(points, STYLE.parry, 4.0)


## An area attack: a ring spreading to its radius on the ground, and for a
## strike from the sky, a bolt coming down onto the user (charging during SF).
func _draw_area_strike(f: FighterState, feet: Vector2) -> void:
	if f.status != FighterState.Status.ACTION or f.action.area_radius <= 0:
		return
	var a := f.action
	var from_sky := a.id in SKY_STRIKES
	var sky := feet - Vector2(0, 420)
	var head := feet - Vector2(0, _painter.head_top())
	var p := f.phase()
	if p == FighterState.Phase.STARTUP:
		if from_sky and f.action_tick % 4 < 2:
			_draw_bolt(sky, head, Color(_lightning()[1], 0.45), 2.0, f.action_tick)
		return
	# AF and the first frames after it: the strike and the shockwave.
	var since := f.action_tick - a.startup
	var fade := 10
	if since >= a.active + fade:
		return
	var t := clampf(float(since + 1) / a.active, 0.0, 1.0)
	var alpha := 1.0 if since < a.active else 1.0 - float(since - a.active) / fade
	var colors: Array = _effect_colors(a.id)
	if from_sky:
		_draw_bolt(sky, feet, Color(colors[1], alpha), 7.0, f.action_tick)
		_draw_bolt(sky + Vector2(18, 0), feet, Color(colors[0], alpha * 0.7), 3.0, f.action_tick + 7)
		draw_circle(feet - Vector2(0, 10), 26.0 * (1.0 - t * 0.4), Color(STYLE.flash, alpha * 0.6))
	draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
	var radius := float(a.area_radius) * (0.3 + 0.7 * t)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(colors[0], alpha), 5.0)
	draw_circle(Vector2.ZERO, radius, Color(colors[1], alpha * 0.18))
	draw_set_transform(Vector2.ZERO)


## A jagged bolt of lightning from `from` to `to`. `seed` varies the zigzag.
func _draw_bolt(from: Vector2, to: Vector2, color: Color, width: float, seed: int) -> void:
	var points := PackedVector2Array([from])
	var steps := 7
	var side := (to - from).orthogonal().normalized()
	for k in range(1, steps):
		var jitter := sin(float(seed * 13 + k * 7)) * 12.0
		points.append(from.lerp(to, float(k) / steps) + side * jitter)
	points.append(to)
	draw_polyline(points, color, width)


## [glow, core] of a status effect's look.
func _status_colors(s: BuffData) -> Array:
	return _status_colors_by_id(s.id)


func _status_colors_by_id(id: StringName) -> Array:
	return STYLE.aura_colors(STATUS_TYPES.get(id, &"rage"))


## A status effect on a fighter: motes of its color rising around the body,
## and roots (a ring at the feet) while it can't walk.
func _draw_status(f: FighterState, feet: Vector2) -> void:
	var colors := _status_colors(f.status_effect)
	var h := _painter.head_top()
	var r := float(f.stats.body_radius)
	for k in 5:
		var phase := fmod(sim.tick * 0.02 + k * 0.2, 1.0)
		var x := sin(k * 2.4 + sim.tick * 0.05) * r * 0.9
		draw_circle(feet + Vector2(x, -phase * h), 2.5, Color(colors[1], 0.9 * (1.0 - phase)))
	if f.status_effect.rooted:
		draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
		draw_arc(Vector2.ZERO, r * 1.2, 0.0, TAU, 24, Color(colors[0], 0.9), 3.0)
		draw_set_transform(Vector2.ZERO)


func _buff_color(b: BuffData) -> Color:
	return _aura_colors(b)[0]


## [glow, core] of a buff's aura.
func _aura_colors(b: BuffData) -> Array:
	return STYLE.aura_colors(BUFF_TYPES.get(b.id, &"rage"))


## A buff's aura, behind the fighter: a sigil turning on the ground under the
## feet, its glow breathing. Shaped by the buff's type: a lightning buff
## crackles, a rage flickers with flames, an arcane one draws a glyph star,
## a blunt one sends a shockwave out now and then.
func _draw_aura_back(f: FighterState, feet: Vector2) -> void:
	var colors := _aura_colors(f.buff)
	var key: StringName = BUFF_TYPES.get(f.buff.id, &"rage")
	var r := float(f.stats.body_radius) * 2.0
	var breathe := 0.5 + 0.5 * sin(sim.tick * 0.12)
	var spin := sim.tick * 0.03
	draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
	draw_circle(Vector2.ZERO, r * 1.15, Color(colors[0], 0.08 + 0.06 * breathe))
	# A ring of dashes turning one way, an inner ring the other way.
	for k in 8:
		var a := spin + TAU * k / 8.0
		draw_arc(Vector2.ZERO, r, a, a + TAU / 16.0, 6, Color(STYLE.ink, 0.6), 5.0)
		draw_arc(Vector2.ZERO, r, a, a + TAU / 16.0, 6, Color(colors[1], 0.85), 2.5)
	draw_arc(Vector2.ZERO, r * 0.72, -spin * 1.5, -spin * 1.5 + TAU * 0.8, 24, Color(colors[0], 0.55), 1.5)
	match key:
		&"arcane":
			var star := PackedVector2Array()
			for k in 6:
				var a := -spin * 2.0 + TAU * (k * 2 % 5) / 5.0
				star.append(Vector2(cos(a), sin(a)) * r * 0.7)
			draw_polyline(star, Color(colors[0], 0.6), 1.5)
		&"blunt":
			var wave := float(sim.tick % 45) / 45.0
			draw_arc(Vector2.ZERO, r * (1.0 + wave * 0.8), 0.0, TAU, 32, Color(colors[0], 0.5 * (1.0 - wave)), 3.0)
	draw_set_transform(Vector2.ZERO)


## A buff's aura, in front of the fighter: motes rising from the sigil, and
## the type's own accent.
func _draw_aura_front(f: FighterState, feet: Vector2) -> void:
	var colors := _aura_colors(f.buff)
	var key: StringName = BUFF_TYPES.get(f.buff.id, &"rage")
	var r := float(f.stats.body_radius) * 2.0
	var height := _painter.head_top()
	for k in AURA_MOTES:
		var life := fmod(sim.tick / 50.0 + float(k) / AURA_MOTES, 1.0)
		var a := TAU * k / AURA_MOTES + sim.tick * 0.02
		var base := Vector2(cos(a) * r * 0.9, sin(a) * r * 0.9 * Y_SCALE)
		var pos := feet + base - Vector2(0, life * height * 1.1)
		var alpha := sin(life * PI)
		if key == &"rage" or key == &"fire":
			# A flame tongue: a small flickering teardrop pointing up.
			var w := 3.0 + 2.0 * (1.0 - life)
			var tip := pos - Vector2(sin(sim.tick * 0.4 + k) * 2.0, 9.0 + 4.0 * (1.0 - life))
			var flame := PackedVector2Array([pos + Vector2(-w, 0), tip, pos + Vector2(w, 0), pos + Vector2(0, w * 0.8)])
			draw_colored_polygon(flame, Color(colors[0], 0.7 * alpha))
			draw_circle(pos, w * 0.45, Color(colors[1], alpha))
		else:
			draw_circle(pos, 4.0, Color(colors[0], 0.35 * alpha))
			draw_circle(pos, 1.8, Color(colors[1], alpha))
	if key == &"lightning" and sim.tick % 20 < 3:
		# Sparks crackling around a lightning buff.
		var spark := feet - Vector2(0, height * 0.5) + Vector2(cos(sim.tick * 1.7), sin(sim.tick * 2.3)) * height * 0.45
		_draw_bolt(spark - Vector2(0, 14), spark + Vector2(0, 6), colors[1], 2.0, sim.tick)


## Bursts where hits land, shaped by their damage type (see art-style.md):
## Blunt an impact star and a shockwave ring on the floor, Slash a crescent,
## Pierce speed lines, the others a starburst of their colors. Cores are
## outlined in ink, glows translucent.
func _draw_impacts() -> void:
	for im in _impacts:
		var ground := to_screen(im.pos)
		var center := ground - Vector2(0, _painter.head_top() * 0.5)
		var t := float(im.age) / IMPACT_LIFE
		var alpha := 1.0 - t
		var size := 1.35 if im.big else 1.0
		var colors: Array = STYLE.type_colors(im.type)
		var dir := Vector2(Facing.VECTORS[im.facing]) / Facing.SCALE
		var along := Vector2(dir.x, dir.y * Y_SCALE).normalized()
		match im.type:
			&"blunt":
				draw_set_transform(ground, 0.0, Vector2(1.0, Y_SCALE))
				draw_arc(Vector2.ZERO, (14.0 + 40.0 * t) * size, 0.0, TAU, 32, Color(colors[0], 0.6 * alpha), 4.0)
				draw_set_transform(Vector2.ZERO)
				_draw_star(center, (10.0 + 14.0 * t) * size, 6, colors, alpha, im.age)
			&"slash":
				var a := along.angle()
				var radius := (20.0 + 8.0 * t) * size
				draw_arc(center - along * 6.0, radius, a - 1.2, a + 1.2, 16, Color(STYLE.ink, 0.7 * alpha), 7.0)
				draw_arc(center - along * 6.0, radius, a - 1.2, a + 1.2, 16, Color(colors[1], alpha), 3.5)
				draw_arc(center - along * 6.0, radius + 4.0, a - 0.9, a + 0.9, 12, Color(colors[0], 0.5 * alpha), 2.0)
			&"pierce":
				for k in 3:
					var side := along.orthogonal() * (k - 1) * 6.0
					var start := center + side + along * (4.0 + 18.0 * t)
					draw_line(start, start + along * 16.0 * size, Color(STYLE.ink, 0.6 * alpha), 4.0)
					draw_line(start, start + along * 16.0 * size, Color(colors[1], alpha), 2.0)
			_:
				draw_circle(center, (8.0 + 20.0 * t) * size, Color(colors[0], 0.3 * alpha))
				_draw_star(center, (8.0 + 16.0 * t) * size, 8, colors, alpha, im.age)


## A cartoon impact star: `points` spikes in ink with a bright core.
func _draw_star(center: Vector2, radius: float, points: int, colors: Array, alpha: float, seed: int) -> void:
	var pts := PackedVector2Array()
	for k in points * 2:
		var a := TAU * k / (points * 2) + seed * 0.05
		var d := radius if k % 2 == 0 else radius * 0.45
		pts.append(center + Vector2(cos(a), sin(a)) * d)
	var ring := pts.duplicate()
	ring.append(pts[0])
	draw_colored_polygon(pts, Color(colors[1], alpha))
	draw_polyline(ring, Color(STYLE.ink, 0.8 * alpha), 2.0)
	draw_circle(center, radius * 0.25, Color(STYLE.flash, alpha))


## [glow, core] of an action's damage type.
func _effect_colors(action_id: StringName) -> Array:
	return STYLE.type_colors(ACTION_DAMAGE_TYPES.get(action_id, &"blunt"))


func _lightning() -> Array:
	return STYLE.type_colors(&"lightning")


## A jagged lightning streak trailing a fighter dashing through others.
func _draw_dash_streak(f: FighterState, feet: Vector2) -> void:
	if f.status != FighterState.Status.ACTION or not f.action.pass_through:
		return
	var k := f.action_tick - f.action.move_start
	if k < 0 or k >= f.action.move_frames:
		return
	var dir := Vector2(Facing.VECTORS[f.facing]) / Facing.SCALE
	var back := Vector2(-dir.x, -dir.y * Y_SCALE) * 60.0
	var side := Vector2(-back.y, back.x).normalized() * 6.0
	var mid := feet - Vector2(0, RIG.hip_height + 6)
	var pts := PackedVector2Array()
	for n in 6:
		var zig := side if n % 2 == 0 else -side
		pts.append(mid + back * n / 5.0 + (zig if n > 0 else Vector2.ZERO))
	draw_polyline(pts, Color(_lightning()[0], 0.45), 7.0)
	draw_polyline(pts, _lightning()[1], 2.5)


## Shown on the attacker's side: combos on the opponent appear on the left,
## under the player's bars, and combos on the player on the right.
func _draw_combos() -> void:
	for i in _combos:
		var c: Dictionary = _combos[i]
		var pos := Vector2(20, 230) if i != 0 else Vector2(940, 230)
		var color := STYLE.grace
		color.a = 1.0 - float(c.age) / COMBO_LINGER
		_title(pos, "%d HITS" % c.hits, 40, color)


## Projectiles fly at about chest height, with a shadow on the ground.
func _draw_projectiles() -> void:
	for p in sim.projectiles:
		var ground := to_screen(p.pos)
		var r := float(p.action.projectile.radius)
		draw_set_transform(ground, 0.0, Vector2(1.0, Y_SCALE))
		draw_circle(Vector2.ZERO, r, Color(STYLE.ink, 0.4))
		draw_set_transform(Vector2.ZERO)
		var center := ground - Vector2(0, RIG.shoulder_height)
		if p.action.id in ARROWS:
			var dir := Vector2(Facing.VECTORS[p.facing]) / Facing.SCALE
			var along := Vector2(dir.x, dir.y * Y_SCALE).normalized()
			var tail := center - along * 26.0
			draw_line(tail - along * 1.5, center + along * 1.5, STYLE.ink, 5.0)
			draw_line(tail, center, STYLE.type_colors(&"pierce")[0], 2.5)
			draw_line(tail, tail + along * 6.0, STYLE.fletching, 4.0)
			var side := along.orthogonal() * 4.0
			draw_colored_polygon(PackedVector2Array([center + along * 7.0, center + side, center - side]),
				STYLE.arrowhead)
			continue
		var colors: Array = _effect_colors(p.action.id)
		# A fast multi-hit beam leaves a trail back toward its shooter.
		if p.action.projectile.max_hits > 1 and p.action.projectile.speed >= BEAM_MIN_SPEED:
			var dir := Vector2(Facing.VECTORS[p.facing]) / Facing.SCALE
			var tail := center - Vector2(dir.x, dir.y * Y_SCALE) * 70.0
			draw_line(tail, center, Color(colors[0], 0.35), r * 1.6)
			draw_line(tail, center, Color(colors[1], 0.6), r * 0.6)
		# A strike that doesn't move (speed 0) comes down from above.
		if p.action.projectile.speed == 0:
			var sky := center - Vector2(0, 260.0)
			draw_line(sky, center, Color(colors[0], 0.4), r * 0.8)
			draw_line(sky, center, colors[1], r * 0.25)
		draw_circle(center, r * 1.6, Color(colors[0], 0.25))
		# An ink rim, like the fighters' outlines.
		draw_circle(center, r + 2.0, STYLE.ink)
		draw_circle(center, r, colors[0])
		draw_circle(center, r * 0.5, colors[1])


## The Skills bar along the bottom edge: a slot per Special, Super and the
## Ultimate with its input and cost, lit when usable now, dimmed when a
## resource is short (the bottom strip shows how close) and struck out when
## the weapons in hand can't use it. `x` is the bar's left edge; the bar is
## SLOT_SIZE.y high and ends at the bottom of the 1280×720 view.
func _draw_skill_bar(f: FighterState, x: float) -> void:
	var y := 720.0 - SLOT_SIZE.y - 10.0
	for slot in SkillSlots.slots(sim, f):
		_draw_skill_slot(Rect2(Vector2(x, y), SLOT_SIZE), f, slot)
		x += SLOT_SIZE.x + SLOT_GAP


func _draw_skill_slot(rect: Rect2, f: FighterState, slot: Dictionary) -> void:
	var state: int = slot.state
	var skill: ActionData = slot.skill
	_draw_frame(rect)
	if state == SkillSlots.State.EMPTY:
		_text_centered(rect.position + Vector2(rect.size.x / 2, rect.size.y / 2 + 4), "—", 14, Color(STYLE.bone, 0.3), rect.size.x)
		return
	var gauge_move := skill.super_cost > 0
	var lit := STYLE.grace if gauge_move else STYLE.mana.lightened(0.4)
	var ready := state == SkillSlots.State.READY
	var color := lit if ready else Color(STYLE.bone, 0.4)
	if f.action == skill and f.status == FighterState.Status.ACTION:
		draw_rect(rect, Color(STYLE.grace, 0.35))
	elif ready:
		draw_rect(rect.grow(2.0), Color(lit, 0.9), false, 1.5)
	# What fills the strip along the bottom: the share of the cost held.
	var strip := Rect2(rect.position + Vector2(0, rect.size.y - 5), Vector2(rect.size.x * slot.fill, 5))
	draw_rect(strip, lit if ready else Color(STYLE.bone, 0.35))
	var mid := rect.position.x + rect.size.x / 2.0
	_text_centered(Vector2(mid, rect.position.y + 14), _slot_button(slot.action), 11, Color(STYLE.bone, 0.85 if ready else 0.4), rect.size.x - 4)
	_text_centered(Vector2(mid, rect.position.y + 32), skill.display_name, 13, color, rect.size.x - 4)
	var cost_color := color
	if state == SkillSlots.State.SHORT:
		cost_color = STYLE.health.lightened(0.35)
	_text_centered(Vector2(mid, rect.position.y + 47), slot.cost, 11, cost_color, rect.size.x - 4)
	if state == SkillSlots.State.LOCKED:
		draw_line(rect.position + Vector2(6, rect.size.y - 8), rect.position + Vector2(rect.size.x - 6, 8), Color(STYLE.health, 0.7), 2.0)


## The gamepad name of an action's binding, with the keyboard's when it
## fits, e.g. "J / RB".
func _slot_button(action: String) -> String:
	return _button_names(action)


## Text centered on `pos.x` (pos.y is the baseline), shrunk to fit `width`.
func _text_centered(pos: Vector2, text: String, size: int, color: Color, width: float) -> void:
	while size > 8 and _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		size -= 1
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_text(pos - Vector2(w / 2.0, 0), text, size, color)


## A column of light coming down onto a spot, fading out.
func _draw_sky_strikes() -> void:
	for st in _sky_strikes:
		var ground := to_screen(st.pos)
		var alpha := 1.0 - float(st.age) / SKY_STRIKE_LIFE
		var colors: Array = st.colors
		var r: float = st.radius
		draw_set_transform(ground, 0.0, Vector2(1.0, Y_SCALE))
		draw_circle(Vector2.ZERO, r * 1.3, Color(colors[0], 0.35 * alpha))
		draw_set_transform(Vector2.ZERO)
		var sky := ground - Vector2(0, 420)
		draw_line(sky, ground, Color(colors[0], 0.45 * alpha), r * 1.4)
		draw_line(sky, ground, Color(colors[1], alpha), r * 0.5)


## Small bolts striking targets hit with a lightning buff's bonus damage.
func _draw_bolts() -> void:
	for b in _bolts:
		var target := to_screen(b.pos) - Vector2(0, _painter.head_top() * 0.6)
		var alpha := 1.0 - float(b.age) / BOLT_LIFE
		_draw_bolt(target - Vector2(-10, 90), target, Color(_lightning()[1], alpha), 3.0, b.age)
		draw_circle(target, 8.0 * alpha, Color(STYLE.flash, alpha * 0.7))


func _draw_popups() -> void:
	for p in _popups:
		var pos := to_screen(p.pos) - Vector2(16, 60 + p.age)
		var c: Color = p.color
		c.a = 1.0 - float(p.age) / POPUP_LIFE
		_title(pos, p.text, 20, c)


func _draw_hud() -> void:
	var player := sim.fighters[0]
	_draw_bar(Vector2(20, 20), "Health", player.health(), player.max_health(), STYLE.health, player.gray())
	_draw_barrier(Vector2(20, 20), player)
	_draw_bar(Vector2(20, 46), "Stamina", player.stamina(), player.max_stamina(), STYLE.stamina)
	_draw_bar(Vector2(20, 72), "Mana", player.mana(), player.max_mana(), STYLE.mana)
	_draw_super_gauge(Vector2(270, 72), player)
	if player.buff:
		_text(Vector2(270, 58), "%s  %.1f s" % [player.buff.display_name.to_upper(), player.buff_ticks / 60.0],
			16, _buff_color(player.buff).lightened(0.3))
	if not plain_hud:
		_text(Vector2(20, 118), _status_text(player), 18)
	var classes := PackedStringArray()
	for w in sim.held_weapons(player):
		for c in w.types():
			var name := ActionData.weapon_class_name(c)
			if not classes.has(name):
				classes.append(name)
	_text(Vector2(20, 190), "Weapon set %d: %s (%s)   (switch: %s)" % [player.weapon_set + 1,
		sim.weapon_of(player).display_name, " + ".join(classes), _button_names("weapon_swap")], 15,
		Color(STYLE.bone, 0.7))
	_draw_skill_bar(player, 640.0 - SKILL_BAR_WIDTH / 2.0)
	if player.buffered and not plain_hud:
		_text(Vector2(20, 166), "Buffered: %s  (%d)" % [player.buffered.display_name, player.buffer_ticks],
			16, Color(STYLE.bone, 0.7))
	if player.status == FighterState.Status.ACTION and player.chain_length > 1:
		var poise_name: String = ActionData.Poise.keys()[sim.attack_poise(player)]
		_text(Vector2(20, 142), "Gatling x%d   (%s poise)" % [player.chain_length, poise_name.capitalize()],
			18, STYLE.grace_pale)

	if sim.fighters.size() > 1:
		var dummy := sim.fighters[1]
		_draw_bar(Vector2(940, 20), dummy.stats.display_name, dummy.health(), dummy.max_health(), STYLE.health, dummy.gray())
		_draw_barrier(Vector2(940, 20), dummy)
		# Opponents with Supers show their gauge (and Enraged) too.
		var y := 66
		if dummy.stats.supers.size() > 0 or dummy.stats.ultimate:
			_draw_super_gauge(Vector2(940, 44), dummy)
			if dummy.buff:
				_text(Vector2(1130, 58), "%s %.1f s" % [dummy.buff.display_name.to_upper(), dummy.buff_ticks / 60.0],
					14, _buff_color(dummy.buff).lightened(0.3))
			y = 88
		var rank_name: String = FighterStats.Rank.keys()[dummy.stats.rank]
		if plain_hud:
			_text(Vector2(940, y), "Rank: %s" % rank_name.capitalize(), 16)
		else:
			_text(Vector2(940, y), _status_text(dummy), 16)
			var interval := dummy.stats.ai_attack_interval
			if dummy.stats.ai:
				var mode: String = EnemyAi.Mode.keys()[dummy.ai_mode]
				var text := "AI: %s" % mode.capitalize()
				if dummy.ai_intent:
					text += "  (going for %s)" % dummy.ai_intent.display_name
				_text(Vector2(940, y + 22), text, 16)
			elif interval > 0:
				_text(Vector2(940, y + 22), "Next attack in %d frames" % (interval - 1 - sim.tick % interval), 16)
			_text(Vector2(940, y + 44), "Rank: %s" % rank_name.capitalize(), 16)

	if plain_hud:
		return
	var header := "Tick %d" % sim.tick
	if frame_by_frame:
		header += "   FRAME BY FRAME  (step: %s)" % _button_names("step_frame")
	_text(Vector2(500, 30), header, 16)
	_text(Vector2(20, 626), _controls_text(), 14, Color(STYLE.bone, 0.6))


## Versus: both sides' name, Health, Stamina, Mana, Super gauge and buff,
## P1 on the left and P2 on the right.
func _draw_versus_hud() -> void:
	for side in mini(versus_names.size(), sim.fighters.size()):
		var f := sim.fighters[side]
		var x := 20.0 if side == 0 else 1020.0
		_title(Vector2(x, 24), versus_names[side], 20, STYLE.grace)
		_draw_bar(Vector2(x, 36), "Health", f.health(), f.max_health(), STYLE.health, f.gray())
		_draw_bar(Vector2(x, 62), "Stamina", f.stamina(), f.max_stamina(), STYLE.stamina)
		_draw_bar(Vector2(x, 88), "Mana", f.mana(), f.max_mana(), STYLE.mana)
		_draw_super_gauge(Vector2(x, 114), f)
		_draw_skill_bar(f, 20.0 if side == 0 else 1260.0 - SKILL_BAR_WIDTH)
		if f.buff:
			_text(Vector2(x, 156), "%s  %.1f s" % [f.buff.display_name.to_upper(), f.buff_ticks / 60.0],
				16, _buff_color(f.buff).lightened(0.3))
		# Round wins: one pip per win needed, filled once won, growing out
		# from the middle.
		if side < round_wins.size():
			for k in rounds_to_win:
				var center := Vector2(610 - k * 20 if side == 0 else 670 + k * 20, 56)
				draw_circle(center, 7, STYLE.ink)
				if k < round_wins[side]:
					draw_circle(center, 6, STYLE.grace)
				else:
					draw_arc(center, 6, 0, TAU, 16, Color(STYLE.bone, 0.6), 1.5)
	if round_number > 0:
		var text := "Round %d" % round_number
		var width := _title_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		_title(Vector2(640 - width / 2, 34), text, 22, STYLE.grace)


## Keyboard / gamepad names of an action's binding, e.g. "J / RB".
func _button_names(action: String) -> String:
	if bindings == null:
		return action
	return "%s / %s" % [bindings.describe(InputBindings.Device.KEYBOARD, action),
		bindings.describe(InputBindings.Device.GAMEPAD, action)]


func _controls_text() -> String:
	var parts: Array[String] = []
	for pair in [["Light", "light_attack"], ["Medium", "medium_attack"], ["Heavy", "heavy_attack"],
			["Parry / block", "defense"], ["Dodge", "dodge"]]:
		parts.append("%s: %s" % [pair[0], _button_names(pair[1])])
	parts.append("Menu: Esc / %s" % Gamepads.button_name(JOY_BUTTON_START))
	return "   ".join(parts)


func _status_text(f: FighterState) -> String:
	var text := _state_text(f)
	if f.hitstop_ticks > 0:
		text += "   HITSTOP %d" % f.hitstop_ticks
	if f.parry_immunity_ticks > 0 and f.status != FighterState.Status.BLOCKSTUN:
		text += "   IMMUNE %d" % f.parry_immunity_ticks
	return text


func _state_text(f: FighterState) -> String:
	match f.status:
		FighterState.Status.KO:
			return "DEFEATED  (reset: %s)" % _button_names("reset")
		FighterState.Status.HITSTUN:
			return "HITSTUN  %d" % f.stun_ticks
		FighterState.Status.BLOCKSTUN:
			if f.guard_cancel_ticks > 0:
				return "BLOCKSTUN  %d   COUNTER / DASH %d" % [f.stun_ticks, f.guard_cancel_ticks]
			return "BLOCKSTUN  %d" % f.stun_ticks
		FighterState.Status.ACTION:
			var a := f.action
			var t := f.action_tick
			var phase_text: String
			match f.phase():
				FighterState.Phase.STARTUP:
					phase_text = "SF %d/%d" % [t + 1, a.startup]
				FighterState.Phase.ACTIVE:
					if f.holding_block:
						phase_text = "AF (held)"
					else:
						phase_text = "AF %d/%d" % [t - a.startup + 1, a.active]
				_:
					phase_text = "RF %d/%d" % [t - a.startup - a.active + 1, a.recovery]
			return "%s   %s   (%s)" % [a.display_name, phase_text, a.frame_data_text()]
	return "Free"


## The Super gauge, like Street Fighter 6: one bar showing the bar being
## filled, with the number of full bars next to it. When the gauge's capacity
## ends on a partial bar (e.g. 3.5 bars), a vertical line on the last bar marks
## how far it can fill.
func _draw_super_gauge(pos: Vector2, f: FighterState) -> void:
	var per_bar := sim.config.super_bar_size * 1000
	var max_milli := sim.super_max_milli(f)
	var full := f.super_milli / per_bar
	var fill := float(f.super_milli % per_bar) / per_bar
	var at_cap := f.super_milli >= max_milli
	# A capacity of whole bars ends on a full bar, not an empty one.
	if at_cap and max_milli % per_bar == 0 and full > 0:
		full -= 1
		fill = 1.0
	var size := Vector2(160, 18)
	var rect := Rect2(pos, size)
	_draw_frame(rect)
	draw_rect(Rect2(pos, Vector2(size.x * fill, size.y)), STYLE.grace if at_cap else STYLE.grace_dark)
	var stock := f.super_milli / per_bar
	if full == max_milli / per_bar and max_milli % per_bar != 0:
		var x := pos.x + size.x * (max_milli % per_bar) / per_bar
		draw_line(Vector2(x, pos.y - 3), Vector2(x, pos.y + size.y + 3), STYLE.bone, 2.0)
	_text(pos + Vector2(size.x + 8, 15), "%d" % stock, 18,
		STYLE.grace if stock > 0 else Color(STYLE.bone, 0.5))
	_text(pos + Vector2(size.x + 28, 14), "Super", 14)


## `gray`: Glancing Blows' gray health, drawn right after the value.
func _draw_bar(pos: Vector2, label: String, value: int, max_value: int, color: Color, gray := 0) -> void:
	var size := Vector2(240, 18)
	_draw_frame(Rect2(pos, size))
	draw_rect(Rect2(pos, Vector2(size.x * value / max_value, size.y)), color)
	# A lighter band along the top, like a wet paint stroke.
	draw_rect(Rect2(pos, Vector2(size.x * value / max_value, 4)), color.lightened(0.25))
	if gray > 0:
		draw_rect(Rect2(pos + Vector2(size.x * value / max_value, 0), Vector2(size.x * gray / max_value, size.y)),
			STYLE.gray_health)
	_text(pos + Vector2(6, 14), "%s  %d / %d" % [label, value, max_value], 14)


## Glancing Blows' gray health: the part of the Health bar `bar` right
## above current Health.
func _draw_gray(bar: Rect2, f: FighterState) -> void:
	if f.gray_milli <= 0:
		return
	var from := bar.size.x * f.health_milli / (f.max_health() * 1000.0)
	var width := bar.size.x * f.gray_milli / (f.max_health() * 1000.0)
	draw_rect(Rect2(bar.position + Vector2(from, 0), Vector2(width, bar.size.y)), STYLE.gray_health)


## Arcane armor's Barrier: a band over the top of the Health bar at `pos`,
## with its value.
func _draw_barrier(pos: Vector2, f: FighterState) -> void:
	if f.max_barrier() <= 0:
		return
	var width := 240.0 * f.barrier() / f.max_barrier()
	draw_rect(Rect2(pos - Vector2(0, 2), Vector2(width, 7)), STYLE.barrier)
	_text(pos + Vector2(170, 14), "Barrier %d" % f.barrier(), 13, STYLE.barrier.lightened(0.5))


## An ink box with a thin gold rim, behind bars and gauges.
func _draw_frame(rect: Rect2) -> void:
	draw_rect(rect.grow(3.0), STYLE.ink)
	draw_rect(rect.grow(2.0), STYLE.grace_dark, false, 1.0)
	draw_rect(rect, Color(STYLE.void_color, 0.9))


func _text(pos: Vector2, text: String, size: int, color := STYLE.bone) -> void:
	draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## Text in the title font, with an ink shadow: names, KO, combo counts.
func _title(pos: Vector2, text: String, size: int, color: Color) -> void:
	draw_string(_title_font, pos + Vector2(2, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(STYLE.ink, color.a))
	draw_string(_title_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
