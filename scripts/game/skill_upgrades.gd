class_name SkillUpgrades
extends RefCounted
## Skill trees and Skill levels (docs/design/skill-upgrades.md, docs/design/roles-and-stats.md).
## The data is data/skill_trees.json, written by tools/gen_skill_trees.py.
##
## A Skill earns experience when it hits or heals (SuperTally), levels 1 to 20, one point a
## level (level 1 has none). Its tree has about 8 nodes; a node has ranks (one point each), needs
## its parent taken, and bakes its effects into the Skill's numbers (`apply_fx`) once per rank.
## A character's `upgrades` map a Skill's data file to the points the player spent, one node id
## each (["power", "power", "reach"]); the points not spent follow the Skill's default path by
## themselves (`effective`). The nodes cost the budget, the four school stats added up: past it
## the last taken go inactive (`plan`). The combat sim is not changed: when a fighter is built each
## equipped Skill is copied with its active nodes baked in (`bake`, `bake_kit`). Integer math only.

const PATH := "res://data/skill_trees.json"
## Effects a chained follow-up (next_action) shares with its head.
const CHAIN_FX := ["damage", "area", "status", "add_status", "heal", "span", "knock",
	"set_status", "pull", "mark", "hyperarmor"]
const STATUS_DIR := "res://data/statuses/"
## How long a mark lasts (5 seconds).
const MARK_FRAMES := 300
## The most bars a Super can cost: the gauge's size.
const MAX_BARS := 3

static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty() and FileAccess.file_exists(PATH):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			_data = parsed
	return _data


## The status a Skill of `purpose` gets from Affliction.
static func status_for(purpose: String) -> String:
	return data().get("purpose_status", {}).get(purpose, data().get("default_status", ""))


# --- Skill levels ---

static func max_level() -> int:
	return int(data().get("max_level", 20))


## The experience (damage and healing done) a Skill needs to go from `level` to the next.
static func xp_to_next(level: int) -> int:
	return int(data().get("xp_per_level", 1000)) * maxi(level, 1)


## The total experience a Skill has at `level`.
static func xp_at(level: int) -> int:
	var total := 0
	for l in range(1, clampi(level, 1, max_level())):
		total += xp_to_next(l)
	return total


static func level_of(xp: int) -> int:
	var level := 1
	var left := maxi(xp, 0)
	while level < max_level() and left >= xp_to_next(level):
		left -= xp_to_next(level)
		level += 1
	return level


## [experience into this level, experience this level needs]; zero at the top.
static func progress(xp: int) -> Vector2i:
	var level := level_of(xp)
	if level >= max_level():
		return Vector2i.ZERO
	return Vector2i(maxi(xp, 0) - xp_at(level), xp_to_next(level))


## The points a Skill of `level` has: one a level, the first level none.
static func points_at(level: int) -> int:
	return clampi(level, 1, max_level()) - 1


## The Skill level a fighter that has no Skill experience of its own (a Race Fighter, a sworn
## fighter) fights with at character level `char_level`: level 20 at character level 30.
static func level_for_character(char_level: int, max_char_level := 30) -> int:
	return 1 + (clampi(char_level, 1, max_char_level) - 1) * (max_level() - 1) / maxi(max_char_level - 1, 1)


# --- Trees ---

static func has_tree(skill: ActionData) -> bool:
	return skill != null and data().get("trees", {}).has(skill.data_path())


## The nodes of `skill`'s tree: {id, name, text, fx, parent, ranks}; [] when it has none.
static func nodes(skill: ActionData) -> Array:
	if skill == null:
		return []
	return data().get("trees", {}).get(skill.data_path(), {}).get("nodes", [])


## The node `id` of `skill`'s tree, empty if none.
static func node(skill: ActionData, id: String) -> Dictionary:
	for n in nodes(skill):
		if n.id == id:
			return n
	return {}


static func max_rank(skill: ActionData, id: String) -> int:
	return int(node(skill, id).get("ranks", 0))


## The points in node `id` among `picks`.
static func rank_of(picks: Array, id: String) -> int:
	var n := 0
	for p in picks:
		if str(p) == id:
			n += 1
	return n


## The node ids that can take a point after `picks`: not full, their parent taken, and no node
## they exclude taken (the cast nodes Patient cast and Snap cast exclude each other).
static func choices(skill: ActionData, picks: Array) -> Array[String]:
	var out: Array[String] = []
	var capstone_open := picks.size() >= capstone_points() and not capstone_taken(skill, picks)
	for n in nodes(skill):
		if is_capstone(n) and not capstone_open:
			continue
		var ex := str(n.get("excludes", ""))
		if ex != "" and rank_of(picks, ex) > 0:
			continue
		if rank_of(picks, n.id) < int(n.ranks) and (n.parent == "" or rank_of(picks, n.parent) > 0):
			out.append(n.id)
	return out


## The points a tree must hold before one of its capstones can be taken.
static func capstone_points() -> int:
	return int(data().get("capstone_points", 6))


## Whether `n` (a node) is a capstone: the last row, one of them can be taken.
static func is_capstone(n: Dictionary) -> bool:
	return bool(n.get("capstone", false))


## The capstone nodes of `skill`'s tree, in order.
static func capstones(skill: ActionData) -> Array:
	return nodes(skill).filter(func(n): return is_capstone(n))


## Whether `picks` already hold a capstone of `skill`'s tree.
static func capstone_taken(skill: ActionData, picks: Array) -> bool:
	for n in nodes(skill):
		if is_capstone(n) and rank_of(picks, str(n.id)) > 0:
			return true
	return false


## The play styles of an archetype: [{id, name, text}], [] when it has none.
static func styles(archetype_id: String) -> Array:
	return data().get("styles", {}).get(archetype_id, [])


## Whether every rank of the tree is taken.
static func finished(skill: ActionData, picks: Array) -> bool:
	return choices(skill, picks).is_empty()


## Whether `picks` could have been taken in this order in `skill`'s tree.
static func valid(skill: ActionData, picks: Array) -> bool:
	var so_far := []
	for id in picks:
		if str(id) not in choices(skill, so_far):
			return false
		so_far.append(str(id))
	return true


## The capstone `skill` takes by itself (its default build), "" for a tree without capstones.
static func default_capstone(skill: ActionData) -> String:
	return str(data().get("trees", {}).get(skill.data_path(), {}).get("default_capstone", ""))


## The default build: the points unspent follow it by themselves, as one pick a point. The
## plain nodes in order, and the default capstone as soon as it opens.
static func default_picks(skill: ActionData) -> Array:
	var out := []
	var cap := default_capstone(skill)
	var order: Array = data().get("trees", {}).get(skill.data_path(), {}).get("default", [])
	for id in order:
		if is_capstone(node(skill, str(id))):
			continue
		for r in max_rank(skill, str(id)):
			if cap != "" and out.size() == capstone_points():
				out.append(cap)
			out.append(str(id))
	if cap != "" and out.size() >= capstone_points() and cap not in out:
		out.append(cap)
	return out


## The points of a Skill at `level` for the player's own `picks`: those first (as many as
## it has points), then the default build for the points left (its capstone first once it
## is open, so a Skill never sits without one).
static func effective(skill: ActionData, picks: Array, level: int) -> Array:
	var points := points_at(level)
	var cap := default_capstone(skill)
	var out := []
	for id in picks:
		if out.size() < points and str(id) in choices(skill, out):
			out.append(str(id))
	for id in default_picks(skill):
		if out.size() >= points:
			break
		if cap != "" and cap in choices(skill, out):
			out.append(cap)
			if out.size() >= points:
				break
		if str(id) in choices(skill, out):
			out.append(str(id))
	if cap != "" and out.size() < points and cap in choices(skill, out):
		out.append(cap)
	return out


## The distinct node ids of `picks`, in order.
static func _distinct_ids(picks: Array) -> Array:
	var out := []
	for id in picks:
		if id not in out:
			out.append(id)
	return out


## The effects of all the points in `picks` (each node's, once a rank), added up.
static func fx_of(skill: ActionData, picks: Array) -> Dictionary:
	var out := {}
	for id in picks:
		add_fx(out, node(skill, str(id)).get("fx", {}))
	return out


static func add_fx(into: Dictionary, fx: Dictionary) -> void:
	for key in fx:
		if fx[key] is bool:
			into[key] = into.get(key, false) or fx[key]
		elif fx[key] is String or fx[key] is StringName:
			into[key] = str(fx[key])
		else:
			into[key] = int(into.get(key, 0)) + int(fx[key])


# --- The budget ---

## The budget of a fighter: the four school stats added up, raw points.
static func budget_of(s: FighterStats) -> int:
	return s.strength + s.intelligence + s.dexterity + s.spirit


static func node_cost() -> int:
	return int(data().get("node_cost", 8))


## How many active nodes `budget` pays for.
static func nodes_paid(budget: int) -> int:
	return maxi(budget, 0) / maxi(node_cost(), 1)


## Which nodes are active for `kit` (the equipped Skills, in slot order): path -> {"picks": the
## points of the active nodes (what is baked), "all": every point it has, "off": the inactive
## node ids}. `upgrades` are the player's own picks by Skill file, `levels` the Skill levels
## (1 when missing), `log` the order the player first took nodes in ("<file>|<id>"). The nodes
## are paid for in the order they were taken (the player's, then the default path's, Skill by
## Skill in slot order); the ones past `budget` are inactive, the last taken first.
static func plan(kit: Array, upgrades: Dictionary, levels: Dictionary, log: Array, budget: int) -> Dictionary:
	var all := {}
	var order: Array = []
	for skill in kit:
		if skill == null or not has_tree(skill):
			continue
		var path: String = skill.data_path()
		all[path] = effective(skill, upgrades.get(path, []), int(levels.get(path, 1)))
	for entry in log:
		var parts := str(entry).split("|")
		if parts.size() == 2 and all.has(parts[0]) and parts[1] in all[parts[0]] and not order.has(str(entry)):
			order.append(str(entry))
	for path in all:
		var seen := []
		for id in all[path]:
			if id not in seen:
				seen.append(id)
				var key := "%s|%s" % [path, id]
				if key not in order:
					order.append(key)
	var paid := nodes_paid(budget)
	var active := {}
	for i in order.size():
		active[order[i]] = i < paid
	var out := {}
	for path in all:
		var on := []
		var off := []
		for id in all[path]:
			if active.get("%s|%s" % [path, id], false):
				on.append(id)
			elif id not in off:
				off.append(id)
		out[path] = {"picks": on, "all": all[path], "off": off}
	return out


# --- Baking ---

## A copy of `skill` with `picks` applied;
## the shared data resource itself when there is nothing to apply.
static func bake(skill: ActionData, picks: Array) -> ActionData:
	if skill == null:
		return null
	var fx := fx_of(skill, picks)
	if fx.is_empty():
		return skill
	return from_fx(skill, fx, picks)


## `skill` copied with the effects `fx` baked in (a copy sent over the network
## or saved in a game state is rebuilt from the file and these).
static func from_fx(skill: ActionData, fx: Dictionary, picks: Array = []) -> ActionData:
	var copy := _copy(skill, fx, true)
	copy.baked_from = skill.data_path()
	copy.baked_nodes = PackedStringArray(picks.map(func(id): return str(id)))
	copy.baked_fx = fx.duplicate()
	return copy


static func _copy(skill: ActionData, fx: Dictionary, head: bool, depth := 0) -> ActionData:
	var a: ActionData = skill.duplicate()
	apply_fx(a, fx, head, skill)
	if skill.next_action != null and depth < 4:
		var chain := {}
		for key in CHAIN_FX:
			if fx.has(key):
				chain[key] = fx[key]
		a.next_action = _copy(skill.next_action, chain, false, depth + 1)
	if depth == 0:
		_druid_chain(a, fx)
		_clr_chain(a, fx)
	if depth == 0:
		_crusader_chain(a, fx)
		_glad_chain(a, fx)
	if depth == 0:
		_monk_chain(a, fx)
	if depth == 0 and int(fx.get("aftershock", 0)) > 0:
		_append_aftershock(a, int(fx.aftershock))
	if depth == 0 and int(fx.get("again", 0)) > 0:
		a.next_action = _again(a, fx)
	if depth == 0 and int(fx.get("waves", 0)) > 0 and a.projectile != null and a.projectile.speed > 0:
		var tail := a
		for _k in int(fx.waves):
			var nx := _extra_wave(tail)
			tail.next_action = nx
			tail = nx
	if depth == 0 and fx.get("wave", false) and a.projectile != null and a.projectile.speed > 0:
		a.next_action = _extra_wave(a)
	if depth == 0:
		_apply_ranger_chain_fx(a, fx)
		_apply_assassin_chain_fx(a, fx, skill)
	return a


## A Super modifier's extra wave: `a` is cast again right after it, shorter and
## at WAVE_DAMAGE_PERCENT of the damage; what followed `a` follows the wave.
static func _extra_wave(a: ActionData) -> ActionData:
	var w: ActionData = a.duplicate()
	w.startup = maxi(2, a.startup / 3)
	w.super_cost = 0
	w.next_action = a.next_action
	w.damage = _pct(w.damage, WAVE_DAMAGE_PERCENT - 100)
	w.damage_percent = _pct(w.damage_percent, WAVE_DAMAGE_PERCENT - 100)
	return w


## A Strength Super's Aftershock (the Super unique that replaced Hyperarmor,
## which a Super's invulnerability made pointless): when the Super ends, a short
## shockwave around the user for `percent` of the chain's biggest hit, staggering.
## A Super that deals no damage (a buff) shocks for AFTERSHOCK_BASE_DAMAGE.
static func _append_aftershock(head: ActionData, percent: int) -> void:
	var tail := head
	var depth := 0
	var strongest_percent := 0 if head.no_hitbox else head.damage_percent
	var strongest := head.damage
	while tail.next_action != null and depth < 6:
		tail = tail.next_action
		depth += 1
		strongest = maxi(strongest, tail.damage)
		if not tail.no_hitbox:
			strongest_percent = maxi(strongest_percent, tail.damage_percent)
	var s: ActionData = tail.duplicate()
	s.id = StringName(str(head.id) + "_aftershock")
	s.display_name = head.display_name + " Aftershock"
	s.startup = AFTERSHOCK_STARTUP
	s.active = AFTERSHOCK_ACTIVE
	s.recovery = AFTERSHOCK_RECOVERY
	s.super_cost = 0
	s.projectile = null
	s.trail_action = null
	s.self_buff = null
	s.contact_buff = null
	s.move_distance = 0
	s.heal = 0
	s.heal_radius = 0
	s.hyperarmor_percent = 0
	s.mark_percent = 0
	s.mark_frames = 0
	s.no_hitbox = false
	s.next_action = null
	s.area_radius = maxi(AFTERSHOCK_RADIUS, tail.area_radius)
	s.reach = 0
	s.half_width = 0
	s.rehit_interval = 0
	s.push_distance = AFTERSHOCK_PUSH
	s.push_frames = AFTERSHOCK_PUSH_FRAMES
	if s.hit_status == null:
		s.hit_status = load(STATUS_DIR + "staggered.tres")
	if head.required_class == ActionData.WeaponClass.MELEE or head.required_class == ActionData.WeaponClass.RANGED:
		s.damage_percent = maxi(1, strongest_percent * percent / 100) if strongest_percent > 0 else AFTERSHOCK_BASE_DAMAGE * percent / 100
	else:
		s.damage = maxi(1, strongest * percent / 100) if strongest > 0 else AFTERSHOCK_BASE_DAMAGE * percent / 100
	tail.next_action = s


## Proposed: the shockwave's frames, size, push, stun and the damage standing
## in for a buff Super's (which hits for none).
const AFTERSHOCK_STARTUP := 4
const AFTERSHOCK_ACTIVE := 6
const AFTERSHOCK_RECOVERY := 10
const AFTERSHOCK_RADIUS := 120
const AFTERSHOCK_PUSH := 90
const AFTERSHOCK_PUSH_FRAMES := 10
const AFTERSHOCK_BASE_DAMAGE := 150


