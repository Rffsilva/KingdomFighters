extends SceneTree
## Headless tests for the Scholar preset: the Litany Scroll and the Codex of
## Ages (the Scrolls' and Tomes' first move sets), the Scholar's Skills and
## the Runescribe armor. Run with:
##   godot --headless --path . --script res://tests/test_scholar.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const SCHOLAR: FighterStats = preload("res://data/presets/scholar.tres")
const SCROLL: WeaponData = preload("res://data/weapons/litany_scroll/litany_scroll.tres")
const CODEX: WeaponData = preload("res://data/weapons/codex_of_ages/codex_of_ages.tres")
const GLYPH_BOLT: ActionData = preload("res://data/specials/glyph_bolt.tres")
const SACRED_RUNE: ActionData = preload("res://data/specials/sacred_rune.tres")
const INSCRIBED_WARD: ActionData = preload("res://data/specials/inscribed_ward.tres")
const CREEPING_SIGIL: ActionData = preload("res://data/specials/creeping_sigil.tres")
const CIRCLE_OF_WARDING: ActionData = preload("res://data/specials/circle_of_warding.tres")
const THOUSAND_VERSES: ActionData = preload("res://data/supers/thousand_verses.tres")
const BINDING_LITANY: ActionData = preload("res://data/supers/binding_litany.tres")
const SCRIPTURE: ActionData = preload("res://data/supers/scripture.tres")
const SIGIL_OF_JUDGMENT: ActionData = preload("res://data/supers/sigil_of_judgment.tres")
const FORBIDDEN_CHAPTER: ActionData = preload("res://data/supers/forbidden_chapter.tres")
const TIME_WARP: ActionData = preload("res://data/supers/time_warp.tres")
const ARMOR := {
	"helm": preload("res://data/armor/runescribe/helm.tres"),
	"gloves": preload("res://data/armor/runescribe/gloves.tres"),
	"chest": preload("res://data/armor/runescribe/chest.tres"),
	"pants": preload("res://data/armor/runescribe/pants.tres"),
}
const BAR := 100 * 1000

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_scholar_preset,
		test_litany_scroll_stats,
		test_litany_scroll_full_gatling_is_a_true_combo,
		test_litany_scroll_off_hand_combos,
		test_codex_of_ages_stats,
		test_codex_of_ages_full_gatling_is_a_true_combo,
		test_glyph_bolt_flies_its_range,
		test_sacred_rune_lingers_as_a_trap,
		test_inscribed_ward_bursts_and_adds_poise,
		test_creeping_sigil_arrives_late_and_hits_twice,
		test_circle_of_warding_hits_all_around,
		test_thousand_verses_is_a_six_hit_beam,
		test_binding_litany_ends_in_amen,
		test_scripture_hits_around_and_halves_costs,
		test_sigil_of_judgment_strikes_far_ahead,
		test_forbidden_chapter_enlightens_on_contact_only,
		test_time_warp_rewinds,
		test_runescribe_set_stats,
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


## Player (stats at 0, no armor) holding `main` and `off` at (0, 0) facing
## east, with the given Skills; dummy (no AI) at center `offset` px.
func _sim(main: WeaponData, off: WeaponData, offset: Vector2i, skills: Array = [],
		rank := FighterStats.Rank.NORMAL) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.weapon = main
	player.off_hand = off
	player.weapon_2 = null
	player.off_hand_2 = null
	var specials: Array[ActionData] = []
	var supers: Array[ActionData] = []
	for a: ActionData in skills:
		if a.is_special:
			specials.append(a)
		elif a.super_cost == 1:
			supers.append(a)
		else:
			player.ultimate = a
	player.specials = specials
	player.supers = supers
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	dummy.rank = rank
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, offset, 4)
	return sim


func _input(button := "") -> SimInput:
	var input := SimInput.new()
	input.light_attack = button == "light"
	input.medium_attack = button == "medium"
	input.heavy_attack = button == "heavy"
	input.special_x = button == "x"
	input.super_1 = button == "s1"
	input.ultimate = button == "ult"
	return input


func _run(sim: CombatSim, ticks: int, schedule := {}) -> Array[Dictionary]:
	var all_events: Array[Dictionary] = []
	for _i in ticks:
		var inputs: Array[SimInput] = [SimInput.new(), SimInput.new()]
		if schedule.has(sim.tick):
			inputs[0] = schedule[sim.tick]
		sim.step(inputs)
		all_events.append_array(sim.events)
	return all_events


