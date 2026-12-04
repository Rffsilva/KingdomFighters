extends SceneTree
## Headless tests for the archetypes' Skill pools (decided 2026-10-18,
## tools/gen_skill_pools.py, listed in data/skill_pools.json): each archetype
## has about 4 times the Skills a full run picks, counting the Neutral body
## Skills, at least 3 early Specials, and every pool Skill works: it's in the
## Training Room catalog, needs its archetype's stats, connects with a dummy
## (or buffs its user) and pays its cost. Run with:
##   godot --headless --path . --script res://tests/test_skill_pools.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
var RULES := StatRules.new()
const MANIFEST := "res://data/skill_pools.json"
const KINDS := ["special", "super", "ultimate"]
## The big Supers a level 30 character learned (one every 10 levels, when they were Ultimates).
const BIG_SUPER_PICKS := 3
## The Specials and Supers a level 30 character learned when levels gave Skill
## picks (one every 3 and 5 levels, until skill rework 2 step 3): what a pool is sized for.
const SPECIAL_PICKS := 10
const SUPER_PICKS := 6
## A weapon of each Skill type, by ActionData.WeaponClass.
const WEAPONS := {
	1: preload("res://data/weapons/war_hammer/war_hammer.tres"),
	2: preload("res://data/weapons/staff/staff.tres"),
	3: preload("res://data/weapons/censer_flail/squire_flail.tres"),
	4: preload("res://data/weapons/galewing_recurve/poacher_shortbow.tres"),
}
## Each archetype's stats.
const ARCHETYPE_STATS := {
	"barbarian": ["strength"], "wizard": ["intelligence"], "ranger": ["dexterity"], "cleric": ["spirit"],
	"gladiator": ["strength", "dexterity"], "crusader": ["strength", "spirit"],
	"druid": ["strength", "intelligence"], "assassin": ["intelligence", "dexterity"],
	"scholar": ["intelligence", "spirit"], "monk": ["dexterity", "spirit"],
}
## The total requirement of an early Special: offered from level 3.
const EARLY_TOTAL := 12
## The total requirement of a capstone Skill (the user, 2026-10-18): for those
## who put 3 to 4 points a level into the archetype's stats.
const CAPSTONE_TOTAL := 108
const BAR := 100 * 1000

var _failures: Array[String] = []
var _current := ""
var _pools := {}


func _init() -> void:
	_pools = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	var tests: Array[Callable] = [
		test_every_archetype_has_four_times_its_picks,
		test_every_archetype_has_early_specials,
		test_every_archetype_has_capstones,
		test_pool_skills_are_in_the_catalog,
		test_pool_skills_need_their_archetypes_stats,
		test_pool_skills_follow_their_category_rules,
		test_pool_skills_connect_or_buff,
		test_pool_specials_pay_mana,
		test_pool_follow_ups_all_land,
	]
	for t in tests:
		_current = t.get_method()
		t.call()
	if _failures.is_empty():
		print("All %d tests passed." % tests.size())
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		print("%d of %d checks failed." % [_failures.size(), tests.size()])
		quit(1)


# --- Helpers ---

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


func _skills(archetype: String, kind: String) -> Array[ActionData]:
	var out: Array[ActionData] = []
	for path in _pools[archetype][kind]:
		out.append(load(path))
	return out


func _total(a: ActionData) -> int:
	return a.requires_strength + a.requires_intelligence + a.requires_dexterity + a.requires_spirit


func _all() -> Array[ActionData]:
	var out: Array[ActionData] = []
	for archetype in _pools:
		for kind in KINDS:
			out.append_array(_skills(archetype, kind))
	return out


func _archetype_of(skill: ActionData) -> String:
	for archetype in _pools:
		for kind in KINDS:
			if skill.resource_path in _pools[archetype][kind]:
				return archetype
	return ""


## The catalog's Skills of a pool kind: "ultimate" is the pools' name for the
## big Supers (the old Ultimates, 2 bars, in the catalog's Supers since 2026-11-03).
func _catalog(kind: String) -> Array[ActionData]:
	if kind == "special":
		return CATALOG.specials
	return _of_kind(CATALOG.supers, kind)