## Applies `fx` to `a`, a copy of `source`. `head` is false for a chained follow-up, which
## only shares the damage, area and status effects.
static func apply_fx(a: ActionData, fx: Dictionary, head: bool, source: ActionData) -> void:
	var damage := int(fx.get("damage", 0))
	if damage != 0:
		if a.required_class == ActionData.WeaponClass.MELEE or a.required_class == ActionData.WeaponClass.RANGED:
			a.damage_percent = _pct(a.damage_percent, damage)
		else:
			a.damage = _pct_more(a.damage, damage)
		_damage_other_parts(a, damage, fx, source)
	if head:
		a.startup = maxi(1, a.startup + int(fx.get("startup", 0)))
		# The cast nodes (2026-12-03): a CAST's bar longer, or no bar at all (an INSTANT that starts in
		# `cast_snap_startup` frames). Both only change the copy, so the caster's machine decides and
		# a replica rebuilds the same Skill from the file and `baked_fx`.
		if a.cast_shape == ActionData.CastShape.CAST:
			if fx.get("instant", false):
				a.cast_shape = ActionData.CastShape.INSTANT
				a.startup = mini(a.startup, int(data().get("cast_snap_startup", 10)))
			else:
				a.startup = maxi(1, _pct(a.startup, int(fx.get("cast_time", 0))))
		a.recovery = maxi(0, a.recovery + int(fx.get("recovery", 0)))
		var cost := int(fx.get("cost", 0))
		if cost != 0:
			if a.is_gauge_move:
				# Supers spend bars of the gauge: a cheaper cost
				# spends a share less of them (at least a quarter).
				a.super_cost_percent = maxi(25, _pct(a.super_cost_percent, cost))
			else:
				a.mana_cost = _pct(a.mana_cost, cost)
		var invuln := int(fx.get("invuln", 0))
		if invuln > 0:
			if a.invulnerable_frames <= 0:
				a.invulnerable_from = 0
				a.invulnerable_frames = invuln
			else:
				a.invulnerable_frames += invuln
		var poise := int(fx.get("poise", 0))
		if poise > 0:
			a.poise = mini(int(a.poise) + poise, int(ActionData.Poise.SUPER)) as ActionData.Poise
		a.move_distance = _pct(a.move_distance, int(fx.get("move", 0)))
		a.self_buff = _buff_longer(a.self_buff, int(fx.get("buff", 0)))
		a.contact_buff = _buff_longer(a.contact_buff, int(fx.get("buff", 0)))
		var power := int(fx.get("buff_power", 0))
		var refill := int(fx.get("refill", 0))
		var poise_up := int(fx.get("buff_poise", 0))
		if power != 0 or refill != 0 or poise_up != 0:
			a.self_buff = _buff_stronger(a.self_buff, power, refill, poise_up)
			a.contact_buff = _buff_stronger(a.contact_buff, power, refill, poise_up)
	a.heal = _pct(a.heal, int(fx.get("heal", 0)))
	# A Skill whose healing is a ring on the ground (the Bell Vault's bell) heals through its zone, not `heal`.
	var heal_up := int(fx.get("heal", 0))
	if heal_up != 0 and a.heal <= 0 and a.after_zone != null and a.after_zone.projectile != null \
			and a.after_zone.projectile.heal_pulse > 0:
		var bell: ActionData = a.after_zone.duplicate()
		var bell_shot: ProjectileData = bell.projectile.duplicate()
		bell_shot.heal_pulse = _pct_more(bell_shot.heal_pulse, heal_up)
		bell.projectile = bell_shot
		a.after_zone = bell
	var area := int(fx.get("area", 0))
	if area != 0:
		a.area_radius = _pct(a.area_radius, area)
		a.reach = _pct(a.reach, area)
		if a.projectile != null:
			var p: ProjectileData = a.projectile.duplicate()
			p.speed = _pct(p.speed, area)
			p.lifetime = _pct(p.lifetime, area)
			p.radius = _pct(p.radius, area)
			a.projectile = p
	# Survivor mode's Empower cards (SurvivorCards): one star chart axis each.
	var span := int(fx.get("span", 0))
	if span != 0:
		a.area_radius = _pct(a.area_radius, span)
		a.half_width = _pct(a.half_width, span)
		if a.projectile != null:
			var p: ProjectileData = a.projectile.duplicate()
			p.radius = _pct(p.radius, span)
			p.burst_radius = _pct(p.burst_radius, span)
			a.projectile = p
	var knock := int(fx.get("knock", 0))
	if knock != 0:
		a.push_distance = _pct(a.push_distance, knock)
	if head:
		var rng := int(fx.get("range", 0))
		a.reach = _pct(a.reach, rng)
		a.move_distance = _pct(a.move_distance, rng)
		var dur := int(fx.get("duration", 0))
		if (rng != 0 or dur != 0) and a.projectile != null:
			var p2: ProjectileData = a.projectile.duplicate()
			p2.speed = _pct(p2.speed, rng)
			p2.seek_range = _pct(p2.seek_range, rng)
			p2.lifetime = _pct(p2.lifetime, dur)
			a.projectile = p2
		a.hit_status = _buff_longer(a.hit_status, dur)
	_apply_super_fx(a, fx, head)
	if head:
		_apply_heal_fx(a, fx)
		_apply_zone_fx(a, fx, source)
		_apply_wizard_fx(a, fx, source)
		_apply_druid_fx(a, fx, source)
		_apply_barbarian_fx(a, fx, source)
		_apply_crusader_fx(a, fx, source)
		_apply_gladiator_fx(a, fx, source)
		_apply_scholar_fx(a, fx, source)
		_apply_cleric_fx(a, fx, source)
		_apply_assassin_fx(a, fx, source)
		_apply_monk_fx(a, fx, source)
		_apply_monk_super_fx(a, fx, source)
	if a.hit_status != null:
		a.hit_status = _buff_longer(a.hit_status, int(fx.get("status", 0)))
	elif fx.get("add_status", false) and (a.damage > 0 or a.damage_percent > 0 or a.projectile != null):
		var status := _purpose_status(source)
		if status != null:
			a.hit_status = status
	if head:
		_apply_ranger_fx(a, fx, source)


## A damage node grows every part of a two-part Skill (ActionData.part2) and the tile a trail lays, each by its own
## damage kind's base. The copies are the baked Skill's own: the shared resources are never touched.
static func _damage_other_parts(a: ActionData, percent: int, fx: Dictionary, source: ActionData) -> void:
	if a.part2 != null:
		var part: ActionData = a.part2.duplicate()
		_grow_damage(part, percent)
		a.part2 = part
	if a.trail_action != null and (a.trail_action.damage > 0 or a.trail_action.damage_percent > 0):
		var tile: ActionData = a.trail_action.duplicate()
		_grow_damage(tile, percent)
		_name_tile(tile, "trail", fx, source)
		a.trail_action = tile


static func _grow_damage(a: ActionData, percent: int) -> void:
	if a.required_class == ActionData.WeaponClass.MELEE or a.required_class == ActionData.WeaponClass.RANGED:
		a.damage_percent = _pct(a.damage_percent, percent)
	else:
		a.damage = _pct_more(a.damage, percent)


## The Super modifiers' effects (old Super modifiers, now tree nodes): bars, homing shots, a status, a
## pull, the class uniques.
static func _apply_super_fx(a: ActionData, fx: Dictionary, head: bool) -> void:
	var bars := int(fx.get("bars", 0))
	if head and bars > 0 and a.super_cost > 0:
		a.super_cost = mini(MAX_BARS, a.super_cost + bars)
	if fx.get("seek", false) and a.projectile != null and a.projectile.motion == ProjectileData.Motion.STRAIGHT:
		var p: ProjectileData = a.projectile.duplicate()
		p.motion = ProjectileData.Motion.SEEK
		a.projectile = p
	var hits := not a.no_hitbox and (a.damage > 0 or a.damage_percent > 0 or a.projectile != null)
	var status := str(fx.get("set_status", ""))
	if status != "" and a.hit_status == null and hits:
		var path := STATUS_DIR + status + ".tres"
		if ResourceLoader.exists(path):
			a.hit_status = load(path)
	if fx.get("pull", false) and a.push_distance > 4:
		a.push_distance = -maxi(15, a.push_distance / 2)
	if fx.get("follow", false) and a.projectile != null and a.projectile.speed == 0 \
			and a.projectile.max_hits > 1 and a.projectile.burst_radius == 0 and a.projectile.motion == ProjectileData.Motion.STRAIGHT \
			and not a.projectile.familiar:
		# A planted zone that stays on its owner: an ORBIT at radius 0 hitting everyone.
		var z: ProjectileData = a.projectile.duplicate()
		z.motion = ProjectileData.Motion.ORBIT
		z.orbit_radius = 0
		z.orbit_turn = 0
		z.orbit_count = 1
		z.pierce = true
		a.projectile = z
	if fx.get("familiar", false) and a.projectile != null and not a.projectile.familiar \
			and a.projectile.motion == ProjectileData.Motion.STRAIGHT and a.projectile.speed > 0:
		# The shot becomes a familiar with a will of its own (the Wizard's unique).
		var fam: ProjectileData = a.projectile.duplicate()
		fam.motion = ProjectileData.Motion.SEEK
		fam.familiar = true
		fam.orbit_radius = 70
		fam.orbit_turn = 3
		fam.lifetime = maxi(fam.lifetime, 300)
		fam.pierce = false
		fam.max_hits = maxi(fam.max_hits, 6)
		fam.familiar_look = &"wisp"
		fam.hit_interval = maxi(fam.hit_interval, 30)
		a.projectile = fam
	var lasting := int(fx.get("lasting", 0))
	if head and lasting != 0 and a.active > 1:
		a.active = _pct(a.active, lasting)
	var armor := int(fx.get("hyperarmor", 0))
	if armor > a.hyperarmor_percent:
		a.hyperarmor_percent = armor
	var mark := int(fx.get("mark", 0))
	if mark > 0 and hits:
		a.mark_percent = maxi(a.mark_percent, mark)
		a.mark_frames = maxi(a.mark_frames, MARK_FRAMES)
	var mend := int(fx.get("mend", 0))
	if head and mend > 0:
		a.heal = a.heal + mend if a.heal <= 0 else _pct(a.heal, 40)


## The heal and cost capstones (docs/content/skill-tree-capstones-spec.md, bundle B1). They only set fields on the
## copy `a` (ActionData "Heal capstones", BuffData.thorns_status); the sim reads them, so a replica that rebuilds
## the Skill from `baked_fx` has them too.
static func _apply_heal_fx(a: ActionData, fx: Dictionary) -> void:
	if fx.has("cooldown"):
		a.cooldown_ticks = maxi(a.cooldown_ticks, int(fx.cooldown))
	if fx.has("cooldown_cut"):
		a.cooldown_ticks = _pct(a.cooldown_ticks, -int(fx.cooldown_cut))
	a.mana_cost = maxi(0, a.mana_cost + int(fx.get("mana_add", 0)))
	a.heal_range_percent += int(fx.get("heal_range", 0))
	if a.heal_radius > 0:
		a.heal_radius = _pct(a.heal_radius, int(fx.get("heal_radius", 0)))
	elif int(fx.get("heal_radius_set", 0)) > 0:
		a.heal_radius = int(fx.heal_radius_set)
	if fx.get("heal_radius_from_area", false):
		a.heal_radius = maxi(a.heal_radius, a.area_radius)
	if int(fx.get("heal_chain", 0)) > 0:
		a.heal_chain = int(fx.heal_chain)
		a.heal_chain_falloff = clampi(int(fx.get("heal_chain_falloff", 0)), 0, 100)
	if int(fx.get("heal_burn", 0)) > 0:
		a.heal_burn_percent = int(fx.heal_burn)
		a.heal_burn_status = load(STATUS_DIR + "burning.tres")
	if fx.get("heal_lowest", false):
		a.heal_lowest = true
	a.low_heal_bonus_percent += int(fx.get("low_heal_bonus", 0))
	if int(fx.get("health_cost", 0)) > 0:
		a.health_cost_percent = int(fx.health_cost)
		a.mana_cost = 0
	if fx.get("heal_others_only", false):
		a.heal_others_only = true
	if int(fx.get("buff_radius", 0)) > 0 and a.self_buff != null:
		a.buff_radius = int(fx.buff_radius)
	var thorns := str(fx.get("buff_thorns", ""))
	if thorns != "" and a.self_buff != null and ResourceLoader.exists(STATUS_DIR + thorns + ".tres"):
		var b: BuffData = a.self_buff.duplicate()
		b.thorns_status = load(STATUS_DIR + thorns + ".tres")
		a.self_buff = b
	var ally_buff := str(fx.get("area_ally_buff", ""))
	if ally_buff != "" and ResourceLoader.exists(STATUS_DIR + ally_buff + ".tres"):
		a.area_ally_buff = load(STATUS_DIR + ally_buff + ".tres")
	if fx.get("at_ally", false):
		a.at_ally = true
	if int(fx.get("channel_heal", 0)) > 0 and a.heal > 0:
		a.channel_heal_percent = int(fx.channel_heal)
		a.channel_mana = int(fx.get("channel_mana", 0))
		a.cast_shape = ActionData.CastShape.CHANNEL
		a.active = maxi(a.active, 2)


## The shot and zone capstones (docs/content/skill-tree-capstones-spec.md, bundle B2). Like the heal ones they only set
## fields on the copy `a` (ActionData "Zone capstones", ProjectileData copies, zone tiles); the sim reads them, so a
## replica that rebuilds the Skill from `baked_fx` has them too. `source` is the Skill's file the copy is from.
static func _apply_zone_fx(a: ActionData, fx: Dictionary, source: ActionData) -> void:
	var planted := a.projectile != null and a.projectile.speed == 0
	if int(fx.get("shots", 0)) > 1 and a.projectile != null:
		a.shots = int(fx.shots)
		a.shot_percent = int(fx.get("shot_percent", 100))
		a.shot_fan = bool(fx.get("shot_fan", false))
		if a.projectile.familiar and a.projectile.motion != ProjectileData.Motion.STRAIGHT:
			# A familiar is not fired in a fan: its extra shots are more of it (two wolves, two cubs).
			var more: ProjectileData = a.projectile.duplicate()
			more.orbit_count = maxi(more.orbit_count, a.shots)
			a.projectile = more
	if int(fx.get("status_burst", 0)) > 0:
		a.status_burst_percent = int(fx.status_burst)
	if int(fx.get("ally_heal_percent", 0)) > 0 and a.projectile != null:
		a.ally_heal_percent = int(fx.ally_heal_percent)
	if int(fx.get("zone_heal", 0)) > 0 and planted:
		var z: ProjectileData = a.projectile.duplicate()
		z.heal_pulse = maxi(z.heal_pulse, int(fx.zone_heal))
		a.projectile = z
	if int(fx.get("expire_burst", 0)) > 0 and planted:
		a.expire_burst_percent = int(fx.expire_burst)
		var status := str(fx.get("expire_status", ""))
		if status != "" and ResourceLoader.exists(STATUS_DIR + status + ".tres"):
			a.expire_status = load(STATUS_DIR + status + ".tres")
	if int(fx.get("zone_seconds", 0)) > 0 and planted:
		var cfg := _sim_config()
		var seconds := int(fx.zone_seconds)
		var s: ProjectileData = a.projectile.duplicate()
		s.lifetime = maxi(s.lifetime, seconds * CombatSim.TICKS_PER_SECOND)
		s.max_hits = seconds + 1
		s.hit_interval = cfg.zone_tick_ticks
		s.pierce = false
		a.projectile = s
		a.zone_seconds = seconds
	if int(fx.get("trail_heal", 0)) > 0 and a.trail_action != null and a.trail_action.projectile != null:
		var tile: ActionData = a.trail_action.duplicate()
		tile.damage = 0
		tile.damage_percent = 0
		tile.hit_status = null
		var tp: ProjectileData = tile.projectile.duplicate()
		tp.heal_pulse = int(fx.trail_heal)
		tile.projectile = tp
		_name_tile(tile, "trail", fx, source)
		a.trail_action = tile
	if int(fx.get("charges", 0)) > 1:
		a.charges = int(fx.charges)
	if int(fx.get("land_burst", 0)) > 0 and a.move_distance > 0:
		a.land_burst_percent = int(fx.land_burst)
	if int(fx.get("pulses", 0)) > 0:
		a.pulses = int(fx.pulses)
		a.pulse_percent = int(fx.get("pulse_percent", 100))
		a.pulse_interval = int(fx.get("pulse_interval", 60))
	if int(fx.get("after_zone_heal", 0)) > 0:
		var tile := ActionData.new()
		tile.id = StringName(str(a.id) + "_zone")
		tile.display_name = a.display_name
		tile.required_class = a.required_class
		tile.requires_strength = a.requires_strength
		tile.requires_intelligence = a.requires_intelligence
		tile.requires_dexterity = a.requires_dexterity
		tile.requires_spirit = a.requires_spirit
		tile.no_hitbox = true
		var zp := ProjectileData.new()
		zp.speed = 0
		zp.spawn_distance = 0
		zp.max_hits = 1
		zp.lifetime = maxi(1, int(fx.get("after_zone_seconds", 1))) * CombatSim.TICKS_PER_SECOND
		zp.radius = a.heal_radius if a.heal_radius > 0 else (a.area_radius if a.area_radius > 0 else _sim_config().after_zone_radius_px)
		zp.heal_pulse = int(fx.after_zone_heal)
		tile.projectile = zp
		_name_tile(tile, "after", fx, source)
		a.after_zone = tile