func _hits(events: Array[Dictionary]) -> int:
	return events.filter(func(e): return e.type == "hit").size()


## Damage over time dealt in these events, in milli.
func _dot_milli(events: Array[Dictionary]) -> int:
	var total := 0
	for e in events:
		if e.type == "dot":
			total += e.damage * 1000
	return total


func _taken_milli(sim: CombatSim) -> int:
	var d := sim.fighters[1]
	return d.stats.max_health * 1000 - d.health_milli


## Plays the light, medium, heavy chain (each pressed in the hit freeze) and
## checks the dummy stays in hitstun until `total` damage has landed.
func _check_gatling(main: WeaponData, off: WeaponData, total: int, label: String) -> void:
	var sim := _sim(main, off, Vector2i(50, 0))
	var dummy := sim.fighters[1]
	var moves := sim.weapon_of(sim.fighters[0])
	var light: ActionData = moves.light_attack
	var medium: ActionData = moves.medium_attack
	var light_hit := light.startup
	var medium_hit := light_hit + light.hitstop + _chain_sf(medium)
	var schedule := {0: _input("light"), light_hit + 1: _input("light"), medium_hit + 1: _input("light")}
	var escaped := false
	for _i in 150:
		_run(sim, 1, schedule)
		if _taken_milli(sim) >= total * 1000:
			break
		if sim.tick > light_hit and dummy.status != FighterState.Status.HITSTUN:
			escaped = true
	_check(not escaped, "%s: the dummy stays in hitstun until the heavy hits" % label)
	_check(_taken_milli(sim) == total * 1000, "%s: all hits land (%d, got %d)" % [label, total * 1000, _taken_milli(sim)])


# --- The preset ---

func test_scholar_preset() -> void:
	var p := SCHOLAR
	_check(CATALOG.presets.has(p), "the Scholar is in the Presets tab")
	_check(p.display_name == "Scholar" and p.level == 30, "a level 30 Scholar")
	_check(p.stat_points_spent() == 145, "145 stat points (got %d)" % p.stat_points_spent())
	_check(p.intelligence == 60 and p.spirit == 60 and p.endurance == 25, "Int 60, Spirit 60, Endurance 25")
	_check(p.weapon == SCROLL and p.off_hand == SCROLL, "set 1: a Litany Scroll in each hand")
	_check(p.weapon_2 == CODEX and CODEX.two_handed, "set 2: the two-handed Codex of Ages")
	var sim := _sim(null, null, Vector2i(400, 0))
	var f := sim.fighters[0]
	for field in ["weapon", "off_hand", "weapon_2", "off_hand_2", "specials", "supers", "ultimate",
			"specials_2", "supers_2", "ultimate_2"]:
		f.stats.set(field, p.get(field))
	for set in 2:
		f.weapon_set = set
		var skills: Array[ActionData] = []
		skills.append_array(f.specials())
		skills.append_array(f.supers())
		skills.append(f.ultimate())
		_check(skills.size() == 6 and not skills.has(null), "set %d: 3 Specials, 2 Supers, an Ultimate" % (set + 1))
		for a in skills:
			if a:
				_check(sim.has_class_for(f, a), "set %d can use %s" % [set + 1, a.display_name])
				_check(a.requirements_met(p), "the Scholar meets %s's requirements" % a.display_name)
	for a in p.learned_specials + p.learned_supers + p.learned_ultimates:
		_check(a.requirements_met(p), "the Scholar meets learned %s's requirements" % a.display_name)
	for piece in p.armor():
		_check(p.meets_requirement(piece), "the Scholar meets %s's requirement" % piece.display_name)
	_check(p.helm == ARMOR.helm and p.gloves == ARMOR.gloves and p.chest == ARMOR.chest and p.pants == ARMOR.pants,
		"wears the Runescribe set")
	_check(p.max_barrier() == 70 and p.armor_health() == 30 and p.total_defense() == 0,
		"70 Barrier and +30 Health, no defense")


# --- Litany Scroll (Scrolls) ---