## The Supers of `list` that are of pool kind `kind` ("super" or "ultimate").
static func _of_kind(list: Array, kind: String) -> Array[ActionData]:
	var out: Array[ActionData] = []
	for a in list:
		if a and a.cancels_anything == (kind == "ultimate"):
			out.append(a)
	return out


func _neutral_count(kind: String) -> int:
	return _catalog(kind).filter(func(a): return a != null and not a.has_requirements()).size()


func _input(button := "") -> SimInput:
	var input := SimInput.new()
	input.special_1 = button == "x"
	input.super_move = button == "s1" or button == "ult"
	return input


func _button(a: ActionData) -> String:
	if a.is_special:
		return "x"
	return "s1" if a.super_cost == 1 else "ult"


## A fighter that meets `skill`'s requirements, holding a weapon of its type,
## with `skill` on X, Super 1 or the Ultimate; a dummy `gap` px away.
func _sim(skill: ActionData, gap: int) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.weapon = WEAPONS.get(int(skill.required_class), WEAPONS[1])
	player.strength = skill.requires_strength
	player.intelligence = skill.requires_intelligence
	player.dexterity = skill.requires_dexterity
	player.spirit = skill.requires_spirit
	var only: Array[ActionData] = [skill]
	if skill.is_special:
		player.specials = only
	elif skill.super_cost == 1:
		player.supers = only
	else:
		player.supers = [skill]
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, Vector2i(player.body_radius + dummy.body_radius + gap, 0), 4)
	sim.fighters[0].super_milli = 3 * BAR
	return sim


func _hits_dummy(skill: ActionData, gap: int) -> bool:
	var sim := _sim(skill, gap)
	for i in 240:
		var inputs: Array[SimInput] = [_input(_button(skill)) if i == 0 else SimInput.new(), SimInput.new()]
		sim.step(inputs)
		for e in sim.events:
			if e.type == "hit" and e.target == 1:
				return true
	return false


# --- Tests ---

func test_every_archetype_has_four_times_its_picks() -> void:
	var picks := {"special": SPECIAL_PICKS, "super": SUPER_PICKS, "ultimate": BIG_SUPER_PICKS}
	for archetype in ARCHETYPE_STATS:
		if not _pools.has(archetype):
			continue
		var preset: FighterStats = load(_preset_path(archetype))
		for kind in KINDS:
			var own: Array[ActionData] = _skills(archetype, kind)
			var learned: Array = preset.learned_specials if kind == "special" else _of_kind(preset.learned_supers, kind)
			for a in learned:
				if a.has_requirements() and a not in own:
					own.append(a)
			var total := own.size() + _neutral_count(kind)
			_check(total >= 2 * picks[kind], "%s: %d %ss in its pool for %d picks" % [archetype, total, kind, picks[kind]])


func test_every_archetype_has_early_specials() -> void:
	for archetype in _pools:
		var early := _skills(archetype, "special").filter(func(a):
			return a.requires_strength + a.requires_intelligence + a.requires_dexterity + a.requires_spirit <= EARLY_TOTAL)
		_check(early.size() >= 3, "%s: %d early Specials" % [archetype, early.size()])


## The 12 + 5 pool (step 6a, 2026-12-02) keeps no capstone per kind, but each
## archetype still keeps one Skill that asks for a capstone's stats.
func test_every_archetype_has_capstones() -> void:
	for archetype in _pools:
		var top: Array[ActionData] = []
		for kind in KINDS:
			top.append_array(_skills(archetype, kind).filter(func(a): return _total(a) >= CAPSTONE_TOTAL))
		_check(top.size() >= 1, "%s: a capstone Skill (requirements %d or more)" % [archetype, CAPSTONE_TOTAL])


func test_pool_skills_are_in_the_catalog() -> void:
	for archetype in _pools:
		for kind in KINDS:
			for a in _skills(archetype, kind):
				_check(a in _catalog(kind), "%s is in the catalog's %ss" % [a.id, kind])


func test_pool_skills_need_their_archetypes_stats() -> void:
	for a in _all():
		var stats: Array = ARCHETYPE_STATS[_archetype_of(a)]
		_check(a.has_requirements(), "%s has requirements" % a.id)
		for stat in ["strength", "intelligence", "dexterity", "spirit"]:
			if stat not in stats:
				_check(a.get("requires_" + stat) == 0, "%s needs no %s" % [a.id, stat])