## The Wizard's capstones and Super ideas (docs/content/skill-tree-capstones-spec.md, "Wizard"). Like the others they only
## set fields on the copy `a` (ActionData "Wizard capstones", ProjectileData copies, tile actions named with `_name_tile`);
## the sim reads them, so a replica that rebuilds the Skill from `baked_fx` has them too.
static func _apply_wizard_fx(a: ActionData, fx: Dictionary, source: ActionData) -> void:
	var p := a.projectile
	var planted := p != null and p.speed == 0
	if fx.get("pierce", false) and p != null:
		var z: ProjectileData = p.duplicate()
		z.pierce = true
		z.once_each = true
		z.max_hits = maxi(z.max_hits, 12)
		z.hit_interval = 0
		a.projectile = z
	if fx.get("single", false) and p != null:
		var z: ProjectileData = p.duplicate()
		z.pierce = false
		z.once_each = false
		z.max_hits = 1
		a.projectile = z
	if int(fx.get("end_burst", 0)) > 0 and p != null and not planted:
		a.expire_burst_percent = int(fx.end_burst)
		a.end_burst_radius = int(fx.get("end_radius", 80))
	if fx.get("launch", false) and p != null and p.motion == ProjectileData.Motion.ORBIT:
		var z: ProjectileData = p.duplicate()
		z.motion = ProjectileData.Motion.SEEK
		z.familiar = false
		z.speed = 420
		z.lifetime = 120
		z.max_hits = 1
		z.hit_interval = 0
		z.seek_range = 420
		a.projectile = z
	if fx.get("hunt", false) and p != null and p.motion == ProjectileData.Motion.ORBIT:
		var z: ProjectileData = p.duplicate()
		z.motion = ProjectileData.Motion.SEEK
		z.familiar = true
		z.familiar_look = &"wisp"
		z.speed = 260
		z.seek_range = 360
		z.max_hits = int(fx.get("hunt_hits", 10))
		z.hit_interval = 30
		a.projectile = z
	if fx.get("shield_burn", false):
		var b: BuffData = load(STATUS_DIR + "fire_shield.tres").duplicate()
		b.thorns_status = load(STATUS_DIR + "burning.tres")
		a.self_buff = b
	if int(fx.get("owl_guard", 0)) > 0 and p != null and p.motion == ProjectileData.Motion.SEEK:
		var z: ProjectileData = p.duplicate()
		z.seek_range = int(fx.owl_guard)
		z.hit_interval = maxi(1, z.hit_interval - 10)
		a.projectile = z
	if int(fx.get("count", 0)) > 0 and p != null and p.motion != ProjectileData.Motion.STRAIGHT:
		var z: ProjectileData = p.duplicate()
		z.orbit_count = int(fx.count)
		a.projectile = z
		a.damage = _pct(a.damage, int(fx.get("count_percent", 100)) - 100)
	var swap := str(fx.get("swap_status", ""))
	if swap != "" and ResourceLoader.exists(STATUS_DIR + swap + ".tres"):
		a.hit_status = load(STATUS_DIR + swap + ".tres")
	if int(fx.get("zone_long", 0)) > 0 and planted:
		var z: ProjectileData = p.duplicate()
		z.lifetime = _pct(z.lifetime, int(fx.zone_long))
		z.max_hits = _pct(z.max_hits, int(fx.zone_long))
		a.projectile = z
	if fx.get("no_trail", false):
		a.trail_action = null
		a.trail_interval = 0
	if a.trail_action != null and a.trail_action.projectile != null and (fx.has("trail_damage") or fx.has("trail_span") \
			or fx.has("trail_seconds") or fx.has("trail_grow_px")):
		var tile: ActionData = a.trail_action.duplicate()
		tile.damage = _pct(tile.damage, int(fx.get("trail_damage", 0)))
		var tp: ProjectileData = tile.projectile.duplicate()
		tp.radius = _pct(tp.radius, int(fx.get("trail_span", 0)))
		tp.lifetime = _pct(tp.lifetime, int(fx.get("trail_seconds", 0)))
		tp.max_hits = _pct(tp.max_hits, int(fx.get("trail_seconds", 0)))
		tp.grow_px_per_second += int(fx.get("trail_grow_px", 0))
		tile.projectile = tp
		_name_tile(tile, "trail", fx, source)
		a.trail_action = tile
	if fx.get("companion", false):
		a.companion = _companion_tile(a, fx, source)
		a.companion_at_end = bool(fx.get("companion_at_end", false))
		_name_tile(a.companion, "companion", fx, source)
	if int(fx.get("chain_jump", 0)) > 0:
		a.chain_jump = int(fx.chain_jump)
		a.chain_falloff = clampi(int(fx.get("chain_falloff", 0)), 0, 100)
		if p != null:
			var z: ProjectileData = a.projectile.duplicate()
			z.pierce = false
			z.once_each = false
			z.max_hits = 1
			a.projectile = z
	if int(fx.get("line_zone", 0)) > 0:
		var tile := _zone_tile(a, "_line", int(fx.get("line_damage", 0)), int(fx.get("line_radius", 50)),
			int(fx.get("line_seconds", 3)), str(fx.get("line_status", "slowed")))
		a.line_zone = tile
		a.line_zone_count = int(fx.line_zone)
		a.line_zone_spacing = int(fx.get("line_spacing", 100))
		_name_tile(tile, "line", fx, source)
	if int(fx.get("around", 0)) > 0:
		a.projectile = null
		a.area_radius = int(fx.around)
		a.reach = 0
		a.half_width = 0
		a.no_hitbox = false
	if int(fx.get("wall", 0)) > 0 and p != null:
		var z: ProjectileData = a.projectile.duplicate()
		z.rolls = true
		z.rubble_px = int(fx.wall)
		z.rubble_seconds = int(fx.get("wall_seconds", 4))
		z.rubble_max = 4
		a.projectile = z
	if int(fx.get("start_burst", 0)) > 0:
		a.start_burst_percent = int(fx.start_burst)
	if int(fx.get("mirror", 0)) > 0:
		a.mirror_ticks = int(fx.mirror) * CombatSim.TICKS_PER_SECOND
	if int(fx.get("core_radius", 0)) > 0 and planted:
		var z: ProjectileData = a.projectile.duplicate()
		z.core_radius = int(fx.core_radius)
		z.core_status = load(STATUS_DIR + str(fx.get("core_status", "rooted")) + ".tres")
		a.projectile = z
	if int(fx.get("drift", 0)) > 0 and planted:
		var z: ProjectileData = a.projectile.duplicate()
		z.drift = int(fx.drift)
		z.seek_range = int(fx.get("drift_range", 400))
		a.projectile = z
	var self_status := str(fx.get("self_status", ""))
	if self_status != "" and ResourceLoader.exists(STATUS_DIR + self_status + ".tres"):
		a.self_buff = load(STATUS_DIR + self_status + ".tres")
	if int(fx.get("ring", 0)) > 0:
		a.ring_px = int(fx.ring)
		a.ring_seconds = int(fx.get("ring_seconds", 4))
	if int(fx.get("hail", 0)) > 0 and planted:
		a.hail_percent = int(fx.hail)
		a.hail_interval = int(fx.get("hail_interval", 30))
		a.hail_radius = int(fx.get("hail_radius", 60))
	if int(fx.get("split", 0)) > 0:
		a.split_percent = int(fx.split)
	if int(fx.get("twin", 0)) > 0:
		a.twin_px = int(fx.twin)
		a.twin_percent = int(fx.get("twin_percent", 100))
	if fx.get("dive", false) and p != null:
		var z: ProjectileData = p.duplicate()
		z.motion = ProjectileData.Motion.STRAIGHT
		z.familiar = false
		z.speed = 0
		z.lifetime = 45
		z.max_hits = 1
		z.hit_interval = 0
		z.radius = 24
		z.burst_radius = int(fx.get("dive_radius", 90))
		z.rain_count = int(fx.get("dive_count", 7))
		z.rain_radius = int(fx.get("dive_spread", 420))
		a.projectile = z


## The tile of a Wizard companion: a familiar (or a few) of the Skill's own damage kind that hunts for a while.
static func _companion_tile(a: ActionData, fx: Dictionary, source: ActionData) -> ActionData:
	var t := _plain_tile(a, "_companion")
	t.damage = int(fx.get("companion_damage", 10))
	t.hitstop = 8
	var zp := ProjectileData.new()
	zp.motion = ProjectileData.Motion.SEEK
	zp.familiar = true
	zp.familiar_look = StringName(str(fx.get("companion_look", "wisp")))
	zp.speed = int(fx.get("companion_speed", 240))
	zp.lifetime = int(fx.get("companion_seconds", 6)) * CombatSim.TICKS_PER_SECOND
	zp.radius = int(fx.get("companion_radius", 16))
	zp.max_hits = int(fx.get("companion_hits", 8))
	zp.hit_interval = 36
	zp.seek_range = 420
	zp.orbit_radius = 50
	zp.orbit_turn = 1
	zp.orbit_count = int(fx.get("companion_count", 1))
	zp.spawn_distance = 0
	t.projectile = zp
	var status := str(fx.get("companion_status", ""))
	if status != "" and ResourceLoader.exists(STATUS_DIR + status + ".tres"):
		t.hit_status = load(STATUS_DIR + status + ".tres")
	return t


## A planted zone tile (the Wizard's laid lines): `percent` of the Skill's damage every half second for `seconds`.
static func _zone_tile(a: ActionData, tag: String, percent: int, radius: int, seconds: int, status: String) -> ActionData:
	var t := _plain_tile(a, tag)
	t.damage = _pct(a.damage, percent - 100)
	var zp := ProjectileData.new()
	zp.speed = 0
	zp.spawn_distance = 0
	zp.radius = radius
	zp.lifetime = seconds * CombatSim.TICKS_PER_SECOND
	zp.max_hits = seconds * 2
	zp.hit_interval = 30
	t.projectile = zp
	if status != "" and ResourceLoader.exists(STATUS_DIR + status + ".tres"):
		t.hit_status = load(STATUS_DIR + status + ".tres")
	return t


## A bare action to hang a projectile on, with `a`'s class and stat needs (so its damage scales like the Skill's).
static func _plain_tile(a: ActionData, tag: String) -> ActionData:
	var t := ActionData.new()
	t.id = StringName(str(a.id) + tag)
	t.display_name = a.display_name
	t.required_class = a.required_class
	t.requires_strength = a.requires_strength
	t.requires_intelligence = a.requires_intelligence
	t.requires_dexterity = a.requires_dexterity
	t.requires_spirit = a.requires_spirit
	t.startup = 0
	t.active = 1
	t.recovery = 0
	return t
## The Barbarian's capstones (docs/content/skill-tree-capstones-spec.md, "The Barbarian"). Like the others they only set
## fields on the copy `a` (ActionData "Barbarian capstones", BuffData.damage_dealt_percent, tile actions named for
## StateCodec); the sim reads them, so a replica rebuilds the Skill from `baked_fx` and has them too.
static func _apply_barbarian_fx(a: ActionData, fx: Dictionary, source: ActionData) -> void:
	var tps := CombatSim.TICKS_PER_SECOND
	if int(fx.get("taunt", 0)) > 0:
		a.taunt_ticks = maxi(a.taunt_ticks, int(fx.taunt) * tps)
	var swap := str(fx.get("swap_status", ""))
	if swap != "" and ResourceLoader.exists(STATUS_DIR + swap + ".tres"):
		a.hit_status = load(STATUS_DIR + swap + ".tres")
	# A take-less buff on the user (and `ally_radius` px of allies): "you take N% less for S seconds".
	var less := int(fx.get("take_less", 0))
	if less > 0:
		var b: BuffData = a.self_buff.duplicate() if a.self_buff != null else BuffData.new()
		if a.self_buff == null:
			b.id = StringName(str(a.id) + "_guard")
			b.display_name = a.display_name
			b.duration = int(fx.get("take_less_seconds", 4)) * tps
		b.damage_taken_percent = maxi(10, b.damage_taken_percent * (100 - less) / 100)
		a.self_buff = b
	if int(fx.get("take_more", 0)) > 0 and a.self_buff != null:
		var m: BuffData = a.self_buff.duplicate()
		m.damage_taken_percent = m.damage_taken_percent * (100 + int(fx.take_more)) / 100
		a.self_buff = m
	if (int(fx.get("buff_health", 0)) > 0 or int(fx.get("absorb", 0)) > 0 or int(fx.get("buff_burst", 0)) > 0) and a.self_buff != null:
		var g: BuffData = a.self_buff.duplicate()
		g.max_health_percent += int(fx.get("buff_health", 0))
		g.absorb_percent += int(fx.get("absorb", 0))
		g.burst_percent += int(fx.get("buff_burst", 0))
		a.self_buff = g
	if fx.get("no_bonus", false) and a.self_buff != null:
		var n: BuffData = a.self_buff.duplicate()
		n.hit_bonus_damage = 0
		n.damage_dealt_percent = 100
		a.self_buff = n
	if int(fx.get("ally_radius", 0)) > 0 and a.self_buff != null:
		a.buff_radius = int(fx.ally_radius)
		var share := int(fx.get("ally_share", 100))
		if share < 100:
			var w: BuffData = a.self_buff.duplicate()
			w.damage_taken_percent = 100 - (100 - w.damage_taken_percent) * share / 100
			w.hit_bonus_damage = w.hit_bonus_damage * share / 100
			w.damage_dealt_percent = 100 + (w.damage_dealt_percent - 100) * share / 100
			w.absorb_percent = w.absorb_percent * share / 100
			a.ally_buff = w
	if int(fx.get("splash", 0)) > 0:
		a.splash_count = int(fx.splash)
		a.splash_percent = int(fx.get("splash_percent", 100))
	if int(fx.get("carry", 0)) > 0 and a.move_distance > 0:
		a.carry_count = maxi(a.carry_count, int(fx.carry))
	if a.carry_count > 0 and int(fx.get("carry_throw", 0)) > 0:
		a.carry_throw_px = int(fx.carry_throw)
		var cs := str(fx.get("carry_status", ""))
		if cs != "" and ResourceLoader.exists(STATUS_DIR + cs + ".tres"):
			a.carry_status = load(STATUS_DIR + cs + ".tres")
	if fx.get("pass_through", false) and a.move_distance > 0:
		a.pass_through = true
	if fx.get("shove", false):
		a.shoves = true
	if int(fx.get("cast", 0)) > 0:
		a.cast_shape = ActionData.CastShape.CAST
		a.startup = int(fx.cast)
	if int(fx.get("area_set", 0)) > 0:
		a.area_radius = int(fx.area_set)
		a.reach = 0
		a.half_width = 0
	if int(fx.get("line_count", 0)) > 0:
		a.line_offset_px = int(fx.get("line_offset", 0))
		a.line_count = int(fx.line_count)
		a.line_spacing = int(fx.get("line_spacing", 60))
		a.line_dirs = int(fx.get("line_dirs", 1))
		a.line_tile = _barb_zone_tile(a, "line", fx, source, "line_")
	if a.trail_action != null and a.trail_action.projectile != null \
			and (str(fx.get("trail_status", "")) != "" or int(fx.get("trail_taunt", 0)) > 0 or int(fx.get("trail_burst", 0)) > 0):
		var tile: ActionData = a.trail_action.duplicate()
		var ts := str(fx.get("trail_status", ""))
		if ts != "" and ResourceLoader.exists(STATUS_DIR + ts + ".tres"):
			tile.hit_status = load(STATUS_DIR + ts + ".tres")
		tile.taunt_ticks = maxi(tile.taunt_ticks, int(fx.get("trail_taunt", 0)) * tps)
		if int(fx.get("trail_burst", 0)) > 0:
			tile.expire_burst_percent = int(fx.trail_burst)
		_name_tile(tile, "trail", fx, source)
		a.trail_action = tile
	if int(fx.get("taunt_all", 0)) > 0:
		a.taunt_all_ticks = int(fx.taunt_all) * tps
	if int(fx.get("flank", 0)) > 0:
		a.flank_px = int(fx.flank)
		a.flank_percent = int(fx.get("flank_percent", 100))
		if a.flank_projectile != null:
			a.projectile = a.flank_projectile
	if int(fx.get("kill_heal", 0)) > 0:
		a.kill_heal_percent += int(fx.kill_heal)
	if int(fx.get("rift_time", 0)) != 0 and a.rift_px > 0:
		a.rift_ticks = _pct(a.rift_ticks, int(fx.rift_time))
	if fx.get("rift_ring", false) and a.rift_px > 0:
		a.rift_ring = true
		a.rift_px = int(fx.get("rift_ring_px", 110))
	if int(fx.get("bleed_mana", 0)) > 0:
		a.bleed_mana = int(fx.bleed_mana)
	if int(fx.get("walk", 0)) > 0:
		a.walk_percent = int(fx.walk)
	if int(fx.get("leap_ally", 0)) > 0 and a.move_distance > 0:
		a.leap_ally_px = int(fx.leap_ally)
	if int(fx.get("stagger_bonus", 0)) > 0:
		a.stagger_bonus_percent += int(fx.stagger_bonus)


