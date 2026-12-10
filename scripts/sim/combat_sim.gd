class_name CombatSim
extends RefCounted
## Deterministic combat simulation. Advances exactly one tick per step(),
## using only integer math, so the same inputs always give the same result.
## Knows nothing about rendering: the view only reads its state.

const TICKS_PER_SECOND := 60

## ORBIT and SEEK projectiles turn around their owner in this many steps;
## ORBIT_COS[k] is cos(k / ORBIT_STEPS of a turn) x 1000 (sin is a quarter turn on).
const ORBIT_STEPS := 64
const ORBIT_COS: Array[int] = [1000, 995, 981, 957, 924, 882, 831, 773, 707, 634, 556, 471, 383, 290, 195, 98, 0, -98, -195, -290, -383, -471, -556, -634, -707, -773, -831, -882, -924, -957, -981, -995, -1000, -995, -981, -957, -924, -882, -831, -773, -707, -634, -556, -471, -383, -290, -195, -98, 0, 98, 195, 290, 383, 471, 556, 634, 707, 773, 831, 882, 924, 957, 981, 995]
const UNITS_PER_PX := 100
const RNG_MASK := 0x7fffffff

var config: SimConfig
## config.stat_rules, or the defaults.
var rules: StatRules
var fighters: Array[FighterState] = []
var projectiles: Array[ProjectileState] = []
## Potions and gold coins on the floor (see LootConfig).
var pickups: Array[PickupState] = []
## The gold the party has taken so far: one pool for everybody.
var gold := 0
## Ticks a projectile that has nobody left to hit stays where it is before it
## disappears, so a point-blank shot is still seen.
const PROJECTILE_LINGER_TICKS := 5
## Planted projectiles spawning farther than this (px) are ground casts.
const GROUND_CAST_MIN_DISTANCE := 60
## The statuses the Rending, Venom, Cinder and Frost attributes can put on a target:
## [attribute effect, status].
const STATUS_ATTRIBUTES := [
	[AttributeData.Effect.CHANCE_BLEEDING, preload("res://data/statuses/bleeding.tres")],
	[AttributeData.Effect.CHANCE_POISONED, preload("res://data/statuses/poisoned.tres")],
	[AttributeData.Effect.CHANCE_BURNING, preload("res://data/statuses/burning.tres")],
	[AttributeData.Effect.CHANCE_SLOWED, preload("res://data/statuses/slowed.tres")],
]
var tick := 0
## What happened during the last step: hits, parries, evades, KOs.
var events: Array[Dictionary] = []
## State of the random number generator used by the AI. Same seed, same match.
var rng_state := 1
## Serial number given to the next action that starts, across all fighters.
var next_action_serial := 1
## Movesets held back for a unit type (see weapon_of): built from data alone,
## so not part of the saved state.
var _restricted_cache := {}
## What a fighter's stats work out to (full Health, Barrier ×1000
## and the regen numerators), by the stats object itself (never by its id: a
## freed one's id can be given to another). Stats never change during a sim.
var _derived_cache := {}
## Whether stats are known not to change (a dungeon): then `_derived` keeps
## its answers. The Training Room edits stats while it runs, so it recomputes.
var cache_stats := false
## Opponent lists by team, valid while the AI decides (see nearest_opponent).
var _opponents_by_team := {}
## Per team, for this step only: the fighters that may be taking an attack slot
## (`EnemyAi._slots_full`): attacking, or in the AI's ATTACK mode, when the step
## began, plus any that chose ATTACK since. Not part of the state.
var _slot_holders_by_team := {}
var _deciding := false
## The empty input a sleeping monster gets (never changed).
var _idle := SimInput.new()
## Party netcode probe (OwnerSession, a guest's machine): monsters do not think here, whoever drives the sim starts
## their actions. Never part of the saved state; off in every other game.
var scripted_monsters := false
## Party netcode (OwnerSession, every machine): a replica (another player's fighter on this screen) takes no hazard
## hit and no status here, its owner's machine decides both. Never part of the saved state; off in every other game.
var owner_net := false
## Party netcode, announce ahead (docs/design/online-combat.md): a monster's painted attack, cast Skill or slow boss
## move holds its first frame this many ticks more, so the start that was sent reaches the other screens in time.
## 0 (every other game): nothing is held.
var owner_lead_ticks := 0
## Party netcode (the host's machine): called (fighter index, damage, status resource path) when a hazard of the
## world (a boss's field, a mud patch, a trap plate) would hurt a replica: the machine that owns that fighter is told
## and decides. Empty (every other game): the hazard is dropped, as before.
var owner_hazard_sink: Callable
## Party netcode (the host's machine): called (fighter index, dx, dy in pixels) when a plate of the world (a bounce plate)
## would push a replica: the machine that owns that fighter moves it. Empty (every other game): the push is dropped.
var owner_push_sink: Callable
## Party netcode, a guest's machine with a horde (Survivors): a monster that is free (no action) and further than this
## many pixels from every fighter this machine owns is not thought about, moved by its own timers or pushed this tick:
## the host's snapshots place it and set its Health. 0 (every other game): every monster is simulated.
var owner_far_px := 0
## Party netcode, a guest's machine in a siege (BattleGame): a hit of one AI fighter on another (a soldier on a soldier)
## is not applied here, the host decides it and its snapshots carry the result. Off (every other game): applied.
var owner_host_fights := false
## ... and a hit of an AI fighter on this fighter (the siege's gate, which has no AI) is not applied either (-1: none).
var owner_host_target := -1
var _far: Array[bool] = []


## Wall lookup for the clamp (see _build_wall_grid): squares of this many px.
const WALL_CELL_PX := 128
const WALL_CELL_UNITS := WALL_CELL_PX * UNITS_PER_PX
## Below this many walls the plain loop is as fast.
const WALL_GRID_MIN_WALLS := 24
## A pushed body that moved this far in one tick (sim units, 32 px) is checked for a wall it jumped clean over.
const WALL_JUMP_UNITS := 3200
## Passes over the walls after a push, for a body in an inner corner.
const CORNER_PASSES := 4
## Ice walls a boss raised mid-fight (UnitData.wall_seconds): groups of 5 ints, x, y, width, height (px, the wall's
## top left corner) and the frames it has left. They stop every body like the config's walls and are part of the state.
var ice_walls := PackedInt32Array()
## Rubble a rockfall left (ProjectileData.rubble_px): the same five ints a block, and it stops bodies the same way.
var rubble := PackedInt32Array()
var _wall_grid := {}
var _wall_grid_margin := -1
var _wall_grid_source: Array[Rect2i] = []

func _init(sim_config: SimConfig, rng_seed := 1) -> void:
	config = sim_config
	rules = config.stat_rules if config.stat_rules else StatRules.new()
	rng_state = rng_seed & RNG_MASK


func add_fighter(stats: FighterStats, pos_px: Vector2i, facing: int) -> int:
	var f := FighterState.new(stats, rules)
	f.pos = pos_px * UNITS_PER_PX
	f.facing = facing
	fighters.append(f)
	return fighters.size() - 1


## Puts a new fighter in slot `index` (a fallen one's), keeping every other
## index as it is: a Survivors run reuses the slots of the dead. The old
## fighter's projectiles go.
func replace_fighter(index: int, stats: FighterStats, pos_px: Vector2i, facing: int) -> void:
	var f := FighterState.new(stats, rules)
	f.pos = pos_px * UNITS_PER_PX
	f.facing = facing
	fighters[index] = f
	var kept: Array[ProjectileState] = []
	for p in projectiles:
		if p.owner != index:
			kept.append(p)
	projectiles = kept


## Takes fighter `index` out (someone left Online mode). The fighters after it
## shift down, so the indexes stored in the sim are fixed up: the leaver's
## projectiles go, and what an action already hit is forgotten.
func remove_fighter(index: int) -> void:
	fighters.remove_at(index)
	var kept: Array[ProjectileState] = []
	for p in projectiles:
		if p.owner == index:
			continue
		if p.owner > index:
			p.owner -= 1
		p.evaded_by.clear()
		p.ignored.clear()
		p.struck.clear()
		kept.append(p)
	projectiles = kept
	for f in fighters:
		f.connected_with.clear()
		f.evaded_by.clear()


## The fighters of `team` that may hold an attack slot this step (see
## `_slot_holders_by_team`), listed once per step so a crowd of monsters doesn't
## each walk the whole crowd.
func slot_holders(team: int) -> Array[FighterState]:
	if not _slot_holders_by_team.has(team):
		var list: Array[FighterState] = []
		for f in fighters:
			if f.stats.team == team and (f.ai_mode == EnemyAi.Mode.ATTACK or (f.status == FighterState.Status.ACTION and f.action.kind == ActionData.Kind.ATTACK)):
				list.append(f)
		_slot_holders_by_team[team] = list
	return _slot_holders_by_team[team]


## Fills `_far` (see `owner_far_px`); empty when the hook is off.
func _mark_far() -> void:
	_far.clear()
	if owner_far_px <= 0 or not scripted_monsters:
		return
	var limit := owner_far_px * UNITS_PER_PX
	var mine: Array[Vector2i] = []
	for f in fighters:
		if not f.stats.replica and f.stats.ai == null and f.status != FighterState.Status.KO:
			mine.append(f.pos)
	for f in fighters:
		var far := false
		if f.stats.ai != null and f.status == FighterState.Status.FREE and not f.dormant and not BossRules.is_boss(f):
			far = true
			for at in mine:
				if absi(f.pos.x - at.x) <= limit and absi(f.pos.y - at.y) <= limit:
					far = false
					break
		_far.append(far)


## `f` chose the AI's ATTACK mode: it counts for the slots from here on.
func note_slot_holder(f: FighterState) -> void:
	if _slot_holders_by_team.has(f.stats.team) and not _slot_holders_by_team[f.stats.team].has(f):
		_slot_holders_by_team[f.stats.team].append(f)


## Advances one tick. inputs[i] is the input of fighters[i]; missing entries
## mean no input. AI-controlled fighters ignore their entry.
func step(inputs: Array[SimInput]) -> void:
	events.clear()
	_age_ice_walls()
	_age_rubble()
	# Every fighter decides from the same state before anyone acts, so the
	# order of the fighters doesn't matter.
	var resolved: Array[SimInput] = []
	_mark_far()
	for i in fighters.size():
		if BossRules.is_boss(fighters[i]):
			BossRules.step(self, i)
	_opponents_by_team.clear()
	_slot_holders_by_team.clear()
	_deciding = true
	for i in fighters.size():
		var input: SimInput
		if not _far.is_empty() and _far[i]:
			resolved.append(_idle)
			continue
		if fighters[i].stats.ai:
			input = _idle if fighters[i].dormant or scripted_monsters else EnemyAi.think(self, i)
		elif fighters[i].stats.ai_attack_interval > 0:
			input = _ai_input(i)
		elif i < inputs.size() and inputs[i] != null:
			input = inputs[i]
		else:
			input = SimInput.new()
		if not fighters[i].stats.ai and fighters[i].stats.ai_attack_interval == 0:
			fighters[i].auto_flags = input.auto_flags & AutoFlags.ALL
		if AutoCombat.applies(fighters[i]):
			input = AutoCombat.fill(self, i, input)
		resolved.append(input)
	_deciding = false
	for i in fighters.size():
		var f := fighters[i]
		if not _far.is_empty() and _far[i]:
			continue
		if f.dormant and f.status == FighterState.Status.FREE and f.hitstop_ticks == 0 and f.buffered == null:
			# A sleeping monster with nothing to do: an empty input changes only this.
			f.defense_held = false
			continue
		_handle_input(f, resolved[i])
	# Where each body stood before this tick moved it: a body the walls then throw out on their far side goes back there.
	var stood: Array[Vector2i] = []
	if not config.walls.is_empty():
		for f in fighters:
			stood.append(f.pos)
	for f in fighters:
		_apply_action_motion(f)
		_apply_push(f)
	_carry_step()
	SignatureRules.effects(self)
	SignatureRules.effects_last(self)
	ShieldRules.effects(self)
	_apply_self_effects()
	_apply_uniques()
	_spawn_projectiles()
	_lay_trails()
	_move_projectiles()
	ShieldRules.rings(self)
	_pulse_heal_zones()
	_mend_by_shots()
	_resolve_hits()
	_expire_projectiles()
	ScholarRules.passes(self)
	for i in fighters.size():
		if _far.is_empty() or not _far[i]:
			_advance_timers(fighters[i], i)
	_separate_fighters()
	for k in fighters.size():
		var f := fighters[k]
		var before := f.pos
		_clamp_to_arena(f)
		# Pushed out of a wall on the side it did not come from (a knockback or a crowd pressed it deep into a corner):
		# the body would stand behind the wall, where nothing can reach it. It stays where it stood instead.
		# (A shove long enough to clear the whole wall in one tick is checked too.)
		if (k < stood.size() and (f.pos != before or (f.push_frames > 0 and (f.pos - stood[k]).length_squared() >= WALL_JUMP_UNITS * WALL_JUMP_UNITS))
				and not _line_clear(stood[k], f.pos)):
			f.pos = stood[k]
			f.push_done = f.push_frames
		if f.status == FighterState.Status.ACTION and f.action.wall_crash_frames > 0 and f.pos != before:
			_wall_crash(f)
	_advance_pickups()
	tick += 1


# --- Input and actions ---

func _handle_input(f: FighterState, input: SimInput) -> void:
	if f.status == FighterState.Status.KO:
		f.cast_hold = [0, 0, 0, 0]
		f.cast_cancelled = 0
		return
	f.defense_held = input.defense_held
	f.held_dir = input.move_dir
	var released := _cast_releases(f, input)
	if f.status == FighterState.Status.KO:
		return
	var pressed := _pressed_action(f, input, released)
	var tap := _guard_tap(f, input)
	if tap:
		pressed = tap
	if pressed:
		f.buffered = pressed
		f.buffer_ticks = buffer_frames_early(pressed) + 1
	if f.hitstop_ticks > 0:
		return
	var next: ActionData = null
	if f.buffered:
		var follow_up := gatling_follow_up(f, f.buffered)
		if follow_up and can_start(f, follow_up, true):
			next = follow_up
		elif can_start(f, f.buffered):
			next = f.buffered
	if next:
		var dir := input.aim_dir if input.aim_dir != Facing.NONE else input.move_dir
		if dir == Facing.NONE and released != 0:
			dir = f.cast_aim
		_start_action(f, next, dir, dir if released != 0 else input.move_dir)
		f.buffered = null
		f.buffer_ticks = 0
	if f.status == FighterState.Status.FREE and input.move_dir != Facing.NONE:
		f.facing = input.move_dir
		if f.status_effect and f.status_effect.rooted:
			return
		f.pos += Facing.VECTORS[f.facing] * _units_per_tick(move_speed_of(f)) / Facing.SCALE
	elif input.move_dir != Facing.NONE and _walks_while_casting(f):
		# A cast in its SF: walking at half speed. The cast flies where the stick points when the cast bar
		# ends, not where it began (Ricardo, 2026-12-03): the stick turns the caster, rooted or not.
		f.facing = input.aim_dir if input.aim_dir != Facing.NONE else input.move_dir
		if not (f.status_effect and f.status_effect.rooted):
			f.pos += (Facing.VECTORS[input.move_dir] * _units_per_tick(move_speed_of(f) * config.cast_walk_percent / 100)
				/ Facing.SCALE)
	elif input.move_dir != Facing.NONE and f.status == FighterState.Status.ACTION and f.action.steers and _moving(f):
		# Raging Bull: the stampede turns where the stick points.
		f.facing = input.move_dir
	elif input.move_dir != Facing.NONE and f.status == FighterState.Status.ACTION and f.action.kind == ActionData.Kind.BLOCK \
			and not (f.status_effect and f.status_effect.rooted):
		# A raised guard walks at half speed (SimConfig.block_walk_percent) and keeps its facing.
		f.pos += (Facing.VECTORS[input.move_dir] * _units_per_tick(move_speed_of(f) * config.block_walk_percent / 100)
			/ Facing.SCALE)
	elif input.move_dir != Facing.NONE and f.status == FighterState.Status.ACTION and f.action.walk_percent > 0 \
			and not (f.status_effect and f.status_effect.rooted):
		# Walking Storm (a capstone): the Skill goes on while its user walks.
		f.pos += (Facing.VECTORS[input.move_dir] * _units_per_tick(move_speed_of(f) * f.action.walk_percent / 100)
			/ Facing.SCALE)
	elif input.move_dir != Facing.NONE and _walks_while_attacking(f):
		# Auto combat: the attack keeps its aim while the stick walks.
		f.pos += (Facing.VECTORS[input.move_dir] * _units_per_tick(move_speed_of(f) * config.auto_walk_percent / 100)
			/ Facing.SCALE)
	elif input.move_dir != Facing.NONE and f.status == FighterState.Status.ACTION:
		_steer(f, input.move_dir)


## Wizard Supers: the held direction turns a rider (ActionData.steer) while its movement lasts, and a swept beam
## (ActionData.sweep_ticks) one step every `sweep_ticks` ticks.
func _steer(f: FighterState, dir: int) -> void:
	var a := f.action
	if a.steer and a.move_frames > 0 and f.action_tick >= a.move_start and f.action_tick < a.move_start + a.move_frames:
		f.facing = dir
	elif a.sweep_ticks > 0 and f.action_tick > a.startup and f.action_tick <= a.startup + a.active + a.recovery \
			and f.action_tick % a.sweep_ticks == 0 and f.facing != dir:
		# One step of the eight round toward the held direction, the short way.
		var diff := posmod(dir - f.facing, 8)
		f.facing = posmod(f.facing + (1 if diff <= 4 else -1), 8)


## Whether `f` is in the startup (the cast time) of a CAST.
func is_casting(f: FighterState) -> bool:
	return (f.status == FighterState.Status.ACTION and f.action.cast_shape == ActionData.CastShape.CAST
		and f.phase() == FighterState.Phase.STARTUP)


## A channel heal (ActionData.channel_heal_percent) holds its action one frame after the cast while it goes on:
## after SimConfig.channel_grace_ticks the Skill's button must be held; every channel_pulse_ticks the heal comes
## again at channel_heal_percent and `channel_mana` is paid (a copy on another screen pays nothing); it ends on
## release, on empty Mana or after channel_max_pulses pulses. Returns whether the action stays this tick.
func _channel_holds(f: FighterState, index: int) -> bool:
	var a := f.action
	if f.action_tick != a.startup + 1 or f.channel_pulses >= config.channel_max_pulses:
		return false
	f.channel_ticks += 1
	if f.channel_ticks > config.channel_grace_ticks and not channel_button_held(f):
		return false
	if f.channel_ticks % config.channel_pulse_ticks == 0:
		var pay := 0 if f.stats.replica else a.channel_mana * 1000
		if f.mana_milli < pay:
			return false
		f.mana_milli -= pay
		f.channel_pulses += 1
		_cast_heal(index, f, a.channel_heal_percent)
		ScholarRules.refire(self, index, f)
	return true


## Whether the Skill button of `f`'s channel is held (LB, RB or LT by the Skill's slot).
func channel_button_held(f: FighterState) -> bool:
	var k: int = CHANNEL_BUTTONS[clampi(special_slot(f, f.action), 0, CHANNEL_BUTTONS.size() - 1)]
	return f.cast_hold[k] > 0


## The cast_hold index of Special slot 0, 1 and 2: LB, RB and LT.
const CHANNEL_BUTTONS := [0, 1, 3]


## Whether `f` is in a CHANNEL (its SF and AF).
func is_channeling(f: FighterState) -> bool:
	return (f.status == FighterState.Status.ACTION and f.action.cast_shape == ActionData.CastShape.CHANNEL
		and f.phase() != FighterState.Phase.RECOVERY)


func _walks_while_casting(f: FighterState) -> bool:
	return is_casting(f) and f.hitstop_ticks <= 0


## Auto combat: whether `f` walks during its current action, an attack, Special,
## Super (not a dash or a block), outside the frames
## where the move carries it itself, when it isn't rooted.
func _walks_while_attacking(f: FighterState) -> bool:
	if not AutoCombat.applies(f) or f.status != FighterState.Status.ACTION:
		return false
	var a := f.action
	if a.kind != ActionData.Kind.ATTACK or (f.status_effect and f.status_effect.rooted) or is_channeling(f):
		return false
	return a.move_distance == 0 or f.action_tick < a.move_start or f.action_tick >= a.move_start + a.move_frames


## Cast on release: counts how long each Skill button (LB, RB, RT) has been held and returns the buttons that
## let go this tick as a mask (bit 0 LB, 1 RB, 2 RT, 3 LT), unless another action was pressed during the hold (it
## cancelled the aim). Keeps the direction held while aiming. A press (the AI, auto combat) needs none of this.
func _cast_releases(f: FighterState, input: SimInput) -> int:
	var held := [input.special_1_held, input.special_2_held, input.super_held, input.special_3_held]
	var other := input.normal or input.unique or input.dodge or input.medium_attack or input.defense
	var dir := input.aim_dir if input.aim_dir != Facing.NONE else input.move_dir
	var released := 0
	for k in 4:
		if held[k]:
			f.cast_hold[k] += 1
			if other:
				f.cast_cancelled |= 1 << k
			if dir != Facing.NONE and f.cast_hold[k] > config.cast_tap_ticks:
				f.cast_aim = dir
		elif f.cast_hold[k] > 0:
			var channeling: bool = (f.status == FighterState.Status.ACTION and f.action.channel_heal_percent > 0
				and CHANNEL_BUTTONS[clampi(special_slot(f, f.action), 0, 2)] == k) \
				or (f.status == FighterState.Status.ACTION and f.action.hold_ticks > 0 and RangerRules.hold_button(self, f) == k)
			if f.cast_cancelled & (1 << k) == 0 and f.status != FighterState.Status.KO and not channeling:
				released |= 1 << k
			f.cast_hold[k] = 0
			f.cast_cancelled &= ~(1 << k)
	if not held[0] and not held[1] and not held[2] and not held[3] and released == 0:
		f.cast_aim = -1
	return released


## Tap Y strikes, hold Y blocks: counts the ticks Y has held a raised guard, and when it is let go within
## SimConfig.block_tap_ticks the guard ends and the weapon's Unique is returned to start (null otherwise). A guard
## that was only buffered (the fighter was busy) and let go before it began is a tap too.
func _guard_tap(f: FighterState, input: SimInput) -> ActionData:
	var w := weapon_of(f)
	if f.stats.replica or w.defense == null or w.unique_action() == null:
		# A replica is another machine's fighter: that machine decided tap or hold, its input here is empty.
		return null
	if f.status == FighterState.Status.ACTION and f.action == w.defense:
		if input.defense_held:
			f.guard_ticks += 1
			return null
		if f.guard_ticks <= config.block_tap_ticks and f.is_blocking_or_starting():
			f.status = FighterState.Status.FREE
			f.clear_action()
			return SignatureRules.press(self, f, w.unique_action())
		return null
	if f.buffered == w.defense and not input.defense_held and not input.unique:
		return SignatureRules.press(self, f, w.unique_action())
	return null


func _pressed_action(f: FighterState, input: SimInput, released := 0) -> ActionData:
	var supers := f.supers()
	if (input.super_move or released & 4 != 0) and not supers.is_empty() and supers[0]:
		return GladiatorRules.press(f, GladiatorRules.SUPER_SLOT, supers[0])
	var dodge := f.stats.usable_dodge()
	if input.dodge and dodge:
		return dodge
	var w := weapon_of(f)
	var specials := f.specials()
	var special_buttons := [input.special_1 or released & 1 != 0, input.special_2 or released & 2 != 0,
			input.special_3 or released & 8 != 0]
	for k in mini(special_buttons.size(), specials.size()):
		if special_buttons[k] and specials[k]:
			return GladiatorRules.press(f, k, specials[k])
	if input.special_extra >= 0 and input.special_extra < specials.size() and specials[input.special_extra]:
		return specials[input.special_extra]
	if input.unique:
		# Y is Block with a shield in hand, the weapon's Unique otherwise (docs/design/roles-and-stats.md).
		# Tap Y strikes, hold Y blocks (2026-12-09): a press that is held raises the guard, one let go the same tick
		# (a quick tap, auto combat, the AI) is the Unique at once.
		if w.defense and (input.defense_held or w.unique_action() == null):
			return w.defense
		if w.unique_action():
			return SignatureRules.press(self, f, w.unique_action())
	if input.medium_attack or input.normal:
		if input.medium_attack and w.medium_attack:
			return w.medium_attack
		# In the last frames of a dash the Combo is the medium attack (the dash
		# attack: can_start).
		if in_dash_attack_window(f) and w.medium_attack:
			return w.medium_attack
		if input.normal and w.light_attack:
			return w.light_attack
	return null


## The moveset the fighter fights with:
## - no weapon: the default weapon (Fists);
## - a weapon: all of its moves (two-handed ones too);
## Only a shield weapon gives a defense (Block, on the Unique button): nobody else defends.
func weapon_of(f: FighterState) -> WeaponData:
	var moves := _moveset_of(f)
	if f.buff and f.buff.form_moves:
		moves = _form_of(moves, f.buff.form_moves)
	var unit := f.stats.unit
	if unit != null and unit.unarmed_weapon != null and weapon_away(f):
		moves = unit.unarmed_weapon
	if not f.stats.has_shield():
		moves = _undefended(moves)
	if unit == null or (unit.uses_all_attacks() and unit.can_block):
		return moves
	return _restricted(unit, moves)


## `moves` without a defense: only a shield blocks. Built once per moveset.
func _undefended(moves: WeaponData) -> WeaponData:
	if moves.defense == null:
		return moves
	var key := "undefended|%d" % moves.get_instance_id()
	if not _restricted_cache.has(key):
		var w: WeaponData = moves.duplicate()
		w.defense = null
		_restricted_cache[key] = w
	return _restricted_cache[key]


## True while a weapon `f` threw to come back (ProjectileData.returns) is still in the air.
func weapon_away(f: FighterState) -> bool:
	if projectiles.is_empty():
		return false
	var index := fighters.find(f)
	for p in projectiles:
		if p.owner == index and p.action.projectile.returns:
			return true
	return false


## `moves` in a transformation: the form's Combo chain and Unique (where it has
## them), the fighter's own defense. Built once per moveset and form.
func _form_of(moves: WeaponData, form: WeaponData) -> WeaponData:
	var key := "form|%d|%d" % [moves.get_instance_id(), form.get_instance_id()]
	if not _restricted_cache.has(key):
		var w: WeaponData = moves.duplicate()
		w.display_name = form.display_name
		for move in ["light_attack", "medium_attack", "heavy_attack", "unique"]:
			if form.get(move) != null:
				w.set(move, form.get(move))
		_restricted_cache[key] = w
	return _restricted_cache[key]


## Whether `a` is one of the Combo moves of `f`'s transformation (they hit
## with the main hand's damage).
func is_form_combo(f: FighterState, a: ActionData) -> bool:
	if f.buff == null or f.buff.form_moves == null or a == null:
		return false
	var form := f.buff.form_moves
	return a in [form.light_attack, form.medium_attack, form.heavy_attack]


## `moves` without what `unit` can't do (e.g. a Grunt: the light attack only,
## no defense). Built once per unit and moveset.
func _restricted(unit: UnitData, moves: WeaponData) -> WeaponData:
	var key := "%s|%d" % [unit.id, moves.get_instance_id()]
	if not _restricted_cache.has(key):
		var w: WeaponData = moves.duplicate()
		if not unit.allow_medium:
			w.medium_attack = null
		if not unit.allow_heavy:
			w.heavy_attack = null
			w.unique = null
		if not unit.can_block:
			w.defense = null
		_restricted_cache[key] = w
	return _restricted_cache[key]


func _moveset_of(f: FighterState) -> WeaponData:
	var main := f.main_hand()
	return main if main else config.default_weapon


## The weapons in the fighter's hands in the current weapon set: the main
## hand first, then the off hand (none next to a two-handed weapon). Both
## hands empty: the default weapon (Fists).
func held_weapons(f: FighterState) -> Array[WeaponData]:
	return f.stats.held_weapons(config.default_weapon)


## Whether a weapon of `a`'s type is in hand (in either hand of the current
## weapon set). Neutral actions always are.
func has_class_for(f: FighterState, a: ActionData) -> bool:
	if a.required_class == ActionData.WeaponClass.NONE:
		return true
	for w in held_weapons(f):
		if w.has_type(a.required_class):
			return true
	return false


## The weapon in hand that gives action `a` (one of its own moves), if any.
func weapon_with_move(f: FighterState, a: ActionData) -> WeaponData:
	for w in held_weapons(f):
		if w.has_move(a):
			return w
	if is_form_combo(f, a):
		var held := held_weapons(f)
		return held[0] if not held.is_empty() else config.default_weapon
	return null


## The held weapons of type `c` (the one weapon, when it has the type).
func weapons_of_type(f: FighterState, c: int) -> Array[WeaponData]:
	var out: Array[WeaponData] = []
	for w in held_weapons(f):
		if w.has_type(c):
			out.append(w)
	return out


## The stat that grows action `a`'s damage for `f`, its school (the trinity rework): a weapon's own move by the
## weapon's school, a typed Skill by its type (Melee Strength, Ranged Agility, Magic Intelligence, Holy Spirit),
## a Neutral Skill by the stat it requires most or, with no requirement, the best stat its own scaling names.
## `&""` for none.
func school_stat_of_action(f: FighterState, a: ActionData) -> StringName:
	var own := weapon_with_move(f, a)
	if own:
		return own.school_stat()
	match a.required_class:
		ActionData.WeaponClass.MELEE:
			return &"strength"
		ActionData.WeaponClass.RANGED:
			return &"dexterity"
		ActionData.WeaponClass.MAGIC:
			return &"intelligence"
		ActionData.WeaponClass.HOLY:
			return &"spirit"
	var best: StringName = &""
	var most := 0
	for pair in [[&"strength", a.requires_strength], [&"intelligence", a.requires_intelligence],
			[&"dexterity", a.requires_dexterity], [&"spirit", a.requires_spirit]]:
		if pair[1] > most:
			most = pair[1]
			best = pair[0]
	if best == &"" and a.own_scaling:
		return a.own_scaling.best_stat(f.stats)
	return best


## The stats that grow action `a`'s damage for `f`: two for a hybrid action (a hybrid weapon's own move, or a Skill
## with two nonzero requirements, one of them its own school's stat; decided 2026-12-02), else the one school stat
## (none: empty).
func school_stats_of_action(f: FighterState, a: ActionData) -> Array:
	var own := weapon_with_move(f, a)
	if own:
		return own.school_stats()
	var named: Array = []
	for pair in [[&"strength", a.requires_strength], [&"intelligence", a.requires_intelligence],
			[&"dexterity", a.requires_dexterity], [&"spirit", a.requires_spirit]]:
		if pair[1] > 0:
			named.append(pair[0])
	# Two requirements make a hybrid Skill when one of them is its own school's stat (a Skill typed Magic that needs
	# Strength and Spirit stays a pure Intelligence Skill).
	if named.size() == 2 and (a.required_class == ActionData.WeaponClass.NONE
			or WeaponData.stat_of_class(a.required_class) in named):
		return named
	var one := school_stat_of_action(f, a)
	return [one] if one != &"" else []


## The Spell power (points) of the weapons in hand of Skill type `c`: the highest of them. Its upgrade level does
## not multiply it; the result of the Skill does (`gear_level_percent`).
func spell_power_of(f: FighterState, c: int) -> int:
	var best := 0
	for w in weapons_of_type(f, c):
		best = maxi(best, w.spell_power)
	return best


## The permille factor the Spell power in hand gives Skill `a`'s base (Spells, Incantations and heals): 1000 for a
## Skill with no Magic or Holy type.
func spell_factor_permille(f: FighterState, a: ActionData) -> int:
	if a.required_class != ActionData.WeaponClass.MAGIC and a.required_class != ActionData.WeaponClass.HOLY:
		return 1000
	return rules.spell_power_permille(spell_power_of(f, a.required_class), a.spell_power_percent)


## `amount` grown by the stat `key` of `f` (the school rate); no stat: as it is.
func _school_grow(f: FighterState, amount: int, keys: Array) -> int:
	return rules.grow_by(amount, f.stats, keys)


## Damage (×1000, before armor) of one hit of `a` by `f` (docs/design/roles-and-stats.md, "The stats"):
## - a weapon's own moves (Combo, Unique): the weapon's damage × the attack's percent × (1 + its school's stat);
## - Melee and Ranged Skills: the held weapons of the Skill's type give the base the same way (their average when
##   both hands are of its type), grown by the Skill's school stat;
## - Spells and Incantations (Magic and Holy Skills): never the weapon's damage: the Skill's own damage plus the
##   held weapon's Spell power (at its upgrade level), grown by Intelligence or Spirit;
## - Neutral Skills: their own damage grown by the stat they name;
## (the Agility amplifier was deleted 2026-12-09).
func hit_damage_milli(f: FighterState, a: ActionData, melee: bool) -> int:
	a = ScholarRules.as_hymn(f, a)
	var total := _part_damage_milli(f, a, a, melee)
	# Two-part Skills (hybrid classes, ActionData.part2): the second part has its own damage kind and stat.
	if a.part2 != null and not a.part2.sch_mends:
		total += _part_damage_milli(f, a, a.part2, melee)
	return total * SignatureRules.verse_percent(f, a) / 100


## One part's damage: `part` (the action itself, or its `part2`) gives the base and the stat, `a` (the action
## being played) everything that belongs to the whole Skill: its cast power, level, form and boss rules.
func _part_damage_milli(f: FighterState, a: ActionData, part: ActionData, melee: bool) -> int:
	var skill := 100 if f.stats.unit != null and f.stats.unit.category == UnitData.Category.BOSS else rules.skill_damage_percent(a)
	var damage := (_hit_damage_base_milli(f, part, melee) * cast_power_percent(a) / 100 * skill / 100 * f.stats.damage_percent() / 100
		* rules.soldier_level_damage_percent(f.stats) / 100 * _rage_percent(f) / 100 * _form_percent(f, a) / 100 * _bloodrage_damage_percent(f) / 100 * BossRules.ramp_percent(f, true) / 100 * BossRules.sacrifice_percent(f, a) / 100 * rules.boss_party_damage_percent(f.stats) / 100 * _softened_percent(f) / 100)
	return _cut_damage(f, a, damage)


## Gear cuts (GearCuts): the Damage line on every hit, and the Battle priest's 2-piece bonus on Incantations (Spirit school).
func _cut_damage(f: FighterState, a: ActionData, damage: int) -> int:
	if not f.stats.has_cut_armor():
		return damage
	var line := f.stats.cut_line(GearCuts.DAMAGE)
	var incantation := f.stats.cut_rule(&"incantation_damage")
	if incantation > 0 and school_stat_of_action(f, a) == &"spirit":
		line += incantation * 100
	return GearCuts.more(damage, line)


## The percent of its damage a fighter still deals: a softening status (Challenged) and a hardening buff (Juggernaut).
func _softened_percent(f: FighterState) -> int:
	var percent := 100
	if f.status_effect != null and f.status_ticks > 0:
		percent = percent * f.status_effect.damage_dealt_percent / 100
	if f.buff != null and f.buff_ticks > 0:
		percent = percent * f.buff.damage_dealt_percent / 100
	percent = percent * AssassinRules.cut_slow_percent(f) / 100
	return percent


## A cast hits harder the longer it takes (Ricardo, 2026-12-02): a CAST Skill's damage and healing grow by
## `SimConfig.cast_power_percent_per_second` for each second of its cast time (its startup); else 100.
func cast_power_percent(a: ActionData) -> int:
	if a == null or a.cast_shape != ActionData.CastShape.CAST:
		return 100
	return 100 + config.cast_power_percent_per_second * a.startup / TICKS_PER_SECOND


## A transformation's damage percent on its own moves, else 100.
func _form_percent(f: FighterState, a: ActionData) -> int:
	if f.buff == null or f.buff.form_moves == null or not f.buff.form_moves.has_move(a):
		return 100
	return f.buff.form_damage_percent


## Bloodrage: the race's damage percent while `f` is under its rage's Health, else 100.
func _rage_percent(f: FighterState) -> int:
	var rage := f.stats.rage_damage_percent()
	if rage <= 100 or f.health_milli * 100 >= f.max_health() * 1000 * f.stats.rage_below_health_percent():
		return 100
	return rage


