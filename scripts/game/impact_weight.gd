class_name ImpactWeight
extends RefCounted
## The impact ladder (docs: specs/impact-pass.md, 2026-11-11): how big an attack lands on screen, in five
## rungs read from data the sim already reports. View side only: a pure function of an action (or a hit
## event) to a rung, and one table of constants per rung. The sim never reads this.
##
##   1 Combo hit (the chain's first hits)      2 Combo ender and Unique (the chain's heavy slot)
##   3 Special                                 4 Super costing 1 bar
##   5 Super costing 2 or 3 bars
##
## How a rung is told from the data: a move of the Super gauge (`is_gauge_move`) is 4, or 5 when it costs 2
## or more bars (`super_cost`); a follow-up of a Super has no cost of its own, so its poise says it (ULTIMATE
## is the big Super). A Special (`is_special`) is 3. A Combo move in the chain's heavy slot
## (`gatling_slot` HEAVY: every `<family>_ender_*`, the Unique, `<family>_unique_*`) is 2; so is any
## other attack of poise HEAVY or more that sits in no chain (a soldier's or a boss's heavy blow). The rest
## are 1. Soldiers and bosses use the same function.

const MIN_RUNG := 1
const MAX_RUNG := 5
const RUNG_COMBO := 1
const RUNG_ENDER := 2
const RUNG_SPECIAL := 3
const RUNG_SUPER := 4
const RUNG_BIG_SUPER := 5

## Id markers of the heavy slot's moves (also what SoundMap.move_kind reads).
const ENDER_MARKER := "_ender_"
const UNIQUE_MARKER := "_unique"
## Bars from which a Super is a big Super.
const BIG_SUPER_BARS := 2

# --- The table: one entry per rung, index 0 is rung 1. ---

## Screen shake when the followed fighter attacks: pixels it starts at and ticks it lasts.
const SHAKE_PIXELS := [0.0, 2.5, 4.5, 7.0, 11.0]
const SHAKE_TICKS := [0, 6, 8, 11, 16]
## Impact burst: scale of the star and chips, scale of the floor ring's reach, number of chips.
const BURST_SCALE := [1.0, 1.35, 1.7, 2.3, 3.0]
const RING_SCALE := [1.0, 1.2, 1.6, 2.2, 3.0]
## Chips are one polygon each (ImpactFx._chip), so rung 1 stays cheaper than an impact before the ladder.
const CHIP_COUNT := [5, 7, 10, 14, 20]
## Ticks a burst lasts: rung 1 keeps the 16 ticks every hit had before the ladder, a big Super's burst plays out.
const LIFE_TICKS := [16, 20, 26, 32, 42]
## The white core flash at the hit: opacity at the first frame and ticks it lasts.
const FLASH_STRENGTH := [0.0, 0.0, 0.6, 0.85, 1.0]
const FLASH_TICKS := [0, 0, 1, 2, 2]
## Camera punch-in when the followed fighter attacks: percent of the zoom, and ticks it springs back over.
const PUNCH_PERCENT := [0.0, 0.0, 0.0, 4.0, 6.0]
const PUNCH_TICKS := 10
## The ground scar a blow leaves (seconds it lingers, 0: none; ImpactFx draws it).
const SCAR_SECONDS := [0.0, 0.0, 2.0, 3.5, 5.0]
## The swing arc behind a weapon's tip (ImpactFx): its width in pixels and the ticks a sample of it lives.
const TRAIL_WIDTH := [5.0, 8.0, 12.0, 15.0, 19.0]
const TRAIL_TICKS := [5, 7, 9, 12, 15]
## The Super beat: how much the world darkens when the followed fighter starts a Super (0.45 leaves 55%),
## and the ticks it lasts. Only the followed fighter's own Super dims.
const DIM_STRENGTH := [0.0, 0.0, 0.0, 0.4, 0.5]
## A big Super holds its beat longer.
const DIM_TICKS := [0, 0, 0, 10, 14]

# --- Skill shapes by rung (skill look pass 2026-11-12, view only: hitboxes do not change). ---