func test_litany_scroll_stats() -> void:
	_check(SCROLL.types() == [ActionData.WeaponClass.MAGIC, ActionData.WeaponClass.HOLY], "Magic and Holy")
	_check(SCROLL.damage == 8 and SCROLL.weight == 1 and not SCROLL.two_handed and not SCROLL.is_shield,
		"one-handed, base damage 8, weight 1")
	for sc in [SCROLL.scaling]:
		_check(sc.intelligence == 60 and sc.spirit == 60 and sc.strength == 0 and sc.precision == 0,
			"each type scales Int 60, Spirit 60")
	_check(SCROLL.attack_damage(SCROLL.light_attack) == 6 and SCROLL.attack_damage(SCROLL.medium_attack) == 10
		and SCROLL.attack_damage(SCROLL.heavy_attack) == 13, "light 6, medium 10, heavy 13")
	var ray := SCROLL.heavy_attack.projectile
	# One hit per target (the weapon attack design, 2026-10-21): the ray hits once.
	_check(ray.max_hits == 1 and ray.speed * ray.lifetime / 60 == 240, "the heavy is a ray flying 240 px, hitting once")
	_check(SCROLL.heavy_attack.has_melee_hitbox() and SCROLL.heavy_attack.reach > 0, "the ray has a melee hitbox")


func test_litany_scroll_full_gatling_is_a_true_combo() -> void:
	var total := SCROLL.attack_damage(SCROLL.light_attack) + SCROLL.attack_damage(SCROLL.medium_attack) \
		+ SCROLL.attack_damage(SCROLL.heavy_attack)
	_check_gatling(SCROLL, SCROLL, total, "two Scrolls")
	_check_gatling(SCROLL, null, total, "one Scroll")


func test_litany_scroll_off_hand_combos() -> void:
	# Next to any one-handed main hand: main light -> off-hand Verse Burst ->
	# main heavy; and the Scroll's light and heavy around any off-hand medium.
	for main in CATALOG.weapons:
		# The Ritual Dagger's light is too quick (hitstun 12) to lead into any
		# off-hand medium slower than SF 10.
		if main.two_handed or main.is_shield or main.id == &"rimeblood_kris":
			continue
		_check(main.light_attack.hitstun >= SCROLL.medium_attack.startup + 2
			and SCROLL.medium_attack.hitstun >= main.heavy_attack.startup + 2,
			"%s + Scroll gatling combos" % main.display_name)
	for off in CATALOG.weapons:
		if off.two_handed or off == SCROLL:
			continue
		_check(SCROLL.light_attack.hitstun >= off.medium_attack.startup + 2
			and off.medium_attack.hitstun >= SCROLL.heavy_attack.startup + 2,
			"Scroll + %s gatling combos" % off.display_name)


# --- Codex of Ages (Tomes) ---

func test_codex_of_ages_stats() -> void:
	_check(CODEX.types() == [ActionData.WeaponClass.MAGIC, ActionData.WeaponClass.HOLY], "Magic and Holy")
	_check(CODEX.damage == 9 and CODEX.weight == 2 and CODEX.two_handed, "two-handed, base damage 9, weight 2")
	for sc in [CODEX.scaling]:
		_check(sc.intelligence == 60 and sc.spirit == 60, "each type scales Int 60, Spirit 60")
	_check(CODEX.medium_attack.projectile != null and CODEX.medium_attack.reach > 0, "the medium is a short bolt")
	_check(CODEX.heavy_attack.area_radius > 0 and CODEX.heavy_attack.scaling_type == ActionData.WeaponClass.HOLY,
		"the heavy is a Holy glyph around the user")
	# 60 Int and 60 Spirit (64 effective each): +76.8%, two-handed +20% on top.
	var s := FighterStats.new()
	s.intelligence = 60
	s.spirit = 60
	var rules := StatRules.new()
	_check(SCROLL.scaling_bonus(s, rules) == 7680, "Scroll: +76.8% at Int 60 / Spirit 60")
	_check(CODEX.scaling_bonus(s, rules) == 9216, "Codex: +92.16% (two-handed)")


func test_codex_of_ages_full_gatling_is_a_true_combo() -> void:
	_check_gatling(CODEX, null, CODEX.attack_damage(CODEX.light_attack) + CODEX.attack_damage(CODEX.medium_attack)
		+ CODEX.attack_damage(CODEX.heavy_attack), "Codex of Ages")


# --- Specials ---