func _hit_damage_base_milli(f: FighterState, a: ActionData, _melee: bool) -> int:
	var own := weapon_with_move(f, a)
	if own:
		return rules.grow_by(_attack_base_milli(own, a) * GearLevels.percent(own) / 100,
			f.stats, own.school_stats())
	var c := a.required_class
	var key := school_stats_of_action(f, a)
	if c == ActionData.WeaponClass.MELEE or c == ActionData.WeaponClass.RANGED:
		var held := weapons_of_type(f, c)
		if held.is_empty() or a.damage_percent <= 0:
			return 0
		var total := 0
		for w in held:
			total += _attack_base_milli(w, a) * GearLevels.percent(w) / 100
		return _school_grow(f, total / held.size(), key)
	if a.damage <= 0:
		return 0
	if c == ActionData.WeaponClass.NONE:
		return _school_grow(f, a.damage * 1000, key)
	return _school_grow(f, a.damage * 1000 * spell_factor_permille(f, a) / 1000, key) * gear_level_percent(f, a) / 100


## What the upgrade level of the weapons behind `a` adds (JewelTable), as a
## percent: its own weapon's for a weapon's move, the held weapons of its type
## (on average) for a typed Skill, none (100) for a Neutral Skill.
func gear_level_percent(f: FighterState, a: ActionData) -> int:
	var own := weapon_with_move(f, a)
	if own:
		return GearLevels.percent(own)
	if a.required_class == ActionData.WeaponClass.NONE:
		return 100
	return GearLevels.average_percent(weapons_of_type(f, a.required_class))


## Attack `a`'s base damage (×1000) with weapon `w`, before scaling: its
## percent of the weapon's damage.
func _attack_base_milli(w: WeaponData, a: ActionData) -> int:
	return w.attack_damage(a) * 1000


## `amount` (×1000) with a scaling bonus of `bonus` hundredths of a percent.
static func scaled_milli(amount: int, bonus: int) -> int:
	return amount * 1000 * (10000 + bonus) / 10000


## How many frames early this action can be pressed and still come out.
func buffer_frames_early(a: ActionData) -> int:
	if a.kind == ActionData.Kind.DODGE:
		return config.dodge_buffer_frames_early
	# A Skill pressed during an action is queued and starts when the action ends.
	if a.is_special or a.super_cost > 0:
		return config.skill_queue_frames
	return config.input_buffer_frames_early


## Whether the fighter can start this action right now, including cancels.
## `chain` is true when `a` comes from repeating the chain's button (see
## gatling_follow_up): only that cancels an attack into the next one.
func can_start(f: FighterState, a: ActionData, chain := false) -> bool:
	if (f.super_milli < super_cost_milli(a, f) or f.mana_milli < mana_cost_milli(f, a) or special_cooling(f, a)
			or f.stamina_milli < stamina_cost_milli(f, a)):
		return false
	if not has_class_for(f, a) or ScholarRules.gagged(f, a):
		return false
	if a.sig_health_gate and f.health_milli <= f.max_health() * 10 * a.health_cost_percent:
		return false
	if f.boss_phase < a.min_boss_phase or (a.max_boss_phase >= 0 and f.boss_phase > a.max_boss_phase):
		return false
	match f.status:
		FighterState.Status.FREE:
			return true
		FighterState.Status.BLOCKSTUN:
			# Nothing cancels a Block's blockstun.
			return false
		FighterState.Status.ACTION:
			# A dodge cancels any recovery (it costs its Stamina, as always).
			var dodge_cancel := (a.kind == ActionData.Kind.DODGE
				and f.action.kind != ActionData.Kind.DODGE
				and (f.phase() == FighterState.Phase.RECOVERY or is_casting(f) or is_channeling(f)))
			return (dodge_cancel or (chain and is_gatling(f, a))
				or is_gauge_cancel(f, a) or is_dash_attack(f, a)
				or is_auto_cancel(f, a) or SignatureRules.again(f, a))
	return false


## Auto combat (Survivor mode): the fighter is nearly always mid attack, so the
## manual moves, the parry or block, the dash and the Super cancel any
## attack or Skill that isn't itself a Super, whenever
## they are pressed.
func is_auto_cancel(f: FighterState, a: ActionData) -> bool:
	if not AutoCombat.applies(f) or f.action.is_gauge_move:
		return false
	if f.action.kind != ActionData.Kind.ATTACK:
		return false
	return a.kind != ActionData.Kind.ATTACK or a.super_cost > 0


## Whether starting `a` now would be a dash attack: the medium attack, pressed
## in the last frames of a dodge (SimConfig.dash_attack_window_frames). It
## cancels what is left of the dodge and starts on its first AF frame (no SF).
func is_dash_attack(f: FighterState, a: ActionData) -> bool:
	return a.kind == ActionData.Kind.ATTACK and in_dash_attack_window(f) and (a == weapon_of(f).medium_attack or a == weapon_of(f).unique_action())


## In the last SimConfig.dash_attack_window_frames frames of a dodge.
func in_dash_attack_window(f: FighterState) -> bool:
	return (f.status == FighterState.Status.ACTION
		and f.action.kind == ActionData.Kind.DODGE
		and config.dash_attack_window_frames > 0
		and f.action.total_frames() - f.action_tick <= config.dash_attack_window_frames)


## Whether starting `a` now would be a gatling cancel: the current attack made
## contact, is in its AF, and `a` is the next slot (light → medium → heavy).
func is_gatling(f: FighterState, a: ActionData) -> bool:
	return (f.status == FighterState.Status.ACTION
		and f.action.kind == ActionData.Kind.ATTACK
		and a.kind == ActionData.Kind.ATTACK
		and f.action.gatling_slot != ActionData.GatlingSlot.NONE
		and a.gatling_slot == f.action.gatling_slot + 1
		and in_chain_window(f))


## In the active frames of an attack, and the SimConfig.chain_window_frames
## after them: where a hit that connected continues the chain or cancels.
func in_chain_window(f: FighterState) -> bool:
	if f.status != FighterState.Status.ACTION:
		return false
	# Opens after the first active frame, so the swing's own hit lands before a
	# held press chains on (the chain no longer waits for a hit).
	return f.action_tick < f.action.startup + f.action.active + config.chain_window_frames \
		and f.action_tick > f.action.startup


## The gatling a press turns into, or null. Only pressing the attack that
## started the chain again, during the cancel window, moves the chain up:
## light, light, light gives light, medium, heavy; medium, medium gives
## medium, heavy. Any other press waits for the attack to end (a link).
func gatling_follow_up(f: FighterState, a: ActionData) -> ActionData:
	if f.status != FighterState.Status.ACTION or a == null or a != f.chain_start:
		return null
	var w := weapon_of(f)
	for next in [w.light_attack, w.medium_attack, w.heavy_attack]:
		if next and next.gatling_slot == f.action.gatling_slot + 1 and is_gatling(f, next):
			return next
	return null


## Whether Super `a` can cancel the current action now:
## - a big Super (`cancels_anything`, the old Ultimates) cancels anything, at
##   any time, even on whiff;
## - a Super cancels any dodge at any point and any action still in its SF (the
##   two-button input rule: the second button replaces the action the first one
##   started). No cancel waits for a hit: a Super pressed later is queued.
func is_gauge_cancel(f: FighterState, a: ActionData) -> bool:
	if a.super_cost <= 0 or f.status != FighterState.Status.ACTION:
		return false
	if a.cancels_anything:
		return true
	if f.action.is_gauge_move:
		return false
	return f.action.kind == ActionData.Kind.DODGE or f.phase() == FighterState.Phase.STARTUP


## True for a hit of the Combo chain (the weapon's light, medium and heavy slots), not its Unique.
func is_combo_hit(f: FighterState, a: ActionData) -> bool:
	if a == null or a.kind != ActionData.Kind.ATTACK:
		return false
	var w := weapon_of(f)
	return a in [w.light_attack, w.medium_attack, w.heavy_attack] and a != w.unique_action()


## The slot (0, 1, ...) of Special `a` among `f`'s Specials, -1 when it is not one of them (a boss's queued
## move, a replica's): those have no cooldown.
func special_slot(f: FighterState, a: ActionData) -> int:
	if a == null or not a.is_special:
		return -1
	return f.specials().find(a)


## Whether Special `a` is cooling down: its slot's counter is still running.
func special_cooling(f: FighterState, a: ActionData) -> bool:
	if not a.is_special:
		return false
	var slot := special_slot(f, a)
	return slot >= 0 and slot < f.special_cd.size() and f.special_cd[slot] > 0


## Whether Special `a` can start now as far as its resources go: enough Mana and no running cooldown (what the AI asks).
func special_unready(f: FighterState, a: ActionData) -> bool:
	return f.mana_milli < mana_cost_milli(f, a) or special_cooling(f, a)


## Ticks left on the cooldown of Special `a` (0: ready).
func special_cooldown_left(f: FighterState, a: ActionData) -> int:
	var slot := special_slot(f, a)
	return f.special_cd[slot] if slot >= 0 and slot < f.special_cd.size() else 0


## The cooldown `a` sets when it starts, in ticks: its own, flat (only a Special that Stuns, Roots, Knocks back or
## Interrupts has one, ActionData.cooldown_ticks); no stat, gear or race changes it.
func cooldown_ticks_of(f: FighterState, a: ActionData) -> int:
	return a.cooldown_ticks if a.is_special else 0


## The Mana a Special costs (x1000): its own, cut by Focus attributes and the Hex Siphon unique.
## Supers and every other action cost none (ActionData.mana_cost is 0).
func mana_cost_milli(f: FighterState, a: ActionData) -> int:
	var cost := a.mana_cost * 1000
	# A copy of a fighter who plays on someone else's screen pays no Mana: its owner's machine decides that (the copy
	# deals no damage here, so nothing would ever refill it).
	if f.stats.replica:
		return 0
	if a.is_special and cost > 0:
		var cut := skill_attribute(f, a, AttributeData.Effect.DECREASE_MANA_COST)
		if f.unique_mask & Uniques.bit(Uniques.HEX_SIPHON):
			cut += Uniques.value(f.stats, Uniques.HEX_SIPHON, 2)
		# The Shepherd's 2-piece bonus: Specials that heal cost less.
		if _heals(a):
			cut += f.stats.cut_rule(&"heal_mana_discount")
		cost = cost * maxi(0, 100 - cut) / 100
	if a.is_special and f.buff != null and f.buff.spell_cost_percent != 100:
		cost = cost * f.buff.spell_cost_percent / 100
	return cost


## The damage a hit counts for when it refills Mana: with the part Intelligence added taken out (Intelligence only
## makes the bar bigger, it never makes a hit refill more).
func _mana_damage_milli(f: FighterState, a: ActionData, damage_milli: int) -> int:
	var keys := school_stats_of_action(f, a)
	if not keys.has(&"intelligence"):
		return damage_milli
	return damage_milli * rules.action_permille_without_intelligence(f.stats, keys) / maxi(1, rules.action_permille(f.stats, keys))


## Gives `f` `milli` Mana (x1000), up to its bar.
func gain_mana(f: FighterState, milli: int) -> void:
	f.mana_milli = mini(f.max_mana() * 1000, f.mana_milli + milli)


## Whether `f` pays no Stamina: a replica (its owner's machine decides), a boss or god (tireless), or the Training
## Room's infinite dodges switch.
func stamina_free(f: FighterState) -> bool:
	return f.stats.replica or f.stats.is_tireless() or f.stats.infinite_dodges


## The Stamina an action takes when it starts (x1000): its own, and a dodge's cut by the fighter's dodge percent (a race
## or buff that used to speed the dodge charges now makes each dodge cheaper). A Block needs `block_min_stamina` in the bar.
func stamina_cost_milli(f: FighterState, a: ActionData) -> int:
	if stamina_free(f):
		return 0
	if a.kind == ActionData.Kind.BLOCK:
		return rules.block_min_stamina * 1000
	var cost := a.stamina_cost * 1000
	if a.kind == ActionData.Kind.DODGE and cost > 0:
		cost = cost * 100 / maxi(1, f.stats.dodge_percent())
	return cost


## Gives `f` `milli` Stamina (x1000), up to its bar.
func gain_stamina(f: FighterState, milli: int) -> void:
	f.stamina_milli = mini(f.max_stamina() * 1000, f.stamina_milli + milli)


## The Stamina one dodge of `f` costs (x1000): what an effect that used to give a dodge charge back gives.
func dodge_cost_milli(f: FighterState) -> int:
	var d := f.stats.usable_dodge()
	return stamina_cost_milli(f, d) if d != null else 0


## Sets every control Special of `f` ready.
func reset_cooldowns(f: FighterState) -> void:
	for k in f.special_cd.size():
		f.special_cd[k] = 0
	for k in f.charge_window.size():
		f.charge_window[k] = 0
		f.charge_left[k] = 0


## The Super gauge a Super costs; with `f`, after its Decrease attributes.
func super_cost_milli(a: ActionData, f: FighterState = null) -> int:
	var cost := a.super_cost * config.super_bar_size * 1000 * a.super_cost_percent / 100
	if f and a.is_gauge_move:
		cost = cost * maxi(0, 100 - skill_attribute(f, a, AttributeData.Effect.DECREASE_SUPER_COST)) / 100
	# Headsman: every Grunt the last strokes felled makes this one cheaper (never under a quarter).
	if f and a.fells_grunts and f.reaper_kills > 0:
		cost = cost * maxi(25, 100 - f.reaper_kills * config.fell_discount_percent) / 100
	return cost


# --- Attributes (docs/design/equipment-and-loot.md, Attributes and Crafting) ---

## What weapon attribute `effect` adds up to for `a`, when `a` is one of the
## attacks of a held weapon (not a Skill): the attributes of the weapon it comes from.
func attack_attribute(f: FighterState, a: ActionData, effect: int) -> int:
	if not f.stats.has_weapon_attributes():
		return 0
	var w := weapon_with_move(f, a)
	return f.stats.weapon_attribute(w, effect) if w else 0


## What the worn weapon's attribute `effect` adds up to, for any of its attacks and Skills alike (the twelve live
## weapon attributes work everywhere; the old Attacks / Skills split is only kept for the retired kinds).
func weapon_attribute(f: FighterState, effect: int) -> int:
	return f.stats.worn_attribute(effect) if f.stats.has_weapon_attributes() else 0


## What weapon attribute `effect` adds up to for Skill `a` (a Special or Super): the attributes of both hands of the current weapon set.
func skill_attribute(f: FighterState, a: ActionData, effect: int) -> int:
	if not (a.is_special or a.is_gauge_move) or not f.stats.has_weapon_attributes():
		return 0
	return f.stats.worn_attribute(effect)


## The Super gauge's capacity: 3 bars, plus what `f`'s Spirit adds (a gauge
## can hold partial bars, e.g. 3.5).
func super_max_milli(f: FighterState = null) -> int:
	if f and not f.stats.has_super_gauge():
		return 0
	var base := config.super_bars * config.super_bar_size * 1000
	var capacity := base + (rules.super_capacity_bonus_milli(f.stats) if f else 0)
	if f:
		# Add max Super gauge attributes: a percent of a bar each.
		capacity += f.stats.armor_attribute(AttributeData.Effect.ADD_SUPER_CAPACITY) * config.super_bar_size * 10
	return capacity * f.stats.spirit_percent() / 100 if f else capacity


func _start_action(f: FighterState, a: ActionData, dir: int, heal_dir := Facing.NONE) -> void:
	var cooldown := cooldown_ticks_of(f, a)
	var mana := mana_cost_milli(f, a)
	f.strike_mask = 0
	f.hold_count = 0
	if a.is_special:
		# Echo attributes: a chance for a Special to cost no Mana.
		var echo := skill_attribute(f, a, AttributeData.Effect.CHANCE_FREE_CAST)
		if echo > 0 and mana > 0 and roll_percent() < echo:
			mana = 0
		# Warding Cast attributes: casting a Special adds Barrier.
		var ward := skill_attribute(f, a, AttributeData.Effect.ADD_BARRIER_ON_CAST)
		if ward > 0 and f.max_barrier() > 0:
			f.barrier_milli = mini(f.max_barrier() * 1000, f.barrier_milli + ward * 1000)
	var dash_attack := is_dash_attack(f, a)
	if is_gatling(f, a):
		f.chain_length += 1
	else:
		f.chain_length = 1
		f.chain_poise = -1
		f.chain_start = a if a.kind == ActionData.Kind.ATTACK else null
	# A Super replacing an action still in its SF gives back what
	# that action cost: it never came out.
	if (a.super_cost > 0 and f.status == FighterState.Status.ACTION
			and f.phase() == FighterState.Phase.STARTUP):
		gain_stamina(f, f.paid_stamina_milli)
		gain_mana(f, f.paid_mana_milli)
		if f.paid_cd_slot >= 0 and f.paid_cd_slot < f.special_cd.size():
			f.special_cd[f.paid_cd_slot] = 0
	# A dodge out of a CAST gives its Mana and cooldown back (a CHANNEL's stays spent).
	if a.kind == ActionData.Kind.DODGE and is_casting(f):
		gain_mana(f, f.paid_mana_milli)
		gain_stamina(f, f.paid_stamina_milli)
		if f.paid_cd_slot >= 0 and f.paid_cd_slot < f.special_cd.size():
			f.special_cd[f.paid_cd_slot] = 0
		events.append({"type": "cast_cancelled", "target": fighters.find(f)})
	if dir != Facing.NONE:
		f.facing = dir
	_auto_face(f, a, dir)
	_enter_action(f, a)
	f.heal_target = heal_target_of(f, a, heal_dir)
	if a.kind == ActionData.Kind.DODGE and f.unique_mask & Uniques.bit(Uniques.SKYFALL) and f.dive_rest_ticks <= 0:
		f.dive_ticks = Uniques.value(f.stats, Uniques.SKYFALL, 0) * TICKS_PER_SECOND
	if dash_attack:
		# The medium's SF is skipped, with the movement of those frames.
		f.action_tick = a.startup
		f.moved_on_tick = a.startup - 1
		events.append({"type": "dash_attack", "attacker": fighters.find(f)})
	f.super_milli -= super_cost_milli(a, f)
	if a.fells_grunts:
		f.reaper_kills = 0
	f.mana_milli -= mana
	f.paid_mana_milli = mana
	if a.health_cost_percent > 0 and not f.stats.replica:
		# A Skill paid in Health (a capstone): never kills, it leaves 1 Health at least.
		f.health_milli = maxi(mini(f.health_milli, 1000), f.health_milli - f.max_health() * 10 * a.health_cost_percent)
	# Stamina is paid at the start (a Block pays only per blocked hit: starting it just needs `block_min_stamina`).
	var stamina := 0 if a.kind == ActionData.Kind.BLOCK else stamina_cost_milli(f, a)
	f.stamina_milli -= stamina
	f.paid_stamina_milli = stamina
	var slot := special_slot(f, a)
	if slot >= 0 and cooldown > 0:
		while f.special_cd.size() <= slot:
			f.special_cd.append(0)
		if a.charges > 1:
			cooldown = _charge_cooldown(f, a, slot, cooldown)
		f.special_cd[slot] = cooldown
		f.paid_cd_slot = slot
	if a == weapon_of(f).unique and AutoCombat.applies(f):
		f.auto_unique_ticks = config.auto_unique_cooldown_ticks
	DruidRules.on_start(self, f, a)
	CrusaderRules.on_start(self, f, a)
	GladiatorRules.on_start(self, f, a)
	ScholarRules.on_start(self, fighters.find(f), f, a)
	MonkRules.on_start(self, f, a)
	SignatureRules.on_start(self, f, a)
	ShieldRules.on_start(self, f, a)


## A Skill with `charges`: the cooldown to set now for its use in `slot` (`cooldown` is its own). The first use opens
## SimConfig.charge_window_ticks and sets none; a use inside the window spends a charge, the last one sets the
## cooldown; a window that closes with charges left sets what is left of it (see _advance_timers).
func _charge_cooldown(f: FighterState, a: ActionData, slot: int, cooldown: int) -> int:
	while f.charge_left.size() <= slot:
		f.charge_left.append(0)
		f.charge_window.append(0)
		f.charge_cd.append(0)
	if f.charge_window[slot] > 0 and f.charge_left[slot] > 0:
		f.charge_left[slot] -= 1
		if f.charge_left[slot] > 0:
			return 0
		f.charge_window[slot] = 0
		return cooldown
	f.charge_left[slot] = a.charges - 1
	f.charge_window[slot] = config.charge_window_ticks
	f.charge_cd[slot] = maxi(1, cooldown - config.charge_window_ticks)
	return 0


## Who a single-target heal `a` cast by `f` lands on: the ally nearest the held direction `dir` (the integer
## cosine rule of the attack lock) within its range, the caster (-1) with no direction or no ally there.
## Party heals (heal_radius) and anything else keep their shape.
func heal_target_of(f: FighterState, a: ActionData, dir: int) -> int:
	if a.heal <= 0 or a.heal_radius > 0:
		return -1
	var reach := f.stats.scaled(a.heal_range if a.heal_range > 0 else config.heal_aim_range_px) * (100 + a.heal_range_percent) / 100
	if a.heal_lowest:
		return _most_wounded_ally(f, reach)
	if dir == Facing.NONE:
		return -1
	var best := -1
	var best_aim := 0
	var best_gap := 0
	for j in fighters.size():
		var t := fighters[j]
		if t == f or t.stats.replica or t.lies_dead() or t.status == FighterState.Status.KO or t.health_milli <= 0 \
				or hostile(f, t):
			continue
		var gap := gap_px(f, t)
		if gap > reach:
			continue
		var aim := _aim_score(f, t, dir)
		if aim < config.heal_aim_min_permille:
			continue
		if best == -1 or aim > best_aim or (aim == best_aim and gap < best_gap):
			best = j
			best_aim = aim
			best_gap = gap
	return best


## The ally of `f` within `reach` px (edge to edge) with the smallest share of its Health left (the lowest index on
## a tie); -1 when none stands there (the heal then lands on `f`).
func _most_wounded_ally(f: FighterState, reach: int) -> int:
	var best := -1
	var best_share := 0
	for j in fighters.size():
		var t := fighters[j]
		if t == f or _unhealable(f, t) or gap_px(f, t) > reach:
			continue
		var share := t.health_milli * 1000 / maxi(1, t.max_health() * 1000)
		if best == -1 or share < best_share:
			best = j
			best_share = share
	return best


## Whether `t` is no one `f` can heal: an enemy, a copy on another screen, or a fallen fighter.
func _unhealable(f: FighterState, t: FighterState) -> bool:
	return t.stats.replica or t.lies_dead() or t.status == FighterState.Status.KO or t.health_milli <= 0 or hostile(f, t)


## Proximity lock: every attack and Skill turns toward an opponent in its
## lock range (its own `auto_face_range`, else the current weapon's light
## attack's). With a direction held (`dir`), the opponent closest to that
## direction; with none, the nearest one.
func _auto_face(f: FighterState, a: ActionData, dir: int) -> void:
	var lock_range := auto_face_range_of(f, a)
	if lock_range <= 0:
		return
	var best: FighterState = null
	var best_aim := 0
	var best_gap := 0
	for t in fighters:
		if t == f or t.status == FighterState.Status.KO or t.stats.replica or not hostile(f, t):
			continue
		var gap := gap_px(f, t)
		if gap > lock_range:
			continue
		var aim := _aim_score(f, t, dir)
		if best == null or aim > best_aim or (aim == best_aim and gap < best_gap):
			best = t
			best_aim = aim
			best_gap = gap
	if best:
		var d := best.pos - f.pos
		var face := Facing.from_offset(d.x, d.y)
		if face != Facing.NONE:
			f.facing = face


## The proximity lock range of `a` for `f`, in pixels (0 = no lock). Attacks
## and Skills without their own use the current weapon's light attack's.
func auto_face_range_of(f: FighterState, a: ActionData) -> int:
	if a.auto_face_range > 0:
		return f.stats.scaled(a.auto_face_range)
	if a.kind != ActionData.Kind.ATTACK:
		return 0
	var light := weapon_of(f).light_attack
	return f.stats.scaled(light.auto_face_range) if light else 0


## How close `t` lies to direction `dir` as seen from `f`: the cosine of the
## angle between them, times 1000. All the same (0) with no direction held.
func _aim_score(f: FighterState, t: FighterState, dir: int) -> int:
	if dir == Facing.NONE:
		return 0
	var d := t.pos - f.pos
	var length := isqrt(d.x * d.x + d.y * d.y)
	if length == 0:
		return Facing.SCALE
	var v := Facing.VECTORS[dir]
	return (v.x * d.x + v.y * d.y) / length


## Puts the fighter into `a`'s first frame, without paying anything.
func _enter_action(f: FighterState, a: ActionData) -> void:
	f.clear_action()
	f.status = FighterState.Status.ACTION
	f.action = a
	f.painted = is_telegraphed_by(f, a)
	f.windup_total = windup_extra_of(f, a)
	f.windup_ticks = f.windup_total
	f.action_serial = next_action_serial
	next_action_serial += 1
	f.paid_stamina_milli = 0
	f.paid_cd_slot = -1
	f.paid_mana_milli = 0


## Whether `a` is one of `f`'s strong attacks that is painted while it winds up (online combat step 4): the
## fighter's unit `telegraphs`, the action hurts (an attack) and is a heavy, the Unique, a Skill; never a boss's
## own move.
func is_telegraphed_by(f: FighterState, a: ActionData) -> bool:
	if a == null or a.kind != ActionData.Kind.ATTACK or a.telegraphed or not f.stats.telegraphs():
		return false
	if BossRules.is_boss(f):
		return false
	return a.gatling_slot == ActionData.GatlingSlot.HEAVY or a.is_special or a.super_cost > 0 \
		or a == weapon_of(f).unique


## The frames `f` holds still before `a`'s own startup begins, so a painted attack winds up for at least
## SimConfig.telegraph_min_frames in all (the action's data stays as it is).
func windup_extra_of(f: FighterState, a: ActionData) -> int:
	var painted := is_telegraphed_by(f, a)
	var extra := maxi(0, config.telegraph_min_frames - a.startup) if painted else 0
	if owner_lead_ticks > 0 and f.stats.ai != null and a != null and a.kind == ActionData.Kind.ATTACK \
			and (painted or a.cast_shape == ActionData.CastShape.CAST
			or (BossRules.is_boss(f) and a.startup >= owner_lead_ticks * 2)):
		extra += owner_lead_ticks
	return extra


## Whether `f` is winding up a painted attack (the view draws its zone).
func is_telegraphing(f: FighterState) -> bool:
	return f.status == FighterState.Status.ACTION and f.action != null and f.painted \
		and f.phase() == FighterState.Phase.STARTUP


## How far through a painted wind-up `f` is, in permille.
func windup_permille(f: FighterState) -> int:
	var total := f.windup_total + f.action.startup
	return clampi((f.windup_total - f.windup_ticks + f.action_tick) * 1000 / maxi(1, total), 0, 1000)


## Moves the fighter along its facing during the action's movement frames.
func _apply_action_motion(f: FighterState) -> void:
	if f.status != FighterState.Status.ACTION or f.action.move_distance == 0 or f.hitstop_ticks > 0:
		return
	var a := f.action
	if f.action_tick <= f.moved_on_tick:
		return
	# Every movement frame since the last one applied (a faster action can
	# skip frames, and their movement still happens).
	var first := maxi(f.moved_on_tick + 1, a.move_start) - a.move_start
	var last := mini(f.action_tick - a.move_start, a.move_frames - 1)
	if last < 0:
		return
	if a.stop_on_contact and f.contact:
		return
	f.moved_on_tick = f.action_tick
	if a.blink_to_shade and first == 0 and _blink_to_shade(f):
		f.moved_on_tick = a.move_start + a.move_frames
		return
	if RangerRules.motion(self, f, a, first):
		return
	var distance := a.move_distance
	if a.kind == ActionData.Kind.DODGE:
		distance = distance * f.stats.dodge_distance_percent() / 100
		if f.unique_mask & Uniques.bit(Uniques.ASH_STEP):
			distance = Uniques.value(f.stats, Uniques.ASH_STEP, 0)
		if f.unique_mask & Uniques.bit(Uniques.WINGS):
			distance = distance * (100 + Uniques.value(f.stats, Uniques.WINGS, 0)) / 100
	var heading: Vector2i = Facing.VECTORS[f.facing]
	if distance > 0 and not a.steer and not a.steers and aim_assisted(f, a):
		if f.aim_serial != f.action_serial:
			_pick_motion_aim(f)
		if f.aim_dir != Vector2i.ZERO:
			heading = f.aim_dir
	if a.face_back:
		heading = -heading
	if a.leap_ally_px > 0 and distance > 0:
		distance = _leap_distance(f, a, first == 0, distance)
		if f.aim_serial == f.action_serial and f.aim_dir != Vector2i.ZERO:
			heading = f.aim_dir
	if a.leap_ally:
		var leap := CrusaderRules.motion(self, f, a, distance, heading)
		distance = leap[0]
		heading = leap[1]
	var total := heading * distance * UNITS_PER_PX / Facing.SCALE
	for k in range(first, last + 1):
		if a.stop_in_range and _anyone_in_hitbox(f, true):
			return
		f.pos += CrusaderRules.step(total, k, a) if a.charge_back else _spread(total, k, a.move_frames)
		if a.pass_heal:
			_mend_passed(f, a)


## Incense Trail: the allies the dash passes through are healed once each.
func _mend_passed(f: FighterState, a: ActionData) -> void:
	var me := fighters.find(f)
	for j in fighters.size():
		var t := fighters[j]
		if j == me or j >= 62 or (f.pass_healed_mask >> j) & 1 == 1 or hostile(f, t) or t.stats.replica \
				or t.lies_dead() or t.status == FighterState.Status.KO or t.health_milli <= 0:
			continue
		var reach := (f.stats.radius() + t.stats.radius()) * UNITS_PER_PX
		var d := t.pos - f.pos
		if d.x * d.x + d.y * d.y > reach * reach:
			continue
		f.pass_healed_mask |= 1 << j
		var healed := _mend(f, t, skill_heal_milli(f, a, a.heal))
		add_heal_threat(me, healed)
		events.append({"type": "heal", "target": j, "amount": (healed + 500) / 1000, "healer": me, "action": a.id})


## Umbral Step: the user rises at its farthest Shade within twice the dash's length. True when it blinked.
func _blink_to_shade(f: FighterState) -> bool:
	var me := fighters.find(f)
	var reach := f.action.move_distance * 2 * UNITS_PER_PX
	var best: ProjectileState = null
	var best_d := -1
	for p in projectiles:
		if p.owner != me or not p.action.projectile.shade:
			continue
		var d := (p.pos - f.pos).length_squared()
		if d <= reach * reach and d > best_d:
			best = p
			best_d = d
	if best == null:
		return false
	var from := f.pos
	f.pos = best.pos
	if f.action.asn_swap:
		best.pos = from
	events.append({"type": "blink", "fighter": me, "pos": f.pos})
	return true


## Whether aim assist steers `a` when `f` uses it: a Unique or Skill (not a
## Combo hit, a dodge or a move whose zone is drawn in advance).
func aim_assisted(f: FighterState, a: ActionData) -> bool:
	if not a.aim_assist or a.kind != ActionData.Kind.ATTACK or a.telegraphed:
		return false
	var w := weapon_of(f)
	if a == w.light_attack or a == w.medium_attack:
		return false
	return a != w.heavy_attack


## The opponent aim assist steers toward: of those within `aim_assist_range`
## and inside the cone around `f`'s facing, the one closest to that direction
## (the nearer on a tie). Null with none, and the move keeps its fixed line.
func aim_target(f: FighterState) -> FighterState:
	var lock_range := f.stats.scaled(config.aim_assist_range)
	var best: FighterState = null
	var best_aim := 0
	var best_gap := 0
	for t in fighters:
		if t == f or t.status == FighterState.Status.KO or t.lies_dead() or t.stats.replica or not hostile(f, t):
			continue
		var gap := gap_px(f, t)
		if gap > lock_range:
			continue
		var aim := _aim_score(f, t, f.facing)
		if aim < config.aim_assist_cone_cos:
			continue
		if best == null or aim > best_aim or (aim == best_aim and gap < best_gap):
			best = t
			best_aim = aim
			best_gap = gap
	return best


## The Facing.SCALE long vector from `from` to `to` (ZERO when they coincide).
static func unit_toward(from: Vector2i, to: Vector2i) -> Vector2i:
	var d := to - from
	var length := isqrt(d.x * d.x + d.y * d.y)
	return Vector2i.ZERO if length == 0 else d * Facing.SCALE / length


## True when no wall lies between two points (sim units): sampled every 16 px.
func _line_clear(from: Vector2i, to: Vector2i) -> bool:
	if config.walls.is_empty():
		return true
	var steps := maxi(1, isqrt((to - from).length_squared()) / (16 * UNITS_PER_PX))
	for s in range(1, steps + 1):
		var at := from + (to - from) * s / steps
		for wall in config.walls:
			if (at.x > wall.position.x * UNITS_PER_PX and at.x < wall.end.x * UNITS_PER_PX
					and at.y > wall.position.y * UNITS_PER_PX and at.y < wall.end.y * UNITS_PER_PX):
				return false
	return true


func line_clear(from: Vector2i, to: Vector2i) -> bool:
	return _line_clear(from, to)


## Picks the heading of `f`'s assisted movement: straight at the target. The
## distance stays the move's own.
func _pick_motion_aim(f: FighterState) -> void:
	f.aim_serial = f.action_serial
	f.aim_dir = Vector2i.ZERO
	var t := aim_target(f)
	if t != null and _line_clear(f.pos, t.pos):
		f.aim_dir = unit_toward(f.pos, t.pos)


## True when another fighter (not KO) is inside f's current hitbox. With
## `settled`, a target still sliding from a hit counts at where its pushback
## ends, so a step-in does not stop short of a target about to be pushed out
## of reach (a Combo's hit 3 after the push of hit 2).
func _anyone_in_hitbox(f: FighterState, settled := false) -> bool:
	for t in fighters:
		if (t != f and t.status != FighterState.Status.KO and not t.stats.replica and hostile(f, t)
				and hitbox_contains(f, t, _push_end(t) if settled else Vector2i.ZERO)):
			return true
	return false


## How far a target still has to slide from a hit's pushback (sim units).
func _push_end(t: FighterState) -> Vector2i:
	if t.push_frames <= 0 or t.push_done >= t.push_frames:
		return Vector2i.ZERO
	return t.push_total - t.push_total * t.push_done / t.push_frames


## Moves a fighter that was pushed by a hit, one share per tick.
func _apply_push(f: FighterState) -> void:
	if f.push_done >= f.push_frames or f.hitstop_ticks > 0:
		return
	f.pos += _spread(f.push_total, f.push_done, f.push_frames)
	f.push_done += 1


## The k-th of n integer shares of `total`. The shares add up to exactly `total`.
static func _spread(total: Vector2i, k: int, n: int) -> Vector2i:
	return total * (k + 1) / n - total * k / n


# --- Hits ---

## A move that fires a projectile and hits more than once (a barrage or a
## beam): it gives no hit freeze.
func _multi_hit_projectile(a: ActionData) -> bool:
	return a.projectile != null and (a.rehit_interval > 0 or a.projectile.max_hits > 1)


