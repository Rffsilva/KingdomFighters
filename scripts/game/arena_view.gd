extends Node2D
## Draws the combat sim with placeholder shapes and a debug HUD.
## Read-only: it never changes the sim, so art can be replaced freely.

## Squashes the vertical axis to fake the angled isometric camera.
## Closer to 1.0 = steeper camera.
const Y_SCALE := 0.8
const ARENA_CENTER := Vector2(640, 390)
const GRID_STEP := 80
const POPUP_LIFE := 45
## Combat popups (PERFECT, PARRY, BLOCK, damage...) never cover a Health bar:
## one that would is moved aside, toward the middle of the screen, past the
## bar and this margin.
const POPUP_TEXT_SIZE := 20
const POPUP_BAR_MARGIN := 10.0
## The bar's name line above it (Versus) or the buff row's height.
const POPUP_BAR_HEAD := 18.0
## The Health bar over a fighter's head, with its name line and frame, as the
## box a popup keeps out of: half its width, and how far above and below the
## top of the head it reaches.
const HEAD_BAR_HALF_WIDTH := 40.0
const HEAD_BAR_UP := 34.0
const HEAD_BAR_DOWN := 4.0
## Frames the combo counter stays on screen after the combo ends.
## How high, in pixels, a new pickup is tossed.
const PICKUP_TOSS_HEIGHT := 46.0
const COMBO_LINGER := 60
## The palette, element colors and title font (see docs/design/art-style.md).
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
## Low-poly effect shapes: sides of a faceted disc and of a ring, how much
## facets turned toward the light (top left) brighten or darken, and how far
## the polygons are turned so they don't sit square.
const FACET_MIN_SIDES := 5
const FACET_MAX_SIDES := 9
## Mist around the ground, in screen pixels.
const FLOOR_MARGIN := 40.0
## How much ground the floor draws past the area's edge (the castle shows its moat and the land past it).
var floor_margin := FLOOR_MARGIN
const FACET_RING_SIDES := 10.0
## Big rings: about one side per this many pixels of radius, at most this many sides.
const FACET_RING_SPAN := 5.0
const FACET_RING_MAX_SIDES := 40.0
## A zone's floor wash: how strong its rim is (times the shape's alpha) and how faint its middle.
const WASH_RIM := 1.0
const WASH_CENTER := 0.25
const FACET_CONTRAST := 0.22
const FACET_TURN := 0.3
const FACET_LIGHT := Vector2(-0.6, -0.8)
## Each action's effect look: its element (colors) and the shape of its
## projectile, strike or area (see docs/design/art-style.md).
const BuffIcons := preload("res://scripts/game/buff_icons.gd")
const TouchControls := preload("res://scripts/game/touch_controls.gd")
const LOOKS: EffectLooks = preload("res://art/style/effects.tres")
const STUNNED: BuffData = preload("res://data/statuses/stunned.tres")
## Frames an impact burst stays on screen.
## The longest an impact lasts (a big Super's); each impact lasts its rung's ImpactWeight.LIFE_TICKS ("life").
const IMPACT_LIFE := 42
## How much of the painter's swing smear stays under an ImpactFx arc (it only fills between grip and tip).
const SMEAR_UNDER_ARC := 0.0
## A flame's greatest height (px) and how many points each side of it has.
const FLAME_MAX := 30.0
## The quake: fissures, how wide they open at the feet (px), the ticks they take to
## tear out to the edge, dust puffs, rocks thrown up and the ticks a rock flies.
const QUAKE_FISSURES := 7
## Trails behind flying projectiles: the slowest that gets one (px/s), how many
## seconds of flight it shows, its segments, the sparks magic sheds, and how much
## of it steel keeps.
const TRAIL_MIN_SPEED := 200.0
## Rings on the floor: the soft inner band's width (times the ring's) and strength.
const RING_BAND := 6.0
## Light rays of a nova burst.
const NOVA_RAYS := 14
const RING_BAND_ALPHA := 0.16
const TRAIL_SECONDS := 0.18
const TRAIL_STEPS := 6
const TRAIL_SPARKS := 5
const TRAIL_STEEL := 0.6
## Flying projectiles draw this much bigger than their hitbox (review 2026-11-06:
## a fireball was a dot, arrows and knives a few pixels). View only.
const FLYING_SCALE := 1.5
## Body Skills' shared impact: frames it lasts from the first active frame, the
## floor shockwave's reach and the flash's size (review 2026-11-06).
const MELEE_IMPACT_FRAMES := 7
const MELEE_SHOCK_RADIUS := 46.0
const MELEE_FLASH_RADIUS := 20.0
const MELEE_IMPACT_SHAPES := [&"fist", &"palm", &"kick", &"knee", &"crash", &"crescent"]
const BODY_AREA_MIN_RADIUS := 64.0
## The boss mark under every boss: its reach as a share of the boss's body
## radius, its wash's strength, its crown spikes and their length.
const BOSS_MARK_REACH := 1.9
const BOSS_MARK_ALPHA := 0.35
const BOSS_MARK_TEETH := 8
## Champion and Elite soldiers stand on a smaller mark (art review 2026-11-07: ranks
## read only by size): a ring one size out for a Champion, a doubled ring and
## RANK_MARK_TEETH spikes for an Elite.
const RANK_MARK_REACH := 1.75
const RANK_MARK_ALPHA := 0.85
const RANK_MARK_TEETH := 6
const RANK_MARK_TOOTH := 10.0
const RANK_MARK_WIDTH := 3.0
const BOSS_MARK_TOOTH := 14.0
## A mini-boss's crown: its reach (outside the rank mark) and its teeth.
const MINI_BOSS_MARK_REACH := 2.15
const MINI_BOSS_MARK_TEETH := 10
## Steel and stone projectiles get a pale glint ring and an ink rim, so a thrown
## axe or a boulder reads on brown stone (review 2026-11-06).
const STEEL_GLINT_ALPHA := 0.35
## A travelling fissure (Earthsplitter): a kink every FISSURE_STEP px, at most
## FISSURE_SEGMENTS kept behind the head, its half width, sideways jag and side cracks.
const FISSURE_STEP := 14.0
const FISSURE_SEGMENTS := 16
const FISSURE_WIDTH := 9.0
const FISSURE_JAG := 16.0
const FISSURE_BRANCH := 18.0
const QUAKE_FISSURE_WIDTH := 9.0
const QUAKE_TEAR_TICKS := 5.0
const QUAKE_DUST := 12
const QUAKE_ROCKS := 7
const QUAKE_ROCK_TICKS := 16.0
const FLAME_SIDE_STEPS := 6
## A fire strike spreads one flame per this many square px of its radius, up to FLAME_MOST.
const FLAME_AREA_PER := 450.0
const FLAME_MOST := 30
## Every impact also sends a shockwave ring over the floor and chips flying out
## (art revamp 2026-11-06): how far the ring spreads and how many chips.
const IMPACT_RING_REACH := 54.0
## A Perfect parry's burst: ticks it lasts, and how far its rings and rays reach.
const PERFECT_PARRY_LIFE := 28
const PERFECT_PARRY_REACH := 90.0
const BURST_LIFE := 22
## In-world feedback (view side only, the sim never reads it). Ticks a spark
## burst, a Barrier flash and a shattering Barrier stay on screen.
const SPARK_LIFE := 10
const BARRIER_FLASH_LIFE := 10
const BARRIER_BREAK_LIFE := 16
## Gray sparks flying off an armored fighter's hit (violet for Delayed damage
## ticking in): lines per burst, and how far.
const SPARKS_PER_HIT := 6
const SPARK_REACH := 26.0
## The Barrier shell: opacity at an empty and a full Barrier, how far it
## reaches around the body, and the most cracks it can show.
const SHELL_ALPHA_MIN := 0.08
const SHELL_ALPHA_MAX := 0.24
## The shell's fill at its middle, a share of its rim's: the body reads through it.
const SHELL_CENTER := 0.1
const SHELL_REACH := 1.3
const SHELL_MAX_CRACKS := 5
## Screen shake: ticks it lasts at most, pixels at the strongest, and the share
## of a fighter's Health a hit takes to shake at all and to shake the most.
const SHAKE_TICKS := 10
## A boss's blow shakes the screen for a fighter this close (px).
const BOSS_SHAKE_RANGE_PX := 900.0
const SHAKE_PIXELS := 6.0
const SHAKE_MIN_HEALTH_PERCENT := 6
const SHAKE_FULL_HEALTH_PERCENT := 30
## The hard wave's cue: ticks of the red edge pulse, and its opacity.
const HARD_WAVE_TICKS := 90
const HARD_WAVE_ALPHA := 0.35
## How much the HUD is drawn bigger when the screen is held upright: the
## 1280 px view is squeezed into the phone's width, so the text would be tiny.
## A boss's Health bar, at the top of the screen.
const BOSS_BAR := Vector2(560, 20)
## Pixels past the screen's edge over which a fight's sounds fade out.
const HEARING_FADE := 400.0
## Motes rising through a buff's aura.
const AURA_MOTES := 7
## Light rays of a transformation.
const FORM_RAYS := 8
## How much a transformed fighter's body takes on the form's colors (and how
## far that pulses). Lowered from 0.3 when each form got a crown of its own (2026-11-12): the crown
## carries the look, the body keeps its gear's colors.
const FORM_TINT := 0.15
## Boss reworks: how red a ramp's step turns the boss, the ghost look of a raised corpse, the slab Dukar carries.
const RAMP_COLOR := Color(0.95, 0.16, 0.12)
const RAMP_TINT_STEP := 0.05
const RAMP_TINT_MAX := 0.45
const GHOST_COLOR := Color(0.72, 0.6, 1.0)
const GHOST_TINT := 0.85
const GHOST_ALPHA := 0.5
const GATE_BUFF := &"siege_gate"
const RUBBLE_RISE := 20.0
## A blink's puff of ash, the closing ring's fire, the dark of the Veil of Ash and the fire light of an Unbound boss.
## The burning floor: its glow, the grid its flames stand on, its two looks; a flying boss's fade.
const FLOOR_GLOW := 0.2
const FLOOR_STEP := 96.0
const FLOOR_CELLS := Vector2i(8, 6)
const FLOOR_EMBERS := [Color(0.9, 0.22, 0.08), Color(1.0, 0.62, 0.2)]
const FLOOR_FROST := [Color(0.62, 0.82, 1.0), Color(0.92, 0.97, 1.0)]
const FLY_FADE := 0.55
const FLY_FADE_HEIGHT := 150.0
## A rain's drop: how full its warning ring gets, and how high what falls starts.
const RAIN_FILL := 0.3
const RAIN_HEIGHT := 420.0
const BLINK_PUFF := 90.0
## A raised ghost falling into the Ghost Wail.
const SACRIFICE_PUFF := 80.0
const SACRIFICE_COLORS := [Color(0.45, 0.3, 0.75), Color(0.8, 0.7, 1.0)]
## The molt (Skarn): the bar of scales under his Health, the puff of scales a crack throws and how his body glows.
## How big Azrakul's forge anvils are drawn.
const ANVIL_SCALE := 1.35
## The doubles' whisper in the Veil of Ash.
const WHISPER_COLOR := Color(0.92, 0.78, 1.0)
const WHISPER_VOLUME := 0.6
const WHISPER_PITCH := 1.6
## The mossy rim of Murkgut's dry stones.
const DRY_MOSS := Color(0.45, 0.62, 0.25)
const MOLT_SCALE := Vector2(34.0, 12.0)
const MOLT_GAP := 6.0
const MOLT_PUFF := 110.0
const MOLT_COLORS := [Color(0.62, 0.1, 0.06), Color(1.0, 0.62, 0.2)]
const MOLT_TINT_STEP := 0.07
const BLINK_COLORS := [Color(0.55, 0.42, 0.7), Color(0.95, 0.6, 0.95)]
const RING_COLORS := [Color(0.9, 0.2, 0.08), Color(1.0, 0.62, 0.2)]
const RING_FLAMES := 36
const RING_GLOW := 70.0
const VEIL_COLOR := Color(0.05, 0.03, 0.08)
const VEIL_ALPHA := 0.86
const VEIL_CLEAR := 250.0
const UNBOUND_LIGHT := Color(1.0, 0.42, 0.12)
const UNBOUND_ALPHA := 0.14
var _ash_veil: GradientTexture2D
## The move each boss's doubles last whispered (fighter: action serial), so the whisper sounds once a move.
var _whispered := {}
const BLIZZARD_CLEAR := 230.0
var _blizzard_veil: GradientTexture2D
const BLIZZARD_ALPHA := 0.9
const BLIZZARD_COLOR := Color(0.9, 0.95, 1.0)
const GATE_SLAB := Vector2(44.0, 84.0)
const GATE_THICK := 9.0
const GATE_SKEW := 0.7
const GATE_REACH := 58.0
const FORM_TINT_PULSE := 0.06
## Frames a lightning bolt on a hit stays on screen.
const BOLT_LIFE := 12
## Familiar art (tools/gen_familiar_art.py): the model's center in a sheet
## cell, in screen pixels, its file pixels per screen pixel, frames, ticks
## a frame, the radius each look is built for, the halo's size and how much
## of the glow tints the pale model.
const FAMILIAR_CENTER := Vector2(36, 40)
const FAMILIAR_ART_RES := 3.0
const FAMILIAR_FRAMES := 4
const FAMILIAR_FRAME_TICKS := 6
const FAMILIAR_HALO := 1.18
const FAMILIAR_TINT := 0.85
## How much of the Skill's element color a familiar takes over the spirit glow.
const FAMILIAR_ELEMENT := 0.7
const FAMILIAR_RADIUS := {
	&"owl": 14, &"raven": 14, &"phoenix": 18, &"wisp": 12, &"serpent": 14, &"dragon": 26, &"tome": 16,
	&"bear": 24, &"cat": 12, &"fox": 22, &"wolf": 14, &"salamander": 14,
}
## Lasting zones (carpet tiles, planted areas living at least ZONE_MIN_LIFE
## ticks) draw a pool on the floor: its sides, reach (times the radius) and
## rising motes. Orbits draw their path (dashes, spin a tick) and a comet
## tail (radians, steps).
const ZONE_MIN_LIFE := 90
const ZONE_SIDES := 12
const ZONE_REACH := 1.15
const ZONE_MOTES := 3
const ORBIT_PATH_DASHES := 8
const ORBIT_PATH_SPIN := 0.05
const ORBIT_TAIL := 0.9
const ORBIT_TAIL_STEPS := 6
## A party heal's wave and the column of light on whoever it heals, in ticks.
const HEAL_WAVE_LIFE := 30
const HEAL_COLUMN_HEIGHT := 90.0
const FLYING_FAMILIARS: Array[StringName] = [&"owl", &"raven", &"phoenix", &"wisp", &"serpent", &"dragon", &"tome"]
## Frames a strike from the sky (Holy Pillar) stays on screen.
const SKY_STRIKE_LIFE := 16
## Embers of grace drifting up over the arena.
const EMBERS := 36
## Flagstones per grid cell along each side.
const STONES_PER_CELL := 2
## Versus floor: the relief slab's width on screen, how far a patch lightens or darkens it, and the wall foot's shade.
## The plain arena's pillars (depth pass 2026-11-07): how far outside the
## edge they stand, their size, and the reach of their braziers' light.
const PILLAR_GAP := 40.0
const PILLAR_WIDTH := 34.0
const PILLAR_HEIGHT := 150.0
const BRAZIER_HEIGHT := 46.0
## How much lighter than the floor's lightest stone the pillars are.
const PILLAR_LIFT := 0.18
const PILLAR_LIGHT := 210.0
const FLOOR_CELL := 80.0
const FLOOR_PATCH := 0.18
## Versus is a duel: the floor sits back a little so the two fighters read first.
const FLOOR_DARKEN := 0.12
const WALL_SHADE_WIDTH := 26.0
## The Skills bar: 3 slots (2 Specials and the Super) along the
## bottom of the 1280×720 view. Centered in the Training Room, between the
## stick on the left and the touch buttons on the right; in Versus each side
## has its own at its edge.
const SLOT_SIZE := Vector2(80, 56)
const SLOT_GAP := 6.0
## The side of a Skill's icon in its slot.
const SLOT_ICON := 44.0
## Half the height of the diamond drawn in an empty Skill slot.
const EMPTY_GLYPH_R := 11.0
## The side of the status effect and gold icons next to the bars.
const HUD_ICON := 26.0
## The icons of potions and coins on the floor, in pixels.
const PICKUP_POTION_ICON := 34.0
const PICKUP_COIN_ICON := 26.0
const SKILL_BAR_WIDTH := 4 * 80.0 + 3 * 6.0
const RIG: SpriteRig = preload("res://art/human/rig.tres")

var sim: CombatSim
## Whether the fight makes sounds (the tutorial's demos and previews may not).
var play_sounds := true
var show_hitboxes := true
## How far the fighter turns orange in recovery under the timing overlay.
const TIMING_RECOVERY_TINT := 0.45
## Shown in the header: the game only advances on "Step one frame".
var frame_by_frame := false
## The tutorial's plain HUD: no frame data, AI state, tick or controls text
## (the lesson's own panel tells the player what to do).
var plain_hud := false
## For button names in the HUD.
var bindings: InputBindings
## Versus: each side's bindings (null for the AI), for the Skill bars' buttons.
var side_bindings: Array = []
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
var banner_color := STYLE.grace
## Ticks left of the red pulse around the screen (the Arena's hard wave).
var hard_wave_ticks := 0
## The castle courtyard: draws the ground in place of the arena's
## flagstones (called with the floor's canvas), and its props, each
## {"y": its front edge in sim units, "draw": Callable(canvas)}, drawn in
## depth order with the fighters. Empty in the arena.
var floor_drawer: Callable
var props: Array[Dictionary] = []
var _pillars: Array[Dictionary] = []
var _pillars_key := []
## How far past the screen's edge a fighter must stand to be left undrawn (pixels).
const OFF_SCREEN_PX := 520.0
## The courtyard's ground (sim pixels), when it is bigger than the arena: the
## camera scrolls over it. Empty in the arena.
var bounds := Rect2i()
## How far the camera has scrolled, in screen pixels: everything in the world
## is drawn that much to the left and up (see center_on).
var camera := Vector2.ZERO
## Whether the player's HUD (bars, Skills bar, opponent) is drawn.
var show_hud := true
## The one line tips and the first runs' button legend (TipTracker): a scene
## turns them on with `tips.enabled = true`, then `tips.start_run()`.
var tips := TipTracker.new()
## What the run's summary learns from (RunCoach): a scene turns it on with `coach.enabled = true`.
var coach := RunCoach.new()
## What the HUD fighter does with their Super, for its modifiers' quests (SuperTally): a scene turns it on.
var super_tally := SuperTally.new()
## Whether the HUD shows the second fighter's bar (the dungeon has many).
var show_opponent := true
## The dungeon's ground, drawn live every frame in place of the floor texture
## (a dungeon is too big for one): Callable(canvas), culled to the screen by
## the caller.
var live_floor: Callable
## The stack of thin bars over a played fighter's head: the Super gauge once it holds a bar.
var halo_bars := true
## False draws no bar over a head (the Steam store art, tools/steam/store_art.py; view only).
var unit_bars := true
## The fighter the HUD shows (a dungeon party's player).
var hud_fighter := 0
## Co-op party seat names by fighter index (empty without a party): a seated
## player's bar wears the seat color and the name.
var party_names: Array[String] = []
## Whether the camera scrolls up and down too (the dungeon), not only sideways.
var scroll_vertical := false
## How far the camera may look past the ground's top edge, in screen pixels (the
## castle's tall keep wall and its door signs).
var top_margin := 0.0
## How far it may look past the ground's sides and bottom edge (screen pixels): the Open World keeps the
## character clear of the HUD in the corners at the map's edge (2026-11-13, a fighter stood under the minimap).
var side_margin := 0.0
var bottom_margin := 0.0
## How strongly a HUD panel draws while a fighter stands under it (hud_alpha).
const HUD_FADED := 0.3
var _sound_director := SoundDirector.new()
## The fighters (sim indexes) the person at this screen plays: a hit on one thuds in the chest too.
var local_fighters: Array[int] = [0]
var _popups: Array[Dictionary] = []
## The cast bar over a casting fighter's head: size and how far above the head it floats (pixels).
const CAST_BAR_WIDTH := 54.0
const CAST_BAR_HEIGHT := 6.0
const CAST_BAR_RISE := 22.0
## Small lightning bolts on hits (a buff's bonus damage): {pos, age}.
var _bolts: Array[Dictionary] = []
## Familiar sheets by look, loaded on first use (null: no art).
var _familiar_sheets := {}
## Party heals spreading (radius > 0) and the light on each one healed (0).
var _heal_waves: Array[Dictionary] = []
## Strikes from the sky on a spot (projectiles that don't move, e.g. Holy
## Pillar): {pos, colors, age}. Drawn for a while even when they hit at once.
var _sky_strikes: Array[Dictionary] = []
## Impact bursts where hits land, shaped by element: {pos, type, facing, age}.
var _impacts: Array[Dictionary] = []
## The impact ladder's look (impact pass 2026-11-11): bursts by rung, scars, swing arcs, Super gathers.
var _fx := ImpactFx.new(self)
## Skill staging (skill look pass 2026-11-12): strike shapes, cast marks, aftermath decals, the sky moment.
var _stage := SkillStaging.new(self)
## The skill look pass (2026-11-12): archetype colors, shapes sized by rung, the redrawn heads.
var _shapes := SkillShapes.new(self)
## The five restaged Supers (skill look pass 2026-11-12, requirement 7): their named looks' before, peak and after.
var _supers := SuperStages.new(self)
## Swing arcs drawn this frame (ImpactFx.MAX_TRAILS).
var _arcs_drawn := 0
## The fighter drawn lit in a Super beat (-1: none): it skips the pale invulnerability tint so its rim light shows.
var _beat_caster := -1
## Perfect parry bursts: {pos, from, age}.
var _perfect_parries: Array[Dictionary] = []
## Bombs that burst: {pos, radius, age, colors}.
var _bursts: Array[Dictionary] = []
## Frost Beams in flight (BossRules._beam): sim-unit points and the age of the picture.
var _beams: Array[Dictionary] = []
const BEAM_LIFE := 26
## Gray sparks off a hit armor: {pos, facing, age}. Shards of a Barrier that
## broke: {pos, age}. Fighter index -> age of the flash of a Barrier that took a hit.
var _sparks: Array[Dictionary] = []
var _shards: Array[Dictionary] = []
var _barrier_flash := {}
## The Special slots' ready flash (view only): per fighter and slot, whether it was cooling last frame, and the
## frames the flash has left.
var _slot_cooling := {}
var _slot_flash := {}
const SLOT_FLASH_FRAMES := 24
## The additive light of the effects (EffectGlow), a child drawn over the view.
var _glow: EffectGlow
## Its floor half (pools of light under the fighters), drawn behind the view's own drawing.
var _floor_glow: EffectGlow
## Ticks of screen shake left, and the pixels it starts at.
var _shake_ticks := 0
var _shake_pixels := 0.0
## Per fighter: the serial of the last action whose sky strike was added.
var _sky_strike_serials := {}
## The impact ladder (ImpactWeight, 2026-11-11), view only. Per fighter: the rung of the swing it is in now
## (0 when it swings nothing), the rung of its last swing (a projectile outlives its action) and the serial
## of the action those were read from.
var _swing_rung := {}
var _last_rung := {}
var _swing_serial := {}
## The camera punch: ticks left and the percent it started at (springs back over ImpactWeight.PUNCH_TICKS).
var _punch_ticks := 0
var _punch_percent := 0.0
## The Super beat: ticks left, ticks in all, how hard the world dims and whose Super it is (-1: none).
var _beat_ticks := 0
var _beat_total := 0
var _beat_strength := 0.0
var _beat_fighter := -1
## The Super beat's dim: the black it draws over the world (the caster stays lit), at full strength.
const BEAT_DIM_COLOR := Color(0.02, 0.02, 0.05)
## Edge of the dim past the screen, so a shake or a punch never shows its border.
const BEAT_DIM_MARGIN := 240.0
## Radius of the white core flash at a hit before the rung's burst scale.
const FLASH_RADIUS := 20.0
## Combo counter per defender index: {"hits": int, "age": int}. age counts
## frames since the combo ended (0 while it's still going).
var _combos := {}
var _font: Font
var _title_font: Font
var _painter := CharacterPainter.new(RIG)
## Painters for bodies of other sizes (races and units), by size percent.
var _painters := {}
## Per fighter: {"pos": last position, "ticks": ticks spent walking}.
var _walking := {}
## Race motes (dust at footfalls, embers, bone dust, breath), view only: RaceLook's effect fields.
var _race_motes: Array[Dictionary] = []
## Races' looks, for their effects.
const RACE_LOOKS: RaceLooks = preload("res://art/style/races.tres")
## How long a mote lives (ticks), and at most how many at once.
const RACE_MOTE_LIFE := {&"dust": 26, &"embers": 50, &"bone_dust": 34, &"breath": 40}
const RACE_MOTE_CAP := 260
## Ticks between a demon's embers, and between a dragonkin's breaths.
const RACE_EMBER_EVERY := 5
const RACE_BREATH_EVERY := 110
## A footfall shakes the screen only near the player (px).
const RACE_SHAKE_RANGE_PX := 420.0
## A rattling race's shiver: the same beat as CharacterPainter.RACE_RATTLE_EVERY.
const RACE_RATTLE_EVERY := 90
## Per fighter: ticks it has lain dead (view only; the body fades after).
var _dead_ticks := {}
## An enemy's body lies this long after its fall, then fades over the next ticks.
const CORPSE_LINGER_TICKS := 120
const CORPSE_FADE_TICKS := 60
## The floor is drawn once into its own texture (the stones alone were more
## than a thousand draw calls a frame), redrawn only when the screen or the
## arena changes, and shown behind everything else.
var _floor_viewport := SubViewport.new()
var _floor := Node2D.new()
var _floor_sprite := Sprite2D.new()
## The screen size, screen scale and arena the floor was last drawn for.
var _floor_key := []
## The player's corner bars fade while a fighter stands behind them (the top of
## the pit). They are drawn by a second view that only draws the HUD, so its
## `modulate` can fade them: `hud_only` marks that view.
var hud_only := false
## The scene's light (SceneLight), when the scene has one: see light_scene.
var scene_light: SceneLight
## A HUD twin of a lit scene draws everything that is not the world (boss bars, combos, tips, the banner).
var lit_hud := false
## How close the camera is: every pixel of the world is drawn this many times larger (the pipeline review,
## 2026-11-10: fighters were about 100 px tall at 720p). The scrolling scenes use CLOSE_ZOOM; an arena that
## fits the screen stays at 1, or its edges would leave it. The HUD is the twin's then, at its own size.
const CLOSE_ZOOM := 1.15
var zoom := 1.0
var _overlays: Array[Node2D] = []
## The light sources the painters drew last frame (note_light), and the ones being collected now.
var frame_lights: Array = []
var _lights_next: Array = []
var _hud_twin
var _hud_fade := 1.0
const HUD_FADE_ALPHA := 0.25
const HUD_FADE_SPEED := 0.2
## The corner the bars cover, and how far a fighter's body reaches above and
## below its feet and to each side, in screen pixels.
const HUD_COVER := Rect2(10, 10, 440, 125)
## The HUD's Health bar, its text size, and the Barrier
## value's text size and usual place along the Health bar.
const BAR_SIZE := Vector2(240, 18)
const BAR_TEXT_SIZE := 14
const BARRIER_TEXT_SIZE := 13
const BARRIER_TEXT_X := 170.0
## The fight HUD speaks in glyphs (Ricardo's rule: visual language over text): a player's bars are a heart,
## a bolt and a drop, the Super gauge a star, the Barrier a shield and Delayed damage an hourglass.
const BAR_GLYPHS := {"Health": &"health"}
const HUD_GLYPH := 14.0
## A dodge pip's radius.
const PIP_RADIUS := 7.0
const BARRIER_GLYPH_ROOM := 14.0
const HUD_COVER_OPPONENT := Rect2(930, 10, 340, 110)
const BODY_UP := 110.0
const BODY_DOWN := 10.0
const BODY_SIDE := 35.0


func _ready() -> void:
	_font = ThemeDB.fallback_font
	_title_font = STYLE.title_font if STYLE.title_font else _font
	if hud_only:
		# No floor is drawn: the three nodes made with the view would never join
		# the tree and nothing would free them.
		_floor_sprite.free()
		_floor.free()
		_floor_viewport.free()
		return
	_floor_viewport.disable_3d = true
	_floor_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_floor.draw.connect(_draw_floor)
	_floor_viewport.add_child(_floor)
	add_child(_floor_viewport)
	_floor_sprite.centered = false
	_floor_sprite.show_behind_parent = true
	_floor_sprite.texture = _floor_viewport.get_texture()
	add_child(_floor_sprite)
	_floor_glow = EffectGlow.new(self, true)
	add_child(_floor_glow)
	_glow = EffectGlow.new(self)
	add_child(_glow)
	_place_light()


func _process(_delta: float) -> void:
	if hud_only:
		return
	var k := _punch_factor() * _sky_pull()
	position = _shake_offset() + screen_rect(self).size * 0.5 * (1.0 - k)
	scale = Vector2(zoom, zoom) * k
	for node in _overlays:
		if is_instance_valid(node):
			node.scale = Vector2.ONE / (zoom * k)
	_update_hud_fade()
	_update_floor()
	_floor_sprite.position = _floor_rect().position - camera
	queue_redraw()
	if _glow:
		_glow.queue_redraw()
		_floor_glow.queue_redraw()


## Lights the scene (SceneLight): dark at `ambient`, lit by `sources` (the scene's torches), by the
## players and by every effect; `occluders` are the screen rects no light reaches. The HUD moves to
## the HUD twin so it stays bright.
## The plain arena's light (Versus, the Training Room, the Duel Pit, the Tutorial, Survivor
## runs): a dim hall lit by its braziers.
const ARENA_AMBIENT := Color(0.66, 0.66, 0.8)


## The light sits under the effects' glow; a scene lit before the view is ready gets it placed in _ready.
func _place_light() -> void:
	if scene_light == null or _glow == null or scene_light.get_parent() != null:
		return
	add_child(scene_light)
	move_child(scene_light, _glow.get_index())


func light_scene(ambient: Color, sources := Callable(), occluders := Callable()) -> void:
	if hud_only:
		return
	if scene_light == null:
		scene_light = SceneLight.new(self)
		_place_light()
	scene_light.ambient = ambient
	scene_light.sources = sources
	scene_light.occluders = occluders


## A painter drew a light source this frame (a lamp, a fire, a brazier) at `spot` (screen px, where its
## light falls on the floor), `radius` its drawn glow: the scene light makes a pool of it. Only draws
## on the view itself count (a cached floor is drawn elsewhere, with the camera at zero).
func note_light(canvas: CanvasItem, spot: Vector2, radius: float, color: Color) -> void:
	if canvas == self and scene_light != null:
		_lights_next.append({"pos": spot, "radius": radius, "color": Color(color, 1.0), "h": int(spot.x) + _lights_next.size() * 7})


## Whether the HUD is drawn by the twin: the scene is lit (the light would darken it) or zoomed (the zoom
## would scale it).
func _hud_apart() -> bool:
	return _lit() or zoom != 1.0


## Adds a scene's own overlay (its title, minimap, names: drawn in window pixels) over the view. It rides
## the view's shake but not its zoom.
func add_overlay(node: Node2D) -> void:
	add_child(node)
	_overlays.append(node)
	node.scale = Vector2.ONE / zoom


## The part of the world canvas the screen shows, in its own pixels: the screen, or less of it when zoomed.
func view_size() -> Vector2:
	return screen_rect(self).size / zoom


## Where a point of the sim is in the window (to_screen is in the view's own canvas, which a zoom scales):
## for labels and prompts other nodes draw over the view.
func window_pos(p: Vector2i) -> Vector2:
	return to_screen(p) * zoom


## How strongly a HUD panel over `box` (window pixels) should draw: HUD_FADED while a living fighter's body
## is under it, so a minimap never hides a monster or the player (Ricardo 2026-11-13), else 1.
func hud_alpha(box: Rect2) -> float:
	if sim == null:
		return 1.0
	var area := box.grow(24.0)
	for f in sim.fighters:
		if f.health() <= 0:
			continue
		var at := window_pos(f.pos)
		var tall := 110.0 * f.stats.size_percent() / 100.0 * zoom
		var wide := 60.0 * f.stats.size_percent() / 100.0 * zoom
		if area.intersects(Rect2(at - Vector2(wide / 2.0, tall), Vector2(wide, tall + 10.0))):
			return HUD_FADED
	return 1.0


## Whether the scene is lit now: the HUD is then the twin's.
func _lit() -> bool:
	return scene_light != null and scene_light.on()


## The visible screen of a node. A node that has left the tree (a scene is
## changing) has none: the design size stands in, and the engine logs no error.
static func screen_rect(item: CanvasItem) -> Rect2:
	if item.is_inside_tree():
		return item.get_viewport_rect()
	return Rect2(Vector2.ZERO, Vector2(1280, 720))


## The ground in screen pixels with the camera at zero (a little mist around):
## the arena, or the courtyard's bounds. The floor's texture covers this, or
## the screen when that is bigger.
func _floor_rect() -> Rect2:
	var screen := view_size()
	var rect := Rect2(Vector2.ZERO, screen)
	if sim == null:
		return rect
	var u := float(CombatSim.UNITS_PER_PX)
	var area := Rect2(Vector2(-sim.config.arena_half_width, -sim.config.arena_half_height),
		Vector2(sim.config.arena_half_width, sim.config.arena_half_height) * 2.0)
	if bounds.size != Vector2i.ZERO:
		area = Rect2(bounds)
	var world := Rect2(ARENA_CENTER + Vector2(area.position.x, area.position.y * Y_SCALE),
		Vector2(area.size.x, area.size.y * Y_SCALE)).grow(floor_margin)
	return rect.merge(world)


## Scrolls the camera sideways so `pos` (sim units) is in the middle of the
## screen, as far as the ground goes; a ground no wider than the screen stays
## still. (The castle is one screen tall: it never scrolls up or down, unless
## `scroll_vertical` is on, as in the dungeon.)
## `follow` is how much of the way to go (1 = all of it).
func center_on(pos: Vector2i, follow := 1.0) -> void:
	var screen := view_size()
	var rect := _floor_rect()
	var at_x := ARENA_CENTER.x + float(pos.x) / CombatSim.UNITS_PER_PX
	var low := rect.position.x - side_margin
	var high := rect.end.x - screen.x + side_margin
	var target := Vector2(clampf(at_x - screen.x / 2.0, low, high) if high > low else 0.0, 0.0)
	if high <= low and zoom < 1.0:
		# A ground narrower than a pulled back screen sits in its middle.
		target.x = rect.get_center().x - screen.x / 2.0
	if scroll_vertical:
		var at_y := ARENA_CENTER.y + float(pos.y) * Y_SCALE / CombatSim.UNITS_PER_PX
		var top := rect.position.y - top_margin
		var bottom := rect.end.y - screen.y + bottom_margin
		target.y = clampf(at_y - screen.y / 2.0, top, bottom) if bottom > top else 0.0
	camera = camera.lerp(target, follow)


## Redraws the floor's texture when the screen or the arena changed. It is
## drawn at the screen's real resolution, so it stays as sharp as the rest.
func _update_floor() -> void:
	var view := view_size()
	var k := get_viewport().get_final_transform().get_scale().x * zoom
	if live_floor.is_valid():
		_floor_sprite.visible = false
		return
	var key := [view, k, sim.config.arena_half_width, sim.config.arena_half_height, bounds] if sim else []
	if key == _floor_key:
		return
	_floor_key = key
	_floor_sprite.visible = sim != null
	if sim == null or k <= 0.0:
		return
	var rect := _floor_rect()
	_floor_viewport.size = Vector2i((rect.size * k).ceil())
	_floor_viewport.canvas_transform = Transform2D(Vector2(k, 0.0), Vector2(0.0, k), -rect.position * k)
	_floor_sprite.scale = Vector2(1.0 / k, 1.0 / k)
	_floor.queue_redraw()
	_floor_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func clear_popups() -> void:
	_popups.clear()
	_bolts.clear()
	_sky_strikes.clear()
	_impacts.clear()
	_fx.clear()
	_stage.clear()
	_supers.clear()
	_perfect_parries.clear()
	_sparks.clear()
	_shards.clear()
	_barrier_flash.clear()
	_shake_ticks = 0
	_punch_ticks = 0
	_beat_ticks = 0
	_beat_fighter = -1
	_swing_rung.clear()
	_last_rung.clear()
	_swing_serial.clear()
	hard_wave_ticks = 0
	_sky_strike_serials.clear()
	_combos.clear()
	_walking.clear()
	_dead_ticks.clear()
	_painter.forget_fighters()
	for other in _painters.values():
		other.forget_fighters()


## Called after every sim step with that step's events.
## Sounds of events found late (a rollback's replay), without aging anything.
func play_late(events: Array[Dictionary]) -> void:
	_play_sounds(events)


