class_name SkillUpgrades
extends RefCounted
## Skill upgrade trees, tags and Resonance (docs/design/skill-upgrades.md).
## The data is data/skill_upgrades.json, written by tools/gen_skill_upgrades.py.
##
## A character's `upgrades` map a Skill's data file to the node ids picked, in
## order (["a", "a1", "a1m"]). The combat sim is not changed: when a fighter is
## built, each equipped Skill is copied with its upgrades and its Resonance
## baked into the numbers (`bake`, `bake_kit`). Integer math only.

const PATH := "res://data/skill_upgrades.json"
## A tree is 3 picks deep: tier I, tier II, the Mutation.
const DEPTH := 3
## Effects a chained follow-up (next_action) shares with its head.
const CHAIN_FX := ["damage", "area", "status", "hitstun", "add_status", "heal"]
const STATUS_DIR := "res://data/statuses/"

static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty() and FileAccess.file_exists(PATH):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			_data = parsed
	return _data


## Damage type -> {tag, status}.
static func elements() -> Dictionary:
	return data().get("elements", {})


# --- Trees ---

## Support Skills (no hitbox: buffs, heals, shields) have their own tree.
static func tree_kind(skill: ActionData) -> String:
	return "support" if skill.no_hitbox else "attack"


static func tree(skill: ActionData) -> Dictionary:
	return data().get("trees", {}).get(tree_kind(skill), {})


## The node `id` of `skill`'s tree: {tier, name, text, fx}, empty if none.
static func node(skill: ActionData, id: String) -> Dictionary:
	return tree(skill).get(id, {})


## The node ids that can be picked next after `picks`: tier I's two, then the
## two that branch from the last pick, then its Mutation; none once finished.
static func choices(picks: Array) -> Array[String]:
	var out: Array[String] = []
	match picks.size():
		0:
			out.assign(["a", "b"])
		1:
			out.assign([str(picks[0]) + "1", str(picks[0]) + "2"])
		2:
			out.assign([str(picks[1]) + "m", str(picks[1]) + "n"])
	return out


static func finished(picks: Array) -> bool:
	return picks.size() >= DEPTH


## Whether `picks` is a path of `skill`'s tree.
static func valid(skill: ActionData, picks: Array) -> bool:
	var so_far := []
	for id in picks:
		if str(id) not in choices(so_far) or node(skill, str(id)).is_empty():
			return false
		so_far.append(str(id))
	return true


## The effects of all the nodes in `picks`, added up.
static func fx_of(skill: ActionData, picks: Array) -> Dictionary:
	var out := {}
	for id in picks:
		add_fx(out, node(skill, str(id)).get("fx", {}))
	return out


static func add_fx(into: Dictionary, fx: Dictionary) -> void:
	for key in fx:
		if fx[key] is bool:
			into[key] = into.get(key, false) or fx[key]
		else:
			into[key] = int(into.get(key, 0)) + int(fx[key])


## The tags `picks` added to `skill`.
static func added_tags(skill: ActionData, picks: Array) -> Array[String]:
	var out: Array[String] = []
	var fx := fx_of(skill, picks)
	if fx.get("element_tag", false):
		out.append(SkillTags.element_of(skill))
	return out.filter(func(t: String): return t != "")


## `skill`'s tags with the ones its `picks` added.
static func tags_of(skill: ActionData, picks: Array) -> Array[String]:
	return SkillTags.of(skill, added_tags(skill, picks))


# --- Resonance ---

## For each tag, how many of `kit` carry it (`upgrades`: Skill file -> picks).
static func tag_counts(kit: Array, upgrades: Dictionary) -> Dictionary:
	var out := {}
	for skill in kit:
		if skill == null:
			continue
		for tag in tags_of(skill, upgrades.get(skill.data_path(), [])):
			out[tag] = int(out.get(tag, 0)) + 1
	return out