## Collects every connection first (melee hitboxes and projectiles), then
## applies them, so two attacks that land on the same tick both hit (a trade).
func _resolve_hits() -> void:
	var results: Array[Dictionary] = []
	for i in fighters.size():
		var f := fighters[i]
		if (f.stats.replica or f.hitstop_ticks > 0 or not f.is_in(ActionData.Kind.ATTACK, FighterState.Phase.ACTIVE)
				or not f.action.has_melee_hitbox()):
			continue
		# A barrage hits the same targets again every rehit_interval frames.
		var interval := f.action.rehit_interval
		if interval > 0 and f.rehit_tick != f.action_tick and DruidRules.rehit_due(f, interval):
			f.rehit_tick = f.action_tick
			f.connected_with.clear()
		for j in fighters.size():
			if j == i or f.connected_with.has(j):
				continue
			var t := fighters[j]
			if t.stats.replica:
				_poke_replica_tombstone(f, i, t, j)
				continue
			if (t.lies_dead() or not can_strike(f, t)
					or not hitbox_contains(f, t) or CrusaderRules.over_cap(self, f, j)):
				continue
			# A pile of bones is broken by any hit: no defense, no damage.
			# A tombstone takes the same hits from its own team.
			if t.is_bones() or t.is_tombstone():
				f.connected_with.append(j)
				results.append({"type": "bones", "attacker": i, "target": j})
				continue
			if t.airborne_ticks > 0 and f.action.area_radius > 0:
				continue
			if t.is_invulnerable():
				if not f.evaded_by.has(j):
					f.evaded_by.append(j)
					events.append({"type": "evade", "attacker": i, "target": j})
				continue
			f.connected_with.append(j)
			# Remember the action and poise now: in a trade, applying the
			# first hit clears the other attacker's action.
			var kind := _defense_type(t, f.pos)
			if kind == "parry" and _line_break_ready(f, t):
				# Line Breaker: a melee hit breaks a Block and lands.
				_line_broken(f, i, t)
				kind = "hit"
			results.append({"type": kind, "attacker": i, "target": j,
				"action": f.action, "poise": attack_poise(f), "facing": _push_facing(f, t), "melee": true,
				"damage_milli": hit_damage_milli(f, f.action, true)})
		_bat_bombs(f, i)

	_burst_bombs(results)
	_land_bursts(results)
	_wizard_effects(results)
	AssassinRules.effects(self, results)
	RangerRules.landings(self, results)
	RangerRules.echo_beats(self, results)
	CrusaderRules.effects(self)
	GladiatorRules.effects(self, results)
	MonkRules.effects(self)
	MonkRules.tide(self)
	_pulse_beats(results)
	ScholarRules.verses(self, results)
	_iron_shocks(results)
	for p in projectiles:
		# A bomb hurts nobody on the way: it bursts when its fuse runs out.
		# A healing zone with no damage of its own touches nobody.
		if p.action.projectile.marker or p.action.projectile.burst_radius > 0 or (p.action.projectile.heal_pulse > 0 and p.damage_milli <= 0) \
				or (p.damage_milli <= 0 and (p.action.projectile.pulse_status != null or p.action.projectile.guard_percent > 0
					or p.action.projectile.refill_percent > 0 or p.action.projectile.edge_root != null)):
			continue
		# A wall of stone only stops shots.
		if p.action.blocks_shots and p.damage_milli <= 0 and p.action.hit_status == null:
			continue
		# One attack hits a target once: its melee hitbox and its projectile
		# share the attacker's connected_with while the attack lasts. A target
		# the melee hit is passed through (ignored); a multi-hit projectile (a
		# beam) counts the melee hit as its first one and deals the rest.
		var shooter := fighters[p.owner]
		if shooter.stats.replica:
			continue
		var same_action := (shooter.status == FighterState.Status.ACTION
			and shooter.action_serial == p.action_serial)
		# A piercing projectile hits everyone it touches in one volley.
		var pierce := p.action.projectile.hits_everyone()
		var volley := false
		for j in fighters.size():
			var t := fighters[j]
			if same_action and shooter.connected_with.has(j) and not p.struck.has(j) and not p.ignored.has(j) and not p.action.projectile.sibling_hits:
				if p.hits_left > 1 and not p.action.projectile.once_each:
					p.struck.append(j)
					p.hits_left -= 1
					p.cooldown = maxi(p.cooldown, p.action.projectile.hit_interval)
				else:
					p.ignored.append(j)
			var poke := owner_net and t.stats.replica and t.is_tombstone()
			if (j == p.owner or p.cooldown > 0 or t.lies_dead()
					or (t.stats.replica and not poke) or not can_strike(shooter, t) or p.ignored.has(j) or not projectile_touches(p, t)):
				continue
			if t.is_bones() or t.is_tombstone():
				if not p.struck.has(j):
					p.struck.append(j)
				if poke:
					events.append({"type": "tombstone_poke", "attacker": p.owner, "target": j})
				else:
					results.append({"type": "bones", "attacker": p.owner, "target": j})
				if pierce:
					volley = true
					continue
				p.hits_left -= 1
				if p.hits_left <= 0:
					p.ticks_left = 0
				else:
					p.cooldown = p.action.projectile.hit_interval
				break
			if t.airborne_ticks > 0 and p.action.projectile.speed == 0:
				continue
			# A pool that lies there cannot reach a fighter on the boss's dry stone.
			if shooter.floor_on and p.action.projectile.speed == 0 and BossRules.on_dry(shooter, t.pos):
				continue
			if t.is_invulnerable():
				if not p.evaded_by.has(j):
					p.evaded_by.append(j)
					events.append({"type": "evade", "attacker": p.owner, "target": j})
				continue
			# A projectile is gone after its last hit (or when parried); a beam
			# with hits left waits hit_interval frames before hitting again.
			var type := _defense_type(t, p.pos)
			if same_action and not shooter.connected_with.has(j):
				shooter.connected_with.append(j)
			# A standing zone (ActionData.zone_seconds) hits a target it has already struck for a share.
			var hit_milli := p.damage_milli
			if p.action.zone_seconds > 0 and p.struck.has(j):
				hit_milli = hit_milli * config.zone_tick_percent / 100
			if not p.struck.has(j):
				p.struck.append(j)
			results.append({"type": type, "attacker": p.owner, "target": j,
				"action": p.action, "poise": p.poise, "facing": p.facing, "melee": false,
				"damage_milli": hit_milli, "serial": p.action_serial, "projectile": p})
			RangerRules.shape_projectile_hit(self, p, results[-1], t)
			if pierce and type != "parry":
				volley = true
				# A rolling boulder runs over a fighter once and rolls on.
				if p.action.projectile.rolls or p.action.projectile.once_each:
					p.ignored.append(j)
				continue
			p.hits_left -= 1
			if p.hits_left <= 0 or type == "parry":
				p.ticks_left = 0
			else:
				p.cooldown = p.action.projectile.hit_interval
			break
		if volley:
			p.hits_left -= 1
			if p.hits_left <= 0:
				p.ticks_left = 0
			else:
				p.cooldown = p.action.projectile.hit_interval

	_expire_bursts(results)
	_hailstones(results)
	_zone_freezes()
	# A burst a hit adds (a capstone's) goes on the end of the list and is applied by this same loop.
	for r in results:
		var f := fighters[r.attacker]
		var t := fighters[r.target]
		# Party netcode (a guest, owner_soldier_fights): what soldiers do to one another is the host's to decide.
		if owner_net and scripted_monsters and owner_host_fights and f.stats.ai != null and (t.stats.ai != null or r.target == owner_host_target):
			continue
		if r.type == "bones":
			_break_bones(t, r.target, r.attacker)
			continue
		var a: ActionData = r.action
		# A Block that cannot pay for the hit does not hold: the hit lands (Stamina, 2026-12-09).
		if r.type == "parry" and not stamina_free(t) and not ShieldRules.can_block(t, rules.block_stamina_milli(a, BossRules.is_boss(f))):
			r.type = "hit"
			if t.status == FighterState.Status.ACTION and t.action != null and t.action.kind == ActionData.Kind.BLOCK:
				t.status = FighterState.Status.FREE  # the guard drops
				t.clear_action()
		if r.has("projectile"):
			if r.type == "parry" and t.unique_mask & Uniques.bit(Uniques.MIRROR_WALL):
				_mirror(t, r.target, r.projectile, r.attacker, Uniques.value(t.stats, Uniques.MIRROR_WALL, 0))
			elif r.type == "guard" and t.stats.unit != null and t.stats.unit.reflect_percent > 0:
				_mirror(t, r.target, r.projectile, r.attacker, t.stats.unit.reflect_percent)
		# Already defeated by another hit this tick.
		if t.status == FighterState.Status.KO:
			continue
		# Any hit, melee or ranged, wakes a sleeping monster and draws it to the
		# attacker even from outside its aggro range.
		if hostile(t, f):
			t.dormant = false
			t.provoked_by = r.attacker
		# A melee attacker always freezes; the defender only if the attack's
		# poise is enough to make it flinch. A multi-hit projectile move freezes nobody:
		# each hit would hold its user in place for the whole barrage.
		var poise_damage := poise_damage_milli(f, r.poise)
		if not r.melee and a.projectile != null and a.projectile.familiar:
			poise_damage = poise_damage * config.familiar_poise_percent / 100
		# Menace's poise share is not counted twice in threat: add_threat applies it once, to the threat itself.
		var threat_poise := poise_damage
		poise_damage = poise_damage * (100 + weapon_attribute(f, AttributeData.Effect.INCREASE_POISE_DAMAGE)) / 100
		poise_damage = ShieldRules.poise_taken(self, a, t, poise_damage)
		# No flinch: a hit never interrupts by itself. The one stop is a full poise
		# bar, which Stuns the fighter (a boss never, nor one still immune from its
		# last stun, nor one already stunned).
		var breaks: bool = (not BossRules.is_boss(t) and not _standing(t) and t.status != FighterState.Status.HITSTUN
			and stun_frames_of(t) > 0 and t.stun_immunity_ticks <= 0
			and t.poise_milli + poise_damage >= poise_max_of(t) * 1000)
		# Hyperarmor (the Barbarian's unique): its user takes less damage and the
		# bar does not stun it.
		var hyper := hyperarmor_of(t)
		if hyper > 0:
			breaks = false
		# Contact (hit or block) applies the action's buff to the attacker.
		if a.contact_buff:
			apply_buff(f, a.contact_buff)
		if r.melee:
			f.contact = true
			if config.sim_hitstop and not _multi_hit_projectile(a):
				f.hitstop_ticks = maxi(f.hitstop_ticks, a.hitstop)
		elif (r.type != "parry" and f.status == FighterState.Status.ACTION
				and f.action_serial == r.serial):
			f.projectile_contact = true
		if r.type == "guard":
			# A guarding action (a boss's shield wall) takes a cut of the damage,
			# keeps going, never flinches. Seen and heard as a block.
			var cut: int = t.action.guard_cut_percent
			if r.melee and _line_break_ready(f, t):
				# Line Breaker: the hit goes through a shield wall whole.
				cut = 0
				_line_broken(f, r.attacker, t)
			var through := after_defense_milli(r.damage_milli, t) * (100 - cut) / 100
			if through > 0:
				_take_damage(t, through, true)
			var guarded := _event(r)
			guarded["type"] = "block"
			guarded["defense"] = t.action.id
			events.append(guarded)
			_check_ko(t, r.target)
			continue
		if r.type == "parry":
			# The Block rule (2026-12-03): the hit is negated and the attacker's poise
			# takes it (a full bar stuns by the ordinary rule). A blocked projectile
			# just disappears. Nothing else.
			var block_recovery := t.action.recovery if t.action else 0
			if not stamina_free(t):
				t.stamina_milli = maxi(0, t.stamina_milli - ShieldRules.block_cost_milli(t, rules.block_stamina_milli(a, BossRules.is_boss(f))))
			ShieldRules.on_block(self, t)
			t.riposte_ticks = config.riposte_ticks
			_fill_from_block(t, r.damage_milli)
			CrusaderRules.on_block(self, t, r.target)
			var freeze := config.block_hitstop_frames
			if config.sim_hitstop:
				t.hitstop_ticks = maxi(t.hitstop_ticks, freeze)
				if r.melee:
					f.hitstop_ticks = maxi(f.hitstop_ticks, freeze)
			if r.melee:
				_punish_blocked(f, r.poise)
			var parried := _event(r)
			parried["hitstop"] = freeze
			parried["melee"] = r.melee
			parried["defense"] = t.action.id if t.action else &""
			if ShieldRules.keeps_guard(t):
				# A held guard stays up (no blockstun): the next hit is paid for by itself, and it is a Block now, not a tap.
				t.guard_ticks = config.block_tap_ticks + 1
			else:
				t.clear_action()
				t.status = FighterState.Status.BLOCKSTUN
				t.stun_ticks = config.block_stun_frames
				t.parry_immunity_ticks = config.block_stun_frames + block_recovery
			events.append(parried)
			continue
		if r.melee:
			f.hit_landed = true
		# The hit fills the bar; a full bar stuns and empties (a stunned fighter
		# keeps its bar empty, and one still immune does not fill it).
		if t.status == FighterState.Status.HITSTUN or breaks:
			t.poise_milli = 0
		elif hyper == 0 and t.stun_immunity_ticks <= 0:
			t.poise_milli += poise_damage
		t.poise_delay_ticks = config.poise_drain_delay_frames
		# Weapons and stats set the damage (see hit_damage_milli), then armor
		# reduces it.
		var damage_milli := after_defense_milli(r.damage_milli, t) * (100 - hyper) / 100
		# Executioner attributes hit harder against a target under a third of its Health;
		# Riposte attributes for a moment after a parry.
		var more := 0
		if t.health_milli * 100 < t.max_health() * 1000 * config.finisher_health_percent:
			more += attack_attribute(f, a, AttributeData.Effect.INCREASE_FINISHER_DAMAGE) + a.execute_percent
		if f.riposte_ticks > 0:
			more += attack_attribute(f, a, AttributeData.Effect.INCREASE_RIPOSTE_DAMAGE)
		# Executioner (the Barbarian's capstone): a Staggered or Stunned target takes more.
		if a.stagger_bonus_percent > 0 and (is_stunned(t) or (t.status_effect != null and t.status_ticks > 0 and t.status_effect.id == &"staggered")):
			more += a.stagger_bonus_percent
		# Mark (the Ranger's unique): every hostile hit on a marked target hits harder.
		if t.mark_ticks > 0 and hostile(t, f):
			more += t.mark_percent
		# Power: a plain Increase to all the damage the wielder's attacks and Skills deal.
		more += weapon_attribute(f, AttributeData.Effect.INCREASE_DAMAGE)
		more += DruidRules.more_percent(f, t, a, r)
		more += ScholarRules.more_percent(self, f, t, a)
		more += AssassinRules.more_percent(self, f, r.attacker, t, a)
		if f.next_hit_percent > 0 and hostile(t, f):
			more += RangerRules.take_stalk(f)
		more += CrusaderRules.more_percent(f, t, a)
		more += MonkRules.more_percent(f, t)
		more += ClericRules.more_percent(self, f, t, a)
		more += DruidRules.cut_more(self, f, t, a) + CrusaderRules.cut_more(self, f, a)
		more += CutRulesBarbarian.more_percent(self, f, a) + RangerRules.cut_more_percent(self, f, t, a) + CutRulesWizard.more_percent(self, f, a)
		if more > 0:
			damage_milli = damage_milli * (100 + more) / 100
		damage_milli = GladiatorRules.damage(self, f, r.attacker, t, r.target, a, damage_milli)
		damage_milli = SignatureRules.damage(self, f, t, a, damage_milli)
		damage_milli = ShieldRules.damage(self, f, t, a, damage_milli)
		# Barbs attributes: the hit also deals a share of the wearer's Thorns damage.
		var barbs := attack_attribute(f, a, AttributeData.Effect.BARBS)
		if barbs > 0:
			damage_milli += f.stats.armor_attribute(AttributeData.Effect.ADD_THORNS) * 1000 * barbs / 100
		# A buff can add a small lightning strike to weapon attacks and Specials.
		var bonus := f.buff.hit_bonus_damage if f.buff and not a.is_gauge_move else 0
		if bonus > 0:
			damage_milli += damage_after_defense_milli(bonus, t)
		damage_milli = _black_veil(t, f, damage_milli)
		damage_milli = _hold_line(t, f, damage_milli)
		# Headsman: any Grunt falls to the stroke (a player, a boss and a stronger unit do not).
		if a.fells_grunts and hostile(f, t) and t.stats.unit != null and not BossRules.is_boss(t) \
				and t.stats.effective_rank() == FighterStats.Rank.NORMAL:
			damage_milli = maxi(damage_milli, t.health_milli + t.barrier_milli + 1000)
		damage_milli = RangerRules.fell(r, t, a, damage_milli)
		damage_milli = SignatureRules.ward(self, f, t, damage_milli)
		var absorbed := _take_damage(t, damage_milli, true)
		if a.fells_grunts and t.health_milli <= 0 and hostile(f, t) and f.health_milli > 0:
			f.reaper_kills += 1
			if a.kill_heal_percent > 0:
				heal(f, f.max_health() * 1000 * a.kill_heal_percent / 100)
		# Iron (Unbreakable): the wearer stores part of what it takes, to release when the buff ends.
		if t.buff != null and t.buff.absorb_percent > 0 and t.buff.shock_action != null and hostile(t, f):
			t.iron_milli += damage_milli * t.buff.absorb_percent / 100
			t.iron_action = t.buff.shock_action
		# A buff with thorns (a capstone) puts its status on whoever hits the wearer.
		if t.buff != null and t.buff.thorns_status != null and hostile(t, f) and f.health_milli > 0:
			apply_status(f, t.buff.thorns_status)
		if f.stats.has_cut_armor() and hostile(t, f):
			_priest_heal(r.attacker, f, damage_milli)
		if hostile(t, f):
			add_threat(t, r.attacker, threat_of_hit(damage_milli, threat_poise))
			if a.taunt_ticks > 0 and t.health_milli > 0:
				_taunt(t, r.attacker, a.taunt_ticks)
		# Mark of Life: a hit on the mark mends whoever lands it.
		if t.mark_ticks > 0 and t.mark_heal_percent > 0 and hostile(t, f) and f.health_milli > 0:
			heal(f, damage_milli * t.mark_heal_percent / 100)
		_blood_bond(t, f, damage_milli)
		_reduce_stagger(f, damage_milli)
		# Hexed: the damage this fighter deals feeds the Barrier of whoever hexed it.
		if f.hex_ticks > 0 and f.hex_owner >= 0 and f.hex_owner < fighters.size() and hostile(f, t):
			var hexer := fighters[f.hex_owner]
			if hexer.status != FighterState.Status.KO:
				var cap := maxi(hexer.max_barrier(), hexer.stats.unit.ward_max if hexer.stats.unit else 0) * 1000
				hexer.barrier_milli = mini(cap, hexer.barrier_milli + damage_milli * f.hex_percent / 100)
		# Leech attributes: a share of all the damage you deal (Combo, Unique, Skills) comes back as Health.
		var steal := weapon_attribute(f, AttributeData.Effect.LIFESTEAL)
		if steal > 0 and f.status != FighterState.Status.KO:
			heal(f, damage_milli * steal / 100)
		# Combo and Unique damage restores Mana (a share of the damage, the same for everyone: Intelligence adds
		# nothing here); Special and Super damage doesn't. Both fill the Super gauge, of the attacker and (less) of
		# the target; Supers fill nobody's.
		if not a.is_special and not a.is_gauge_move:
			gain_mana(f, _mana_damage_milli(f, a, damage_milli) * config.mana_gain_percent / 100)
		if not a.is_gauge_move:
			_gain_super(f, damage_milli, config.super_gain_milli_per_damage)
			_gain_super(t, damage_milli, config.super_taken_milli_per_damage)
			# Add Super gauge attributes: a percent of a bar for every hit of an attack.
			var surge := weapon_attribute(f, AttributeData.Effect.ADD_SUPER_GAIN)
			if surge > 0 and f.status != FighterState.Status.KO:
				f.super_milli = mini(super_max_milli(f), f.super_milli + surge * config.super_bar_size * 10)
			# Reprisal attributes: being hit fills the target's gauge.
			var reprisal := t.stats.armor_attribute(AttributeData.Effect.ADD_SUPER_WHEN_HIT)
			if reprisal > 0 and t.status != FighterState.Status.KO:
				t.super_milli = mini(super_max_milli(t), t.super_milli + reprisal * config.super_bar_size * 10)
		# Momentum attributes: a hit speeds the attacker up for a moment.
		if attack_attribute(f, a, AttributeData.Effect.INCREASE_MOMENTUM_SPEED) > 0:
			f.momentum_ticks = config.momentum_ticks
		t.parry_immunity_ticks = 0
		var e := _event(r)
		e["damage"] = (damage_milli + 500) / 1000
		e["lightning"] = bonus > 0
		# The view holds the drawn pose for these frames (the sim does not freeze).
		e["hitstop"] = 0 if _multi_hit_projectile(a) else a.hitstop
		e["melee"] = r.melee
		e["barrier"] = (absorbed + 500) / 1000
		# A hit while stunned continues the combo; otherwise one starts.
		t.combo_hits = t.combo_hits + 1 if t.status == FighterState.Status.HITSTUN else 1
		# The only push back from a hit is one that stuns, or lands on a fighter
		# already stunned (it is stopped anyway: this keeps a combo's finisher).
		if a.interrupts and _interrupt(t, r.target) and a.sig_interrupt_refund:
			SignatureRules.refund(f, a.stamina_cost * 1000)
		if breaks:
			_stun(t, r.target)
			_push_hit(t, r, a, f)
		elif is_stunned(t) or (a.shoves and (r.melee or r.has("projectile")) and t.health_milli > 0):
			_push_hit(t, r, a, f)
		events.append(e)
		if hostile(f, t) and t.health_milli > 0:
			BossRules.molt_hit(self, r.target, t)
		if a.mark_percent > 0 and t.health_milli > 0:
			mark(t, a.mark_percent, a.mark_frames, a.mark_heal_percent)
			events.append({"type": "mark", "attacker": r.attacker, "target": r.target})
			MonkRules.on_mark(self, f, r.attacker, t)
		if a.is_special and f.unique_mask & Uniques.bit(Uniques.GRASPING_HANDS) and f.grasp_ticks <= 0 \
				and t.health_milli > 0 and hostile(f, t):
			_grave_circle(f, r.attacker, t)
		if a.hex_frames > 0 and t.health_milli > 0 and hostile(f, t):
			t.hex_ticks = a.hex_frames
			t.hex_owner = r.attacker
			t.hex_percent = a.hex_ward_percent
			events.append({"type": "hex", "attacker": r.attacker, "target": r.target})
		RangerRules.after_hit(self, r, f, t, a)
		SignatureRules.after_hit(self, f, r.attacker, t, a, damage_milli)
		SignatureRules.on_struck(self, f, r.attacker, t, r.target, a, damage_milli)
		ShieldRules.after_hit(self, f, r.attacker, t, a, damage_milli)
		CutRulesBarbarian.after_hit(self, f, t, a, damage_milli)
		CutRulesWizard.after_hit(self, f, t, a)
		ScholarRules.after_hit(self, r.attacker, f, t, a, damage_milli)
		var chill_before := t.status_effect
		var chill_ticks_before := t.status_ticks
		var hit_status: BuffData = r.status if r.has("status") else a.hit_status
		# Kindle: a hit on a target already under this Skill's status also hits the enemies close to it.
		if a.status_burst_percent > 0 and not r.has("no_chain") and hit_status != null and chill_before != null \
				and chill_before.id == hit_status.id and chill_ticks_before > 0 and hostile(f, t):
			_burst_around(results, r, t.pos, config.status_burst_radius_px, a.status_burst_percent)
		if a.chain_jump > 0 and not r.has("no_chain") and hostile(f, t):
			_chain_jump(results, r, t)
		if r.has("projectile") and t.health_milli > 0:
			_projectile_riders(results, r, t)
		if a.splash_count > 0 and not r.has("no_chain") and hostile(f, t):
			_burst_around(results, r, t.pos, config.status_burst_radius_px, a.splash_percent, a.splash_count)
		if f.buff != null and f.buff.burst_percent > 0 and not r.has("no_chain") and hostile(f, t):
			_burst_around(results, r, t.pos, config.status_burst_radius_px, f.buff.burst_percent)
		if a.bleed_mana > 0 and chill_before != null and chill_before.id == &"bleeding" and chill_ticks_before > 0 and hostile(f, t):
			gain_mana(f, a.bleed_mana * 1000)
		if a.carry_count > 0 and r.melee and hostile(f, t) and t.health_milli > 0 and not BossRules.is_boss(t) \
				and f.carried.size() < a.carry_count and not f.carried.has(r.target) and _moving(f):
			f.carried.append(r.target)
		if r.has("push_px") and t.health_milli > 0:
			_push_by(t, r.facing, r.push_px, config.land_burst_push_frames)
		if hit_status and t.health_milli > 0:
			apply_status(t, hit_status, skill_attribute(f, a, AttributeData.Effect.INCREASE_STATUS_DURATION), f.stats.cut_line(GearCuts.CONTROL))
			AssassinRules.cut_after_status(f, t, hit_status)
		elif f.stats.touch_status() and t.health_milli > 0 and t.status_ticks <= 0:
			apply_status(t, f.stats.touch_status())
		DruidRules.spread(self, f, t, a, hit_status, chill_before != null and hit_status != null
			and chill_before.id == hit_status.id and chill_ticks_before > 0)
		DruidRules.after_hit(self, f, r.attacker, t, r.target, a, damage_milli, r)
		CrusaderRules.after_hit(self, f, r.attacker, t, r.target, a, damage_milli, r)
		GladiatorRules.after_hit(self, f, r.attacker, t, r.target, a, damage_milli, r, results)
		AssassinRules.after_hit(self, f, r.attacker, t, r.target, a, damage_milli, r)
		MonkRules.after_hit(self, f, r.attacker, t, r.target, a, damage_milli, r)
		# Rending, Venom, Cinder and Frost attributes: a chance to put a status on the target.
		if t.health_milli > 0:
			for k in STATUS_ATTRIBUTES.size():
				var chance := attack_attribute(f, a, STATUS_ATTRIBUTES[k][0])
				if chance > 0 and roll_percent() < chance:
					apply_status(t, STATUS_ATTRIBUTES[k][1])
		if f.stats.unit != null and f.stats.unit.heat_max > 0 and hostile(f, t) \
				and not BossRules.is_vent(f.stats.unit, a):
			f.boss_heat = mini(f.stats.unit.heat_max, f.boss_heat + BossRules.heat_per_hit(f))
		if f.stats.unit != null and f.stats.unit.chill_freezes and hostile(f, t) and t.health_milli > 0:
			_chill_stack(t, chill_before, chill_ticks_before)
		if f.unique_mask & Uniques.bit(Uniques.FREEZE) and hostile(f, t) and t.health_milli > 0:
			_freeze_step(f, r.attacker, t, a, chill_before, chill_ticks_before)
		if f.unique_mask & (Uniques.bit(Uniques.HEAT) | Uniques.bit(Uniques.HOOK)) and hostile(f, t) and t.health_milli > 0:
			_heat_and_hook(f, r.attacker, t, a)
		if hostile(f, t) and t.health_milli > 0:
			_skyfall_if_armed(f, r.attacker, t, a)
			if f.unique_mask & DRAGONKIN_UNIQUES:
				_dragonkin_uniques(f, r.attacker, t, a)
		if f.unique_mask & Uniques.bit(Uniques.BLOOD_BOND) and hostile(f, t):
			f.bond_target = r.target
		if f.unique_mask & BARROW_UNIQUES and hostile(f, t) and t.health_milli > 0:
			_barrow_uniques(f, r.attacker, t, a)
		if f.unique_mask & Uniques.bit(Uniques.COLLECT) and hostile(f, t) and t.health_milli > 0 and not a.is_special:
			_collect(f, r.attacker, t, a)
		if f.unique_mask & DEMON_FIELD_UNIQUES and hostile(f, t) and t.health_milli > 0:
			_demon_field_uniques(f, r.attacker, t, a)
		if t.unique_mask & DEMON_FIELD_UNIQUES and hostile(f, t):
			_demon_field_wearer_hit(f, t, a, r.melee)
		if hostile(f, t) and t.health_milli > 0:
			UniqueRules.on_hit(self, f, r.attacker, t, a)
		if t.unique_mask & (Uniques.bit(Uniques.REGROWTH) | Uniques.bit(Uniques.SLICK)) and hostile(f, t):
			_troll_wearer_hit(f, t, a, r.melee)
		if t.unique_mask & Uniques.bit(Uniques.HEAT) and hostile(f, t):
			t.heat = t.heat * (100 - Uniques.value(t.stats, Uniques.HEAT, 3)) / 100
		# Thorns attributes: whoever hits the wearer in melee takes the Thorns damage.
		if r.melee and f != t and f.status != FighterState.Status.KO:
			var thorns := t.stats.armor_attribute(AttributeData.Effect.ADD_THORNS)
			if thorns > 0:
				_take_damage(f, thorns * 1000)
				events.append({"type": "thorns", "attacker": r.attacker, "target": r.target, "damage": thorns})
				_check_ko(f, r.attacker)
		_poison_left = t.status_ticks if t.status_effect != null and t.status_effect.id == &"poisoned" else 0
		_check_ko(t, r.target)
		if f.unique_mask & Uniques.bit(Uniques.BLOODRAGE) and not a.is_special and hostile(f, t) \
				and f.health_milli * 100 < f.max_health() * 1000 * 30 and f.status != FighterState.Status.KO:
			f.health_milli = mini(f.max_health() * 1000, f.health_milli + f.max_health() * 10 * Uniques.value(f.stats, Uniques.BLOODRAGE, 2))
		if t.status == FighterState.Status.KO and f.unique_mask != 0 and hostile(f, t):
			_unique_kill(f, r.attacker, t, int(r.get("chain", 0)))


# --- Boss uniques (docs/design/boss-uniques.md) ---

const RALLY_BUFF: BuffData = preload("res://data/uniques/rally_buff.tres")
const BOMB_ACTION: ActionData = preload("res://data/uniques/bombardment_bomb.tres")


## Wearer `f` (fighter `index`) just defeated `t`: Crown of Nails counts the kill, Helm of
## Bombardment leaves a bomb where it fell (`chain` bombs deep).
func _unique_kill(f: FighterState, index: int, t: FighterState, chain: int) -> void:
	if f.unique_mask & Uniques.bit(Uniques.FEAST) and f.status != FighterState.Status.KO:
		# Hakka's Feast: the fallen feeds the wearer's Barrier (up to a share of the wearer's Health).
		var cap := f.max_health() * 10 * Uniques.value(f.stats, Uniques.FEAST, 1)
		f.barrier_milli = mini(maxi(cap, f.barrier_milli), f.barrier_milli + t.max_health() * 10 * Uniques.value(f.stats, Uniques.FEAST, 0))
		events.append({"type": "feast", "attacker": index, "pos": f.pos})
	if f.unique_mask & Uniques.bit(Uniques.CAVE_IN):
		_cave_in(f, index, t)
	if f.unique_mask & Uniques.bit(Uniques.PLAGUE) and _poison_left > 0:
		_plague(f, index, t)
	if f.unique_mask & Uniques.bit(Uniques.RAISE_FALLEN) and t.thrall_ticks == 0:
		_raise_thrall(f, index, t)
	if f.unique_mask & Uniques.bit(Uniques.RALLY):
		var kills := Uniques.value(f.stats, Uniques.RALLY, 0)
		f.rally_kills = f.rally_kills + 1 if f.rally_ticks > 0 else 1
		f.rally_ticks = Uniques.value(f.stats, Uniques.RALLY, 1) * TICKS_PER_SECOND
		if f.rally_kills >= kills:
			f.rally_kills = 0
			f.rally_ticks = 0
			var reach := Uniques.value(f.stats, Uniques.RALLY, 2) * UNITS_PER_PX
			for j in fighters.size():
				var ally := fighters[j]
				if ally.status == FighterState.Status.KO or ally.lies_dead() or ally.stats.team != f.stats.team:
					continue
				var d := ally.pos - f.pos
				if d.x * d.x + d.y * d.y <= reach * reach:
					apply_buff(ally, RALLY_BUFF)
			events.append({"type": "rally", "target": index})
	if f.unique_mask & Uniques.bit(Uniques.BOMBARDMENT) and chain < Uniques.value(f.stats, Uniques.BOMBARDMENT, 1):
		var w := weapon_of(f)
		var p := ProjectileState.new()
		p.owner = index
		p.action = BOMB_ACTION
		p.action_serial = -1
		p.facing = f.facing
		p.poise = 1
		p.damage_milli = hit_damage_milli(f, w.light_attack, false) * Uniques.value(f.stats, Uniques.BOMBARDMENT, 0) / 100
		p.ticks_left = Uniques.value(f.stats, Uniques.BOMBARDMENT, 2)
		p.hits_left = BOMB_ACTION.projectile.max_hits
		p.pos = t.pos
		p.chain = chain + 1
		projectiles.append(p)
		events.append({"type": "bomb_dropped", "owner": index, "pos": p.pos})


const EMBER_PATCH: ActionData = preload("res://data/uniques/ember_patch.tres")


## Zone capstones (bundle B2): hits a capstone adds go on `results` and are applied by the ordinary hit code.

## Hits `r`'s attacker's `percent` of `r`'s damage on every enemy within `radius_px` of `at`, bar `r`'s own target
## (Kindle). The hits carry no_chain: they burst nothing further.
func _burst_around(results: Array[Dictionary], r: Dictionary, at: Vector2i, radius_px: int, percent: int, limit := 0) -> void:
	var shooter := fighters[r.attacker]
	var order: Array[int] = []
	for j in fighters.size():
		var t := fighters[j]
		if j == r.attacker or j == r.target or t.lies_dead() or t.stats.replica or not can_strike(shooter, t):
			continue
		var d := t.pos - at
		var reach := (radius_px + t.stats.radius()) * UNITS_PER_PX
		if d.x * d.x + d.y * d.y > reach * reach or t.is_bones() or t.is_tombstone():
			continue
		order.append(j)
	if limit > 0:
		# The nearest `limit` of them (a tie goes to the lower index).
		order.sort_custom(func(x: int, y: int) -> bool:
			var dx := fighters[x].pos - at
			var dy := fighters[y].pos - at
			var ax := dx.x * dx.x + dx.y * dx.y
			var ay := dy.x * dy.x + dy.y * dy.y
			return ax < ay or (ax == ay and x < y))
		order = order.slice(0, limit)
	for j in order:
		var t := fighters[j]
		var d := t.pos - at
		if t.is_invulnerable() or t.airborne_ticks > 0:
			events.append({"type": "evade", "attacker": r.attacker, "target": j})
			continue
		var away := Facing.from_offset(d.x, d.y)
		var hit := {"type": _defense_type(t, at), "attacker": r.attacker, "target": j, "action": r.action,
			"poise": r.poise, "facing": away if away != Facing.NONE else r.facing, "melee": false,
			"damage_milli": r.damage_milli * percent / 100, "serial": r.get("serial", -1), "no_chain": true}
		if r.has("status"):
			hit["status"] = r.status
		results.append(hit)


## Landing burst (ActionData.land_burst_percent): the tick a Skill's movement ends it hits everyone near the user and
## knocks them back (a boss is never moved: _push_by).
func _land_bursts(results: Array[Dictionary]) -> void:
	for i in fighters.size():
		var f := fighters[i]
		var a := f.action
		if (f.stats.replica or f.status != FighterState.Status.ACTION or a == null or a.land_burst_percent <= 0
				or a.move_frames <= 0 or f.hitstop_ticks > 0 or f.land_serial == f.action_serial
				or f.action_tick < a.move_start + a.move_frames):
			continue
		f.land_serial = f.action_serial
		var base := a.trail_action if a.damage <= 0 and a.trail_action != null and a.trail_action.damage > 0 else a
		var damage_milli := hit_damage_milli(f, base, false) * a.land_burst_percent / 100
		events.append({"type": "burst", "owner": i, "pos": f.pos, "radius": config.land_burst_radius_px, "action": a.id})
		for j in fighters.size():
			var t := fighters[j]
			if j == i or t.lies_dead() or t.stats.replica or not can_strike(f, t):
				continue
			var d := t.pos - f.pos
			var reach := (config.land_burst_radius_px + t.stats.radius()) * UNITS_PER_PX
			if d.x * d.x + d.y * d.y > reach * reach or t.is_bones() or t.is_tombstone():
				continue
			if t.is_invulnerable() or t.airborne_ticks > 0:
				events.append({"type": "evade", "attacker": i, "target": j})
				continue
			var away := Facing.from_offset(d.x, d.y)
			results.append({"type": _defense_type(t, f.pos), "attacker": i, "target": j, "action": a, "poise": int(a.poise),
				"facing": away if away != Facing.NONE else f.facing, "melee": false, "damage_milli": damage_milli,
				"serial": f.action_serial, "no_chain": true, "push_px": config.land_burst_push_px})