## How much larger a flying projectile's head is drawn than its hitbox (on top of ArenaView.FLYING_SCALE).
const HEAD_SCALE := [1.0, 1.1, 1.3, 1.6, 1.9]
## The smallest radius in pixels a projectile's head is drawn at (0: none): a Special reads against a 95 px
## fighter, a Super is bigger than the fighter's chest.
const HEAD_MIN_RADIUS := [0.0, 0.0, 16.0, 26.0, 34.0]
## How much taller and wider a pillar of light is drawn (it falls from this many times its base height).
const PILLAR_SCALE := [1.0, 1.1, 1.25, 1.55, 1.9]
## A soft outer band drawn past an area's or a strike's true hit radius, as a share of that radius. The band
## is faint and has no inked edge: the inked ring stays the real reach. Dropped with Reduced effects.
const OVERDRAW := [0.0, 0.0, 0.12, 0.25, 0.4]
## The smallest radius an area or a strike of a Super is drawn at (0: its true radius); the hitbox ring is
## still drawn at the true radius, the rest is overdraw.
const AREA_MIN_RADIUS := [0.0, 0.0, 0.0, 70.0, 100.0]
## A beam's soft edge, in times its hitbox radius, and how big its flares at the hand and the hit point are.
const BEAM_EDGE := [1.4, 1.6, 2.0, 2.6, 3.2]
const BEAM_FLARE := [1.0, 1.1, 1.3, 1.7, 2.2]


static func clamp_rung(rung: int) -> int:
	return clampi(rung, MIN_RUNG, MAX_RUNG)


## The rung of one action (1 to 5).
static func rung(action: ActionData) -> int:
	if action == null:
		return RUNG_COMBO
	if action.is_gauge_move or action.super_cost > 0:
		if action.super_cost >= BIG_SUPER_BARS or (action.super_cost <= 0 and action.poise >= ActionData.Poise.ULTIMATE):
			return RUNG_BIG_SUPER
		return RUNG_SUPER
	if action.is_special:
		return RUNG_SPECIAL
	if action.gatling_slot == ActionData.GatlingSlot.HEAVY:
		return RUNG_ENDER
	var s := String(action.id)
	if s.contains(ENDER_MARKER) or s.contains(UNIQUE_MARKER):
		return RUNG_ENDER
	if action.gatling_slot == ActionData.GatlingSlot.NONE and action.poise >= ActionData.Poise.HEAVY:
		return RUNG_ENDER
	return RUNG_COMBO


## The rung of a "hit" event. The event carries the action's id, so the attacker's current action is used
## when it is that one; else `remembered` (the rung the view saw that fighter start, 0 for none: a
## projectile outlives its action); else a guess from the event's poise and gauge flag.
static func rung_of_event(sim: CombatSim, e: Dictionary, remembered := 0) -> int:
	var attacker := int(e.get("attacker", -1))
	if sim != null and attacker >= 0 and attacker < sim.fighters.size():
		var f: FighterState = sim.fighters[attacker]
		if f.action != null and f.action.id == e.get("action", &""):
			return rung(f.action)
	if remembered > 0:
		return clamp_rung(remembered)
	var poise := int(e.get("poise", 0))
	if e.get("gauge", false):
		return RUNG_BIG_SUPER if poise >= ActionData.Poise.ULTIMATE else RUNG_SUPER
	return RUNG_ENDER if poise >= ActionData.Poise.HEAVY else RUNG_COMBO


static func _at(table: Array, rung_: int):
	return table[clamp_rung(rung_) - 1]


static func shake_pixels(r: int, reduced := false) -> float:
	return 0.0 if reduced else float(_at(SHAKE_PIXELS, r))


static func shake_ticks(r: int) -> int:
	return int(_at(SHAKE_TICKS, r))


static func burst_scale(r: int) -> float:
	return float(_at(BURST_SCALE, r))


static func ring_scale(r: int) -> float:
	return float(_at(RING_SCALE, r))


static func chip_count(r: int) -> int:
	return int(_at(CHIP_COUNT, r))


static func flash_strength(r: int, reduced := false) -> float:
	return 0.0 if reduced else float(_at(FLASH_STRENGTH, r))


static func flash_ticks(r: int) -> int:
	return int(_at(FLASH_TICKS, r))


## Percent the camera punches in (0 with Reduced effects).
static func punch_percent(r: int, reduced := false) -> float:
	return 0.0 if reduced else float(_at(PUNCH_PERCENT, r))


static func scar_seconds(r: int) -> float:
	return float(_at(SCAR_SECONDS, r))


static func trail_width(r: int) -> float:
	return float(_at(TRAIL_WIDTH, r))


static func trail_ticks(r: int) -> int:
	return int(_at(TRAIL_TICKS, r))


static func life_ticks(r: int) -> int:
	return int(_at(LIFE_TICKS, r))


static func dim_strength(r: int, reduced := false) -> float:
	return 0.0 if reduced else float(_at(DIM_STRENGTH, r))


static func dim_ticks(r: int) -> int:
	return int(_at(DIM_TICKS, r))