func on_step(events: Array[Dictionary]) -> void:
	_play_sounds(events)
	_painter.step_holds()
	for percent in _painters:
		_painters[percent].step_holds()
	_note_holds(events)
	_track_swings()
	if show_hud and not hud_only:
		tips.observe(sim, hud_fighter, events)
		coach.observe(sim, hud_fighter, events)
		super_tally.observe(sim, hud_fighter, events)
	for p in _popups:
		p.age += 1
	_popups = _popups.filter(func(p): return p.age < POPUP_LIFE)
	for b in _bolts:
		b.age += 1
	_bolts = _bolts.filter(func(b): return b.age < BOLT_LIFE)
	for st in _sky_strikes:
		st.age += 1
	_sky_strikes = _sky_strikes.filter(func(st): return st.age < SKY_STRIKE_LIFE)
	if _glow:
		_glow.step()
	for m in _race_motes:
		m.age += 1
	_race_motes = _race_motes.filter(func(m): return m.age < RACE_MOTE_LIFE[m.kind])
	for im in _impacts:
		im.age += 1
	_impacts = _impacts.filter(func(im): return im.age < impact_life(im))
	_fx.step(sim)
	_stage.step(sim, events)
	_supers.step(sim, events)
	for pp in _perfect_parries:
		pp.age += 1
	_perfect_parries = _perfect_parries.filter(func(pp): return pp.age < PERFECT_PARRY_LIFE)
	for hw in _heal_waves:
		hw.age += 1
	_heal_waves = _heal_waves.filter(func(hw): return hw.age < HEAL_WAVE_LIFE)
	for bu in _bursts:
		bu.age += 1
	_bursts = _bursts.filter(func(bu): return bu.age < BURST_LIFE)
	for bm in _beams:
		bm.age += 1
	_beams = _beams.filter(func(bm): return bm.age < BEAM_LIFE)
	for sp in _sparks:
		sp.age += 1
	_sparks = _sparks.filter(func(sp): return sp.age < SPARK_LIFE)
	for sh in _shards:
		sh.age += 1
	_shards = _shards.filter(func(sh): return sh.age < BARRIER_BREAK_LIFE)
	for k in _barrier_flash.keys():
		_barrier_flash[k] += 1
		if _barrier_flash[k] >= BARRIER_FLASH_LIFE:
			_barrier_flash.erase(k)
	_boss_strikes()
	_shake_ticks = maxi(_shake_ticks - 1, 0)
	_punch_ticks = maxi(_punch_ticks - 1, 0)
	_beat_ticks = maxi(_beat_ticks - 1, 0)
	if _beat_ticks == 0:
		_beat_fighter = -1
	hard_wave_ticks = maxi(hard_wave_ticks - 1, 0)
	for i in sim.fighters.size():
		var f := sim.fighters[i]
		var proj := f.action.projectile if f.status == FighterState.Status.ACTION else null
		if (proj and proj.speed == 0 and proj.burst_radius == 0 and f.action_tick > f.action.startup
				and _sky_strike_serials.get(i, -1) != f.action_serial and not _supers.hides_projectile(f.action)):
			_sky_strike_serials[i] = f.action_serial
			var spot := f.pos + Facing.VECTORS[f.facing] * CombatSim.spawn_distance_of(f.stats, proj) * CombatSim.UNITS_PER_PX / Facing.SCALE
			_sky_strikes.append({"pos": spot, "radius": float(proj.radius), "age": 0,
				"colors": SkillShapes.colors_of(f.action, f.stats), "shape": LOOKS.projectile_shape(f.action.id, 0),
				"rung": SkillShapes.size_rung(f.action, f.stats)})
	for i in sim.fighters.size():
		var f := sim.fighters[i]
		var w: Dictionary = _walking.get(i, {"pos": f.pos, "ticks": 0})
		var walking: bool = f.status == FighterState.Status.FREE and f.pos != w.pos
		w.ticks = w.ticks + 1 if walking else 0
		w.pos = f.pos
		_walking[i] = w
	_race_effects()
	for i in sim.fighters.size():
		if sim.fighters[i].lies_dead():
			_dead_ticks[i] = _dead_ticks.get(i, 0) + 1
		else:
			_dead_ticks.erase(i)
	for i in sim.fighters.size():
		var hits := sim.fighters[i].combo_hits
		# A defeated fighter keeps its last count; that isn't a combo going on.
		if sim.fighters[i].status == FighterState.Status.KO:
			hits = 0
		if hits >= 2:
			_combos[i] = {"hits": hits, "age": 0}
		elif _combos.has(i):
			_combos[i].age += 1
			if _combos[i].age >= COMBO_LINGER:
				_combos.erase(i)
	for e in events:
		if e.type == "heal_wave":
			_heal_waves.append({"pos": e.pos, "radius": float(e.radius), "age": 0, "colors": _effect_colors(e.action)})
		elif e.type == "heal" and e.has("healer"):
			_heal_waves.append({"pos": sim.fighters[e.target].pos, "radius": 0.0, "age": 0,
				"colors": STYLE.type_colors(&"holy")})
		if e.type == "beam":
			_beams.append({"points": e.points, "age": 0})
		if e.type == "burst" and not _supers.hides_id(e.get("action", &"")):
			_bursts.append({"pos": e.pos, "radius": float(e.radius), "age": 0, "colors": _effect_colors(e.action)})
		elif e.type == "blink":
			_bursts.append({"pos": e.from, "radius": BLINK_PUFF, "age": 0, "colors": BLINK_COLORS})
			_bursts.append({"pos": e.to, "radius": BLINK_PUFF * 0.6, "age": 0, "colors": BLINK_COLORS})
		elif e.type == "molt":
			_bursts.append({"pos": sim.fighters[e.target].pos, "radius": MOLT_PUFF, "age": 0, "colors": MOLT_COLORS})
		elif e.type == "sacrifice":
			# A raised ghost falls into the Wail: a puff where it stood, a smaller one on the shaman.
			_bursts.append({"pos": e.pos, "radius": SACRIFICE_PUFF, "age": 0, "colors": SACRIFICE_COLORS})
			_bursts.append({"pos": e.to, "radius": SACRIFICE_PUFF * 0.5, "age": 0, "colors": SACRIFICE_COLORS})
		elif e.type == "summon" and not e.has("at"):
			var caller: FighterState = sim.fighters[e.fighter]
			_popups.append(_popup(caller.action.display_name.to_upper(), caller.pos, STYLE.grace))
			# A boss calling soldiers is a dungeon's hard wave.
			if caller.stats.is_boss():
				hard_wave_ticks = HARD_WAVE_TICKS
		# Some events have no target (a dash attack starting).
		if not e.has("target"):
			continue
		var target: FighterState = sim.fighters[e.target]
		match e.type:
			"hit":
				_popups.append(_popup("-%d" % e.damage, target.pos, STYLE.bone))
				var attacker: FighterState = sim.fighters[e.attacker]
				var hit_rung := ImpactWeight.rung_of_event(sim, e, int(_last_rung.get(e.attacker, 0)))
				var hit_type := LOOKS.element(e.get("action", &""))
				# A multi-hit move's full burst and scar play on its first hit on a target only.
				var look_rung := _fx.look_rung(sim, e, attacker, hit_rung)
				# A staged Skill's stage owns the peak: its hits burst smaller, in the Skill's own colours.
				var staged := SuperStages.owns_id(e.get("action", &""))
				var colors := _hit_colors(attacker, hit_type, hit_rung)
				if staged and attacker.action != null and attacker.action.id == e.get("action", &""):
					colors = SkillShapes.colors_of(attacker.action, attacker.stats)
				_impacts.append({"pos": target.pos, "type": hit_type, "facing": attacker.facing, "age": 0,
					"big": e.damage >= 18, "rung": look_rung, "life": ImpactWeight.life_ticks(look_rung),
					"seed": (sim.tick + int(e.target) * 31) % 997, "colors": colors, "staged": staged})
				_fx.cap_impacts(_impacts)
				_fx.add_scar(target.pos, hit_type, look_rung, attacker.facing)
				# The one hit sells it by the rung (CharacterPainter.note_hit, rig.victim_*).
				_painter_of(target).note_hit(target, hit_rung)
				if e.attacker == hud_fighter:
					_punch(hit_rung)
				if _glow:
					_glow.hit_flash[e.target] = 0
				if e.get("lightning", false):
					_bolts.append({"pos": target.pos, "age": 0})
				_hit_feedback(e, target, attacker)
			"thorns":
				# Thorns attributes: briars burst round whoever hit the wearer, and take the damage.
				var struck: FighterState = sim.fighters[e.attacker]
				_popups.append(_popup("-%d" % e.damage, struck.pos, STYLE.type_colors(&"nature")[1]))
				_impacts.append({"pos": struck.pos, "type": &"thorns", "facing": struck.facing, "age": 0, "big": false})
			"hazard":
				_popups.append(_popup("-%d" % e.damage, target.pos, STYLE.health))
			"parry":
				var perfect: bool = e.get("perfect", false)
				var label := "PERFECT" if perfect else "PARRY"
				if perfect and target.perfect_streak > 1:
					label = "PERFECT x%d" % target.perfect_streak
				_popups.append(_popup(label, target.pos, STYLE.parry_aura if perfect else STYLE.parry))
				if perfect:
					_perfect_parries.append({"pos": target.pos, "from": sim.fighters[e.attacker].pos, "age": 0})
					_shake(int(SHAKE_FULL_HEALTH_PERCENT))
			"deflect":
				_popups.append(_popup("DEFLECT", sim.fighters[e.attacker].pos, STYLE.parry))
			"block":
				_popups.append(_popup("BLOCK", target.pos, STYLE.tint_blockstun))
			"evade":
				var text := "DODGED"
				if target.parry_immunity_ticks > 0:
					text = "IMMUNE"
				elif target.in_invulnerable_frames():
					text = "INVULNERABLE"
				_popups.append(_popup(text, target.pos, STYLE.bone))
			"interrupted":
				_popups.append(_popup("INTERRUPTED", target.pos, STYLE.grace))
			"ko":
				_popups.append(_popup("KO", target.pos, STYLE.grace))
			"dot":
				_popups.append(_popup("-%d" % e.damage, target.pos, _status_colors_by_id(e.status)[1]))
			"stagger":
				_popups.append(_popup("-%d" % e.damage, target.pos, STYLE.staggered.lightened(0.3)))
				_sparks.append({"pos": target.pos, "facing": target.facing, "age": 0, "color": STYLE.staggered.lightened(0.5)})
			"status":
				# A target that fell the same frame has lost its status already.
				var status_name := target.status_effect.display_name if target.status_effect and target.status_effect.id == e.status else String(e.status).capitalize()
				_popups.append(_popup(status_name.to_upper(), target.pos, _status_colors_by_id(e.status)[1]))
			"heal":
				_popups.append(_popup("+%d" % e.amount, target.pos, STYLE.type_colors(&"holy")[1]))
			"pickup":
				# Coins only sound and count in the gold total, see _draw_hud.
				if e.kind == &"recall":
					_popups.append(_popup("READY", target.pos, STYLE.mana.lightened(0.35)))
				elif e.kind != &"gold":
					_popups.append(_popup("+%d" % e.amount, target.pos,
						(STYLE.health if e.kind == &"health" else STYLE.mana).lightened(0.35)))


## What a hit looks like on the one hit: sparks off its armor, its Barrier
## flashing or shattering, and a shake of the screen when it is a heavy blow
## on a fighter the camera follows. Reads the sim, never changes it.
func _hit_feedback(e: Dictionary, target: FighterState, attacker: FighterState) -> void:
	var index: int = e.target
	if e.get("barrier", 0) > 0:
		_barrier_flash[index] = 0
		if target.barrier() <= 0:
			_shards.append({"pos": target.pos, "age": 0})
	elif e.damage > 0 and target.stats.total_defense(sim.rules) > 0:
		_sparks.append({"pos": target.pos, "facing": attacker.facing, "age": 0})
	# The followed fighter's own blows shake by their rung (a Super into a big boss is the strongest), the
	# blows it takes by the share of its Health they took.
	if e.attacker == hud_fighter:
		var r := ImpactWeight.rung_of_event(sim, e, int(_last_rung.get(e.attacker, 0)))
		_shake_by(ImpactWeight.shake_pixels(r, ViewSettings.reduced_effects_on()), ImpactWeight.shake_ticks(r))
	elif index == hud_fighter:
		_shake(100 * int(e.damage) / maxi(target.max_health(), 1))


## A boss's blow lands: dust and chips fly where it strikes and the ground shakes,
## whether or not it hits anyone (art pass 2026-11-07). View only.
func _boss_strikes() -> void:
	for i in sim.fighters.size():
		var f := sim.fighters[i]
		if f.status != FighterState.Status.ACTION or not BossRules.is_boss(f) or f.action == null:
			continue
		if f.action_tick != f.action.startup or f.action.kind in [ActionData.Kind.DODGE, ActionData.Kind.BLOCK]:
			continue
		if f.action.projectile != null and f.action.reach <= 0:
			continue
		var px := f.stats.radius() + f.stats.scaled(f.action.reach)
		var spot := f.pos + Facing.VECTORS[f.facing] * px * CombatSim.UNITS_PER_PX / Facing.SCALE
		_impacts.append({"pos": spot, "type": &"blunt", "facing": f.facing, "age": 0, "big": true,
			"scale": clampf(f.stats.size_percent() / 100.0, 1.0, 3.0)})
		if hud_fighter >= 0 and hud_fighter < sim.fighters.size():
			var d := (sim.fighters[hud_fighter].pos - f.pos).length() / CombatSim.UNITS_PER_PX
			if d < BOSS_SHAKE_RANGE_PX:
				_shake(_painter.rig.boss_slam_shake_share)


## The races' own effects this tick (art only, RaceLook): dust at each footfall
## (and a small shake near the player for the heavy ones), a demon's embers, a
## skeleton's bone dust when it rattles, a dragonkin's breath. Off with Reduced effects.
func _race_effects() -> void:
	if ViewSettings.reduced_effects_on():
		return
	var foot_every := RIG.walk_frame_ticks * 2
	for i in sim.fighters.size():
		var f := sim.fighters[i]
		if f.status == FighterState.Status.KO or f.dormant:
			continue
		var look := RACE_LOOKS.look_of(f.stats.race)
		if look == null:
			continue
		var size := clampf(f.stats.size_percent() / 100.0, 0.7, 2.0)
		var walk_ticks: int = _walking.get(i, {}).get("ticks", 0)
		var footfall := walk_ticks > 0 and walk_ticks % foot_every == 0
		if footfall and look.footfall_dust > 0.0:
			_add_mote(&"dust", f.pos, i, look.footfall_dust * size, STYLE.stone_light)
			if look.footfall_shake > 0.0 and hud_fighter >= 0 and hud_fighter < sim.fighters.size() and hud_fighter != i \
					and ViewSettings.shake_enabled():
				var d := (sim.fighters[hud_fighter].pos - f.pos).length() / CombatSim.UNITS_PER_PX
				if d < RACE_SHAKE_RANGE_PX and look.footfall_shake >= _shake_pixels * float(_shake_ticks) / SHAKE_TICKS:
					_shake_pixels = look.footfall_shake
					_shake_ticks = SHAKE_TICKS / 2
		match look.motes:
			"embers":
				if (sim.tick + i) % RACE_EMBER_EVERY == 0:
					_add_mote(&"embers", f.pos, i, size, look.mote_color)
			"bone_dust":
				var rattle := f.status == FighterState.Status.FREE and walk_ticks == 0 and sim.tick % RACE_RATTLE_EVERY == 0
				if rattle or footfall:
					_add_mote(&"bone_dust", f.pos, i, size, look.mote_color)
			"breath":
				if (sim.tick + i * 37) % RACE_BREATH_EVERY == 0:
					var m := _add_mote(&"breath", f.pos, i, size, look.mote_color)
					m["facing"] = f.facing


func _add_mote(kind: StringName, pos: Vector2i, who: int, size: float, color: Color) -> Dictionary:
	var m := {"kind": kind, "pos": pos, "age": 0, "seed": sim.tick * 7 + who * 13, "size": size, "color": color}
	if _race_motes.size() < RACE_MOTE_CAP:
		_race_motes.append(m)
	return m


func _draw_race_motes() -> void:
	var head := _painter.head_top()
	for m in _race_motes:
		var ground := to_screen(m.pos)
		var t := float(m.age) / float(RACE_MOTE_LIFE[m.kind])
		var fade := 1.0 - t
		var seed: int = m.seed
		var size: float = m.size
		var color: Color = m.color
		match m.kind:
			&"dust":
				# Two or three soft puffs rolling out from the feet.
				for k in 3:
					var side := -1.0 if k == 0 else (1.0 if k == 1 else 0.0)
					var at := ground + Vector2(side * (8.0 + 22.0 * t) * size, -3.0 - 6.0 * t)
					_facet(at, (5.0 + 9.0 * t) * size, Color(color, 0.45 * fade * fade))
			&"embers":
				# A spark rising from the body, drifting and fading.
				var x := (_hash(seed, 3) - 0.5) * 30.0 * size + sin(m.age * 0.2 + seed) * 4.0
				var at := ground + Vector2(x, -head * (0.3 + 0.5 * _hash(seed, 5)) * size - 40.0 * t)
				_facet(at, 2.5 * (1.0 - 0.5 * t), Color(color, fade))
				_facet(at, 5.0 * (1.0 - 0.5 * t), Color(color, 0.25 * fade))
			&"bone_dust":
				# Pale chips falling from the bones, and a faint puff at the feet.
				for k in 4:
					var x := (_hash(seed, k) - 0.5) * 36.0 * size
					var at := ground + Vector2(x, -head * 0.6 * size * (1.0 - t) - 2.0)
					_facet(at, 1.8, Color(color, 0.9 * fade))
				_facet(ground + Vector2(0, -2), (6.0 + 10.0 * t) * size, Color(color, 0.18 * fade))
			&"breath":
				# A pale puff from the head drifting the way it faces.
				var dir := Vector2(Facing.VECTORS[m.get("facing", 2)]) / Facing.SCALE
				var at := ground + Vector2(0, -head * 0.88 * size) + Vector2(dir.x, dir.y * Y_SCALE) * (12.0 + 26.0 * t) * size \
					+ Vector2(0, -8.0 * t)
				_facet(at, (3.0 + 8.0 * t) * size, Color(color, 0.4 * fade))


## Shakes the screen for a hit that took `share` percent of a fighter's Health.
func _shake(share: int) -> void:
	if share < SHAKE_MIN_HEALTH_PERCENT or not ViewSettings.shake_enabled():
		return
	var span := maxf(SHAKE_FULL_HEALTH_PERCENT - SHAKE_MIN_HEALTH_PERCENT, 1.0)
	var strength := clampf((share - SHAKE_MIN_HEALTH_PERCENT) / span, 0.25, 1.0)
	if strength * SHAKE_PIXELS >= _shake_pixels * float(_shake_ticks) / SHAKE_TICKS:
		_shake_pixels = strength * SHAKE_PIXELS
		_shake_ticks = SHAKE_TICKS


## Shakes the screen `pixels` hard for `ticks` (a rung's shake), unless it would shorten a bigger one or
## the shake is off. The offset shrinks over SHAKE_TICKS, so a longer shake is capped to it.
func _shake_by(pixels: float, ticks: int) -> void:
	if pixels <= 0.0 or ticks <= 0 or not ViewSettings.shake_enabled():
		return
	var live := _shake_pixels * float(_shake_ticks) / SHAKE_TICKS
	if pixels * minf(float(ticks) / SHAKE_TICKS, 1.0) >= live:
		_shake_pixels = pixels
		_shake_ticks = clampi(ticks, 1, SHAKE_TICKS)


## Reads each fighter's swing once a step: its rung while it swings, the rung it last swung, and the start
## of a Super of the followed fighter (the Super beat).
func _track_swings() -> void:
	if sim == null:
		return
	for i in sim.fighters.size():
		var f := sim.fighters[i]
		if f.status != FighterState.Status.ACTION or f.action == null:
			_swing_rung[i] = 0
			continue
		var r := ImpactWeight.rung(f.action)
		_swing_rung[i] = r
		if _swing_serial.get(i, -1) == f.action_serial:
			continue
		_swing_serial[i] = f.action_serial
		if f.action.kind in [ActionData.Kind.DODGE, ActionData.Kind.BLOCK]:
			continue
		_last_rung[i] = r
		if i == hud_fighter and f.action.super_cost > 0 and f.action.is_gauge_move:
			_start_beat(i, r)


## The Super beat begins: the world dims for the rung's ticks with the caster left lit. Nothing with
## Reduced effects, and other fighters' Supers never dim.
func _start_beat(caster: int, r: int) -> void:
	var strength := ImpactWeight.dim_strength(r, ViewSettings.reduced_effects_on())
	var ticks := ImpactWeight.dim_ticks(r)
	if strength <= 0.0 or ticks <= 0:
		return
	_beat_strength = strength
	_beat_total = ticks
	_beat_ticks = ticks
	_beat_fighter = caster


## A blow of the followed fighter punches the camera in (rung 4 and 5), springing back over PUNCH_TICKS.
func _punch(r: int) -> void:
	var percent := ImpactWeight.punch_percent(r, ViewSettings.reduced_effects_on())
	if percent > 0.0 and percent >= _punch_percent * float(_punch_ticks) / ImpactWeight.PUNCH_TICKS:
		_punch_percent = percent
		_punch_ticks = ImpactWeight.PUNCH_TICKS


## How much the camera punch scales the world now (1.0: none). It only rides a view whose HUD is apart
## (lit or zoomed), so the HUD never scales with it.
func _punch_factor() -> float:
	if _punch_ticks <= 0 or not _hud_apart() or _hud_twin == null:
		return 1.0
	var t := 1.0 - float(_punch_ticks) / ImpactWeight.PUNCH_TICKS
	return 1.0 + _punch_percent / 100.0 * (1.0 - t) * (1.0 - t)


## How much a big Super's sky moment pulls the camera out (1.0: none), on the same terms as the punch.
func _sky_pull() -> float:
	if not _hud_apart() or _hud_twin == null:
		return 1.0
	return _stage.pull_factor()


## The rung of the swing a fighter is in right now (1 to 5), 0 when it swings nothing. For the effects.
func swing_rung(fighter: int) -> int:
	return int(_swing_rung.get(fighter, 0))


## Whether a Super beat is on, whose it is (-1: none) and how far it is, 0 to 1.
func super_beat_active() -> bool:
	return _beat_ticks > 0


func super_beat_fighter() -> int:
	return _beat_fighter


func super_beat_progress() -> float:
	if _beat_ticks <= 0 or _beat_total <= 0:
		return 0.0
	return 1.0 - float(_beat_ticks) / _beat_total


## How dark the Super beat makes the world now (0 to the beat's strength): in fast, held, out fast.
func super_beat_dim() -> float:
	if _beat_ticks <= 0:
		return 0.0
	var p := super_beat_progress()
	return _beat_strength * clampf(minf(p * 5.0, (1.0 - p) * 3.0), 0.0, 1.0)


## Where the shake moves the picture this frame: shrinking with the ticks
## left, flipping every tick.
func _shake_offset() -> Vector2:
	if _shake_ticks <= 0 or sim == null:
		return Vector2.ZERO
	var amp := _shake_pixels * float(_shake_ticks) / SHAKE_TICKS
	return Vector2(amp if sim.tick % 2 == 0 else -amp, amp * (0.5 if sim.tick % 3 == 0 else -0.5))


## The sounds of this step (what the sim did is only read, see SoundDirector).
## Fighters off screen are quieter, so a crowded Online courtyard stays calm.
func _play_sounds(events: Array[Dictionary]) -> void:
	if not play_sounds or sim == null or not is_inside_tree():
		return
	_sound_director.local_fighters = local_fighters
	if _fight_on(events):
		SoundPlayer.fighting()
	for cue in _sound_director.cues(sim, events):
		# A long wind-up (a boss's heavy blow): the music steps back until it lands.
		if cue.sound in DIP_WINDUPS:
			SoundPlayer.dip(SoundDirector.WINDUP_LENGTHS[cue.sound] / 60.0)
		if cue.has("dip"):
			SoundPlayer.dip(cue.dip)
		SoundPlayer.sfx(cue.sound, cue.volume * _hearing(cue.pos), cue.pitch, cue.get("delay_ms", 0), cue.get("from_ms", 0))


## Whether a fight is on this step, for the music (SoundPlayer.fighting): a blow landed, was blocked or
## parried, or a soldier or boss within FIGHT_NEAR pixels of a player you play is attacking.
const DIP_WINDUPS: Array[StringName] = [&"windup_m", &"windup_l"]
const FIGHT_NEAR := 640
const FIGHT_EVENTS := ["hit", "block", "parry", "deflect", "evade"]


func _fight_on(events: Array[Dictionary]) -> bool:
	for e in events:
		if e.get("type", "") in FIGHT_EVENTS:
			return true
	var near := FIGHT_NEAR * CombatSim.UNITS_PER_PX
	for f in sim.fighters:
		if f.stats.unit == null or f.status != FighterState.Status.ACTION:
			continue
		for i in local_fighters:
			if i < sim.fighters.size() and absi(f.pos.x - sim.fighters[i].pos.x) + absi(f.pos.y - sim.fighters[i].pos.y) < near:
				return true
	return false


## 1 on screen, fading to 0 over HEARING_FADE pixels beyond its edge.
func _hearing(pos: Vector2i) -> float:
	var p := to_screen(pos)
	var screen := view_size()
	var beyond := maxf(maxf(-p.x, p.x - screen.x), maxf(-p.y, p.y - screen.y))
	return clampf(1.0 - maxf(beyond, 0.0) / HEARING_FADE, 0.0, 1.0)


func _popup(text: String, pos: Vector2i, color: Color) -> Dictionary:
	return {"text": text, "pos": pos, "color": color, "age": 0}


## Whether a fighter stands so far past the screen that nothing of it (its
## body, telegraph or effects) shows: a dungeon holds dozens, most far away.
func _far_off_screen(f: FighterState) -> bool:
	var at := to_screen(f.pos)
	var size := view_size()
	return at.x < -OFF_SCREEN_PX or at.x > size.x + OFF_SCREEN_PX or at.y < -OFF_SCREEN_PX or at.y > size.y + OFF_SCREEN_PX


func to_screen(p: Vector2i) -> Vector2:
	return ARENA_CENTER + Vector2(p.x, p.y * Y_SCALE) / CombatSim.UNITS_PER_PX - camera


func _draw() -> void:
	if sim == null:
		return
	if hud_only:
		if lit_hud:
			_draw_boss_bars()
		if versus_names.is_empty():
			_draw_hud()
		else:
			_draw_versus_hud()
		if lit_hud:
			_draw_over_hud()
		return
	frame_lights = _lights_next
	_lights_next = []
	if live_floor.is_valid():
		live_floor.call(self)
	else:
		_draw_embers(view_size())
	_draw_ground_zones()
	_draw_painted_attacks()
	_draw_boss_rework_floor()
	_fx.draw_scars()
	_shapes.draw_marks()
	_supers.draw_after_floor()
	_supers.draw_floor()
	_arcs_drawn = 0
	# Fighters and props, back to front: [y, fighter index or -1 - prop index].
	var order := []
	for i in sim.fighters.size():
		order.append([sim.fighters[i].pos.y, i])
	var standing := props if not props.is_empty() or live_floor.is_valid() or floor_drawer.is_valid() else _arena_pillars()
	var warm := _floor_braziers()
	if not warm.is_empty():
		standing = standing + warm
	# Skill stages' standing parts sort with the fighters by their foot (SkillStage.stand).
	var stage_stands := _supers.collect_standing()
	if not stage_stands.is_empty():
		standing = standing + stage_stands
	for k in standing.size():
		order.append([standing[k].y, -1 - k])
	order.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] > b[1]))
	# The Super beat dims everything but the caster, who is drawn after the dim (with its stage's standing
	# parts, in depth order round it).
	var dim := super_beat_dim()
	var caster := _beat_fighter if dim > 0.0 and _beat_fighter < sim.fighters.size() else -1
	var caster_stands := []
	for entry in order:
		if entry[1] >= 0 and entry[1] == caster:
			continue
		if entry[1] < 0 and caster >= 0 and int(standing[-1 - entry[1]].get("owner", -1)) == caster:
			caster_stands.append(standing[-1 - entry[1]])
			continue
		if entry[1] >= 0:
			if scroll_vertical and _far_off_screen(sim.fighters[entry[1]]):
				continue
			_draw_fighter(entry[1], sim.fighters[entry[1]])
			if halo_bars and show_hud and (entry[1] == hud_fighter or entry[1] < versus_names.size()):
				_draw_halo(sim.fighters[entry[1]])
		else:
			standing[-1 - entry[1]].draw.call(self)
	if dim > 0.0:
		draw_rect(Rect2(Vector2(-BEAT_DIM_MARGIN, -BEAT_DIM_MARGIN), view_size() + Vector2(BEAT_DIM_MARGIN, BEAT_DIM_MARGIN) * 2.0),
			Color(BEAT_DIM_COLOR, dim))
	_stage.draw_sky_wash(Rect2(Vector2(-BEAT_DIM_MARGIN, -BEAT_DIM_MARGIN), view_size() + Vector2(BEAT_DIM_MARGIN, BEAT_DIM_MARGIN) * 2.0))
	if dim > 0.0:
		if caster >= 0:
			# The caster stands lit in its Super's element over the dimmed world.
			var cf := sim.fighters[caster]
			var beat_colors: Array = SkillShapes.colors_of(cf.action, cf.stats) if cf.action else STYLE.type_colors(&"blunt")
			for st in caster_stands:
				if st.y < cf.pos.y:
					st.draw.call(self)
			_beat_caster = caster
			_fx.with_beat_rim(_painter_of(cf), beat_colors, func(): _draw_fighter(caster, cf))
			_beat_caster = -1
			for st in caster_stands:
				if st.y >= cf.pos.y:
					st.draw.call(self)
	_draw_pickups()
	_draw_projectiles()
	_draw_bursts()
	_draw_beams()
	_draw_heal_waves()
	_draw_cast_indicators()
	_draw_sky_strikes()
	_draw_race_motes()
	_draw_impacts()
	_fx.draw_releases()
	_supers.draw_air()
	_draw_perfect_parries()
	_draw_sparks()
	_draw_shards()
	_draw_bolts()
	_draw_popups()
	_draw_blizzard()
	_draw_veils()
	_draw_whispers()
	var lit := _hud_apart() and _hud_twin != null
	if show_hud and not lit:
		_draw_boss_bars()
	if not show_hud:
		pass
	elif versus_names.is_empty():
		if not ((plain_hud or lit) and _hud_twin):
			_draw_hud()
	elif not lit:
		_draw_versus_hud()
	if not lit:
		_draw_over_hud()