## Iron's shock (BuffData.absorb_percent): when the buff that stored damage ends (or is replaced) its wearer releases it as
## an area hit of `iron_action` around itself for the stored damage.
func _iron_shocks(results: Array[Dictionary]) -> void:
	for i in fighters.size():
		var f := fighters[i]
		if f.iron_milli <= 0 or f.stats.replica:
			continue
		var holding := f.buff != null and f.buff.shock_action != null and f.buff_ticks > 1
		if holding and f.status != FighterState.Status.KO:
			continue
		var a := f.iron_action
		var stored := f.iron_milli
		f.iron_milli = 0
		f.iron_action = null
		if a == null or f.status == FighterState.Status.KO:
			continue
		events.append({"type": "burst", "owner": i, "pos": f.pos, "radius": a.area_radius, "action": a.id})
		for j in fighters.size():
			var t := fighters[j]
			if j == i or t.lies_dead() or t.stats.replica or not can_strike(f, t):
				continue
			var d := t.pos - f.pos
			var reach := (a.area_radius + t.stats.radius()) * UNITS_PER_PX
			if d.x * d.x + d.y * d.y > reach * reach or t.is_bones() or t.is_tombstone():
				continue
			if t.is_invulnerable() or t.airborne_ticks > 0:
				events.append({"type": "evade", "attacker": i, "target": j})
				continue
			var away := Facing.from_offset(d.x, d.y)
			results.append({"type": _defense_type(t, f.pos), "attacker": i, "target": j, "action": a, "poise": int(a.poise),
				"facing": away if away != Facing.NONE else f.facing, "melee": false, "damage_milli": stored,
				"serial": -1, "no_chain": true})


## Heartbeat (ActionData.pulses): the beats a Skill still owes its user, each healing and hitting around the user
## for `pulse_percent` of the Skill, every `pulse_interval` ticks, even after the action is over.
func _pulse_beats(results: Array[Dictionary]) -> void:
	for i in fighters.size():
		var f := fighters[i]
		if f.pulse_left <= 0 or f.stats.replica:
			continue
		var a := f.pulse_action
		if a == null or f.lies_dead() or f.status == FighterState.Status.KO:
			f.pulse_left = 0
			continue
		f.pulse_ticks -= 1
		if f.pulse_ticks > 0:
			continue
		f.pulse_left -= 1
		f.pulse_ticks = maxi(1, a.pulse_interval)
		if a.heal > 0:
			_cast_heal(i, f, a.pulse_percent, a)
		var damage_milli := hit_damage_milli(f, a, false) * a.pulse_percent / 100
		if damage_milli <= 0:
			continue
		events.append({"type": "burst", "owner": i, "pos": f.pos, "radius": a.area_radius, "action": a.id})
		for j in fighters.size():
			var t := fighters[j]
			if j == i or t.lies_dead() or t.stats.replica or not can_strike(f, t):
				continue
			var d := t.pos - f.pos
			var reach := (a.area_radius + t.stats.radius()) * UNITS_PER_PX
			if d.x * d.x + d.y * d.y > reach * reach or t.is_bones() or t.is_tombstone():
				continue
			if t.is_invulnerable() or t.airborne_ticks > 0:
				events.append({"type": "evade", "attacker": i, "target": j})
				continue
			var away := Facing.from_offset(d.x, d.y)
			results.append({"type": _defense_type(t, f.pos), "attacker": i, "target": j, "action": a, "poise": int(a.poise),
				"facing": away if away != Facing.NONE else f.facing, "melee": false, "damage_milli": damage_milli,
				"serial": -1, "no_chain": true})


## Wizard capstones (docs/content/skill-tree-capstones-spec.md, "Wizard"). Hits they add go on `results`.

## What happens when a Wizard Skill starts (a start burst, a Mirror's image) and when its movement ends (a companion,
## a ring of rubble); once per action.
func _wizard_effects(results: Array[Dictionary]) -> void:
	for i in fighters.size():
		var f := fighters[i]
		var a := f.action
		if f.stats.replica or f.status != FighterState.Status.ACTION or a == null or f.hitstop_ticks > 0:
			continue
		if f.start_serial != f.action_serial and (a.start_burst_percent > 0 or a.mirror_ticks > 0):
			f.start_serial = f.action_serial
			if a.mirror_ticks > 0:
				f.decoy_ticks = a.mirror_ticks
				f.decoy_pos = f.pos
				events.append({"type": "mirror", "owner": i, "pos": f.pos})
			if a.start_burst_percent > 0:
				_area_hit(results, i, f, f.pos, config.land_burst_radius_px, a, a.start_burst_percent)
		if f.end_serial != f.action_serial and (a.companion_at_end or a.ring_px > 0) and a.move_frames > 0 \
				and f.action_tick >= a.move_start + a.move_frames:
			f.end_serial = f.action_serial
			if a.companion != null and a.companion_at_end:
				_spawn_tile(i, f, a.companion, f.pos)
			if a.ring_px > 0:
				_rubble_ring(f.pos, a.ring_px, a.ring_seconds)


## A hit of `percent` of `a`'s damage on every enemy within `radius_px` of `at` for fighter `i`.
func _area_hit(results: Array[Dictionary], i: int, f: FighterState, at: Vector2i, radius_px: int, a: ActionData, percent: int) -> void:
	var base := a.trail_action if a.damage <= 0 and a.trail_action != null and a.trail_action.damage > 0 else a
	var damage_milli := hit_damage_milli(f, base, false) * percent / 100
	events.append({"type": "burst", "owner": i, "pos": at, "radius": radius_px, "action": a.id})
	for j in fighters.size():
		var t := fighters[j]
		if j == i or t.lies_dead() or t.stats.replica or not can_strike(f, t):
			continue
		var d := t.pos - at
		var reach := (radius_px + t.stats.radius()) * UNITS_PER_PX
		if d.x * d.x + d.y * d.y > reach * reach or t.is_bones() or t.is_tombstone():
			continue
		if t.is_invulnerable() or t.airborne_ticks > 0:
			events.append({"type": "evade", "attacker": i, "target": j})
			continue
		var away := Facing.from_offset(d.x, d.y)
		results.append({"type": _defense_type(t, at), "attacker": i, "target": j, "action": a, "poise": int(a.poise),
			"facing": away if away != Facing.NONE else f.facing, "melee": false, "damage_milli": damage_milli,
			"serial": f.action_serial, "no_chain": true})


## A ring of rubble `width_px` wide round `at`, standing `seconds`: bodies cannot cross it (a boss too, as at any wall).
func _rubble_ring(at: Vector2i, width_px: int, seconds: int) -> void:
	var heaps := config.ring_heaps
	var centre := at / UNITS_PER_PX
	var size := maxi(8, width_px * 3 / heaps)
	for k in heaps:
		var o := orbit_offset(k * ORBIT_STEPS / heaps, width_px / 2)
		var c := centre + o / UNITS_PER_PX
		add_rubble(Rect2i(c.x - size / 2, c.y - size / 2, size, size), seconds * TICKS_PER_SECOND, heaps * 2)


## A tile action's projectile (a familiar, a zone) made where `at` is, for fighter `i`; its orbiters start round `at`.
func _spawn_tile(i: int, f: FighterState, tile: ActionData, at: Vector2i) -> void:
	var data := tile.projectile
	var p := ProjectileState.new()
	p.owner = i
	p.action = tile
	p.action_serial = -1
	p.facing = f.facing
	p.poise = int(tile.poise)
	p.damage_milli = hit_damage_milli(f, tile, false)
	p.ticks_left = data.lifetime
	AssassinRules.cut_shade(f, data, p)
	p.hits_left = data.max_hits
	p.pos = at
	if data.motion != ProjectileData.Motion.STRAIGHT:
		var before := projectiles.size()
		var from := f.pos
		_launch_orbiters(p, f)
		for k in range(before, projectiles.size()):
			projectiles[k].pos += at - from
		if data.familiar:
			_dismiss_old_familiars(i, data.orbit_count)
	else:
		projectiles.append(p)


## Zones laid in a line from the user along its aim (ActionData.line_zone).
func _lay_line_zones(i: int, f: FighterState) -> void:
	var a := f.action
	var heading: Vector2i = Facing.VECTORS[f.facing]
	if f.aim_dir != Vector2i.ZERO and aim_assisted(f, a):
		heading = f.aim_dir
	for k in range(1, a.line_zone_count + 1):
		var at := f.pos + heading * (a.line_zone_spacing * k * UNITS_PER_PX) / Facing.SCALE
		_spawn_tile(i, f, a.line_zone, at)


## A second shot `twin_px` to the side of `p` (Twin Cast).
func _twin_of(p: ProjectileState, a: ActionData) -> ProjectileState:
	var q := _copy_shot(p)
	var heading := projectile_heading(p)
	q.pos = p.pos + Vector2i(-heading.y, heading.x) * (a.twin_px * UNITS_PER_PX) / Facing.SCALE
	q.damage_milli = p.damage_milli * a.twin_percent / 100
	return q


## Owl Parliament's carried spell: each familiar of the user casts `p` again from where it flies, once.
func _carry_on(i: int, f: FighterState, p: ProjectileState) -> void:
	f.carry_ticks = 0
	for owl in projectiles.duplicate():
		if owl.owner != i or not owl.action.projectile.familiar or owl.ticks_left <= 1 or owl.action == f.action:
			continue
		var q := _copy_shot(p)
		q.pos = owl.pos
		q.damage_milli = p.damage_milli / 2
		projectiles.append(q)


## Whether a Skill burns (it, or what it leaves behind, puts Burning).
func _burns(a: ActionData) -> bool:
	if a.hit_status != null and a.hit_status.id == &"burning":
		return true
	return a.trail_action != null and a.trail_action.hit_status != null and a.trail_action.hit_status.id == &"burning"


## Fire Carpet's relight: the zones of the user that can be lit again are filled again.
func _relight(i: int) -> void:
	for p in projectiles:
		if p.owner == i and p.action.projectile.relightable and p.ticks_left > 0:
			p.ticks_left = p.action.projectile.lifetime
			p.hits_left = p.action.projectile.max_hits
			p.struck.clear()
			p.cooldown = 0


## A zone that drifts (ProjectileData.drift) toward the nearest enemy in its seek range.
func _drift(p: ProjectileState) -> void:
	if p.cooldown > 0:
		p.cooldown -= 1
	var prey := _seek_prey(p)
	if prey == null:
		return
	var step := _units_per_tick(p.action.projectile.drift)
	var d := prey.pos - p.pos
	if d.x * d.x + d.y * d.y <= step * step:
		return
	p.dir = unit_toward(p.pos, prey.pos)
	p.pos += p.dir * step / Facing.SCALE


## Forked Lightning: after a hit, `chain_jump` more enemies in turn, each the nearest within SimConfig.chain_jump_px of the
## last, each `chain_falloff` percent weaker.
func _chain_jump(results: Array[Dictionary], r: Dictionary, first: FighterState) -> void:
	var shooter := fighters[r.attacker]
	var a: ActionData = r.action
	var from := first.pos
	var done: Array[int] = [r.target]
	var milli: int = r.damage_milli
	for _k in a.chain_jump:
		var best := -1
		var best_d := 0
		for j in fighters.size():
			var t := fighters[j]
			if j == r.attacker or done.has(j) or t.lies_dead() or t.stats.replica or not can_strike(shooter, t) \
					or t.is_bones() or t.is_tombstone():
				continue
			var d := t.pos - from
			var d2 := d.x * d.x + d.y * d.y
			var reach := (config.chain_jump_px + t.stats.radius()) * UNITS_PER_PX
			if d2 > reach * reach or (best >= 0 and d2 >= best_d):
				continue
			best = j
			best_d = d2
		if best < 0:
			return
		done.append(best)
		var t := fighters[best]
		milli = milli * (100 - a.chain_falloff) / 100
		events.append({"type": "chain_jump", "attacker": r.attacker, "from": from, "to": t.pos})
		var away := Facing.from_offset(t.pos.x - from.x, t.pos.y - from.y)
		from = t.pos
		if t.is_invulnerable() or t.airborne_ticks > 0:
			continue
		var hit := {"type": _defense_type(t, from), "attacker": r.attacker, "target": best, "action": a, "poise": r.poise,
			"facing": away if away != Facing.NONE else r.facing, "melee": false, "damage_milli": milli,
			"serial": r.get("serial", -1), "no_chain": true}
		if r.has("status"):
			hit["status"] = r.status
		results.append(hit)


## What a projectile's hit adds: Event Horizon's core (a status on whoever is near the centre) and Prism's split
## (two thinner beams off the target).
func _projectile_riders(results: Array[Dictionary], r: Dictionary, t: FighterState) -> void:
	var p: ProjectileState = r.projectile
	var data := p.action.projectile
	if data.core_status != null and data.core_radius > 0:
		var d := t.pos - p.pos
		if d.x * d.x + d.y * d.y <= data.core_radius * data.core_radius * UNITS_PER_PX * UNITS_PER_PX:
			apply_status(t, data.core_status)
	if p.action.split_percent > 0 and not p.child and not r.has("no_chain"):
		var base := projectile_heading(p)
		for way in [1, -1]:
			var q := _copy_shot(p)
			q.child = true
			q.pos = t.pos
			var dir := _turned(_turned(base, way), way)
			q.dir = dir
			q.facing = Facing.from_offset(dir.x, dir.y)
			q.damage_milli = p.damage_milli * p.action.split_percent / 100
			q.ignored = [r.target]
			q.hits_left = 1
			projectiles.append(q)


## Blizzard: `freeze_after` ticks after landing the zone puts its freeze status (Rooted) on every enemy inside it, once.
func _zone_freezes() -> void:
	for p in projectiles:
		var data := p.action.projectile
		if data.freeze_status == null or p.freeze_done or data.freeze_after <= 0 or data.lifetime - p.ticks_left < data.freeze_after:
			continue
		var shooter := fighters[p.owner]
		if shooter.stats.replica:
			continue
		p.freeze_done = true
		for j in fighters.size():
			var t := fighters[j]
			if j == p.owner or t.lies_dead() or t.stats.replica or not can_strike(shooter, t) or t.is_bones() or t.is_tombstone():
				continue
			if projectile_touches(p, t):
				apply_status(t, data.freeze_status)
				events.append({"type": "freeze", "attacker": p.owner, "target": j})


## Hailstones: while a zone with `hail_percent` stands, every `hail_interval` ticks a stone falls on a random enemy inside it.
func _hailstones(results: Array[Dictionary]) -> void:
	for p in projectiles:
		var a := p.action
		if a.hail_percent <= 0 or fighters[p.owner].stats.replica:
			continue
		var age := a.projectile.lifetime - p.ticks_left
		if age <= 0 or age % maxi(1, a.hail_interval) != 0:
			continue
		var inside: Array[int] = []
		for j in fighters.size():
			var t := fighters[j]
			if j != p.owner and not t.lies_dead() and not t.stats.replica and can_strike(fighters[p.owner], t) \
					and not t.is_bones() and not t.is_tombstone() and projectile_touches(p, t):
				inside.append(j)
		if inside.is_empty():
			continue
		var target := inside[roll_range(0, inside.size() - 1)]
		var shooter := fighters[p.owner]
		var at := fighters[target].pos
		events.append({"type": "burst", "owner": p.owner, "pos": at, "radius": a.hail_radius, "action": a.id})
		for j in fighters.size():
			var t := fighters[j]
			if j == p.owner or t.lies_dead() or t.stats.replica or not can_strike(shooter, t) or t.is_bones() or t.is_tombstone():
				continue
			var d := t.pos - at
			var reach := (a.hail_radius + t.stats.radius()) * UNITS_PER_PX
			if d.x * d.x + d.y * d.y > reach * reach or t.is_invulnerable() or t.airborne_ticks > 0:
				continue
			var away := Facing.from_offset(d.x, d.y)
			results.append({"type": _defense_type(t, at), "attacker": p.owner, "target": j, "action": a, "poise": p.poise,
				"facing": away if away != Facing.NONE else p.facing, "melee": false,
				"damage_milli": p.damage_milli * a.hail_percent / 100, "serial": p.action_serial, "no_chain": true})


## Final Verdict (ActionData.expire_burst_percent): a planted zone on its last tick bursts over its radius.
func _expire_bursts(results: Array[Dictionary]) -> void:
	for p in projectiles:
		var a := p.action
		if a.expire_burst_percent <= 0 or p.burst_done or p.ticks_left > 1 or fighters[p.owner].stats.replica:
			continue
		p.burst_done = true
		var radius := a.end_burst_radius if a.end_burst_radius > 0 else a.projectile.radius
		events.append({"type": "burst", "owner": p.owner, "pos": p.pos, "radius": radius, "action": a.id})
		var shooter := fighters[p.owner]
		for j in fighters.size():
			var t := fighters[j]
			if j == p.owner or t.lies_dead() or t.stats.replica or not can_strike(shooter, t):
				continue
			var d := t.pos - p.pos
			var reach := (radius + t.stats.radius()) * UNITS_PER_PX
			if d.x * d.x + d.y * d.y > reach * reach or t.is_bones() or t.is_tombstone():
				continue
			if t.is_invulnerable() or t.airborne_ticks > 0:
				events.append({"type": "evade", "attacker": p.owner, "target": j})
				continue
			var away := Facing.from_offset(d.x, d.y)
			var hit := {"type": _defense_type(t, p.pos), "attacker": p.owner, "target": j, "action": a, "poise": p.poise,
				"facing": away if away != Facing.NONE else p.facing, "melee": false,
				"damage_milli": p.damage_milli * a.expire_burst_percent / 100, "serial": p.action_serial, "no_chain": true}
			if a.expire_status != null:
				hit["status"] = a.expire_status
			results.append(hit)


## Beacon and its kin (ActionData.ally_heal_percent): allies a projectile touches are healed once each.
func _mend_by_shots() -> void:
	for p in projectiles:
		var a := p.action
		if a.ally_heal_percent > 0 and p.damage_milli > 0 and a.projectile.burst_radius <= 0:
			_mend_near(p, a.projectile.radius)


## Heals the allies (not the shooter) within `radius_px` of projectile `p` that it has not healed yet, for the
## capstone's percent of its damage number, through the ordinary heal path.
func _mend_near(p: ProjectileState, radius_px: int) -> void:
	var shooter := fighters[p.owner]
	if shooter.stats.replica:
		return
	var amount := p.damage_milli * p.action.ally_heal_percent / 100
	for j in fighters.size():
		var t := fighters[j]
		if j == p.owner or p.healed.has(j) or _unhealable(shooter, t):
			continue
		var d := t.pos - p.pos
		var reach := (radius_px + t.stats.radius()) * UNITS_PER_PX
		if d.x * d.x + d.y * d.y > reach * reach:
			continue
		p.healed.append(j)
		var healed := _mend(shooter, t, amount)
		add_heal_threat(p.owner, healed)
		events.append({"type": "heal", "target": j, "amount": (healed + 500) / 1000, "healer": p.owner, "action": p.action.id})


## Barbarian capstones: ground tiles in lines (ActionData.line_tile): `line_count` planted zones `line_spacing` px apart
## along each of the `line_dirs` ways from `f` (fighter `i`), laid once when the action's active frames begin.
func _lay_lines(i: int, f: FighterState) -> void:
	var a := f.action
	var tile := a.line_tile
	var ways: Array[int] = []
	match a.line_dirs:
		1: ways = [0]
		2: ways = [0, 4]
		3: ways = [0, 2, 6]
		4: ways = [0, 2, 4, 6]
		5: ways = [7, 0, 1]
		6: ways = [2, 6]
		_: ways = [0, 1, 2, 3, 4, 5, 6, 7]
	for way in ways:
		var dir: Vector2i = Facing.VECTORS[posmod(f.facing + way, Facing.VECTORS.size())]
		for k in a.line_count:
			var p := ProjectileState.new()
			p.owner = i
			p.action = tile
			p.action_serial = -1
			p.facing = posmod(f.facing + way, Facing.VECTORS.size())
			p.poise = tile.poise
			p.damage_milli = hit_damage_milli(f, tile, false)
			p.ticks_left = tile.projectile.lifetime
			p.hits_left = tile.projectile.max_hits
			p.pos = (f.pos + dir * ((k + 1) * a.line_spacing * UNITS_PER_PX) / Facing.SCALE
				+ Facing.VECTORS[f.facing] * (a.line_offset_px * UNITS_PER_PX) / Facing.SCALE)
			projectiles.append(p)


## A rift (ActionData.rift_px): a slab of stone ahead of `f` along the axis its facing points most along, or (rift_ring) four
## slabs round it. Nobody crosses them for `rift_ticks` (CombatSim.ice_walls).
func _raise_rift(f: FighterState) -> void:
	var a := f.action
	var w := config.rift_width_px
	var at := f.pos / UNITS_PER_PX
	if a.rift_ring:
		var r := a.rift_px
		add_ice_wall(Rect2i(at.x - r - w / 2, at.y - r - w / 2, 2 * r + w, w), a.rift_ticks)
		add_ice_wall(Rect2i(at.x - r - w / 2, at.y + r - w / 2, 2 * r + w, w), a.rift_ticks)
		add_ice_wall(Rect2i(at.x - r - w / 2, at.y - r - w / 2, w, 2 * r + w), a.rift_ticks)
		add_ice_wall(Rect2i(at.x + r - w / 2, at.y - r - w / 2, w, 2 * r + w), a.rift_ticks)
		return
	var v: Vector2i = Facing.VECTORS[f.facing]
	if absi(v.x) >= absi(v.y):
		var x0 := at.x + 40 if v.x >= 0 else at.x - 40 - a.rift_px
		add_ice_wall(Rect2i(x0, at.y - w / 2, a.rift_px, w), a.rift_ticks)
	else:
		var y0 := at.y + 40 if v.y >= 0 else at.y - 40 - a.rift_px
		add_ice_wall(Rect2i(at.x - w / 2, y0, w, a.rift_px), a.rift_ticks)


## Whether `f` is inside the movement frames of its action.
func _moving(f: FighterState) -> bool:
	if f.status != FighterState.Status.ACTION or f.action.move_frames <= 0:
		return false
	var k := f.action_tick - f.action.move_start
	return k >= 0 and k < f.action.move_frames


## Carry (ActionData.carry_count): the fighters `f` carries ride in front of it while its movement lasts; when the
## movement ends (or the action is cut short) they are thrown `carry_throw_px` ahead and put in `carry_status`.
## A boss is never carried or thrown (it is never registered).
func _carry_step() -> void:
	for f in fighters:
		if f.carried.is_empty():
			continue
		var ongoing := f.status == FighterState.Status.ACTION and f.action.carry_count > 0 and _moving(f)
		for j in f.carried:
			var t := fighters[j]
			if t.lies_dead() or t.status == FighterState.Status.KO:
				continue
			if ongoing:
				var ahead: Vector2i = Facing.VECTORS[f.facing]
				var side := Vector2i(-ahead.y, ahead.x)
				# Several riders sit side by side across the horns.
				var rider := f.carried.find(j)
				var slot := ((rider + 1) / 2) * (1 if rider % 2 == 0 else -1)
				t.pos = (f.pos + ahead * ((f.stats.radius() + t.stats.radius()) * UNITS_PER_PX) / Facing.SCALE
					+ side * (slot * t.stats.radius() * 2 * UNITS_PER_PX) / Facing.SCALE)
				t.push_frames = 0
			elif f.status == FighterState.Status.ACTION and f.action.carry_throw_px > 0:
				_push_by(t, f.facing, f.action.carry_throw_px, config.land_burst_push_frames)
				if f.action.carry_status != null:
					apply_status(t, f.action.carry_status)
		if not ongoing:
			f.carried.clear()


## Leap to an ally (ActionData.leap_ally_px): on the movement's first frame the nearest living ally within reach
## becomes the destination; the movement is as long as the way to them (never longer than `distance`). `distance` when
## there is no ally.
func _leap_distance(f: FighterState, a: ActionData, first_frame: bool, distance: int) -> int:
	if first_frame:
		f.leap_px = 0
		var best: FighterState = null
		var best_gap := 0
		for t in fighters:
			if t == f or _unhealable(f, t):
				continue
			var gap := gap_px(f, t) + f.stats.radius() + t.stats.radius()
			if gap > a.leap_ally_px or (best != null and gap >= best_gap):
				continue
			best = t
			best_gap = gap
		if best != null:
			f.leap_px = mini(distance, best_gap)
			f.aim_serial = f.action_serial
			f.aim_dir = unit_toward(f.pos, best.pos)
	return f.leap_px if f.leap_px > 0 else distance


## A trap that lies where a planted projectile ended (ActionData.trap_at_end): `p` is the projectile whose time ran out.
func _plant_trap_at_end(p: ProjectileState) -> void:
	var owner := fighters[p.owner]
	var tile := p.action.after_zone
	# the tile is laid from the owner's side whatever it is doing: the Skill sits on the tile, the damage is the tile's
	var q := ProjectileState.new()
	q.owner = p.owner
	q.action = tile
	q.action_serial = -1
	q.facing = p.facing
	q.ticks_left = tile.projectile.lifetime
	q.hits_left = tile.projectile.max_hits
	q.pos = p.pos
	q.poise = int(tile.poise)
	q.damage_milli = hit_damage_milli(owner, tile, false)
	projectiles.append(q)


## Lasting Miracle (ActionData.after_zone): plants the Skill's healing zone where `f` (fighter `i`) stands.
func _leave_zone(i: int, f: FighterState, at := Vector2i.ZERO, use_at := false) -> void:
	var tile := f.action.after_zone
	var p := ProjectileState.new()
	p.owner = i
	p.action = tile
	p.action_serial = -1
	p.facing = f.facing
	p.ticks_left = tile.projectile.lifetime - 1
	p.hits_left = tile.projectile.max_hits
	p.pos = at if use_at else f.pos
	# A Ranger's trap (a tile with damage): it hits for its own share, and lies `spawn_distance` px ahead of the user.
	if tile.damage_percent > 0 or tile.damage > 0:
		p.poise = int(tile.poise)
		p.damage_milli = hit_damage_milli(f, tile, false)
		if not use_at and f.action.move_distance != 0 and not f.action.after_zone_at_end:
			p.pos = f.path_origin  # where the movement began
		if not use_at and tile.projectile.spawn_distance > 0:
			p.pos += Facing.VECTORS[f.facing] * tile.projectile.spawn_distance * UNITS_PER_PX / Facing.SCALE
	if not use_at and f.action.mnk_ahead_px > 0:
		p.pos += Facing.VECTORS[f.facing] * f.action.mnk_ahead_px * UNITS_PER_PX / Facing.SCALE
	projectiles.append(p)


## Whether projectile `p` flies inside the cold field of a Seal of Winter worn by an enemy of its owner.
func _in_whiteout(p: ProjectileState) -> bool:
	return _whiteout_value(p, 1) > 0


func _whiteout_value(p: ProjectileState, index: int) -> int:
	var owner := fighters[p.owner]
	for w in fighters:
		if w.unique_mask & Uniques.bit(Uniques.WHITEOUT) == 0 or w.status == FighterState.Status.KO or not hostile(w, owner):
			continue
		var reach := Uniques.value(w.stats, Uniques.WHITEOUT, 0) * UNITS_PER_PX
		var d := p.pos - w.pos
		if d.x * d.x + d.y * d.y <= reach * reach:
			return Uniques.value(w.stats, Uniques.WHITEOUT, index)
	return 0


## Drakeheel Greaves: moving fast leaves a burning patch behind.
func _ember_trail(f: FighterState, index: int) -> void:
	var moved := f.pos - f.trail_last
	f.trail_last = f.pos
	f.trail_ticks = maxi(0, f.trail_ticks - 1)
	if f.trail_ticks > 0 or f.status == FighterState.Status.KO:
		return
	if moved.x * moved.x + moved.y * moved.y < Uniques.value(f.stats, Uniques.EMBER_TRAIL, 1) * UNITS_PER_PX * Uniques.value(f.stats, Uniques.EMBER_TRAIL, 1) * UNITS_PER_PX:
		return
	f.trail_ticks = 6
	var p := ProjectileState.new()
	p.owner = index
	p.action = EMBER_PATCH
	p.action_serial = -1
	p.facing = f.facing
	p.poise = 1
	p.damage_milli = hit_damage_milli(f, weapon_of(f).light_attack, false) * 20 / 100
	p.ticks_left = Uniques.value(f.stats, Uniques.EMBER_TRAIL, 0) * TICKS_PER_SECOND
	p.hits_left = EMBER_PATCH.projectile.max_hits
	p.pos = f.pos
	projectiles.append(p)


const BURNING: BuffData = preload("res://data/statuses/burning.tres")
const ASH_CLOUD: ActionData = preload("res://data/uniques/ash_cloud.tres")


## Aurelion's Skyfall: the first Combo or Unique hit within the window a Dodge opened lands as a dive: a ring of
## `value 2` px round the target for `value 1` percent of the hit (a boss takes the ring's damage but is never moved,
## nothing here moves anyone), then the dive rests `value 3` seconds.
const DEMON_FIELD_UNIQUES := (1 << 30) | (1 << 31) | (1 << 32) | (1 << 33)


## The four Ember Marches field bosses' uniques, after a hit of the wearer `f` on `t` with `a` (docs/design/boss-uniques.md).
## Cinderwick's Brand: a Combo hit burns; a Special that hits a burning enemy deals more. The Ashen Magistrate's Verdict:
## Combo and Unique hits on an enemy low on Health deal more. Forgeborn Axel's Reforge: each Combo or Unique hit hardens
## the weapon (stacks, up to a cap) and adds a share of the hit per stack; a hit taken breaks it.
func _demon_field_uniques(f: FighterState, index: int, t: FighterState, a: ActionData) -> void:
	var w := weapon_of(f)
	var combo := not a.is_special and a != w.unique
	var extra := 0
	if f.unique_mask & Uniques.bit(Uniques.BRAND):
		if combo:
			apply_status(t, BURNING)
		elif a.is_special and t.status_effect != null and t.status_effect.id == &"burning" and t.status_ticks > 0:
			extra += hit_damage_milli(f, a, true) * Uniques.value(f.stats, Uniques.BRAND, 0) / 100
	if f.unique_mask & Uniques.bit(Uniques.VERDICT) and not a.is_special \
			and t.health_milli * 100 < t.max_health() * 1000 * Uniques.value(f.stats, Uniques.VERDICT, 0):
		extra += hit_damage_milli(f, a, true) * Uniques.value(f.stats, Uniques.VERDICT, 1) / 100
	if f.unique_mask & Uniques.bit(Uniques.REFORGE) and (not a.is_special or a.projectile != null):
		f.reforge_stacks = mini(Uniques.value(f.stats, Uniques.REFORGE, 0), f.reforge_stacks + 1)
		# A thrown weapon keeps the stacks alive (adds one) but carries no extra damage.
		if not a.is_special:
			extra += hit_damage_milli(f, a, true) * f.reforge_stacks * Uniques.value(f.stats, Uniques.REFORGE, 1) / 100
	if extra > 0:
		_take_damage(t, after_defense_milli(extra, t))
		_check_ko(t, fighters.find(t))
		events.append({"type": "demon_unique", "attacker": index, "pos": t.pos})


## The wearer `t` was hit by `f`: Lady Brimstone's Molten Skin scorches a melee attacker; Reforge breaks.
func _demon_field_wearer_hit(f: FighterState, t: FighterState, a: ActionData, melee: bool) -> void:
	if t.unique_mask & Uniques.bit(Uniques.REFORGE):
		t.reforge_stacks = t.reforge_stacks * (100 - Uniques.value(t.stats, Uniques.REFORGE, 2)) / 100
	if t.unique_mask & Uniques.bit(Uniques.MOLTEN) and melee and f != t and f.status != FighterState.Status.KO:
		apply_status(f, BURNING)
		_take_damage(f, hit_damage_milli(f, a, true) * Uniques.value(t.stats, Uniques.MOLTEN, 0) / 100)
		_check_ko(f, fighters.find(f))


## Zul'Vahar's Contract of Ash: every few Combo or Unique hits the debt falls due, the hit lands again as ash on the
## target and the wearer mends a share of their Health. A boss takes the damage and is never moved.
func _collect(f: FighterState, index: int, t: FighterState, a: ActionData) -> void:
	f.debt_hits += 1
	if f.debt_hits < Uniques.value(f.stats, Uniques.COLLECT, 0):
		return
	f.debt_hits = 0
	_take_damage(t, after_defense_milli(hit_damage_milli(f, a, true) * Uniques.value(f.stats, Uniques.COLLECT, 1) / 100, t))
	var mend := f.max_health() * 1000 * Uniques.value(f.stats, Uniques.COLLECT, 2) / 100
	heal(f, mend)
	_mend_weakest_ally(f, mend, Uniques.value(f.stats, Uniques.COLLECT, 3))
	_check_ko(t, fighters.find(t))
	events.append({"type": "collected", "attacker": index, "pos": t.pos})


func _skyfall_if_armed(f: FighterState, index: int, t: FighterState, a: ActionData) -> void:
	if f.unique_mask & Uniques.bit(Uniques.SKYFALL) and f.dive_ticks > 0 and not a.is_special:
		_skyfall(f, index, t, a)


func _skyfall(f: FighterState, index: int, t: FighterState, a: ActionData) -> void:
	f.dive_ticks = 0
	f.dive_rest_ticks = Uniques.value(f.stats, Uniques.SKYFALL, 3) * TICKS_PER_SECOND
	var reach := Uniques.value(f.stats, Uniques.SKYFALL, 2) * UNITS_PER_PX
	var dmg := hit_damage_milli(f, a, true) * Uniques.value(f.stats, Uniques.SKYFALL, 1) / 100
	for j in fighters.size():
		var e := fighters[j]
		if e.lies_dead() or e.status == FighterState.Status.KO or not hostile(f, e):
			continue
		var d := e.pos - t.pos
		if d.x * d.x + d.y * d.y > reach * reach:
			continue
		_take_damage(e, after_defense_milli(dmg, e))
		_check_ko(e, j)
	events.append({"type": "skyfall", "attacker": index, "pos": t.pos, "radius": Uniques.value(f.stats, Uniques.SKYFALL, 2)})


const DRAGONKIN_UNIQUES := (1 << 19) | (1 << 20) | (1 << 21) | (1 << 22)


## The four Cinder Spine uniques, after a hit of the wearer `f` on `t` with `a` (docs/design/boss-uniques.md).
## Storm Arc: every Nth Combo hit arcs to the nearest others. Cinder Quills: a Combo or Unique hit may lodge a burning quill.
## Venom Hex: a Special that hits poisons and takes a share off the Specials' running cooldowns. Rime: Combo hits slow; a hit on a slowed enemy bites harder.
func _dragonkin_uniques(f: FighterState, index: int, t: FighterState, a: ActionData) -> void:
	var w := weapon_of(f)
	var combo := not a.is_special and a != w.unique
	if f.unique_mask & Uniques.bit(Uniques.STORM_ARC) and combo:
		f.arc_count += 1
		if f.arc_count >= Uniques.value(f.stats, Uniques.STORM_ARC, 0):
			f.arc_count = 0
			var reach := Uniques.value(f.stats, Uniques.STORM_ARC, 1) * UNITS_PER_PX
			var dmg := hit_damage_milli(f, a, true) * Uniques.value(f.stats, Uniques.STORM_ARC, 2) / 100
			var left := Uniques.value(f.stats, Uniques.STORM_ARC, 3)
			for j in fighters.size():
				var e := fighters[j]
				if e == t or left <= 0 or e.lies_dead() or e.status == FighterState.Status.KO or not hostile(f, e):
					continue
				var d := e.pos - t.pos
				if d.x * d.x + d.y * d.y > reach * reach:
					continue
				left -= 1
				_take_damage(e, after_defense_milli(dmg, e))
				_check_ko(e, j)
				events.append({"type": "storm_arc", "attacker": index, "target": j, "pos": e.pos})
	if f.unique_mask & Uniques.bit(Uniques.RIME) and not a.is_special:
		if t.status_effect != null and t.status_effect.id == &"slowed" and t.status_ticks > 0:
			_take_damage(t, after_defense_milli(hit_damage_milli(f, a, true) * Uniques.value(f.stats, Uniques.RIME, 0) / 100, t))
		else:
			apply_status(t, SLOWED)


## Brakka's Hold the Line: every enemy within `value 0` px of the wearer (`value 1` at most) cuts `value 2` percent of
## the damage of a hostile hit on the wearer.
func _hold_line(t: FighterState, f: FighterState, damage_milli: int) -> int:
	if not (t.unique_mask & Uniques.bit(Uniques.HOLD_LINE)) or not hostile(f, t):
		return damage_milli
	var reach := Uniques.value(t.stats, Uniques.HOLD_LINE, 0) * UNITS_PER_PX
	var near := 0
	for e in fighters:
		if e == t or e.lies_dead() or e.status == FighterState.Status.KO or not hostile(t, e):
			continue
		var d := e.pos - t.pos
		if d.x * d.x + d.y * d.y <= reach * reach:
			near += 1
	near = mini(near, Uniques.value(t.stats, Uniques.HOLD_LINE, 1))
	return damage_milli * (100 - near * Uniques.value(t.stats, Uniques.HOLD_LINE, 2)) / 100