## A ground tile of Skill `a` (the line capstones): a planted zone of `<prefix>radius` px lasting `<prefix>seconds`, hitting
## every second for `<prefix>percent` of the Skill's damage, with the status `<prefix>status` and the taunt
## `<prefix>taunt` (seconds). A tile of a baked Skill is named for StateCodec.
static func _barb_zone_tile(a: ActionData, part: String, fx: Dictionary, source: ActionData, prefix: String) -> ActionData:
	var tile := ActionData.new()
	tile.id = StringName(str(a.id) + "_" + part)
	tile.display_name = a.display_name
	tile.required_class = a.required_class
	tile.requires_strength = a.requires_strength
	tile.requires_intelligence = a.requires_intelligence
	tile.requires_dexterity = a.requires_dexterity
	tile.requires_spirit = a.requires_spirit
	tile.own_scaling = a.own_scaling
	tile.kind = ActionData.Kind.ATTACK
	tile.startup = 0
	tile.active = 1
	tile.recovery = 0
	var percent := int(fx.get(prefix + "percent", 0))
	tile.damage = _pct(a.damage, percent - 100) if a.damage > 0 and percent > 0 else 0
	tile.damage_percent = _pct(a.damage_percent, percent - 100) if a.damage_percent > 0 and percent > 0 else 0
	var status := str(fx.get(prefix + "status", ""))
	if status != "" and ResourceLoader.exists(STATUS_DIR + status + ".tres"):
		tile.hit_status = load(STATUS_DIR + status + ".tres")
	tile.taunt_ticks = int(fx.get(prefix + "taunt", 0)) * CombatSim.TICKS_PER_SECOND
	tile.expire_burst_percent = int(fx.get(prefix + "burst", 0))
	tile.blocks_shots = bool(fx.get(prefix + "blocks", false))
	var seconds := maxi(1, int(fx.get(prefix + "seconds", 4)))
	var zp := ProjectileData.new()
	zp.speed = 0
	zp.spawn_distance = 0
	zp.radius = int(fx.get(prefix + "radius", 40))
	zp.lifetime = seconds * CombatSim.TICKS_PER_SECOND
	zp.max_hits = seconds + 1
	zp.hit_interval = _sim_config().zone_tick_ticks
	tile.projectile = zp
	_name_tile(tile, part, fx, source)
	return tile


## A second cast of `a` right after it (Leap Again, There and Back): shorter to start, `again` percent of the damage, no
## cost, and (`again_back`) the other way.
static func _again(a: ActionData, fx: Dictionary) -> ActionData:
	var w: ActionData = a.duplicate()
	w.startup = maxi(2, a.startup / 3)
	w.mana_cost = 0
	w.cooldown_ticks = 0
	w.next_action = a.next_action
	w.line_count = 0
	w.line_tile = null
	w.damage = _pct(w.damage, int(fx.again) - 100)
	w.damage_percent = _pct(w.damage_percent, int(fx.again) - 100)
	w.face_back = a.face_back != bool(fx.get("again_back", false))
	return w


## The Ranger's capstones (docs/content/skill-tree-capstones-spec.md, "Ranger"): Mark riders, statuses, traps, shots that
## ramp, bounce, split or ring, movement that hits or returns, echoes, a steered storm. They only set fields on the copy `a`
## (ActionData "Ranger capstones", ProjectileData copies, the trap tile in `after_zone`); the rules are RangerRules.
static func _apply_ranger_fx(a: ActionData, fx: Dictionary, source: ActionData) -> void:
	# Mark
	if int(fx.get("mark_strength", 0)) != 0 and a.mark_percent > 0:
		a.mark_percent = _pct(a.mark_percent, int(fx.mark_strength))
	if int(fx.get("mark_time", 0)) != 0 and a.mark_frames > 0:
		a.mark_frames = _pct(a.mark_frames, int(fx.mark_time))
	if fx.get("mark_single", false):
		a.mark_single = true
	a.mark_spread = maxi(a.mark_spread, int(fx.get("mark_spread", 0)))
	if fx.get("mark_jump", false):
		a.mark_jump = true
	a.mark_deepen = maxi(a.mark_deepen, int(fx.get("mark_deepen", 0)))
	# Statuses
	var swap := str(fx.get("swap_status", ""))
	if swap != "" and ResourceLoader.exists(STATUS_DIR + swap + ".tres"):
		a.hit_status = load(STATUS_DIR + swap + ".tres")
	if int(fx.get("hobble", 0)) > 0:
		var slow: BuffData = load(STATUS_DIR + "slowed.tres").duplicate()
		slow.move_speed_percent = int(fx.get("hobble_move", 40))
		slow.action_speed_percent = int(fx.get("hobble_action", 70))
		slow.duration = int(fx.hobble)
		a.hit_status = slow
	var dot := str(fx.get("status_dot", ""))
	if dot != "" and a.hit_status != null and ResourceLoader.exists(STATUS_DIR + dot + ".tres"):
		var src: BuffData = load(STATUS_DIR + dot + ".tres")
		var both: BuffData = a.hit_status.duplicate()
		both.dot_damage = src.dot_damage
		both.dot_interval = src.dot_interval
		a.hit_status = both
	if int(fx.get("marked_dot", 0)) > 1 and a.hit_status != null and a.hit_status.dot_damage > 0:
		var deep: BuffData = a.hit_status.duplicate()
		deep.dot_damage = a.hit_status.dot_damage * int(fx.marked_dot)
		a.marked_status = deep
	if int(fx.get("status_splash", 0)) > 0 and a.hit_status != null:
		a.splash_status = _buff_longer(a.hit_status, int(fx.get("status_splash_percent", 100)) - 100)
		a.splash_radius = int(fx.status_splash)
	var first := str(fx.get("first_status", ""))
	if first != "" and ResourceLoader.exists(STATUS_DIR + first + ".tres"):
		a.first_status = load(STATUS_DIR + first + ".tres")
	var last := str(fx.get("last_status", ""))
	if last != "" and ResourceLoader.exists(STATUS_DIR + last + ".tres"):
		a.last_status = load(STATUS_DIR + last + ".tres")
	# Shots
	if int(fx.get("ramp", 0)) > 0:
		a.ramp_percent = int(fx.ramp)
		a.ramp_marked = bool(fx.get("ramp_marked", false))
	a.bounce = maxi(a.bounce, int(fx.get("bounce", 0)))
	a.split = maxi(a.split, int(fx.get("shot_split", 0)))
	if fx.get("shot_ring", false):
		a.shot_ring = true
	a.fell_percent = maxi(a.fell_percent, int(fx.get("fell_marked", 0)))
	if a.projectile != null:
		var p: ProjectileData = a.projectile.duplicate()
		var changed := false
		if int(fx.get("wall_bounce", 0)) > 0:
			a.wall_bounce = int(fx.wall_bounce)
			p.lifetime = p.lifetime * (1 + a.wall_bounce)
			changed = true
		if fx.get("returning", false):
			p.returns = true
			p.lifetime = p.lifetime * 2
			p.max_hits = p.max_hits * 3
			changed = true
		if int(fx.get("focus_hits", 0)) > 0:
			p.max_hits = int(fx.focus_hits)
			p.pierce = false
			p.hit_interval = 2 if p.max_hits > 1 else 0
			p.radius = mini(p.radius, 24)
			changed = true
		if fx.get("pierce_all", false):
			p.pierce = true
			changed = true
		if int(fx.get("extra_hits", 0)) > 0:
			p.max_hits += int(fx.extra_hits)
			changed = true
		if int(fx.get("wolves", 0)) > 0:
			p.orbit_count = int(fx.wolves)
			changed = true
		if fx.get("hunt_spread", false):
			p.hunt_spread = true
			changed = true
		if int(fx.get("circle", 0)) > 0 and p.motion != ProjectileData.Motion.STRAIGHT:
			p.motion = ProjectileData.Motion.ORBIT
			p.lifetime = int(fx.circle) * CombatSim.TICKS_PER_SECOND
			p.orbit_radius = int(fx.get("circle_radius", 90))
			p.max_hits = int(fx.get("circle_hits", 40))
			p.hit_interval = 20
			changed = true
		if changed:
			a.projectile = p
	if fx.get("mark_renew", false):
		a.mark_renew = true
	if int(fx.get("share_buff", 0)) > 0 and a.contact_buff != null:
		if a.self_buff == null:
			a.self_buff = a.contact_buff
		a.buff_radius = int(fx.share_buff)
	if int(fx.get("blur", 0)) > 0:
		for key in ["contact_buff", "self_buff"]:
			var b: BuffData = a.get(key)
			if b != null:
				var blurred: BuffData = b.duplicate()
				blurred.combo_shots = int(fx.blur)
				a.set(key, blurred)
		var shot := ActionData.new()
		shot.id = StringName(str(a.id) + "_blur")
		shot.display_name = a.display_name
		shot.required_class = a.required_class
		shot.requires_strength = a.requires_strength
		shot.requires_intelligence = a.requires_intelligence
		shot.requires_dexterity = a.requires_dexterity
		shot.requires_spirit = a.requires_spirit
		shot.damage_percent = int(fx.get("blur_percent", 60))
		shot.damage = int(fx.get("blur_flat", 8))
		var arrow := ProjectileData.new()
		arrow.speed = 620
		arrow.lifetime = 40
		arrow.radius = 10
		arrow.spawn_distance = 28
		shot.projectile = arrow
		_name_tile(shot, "blur", fx, source)
		a.blur_shot = shot
	# Movement and echoes
	var base_percent := a.damage_percent
	if int(fx.get("path_hit", 0)) > 0:
		# a Skill with no weapon class (Shadow Step) deals its own flat damage, the others a share of the weapon's
		if a.required_class == ActionData.WeaponClass.MELEE or a.required_class == ActionData.WeaponClass.RANGED:
			if a.no_hitbox:
				a.damage_percent = int(fx.get("path_damage", 40))
		elif a.damage <= 0:
			a.damage = int(fx.get("path_flat", 12))
		a.path_hit_percent = int(fx.path_hit)
	a.step_back_seconds = maxi(a.step_back_seconds, int(fx.get("step_back", 0)))
	if fx.get("chain_dash", false):
		a.chain_dash = true
	if fx.get("spread_strikes", false):
		a.spread_strikes = true
	a.strike_echo_percent += int(fx.get("echo", 0))
	a.stalk_percent = maxi(a.stalk_percent, int(fx.get("stalk", 0)))
	a.hold_percent += int(fx.get("hold_boost", 0))
	if fx.get("no_cooldown", false) or a.cooldown_ticks < 0:
		a.cooldown_ticks = 0
	# Traps: a tile in `after_zone`
	if int(fx.get("trap_seconds", 0)) > 0:
		_make_trap(a, fx, source, base_percent)


## The Ranger capstones that work on the chain of follow-ups (`a.next_action` is already a copy by now): a net on the kick,
## Six Sides, strikes that spread over enemies, being unseen after the last strike.
static func _apply_ranger_chain_fx(a: ActionData, fx: Dictionary) -> void:
	if fx.get("net_kick", false) and a.next_action != null:
		var kick: ActionData = a.next_action
		kick.hit_status = load(STATUS_DIR + "rooted.tres")
		kick.splash_status = kick.hit_status
		kick.splash_radius = int(fx.get("net_radius", 100))
	if fx.get("six_sides", false) and a.next_action != null:
		_double_chain(a)
	if fx.get("spread_strikes", false):
		var link := a.next_action
		var depth := 0
		while link != null and depth < 12:
			link.spread_strikes = true
			link = link.next_action
			depth += 1
	if int(fx.get("unseen", 0)) > 0:
		var tail := a
		var steps := 0
		while tail.next_action != null and steps < 12:
			tail = tail.next_action
			steps += 1
		tail.unseen_seconds = int(fx.unseen)


## Six Sides: the strikes of the chain `a` once more at the end of it (the same three again, 2 frames to start).
static func _double_chain(a: ActionData) -> void:
	var chain: Array[ActionData] = []
	var link := a
	while link != null and chain.size() < 8:
		chain.append(link)
		link = link.next_action
	var again: ActionData = null
	for k in range(chain.size() - 1, -1, -1):
		var c: ActionData = chain[k].duplicate()
		c.id = StringName(str(chain[k].id) + "_again")
		c.startup = mini(c.startup, 2)
		c.home_strike = true
		c.super_cost = 0
		c.next_action = again
		again = c
	chain[-1].next_action = again


## The trap tile of a capstone (Parting Gift, Tripwire, Caltrops, Lingering Image, Pinning Rain): a planted zone with its own
## damage and status, laid where the user stood (or `trap_ahead` px in front, or where the planted projectile ends).
static func _make_trap(a: ActionData, fx: Dictionary, source: ActionData, base_percent: int) -> void:
	var tile := ActionData.new()
	tile.id = StringName(str(a.id) + "_trap")
	tile.display_name = a.display_name
	tile.required_class = a.required_class
	tile.requires_strength = a.requires_strength
	tile.requires_intelligence = a.requires_intelligence
	tile.requires_dexterity = a.requires_dexterity
	tile.requires_spirit = a.requires_spirit
	tile.is_special = a.is_special
	tile.is_gauge_move = a.is_gauge_move
	tile.poise = ActionData.Poise.LIGHT
	var share := maxi(10, int(fx.get("trap_percent", 25)))
	if a.required_class == ActionData.WeaponClass.MELEE or a.required_class == ActionData.WeaponClass.RANGED:
		tile.damage_percent = maxi(1, (base_percent if base_percent > 0 else 100) * share / 100)
	else:
		tile.damage = maxi(1, (a.damage if a.damage > 0 else 12) * share / 100)
	var status := str(fx.get("trap_status", ""))
	if status != "" and ResourceLoader.exists(STATUS_DIR + status + ".tres"):
		tile.hit_status = load(STATUS_DIR + status + ".tres")
	tile.pull_to_centre = int(fx.get("trap_pull", 0))
	var z := ProjectileData.new()
	z.speed = 0
	z.spawn_distance = int(fx.get("trap_ahead", 0))
	z.radius = int(fx.get("trap_radius", _sim_config().ranger_trap_radius_px))
	z.lifetime = int(fx.trap_seconds) * CombatSim.TICKS_PER_SECOND
	z.max_hits = int(fx.get("trap_hits", 1))
	z.hit_interval = int(fx.get("trap_interval", 60)) if z.max_hits > 1 else 0
	tile.projectile = z
	_name_tile(tile, "after", fx, source)
	a.after_zone = tile
	a.trap_at_end = bool(fx.get("trap_at_end", false))
	if fx.get("trap_only", false):
		a.projectile = null
		a.no_hitbox = true