## What lies over the HUD: the combo counters, the hard wave's frame, tips, the legend and the banner.
func _draw_over_hud() -> void:
	_draw_combos()
	_draw_hard_wave()
	if show_hud:
		tips.draw(self, _font, STYLE)
		_draw_legend()
	if banner != "":
		var size := 72
		var width := _title_font.get_string_size(banner, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		_title(Vector2(640 - width / 2, 330), banner, size, banner_color)


## Worn flagstones lit by grace from the center, a ritual circle at the
## middle and mist closing in at the edges. Drawn on `_floor` (see
## _update_floor), not every frame.
## The Versus floor's lane: how many rows each side of the middle, and its floor style; the
## contact shade under a pillar (radius in widths, opacity).
const FLOOR_LANE_HALF_ROWS := 2
const FLOOR_LANE_STYLE := &"slab"
const PILLAR_FOOT_SHADE := Vector2(1.1, 0.45)
## The fighting platform (ground depth, 2026-11-10, view only): the lane's plates stand a
## step above the flagstones round them, this many cells in from the arena's sides, with a
## front face toward the camera. The step's height in screen pixels, how much lighter the
## raised plates are and how much darker their front face. No platform in an arena narrower
## than PLATFORM_MIN_CELLS, or with Reduced effects.
const PLATFORM_INSET := 2
const PLATFORM_HEIGHT := 14.0
const PLATFORM_TINT := 0.08
const PLATFORM_FACE_DARK := 0.22
const PLATFORM_MIN_CELLS := 8


## The fighting platform's cells (columns and rows of the floor's grid) in an arena of `nx`
## by `ny` cells: an empty rectangle when there is none.
static func platform_cells(nx: int, ny: int) -> Rect2i:
	if nx < PLATFORM_MIN_CELLS or ny < FLOOR_LANE_HALF_ROWS * 2 + 3:
		return Rect2i()
	return Rect2i(PLATFORM_INSET, ny / 2 - FLOOR_LANE_HALF_ROWS, nx - PLATFORM_INSET * 2, FLOOR_LANE_HALF_ROWS * 2 + 1)


func _draw_floor() -> void:
	if sim == null:
		return
	# The floor is drawn with the camera at zero and moved as a whole.
	var scrolled := camera
	camera = Vector2.ZERO
	_floor.draw_rect(_floor_rect(), STYLE.void_color)
	if floor_drawer.is_valid():
		floor_drawer.call(_floor)
		camera = scrolled
		return
	camera = scrolled
	var hw := sim.config.arena_half_width
	var hh := sim.config.arena_half_height
	var u := CombatSim.UNITS_PER_PX
	var stones := [STYLE.stone_dark, STYLE.stone, STYLE.stone_light]
	# Relief flagstones, the same ones the dungeons use, each a lit slab with
	# a bevel, in big soft patches of lighter and darker stone.
	var tl := to_screen(Vector2i(-hw, -hh) * u)
	var br := to_screen(Vector2i(hw, hh) * u)
	var cell := FLOOR_CELL
	var cy := cell * Y_SCALE
	var ny := ceili((br.y - tl.y) / cy)
	var nx := ceili((br.x - tl.x) / cell)
	var platform := Rect2i() if ViewSettings.reduced_effects_on() else platform_cells(nx, ny)
	var faces := {}
	for j in ny:
		for i in nx:
			var rect := Rect2(tl + Vector2(i * cell, j * cy), Vector2(cell, cy)).intersection(Rect2(tl, br - tl))
			var part := Vector2(rect.size.x / cell, rect.size.y / cy)
			var base: Color = stones[absi(i * 73856093 ^ j * 19349663) % 3]
			var patch := sin(i * 0.37 + j * 0.21) * 0.6 + sin(i * 0.13 - j * 0.29 + 1.7) * 0.4
			base = base.lightened(patch * FLOOR_PATCH) if patch > 0.0 else base.darkened(-patch * FLOOR_PATCH)
			# The duel's lane (round 2, 2026-11-07): the middle rows are big basalt plates, the rest
			# flagstones, so the floor has a place where fighting happens.
			var lane := absi(j - ny / 2) <= FLOOR_LANE_HALF_ROWS
			if platform.has_point(Vector2i(i, j)):
				base = base.lightened(PLATFORM_TINT)
				faces[Vector2i(i, j)] = base.darkened(FLOOR_DARKEN + PLATFORM_FACE_DARK)
			TerrainArt.draw_floor(_floor, rect, i * 7 + j * 3 + (i * j) % 5, base.darkened(FLOOR_DARKEN), part,
					FLOOR_LANE_STYLE if lane else &"")
	if platform.has_area():
		Depth.steps(_floor, STYLE, Rect2i(0, 0, nx, ny), Vector2(cell, cy),
			func(t: Vector2i) -> Vector2: return tl + Vector2(t.x * cell, t.y * cy),
			func(t: Vector2i) -> int:
				if t.x < 0 or t.y < 0 or t.x >= nx or t.y >= ny:
					return Depth.NO_FLOOR
				return 1 if platform.has_point(t) else 0,
			PLATFORM_HEIGHT,
			func(t: Vector2i) -> Color: return faces.get(t, STYLE.stone_dark))
	# Light of grace pooling at the center.
	_floor.draw_set_transform(ARENA_CENTER, 0.0, Vector2(1.0, Y_SCALE))
	for k in 16:
		_floor.draw_circle(Vector2.ZERO, 80.0 + k * 30.0, Color(STYLE.grace, 0.014))
	_floor.draw_set_transform(Vector2.ZERO)
	_draw_ritual_circle()
	_draw_pillar_light()
	# Mist: the edge of the arena fades into the dark.
	var edge := [to_screen(Vector2i(-hw, -hh) * u), to_screen(Vector2i(hw, -hh) * u),
		to_screen(Vector2i(hw, hh) * u), to_screen(Vector2i(-hw, hh) * u)]
	for k in 4:
		var pts := PackedVector2Array()
		for c in edge:
			pts.append(c)
		pts.append(edge[0])
		_floor.draw_polyline(pts, Color(STYLE.void_color, 0.35), 40.0 - k * 9.0)
	# The wall's foot: a lit rim line on the edge and a shade band inside it.
	var ring := PackedVector2Array()
	for c in edge:
		ring.append(c)
	ring.append(edge[0])
	_floor.draw_polyline(ring, Color(STYLE.ink, 0.5), WALL_SHADE_WIDTH)
	_floor.draw_polyline(ring, Color(STYLE.stone_light, 0.55), 3.0)


## The plain arena's pillars (depth pass 2026-11-07): stone columns in its
## corners and braziers along its edge, so the arena has
## things standing in it, overlapping the fighters at the front corners, and
## light that comes from somewhere. View only: not walls in the sim.
func _arena_pillars() -> Array[Dictionary]:
	var key := [sim.config.arena_half_width, sim.config.arena_half_height] if sim else []
	if key == _pillars_key:
		return _pillars
	_pillars_key = key
	_pillars = []
	if sim == null:
		return _pillars
	var u := CombatSim.UNITS_PER_PX
	var hw := sim.config.arena_half_width
	var hh := sim.config.arena_half_height
	for spot in _pillar_spots(hw * u, hh * u, int(PILLAR_GAP) * u):
		var at: Vector2i = spot[0]
		var brazier: bool = spot[1]
		_pillars.append({"y": at.y, "draw": func(canvas): _draw_pillar(canvas, at, brazier)})
	return _pillars


## Where the pillars and braziers stand (sim units), just inside the
## arena's edge so they show on screen, and whether each is a brazier (a
## short stand with a fire) or a pillar.
func _pillar_spots(hw: int, hh: int, gap: int) -> Array:
	return [[Vector2i(-hw + gap, -hh + gap), false], [Vector2i(hw - gap, -hh + gap), false],
		[Vector2i(-hw / 3, -hh + gap), true], [Vector2i(hw / 3, -hh + gap), true],
		[Vector2i(-hw + gap, 0), true], [Vector2i(hw - gap, 0), true],
		[Vector2i(-hw + gap, hh - gap / 2), false], [Vector2i(hw - gap, hh - gap / 2), false]]


## A stone pillar (or a brazier's stand) at `at` (sim units): its shadow, a
## plinth, a shaft lit on the left and shaded on the right, a capital, and a
## fire on a brazier.
func _draw_pillar(canvas: CanvasItem, at: Vector2i, brazier: bool) -> void:
	var foot := to_screen(at)
	var w := PILLAR_WIDTH * (0.6 if brazier else 1.0)
	var h := BRAZIER_HEIGHT if brazier else PILLAR_HEIGHT
	Depth.cast(canvas, STYLE, foot, w * 0.75, h)
	canvas.draw_set_transform(foot, 0.0, Vector2(1.0, Y_SCALE))
	canvas.draw_circle(Vector2.ZERO, w * PILLAR_FOOT_SHADE.x, Color(STYLE.ink, PILLAR_FOOT_SHADE.y))
	canvas.draw_set_transform(Vector2.ZERO)
	var plinth := Rect2(foot + Vector2(-w * 0.7, -12), Vector2(w * 1.4, 12))
	var shaft := Rect2(foot + Vector2(-w / 2.0, -h), Vector2(w, h - 12))
	var cap := Rect2(foot + Vector2(-w * 0.7, -h - 10), Vector2(w * 1.4, 10))
	for r in [plinth, shaft, cap]:
		TerrainArt.draw_face(canvas, r, at.x / 97, STYLE.stone_light.lightened(PILLAR_LIFT), 1.0)
		Depth.shade_face(canvas, STYLE, r)
		canvas.draw_rect(r, STYLE.ink, false, 2.0)
	if not brazier:
		return
	var top := foot + Vector2(0, -h - 10)
	canvas.draw_colored_polygon(PackedVector2Array([top + Vector2(-16, 0), top + Vector2(16, 0), top + Vector2(12, -10),
		top + Vector2(-12, -10)]), STYLE.ink)
	var t := sim.tick if sim else 0
	var flick := sin(t * 0.37 + at.x) * 3.0
	note_light(canvas, foot + Vector2(0, 10), PILLAR_LIGHT * 0.5, STYLE.grace)
	for k in 3:
		canvas.draw_circle(top + Vector2(0, -18), 46.0 - k * 12.0, Color(STYLE.grace, 0.06 + 0.04 * k))
	canvas.draw_colored_polygon(PackedVector2Array([top + Vector2(-11, -10), top + Vector2(-5, -32 - flick),
		top + Vector2(1, -22), top + Vector2(6, -36 + flick), top + Vector2(11, -10)]), STYLE.parry_aura.lerp(STYLE.grace, 0.5))
	canvas.draw_colored_polygon(PackedVector2Array([top + Vector2(-5, -10), top + Vector2(0, -24 + flick),
		top + Vector2(5, -10)]), STYLE.grace_pale)


## The braziers' light on the floor at the back of the arena (drawn into the
## cached floor, under the fighters).
func _draw_pillar_light() -> void:
	var u := CombatSim.UNITS_PER_PX
	var hw := sim.config.arena_half_width
	var hh := sim.config.arena_half_height
	for spot in _pillar_spots(hw * u, hh * u, int(PILLAR_GAP) * u):
		if not spot[1]:
			continue
		var c := to_screen(spot[0])
		_floor.draw_set_transform(c, 0.0, Vector2(1.0, Y_SCALE))
		for k in 6:
			_floor.draw_circle(Vector2.ZERO, PILLAR_LIGHT * (1.0 - 0.15 * k), Color(STYLE.grace, 0.035))
		_floor.draw_set_transform(Vector2.ZERO)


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


## The painter for `f`'s body: the usual one, or one drawing a bigger or
## smaller body (its race's and unit's size).
## The impact hold: a hit, a block or a parry event carries its hitstop frames and
## the drawn bodies keep their hit pose for them (the sim does not freeze).
func _note_holds(events: Array[Dictionary]) -> void:
	for e in events:
		var frames := int(e.get("hitstop", 0))
		if frames <= 0 or not e.has("target"):
			continue
		var target: FighterState = sim.fighters[e.target]
		_painter_of(target).note_hold(target, frames)
		if e.get("melee", false):
			var attacker: FighterState = sim.fighters[e.attacker]
			_painter_of(attacker).note_hold(attacker, frames)


func _hold_of(f: FighterState) -> int:
	return _painter_of(f).hold_of(f)


func _painter_of(f: FighterState) -> CharacterPainter:
	var percent := f.stats.size_percent()
	if percent == 100:
		return _painter
	if not _painters.has(percent):
		_painters[percent] = CharacterPainter.new(RIG.scaled(percent))
	return _painters[percent]


func _head_top(f: FighterState) -> float:
	return _painter_of(f).head_top()


## How much of an enemy's body is left (1 to 0) once it has lain dead a while.
## Players and unit-less fighters (the dummy) keep their bodies.
func corpse_opacity(i: int, f: FighterState) -> float:
	if f.stats.unit == null or not f.lies_dead():
		return 1.0
	var over: int = _dead_ticks.get(i, 0) - CORPSE_LINGER_TICKS
	return clampf(1.0 - float(over) / CORPSE_FADE_TICKS, 0.0, 1.0)


## Helpers of the god's fight whose body the world scene draws itself (her hands), so the goblin figure
## behind them stays hidden; their shadow, ring, Health bar and hits are still the fighter's.
const SCENE_DRAWN := [&"dragon_egg", &"frost_crystal", &"forge_anvil", &"skrabba_hand", &"war_drum", &"orc_catapult", &"moss_patch", &"troll_boulder", &"troll_cauldron"]


## A scene's own test for fighters it draws itself (the Cinder Spine's eggs, rods and a boss up in the sky).
var scene_hides := Callable()
## A god's bar: the unit that is a god and a Callable returning its phase (Vector2i: the phase, how many), set by the Open World scene.
var god_unit: StringName = &""
## Which god's bar to dress: picks the frame's color and the ends' shape (`GOD_BAR_THEMES`).
var god_id: StringName = &""
var god_phase := Callable()


func _drawn_by_scene(f: FighterState) -> bool:
	if scene_hides.is_valid() and scene_hides.call(f):
		return true
	return f.stats.unit != null and f.stats.unit.id in SCENE_DRAWN


## A fighter's cast shadow's length, times its height (depth pass 2026-11-07).
const FIGHTER_SHADOW_HEIGHT := 0.55


## Whether the ring under a fighter follows its side of the fight instead of its place in the list (a battle: every
## soldier on the player's side is gold, every enemy red; other modes keep the ring by index).
var team_rings := false
## A scene's own marks on a fighter, Callable(canvas, i, f, feet, behind): called before the body is drawn (behind
## true) and after it (false). The sieges' Kingdom pennants (BattlePainter.draw_fighter_mark). View only.
var fighter_marks := Callable()


## Whether `f` stands against the HUD's fighter where the rings show sides (team_rings).
func _hostile_side(f: FighterState) -> bool:
	return team_rings and sim != null and hud_fighter >= 0 and hud_fighter < sim.fighters.size() \
		and CombatSim.hostile(sim.fighters[hud_fighter], f)


## The color of the ring under fighter `i`.
func ring_color(i: int, f: FighterState) -> Color:
	if team_rings and sim != null and hud_fighter >= 0 and hud_fighter < sim.fighters.size():
		return STYLE.team_colors[1 if CombatSim.hostile(sim.fighters[hud_fighter], f) else 0]
	return STYLE.team_colors[mini(i, STYLE.team_colors.size() - 1)]


func _draw_fighter(i: int, f: FighterState) -> void:
	# A weapon thrown to come back (Throk's axe) is out of the hand while it flies.
	CharacterPainter.weapon_away = sim.weapon_away(f)
	CharacterPainter.rush_ghost = _stage.rush_ghost(f)
	_draw_fighter_body(i, f)
	_draw_cast_bar(f)
	CharacterPainter.weapon_away = false
	CharacterPainter.rush_ghost = {}


## The cast bar over the head of a fighter in the SF of a CAST or in a CHANNEL (online combat, step 3): it
## fills with the action's time (a channel drains as it runs). View only, colors from ArtStyle.
func _draw_cast_bar(f: FighterState) -> void:
	var casting := sim.is_casting(f)
	if not (casting or sim.is_channeling(f)):
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var a := f.action
	var length := a.startup if casting else a.startup + a.active
	var filled := float(f.action_tick) / maxf(1.0, float(length))
	if not casting:
		filled = 1.0 - filled
	var size := Vector2(CAST_BAR_WIDTH, CAST_BAR_HEIGHT)
	var at := to_screen(f.pos) - Vector2(size.x * 0.5, _head_top(f) + CAST_BAR_RISE)
	draw_rect(Rect2(at, size).grow(1.5), Color(STYLE.ink, 0.85))
	draw_rect(Rect2(at, Vector2(size.x * clampf(filled, 0.0, 1.0), size.y)), STYLE.mana.lightened(0.2))


func _draw_fighter_body(i: int, f: FighterState) -> void:
	var fade := corpse_opacity(i, f)
	if fade <= 0.0:
		return
	var feet := to_screen(f.pos)
	var r := float(f.stats.radius())
	# The fighter that got hit shakes during the hit freeze.
	var hold := _hold_of(f)
	if hold > 0 and f.status != FighterState.Status.ACTION:
		feet.x += 3.0 if hold % 2 == 0 else -3.0

	# Shadow, with a ring in the fighter's team color. Both are as wide as
	# the chunky sprite, not the (narrower) body in the sim.
	var ring := r * RIG.shadow_scale
	# A soft cast shadow laid along the world's one light (depth pass
	# 2026-11-07): the fighter stands on the floor instead of being pasted on.
	Depth.cast(self, STYLE, feet, ring * 0.95, _head_top(f) * FIGHTER_SHADOW_HEIGHT, fade)
	draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
	draw_circle(Vector2.ZERO, ring, Color(STYLE.ink, 0.22 * fade))
	draw_arc(Vector2.ZERO, ring, 0.0, TAU, 40, STYLE.ink, 4.5)
	draw_arc(Vector2.ZERO, ring, 0.0, TAU, 40, ring_color(i, f), 2.5)
	draw_set_transform(Vector2.ZERO)

	var p := f.phase()
	_draw_timing(i, f, feet)
	_draw_guard(f)
	if show_hitboxes and f.status == FighterState.Status.ACTION and f.action.area_radius > 0:
		var radius := float(sim.area_radius_of(f))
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

	if BossRules.is_boss(f) and f.status != FighterState.Status.KO:
		_draw_boss_mark(f, feet)
	elif f.stats.unit != null and f.stats.unit.rank >= 1 and f.status != FighterState.Status.KO \
			and f.stats.unit.category == UnitData.Category.SOLDIER:
		_draw_rank_mark(f, feet)
		if CharacterPainter.is_mini_boss(f.stats):
			_draw_mini_boss_mark(f, feet)
	var race_look := RACE_LOOKS.look_of(f.stats.race)
	if race_look and race_look.heat_glow > 0.0 and f.status != FighterState.Status.KO \
			and not ViewSettings.reduced_effects_on():
		# A demon's heat on the floor, flickering.
		var flick := 0.8 + 0.2 * sin(sim.tick * 0.23 + i)
		draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
		_floor_wash(ring * 1.5, Color(race_look.mote_color, race_look.heat_glow * flick * fade))
		draw_set_transform(Vector2.ZERO)
	_draw_dash_streak(f, feet)
	_draw_area_strike(f, feet)
	_stage.draw_cast_floor(f, feet)
	_supers.draw_under(i, f, feet)
	if f.status == FighterState.Status.ACTION and f.action.heal > 0 and p != FighterState.Phase.RECOVERY:
		# A heal: a soft glow of its element gathering in SF, bright in AF.
		var glow := 0.15 if p == FighterState.Phase.STARTUP else 0.4
		draw_circle(feet - Vector2(0, _head_top(f) * 0.5), _head_top(f) * 0.65,
			Color(_effect_colors(f.action.id)[0], glow))
	if f.buff:
		_draw_aura_back(f, feet)

	if f.is_tombstone():
		_draw_tombstone(f, feet)
		return
	var tint := Color.WHITE
	if f.is_bones():
		tint = Color.WHITE.darkened(0.15)
	elif f.status == FighterState.Status.KO:
		tint = STYLE.ko
	elif f.is_invulnerable() and i != _beat_caster:
		tint = STYLE.tint_invulnerable
	elif f.status == FighterState.Status.HITSTUN:
		tint = STYLE.tint_hitstun if _hold_of(f) > 0 else STYLE.tint_hitstun_after
	elif f.status == FighterState.Status.BLOCKSTUN:
		tint = STYLE.tint_blockstun
	elif p == FighterState.Phase.STARTUP:
		tint = STYLE.tint_startup
	elif p == FighterState.Phase.RECOVERY:
		tint = STYLE.tint_recovery
	var walk: Dictionary = _walking.get(i, {})
	# Swing smears take the colors of the move's element.
	if f.status == FighterState.Status.ACTION:
		# A swing ImpactFx draws an inked arc for keeps only a whisper of the painter's own smear.
		var smear := STYLE.trail_alpha * (SMEAR_UNDER_ARC if _fx.swung(f, _painter_of(f)) else 1.0)
		_painter_of(f).trail_color = Color(_effect_colors(f.action.id)[1], smear)
	if f.status_effect and f.status != FighterState.Status.KO:
		tint = tint.lerp(_status_colors(f.status_effect)[0], 0.35)
	# A transformation shows on the body: it takes on the form's colors, pulsing.
	if f.buff and f.buff.is_form() and f.status != FighterState.Status.KO:
		var form_colors := _aura_colors(f.buff)
		tint = tint.lerp(form_colors[1], FORM_TINT + FORM_TINT_PULSE * sin(sim.tick * 0.1))
	if p == FighterState.Phase.RECOVERY and _timing_shown(i) and _timing_move(f):
		tint = tint.lerp(STYLE.timing, TIMING_RECOVERY_TINT)
	# A boss on a ramp (Throk's Bloodrage) turns redder with every step; a corpse a boss raised walks as a ghost.
	if f.boss_ramp > 0 and f.status != FighterState.Status.KO:
		tint = tint.lerp(RAMP_COLOR, minf(RAMP_TINT_MAX, RAMP_TINT_STEP * f.boss_ramp))
	# A molting boss glows hotter with every crack of its scales.
	if f.molt_cracks > 0 and f.status != FighterState.Status.KO:
		tint = tint.lerp(MOLT_COLORS[1], MOLT_TINT_STEP * f.molt_cracks * (0.8 + 0.2 * sin(sim.tick * 0.15)))
	if f.raised and f.status != FighterState.Status.KO:
		tint = tint.lerp(GHOST_COLOR, GHOST_TINT)
		tint.a *= GHOST_ALPHA + 0.1 * sin(sim.tick * 0.08 + i)
	# A boss in flight fades into the dark above as it climbs.
	tint.a *= 1.0 - FLY_FADE * minf(1.0, _fly_of(f) / FLY_FADE_HEIGHT)
	tint.a *= fade
	# Nightfall Execution's caster vanishes into the night (SuperStages, view only).
	tint.a *= _supers.body_alpha(i, f)
	var slab := f.buff != null and f.buff.id == GATE_BUFF and f.status != FighterState.Status.KO
	var slab_front := Facing.VECTORS[f.facing].y >= 0
	if slab and not slab_front:
		_draw_gate_slab(f)
	if fighter_marks.is_valid():
		fighter_marks.call(self, i, f, feet, true)
	if not _drawn_by_scene(f):
		var drawn_feet := feet - Vector2(0, _hover_of(f) + _fly_of(f))
		_painter_of(f).draw(self, f, drawn_feet, Y_SCALE, walk.get("ticks", 0), sim.tick, tint)
		# The swing arc behind the weapon's tip (ImpactFx), at most MAX_TRAILS a frame.
		if f.status != FighterState.Status.KO and _arcs_drawn < ImpactFx.MAX_TRAILS:
			_fx.note_swing(i, f, _painter_of(f), drawn_feet, sim.tick, swing_rung(i),
				SkillShapes.colors_of(f.action, f.stats) if f.action else STYLE.type_colors(&"blunt"))
			if _fx.trails.has(i):
				_arcs_drawn += 1
				_fx.draw_swing(i, drawn_feet, sim.tick)
	if fighter_marks.is_valid():
		fighter_marks.call(self, i, f, feet, false)
	# A Super being gathered: facets pulled in to the chest.
	_fx.draw_gather(i, f, feet, feet - Vector2(0, _head_top(f) * 0.5))
	if slab and slab_front:
		_draw_gate_slab(f)
	if f.status != FighterState.Status.KO:
		_draw_barrier_shell(i, f, feet)
	if f.is_bones():
		_draw_rise_timer(f, feet)
		return
	_draw_melee_strike(f, feet)
	_stage.draw_strike(f, feet)
	_stage.draw_reach(f, feet)
	_stage.draw_cast_aura(f, feet)
	_supers.draw_over(i, f, feet)
	if f.status_effect and f.status != FighterState.Status.KO:
		_draw_status(f, feet)
	if sim.is_stunned(f):
		_draw_stun_stars(f, feet)
	if f.buff:
		_draw_aura_front(f, feet)
		if f.buff.is_form():
			_draw_form(f, feet)
	if f.perfect_streak > 0 and f.status != FighterState.Status.KO:
		_draw_parry_aura(f, feet)
	if sim.hyperarmor_of(f) > 0:
		_draw_hyperarmor(f, feet)

	var top := feet - Vector2(0, _head_top(f) + _hover_of(f))
	if f.mark_ticks > 0 and f.status != FighterState.Status.KO:
		_draw_mark(f, top)
	if f.is_parrying():
		_draw_parry(f, feet)

	if f.taunt_ticks > 0 and f.status != FighterState.Status.KO:
		var mark := ItemIcons.menu_texture(&"taunt")
		if mark:
			draw_texture_rect(mark, Rect2(top + Vector2(-9, -34), Vector2(18, 18)), false)
	if not unit_bars:
		return
	# One Health bar per fighter: this one over the head, except for a boss
	# whose bar is at the top of the screen.
	if show_hud and BossRules.is_boss(f) and not f.dormant:
		return
	var monster := f.stats.unit != null and f.stats.unit.category != UnitData.Category.FIGHTER
	var seat := party_names.size() > i and party_names[i] != ""
	var bar := Rect2(top + Vector2(-28, -10), Vector2(56, 6))
	if monster:
		# A monster: a short, thin bar in a dark iron frame, a pip per rank.
		bar = Rect2(top + Vector2(-20, -8), Vector2(40, 4))
		draw_rect(bar.grow(1.5), STYLE.iron.darkened(0.5))
		draw_rect(bar, STYLE.ink)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * f.health() / f.max_health(), bar.size.y)), STYLE.health.darkened(0.15))
		for k in int(f.stats.unit.rank):
			var c := bar.position + Vector2(-5.0 - 6.0 * k, 2.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -3), c + Vector2(3, 0), c + Vector2(0, 3), c + Vector2(-3, 0)]), STYLE.bone)
	else:
		# A player: a long bar in a frame of the seat's color, with the name.
		var rim := DungeonMinimap.mate_color(STYLE, i) if seat else STYLE.grace_pale
		bar = Rect2(top + Vector2(-34, -12), Vector2(68, 8))
		draw_rect(bar.grow(2.0), rim)
		draw_rect(bar.grow(1.0), STYLE.ink)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * f.health() / f.max_health(), bar.size.y)), STYLE.health)
		if seat:
			var role_icon := PartyRole.icon(PartyRole.role_of(f.stats))
			if role_icon:
				draw_texture_rect(role_icon, Rect2(bar.position + Vector2(-18, -4), Vector2(14, 14)), false)
			var w := _title_font.get_string_size(party_names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			_title(Vector2(bar.position.x + bar.size.x / 2.0 - w / 2.0, bar.position.y - 6.0), party_names[i], 14, rim)
	_draw_stagger(bar, f)
	if f.max_barrier() > 0:
		var shield := Rect2(bar.position - Vector2(0, 4), Vector2(bar.size.x * f.barrier() / f.max_barrier(), 3))
		draw_rect(shield.grow(0.5), STYLE.ink)
		draw_rect(shield, STYLE.barrier)


## The Barrier as a translucent violet shell around the body: fainter and more
## cracked as the Barrier is taken, brighter for a moment when it takes a hit.
func _draw_barrier_shell(i: int, f: FighterState, feet: Vector2) -> void:
	if f.max_barrier() <= 0 or f.barrier() <= 0:
		return
	var left := float(f.barrier()) / f.max_barrier()
	var center := feet - Vector2(0, (_head_top(f) + _hover_of(f)) * 0.5)
	var radii := _shell_radii(f)
	var flash := 1.0 - float(_barrier_flash.get(i, BARRIER_FLASH_LIFE)) / BARRIER_FLASH_LIFE
	var alpha := lerpf(SHELL_ALPHA_MIN, SHELL_ALPHA_MAX, left) + 0.3 * flash
	var rim := STYLE.barrier.lightened(0.25)
	var pts := PackedVector2Array()
	for k in 25:
		var a := TAU * k / 24.0
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	# A thin rim with a faint fill that fades toward the middle (review 2026-11-06:
	# the full shell washed out the body inside it).
	var hollow := Color(STYLE.barrier, alpha * SHELL_CENTER)
	var edge := Color(STYLE.barrier, alpha)
	for k in 24:
		draw_primitive(PackedVector2Array([center, pts[k], pts[k + 1]]), PackedColorArray([hollow, edge, edge]),
			PackedVector2Array())
	draw_polyline(pts, Color(rim, 0.5 + 0.4 * flash), 2.0 + flash)
	# Cracks grow as the Barrier is spent, always in the same places.
	var cracks := int(ceil((1.0 - left) * SHELL_MAX_CRACKS))
	for k in mini(cracks, SHELL_MAX_CRACKS):
		var a := TAU * (0.13 + 0.37 * k) + _hash(k, 7)
		var from := center + Vector2(cos(a) * radii.x, sin(a) * radii.y)
		var mid := center + Vector2(cos(a + 0.25) * radii.x * 0.7, sin(a + 0.25) * radii.y * 0.7)
		var tip := center + Vector2(cos(a + 0.1) * radii.x * 0.45, sin(a + 0.1) * radii.y * 0.45)
		draw_polyline(PackedVector2Array([from, mid, tip]), Color(STYLE.ink, 0.55), 1.5)


## Gray sparks flying off the armor of a fighter that was hit.
func _draw_sparks() -> void:
	for sp in _sparks:
		var t := float(sp.age) / SPARK_LIFE
		var center := to_screen(sp.pos) - Vector2(0, _painter.head_top() * 0.5)
		var dir := Vector2(Facing.VECTORS[sp.facing]) / Facing.SCALE
		var along := Vector2(dir.x, dir.y * Y_SCALE).normalized()
		for k in SPARKS_PER_HIT:
			var a := along.angle() + (k - (SPARKS_PER_HIT - 1) / 2.0) * 0.45 + _hash(k, 3) * 0.3
			var v := Vector2.from_angle(a)
			var from := center + v * SPARK_REACH * t * 0.7
			var to := center + v * SPARK_REACH * (0.35 + t)
			draw_line(from, to, Color(STYLE.ink, 0.6 * (1.0 - t)), 3.0)
			draw_line(from, to, Color(sp.get("color", STYLE.iron.lightened(0.7)), 1.0 - t), 1.5)


## Half width and height of the Barrier shell: both follow the fighter's size,
## so a Troll or Dragonkin boss gets a shell as big as its body.
func _shell_radii(f: FighterState) -> Vector2:
	return Vector2(f.stats.radius() * RIG.shadow_scale * SHELL_REACH, _head_top(f) * 0.58)


## The shell of a Barrier that was just broken: shards flying out and a ring.
func _draw_shards() -> void:
	for sh in _shards:
		var t := float(sh.age) / BARRIER_BREAK_LIFE
		var center := to_screen(sh.pos) - Vector2(0, _painter.head_top() * 0.5)
		draw_set_transform(center, 0.0, Vector2(1.0, Y_SCALE))
		draw_arc(Vector2.ZERO, 22.0 + 34.0 * t, 0.0, TAU, 32, Color(STYLE.barrier.lightened(0.3), 0.8 * (1.0 - t)), 3.0)
		draw_set_transform(Vector2.ZERO)
		for k in 8:
			var a := TAU * k / 8.0 + _hash(k, 5)
			var at := center + Vector2.from_angle(a) * (10.0 + 34.0 * t) * Vector2(1.0, Y_SCALE)
			_facet(at, 5.0 * (1.0 - t) + 1.0, Color(STYLE.barrier.lightened(0.2), 1.0 - t))


## The hard wave's cue: the edges of the screen flush red and fade.
func _draw_hard_wave() -> void:
	if hard_wave_ticks <= 0:
		return
	var screen := view_size()
	var fade := float(hard_wave_ticks) / HARD_WAVE_TICKS
	# A slow throb on top of the fade.
	var pulse := 0.75 + 0.25 * sin(hard_wave_ticks * 0.35)
	var band := 14.0
	for k in 8:
		var inset := k * band
		var c := Color(STYLE.health, HARD_WAVE_ALPHA * fade * pulse * (1.0 - k / 8.0))
		draw_rect(Rect2(0, inset, screen.x, band), c)
		draw_rect(Rect2(0, screen.y - inset - band, screen.x, band), c)
		draw_rect(Rect2(inset, 0, band, screen.y), c)
		draw_rect(Rect2(screen.x - inset - band, 0, band, screen.y), c)


## How far above its shadow a fighter is drawn (a floating boss, UnitData.hover_px),
## bobbing a little.
func _hover_of(f: FighterState) -> float:
	if f.stats.unit == null or f.stats.unit.hover_px <= 0 or f.status == FighterState.Status.KO:
		return 0.0
	return f.stats.unit.hover_px + 4.0 * sin(sim.tick * 0.07)


## How far off the floor a flying move (ActionData.fly_from_px / fly_to_px) holds its user now: it climbs or sinks
## over the move's startup, eased, and stays there to the move's end.
func _fly_of(f: FighterState) -> float:
	if f.status != FighterState.Status.ACTION or f.action == null or (f.action.fly_from_px <= 0 and f.action.fly_to_px <= 0):
		return 0.0
	var t := clampf(float(f.action_tick) / maxf(1.0, f.action.startup), 0.0, 1.0)
	t = t * t * (3.0 - 2.0 * t)
	return lerpf(f.action.fly_from_px, f.action.fly_to_px, t)


## The braziers of a frozen floor (UnitData.floor_look frost), to be drawn in depth order with the fighters.
func _floor_braziers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for f in sim.fighters:
		if not f.floor_on or f.status == FighterState.Status.KO or f.stats.unit == null or f.stats.unit.floor_look != &"frost":
			continue
		for spot in BossRules.floor_spots(f):
			var at: Vector2i = spot
			out.append({"y": at.y, "draw": func(canvas): _draw_pillar(canvas, at, true)})
	return out


## The burning floor (UnitData.floor_phase): the whole floor glows (faintly through its warning, fully once it
## hurts) with flames or frost all over it, but for its islands: slabs of bare stone, or the warm ground round a
## brazier.
func _draw_burning_floor(f: FighterState) -> void:
	var unit := f.stats.unit
	var frost := unit.floor_look == &"frost"
	var colors: Array = FLOOR_FROST if frost else FLOOR_EMBERS
	var warn := float(unit.floor_warn_seconds * CombatSim.TICKS_PER_SECOND)
	var on := BossRules.floor_burns(f)
	var share := 1.0 if on else clampf(f.floor_ticks / maxf(1.0, warn), 0.0, 1.0) * (0.45 + 0.2 * sin(sim.tick * 0.3))
	var spots := BossRules.floor_spots(f)
	var u := CombatSim.UNITS_PER_PX
	var safe := float(unit.floor_island_px)
	if unit.floor_dry:
		# Dry stone in the bog: slabs with a mossy rim, and nothing on the floor round them but his pools.
		for spot in spots:
			draw_set_transform(to_screen(spot), 0.0, Vector2(1.0, Y_SCALE))
			_facet(Vector2.ZERO, safe + 8.0, Color(DRY_MOSS.darkened(0.35), 0.9))
			_facet(Vector2.ZERO, safe, Color(STYLE.stone_light.darkened(0.2), 0.97))
			_facet(Vector2.ZERO, safe - 16.0, Color(STYLE.stone_light, 0.97))
			_arc(Vector2.ZERO, safe + 8.0, 0.0, TAU, 32, Color(STYLE.ink, 0.8), 5.0)
			_arc(Vector2.ZERO, safe + 8.0, 0.0, TAU, 32, Color(DRY_MOSS, 0.6 + 0.2 * sin(sim.tick * 0.08)), 2.5)
			draw_set_transform(Vector2.ZERO)
		return
	draw_rect(Rect2(Vector2.ZERO, view_size()), Color(colors[0], FLOOR_GLOW * share))
	# Flames (or rime) on a grid over the floor, each a little off its cell, none on an island.
	for gx in range(-FLOOR_CELLS.x, FLOOR_CELLS.x + 1):
		for gy in range(-FLOOR_CELLS.y, FLOOR_CELLS.y + 1):
			var seed := gx * 31 + gy * 17
			var cell := f.floor_center + Vector2i(int((gx + _hash(seed, 3) * 0.7) * FLOOR_STEP), int((gy + _hash(seed, 5) * 0.7) * FLOOR_STEP)) * u
			var clear := true
			for spot in spots:
				if Vector2(cell - spot).length() < (safe + 26.0) * u:
					clear = false
			if not clear:
				continue
			var at := to_screen(cell)
			if frost:
				# A crystal of rime: three pale strokes through one point.
				var size := 9.0 + 7.0 * _hash(seed, 9)
				for k in 3:
					var a := PI * k / 3.0 + seed
					var arm := Vector2(cos(a), sin(a) * Y_SCALE) * size
					draw_line(at - arm, at + arm, Color(colors[1], 0.8 * share), 2.0)
			else:
				_draw_flame(at, (16.0 + 10.0 * _hash(seed, 9)) * (0.5 + 0.5 * share), colors, 0.8 * share, seed)
	for spot in spots:
		var mid := to_screen(spot)
		draw_set_transform(mid, 0.0, Vector2(1.0, Y_SCALE))
		if frost:
			_floor_wash(safe, Color(STYLE.grace, 0.3 + 0.05 * sin(sim.tick * 0.11)))
		else:
			_facet(Vector2.ZERO, safe, Color(STYLE.stone_light.darkened(0.15), 0.96))
			_facet(Vector2.ZERO, safe - 14.0, Color(STYLE.stone_light, 0.96))
		_arc(Vector2.ZERO, safe, 0.0, TAU, 32, Color(STYLE.ink, 0.8), 5.0)
		_arc(Vector2.ZERO, safe, 0.0, TAU, 32, Color(STYLE.grace if frost else STYLE.bone, 0.9), 2.5)
		draw_set_transform(Vector2.ZERO)


## A guarding move (ActionData.guard_cut_percent) holds a bright arc on the
## floor in front of the fighter, as wide as the guard: hits from there bounce.
func _draw_guard(f: FighterState) -> void:
	if f.status != FighterState.Status.ACTION or f.action.guard_cut_percent <= 0 \
			or f.phase() != FighterState.Phase.ACTIVE:
		return
	var half := (f.action.block_arc + 0.5) * PI / 4.0
	var base := Vector2(Facing.VECTORS[f.facing]).angle()
	var r := float(f.stats.radius() + 24) * CombatSim.UNITS_PER_PX
	var points := PackedVector2Array()
	for k in 13:
		points.append(to_screen(f.pos + Vector2i(Vector2.from_angle(base - half + 2.0 * half * k / 12.0) * r)))
	draw_polyline(points, Color(STYLE.ink, 0.75), 10.0)
	draw_polyline(points, Color(STYLE.bone, 0.95), 6.0)


## The screen points of `f`'s cone (empty when its move has none), grown from
## the body to `scale` (1 = all the way) of its length.
func _cone_points(f: FighterState, scale: float) -> PackedVector2Array:
	var a := f.action
	var cone := sim.cone_percent_of(a)
	var pts := PackedVector2Array()
	if cone <= 0:
		return pts
	var dir := Facing.VECTORS[f.facing]
	var side := Vector2i(-dir.y, dir.x)
	var unit := float(CombatSim.UNITS_PER_PX)
	var length := float(f.stats.radius() + f.stats.scaled(a.reach) + sim.reach_attribute_of(f)) * unit
	var half := float(f.stats.scaled(a.half_width)) * unit
	var spread := length * cone / 100.0
	var elbow := minf(half * 100.0 / cone, length)
	var corners: Array[Vector2] = [Vector2(0, -half), Vector2(elbow, -half), Vector2(length, -maxf(spread, half)),
		Vector2(length, maxf(spread, half)), Vector2(elbow, half), Vector2(0, half)]
	for c in corners:
		var v := Vector2(c.x * scale, c.y)
		pts.append(to_screen(f.pos + Vector2i(Vector2(dir) * v.x / Facing.SCALE + Vector2(side) * v.y / Facing.SCALE)))
	return pts


## Whether `f` is mid-way through a move the timing overlay draws: an attack
## with a melee hitbox, an area or a projectile (a lane, or a bomb's landing ring).
func _timing_move(f: FighterState) -> bool:
	return f.status == FighterState.Status.ACTION and f.action.kind == ActionData.Kind.ATTACK \
		and (f.action.area_radius > 0 or f.action.has_melee_hitbox() or f.action.projectile != null)


func _timing_shown(i: int) -> bool:
	var mode := ViewSettings.timing_mode()
	if mode == 0:
		return false
	if i == hud_fighter:
		return mode & ViewSettings.Timing.MINE != 0
	var f := sim.fighters[i]
	if hud_fighter < sim.fighters.size() and not CombatSim.hostile(sim.fighters[hud_fighter], f):
		return mode & ViewSettings.Timing.ALLIES != 0
	var unit := f.stats.unit
	if unit != null and unit.category == UnitData.Category.BOSS:
		return mode & ViewSettings.Timing.BOSSES != 0
	if unit != null and unit.category == UnitData.Category.SOLDIER:
		return mode & ViewSettings.Timing.SOLDIERS != 0
	return mode & ViewSettings.Timing.FIGHTERS != 0


## The melee timing overlay (Settings > Attack timing): the move's hitbox fills
## up from the body during startup, is solid during the active frames, and the
## fighter is tinted during recovery (in `_draw_fighter`). Orange, never damage
## red. Reads the sim, never changes it.
func _draw_timing(i: int, f: FighterState, feet: Vector2) -> void:
	if not _timing_shown(i) or not _timing_move(f):
		return
	var p := f.phase()
	if p == FighterState.Phase.RECOVERY:
		return
	var a := f.action
	var progress := 1.0
	if p == FighterState.Phase.STARTUP:
		progress = float(f.action_tick + 1) / float(maxi(a.startup, 1))
	var solid := p == FighterState.Phase.ACTIVE
	var fill := Color(STYLE.timing, 0.55 if solid else 0.22)
	var edge := Color(STYLE.timing, 0.95 if solid else 0.6)
	if a.area_radius > 0:
		var radius := float(sim.area_radius_of(f))
		draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
		draw_circle(Vector2.ZERO, radius * progress, fill)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, edge, 2.0)
		draw_set_transform(Vector2.ZERO)
		return
	if not a.has_melee_hitbox():
		_draw_timing_projectile(f, progress, fill, edge)
		return
	var pts := _cone_points(f, progress)
	var outline := _cone_points(f, 1.0)
	if pts.is_empty():
		# The rectangle grows along the facing: only each corner's reach scales.
		var dir := Vector2(Facing.VECTORS[f.facing])
		for c in sim.hitbox_corners(f):
			var rel := Vector2(c - f.pos)
			var along := dir * (rel.dot(dir) / maxf(dir.length_squared(), 1.0))
			pts.append(to_screen(f.pos + Vector2i(along * progress + (rel - along))))
			outline.append(to_screen(c))
	draw_colored_polygon(pts, fill)
	outline.append(outline[0])
	draw_polyline(outline, edge, 2.0)


## The timing overlay of a projectile move: the lane it flies down, filling
## during startup, or the ring where a bomb will burst.
func _draw_timing_projectile(f: FighterState, progress: float, fill: Color, edge: Color) -> void:
	var data := f.action.projectile
	var at := timing_projectile_points(f)
	if data.burst_radius > 0:
		draw_set_transform(to_screen(at.burst), 0.0, Vector2(1.0, Y_SCALE))
		draw_circle(Vector2.ZERO, float(data.burst_radius) * progress, fill)
		draw_arc(Vector2.ZERO, float(data.burst_radius), 0.0, TAU, 48, edge, 2.0)
		draw_set_transform(Vector2.ZERO)
		return
	var start: Vector2i = at.start
	var tip: Vector2i = at.tip
	var offset: Vector2i = at.offset
	var reach := start + Vector2i(Vector2(tip - start) * progress)
	draw_colored_polygon(PackedVector2Array([to_screen(start - offset), to_screen(reach - offset),
		to_screen(reach + offset), to_screen(start + offset)]), fill)
	var outline := PackedVector2Array([to_screen(start - offset), to_screen(tip - offset),
		to_screen(tip + offset), to_screen(start + offset)])
	outline.append(outline[0])
	draw_polyline(outline, edge, 2.0)


## Where the timing overlay of `f`'s projectile move sits, in sim units: a bomb's
## {"burst"} ring centre, or the lane's {"start", "tip"} and its half width
## {"offset"}. Multiplies before dividing, the way the sim places projectiles
## (UNITS_PER_PX / Facing.SCALE alone is 0 in integers).
static func timing_projectile_points(f: FighterState) -> Dictionary:
	var data := f.action.projectile
	var dir := Facing.VECTORS[f.facing]
	if data.burst_radius > 0:
		var distance := CombatSim.spawn_distance_of(f.stats, data) + data.speed * maxi(data.lifetime - 1, 0) / CombatSim.TICKS_PER_SECOND
		return {"burst": _along(f.pos, dir, distance)}
	var length := CombatSim.spawn_distance_of(f.stats, data) + data.speed * data.lifetime / CombatSim.TICKS_PER_SECOND - f.stats.radius()
	var start := _along(f.pos, dir, f.stats.radius())
	# A wall of them (ProjectileData.rain_lane_wall): the lane is as wide as the whole wall.
	if data.rain_lane_wall and data.rain_lane_px > 0:
		var across: Vector2i = Facing.VECTORS[posmod(f.facing + data.rain_lane_turn, Facing.VECTORS.size())]
		return {"start": start, "tip": _along(start, dir, length),
			"offset": _along(Vector2i.ZERO, across, data.rain_count * data.rain_lane_px / 2)}
	return {"start": start, "tip": _along(start, dir, length),
		"offset": _along(Vector2i.ZERO, Vector2i(-dir.y, dir.x), data.radius)}


## `from` moved `px` pixels along `dir` (Facing.SCALE long), in sim units.
static func _along(from: Vector2i, dir: Vector2i, px: int) -> Vector2i:
	return from + dir * px * CombatSim.UNITS_PER_PX / Facing.SCALE


## A bomb (ProjectileData.burst_radius): a dark ball with a spitting fuse,
## lobbed in an arc if it flies.
func _draw_bomb(p: ProjectileState, age: int) -> void:
	var data := p.action.projectile
	var progress := clampf(float(age) / maxi(data.lifetime - 1, 1), 0.0, 1.0)
	var ground := to_screen(p.pos)
	var lift := 0.0
	if data.speed > 0:
		lift = sin(PI * progress) * 46.0
	var c := ground - Vector2(0, data.radius + lift)
	draw_set_transform(ground, 0.0, Vector2(1.0, Y_SCALE))
	_facet(Vector2.ZERO, float(data.radius), Color(STYLE.ink, 0.35))
	draw_set_transform(Vector2.ZERO)
	_facet(c, float(data.radius) + 2.0, Color(STYLE.ink, 1.0))
	_facet(c, float(data.radius), STYLE.iron.darkened(0.45))
	_facet(c + Vector2(-4, -4), float(data.radius) * 0.3, Color(STYLE.bone, 0.5))
	var spark := c - Vector2(0, data.radius + 4)
	draw_line(c - Vector2(0, data.radius * 0.8), spark, Color(STYLE.bone.darkened(0.3), 0.9), 2.0)
	var colors: Array = _effect_colors(p.action.id)
	var flicker := 0.7 + 0.3 * sin(age * 1.7)
	_facet(spark, (3.0 + 2.0 * progress) * flicker, Color(colors[1], 1.0))
	_facet(spark, (6.0 + 3.0 * progress) * flicker, Color(colors[0], 0.5))


## One drop of a rain (ProjectileData.rain_count with a burst): no bomb lies there. The ring it will burst in fills
## on the floor as its time runs out; fire and rock fall from above onto it, ice and bone crack up through it.
func _draw_rain_drop(p: ProjectileState, age: int) -> void:
	var data := p.action.projectile
	var progress := clampf(float(age) / maxi(data.lifetime - 1, 1), 0.0, 1.0)
	var ground := to_screen(p.pos)
	var colors: Array = _effect_colors(p.action.id)
	var radius := float(data.burst_radius)
	draw_set_transform(ground, 0.0, Vector2(1.0, Y_SCALE))
	_floor_wash(radius * progress, Color(colors[0], RAIN_FILL))
	_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(STYLE.ink, 0.5), 4.0)
	_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(colors[1], 0.5 + 0.4 * progress), 2.0)
	draw_set_transform(Vector2.ZERO)
	var element := LOOKS.element(p.action.id)
	if element == &"ice" or element == &"bone" or element == &"nature":
		# It comes up through the floor: cracks spread from the middle.
		for k in 5:
			var a := TAU * k / 5.0 + p.pos.x * 0.01
			draw_line(ground, _ground(ground, Vector2(cos(a), sin(a)) * radius * 0.5 * progress), Color(colors[1], 0.8), 2.0)
		return
	var height := RAIN_HEIGHT * (1.0 - progress) * (1.0 - progress)
	var c := ground - Vector2(0, height + 10.0)
	if element == &"fire":
		_draw_flame(c + Vector2(0, 12), 26.0, colors, 0.95, age)
		draw_line(c - Vector2(0, 30), c - Vector2(0, 30 + 60.0 * (1.0 - progress)), Color(colors[1], 0.5), 3.0)
	else:
		_draw_rock(c, 16.0, age * 0.2, [STYLE.stone_light, STYLE.stone_light.darkened(0.3)], 1.0, int(p.pos.x))