## The tags two or more of `kit` share: tag -> how many (the active
## Resonances).
static func resonances(kit: Array, upgrades: Dictionary) -> Dictionary:
	var out := {}
	var counts := tag_counts(kit, upgrades)
	for tag in counts:
		if counts[tag] >= 2 and data().get("resonance", {}).has(tag):
			out[tag] = counts[tag]
	return out


## The effect Resonance `tag` has with `count` Skills sharing it.
static func resonance_fx(tag: String, count: int) -> Dictionary:
	var levels: Array = data().get("resonance", {}).get(tag, {}).get("levels", [])
	if count < 2 or levels.is_empty():
		return {}
	return levels[mini(count - 2, levels.size() - 1)]


## The Resonance effects `skill` gets in `kit`, added up.
static func kit_fx(skill: ActionData, kit: Array, upgrades: Dictionary) -> Dictionary:
	var out := {}
	var active := resonances(kit, upgrades)
	for tag in tags_of(skill, upgrades.get(skill.data_path(), [])):
		if active.has(tag):
			add_fx(out, resonance_fx(tag, int(active[tag])))
	return out


# --- Baking ---

## A copy of `skill` with `picks` and the `extra` effects (Resonance) applied;
## the shared data resource itself when there is nothing to apply.
static func bake(skill: ActionData, picks: Array, extra: Dictionary = {}) -> ActionData:
	if skill == null:
		return null
	var fx := fx_of(skill, picks)
	add_fx(fx, extra)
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
	apply_fx(a, fx, head)
	if skill.next_action != null and depth < 4:
		var chain := {}
		for key in CHAIN_FX:
			if fx.has(key):
				chain[key] = fx[key]
		a.next_action = _copy(skill.next_action, chain, false, depth + 1)
	return a


## Applies `fx` to `a`, a copy. `head` is false for a chained follow-up, which
## only shares the damage, area, status and hitstun effects.
static func apply_fx(a: ActionData, fx: Dictionary, head: bool) -> void:
	var damage := int(fx.get("damage", 0))
	if damage != 0:
		if a.required_class == ActionData.WeaponClass.MELEE or a.required_class == ActionData.WeaponClass.RANGED:
			a.damage_percent = _pct(a.damage_percent, damage)
		else:
			a.damage = _pct(a.damage, damage)
	if head:
		a.startup = maxi(1, a.startup + int(fx.get("startup", 0)))
		a.recovery = maxi(0, a.recovery + int(fx.get("recovery", 0)))
		var cost := int(fx.get("cost", 0))
		if cost != 0:
			if a.is_gauge_move:
				# Supers and Ultimates spend whole bars: a cheaper cost
				# upgrade makes them recover faster instead.
				a.recovery = maxi(0, a.recovery - 3)
			else:
				a.mana_cost = _pct(a.mana_cost, cost)
				a.stamina_cost = _pct(a.stamina_cost, cost)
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
	a.heal = _pct(a.heal, int(fx.get("heal", 0)))
	a.hitstun += int(fx.get("hitstun", 0)) if a.hitstun > 0 else 0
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
	if a.hit_status != null:
		a.hit_status = _buff_longer(a.hit_status, int(fx.get("status", 0)))
	elif fx.get("add_status", false) and (a.damage > 0 or a.damage_percent > 0 or a.projectile != null):
		var status := _element_status(a)
		if status != null:
			a.hit_status = status


static func _pct(value: int, percent: int) -> int:
	return (value * (100 + percent) + 50) / 100 if percent != 0 else value


## `b` lasting `percent` longer (a copy), or `b` itself.
static func _buff_longer(b: BuffData, percent: int) -> BuffData:
	if b == null or percent == 0:
		return b
	var longer: BuffData = b.duplicate()
	longer.duration = _pct(b.duration, percent)
	return longer