## Marks `tile` (a zone action made at run time) as part of the baked Skill `source` (StateCodec rebuilds it from that).
static func _name_tile(tile: ActionData, part: String, fx: Dictionary, source: ActionData) -> void:
	tile.baked_from = source.data_path()
	tile.baked_fx = fx.duplicate()
	tile.baked_tile = part


static func _sim_config() -> SimConfig:
	return load("res://data/sim_config.tres") as SimConfig


## Proposed: the extra wave of a Super hits for this share of the first.
const WAVE_DAMAGE_PERCENT := 60


static func _pct(value: int, percent: int) -> int:
	return (value * (100 + percent) + 50) / 100 if percent != 0 else value


## `_pct` for a small whole number (a hit of 1 to 4): a rank that adds a percent never rounds away to nothing.
static func _pct_more(value: int, percent: int) -> int:
	var out := _pct(value, percent)
	return out + 1 if percent > 0 and value > 0 and out <= value else out


## `b` lasting `percent` longer (a copy), or `b` itself.
static func _buff_longer(b: BuffData, percent: int) -> BuffData:
	if b == null or percent == 0:
		return b
	var longer: BuffData = b.duplicate()
	longer.duration = _pct(b.duration, percent)
	return longer


## `b` (a copy) with its effects `percent` stronger, `refill` percent more of
## Stamina refilled (a share of the bar) when it starts and `poise` more poise levels; `b`
## itself when null or a transformation.
static func _buff_stronger(b: BuffData, percent: int, refill: int, poise: int) -> BuffData:
	if b == null or b.is_form():
		return b
	var s: BuffData = b.duplicate()
	if percent != 0:
		if s.move_speed_percent != 100:
			s.move_speed_percent = 100 + _pct(s.move_speed_percent - 100, percent)
		if s.action_speed_percent != 100:
			s.action_speed_percent = 100 + _pct(s.action_speed_percent - 100, percent)
		s.hit_bonus_damage = _pct(s.hit_bonus_damage, percent)
		s.damage_dealt_percent = 100 + _pct(s.damage_dealt_percent - 100, percent)
		s.refill_dodge_percent = mini(100, _pct(s.refill_dodge_percent, percent))
	if refill > 0:
		s.refill_dodge_percent = mini(100, s.refill_dodge_percent + refill)
	s.poise_bonus += poise
	return s


## The status Affliction gives `a`, by its purpose (Control roots, Burst staggers), null if there is none.
static func _purpose_status(a: ActionData) -> BuffData:
	var id := status_for(SkillPurposes.id_for(a))
	var path := STATUS_DIR + id + ".tres"
	return load(path) if id != "" and ResourceLoader.exists(path) else null


## Bakes the equipped Skills of `s` (Specials and Supers) with their active tree nodes
## (`plan`): `upgrades` the player's own picks, `levels` the Skill levels, `log` the order the
## nodes were first taken. The budget is `s`'s school stats added up. The plan is kept on `s`.
static func bake_kit(s: FighterStats, upgrades: Dictionary, levels: Dictionary = {}, log: Array = []) -> void:
	var kit: Array = []
	kit.append_array(s.specials)
	kit.append_array(s.supers)
	var plans := plan(kit, upgrades, levels, log, budget_of(s))
	s.skill_plan = plans
	var baked := func(skill: ActionData) -> ActionData:
		if skill == null or not plans.has(skill.data_path()):
			return skill
		return bake(skill, plans[skill.data_path()].picks)
	var specials: Array[ActionData] = []
	for skill in s.specials:
		specials.append(baked.call(skill))
	var supers: Array[ActionData] = []
	for skill in s.supers:
		supers.append(baked.call(skill))
	s.specials = specials
	s.supers = supers


# --- Describing ---

## The numbers of `a` an upgrade can change, by label.
static func numbers(a: ActionData) -> Dictionary:
	var out := {}
	if a.required_class == ActionData.WeaponClass.MELEE or a.required_class == ActionData.WeaponClass.RANGED:
		if a.damage_percent > 0 and not a.no_hitbox:
			out["Damage % of weapon"] = a.damage_percent
	elif a.damage > 0:
		# The Skill's own number: a hit deals more or less with Power and the target's armor.
		out["Base damage"] = a.damage
	if a.heal > 0:
		out["Heal"] = a.heal
	out["Startup"] = a.startup
	out["Recovery"] = a.recovery
	if a.mana_cost > 0:
		out["Mana"] = a.mana_cost
	if a.cooldown_ticks > 0:
		out["Cooldown (s)"] = a.cooldown_ticks / CombatSim.TICKS_PER_SECOND
	if a.area_radius > 0:
		out["Area"] = a.area_radius
	if a.reach > 0:
		out["Reach"] = a.reach
	if a.projectile != null:
		out["Shot speed"] = a.projectile.speed
	if a.invulnerable_frames > 0:
		out["Invulnerable"] = a.invulnerable_frames
	out["Poise"] = int(a.poise)
	if a.hit_status != null:
		out["%s lasts" % a.hit_status.display_name] = a.hit_status.duration
	if a.self_buff != null:
		out["Buff lasts"] = a.self_buff.duration
	if a.move_distance > 0:
		out["Moves"] = a.move_distance
	return out


## What picking `id` would change in `skill` with `picks` already made, as
## lines like "Base damage 12 -> 14" (reading the Skill's own numbers).
static func diff_lines(skill: ActionData, picks: Array, id: String) -> Array[String]:
	var before := numbers(bake(skill, picks))
	var after := numbers(bake(skill, picks + [id]))
	var out: Array[String] = []
	for key in after:
		if not before.has(key):
			out.append("%s %s (new)" % [key, _show(key, after[key])])
		elif before[key] != after[key]:
			out.append("%s %s -> %s" % [key, _show(key, before[key]), _show(key, after[key])])
	return out


## A number of `numbers`: durations (a status or a buff, in ticks) as seconds.
static func _show(key: String, value: int) -> String:
	if key.ends_with(" lasts"):
		return "%.1fs" % (value / 60.0)
	return str(value)


## The Druid's capstones (docs/content/skill-tree-capstones-spec.md, "Druid"). Like the others they only set fields on
## the copy `a` (ActionData "Druid capstones", BuffData, ProjectileData copies, trail tiles); DruidRules and the sim
## read them, so a replica that rebuilds the Skill from `baked_fx` has them too.
## Proposed: the Forest's trees (the roots of the World Tree cast on up to 5 enemies within this range, 40% of the
## damage each, this much smaller), and the frames before each run of Migration's herd.
const ROOTS_TREE_RANGE := 320
const ROOTS_TREE_SHRINK := 45
const ROOTS_TREE_PERCENT := 40
const RERUN_STARTUP := 24
const FAMILIARS := {"wolf": "res://data/specials/wolf_companion_projectile.tres",
	"grizzly": "res://data/specials/grizzly_familiar_projectile.tres",
	"pack": "res://data/supers/call_of_the_pack_projectile.tres"}


static func _apply_druid_fx(a: ActionData, fx: Dictionary, source: ActionData) -> void:
	if int(fx.get("taunt", 0)) > 0:
		a.taunt_ticks = maxi(a.taunt_ticks, int(fx.taunt) * CombatSim.TICKS_PER_SECOND)
	if fx.get("no_roots", false):
		a.part2 = null
		a.hit_status = null
	if int(fx.get("held_bonus", 0)) > 0:
		a.held_bonus_percent = int(fx.held_bonus)
	if int(fx.get("spread", 0)) > 0 and a.hit_status != null:
		a.spread_radius = int(fx.spread)
		a.spread_percent = int(fx.get("spread_percent", 100))
	if int(fx.get("echo_seconds", 0)) > 0:
		a.echo_seconds = int(fx.echo_seconds)
		a.echo_percent = int(fx.get("echo_percent", 0))
		a.echo_hit_percent = int(fx.get("echo_hit_percent", 0))
		a.echo_need = StringName(str(fx.get("echo_need", "")))
		a.echo_hits = int(fx.get("echo_hits", 0))
	if int(fx.get("echo_more", 0)) > 0:
		a.echo_percent = _pct(a.echo_percent, int(fx.echo_more))
	if int(fx.get("echo_splash", 0)) > 0:
		a.echo_splash = int(fx.echo_splash)
	if fx.get("no_herd", false):
		a.projectile = null
	if int(fx.get("trample_damage", 0)) > 0:
		a.trample_damage_percent = int(fx.trample_damage)
	if int(fx.get("pack_size", 0)) > 0 and a.projectile != null and a.projectile.familiar:
		var pack: ProjectileData = a.projectile.duplicate()
		pack.orbit_count = int(fx.pack_size)
		a.projectile = pack
	if int(fx.get("zone_guard", 0)) > 0 and a.projectile != null:
		var canopy: ProjectileData = a.projectile.duplicate()
		canopy.hyperarmor_percent = int(fx.zone_guard)
		a.projectile = canopy
	# The user puts a root on itself while the Skill starts (Ironwood).
	if int(fx.get("self_root", 0)) > 0:
		var root: BuffData = (load(STATUS_DIR + "rooted.tres") as BuffData).duplicate()
		root.duration = int(fx.self_root) * CombatSim.TICKS_PER_SECOND
		a.self_status = root
	# A burst of speed for the user, and for allies within haste_radius (Moon Howl, Alpha): a buff.
	if int(fx.get("haste", 0)) > 0:
		var run: BuffData = BuffData.new()
		run.id = StringName(str(a.id) + "_haste")
		run.display_name = "Haste"
		run.duration = int(fx.get("haste_seconds", 6)) * CombatSim.TICKS_PER_SECOND
		run.move_speed_percent = 100 + int(fx.haste)
		run.action_speed_percent = 100 + int(fx.haste)
		if a.self_buff != null:
			run.duration = maxi(run.duration, a.self_buff.duration)
		a.self_buff = run
		a.buff_radius = int(fx.get("haste_radius", 0))
	if fx.get("chimera", false) and a.self_buff != null:
		var beast: BuffData = a.self_buff.duplicate()
		beast.hit_status = null
		beast.chimera = true
		a.self_buff = beast
	if int(fx.get("buff_taunt", 0)) > 0 and a.self_buff != null:
		var bear: BuffData = a.self_buff.duplicate()
		bear.hit_taunt_ticks = int(fx.buff_taunt) * CombatSim.TICKS_PER_SECOND
		a.self_buff = bear
	if fx.get("pass_through", false):
		a.pass_through = true
	if int(fx.get("venom", 0)) > 0:
		a.venom_percent = int(fx.venom)
		a.venom_seconds = int(fx.get("venom_seconds", 5))
	if int(fx.get("snap_next", 0)) > 0:
		a.snap_next_seconds = int(fx.snap_next)
	if int(fx.get("rehit_ramp", 0)) > 0 and a.rehit_interval > 0:
		a.rehit_ramp = int(fx.rehit_ramp)
	if int(fx.get("familiar_boost", 0)) > 0:
		a.familiar_boost_percent = int(fx.familiar_boost)
		a.familiar_boost_seconds = int(fx.get("familiar_boost_seconds", 5))
	# A short damage cut for the user while the Skill lasts (Hive Guard, Challenge Roar): a buff.
	if int(fx.get("guard", 0)) > 0:
		var guard: BuffData = a.self_buff.duplicate() if a.self_buff != null else BuffData.new()
		var ticks := int(fx.get("guard_seconds", 5)) * CombatSim.TICKS_PER_SECOND
		if a.self_buff == null:
			guard.id = StringName(str(a.id) + "_guard")
			guard.display_name = "Guard"
			guard.duration = ticks
		else:
			guard.duration = maxi(guard.duration, ticks)
		guard.damage_taken_percent = mini(guard.damage_taken_percent, 100 - int(fx.guard))
		a.self_buff = guard
	# A familiar the Skill brings along (the wolves of Pack Frenzy, the bear of Primal Avatar).
	if FAMILIARS.has(str(fx.get("with_familiar", ""))):
		var fam: ProjectileData = (load(FAMILIARS[str(fx.with_familiar)]) as ProjectileData).duplicate()
		fam.lifetime = int(fx.get("familiar_seconds", 7)) * CombatSim.TICKS_PER_SECOND
		a.projectile = fam
	# The buff of a form: a status on whoever the wearer's Combo and Unique hit, Specials that cost less Mana, and a
	# half share of its speed for the allies near (buff_radius).
	if a.self_buff != null and (str(fx.get("buff_hit_status", "")) != "" or int(fx.get("buff_spell_cost", 0)) > 0
			or fx.get("buff_ally_half", false)):
		var b: BuffData = a.self_buff.duplicate()
		var status := str(fx.get("buff_hit_status", ""))
		if status != "" and ResourceLoader.exists(STATUS_DIR + status + ".tres"):
			b.hit_status = load(STATUS_DIR + status + ".tres")
		if int(fx.get("buff_spell_cost", 0)) > 0:
			b.spell_cost_percent = int(fx.buff_spell_cost)
		a.self_buff = b
		if fx.get("buff_ally_half", false):
			var half: BuffData = b.duplicate()
			half.move_speed_percent = 100 + (b.move_speed_percent - 100) / 2
			half.action_speed_percent = 100 + (b.action_speed_percent - 100) / 2
			half.max_health_percent = 100 + (b.max_health_percent - 100) / 2
			half.hit_bonus_damage = 0
			half.hit_status = null
			half.spell_cost_percent = 100
			a.buff_ally = half
	# The thorns a trail lays: wider, longer, rooting, none at all, or hitting harder for every enemy trampled.
	if fx.get("no_trail", false):
		a.trail_action = null
	if a.trail_action != null and a.trail_action.projectile != null and (int(fx.get("trail_lasting", 0)) != 0
			or int(fx.get("trail_wider", 0)) != 0 or str(fx.get("trail_status", "")) != ""):
		var tile: ActionData = a.trail_action.duplicate()
		var tp: ProjectileData = tile.projectile.duplicate()
		tp.lifetime = _pct(tp.lifetime, int(fx.get("trail_lasting", 0)))
		tp.radius = _pct(tp.radius, int(fx.get("trail_wider", 0)))
		tile.projectile = tp
		var status := str(fx.get("trail_status", ""))
		if status != "" and ResourceLoader.exists(STATUS_DIR + status + ".tres"):
			tile.hit_status = load(STATUS_DIR + status + ".tres")
		_name_tile(tile, "trail", fx, source)
		a.trail_action = tile
	if int(fx.get("trail_grow", 0)) > 0 and a.trail_action != null:
		a.trail_grow_percent = int(fx.trail_grow)
	# A swarm of orbiting stingers: fewer of them, or sent to an enemy where they stay on it.
	if a.projectile != null and a.projectile.motion == ProjectileData.Motion.ORBIT and not a.projectile.familiar \
			and (int(fx.get("swarm_count", 0)) > 0 or fx.get("swarm_sent", false)):
		var swarm: ProjectileData = a.projectile.duplicate()
		if int(fx.get("swarm_count", 0)) > 0:
			swarm.orbit_count = int(fx.swarm_count)
		if fx.get("swarm_sent", false):
			swarm.motion = ProjectileData.Motion.SEEK
			swarm.seek_range = maxi(swarm.seek_range, 380)
			swarm.familiar = true
			swarm.familiar_look = &""
			swarm.orbit_radius = 20
			swarm.pierce = false
		a.projectile = swarm