## The burst of a bomb: a flash and a ring of fire spreading to its radius.
func _draw_bursts() -> void:
	for bu in _bursts:
		var t := float(bu.age) / BURST_LIFE
		var alpha := 1.0 - t
		var ground := to_screen(bu.pos)
		var radius: float = bu.radius * (0.35 + 0.65 * minf(t * 2.0, 1.0))
		draw_set_transform(ground, 0.0, Vector2(1.0, Y_SCALE))
		_floor_wash(radius, Color(bu.colors[0], 0.35 * alpha))
		_floor_wash(radius * 0.6, Color(bu.colors[1], 0.5 * alpha))
		_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(STYLE.ink, 0.6 * alpha), 6.0)
		_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(bu.colors[1], alpha), 3.0)
		draw_set_transform(Vector2.ZERO)
		for k in 6:
			var ang := TAU * k / 6.0 + _hash(bu.age, k)
			_draw_flame(_ground(ground, Vector2(cos(ang), sin(ang)) * radius * 0.7), 26.0 * (1.0 - t * 0.6),
				bu.colors, alpha, k)


## The slab of a gate Dukar holds before him (Siege Gate): iron-bound planks standing across his facing.
func _draw_gate_slab(f: FighterState) -> void:
	var dir := Vector2(Facing.VECTORS[f.facing]) / float(Facing.SCALE)
	var size := float(f.stats.size_percent()) / 100.0
	var at := _ground(to_screen(f.pos), dir * GATE_REACH * size)
	# Held a little askew, so the wide face shows whichever way he charges.
	var half := _ground(Vector2.ZERO, Vector2(-dir.y, dir.x).rotated(GATE_SKEW) * GATE_SLAB.x * size)
	var deep := _ground(Vector2.ZERO, dir.rotated(GATE_SKEW) * GATE_THICK * size)
	var up := Vector2(0.0, -GATE_SLAB.y * size)
	var wood := STYLE.wood
	# The two standing faces a camera can see (the wide one and an end), then the top.
	var end := half if half.x * deep.y - half.y * deep.x < 0.0 else -half
	for face: Array in [[at - half, at + half, wood], [at + end - deep, at + end + deep, wood.darkened(0.25)]]:
		var a: Vector2 = face[0]
		var b: Vector2 = face[1]
		draw_colored_polygon(PackedVector2Array([a, b, b + up, a + up]), face[2])
		draw_polyline(PackedVector2Array([a, b, b + up, a + up, a]), STYLE.ink, 3.0)
		for k in 3:
			var band := up * (0.2 + 0.3 * k)
			draw_line(a + band, b + band, STYLE.ink, 4.0 * size)
	var top := PackedVector2Array([at - half - deep + up, at + half - deep + up, at + half + deep + up, at - half + deep + up])
	draw_colored_polygon(top, wood.lightened(0.15))
	draw_polyline(PackedVector2Array([top[0], top[1], top[2], top[3], top[0]]), STYLE.ink, 3.0)


## The floor marks of the boss reworks, all read from the sim: a red ring and a mark under the fighter a boss hunts
## (Throk), the heat building round an armor that glows (Azrakul), and the slabs of ice a troll raised (Frostgrim).
func _draw_boss_rework_floor() -> void:
	for f in sim.fighters:
		var unit := f.stats.unit
		if unit == null or f.status == FighterState.Status.KO:
			continue
		if unit.hunts and f.hunt_index >= 0 and f.hunt_index < sim.fighters.size():
			var prey := sim.fighters[f.hunt_index]
			var pulse := 0.5 + 0.5 * sin(sim.tick * 0.2)
			var at := to_screen(prey.pos)
			draw_set_transform(at, 0.0, Vector2(1.0, Y_SCALE))
			_arc(Vector2.ZERO, 46.0 + 4.0 * pulse, 0.0, TAU, 24, Color(STYLE.ink, 0.7), 7.0)
			_arc(Vector2.ZERO, 46.0 + 4.0 * pulse, 0.0, TAU, 24, Color(0.85, 0.12, 0.1, 0.85), 3.5)
			draw_set_transform(Vector2.ZERO)
			for k in 3:
				var a := TAU * k / 3.0 + sim.tick * 0.03
				_draw_flame(_ground(at, Vector2(cos(a), sin(a)) * 46.0), 14.0, [Color(0.9, 0.15, 0.1), Color(1.0, 0.5, 0.2)], 0.8, k)
		if unit.heat_max > 0 and f.boss_heat > 0:
			var share := float(f.boss_heat) / unit.heat_max
			var radius := 60.0 + 70.0 * share
			var glow := to_screen(f.pos)
			draw_set_transform(glow, 0.0, Vector2(1.0, Y_SCALE))
			_floor_wash(radius, Color(1.0, 0.35 + 0.3 * share, 0.1, 0.12 + 0.3 * share))
			_arc(Vector2.ZERO, radius, 0.0, TAU, 28, Color(1.0, 0.5, 0.15, 0.3 + 0.6 * share), 2.0 + 3.0 * share)
			draw_set_transform(Vector2.ZERO)
		if f.floor_on:
			_draw_burning_floor(f)
		var ring := BossRules.ring_radius_px(f)
		if ring > 0:
			# The closing ring: a wall of flames on its edge, and the floor outside it glows.
			var mid := to_screen(f.ring_center)
			draw_set_transform(mid, 0.0, Vector2(1.0, Y_SCALE))
			_arc(Vector2.ZERO, ring + RING_GLOW * 0.5, 0.0, TAU, 48, Color(RING_COLORS[0], 0.2 + 0.05 * sin(sim.tick * 0.12)), RING_GLOW)
			_arc(Vector2.ZERO, float(ring), 0.0, TAU, 48, Color(STYLE.ink, 0.7), 7.0)
			_arc(Vector2.ZERO, float(ring), 0.0, TAU, 48, Color(RING_COLORS[1], 0.9), 3.5)
			draw_set_transform(Vector2.ZERO)
			for k in RING_FLAMES:
				var a := TAU * k / RING_FLAMES + sim.tick * 0.004
				_draw_flame(_ground(mid, Vector2(cos(a), sin(a)) * ring), 20.0 + 6.0 * sin(k * 1.7), RING_COLORS, 0.85, k)
		if f.raised:
			var wisp := to_screen(f.pos)
			draw_set_transform(wisp, 0.0, Vector2(1.0, Y_SCALE))
			_floor_wash(34.0, Color(GHOST_COLOR, 0.22 + 0.08 * sin(sim.tick * 0.1)))
			_arc(Vector2.ZERO, 30.0, 0.0, TAU, 20, Color(GHOST_COLOR, 0.7), 2.0)
			draw_set_transform(Vector2.ZERO)
	if not scene_hides.is_valid():
		_draw_clutch_helpers()
	var k := 0
	var ice := STYLE.type_colors(&"ice")
	while k < sim.ice_walls.size():
		var r := Vector2i(sim.ice_walls[k], sim.ice_walls[k + 1]) * CombatSim.UNITS_PER_PX
		var e := Vector2i(sim.ice_walls[k] + sim.ice_walls[k + 2], sim.ice_walls[k + 1] + sim.ice_walls[k + 3]) * CombatSim.UNITS_PER_PX
		var life := sim.ice_walls[k + 4]
		var fade := clampf(life / 40.0, 0.0, 1.0)
		var a0 := to_screen(r)
		var b0 := to_screen(Vector2i(e.x, r.y))
		var c0 := to_screen(e)
		var d0 := to_screen(Vector2i(r.x, e.y))
		var rise := Vector2(0.0, -64.0)
		_inked(PackedVector2Array([d0, c0, c0 + rise, d0 + rise]), Color(ice[1], 0.9 * fade), 2.0)
		_inked(PackedVector2Array([c0, b0, b0 + rise, c0 + rise]), Color(ice[1].darkened(0.2), 0.9 * fade), 2.0)
		_inked(PackedVector2Array([a0 + rise, b0 + rise, c0 + rise, d0 + rise]), Color(ice[0], 0.85 * fade), 2.0)
		k += 5
	_draw_rubble()


## The heaps a rockfall left (CombatSim.rubble): squat blocks of broken stone, crumbling as their time runs out.
func _draw_rubble() -> void:
	var k := 0
	while k < sim.rubble.size():
		var r := Vector2i(sim.rubble[k], sim.rubble[k + 1]) * CombatSim.UNITS_PER_PX
		var e := Vector2i(sim.rubble[k] + sim.rubble[k + 2], sim.rubble[k + 1] + sim.rubble[k + 3]) * CombatSim.UNITS_PER_PX
		var fade := clampf(sim.rubble[k + 4] / 40.0, 0.0, 1.0)
		var a0 := to_screen(r)
		var b0 := to_screen(Vector2i(e.x, r.y))
		var c0 := to_screen(e)
		var d0 := to_screen(Vector2i(r.x, e.y))
		var rise := Vector2(0.0, -RUBBLE_RISE)
		var stone := STYLE.stone_light.lightened(0.3)
		_inked(PackedVector2Array([d0, c0, c0 + rise, d0 + rise]), Color(stone, fade), 2.0)
		_inked(PackedVector2Array([c0, b0, b0 + rise, c0 + rise]), Color(stone.darkened(0.3), fade), 2.0)
		_inked(PackedVector2Array([a0 + rise, b0 + rise, c0 + rise, d0 + rise]), Color(stone.lightened(0.12), fade), 2.0)
		# Broken boulders heaped on it and fallen at its foot, the same every frame.
		var mid := (a0 + c0) * 0.5
		for n in 5:
			var off := Vector2(((k * 7 + n * 13) % 23) - 11.0, ((k * 5 + n * 11) % 9) - 4.0)
			var size := 15.0 - n * 2.0
			var at := mid + rise + Vector2(off.x * 1.5, off.y - size * 0.6)
			_inked(PackedVector2Array([at + Vector2(-size, 0.0), at + Vector2(-size * 0.4, -size), at + Vector2(size * 0.6, -size * 0.8),
				at + Vector2(size, 0.1 * size), at + Vector2(0.2 * size, size * 0.6)]), Color(stone.lightened(0.1 * (n % 3)), fade), 2.0)
		for n in 3:
			_facet(d0.lerp(c0, 0.15 + 0.35 * n) + Vector2(0.0, 7.0), 5.0 + n, Color(stone.darkened(0.3), fade))
		k += 5


## Whiteout (UnitData.blizzard_phase): while a boss of the blizzard stands in its last phase, snow closes in round
## the fighter the HUD follows; only what is near can be seen.
func _draw_blizzard() -> void:
	var on := false
	for f in sim.fighters:
		var unit := f.stats.unit
		if unit != null and unit.blizzard_phase > 0 and f.boss_phase >= unit.blizzard_phase and f.status != FighterState.Status.KO and not f.dormant:
			on = true
	if not on or hud_fighter < 0 or hud_fighter >= sim.fighters.size():
		return
	var at := to_screen(sim.fighters[hud_fighter].pos) - Vector2(0.0, 40.0)
	var far := view_size().length() * 1.2
	if _blizzard_veil == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, BLIZZARD_CLEAR / far, minf(0.95, BLIZZARD_CLEAR * 2.2 / far), 1.0])
		g.colors = PackedColorArray([Color(BLIZZARD_COLOR, 0.0), Color(BLIZZARD_COLOR, 0.0), Color(BLIZZARD_COLOR, BLIZZARD_ALPHA),
			Color(BLIZZARD_COLOR, BLIZZARD_ALPHA)])
		_blizzard_veil = GradientTexture2D.new()
		_blizzard_veil.gradient = g
		_blizzard_veil.fill = GradientTexture2D.FILL_RADIAL
		_blizzard_veil.fill_from = Vector2(0.5, 0.5)
		_blizzard_veil.fill_to = Vector2(1.0, 0.5)
		_blizzard_veil.width = 256
		_blizzard_veil.height = 256
	draw_texture_rect(_blizzard_veil, Rect2(at - Vector2(far, far), Vector2(far, far) * 2.0), false)
	for k in 40:
		var a := k * 2.399 + sim.tick * 0.004
		var d := BLIZZARD_CLEAR * (0.5 + 1.1 * fposmod(k * 0.37 + sim.tick * 0.006, 1.0))
		var s := at + Vector2(cos(a), sin(a) * 0.7) * d
		draw_line(s, s + Vector2(-34.0, 12.0), Color(BLIZZARD_COLOR, 0.5), 2.0)


## The doubles' whisper (BossRules.whisper_of): each living double says the boss's next move over its head, through
## the dark, and a breath sounds once a move.
func _draw_whispers() -> void:
	for f in sim.fighters:
		if f.status == FighterState.Status.KO or f.dormant:
			continue
		var line := BossRules.whisper_of(f)
		if line == "":
			if _whispered.get(f, -1) != -1 and f.status != FighterState.Status.ACTION:
				_whispered.erase(f)
			continue
		var doubles := BossRules.whisperers(sim, f)
		if doubles.is_empty():
			continue
		if _whispered.get(f, -1) != f.action_serial:
			_whispered[f] = f.action_serial
			if play_sounds:
				SoundPlayer.sfx(&"cue_breath", WHISPER_VOLUME * _hearing(doubles[0].pos), WHISPER_PITCH)
		var grow := clampf(f.action_tick / 12.0, 0.0, 1.0)
		for d in doubles:
			var text := "\u201c%s\u2026\u201d" % line
			var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			var at := to_screen(d.pos) - Vector2(width / 2.0, 118.0 + 6.0 * sin(sim.tick * 0.12))
			_text(at, text, 15, Color(WHISPER_COLOR, 0.95 * grow))


## The Veil of Ash (UnitData.veil_phase): the room goes dark but for a pool round the fighter the HUD follows. An
## Unbound boss (UnitData.unbound_phase) lights the whole room with its fire instead.
func _draw_veils() -> void:
	var dark := false
	var lit := false
	for f in sim.fighters:
		var unit := f.stats.unit
		if unit == null or f.status == FighterState.Status.KO or f.dormant:
			continue
		if unit.veil_phase > 0 and f.boss_phase >= unit.veil_phase:
			dark = true
		if BossRules.unbound(f):
			lit = true
	if lit:
		draw_rect(Rect2(Vector2.ZERO, view_size()), Color(UNBOUND_LIGHT, UNBOUND_ALPHA * (0.8 + 0.2 * sin(sim.tick * 0.09))))
	if not dark or hud_fighter < 0 or hud_fighter >= sim.fighters.size():
		return
	var at := to_screen(sim.fighters[hud_fighter].pos) - Vector2(0.0, 40.0)
	var far := view_size().length() * 1.2
	if _ash_veil == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, VEIL_CLEAR / far, minf(0.95, VEIL_CLEAR * 2.0 / far), 1.0])
		g.colors = PackedColorArray([Color(VEIL_COLOR, 0.0), Color(VEIL_COLOR, 0.0), Color(VEIL_COLOR, VEIL_ALPHA), Color(VEIL_COLOR, VEIL_ALPHA)])
		_ash_veil = GradientTexture2D.new()
		_ash_veil.gradient = g
		_ash_veil.fill = GradientTexture2D.FILL_RADIAL
		_ash_veil.fill_from = Vector2(0.5, 0.5)
		_ash_veil.fill_to = Vector2(1.0, 0.5)
		_ash_veil.width = 256
		_ash_veil.height = 256
	draw_texture_rect(_ash_veil, Rect2(at - Vector2(far, far), Vector2(far, far) * 2.0), false)
	for k in 30:
		var a := k * 2.399
		var d := VEIL_CLEAR * (0.4 + 1.2 * fposmod(k * 0.37, 1.0))
		var fall := fposmod(sim.tick * 0.6 + k * 53.0, 220.0)
		var s := at + Vector2(cos(a) * d, sin(a) * d * 0.7 - 110.0 + fall)
		draw_circle(s, 2.0, Color(0.75, 0.7, 0.8, 0.45))


## In a dungeon, Skarn's eggs and Nyssara's crystals (the world's painter draws its own): an egg is a speckled oval that
## shivers, a crystal a tall faceted shard.
func _draw_clutch_helpers() -> void:
	for f in sim.fighters:
		var unit := f.stats.unit
		if unit == null or f.status == FighterState.Status.KO or not (unit.id == &"dragon_egg" or unit.id == &"frost_crystal" or unit.id == &"forge_anvil"):
			continue
		var at := to_screen(f.pos)
		draw_circle(at + Vector2(0.0, 6.0), 22.0, Color(0, 0, 0, 0.25))
		if unit.id == &"forge_anvil":
			_draw_forge_anvil(f, at)
			continue
		if unit.id == &"dragon_egg":
			var shiver := sin(sim.tick * 0.5) * 1.5
			var pts := PackedVector2Array()
			for k in 14:
				var a := TAU * k / 14.0
				pts.append(at + Vector2(cos(a) * 17.0 + shiver, sin(a) * 24.0 - 22.0))
			_inked(pts, Color(0.86, 0.55, 0.22), 2.5)
			for k in 4:
				draw_circle(at + Vector2(-6.0 + 5.0 * k + shiver, -26.0 + 4.0 * ((k * 7) % 3)), 3.0, Color(0.6, 0.3, 0.12))
		else:
			var ice := STYLE.type_colors(&"ice")
			var glint := 0.6 + 0.4 * sin(sim.tick * 0.1 + f.pos.x)
			_inked(PackedVector2Array([at + Vector2(0, -78), at + Vector2(16, -34), at + Vector2(0, 0), at + Vector2(-16, -34)]), Color(ice[0], 0.9), 2.5)
			_inked(PackedVector2Array([at + Vector2(0, -78), at + Vector2(16, -34), at + Vector2(0, -26)]), Color(ice[1], 0.9), 2.0)
			draw_circle(at + Vector2(-4, -50), 3.0 * glint, Color(1, 1, 1, 0.9))


## Azrakul's forge anvil: a black anvil on a block, its face white-hot. The glow swells while it winds a fireball up.
func _draw_forge_anvil(f: FighterState, at: Vector2) -> void:
	var fire := STYLE.type_colors(&"fire")
	var charge := 0.0
	if f.status == FighterState.Status.ACTION and f.action != null and f.action_tick < f.action.startup:
		charge = float(f.action_tick) / maxf(1.0, f.action.startup)
	var heat := 0.55 + 0.15 * sin(sim.tick * 0.12 + f.pos.x) + 0.3 * charge
	var iron := STYLE.iron.darkened(0.2)
	var k := ANVIL_SCALE
	# The block, the waist, the body with its horn, the hot face.
	_inked(PackedVector2Array([at + Vector2(-20, 0) * k, at + Vector2(20, 0) * k, at + Vector2(16, -14) * k, at + Vector2(-16, -14) * k]), iron.darkened(0.3), 3.0)
	_inked(PackedVector2Array([at + Vector2(-9, -14) * k, at + Vector2(9, -14) * k, at + Vector2(12, -30) * k, at + Vector2(-12, -30) * k]), iron.darkened(0.15), 3.0)
	_inked(PackedVector2Array([at + Vector2(-26, -30) * k, at + Vector2(22, -30) * k, at + Vector2(40, -38) * k, at + Vector2(22, -46) * k, at + Vector2(-26, -46) * k]), iron, 3.0)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-24, -46) * k, at + Vector2(21, -46) * k, at + Vector2(21, -40) * k, at + Vector2(-24, -40) * k]),
		Color(fire[0].lerp(Color.WHITE, 0.5 * heat), 0.95))
	draw_circle(at + Vector2(-2, -46) * k, (20.0 + 16.0 * charge) * k, Color(fire[1], 0.14 + 0.2 * heat))
	if charge > 0.0:
		_draw_flame(at + Vector2(-2, -46) * k, 12.0 + 18.0 * charge, [fire[0], fire[1]], 0.9, int(f.pos.x))


## The Frost Beam: bright lines from point to point with a pulse at every bounce.
func _draw_beams() -> void:
	for bm in _beams:
		var t := float(bm.age) / BEAM_LIFE
		var alpha := 1.0 - t
		var ice := STYLE.type_colors(&"ice")
		var pts: Array = bm.points
		for k in range(1, pts.size()):
			var a := to_screen(pts[k - 1]) + Vector2(0.0, -40.0)
			var b := to_screen(pts[k]) + Vector2(0.0, -40.0)
			draw_line(a, b, Color(STYLE.ink, 0.6 * alpha), 12.0 * (1.0 - t * 0.5))
			draw_line(a, b, Color(ice[0], alpha), 7.0 * (1.0 - t * 0.5))
			draw_line(a, b, Color(1, 1, 1, alpha), 2.5)
			draw_circle(b, 12.0 * (1.0 - t * 0.5), Color(ice[1], alpha))


## Party heals: a ring of light spreading over the healed area with motes
## rising from its edge, and a column of light and a turning sparkle on each
## ally it heals.
func _draw_heal_waves() -> void:
	for hw in _heal_waves:
		var t := float(hw.age) / HEAL_WAVE_LIFE
		var alpha := 1.0 - t
		var ground := to_screen(hw.pos)
		var colors: Array = hw.colors
		if hw.radius <= 0.0:
			var w := 16.0 * (1.0 - t * 0.5)
			var height := HEAL_COLUMN_HEIGHT * minf(t * 3.0, 1.0)
			draw_colored_polygon(PackedVector2Array([ground + Vector2(-w, 0), ground + Vector2(w, 0),
				ground + Vector2(w * 0.4, -height), ground + Vector2(-w * 0.4, -height)]), Color(colors[1], 0.3 * alpha))
			for k in 4:
				var a: float = TAU * k / 4.0 + hw.age * 0.25
				var at := ground + Vector2(cos(a) * w, sin(a) * w * Y_SCALE) - Vector2(0, t * height)
				_draw_heal_cross(at, 4.0, Color(colors[1], alpha))
			continue
		var radius: float = hw.radius * (0.25 + 0.75 * minf(t * 2.5, 1.0))
		draw_set_transform(ground, 0.0, Vector2(1.0, Y_SCALE))
		_floor_wash(radius, Color(colors[0], 0.18 * alpha))
		_arc(Vector2.ZERO, radius, 0.0, TAU, 0, Color(STYLE.ink, 0.5 * alpha), 6.0)
		_arc(Vector2.ZERO, radius, 0.0, TAU, 0, Color(colors[1], alpha), 3.0)
		_arc(Vector2.ZERO, radius * 0.7, 0.0, TAU, 0, Color(colors[1], 0.4 * alpha), 2.0)
		draw_set_transform(Vector2.ZERO)
		for k in 8:
			var a := TAU * k / 8.0 + 0.3
			var at := _ground(ground, Vector2(cos(a), sin(a)) * radius) - Vector2(0, t * 34.0)
			_draw_heal_cross(at, 5.0 * (1.0 - t * 0.5), Color(colors[1], alpha))


## The cast indicator: every Skill button a fighter holds past the tap shows where the Skill will go (a line for
## a projectile, a circle for an area, a cone, an arrow for a dash, a ring on the chosen ally for an aimed heal),
## in its element's colors. View only (CastIndicator reads the sim).
func _draw_cast_indicators() -> void:
	for i in sim.fighters.size():
		var f := sim.fighters[i]
		for k in 4:
			if f.status == FighterState.Status.KO or not CastIndicator.showing(sim, f, k):
				continue
			_draw_cast_shape(f, CastIndicator.describe(sim, f, k), CastIndicator.skill_of(f, k))


func _draw_cast_shape(f: FighterState, d: Dictionary, a: ActionData) -> void:
	if d.is_empty():
		return
	var colors: Array = SkillShapes.colors_of(a, f.stats)
	var pulse := 0.65 + 0.2 * sin(sim.tick * 0.3)
	var feet := to_screen(f.pos)
	var dir: Vector2 = Vector2(Facing.VECTORS[d.dir]) / Facing.SCALE
	var core: Color = Color(colors[1], pulse)
	var edge := Color(STYLE.ink, 0.5)
	match d.shape:
		CastIndicator.SHAPE_LINE, CastIndicator.SHAPE_ARROW:
			var tip := _ground(feet, dir * float(d.length))
			draw_line(feet, tip, edge, 7.0)
			draw_line(feet, tip, core, 3.0)
			var side := Vector2(-dir.y, dir.x) * 10.0
			var back := dir * 14.0
			var head := PackedVector2Array([tip, _ground(tip, -back + side), _ground(tip, -back - side)])
			draw_colored_polygon(head, core)
		CastIndicator.SHAPE_CONE:
			var length: float = d.length
			var half: float = length * float(d.cone) / 100.0
			var side2 := Vector2(-dir.y, dir.x)
			var pts := PackedVector2Array([feet, _ground(feet, dir * length + side2 * half), _ground(feet, dir * length - side2 * half)])
			draw_colored_polygon(pts, Color(colors[0], 0.25 * pulse))
			draw_polyline(PackedVector2Array([pts[1], pts[0], pts[2]]), core, 2.0)
		CastIndicator.SHAPE_CIRCLE:
			var at := _ground(feet, dir * float(d.center))
			var r: float = d.radius
			draw_set_transform(at, 0.0, Vector2(1.0, Y_SCALE))
			_floor_wash(r, Color(colors[0], 0.16 * pulse))
			_arc(Vector2.ZERO, r, 0.0, TAU, 0, edge, 5.0)
			_arc(Vector2.ZERO, r, 0.0, TAU, 0, core, 2.5)
			draw_set_transform(Vector2.ZERO)
		CastIndicator.SHAPE_RING:
			var ring_at := to_screen(sim.fighters[d.target].pos)
			var rr := float(sim.fighters[d.target].stats.radius()) + 8.0
			draw_set_transform(ring_at, 0.0, Vector2(1.0, Y_SCALE))
			_arc(Vector2.ZERO, rr, 0.0, TAU, 0, edge, 5.0)
			_arc(Vector2.ZERO, rr, 0.0, TAU, 0, core, 2.5)
			draw_set_transform(Vector2.ZERO)
			_draw_heal_cross(ring_at - Vector2(0, rr * 2.2), 5.0, core)


## A small cross of light (a heal mote).
func _draw_heal_cross(at: Vector2, size: float, color: Color) -> void:
	draw_line(at - Vector2(0, size), at + Vector2(0, size), Color(STYLE.ink, 0.5 * color.a), 4.0)
	draw_line(at - Vector2(size * 0.7, 0), at + Vector2(size * 0.7, 0), Color(STYLE.ink, 0.5 * color.a), 4.0)
	draw_line(at - Vector2(0, size), at + Vector2(0, size), color, 2.0)
	draw_line(at - Vector2(size * 0.7, 0), at + Vector2(size * 0.7, 0), color, 2.0)


## Every boss stands on a crown of light (review 2026-11-06: Snaggle and Gutrot
## read as ordinary goblins): a dark crimson wash on the floor, a ring and
## BOSS_MARK_TEETH spikes pointing out like a crown's, slowly turning. View only,
## so the boss's size and reach stay its data's.
func _draw_boss_mark(f: FighterState, feet: Vector2) -> void:
	var r := float(f.stats.radius()) * BOSS_MARK_REACH
	var color := STYLE.health
	var pulse := 0.75 + 0.25 * sin(sim.tick * 0.08)
	draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
	_floor_wash(r, Color(color.darkened(0.3), BOSS_MARK_ALPHA * pulse))
	_arc(Vector2.ZERO, r, 0.0, TAU, 0, Color(STYLE.ink, 0.6), 5.0)
	_arc(Vector2.ZERO, r, 0.0, TAU, 0, Color(color, 0.85 * pulse), 2.5)
	var turn := sim.tick * 0.01
	for k in BOSS_MARK_TEETH:
		var a := turn + TAU * k / BOSS_MARK_TEETH
		var dir := Vector2(cos(a), sin(a))
		var side := dir.orthogonal()
		var tooth := PackedVector2Array([dir * r + side * 7.0, dir * (r + BOSS_MARK_TOOTH), dir * r - side * 7.0])
		draw_colored_polygon(tooth, Color(STYLE.grace, 0.9 * pulse))
		draw_polyline(PackedVector2Array([tooth[0], tooth[1], tooth[2]]), Color(STYLE.ink, 0.7), 1.5)
	draw_set_transform(Vector2.ZERO)


## A Champion's ring and an Elite's doubled ring with spikes under the feet, in the
## style's colors, so the rank reads before the soldier's size does. View only.
func _draw_rank_mark(f: FighterState, feet: Vector2) -> void:
	var elite: bool = f.stats.unit.rank >= 2
	var r := float(f.stats.radius()) * RANK_MARK_REACH
	# Bone for a Champion, gold for an Elite: never red, so it never reads as the enemy ring. Where rings show the
	# sides (team_rings, the sieges) gold is ours: an enemy Elite's mark is the enemy's red, never gold.
	var hostile := _hostile_side(f)
	var color := (STYLE.team_colors[1] if hostile else STYLE.grace) if elite else STYLE.bone
	var pulse := 0.85 + 0.15 * sin(sim.tick * 0.08)
	draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
	_arc(Vector2.ZERO, r, 0.0, TAU, 0, Color(STYLE.ink, 0.6), RANK_MARK_WIDTH + 3.0)
	_arc(Vector2.ZERO, r, 0.0, TAU, 0, Color(color, RANK_MARK_ALPHA * pulse), RANK_MARK_WIDTH)
	if elite:
		_floor_wash(r, Color(STYLE.ink if hostile else STYLE.grace_dark, 0.18 * pulse))
		_arc(Vector2.ZERO, r * 0.86, 0.0, TAU, 0, Color(color, RANK_MARK_ALPHA * 0.6), 1.5)
		for k in RANK_MARK_TEETH:
			var a := PI * 0.5 + TAU * k / RANK_MARK_TEETH
			var dir := Vector2(cos(a), sin(a))
			var side := dir.orthogonal()
			var tooth := PackedVector2Array([dir * r + side * 5.0, dir * (r + RANK_MARK_TOOTH), dir * r - side * 5.0])
			draw_colored_polygon(tooth, Color(color, pulse))
			draw_polyline(PackedVector2Array([tooth[0], tooth[1], tooth[2]]), Color(STYLE.ink, 0.7), 1.5)
	draw_set_transform(Vector2.ZERO)


## A mini-boss (a soldier guarding a side room's gold) wears a turning crown of gold teeth outside its rank's mark,
## over a gold wash: smaller than a boss's and never red, so it reads as "the one with the treasure". View only.
func _draw_mini_boss_mark(f: FighterState, feet: Vector2) -> void:
	var r := float(f.stats.radius()) * MINI_BOSS_MARK_REACH
	var pulse := 0.8 + 0.2 * sin(sim.tick * 0.08)
	draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
	_floor_wash(r, Color(STYLE.grace_dark, 0.3 * pulse))
	_arc(Vector2.ZERO, r, 0.0, TAU, 0, Color(STYLE.ink, 0.6), 4.5)
	_arc(Vector2.ZERO, r, 0.0, TAU, 0, Color(STYLE.grace, 0.9 * pulse), 2.0)
	var turn := -sim.tick * 0.012
	for k in MINI_BOSS_MARK_TEETH:
		var a := turn + TAU * k / MINI_BOSS_MARK_TEETH
		var dir := Vector2(cos(a), sin(a))
		var side := dir.orthogonal()
		var tooth := PackedVector2Array([dir * r + side * 5.0, dir * (r + RANK_MARK_TOOTH), dir * r - side * 5.0])
		draw_colored_polygon(tooth, Color(STYLE.grace, pulse))
		draw_polyline(PackedVector2Array([tooth[0], tooth[1], tooth[2]]), Color(STYLE.ink, 0.7), 1.5)
	draw_set_transform(Vector2.ZERO)


## The Health bar of every boss that is awake, at the top of the screen: its
## name, Health, the ward Barrier its acolytes feed it, and a notch where its
## next phases start.
func _draw_boss_bars() -> void:
	_hud_corner(Vector2(640, 0))
	var row := 0
	for f in sim.fighters:
		if not BossRules.is_boss(f) or f.dormant or f.status == FighterState.Status.KO:
			continue
		var unit := f.stats.unit
		var pos := Vector2(640.0 - BOSS_BAR.x / 2.0, 44.0 + 62.0 * row)
		row += 1
		var name := unit.display_name
		var god := god_unit != &"" and unit.id == god_unit
		var width := _title_font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		_title(Vector2(640.0 - width / 2.0, pos.y - 8.0), name, 24, STYLE.grace)
		_draw_frame(Rect2(pos, BOSS_BAR))
		if god:
			_draw_god_trim(pos)
		var share := float(f.health_milli) / maxf(f.max_health() * 1000.0, 1.0)
		draw_rect(Rect2(pos, Vector2(BOSS_BAR.x * share, BOSS_BAR.y)), STYLE.health)
		draw_rect(Rect2(pos, Vector2(BOSS_BAR.x * share, 5)), STYLE.health.lightened(0.25))
		for k in range(f.boss_phase, unit.phases.size()):
			var x := pos.x + BOSS_BAR.x * unit.phases[k].health_percent / 100.0
			if unit.phases[k].health_percent < 100:
				draw_line(Vector2(x, pos.y - 2), Vector2(x, pos.y + BOSS_BAR.y + 2), Color(STYLE.bone, 0.8), 2.0)
		if unit.ward_max > 0 and f.barrier() > 0:
			var ward := BOSS_BAR.x * minf(float(f.barrier()) / unit.ward_max, 1.0)
			draw_rect(Rect2(pos + Vector2(0, BOSS_BAR.y - 6), Vector2(ward, 8)), STYLE.barrier)
			_text(pos + Vector2(BOSS_BAR.x - 150, BOSS_BAR.y + 18), "Ward %d" % f.barrier(), 14,
				STYLE.barrier.lightened(0.5))
		_text(pos + Vector2(6, 15), "%d / %d" % [f.health(), f.max_health()], 14)
		if unit.molt_hits > 0 and unit.molt_max > 0:
			var scales := unit.molt_max * (MOLT_SCALE.x + MOLT_GAP) - MOLT_GAP
			_draw_molt_bar(f, Vector2(640.0 - scales / 2.0, pos.y + BOSS_BAR.y + 8.0))
	_hud_plain()


## The molt bar: one scale for each crack the boss can take. A cracked scale glows and is split; the next one
## fills as hits land on the boss.
func _draw_molt_bar(f: FighterState, pos: Vector2) -> void:
	var unit := f.stats.unit
	for k in unit.molt_max:
		var rect := Rect2(pos + Vector2(k * (MOLT_SCALE.x + MOLT_GAP), 0.0), MOLT_SCALE)
		var mid := rect.position + rect.size * 0.5
		var shape := PackedVector2Array([Vector2(rect.position.x, mid.y), Vector2(mid.x, rect.position.y),
				Vector2(rect.end.x, mid.y), Vector2(mid.x, rect.end.y)])
		draw_colored_polygon(shape, Color(STYLE.ink, 0.85))
		if k < f.molt_cracks:
			draw_colored_polygon(shape, MOLT_COLORS[1].lerp(Color.WHITE, 0.15 + 0.15 * sin(sim.tick * 0.15 + k)))
			draw_line(Vector2(mid.x - 5.0, rect.position.y), Vector2(mid.x + 1.0, mid.y), STYLE.ink, 2.0)
			draw_line(Vector2(mid.x + 1.0, mid.y), Vector2(mid.x - 3.0, rect.end.y), STYLE.ink, 2.0)
		elif k == f.molt_cracks and f.molt_count > 0:
			var share := float(f.molt_count) / unit.molt_hits
			var half := rect.size * 0.5 * share
			draw_colored_polygon(PackedVector2Array([Vector2(mid.x - half.x, mid.y), Vector2(mid.x, mid.y - half.y),
					Vector2(mid.x + half.x, mid.y), Vector2(mid.x, mid.y + half.y)]), MOLT_COLORS[0])
		shape.append(shape[0])
		draw_polyline(shape, Color(STYLE.bone, 0.8), 1.5)
	var end := pos.x + unit.molt_max * (MOLT_SCALE.x + MOLT_GAP) + 4.0
	var faster := BossRules.molt_percent(f)
	_text(Vector2(end, pos.y + 11.0), "Scales" if faster <= 0 else "Scales cracked: %d%% faster" % faster, 13,
		Color(STYLE.bone, 0.9))


## Each god's bar: frame color, pip color and the shape at both ends (horn, thorn, fang, block, flame, spike).
const GOD_BAR_THEMES := {
	&"aurelion": {"frame": Color(0.98, 0.82, 0.36), "pip": Color(1.0, 0.95, 0.6), "end": &"horn"},
	&"morwen": {"frame": Color(0.7, 0.55, 0.95), "pip": Color(0.88, 0.8, 1.0), "end": &"thorn"},
	&"gorthak": {"frame": Color(0.8, 0.18, 0.14), "pip": Color(1.0, 0.5, 0.35), "end": &"fang"},
	&"ulgrim": {"frame": Color(0.62, 0.6, 0.56), "pip": Color(0.85, 0.9, 0.7), "end": &"block"},
	&"zul_vahar": {"frame": Color(0.95, 0.4, 0.12), "pip": Color(1.0, 0.8, 0.3), "end": &"flame"},
	&"skrabba": {"frame": Color(0.62, 0.4, 0.16), "pip": Color(0.7, 0.85, 0.35), "end": &"spike"},
}


## What sets a god's bar apart: a double frame in the god's color with a shape at both ends, a line under the name and
## a pip for each of the fight's phases (the one the god is in lit).
func _draw_god_trim(pos: Vector2) -> void:
	var theme: Dictionary = GOD_BAR_THEMES.get(god_id, GOD_BAR_THEMES[&"aurelion"])
	var gold: Color = theme.frame
	var rect := Rect2(pos, BOSS_BAR).grow(5.0)
	draw_rect(rect, Color(gold, 0.9), false, 2.0)
	draw_rect(Rect2(pos, BOSS_BAR).grow(9.0), Color(gold, 0.35), false, 1.0)
	for side in [-1.0, 1.0]:
		var x := (rect.position.x - 4.0) if side < 0.0 else (rect.end.x + 4.0)
		var mid := rect.position.y + rect.size.y * 0.5
		var pts := PackedVector2Array()
		match theme["end"]:
			&"thorn":
				pts = PackedVector2Array([Vector2(x, mid - 14.0), Vector2(x + side * 8.0, mid - 6.0), Vector2(x + side * 22.0, mid - 2.0), Vector2(x + side * 8.0, mid + 2.0), Vector2(x + side * 20.0, mid + 12.0), Vector2(x, mid + 14.0)])
			&"fang":
				pts = PackedVector2Array([Vector2(x, mid - 14.0), Vector2(x + side * 14.0, mid - 10.0), Vector2(x + side * 6.0, mid), Vector2(x + side * 14.0, mid + 10.0), Vector2(x, mid + 14.0)])
			&"block":
				pts = PackedVector2Array([Vector2(x, mid - 14.0), Vector2(x + side * 16.0, mid - 14.0), Vector2(x + side * 16.0, mid + 14.0), Vector2(x, mid + 14.0)])
			&"flame":
				pts = PackedVector2Array([Vector2(x, mid + 14.0), Vector2(x + side * 2.0, mid - 2.0), Vector2(x + side * 10.0, mid - 8.0), Vector2(x + side * 8.0, mid - 20.0), Vector2(x - side * 4.0, mid - 6.0), Vector2(x - side * 6.0, mid + 4.0)])
			&"spike":
				pts = PackedVector2Array([Vector2(x, mid - 12.0), Vector2(x + side * 10.0, mid - 16.0), Vector2(x + side * 24.0, mid), Vector2(x + side * 10.0, mid + 16.0), Vector2(x, mid + 12.0)])
			_:
				pts = PackedVector2Array([Vector2(x, mid - 12.0), Vector2(x + side * 18.0, mid), Vector2(x, mid + 12.0), Vector2(x - side * 4.0, mid)])
		draw_colored_polygon(pts, gold)
		var edge := pts.duplicate()
		edge.append(pts[0])
		draw_polyline(edge, STYLE.ink, 1.5)
	var mid_x := pos.x + BOSS_BAR.x * 0.5
	draw_line(Vector2(mid_x - 90.0, pos.y - 6.0), Vector2(mid_x + 90.0, pos.y - 6.0), Color(gold, 0.7), 2.0)
	if god_phase.is_valid():
		var ph: Vector2i = god_phase.call()
		draw_rect(Rect2(mid_x - ph.y * 11.0 - 4.0, pos.y + BOSS_BAR.y + 9.0, ph.y * 22.0 + 8.0, 22.0), Color(STYLE.ink, 0.75))
		for k in ph.y:
			var c := Vector2(mid_x + (k - (ph.y - 1) / 2.0) * 22.0, pos.y + BOSS_BAR.y + 20.0)
			draw_circle(c, 6.0, Color(STYLE.ink, 0.8))
			draw_circle(c, 4.5, theme.pip if k < ph.x else Color(gold, 0.25))