# --- Skill staging (skill look pass 2026-11-12, SkillStaging): strike shapes, cast marks, aftermath, sky. ---
# Index 0 is rung 1, as above. Rungs 1 and 2 (Combo hits, enders) draw no staging: their weapon trail is enough.

## A shapeless weapon Skill's strike shape (ghost arc, phantom slam, thrust lance) drawn at the hitbox's reach
## times this, so a Super's arc owns far more of the screen than a Special's. The hitbox is unchanged.
const STRIKE_SCALE := [0.0, 0.0, 1.35, 2.0, 2.7]
## The strike shape's ink and colour band width (px).
const STRIKE_WIDTH := [0.0, 0.0, 12.0, 17.0, 23.0]
## Ticks the strike shape lingers after its active frames.
const STRIKE_LINGER := [0, 0, 8, 12, 16]
## A rush's afterimages: copies of the fighter left along the path (one every few ticks) and how long each lives.
const RUSH_GHOSTS := [0, 0, 4, 6, 9]
const RUSH_GHOST_EVERY := [0, 0, 3, 2, 2]
const RUSH_GHOST_LIFE := [0, 0, 14, 18, 24]
## The cast mark on the floor and the aura on the caster through a Skill's startup: radius (px) and opacity.
const CAST_RADIUS := [0.0, 0.0, 70.0, 96.0, 124.0]
const CAST_ALPHA := [0.0, 0.0, 0.9, 0.95, 1.0]
## Seconds an aftermath decal lingers where a Skill's strike ended (0: none). Off with Reduced effects.
const AFTERMATH_SECONDS := [0.0, 0.0, 3.0, 6.0, 9.0]
## The sky moment of a big area or rain Super: the element wash's opacity over the dimmed world and the
## percent the camera pulls out (both 0 with Reduced effects). Only rung 5.
const SKY_WASH := [0.0, 0.0, 0.0, 0.0, 0.32]
const SKY_PULL_PERCENT := [0.0, 0.0, 0.0, 0.0, 10.0]


static func strike_scale(r: int) -> float:
	return float(_at(STRIKE_SCALE, r))


static func strike_width(r: int) -> float:
	return float(_at(STRIKE_WIDTH, r))


static func strike_linger(r: int) -> int:
	return int(_at(STRIKE_LINGER, r))


static func rush_ghosts(r: int) -> int:
	return int(_at(RUSH_GHOSTS, r))


static func rush_ghost_every(r: int) -> int:
	return int(_at(RUSH_GHOST_EVERY, r))


static func rush_ghost_life(r: int) -> int:
	return int(_at(RUSH_GHOST_LIFE, r))


static func cast_radius(r: int) -> float:
	return float(_at(CAST_RADIUS, r))


static func cast_alpha(r: int) -> float:
	return float(_at(CAST_ALPHA, r))


## Seconds an aftermath decal lingers (0 with Reduced effects: decals are dropped).
static func aftermath_seconds(r: int, reduced := false) -> float:
	return 0.0 if reduced else float(_at(AFTERMATH_SECONDS, r))


static func sky_wash(r: int, reduced := false) -> float:
	return 0.0 if reduced else float(_at(SKY_WASH, r))


static func sky_pull_percent(r: int, reduced := false) -> float:
	return 0.0 if reduced else float(_at(SKY_PULL_PERCENT, r))


## Times its hitbox a projectile's head is drawn (sizes stay with Reduced effects).
static func head_scale(r: int) -> float:
	return float(_at(HEAD_SCALE, r))


static func head_min_radius(r: int) -> float:
	return float(_at(HEAD_MIN_RADIUS, r))


## The drawn radius of a projectile's head whose hitbox (already times FLYING_SCALE) is `radius`.
static func head_radius(radius: float, r: int) -> float:
	return maxf(radius * head_scale(r), head_min_radius(r))


static func pillar_scale(r: int) -> float:
	return float(_at(PILLAR_SCALE, r))


## The soft band past an area's true radius, as a share of it (0 with Reduced effects).
static func overdraw(r: int, reduced := false) -> float:
	return 0.0 if reduced else float(_at(OVERDRAW, r))


static func area_min_radius(r: int) -> float:
	return float(_at(AREA_MIN_RADIUS, r))


## How far out the soft band of an area of true radius `radius` reaches (the true radius when there is none).
static func area_outer(radius: float, r: int, reduced := false) -> float:
	if reduced:
		return radius
	return maxf(radius * (1.0 + overdraw(r)), minf(area_min_radius(r), radius * 2.5))


static func beam_edge(r: int) -> float:
	return float(_at(BEAM_EDGE, r))


static func beam_flare(r: int) -> float:
	return float(_at(BEAM_FLARE, r))