## The Gladiator's capstones and Super ideas (docs/content/skill-tree-capstones-spec.md, "Gladiator"). Like the others they
## only set fields on the copy `a` (ActionData "Gladiator capstones", ProjectileData copies, a recast tile made with
## `_name_tile`); the sim reads them (scripts/sim/gladiator_rules.gd), so a replica that rebuilds the Skill from
## `baked_fx` has them too.
static func _apply_gladiator_fx(a: ActionData, fx: Dictionary, source: ActionData) -> void:
	var p := a.projectile
	if int(fx.get("hop", 0)) > 0:
		a.hop_px = int(fx.hop)
	if int(fx.get("opening", 0)) > 0:
		a.opening_seconds = int(fx.opening)
		a.opening_percent = int(fx.get("opening_percent", 70))
	if fx.get("no_part2", false):
		a.part2 = null
	if int(fx.get("lift", 0)) != 0:
		a.lift_frames = _pct(a.lift_frames, int(fx.lift))
	if int(fx.get("juggle", 0)) > 0:
		a.juggle_frames = int(fx.juggle)
	if int(fx.get("volley", 0)) > 0:
		a.volley_count = int(fx.volley)
		a.volley_percent = int(fx.get("volley_percent", 25))
	if int(fx.get("drag", 0)) > 0:
		a.drag_px = int(fx.drag)
	if int(fx.get("soften", 0)) > 0:
		a.soften_percent = int(fx.soften)
		a.soften_seconds = int(fx.get("soften_seconds", 6))
	if int(fx.get("glad_mark_spread", 0)) > 0:
		a.mark_spread_px = int(fx.glad_mark_spread)
	if int(fx.get("thumbs", 0)) > 0:
		a.thumbs_seconds = int(fx.thumbs)
	if int(fx.get("floor", 0)) > 0 and p != null and p.speed == 0:
		a.floor_percent = int(fx.floor)
	if int(fx.get("encore", 0)) > 0 and a.rehit_interval > 0:
		a.encore_frames = int(fx.encore) if int(fx.encore) > 1 else a.rehit_interval
		a.encore_max = int(fx.get("encore_max", 4))
	if int(fx.get("along", 0)) > 0:
		a.along_count = int(fx.along)
		a.along_percent = int(fx.get("along_percent", 30))
		a.along_radius = int(fx.get("along_radius", 60))
	if int(fx.get("mercy", 0)) > 0:
		a.mercy_px = int(fx.mercy)
	if int(fx.get("place", 0)) > 0 and p != null and p.speed == 0:
		var z: ProjectileData = p.duplicate()
		z.spawn_distance = int(fx.place)
		a.projectile = z
	if int(fx.get("skewer", 0)) > 0 and p != null and p.speed > 0:
		var z: ProjectileData = p.duplicate()
		z.pierce = true
		z.once_each = true
		z.max_hits = int(fx.skewer)
		z.hit_interval = 0
		a.projectile = z
	# Blade Ring: the second part grows on its own.
	if int(fx.get("part2_more", 0)) > 0 and a.part2 != null:
		var part: ActionData = a.part2.duplicate()
		_grow_damage(part, int(fx.part2_more))
		a.part2 = part
	# A thrown weapon that flies back and hits again (Returning Hatchet): out for half its life, back for the rest.
	if fx.get("returns", false) and p != null and p.speed > 0:
		var z: ProjectileData = p.duplicate()
		z.returns = true
		z.lifetime = p.lifetime * 3 / 2
		z.max_hits = maxi(2, p.max_hits)
		z.hit_interval = maxi(p.hit_interval, 20)
		a.projectile = z
	# Press again to leap to the enemy this Skill hit and strike it (Follow the Axe, Leap to the Pin).
	if int(fx.get("leap_to", 0)) > 0:
		var leap := ActionData.new()
		leap.id = StringName(str(a.id) + "_recast")
		leap.display_name = a.display_name + " Leap"
		leap.required_class = ActionData.WeaponClass.MELEE
		leap.startup = 6
		leap.active = 6
		leap.recovery = 14
		leap.damage_percent = int(fx.get("leap_percent", 90))
		leap.poise = 1
		leap.hitstop = 8
		leap.area_radius = 70
		leap.push_distance = 30
		leap.push_frames = 8
		leap.is_special = true
		leap.leap_to = true
		_name_tile(leap, "recast", fx, source)
		a.recast = leap
		a.recast_seconds = int(fx.leap_to)
	# Super ideas: a pen of rubble where the rain lands, one giant spear, a dance, the arena's capstones.
	if int(fx.get("pen", 0)) > 0 and p != null:
		a.pen_px = int(fx.pen)
		a.pen_seconds = int(fx.get("pen_seconds", 8))
	if int(fx.get("giant", 0)) > 0:
		a.giant_percent = int(fx.giant)
	if fx.get("no_projectile", false):
		a.projectile = null
		a.recast = null
		a.zone_seconds = 0
	if int(fx.get("dance", 0)) > 0:
		a.dance_count = int(fx.dance)
		a.dance_percent = int(fx.get("dance_percent", 70))
	if int(fx.get("sand", 0)) > 0 and a.arena_px > 0:
		a.sand_percent = int(fx.sand)
	if int(fx.get("games", 0)) > 0 and a.arena_px > 0:
		a.games_percent = int(fx.games)
	if int(fx.get("pit", 0)) > 0 and a.arena_px > 0:
		a.pit_percent = int(fx.pit)
	if int(fx.get("arena_long", 0)) != 0 and a.arena_seconds > 0:
		a.arena_seconds = _pct(a.arena_seconds, int(fx.arena_long))
	# A titan: bigger (more Health), and every kill makes it last longer.
	if a.self_buff != null and (int(fx.get("buff_health", 0)) > 0 or int(fx.get("kill_extend", 0)) > 0):
		var titan: BuffData = a.self_buff.duplicate()
		titan.glad_kill_seconds = int(fx.get("kill_extend", 0))
		a.self_buff = titan
	# Four spirit legionaries that come with the Skill and fight beside the user.
	if int(fx.get("legion", 0)) > 0 and p != null:
		a.companion = _legion_tile(a, fx)
		a.companion_at_end = false
		_name_tile(a.companion, "companion", fx, source)
	# The buff of a Skill like Unyielding: no bonus damage, speed in place of poise, a half share for allies near.
	if a.self_buff != null and (fx.get("no_bonus", false) or int(fx.get("wind", 0)) > 0 or int(fx.get("roar", 0)) > 0):
		var b: BuffData = a.self_buff.duplicate()
		if fx.get("no_bonus", false):
			b.hit_bonus_damage = 0
		if int(fx.get("wind", 0)) > 0:
			b.poise_bonus = 0
			b.move_speed_percent += int(fx.wind)
			b.action_speed_percent += int(fx.wind)
			b.refill_dodge_percent = 100
		a.self_buff = b
		if int(fx.get("roar", 0)) > 0:
			var half: BuffData = b.duplicate()
			half.poise_bonus = b.poise_bonus / 2
			half.hit_bonus_damage = b.hit_bonus_damage / 2
			half.move_speed_percent = 100 + (b.move_speed_percent - 100) / 2
			half.action_speed_percent = 100 + (b.action_speed_percent - 100) / 2
			a.buff_radius = int(fx.roar)
			a.buff_ally = half


## Imperial Guard's spirit legionaries: SEEK familiars that hunt beside the user (`legion` of them for `legion_seconds`).
static func _legion_tile(a: ActionData, fx: Dictionary) -> ActionData:
	var t := _plain_tile(a, "_legion")
	t.damage_percent = int(fx.get("legion_percent", 40))
	t.hitstop = 8
	var zp := ProjectileData.new()
	zp.motion = ProjectileData.Motion.SEEK
	zp.familiar = true
	zp.familiar_look = &"wisp"
	zp.speed = 260
	zp.lifetime = int(fx.get("legion_seconds", 10)) * CombatSim.TICKS_PER_SECOND
	zp.radius = 18
	zp.max_hits = 12
	zp.hit_interval = 36
	zp.seek_range = 420
	zp.orbit_radius = 60
	zp.orbit_turn = 1
	zp.orbit_count = int(fx.legion)
	zp.spawn_distance = 0
	t.projectile = zp
	return t


## The Gladiator's chain effects, once the copies of a Skill's chain are built: the last blow's `fell` (Thumbs Down) and
## the blades along the dash (`dash_along`, Triumph): the dash is the first action of the chain that moves.
static func _glad_chain(a: ActionData, fx: Dictionary) -> void:
	if not (fx.get("fell", false) or int(fx.get("dash_along", 0)) > 0):
		return
	var node := a
	var tail := a
	var dash: ActionData = null
	var depth := 0
	while node.next_action != null and depth < 4:
		node = node.next_action
		depth += 1
		tail = node
		if dash == null and node.move_frames > 0 and node.move_distance > 0:
			dash = node
	if fx.get("fell", false) and tail != a:
		tail.fell = true
	if int(fx.get("dash_along", 0)) > 0 and dash != null:
		dash.along_count = int(fx.dash_along)
		dash.along_percent = int(fx.get("dash_along_percent", 30))
		dash.along_radius = int(fx.get("dash_along_radius", 70))


## Alpha (`finish_bites`): the last blow of a barrage (the end of its next_action chain, already a copy) bites this
## many times at once. Called by _copy once the chain is built.
static func _druid_chain(a: ActionData, fx: Dictionary) -> void:
	var tail := a
	var depth := 0
	while tail.next_action != null and depth < 4:
		tail = tail.next_action
		depth += 1
	# The tree of the World Tree (its chained roots) lasts longer (a plain node), or grows as five small ones across
	# the field (Forest): a ground cast on each of the nearest enemies, each smaller and weaker.
	if tail != a and tail.projectile != null and (int(fx.get("tree_lasting", 0)) != 0 or int(fx.get("roots_trees", 0)) > 1):
		var grove: ProjectileData = tail.projectile.duplicate()
		grove.lifetime = _pct(grove.lifetime, int(fx.get("tree_lasting", 0)))
		if int(fx.get("roots_trees", 0)) > 1:
			grove.spawn_distance = maxi(grove.spawn_distance, ROOTS_TREE_RANGE)
			grove.radius = _pct(grove.radius, -ROOTS_TREE_SHRINK)
			tail.shots = int(fx.roots_trees)
			tail.shot_percent = ROOTS_TREE_PERCENT
		tail.projectile = grove
	# Migration: the herd runs again `reruns` times without the user, each time for `rerun_percent` of the damage.
	if int(fx.get("reruns", 0)) > 0 and a.projectile != null:
		var from := a
		a.rerun_mark = true
		for k in int(fx.reruns):
			var run: ActionData = a.duplicate()
			run.rerun_mark = false
			run.rerun_replay = true
			run.id = StringName(str(a.id) + "_run" + str(k + 1))
			run.startup = RERUN_STARTUP
			run.active = 2
			run.recovery = 0
			run.move_distance = 0
			run.move_start = 0
			run.move_frames = 0
			run.reach = 0
			run.half_width = 0
			run.rehit_interval = 0
			run.no_hitbox = true
			run.super_cost = 0
			run.invulnerable_frames = 0
			run.self_buff = null
			run.next_action = null
			run.damage_percent = maxi(1, a.damage_percent * int(fx.get("rerun_percent", 50)) / 100)
			from.next_action = run
			from = run
	if int(fx.get("finish_bites", 0)) <= 1:
		return
	if tail != a and tail.part2 != null:
		var bite: ActionData = tail.part2.duplicate()
		bite.damage *= int(fx.finish_bites)
		tail.part2 = bite


## The Crusader's capstones and Super ideas (docs/content/skill-tree-capstones-spec.md, "Crusader"). Like the others they
## only set fields on the copy `a` (ActionData "Crusader capstones", ProjectileData copies, tile actions named with
## `_name_tile`); scripts/sim/crusader_rules.gd reads them, so a replica that rebuilds the Skill from `baked_fx` has
## them too.
static func _apply_crusader_fx(a: ActionData, fx: Dictionary, source: ActionData) -> void:
	if int(fx.get("max_targets", 0)) > 0:
		a.max_targets = int(fx.max_targets)
	if fx.get("no_yank", false):
		a.yank_px = 0
	if int(fx.get("hit_heal", 0)) > 0:
		a.hit_heal = int(fx.hit_heal)
	if int(fx.get("blow_heal", 0)) > 0:
		a.blow_heal = int(fx.blow_heal)
	if int(fx.get("blow_more", 0)) > 0:
		a.blow_more_percent = int(fx.blow_more)
		a.blow_more_seconds = int(fx.get("blow_more_seconds", 8))
	if int(fx.get("kindle", 0)) > 0:
		a.kindle_px = int(fx.kindle)
		a.kindle_seconds = int(fx.get("kindle_seconds", 8))
	if int(fx.get("crush_heal", 0)) > 0:
		a.heal_per_hit = int(fx.crush_heal)
	if fx.get("charge_back", false) and a.move_frames > 1:
		a.charge_back = true
		a.move_frames *= 2
		a.active *= 2
	if fx.get("cru_leap_ally", false) and a.move_frames > 0:
		a.leap_ally = true
	if int(fx.get("reckon", 0)) > 0:
		a.reckon_percent = int(fx.reckon)
	if int(fx.get("pyre", 0)) > 0:
		a.pyre_percent = int(fx.pyre)
		a.pyre_heal = int(fx.get("pyre_heal", 0))
	if int(fx.get("loop_mana", 0)) > 0:
		a.loop_mana = int(fx.loop_mana)
	if int(fx.get("martyr", 0)) > 0:
		a.martyr_seconds = int(fx.martyr)
	if int(fx.get("ring_zone", 0)) > 0:
		a.ring_zone_px = int(fx.ring_zone)
		a.ring_zone_seconds = int(fx.get("ring_zone_seconds", 6))
	if fx.get("no_damage", false):
		a.damage = 0
		a.damage_percent = 0
		a.hit_status = null
	if int(fx.get("rehit_cut", 0)) > 0 and a.rehit_interval > 0:
		a.rehit_interval = maxi(2, _pct(a.rehit_interval, -int(fx.rehit_cut)))
	if int(fx.get("pass_heal", 0)) > 0:
		a.pass_heal = true
		a.heal = maxi(a.heal, int(fx.pass_heal))
		a.heal_others_only = true
	# A damage cut for the user for a few seconds (Shield Wall): a buff, or the Skill's own buff made stronger.
	if int(fx.get("shield", 0)) > 0:
		var b: BuffData = a.self_buff.duplicate() if a.self_buff != null else BuffData.new()
		if a.self_buff == null:
			b.id = &"crusader_shield"
			b.display_name = "Shield Wall"
			b.duration = int(fx.get("shield_seconds", 3)) * CombatSim.TICKS_PER_SECOND
		b.damage_taken_percent = mini(b.damage_taken_percent, 100 - int(fx.shield))
		a.self_buff = b
	# The zone takes less from its owner while he stands in it (Bastion): a buff its pulses renew.
	if int(fx.get("cru_zone_guard", 0)) > 0 and a.projectile != null and a.projectile.speed == 0:
		var guard := BuffData.new()
		guard.id = &"zone_guard"
		guard.display_name = "Bastion"
		guard.duration = 90
		guard.damage_taken_percent = 100 - int(fx.cru_zone_guard)
		var z: ProjectileData = a.projectile.duplicate()
		z.pulse_buff = guard
		z.pulse_who = 0
		a.projectile = z
	# The trail gives a status to the owner and the allies on it (Vanguard).
	var ally_status := str(fx.get("trail_ally_buff", ""))
	if ally_status != "" and a.trail_action != null and a.trail_action.projectile != null \
			and ResourceLoader.exists(STATUS_DIR + ally_status + ".tres"):
		var tile: ActionData = a.trail_action.duplicate()
		var tp: ProjectileData = tile.projectile.duplicate()
		tp.pulse_status = load(STATUS_DIR + ally_status + ".tres")
		tp.pulse_who = 1
		tile.projectile = tp
		_name_tile(tile, "trail", fx, source)
		a.trail_action = tile
	if int(fx.get("trail_hit_heal", 0)) > 0 and a.trail_action != null:
		var tile: ActionData = a.trail_action.duplicate()
		tile.hit_heal = int(fx.trail_hit_heal)
		_name_tile(tile, "trail", fx, source)
		a.trail_action = tile
	if fx.get("zone_at_end", false) and a.after_zone != null:
		a.after_zone_at_end = true
	# The healing zone follows and mends the most wounded ally (the seraph).
	if fx.get("after_zone_follow", false) and a.after_zone != null and a.after_zone.projectile != null:
		var tile: ActionData = a.after_zone.duplicate()
		var zp: ProjectileData = tile.projectile.duplicate()
		zp.follows_ally = true
		zp.follow_range = 700
		tile.projectile = zp
		_name_tile(tile, "after", fx, source)
		a.after_zone = tile
	# A banner planted where the movement ends: its owner and allies near it hit harder and are mended.
	if int(fx.get("banner", 0)) > 0:
		var tile := _plain_tile(a, "_banner")
		tile.no_hitbox = true
		var zp := ProjectileData.new()
		zp.speed = 0
		zp.spawn_distance = 0
		zp.max_hits = 1
		zp.lifetime = int(fx.get("banner_seconds", 8)) * CombatSim.TICKS_PER_SECOND
		zp.radius = int(fx.get("banner_radius", 150))
		zp.heal_pulse = int(fx.banner)
		zp.pulse_buff = load(STATUS_DIR + "banner_blessing.tres")
		zp.pulse_who = 1
		tile.projectile = zp
		_name_tile(tile, "after", fx, source)
		a.after_zone = tile
		a.after_zone_at_end = a.move_frames > 0