## A fallen player's tombstone: a stone slab with a cross that cracks a little
## more with every hit a teammate lands, until it breaks and the player rises.
func _draw_tombstone(f: FighterState, feet: Vector2) -> void:
	var total := maxi(1, sim.config.tombstone_hits)
	var taken := total - f.tombstone_hits_left
	var stone := Color(STYLE.bone).darkened(0.4)
	var w := 17.0
	var h := 46.0
	var shake := Vector2(sin(sim.tick * 1.7) * 1.5, 0.0) if _hold_of(f) > 0 else Vector2.ZERO
	var base := feet + shake
	var outline := PackedVector2Array()
	outline.append(base + Vector2(-w, 0))
	outline.append(base + Vector2(-w, -h + w))
	for k in range(1, 8):
		var a := PI + PI * k / 8.0
		outline.append(base + Vector2(cos(a) * w, -h + w + sin(a) * w))
	outline.append(base + Vector2(w, -h + w))
	outline.append(base + Vector2(w, 0))
	draw_colored_polygon(PackedVector2Array([base + Vector2(-w - 5, 0), base + Vector2(0, 7), base + Vector2(w + 5, 0), base + Vector2(0, -7)]),
		Color(STYLE.ink, 0.5))
	draw_colored_polygon(outline, stone)
	draw_polyline(outline, STYLE.ink, 2.5)
	var c := base + Vector2(0, -h * 0.62)
	draw_line(c + Vector2(0, -9), c + Vector2(0, 10), STYLE.ink, 3.0)
	draw_line(c + Vector2(-6, -3), c + Vector2(6, -3), STYLE.ink, 3.0)
	# One more crack per hit taken, from the top down.
	for k in taken:
		var side := -1.0 if k % 2 == 0 else 1.0
		var y := -h + 6.0 + k * (h - 10.0) / total
		var from := base + Vector2(side * (w - 1.0), y)
		var mid := from + Vector2(-side * 7.0, 8.0)
		var to := mid + Vector2(side * 4.0, 7.0)
		draw_polyline(PackedVector2Array([from, mid, to]), STYLE.ink, 2.0)


## Over a pile of bones: a ring filling as the time until it gets up runs out.
## Hitting the pile breaks the ring.
func _draw_rise_timer(f: FighterState, feet: Vector2) -> void:
	var total := f.stats.revive_ticks()
	if total <= 0:
		return
	var at := feet - Vector2(0, 26.0)
	var left := float(f.bones_ticks) / total
	_arc(at, 9.0, 0.0, TAU, 24, Color(STYLE.ink, 0.7), 5.0)
	_arc(at, 9.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - left), 24, STYLE.bone, 3.0)


## While parrying: a ring around the fighter, shaped by the parry's look
## (art/style/effects.tres): plain, the improved parry's yellow flash (a
## crackling ring with sparks) or the magic parry's purple bubble.
func _draw_parry(f: FighterState, feet: Vector2) -> void:
	var mid := feet - Vector2(0, _head_top(f) * 0.55)
	var r := _head_top(f) * 0.6
	match LOOKS.defense_shape(f.action.id):
		&"flash":
			# Bright for its first frames, then a flickering ring with sparks.
			var fresh := f.action_tick - f.action.startup < 3
			_facet(mid, r, Color(STYLE.parry_flash, 0.35 if fresh else 0.12))
			_arc(mid, r, 0.0, TAU, 32, STYLE.parry_flash, 5.0 if fresh else 3.0)
			for k in 4:
				var a := TAU * k / 4.0 + sim.tick * 0.3
				var at := mid + Vector2(cos(a), sin(a)) * r
				_draw_bolt(at, at + Vector2(cos(a), sin(a)) * 12.0, STYLE.parry_flash, 2.0, sim.tick + k)
		&"bubble":
			# A wobbling bubble with a highlight.
			var wobble := sin(sim.tick * 0.35) * 2.0
			_facet(mid, r + 4.0 + wobble, Color(STYLE.parry_magic, 0.22))
			_arc(mid, r + 4.0 + wobble, 0.0, TAU, 32, STYLE.parry_magic, 3.0)
			_arc(mid + Vector2(-r * 0.3, -r * 0.3), r * 0.45, PI * 1.05, PI * 1.45, 8,
				Color(1, 1, 1, 0.6), 2.0)
		_:
			_arc(mid, r, 0.0, TAU, 32, STYLE.parry, 4.0)


## An area attack around its user, shaped by its look (art/style/effects.tres):
## a ring spreading to its radius on the ground, and the shape's own pieces
## (cracks and rocks for a quake, blades for a spin, columns of light...).
## Spells mark their reach while they charge in SF.
func _draw_area_strike(f: FighterState, feet: Vector2) -> void:
	if f.status != FighterState.Status.ACTION or f.action.area_radius <= 0:
		return
	if SuperStages.owns(f.action):
		return  # A restaged Super draws its whole look, its true reach ring included (SuperStages).
	var a := f.action
	var shape := LOOKS.area_shape(a.id)
	var colors: Array = SkillShapes.colors_of(a, f.stats)
	var full := float(sim.area_radius_of(f))
	if f.phase() == FighterState.Phase.STARTUP:
		_draw_area_charge(shape, f, feet, full, colors)
		return
	# AF and the first frames after it: the strike and the shockwave.
	var since := f.action_tick - a.startup
	var fade := 10
	if since >= a.active + fade:
		return
	var t := clampf(float(since + 1) / a.active, 0.0, 1.0)
	var alpha := 1.0 if since < a.active else 1.0 - float(since - a.active) / fade
	var radius := full * (0.3 + 0.7 * t)
	# Larger by rung (skill look pass): a faint band past the true reach, which keeps its inked ring.
	var size_rung := SkillShapes.size_rung(a, f.stats)
	_shapes.draw_overdraw(feet, radius, ImpactWeight.area_outer(radius, size_rung, ViewSettings.reduced_effects_on()),
		colors, alpha)
	if shape in [&"sweep", &"gale"]:
		# Kicks reach little past the body: draw them at least this wide so they
		# show around the fighter (review 2026-11-06: Leg Sweep and Hurricane Kick
		# hid behind the legs). View only.
		radius = maxf(radius, BODY_AREA_MIN_RADIUS * (0.6 + 0.4 * t))
	var tick := f.action_tick
	match shape:
		&"quake":
			# The ground breaks (art revamp 2026-11-06, Ricardo: the earthquake was quirky):
			# dark fissures tear out from the feet to the full radius in the first frames
			# and stay while it fades, a dust shockwave rolls outward, and rocks are thrown
			# up and fall back with their shadows. No hard ring: the dust is the edge.
			var tear := clampf(float(since + 1) / QUAKE_TEAR_TICKS, 0.0, 1.0)
			var reach := full * (0.15 + 0.85 * (1.0 - (1.0 - tear) * (1.0 - tear)))
			for k in QUAKE_FISSURES:
				var ang := TAU * k / QUAKE_FISSURES + (_hash(a.area_radius, k) - 0.5) * 0.6
				var length := reach * (0.7 + 0.3 * _hash(k, 31))
				var mid := PackedVector2Array()
				var widths := PackedFloat32Array()
				for n in 8:
					var u := n / 7.0
					var bend := ang + (_hash(k, n + 40) - 0.5) * 0.5 * u
					var dir := Vector2(cos(bend), sin(bend))
					mid.append(_ground(feet, dir * (length * u + 6.0) + dir.orthogonal() * (_hash(k, n + 50) - 0.5) * FISSURE_JAG * u))
					widths.append(QUAKE_FISSURE_WIDTH * 0.8 * (1.0 - u * 0.8))
				_draw_floor_crack(mid, widths, k * 17 + 3, colors, alpha)
			# Second beat: the cracks stay a moment after the strike fades (SkillShapes.draw_marks).
			_shapes.note_quake(f, full, colors, since, a.active + fade)
			# The dust shockwave: two soft rings rolling out past the edge.
			var roll := clampf(float(since + 1) / float(a.active + 10), 0.0, 1.0)
			for ring in 2:
				var rr := full * (0.4 + 0.75 * clampf(roll * 1.3 - ring * 0.25, 0.0, 1.0))
				var fade_ring := (1.0 - roll) * (0.8 - 0.25 * ring)
				draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
				_arc(Vector2.ZERO, rr, 0.0, TAU, 48, Color(STYLE.stone_light.lerp(colors[0], 0.3), fade_ring), 7.0 - ring * 3.0)
				draw_set_transform(Vector2.ZERO)
			for k in QUAKE_DUST:
				var ang := TAU * k / QUAKE_DUST + _hash(k, 33) * 0.4
				var d := full * (0.45 + 0.7 * roll) * (0.85 + 0.25 * _hash(k, 35))
				var puff := _ground(feet, Vector2(cos(ang), sin(ang)) * d) - Vector2(0, 10.0 * roll)
				_facet(puff, (7.0 + 6.0 * _hash(k, 37)) * (0.6 + 0.8 * roll), Color(STYLE.stone_light.lerp(colors[0], 0.25), 0.65 * (1.0 - roll * 0.7) * alpha))
			for k in QUAKE_ROCKS:
				var ang := TAU * (k + 0.5) / QUAKE_ROCKS + _hash(k, 39) * 0.5
				var spot := _ground(feet, Vector2(cos(ang), sin(ang)) * full * (0.35 + 0.4 * _hash(k, 41)))
				var air := clampf(float(since + 1) / (QUAKE_ROCK_TICKS * (0.8 + 0.4 * _hash(k, 43))), 0.0, 1.0)
				var lift := sin(air * PI) * (18.0 + 18.0 * _hash(k, 45))
				_facet(spot, 4.0 + 2.0 * (1.0 - lift / 36.0), Color(STYLE.ink, 0.35 * alpha))
				_draw_rock(spot - Vector2(0, lift), 5.0 + 3.0 * _hash(k, 9), air * 3.0 + k, colors, alpha, k)
		&"spin":
			# Blades whirling around the user.
			draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
			var turn := tick * 0.55
			for k in 3:
				var from := turn + TAU * k / 3.0
				_arc(Vector2.ZERO, radius * 0.9, from, from + 1.4, 14, Color(STYLE.ink, 0.6 * alpha), 8.0)
				_arc(Vector2.ZERO, radius * 0.9, from, from + 1.4, 14, Color(colors[0], alpha), 5.0)
				_arc(Vector2.ZERO, radius * 0.9, from + 0.6, from + 1.4, 8, Color(colors[1], alpha), 2.0)
				_arc(Vector2.ZERO, radius * 0.6, from + 0.8, from + 1.8, 10, Color(colors[0], 0.4 * alpha), 3.0)
			_floor_wash(radius, Color(colors[1], alpha * 0.1))
			draw_set_transform(Vector2.ZERO)
		&"nova":
			# A bright burst (art revamp 2026-11-06): light rays of uneven length shoot out
			# as tapered shards, a thin shock ring rides their tips, a flash at the center.
			draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
			_floor_wash(radius, Color(colors[0], alpha * 0.1 * (1.0 - t * 0.5)))
			for k in NOVA_RAYS:
				var ang := TAU * k / NOVA_RAYS + (_hash(k, 81) - 0.5) * 0.3
				var dir := Vector2(cos(ang), sin(ang))
				var reach := radius * (0.7 + 0.35 * _hash(k, 83))
				var base := reach * 0.25
				var side := dir.orthogonal() * (3.0 + 4.0 * _hash(k, 85))
				draw_colored_polygon(PackedVector2Array([dir * base + side, dir * reach, dir * base - side]),
					Color(colors[1], 0.7 * alpha))
			draw_set_transform(Vector2.ZERO)
			_draw_ring(feet, radius, colors, alpha * 0.8, 2.5)
			_facet(feet - Vector2(0, _head_top(f) * 0.5), 30.0 * (1.0 - t * 0.6),
				Color(STYLE.flash, alpha * 0.45))
			# Second beat: an inner ring chasing the outer one.
			_shapes.draw_nova_echo(feet, full, since, a.active, colors, alpha)
		&"vortex":
			# A dark heart with arms spiraling in, pulling motes toward it.
			draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
			_floor_wash(radius, Color(colors[0], alpha * 0.15))
			for k in 4:
				var pts := PackedVector2Array()
				for n in 13:
					var d := radius * (1.0 - n / 13.0)
					var ang := -tick * 0.25 + TAU * k / 4.0 + n * 0.35
					pts.append(Vector2(cos(ang), sin(ang)) * d)
				draw_polyline(pts, Color(colors[0], 0.8 * alpha), 4.0)
				draw_polyline(pts, Color(colors[1], alpha), 1.5)
			_facet(Vector2.ZERO, radius * 0.18, Color(STYLE.ink, 0.85 * alpha))
			_arc(Vector2.ZERO, radius * 0.18, 0.0, TAU, 16, Color(colors[1], alpha), 2.0)
			draw_set_transform(Vector2.ZERO)
			_draw_ring(feet, full, colors, alpha * 0.6, 3.0)
		&"frost":
			# Ice crystals shooting up in a ring, the floor rimed over.
			draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
			_floor_wash(radius, Color(colors[1], alpha * 0.2))
			draw_set_transform(Vector2.ZERO)
			for k in 12:
				var ang := TAU * k / 12.0 + _hash(k, 4) * 0.3
				var d := radius * (0.55 + 0.4 * _hash(k, 5))
				var base := _ground(feet, Vector2(cos(ang), sin(ang)) * d)
				var h := (14.0 + 22.0 * _hash(k, 6)) * minf(t * 2.0, 1.0)
				var w := 4.0 + 3.0 * _hash(k, 7)
				_inked(PackedVector2Array([base + Vector2(-w, 0), base + Vector2(-w * 0.4, -h * 0.7),
					base + Vector2(0, -h), base + Vector2(w * 0.4, -h * 0.7), base + Vector2(w, 0)]),
					Color(colors[0], 0.85 * alpha), 1.5)
				draw_line(base, base - Vector2(0, h * 0.9), Color(colors[1], alpha), 1.5)
			_draw_ring(feet, radius, colors, alpha, 3.0)
		&"flames":
			# Fire bursting up around the edge.
			draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
			_floor_wash(radius, Color(colors[0], alpha * 0.15))
			draw_set_transform(Vector2.ZERO)
			for k in 14:
				var ang := TAU * k / 14.0
				var base := _ground(feet, Vector2(cos(ang), sin(ang)) * radius * (0.8 + 0.2 * _hash(k, 2)))
				_draw_flame(base, 12.0 + 10.0 * _hash(k, 3), colors, alpha, k)
			_draw_ring(feet, radius, colors, alpha * 0.8, 3.0)
		&"thorns":
			# Thorny briars bursting out of the ground.
			for k in 14:
				var ang := TAU * k / 14.0 + _hash(k, 8) * 0.4
				var base := _ground(feet, Vector2(cos(ang), sin(ang)) * radius * (0.5 + 0.5 * _hash(k, 1)))
				var h := (16.0 + 20.0 * _hash(k, 2)) * minf(t * 2.0, 1.0)
				_draw_spike(base, 4.0, h, (_hash(k, 3) - 0.5) * 12.0,
					Color(STYLE.stone_dark.lerp(colors[0], 0.6), alpha), Color(colors[1], alpha))
			_draw_ring(feet, radius, colors, alpha * 0.7, 3.0)
		&"bloom":
			# Petals opening on the ground, leaves drifting up.
			draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
			for k in 8:
				var ang := TAU * k / 8.0 + tick * 0.01
				var dir := Vector2(cos(ang), sin(ang))
				var pts := PackedVector2Array([dir * radius * 0.15, dir.rotated(0.32) * radius * 0.6,
					dir * radius, dir.rotated(-0.32) * radius * 0.6])
				var heart := Color(colors[0], 0.3 * alpha)
				var tip := Color(colors[0], 0.06 * alpha)
				draw_polygon(pts, PackedColorArray([heart, Color(colors[0], 0.16 * alpha), tip, Color(colors[0], 0.16 * alpha)]))
				pts.append(pts[0])
				draw_polyline(pts, Color(colors[1], 0.35 * alpha), 1.0)
			draw_set_transform(Vector2.ZERO)
			_draw_motes(feet, radius, colors, alpha, tick)
			_draw_ring(feet, radius, colors, alpha * 0.8, 3.0)
		&"holy_light":
			# Columns of light coming down across the area.
			draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
			_floor_wash(radius, Color(colors[1], alpha * 0.22))
			draw_set_transform(Vector2.ZERO)
			for k in 5:
				var ang := TAU * k / 5.0 + 0.6
				var spot := feet if k == 0 else _ground(feet, Vector2(cos(ang), sin(ang)) * radius * 0.65)
				_draw_column(spot, 10.0 if k == 0 else 6.0, colors, alpha * (0.6 + 0.4 * sin(tick * 0.3 + k)))
			_draw_motes(feet, radius, colors, alpha, tick)
			_draw_ring(feet, radius, colors, alpha, 4.0)
		&"rune_ring":
			_shapes.draw_rune(feet, radius, colors, alpha, tick, SkillShapes.archetype_of(a, f.stats))
		&"sky_bolts":
			# Bolts of the spell striking all over the area, a few at a time.
			for k in 4:
				var n := int(tick / 4.0) + k * 3
				var ang := TAU * _hash(n, k)
				var spot := _ground(feet, Vector2(cos(ang), sin(ang)) * radius * _hash(n, k + 7))
				_draw_bolt(spot - Vector2(0, 320), spot, Color(colors[1], alpha), 3.0, n)
				_facet(spot, 8.0, Color(colors[0], 0.6 * alpha))
			_draw_ring(feet, radius, colors, alpha, 4.0)
		&"meteor_shower":
			# Stars falling one after another onto the area.
			for k in 6:
				var land := k * 3 - 2
				var fall := clampf(float(since - land + 8) / 8.0, 0.0, 1.0)
				var ang := TAU * _hash(k, 2)
				var spot := _ground(feet, Vector2(cos(ang), sin(ang)) * radius * (0.2 + 0.75 * _hash(k, 3)))
				if fall < 1.0:
					var rock := spot + Vector2(-160, -340) * (1.0 - fall)
					_draw_fire_tail(rock, Vector2(160, 340).normalized(), 7.0, 40.0, colors, tick + k)
					_draw_rock(rock, 10.0, tick * 0.4, colors, alpha, k)
				elif since - land < 8:
					var boom := float(since - land) / 8.0
					_draw_ring(spot, 10.0 + 26.0 * boom, colors, alpha * (1.0 - boom), 3.0)
					_facet(spot - Vector2(0, 6), 12.0 * (1.0 - boom), Color(STYLE.flash, alpha))
			_draw_ring(feet, radius, colors, alpha * 0.7, 3.0)
		&"sky_lightning":
			# A bolt from the sky onto the user, the shock spreading out.
			var sky := feet - Vector2(0, 420)
			_draw_bolt(sky, feet, Color(colors[1], alpha), 7.0, tick)
			_draw_bolt(sky + Vector2(18, 0), feet, Color(colors[0], alpha * 0.7), 3.0, tick + 7)
			_facet(feet - Vector2(0, 10), 26.0 * (1.0 - t * 0.4), Color(STYLE.flash, alpha * 0.6))
			_draw_ring(feet, radius, colors, alpha, 5.0)
		&"clock":
			# A clock face on the floor, its hands spinning backward.
			draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
			_floor_wash(radius, Color(colors[0], alpha * 0.15))
			for k in 12:
				var dir := Vector2(cos(TAU * k / 12.0), sin(TAU * k / 12.0))
				draw_line(dir * radius * (0.8 if k % 3 == 0 else 0.88), dir * radius * 0.97, Color(colors[1], alpha), 2.5)
			var hand := Vector2(cos(-tick * 0.3), sin(-tick * 0.3))
			var slow := Vector2(cos(-tick * 0.08), sin(-tick * 0.08))
			draw_line(Vector2.ZERO, slow * radius * 0.75, Color(STYLE.ink, alpha), 5.0)
			draw_line(Vector2.ZERO, slow * radius * 0.75, Color(colors[1], alpha), 2.5)
			draw_line(Vector2.ZERO, hand * radius * 0.5, Color(STYLE.ink, alpha), 6.0)
			draw_line(Vector2.ZERO, hand * radius * 0.5, Color(colors[0], alpha), 3.5)
			draw_set_transform(Vector2.ZERO)
			_draw_ring(feet, radius, colors, alpha, 4.0)
		&"roar":
			# Rings of sound bursting out from the mouth, the floor shaking.
			var mouth := feet - Vector2(0, RIG.neck_height + 6)
			for k in 3:
				var wave := fmod(t + k / 3.0, 1.0)
				_arc(mouth, 10.0 + radius * 0.5 * wave, 0.0, TAU, 32, Color(colors[0], alpha * (1.0 - wave)), 4.0)
				_arc(mouth, 10.0 + radius * 0.5 * wave, 0.0, TAU, 32, Color(colors[1], 0.6 * alpha * (1.0 - wave)), 1.5)
			for k in 3:
				_draw_ring(feet, radius * (0.4 + 0.3 * k) * (0.6 + 0.4 * t), colors, alpha * (1.0 - k * 0.25), 4.0 - k)
			for k in 10:
				var ang := TAU * k / 10.0 + 0.2
				var dir := Vector2(cos(ang), sin(ang))
				var from := _ground(feet, dir * radius * 0.55)
				var to := _ground(feet, dir * radius * (0.75 + 0.2 * t))
				draw_line(from, to, Color(STYLE.ink, 0.5 * alpha), 4.0)
				draw_line(from, to, Color(colors[1], alpha), 2.0)
		&"sweep":
			# A low arc of dust swept around the feet by the sweeping leg.
			draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
			var turn := t * TAU
			_arc(Vector2.ZERO, radius * 0.9, turn - 2.2, turn, 20, Color(STYLE.ink, 0.6 * alpha), 10.0)
			_arc(Vector2.ZERO, radius * 0.9, turn - 2.2, turn, 20, Color(colors[0], 0.8 * alpha), 7.0)
			_arc(Vector2.ZERO, radius * 0.9, turn - 0.8, turn, 10, Color(colors[1], alpha), 2.5)
			draw_set_transform(Vector2.ZERO)
			for k in 6:
				var ang := turn - 0.35 * k
				var puff := _ground(feet, Vector2(cos(ang), sin(ang)) * radius * (0.9 + 0.1 * k)) - Vector2(0, 3.0 * k)
				_facet(puff, 5.0 + k, Color(colors[0], 0.3 * alpha * (1.0 - k / 6.0)))
		&"chi":
			# Inner energy flaring out: a bright flash, wisps rising and a ring.
			var body := feet - Vector2(0, RIG.hip_height + 10)
			_facet(body, 26.0 * (1.0 - t * 0.5), Color(colors[0], 0.3 * alpha))
			_facet(body, 12.0 * (1.0 - t * 0.5), Color(STYLE.flash, 0.6 * alpha))
			for k in 10:
				var ang := TAU * k / 10.0 + tick * 0.05
				var base := _ground(feet, Vector2(cos(ang), sin(ang)) * radius * (0.35 + 0.6 * t))
				var rise := 18.0 + 30.0 * _hash(k, 3)
				var sway := Vector2(sin(tick * 0.3 + k) * 4.0, 0)
				draw_line(base, base - Vector2(0, rise) + sway, Color(colors[0], 0.6 * alpha), 4.0)
				draw_line(base, base - Vector2(0, rise * 0.7) + sway, Color(colors[1], 0.8 * alpha), 1.5)
			_draw_ring(feet, radius, colors, alpha, 4.0)
			draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
			_floor_wash(radius, Color(colors[1], alpha * 0.12))
			draw_set_transform(Vector2.ZERO)
		&"gale":
			# Wind whipped up by whirling kicks: curved gusts circling the user.
			var turn := tick * 0.45
			for k in 4:
				var from := turn + TAU * k / 4.0
				var lift := 10.0 + 14.0 * (k % 2)
				var center := feet - Vector2(0, lift)
				draw_set_transform(center, 0.0, Vector2(1.0, Y_SCALE * 0.7))
				_arc(Vector2.ZERO, radius * (0.7 + 0.1 * k), from, from + 1.1, 12, Color(STYLE.ink, 0.4 * alpha), 8.0)
				_arc(Vector2.ZERO, radius * (0.7 + 0.1 * k), from, from + 1.1, 12, Color(colors[0], 0.75 * alpha), 6.0)
				_arc(Vector2.ZERO, radius * (0.7 + 0.1 * k), from + 0.5, from + 1.1, 8, Color(colors[1], 0.9 * alpha), 2.0)
				draw_set_transform(Vector2.ZERO)
			_draw_ring(feet, radius, colors, alpha * 0.6, 2.0)
		_:
			_draw_ring(feet, radius, colors, alpha, 5.0)
			draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
			_floor_wash(radius, Color(colors[1], alpha * 0.18))
			draw_set_transform(Vector2.ZERO)


## While an area attack charges (SF): a strike from the sky crackles above the
## user, a vortex pulls motes in, other spells mark their reach on the floor.
func _draw_area_charge(shape: StringName, f: FighterState, feet: Vector2, full: float, colors: Array) -> void:
	match shape:
		&"sky_lightning":
			if f.action_tick % 4 < 2:
				var head := feet - Vector2(0, _head_top(f))
				_draw_bolt(feet - Vector2(0, 420), head, Color(colors[1], 0.45), 2.0, f.action_tick)
		&"vortex":
			for k in 8:
				var life := 1.0 - fmod(f.action_tick * 0.05 + k / 8.0, 1.0)
				var ang := TAU * k / 8.0 + f.action_tick * 0.1
				_facet(_ground(feet, Vector2(cos(ang), sin(ang)) * full * life), 2.5, Color(colors[1], 1.0 - life))
		&"chi":
			# Energy gathering into the body.
			for k in 8:
				var life := 1.0 - fmod(f.action_tick * 0.06 + k / 8.0, 1.0)
				var ang := TAU * k / 8.0 - f.action_tick * 0.08
				var spot := _ground(feet, Vector2(cos(ang), sin(ang)) * full * 0.6 * life) - Vector2(0, RIG.hip_height + 10)
				_facet(spot, 2.5, Color(colors[1], 1.0 - life))
		&"roar":
			# Drawing breath: the chest swells, a faint ring of what's coming.
			var grow := clampf(float(f.action_tick + 1) / maxi(f.action.startup, 1), 0.0, 1.0)
			_draw_ring(feet, full * 0.4 * grow, colors, 0.2 + 0.2 * grow, 2.0)
		&"rune_ring", &"holy_light", &"sky_bolts", &"meteor_shower", &"clock", &"bloom", &"frost":
			# The reach, and a second ring filling in from the center as it charges.
			var grow := clampf(float(f.action_tick + 1) / maxi(f.action.startup, 1), 0.0, 1.0)
			_draw_ring(feet, full, colors, 0.3 + 0.25 * grow, 2.5)
			if not _stage.casting(f):
				# The filling ring; with a cast mark under the caster it would be a second circle on it.
				_draw_ring(feet, full * grow, colors, 0.2 + 0.2 * grow, 1.5)


## A ring on the ground around `center`, in ink with the glow color on top, and
## a soft band of the glow inside it so the edge has body (art revamp 2026-11-06:
## area outlines were thin).
func _draw_ring(center: Vector2, radius: float, colors: Array, alpha: float, width: float) -> void:
	draw_set_transform(center, 0.0, Vector2(1.0, Y_SCALE))
	var band := width * RING_BAND
	_arc(Vector2.ZERO, maxf(radius - band * 0.5, 1.0), 0.0, TAU, 48, Color(colors[0], RING_BAND_ALPHA * alpha), band)
	_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(STYLE.ink, 0.5 * alpha), width + 2.0)
	_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(colors[0], alpha), width)
	_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(colors[1], 0.6 * alpha), maxf(width * 0.4, 1.0))
	draw_set_transform(Vector2.ZERO)


## A magic circle on the floor: two rings, rune ticks and a turning star.
func _draw_rune(center: Vector2, radius: float, colors: Array, alpha: float, tick: int) -> void:
	draw_set_transform(center, 0.0, Vector2(1.0, Y_SCALE))
	_floor_wash(radius, Color(colors[0], alpha * 0.18))
	_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(STYLE.ink, 0.6 * alpha), 5.0)
	_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(colors[0], alpha), 3.0)
	_arc(Vector2.ZERO, radius * 0.78, 0.0, TAU, 32, Color(colors[1], 0.8 * alpha), 1.5)
	var turn := tick * 0.03
	for k in 16:
		var ang := turn + TAU * k / 16.0
		var dir := Vector2(cos(ang), sin(ang))
		draw_line(dir * radius * 0.8, dir * radius * (0.92 if k % 2 == 0 else 0.86), Color(colors[1], alpha), 2.0)
	var star := PackedVector2Array()
	for k in 6:
		var ang := -turn * 2.0 + TAU * (k * 2 % 5) / 5.0
		star.append(Vector2(cos(ang), sin(ang)) * radius * 0.72)
	draw_polyline(star, Color(colors[1], 0.9 * alpha), 2.0)
	draw_set_transform(Vector2.ZERO)


## Motes rising from an area, like leaves or sparks of light.
func _draw_motes(center: Vector2, radius: float, colors: Array, alpha: float, tick: int) -> void:
	for k in 8:
		var life := fmod(tick * 0.03 + k / 8.0, 1.0)
		var ang := TAU * _hash(k, 11)
		var spot := _ground(center, Vector2(cos(ang), sin(ang)) * radius * _hash(k, 12)) - Vector2(0, life * 70.0)
		_facet(spot, 2.5, Color(colors[1], alpha * (1.0 - life)))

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
	return STYLE.aura_colors(LOOKS.status_type(id))


## A status effect on a fighter: motes of its color rising around the body,
## and roots (a ring at the feet) while it can't walk.
func _draw_status(f: FighterState, feet: Vector2) -> void:
	var colors := _status_colors(f.status_effect)
	var h := _head_top(f)
	var r := float(f.stats.radius())
	for k in 5:
		var phase := fmod(sim.tick * 0.02 + k * 0.2, 1.0)
		var x := sin(k * 2.4 + sim.tick * 0.05) * r * 0.9
		_facet(feet + Vector2(x, -phase * h), 2.5, Color(colors[1], 0.9 * (1.0 - phase)))
	if f.status_effect.rooted:
		draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
		_arc(Vector2.ZERO, r * 1.2, 0.0, TAU, 24, Color(colors[0], 0.9), 3.0)
		draw_set_transform(Vector2.ZERO)


## Stunned: three stars circling above the head.
func _draw_stun_stars(f: FighterState, feet: Vector2) -> void:
	var colors := _status_colors(STUNNED)
	var top := feet + Vector2(0, -_head_top(f) - 8)
	for k in 3:
		var a := sim.tick * 0.12 + k * TAU / 3.0
		_facet(top + Vector2(cos(a) * 16.0, sin(a) * 6.0), 3.5, colors[1])


func _buff_color(b: BuffData) -> Color:
	return _aura_colors(b)[0]


## [glow, core] of a buff's aura.
func _aura_colors(b: BuffData) -> Array:
	return STYLE.aura_colors(LOOKS.buff_type(b.id))


## A buff's aura, behind the fighter: a sigil turning on the ground under the
## feet, its glow breathing. Shaped by the buff's type: a lightning buff
## crackles, a rage flickers with flames, an arcane one draws a glyph star,
## a blunt one sends a shockwave out now and then.
func _draw_aura_back(f: FighterState, feet: Vector2) -> void:
	var colors := _aura_colors(f.buff)
	var key := LOOKS.buff_type(f.buff.id)
	var r := float(f.stats.radius()) * 2.0
	var breathe := 0.5 + 0.5 * sin(sim.tick * 0.12)
	var spin := sim.tick * 0.03
	draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
	_floor_wash(r * 1.15, Color(colors[0], 0.08 + 0.06 * breathe))
	# A ring of dashes turning one way, an inner ring the other way.
	for k in 8:
		var a := spin + TAU * k / 8.0
		_arc(Vector2.ZERO, r, a, a + TAU / 16.0, 6, Color(STYLE.ink, 0.6), 5.0)
		_arc(Vector2.ZERO, r, a, a + TAU / 16.0, 6, Color(colors[1], 0.85), 2.5)
	_arc(Vector2.ZERO, r * 0.72, -spin * 1.5, -spin * 1.5 + TAU * 0.8, 24, Color(colors[0], 0.55), 1.5)
	match key:
		&"arcane":
			var star := PackedVector2Array()
			for k in 6:
				var a := -spin * 2.0 + TAU * (k * 2 % 5) / 5.0
				star.append(Vector2(cos(a), sin(a)) * r * 0.7)
			draw_polyline(star, Color(colors[0], 0.6), 1.5)
		&"blunt":
			var wave := float(sim.tick % 45) / 45.0
			_arc(Vector2.ZERO, r * (1.0 + wave * 0.8), 0.0, TAU, 32, Color(colors[0], 0.5 * (1.0 - wave)), 3.0)
	draw_set_transform(Vector2.ZERO)


## A buff's aura, in front of the fighter: motes rising from the sigil, and
## the type's own accent.
## The red aura of a Perfect parry streak: a ring on the floor and a flame
## tongue for every stack, taller and brighter with each one.
func _draw_parry_aura(f: FighterState, feet: Vector2) -> void:
	var stacks := f.perfect_streak
	var r := float(f.stats.radius()) * 1.6
	var height := _head_top(f)
	var strength := float(stacks) / maxf(1.0, float(sim.config.parry_streak_max))
	draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
	for k in mini(stacks, 4):
		draw_arc(Vector2.ZERO, r * (1.0 + 0.18 * k), 0.0, TAU, 40, Color(STYLE.parry_aura, 0.55 - 0.1 * k), 2.0 + k * 0.5)
	draw_circle(Vector2.ZERO, r, Color(STYLE.parry_aura, 0.08 + 0.18 * strength))
	draw_set_transform(Vector2.ZERO)
	var tongues := 3 + stacks * 2
	for k in tongues:
		var life := fmod(sim.tick / 40.0 + float(k) / tongues, 1.0)
		var a := TAU * k / tongues + sim.tick * 0.03
		var pos := feet + Vector2(cos(a) * r * 0.8, sin(a) * r * 0.8 * Y_SCALE) - Vector2(0, life * height * (0.7 + 0.8 * strength))
		var alpha := sin(life * PI)
		var w := 3.0 + 2.0 * (1.0 - life) + 2.0 * strength
		var tip := pos - Vector2(sin(sim.tick * 0.4 + k) * 2.0, 9.0 + 6.0 * strength + 4.0 * (1.0 - life))
		draw_colored_polygon(PackedVector2Array([pos + Vector2(-w, 0), tip, pos + Vector2(w, 0), pos + Vector2(0, w * 0.8)]), Color(STYLE.parry_aura, 0.75 * alpha))
		_facet(pos, w * 0.45, Color(STYLE.parry_aura_core, alpha))


## Hyperarmor: an iron sheen over the body with a hot rim and sparks, so it
## reads that hits will not stop this move.
func _draw_hyperarmor(f: FighterState, feet: Vector2) -> void:
	var r := float(f.stats.radius()) * 1.5
	var height := _head_top(f)
	var pulse := 0.5 + 0.5 * sin(sim.tick * 0.35)
	var top := feet - Vector2(0, height)
	# A tall hexagonal shell of iron light from the feet to over the head.
	var shell := PackedVector2Array()
	for k in 7:
		var a := TAU * k / 6.0 + PI / 6.0
		shell.append((feet + top) * 0.5 + Vector2(cos(a) * r, sin(a) * height * 0.62))
	draw_colored_polygon(shell, Color(STYLE.hyperarmor, 0.10 + 0.08 * pulse))
	draw_polyline(shell, Color(STYLE.ink, 0.5), 4.0)
	draw_polyline(shell, Color(STYLE.hyperarmor_rim, 0.55 + 0.4 * pulse), 2.0)
	for k in 5:
		var life := fmod(sim.tick / 18.0 + k / 5.0, 1.0)
		var a := TAU * k / 5.0 + sim.tick * 0.07
		var at := feet + Vector2(cos(a) * r, sin(a) * r * Y_SCALE) - Vector2(0, life * height)
		draw_line(at, at + Vector2(cos(a), -1.0) * 5.0, Color(STYLE.hyperarmor_rim, sin(life * PI)), 2.0)


## Mark: a turning hunter's sigil over the target's head (every ally's hits
## on it hit harder), brighter in its last second.
func _draw_mark(f: FighterState, top: Vector2) -> void:
	var c := top - Vector2(0, 22)
	var spin := sim.tick * 0.06
	var ending := f.mark_ticks < 60 and (sim.tick / 6) % 2 == 0
	var r := 11.0
	_arc(c, r, spin, spin + TAU, 12, Color(STYLE.ink, 0.6), 4.5)
	_arc(c, r, spin, spin + TAU, 12, Color(STYLE.mark, 1.0 if not ending else 0.5), 2.0)
	for k in 4:
		var a := spin + TAU * k / 4.0
		var d := Vector2(cos(a), sin(a))
		draw_line(c + d * (r - 4.0), c + d * (r + 6.0), Color(STYLE.mark, 0.9), 2.0)
	_facet(c, 3.5, STYLE.mark_core)