## Gorrek's Blood Bond: `value 0` percent of the damage the wearer takes from a hostile hit is dealt to the enemy the
## wearer last hit (a boss takes it, nobody is moved).
func _blood_bond(t: FighterState, f: FighterState, damage_milli: int) -> void:
	if not (t.unique_mask & Uniques.bit(Uniques.BLOOD_BOND)) or not hostile(f, t) or t.bond_target < 0 or t.bond_target >= fighters.size():
		return
	var e := fighters[t.bond_target]
	if e == t or e.lies_dead() or e.status == FighterState.Status.KO or not hostile(t, e):
		return
	_take_damage(e, after_defense_milli(damage_milli * Uniques.value(t.stats, Uniques.BLOOD_BOND, 0) / 100, e))
	events.append({"type": "blood_bond", "attacker": fighters.find(t), "target": t.bond_target, "pos": e.pos})
	_check_ko(e, t.bond_target)


## Urzha's Drumbeat: while an enemy is within 600 px, every `value 0` seconds the chant beats and the wearer and
## the allies within `value 1` px each get a dodge charge back.
func _drumbeat(f: FighterState, index: int) -> void:
	var near := false
	for e in fighters:
		if not e.lies_dead() and e.status != FighterState.Status.KO and hostile(f, e):
			var d := e.pos - f.pos
			if d.x * d.x + d.y * d.y <= 600 * UNITS_PER_PX * 600 * UNITS_PER_PX:
				near = true
				break
	if not near:
		f.chant_ticks = 0
		return
	f.chant_ticks += 1
	if f.chant_ticks < Uniques.value(f.stats, Uniques.DRUMBEAT, 0) * TICKS_PER_SECOND:
		return
	f.chant_ticks = 0
	var reach := Uniques.value(f.stats, Uniques.DRUMBEAT, 1) * UNITS_PER_PX
	for ally in fighters:
		if ally.lies_dead() or ally.status == FighterState.Status.KO or ally.stats.team != f.stats.team:
			continue
		var d := ally.pos - f.pos
		if d.x * d.x + d.y * d.y <= reach * reach:
			gain_stamina(ally, dodge_cost_milli(ally))
	events.append({"type": "drumbeat", "attacker": index, "pos": f.pos, "radius": Uniques.value(f.stats, Uniques.DRUMBEAT, 1)})


## Morwen's Black Veil: the first hostile hit on the wearer once the veil is up has `value 0` percent of its damage
## swallowed, then the veil rests `value 1` seconds. Only damage changes: nobody is moved or stunned by it.
func _black_veil(t: FighterState, f: FighterState, damage_milli: int) -> int:
	if not hostile(f, t):
		return damage_milli
	return UniqueRules.shade_takes(self, t, damage_milli)


const BARROW_UNIQUES := (1 << 25) | (1 << 27) | (1 << 28)


## The Barrowfields field bosses' uniques, after a hit of the wearer `f` on `t` with `a` (docs/design/boss-uniques.md).
## Dirge: a hit of another kind than the last (Combo, Unique, Special) hits `value 0` percent more. Marrow's Plume:
## each hit on a different enemy than the last adds a plume (`value 1` at most) worth `value 0` percent more damage,
## hitting the same one twice drops them. Ink Burn: a Unique sets everything within `value 0` px of the target burning.
func _barrow_uniques(f: FighterState, index: int, t: FighterState, a: ActionData) -> void:
	var w := weapon_of(f)
	var kind := 2 if a.is_special else (1 if a == w.unique else 0)
	if f.unique_mask & Uniques.bit(Uniques.PLUME) and not a.is_special:
		var ti := fighters.find(t)
		if ti == f.plume_target:
			f.plume_stacks = 0
		else:
			f.plume_stacks = mini(f.plume_stacks + 1, Uniques.value(f.stats, Uniques.PLUME, 1))
		f.plume_target = ti
		if f.plume_stacks > 0:
			_take_damage(t, after_defense_milli(hit_damage_milli(f, a, true) * f.plume_stacks * Uniques.value(f.stats, Uniques.PLUME, 0) / 100, t))
	if f.unique_mask & Uniques.bit(Uniques.INK_BURN) and kind == 1:
		var reach := Uniques.value(f.stats, Uniques.INK_BURN, 0) * UNITS_PER_PX
		for e in fighters:
			if e.lies_dead() or e.status == FighterState.Status.KO or not hostile(f, e):
				continue
			var d := e.pos - t.pos
			if d.x * d.x + d.y * d.y <= reach * reach:
				apply_status(e, BURNING)
		events.append({"type": "ink_burn", "attacker": index, "pos": t.pos, "radius": Uniques.value(f.stats, Uniques.INK_BURN, 0)})


## Mossback's Regrowth and Greasetooth's Slick, the wearer `t` having been hit by `f`: Regrowth sets aside `value 0`
## percent of the damage as Health mended evenly over `value 1` seconds (a new hit adds to the pool); Slick gives a
## melee attacker a `value 0` percent chance to slip (Slowed).
func _troll_wearer_hit(f: FighterState, t: FighterState, a: ActionData, melee: bool) -> void:
	if t.unique_mask & Uniques.bit(Uniques.REGROWTH) and t.status != FighterState.Status.KO:
		t.regrow_milli += after_defense_milli(hit_damage_milli(f, a, true), t) * Uniques.value(t.stats, Uniques.REGROWTH, 0) / 100
		t.regrow_ticks = Uniques.value(t.stats, Uniques.REGROWTH, 1) * TICKS_PER_SECOND
	UniqueRules.wearer_hit(self, f, t, melee)


## Stalagmaw's Cave-In: a kill by the wearer brings stalactites down: every enemy within `value 0` px of the fallen
## takes `value 1` percent of the fallen's Health. A boss takes the damage and is never moved.
func _cave_in(f: FighterState, index: int, t: FighterState) -> void:
	var reach := Uniques.value(f.stats, Uniques.CAVE_IN, 0) * UNITS_PER_PX
	var dmg := t.max_health() * 10 * Uniques.value(f.stats, Uniques.CAVE_IN, 1)
	for j in fighters.size():
		var e := fighters[j]
		if e == t or e.lies_dead() or e.status == FighterState.Status.KO or not hostile(f, e):
			continue
		var d := e.pos - t.pos
		if d.x * d.x + d.y * d.y > reach * reach:
			continue
		_take_damage(e, after_defense_milli(dmg, e))
		_check_ko(e, j)
	events.append({"type": "cave_in", "attacker": index, "pos": t.pos, "radius": Uniques.value(f.stats, Uniques.CAVE_IN, 0)})


## Gor'Thak's Line Breaker: the wearer's melee hit on a guard (a block, or a boss's shield wall) breaks it, once
## every `value 2` seconds. Nothing here moves the defender; a boss with a shield wall takes the hit whole.
func _line_break_ready(f: FighterState, t: FighterState) -> bool:
	return f.unique_mask & Uniques.bit(Uniques.LINE_BREAK) != 0 and f.breaker_rest_ticks <= 0 and hostile(f, t) and f != t


func _line_broken(f: FighterState, index: int, t: FighterState) -> void:
	f.breaker_rest_ticks = Uniques.value(f.stats, Uniques.LINE_BREAK, 2) * TICKS_PER_SECOND
	events.append({"type": "line_break", "attacker": index, "pos": t.pos})


## Forgelord's Hammer and Warden's Chainhook, after a hit of the wearer `f` on `t` with `a`.
func _heat_and_hook(f: FighterState, index: int, t: FighterState, a: ActionData) -> void:
	var w := weapon_of(f)
	if f.unique_mask & Uniques.bit(Uniques.HEAT) and not a.is_special and a != w.unique:
		f.heat += 1
		if f.heat > Uniques.value(f.stats, Uniques.HEAT, 0):
			f.heat = 0
			var reach := Uniques.value(f.stats, Uniques.HEAT, 2) * UNITS_PER_PX
			var dmg := hit_damage_milli(f, a, true) * Uniques.value(f.stats, Uniques.HEAT, 1) / 100
			for j in fighters.size():
				var e := fighters[j]
				if e.lies_dead() or e.status == FighterState.Status.KO or not hostile(f, e):
					continue
				var d := e.pos - t.pos
				if d.x * d.x + d.y * d.y > reach * reach:
					continue
				_take_damage(e, after_defense_milli(dmg, e))
				apply_status(e, BURNING)
				_check_ko(e, j)
			events.append({"type": "molten_slam", "attacker": index, "pos": t.pos, "radius": Uniques.value(f.stats, Uniques.HEAT, 2)})
	if f.unique_mask & Uniques.bit(Uniques.HOOK) and a == w.unique and f.hook_serial != f.action_serial:
		f.hook_serial = f.action_serial
		_turn_on(t, index, Uniques.value(f.stats, Uniques.HOOK, 2))
		if BossRules.is_boss(t):
			_take_damage(t, after_defense_milli(hit_damage_milli(f, a, true) * Uniques.value(f.stats, Uniques.HOOK, 1) / 100, t))
			_check_ko(t, fighters.find(t))
		else:
			var d := f.pos - t.pos
			var dist := isqrt(d.x * d.x + d.y * d.y)
			var pull := mini(Uniques.value(f.stats, Uniques.HOOK, 0) * UNITS_PER_PX, maxi(0, dist - (f.stats.radius() + t.stats.radius() + 10) * UNITS_PER_PX))
			if dist > 0 and pull > 0:
				t.pos += Vector2i(d.x * pull / dist, d.y * pull / dist)
			events.append({"type": "hook", "attacker": index, "target": fighters.find(t), "pos": t.pos})


## Gloves of the Ash Contract: the mend `amount_milli` also goes to the ally within `reach_px` of `f` with the
## lowest Health share (the wearer excluded).
func _mend_weakest_ally(f: FighterState, amount_milli: int, reach_px: int) -> void:
	var best: FighterState = null
	var reach := reach_px * UNITS_PER_PX
	for o in fighters:
		if o == f or hostile(f, o) or o.lies_dead() or o.status == FighterState.Status.KO or o.health_milli >= o.max_health() * 1000:
			continue
		var d := o.pos - f.pos
		if d.x * d.x + d.y * d.y > reach * reach:
			continue
		if best == null or o.health_milli * best.max_health() < best.health_milli * o.max_health():
			best = o
	if best != null:
		heal(best, amount_milli)


## An enemy `t` turns on fighter `by`: its threat on `by` rises to its top threat plus `percent` (no taunt hold).
func _turn_on(t: FighterState, by: int, percent: int) -> void:
	if percent <= 0:
		return
	var top := 0
	for v in t.threat:
		top = maxi(top, v)
	while t.threat.size() < fighters.size():
		t.threat.append(0)
	t.threat[by] = maxi(t.threat[by], top * (100 + percent) / 100 + 1)


## Ashen Step Boots: a Dodge leaves a burning ash cloud where it began.
func _ash_step(f: FighterState, index: int) -> void:
	if f.status != FighterState.Status.ACTION or f.action == null or f.action.kind != ActionData.Kind.DODGE \
			or f.ash_serial == f.action_serial:
		return
	f.ash_serial = f.action_serial
	var p := ProjectileState.new()
	p.owner = index
	p.action = ASH_CLOUD
	p.action_serial = -1
	p.facing = f.facing
	p.poise = 1
	p.damage_milli = hit_damage_milli(f, weapon_of(f).light_attack, false) * 20 / 100
	p.ticks_left = Uniques.value(f.stats, Uniques.ASH_STEP, 1) * TICKS_PER_SECOND
	p.hits_left = ASH_CLOUD.projectile.max_hits
	p.pos = f.pos
	projectiles.append(p)
	events.append({"type": "ash_cloud", "owner": index, "pos": p.pos})


const POISONED: BuffData = preload("res://data/statuses/poisoned.tres")
const SLOWED: BuffData = preload("res://data/statuses/slowed.tres")
const FREEZE_ROOT: BuffData = preload("res://data/uniques/freeze_root.tres")
## Frames of poison the enemy just defeated had left (set before the defeat clears it), for Bogrot Gauntlets.
var _poison_left := 0


## A unit that bursts when defeated (UnitData.death_burst_radius) hurts everyone hostile to it close by.
func _death_burst(t: FighterState, index: int) -> void:
	var reach := t.stats.unit.death_burst_radius * UNITS_PER_PX
	for j in fighters.size():
		var e := fighters[j]
		if j == index or e.lies_dead() or e.status == FighterState.Status.KO or not hostile(t, e):
			continue
		var d := e.pos - t.pos
		if d.x * d.x + d.y * d.y > reach * reach:
			continue
		_take_damage(e, after_defense_milli(t.stats.unit.death_burst_damage * 1000, e))
		_check_ko(e, j)
	events.append({"type": "death_burst", "target": index, "pos": t.pos, "radius": t.stats.unit.death_burst_radius})


## Frostgrim's chill: a slowing hit of a boss with UnitData.chill_freezes counts on `t`; the third within 6 s freezes it.
func _chill_stack(t: FighterState, before: BuffData, before_ticks: int) -> void:
	if t.status_effect == null or t.status_effect.id != &"slowed" or (t.status_effect == before and t.status_ticks <= before_ticks):
		return
	t.chill_count = t.chill_count + 1 if t.chill_ticks > 0 else 1
	t.chill_ticks = 6 * TICKS_PER_SECOND
	if t.chill_count >= 3:
		t.chill_count = 0
		t.frozen_ticks = 120
		apply_status(t, FREEZE_ROOT)
		events.append({"type": "frozen", "attacker": -1, "target": fighters.find(t)})


## Whether `t` has stood still long enough for Stoneskin Slab to hold it: no push, no flinch, less damage.
func _standing(t: FighterState) -> bool:
	return t.unique_mask & Uniques.bit(Uniques.STAND_GROUND) != 0 and \
		t.still_ticks >= Uniques.value(t.stats, Uniques.STAND_GROUND, 0) * TICKS_PER_SECOND


## Bogrot Gauntlets: the poisoned enemy `t` the wearer defeated bursts into a cloud that poisons everyone near it
## for the time it had left.
func _plague(f: FighterState, index: int, t: FighterState) -> void:
	var reach := Uniques.value(f.stats, Uniques.PLAGUE, 0) * UNITS_PER_PX
	for j in fighters.size():
		var e := fighters[j]
		if e == t or e.lies_dead() or e.status == FighterState.Status.KO or not hostile(f, e):
			continue
		var d := e.pos - t.pos
		if d.x * d.x + d.y * d.y > reach * reach:
			continue
		apply_status(e, POISONED)
		e.status_ticks = maxi(e.status_ticks, _poison_left)
	events.append({"type": "plague", "attacker": index, "pos": t.pos, "radius": Uniques.value(f.stats, Uniques.PLAGUE, 0)})


## Bracers of the Ice Troll, after a hit of the wearer `f` on `t`: a new chill counts (three within the window
## freeze it solid; a boss shatters at once); a hit on a frozen enemy shatters the ice for extra damage and a ring
## of chill.
func _freeze_step(f: FighterState, index: int, t: FighterState, a: ActionData, before: BuffData, before_ticks: int) -> void:
	var chilled := t.status_effect != null and t.status_effect.id == &"slowed" and (t.status_effect != before or t.status_ticks > before_ticks)
	if t.frozen_ticks > 0 and not chilled:
		_shatter(f, index, t, a)
		return
	if not chilled:
		return
	t.chill_count = t.chill_count + 1 if t.chill_ticks > 0 else 1
	t.chill_ticks = Uniques.value(f.stats, Uniques.FREEZE, 0) * TICKS_PER_SECOND
	if t.chill_count < 3:
		return
	t.chill_count = 0
	if BossRules.is_boss(t):
		_shatter(f, index, t, a)
		return
	t.frozen_ticks = Uniques.value(f.stats, Uniques.FREEZE, 1) * TICKS_PER_SECOND
	apply_status(t, FREEZE_ROOT)
	events.append({"type": "frozen", "attacker": index, "target": fighters.find(t)})


func _shatter(f: FighterState, index: int, t: FighterState, a: ActionData) -> void:
	t.frozen_ticks = 0
	if t.status_effect == FREEZE_ROOT:
		t.status_effect = null
		t.status_ticks = 0
	var extra := hit_damage_milli(f, a, true) * Uniques.value(f.stats, Uniques.FREEZE, 2) / 100
	_take_damage(t, after_defense_milli(extra, t))
	var reach := Uniques.value(f.stats, Uniques.FREEZE, 3) * UNITS_PER_PX
	for j in fighters.size():
		var e := fighters[j]
		if e.lies_dead() or e.status == FighterState.Status.KO or not hostile(f, e):
			continue
		var d := e.pos - t.pos
		if d.x * d.x + d.y * d.y <= reach * reach:
			apply_status(e, SLOWED)
	events.append({"type": "shatter", "attacker": index, "target": fighters.find(t), "pos": t.pos})
	_check_ko(t, fighters.find(t))


const THRALL_STATS: FighterStats = preload("res://data/fighters/brigand.tres")
const RAM_ACTION: ActionData = preload("res://data/uniques/ram.tres")


## Bloodaxe: steps of 10% Health the wearer lacks (0 to 10).
func _bloodrage_steps(f: FighterState) -> int:
	return clampi(100 - f.health_milli * 100 / maxi(1, f.max_health() * 1000), 0, 100) / 10


func _bloodrage_damage_percent(f: FighterState) -> int:
	if f.unique_mask & Uniques.bit(Uniques.BLOODRAGE) == 0:
		return 100
	return 100 + _bloodrage_steps(f) * Uniques.value(f.stats, Uniques.BLOODRAGE, 0)


## Bonecaller's Skullmask: a kill may raise the dead as a bone thrall of the wearer's side for a while.
func _raise_thrall(f: FighterState, index: int, t: FighterState) -> void:
	if roll_percent() >= Uniques.value(f.stats, Uniques.RAISE_FALLEN, 0):
		return
	var alive := 0
	for o in fighters:
		if o.thrall_ticks > 0 and o.status != FighterState.Status.KO and o.stats.team == f.stats.team:
			alive += 1
	if alive >= Uniques.value(f.stats, Uniques.RAISE_FALLEN, 1):
		return
	var stats: FighterStats = THRALL_STATS.duplicate()
	stats.display_name = "Bone Thrall"
	stats.team = f.stats.team
	stats.level = f.stats.level
	stats.max_health = maxi(60, f.max_health() / 10)
	stats.drop_coins = 0
	stats.drop_potions = 0
	var i := add_fighter(stats, t.pos / UNITS_PER_PX, f.facing)
	fighters[i].thrall_ticks = Uniques.value(f.stats, Uniques.RAISE_FALLEN, 2) * TICKS_PER_SECOND
	events.append({"type": "thrall_raised", "owner": index, "fighter": i, "pos": t.pos})


## Siegebreaker Greaves: the wearer's Dodge rams the first enemy it runs into (once per dodge): damage and a push
## back, a crash into the arena's wall stuns it. A boss takes the damage but is not moved.
func _ram(f: FighterState, index: int) -> void:
	if f.status != FighterState.Status.ACTION or f.action == null or f.action.kind != ActionData.Kind.DODGE \
			or not f.in_dodge_iframes() or f.ram_serial == f.action_serial:
		return
	var reach := (60 + f.stats.radius()) * UNITS_PER_PX
	for j in fighters.size():
		var t := fighters[j]
		if t == f or t.lies_dead() or t.status == FighterState.Status.KO or not hostile(f, t):
			continue
		var d := t.pos - f.pos
		if d.x * d.x + d.y * d.y > reach * reach:
			continue
		f.ram_serial = f.action_serial
		var w := weapon_of(f)
		_turn_on(t, index, Uniques.value(f.stats, Uniques.RAM, 3))
		var dmg := hit_damage_milli(f, w.light_attack, true) * Uniques.value(f.stats, Uniques.RAM, 1) / 100
		_take_damage(t, after_defense_milli(dmg, t))
		var away := Facing.from_offset(d.x, d.y)
		if away == Facing.NONE:
			away = f.facing
		if not BossRules.is_boss(t):
			_push(t, away, RAM_ACTION)
			var end := t.pos + Facing.VECTORS[away] * Uniques.value(f.stats, Uniques.RAM, 0) * UNITS_PER_PX / Facing.SCALE
			if absi(end.x) > config.arena_half_width * UNITS_PER_PX or absi(end.y) > config.arena_half_height * UNITS_PER_PX:
				t.clear_action()
				t.buffered = null
				t.status = FighterState.Status.HITSTUN
				t.stun_ticks = Uniques.value(f.stats, Uniques.RAM, 2) * TICKS_PER_SECOND
				events.append({"type": "ram_crash", "attacker": index, "target": j, "pos": t.pos})
		events.append({"type": "ram", "attacker": index, "target": j, "pos": t.pos})
		_check_ko(t, j)
		if t.status == FighterState.Status.KO:
			_unique_kill(f, index, t, 0)
		return


const GRAVE_ROOT: BuffData = preload("res://data/uniques/grave_root.tres")
const GRAVE_SLOW: BuffData = preload("res://data/uniques/grave_slow.tres")


## Aegis of the Grave Knight: a projectile that `t` (fighter `index`) blocks turns round and flies back at
## its shooter (fighter `shooter`) with the damage it had, scaled by the unique's percent.
func _mirror(t: FighterState, index: int, p: ProjectileState, shooter: int, percent: int) -> void:
	if p.batted or p.owner == index:
		return
	var origin := fighters[shooter]
	p.batted = true
	p.owner = index
	p.dir = unit_toward(p.pos, origin.pos)
	p.facing = Facing.from_offset(p.dir.x, p.dir.y)
	p.damage_milli = p.damage_milli * percent / 100
	p.struck.clear()
	p.evaded_by.clear()
	p.ignored.clear()
	p.hits_left = 1
	p.ticks_left = maxi(p.ticks_left, 90)
	events.append({"type": "mirror", "attacker": shooter, "target": index, "pos": p.pos})


## Gloves of the Grasping Dead: a Special that hits raises a Grave Circle round the target; whoever stands in it is
## rooted (a boss is slowed instead), then the gloves rest.
func _grave_circle(f: FighterState, index: int, target: FighterState) -> void:
	f.grasp_ticks = Uniques.value(f.stats, Uniques.GRASPING_HANDS, 1) * TICKS_PER_SECOND
	var reach := Uniques.value(f.stats, Uniques.GRASPING_HANDS, 0) * UNITS_PER_PX
	for j in fighters.size():
		var e := fighters[j]
		if e.lies_dead() or e.status == FighterState.Status.KO or not hostile(f, e):
			continue
		var d := e.pos - target.pos
		if d.x * d.x + d.y * d.y > reach * reach:
			continue
		apply_status(e, GRAVE_SLOW if BossRules.is_boss(e) else GRAVE_ROOT)
	events.append({"type": "grave_circle", "attacker": index, "pos": target.pos, "radius": Uniques.value(f.stats, Uniques.GRASPING_HANDS, 0)})


## Per-tick unique rules: Hexmaster's Focus refills the wearer's Barrier while an enemy
## in range carries a status.
func _apply_uniques() -> void:
	for f in fighters:
		if f.rally_ticks > 0 and f.hitstop_ticks == 0:
			f.rally_ticks -= 1
		if f.grasp_ticks > 0:
			f.grasp_ticks -= 1
		if f.regrow_ticks > 0:
			var step := f.regrow_milli / f.regrow_ticks
			f.regrow_milli -= step
			f.regrow_ticks -= 1
			if f.status != FighterState.Status.KO and not f.lies_dead():
				heal(f, step)
			if f.regrow_ticks == 0:
				f.regrow_milli = 0
		if f.cairn_ticks > 0:
			f.cairn_ticks -= 1
			if f.cairn_ticks == 0:
				f.cairn_stones = 0
		if f.dive_ticks > 0:
			f.dive_ticks -= 1
		if f.dive_rest_ticks > 0:
			f.dive_rest_ticks -= 1
		if f.veil_rest_ticks > 0:
			f.veil_rest_ticks -= 1


		if f.breaker_rest_ticks > 0:
			f.breaker_rest_ticks -= 1
		if f.unique_mask & Uniques.bit(Uniques.DRUMBEAT) and f.status != FighterState.Status.KO and not f.lies_dead():
			_drumbeat(f, fighters.find(f))
		if f.unique_mask & Uniques.bit(Uniques.STAND_GROUND):
			f.still_ticks = mini(f.still_ticks + 1, 6000) if f.status == FighterState.Status.FREE and f.pos == f.still_pos else 0
			f.still_pos = f.pos
		f.chill_ticks = maxi(0, f.chill_ticks - 1)
		if f.frozen_ticks > 0:
			f.frozen_ticks -= 1
		if f.thrall_ticks > 0 and f.status != FighterState.Status.KO:
			f.thrall_ticks -= 1
			if f.thrall_ticks == 0:
				f.health_milli = 0
				_check_ko(f, fighters.find(f))
		if f.unique_mask & Uniques.bit(Uniques.ASH_STEP):
			_ash_step(f, fighters.find(f))
		if f.unique_mask & Uniques.bit(Uniques.EMBER_TRAIL):
			_ember_trail(f, fighters.find(f))
		f.whiteout_ticks = maxi(0, f.whiteout_ticks - 1)
		UniqueRules.tick(self, f, fighters.find(f))
		if f.unique_mask & Uniques.bit(Uniques.WHITEOUT) and f.status != FighterState.Status.KO:
			var cold := Uniques.value(f.stats, Uniques.WHITEOUT, 0) * UNITS_PER_PX
			for e in fighters:
				if e == f or e.lies_dead() or e.status == FighterState.Status.KO or not hostile(f, e):
					continue
				var dd := e.pos - f.pos
				if dd.x * dd.x + dd.y * dd.y <= cold * cold:
					e.whiteout_ticks = 2
		if f.unique_mask & Uniques.bit(Uniques.RAM) and f.status == FighterState.Status.ACTION:
			_ram(f, fighters.find(f))
		if f.unique_mask & Uniques.bit(Uniques.HEX_SIPHON) == 0 or f.status == FighterState.Status.KO:
			continue
		var reach := Uniques.value(f.stats, Uniques.HEX_SIPHON, 0) * UNITS_PER_PX
		for t in fighters:
			if t == f or t.lies_dead() or t.status == FighterState.Status.KO or not hostile(f, t) \
					or t.status_ticks <= 0 or t.status_effect == null:
				continue
			var d := t.pos - f.pos
			if d.x * d.x + d.y * d.y <= reach * reach:
				var gain := Uniques.value(f.stats, Uniques.HEX_SIPHON, 1) * 1000 / TICKS_PER_SECOND
				f.barrier_milli = mini(f.max_barrier() * 1000, f.barrier_milli + gain)
				break


## Bombs (ProjectileData.burst_radius) whose fuse ends this tick burst: every
## fighter hostile to the thrower within the radius of where the bomb lies is
## hit once, as by a projectile of its action (a block or parry still counts).
func _burst_bombs(results: Array[Dictionary]) -> void:
	for p in projectiles:
		var data := p.action.projectile
		if data.burst_radius <= 0 or p.ticks_left > 1:
			continue
		p.ticks_left = 0
		var shooter := fighters[p.owner]
		events.append({"type": "burst", "owner": p.owner, "pos": p.pos, "radius": data.burst_radius,
			"action": p.action.id})
		if p.action.ally_heal_percent > 0:
			_mend_near(p, data.burst_radius)
		if data.rubble_px > 0:
			var at := p.pos / UNITS_PER_PX
			add_rubble(Rect2i(at.x - data.rubble_px / 2, at.y - data.rubble_px / 2, data.rubble_px, data.rubble_px),
				data.rubble_seconds * TICKS_PER_SECOND, data.rubble_max)
		for j in fighters.size():
			var t := fighters[j]
			if (j == p.owner or t.lies_dead() or t.stats.replica
					or not can_strike(shooter, t)):
				continue
			var d := t.pos - p.pos
			var reach := (data.burst_radius + t.stats.radius()) * UNITS_PER_PX
			if d.x * d.x + d.y * d.y > reach * reach:
				continue
			if t.is_bones() or t.is_tombstone():
				results.append({"type": "bones", "attacker": p.owner, "target": j})
			elif t.is_invulnerable() or t.airborne_ticks > 0:
				events.append({"type": "evade", "attacker": p.owner, "target": j})
			else:
				var away := Facing.from_offset(d.x, d.y)
				results.append({"type": _defense_type(t, p.pos), "attacker": p.owner, "target": j,
					"action": p.action, "poise": p.poise, "facing": away if away != Facing.NONE else p.facing,
					"melee": false, "damage_milli": p.damage_milli, "serial": p.action_serial, "chain": p.chain})


## Hit-back bombs (ProjectileData.hit_back_percent): a lit bomb inside the melee hitbox of a fighter hostile to
## its owner is batted: the batter owns it, it flies back at the one who lit it and bursts soon.
func _bat_bombs(f: FighterState, index: int) -> void:
	for p in projectiles:
		var data := p.action.projectile
		if data.hit_back_percent <= 0 or p.batted or p.owner == index or p.ticks_left <= 1:
			continue
		var owner := fighters[p.owner]
		if not can_strike(f, owner) or not hitbox_contains_point(f, p.pos, data.radius):
			continue
		p.batted = true
		p.dir = unit_toward(p.pos, owner.pos)
		p.facing = Facing.from_offset(p.dir.x, p.dir.y)
		p.damage_milli = hit_damage_milli(f, f.action, true) * data.hit_back_percent / 100
		p.owner = index
		p.ticks_left = mini(p.ticks_left, data.hit_back_fuse)
		events.append({"type": "bomb_batted", "attacker": index, "target": fighters.find(owner), "pos": p.pos})


## A hazard (a dungeon's spikes) hurts fighter `index` for `damage` Health,
## whatever armor it wears. Nothing happens to one that can't be hit now.
func hazard_hit(index: int, damage: int) -> void:
	var t := fighters[index]
	if owner_net and t.stats.replica:
		if owner_hazard_sink.is_valid():
			owner_hazard_sink.call(index, damage, "")
		return
	if t.status == FighterState.Status.KO or t.is_invulnerable() or t.airborne_ticks > 0:
		return
	_take_damage(t, damage * 1000)
	events.append({"type": "hazard", "target": index, "damage": damage})
	_check_ko(t, index)


## A fighter brought to 0 Health is KO (or refilled, in the Training Room).
func _check_ko(t: FighterState, index: int) -> void:
	if t.health_milli > 0 or t.status == FighterState.Status.KO:
		return
	if CrusaderRules.on_ko(self, t, index) or ClericRules.on_ko(self, t, index):
		return
	if MonkRules.on_ko(self, t, index):
		return
	events.append({"type": "ko", "target": index})
	RangerRules.cut_on_ko(self, t)
	SignatureRules.on_ko(self, t)
	CutRulesWizard.on_ko(self, t)
	AssassinRules.on_ko(self, t, index)
	if t.stats.unit != null and t.stats.unit.death_burst_radius > 0:
		_death_burst(t, index)
	if t.unique_mask & Uniques.bit(Uniques.RISE_AGAIN) and not t.rise_used:
		# Ribcage of the Bone King: once a run, a pile of bones nothing hostile can break; it gets up after a few
		# seconds, or at once when teammates break it.
		t.rise_used = true
		t.clear_action()
		t.buffered = null
		t.buffer_ticks = 0
		t.stagger_milli = 0
		t.status = FighterState.Status.KO
		t.status_effect = null
		t.status_ticks = 0
		t.bones_unique = true
		t.bones_ticks = Uniques.value(t.stats, Uniques.RISE_AGAIN, 0) * TICKS_PER_SECOND
		t.bones_hits_left = 4
		events.append({"type": "bones", "target": index})
		return
	if t.stats.revive_ticks() > 0 and t.can_revive():
		# A race that comes back (skeletons): a pile of bones that gets up
		# after revive_ticks unless it is hit. Its loot waits for the bones.
		t.clear_action()
		t.buffered = null
		t.buffer_ticks = 0
		t.stagger_milli = 0
		t.status = FighterState.Status.KO
		t.status_effect = null
		t.status_ticks = 0
		t.bones_ticks = t.stats.revive_ticks()
		t.bones_falls += 1
		t.bones_hits_left = t.stats.unit.bones_hits if t.stats.unit else 1
		events.append({"type": "bones", "target": index})
		return
	_drop_loot(t)
	if t.stats.refill_on_ko:
		t.health_milli = t.max_health() * 1000
		t.barrier_milli = t.max_barrier() * 1000
		t.stagger_milli = 0
		t.bones_falls = 0
	else:
		t.clear_action()
		t.buffered = null
		t.buffer_ticks = 0
		t.stagger_milli = 0
		t.status = FighterState.Status.KO
		t.status_effect = null
		t.status_ticks = 0
		if t.stats.tombstone:
			t.tombstone_hits_left = config.tombstone_hits
			events.append({"type": "tombstone", "target": index, "pos": t.pos})


## A hit on the pile of bones `t` (fighter `index`) breaks it: the fighter is
## defeated for good and leaves its loot (the Training Room refills it, as it
## does for any defeat).
func _break_bones(t: FighterState, index: int, attacker: int) -> void:
	if t.is_tombstone():
		_hit_tombstone(t, index, attacker)
		return
	if not t.is_bones():
		return
	if t.bones_unique:
		# A wearer's pile: enemies cannot break it, teammates get the wearer up.
		if hostile(fighters[attacker], t):
			return
		t.bones_hits_left -= 1
		if t.bones_hits_left <= 0:
			_rise(t, index)
		return
	# A big pile (a boss's) takes several hits.
	t.bones_hits_left -= 1
	if t.bones_hits_left > 0:
		events.append({"type": "bones_hit", "attacker": attacker, "target": index, "pos": t.pos,
			"left": t.bones_hits_left})
		return
	t.bones_ticks = 0
	events.append({"type": "bones_broken", "attacker": attacker, "target": index, "pos": t.pos})
	_drop_loot(t)
	if t.stats.refill_on_ko:
		t.bones_falls = 0
		_stand_up(t, t.max_health() * 1000)


## Party netcode (`owner_net`): fighter `i`'s swing reached the tombstone of `t`, another player's fighter on this screen
## (a replica). Its owner's machine decides whether it breaks, so only the poke is reported (`tombstone_poke`, read
## by OwnerSession); nothing else happens to a replica.
func _poke_replica_tombstone(f: FighterState, i: int, t: FighterState, j: int) -> void:
	if owner_net and t.is_tombstone() and not f.connected_with.has(j) and can_strike(f, t) and hitbox_contains(f, t):
		f.connected_with.append(j)
		events.append({"type": "tombstone_poke", "attacker": i, "target": j})


## A teammate's hit on the tombstone of `t` (fighter `index`): the last one
## breaks it and brings the player back where they fell, with a share of their
## Health (SimConfig.revive_health_percent) and a moment of invulnerability.
func _hit_tombstone(t: FighterState, index: int, attacker: int) -> void:
	t.tombstone_hits_left -= 1
	if t.tombstone_hits_left > 0:
		events.append({"type": "tombstone_hit", "attacker": attacker, "target": index, "pos": t.pos,
			"left": t.tombstone_hits_left})
		return
	_stand_up(t, t.max_health() * 10 * config.revive_health_percent)
	t.parry_immunity_ticks = config.revive_grace_ticks
	events.append({"type": "revive", "attacker": attacker, "target": index, "pos": t.pos})


## `t` gets up from its pile of bones after revive_ticks: with a share of its
## Health (RaceData.revive_health_percent), a full Barrier and all its dodge charges.
func _rise(t: FighterState, index: int) -> void:
	t.bones_ticks = 0
	if t.bones_unique:
		t.bones_unique = false
		_stand_up(t, t.max_health() * 10 * Uniques.value(t.stats, Uniques.RISE_AGAIN, 1))
		t.parry_immunity_ticks = config.revive_grace_ticks
		events.append({"type": "rise", "target": index})
		return
	_stand_up(t, t.max_health() * 10 * t.stats.race.revive_health_percent)
	if t.stats.unit and t.stats.unit.rise_action:
		t.boss_queue.append(t.stats.unit.rise_action)
	events.append({"type": "rise", "target": index})