## A Storm's last blow (the end of its next_action chain, already a copy) chains whoever it hits (Ball and Chain). Called
## by _copy once the chain is built.
static func _crusader_chain(a: ActionData, fx: Dictionary) -> void:
	if int(fx.get("tether", 0)) <= 0:
		return
	var tail := a
	var depth := 0
	while tail.next_action != null and depth < 4:
		tail = tail.next_action
		depth += 1
	tail.tether_seconds = int(fx.tether)
## The Scholar's capstones and Super ideas (docs/content/skill-tree-capstones-spec.md, "Scholar"). Like the others they only
## set fields on the copy `a` (ActionData "Scholar capstones", BuffData "Scholar", ProjectileData copies, tile actions named
## with `_name_tile`); the sim reads them (`scripts/sim/scholar_rules.gd`), so a replica rebuilds the Skill from `baked_fx`.
static func _apply_scholar_fx(a: ActionData, fx: Dictionary, source: ActionData) -> void:
	var p := a.projectile
	if fx.get("sch_no_mend", false):
		a.part2 = null
	if fx.get("sch_no_status", false):
		a.hit_status = null
	if fx.get("sch_jury", false) and p != null and p.motion == ProjectileData.Motion.SEEK:
		var z: ProjectileData = p.duplicate()
		z.sch_jury = true
		a.projectile = z
		p = z
	if fx.has("sch_mend_who") and a.part2 != null:
		var part: ActionData = a.part2.duplicate()
		part.sch_mend_who = int(fx.sch_mend_who)
		a.part2 = part
	if int(fx.get("sch_mend_hit", 0)) > 0:
		a.sch_mend_hit_percent = int(fx.sch_mend_hit)
	if int(fx.get("sch_tile_mend", 0)) > 0 and a.trail_action != null:
		var tile: ActionData = a.trail_action.duplicate()
		tile.sch_mend_hit_percent = int(fx.sch_tile_mend)
		_name_tile(tile, "trail", fx, source)
		a.trail_action = tile
	if p != null and p.familiar:
		if int(fx.get("sch_nurse", 0)) > 0:
			# The familiar circles the ally with the lowest Health share and mends them.
			var z: ProjectileData = a.projectile.duplicate()
			z.motion = ProjectileData.Motion.ORBIT
			z.follows_ally = true
			z.follow_range = 500
			z.heal_pulse = int(fx.sch_nurse)
			z.heal_interval = 60
			a.projectile = z
		if fx.get("sch_war", false):
			var z: ProjectileData = a.projectile.duplicate()
			z.motion = ProjectileData.Motion.SEEK
			z.follows_ally = false
			z.heal_pulse = 0
			z.speed = 260
			z.seek_range = 360
			z.max_hits = maxi(z.max_hits, 10)
			z.hit_interval = 30
			a.projectile = z
		if fx.has("sch_pulse") and a.projectile.heal_pulse > 0:
			var z: ProjectileData = a.projectile.duplicate()
			z.heal_pulse = _pct(z.heal_pulse, int(fx.sch_pulse))
			a.projectile = z
		if int(fx.get("sch_orbit", 0)) != 0:
			var z: ProjectileData = a.projectile.duplicate()
			z.orbit_radius = _pct(z.orbit_radius, int(fx.sch_orbit))
			a.projectile = z
	if int(fx.get("sch_wander", 0)) > 0 and p != null and p.motion == ProjectileData.Motion.ORBIT:
		# The ring of pages becomes one storm planted ahead that the held direction steers (px a second).
		var z: ProjectileData = p.duplicate()
		z.motion = ProjectileData.Motion.STRAIGHT
		z.familiar = false
		z.speed = 0
		z.spawn_distance = 180
		z.radius = 90
		z.lifetime = 300
		z.max_hits = 12
		z.hit_interval = 25
		z.orbit_count = 1
		z.steer_speed = int(fx.sch_wander)
		a.projectile = z
	if int(fx.get("sch_fire_trail", 0)) > 0 and p != null and p.familiar:
		var tile := _zone_tile(a, "_fire", int(fx.sch_fire_trail), 36, int(fx.get("sch_fire_seconds", 3)), "burning")
		_name_tile(tile, "trail", fx, source)
		a.trail_action = tile
		a.trail_interval = 0
		a.sch_trail_every = 20
	if int(fx.get("sch_twin", 0)) > 0 and p != null and p.familiar:
		# A second familiar that stays by the most wounded ally and mends them (it hits nothing).
		var t := _plain_tile(a, "_twin")
		t.no_hitbox = true
		var zp := ProjectileData.new()
		zp.motion = ProjectileData.Motion.ORBIT
		zp.familiar = true
		zp.familiar_look = &"wisp"
		zp.follows_ally = true
		zp.follow_range = 500
		zp.heal_pulse = int(fx.sch_twin)
		zp.heal_interval = 60
		zp.orbit_radius = 60
		zp.orbit_turn = 2
		zp.orbit_count = 1
		zp.speed = 300
		zp.lifetime = maxi(p.lifetime, 300)
		zp.max_hits = 1
		zp.spawn_distance = 0
		t.projectile = zp
		_name_tile(t, "companion", fx, source)
		a.companion = t
		a.companion_at_end = false
	if int(fx.get("sch_shelter", 0)) > 0 and p != null and p.speed == 0:
		var z: ProjectileData = p.duplicate()
		z.shelters_allies = true
		z.hyperarmor_percent = clampi(int(fx.sch_shelter), 0, 100)
		a.projectile = z
	if int(fx.get("sch_exorcism", 0)) > 0:
		a.sch_weak_percent = int(fx.sch_exorcism)
	if int(fx.get("sch_verses_add", 0)) != 0:
		a.sch_verses = maxi(0, a.sch_verses + int(fx.sch_verses_add))
	if int(fx.get("sch_verse_grow_add", 0)) != 0:
		a.sch_verse_grow += int(fx.sch_verse_grow_add)
	if int(fx.get("sch_verse_percent", 0)) != 0:
		a.sch_verse_percent = _pct(a.sch_verse_percent, int(fx.sch_verse_percent))
	if int(fx.get("sch_canon", 0)) > 0:
		a.sch_canon_percent = int(fx.sch_canon)
	if int(fx.get("sch_book_burn", 0)) > 0:
		a.sch_book_burn_percent = int(fx.sch_book_burn)
	if fx.get("sch_unwritten", false):
		a.sch_unwritten = true
	if int(fx.get("sch_rise", 0)) > 0 and a.projectile != null and a.projectile.speed == 0:
		# Enemies that fall inside the planted zone rise as spirits that fight for the user.
		a.sch_rise = true
		a.line_tile = _spirit_tile(a, int(fx.sch_rise), fx, source)
	if int(fx.get("sch_vigil", 0)) > 0 and a.heal > 0 and a.projectile != null:
		a.channel_heal_percent = int(fx.sch_vigil)
		a.channel_mana = int(fx.get("channel_mana", 0))
		a.cast_shape = ActionData.CastShape.CHANNEL
		a.active = maxi(a.active, 2)
		a.sch_refire = true


## The tile of a spirit that rises: a hunting familiar of the Skill's own damage kind that fights for `seconds`.
static func _spirit_tile(a: ActionData, seconds: int, fx: Dictionary, source: ActionData) -> ActionData:
	var t := _plain_tile(a, "_spirit")
	t.damage = maxi(8, a.damage / 3)
	var zp := ProjectileData.new()
	zp.motion = ProjectileData.Motion.SEEK
	zp.familiar = true
	zp.familiar_look = &"wisp"
	zp.speed = 280
	zp.lifetime = seconds * CombatSim.TICKS_PER_SECOND
	zp.radius = 16
	zp.max_hits = seconds * 2
	zp.hit_interval = 30
	zp.seek_range = 420
	zp.orbit_radius = 50
	zp.orbit_turn = 1
	zp.orbit_count = 1
	zp.spawn_distance = 0
	t.projectile = zp
	_name_tile(t, "line", fx, source)
	return t


## The Assassin's capstones (docs/content/skill-tree-capstones-spec.md, "Assassin"). Like the others they only set fields on
## the copy `a` (ActionData "Assassin capstones", the tiles named for StateCodec); `AssassinRules` and the sim read them.
static func _apply_assassin_fx(a: ActionData, fx: Dictionary, source: ActionData) -> void:
	_asn_apply(a, fx, source)


## A Super's chain of follow-ups: the keys `asn_tail_<key>` go to its last link as `asn_<key>`, the keys `asn_links_<key>`
## to every link (the head too). The tile a link makes is also the head's, which is where StateCodec finds it.
static func _apply_assassin_chain_fx(a: ActionData, fx: Dictionary, source: ActionData) -> void:
	var tail_fx := {}
	var link_fx := {}
	for key in fx:
		var k := str(key)
		if k.begins_with("asn_tail_"):
			tail_fx["asn_" + k.substr(9)] = fx[key]
		elif k.begins_with("asn_links_"):
			link_fx["asn_" + k.substr(10)] = fx[key]
	if tail_fx.is_empty() and link_fx.is_empty():
		return
	var links: Array[ActionData] = [a]
	var depth := 0
	while links[-1].next_action != null and depth < 8:
		links.append(links[-1].next_action)
		depth += 1
	var tile: ActionData = null
	if not link_fx.is_empty():
		for link in links:
			_asn_apply(link, link_fx, source)
			tile = link.companion if link.companion != null else tile
		for link in links:
			if link.companion != null:
				link.companion = tile
	if not tail_fx.is_empty():
		var tail: ActionData = links[-1]
		_asn_apply(tail, tail_fx, source)
		if tail != a and tail.companion != null:
			a.companion = tail.companion


static func _asn_apply(a: ActionData, fx: Dictionary, source: ActionData) -> void:
	var p := a.projectile
	if fx.get("asn_no_part2", false):
		a.part2 = null
	# Tiles: a Shade or a zone made where the user starts, where the movement ends, or where a projectile ends.
	if int(fx.get("asn_shade", 0)) > 0:
		a.companion = _asn_shade_tile(a, fx, source)
		_asn_place(a, fx)
	elif int(fx.get("asn_zone", 0)) > 0:
		a.companion = _asn_zone_tile(a, fx, source)
		_asn_place(a, fx)
	# Shades repeat the cut; a Shade's second blade.
	if int(fx.get("asn_cut", 0)) > 0:
		a.asn_cut_percent = int(fx.asn_cut)
		a.asn_cut_radius = int(fx.get("asn_cut_radius", maxi(a.area_radius, 70)))
		a.asn_cut_count = int(fx.get("asn_cut_count", 0))
	a.asn_blade_percent = maxi(a.asn_blade_percent, int(fx.get("asn_blade", 0)))
	# Hits that do more: against a target under a status, with a beast on it, at low Health, for every afflicted enemy.
	a.asn_prey_percent = maxi(a.asn_prey_percent, int(fx.get("asn_prey", 0)))
	a.asn_beast_percent = maxi(a.asn_beast_percent, int(fx.get("asn_beast", 0)))
	a.asn_blood_percent = maxi(a.asn_blood_percent, int(fx.get("asn_blood", 0)))
	a.asn_finale_percent = maxi(a.asn_finale_percent, int(fx.get("asn_finale", 0)))
	a.asn_contract_seconds = maxi(a.asn_contract_seconds, int(fx.get("asn_contract", 0)))
	a.asn_contract_pass = maxi(a.asn_contract_pass, int(fx.get("asn_pass", 0)))
	a.asn_steal_percent = maxi(a.asn_steal_percent, int(fx.get("asn_steal", 0)))
	if int(fx.get("asn_copy", 0)) > 0:
		a.asn_copy_seconds = int(fx.asn_copy)
		a.asn_copy_percent = int(fx.get("asn_copy_percent", 50))
	if fx.get("asn_swap", false):
		a.asn_swap = true
	var link_status := str(fx.get("asn_status", ""))
	if link_status != "" and ResourceLoader.exists(STATUS_DIR + link_status + ".tres"):
		a.hit_status = load(STATUS_DIR + link_status + ".tres")
	if fx.get("asn_no_status", false):
		a.hit_status = null
	# The projectile: hunts afflicted enemies first, never leaves its user, lasts longer.
	if p != null and (fx.get("asn_hunt", false) or fx.get("asn_stay", false) or int(fx.get("asn_lasting", 0)) != 0):
		var z: ProjectileData = p.duplicate()
		if fx.get("asn_hunt", false):
			z.asn_prey = true
		if fx.get("asn_stay", false):
			z.seek_range = 0
		z.lifetime = _pct(z.lifetime, int(fx.get("asn_lasting", 0)))
		z.max_hits = _pct(z.max_hits, int(fx.get("asn_lasting", 0)))
		a.projectile = z
	# Twice the knives: a barrage swings that percent more often.
	if int(fx.get("asn_rehit", 0)) > 0 and a.rehit_interval > 0:
		a.rehit_interval = maxi(1, a.rehit_interval * 100 / (100 + int(fx.asn_rehit)))
	# Raven King: no flock, the user rides one great raven for `asn_ride` px and lands on everyone it dives onto.
	if int(fx.get("asn_ride", 0)) > 0:
		a.projectile = null
		a.move_distance = int(fx.asn_ride)
		a.move_start = 4
		a.move_frames = 16
		a.active = maxi(a.active, 16)
		a.pass_through = true
		a.land_burst_percent = int(fx.get("asn_ride_burst", 600))
	# Thousand Cuts: the flurry shrinks to one body's width and hits harder for it.
	if int(fx.get("asn_focus", 0)) > 0:
		a.area_radius = int(fx.get("asn_focus_radius", 60))
		a.damage_percent = _pct(a.damage_percent, int(fx.asn_focus))
		a.damage = _pct(a.damage, int(fx.asn_focus))
	if str(fx.get("asn_buff", "")) != "" and ResourceLoader.exists(STATUS_DIR + str(fx.asn_buff) + ".tres"):
		a.self_buff = load(STATUS_DIR + str(fx.asn_buff) + ".tres")


## Where the tile `a.companion` is made: `asn_at` "start" (where the user stands on the first active frame), "end" (where
## a projectile ends its time), "move_end" (where the movement ends), else as the projectile is fired.
static func _asn_place(a: ActionData, fx: Dictionary) -> void:
	match str(fx.get("asn_at", "launch")):
		"start":
			a.asn_where = 1
		"end":
			a.asn_where = 2
		"move_end":
			a.companion_at_end = true