## The status of `a`'s element (Burning for Fire), null if there is none.
static func _element_status(a: ActionData) -> BuffData:
	var id: String = elements().get(str(SkillTags.LOOKS.damage_type(a.id)), {}).get("status", "")
	var path := STATUS_DIR + id + ".tres"
	return load(path) if id != "" and ResourceLoader.exists(path) else null


## Bakes the equipped Skills of `s` (Specials, Supers, the Ultimate) with their
## `upgrades` and the Resonance the four share.
static func bake_kit(s: FighterStats, upgrades: Dictionary) -> void:
	var kit: Array = []
	kit.append_array(s.specials)
	kit.append_array(s.supers)
	kit.append(s.ultimate)
	var baked := func(skill: ActionData) -> ActionData:
		if skill == null:
			return null
		return bake(skill, upgrades.get(skill.data_path(), []), kit_fx(skill, kit, upgrades))
	var specials: Array[ActionData] = []
	for skill in s.specials:
		specials.append(baked.call(skill))
	var supers: Array[ActionData] = []
	for skill in s.supers:
		supers.append(baked.call(skill))
	s.specials = specials
	s.supers = supers
	s.ultimate = baked.call(s.ultimate)


# --- Describing ---

## The numbers of `a` an upgrade can change, by label.
static func numbers(a: ActionData) -> Dictionary:
	var out := {}
	if a.required_class == ActionData.WeaponClass.MELEE or a.required_class == ActionData.WeaponClass.RANGED:
		if a.damage_percent > 0 and not a.no_hitbox:
			out["Damage"] = a.damage_percent
	elif a.damage > 0:
		out["Damage"] = a.damage
	if a.heal > 0:
		out["Heal"] = a.heal
	out["Startup"] = a.startup
	out["Recovery"] = a.recovery
	if a.mana_cost > 0:
		out["Mana"] = a.mana_cost
	if a.stamina_cost > 0:
		out["Stamina"] = a.stamina_cost
	if a.area_radius > 0:
		out["Area"] = a.area_radius
	if a.reach > 0:
		out["Reach"] = a.reach
	if a.projectile != null:
		out["Shot speed"] = a.projectile.speed
	if a.hitstun > 0:
		out["Hitstun"] = a.hitstun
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
## lines like "Damage 120 -> 144" (reading the Skill's own numbers).
static func diff_lines(skill: ActionData, picks: Array, id: String) -> Array[String]:
	var before := numbers(bake(skill, picks))
	var after := numbers(bake(skill, picks + [id]))
	var out: Array[String] = []
	for key in after:
		if not before.has(key):
			out.append("%s %s (new)" % [key, _show(key, after[key])])
		elif before[key] != after[key]:
			out.append("%s %s -> %s" % [key, _show(key, before[key]), _show(key, after[key])])
	var tags_before := tags_of(skill, picks)
	for tag in tags_of(skill, picks + [id]):
		if tag not in tags_before:
			out.append("New tag: %s" % tag)
	return out


## A number of `numbers`: durations (a status or a buff, in ticks) as seconds.
static func _show(key: String, value: int) -> String:
	if key.ends_with(" lasts"):
		return "%.1fs" % (value / 60.0)
	return str(value)


## The Resonance lines for a kit, like "Fire x2: +5% damage, Burning +25%".
static func resonance_text(tag: String, count: int) -> String:
	var fx := resonance_fx(tag, count)
	var parts := PackedStringArray()
	for key in fx:
		var v := int(fx[key])
		parts.append({
			"damage": "%+d%% damage", "heal": "%+d%% healing", "buff": "%+d%% buff time",
			"status": "%+d%% status time", "hitstun": "%+d hitstun frames", "startup": "%+d startup frames",
			"recovery": "%+d recovery frames", "cost": "%+d%% cost", "area": "%+d%% area and shot size",
			"move": "%+d%% distance moved"}.get(key, key + " %+d") % v)
	return "%s x%d: %s" % [tag, count, ", ".join(parts)]