func _stand_up(t: FighterState, health_milli: int) -> void:
	t.health_milli = health_milli
	t.barrier_milli = t.max_barrier() * 1000
	t.stamina_milli = t.max_stamina() * 1000
	t.stagger_milli = 0
	t.status = FighterState.Status.FREE


## What `t` leaves on the floor when it dies: a mini-boss's burst of gold
## coins, and potions (the ones its stats always drop, and one more by the
## chance of its unit type).
func _drop_loot(t: FighterState) -> void:
	var loot := config.loot
	if loot == null:
		return
	var potions := 0 if t.stats.curse_no_potions else t.stats.drop_potions
	if not t.stats.curse_no_potions and t.stats.unit and t.stats.unit.potion_drop_percent > 0 and roll_percent() < t.stats.unit.potion_drop_percent:
		potions += 1
	for k in potions:
		var kind := PickupState.Kind.HEALTH_POTION if roll_percent() < loot.health_potion_percent \
			else PickupState.Kind.MANA_POTION
		_add_pickup(kind, t.pos, 0, loot.potion_scatter_px, loot.potion_ready_ticks, loot.potion_life_ticks)
		events.append({"type": "drop", "kind": &"potion", "pos": t.pos})
	if t.stats.drop_coins > 0:
		for k in t.stats.drop_coins:
			_add_pickup(PickupState.Kind.GOLD, t.pos, t.stats.coin_value, loot.coin_scatter_px, loot.coin_ready_ticks, 0)
		events.append({"type": "drop", "kind": &"gold", "pos": t.pos, "coins": t.stats.drop_coins})


## Puts a pickup at a random spot within `scatter_px` of `from`, inside the
## arena. With more potions than the floor holds, the oldest one goes.
func _add_pickup(kind: PickupState.Kind, from: Vector2i, value: int, scatter_px: int, ready: int, life: int) -> void:
	var p := PickupState.new()
	p.kind = kind
	p.origin = from
	var offset := Vector2i(roll_range(-scatter_px, scatter_px), roll_range(-scatter_px, scatter_px)) * UNITS_PER_PX
	p.pos = Vector2i(
		clampi(from.x + offset.x, -config.arena_half_width * UNITS_PER_PX, config.arena_half_width * UNITS_PER_PX),
		clampi(from.y + offset.y, -config.arena_half_height * UNITS_PER_PX, config.arena_half_height * UNITS_PER_PX))
	p.pos = _pickup_spot(p.pos, from)
	p.value = value
	p.ready = ready
	p.life = life
	if kind != PickupState.Kind.GOLD:
		var potions: Array[int] = []
		for i in pickups.size():
			if pickups[i].kind != PickupState.Kind.GOLD:
				potions.append(i)
		if potions.size() >= config.loot.max_floor_potions:
			pickups.remove_at(potions[0])
	pickups.append(p)


## Moves a pickup out of every wall, so a fighter can always reach it. A few
## passes cover corners and thin gaps; if it still sits in a wall, it falls back
## to `fallback` (where the loot's owner stood, which is out of the walls).
func _pickup_spot(pos: Vector2i, fallback: Vector2i) -> Vector2i:
	var margin := config.loot.pickup_radius_px / 2
	for _pass in 4:
		var moved := false
		for wall in config.walls:
			var left := (wall.position.x - margin) * UNITS_PER_PX
			var right := (wall.end.x + margin) * UNITS_PER_PX
			var top := (wall.position.y - margin) * UNITS_PER_PX
			var bottom := (wall.end.y + margin) * UNITS_PER_PX
			if pos.x <= left or pos.x >= right or pos.y <= top or pos.y >= bottom:
				continue
			var out := mini(mini(pos.x - left, right - pos.x), mini(pos.y - top, bottom - pos.y))
			if out == pos.x - left:
				pos.x = left
			elif out == right - pos.x:
				pos.x = right
			elif out == pos.y - top:
				pos.y = top
			else:
				pos.y = bottom
			moved = true
		if not moved:
			return pos
	return fallback


## Pickups age, disappear when their time is up, and go to the first fighter
## that walks over one and can use it: gold anyone takes, a potion only
## whoever isn't full of what it restores.
func _advance_pickups() -> void:
	if pickups.is_empty():
		return
	var radius := config.loot.pickup_radius_px
	var kept: Array[PickupState] = []
	for p in pickups:
		p.age += 1
		if p.life > 0 and p.age >= p.life:
			continue
		if p.age >= p.ready and _taken(p, radius):
			continue
		kept.append(p)
	pickups = kept


## Whether a fighter took `p` (and what it gave them).
func _taken(p: PickupState, radius: int) -> bool:
	for i in fighters.size():
		var f := fighters[i]
		if not _collects(f):
			continue
		var d := (p.pos - f.pos) / UNITS_PER_PX
		var reach := radius + f.stats.radius()
		if d.x * d.x + d.y * d.y > reach * reach:
			continue
		match p.kind:
			PickupState.Kind.GOLD:
				gold += p.value
				events.append({"type": "pickup", "kind": &"gold", "target": i, "amount": p.value})
				return true
			PickupState.Kind.HEALTH_POTION:
				var healed := heal(f, f.max_health() * 1000 * config.loot.health_restore_percent / 100
					+ f.stats.armor_attribute(AttributeData.Effect.ADD_POTION_HEALING) * 1000)
				if healed > 0:
					events.append({"type": "pickup", "kind": &"health", "target": i, "amount": healed / 1000})
					return true
			PickupState.Kind.MANA_POTION:
				var room := f.max_mana() * 1000 - f.mana_milli
				var gained := clampi(f.max_mana() * 1000 * config.loot.mana_restore_percent / 100, 0, maxi(room, 0))
				if gained > 0:
					f.mana_milli += gained
					events.append({"type": "pickup", "kind": &"mana", "target": i, "amount": gained / 1000})
					return true
	return false


## Fighters that walk over pickups: not the computer-controlled ones (soldiers
## don't drink potions), not a KO, not a copy of someone on another screen.
func _collects(f: FighterState) -> bool:
	return f.stats.ai == null and f.stats.ai_attack_interval == 0 and not f.stats.replica \
		and f.status != FighterState.Status.KO


## Puts status effect `s` on `t`, replacing its current one. Shorter on
## higher ranks; a root does nothing while `t` is immune to roots.
func apply_status(t: FighterState, s: BuffData, longer_percent := 0, longer_hundredths := 0) -> void:
	if owner_net and t.stats.replica:
		if owner_hazard_sink.is_valid() and s.resource_path != "":
			owner_hazard_sink.call(fighters.find(t), 0, s.resource_path)
		return
	if s.rooted and t.root_immunity_ticks > 0:
		return
	if ClericRules.steady(t, s):
		return
	# Bosses can't be staggered or rooted (the stun-like statuses); slows and
	# damage over time still work.
	if (s.id == &"staggered" or s.rooted) and BossRules.is_boss(t):
		return
	var ticks := s.duration * maxi(0, 100 - t.stats.effective_rank() * config.status_rank_cut_percent) / 100
	ticks = GearCuts.more(ticks * (100 + longer_percent) / 100, longer_hundredths)
	# Steadfast attributes Reduce how long a status lasts on the wearer.
	ticks -= t.stats.armor_attribute(AttributeData.Effect.REDUCE_STATUS_TIME)
	if ticks <= 0:
		return
	t.status_effect = s
	t.status_ticks = ticks
	events.append({"type": "status", "target": fighters.find(t), "status": s.id})


## The rank index of `t` into the rank arrays: a player (no unit, Normal rank) has
## its own numbers, so this is only for monsters and ranked fighters.
func _is_player_like(t: FighterState) -> bool:
	return t.stats.unit == null and t.stats.effective_rank() == FighterStats.Rank.NORMAL


## How many frames `t` is Stunned when its poise bar breaks (0: never).
func stun_frames_of(t: FighterState) -> int:
	if BossRules.is_boss(t):
		return 0
	if _is_player_like(t):
		return config.player_stun_frames
	return config.rank_stun_frames[clampi(t.stats.effective_rank(), 0, config.rank_stun_frames.size() - 1)]


## How many frames after a stun `t` can't be stunned again.
func stun_immunity_of(t: FighterState) -> int:
	if _is_player_like(t):
		return config.player_stun_immunity_frames
	return config.rank_stun_immunity_frames[clampi(t.stats.effective_rank(), 0, config.rank_stun_immunity_frames.size() - 1)]


## The one stop a hit can cause: `t` is Stunned (a hard stop in hitstun for
## stun_frames_of), its action and queued press are lost, its bar empties; after
## it the fighter is immune for stun_immunity_of. Never a boss or a fighter still
## immune or already stunned. Returns whether it stunned.
func _stun(t: FighterState, index: int) -> bool:
	var frames := stun_frames_of(t)
	if frames <= 0 or t.stun_immunity_ticks > 0 or is_stunned(t) or _standing(t) or ClericRules.no_control(t):
		return false
	_interrupt(t, index)
	t.clear_action()
	t.buffered = null
	t.buffer_ticks = 0
	t.status = FighterState.Status.HITSTUN
	t.stunned = true
	t.stun_ticks = frames
	t.poise_milli = 0
	events.append({"type": "status", "target": index, "status": &"stunned"})
	return true


## Ends the cast `t` is in (the SF of a CAST, or a CHANNEL) and locks its Skill for
## SimConfig.interrupt_lock_frames. Does nothing for anything else or an action that isn't interruptible.
## Returns whether a cast ended. Damage alone never calls this: an Interrupt hit and a Stun do.
func _interrupt(t: FighterState, index: int) -> bool:
	if not (is_casting(t) or is_channeling(t)) or not t.action.interruptible:
		return false
	var a := t.action
	var slot := t.paid_cd_slot
	if slot >= 0 and slot < t.special_cd.size():
		t.special_cd[slot] = maxi(t.special_cd[slot], config.interrupt_lock_frames)
	t.clear_action()
	t.status = FighterState.Status.FREE
	t.buffered = null
	t.buffer_ticks = 0
	events.append({"type": "interrupted", "target": index, "action": a.id})
	return true


## Whether `f` is held by a stun right now.
func is_stunned(f: FighterState) -> bool:
	return f.stunned and f.status == FighterState.Status.HITSTUN


## One frame of `f`'s status effect: damage over time, and when it wears off,
## the immunity after a root.
func _advance_status(f: FighterState, index: int) -> void:
	if f.root_immunity_ticks > 0:
		f.root_immunity_ticks -= 1
	if f.stun_immunity_ticks > 0:
		f.stun_immunity_ticks -= 1
	if f.status_ticks <= 0:
		return
	var s := f.status_effect
	f.status_ticks -= 1
	if s.dot_damage > 0 and s.dot_interval > 0 and f.status_ticks % s.dot_interval == 0:
		var damage_milli := damage_after_defense_milli(s.dot_damage, f)
		_take_damage(f, damage_milli)
		events.append({"type": "dot", "target": index, "damage": (damage_milli + 500) / 1000, "status": s.id})
		_check_ko(f, index)
	if f.status_ticks == 0:
		if s.rooted:
			f.root_immunity_ticks = config.root_immunity_frames
		f.status_effect = null


## Fills `f`'s Super gauge for `damage_milli` of damage: `per_damage_milli`
## thousandths of a gauge point per point of damage, times the level factor,
## times the gauge's size over the base size: a bigger gauge fills as fast as a
## small one, per bar.
func _gain_super(f: FighterState, damage_milli: int, per_damage_milli: int) -> void:
	if f.status == FighterState.Status.KO:
		return
	var gain := damage_milli * per_damage_milli / 1000
	gain = gain * rules.super_gain_level_percent(f.stats) / 100 * f.stats.run_recovery_percent / 100
	var base_size := config.super_bars * config.super_bar_size * 1000
	if base_size > 0:
		gain = gain * super_max_milli(f) / base_size
	f.super_milli = mini(super_max_milli(f), f.super_milli + gain)


## Takes `damage_milli` (after armor) from `t`: the Barrier first, then
## Health. A hit bigger than the Barrier breaks it, and the rest (times the
## overflow percent) goes into Health. Any damage delays the Barrier's refill,
## unless `delays_barrier` is false (Delayed damage ticks).
## On a `staggerable` hit, Delayed damage send a share of what Health would
## take to Delayed damage instead (never of what the Barrier soaked).
## Returns what the Barrier absorbed.
func _take_damage(t: FighterState, damage_milli: int, staggerable := false, delays_barrier := true) -> int:
	if damage_milli <= 0:
		return 0
	damage_milli = ShieldRules.link(self, t, damage_milli)
	ScholarRules.note_damage(t, damage_milli)
	var absorbed := mini(t.barrier_milli, damage_milli)
	var rest := damage_milli - absorbed
	if absorbed > 0 and rest > 0:
		rest = rest * rules.barrier_overflow_percent / 100
	t.barrier_milli -= absorbed
	var glancing := t.stats.glancing_percent(rules) if staggerable else 0
	if glancing > 0 and rest > 0:
		var staggered := rest * glancing / 100
		if t.stagger_milli <= 0:
			t.stagger_ticks = rules.stagger_interval_ticks
		t.stagger_milli += staggered
		rest -= staggered
	t.health_milli = maxi(0, t.health_milli - rest)
	if t.buff != null and t.buff.crack_percent > 0:
		t.crack_milli += rest
		if t.crack_milli >= t.max_health() * 10 * t.buff.crack_percent:
			t.buff = null
			t.health_milli = mini(t.health_milli, t.max_health() * 1000)
			t.buff_ticks = 0
			t.crack_milli = 0
			events.append({"type": "shell_cracked", "target": fighters.find(t)})
	if delays_barrier and t.max_barrier() > 0:
		t.barrier_delay_ticks = rules.barrier_delay_ticks
	return absorbed


## Delayed damage: dealing `damage_milli` takes as much off `f`'s Staggered
## damage (stagger_recovery_percent of it).
func _reduce_stagger(f: FighterState, damage_milli: int) -> void:
	if f.stagger_milli > 0:
		f.stagger_milli = maxi(0, f.stagger_milli - damage_milli * rules.stagger_recovery_percent / 100)


## Heals `f` by up to `amount_milli`, to its max Health. Returns what was
## healed.
func heal(f: FighterState, amount_milli: int) -> int:
	var healed := clampi(f.max_health() * 1000 - f.health_milli, 0, amount_milli)
	f.health_milli += healed
	return healed


## `healer`'s heal of `amount_milli` on `t`: `heal`, and the Shepherd's 4-piece bonus keeps what went past full Health
## as Barrier, up to a share of `t`'s max Health. Returns what was healed (Health).
func _mend(healer: FighterState, t: FighterState, amount_milli: int) -> int:
	amount_milli = CrusaderRules.mend_amount(healer, amount_milli)
	amount_milli = MonkRules.cut_heal(healer, amount_milli)
	var before := t.health_milli
	var healed := heal(t, amount_milli)
	CrusaderRules.on_mend(self, healer, t, healed)
	UniqueRules.on_heal(self, healer, t, before)
	ScholarRules.cut_healed(self, healer, t, amount_milli)
	MonkRules.cut_healed(healer, t, amount_milli)
	var share := healer.stats.cut_rule(&"heal_overflow_barrier")
	if share > 0 and amount_milli > healed:
		var cap := t.max_health() * 10 * share
		t.barrier_milli = mini(maxi(cap, t.barrier_milli), t.barrier_milli + amount_milli - healed)
	return healed


## Whether Skill `a` heals (a Special that heals costs less Mana for a Shepherd): itself, or a part it brings (the second
## part of a hybrid Skill, the tile of its trail, the zone it leaves, the next link of its chain).
func _heals(a: ActionData, depth := 0) -> bool:
	if a.heal > 0 or a.ally_heal_percent > 0 or (a.projectile != null and a.projectile.heal_pulse > 0):
		return true
	if depth >= 3:
		return false
	for part in [a.part2, a.trail_action, a.after_zone, a.next_action]:
		if part != null and _heals(part, depth + 1):
			return true
	return false


## The Battle priest's 4-piece bonus: a damaging hit of `f` heals the lowest-Health living ally within the bonus's
## range (`f` itself when alone) for a share of `damage_milli`.
func _priest_heal(index: int, f: FighterState, damage_milli: int) -> void:
	var range_px := f.stats.cut_rule(&"hit_heals_ally", 0)
	var percent := f.stats.cut_rule(&"hit_heals_ally", 1)
	if range_px <= 0 or percent <= 0 or damage_milli <= 0:
		return
	var best := index
	var reach := range_px * UNITS_PER_PX
	for j in fighters.size():
		var t := fighters[j]
		if j == index or hostile(f, t) or t.stats.replica or t.lies_dead() or t.status == FighterState.Status.KO or t.health_milli <= 0:
			continue
		var d := t.pos - f.pos
		if d.x * d.x + d.y * d.y > reach * reach:
			continue
		if t.health_milli < fighters[best].health_milli:
			best = j
	var healed := _mend(f, fighters[best], damage_milli * percent / 100)
	if healed > 0:
		if best != index:
			add_heal_threat(index, healed)
		events.append({"type": "heal", "target": best, "amount": (healed + 500) / 1000, "healer": index, "action": &"battle_priest"})


## Delayed damage: every stagger_interval_ticks, `f` takes
## stagger_tick_percent of it (at least stagger_min_tick_damage, at most all
## that's left), past armor: the Barrier takes it first, then Health. It
## doesn't delay the Barrier's refill.
func _advance_stagger(f: FighterState, index: int) -> void:
	if f.stagger_milli <= 0:
		return
	f.stagger_ticks -= 1
	if f.stagger_ticks > 0:
		return
	f.stagger_ticks = rules.stagger_interval_ticks
	var tick := mini(f.stagger_milli, maxi(f.stagger_milli * rules.stagger_tick_percent / 100,
		rules.stagger_min_tick_damage * 1000))
	f.stagger_milli -= tick
	_take_damage(f, tick, false, false)
	events.append({"type": "stagger", "target": index, "damage": (tick + 500) / 1000})
	_check_ko(f, index)


## A Block fills the Super gauge as if it had dealt part of the blocked hit's damage.
func _fill_from_block(t: FighterState, damage_milli: int) -> void:
	_gain_super(t, damage_milli * config.block_gauge_percent / 100, config.super_gain_milli_per_damage)


## The attacker of a blocked melee hit: its poise bar takes the hit's poise
## damage, and a full bar stuns it through the stun function (bosses are never
## stunned, and its immunity applies).
func _punish_blocked(f: FighterState, poise_level: int) -> void:
	if BossRules.is_boss(f) or f.status == FighterState.Status.KO:
		return
	if f.stun_immunity_ticks <= 0:
		f.poise_milli += poise_damage_milli(f, poise_level) * config.block_poise_percent / 100
	f.poise_delay_ticks = config.poise_drain_delay_frames
	if f.poise_milli >= poise_max_of(f) * 1000:
		_stun(f, fighters.find(f))


## How `t` takes an attack coming from `from_pos`: "parry" during a parry's
## AF (from any direction), "guard" for a boss's shield wall, else "hit".
func _defense_type(t: FighterState, from_pos: Vector2i) -> String:
	if t.is_blocking() or ShieldRules.charge_guards(t, from_pos):
		return "parry"
	var d := from_pos - t.pos
	if t.guards_from(Facing.from_offset(d.x, d.y)):
		return "guard"
	return "hit"


## Pushes `t` back (or pulls it in) along the attacker's (or projectile's) facing.
func _push(t: FighterState, facing: int, a: ActionData, distance_px := -999999) -> void:
	# A boss is never moved by a hit, a pull or a push (Ricardo, 2026-11-05).
	_push_by(t, facing, a.push_distance if distance_px == -999999 else distance_px, a.push_frames)


## The push of hit `r` (by `f` with `a`) on `t`. A planted zone's pull (a Black Hole, a Gravity Well, a Hurricane:
## a negative push from a shot that does not move) draws the target toward the zone's centre and stops there, not
## toward the caster along the shot's heading, which drags the target out of the zone it should be held in.
func _push_hit(t: FighterState, r: Dictionary, a: ActionData, f: FighterState) -> void:
	var px := ShieldRules.push_px(f, a)
	if px < 0 and r.has("projectile") and r.projectile.action.projectile != null and r.projectile.action.projectile.speed == 0:
		var d: Vector2i = t.pos - r.projectile.pos
		var dist := isqrt(d.x * d.x + d.y * d.y) / UNITS_PER_PX
		if dist <= 0:
			return
		_push(t, Facing.from_offset(d.x, d.y), a, -mini(-px, dist))
		return
	_push(t, r.facing, a, px)


func _push_by(t: FighterState, facing: int, distance_px: int, frames: int) -> void:
	if BossRules.is_boss(t) or _standing(t):
		return
	# A hit that pushes nothing leaves a slide already under way (a Gravity Well pull, a Lash pull) alone.
	if distance_px == 0 and t.push_done < t.push_frames:
		return
	t.push_total = Facing.VECTORS[facing] * distance_px * UNITS_PER_PX / Facing.SCALE
	t.push_frames = maxi(1, frames)
	t.push_done = 0


## The public part of a hit result, for the view.
static func _event(r: Dictionary) -> Dictionary:
	return {"type": r.type, "attacker": r.attacker, "target": r.target, "action": r.action.id,
		"poise": r.poise, "gauge": r.action.is_gauge_move}


# --- Self effects ---

## Applies an action's self buff and heal on its first active frame. Once:
## a melee hit on that frame freezes the user on it (hitstop), and `contact`
## keeps the effects from applying again when the freeze ends.
func _apply_self_effects() -> void:
	for i in fighters.size():
		var f := fighters[i]
		if (f.status != FighterState.Status.ACTION or f.hitstop_ticks > 0
				or f.action_tick != f.action.startup or f.contact):
			continue
		if f.action.self_buff:
			apply_buff(f, f.action.self_buff)
			if f.action.buff_radius > 0:
				_buff_allies(i, f.pos, f.action.buff_radius, f.action.buff_ally if f.action.buff_ally != null else (f.action.ally_buff if f.action.ally_buff != null else f.action.self_buff))
		if f.action.raise_fallen > 0:
			BossRules.raise_fallen(self, i, f)
		if f.action.sacrifice_raised_percent > 0:
			BossRules.sacrifice(self, i, f)
		if f.action.shatter_walls:
			shatter_ice_walls(i, f.action.shatter_damage, f.action.shatter_radius)
		if f.action.summon_count > 0:
			var tempered := BossRules.tempered(self, f)
			events.append({"type": "summon", "fighter": i,
				"unit": f.action.summon_tempered_unit if tempered else f.action.summon_unit,
				"count": f.action.summon_count, "action": f.action.id, "tempered": tempered})
		if f.action.heal > 0:
			_cast_heal(i, f, 100)
		if f.action.area_ally_buff != null:
			_buff_allies_in_area(i, f)
		if f.action.taunt_all_ticks > 0:
			for j in fighters.size():
				var t := fighters[j]
				if j != i and hostile(f, t) and not t.lies_dead() and t.status != FighterState.Status.KO and not t.stats.replica:
					_taunt(t, i, f.action.taunt_all_ticks)
		if f.action.rift_px > 0:
			_raise_rift(f)
		if f.action.line_count > 0 and f.action.line_tile != null and f.action.line_tile.projectile != null:
			_lay_lines(i, f)
		if f.action.pulses > 0:
			f.pulse_left = f.action.pulses
			f.pulse_ticks = maxi(1, f.action.pulse_interval)
			f.pulse_action = f.action
		RangerRules.on_active(self, i, f)
		ClericRules.on_active(self, i, f)
		if f.action.after_zone != null and f.action.after_zone.projectile != null and not f.action.trap_at_end and not f.action.after_zone_at_end:
			_leave_zone(i, f)
		if f.action.line_zone != null and f.action.projectile == null:
			_lay_line_zones(i, f)
		if f.action.carry_ticks > 0:
			f.carry_ticks = f.action.carry_ticks
		if f.action.is_special and _burns(f.action):
			_relight(i)


## The heal of `f`'s (fighter `i`) current Skill, `scale_percent` of its size (a channel's pulses): on the aimed
## ally or on `f`, then the chain, or the party within heal_radius, then the burn. The capstones' rules are on
## ActionData (heal_chain, heal_burn, low_heal_bonus_percent, heal_others_only).
func _cast_heal(i: int, f: FighterState, scale_percent: int, skill: ActionData = null) -> void:
	var a := skill if skill != null else f.action
	var amount := skill_heal_milli(f, a, a.heal) * scale_percent / 100
	var who := f.heal_target if f.heal_target >= 0 and f.heal_target < fighters.size() else i
	if who != i and (fighters[who].health_milli <= 0 or fighters[who].lies_dead()):
		who = i
	var healed_at: Array = []
	if not (a.heal_others_only and who == i):
		var t := fighters[who]
		var boosted := _low_heal_amount(t, amount, a)
		var healed := _mend(f, t, boosted)
		events.append({"type": "heal", "target": who, "amount": (healed + 500) / 1000, "action": a.id, "caster": i})
		healed_at.append([t.pos, boosted])
	var wave := CrusaderRules.heal_radius(self, f, a)
	if wave > 0:
		events.append({"type": "heal_wave", "fighter": i, "pos": f.pos, "radius": wave, "action": a.id})
		_heal_allies(i, f.pos, wave, amount, false, healed_at, a)
	elif a.heal_chain > 0:
		_heal_chain(i, who, amount, healed_at)
	if ScholarRules.burn_percent(f, a) > 0:
		_heal_burn(i, healed_at)


## `amount_milli` for healing `t` with `a`: more when `t` is under the low Health line.
func _low_heal_amount(t: FighterState, amount_milli: int, a: ActionData) -> int:
	if a.low_heal_bonus_percent > 0 and t.health_milli * 100 < t.max_health() * 1000 * config.low_heal_health_percent:
		return amount_milli * (100 + a.low_heal_bonus_percent) / 100
	return amount_milli


## The heal jumps from fighter `from` to the nearest ally not healed yet within SimConfig.heal_chain_range_px of
## the last one healed, `heal_chain` times, each link `heal_chain_falloff` percent weaker.
func _heal_chain(i: int, from: int, amount_milli: int, healed_at: Array) -> void:
	var f := fighters[i]
	var a := f.action
	var linked: Array[int] = [from]
	var at := fighters[from].pos
	var reach := config.heal_chain_range_px * UNITS_PER_PX
	for k in a.heal_chain:
		amount_milli = amount_milli * (100 - a.heal_chain_falloff) / 100
		var best := -1
		var best_d2 := 0
		for j in fighters.size():
			var c := fighters[j]
			if linked.has(j) or _unhealable(f, c):
				continue
			var d := c.pos - at
			var d2 := d.x * d.x + d.y * d.y
			if d2 > reach * reach or (best != -1 and d2 >= best_d2):
				continue
			best = j
			best_d2 = d2
		if best == -1:
			return
		var t := fighters[best]
		var boosted := _low_heal_amount(t, amount_milli, a)
		var healed := _mend(fighters[i], t, boosted)
		add_heal_threat(i, healed)
		events.append({"type": "heal", "target": best, "amount": (healed + 500) / 1000, "healer": i, "action": a.id})
		healed_at.append([t.pos, boosted])
		linked.append(best)
		at = t.pos


## Heal burn: every enemy within SimConfig.heal_burn_radius_px of someone this heal reached takes
## `heal_burn_percent` of the biggest such heal (after its armor) and the Skill's burn status, once.
func _heal_burn(i: int, healed_at: Array) -> void:
	var f := fighters[i]
	var a := f.action
	var reach := config.heal_burn_radius_px * UNITS_PER_PX
	for j in fighters.size():
		var t := fighters[j]
		if j == i or t.stats.replica or t.lies_dead() or t.status == FighterState.Status.KO or t.health_milli <= 0 \
				or not can_strike(f, t) or t.is_invulnerable():
			continue
		var worst := 0
		for h in healed_at:
			var d: Vector2i = t.pos - h[0]
			if d.x * d.x + d.y * d.y <= reach * reach:
				worst = maxi(worst, h[1])
		if worst <= 0:
			continue
		var damage_milli := after_defense_milli(worst * ScholarRules.burn_percent(f, a) / 100, t)
		var absorbed := _take_damage(t, damage_milli, true)
		add_threat(t, i, damage_milli)
		events.append({"type": "hit", "attacker": i, "target": j, "action": a.id, "poise": 0, "gauge": false,
			"damage": (damage_milli + 500) / 1000, "lightning": false, "hitstop": 0, "melee": false,
			"barrier": (absorbed + 500) / 1000})
		if t.health_milli > 0 and a.heal_burn_status != null:
			apply_status(t, a.heal_burn_status, 0, f.stats.cut_line(GearCuts.CONTROL))
		_check_ko(t, j)


## `self_buff` also on every ally of fighter `i` within `radius_px` of `at` (the buff capstone).
func _buff_allies(i: int, at: Vector2i, radius_px: int, buff: BuffData) -> void:
	var f := fighters[i]
	var reach := radius_px * UNITS_PER_PX
	for j in fighters.size():
		var t := fighters[j]
		if j == i or _unhealable(f, t):
			continue
		var d := t.pos - at
		if d.x * d.x + d.y * d.y <= reach * reach:
			apply_buff(t, buff)


## `area_ally_buff` (a status) on every ally of `f`, the user too, in its hit area.
func _buff_allies_in_area(i: int, f: FighterState) -> void:
	var centre := area_centre(f)
	var radius := area_radius_of(f)
	for j in fighters.size():
		var t := fighters[j]
		if t.stats.replica or t.lies_dead() or t.status == FighterState.Status.KO or t.health_milli <= 0 or (j != i and hostile(f, t)):
			continue
		var d := t.pos - centre
		var reach := (radius + t.stats.radius()) * UNITS_PER_PX
		if d.x * d.x + d.y * d.y <= reach * reach:
			apply_status(t, f.action.area_ally_buff)


## A Skill's heal for `f` (Health x 1000): `base` grown by Spirit (the school rate),
## with the Skill's Upgrade levels and Increase Skill healing attributes.
func skill_heal_milli(f: FighterState, a: ActionData, base: int) -> int:
	return (base * 1000 * cast_power_percent(a) / 100 * spell_factor_permille(f, a) / _heal_base_permille(a) * rules.heal_permille(f.stats, _heal_stats(f, a)) / 1000 * gear_level_percent(f, a) / 100
		* (100 + weapon_attribute(f, AttributeData.Effect.INCREASE_SKILL_HEALING)) / 100
		* (GearCuts.FULL + f.stats.cut_line(GearCuts.HEALING)) / GearCuts.FULL)


## What a typed heal's Spell power factor is divided by (a tier 1 caster weapon heals x1.00); Skills with no Magic or
## Holy type are not divided (their factor is 1000).
func _heal_base_permille(a: ActionData) -> int:
	if a.required_class == ActionData.WeaponClass.MAGIC or a.required_class == ActionData.WeaponClass.HOLY:
		return rules.heal_spell_power_base_permille
	return 1000


## The stats that grow a heal: Spirit, or the two stats of a hybrid Skill (two nonzero requirements).
func _heal_stats(f: FighterState, a: ActionData) -> Array:
	var keys := school_stats_of_action(f, a)
	return keys if keys.size() == 2 else [&"spirit"]


## A party heal: heals by `amount_milli` every ally of fighter `i` within
## `radius_px` of `at` (and `i` too when `with_self`) who stands.
func _heal_allies(i: int, at: Vector2i, radius_px: int, amount_milli: int, with_self: bool, healed_at: Array = [], bonus_from: ActionData = null) -> void:
	var f := fighters[i]
	var reach := radius_px * UNITS_PER_PX
	for j in fighters.size():
		var t := fighters[j]
		if j == i and not with_self:
			continue
		if j != i and hostile(f, t):
			continue
		if t.stats.replica or t.lies_dead() or t.status == FighterState.Status.KO or t.health_milli <= 0:
			continue
		var d := t.pos - at
		if d.x * d.x + d.y * d.y > reach * reach:
			continue
		var amount := _low_heal_amount(t, amount_milli, bonus_from) if bonus_from != null else amount_milli
		var healed := _mend(f, t, amount)
		healed_at.append([t.pos, amount])
		if j != i:
			add_heal_threat(i, healed)
		events.append({"type": "heal", "target": j, "amount": (healed + 500) / 1000, "healer": i,
			"action": fighters[i].action.id if fighters[i].action != null else &""})


## Healing zones (ProjectileData.heal_pulse) heal their owner's side inside
## them as they land and every heal_interval frames after.
func _pulse_heal_zones() -> void:
	for p in projectiles:
		var data := p.action.projectile
		CrusaderRules.pulse(self, p, data)
		SignatureRules.well(self, p, data)
		if data.heal_pulse <= 0 or data.heal_interval <= 0:
			continue
		if (data.lifetime + p.life_extra - p.ticks_left) % data.heal_interval != 0:
			continue
		var owner := fighters[p.owner]
		if owner.lies_dead():
			continue
		ScholarRules.cut_familiar_burn(self, p, owner, data)
		if data.follows_ally:
			var j := follow_target(p)
			var healed := _mend(owner, fighters[j], skill_heal_milli(owner, p.action, data.heal_pulse))
			if j != p.owner:
				add_heal_threat(p.owner, healed)
			events.append({"type": "heal", "target": j, "amount": (healed + 500) / 1000, "healer": p.owner, "action": p.action.id})
			continue
		events.append({"type": "heal_wave", "fighter": p.owner, "pos": p.pos, "radius": data.radius,
			"action": p.action.id})
		_heal_allies(p.owner, p.pos, CrusaderRules.zone_radius(self, owner, data.radius), skill_heal_milli(owner, p.action, data.heal_pulse), true)


## Whether `f` stands on ground where the config's walking speed Increase
## does not apply.
func _walk_speed_exempt(f: FighterState) -> bool:
	var p := f.pos / UNITS_PER_PX
	for r in config.walk_speed_exempt:
		if r.has_point(p):
			return true
	return false


## Movement speed in pixels per second, with any buff.
func move_speed_of(f: FighterState) -> int:
	var speed := f.stats.move_speed
	speed = speed * f.stats.speed_percent() / 100
	speed += f.stats.armor_attribute(AttributeData.Effect.ADD_MOVE_SPEED)
	if f.momentum_ticks > 0:
		speed = speed * (100 + f.stats.worn_attribute(AttributeData.Effect.INCREASE_MOMENTUM_SPEED)) / 100
	if config.walk_speed_increase_percent != 0 and not _walk_speed_exempt(f):
		speed = speed * (100 + config.walk_speed_increase_percent) / 100
	if f.status_effect:
		speed = speed * f.status_effect.move_speed_percent / 100
	if f.whiteout_ticks > 0:
		speed = speed * 85 / 100
	if f.molt_cracks > 0:
		speed = speed * (100 + BossRules.molt_percent(f)) / 100
	return speed * f.buff.move_speed_percent / 100 if f.buff else speed


# --- Projectiles ---