func test_glyph_bolt_flies_its_range() -> void:
	var sim := _sim(SCROLL, SCROLL, Vector2i(380, 0), [GLYPH_BOLT])
	var events := _run(sim, 80, {0: _input("x")})
	_check(_hits(events) == 2 and _taken_milli(sim) - _dot_milli(events) == 2 * GLYPH_BOLT.damage * 1000,
		"hits twice 380 px away for %d each" % GLYPH_BOLT.damage)
	_check(sim.fighters[0].mana_milli <= (PLAYER.max_mana - GLYPH_BOLT.mana_cost + 4) * 1000, "costs 20 Mana")
	var far := _sim(SCROLL, SCROLL, Vector2i(520, 0), [GLYPH_BOLT])
	_check(_hits(_run(far, 120, {0: _input("x")})) == 0, "fades before 520 px")


func test_sacred_rune_lingers_as_a_trap() -> void:
	var sim := _sim(SCROLL, null, Vector2i(400, 0), [SACRED_RUNE])
	_run(sim, SACRED_RUNE.startup + 100, {0: _input("x")})
	_check(sim.projectiles.size() == 1 and _taken_milli(sim) == 0, "the rune waits on the ground")
	# The dummy walks onto it 100 frames later.
	sim.fighters[1].pos = Vector2i(110, 0) * CombatSim.UNITS_PER_PX
	var events := _run(sim, 2)
	_check(_hits(events) == 1 and _taken_milli(sim) == SACRED_RUNE.damage * 1000, "and it bursts for %d" % SACRED_RUNE.damage)
	_check(sim.fighters[1].status == FighterState.Status.HITSTUN, "with medium poise")


func test_inscribed_ward_bursts_and_adds_poise() -> void:
	# The dummy stands behind the user: the ward flares all around.
	var sim := _sim(SCROLL, null, Vector2i(-60, 0), [INSCRIBED_WARD])
	var player := sim.fighters[0]
	var events := _run(sim, INSCRIBED_WARD.startup + 2, {0: _input("x")})
	_check(_hits(events) == 1 and _taken_milli(sim) == INSCRIBED_WARD.damage * 1000,
		"a burst of %d around the user" % INSCRIBED_WARD.damage)
	_check(player.buff == INSCRIBED_WARD.self_buff and sim.flinch_threshold(player) == ActionData.Poise.MEDIUM,
		"the Ward: light attacks no longer make it flinch")
	var far := _sim(SCROLL, null, Vector2i(200, 0), [INSCRIBED_WARD])
	_run(far, INSCRIBED_WARD.startup + 2, {0: _input("x")})
	_check(_taken_milli(far) == 0 and far.fighters[0].buff == INSCRIBED_WARD.self_buff, "the Ward comes hit or miss")


func test_creeping_sigil_arrives_late_and_hits_twice() -> void:
	var sim := _sim(CODEX, null, Vector2i(200, 0), [CREEPING_SIGIL])
	_run(sim, CREEPING_SIGIL.startup + 60, {0: _input("x")})
	_check(_taken_milli(sim) == 0, "still crawling after a second")
	_run(sim, 60)
	_check(_taken_milli(sim) == CREEPING_SIGIL.damage * 1000, "arrives about 1.5 s later")
	_run(sim, 60)
	_check(_taken_milli(sim) == 2 * CREEPING_SIGIL.damage * 1000, "and hits again 30 frames on")


func test_circle_of_warding_hits_all_around() -> void:
	# The dummy stands behind the user.
	var sim := _sim(CODEX, null, Vector2i(-60, 0), [CIRCLE_OF_WARDING])
	var events := _run(sim, 120, {0: _input("x")})
	_check(_hits(events) >= 2 and _taken_milli(sim) >= 14000, "the circle hits behind and keeps warding (%d hits)"
		% _hits(events))


# --- Supers ---

func test_thousand_verses_is_a_six_hit_beam() -> void:
	var sim := _sim(SCROLL, SCROLL, Vector2i(150, 0), [THOUSAND_VERSES])
	var player := sim.fighters[0]
	player.super_milli = BAR
	_run(sim, 1, {0: _input("s1")})
	_check(player.action == THOUSAND_VERSES and player.super_milli == 0 and player.is_invulnerable(),
		"1 bar, invulnerable in its SF")
	var events := _run(sim, 80)
	_check(_hits(events) == 6 and _taken_milli(sim) == 6 * THOUSAND_VERSES.damage * 1000,
		"6 hits of %d (got %d)" % [THOUSAND_VERSES.damage, _hits(events)])