## A familiar: a spirit animal of light (its look is ProjectileData.familiar_look),
## bobbing as it flies, its eyes lit, a wisp trailing behind.
func _draw_familiar(p: ProjectileState, ground: Vector2, age: int) -> void:
	var data := p.action.projectile
	var look: StringName = data.familiar_look
	var colors: Array = _effect_colors(p.action.id)
	var glow: Color = colors[0] if look == &"" else STYLE.familiar_glow.lerp(colors[0], FAMILIAR_ELEMENT)
	var along := _screen_dir(p.facing) if p.dir == Vector2i.ZERO else _screen_vector(p.dir)
	if along == Vector2.ZERO:
		along = Vector2.RIGHT
	var side := along.orthogonal()
	var flying := look in FLYING_FAMILIARS
	var bob := sin(age * 0.18) * (4.0 if flying else 1.5)
	var r := float(data.radius)
	var c := ground - Vector2(0, (RIG.shoulder_height if flying else r * 1.1) + bob)
	# Fade in and out at the ends of its lifetime.
	var alpha := clampf(minf(age / 5.0, p.ticks_left / 20.0), 0.0, 1.0)
	draw_set_transform(ground, 0.0, Vector2(1.0, Y_SCALE))
	_facet(Vector2.ZERO, r * 1.1, Color(STYLE.ink, 0.3 * alpha))
	draw_set_transform(Vector2.ZERO)
	for k in 4:
		var t := float(k + 1) / 5.0
		_facet(c - along * r * (1.2 + t * 2.4) + side * sin(age * 0.3 + k) * 3.0, r * (0.5 - t * 0.35),
			Color(glow, 0.35 * alpha * (1.0 - t)))
	_facet(c, r * 1.6, Color(glow, 0.12 * alpha))
	if _draw_familiar_model(look, c, along, r, glow, age, alpha):
		return
	var body := Color(glow, 0.85 * alpha)
	var dark := Color(STYLE.ink, 0.7 * alpha)
	match look:
		&"owl", &"raven":
			var flap := sin(age * 0.5) * 0.6
			for s in [-1.0, 1.0]:
				var wing := PackedVector2Array([c + side * s * r * 0.3, c + side * s * r * 1.8 - along * r * 0.4 + Vector2(0, -r * flap),
					c + side * s * r * 1.2 + along * r * 0.3])
				draw_colored_polygon(wing, Color(glow, 0.6 * alpha))
			_facet(c, r * 0.75, body)
			_facet(c + along * r * 0.5 - Vector2(0, r * 0.3), r * 0.5, body)
		&"serpent":
			for k in 6:
				var t := float(k) / 5.0
				_facet(c - along * r * t * 2.2 + side * sin(age * 0.25 - k * 0.9) * r * 0.5, r * (0.6 - t * 0.3), body)
		&"bear":
			_facet(c, r * 1.05, body)
			_facet(c + along * r * 0.95 - Vector2(0, r * 0.35), r * 0.65, body)
			for s in [-1.0, 1.0]:
				_facet(c + along * r * 0.8 + side * s * r * 0.45 - Vector2(0, r * 0.85), r * 0.25, body)
		&"cat", &"wolf":
			var stride := sin(age * 0.45) * r * 0.25
			_inked(PackedVector2Array([c - along * r * 1.1, c + side * r * 0.5, c + along * r * 0.7, c - side * r * 0.5]), body, 1.5)
			var head := c + along * r * 1.0 - Vector2(0, r * 0.45)
			_facet(head, r * 0.5, body)
			var ear := r * (0.5 if look == &"wolf" else 0.4)
			for s in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([head + side * s * r * 0.15, head + side * s * r * 0.45 - Vector2(0, ear * 1.4),
					head + side * s * r * 0.5]), body)
				draw_line(c + side * s * r * 0.3, c + side * s * r * 0.3 + Vector2(0, r * 0.6) + along * stride * s, dark, 2.0)
			draw_line(c - along * r * 1.1, c - along * r * 1.9 - Vector2(0, r * (0.6 if look == &"cat" else 0.1)), body, 3.0)
		_:
			# A wisp: a flame of light with a bright core.
			var tip := c - along * r * 0.4 - Vector2(0, r * 1.6 + sin(age * 0.4) * 2.0)
			draw_colored_polygon(PackedVector2Array([c + side * r * 0.8, tip, c - side * r * 0.8, c + Vector2(0, r * 0.7)]), body)
			_facet(c, r * 0.55, Color(STYLE.familiar_eye, alpha))
			return
	var eye := c + along * r * (1.15 if look in [&"cat", &"wolf", &"bear"] else 0.55) - Vector2(0, r * (0.5 if look != &"serpent" else 0.0))
	for s in [-1.0, 1.0]:
		_facet(eye + side * s * r * 0.18, maxf(1.5, r * 0.12), Color(STYLE.familiar_eye, alpha))


## Draws a familiar's low-poly model (art/familiars/<look>.png, from
## tools/gen_familiar_art.py) tinted with its glow, facing where it heads and
## looping its wing beat or stride. False when the look has no sheet.
func _draw_familiar_model(look: StringName, c: Vector2, along: Vector2, r: float, glow: Color,
		age: int, alpha: float) -> bool:
	var sheet := _familiar_sheet(look)
	if sheet == null:
		return false
	# Eight headings from five rows: the west side is the east side mirrored.
	var octant := wrapi(roundi(along.angle() / (PI / 4.0)), 0, 8)
	var row: int = [2, 1, 0, 1, 2, 3, 4, 3][octant]
	var flip := -1.0 if octant in [3, 4, 5] else 1.0
	var frame := (age / FAMILIAR_FRAME_TICKS) % FAMILIAR_FRAMES
	var cell := float(sheet.get_width()) / FAMILIAR_FRAMES
	var src := Rect2(frame * cell, row * cell, cell, cell)
	var k := r / float(FAMILIAR_RADIUS.get(look, 14)) / FAMILIAR_ART_RES
	var dest := Rect2(-FAMILIAR_CENTER * FAMILIAR_ART_RES, Vector2(cell, cell))
	# A soft halo of the same shape behind it, then the model in its glow.
	draw_set_transform(c, 0.0, Vector2(flip, 1.0) * k * FAMILIAR_HALO)
	draw_texture_rect_region(sheet, dest, src, Color(glow, 0.3 * alpha))
	draw_set_transform(c, 0.0, Vector2(flip, 1.0) * k)
	draw_texture_rect_region(sheet, dest, src, Color(Color.WHITE.lerp(glow, FAMILIAR_TINT), alpha))
	draw_set_transform(Vector2.ZERO)
	return true


func _familiar_sheet(look: StringName) -> Texture2D:
	if not _familiar_sheets.has(look):
		var path := "res://art/familiars/%s.png" % look
		_familiar_sheets[look] = load(path) if ResourceLoader.exists(path) else null
	return _familiar_sheets[look]


func _draw_aura_front(f: FighterState, feet: Vector2) -> void:
	var colors := _aura_colors(f.buff)
	var key := LOOKS.buff_type(f.buff.id)
	var r := float(f.stats.radius()) * 2.0
	var height := _head_top(f)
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
			_facet(pos, w * 0.45, Color(colors[1], alpha))
		else:
			_facet(pos, 4.0, Color(colors[0], 0.35 * alpha))
			_facet(pos, 1.8, Color(colors[1], alpha))
	if key == &"lightning" and sim.tick % 20 < 3:
		# Sparks crackling around a lightning buff.
		var spark := feet - Vector2(0, height * 0.5) + Vector2(cos(sim.tick * 1.7), sin(sim.tick * 2.3)) * height * 0.45
		_draw_bolt(spark - Vector2(0, 14), spark + Vector2(0, 6), colors[1], 2.0, sim.tick)


## A transformation (BuffData.form_moves): a crown of light rays rising
## around the fighter, in the buff's colors, fading in its last second.
func _draw_form(f: FighterState, feet: Vector2) -> void:
	var colors := _aura_colors(f.buff)
	var fade := clampf(float(f.buff_ticks) / 60.0, 0.0, 1.0)
	var r := float(f.stats.radius()) * 1.4
	var height := _head_top(f)
	draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
	draw_arc(Vector2.ZERO, r * 1.5, 0.0, TAU, 48, Color(colors[1], 0.7 * fade), 3.0)
	draw_circle(Vector2.ZERO, r * 1.5, Color(colors[0], 0.12 * fade))
	draw_set_transform(Vector2.ZERO)
	for k in FORM_RAYS:
		var a := TAU * k / FORM_RAYS + sim.tick * 0.015
		var base := feet + Vector2(cos(a) * r * 1.3, sin(a) * r * 1.3 * Y_SCALE)
		var pulse := 0.6 + 0.4 * sin(sim.tick * 0.12 + k)
		draw_line(base, base - Vector2(0, height * 0.9 * pulse), Color(colors[1], 0.35 * fade), 3.0)


## Bursts where hits land, shaped by their element (see art-style.md):
## Blunt an impact star and a shockwave ring on the floor, Slash a crescent,
## Pierce speed lines, the others a starburst of their colors. Cores are
## outlined in ink, glows translucent.
func _draw_impacts() -> void:
	for im in _impacts:
		var ground := to_screen(im.pos)
		_fx.draw_impact(im, ground, ground - Vector2(0, _painter.head_top() * 0.5))


## How many ticks an impact lasts (its rung's), and how far through it is, 0 to 1, and how big it
## is against a plain one (its rung's burst scale). EffectGlow and SceneLight read them too.
static func impact_life(im: Dictionary) -> int:
	return int(im.get("life", ImpactWeight.life_ticks(impact_rung(im))))


static func impact_rung(im: Dictionary) -> int:
	return int(im.get("rung", ImpactWeight.RUNG_ENDER if im.get("big", false) else ImpactWeight.RUNG_COMBO))


static func impact_t(im: Dictionary) -> float:
	return clampf(float(im.age) / float(maxi(impact_life(im), 1)), 0.0, 1.0)


static func impact_size(im: Dictionary) -> float:
	var staged := ImpactFx.STAGED_BURST_SCALE if im.get("staged", false) else 1.0
	return ImpactWeight.burst_scale(impact_rung(im)) * float(im.get("scale", 1.0)) * staged


## The Perfect parry's own animation: a white flash, two shockwave rings on the
## floor, rays and falling sparks around the parrier, and a recoil ring where
## the stunned attacker stands. Red and gold, from the parry aura's colors.
func _draw_perfect_parries() -> void:
	for pp in _perfect_parries:
		var t := float(pp.age) / PERFECT_PARRY_LIFE
		var alpha := 1.0 - t
		var ground := to_screen(pp.pos)
		var center := ground - Vector2(0, _painter.head_top() * 0.5)
		var red: Color = STYLE.parry_aura
		var core: Color = STYLE.parry_aura_core
		draw_set_transform(ground, 0.0, Vector2(1.0, Y_SCALE))
		for k in 2:
			var lag := 0.25 * k
			if t > lag:
				var u := (t - lag) / (1.0 - lag)
				_arc(Vector2.ZERO, 14.0 + PERFECT_PARRY_REACH * u, 0.0, TAU, 40, Color(red if k == 0 else core, 0.8 * (1.0 - u)), 5.0 - 3.0 * u)
		var from_ground := to_screen(pp.from) - ground
		draw_set_transform(ground + from_ground, 0.0, Vector2(1.0, Y_SCALE))
		_arc(Vector2.ZERO, 10.0 + 30.0 * t, 0.0, TAU, 24, Color(core, 0.7 * alpha), 3.0)
		draw_set_transform(Vector2.ZERO)
		if pp.age < 5:
			_facet(center, 30.0 * (1.0 - pp.age / 5.0) + 10.0, Color(STYLE.flash, 0.9 - pp.age * 0.15))
		for k in 12:
			var ang := TAU * k / 12.0 + 0.2
			var dir := Vector2(cos(ang), sin(ang) * Y_SCALE)
			var near := 10.0 + 28.0 * t
			var far := near + (18.0 if k % 2 == 0 else 9.0) * (1.0 - t)
			draw_line(center + dir * near, center + dir * far, Color(STYLE.ink, 0.6 * alpha), 4.0)
			draw_line(center + dir * near, center + dir * far, Color(core if k % 2 == 0 else red, alpha), 2.0)
		for k in 8:
			var ang := TAU * k / 8.0 + _hash(k, 7)
			var dist := (16.0 + 44.0 * _hash(k, 4)) * t
			var pos := center + Vector2(cos(ang) * dist, sin(ang) * dist * Y_SCALE + 26.0 * t * t)
			_facet(pos, 2.5 * (1.0 - t) + 1.0, Color(core, alpha))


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
	_facet(center, radius * 0.25, Color(STYLE.flash, alpha))


## [glow, core] of an action's element.
func _effect_colors(action_id: StringName) -> Array:
	return STYLE.type_colors(LOOKS.element(action_id))


## [glow, core] of a hit's burst: a physical Skill of rung 2 and up in its attacker's archetype accent
## (skill look pass), else its element's.
func _hit_colors(attacker: FighterState, hit_type: StringName, hit_rung: int) -> Array:
	if hit_type in SkillShapes.PHYSICAL and hit_rung >= ImpactWeight.RUNG_ENDER:
		var accent: Array = STYLE.archetype_accents.get(SkillShapes.archetype_of(attacker.action, attacker.stats), [])
		if accent.size() == 2:
			return accent
	return STYLE.type_colors(hit_type)


func _lightning() -> Array:
	return STYLE.type_colors(&"lightning")


## A streak trailing a fighter dashing through others, in the dash's colors:
## jagged for lightning, speed lines for anything else.
func _draw_dash_streak(f: FighterState, feet: Vector2) -> void:
	if f.status != FighterState.Status.ACTION or not f.action.pass_through or SuperStages.owns(f.action):
		return  # A staged Skill draws its own dash (SuperStages).
	if not SkillStaging.off and SkillStaging.strike_shape(f.action, LOOKS) == SkillStaging.RUSH and LOOKS.element(f.action.id) != &"lightning":
		return  # SkillStaging draws a rush's streak, sized by its rung.
	var k := f.action_tick - f.action.move_start
	if k < 0 or k >= f.action.move_frames:
		return
	var colors: Array = SkillShapes.colors_of(f.action, f.stats)
	var along := _screen_dir(f.facing)
	var back := -along * 60.0
	var side := along.orthogonal() * 6.0
	var mid := feet - Vector2(0, RIG.hip_height + 6)
	if LOOKS.element(f.action.id) == &"lightning":
		var pts := PackedVector2Array()
		for n in 6:
			var zig := side if n % 2 == 0 else -side
			pts.append(mid + back * n / 5.0 + (zig if n > 0 else Vector2.ZERO))
		draw_polyline(pts, Color(colors[0], 0.45), 7.0)
		draw_polyline(pts, colors[1], 2.5)
		return
	for n in 3:
		var off := side * (n - 1) * 2.0 + Vector2(0, (n - 1) * 14.0)
		var length := 1.0 - absf(n - 1) * 0.3
		draw_line(mid + off, mid + off + back * length, Color(colors[0], 0.45), 6.0)
		draw_line(mid + off, mid + off + back * length * 0.7, colors[1], 2.0)

## Shown on the attacker's side: a combo on the opponent appears on the left,
## under the player's bars, and a combo on the player (the HUD fighter) on the
## right. With many opponents (dungeons), only the freshest (then longest) combo
## on them shows,
## so the counters never stack on one spot.
func _draw_combos() -> void:
	var on_others := -1
	for i in _combos:
		if i == hud_fighter:
			_draw_combo(Vector2(940, 230), _combos[i])
		elif on_others < 0 or _combos[i].age < _combos[on_others].age \
				or (_combos[i].age == _combos[on_others].age and _combos[i].hits > _combos[on_others].hits):
			on_others = i
	if on_others >= 0:
		_draw_combo(Vector2(20, 230), _combos[on_others])


func _draw_combo(pos: Vector2, c: Dictionary) -> void:
	var color := STYLE.grace
	color.a = 1.0 - float(c.age) / COMBO_LINGER
	_title(pos, "%d HITS" % c.hits, 40, color)


## Projectiles, each drawn as its look's shape (art/style/effects.tres) in its
## element's colors: flying ones at about chest height with a shadow on
## the ground, ground ones along the floor, strikes (speed 0) on their spot.
## Potions and gold coins on the floor. A new one is thrown from where the
## fighter died to where it lands; a potion about to disappear blinks.
func _draw_pickups() -> void:
	var loot := sim.config.loot
	for p in sim.pickups:
		if p.life > 0 and p.life - p.age < loot.potion_blink_ticks and (p.age / 6) % 2 == 0:
			continue
		var spot := to_screen(p.pos)
		var air := 0.0
		if p.age < p.ready:
			var t := float(p.age) / p.ready
			spot = to_screen(p.origin).lerp(spot, t)
			air = 4.0 * t * (1.0 - t) * PICKUP_TOSS_HEIGHT
		var bob := 0.0 if p.age < p.ready else sin(p.age * 0.12 + p.pos.x) * 1.5
		draw_set_transform(spot, 0.0, Vector2(1.0, Y_SCALE))
		_facet(Vector2.ZERO, 7.0, Color(STYLE.ink, 0.4))
		draw_set_transform(Vector2.ZERO)
		var c := spot - Vector2(0.0, 10.0 + air + bob)
		var icon := ItemIcons.gold_texture() if p.kind == PickupState.Kind.GOLD else ItemIcons.potion_texture(p.kind)
		var side := PICKUP_COIN_ICON if p.kind == PickupState.Kind.GOLD else PICKUP_POTION_ICON
		draw_texture_rect(icon, Rect2(c - Vector2(side, side) / 2.0, Vector2(side, side)), false)


## Lingering ground effects, drawn under the fighters: a glowing pool under
## every planted projectile that lasts (carpet tiles, zones), and the path an
## orbit turns along around its owner.
## The longest lane a monster's painted projectile or box shows (a long shot is painted to a sane length).
const PAINT_LANE_MAX_PX := 360.0


## Enemy attacks you can read (online combat, step 4): while a monster winds up a strong attack (SimConfig.
## telegraph_min_frames or more), the ground it will hit is painted in `STYLE.telegraph`, filling from 0 to full as
## the wind-up runs out. A cone or box from its feet, a projectile's lane, a circle for an area or a spot. A fighter
## far off screen paints nothing. View only.
func _draw_painted_attacks() -> void:
	for f in sim.fighters:
		if not sim.is_telegraphing(f) or _far_off_screen(f):
			continue
		var shape := HitShape.of(sim, f)
		if int(shape.kind) == HitShape.Kind.NONE:
			continue
		var fill := float(sim.windup_permille(f)) / 1000.0
		var feet := to_screen(f.pos)
		var dir := Vector2(Facing.VECTORS[f.facing]) / Facing.SCALE
		var side := Vector2(-dir.y, dir.x)
		var edge := Color(STYLE.ink, 0.55)
		var warn := Color(STYLE.telegraph, 0.9)
		if HitShape.is_circle(shape) or int(shape.kind) == HitShape.Kind.SEEK:
			var centre := feet if int(shape.kind) != HitShape.Kind.ZONE else _ground(feet, dir * float(shape.ahead))
			var r := float(shape.radius) if int(shape.kind) != HitShape.Kind.SEEK else float(shape.far)
			r = maxf(r, float(shape.far)) if int(shape.kind) in [HitShape.Kind.AREA, HitShape.Kind.RAIN] else r
			draw_set_transform(centre, 0.0, Vector2(1.0, Y_SCALE))
			_floor_wash(r, Color(STYLE.telegraph, 0.1))
			_floor_wash(r * fill, Color(STYLE.telegraph, 0.34))
			_arc(Vector2.ZERO, r, 0.0, TAU, 0, edge, 5.0)
			_arc(Vector2.ZERO, r, 0.0, TAU, 0, warn, 2.5)
			draw_set_transform(Vector2.ZERO)
			continue
		# A cone, a box or a shot's lane: its corners on the floor, the fill sliding out to the far end.
		var far := minf(float(shape.far), PAINT_LANE_MAX_PX)
		var half := float(shape.half)
		var near_half := half * (0.25 if f.action.cone_percent > 0 else 1.0)
		var length := far * fill
		var grow := lerpf(near_half, half, fill)
		var outline := PackedVector2Array([_ground(feet, side * near_half), _ground(feet, dir * far + side * half),
			_ground(feet, dir * far - side * half), _ground(feet, -side * near_half)])
		draw_colored_polygon(outline, Color(STYLE.telegraph, 0.1))
		if length > 1.0:
			draw_colored_polygon(PackedVector2Array([_ground(feet, side * near_half), _ground(feet, dir * length + side * grow),
				_ground(feet, dir * length - side * grow), _ground(feet, -side * near_half)]), Color(STYLE.telegraph, 0.34))
		var ring := outline.duplicate()
		ring.append(outline[0])
		draw_polyline(ring, edge, 5.0)
		draw_polyline(ring, warn, 2.5)


func _draw_ground_zones() -> void:
	var paths := {}
	for p in sim.projectiles:
		var data := p.action.projectile
		if data.burst_radius > 0 or data.familiar:
			continue
		if data.speed == 0 and data.lifetime >= ZONE_MIN_LIFE:
			_draw_zone(p, to_screen(p.pos), float(data.radius), _effect_colors(p.action.id),
				data.lifetime - p.ticks_left, data.lifetime)
		elif data.motion == ProjectileData.Motion.ORBIT and not paths.has([p.owner, p.action.id]):
			paths[[p.owner, p.action.id]] = true
			_draw_orbit_path(p)


## A lasting zone: a jagged pool of its element's light on the floor with a
## breathing rim and motes rising from it. Overlapping carpet tiles melt into
## one burning path.
func _draw_zone(p: ProjectileState, ground: Vector2, r: float, colors: Array, age: int, life: int) -> void:
	var alpha := clampf(minf(age / 10.0, (life - age) / 30.0), 0.0, 1.0)
	var key := p.pos.x / 97 + p.pos.y / 89
	var breathe := 0.5 + 0.5 * sin(sim.tick * 0.12 + key)
	var edge := PackedVector2Array()
	var core := PackedVector2Array()
	for k in ZONE_SIDES:
		var a := TAU * k / ZONE_SIDES
		var reach := r * ZONE_REACH * (0.82 + 0.3 * _hash(key + k, 7))
		edge.append(Vector2(cos(a), sin(a)) * reach)
		core.append(Vector2(cos(a), sin(a)) * reach * (0.55 + 0.1 * breathe))
	draw_set_transform(ground, 0.0, Vector2(1.0, Y_SCALE))
	# Soft (art revamp 2026-11-06): the floor glow (EffectGlow) is the zone's light;
	# this is a faint scorch, a wash of its color and a thin breathing rim.
	draw_colored_polygon(edge, Color(STYLE.ink, 0.12 * alpha))
	draw_colored_polygon(core, Color(colors[1], (0.04 + 0.04 * breathe) * alpha))
	edge.append(edge[0])
	draw_polyline(edge, Color(colors[1], (0.12 + 0.18 * breathe) * alpha), 1.0)
	draw_set_transform(Vector2.ZERO)
	for k in ZONE_MOTES:
		var rise := fmod(sim.tick / 45.0 + _hash(key + k, 9), 1.0)
		var spot := Vector2(_hash(key + k, 3) * 2.0 - 1.0, _hash(key + k, 4) * 2.0 - 1.0) * r * 0.7
		_facet(_ground(ground, spot) - Vector2(0, rise * r * 1.8), 1.5 + r * 0.06,
			Color(colors[1], sin(rise * PI) * 0.8 * alpha))


## The ring an orbit turns along around its owner, its dashes spinning the
## way the orbs go.
func _draw_orbit_path(p: ProjectileState) -> void:
	var data := p.action.projectile
	var center := to_screen(sim.fighters[p.owner].pos)
	var colors := _effect_colors(p.action.id)
	var r := float(data.orbit_radius)
	var spin := sim.tick * ORBIT_PATH_SPIN * signf(data.orbit_turn)
	var fade := clampf(p.ticks_left / 20.0, 0.0, 1.0)
	draw_set_transform(center, 0.0, Vector2(1.0, Y_SCALE))
	_arc(Vector2.ZERO, r, 0.0, TAU, 0, Color(STYLE.ink, 0.25 * fade), 4.0)
	_arc(Vector2.ZERO, r, 0.0, TAU, 0, Color(colors[0], 0.12 * fade), 2.0)
	for k in ORBIT_PATH_DASHES:
		var a := spin + TAU * k / ORBIT_PATH_DASHES
		_arc(Vector2.ZERO, r, a, a + PI / ORBIT_PATH_DASHES, 0, Color(colors[1], 0.5 * fade), 2.0)
	draw_set_transform(Vector2.ZERO)


## A comet tail behind an orbiting projectile, along the circle it turns on.
## Returns the way it is heading on screen (along the circle).
func _draw_orbit_tail(p: ProjectileState, ground: Vector2, colors: Array) -> Vector2:
	var center := to_screen(sim.fighters[p.owner].pos)
	var off := ground - center
	var r := Vector2(off.x, off.y / Y_SCALE).length()
	if r < 1.0:
		return Vector2.RIGHT
	var theta := atan2(off.y / Y_SCALE, off.x)
	var turn := signf(p.action.projectile.orbit_turn)
	var lift := Vector2(0, -RIG.shoulder_height)
	draw_set_transform(center + lift, 0.0, Vector2(1.0, Y_SCALE))
	for k in ORBIT_TAIL_STEPS:
		var t := float(k) / ORBIT_TAIL_STEPS
		var from := theta - turn * ORBIT_TAIL * (1.0 - t)
		var to := theta - turn * ORBIT_TAIL * (1.0 - t - 1.0 / ORBIT_TAIL_STEPS)
		_arc(Vector2.ZERO, r, minf(from, to), maxf(from, to), 0, Color(colors[k % 2], 0.15 + 0.5 * t),
			1.0 + float(p.action.projectile.radius) * 0.6 * t)
	draw_set_transform(Vector2.ZERO)
	return Vector2(-sin(theta), cos(theta) * Y_SCALE).normalized() * turn


func _draw_projectiles() -> void:
	for p in sim.projectiles:
		if _supers.hides_projectile(p.action):
			continue  # Its Skill stage draws it (SkillStage.keep_projectiles); the sim's projectile is unchanged.
		var data := p.action.projectile
		var ground := to_screen(p.pos)
		var r := float(data.radius)
		var shape := LOOKS.projectile_shape(p.action.id, data.speed)
		var owner: FighterState = sim.fighters[p.owner] if p.owner >= 0 and p.owner < sim.fighters.size() else null
		var owner_stats: FighterStats = owner.stats if owner else null
		var colors: Array = SkillShapes.colors_of(p.action, owner_stats)
		var size_rung := SkillShapes.size_rung(p.action, owner_stats)
		var age := data.lifetime - p.ticks_left
		if data.burst_radius > 0 and data.rain_count > 0 and data.speed == 0:
			_draw_rain_drop(p, age)
			continue
		if data.burst_radius > 0:
			_draw_bomb(p, age)
			continue
		if data.familiar:
			_draw_familiar(p, ground, age)
			continue
		if data.speed == 0:
			var fading := clampf(float(data.lifetime - age) / 8.0, 0.0, 1.0)
			_shapes.draw_overdraw(ground, r, ImpactWeight.area_outer(r, size_rung, ViewSettings.reduced_effects_on()),
				colors, fading)
			if shape == &"rune":
				_shapes.draw_rune(ground, r * (0.6 + 0.6 * clampf((age + 1) / 6.0, 0.0, 1.0)), colors, fading, age,
					SkillShapes.archetype_of(p.action, owner_stats))
			elif shape == &"pillar":
				# A caster's own pillar is drawn by its sky strike, which outlives the hit.
				if not _sky_strikes.any(func(st): return st.pos == p.pos and st.shape == &"pillar"):
					_shapes.draw_pillar(ground, r, colors, age, data.lifetime, size_rung)
			else:
				_draw_strike(shape, ground, r, colors, age, data.lifetime)
			continue
		var along := _screen_dir(p.facing) if p.dir == Vector2i.ZERO else _screen_vector(p.dir)
		if data.motion == ProjectileData.Motion.ORBIT:
			along = _draw_orbit_tail(p, ground, colors)
		if shape in EffectLooks.GROUND_SHAPES:
			var traveled := float(data.speed) * age / 60.0
			_draw_ground_projectile(shape, ground, along, r, colors, age, traveled)
			continue
		r *= FLYING_SCALE
		# Larger by rung (skill look pass): the head, never a boss's or a soldier's.
		r = ImpactWeight.head_radius(r, size_rung)
		draw_set_transform(ground, 0.0, Vector2(1.0, Y_SCALE))
		_floor_wash(r, Color(STYLE.ink, 0.45))
		draw_set_transform(Vector2.ZERO)
		var c := ground - Vector2(0, RIG.shoulder_height)
		if data.motion != ProjectileData.Motion.ORBIT:
			_draw_trail_behind(p, c, along, r, colors, age)
		if LOOKS.element(p.action.id) in [&"blunt", &"slash", &"pierce"]:
			# Steel and stone: a pale glint behind it and an ink rim, so it never
			# melts into a brown floor.
			_facet(c, r * 1.7, Color(STYLE.flash, STEEL_GLINT_ALPHA * 0.4))
			_arc(c, r * 1.7, 0.0, TAU, 0, Color(STYLE.ink, 0.5), 2.0)
		if shape == &"beam" and owner:
			# A true beam from the caster's hand to its head.
			var hand := to_screen(owner.pos) - Vector2(0, RIG.shoulder_height) + along * float(owner.stats.radius())
			_shapes.draw_beam(hand, c, r, colors, age, size_rung)
		elif shape == &"orb":
			_shapes.draw_orb(c, along, r, colors, age)
		else:
			_draw_flying(shape, c, along, r, colors, age, data.max_hits > 1)


## Every flying projectile leaves a trail (art revamp 2026-11-06): a tapered streak
## of its glow color behind it, as long as TRAIL_SECONDS of its flight (never longer
## than it has flown), and for magic a few sparks shed along it that drift and fade.
## Steel (blunt, slash, pierce) leaves only a faint streak of wind.
func _draw_trail_behind(p: ProjectileState, c: Vector2, along: Vector2, r: float, colors: Array, age: int) -> void:
	var data := p.action.projectile
	var speed := float(data.speed) * p.speed_percent / 100.0
	if speed < TRAIL_MIN_SPEED:
		return
	var length := minf(speed * TRAIL_SECONDS, speed * age / 60.0)
	if length < 4.0:
		return
	var steel := LOOKS.element(p.action.id) in [&"blunt", &"slash", &"pierce"]
	var strength := TRAIL_STEEL if steel else 1.0
	var side := along.orthogonal()
	for k in TRAIL_STEPS:
		var u0 := float(k) / TRAIL_STEPS
		var u1 := float(k + 1) / TRAIL_STEPS
		var w0 := maxf(r, 4.0) * 0.9 * (1.0 - u0)
		var w1 := maxf(r, 4.0) * 0.9 * (1.0 - u1)
		var a := c - along * length * u0
		var b := c - along * length * u1
		draw_colored_polygon(PackedVector2Array([a + side * w0, b + side * w1, b - side * w1, a - side * w0]),
			Color(colors[0], 0.35 * strength * (1.0 - u0)))
	if steel:
		return
	for k in TRAIL_SPARKS:
		var seed := p.action_serial * 7 + k
		var u := fmod(_hash(seed, 71) + age * 0.05, 1.0)
		var at := c - along * length * u + side * (_hash(seed, 73) - 0.5) * r * 2.0 - Vector2(0, u * 10.0)
		_facet(at, 1.2 + r * 0.12 * (1.0 - u), Color(colors[1], 0.8 * (1.0 - u)))


## A flying projectile at `c`, heading along `along`. `multi`: it hits more
## than once, and leaves a trail.
func _draw_flying(shape: StringName, c: Vector2, along: Vector2, r: float, colors: Array, age: int,
		multi: bool) -> void:
	var side := along.orthogonal()
	match shape:
		&"arrow":
			var s := maxf(r / 8.0, 0.8)
			if multi:
				# A streak of wind behind a shot that goes through.
				draw_line(c - along * 90.0 * s, c, Color(colors[0], 0.3), r * 1.2)
				draw_line(c - along * 60.0 * s, c, Color(colors[1], 0.5), r * 0.4)
			_draw_arrow(c, along, s)
		&"knife":
			var tip := c + along * r * 1.8
			var hilt := c - along * r * 0.9
			if multi:
				for k in 2:
					var off := side * (k * 2 - 1) * r * 1.4 - along * r * 2.0
					_draw_knife(c + off, tip + off, hilt + off, side, r, colors, 0.6)
			draw_line(c - along * r * 4.0, hilt, Color(colors[0], 0.45), 2.0)
			_draw_knife(c, tip, hilt, side, r, colors, 1.0)
		&"twin_knife":
			# Two knives thrown side by side, spread across the projectile's width.
			var kr := minf(r * 0.3, 8.0)
			for k in 2:
				var kc := c + side * (k * 2 - 1) * r * 0.6 - along * kr * k
				draw_line(kc - along * kr * 4.0, kc - along * kr * 0.9, Color(colors[0], 0.45), 2.0)
				_draw_knife(kc, kc + along * kr * 1.8, kc - along * kr * 0.9, side, kr, colors, 1.0)
		&"axe":
			# A hatchet spinning end over end.
			var spin := age * 0.55
			var a := Vector2(cos(spin), sin(spin))
			var o := a.orthogonal()
			var handle := c - a * r * 1.4
			var head := c + a * r
			_facet(c, r * 1.8, Color(colors[0], 0.2))
			_arc(c, r * 1.8, spin - 2.4, spin - 0.6, 10, Color(colors[1], 0.6), 2.0)
			draw_line(handle, head, STYLE.ink, 5.0)
			draw_line(handle, head, STYLE.grace_dark, 2.5)
			_inked(PackedVector2Array([head - a * r * 0.3 + o * r * 0.2, head + a * r * 0.4 + o * r * 0.9,
				head + a * r * 0.7, head + a * r * 0.4 - o * r * 0.9, head - a * r * 0.3 - o * r * 0.2]),
				STYLE.arrowhead, 1.5)
		&"shuriken":
			# A four-pointed steel star, spinning fast.
			draw_line(c - along * r * 3.5, c, Color(colors[0], 0.4), r * 0.5)
			_facet(c, r * 1.6, Color(colors[0], 0.22))
			_draw_star(c, r * 1.3, 4, [colors[0], STYLE.arrowhead], 1.0, age * 9)
		&"chakram":
			# A spinning steel ring with a cutting edge, a glint running round it.
			var spin := age * 0.45
			_facet(c, r * 1.4, Color(colors[0], 0.2))
			_arc(c, r, 0.0, TAU, 20, STYLE.ink, r * 0.5)
			_arc(c, r, 0.0, TAU, 20, STYLE.arrowhead, r * 0.3)
			_arc(c, r * 1.15, spin, spin + 1.4, 8, colors[1], 2.0)
			_arc(c, r * 1.15, spin + PI, spin + PI + 1.4, 8, colors[1], 2.0)
		&"boulder":
			for k in 3:
				# Dust kicked up behind it.
				var puff := c - along * r * (1.3 + k * 0.9) + Vector2(0, r * 0.5)
				_facet(puff, r * (0.6 - k * 0.12), Color(colors[0], 0.3 - k * 0.08))
			_draw_rock(c, r * 1.2, age * 0.2, colors, 1.0, 7)
		&"shard":
			# A crystal of light, glinting.
			var tip := c + along * r * 1.9
			var tail := c - along * r * 1.5
			draw_line(c - along * r * 4.0, tail, Color(colors[0], 0.4), r * 0.6)
			_facet(c, r * 1.8, Color(colors[0], 0.3))
			_inked(PackedVector2Array([tip, c + side * r * 0.6, tail, c - side * r * 0.6]), colors[0], 1.5)
			draw_line(tail, tip, colors[1], 2.0)
			if age % 8 < 3:
				_draw_star(c + side * r * 0.3, r * 0.8, 4, colors, 1.0, 0)
		&"missile":
			# A bright dart weaving a little, with a comet tail.
			for k in range(5, 0, -1):
				var back := c - along * k * r * 1.1 + side * sin(age * 0.6 - k) * r * 0.5
				_facet(back, r * (1.0 - k * 0.14), Color(colors[0], 0.55 - k * 0.09))
			_facet(c, r + 2.0, STYLE.ink)
			_facet(c, r, colors[0])
			_facet(c + along * r * 0.3, r * 0.5, colors[1])
		&"spark":
			# A crackling spark.
			for k in 4:
				var ang := age * 0.9 + TAU * k / 4.0 + _hash(age, k)
				var tip := c + Vector2(cos(ang), sin(ang)) * r * (1.8 + _hash(k, age))
				draw_line(c, tip, colors[0], 1.5)
			draw_line(c - along * r * 3.0, c, Color(colors[0], 0.4), r * 0.5)
			_draw_star(c, r * 1.4, 4, colors, 1.0, age * 5)
		&"crescent":
			# A crescent wave (wind, frost or light) with its horns trailing.
			var ang := along.angle()
			var rad := r * 1.8
			var mid := c - along * rad * 0.6
			_arc(mid, rad, ang - 1.2, ang + 1.2, 16, Color(STYLE.ink, 0.7), r * 0.8)
			_arc(mid, rad, ang - 1.2, ang + 1.2, 16, colors[0], r * 0.55)
			_arc(mid, rad, ang - 0.9, ang + 0.9, 12, colors[1], r * 0.22)
			for k in 2:
				var off := side * (k * 2 - 1) * rad * 0.5
				draw_line(c + off - along * rad * 1.6, c + off - along * rad * 0.7, Color(colors[0], 0.4), 2.0)
		&"cloud":
			# A drifting cloud of spores.
			for k in 6:
				var ang := TAU * k / 6.0 + age * 0.04
				var puff := c + Vector2(cos(ang) * r * 0.9, sin(ang) * r * 0.5)
				_facet(puff, r * (0.65 + 0.15 * sin(age * 0.15 + k)), Color(colors[0], 0.3))
			_facet(c, r * 0.75, Color(colors[0], 0.45))
			for k in 6:
				var ang := TAU * _hash(k, 3) + age * 0.05
				var d := r * (0.4 + fmod(age * 0.02 + k * 0.17, 1.0))
				_facet(c + Vector2(cos(ang), sin(ang)) * d, 2.0, Color(colors[1], 0.85))
		&"vine":
			# A thorny vine lashing out, whipping behind its tip.
			var pts := PackedVector2Array()
			for k in 9:
				pts.append(c - along * k * r * 0.9 + side * sin(age * 0.5 - k * 0.8) * r * 0.5 * k / 8.0)
			draw_polyline(pts, STYLE.ink, r * 0.7)
			draw_polyline(pts, colors[0], r * 0.4)
			for k in range(1, 9, 2):
				var n := side * (1.0 if k % 4 == 1 else -1.0)
				draw_line(pts[k], pts[k] + (n - along * 0.6) * r * 0.7, colors[1], 1.5)
			_facet(c, r * 0.45, colors[1])
		&"chain":
			# Links back toward the caster and a spike at the head.
			for k in range(8, 0, -1):
				var link := c - along * k * r * 0.9
				var o := (side if k % 2 == 0 else along) * r * 0.45
				draw_line(link - o, link + o, STYLE.ink, 5.0)
				draw_line(link - o, link + o, colors[0], 2.5)
			_facet(c, r * 1.4, Color(colors[0], 0.25))
			_inked(PackedVector2Array([c + along * r * 1.4, c + side * r * 0.6, c - along * r * 0.3,
				c - side * r * 0.6]), colors[1], 1.5)
		&"spear":
			# A spear or lance of light, flying point first.
			var tip := c + along * r * 1.6
			var tail := c - along * r * 5.0
			draw_line(tail, c, Color(colors[0], 0.3), r * 1.3)
			draw_line(tail, c, STYLE.ink, 5.0)
			draw_line(tail, c, colors[0], 2.5)
			_inked(PackedVector2Array([tip, c + side * r * 0.55, c - along * r * 0.2, c - side * r * 0.55]),
				colors[1], 1.5)
		&"glyph":
			# A turning rune: a square sigil in a ring.
			if multi:
				draw_line(c - along * 70.0, c, Color(colors[0], 0.3), r * 1.4)
			_facet(c, r * 1.6, Color(colors[0], 0.25))
			_arc(c, r * 1.2, 0.0, TAU, 20, STYLE.ink, 4.0)
			_arc(c, r * 1.2, 0.0, TAU, 20, colors[0], 2.0)
			var square := PackedVector2Array()
			for k in 5:
				var ang := age * 0.15 + TAU * k / 4.0
				square.append(c + Vector2(cos(ang), sin(ang)) * r * 0.9)
			draw_polyline(square, colors[1], 2.0)
			draw_line(square[0], square[2], Color(colors[1], 0.6), 1.5)
			draw_line(square[1], square[3], Color(colors[1], 0.6), 1.5)
		&"tornado":
			# A whirling funnel standing on the floor, wider at the top.
			# A funnel of soft bands (review 2026-11-06): a see-through body
			# that sways, wide bands of wind wrapping it, dust kicked up at the foot.
			var base := c + Vector2(0, RIG.shoulder_height)
			var left := PackedVector2Array()
			var right := PackedVector2Array()
			for k in 7:
				var h := float(k) / 6.0
				var mid := base - Vector2(sin(age * 0.2 + k * 0.6) * r * 0.3, h * r * 4.0)
				var w := r * (0.35 + h * 1.1)
				left.append(mid - Vector2(w, 0))
				right.append(mid + Vector2(w, 0))
			right.reverse()
			draw_colored_polygon(left + right, Color(colors[0], 0.22))
			for k in 4:
				var ang := TAU * _hash(k, 41) + age * 0.08
				var d := r * (0.6 + 0.6 * fmod(age * 0.03 + k * 0.25, 1.0))
				_facet(_ground(base, Vector2(cos(ang), sin(ang)) * d), r * 0.45, Color(STYLE.stone_light, 0.25))
			for k in 6:
				var h := (float(k) + 0.5) / 6.0
				var ring := base - Vector2(sin(age * 0.2 + k * 0.6) * r * 0.3, h * r * 4.0)
				var w := r * (0.35 + h * 1.1)
				var turn := age * 0.45 + k * 1.3
				draw_set_transform(ring, 0.0, Vector2(1.0, 0.3))
				_arc(Vector2.ZERO, w, turn, turn + 2.6, 16, Color(colors[0], 0.45), r * 0.5)
				_arc(Vector2.ZERO, w, turn + 0.6, turn + 2.0, 10, Color(colors[1], 0.6), 1.5)
				draw_set_transform(Vector2.ZERO)
		&"fireball":
			# A ball of fire with flames streaming back.
			var flick := sin(age * 0.8) * r * 0.25
			var tail := c - along * (r * (4.0 if multi else 3.0) + flick)
			draw_colored_polygon(PackedVector2Array([c + side * r * 1.1, tail + side * r * 0.25, tail,
				tail - side * r * 0.25, c - side * r * 1.1]), Color(colors[0], 0.55))
			draw_colored_polygon(PackedVector2Array([c + side * r * 0.6, c.lerp(tail, 0.6), c - side * r * 0.6]),
				Color(colors[1], 0.7))
			_draw_orb(c, r, colors)
		&"palm":
			# An open hand of force shoved forward, speed lines behind it.
			for k in 3:
				var off := side * (k - 1) * r * 0.7
				draw_line(c + off - along * r * 3.2, c + off - along * r * 1.2, Color(colors[0], 0.45), 3.0)
			_draw_hand(c, along, r * 1.1, colors, 0.9)
		&"ki":
			# A ball of inner energy with wisps swirling around it.
			_facet(c, r * 1.9, Color(colors[0], 0.18))
			for k in 3:
				var turn := age * 0.35 + TAU * k / 3.0
				_arc(c, r * 1.45, turn, turn + 1.6, 12, Color(colors[0], 0.75), 3.0)
				_arc(c, r * 1.45, turn + 0.9, turn + 1.6, 8, Color(colors[1], 0.9), 1.5)
			_draw_orb(c, r, colors)
		&"roar":
			# Arcs of sound rolling forward, the front one widest.
			var a := along.angle()
			for k in 4:
				var back := c - along * k * r * 0.45
				var wide := r * (1.4 - k * 0.22)
				var pulse := 0.85 + 0.15 * sin(age * 0.9 + k)
				_arc(back, wide * pulse, a - 1.0, a + 1.0, 18, Color(STYLE.ink, 0.45 - k * 0.08), 7.0)
				_arc(back, wide * pulse, a - 1.0, a + 1.0, 18, Color(colors[0], 0.85 - k * 0.17), 4.0)
				_arc(back, wide * pulse, a - 0.6, a + 0.6, 12, Color(colors[1], 0.7 - k * 0.15), 1.5)
		&"bolt":
			# A short, thick beam of lightning: a glowing sheath around a
			# jagged core that crackles anew every other tick, forks at its
			# sides and ends in a bright head. Its width is the hit's.
			var span := r * 3.4
			var tail := c - along * span
			_facet(c - along * span * 0.5, r * 1.5, Color(colors[0], 0.18))
			var crackle := age / 2
			var core := PackedVector2Array([tail])
			for k in range(1, 7):
				var jitter := sin(float(crackle) * 12.9898 + k * 78.233) * 43758.5453
				jitter = (jitter - floorf(jitter)) * 2.0 - 1.0
				core.append(tail.lerp(c, k / 6.0) + side * jitter * r * 0.55)
			core.append(c + along * r * 0.6)
			draw_polyline(core, Color(colors[0], 0.35), r * 1.5)
			draw_polyline(core, STYLE.ink, r * 0.55)
			draw_polyline(core, colors[0], r * 0.38)
			draw_polyline(core, colors[1], r * 0.14)
			for k in [2, 4]:
				var fork := core[k] + (side * (1.0 if k == 2 else -1.0) * 0.8 + along * 0.4) * r * 1.2
				draw_line(core[k], fork, STYLE.ink, 4.0)
				draw_line(core[k], fork, colors[1], 2.0)
			_facet(c + along * r * 0.3, r * 0.9, Color(colors[0], 0.5))
			_facet(c + along * r * 0.3, r * 0.45, colors[1])
		&"beam":
			# A fast beam leaves a trail back toward its shooter.
			draw_line(c - along * 70.0, c, Color(colors[0], 0.35), r * 1.6)
			draw_line(c - along * 70.0, c, Color(colors[1], 0.6), r * 0.6)
			_draw_orb(c, r, colors)
		_:
			_draw_orb(c, r, colors)