## Fires the projectile of any action on its first active frame.
func _spawn_projectiles() -> void:
	for i in fighters.size():
		var f := fighters[i]
		if (f.status != FighterState.Status.ACTION or f.action.projectile == null
				or f.hitstop_ticks > 0 or f.action_tick != f.action.startup
				or f.projectile_serial == f.action_serial):
			continue
		f.projectile_serial = f.action_serial
		var data := f.action.projectile
		var p := ProjectileState.new()
		p.owner = i
		p.action = f.action
		p.action_serial = f.action_serial
		p.facing = f.facing
		p.poise = attack_poise(f)
		p.speed_percent = 100 + attack_attribute(f, f.action, AttributeData.Effect.INCREASE_PROJECTILE_SPEED)
		p.damage_milli = RangerRules.charged(f, hit_damage_milli(f, f.action, false))
		# A familiar is a summon: the Summons line of a gear cut raises its damage. A ground zone lasts longer by the Control line.
		if data.familiar:
			p.damage_milli = GearCuts.more(p.damage_milli, f.stats.cut_line(GearCuts.SUMMONS))
		p.ticks_left = data.lifetime
		if data.is_zone():
			p.life_extra = GearCuts.more(data.lifetime, f.stats.cut_line(GearCuts.CONTROL)) - data.lifetime
			p.ticks_left += p.life_extra
		AssassinRules.cut_shade(f, data, p)
		p.hits_left = data.max_hits
		p.pos = f.pos + Facing.VECTORS[f.facing] * _spawn_px(f, data) * UNITS_PER_PX / Facing.SCALE
		# Migration: the first run remembers where it set off, the runs after it set off from there again.
		if f.action.rerun_replay:
			p.pos = f.path_origin
		elif f.action.rerun_mark:
			f.path_origin = p.pos
		var first_target: FighterState = null
		if is_ground_cast(f.action):
			var spot := ground_cast_target(f, data.spawn_distance)
			if spot != null:
				p.pos = spot.pos
				first_target = spot
		elif aim_assisted(f, f.action):
			var t := aim_target(f)
			if t != null:
				var toward := unit_toward(p.pos, t.pos)
				# Never turns the shot back on itself, nor through a wall.
				if (toward.x * Facing.VECTORS[f.facing].x + toward.y * Facing.VECTORS[f.facing].y > 0
						and _line_clear(p.pos, t.pos)):
					p.dir = toward
					p.facing = Facing.from_offset(toward.x, toward.y)
					first_target = t
		if data.rain_count > 0:
			_rain(p, f)
		elif data.motion != ProjectileData.Motion.STRAIGHT:
			_launch_orbiters(p, f)
		else:
			if f.action.flank_px > 0:
				# Spirit bulls: two shots, one to each side of the user (none in the middle).
				p.dir = Vector2i.ZERO
				p.facing = f.facing
				var ahead: Vector2i = Facing.VECTORS[p.facing]
				var side := Vector2i(-ahead.y, ahead.x) * (f.action.flank_px * UNITS_PER_PX) / Facing.SCALE
				var twin := _copy_shot(p)
				p.pos += side
				twin.pos -= side
				p.damage_milli = p.damage_milli * f.action.flank_percent / 100
				twin.damage_milli = p.damage_milli
				projectiles.append(p)
				projectiles.append(twin)
				continue
			var extra := _extra_shots(f, i, p, first_target)
			if GladiatorRules.shots(f, f.action) > 1 and (f.action.shot_fan or f.action.shot_ring or not extra.is_empty()):
				p.damage_milli = p.damage_milli * GladiatorRules.shot_percent(f, f.action) / 100
			projectiles.append(p)
			projectiles.append_array(extra)
			RangerRules.cut_volley(self, f, p)
			if f.action.twin_px > 0:
				projectiles.append(_twin_of(p, f.action))
			if f.carry_ticks > 0 and f.action.is_special and not f.action.is_gauge_move and f.action.carry_ticks == 0:
				_carry_on(i, f, p)
		if f.action.companion != null and not f.action.companion_at_end and f.action.asn_where == 0:
			_spawn_tile(i, f, f.action.companion, p.pos)
		if f.action.line_zone != null:
			_lay_line_zones(i, f)
		GladiatorRules.on_shot(self, f, p)
		if data.familiar:
			_dismiss_old_familiars(i, data.orbit_count)


## A capstone's extra shots (ActionData.shots) beside the first shot `p` of fighter `f` (index `i`), each already at
## `shot_percent` of its damage: a fan turns each `SimConfig.shot_fan_*` apart (the first stays in the middle); else
## each lands on or flies at the next nearest distinct enemy in range (not `first_target`, which `p` already goes
## for), as many as there are. Empty when the Skill has no shots.
func _extra_shots(f: FighterState, i: int, p: ProjectileState, first_target: FighterState) -> Array[ProjectileState]:
	var out: Array[ProjectileState] = []
	var a := f.action
	var data := a.projectile
	var shots := GladiatorRules.shots(f, a)
	var shot_percent := GladiatorRules.shot_percent(f, a)
	if shots < 2:
		return out
	if a.shot_ring:
		# Full Circle: the shots fly all the way round, the 8 directions shared out between them
		for k in range(1, a.shots):
			var d: Vector2i = Facing.VECTORS[(p.facing + Facing.VECTORS.size() * k / a.shots) % Facing.VECTORS.size()]
			var q := _copy_shot(p)
			q.dir = d
			q.facing = Facing.from_offset(d.x, d.y)
			q.damage_milli = p.damage_milli * a.shot_percent / 100
			out.append(q)
		return out
	if a.shot_fan:
		var base := p.dir if p.dir != Vector2i.ZERO else Facing.VECTORS[p.facing]
		for k in range(1, shots):
			var d := base
			for _turn in (k + 1) / 2:
				d = _turned(d, 1 if k % 2 == 1 else -1)
			var q := _copy_shot(p)
			q.dir = d
			q.facing = Facing.from_offset(d.x, d.y)
			q.damage_milli = p.damage_milli * shot_percent / 100
			out.append(q)
		return out
	var ground := is_ground_cast(a)
	var range_px := f.stats.scaled(data.spawn_distance) if ground else data.speed * data.lifetime / TICKS_PER_SECOND + data.radius
	var chosen: Array[FighterState] = []
	if first_target != null:
		chosen.append(first_target)
	for _k in shots - 1:
		var best: FighterState = null
		var best_d2 := 0
		for t in fighters:
			if t == f or chosen.has(t) or t.lies_dead() or t.status == FighterState.Status.KO or t.stats.replica or not hostile(f, t):
				continue
			var d := t.pos - f.pos
			var d2 := d.x * d.x + d.y * d.y
			var reach := (range_px + t.stats.radius()) * UNITS_PER_PX
			if d2 > reach * reach or not _line_clear(f.pos, t.pos) or (best != null and d2 >= best_d2):
				continue
			best = t
			best_d2 = d2
		if best == null:
			break
		chosen.append(best)
		var q := _copy_shot(p)
		if ground:
			q.pos = best.pos
		else:
			var toward := unit_toward(p.pos, best.pos)
			q.dir = toward
			q.facing = Facing.from_offset(toward.x, toward.y)
		out.append(q)
	for q in out:
		q.damage_milli = p.damage_milli * shot_percent / 100
	return out


## `d` (a Facing.SCALE long vector) turned one fan step, `way` 1 clockwise or -1 against, in integers.
func _turned(d: Vector2i, way: int) -> Vector2i:
	var sn := way * config.shot_fan_sin_permille
	var cs := config.shot_fan_cos_permille
	return Vector2i((d.x * cs - d.y * sn) / 1000, (d.x * sn + d.y * cs) / 1000)


func _copy_shot(p: ProjectileState) -> ProjectileState:
	var q := ProjectileState.new()
	q.owner = p.owner
	q.action = p.action
	q.action_serial = p.action_serial
	q.facing = p.facing
	q.dir = p.dir
	q.poise = p.poise
	q.speed_percent = p.speed_percent
	q.damage_milli = p.damage_milli
	q.ticks_left = p.ticks_left
	q.hits_left = p.hits_left
	q.pos = p.pos
	return q


## A rain (ProjectileData.rain_count): the projectile `p` falls once on each hostile fighter in turn, and the rest
## at random spots round the user `f`, kept inside the arena.
func _rain(p: ProjectileState, f: FighterState) -> void:
	var data := p.action.projectile
	var foes: Array[FighterState] = []
	for t in fighters:
		if t != f and not t.lies_dead() and t.status != FighterState.Status.KO and hostile(f, t) and not t.stats.replica:
			foes.append(t)
	var origin := p.pos
	var blank := StateUtil.read(p)
	# A wall's openings: one in each equal stretch of the lane, where the dice put it.
	var open: Array[int] = []
	if data.rain_lane_wall and data.rain_gaps > 0:
		var stretch := data.rain_count / data.rain_gaps
		for g in data.rain_gaps:
			var first := g * stretch + roll_range(0, maxi(0, stretch - data.rain_gap_width))
			for w in data.rain_gap_width:
				open.append(first + w)
	for k in data.rain_count:
		if open.has(k):
			continue
		var drop: ProjectileState = p if k == 0 else ProjectileState.new()
		if k > 0:
			StateUtil.write(drop, blank)
		if data.rain_lane_px > 0:
			var lane: Vector2i = Facing.VECTORS[posmod(f.facing + data.rain_lane_turn, Facing.VECTORS.size())]
			var mid: Vector2i = foes[0].pos if not foes.is_empty() else f.pos
			if data.rain_lane_wall:
				mid = origin
			drop.pos = mid + lane * ((2 * k - data.rain_count + 1) * data.rain_lane_px * UNITS_PER_PX / 2) / Facing.SCALE
			# No boulder starts behind a room's wall.
			if data.rain_lane_wall and not _line_clear(f.pos, drop.pos):
				continue
		elif k < foes.size():
			drop.pos = foes[k].pos
			if data.rain_follow_ticks > 0:
				drop.follows = fighters.find(foes[k])
		else:
			var r := maxi(1, data.rain_radius)
			drop.pos = f.pos + Vector2i(roll_range(-r, r), roll_range(-r, r)) * UNITS_PER_PX
		drop.pos = Vector2i(
			clampi(drop.pos.x, -config.arena_half_width * UNITS_PER_PX, config.arena_half_width * UNITS_PER_PX),
			clampi(drop.pos.y, -config.arena_half_height * UNITS_PER_PX, config.arena_half_height * UNITS_PER_PX))
		# A pool never lands on the boss's dry stone.
		if data.speed == 0 and f.floor_on and BossRules.on_dry(f, drop.pos, data.radius):
			continue
		projectiles.append(drop)


## ORBIT and SEEK projectiles (orbs around the user, familiars) start around
## their owner, `orbit_count` of them evenly spaced from its facing, and act on
## their own: they belong to no action (their hits never count for its cancels
## or its one-hit-a-target rule).
func _launch_orbiters(p: ProjectileState, f: FighterState) -> void:
	var data := p.action.projectile
	var start := facing_step(f.facing)
	var count := maxi(1, data.orbit_count)
	if data.familiar and f.action.shots > 1 and count > 1:
		# A capstone's extra familiars (Pack of Two, Twin Cubs) each deal `shot_percent` of the damage.
		p.damage_milli = p.damage_milli * f.action.shot_percent / 100
	for k in count:
		var orb := p if k == 0 else ProjectileState.new()
		if k > 0:
			StateUtil.write(orb, StateUtil.read(p))
		orb.action_serial = -1
		orb.hunt_slot = k
		orb.angle = posmod(start + k * ORBIT_STEPS / count, ORBIT_STEPS)
		orb.pos = f.pos + orbit_offset(orb.angle, data.orbit_radius)
		projectiles.append(orb)


## The step of ORBIT_STEPS a facing points at (0 = east, clockwise, y down).
static func facing_step(facing: int) -> int:
	var v: Vector2i = Facing.VECTORS[facing]
	var best := 0
	var best_dot := -2000000
	for k in ORBIT_STEPS:
		var dot := v.x * ORBIT_COS[k] + v.y * orbit_sin(k)
		if dot > best_dot:
			best = k
			best_dot = dot
	return best


## sin(k / ORBIT_STEPS of a turn) x 1000.
static func orbit_sin(k: int) -> int:
	return ORBIT_COS[posmod(k - ORBIT_STEPS / 4, ORBIT_STEPS)]


## Sim units from an owner's center to step `k` of a circle `radius_px` wide.
static func orbit_offset(k: int, radius_px: int) -> Vector2i:
	return Vector2i(ORBIT_COS[posmod(k, ORBIT_STEPS)], orbit_sin(k)) * radius_px * UNITS_PER_PX / 1000


## A fighter keeps at most config.familiars_per_player familiars: the oldest
## go away (they fade at the end of this tick).
func _dismiss_old_familiars(owner: int, allowed := 0) -> void:
	var mine: Array[ProjectileState] = []
	for p in projectiles:
		if p.owner == owner and p.action.projectile.familiar and p.ticks_left > 1:
			mine.append(p)
	for k in maxi(0, mine.size() - maxi(config.familiars_per_player + CutRulesWizard.extra_familiars(fighters[owner]), allowed)):
		mine[k].ticks_left = 1


## Marks `t` (the Ranger's unique): a stronger Mark replaces a weaker one, an
## equal one only lasts longer. Marks never stack.
func mark(t: FighterState, percent: int, frames: int, heal_percent := 0) -> void:
	if percent > t.mark_percent or (percent == t.mark_percent and frames > t.mark_ticks):
		t.mark_heal_percent = maxi(heal_percent, t.mark_heal_percent if percent == t.mark_percent else 0)
		t.mark_percent = percent
		t.mark_ticks = frames


## The percent of damage `t`'s hyperarmor stops: its running action's, while
## that action lasts (startup, active and recovery). 0 = none.
func hyperarmor_of(t: FighterState) -> int:
	var own := 0
	if t.status == FighterState.Status.ACTION and t.action != null:
		own = t.action.hyperarmor_percent
	# Consecration: its owner standing in the burning ground.
	var index := -1
	for p in projectiles:
		var zone := p.action.projectile.hyperarmor_percent
		if zone <= own:
			continue
		if index < 0:
			index = fighters.find(t)
		if p.owner != index and not (p.action.projectile.shelters_allies and not hostile(fighters[p.owner], t)):
			continue
		var reach := (p.action.projectile.radius + t.stats.radius()) * UNITS_PER_PX
		var d := t.pos - p.pos
		if d.x * d.x + d.y * d.y <= reach * reach:
			own = zone
	return own



## Carpets: an action with a trail_action lays its planted projectile where
## the user stands every trail_interval frames of its active frames.
func _lay_trails() -> void:
	for i in fighters.size():
		var f := fighters[i]
		if f.status != FighterState.Status.ACTION or f.hitstop_ticks > 0:
			continue
		var a := f.action
		if a.trail_action == null or a.trail_action.projectile == null or a.trail_interval <= 0:
			continue
		var into := f.action_tick - a.startup
		# A swept beam (ActionData.sweep_ticks) goes on firing slices through its recovery.
		var fires := a.active + (a.recovery if a.sweep_ticks > 0 else 0)
		if into < 0 or into >= fires or into % a.trail_interval != 0 or (a.sweep_ticks > 0 and into == 0):
			continue
		var tile := a.trail_action
		var p := ProjectileState.new()
		p.owner = i
		p.action = tile
		p.action_serial = -1
		p.facing = f.facing
		p.poise = tile.poise
		p.damage_milli = hit_damage_milli(f, tile, false) * DruidRules.trail_percent(f, a) / 100
		p.ticks_left = tile.projectile.lifetime
		p.hits_left = tile.projectile.max_hits
		p.pos = f.pos
		projectiles.append(p)


## A ground-cast Skill: an area planted where it is cast (a projectile that
## does not move and is no fused bomb) at a distance. That distance is its
## spell range: it lands on the nearest opponent inside it, else at the
## fixed distance.
func is_ground_cast(a: ActionData) -> bool:
	var data := a.projectile
	return (data != null and data.speed == 0 and data.burst_radius == 0
			and data.spawn_distance > GROUND_CAST_MIN_DISTANCE and not a.telegraphed)


## The opponent a ground cast of `f` lands on: of those within `spell_range`
## pixels (centre to centre), inside the cone around the facing (the held
## direction) and not behind a wall, the nearest. Null with none.
## Where along its facing a projectile `data` fired by `stats` appears, in px: its own spawn distance
## plus the weapon's `projectile_offset` (the drawn hand or weapon tip), unless it is a ground cast.
static func spawn_distance_of(stats: FighterStats, data: ProjectileData) -> int:
	if data.spawn_distance > GROUND_CAST_MIN_DISTANCE or stats.weapon == null:
		return data.spawn_distance
	return data.spawn_distance + stats.weapon.projectile_offset


## How far out in front of `f` its projectile `data` appears, in px: `spawn_distance_of`, but the projectile's
## own `spawn_distance` when a hostile body stands in the way (the tip would be past or inside it), so a
## point blank shot never skips over its target.
func _spawn_px(f: FighterState, data: ProjectileData) -> int:
	var full := spawn_distance_of(f.stats, data)
	if full == data.spawn_distance:
		return full
	var dir := Facing.VECTORS[f.facing]
	for t in fighters:
		if t == f or t.lies_dead() or t.status == FighterState.Status.KO or t.stats.replica or not hostile(f, t):
			continue
		var d := t.pos - f.pos
		var along := (d.x * dir.x + d.y * dir.y) / Facing.SCALE
		if along <= 0 or along > full * UNITS_PER_PX:
			continue
		var across := absi(d.x * dir.y - d.y * dir.x) / Facing.SCALE
		if across <= (t.stats.radius() + data.radius) * UNITS_PER_PX:
			return data.spawn_distance
	return full


func ground_cast_target(f: FighterState, spell_range: int) -> FighterState:
	var range_px := f.stats.scaled(spell_range)
	var best: FighterState = null
	var best_dist := 0
	for t in fighters:
		if t == f or t.lies_dead() or t.status == FighterState.Status.KO or t.stats.replica or not hostile(f, t):
			continue
		var d := t.pos - f.pos
		var dist := isqrt(d.x * d.x + d.y * d.y)
		if dist > range_px * UNITS_PER_PX:
			continue
		if dist > 0 and _aim_score(f, t, f.facing) < config.aim_assist_cone_cos:
			continue
		if not _line_clear(f.pos, t.pos):
			continue
		if best == null or dist < best_dist:
			best = t
			best_dist = dist
	return best


func _move_projectiles() -> void:
	for p in projectiles:
		RangerRules.steer(self, p)
		if p.action.projectile.motion != ProjectileData.Motion.STRAIGHT:
			_move_orbiter(p)
			continue
		if p.follows >= 0:
			_follow_mark(p)
			continue
		if p.action.projectile.drift > 0:
			_drift(p)
			continue
		if p.action.projectile.returns:
			_turn_boomerang(p)
		# One with nobody left to hit rests where it is (see _expire_projectiles).
		elif not _projectile_has_targets(p):
			continue
		var pixels := p.action.projectile.hit_back_speed if p.batted else p.action.projectile.speed * p.speed_percent / 100
		if _in_whiteout(p):
			pixels = pixels * (100 - _whiteout_value(p, 1)) / 100
		var step := projectile_heading(p) * _units_per_tick(pixels) / Facing.SCALE
		# A rolling boulder stops at a room's wall (and leaves its rubble there, see _expire_projectiles).
		if p.action.projectile.rolls and not _line_clear(p.pos,
				p.pos + step + projectile_heading(p) * (p.action.projectile.radius * UNITS_PER_PX) / Facing.SCALE):
			p.ticks_left = mini(p.ticks_left, 1)
			continue
		p.pos += step
		if p.cooldown > 0:
			p.cooldown -= 1
		_stone_stops(p)


## A wall of stone (ActionData.blocks_shots): a moving shot of the wall's enemy that flies into one of its tiles is gone.
func _stone_stops(p: ProjectileState) -> void:
	for q in projectiles:
		if not q.action.blocks_shots or q == p or q.ticks_left <= 0 or not hostile(fighters[q.owner], fighters[p.owner]):
			continue
		var d := p.pos - q.pos
		var reach := (q.action.projectile.radius + p.action.projectile.radius) * UNITS_PER_PX
		if d.x * d.x + d.y * d.y <= reach * reach:
			p.ticks_left = 0
			return


## A mark that follows (ProjectileData.rain_follow_ticks): it stays on its fighter until its last frames, then holds
## where it is. A fighter that fell leaves it where they lie.
func _follow_mark(p: ProjectileState) -> void:
	if p.ticks_left <= p.action.projectile.rain_follow_ticks or p.follows >= fighters.size():
		p.follows = -1
		return
	var t := fighters[p.follows]
	if t.status == FighterState.Status.KO or t.lies_dead():
		p.follows = -1
		return
	p.pos = t.pos


## A boomerang (ProjectileData.returns): from half its lifetime it heads for its owner, free to hit again whoever it
## passed on the way out, and ends in the owner's hand.
func _turn_boomerang(p: ProjectileState) -> void:
	var data := p.action.projectile
	var half := data.lifetime / 2
	if p.ticks_left > half:
		return
	var owner := fighters[p.owner]
	if p.ticks_left == half:
		p.struck.clear()
		p.ignored.clear()
		p.evaded_by.clear()
		p.hits_left = data.max_hits
		events.append({"type": "boomerang_turn", "fighter": p.owner, "pos": p.pos})
	p.dir = unit_toward(p.pos, owner.pos)
	p.facing = Facing.from_offset(p.dir.x, p.dir.y)
	var d := owner.pos - p.pos
	var reach := (data.radius + owner.stats.radius()) * UNITS_PER_PX
	if d.x * d.x + d.y * d.y <= reach * reach or owner.lies_dead():
		p.ticks_left = 0


## An ORBIT projectile turns around its owner; a SEEK one (a familiar on the
## hunt) flies at the nearest opponent within its seek range, or circles its
## owner when there is none.
func _move_orbiter(p: ProjectileState) -> void:
	var data := p.action.projectile
	var owner := fighters[p.owner]
	if p.cooldown > 0:
		p.cooldown -= 1
	if data.steered and owner.held_dir != Facing.NONE and not owner.lies_dead():
		# Ridden: the owner's stick steers it (Apocalypse Dragon).
		_fly_to(p, p.pos + Facing.VECTORS[owner.held_dir] * 100 * UNITS_PER_PX / Facing.SCALE)
		return
	var prey: FighterState = null
	if data.motion == ProjectileData.Motion.SEEK:
		prey = RangerRules.spread_prey(self, p) if data.hunt_spread else (ScholarRules.jury_prey(self, p) if data.sch_jury else _seek_prey(p))
	if prey == null:
		p.angle = posmod(p.angle + data.orbit_turn, ORBIT_STEPS)
		var centre := fighters[follow_target(p)].pos if data.follows_ally else owner.pos
		var spot := centre + orbit_offset(p.angle, data.orbit_radius + owner.mnk_feed * config.mnk_feed_px)
		if data.motion == ProjectileData.Motion.ORBIT:
			p.pos = spot
			return
		_fly_to(p, spot)
		return
	_fly_to(p, prey.pos)


## Moves `p` toward `to` at its speed, stopping on it.
func _fly_to(p: ProjectileState, to: Vector2i) -> void:
	var step := _units_per_tick(p.action.projectile.speed * p.speed_percent / 100)
	var d := to - p.pos
	if d.length_squared() <= step * step:
		p.pos = to
		return
	p.dir = unit_toward(p.pos, to)
	p.facing = Facing.from_offset(p.dir.x, p.dir.y)
	p.pos += p.dir * step / Facing.SCALE


## The nearest opponent of the projectile's owner within its seek range of it.
func _seek_prey(p: ProjectileState) -> FighterState:
	var owner := fighters[p.owner]
	var reach := p.action.projectile.seek_range * UNITS_PER_PX
	var best: FighterState = null
	var best_dist := reach * reach
	var best_marked := false
	for j in fighters.size():
		var t := fighters[j]
		if j == p.owner or t.lies_dead() or t.stats.replica or not can_strike(owner, t):
			continue
		var dist := (t.pos - p.pos).length_squared()
		# A Shade hunts a Marked fighter first, wherever it is inside the seek range.
		var marked: bool = (p.action.projectile.shade and t.mark_ticks > 0) or AssassinRules.prey(p, t)
		if dist > reach * reach or (best_marked and not marked):
			continue
		if marked and not best_marked or dist <= best_dist:
			best = t
			best_dist = dist
			best_marked = best_marked or marked
	return best


## The ally a `follows_ally` familiar circles and mends: the owner's ally (the owner included) with the lowest
## Health share within `follow_range` of the owner; the owner when everyone is the same or nobody else is near.
func follow_target(p: ProjectileState) -> int:
	var owner := fighters[p.owner]
	var reach := p.action.projectile.follow_range * UNITS_PER_PX
	var best := p.owner
	var best_share := owner.health_milli * 1000 / maxi(1, owner.max_health())
	for j in fighters.size():
		var t := fighters[j]
		if j == p.owner or hostile(owner, t) or t.stats.replica or t.lies_dead() or t.status == FighterState.Status.KO 				or t.health_milli <= 0:
			continue
		var d := t.pos - owner.pos
		if d.x * d.x + d.y * d.y > reach * reach:
			continue
		var share := t.health_milli * 1000 / maxi(1, t.max_health())
		if share < best_share:
			best = j
			best_share = share
	return best


## Removes projectiles that hit something, ran out of time, left the arena or
## have nobody left to hit. When the attack's melee hitbox already hit every
## target (up close), the projectile still flies to the nearest of them (or
## stays where it started, if it began on top of it) and ends there, so it is
## seen once instead of flying on through the target and replaying the hit.
func _expire_projectiles() -> void:
	var asn_ended: Array[ProjectileState] = AssassinRules.ending(self)
	ClericRules.shot_wall(self)
	RangerRules.wall_bounces(self)
	var hw := config.arena_half_width * UNITS_PER_PX
	var hh := config.arena_half_height * UNITS_PER_PX
	var kept: Array[ProjectileState] = []
	for p in projectiles:
		p.ticks_left -= 1
		if p.ticks_left <= 0 and p.action.trap_at_end and p.action.after_zone != null and p.action.after_zone.projectile != null \
				and p.action.after_zone != p.action and not fighters[p.owner].stats.replica:
			_plant_trap_at_end(p)
		# Orbs and familiars stay their whole lifetime, but not past their owner.
		if p.action.projectile.motion != ProjectileData.Motion.STRAIGHT:
			if p.ticks_left > 0 and not fighters[p.owner].lies_dead():
				kept.append(p)
			continue
		if (p.ticks_left > 0 and absi(p.pos.x) <= hw and absi(p.pos.y) <= hh
				and (_projectile_has_targets(p) or _projectile_age(p) < PROJECTILE_LINGER_TICKS
					or p.action.projectile.heal_pulse > 0 or p.action.zone_seconds > 0
					or p.action.projectile.pulse_buff != null or p.action.projectile.pulse_status != null or p.action.projectile.guard_percent > 0
					or p.action.projectile.refill_percent > 0 or p.action.projectile.edge_root != null
					or p.action.projectile.pull_px > 0 or p.action.projectile.marker)):
			kept.append(p)
		elif p.action.projectile.rolls and p.action.projectile.rubble_px > 0 and absi(p.pos.x) <= hw and absi(p.pos.y) <= hh:
			var data := p.action.projectile
			var at := p.pos / UNITS_PER_PX
			add_rubble(Rect2i(at.x - data.rubble_px / 2, at.y - data.rubble_px / 2, data.rubble_px, data.rubble_px),
				data.rubble_seconds * TICKS_PER_SECOND, data.rubble_max)
	for p in projectiles:
		if p.action.sig_marker != null and not kept.has(p):
			SignatureRules.landed(self, p, kept)
	projectiles = kept
	AssassinRules.spawn_ended(self, asn_ended)


## Ticks since the projectile was fired (1 as it spawns, 2 once the tick ends).
func _projectile_age(p: ProjectileState) -> int:
	return p.action.projectile.lifetime + p.life_extra - p.ticks_left + 1


## True while a projectile has a fighter to hit, or one its attack's melee
## hitbox already hit that it hasn't reached yet.
func _projectile_has_targets(p: ProjectileState) -> bool:
	var ahead := projectile_heading(p)
	for j in fighters.size():
		var t := fighters[j]
		if (j == p.owner or t.lies_dead() or t.stats.replica
				or not can_strike(fighters[p.owner], t)):
			continue
		if not p.ignored.has(j):
			return true
		var d := t.pos - p.pos
		if d.x * ahead.x + d.y * ahead.y > 0 and not projectile_touches(p, t):
			return true
	return false


## The way a projectile flies: its aimed direction, else its facing's.
static func projectile_heading(p: ProjectileState) -> Vector2i:
	return p.dir if p.dir != Vector2i.ZERO else Facing.VECTORS[p.facing]


func projectile_touches(p: ProjectileState, t: FighterState) -> bool:
	var d := t.pos - p.pos
	var reach := (p.action.projectile.radius_at(_projectile_age(p) if p.action.projectile.grow_px_per_second > 0 else 0) + t.stats.radius()) * UNITS_PER_PX
	return d.x * d.x + d.y * d.y <= reach * reach


## The size of `t`'s poise bar: a player's is static; a unit has its own or
## its rank's; a poise buff adds to it. Gear and attributes never change it (no
## Stoic attribute since 2026-10-30), so PvP stays even.
func poise_max_of(t: FighterState) -> int:
	var unit := t.stats.unit
	var size := config.player_poise_max
	if unit != null and unit.poise_max > 0:
		size = unit.poise_max
	elif not _is_player_like(t):
		size = config.rank_poise_max[clampi(t.stats.effective_rank(), 0, config.rank_poise_max.size() - 1)]
	size = size * rules.coop_percent(t.stats, config.coop_poise_percent_per_player) / 100
	size = size * rules.poise_permille(t.stats) / 1000
	return size + (t.buff.poise_bonus * config.poise_buff_step if t.buff else 0)


## The lowest poise level (ActionData.Poise) whose hit fills `t`'s empty bar:
## what it flinches from at once.
func flinch_threshold(t: FighterState) -> int:
	var size := poise_max_of(t)
	for level in config.poise_damage.size():
		if config.poise_damage[level] >= size:
			return level
	return ActionData.Poise.ULTIMATE


## Poise damage (×1000) a hit of poise level `level` deals: the level's, plus
## the attacker's Strength.
func poise_damage_milli(f: FighterState, level: int) -> int:
	return (config.poise_damage[clampi(level, 0, config.poise_damage.size() - 1)]) * 1000 * rules.poise_permille(f.stats) / 1000


func apply_buff(f: FighterState, b: BuffData) -> void:
	var before := f.max_health()
	f.buff = b
	if f.max_health() > before:
		f.health_milli += (f.max_health() - before) * 1000
	f.health_milli = mini(f.health_milli, f.max_health() * 1000)
	f.buff_ticks = b.duration + f.stats.armor_attribute(AttributeData.Effect.ADD_BUFF_SECONDS) * TICKS_PER_SECOND
	if b.refill_dodge_percent > 0:
		gain_stamina(f, f.max_stamina() * 10 * b.refill_dodge_percent)


## Damage (×1000) an attack deals to `t` after its armor's defense.
func damage_after_defense_milli(damage: int, t: FighterState) -> int:
	return after_defense_milli(damage * 1000, t)


## Damage (already ×1000) after `t`'s armor's defense.
func after_defense_milli(damage_milli: int, t: FighterState) -> int:
	var after := (damage_milli * config.defense_scale / (config.defense_scale + t.stats.total_defense(rules))
		* t.stats.damage_taken_percent() / 100)
	if _standing(t):
		after = after * (100 - Uniques.value(t.stats, Uniques.STAND_GROUND, 1)) / 100
	if t.cairn_stones > 0:
		after = after * maxi(100 - t.cairn_stones * t.unique_stone_percent, 10) / 100
	if t.unique_rock_ticks > 0:
		after = after * (100 - Uniques.value(t.stats, Uniques.ROCKHIDE, 0)) / 100
	if t.buff != null and t.buff.damage_taken_percent != 100:
		after = after * t.buff.damage_taken_percent / 100
	if t.stats.has_cut_armor():
		after = GearCuts.less(after, t.stats.cut_line(GearCuts.GUARD))
	after = CrusaderRules.ward(t, after)
	after = MonkRules.cut_ward(t, after)
	return _zone_guard(t, CutRulesBarbarian.wall_guard(self, t, after))


## The Warden's 4-piece bonus: inside a ground zone of a Warden the Warden takes the first percent less damage,
## their allies the second (the best zone counts once).
func _zone_guard(t: FighterState, damage_milli: int) -> int:
	var best := SignatureRules.pages(self, t)
	for p in projectiles:
		var data := p.action.projectile
		if not data.is_zone():
			continue
		var owner := fighters[p.owner]
		var own := owner.stats.cut_rule(&"zone_guard", 0)
		if own <= 0 or owner.lies_dead() or (owner != t and hostile(owner, t)):
			continue
		var d := t.pos - p.pos
		var reach := (data.radius + t.stats.radius()) * UNITS_PER_PX
		if d.x * d.x + d.y * d.y > reach * reach:
			continue
		best = maxi(best, own if owner == t else owner.stats.cut_rule(&"zone_guard", 1))
	return damage_milli * (100 - best) / 100 if best > 0 else damage_milli


## The poise the fighter's current attack hits with: a gatling chain keeps the
## poise of its first attack that hit.
func attack_poise(f: FighterState) -> int:
	if f.action.is_gauge_move:
		return f.action.poise
	var base := f.action.poise
	# Add poise attributes raise the poise of a weapon's attacks by levels.
	return mini(base + attack_attribute(f, f.action, AttributeData.Effect.ADD_POISE), ActionData.Poise.ULTIMATE)


## The direction a hit pushes the target: the attacker's facing, or away from
## the attacker for an area attack.
func _push_facing(f: FighterState, t: FighterState) -> int:
	if f.action.area_radius > 0:
		var d := t.pos - f.pos
		var dir := Facing.from_offset(d.x, d.y)
		if dir != Facing.NONE:
			return dir
	return f.facing


## The hitbox is a rectangle in front of the attacker: from its center out to
## body radius + reach, and half_width to each side. An area attack's is a
## circle of area_radius around the attacker. Targets count as circles.
## `slide` is a pushback still to come, added to the target's position.
func hitbox_contains(f: FighterState, t: FighterState, slide := Vector2i.ZERO) -> bool:
	return hitbox_contains_point(f, t.pos + slide, t.stats.radius())


## Whether `f`'s melee hitbox reaches a body of `radius_px` at `at` (sim units).
func hitbox_contains_point(f: FighterState, at: Vector2i, radius_px: int) -> bool:
	var rel := at - area_centre(f)
	if f.action.area_radius > 0:
		var reach := (area_radius_of(f) + radius_px) * UNITS_PER_PX
		return rel.x * rel.x + rel.y * rel.y <= reach * reach
	var dir := Facing.VECTORS[f.facing]
	var forward := (rel.x * dir.x + rel.y * dir.y) / Facing.SCALE
	var lateral := absi(rel.x * dir.y - rel.y * dir.x) / Facing.SCALE
	var target_r := radius_px * UNITS_PER_PX
	var length := (f.stats.radius() + f.stats.scaled(f.action.reach) + attack_attribute(f, f.action, AttributeData.Effect.ADD_REACH)) * UNITS_PER_PX
	if (forward >= -target_r
			and forward <= length + target_r
			and lateral <= f.stats.scaled(f.action.half_width) * UNITS_PER_PX + target_r):
		return true
	# The cone: widens with the distance in front, out to the same reach.
	var cone := cone_percent_of(f.action)
	return (cone > 0 and forward > 0 and forward <= length + target_r
		and lateral <= forward * cone / 100 + target_r)


## Where `f`'s area hit is centred: on `f`, or on the ally an `at_ally` Skill was aimed at.
func area_centre(f: FighterState) -> Vector2i:
	var a := f.action
	if a != null and a.at_ally and f.heal_target >= 0 and f.heal_target < fighters.size() \
			and not fighters[f.heal_target].lies_dead() and fighters[f.heal_target].health_milli > 0:
		return fighters[f.heal_target].pos
	return f.pos


## The radius in pixels of the area action `f` is performing, with its Wide Cast attributes.
func area_radius_of(f: FighterState) -> int:
	return f.stats.scaled(f.action.area_radius + SignatureRules.charge_radius(f)) \
		* (100 + skill_attribute(f, f.action, AttributeData.Effect.INCREASE_SKILL_AREA)) / 100 * f.stats.run_area_percent / 100 \
		* BossRules.ramp_percent(f, false) / 100


## The pixels a Reach attribute adds to the melee action `f` is performing.
func reach_attribute_of(f: FighterState) -> int:
	return attack_attribute(f, f.action, AttributeData.Effect.ADD_REACH)


## The cone an action's hit also covers (see SimConfig.normal_cone_percent):
## its own (negative = none), or the default for a melee Combo chain attack.
func cone_percent_of(a: ActionData) -> int:
	if a.cone_percent != 0:
		return maxi(a.cone_percent, 0)
	if (a.kind == ActionData.Kind.ATTACK and a.gatling_slot != ActionData.GatlingSlot.NONE
			and a.area_radius <= 0 and a.projectile == null and not a.is_special and not a.is_gauge_move):
		return config.normal_cone_percent
	return 0


## Corners of the current action's hitbox in sim units, for drawing.
func hitbox_corners(f: FighterState) -> Array[Vector2i]:
	var dir := Facing.VECTORS[f.facing]
	var side := Vector2i(-dir.y, dir.x)
	var length := (f.stats.radius() + f.stats.scaled(f.action.reach) + attack_attribute(f, f.action, AttributeData.Effect.ADD_REACH)) * UNITS_PER_PX
	var half := f.stats.scaled(f.action.half_width) * UNITS_PER_PX
	var tip := f.pos + dir * length / Facing.SCALE
	var offset := side * half / Facing.SCALE
	return [f.pos - offset, tip - offset, tip + offset, f.pos + offset]