## A Shade left behind for `asn_shade` seconds: it circles, then hunts like the Shades of Shades.
static func _asn_shade_tile(a: ActionData, fx: Dictionary, source: ActionData) -> ActionData:
	var t := _plain_tile(a, "_asn_shade")
	t.required_class = ActionData.WeaponClass.MAGIC
	t.requires_intelligence = maxi(a.requires_intelligence, 6)
	t.damage = int(fx.get("asn_shade_damage", 8))
	t.hitstop = 8
	var zp: ProjectileData = (load("res://data/specials/shadow_clones_projectile.tres") as ProjectileData).duplicate()
	zp.lifetime = int(fx.asn_shade) * CombatSim.TICKS_PER_SECOND
	zp.orbit_count = int(fx.get("asn_shade_count", 1))
	zp.max_hits = maxi(2, int(fx.asn_shade) * 2)
	zp.seek_range = int(fx.get("asn_shade_range", 320))
	# A beast that is not a Shade (the serpent of Nest Knife): a hunting familiar of its own look.
	if str(fx.get("asn_look", "")) != "":
		zp.shade = false
		zp.familiar = true
		zp.familiar_look = StringName(str(fx.asn_look))
		zp.seek_range = int(fx.get("asn_shade_range", 380))
	var status := str(fx.get("asn_shade_status", ""))
	if status != "" and ResourceLoader.exists(STATUS_DIR + status + ".tres"):
		t.hit_status = load(STATUS_DIR + status + ".tres")
	t.projectile = zp
	_name_tile(t, "companion", fx, source)
	return t


## A pool of shadow or frost for `asn_zone` seconds: it hits every half second and puts `asn_zone_status` on whoever stands in it.
static func _asn_zone_tile(a: ActionData, fx: Dictionary, source: ActionData) -> ActionData:
	var t := _zone_tile(a, "_asn_zone", 100, int(fx.get("asn_zone_radius", 70)), int(fx.asn_zone), str(fx.get("asn_zone_status", "slowed")))
	t.required_class = ActionData.WeaponClass.MAGIC
	t.requires_intelligence = maxi(a.requires_intelligence, 6)
	t.damage = int(fx.get("asn_zone_damage", 4))
	var core := str(fx.get("asn_zone_core", ""))
	if core != "" and ResourceLoader.exists(STATUS_DIR + core + ".tres"):
		var zp: ProjectileData = t.projectile
		zp.core_radius = zp.radius
		zp.core_status = load(STATUS_DIR + core + ".tres")
	_name_tile(t, "companion", fx, source)
	return t


## The Monk's capstones (docs/content/skill-tree-capstones-spec.md, "Monk"; rules in scripts/sim/monk_rules.gd). Like the
## others they only set fields on the copy `a` (ActionData "Monk capstones", tile actions named for StateCodec); the sim
## reads them, so a replica rebuilds the Skill from `baked_fx` and has them too. Every new key starts with `mnk_`.
static func _apply_monk_fx(a: ActionData, fx: Dictionary, source: ActionData) -> void:
	var hits := not a.no_hitbox and (a.damage > 0 or a.damage_percent > 0 or a.projectile != null)
	# The Mark of Life (Hook of Life, Prayer Sash, Shared Tether, Rising Moon): every hit on the mark mends its hitter.
	if int(fx.get("mnk_life", 0)) > 0 and hits:
		a.mark_heal_percent = int(fx.mnk_life)
		if a.mark_percent <= 0:
			a.mark_percent = 5
		a.mark_frames = maxi(a.mark_frames, 300)
	if fx.get("mnk_full", false) and a.mark_heal_percent > 0:
		a.mark_heal_percent *= 2
		a.mark_frames *= 2
	if fx.get("mnk_no_life", false):
		a.mark_heal_percent = 0
	if fx.get("mnk_no_part2", false):
		a.part2 = null
	if fx.get("mnk_no_zone", false):
		a.after_zone = null
		a.mnk_ahead_px = 0
	if fx.get("mnk_no_drag", false):
		a.push_distance = 0
	if fx.get("mnk_no_status", false):
		a.hit_status = null
	if int(fx.get("mnk_zone_longer", 0)) > 0 and a.after_zone != null and a.after_zone.projectile != null:
		var tile: ActionData = a.after_zone.duplicate()
		var zp: ProjectileData = tile.projectile.duplicate()
		zp.lifetime = _pct(zp.lifetime, int(fx.mnk_zone_longer))
		tile.projectile = zp
		_name_tile(tile, "after", fx, source)
		a.after_zone = tile
	if int(fx.get("mnk_window", 0)) > 0:
		a.mnk_window_mode = int(fx.mnk_window)
		a.mnk_window_seconds = int(fx.get("mnk_window_seconds", 5))
		a.mnk_window_amount = int(fx.get("mnk_window_amount", 0))
	if fx.get("mnk_twice_marked", false):
		a.mnk_twice_marked = true
	if fx.get("mnk_ally_pull", false):
		a.mnk_ally_pull = true
	if int(fx.get("mnk_wheel", 0)) > 0:
		a.mnk_wheel = int(fx.mnk_wheel)
	# Ember Line: a strip of burning ground lies ahead of the user.
	if int(fx.get("mnk_flame", 0)) > 0:
		var tile := _zone_tile(a, "_flame", 40, 70, int(fx.mnk_flame), "burning")
		tile.damage = maxi(1, a.damage / 3)
		tile.projectile.spawn_distance = 140
		_name_tile(tile, "after", fx, source)
		a.after_zone = tile
	# Carried Incense: a mending cloud that stays on the user.
	if int(fx.get("mnk_carried", 0)) > 0:
		var tile := _plain_tile(a, "_carried")
		tile.no_hitbox = true
		var zp := ProjectileData.new()
		zp.speed = 0
		zp.spawn_distance = 0
		zp.max_hits = 1
		zp.motion = ProjectileData.Motion.ORBIT
		zp.orbit_radius = 0
		zp.orbit_turn = 0
		zp.orbit_count = 1
		zp.lifetime = int(fx.mnk_carried) * CombatSim.TICKS_PER_SECOND
		zp.radius = 90
		zp.heal_pulse = maxi(2, a.heal / 2)
		tile.projectile = zp
		_name_tile(tile, "after", fx, source)
		a.after_zone = tile
		a.after_zone_at_end = false
	# Vault of Heaven: allies inside the bell's ring hit Marked enemies harder.
	if int(fx.get("mnk_vault_more", 0)) > 0 and a.after_zone != null and a.after_zone.projectile != null:
		var tile: ActionData = a.after_zone.duplicate()
		var zp: ProjectileData = tile.projectile.duplicate()
		var blessing: BuffData = load(STATUS_DIR + "monk_vault_blessing.tres").duplicate()
		blessing.mnk_marked_more_percent = int(fx.mnk_vault_more)
		zp.pulse_buff = blessing
		zp.pulse_who = 1
		zp.lifetime = maxi(zp.lifetime, 4 * CombatSim.TICKS_PER_SECOND)
		tile.projectile = zp
		_name_tile(tile, "after", fx, source)
		a.after_zone = tile


## The Monk's Super capstones (docs/content/skill-tree-capstones-spec.md, "Monk"): the keys that need a projectile.
static func _apply_monk_super_fx(a: ActionData, fx: Dictionary, source: ActionData) -> void:
	if int(fx.get("mnk_tide", 0)) > 0:
		a.mnk_tide_px = int(fx.mnk_tide)
	if int(fx.get("mnk_orbit", 0)) > 0 and a.projectile != null:
		# The crescent circles the user for that many seconds instead of flying away.
		var p: ProjectileData = a.projectile.duplicate()
		p.returns = false
		p.motion = ProjectileData.Motion.ORBIT
		p.orbit_radius = 130
		p.orbit_turn = 4
		p.orbit_count = 1
		p.speed = 300
		p.spawn_distance = 0
		p.lifetime = int(fx.mnk_orbit) * CombatSim.TICKS_PER_SECOND
		p.max_hits = int(fx.mnk_orbit) * 3
		p.hit_interval = 20
		a.projectile = p
	if int(fx.get("mnk_dojo", 0)) > 0 and a.projectile != null:
		# Allies inside the temple act faster (a buff the zone renews).
		var buff: BuffData = load(STATUS_DIR + "monk_dojo.tres").duplicate()
		buff.action_speed_percent = int(fx.mnk_dojo)
		var z: ProjectileData = a.projectile.duplicate()
		z.pulse_buff = buff
		z.pulse_who = 1
		z.heal_interval = 60
		a.projectile = z
	if int(fx.get("mnk_gate", 0)) > 0:
		a.mnk_gate = int(fx.mnk_gate)
	if fx.get("mnk_dragon", false) and a.projectile != null:
		# A dragon of lightning that weaves through the field after the nearest enemies instead of a fixed rain.
		var d: ProjectileData = a.projectile.duplicate()
		d.motion = ProjectileData.Motion.SEEK
		d.speed = 260
		d.steer_speed = 0
		d.seek_range = 600
		d.orbit_radius = 90
		d.orbit_turn = 3
		d.orbit_count = 1
		d.radius = 70
		d.spawn_distance = 100
		d.lifetime = 300
		d.max_hits = 16
		d.hit_interval = 15
		d.pierce = false
		a.projectile = d
	if fx.get("mnk_step", false):
		a.mnk_step = true
	if int(fx.get("mnk_rain", 0)) > 0:
		a.mnk_rain = int(fx.mnk_rain)
	if fx.get("mnk_rebirth", false):
		a.mnk_rebirth = true
	if int(fx.get("mnk_karma", 0)) > 0:
		a.mnk_karma = int(fx.mnk_karma)
	if fx.get("mnk_nirvana", false):
		a.mnk_nirvana = true


## The Black Moon's lingering eclipse (the end of its next_action chain, already a copy): it grows and falls again
## (Eclipse of Ki), mends allies for every cut (Moonlight), or draws enemies to the Mark of Life (Tidal Lock). Called by
## _copy once the chain is built.
static func _monk_chain(a: ActionData, fx: Dictionary) -> void:
	if int(fx.get("mnk_grow", 0)) <= 0 and int(fx.get("mnk_chain_heal", 0)) <= 0 and int(fx.get("mnk_lock", 0)) <= 0:
		return
	var tail := a
	var depth := 0
	while tail.next_action != null and depth < 4:
		tail = tail.next_action
		depth += 1
	if tail == a or tail.projectile == null:
		return
	if int(fx.get("mnk_grow", 0)) > 0:
		var p: ProjectileData = tail.projectile.duplicate()
		p.grow_px_per_second = int(fx.mnk_grow)
		tail.projectile = p
		tail.expire_burst_percent = int(fx.get("mnk_fall", 1200))
	if int(fx.get("mnk_chain_heal", 0)) > 0:
		tail.ally_heal_percent = int(fx.mnk_chain_heal)
	if int(fx.get("mnk_lock", 0)) > 0:
		tail.mnk_tide_px = int(fx.mnk_lock)
		tail.mnk_tide_mark = true
		tail.mark_heal_percent = 30


## The Cleric's Super capstones (docs/content/skill-tree-capstones-spec.md, "Cleric Supers"). Like the others they only set
## fields on the copy `a` (ActionData "Cleric Supers", BuffData and ProjectileData copies, tile actions named with
## `_name_tile`); the sim reads them (`scripts/sim/cleric_rules.gd`), so a replica rebuilds the Skill from `baked_fx`.
static func _apply_cleric_fx(a: ActionData, fx: Dictionary, source: ActionData) -> void:
	# Hammer of Dawn: the hammer is pulled out, nothing is planted.
	if fx.get("clr_unplant", false):
		a.trap_at_end = false
		a.after_zone = null
	# The planted hammer's ground becomes sunrise ground: it lasts longer, mends more and burns enemies.
	if int(fx.get("clr_daybreak", 0)) > 0 and a.after_zone != null and a.after_zone.projectile != null:
		var tile: ActionData = a.after_zone.duplicate()
		var zp: ProjectileData = tile.projectile.duplicate()
		var seconds := int(fx.clr_daybreak)
		zp.lifetime = seconds * CombatSim.TICKS_PER_SECOND
		zp.max_hits = seconds + 1
		zp.hit_interval = CombatSim.TICKS_PER_SECOND
		zp.heal_pulse = _pct(zp.heal_pulse, int(fx.get("clr_daybreak_heal", 0)))
		tile.projectile = zp
		tile.no_hitbox = false
		tile.damage = maxi(1, _pct(a.damage, -100 + int(fx.get("clr_daybreak_percent", 30))))
		tile.hit_status = load(STATUS_DIR + "burning.tres")
		tile.poise = ActionData.Poise.LIGHT
		_name_tile(tile, "after", fx, source)
		a.after_zone = tile
	# Angelic Descent: burning feathers fall along the flight (the hover lays its `trail_action`).
	if int(fx.get("clr_feathers", 0)) > 0 and a.clr_hover:
		var tile := _plain_tile(a, "_feather")
		tile.damage = maxi(1, _pct(a.damage, -100 + int(fx.clr_feathers)))
		tile.poise = ActionData.Poise.LIGHT
		tile.hit_status = load(STATUS_DIR + "burning.tres")
		var zp := ProjectileData.new()
		zp.speed = 0
		zp.spawn_distance = 0
		zp.max_hits = 1
		zp.radius = int(fx.get("clr_feather_radius", 70))
		zp.lifetime = 40
		tile.projectile = zp
		_name_tile(tile, "trail", fx, source)
		a.trail_action = tile
	if int(fx.get("clr_carry", 0)) > 0:
		a.clr_carry_percent = int(fx.clr_carry)
		a.clr_carry_buff = load(STATUS_DIR + "carried_ward.tres")
	if fx.get("clr_angel", false):
		a.clr_angel_buff = load(STATUS_DIR + "guardian_angel.tres")
	# Judgment Day: seven pillars wander the field (a standing zone the held direction steers, a stone falls on a random
	# enemy in it at a steady pace) instead of three pillars on one enemy.
	if int(fx.get("clr_seals", 0)) > 0 and a.projectile != null:
		var seconds := int(fx.get("clr_seals_seconds", 6))
		var z: ProjectileData = a.projectile.duplicate()
		z.speed = 0
		z.radius = int(fx.get("clr_seals_radius", 240))
		z.lifetime = seconds * CombatSim.TICKS_PER_SECOND
		z.max_hits = seconds + 1
		z.hit_interval = CombatSim.TICKS_PER_SECOND
		z.pierce = false
		z.steer_speed = int(fx.get("clr_seals_steer", 70))
		a.projectile = z
		a.zone_seconds = seconds
		a.hail_percent = int(fx.get("clr_seals_percent", 100))
		a.hail_interval = maxi(1, seconds * CombatSim.TICKS_PER_SECOND / int(fx.clr_seals))
		a.hail_radius = int(fx.get("clr_seals_pillar", 80))
	# Verdict: one pillar, the whole weight of the three, stronger the more Health the party has lost.
	if int(fx.get("clr_verdict", 0)) > 0:
		a.clr_verdict_percent = int(fx.clr_verdict)
	if int(fx.get("clr_absolve", 0)) > 0 and a.hit_status != null:
		var b: BuffData = a.hit_status.duplicate()
		b.clr_absolve_percent = int(fx.clr_absolve)
		a.hit_status = b
	# Sanctuary: enemy shots cannot enter; allies inside cannot be controlled and take less.
	if fx.get("clr_wall", false):
		a.clr_shot_wall = true
	if fx.get("clr_ward", false) and a.projectile != null and a.projectile.speed == 0:
		var z: ProjectileData = a.projectile.duplicate()
		z.pulse_buff = load(STATUS_DIR + "sanctuary_ward.tres")
		z.pulse_who = 1
		a.projectile = z
	# Divine Resurrection.
	if int(fx.get("clr_life", 0)) > 0:
		a.clr_life_seconds = int(fx.clr_life)
	if fx.get("clr_no_rise", false):
		a.clr_rise_percent = 0
	if fx.get("clr_gift", false):
		a.clr_gift = true


## Seven Seals and Verdict replace the three pillars of Judgment Day with one zone or one pillar: no chain follows. Called by
## _copy once the chain is built.
static func _clr_chain(a: ActionData, fx: Dictionary) -> void:
	if int(fx.get("clr_seals", 0)) > 0 or int(fx.get("clr_verdict", 0)) > 0:
		a.next_action = null