## The flash of a body Skill's melee hit through its AF (and a few frames
## after), in front of its user at the hitbox's reach: a fist, an open palm,
## a kick's arc, a rising knee or a crashing impact (EffectLooks.melee_shapes).
func _draw_melee_strike(f: FighterState, feet: Vector2) -> void:
	if f.status != FighterState.Status.ACTION:
		return
	var shape := LOOKS.melee_shape(f.action.id)
	if shape == &"" or SuperStages.owns(f.action):
		return  # A staged Skill draws its own strike (SuperStages).
	var a := f.action
	var since := f.action_tick - a.startup
	var fade := 6
	if since < 0 or since >= a.active + fade:
		return
	var alpha := 1.0 if since < a.active else 1.0 - float(since - a.active) / fade
	var t := clampf(float(since + 1) / maxi(a.active, 1), 0.0, 1.0)
	var colors: Array = _effect_colors(a.id)
	var along := _screen_dir(f.facing)
	var side := along.orthogonal()
	var front := float(f.stats.radius()) + float(f.stats.scaled(int(maxf(a.reach, 12)))) * 0.8
	var tick := f.action_tick
	match shape:
		&"fist":
			# A fist punching out, speed lines behind it; repeats on a flurry.
			var punch := 0.6 + 0.4 * (1.0 - fmod(t * maxf(a.active / 4.0, 1.0), 1.0)) if a.rehit_interval > 0 else t
			var c := feet - Vector2(0, _painter_of(f).rig.shoulder_height) + along * front * (0.7 + 0.3 * punch)
			if a.rehit_interval > 0:
				c += side * (6.0 if tick % 2 == 0 else -6.0)
			for k in 3:
				var off := side * (k - 1) * 5.0
				draw_line(c + off - along * 34.0, c + off - along * 12.0, Color(colors[0], 0.5 * alpha), 3.0)
			_draw_fist(c, along, 14.0, colors, alpha)
			if since < 3:
				_draw_star(c + along * 12.0, 18.0, 6, colors, alpha, tick)
		&"palm":
			var c := feet - Vector2(0, _painter_of(f).rig.shoulder_height) + along * front
			if a.rehit_interval > 0:
				c += side * (8.0 if tick % 2 == 0 else -8.0) + Vector2(0, -6.0 if tick % 4 < 2 else 4.0)
			_draw_hand(c, along, 18.0, colors, alpha)
			_arc(c + along * 9.0, 24.0 + 12.0 * t, along.angle() - 1.1, along.angle() + 1.1, 14,
				Color(colors[0], 0.6 * alpha), 3.0)
		&"kick":
			# The arc the foot sweeps, from low behind the target up through it
			# (higher on a big kick).
			var center := feet - Vector2(0, RIG.hip_height + 6)
			var turn := 1.0 if along.x >= 0.0 else -1.0
			var high := a.hitstun >= 30
			var from := along.angle() + (1.3 if high else 0.9) * turn
			var to := along.angle() - (0.9 if high else 0.5) * turn
			var sweep := lerpf(from, to, t)
			var rad := front * 0.9
			_arc(center, rad, from, sweep, 16, Color(STYLE.ink, 0.5 * alpha), 9.0)
			_arc(center, rad, from, sweep, 16, Color(colors[0], 0.85 * alpha), 6.0)
			_arc(center, rad, lerpf(from, sweep, 0.5), sweep, 10, Color(colors[1], alpha), 2.0)
			var foot := center + Vector2(cos(sweep), sin(sweep)) * rad
			_facet(foot, 8.0, Color(colors[1], alpha))
			if since < 3:
				_draw_star(foot, 18.0, 6, colors, alpha, tick)
		&"knee":
			# A short rising arc and an upward burst where the knee lands.
			var c := feet - Vector2(0, RIG.hip_height + 10) + along * front * 0.8
			_arc(c + Vector2(0, 10), 16.0, -PI * 0.9, -PI * 0.1, 12, Color(colors[0], 0.8 * alpha), 5.0)
			for k in 4:
				var up := Vector2(sin(k - 1.5) * 0.5, -1.0).normalized()
				draw_line(c + up * 10.0, c + up * (18.0 + 10.0 * t), Color(colors[1], alpha), 2.0)
			_draw_star(c, 15.0 + 9.0 * t, 5, colors, alpha, tick)
		&"crash":
			# A heavy impact right in front: a burst star and a shock ring.
			var c := feet - Vector2(0, RIG.neck_height - 4) + along * front * 0.7
			_facet(c, 27.0 + 21.0 * t, Color(colors[0], 0.25 * alpha))
			_draw_star(c, 18.0 + 15.0 * t, 7, colors, alpha, tick)
			_arc(c, 30.0 + 27.0 * t, 0.0, TAU, 24, Color(colors[1], 0.6 * alpha), 2.5)
		&"crescent":
			# A great crescent of light cut through the target (Final Judgment had
			# no drawing at all until the review of 2026-11-06): a wide arc sweeping
			# across the front, an ink edge, a bright core and a flash at its middle.
			var c := feet - Vector2(0, RIG.hip_height + 14.0)
			var rad := front * 1.1
			var mid_ang := along.angle()
			var open := 1.3 * (0.4 + 0.6 * t)
			_arc(c, rad, mid_ang - open, mid_ang + open, 20, Color(STYLE.ink, 0.5 * alpha), 14.0)
			_arc(c, rad, mid_ang - open, mid_ang + open, 20, Color(colors[0], 0.85 * alpha), 10.0)
			_arc(c, rad, mid_ang - open * 0.7, mid_ang + open * 0.7, 14, Color(colors[1], alpha), 4.0)
			_arc(c, rad * 0.8, mid_ang - open * 0.8, mid_ang + open * 0.8, 14, Color(colors[0], 0.4 * alpha), 4.0)
			_draw_star(c + along * rad, 20.0 + 10.0 * t, 8, colors, alpha, tick)
		&"sigil":
			# A rune flaring where the hit lands: a turning square sigil in a
			# ring that opens out, a flash at its heart.
			var c := feet - Vector2(0, _painter_of(f).rig.shoulder_height) + along * front
			var r := 10.0 + 8.0 * t
			_facet(c, r * 1.5, Color(colors[0], 0.22 * alpha))
			_arc(c, r, 0.0, TAU, 20, Color(STYLE.ink, 0.6 * alpha), 4.0)
			_arc(c, r, 0.0, TAU, 20, Color(colors[0], alpha), 2.0)
			var square := PackedVector2Array()
			for k in 5:
				var ang := tick * 0.25 + TAU * k / 4.0
				square.append(c + Vector2(cos(ang), sin(ang)) * r * 0.75)
			draw_polyline(square, Color(colors[1], alpha), 2.0)
			draw_line(square[0], square[2], Color(colors[1], 0.6 * alpha), 1.5)
			draw_line(square[1], square[3], Color(colors[1], 0.6 * alpha), 1.5)
			if since < 3:
				_draw_star(c, 8.0 + 6.0 * t, 4, colors, alpha, tick)
		&"frost_stab":
			# A kris lunge: a wavy ribbon of frost following the blade's
			# thrust out to the hitbox's reach, ice shards leaning back from
			# its tip, a flash where it lands.
			var from := feet - Vector2(0, _painter_of(f).rig.shoulder_height - 2.0) + along * float(f.stats.radius())
			var length := (front - float(f.stats.radius())) * (0.5 + 0.5 * t)
			var tip := from + along * length
			var wave := PackedVector2Array()
			for k in 13:
				var u := k / 12.0
				wave.append(from + along * length * u + side * sin(u * TAU * 1.5 + tick * 0.4) * 5.0 * (1.0 - u * 0.5))
			draw_polyline(wave, Color(STYLE.ink, 0.6 * alpha), 5.0)
			draw_polyline(wave, Color(colors[0], alpha), 3.0)
			draw_polyline(wave, Color(colors[1], 0.9 * alpha), 1.2)
			for k in 4:
				var lane := side * (k - 1.5) * 7.0
				var base := tip - along * (6.0 + 5.0 * k) + lane
				var shard := PackedVector2Array([base + along * (14.0 - 2.0 * k), base + side * 2.5, base - side * 2.5])
				draw_colored_polygon(shard, Color(colors[1], alpha))
				draw_polyline(PackedVector2Array([shard[0], shard[1], shard[2], shard[0]]), Color(STYLE.ink, 0.7 * alpha), 1.2)
			_facet(tip, 9.0 + 5.0 * t, Color(colors[0], 0.3 * alpha))
			if since < 3:
				_draw_star(tip, 10.0 + 6.0 * t, 6, colors, alpha, tick)
		&"verse":
			# Lines of glowing script streaking out from the scroll across the
			# hit's width, flaring where they land.
			var from := feet - Vector2(0, _painter_of(f).rig.shoulder_height) + along * float(f.stats.radius())
			var spread := maxf(f.stats.scaled(a.half_width), 10) * 0.8
			for k in 5:
				var lane := side * spread * (k - 2) / 2.0 * (0.4 + 0.6 * t)
				var head := from + along * (front - float(f.stats.radius())) * (0.4 + 0.6 * t) + lane
				var tail := head - along * (16.0 + 6.0 * (k % 2))
				draw_line(tail, head, Color(STYLE.ink, 0.6 * alpha), 4.0)
				draw_line(tail, head, Color(colors[0], alpha), 2.5)
				_facet(head, 1.5, Color(colors[1], alpha))
			if since < 3:
				_draw_star(from + along * (front - float(f.stats.radius())), 10.0 + 6.0 * t, 6, colors,
					alpha, tick)

	# Every body hit lands with the same impact (review 2026-11-06: the flashes
	# were tiny): a white flash where it hits and a shockwave on the floor.
	if since < MELEE_IMPACT_FRAMES and shape in MELEE_IMPACT_SHAPES:
		var u := float(since) / MELEE_IMPACT_FRAMES
		var spot := feet + along * front * 0.8
		_draw_ring(spot, MELEE_SHOCK_RADIUS * (0.3 + 0.7 * u), colors, 0.8 * (1.0 - u), 3.0)
		_facet(spot - Vector2(0, RIG.hip_height + 10.0), MELEE_FLASH_RADIUS * (1.0 - 0.5 * u),
			Color(STYLE.flash, 0.55 * (1.0 - u)))


## A cartoon fist pointing along `along`, `r` px across.
func _draw_fist(c: Vector2, along: Vector2, r: float, colors: Array, alpha: float) -> void:
	var side := along.orthogonal()
	var pts := PackedVector2Array([c + along * r + side * r * 0.8, c + along * r - side * r * 0.8,
		c - along * r * 0.6 - side * r * 0.9, c - along * r * 0.6 + side * r * 0.9])
	draw_colored_polygon(pts, Color(colors[1], alpha))
	var ring := pts.duplicate()
	ring.append(pts[0])
	draw_polyline(ring, Color(STYLE.ink, alpha), 2.5)
	for k in 3:
		var knuckle := c + along * r * 0.95 + side * r * (0.55 - k * 0.55)
		draw_line(knuckle, knuckle - along * r * 0.5, Color(STYLE.ink, 0.8 * alpha), 1.5)
	_facet(c, r * 1.6, Color(colors[0], 0.25 * alpha))


## An open hand of light pushing along `along`, `r` px across the palm.
func _draw_hand(c: Vector2, along: Vector2, r: float, colors: Array, alpha: float) -> void:
	var side := along.orthogonal()
	_facet(c, r * 1.7, Color(colors[0], 0.25 * alpha))
	for k in 4:
		var base := c + along * r * 0.5 + side * r * (0.75 - k * 0.5)
		var tip := base + along * r * (0.9 if k in [1, 2] else 0.7)
		draw_line(base, tip, Color(STYLE.ink, alpha), r * 0.5)
		draw_line(base, tip, Color(colors[1], alpha), r * 0.3)
	var thumb := c + side * r * 1.0
	draw_line(c, thumb + along * r * 0.4, Color(STYLE.ink, alpha), r * 0.5)
	draw_line(c, thumb + along * r * 0.4, Color(colors[1], alpha), r * 0.3)
	_facet(c, r * 0.8, STYLE.ink)
	_facet(c, r * 0.65, Color(colors[1], alpha))
	_facet(c, r * 0.3, Color(STYLE.flash, alpha))


func _draw_orb(c: Vector2, r: float, colors: Array) -> void:
	_facet(c, r * 1.6, Color(colors[0], 0.25))
	# An ink rim, like the fighters' outlines.
	_facet(c, r + 2.0, STYLE.ink)
	_facet(c, r, colors[0])
	_facet(c, r * 0.5, colors[1])


## An arrow (a shaft, fletching and a head) pointing along `along`, `s` times
## the normal size.
func _draw_arrow(head: Vector2, along: Vector2, s: float) -> void:
	var tail := head - along * 26.0 * s
	draw_line(tail - along * 1.5, head + along * 1.5, STYLE.ink, 5.0 * s)
	draw_line(tail, head, STYLE.type_colors(&"pierce")[0], 2.5 * s)
	draw_line(tail, tail + along * 6.0 * s, STYLE.fletching, 4.0 * s)
	var side := along.orthogonal() * 4.0 * s
	draw_colored_polygon(PackedVector2Array([head + along * 7.0 * s, head + side, head - side]), STYLE.arrowhead)


func _draw_knife(c: Vector2, tip: Vector2, hilt: Vector2, side: Vector2, r: float, colors: Array,
		alpha: float) -> void:
	_facet(c, r * 1.5, Color(colors[0], 0.25 * alpha))
	_inked(PackedVector2Array([tip, c + side * r * 0.45, hilt, c - side * r * 0.45]), Color(colors[1], alpha), 1.5)
	var along := (tip - hilt).normalized()
	draw_line(hilt, hilt - along * r * 0.9, Color(STYLE.ink, alpha), 3.0)
	draw_line(hilt + side * r * 0.6, hilt - side * r * 0.6, Color(STYLE.ink, alpha), 2.5)


## A projectile moving along the floor at `ground`, `traveled` px from where
## it started.
func _draw_ground_projectile(shape: StringName, ground: Vector2, along: Vector2, r: float, colors: Array,
		age: int, traveled: float) -> void:
	var side := along.orthogonal()
	match shape:
		&"roots":
			# Roots bursting out of the floor along the way, the tallest at the head.
			for k in 6:
				var d := k * r * 0.8
				if d > traveled:
					break
				var base := ground - along * d + side * (_hash(k, 1) - 0.5) * r
				_draw_spike(base, r * 0.25, r * (1.8 - k * 0.25), (_hash(k, 2) - 0.5) * r,
					STYLE.grace_dark.lerp(colors[0], 0.5), colors[1])
			_draw_ring(ground, r * 0.8, colors, 0.6, 2.0)
		&"fissure":
			# A crack tearing the floor open behind the head (art revamp 2026-11-06, Ricardo:
			# "more of a crack on the floor than a line"): a jagged dark wedge, widest a little
			# behind the head, with side cracks and a pale broken lip, fixed to the floor (each
			# kink is seeded by its distance from where it started, so it never wiggles), the
			# old end fading; rock spikes burst at the head.
			var origin := ground - along * traveled
			var seed := int(origin.x) * 7 + int(origin.y) * 13
			var count := int(traveled / FISSURE_STEP)
			var first := maxi(0, count - FISSURE_SEGMENTS)
			var mid := PackedVector2Array()
			var widths := PackedFloat32Array()
			for n in range(first, count + 1):
				var d := n * FISSURE_STEP
				var jag := (_hash(seed + n, 61) - 0.5) * FISSURE_JAG
				mid.append(origin + along * d + side * jag)
				var back := (traveled - d) / FISSURE_STEP
				var tail := float(n - first) / float(maxi(count - first, 1))
				widths.append(FISSURE_WIDTH * clampf(back / 2.5, 0.25, 1.0) * clampf(tail * 2.0, 0.2, 1.0))
			mid.append(ground)
			widths.append(1.0)
			_draw_floor_crack(mid, widths, seed, colors, 1.0)
			for k in 3:
				var base := ground + side * (k - 1) * r * 0.7 - along * absf(k - 1) * r * 0.4
				_draw_spike(base, r * 0.35, r * (1.6 + 0.6 * sin(age * 0.4 + k)), (k - 1) * 4.0,
					STYLE.stone_light.lerp(colors[0], 0.4), colors[1])
			_draw_rock(ground - Vector2(0, r * 2.2 + absf(sin(age * 0.3)) * 18.0), r * 0.35, age * 0.4, colors, 1.0, age)
		&"stampede":
			# Spirit beasts charging: see-through bodies galloping at the head.
			var sx := 1.0 if along.x >= 0.0 else -1.0
			for k in 3:
				var off := side * (k - 1) * r * 1.1 - along * absf(k - 1) * r
				var bob := absf(sin(age * 0.5 + k * 1.3)) * 4.0
				_draw_beast(ground + off, r, sx, bob, age + k * 5, colors)
			for k in 4:
				_facet(ground - along * r * (1.5 + k), r * (0.5 - k * 0.08), Color(colors[0], 0.2))
		&"crawl_rune":
			# A rune creeping along the floor, leaving a fading trail.
			for k in 3:
				_draw_ring(ground - along * r * (1.2 + k * 0.9), r * (0.6 - k * 0.12), colors, 0.4 - k * 0.1, 2.0)
			_draw_rune(ground, r * 1.3, colors, 1.0, age * 3)


## The crack's dark wedge along `mid` as triangles (3 points each, flat): a strip of two
## triangles per segment, never one polygon, so a sharp kink or a repeated point can't make
## it cross itself ("Invalid polygon data, triangulation failed", 2026-11-13); a degenerate
## triangle (no area) is left out. `tests/test_floor_crack.gd` checks it over many seeds.
func _crack_wedge(mid: PackedVector2Array, widths: PackedFloat32Array, seed: int) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for n in mid.size():
		var dir := (mid[mini(n + 1, mid.size() - 1)] - mid[maxi(n - 1, 0)]).normalized()
		var w := widths[n] * (0.7 + 0.6 * _hash(seed + n, 63))
		var off := Vector2(-dir.y, dir.x * Y_SCALE) * w
		left.append(mid[n] + off)
		right.append(mid[n] - off)
	var tris := PackedVector2Array()
	for n in mid.size() - 1:
		for tri in [[left[n], left[n + 1], right[n + 1]], [left[n], right[n + 1], right[n]]]:
			var area: float = (tri[1] - tri[0]).cross(tri[2] - tri[0])
			if absf(area) > 0.01:
				tris.append_array(PackedVector2Array(tri))
	return tris


## A crack in the floor along `mid` (screen points), `widths` its half width at
## each point: a jagged dark wedge, a pale broken lip on its far side, a thin line
## of the element's color in its depth and short side cracks off every few
## kinks. Shared by every crack on the floor (the travelling fissure, the
## earthquake), so they all read the same (art revamp 2026-11-06).
func _draw_floor_crack(mid: PackedVector2Array, widths: PackedFloat32Array, seed: int, colors: Array,
		alpha: float) -> void:
	if mid.size() < 2 or alpha <= 0.01:
		return
	var wedge := _crack_wedge(mid, widths, seed)
	for t in range(0, wedge.size(), 3):
		draw_colored_polygon(PackedVector2Array([wedge[t], wedge[t + 1], wedge[t + 2]]), Color(STYLE.ink, 0.9 * alpha))
	var lip := PackedVector2Array()
	for n in mid.size():
		var dir := (mid[mini(n + 1, mid.size() - 1)] - mid[maxi(n - 1, 0)]).normalized()
		var w := widths[n] * (0.7 + 0.6 * _hash(seed + n, 63))
		lip.append(mid[n] + Vector2(-dir.y, dir.x * Y_SCALE) * w)
	for n in lip.size():
		lip[n] -= Vector2(0, 1.5)
	draw_polyline(lip, Color(STYLE.stone_light, 0.45 * alpha), 1.5)
	draw_polyline(mid, Color(colors[0].darkened(0.2), 0.45 * alpha), 1.0)
	for n in range(1, mid.size() - 2):
		if (seed + n) % 3 != 0:
			continue
		var dir := (mid[n + 1] - mid[n]).normalized()
		var sgn := 1.0 if (seed + n) % 2 == 0 else -1.0
		var out := dir * 0.5 + Vector2(-dir.y, dir.x) * sgn
		var branch := FISSURE_BRANCH * (0.6 + 0.6 * _hash(seed + n, 65))
		var b1 := mid[n] + Vector2(out.x, out.y * Y_SCALE) * branch
		var out2 := dir * 0.3 + Vector2(-dir.y, dir.x) * sgn * 0.8
		var b2 := b1 + Vector2(out2.x, out2.y * Y_SCALE) * branch * 0.6
		draw_polyline(PackedVector2Array([mid[n], b1, b2]), Color(STYLE.ink, 0.8 * alpha), 2.0)


## A spirit beast (a stag or boar of light) standing on `ground`, facing `sx`.
func _draw_beast(ground: Vector2, r: float, sx: float, bob: float, step: int, colors: Array) -> void:
	var body := ground - Vector2(0, r * 0.7 + bob)
	for k in 4:
		var x := (k - 1.5) * r * 0.4
		var swing := sin(step * 0.6 + k * 1.6) * r * 0.3
		draw_line(body + Vector2(x, 0), ground + Vector2(x + swing, -bob * 0.5), Color(colors[0], 0.7), 2.5)
	draw_set_transform(body, 0.0, Vector2(1.6, 0.9))
	_facet(Vector2.ZERO, r * 0.6, Color(colors[0], 0.55))
	_facet(Vector2.ZERO, r * 0.35, Color(colors[1], 0.5))
	draw_set_transform(Vector2.ZERO)
	var head := body + Vector2(sx * r * 1.0, -r * 0.45)
	_facet(head, r * 0.35, Color(colors[1], 0.75))
	draw_line(head, head + Vector2(sx * r * 0.2, -r * 0.8), Color(colors[1], 0.8), 2.0)
	draw_line(head, head + Vector2(-sx * r * 0.3, -r * 0.7), Color(colors[1], 0.8), 2.0)


## A strike on a spot (a projectile with speed 0), `age` frames into its
## `life`: a column of light, a magic circle, a rain of arrows, a meteor...
func _draw_strike(shape: StringName, ground: Vector2, r: float, colors: Array, age: int, life: int) -> void:
	var alpha := clampf(float(life - age) / 8.0, 0.0, 1.0)
	var grow := clampf((age + 1) / 6.0, 0.0, 1.0)
	match shape:
		&"rune":
			_draw_rune(ground, r * (0.6 + 0.6 * grow), colors, alpha, age)
		&"arrow_rain":
			# Arrows falling all over the spot, more stuck in the floor.
			draw_set_transform(ground, 0.0, Vector2(1.0, Y_SCALE))
			_floor_wash(r * 1.2, Color(STYLE.ink, 0.25 * alpha))
			draw_set_transform(Vector2.ZERO)
			var count := 4 + int(r / 6.0)
			for k in count:
				var spot := _ground(ground, Vector2(_hash(k, 1) * 2.0 - 1.0, _hash(k, 2) * 2.0 - 1.0) * r)
				var fall := fmod(age * 0.07 + _hash(k, 3), 1.0)
				var down := Vector2(0.25, 1.0).normalized()
				_draw_arrow(spot - down * (1.0 - fall) * 170.0, down, 0.8)
				if age > 8 and k % 2 == 0:
					var stuck := _ground(ground, Vector2(_hash(k, 4) * 2.0 - 1.0, _hash(k, 5) * 2.0 - 1.0) * r)
					draw_line(stuck, stuck - down * 14.0, Color(STYLE.ink, alpha), 3.0)
					draw_line(stuck - down * 14.0, stuck - down * 10.0, Color(STYLE.fletching, alpha), 3.0)
		&"meteor":
			# A burning rock falls onto the spot, then the crater burns.
			if age < 8:
				var fall := float(age + 1) / 8.0
				var rock := ground + Vector2(-180, -380) * (1.0 - fall)
				_draw_fire_tail(rock, Vector2(180, 380).normalized(), r * 0.6, r * 3.2, colors, age)
				_draw_rock(rock, r * 0.6, age * 0.4, colors, 1.0, 3)
			else:
				for k in 8:
					var ang := TAU * k / 8.0
					var base := _ground(ground, Vector2(cos(ang), sin(ang)) * r * 0.8)
					_draw_flame(base, r * 0.45, colors, alpha, k)
			_draw_ring(ground, r * (0.6 + 0.6 * grow), colors, alpha, 4.0)
			draw_set_transform(ground, 0.0, Vector2(1.0, Y_SCALE))
			_floor_wash(r, Color(colors[0], 0.25 * alpha))
			draw_set_transform(Vector2.ZERO)
		&"lightning":
			# Bolts hammering down onto the spot.
			if age % 6 < 3:
				_draw_bolt(ground - Vector2(0, 420), ground, Color(colors[1], alpha), 6.0, age)
				_draw_bolt(ground - Vector2(-20, 420), ground, Color(colors[0], 0.7 * alpha), 3.0, age + 5)
			_facet(ground - Vector2(0, 8), r * 0.6, Color(STYLE.flash, 0.4 * alpha))
			_draw_ring(ground, r, colors, alpha, 3.0)
		&"flames":
			# Fire licking up from the spot.
			draw_set_transform(ground, 0.0, Vector2(1.0, Y_SCALE))
			_floor_wash(r * 1.1, Color(colors[0], 0.12 * alpha))
			draw_set_transform(Vector2.ZERO)
			# A big fire is more flames, not bigger ones (FLAME_MAX), spread over its area.
			var count := clampi(int(r * r / FLAME_AREA_PER), 7, FLAME_MOST)
			for k in count:
				var ang := TAU * _hash(k, 1)
				var base := _ground(ground, Vector2(cos(ang), sin(ang)) * r * sqrt(_hash(k, 2)))
				_draw_flame(base, r * (0.5 + 0.4 * _hash(k, 3)) * grow, colors, alpha, k)
		&"thorns":
			# Briars erupting from the spot.
			for k in 10:
				var ang := TAU * _hash(k, 1)
				var base := _ground(ground, Vector2(cos(ang), sin(ang)) * r * (0.2 + 0.8 * _hash(k, 2)))
				_draw_spike(base, 3.5, r * (0.6 + 0.6 * _hash(k, 3)) * grow, (_hash(k, 4) - 0.5) * 10.0,
					Color(STYLE.stone_dark.lerp(colors[0], 0.6), alpha), Color(colors[1], alpha))
			_draw_ring(ground, r, colors, alpha * 0.7, 2.0)
		&"clap":
			# A boom of air: a flash, a burst ring and dust thrown out.
			var mid := ground - Vector2(0, RIG.shoulder_height * 0.7)
			if age < 4:
				_facet(mid, r * 0.7 * grow, Color(STYLE.flash, 0.8 * alpha))
			_draw_star(mid, r * (0.4 + 0.5 * grow), 10, colors, alpha, age)
			_arc(mid, r * (0.5 + 0.9 * grow), 0.0, TAU, 32, Color(colors[0], 0.7 * alpha), 4.0)
			_arc(mid, r * (0.3 + 1.1 * grow), 0.0, TAU, 32, Color(colors[1], 0.4 * alpha), 2.0)
			for k in 8:
				var ang := TAU * k / 8.0
				var puff := _ground(ground, Vector2(cos(ang), sin(ang)) * r * (0.5 + 0.8 * grow))
				_facet(puff, 4.0 + 4.0 * (1.0 - grow), Color(colors[0], 0.35 * alpha))
			_draw_ring(ground, r * (0.6 + 0.6 * grow), colors, alpha, 3.0)
		_:
			# A column of light coming down onto the spot.
			draw_set_transform(ground, 0.0, Vector2(1.0, Y_SCALE))
			_floor_wash(r * 1.3, Color(colors[0], 0.35 * alpha))
			draw_set_transform(Vector2.ZERO)
			_draw_column(ground, r, colors, alpha)
			_draw_motes(ground, r, colors, alpha, age)


## The screen direction a facing points to, squashed by the camera.
func _screen_dir(facing: int) -> Vector2:
	return _screen_vector(Facing.VECTORS[facing])


## The same for any Facing.SCALE long vector (an aimed projectile's).
func _screen_vector(v: Vector2i) -> Vector2:
	var dir := Vector2(v) / Facing.SCALE
	return Vector2(dir.x, dir.y * Y_SCALE).normalized()


## A point on the floor `offset` px (flat, before the camera squash) from `center`.
func _ground(center: Vector2, offset: Vector2) -> Vector2:
	return center + Vector2(offset.x, offset.y * Y_SCALE)


## A filled polygon with an ink outline.
func _inked(points: PackedVector2Array, fill: Color, width: float) -> void:
	draw_colored_polygon(points, fill)
	var ring := points.duplicate()
	ring.append(points[0])
	draw_polyline(ring, Color(STYLE.ink, 0.85 * fill.a), width)


## A steady pseudo-random number in [0, 1) for a pair of ints, so that
## scattered pieces stay put from frame to frame.
func _hash(a: int, b: int) -> float:
	return fposmod(sin(float(a * 127 + b * 311) + 0.5) * 43758.5453, 1.0)


## A flame tongue rising from `base`: a flickering teardrop `size` px tall.
func _draw_flame(base: Vector2, size: float, colors: Array, alpha: float, seed: int) -> void:
	# A tongue of fire (art revamp 2026-11-06): a rounded base tapering to a
	# swaying tip, its sides licking, in three layers from the dark outer flame to
	# a pale core, translucent so what burns stays readable. Never taller than
	# FLAME_MAX: a big fire is many flames, not one giant one.
	size = minf(size, FLAME_MAX)
	if size < 1.0:
		return
	var tt := sim.tick + seed * 7
	var height := size * (1.15 + 0.2 * sin(tt * 0.45 + seed * 1.7) + 0.1 * sin(tt * 1.3 + seed))
	var sway := sin(tt * 0.3 + seed) * size * 0.22
	var layers := [[1.0, colors[0], 0.55], [0.68, colors[0].lerp(colors[1], 0.55), 0.8],
		[0.38, colors[1].lightened(0.35), 0.95]]
	for layer in layers:
		var k: float = layer[0]
		var w := size * 0.52 * k
		var h := height * (0.55 + 0.45 * k)
		var pts := PackedVector2Array()
		# The rounded bottom, then up each side to the tip, licking as it goes.
		for n in 7:
			var a := PI * n / 6.0
			pts.append(base + Vector2(cos(a) * w, sin(a) * w * 0.35))
		for n in range(1, FLAME_SIDE_STEPS + 1):
			var u := float(n) / FLAME_SIDE_STEPS
			var lick := sin(tt * 0.6 + u * 5.0 + seed) * w * 0.18 * u
			pts.append(base + Vector2(-w * sqrt(1.0 - u) * (1.0 + 0.3 * sin(PI * u)) + sway * u * u + lick, -h * u))
		for n in range(FLAME_SIDE_STEPS - 1, 0, -1):
			var u := float(n) / FLAME_SIDE_STEPS
			var lick := sin(tt * 0.6 + u * 5.0 + seed + 2.0) * w * 0.18 * u
			pts.append(base + Vector2(w * sqrt(1.0 - u) * (1.0 + 0.3 * sin(PI * u)) + sway * u * u + lick, -h * u))
		pts.reverse()
		var c: Color = layer[1]
		draw_colored_polygon(pts, Color(c, float(layer[2]) * alpha))
	# An ember rising off the tip now and then.
	var rise := fmod(tt / 40.0 + _hash(seed, 21), 1.0)
	if rise < 0.6:
		var ember := base + Vector2(sway + sin(tt * 0.2 + seed) * 4.0, -height * (1.0 + rise * 1.2))
		_facet(ember, 1.6 * (1.0 - rise), Color(colors[1].lightened(0.4), alpha * (1.0 - rise / 0.6)))


## A thorn, spike or crystal rising from `base`: an inked triangle `h` px tall.
func _draw_spike(base: Vector2, w: float, h: float, lean: float, fill: Color, tip_color: Color) -> void:
	if h < 1.0:
		return
	var tip := base + Vector2(lean, -h)
	_inked(PackedVector2Array([base - Vector2(w, 0), tip, base + Vector2(w, 0)]), fill, 1.5)
	draw_line(base.lerp(tip, 0.55), tip, tip_color, 1.5)


## A column of light from the sky onto `ground`.
func _draw_column(ground: Vector2, width: float, colors: Array, alpha: float) -> void:
	var sky := ground - Vector2(0, 420)
	draw_line(sky, ground, Color(colors[0], 0.45 * alpha), width * 1.4)
	draw_line(sky, ground, Color(colors[1], alpha), width * 0.5)


## A rock: an irregular inked polygon of `r` px, turned by `spin`.
func _draw_rock(center: Vector2, r: float, spin: float, colors: Array, alpha: float, seed: int) -> void:
	var pts := PackedVector2Array()
	for k in 8:
		var ang := spin + TAU * k / 8.0
		pts.append(center + Vector2(cos(ang), sin(ang)) * r * (0.75 + 0.3 * _hash(seed, k)))
	var body := STYLE.stone_light.lerp(colors[0], 0.35)
	_inked(pts, Color(body, alpha), 2.0)
	# Faceted (review 2026-11-06): a lit face toward the top left and a shaded
	# face toward the bottom right, so the rock reads as a solid lump, not a blob.
	var top := 0
	var low := 0
	for k in pts.size():
		if pts[k].y + pts[k].x < pts[top].y + pts[top].x:
			top = k
		if pts[k].y + pts[k].x > pts[low].y + pts[low].x:
			low = k
	var n := pts.size()
	draw_colored_polygon(PackedVector2Array([center, pts[(top + n - 1) % n], pts[top], pts[(top + 1) % n]]),
		Color(body.lightened(0.35), alpha))
	draw_colored_polygon(PackedVector2Array([center, pts[(low + n - 1) % n], pts[low], pts[(low + 1) % n]]),
		Color(body.darkened(0.4), alpha))
	draw_line(center + Vector2(cos(spin), sin(spin)) * r * 0.5, center - Vector2(cos(spin + 0.6),
		sin(spin + 0.6)) * r * 0.3, Color(STYLE.ink, 0.6 * alpha), 1.5)