# --- Timers, regen, collisions ---

## The poise bar waits after a hit, then drains.
func _advance_poise(f: FighterState) -> void:
	if f.poise_delay_ticks > 0:
		f.poise_delay_ticks -= 1
	elif f.poise_milli > 0:
		f.poise_milli = maxi(0, f.poise_milli - config.poise_drain_per_second * 1000 / TICKS_PER_SECOND)

## A hit's threat (Ricardo, 2026-11-27): its damage times its poise damage, counted for the attacker on the target.
## A hit with `threat_poise_unit` poise (a heavy) makes its own damage in threat; one with no poise makes none.
func threat_of_hit(damage_milli: int, poise_damage_milli: int) -> int:
	return damage_milli * poise_damage_milli / (config.threat_poise_unit * 1000)


## Threat of `by` on `t` grows by `amount_milli`, times the shield percent when `by` holds a shield.
func add_threat(t: FighterState, by: int, amount_milli: int) -> void:
	if by >= 0 and by < fighters.size() and fighters[by].stats.has_cut_armor():
		amount_milli = GearCuts.more(amount_milli, fighters[by].stats.cut_line(GearCuts.THREAT))
	# Menace: a plain Increase to the threat the wielder makes (its poise damage share is in the hit).
	if by >= 0 and by < fighters.size():
		amount_milli = amount_milli * (100 + weapon_attribute(fighters[by], AttributeData.Effect.INCREASE_POISE_DAMAGE)) / 100
	if amount_milli <= 0 or by < 0 or by >= fighters.size():
		return
	while t.threat.size() < fighters.size():
		t.threat.append(0)
	if holds_shield(fighters[by]):
		amount_milli = amount_milli * config.shield_threat_percent / 100
	t.threat[by] += amount_milli


## Whether `f` holds a shield weapon (Block on Y, threat doubled).
static func holds_shield(f: FighterState) -> bool:
	return f.stats.has_shield()


## A heal on an ally adds threat on every monster already fighting (one that holds threat on someone).
func add_heal_threat(healer: int, healed_milli: int) -> void:
	var amount := healed_milli * config.threat_per_heal / 100
	if amount <= 0:
		return
	for t in fighters:
		if t.status == FighterState.Status.KO or t.dormant or not hostile(t, fighters[healer]):
			continue
		var fighting := false
		for v in t.threat:
			if v > 0:
				fighting = true
				break
		if fighting:
			add_threat(t, healer, amount)


## A taunt: the taunter's threat on `t` goes to the top plus `taunt_top_percent`, and `t` stays on it for `ticks`.
func _taunt(t: FighterState, by: int, ticks: int) -> void:
	var top := 0
	for v in t.threat:
		top = maxi(top, v)
	while t.threat.size() < fighters.size():
		t.threat.append(0)
	t.threat[by] = maxi(t.threat[by], top * (100 + config.taunt_top_percent) / 100)
	t.taunt_by = by
	t.taunt_ticks = ticks
	events.append({"type": "taunt", "attacker": by, "target": fighters.find(t)})


## Threat fades each tick (`threat_decay_percent_per_second`), a taunt runs out.
func _advance_threat(f: FighterState, index: int) -> void:
	if f.threat.is_empty() and f.taunt_ticks <= 0:
		return
	if f.taunt_ticks > 0:
		f.taunt_ticks -= 1
		if f.taunt_ticks == 0:
			f.taunt_by = -1
	for k in f.threat.size():
		var v := f.threat[k]
		if v > 0:
			f.threat[k] = v - (v * config.threat_decay_percent_per_second + 100 * TICKS_PER_SECOND - 1) / (100 * TICKS_PER_SECOND)
	threat_target(index)


## Who monster `i` goes for by threat, or -1 when none has any (the first pull keeps the aggro rule).
## A taunt holds it; otherwise the highest threat among those standing, and the one it holds now is
## dropped only for a threat `threat_switch_percent` of its own.
func threat_target(i: int) -> int:
	var f := fighters[i]
	if f.taunt_ticks > 0 and f.taunt_by >= 0 and f.taunt_by < fighters.size() \
			and fighters[f.taunt_by].status != FighterState.Status.KO and hostile(f, fighters[f.taunt_by]):
		f.threat_target = f.taunt_by
		return f.taunt_by
	var best := -1
	var best_v := 0
	for k in f.threat.size():
		if f.threat[k] > best_v and k < fighters.size() and fighters[k].status != FighterState.Status.KO \
				and hostile(f, fighters[k]) and not fighters[k].lies_dead() and fighters[k].unseen_ticks <= 0:
			best = k
			best_v = f.threat[k]
	if best == -1:
		f.threat_target = -1
		return -1
	var cur := f.threat_target
	if cur >= 0 and cur != best and cur < f.threat.size() and cur < fighters.size() \
			and fighters[cur].status != FighterState.Status.KO and f.threat[cur] > 0 \
			and best_v * 100 < f.threat[cur] * config.threat_switch_percent:
		return cur
	if cur != best:
		events.append({"type": "threat_switch", "fighter": i, "from": cur, "to": best})
	f.threat_target = best
	return best


## Whether a sleeping monster has nothing to count down or refill, so
## _advance_timers would change nothing.
func _is_resting(f: FighterState) -> bool:
	if (not f.dormant or f.status != FighterState.Status.FREE or f.hitstop_ticks != 0
			or f.parry_immunity_ticks != 0 or f.buff_ticks != 0 or f.root_immunity_ticks != 0 or f.stun_immunity_ticks != 0
			or f.status_ticks > 0 or f.stagger_milli > 0 or f.buffer_ticks != 0
			or f.barrier_delay_ticks != 0 or f.momentum_ticks != 0 or f.riposte_ticks != 0 or f.mark_ticks != 0 or f.hex_ticks != 0 or f.poise_milli != 0 or f.poise_delay_ticks != 0 or f.stats.infinite_super):
		return false
	var d := _derived(f)
	return (f.health_milli >= d[0] and f.stamina_milli >= d[5]
			and f.barrier_milli >= d[1] and f.mana_milli >= d[3] and not f.special_cd.any(func(c): return c > 0))


## [full Health, Barrier (×1000), Health regen per second (×1000), full Mana (×1000), Mana regen per second (×1000), full Stamina (×1000), Stamina regen per second (×1000)]
## of `f`'s stats.
func _derived(f: FighterState) -> Array:
	var stats := f.stats
	if not cache_stats or not _derived_cache.has(stats):
		var made := [f.max_health() * 1000,
			f.max_barrier() * 1000,
			stats.health_regen_milli(rules) + f.max_health() * 10 * stats.race_regen_percent()
				+ stats.armor_attribute(AttributeData.Effect.ADD_HEALTH_REGEN),
			f.max_mana() * 1000, rules.mana_regen_milli_per_second(stats), f.max_stamina() * 1000,
			rules.stamina_regen_milli_per_second(stats)]
		if not cache_stats:
			return made
		_derived_cache[stats] = made
	return _derived_cache[stats]


## Stamina comes back by a share of the bar a second, by time only. It rests while the fighter is in an action that
## cost Stamina (a Unique, a dodge), and hits give none.
func _refill_stamina(f: FighterState, d: Array) -> void:
	if stamina_free(f):
		f.stamina_milli = d[5]
		return
	if f.status == FighterState.Status.ACTION and f.action != null and (f.action.stamina_cost > 0 or f.action.kind == ActionData.Kind.BLOCK):
		return  # a raised guard does not refill the bar either
	var rate: int = d[6] * ShieldRules.refill_percent(self, f) / 100 if not projectiles.is_empty() else d[6]
	f.stamina_milli = mini(d[5], f.stamina_milli + (rate + TICKS_PER_SECOND - 1) / TICKS_PER_SECOND)


func _advance_timers(f: FighterState, index: int) -> void:
	RangerRules.timers(self, f, index)
	if _is_resting(f):
		return
	if f.status == FighterState.Status.KO:
		f.hitstop_ticks = maxi(0, f.hitstop_ticks - 1)
		# (a monster's pile on a machine that follows a host waits there for the host's word: it stirs, the host says
		# when it gets up)
		if f.bones_ticks > 0 and not (scripted_monsters and f.bones_ticks == 1 and f.stats.ai != null and not f.bones_unique):
			f.bones_ticks -= 1
			if f.bones_ticks == 0:
				_rise(f, index)
		return
	f.momentum_ticks = maxi(0, f.momentum_ticks - 1)
	f.carry_ticks = maxi(0, f.carry_ticks - 1)
	f.decoy_ticks = maxi(0, f.decoy_ticks - 1)
	DruidRules.tick(self, f, index)
	CrusaderRules.tick(self, f)
	ClericRules.tick(f)
	GladiatorRules.tick(self, f, index)
	ScholarRules.tick(self, index, f)
	AssassinRules.tick(f)
	MonkRules.tick(self, f)
	SignatureRules.tick(f)
	ShieldRules.tick(f)
	f.riposte_ticks = maxi(0, f.riposte_ticks - 1)
	f.mark_ticks = maxi(0, f.mark_ticks - 1)
	if f.mark_ticks == 0:
		f.mark_percent = 0
		f.mark_heal_percent = 0
	f.hex_ticks = maxi(0, f.hex_ticks - 1)
	if f.hex_ticks == 0:
		f.hex_owner = -1
		f.hex_percent = 0
	# During hit freeze, action and stun timers and the buffer countdown pause.
	var frozen := f.hitstop_ticks > 0
	if frozen:
		f.hitstop_ticks -= 1
	else:
		if f.parry_immunity_ticks > 0:
			f.parry_immunity_ticks -= 1
		if f.buff_ticks > 0:
			f.buff_ticks -= 1
			if f.buff_ticks == 0:
				f.buff = null
				f.health_milli = mini(f.health_milli, f.max_health() * 1000)
		_advance_status(f, index)
		_advance_stagger(f, index)
		_advance_poise(f)
		_advance_threat(f, index)
		if f.status == FighterState.Status.KO:
			return
		match f.status:
			FighterState.Status.ACTION:
				if f.windup_ticks > 0:
					f.windup_ticks -= 1  # a painted wind-up holds the first frame (windup_extra_of)
				elif f.action.channel_heal_percent > 0 and _channel_holds(f, index):
					pass  # a channel heal keeps the action on its first active frames
				elif (f.action.sig_hold_stamina > 0 or f.action.sig_verse_max > 0 or f.action.sig_charge) and SignatureRules.holds(self, f):
					pass  # a held signature Unique keeps the action on its active frames (a beam, a flurry) or its last startup tick (verses)
				elif f.action.kind == ActionData.Kind.BLOCK and f.defense_held and f.action_tick == f.action.startup + f.action.active - 1:
					pass  # a guard stays up on its last active frame while Y is held (docs/design/combat.md, "Block")
				elif f.action.hold_ticks > 0 and RangerRules.holds(self, f):
					ClericRules.hover(self, f, index)  # a held charge keeps the action on the last frame of its startup
				else:
					f.action_tick += 1
					_speed_up(f)
					if f.action.sweep_turns > 0:
						_sweep(f, index)
					CrusaderRules.loop(self, f)
					if f.action_tick >= f.action.total_frames():
						if f.action.next_action:
							_enter_action(f, f.action.next_action)
						else:
							f.status = FighterState.Status.FREE
							f.clear_action()
			FighterState.Status.HITSTUN, FighterState.Status.BLOCKSTUN:
				f.stun_ticks -= 1
				if f.stun_ticks <= 0:
					if f.stunned:
						f.stunned = false
						f.stun_immunity_ticks = stun_immunity_of(f)
					f.status = FighterState.Status.FREE
					f.combo_hits = 0

	var d := _derived(f)
	_refill_stamina(f, d)
	heal(f, d[2] / TICKS_PER_SECOND)
	# Mana comes back by a share of the bar a second (more while a buff speeds recovery, or a Survivor run's boon).
	var mana_rate: int = d[4] * f.stats.run_recovery_percent / 100
	if f.buff != null and f.buff.cooldown_cut_percent > 0:
		mana_rate = mana_rate * (100 + f.buff.cooldown_cut_percent) / 100
	f.mana_milli = mini(d[3], f.mana_milli + mana_rate / TICKS_PER_SECOND)
	for k in f.special_cd.size():
		if f.special_cd[k] > 0:
			f.special_cd[k] -= 1
			if f.buff != null and f.buff.cooldown_cut_percent > 0 and f.special_cd[k] > 0:
				# Faster while a buff lasts: an extra tick off, spread by the tick count.
				var pct := f.buff.cooldown_cut_percent
				f.special_cd[k] -= (tick + 1) * pct / 100 - tick * pct / 100
				f.special_cd[k] = maxi(0, f.special_cd[k])
	for k in f.charge_window.size():
		if f.charge_window[k] > 0:
			f.charge_window[k] -= 1
			if f.charge_window[k] == 0 and f.charge_left[k] > 0:
				f.charge_left[k] = 0
				f.special_cd[k] = f.charge_cd[k]
	_regen_barrier(f, d[1])
	if f.stats.infinite_specials:
		f.mana_milli = d[3]
		reset_cooldowns(f)
	if f.stats.infinite_super:
		f.super_milli = super_max_milli(f)

	if f.buffer_ticks > 0 and not frozen:
		f.buffer_ticks -= 1
		if f.buffer_ticks == 0:
			f.buffered = null


## The Barrier refills (from empty to full in barrier_refill_ticks) once no
## damage has been taken for barrier_delay_ticks, even during actions.
func _regen_barrier(f: FighterState, cap: int) -> void:
	if f.barrier_delay_ticks > 0:
		f.barrier_delay_ticks -= 1
	elif f.barrier_milli < cap:
		var ticks := maxi(1, rules.barrier_refill_ticks)
		# Quickmend attributes Add to how much Barrier refills a second.
		var extra := f.stats.armor_attribute(AttributeData.Effect.ADD_BARRIER_REFILL) * 1000 / TICKS_PER_SECOND
		f.barrier_milli = mini(cap, f.barrier_milli + (cap + ticks - 1) / ticks + extra)


## A faster action speed (Speed, a buff) skips some SF and RF frames of
## attacks and Skills (Specials, Supers; not blocks, parries or
## dashes): never AF frames, or the first AF frame, so hits,
## projectiles and cancel windows are unchanged.
func _speed_up(f: FighterState) -> void:
	var a := f.action
	if a.kind != ActionData.Kind.ATTACK:
		return
	# Tenths of a percent faster than normal.
	var faster := 0
	if f.stats.unit == null or not f.stats.unit.stands_still:
		faster += (f.stats.speed_percent() - 100) * 10
	if f.stats.unit:
		faster += (f.stats.unit.attack_speed_percent - 100) * 10
		faster += BossRules.molt_percent(f) * 10
	# Increase attack speed attributes (tenths of a percent), on a weapon's attacks.
	# Haste: the same for a weapon's attacks, a Special's startup and recovery and a cast bar.
	faster += weapon_attribute(f, AttributeData.Effect.INCREASE_ATTACK_SPEED) * 10
	# The Haste line of a gear cut (hundredths of a percent): the same path, for attacks and cast bars alike.
	faster += f.stats.cut_line(GearCuts.HASTE) / 10
	if f.buff and f.buff.action_speed_percent > 100:
		faster += (f.buff.action_speed_percent - 100) * 10
	if f.unique_mask & Uniques.bit(Uniques.BLOODRAGE):
		faster += _bloodrage_steps(f) * Uniques.value(f.stats, Uniques.BLOODRAGE, 1) * 10
	if f.whiteout_ticks > 0:
		faster -= 150
	# A slow (a status effect) plays SF and RF frames again instead.
	if f.status_effect and f.status_effect.action_speed_percent < 100:
		faster -= (100 - f.status_effect.action_speed_percent) * 10
	_carry_speed(f, a, faster)


## Plays SF and RF frames of `a` `faster` tenths of a percent faster (slower
## when negative), carrying the remainder from tick to tick.
func _carry_speed(f: FighterState, a: ActionData, faster: int) -> void:
	if faster == 0:
		return
	f.speed_carry += absi(faster)
	if f.speed_carry < 1000:
		return
	f.speed_carry -= 1000
	if faster < 0:
		# Hold this frame if it and the one before are both SF or both RF.
		var t := f.action_tick
		if (t < a.startup and t > 0) or (t > a.startup + a.active and t < a.total_frames()):
			f.action_tick = t - 1
		return
	var next := f.action_tick + 1
	if next < a.startup or (f.action_tick >= a.startup + a.active and next < a.total_frames()):
		f.action_tick = next


## Fighters from which `_separate_fighters` groups them in cells instead of testing every pair.
const SEPARATE_GRID_MIN := 24
## Cells in a grid row (the keys are row * this + column; the arena is far smaller).
const SEPARATE_ROW := 100000

func _separate_fighters() -> void:
	# A fighter's radius doesn't change in a tick, and neither does who is
	# out of the pushing (defeated, or passing through): read each once.
	var count := fighters.size()
	var radii: Array[int] = []
	var out: Array[bool] = []
	for f in fighters:
		radii.append(f.stats.radius() * UNITS_PER_PX)
		# A replica (someone else's player on this screen) is out of the pushing: two
		# players on one spot would otherwise slide away together, each side's own
		# character being the truth.
		out.append(f.status == FighterState.Status.KO or f.stats.replica or _passing_through(f) or f.sig_slam_ticks > 0)
		if not _far.is_empty() and _far[out.size() - 1]:
			out[out.size() - 1] = true
	if count < SEPARATE_GRID_MIN:
		for i in count:
			if out[i]:
				continue
			_separate_from_later(i, range(i + 1, count), radii, out)
		return
	# A crowd: each fighter is only tested against the ones in the cells around
	# its own, listed in fighter order, so what happens is what the full loop
	# does unless a fighter is pushed more than a cell's slack in one tick.
	var max_r := 1
	for r in radii:
		max_r = maxi(max_r, r)
	var cell := max_r * 4
	var cells := {}
	var keys := PackedInt32Array()
	keys.resize(count)
	for i in count:
		if out[i]:
			continue
		var p := fighters[i].pos
		var cx := (p.x - posmod(p.x, cell)) / cell
		var cy := (p.y - posmod(p.y, cell)) / cell
		var key := cy * SEPARATE_ROW + cx
		keys[i] = key
		if cells.has(key):
			cells[key].append(i)
		else:
			cells[key] = PackedInt32Array([i])
	for i in count:
		if out[i]:
			continue
		var later := PackedInt32Array()
		var key := keys[i]
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var list = cells.get(key + dy * SEPARATE_ROW + dx)
				if list == null:
					continue
				for j in list:
					if j > i:
						later.append(j)
		later.sort()
		_separate_from_later(i, later, radii, out)


## Pushes fighter `i` apart from each of `later` (indexes above it, ascending) it overlaps.
func _separate_from_later(i: int, later, radii: Array[int], out: Array[bool]) -> void:
	var a := fighters[i]
	var ax := a.pos.x
	var ay := a.pos.y
	var ra := radii[i]
	for j in later:
		if out[j]:
			continue
		var b := fighters[j]
		var min_dist := ra + radii[j]
		var dx := b.pos.x - ax
		var dy := b.pos.y - ay
		if dx >= min_dist or dx <= -min_dist or dy >= min_dist or dy <= -min_dist:
			continue
		var dist_sq := dx * dx + dy * dy
		if dist_sq >= min_dist * min_dist:
			continue
		var dist := isqrt(dist_sq)
		var push: Vector2i
		if dist == 0:
			push = Vector2i(min_dist, 0)
		else:
			push = Vector2i(dx, dy) * (min_dist - dist) / dist
		# A boss is never moved (Ricardo, 2026-11-05): a body that overlaps it gives way alone, so nothing that is
		# dragged, thrown or walked into a boss shoves the boss.
		if BossRules.is_boss(a) and not BossRules.is_boss(b):
			b.pos += push
		elif BossRules.is_boss(b) and not BossRules.is_boss(a):
			a.pos -= push
		else:
			a.pos -= push / 2
			b.pos += push - push / 2
		ax = a.pos.x
		ay = a.pos.y


## In the movement frames of an action that passes through other fighters.
func _passing_through(f: FighterState) -> bool:
	if f.status != FighterState.Status.ACTION or not f.action.pass_through:
		return false
	var k := f.action_tick - f.action.move_start
	return k >= 0 and k < f.action.move_frames


func _clamp_to_arena(f: FighterState) -> void:
	_clamp_static(f)
	if not ice_walls.is_empty():
		var r := f.stats.radius()
		for k in range(0, ice_walls.size(), 5):
			_push_out_of_wall(f, Rect2i(ice_walls[k], ice_walls[k + 1], ice_walls[k + 2], ice_walls[k + 3]), r)
	if not rubble.is_empty():
		var rr := f.stats.radius()
		for k in range(0, rubble.size(), 5):
			_push_out_of_wall(f, Rect2i(rubble[k], rubble[k + 1], rubble[k + 2], rubble[k + 3]), rr)


## Raises a slab of ice (px) that stands for `ticks` frames: nobody is pushed by it, but it stops bodies from then on.
func add_ice_wall(rect: Rect2i, ticks: int) -> void:
	ice_walls.append_array(PackedInt32Array([rect.position.x, rect.position.y, rect.size.x, rect.size.y, ticks]))
	events.append({"type": "ice_wall", "rect": rect})


func ice_wall_count() -> int:
	return ice_walls.size() / 5


## A sweeping attack (ActionData.sweep_turns): once its active frames begin the user turns an eighth of a turn at a
## time, toward the side its nearest enemy stands on (by the action's serial when it is dead ahead).
func _sweep(f: FighterState, index: int) -> void:
	var a := f.action
	if f.action_tick < a.startup or f.action_tick >= a.startup + a.active:
		return
	if f.sweep_serial != f.action_serial:
		f.sweep_serial = f.action_serial
		f.sweep_done = 0
		f.sweep_way = 1 if f.action_serial % 2 == 0 else -1
		var foe := nearest_opponent(index)
		if foe >= 0:
			var ahead: Vector2i = Facing.VECTORS[f.facing]
			var to := fighters[foe].pos - f.pos
			var side := ahead.x * to.y - ahead.y * to.x
			if side != 0:
				f.sweep_way = 1 if side > 0 else -1
	var due := (f.action_tick - a.startup) * (a.sweep_turns + 1) / maxi(1, a.active)
	while f.sweep_done < mini(due, a.sweep_turns):
		f.sweep_done += 1
		f.facing = posmod(f.facing + f.sweep_way, Facing.VECTORS.size())
		events.append({"type": "sweep_turn", "target": index, "facing": f.facing})


## A heap of rubble (px) that stands for `ticks` frames; past `most` heaps the oldest crumbles.
func add_rubble(rect: Rect2i, ticks: int, most: int) -> void:
	while most > 0 and rubble.size() / 5 >= most:
		events.append({"type": "rubble_gone", "rect": Rect2i(rubble[0], rubble[1], rubble[2], rubble[3])})
		for _n in 5:
			rubble.remove_at(0)
	rubble.append_array(PackedInt32Array([rect.position.x, rect.position.y, rect.size.x, rect.size.y, ticks]))
	events.append({"type": "rubble", "rect": rect})


func rubble_count() -> int:
	return rubble.size() / 5


func _age_rubble() -> void:
	var k := 0
	while k < rubble.size():
		rubble[k + 4] -= 1
		if rubble[k + 4] <= 0:
			events.append({"type": "rubble_gone", "rect": Rect2i(rubble[k], rubble[k + 1], rubble[k + 2], rubble[k + 3])})
			for _n in 5:
				rubble.remove_at(k)
		else:
			k += 5


## Every slab of ice bursts at once (ActionData.shatter_walls): each fighter hostile to `index` within `radius` px of
## a slab's middle takes `damage`, once per slab. Returns how many slabs burst.
func shatter_ice_walls(index: int, damage: int, radius: int) -> int:
	var f := fighters[index]
	var n := ice_walls.size() / 5
	for k in range(0, ice_walls.size(), 5):
		var mid := Vector2i(ice_walls[k] + ice_walls[k + 2] / 2, ice_walls[k + 1] + ice_walls[k + 3] / 2) * UNITS_PER_PX
		events.append({"type": "ice_shatter", "pos": mid, "radius": radius,
			"rect": Rect2i(ice_walls[k], ice_walls[k + 1], ice_walls[k + 2], ice_walls[k + 3])})
		for j in fighters.size():
			var t := fighters[j]
			if j == index or t.status == FighterState.Status.KO or not hostile(f, t):
				continue
			var d := t.pos - mid
			var reach := (radius + t.stats.radius()) * UNITS_PER_PX
			if d.x * d.x + d.y * d.y <= reach * reach:
				hazard_hit(j, damage)
	ice_walls = PackedInt32Array()
	return n


## One frame older; a slab that runs out shatters (an event for the view).
func _age_ice_walls() -> void:
	var k := 0
	while k < ice_walls.size():
		ice_walls[k + 4] -= 1
		if ice_walls[k + 4] <= 0:
			events.append({"type": "ice_wall_gone", "rect": Rect2i(ice_walls[k], ice_walls[k + 1], ice_walls[k + 2], ice_walls[k + 3])})
			for _n in 5:
				ice_walls.remove_at(k)
		else:
			k += 5


func _clamp_static(f: FighterState) -> void:
	var r := f.stats.radius()
	var hw := (config.arena_half_width - r) * UNITS_PER_PX
	var hh := (config.arena_half_height - r) * UNITS_PER_PX
	f.pos = Vector2i(clampi(f.pos.x, -hw, hw), clampi(f.pos.y, -hh, hh))
	var x := f.pos.x
	var y := f.pos.y
	var walls := config.walls
	if walls.size() < WALL_GRID_MIN_WALLS:
		_clamp_to_walls(f, r, 0)
		_settle_in_corner(f, r)
		return
	if r > _wall_grid_margin or not is_same(_wall_grid_source, walls):
		_build_wall_grid(r)
	# Only the walls registered for this fighter's cell can be near it; a push
	# moves it, so the first one hands the rest of the list to the full loop
	# (the same walls in the same order as before).
	var cell := Vector2i(_floor_div(x, WALL_CELL_UNITS), _floor_div(y, WALL_CELL_UNITS))
	if not _wall_grid.has(cell):
		return
	for index in _wall_grid[cell]:
		var wall: Rect2i = walls[index]
		if (x <= (wall.position.x - r) * UNITS_PER_PX or x >= (wall.end.x + r) * UNITS_PER_PX
				or y <= (wall.position.y - r) * UNITS_PER_PX or y >= (wall.end.y + r) * UNITS_PER_PX):
			continue
		_push_out_of_wall(f, wall, r)
		_clamp_to_walls(f, r, index + 1)
		_settle_in_corner(f, r)
		return


## A push out of one wall can land the body in a wall that came earlier in the list (an inner corner of a
## corridor): go round again, a few times, until it stands clear. Without it the body snagged on corners.
func _settle_in_corner(f: FighterState, r: int) -> void:
	for _pass in CORNER_PASSES:
		var before := f.pos
		_clamp_to_walls(f, r, 0)
		if f.pos == before:
			return


## `f` ran into a wall in the middle of a charge (ActionData.wall_crash_frames): it is stunned by its own mistake.
func _wall_crash(f: FighterState) -> void:
	var frames := f.action.wall_crash_frames
	f.clear_action()
	f.buffered = null
	f.status = FighterState.Status.HITSTUN
	f.stun_ticks = frames
	events.append({"type": "wall_crash", "target": fighters.find(f), "pos": f.pos})


## The rest of the walls from `first`, in order, as the plain loop did.
func _clamp_to_walls(f: FighterState, r: int, first: int) -> void:
	var x := f.pos.x
	var y := f.pos.y
	var walls := config.walls
	for index in range(first, walls.size()):
		var wall: Rect2i = walls[index]
		if (x <= (wall.position.x - r) * UNITS_PER_PX or x >= (wall.end.x + r) * UNITS_PER_PX
				or y <= (wall.position.y - r) * UNITS_PER_PX or y >= (wall.end.y + r) * UNITS_PER_PX):
			continue
		_push_out_of_wall(f, wall, r)
		x = f.pos.x
		y = f.pos.y


static func _floor_div(a: int, b: int) -> int:
	return (a - posmod(a, b)) / b


## Lists, for each square of the arena, the walls (by index, in order) a body
## of up to `radius` pixels standing in it can touch. Not part of the state:
## it follows from the walls, which never change in a game.
func _build_wall_grid(radius: int) -> void:
	_wall_grid_margin = radius
	_wall_grid_source = config.walls
	_wall_grid.clear()
	for index in config.walls.size():
		var wall := config.walls[index]
		var first := Vector2i(_floor_div((wall.position.x - radius) * UNITS_PER_PX, WALL_CELL_UNITS),
				_floor_div((wall.position.y - radius) * UNITS_PER_PX, WALL_CELL_UNITS))
		var last := Vector2i(_floor_div((wall.end.x + radius) * UNITS_PER_PX, WALL_CELL_UNITS),
				_floor_div((wall.end.y + radius) * UNITS_PER_PX, WALL_CELL_UNITS))
		for cy in range(first.y, last.y + 1):
			for cx in range(first.x, last.x + 1):
				var cell := Vector2i(cx, cy)
				if not _wall_grid.has(cell):
					_wall_grid[cell] = PackedInt32Array()
				_wall_grid[cell].append(index)


## Moves a fighter whose body overlaps `wall` (in pixels) out of it, along the
## shortest way out. The body counts as a square as wide as it, so it slides
## along the wall's sides.
func _push_out_of_wall(f: FighterState, wall: Rect2i, r: int) -> void:
	var left := (wall.position.x - r) * UNITS_PER_PX
	var right := (wall.end.x + r) * UNITS_PER_PX
	var top := (wall.position.y - r) * UNITS_PER_PX
	var bottom := (wall.end.y + r) * UNITS_PER_PX
	if f.pos.x <= left or f.pos.x >= right or f.pos.y <= top or f.pos.y >= bottom:
		return
	var out := mini(mini(f.pos.x - left, right - f.pos.x), mini(f.pos.y - top, bottom - f.pos.y))
	if out == f.pos.x - left:
		f.pos.x = left
	elif out == right - f.pos.x:
		f.pos.x = right
	elif out == f.pos.y - top:
		f.pos.y = top
	else:
		f.pos.y = bottom


# --- Training dummy AI ---

## Every ai_attack_interval ticks, turns toward the nearest fighter and attacks.
func _ai_input(i: int) -> SimInput:
	var input := SimInput.new()
	var f := fighters[i]
	if (tick + 1) % f.stats.ai_attack_interval != 0:
		return input
	var nearest := nearest_opponent(i)
	if nearest != -1:
		var d := fighters[nearest].pos - f.pos
		input.move_dir = Facing.from_offset(d.x, d.y)
	input.normal = true
	return input


# --- Helpers ---

## The closest fighter to fighters[i] that isn't defeated, or -1.
func nearest_opponent(i: int) -> int:
	# A hunting boss (UnitData.hunts) goes only for its prey while that fighter stands.
	var hunter := fighters[i]
	if hunter.hunt_index >= 0 and hunter.hunt_index < fighters.size() \
			and fighters[hunter.hunt_index].status != FighterState.Status.KO and hostile(hunter, fighters[hunter.hunt_index]):
		return hunter.hunt_index
	var nearest := -1
	var best := 0
	var team := fighters[i].stats.team
	if _deciding and team != 0:
		# Everyone decides from the same state, so the standing opponents of
		# a team are listed once (in fighter order, so ties break the same way).
		if not _opponents_by_team.has(team):
			var list: Array[int] = []
			for j in fighters.size():
				if fighters[j].status != FighterState.Status.KO and fighters[j].stats.team != team and fighters[j].unseen_ticks <= 0:
					list.append(j)
			_opponents_by_team[team] = list
		var me := fighters[i].pos
		for j in _opponents_by_team[team]:
			var d := fighters[j].pos - me
			var dist_sq := d.x * d.x + d.y * d.y
			if nearest == -1 or dist_sq < best:
				nearest = j
				best = dist_sq
		return nearest
	for j in fighters.size():
		if j == i or fighters[j].status == FighterState.Status.KO or not hostile(fighters[i], fighters[j]) or fighters[j].unseen_ticks > 0:
			continue
		var d := fighters[j].pos - fighters[i].pos
		var dist_sq := d.x * d.x + d.y * d.y
		if nearest == -1 or dist_sq < best:
			nearest = j
			best = dist_sq
	return nearest


## Whether `a` and `b` are enemies: they are unless both are on the same team
## (FighterStats.team 1 or more). Team 0 is everyone against everyone.
static func hostile(a: FighterState, b: FighterState) -> bool:
	return a.stats.team == 0 or a.stats.team != b.stats.team


## Whether `a`'s attacks can hit `b`: an opponent, or (a tombstone) a
## teammate who has fallen.
static func can_strike(a: FighterState, b: FighterState) -> bool:
	if b.is_tombstone():
		return a != b and a.stats.team != 0 and a.stats.team == b.stats.team
	return hostile(a, b)


## Distance between two fighters' body edges, in pixels. An attack reaches
## when this is at most its reach.
func gap_px(a: FighterState, b: FighterState) -> int:
	var d := b.pos - a.pos
	return isqrt(d.x * d.x + d.y * d.y) / UNITS_PER_PX - a.stats.radius() - b.stats.radius()


## A random number from 0 to 99.
func roll_percent() -> int:
	return roll_range(0, 99)


## A random number from lo to hi, both included. Integer-only LCG, so it
## gives the same numbers on every machine.
func roll_range(lo: int, hi: int) -> int:
	rng_state = (rng_state * 1103515245 + 12345) & RNG_MASK
	return lo + (rng_state >> 16) % (hi - lo + 1)

func _units_per_tick(px_per_second: int) -> int:
	return px_per_second * UNITS_PER_PX / TICKS_PER_SECOND


static func isqrt(n: int) -> int:
	if n < 2:
		return n
	var x := n
	var y := (x + 1) / 2
	while y < x:
		x = y
		y = (x + n / x) / 2
	return x


## A stable text dump of the whole sim, used to check determinism.
func snapshot() -> String:
	var parts: Array[String] = ["%d|%d|%d" % [tick, rng_state, next_action_serial]]
	for f in fighters:
		parts.append(f.snapshot())
	for p in projectiles:
		parts.append(p.snapshot())
	if not ice_walls.is_empty():
		parts.append("I" + ",".join(Array(ice_walls).map(func(v): return str(v))))
	if not rubble.is_empty():
		parts.append("R" + ",".join(Array(rubble).map(func(v): return str(v))))
	if gold > 0 or not pickups.is_empty():
		parts.append("G%d" % gold)
		for p in pickups:
			parts.append(p.snapshot())
	return "\n".join(parts)


## Copies the whole state of the sim (rollback netcode saves one per tick).
## `events` is left out: it only describes the last step.
func save_state() -> Dictionary:
	var fighter_states: Array[Dictionary] = []
	for f in fighters:
		fighter_states.append(StateUtil.read(f))
	var projectile_states: Array[Dictionary] = []
	for p in projectiles:
		projectile_states.append(StateUtil.read(p))
	var pickup_states: Array[Dictionary] = []
	for p in pickups:
		pickup_states.append(StateUtil.read(p))
	return {"tick": tick, "rng_state": rng_state, "next_action_serial": next_action_serial,
		"fighters": fighter_states, "projectiles": projectile_states, "pickups": pickup_states, "gold": gold, "ice_walls": ice_walls.duplicate(),
		"rubble": rubble.duplicate()}


## Goes back to a state from save_state() of this sim (same fighters, plus
## any that joined since: a dungeon's ambush, which go away again).
func load_state(state: Dictionary) -> void:
	tick = state.tick
	rng_state = state.rng_state
	next_action_serial = state.next_action_serial
	if fighters.size() > state.fighters.size():
		fighters.resize(state.fighters.size())
	for i in fighters.size():
		StateUtil.write(fighters[i], state.fighters[i])
	projectiles.clear()
	for saved in state.projectiles:
		var p := ProjectileState.new()
		StateUtil.write(p, saved)
		projectiles.append(p)
	pickups.clear()
	for saved in state.pickups:
		var p := PickupState.new()
		StateUtil.write(p, saved)
		pickups.append(p)
	gold = state.gold
	ice_walls = state.get("ice_walls", PackedInt32Array()).duplicate()
	rubble = state.get("rubble", PackedInt32Array()).duplicate()
	events.clear()