func test_binding_litany_ends_in_amen() -> void:
	var sim := _sim(SCROLL, SCROLL, Vector2i(56, 0), [BINDING_LITANY])
	var player := sim.fighters[0]
	player.super_milli = BAR
	var saw_amen := false
	var events: Array[Dictionary] = []
	for _i in 90:
		events.append_array(_run(sim, 1, {0: _input("s1")}))
		saw_amen = saw_amen or player.action == BINDING_LITANY.next_action
	_check(saw_amen, "the flurry ends in Amen")
	_check(_hits(events) == 7 and _taken_milli(sim) == (6 * BINDING_LITANY.damage + BINDING_LITANY.next_action.damage) * 1000,
		"6 lashes and Amen (%d hits, %d)" % [_hits(events), _taken_milli(sim)])
	_check(sim.fighters[1].pos.x > 150 * CombatSim.UNITS_PER_PX, "Amen sends it flying")


func test_scripture_hits_around_and_halves_costs() -> void:
	var specials: Array = [SCRIPTURE, GLYPH_BOLT]
	var sim := _sim(CODEX, null, Vector2i(-70, 0), specials)
	var player := sim.fighters[0]
	player.super_milli = BAR
	var events := _run(sim, SCRIPTURE.total_frames() + 2, {0: _input("s1")})
	_check(_hits(events) == 4 and _taken_milli(sim) == 4 * SCRIPTURE.damage * 1000,
		"4 hits of %d around the user (got %d)" % [SCRIPTURE.damage, _hits(events)])
	_check(player.buff == SCRIPTURE.self_buff, "the Scripture buff")
	_run(sim, 60)
	var mana := player.mana_milli
	_run(sim, 1, {sim.tick: _input("x")})
	_check(player.action == GLYPH_BOLT and mana - player.mana_milli <= GLYPH_BOLT.mana_cost * 1000 / 2,
		"Specials cost half")
	var missed := _sim(CODEX, null, Vector2i(400, 0), [SCRIPTURE])
	missed.fighters[0].super_milli = BAR
	_run(missed, SCRIPTURE.startup + 1, {0: _input("s1")})
	_check(missed.fighters[0].buff == SCRIPTURE.self_buff, "the buff comes hit or miss")


func test_sigil_of_judgment_strikes_far_ahead() -> void:
	var near := _sim(CODEX, null, Vector2i(60, 0), [SIGIL_OF_JUDGMENT])
	near.fighters[0].super_milli = BAR
	_check(_hits(_run(near, 80, {0: _input("s1")})) == 0, "nothing up close")
	var sim := _sim(CODEX, null, Vector2i(190, 0), [SIGIL_OF_JUDGMENT])
	sim.fighters[0].super_milli = BAR
	var events := _run(sim, 80, {0: _input("s1")})
	_check(_hits(events) == 3 and _taken_milli(sim) - _dot_milli(events) == 3 * SIGIL_OF_JUDGMENT.damage * 1000,
		"3 strikes of %d at 190 px (got %d)" % [SIGIL_OF_JUDGMENT.damage, _hits(events)])


# --- Ultimates ---

func test_forbidden_chapter_enlightens_on_contact_only() -> void:
	var sim := _sim(SCROLL, SCROLL, Vector2i(150, 0), [FORBIDDEN_CHAPTER], FighterStats.Rank.BOSS)
	var player := sim.fighters[0]
	player.super_milli = 3 * BAR
	_run(sim, 1, {0: _input("ult")})
	_check(player.action == FORBIDDEN_CHAPTER and player.super_milli == 0, "3 bars")
	var flinched := false
	var events: Array[Dictionary] = []
	for _i in 80:
		events.append_array(_run(sim, 1))
		flinched = flinched or sim.fighters[1].status == FighterState.Status.HITSTUN
	_check(_hits(events) == 5 and _taken_milli(sim) - _dot_milli(events) == 5 * FORBIDDEN_CHAPTER.damage * 1000,
		"5 hits of %d (got %d)" % [FORBIDDEN_CHAPTER.damage, _hits(events)])
	_check(flinched, "a Boss flinches")
	_check(player.buff == FORBIDDEN_CHAPTER.contact_buff and player.buff.cost_percent == 50,
		"Enlightened on contact")
	var whiff := _sim(SCROLL, SCROLL, Vector2i(500, 0), [FORBIDDEN_CHAPTER])
	whiff.fighters[0].super_milli = 3 * BAR
	_run(whiff, 80, {0: _input("ult")})
	_check(whiff.fighters[0].buff == null, "no buff on a whiff")