## A tail of fire streaming behind a burning thing at `head` that travels along
## `along`: three tapered layers from the dark outer flame to a pale core,
## flickering. Used by the falling meteor (review 2026-11-06).
func _draw_fire_tail(head: Vector2, along: Vector2, width: float, length: float, colors: Array, age: int) -> void:
	var side := along.orthogonal()
	for layer in 3:
		var w := width * (1.2 - layer * 0.35)
		var l := length * (1.0 - layer * 0.25) * (0.9 + 0.1 * sin(age * 0.9 + layer))
		var pts := PackedVector2Array([head + side * w])
		for k in range(1, 5):
			var u := k / 4.0
			pts.append(head - along * l * u + side * w * (1.0 - u) * (0.8 + 0.3 * sin(age * 0.7 + k + layer)))
		for k in range(4, 0, -1):
			var u := k / 4.0
			pts.append(head - along * l * u - side * w * (1.0 - u) * (0.8 + 0.3 * cos(age * 0.6 + k + layer)))
		pts.append(head - side * w)
		var col: Color = [Color(colors[0].darkened(0.2), 0.55), Color(colors[0], 0.75), Color(colors[1], 0.85)][layer]
		draw_colored_polygon(pts, col)

## The Skills bar along the bottom edge: a slot per Special and the Super,
## with its input and cost, lit when usable now, dimmed when a
## resource is short (the bottom strip shows how close) and struck out when
## the weapons in hand can't use it. `x` is the bar's left edge; the bar is
## SLOT_SIZE.y high and ends at the bottom of the 1280×720 view.
func _draw_skill_bar(f: FighterState, x: float, buttons := "") -> void:
	var y := 720.0 - SLOT_SIZE.y - 10.0
	for slot in SkillSlots.slots(sim, f):
		_draw_skill_slot(Rect2(Vector2(x, y), SLOT_SIZE), f, slot, buttons)
		x += SLOT_SIZE.x + SLOT_GAP


## An empty Skill slot: a dim diamond ring with a dot at its heart.
func _draw_empty_slot_glyph(center: Vector2) -> void:
	var ring := PackedVector2Array([center + Vector2(0, -EMPTY_GLYPH_R), center + Vector2(EMPTY_GLYPH_R, 0),
		center + Vector2(0, EMPTY_GLYPH_R), center + Vector2(-EMPTY_GLYPH_R, 0), center + Vector2(0, -EMPTY_GLYPH_R)])
	draw_polyline(ring, Color(STYLE.bone, 0.3), 1.5)
	draw_circle(center, 2.0, Color(STYLE.bone, 0.3))


## Whether the Combat options automate the Skill slot `action`.
func _slot_automated(f: FighterState, action: String) -> bool:
	if action.begins_with("special"):
		return AutoCombat.automates(f, AutoFlags.SPECIALS)
	return action == "super" and AutoCombat.automates(f, AutoFlags.SUPERS)


func _draw_skill_slot(rect: Rect2, f: FighterState, slot: Dictionary, buttons := "") -> void:
	var state: int = slot.state
	var skill: ActionData = slot.skill
	_draw_frame(rect)
	if state == SkillSlots.State.EMPTY:
		_draw_empty_slot_glyph(rect.get_center())
		return
	var gauge_move := skill.super_cost > 0
	var lit := STYLE.grace if gauge_move else STYLE.mana.lightened(0.4)
	var ready := state == SkillSlots.State.READY
	var color := lit if ready else Color(STYLE.bone, 0.4)
	if f.action == skill and f.status == FighterState.Status.ACTION:
		draw_rect(rect, Color(STYLE.grace, 0.35))
	elif ready:
		draw_rect(rect.grow(2.0), Color(lit, 0.9), false, 1.5)
	_draw_cooldown_sweep(rect, f, slot)
	# What fills the strip along the bottom: the share of the cost held.
	var strip := Rect2(rect.position + Vector2(0, rect.size.y - 5), Vector2(rect.size.x * slot.fill, 5))
	draw_rect(strip, lit if ready else Color(STYLE.bone, 0.35))
	# The Skill's icon on the left; its button and cost on the right.
	var icon_box := Rect2(rect.position + Vector2(3, 3), Vector2.ONE * SLOT_ICON)
	var colors := SkillIcons.colors(STYLE, skill)
	var glow: Color = colors[0]
	IconFrame.draw_tile(self, icon_box, glow.darkened(0.78), glow.darkened(0.68), lit if ready else Color(STYLE.bone, 0.3))
	var art := SkillIcons.colored(STYLE, skill, SkillIcons.SIDE_HUD)
	if art:
		draw_texture_rect(art, icon_box.grow(-SLOT_ICON * 0.1), false, Color.WHITE if ready else Color(1, 1, 1, 0.45))
	IconFrame.draw_pips(self, icon_box, SkillIcons.bars(skill))
	if int(slot.get("level", 1)) > 1:
		# The Skill's level (it grows with use), a small gold number in the icon's top right corner.
		_text_centered(icon_box.position + Vector2(SLOT_ICON - 9, 9), str(slot.level), 10, STYLE.grace_pale if ready else Color(STYLE.bone, 0.5), 18)
	var text_x := rect.position.x + SLOT_ICON + 6.0 + (rect.size.x - SLOT_ICON - 6.0) / 2.0
	var text_width := rect.size.x - SLOT_ICON - 8.0
	# The keyboard key and the pad button on two lines, then the cost.
	var names := (_side_button(buttons, slot.action) if buttons != "" else _slot_button(slot.action)).split(" / ")
	if _slot_automated(f, slot.action):
		# Combat options: this kind fires by itself.
		names = PackedStringArray(["AUTO"])
	var button_color := Color(STYLE.bone, 0.85 if ready else 0.4)
	for k in mini(names.size(), 2):
		_text_centered(Vector2(text_x, rect.position.y + 15 + k * 12), names[k], 10, button_color, text_width)
	var cost_color := color
	if state == SkillSlots.State.SHORT:
		cost_color = STYLE.health.lightened(0.35)
	_text_centered(Vector2(text_x, rect.position.y + 43), slot.cost, 10, cost_color, text_width)
	if state == SkillSlots.State.LOCKED:
		draw_line(rect.position + Vector2(6, rect.size.y - 8), rect.position + Vector2(rect.size.x - 6, 8), Color(STYLE.health, 0.7), 2.0)


## A Special's cooldown on its slot: a dark sweep over the icon that shrinks as the cooldown runs out, and a short
## white flash when it comes back. View only.
func _draw_cooldown_sweep(rect: Rect2, f: FighterState, slot: Dictionary) -> void:
	var key := "%d/%s" % [f.get_instance_id(), slot.action]
	var left: int = slot.cooldown_left
	var total: int = slot.cooldown_total
	if left > 0 and total > 0:
		var share := clampf(float(left) / total, 0.0, 1.0)
		var icon_box := Rect2(rect.position + Vector2(3, 3), Vector2.ONE * SLOT_ICON)
		var h := icon_box.size.y * share
		draw_rect(Rect2(icon_box.position, Vector2(icon_box.size.x, h)), Color(STYLE.ink, 0.72))
		draw_line(icon_box.position + Vector2(0, h), icon_box.position + Vector2(icon_box.size.x, h), Color(STYLE.bone, 0.5), 1.0)
		_slot_cooling[key] = true
		return
	if _slot_cooling.get(key, false):
		_slot_cooling[key] = false
		_slot_flash[key] = SLOT_FLASH_FRAMES
	var frames: int = _slot_flash.get(key, 0)
	if frames > 0:
		_slot_flash[key] = frames - 1
		draw_rect(rect.grow(2.0), Color(STYLE.bone, 0.55 * frames / SLOT_FLASH_FRAMES))


## The gamepad name of an action's binding, with the keyboard's when it
## fits, e.g. "J / RB".
func _slot_button(action: String) -> String:
	return _button_names(action)


## The button of an action for one Versus side ("side0" / "side1" as `side`):
## the key of a keyboard player, the pad button of a gamepad player, nothing
## for the AI.
func _side_button(side: String, action: String) -> String:
	var k := int(side.trim_prefix("side"))
	var b: InputBindings = side_bindings[k] if k < side_bindings.size() else null
	if b == null:
		return ""
	var on_keys := b.controller == InputBindings.KEYBOARD_CONTROLLER or b.controller == InputBindings.ANY_CONTROLLER
	var device := InputBindings.Device.KEYBOARD if on_keys \
		else InputBindings.Device.GAMEPAD
	return b.describe(device, action)


## Text centered on `pos.x` (pos.y is the baseline), shrunk to fit `width`.
func _text_centered(pos: Vector2, text: String, size: int, color: Color, width: float) -> void:
	while size > 8 and _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		size -= 1
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_text(pos - Vector2(w / 2.0, 0), text, size, color)


## The flash left where a strike (a projectile with speed 0) came down, fading
## out: a column of light, a bolt, or a glow on the floor.
func _draw_sky_strikes() -> void:
	for st in _sky_strikes:
		var ground := to_screen(st.pos)
		var alpha := 1.0 - float(st.age) / SKY_STRIKE_LIFE
		var colors: Array = st.colors
		var r: float = st.radius
		draw_set_transform(ground, 0.0, Vector2(1.0, Y_SCALE))
		_floor_wash(r * 1.3, Color(colors[0], 0.35 * alpha))
		draw_set_transform(Vector2.ZERO)
		match st.shape:
			&"pillar":
				# Falls from above and lands on its ground ring (skill look pass), on the strike's own clock.
				_shapes.draw_pillar(ground, r, colors, st.age, SKY_STRIKE_LIFE, int(st.get("rung", 1)))
			&"lightning":
				_draw_bolt(ground - Vector2(0, 420), ground, Color(colors[1], alpha), 5.0, st.age)
				_draw_bolt(ground - Vector2(-20, 420), ground, Color(colors[0], 0.7 * alpha), 3.0, st.age + 5)
			&"meteor":
				var t := float(st.age) / SKY_STRIKE_LIFE
				_draw_ring(ground, r * (0.6 + t), colors, alpha, 4.0)
				for k in 6:
					var ang := TAU * k / 6.0
					_draw_flame(_ground(ground, Vector2(cos(ang), sin(ang)) * r * 0.7), r * 0.5, colors, alpha, k)

## Small bolts striking targets hit with a lightning buff's bonus damage.
func _draw_bolts() -> void:
	for b in _bolts:
		var target := to_screen(b.pos) - Vector2(0, _painter.head_top() * 0.6)
		var alpha := 1.0 - float(b.age) / BOLT_LIFE
		_draw_bolt(target - Vector2(-10, 90), target, Color(_lightning()[1], alpha), 3.0, b.age)
		_facet(target, 8.0 * alpha, Color(STYLE.flash, alpha * 0.7))


func _draw_popups() -> void:
	for p in _popups:
		var pos := _popup_clear_of_bars(to_screen(p.pos) - Vector2(16, 60 + p.age), p.text)
		var c: Color = p.color
		c.a = 1.0 - float(p.age) / POPUP_LIFE
		_title(pos, p.text, POPUP_TEXT_SIZE, c)


## The screen rectangles of the Health bars the HUD draws now.
func health_bar_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if not show_hud:
		return rects
	if not versus_names.is_empty():
		for side in mini(versus_names.size(), sim.fighters.size()):
			var x := 20.0 if side == 0 else 1020.0
			rects.append(Rect2(Vector2(x, 36.0 - POPUP_BAR_HEAD), BAR_SIZE + Vector2(0, POPUP_BAR_HEAD)))
		return rects
	rects.append(Rect2(Vector2(20, 20), BAR_SIZE))
	if sim.fighters.size() > 1 and show_opponent:
		rects.append(Rect2(Vector2(940, 20), BAR_SIZE))
	return rects


## Where a popup is drawn so it stays off every Health bar: when its text box
## meets one it slides sideways to the bar's inner edge (the side facing the
## middle of the screen) plus a margin.
func _popup_clear_of_bars(pos: Vector2, text: String) -> Vector2:
	var font: Font = _title_font if _title_font else ThemeDB.fallback_font
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, POPUP_TEXT_SIZE).x
	var box := Rect2(pos - Vector2(0, POPUP_TEXT_SIZE), Vector2(width, POPUP_TEXT_SIZE + 4))
	for bar in health_bar_rects():
		var keep := bar.grow(POPUP_BAR_MARGIN)
		if not keep.intersects(box):
			continue
		var middle := view_size().x / 2.0
		if bar.get_center().x < middle:
			pos.x = keep.end.x
		else:
			pos.x = keep.position.x - width
		box.position.x = pos.x
	# The Health bar over a head: the popup rises above it.
	for bar in _head_bar_rects():
		if bar.grow(POPUP_BAR_MARGIN * 0.5).intersects(box):
			pos.y = bar.position.y - POPUP_BAR_MARGIN * 0.5 - 4.0
			box.position.y = pos.y - POPUP_TEXT_SIZE
	return pos


## The boxes of the Health bars drawn over fighters' heads.
func _head_bar_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for f in sim.fighters:
		if f.dormant or (show_hud and BossRules.is_boss(f)) or _far_off_screen(f):
			continue
		var top := to_screen(f.pos) - Vector2(0, _head_top(f) + _hover_of(f))
		rects.append(Rect2(top + Vector2(-HEAD_BAR_HALF_WIDTH, -HEAD_BAR_UP),
			Vector2(HEAD_BAR_HALF_WIDTH * 2.0, HEAD_BAR_UP - HEAD_BAR_DOWN)))
	return rects


## The halo over a played fighter's head: the Super gauge with
## a tick per bar once it holds some. Each row is a thin ink-framed bar.
func _draw_halo(f: FighterState) -> void:
	if f.status == FighterState.Status.KO:
		return
	# No Health row: the HUD already shows it, one Health bar at a time.
	var rows: Array[Array] = []
	var super_max := sim.super_max_milli(f)
	if f.stats.has_super_gauge() and super_max > 0 and f.super_milli > 0:
		rows.append([f.super_milli / float(super_max), STYLE.grace, 3.0])
	if rows.is_empty():
		return
	var width := 48.0
	var total := 0.0
	for r in rows:
		total += r[2] + 1.0
	var at := to_screen(f.pos) - Vector2(width / 2.0, 84.0 * f.stats.size_percent() / 100.0 + total)
	draw_rect(Rect2(at - Vector2(2, 2), Vector2(width + 4, total + 3)), Color(STYLE.ink, 0.85))
	var y := 0.0
	for r in rows:
		draw_rect(Rect2(at + Vector2(0, y), Vector2(width * clampf(r[0], 0.0, 1.0), r[2])), r[1])
		y += r[2] + 1.0
	if f.stats.has_super_gauge() and super_max > 0 and f.super_milli > 0:
		# A tick per full Super bar on the gauge row.
		var per_bar := sim.config.super_bar_size * 1000
		var gy := at.y + y - 4.0
		var k := per_bar
		while k < super_max:
			var x := at.x + width * k / super_max
			draw_line(Vector2(x, gy), Vector2(x, gy + 3.0), STYLE.ink, 1.0)
			k += per_bar


## Whether a fighter other than the player stands behind the corner bars.
func _hud_covered() -> bool:
	for i in sim.fighters.size():
		var f := sim.fighters[i]
		if i == hud_fighter or f.health() <= 0:
			continue
		var at := window_pos(f.pos)
		var body := Rect2(at.x - BODY_SIDE * zoom, at.y - BODY_UP * zoom, BODY_SIDE * 2.0 * zoom, (BODY_UP + BODY_DOWN) * zoom)
		if body.intersects(HUD_COVER) or (show_opponent and body.intersects(HUD_COVER_OPPONENT)):
			return true
	return false


## Keeps the HUD twin in step and fades it while something is behind the bars.
func _update_hud_fade() -> void:
	var lit := _hud_apart()
	if not (((plain_hud and versus_names.is_empty()) or lit) and show_hud and sim):
		if _hud_twin:
			_hud_twin.queue_free()
			_hud_twin = null
		return
	if _hud_twin == null:
		_hud_twin = get_script().new()
		_hud_twin.hud_only = true
		add_child(_hud_twin)
	_hud_twin.sim = sim
	_hud_twin.bindings = bindings
	_hud_twin.hud_fighter = hud_fighter
	_hud_twin.plain_hud = plain_hud
	_hud_twin.lit_hud = lit
	if lit:
		_hud_twin.tips = tips
		_hud_twin._combos = _combos
		_hud_twin.hard_wave_ticks = hard_wave_ticks
		_hud_twin.banner = banner
		_hud_twin.banner_color = banner_color
		_hud_twin.god_unit = god_unit
		_hud_twin.side_bindings = side_bindings
		_hud_twin.party_names = party_names
		_hud_twin.versus_names = versus_names
		_hud_twin.round_wins = round_wins
		_hud_twin.rounds_to_win = rounds_to_win
		_hud_twin.round_number = round_number
	_hud_twin.show_opponent = show_opponent
	_hud_twin.show_hud = show_hud
	_hud_twin.frame_by_frame = frame_by_frame
	_hud_fade = move_toward(_hud_fade, HUD_FADE_ALPHA if plain_hud and _hud_covered() else 1.0, HUD_FADE_SPEED)
	_hud_twin.modulate.a = _hud_fade
	# The twin is a child: it undoes the world's zoom, so the HUD stays its own size.
	_hud_twin.scale = Vector2.ONE / (zoom * _punch_factor())
	_hud_twin.queue_redraw()


## How much the HUD's corner groups grow (UiTheme.hud_scale: 1 on a desktop).
static func hud_scale() -> float:
	return UiTheme.hud_scale()


## Draws what follows grown by hud_scale() about `anchor` (a corner or an
## edge's middle of the 1280 x 720 view), so it stays in its corner.
func _hud_corner(anchor: Vector2) -> void:
	var s := hud_scale()
	draw_set_transform(anchor * (1.0 - s), 0.0, Vector2(s, s))


func _hud_plain() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The dodge's charges as small pips under the Health bar: a filled pip per charge, the next one filling as its
## recharge runs.
func _draw_dodge_pips(at: Vector2, f: FighterState) -> void:
	var total := sim.rules.dodge_charges
	var recharge := maxi(1, sim.rules.dodge_recharge_ticks * 100 / maxi(1, f.stats.dodge_percent()))
	for i in total:
		var c := at + Vector2(PIP_RADIUS + i * (PIP_RADIUS * 2.0 + 6.0), PIP_RADIUS + 2.0)
		draw_circle(c, PIP_RADIUS + 1.5, Color(STYLE.ink, 0.85))
		if i < f.dodge_charges:
			draw_circle(c, PIP_RADIUS, STYLE.stamina)
		else:
			draw_arc(c, PIP_RADIUS - 1.0, 0.0, TAU, 20, Color(STYLE.stamina, 0.45), 2.0)
			if i == f.dodge_charges and f.dodge_recharge_ticks > 0:
				var share := 1.0 - float(f.dodge_recharge_ticks) / recharge
				draw_arc(c, PIP_RADIUS - 1.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(share, 0.0, 1.0), 20, STYLE.stamina, 2.5)


func _draw_hud() -> void:
	var player := sim.fighters[hud_fighter]
	_hud_corner(Vector2.ZERO)
	_draw_bar(Vector2(20, 20), "Health", player.health(), player.max_health(), STYLE.health, player.stagger())
	_draw_barrier(Vector2(20, 20), player)
	_draw_poise(Vector2(20, 20), player)
	_draw_health_cues(Vector2(20, 20), player)
	_draw_dodge_pips(Vector2(20, 46), player)
	_draw_super_gauge(Vector2(270, 72), player)
	if player.buff:
		BuffIcons.draw_row(self, STYLE, player.buff, Vector2(270, 16))
		_text(Vector2(270, 58), "%s  %.1f s" % [player.buff.display_name.to_upper(), player.buff_ticks / 60.0],
			16, _buff_color(player.buff).lightened(0.3))
	if not plain_hud:
		_text(Vector2(20, 118), _status_text(player), 18)
	if sim.gold > 0:
		var coin := ItemIcons.gold_texture()
		if coin:
			draw_texture_rect(coin, Rect2(Vector2(18, 197), Vector2(HUD_ICON, HUD_ICON)), false)
		_text(Vector2(50, 214), "%d" % sim.gold, 18, STYLE.grace)
	_draw_status_chip(Vector2(270, 98), player)
	_hud_corner(Vector2(640, 720))
	var bar_slots := SkillSlots.slots(sim, player).size()
	_draw_skill_bar(player, 640.0 - (bar_slots * SLOT_SIZE.x + (bar_slots - 1) * SLOT_GAP) / 2.0)
	_hud_corner(Vector2.ZERO)
	if player.buffered and not plain_hud:
		_text(Vector2(20, 166), "Buffered: %s  (%d)" % [player.buffered.display_name, player.buffer_ticks],
			16, Color(STYLE.bone, 0.7))
	if player.status == FighterState.Status.ACTION and player.chain_length > 1:
		_text(Vector2(20, 142), "Chain x%d" % player.chain_length, 18, STYLE.grace_pale)

	_hud_plain()
	if sim.fighters.size() > 1 and show_opponent:
		_hud_corner(Vector2(1280, 0))
		var dummy := sim.fighters[1]
		_draw_bar(Vector2(940, 20), dummy.stats.title(), dummy.health(), dummy.max_health(), STYLE.health, dummy.stagger())
		_draw_barrier(Vector2(940, 20), dummy, dummy.stats.title())
		_draw_poise(Vector2(940, 20), dummy)
		_draw_health_cues(Vector2(940, 20), dummy)
		if dummy.buff:
			BuffIcons.draw_row(self, STYLE, dummy.buff, Vector2(930, 20), true)
		_draw_status_chip(Vector2(1010, 150 if not plain_hud else 90), dummy)
		# Opponents with Supers show their gauge (and Enraged) too.
		var y := 66
		if dummy.stats.has_super_gauge() and dummy.stats.supers.size() > 0:
			_draw_super_gauge(Vector2(940, 44), dummy)
			if dummy.buff:
				_text(Vector2(1130, 58), "%s %.1f s" % [dummy.buff.display_name.to_upper(), dummy.buff_ticks / 60.0],
					14, _buff_color(dummy.buff).lightened(0.3))
			y = 88
		var rank_name: String = FighterStats.Rank.keys()[dummy.stats.effective_rank()]
		if plain_hud:
			# The rank is its emblem (the Gatekeeper's), not a word.
			var emblem := ItemIcons.rank_texture(StringName(rank_name.to_lower()))
			if emblem:
				draw_texture_rect(emblem, Rect2(Vector2(940, y - 16), Vector2(HUD_ICON, HUD_ICON)), false)
			else:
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
		_hud_plain()

	if plain_hud:
		return
	var header := "Tick %d" % sim.tick
	if frame_by_frame:
		header += "   FRAME BY FRAME  (step: %s)" % _button_names("step_frame")
	_text(Vector2(500, 30), header, 16)
	_text(Vector2(20, 626), _controls_text(), 14, Color(STYLE.bone, 0.6))


## Versus: both sides' name, Health, dodge pips, Super gauge and buff,
## P1 on the left and P2 on the right.
func _draw_versus_hud() -> void:
	for side in mini(versus_names.size(), sim.fighters.size()):
		var f := sim.fighters[side]
		var x := 20.0 if side == 0 else 1020.0
		_hud_corner(Vector2.ZERO if side == 0 else Vector2(1280, 0))
		_title(Vector2(x, 24), versus_names[side], 20, STYLE.grace)
		_draw_bar(Vector2(x, 36), "Health", f.health(), f.max_health(), STYLE.health, f.stagger())
		_draw_poise(Vector2(x, 36), f)
		_draw_dodge_pips(Vector2(x, 62), f)
		_draw_super_gauge(Vector2(x, 114), f)
		_hud_corner(Vector2(0, 720) if side == 0 else Vector2(1280, 720))
		_draw_skill_bar(f, 20.0 if side == 0 else 1260.0 - SKILL_BAR_WIDTH, "side%d" % side)
		_hud_corner(Vector2.ZERO if side == 0 else Vector2(1280, 0))
		if f.buff:
			BuffIcons.draw_row(self, STYLE, f.buff, Vector2(270 if side == 0 else 1010, 38), side == 1)
			_text(Vector2(x, 156), "%s  %.1f s" % [f.buff.display_name.to_upper(), f.buff_ticks / 60.0],
				16, _buff_color(f.buff).lightened(0.3))
		_draw_status_chip(Vector2(x, 168), f)
		# Round wins: one pip per win needed, filled once won, growing out
		# from the middle.
		_hud_corner(Vector2(640, 0))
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
		_hud_corner(Vector2(640, 0))
		_title(Vector2(640 - width / 2, 34), text, 22, STYLE.grace)
	_hud_plain()


## Keyboard / gamepad names of an action's binding, e.g. "J / RB".
func _button_names(action: String) -> String:
	if bindings == null:
		return action
	return "%s / %s" % [bindings.describe(InputBindings.Device.KEYBOARD, action),
		bindings.describe(InputBindings.Device.GAMEPAD, action)]


## The first runs' legend (Tips.LEGEND_RUNS): every button of the kit by name, in
## two lines at the bottom, for a player who has not learned the pad yet.
func _draw_legend() -> void:
	if not tips.legend or bindings == null:
		return
	# Three short rows keep to the left of the Skill bar in the middle.
	var rows := [
		[["Combo", "normal"], ["Unique", "unique"], ["Dodge", "dodge"]],
		[["Interact", "interact"], ["Super", "super"]],
		[["Special 1", "special_1"], ["Special 2", "special_2"], ["Special 3", "special_3"]],
	]
	for r in rows.size():
		var parts: Array[String] = []
		for pair in rows[r]:
			parts.append("%s: %s" % [pair[0], _button_names(pair[1])])
		_text(Vector2(20, 650 + r * 22), "     ".join(parts), 14, Color(STYLE.bone, 0.7))


func _controls_text() -> String:
	var parts: Array[String] = []
	for pair in [["Combo", "normal"], ["Unique", "unique"], ["Dodge", "dodge"]]:
		parts.append("%s: %s" % [pair[0], _button_names(pair[1])])
	parts.append("Menu: Esc / %s" % Gamepads.button_name(JOY_BUTTON_START))
	return "   ".join(parts)


## A status effect (Burning, Slowed, ...) on `f`: its icon in its colors and
## its name with the seconds left, at `at` (the icon's top left).
func _draw_status_chip(at: Vector2, f: FighterState) -> void:
	if f.status == FighterState.Status.KO:
		return
	# A stun shows over any other status: it is the one holding the fighter.
	var shown: BuffData = STUNNED if sim.is_stunned(f) else f.status_effect
	var shown_ticks := f.stun_ticks if shown == STUNNED else f.status_ticks
	if shown == null:
		return
	var colors := _status_colors(shown)
	var box := Rect2(at, Vector2(HUD_ICON, HUD_ICON))
	draw_rect(box.grow(2), Color(STYLE.ink, 0.8))
	var art := SkillIcons.status_colored(STYLE, shown.id)
	if art:
		draw_texture_rect(art, box, false)
	_text(at + Vector2(HUD_ICON + 8, 19), "%s  %.1f s" % [shown.display_name.to_upper(), shown_ticks / 60.0],
		16, Color(colors[1]).lightened(0.3))


func _status_text(f: FighterState) -> String:
	var text := _state_text(f)
	if _hold_of(f) > 0:
		text += "   HOLD %d" % _hold_of(f)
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
				# A Block cancels into the Combo, Unique, Skills and the dash.
				var cancels := "CANCEL"
				return "BLOCKSTUN  %d   %s %d" % [f.stun_ticks, cancels, f.guard_cancel_ticks]
			return "BLOCKSTUN  %d" % f.stun_ticks
		FighterState.Status.ACTION:
			var a := f.action
			var t := f.action_tick
			var phase_text: String
			match f.phase():
				FighterState.Phase.STARTUP:
					phase_text = "SF %d/%d" % [t + 1, a.startup]
				FighterState.Phase.ACTIVE:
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
	_draw_glyph(pos + Vector2(size.x + 36, 9), &"super", HUD_GLYPH, STYLE.grace if stock > 0 else Color(STYLE.bone, 0.5))


## `staggered`: Delayed damage, drawn over the end of the
## value (the Health it will still take).
func _draw_bar(pos: Vector2, label: String, value: int, max_value: int, color: Color, staggered := 0) -> void:
	var size := BAR_SIZE
	_draw_frame(Rect2(pos, size))
	draw_rect(Rect2(pos, Vector2(size.x * value / max_value, size.y)), color)
	# A lighter band along the top, like a wet paint stroke.
	draw_rect(Rect2(pos, Vector2(size.x * value / max_value, 4)), color.lightened(0.25))
	var pending := mini(staggered, value)
	if pending > 0:
		draw_rect(Rect2(pos + Vector2(size.x * (value - pending) / max_value, 0), Vector2(size.x * pending / max_value, size.y)),
			STYLE.staggered)
	if BAR_GLYPHS.has(label):
		# A player's own bars say what they are with a glyph, not a word.
		_draw_glyph(pos + Vector2(11, 9), BAR_GLYPHS[label], HUD_GLYPH)
		_text(pos + Vector2(24, 14), "%d / %d" % [value, max_value], BAR_TEXT_SIZE)
	else:
		_text(pos + Vector2(6, 14), bar_text(label, value, max_value), BAR_TEXT_SIZE)
	if staggered > 0 or ViewSettings.gauges_forced():
		_draw_glyph(pos + Vector2(146, -10), &"delayed", HUD_GLYPH - 3.0, STYLE.staggered.lightened(0.5))
		_text(pos + Vector2(156, -6), "%d" % staggered, 13, STYLE.staggered.lightened(0.5))


## Delayed damage: the end of the Health bar `bar` that it
## will still take.
func _draw_stagger(bar: Rect2, f: FighterState) -> void:
	var pending := mini(f.stagger_milli, f.health_milli)
	if pending <= 0:
		return
	var to := bar.size.x * f.health_milli / (f.max_health() * 1000.0)
	var width := bar.size.x * pending / (f.max_health() * 1000.0)
	draw_rect(Rect2(bar.position + Vector2(to - width, 0), Vector2(width, bar.size.y)), STYLE.staggered)


## The poise bar: a thin band under the Health bar at `pos`, while it holds
## anything.
func _draw_poise(pos: Vector2, f: FighterState) -> void:
	if f.poise_milli <= 0 and not ViewSettings.gauges_forced():
		return
	var size := Vector2(240, 4)
	draw_rect(Rect2(pos + Vector2(0, 19), size), Color(STYLE.ink, 0.8))
	draw_rect(Rect2(pos + Vector2(0, 19), Vector2(size.x * f.poise_milli / (sim.poise_max_of(f) * 1000.0), size.y)), STYLE.grace)


## Arcane armor's Barrier: a band over the top of the Health bar at `pos`,
## with its value. `label` is the bar's label ("Health", or the opponent's
## name), so the value never sits on top of it.
func _draw_barrier(pos: Vector2, f: FighterState, label := "Health") -> void:
	if f.max_barrier() <= 0 or (f.barrier() <= 0 and not ViewSettings.gauges_forced()):
		return
	var width := 240.0 * f.barrier() / f.max_barrier()
	draw_rect(Rect2(pos - Vector2(0, 2), Vector2(width, 7)), STYLE.barrier)
	var text := "%d" % f.barrier()
	var label_text := bar_text(label, f.health(), f.max_health())
	var at := barrier_text_pos(pos, label_text, text, _font, BARRIER_GLYPH_ROOM)
	_draw_glyph(at + Vector2(6, -5), &"barrier", HUD_GLYPH - 3.0, STYLE.barrier.lightened(0.5))
	_text(at + Vector2(BARRIER_GLYPH_ROOM, 0), text, BARRIER_TEXT_SIZE, STYLE.barrier.lightened(0.5))


## A bar's text: its label and value, e.g. "Health  230 / 230".
static func bar_text(label: String, value: int, max_value: int) -> String:
	return "%s  %d / %d" % [label, value, max_value]


## The rect a bar's text (`label_text`, drawn by `_draw_bar` at `pos`) covers.
static func bar_text_rect(pos: Vector2, label_text: String, font: Font) -> Rect2:
	var width := font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, BAR_TEXT_SIZE).x
	return Rect2(pos + Vector2(6, 0), Vector2(width, BAR_SIZE.y))


## Where the Barrier value goes on the Health bar at `pos` (the baseline):
## its usual place near the bar's end, after the label when a long label (a
## Race Fighter's name) reaches it, or right of the bar when, pushed, it
## would no longer fit inside.
static func barrier_text_pos(pos: Vector2, label_text: String, barrier_text: String, font: Font, glyph_room := 0.0) -> Vector2:
	var label_end := bar_text_rect(pos, label_text, font).end.x - pos.x
	var width := font.get_string_size(barrier_text, HORIZONTAL_ALIGNMENT_LEFT, -1, BARRIER_TEXT_SIZE).x + glyph_room
	var x := maxf(BARRIER_TEXT_X, label_end + 10.0)
	if x > BARRIER_TEXT_X and x + width > BAR_SIZE.x - 4.0:
		x = BAR_SIZE.x + 8.0
	return pos + Vector2(x, 14)


## The rect the Barrier value covers when drawn at `baseline`.
static func barrier_text_rect(baseline: Vector2, barrier_text: String, font: Font) -> Rect2:
	var width := font.get_string_size(barrier_text, HORIZONTAL_ALIGNMENT_LEFT, -1, BARRIER_TEXT_SIZE).x
	return Rect2(Vector2(baseline.x, baseline.y - 14), Vector2(width, BAR_SIZE.y))


## The Health bar's cues for the defenses of DefenseReadout: an iron rim
## around it with Armor.
func _draw_health_cues(pos: Vector2, f: FighterState) -> void:
	if f.stats.total_defense(sim.rules) > 0:
		draw_rect(Rect2(pos, Vector2(240, 18)).grow(1.0), STYLE.iron, false, 2.0)


## An ink box with a thin gold rim, behind bars and gauges.
func _draw_frame(rect: Rect2) -> void:
	draw_rect(rect.grow(3.0), STYLE.ink)
	draw_rect(rect.grow(2.0), STYLE.grace_dark, false, 1.0)
	draw_rect(rect, Color(STYLE.void_color, 0.9))


## A HUD glyph `size` px across, centered on `at`, with an ink rim.
func _draw_glyph(at: Vector2, kind: StringName, size: float, color := STYLE.bone) -> void:
	for shape in glyph_shapes(kind):
		var pts := PackedVector2Array()
		for p in shape:
			pts.append(at + p * size * 0.5)
		var rim := pts.duplicate()
		rim.append(pts[0])
		draw_polyline(rim, STYLE.ink, 3.0)
		draw_colored_polygon(pts, color)


## A glyph's shapes, each a polygon in -1 .. 1.
static func glyph_shapes(kind: StringName) -> Array:
	match kind:
		&"health":
			var heart: Array = []
			for i in 16:
				var t := TAU * i / 16.0
				heart.append(Vector2(16.0 * pow(sin(t), 3.0), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) - 2.0) / 17.0)
			return [heart]
		&"stamina":
			return [[Vector2(0.25, -1.0), Vector2(-0.65, 0.15), Vector2(-0.05, 0.15), Vector2(-0.3, 1.0), Vector2(0.65, -0.25), Vector2(0.05, -0.25)]]
		&"mana":
			var drop: Array = [Vector2(0.0, -1.0)]
			for i in 9:
				var a := deg_to_rad(-35.0 + 250.0 * i / 8.0)
				drop.append(Vector2(cos(a), sin(a)) * 0.68 + Vector2(0.0, 0.3))
			return [drop]
		&"super":
			var star: Array = []
			for i in 8:
				var a := TAU * i / 8.0 - PI / 2.0
				star.append(Vector2(cos(a), sin(a)) * (1.0 if i % 2 == 0 else 0.38))
			return [star]
		&"barrier":
			return [[Vector2(-0.8, -0.9), Vector2(0.8, -0.9), Vector2(0.8, 0.1), Vector2(0.0, 1.0), Vector2(-0.8, 0.1)]]
		&"delayed":
			return [[Vector2(-0.7, -1.0), Vector2(0.7, -1.0), Vector2(0.0, 0.0)], [Vector2(0.0, 0.0), Vector2(0.7, 1.0), Vector2(-0.7, 1.0)]]
	return []


func _text(pos: Vector2, text: String, size: int, color := STYLE.bone) -> void:
	draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## Text in the title font, with an ink shadow: names, KO, combo counts.
func _title(pos: Vector2, text: String, size: int, color: Color) -> void:
	draw_string(_title_font, pos + Vector2(2, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(STYLE.ink, color.a))
	draw_string(_title_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


# --- Low poly (docs/design/art-style.md#low-poly-2026-10-21) ---

## A faceted disc: a few-sided polygon whose facets are lit from the top
## left and shaded toward the bottom right, like the low-poly sprites.
## Stands in for draw_circle in every effect.
func _facet(c: Vector2, r: float, color: Color) -> void:
	if r <= 0.0:
		return
	var sides := clampi(int(r * 0.5), FACET_MIN_SIDES, FACET_MAX_SIDES)
	var pts := PackedVector2Array()
	for k in sides + 1:
		var a := FACET_TURN + TAU * k / sides
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	for k in sides:
		var mid := (pts[k] + pts[k + 1]) * 0.5 - c
		var lit := -mid.normalized().dot(FACET_LIGHT)
		var shade := color.lightened(lit * FACET_CONTRAST) if lit > 0.0 else color.darkened(-lit * FACET_CONTRAST)
		shade.a = color.a
		draw_primitive(PackedVector2Array([c, pts[k], pts[k + 1]]), PackedColorArray([shade, shade, shade]),
			PackedVector2Array())


## A zone on the floor as a faint wash: clear-ish in the middle, a little stronger at the
## rim, no hard edge (art bible rule 7). Call it inside a Y_SCALE transform at the center.
func _floor_wash(radius: float, color: Color) -> void:
	var sides := int(clampf(radius / FACET_RING_SPAN, FACET_RING_SIDES, FACET_RING_MAX_SIDES))
	var mid := Color(color, color.a * WASH_CENTER)
	var rim := Color(color, color.a * WASH_RIM)
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		draw_primitive(PackedVector2Array([Vector2.ZERO, Vector2(cos(a0), sin(a0)) * radius, Vector2(cos(a1), sin(a1)) * radius]),
			PackedColorArray([mid, rim, rim]), PackedVector2Array())


## draw_arc with straight facets: about ten sides to a full turn, so rings
## and swooshes read as cut, not smooth.
func _arc(c: Vector2, r: float, from: float, to: float, _points: int, color: Color, width := -1.0) -> void:
	# Small rings stay cut in about ten sides; big floor rings get more sides, so a
	# Skill's zone reads as a circle on the floor, not a plate (review 2026-11-06).
	var sides := clampf(r / FACET_RING_SPAN, FACET_RING_SIDES, FACET_RING_MAX_SIDES)
	var points := maxi(2, int(ceil(absf(to - from) / (TAU / sides))) + 1)
	draw_arc(c, r, from, to, points, color, width)