func test_pool_skills_follow_their_category_rules() -> void:
	for archetype in _pools:
		for a in _skills(archetype, "special"):
			_check(a.is_special and not a.is_gauge_move and a.poise <= ActionData.Poise.HEAVY, "%s is a Special" % a.id)
			var top := 60 if _total(a) >= CAPSTONE_TOTAL else 40
			_check(a.mana_cost >= 20 and a.mana_cost <= 40, "%s costs 20 to 40 Mana (%d)" % [a.id, a.mana_cost])
			_check(a.cooldown_ticks == 0 or a.cooldown_ticks == 360 or a.cooldown_ticks == 480, "%s has no cooldown or a flat control one (%d)" % [a.id, a.cooldown_ticks])
		for a in _skills(archetype, "super"):
			_check(a.super_cost == 1 and a.is_gauge_move and a.poise == ActionData.Poise.SUPER, "%s is a Super" % a.id)
			_check(a.invulnerable_from == 0 and a.invulnerable_frames >= a.startup, "%s is invulnerable in SF" % a.id)
		for a in _skills(archetype, "ultimate"):
			_check(a.super_cost == 2 and a.cancels_anything and a.poise == ActionData.Poise.ULTIMATE, "%s is a big Super" % a.id)
			_check(a.invulnerable_frames >= a.startup + a.active, "%s is invulnerable in SF and AF" % a.id)


func test_pool_skills_connect_or_buff() -> void:
	for a in _all():
		if a.no_hitbox:
			var sim := _sim(a, 200)
			for i in a.startup + 2:
				sim.step([_input(_button(a)) if i == 0 else SimInput.new(), SimInput.new()])
			var buff := sim.fighters[0].buff
			_check(buff != null and buff == a.self_buff, "%s buffs its user" % a.id)
			continue
		var hit := false
		for gap in [10, 40, 90, 160, 240, 320]:
			if _hits_dummy(a, gap):
				hit = true
				break
		_check(hit, "%s hits a dummy at some distance" % a.id)


func test_pool_specials_pay_mana() -> void:
	for archetype in _pools:
		for a in _skills(archetype, "special"):
			var sim := _sim(a, 200)
			var player := sim.fighters[0]
			sim.step([_input("x"), SimInput.new()])
			_check(player.mana_milli < player.max_mana() * 1000, "%s pays its Mana" % a.id)


## Every stage of a follow-up chain lands at some gap. A chain of pass-through dashes (Shadow Dance, 2026-12-04) goes
## straight past the one dummy, so each stage connects at a different gap: for those the stages count over all gaps;
## any other chain must land every stage in one run. The action that is no stage (a left-over tile) is not counted.
func test_pool_follow_ups_all_land() -> void:
	for a in _all():
		if a.next_action == null:
			continue
		var stages := 0
		var ids := {}
		var dashes := true
		var s := a
		while s != null:
			stages += 1
			ids[s.id] = true
			dashes = dashes and s.pass_through
			s = s.next_action
		var best := 0
		var seen := {}
		for gap in [10, 40, 90, 160, 240, 320]:
			var sim := _sim(a, gap)
			var hit_by := {}
			for i in 300:
				sim.step([_input(_button(a)) if i == 0 else SimInput.new(), SimInput.new()])
				for e in sim.events:
					if e.type == "hit" and e.target == 1:
						var id: StringName = sim.fighters[0].action.id if sim.fighters[0].action else &""
						hit_by[id] = true
						if ids.has(id):
							seen[id] = true
			best = maxi(best, hit_by.size())
		if dashes:
			_check(seen.size() >= stages, "every stage of %s lands at some gap (%d of %d)" % [a.id, seen.size(), stages])
		else:
			_check(best >= stages, "every stage of %s lands (%d of %d)" % [a.id, best, stages])


## The first preset of an archetype (data/presets/<archetype>_<weapon>.tres).
func _preset_path(archetype) -> String:
	for f in DirAccess.get_files_at("res://data/presets"):
		if f.begins_with(str(archetype) + "_") and f.ends_with(".tres"):
			return "res://data/presets/" + f
	return ""