func test_time_warp_rewinds() -> void:
	var sim := _sim(CODEX, null, Vector2i(56, 0), [TIME_WARP], FighterStats.Rank.BOSS)
	var player := sim.fighters[0]
	player.super_milli = 3 * BAR
	player.health_milli = 100 * 1000
	player.mana_milli = 0
	player.stamina_milli = 0
	_run(sim, 1, {0: _input("ult")})
	_check(player.action == TIME_WARP, "starts with the Codex (Magic)")
	_run(sim, TIME_WARP.startup - 2)
	_check(player.is_invulnerable(), "invulnerable in its SF")
	_check(player.pos.x < -30 * CombatSim.UNITS_PER_PX, "steps back in time")
	_run(sim, 2)
	_check(player.is_invulnerable(), "and its AF")
	_check(player.health_milli >= 140 * 1000, "heals 40 (got %d)" % player.health_milli)
	_check(player.buff == TIME_WARP.self_buff and player.mana_milli == player.max_mana() * 1000
		and player.stamina_milli == player.max_stamina() * 1000, "Mana and Stamina rewound to full")
	_check(sim.fighters[1].status == FighterState.Status.HITSTUN and _taken_milli(sim) == TIME_WARP.damage * 1000,
		"the burst makes a Boss flinch for %d" % TIME_WARP.damage)
	for _i in 60:
		if player.phase() == FighterState.Phase.RECOVERY:
			break
		_run(sim, 1)
	_check(player.phase() == FighterState.Phase.RECOVERY and not player.is_invulnerable(), "hittable in its RF")


# --- Armor ---

func test_runescribe_set_stats() -> void:
	# Slot, requirement (Int and Spirit), Barrier, Health, Health regen, weight.
	var expected := {"helm": [0, 10, 10, 6, 500, 1], "gloves": [1, 5, 5, 4, 250, 1],
		"chest": [2, 30, 35, 12, 750, 5], "pants": [3, 20, 20, 8, 500, 2]}
	var barrier := 0
	var health := 0
	var regen := 0
	var weight := 0
	for key in expected:
		var piece: ArmorData = ARMOR[key]
		var e: Array = expected[key]
		_check(piece.slot == e[0] and piece.requirement == e[1] and piece.barrier == e[2] and piece.health == e[3]
			and piece.health_regen_milli == e[4] and piece.weight == e[5]
			and piece.defense == 0 and piece.rarity == ArmorData.Rarity.NORMAL
			and piece.armor_type == ArmorData.ArmorType.RUNECLOTH, "%s stats" % piece.display_name)
		_check(CATALOG.armor.has(piece), "%s is in the Character tab" % piece.display_name)
		barrier += piece.barrier
		health += piece.health
		regen += piece.health_regen_milli
		weight += piece.weight
	# Half of a light Arcane set (140) and of light Vestments (+60, +4 a second).
	_check(barrier == 70 and health == 30 and regen == 2000 and weight == 9,
		"the set: 70 Barrier, +30 Health and +2 a second for 9 weight")
	# Intelligence and Spirit 20 meet the cowl's requirement, not the robe's;
	# Intelligence alone meets neither.
	var s: FighterStats = PLAYER.duplicate()
	s.helm = ARMOR.helm
	s.chest = ARMOR.chest
	s.intelligence = 20
	_check(s.max_barrier() == 0, "Intelligence alone isn't enough")
	s.spirit = 20
	_check(s.max_barrier() == 10 and s.armor_health() == 6, "below the robe's requirement only the cowl counts")


## Frames from the end of a hit's freeze to a gatling's next attack hitting:
## none when gatlings skip the SF (SimConfig.gatling_skips_startup).
func _chain_sf(a: ActionData) -> int:
	return 0 if CONFIG.gatling_skips_startup else a.startup
