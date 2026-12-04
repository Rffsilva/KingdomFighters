class_name StateCodec
extends RefCounted
## Turns a saved game state (CombatSim.save_state and DungeonRunner.save, the
## dictionaries a rollback keeps) into text and back, so a player who joins a
## descent in progress can be handed the game as it stands. Resources are data
## and not part of the state, so they travel by name: a file's resource by its
## path, the sim's rules and a fighter's own stats as a mark the receiving game
## fills in from what it built itself (the same dungeon from the same seed).

const SELF := "@self"
const RULES := "@rules"
const RES := "@r"
const BAD := "@bad"
## A Skill with its upgrades baked in: [its file, the effects].
const BAKED := "@b"

## Resources met on the way that have no file to be found again by.
static var unnamed: Array[String] = []


## `state` (a Dictionary of plain values and resources) as compressed text.
static func pack(state: Dictionary) -> String:
	unnamed.clear()
	var bytes := var_to_bytes(_encode(state, ""))
	return "%d:%s" % [bytes.size(), Marshalls.raw_to_base64(bytes.compress(FileAccess.COMPRESSION_ZSTD))]


## The dictionary `pack` made, with the marks left in (see `fill`), or an empty
## one when the text is not a packed state.
static func unpack(text: String) -> Dictionary:
	var at := text.find(":")
	if at < 1:
		return {}
	var size := int(text.substr(0, at))
	var raw := Marshalls.base64_to_raw(text.substr(at + 1))
	if size < 1 or raw.is_empty():
		return {}
	var back: Variant = bytes_to_var(raw.decompress(size, FileAccess.COMPRESSION_ZSTD))
	return back if back is Dictionary else {}


static func _encode(v: Variant, key: String) -> Variant:
	if v is Resource:
		if key == "stats":
			return SELF
		# Built again from the hands' weapons when needed.
		if key == "moveset":
			return null
		if v is StatRules:
			return RULES
		if v.resource_path != "":
			return {RES: v.resource_path}
		if v is ActionData and v.baked_from != "":
			var baked: Array = [v.baked_from, v.baked_fx.duplicate()]
			if v.baked_tile != "":
				baked.append(v.baked_tile)
			return {BAKED: baked}
		unnamed.append("%s (%s)" % [v.get_class(), key])
		return {BAD: v.get_class()}
	if v is Array:
		var out := []
		for item in v:
			out.append(_encode(item, key))
		return out
	if v is Dictionary:
		var out := {}
		for k in v:
			out[k] = _encode(v[k], str(k))
		return out
	return v


## `v` with its resources found again: `rules` is the sim's, `own_stats` stands
## for a SELF mark.
static func fill(v: Variant, rules: StatRules, own_stats: FighterStats) -> Variant:
	if v is String and v == SELF:
		return own_stats
	if v is String and v == RULES:
		return rules
	if v is Array:
		var out := []
		for item in v:
			out.append(fill(item, rules, own_stats))
		return out
	if v is Dictionary:
		if v.size() == 1 and v.has(RES):
			return load(v[RES])
		if v.size() == 1 and v.has(BAKED):
			var base := load(str(v[BAKED][0])) as ActionData
			if base == null:
				return null
			var skill := SkillUpgrades.from_fx(base, v[BAKED][1])
			# A zone a capstone made on the Skill: its part (ActionData.baked_tile).
			if v[BAKED].size() > 2:
				match str(v[BAKED][2]):
					"trail":
						return skill.trail_action
					"line":
						return skill.line_zone if skill.line_zone != null else skill.line_tile
					"blur":
						return skill.blur_shot
					"companion":
						return skill.companion
					"recast":
						return skill.recast
				return skill.after_zone
			return skill
		var out := {}
		for k in v:
			out[k] = fill(v[k], rules, own_stats)
		return out
	return v


## Writes a filled `state` (a StateUtil.read dictionary) into `obj`: the arrays
## keep the type the object's own have.
static func write(obj: Object, state: Dictionary) -> void:
	for key in state:
		var v: Variant = state[key]
		var current: Variant = obj.get(key)
		if v is Array and current is Array:
			var copy: Array = current.duplicate()
			copy.clear()
			copy.append_array(v)
			obj.set(key, copy)
		elif v is Dictionary:
			obj.set(key, v.duplicate())
		else:
			obj.set(key, v)
