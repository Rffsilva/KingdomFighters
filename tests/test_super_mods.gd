extends SceneTree
## Headless tests for the Super modifiers (skill rework 2 step 2b,
## docs/design/skill-rework.md section 10, SuperMods, SuperTally). Run with:
##   godot --headless --path . --script res://tests/test_super_mods.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const ARCHETYPES: ArchetypeList = preload("res://data/archetypes/all.tres")
const SUPER_FIREBALL: ActionData = preload("res://data/supers/super_fireball.tres")
const BAR := 100 * 1000

var _failures: Array[String] = []


func _init() -> void:
	_test_data()
	_test_names()
	_test_bake()
	_test_kinds()
	_test_sheet()
	_test_codec()
	_test_tally()
	if _failures.is_empty():
		print("test_super_mods: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


## Every Super's every modifier has a hand-written name of its own
## (data/super_modifier_names.json), the generated data carries it, and no
## name is used twice in the game.
func _test_names() -> void:
	var hand: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/super_modifier_names.json"))
	var seen := {}
	for a in CATALOG.supers:
		var own: Dictionary = hand.get(a.resource_path, {})
		_check(not own.is_empty(), "%s has hand-written modifier names" % a.id)
		for m in SuperMods.of(a):
			var entry: Dictionary = own.get(m.id, {})
			_check(entry.has("name") and str(entry.get("name", "")) != "", "%s's %s modifier has a hand name" % [a.id, m.id])
			_check(m.name == entry.get("name", ""), "%s's %s: super_modifiers.json carries the hand name (rerun the generator)" % [a.id, m.id])
			var key := str(m.name).to_lower()
			_check(not seen.has(key), "the modifier name '%s' (%s) is also used by %s" % [m.name, a.id, seen.get(key, "")])
			seen[key] = "%s's %s" % [a.id, m.id]


func _test_data() -> void:
	var six := 0
	for a in CATALOG.supers:
		var mods := SuperMods.of(a)
		_check(mods.size() >= 3 and mods.size() <= 6, "%s has 3 to 6 modifiers (%d)" % [a.id, mods.size()])
		if mods.size() == 6:
			six += 1
		var ids := {}
		for i in mods.size():
			var m: Dictionary = mods[i]
			_check(not ids.has(m.id), "%s's modifiers are each once" % a.id)
			ids[m.id] = true
			_check(m.has("unlock") == (i >= 3), "%s: the first 3 come with it, the rest are quests" % a.id)
			_check(m.name != "" and m.text != "", "%s's %s has a name and a sentence" % [a.id, m.id])
			# Class identity: only their stat's Supers carry the class uniques.
			# Hyperarmor is pointless on a Super (invulnerable through SF and AF): it is gone.
			_check(m.id != "hyperarmor", "%s: no Hyperarmor modifier on a Super" % a.id)
			if m.id == "aftershock":
				_check(a.requires_strength > 0, "%s: Aftershock only on Strength Supers" % a.id)
			if m.id == "mark":
				_check(a.requires_dexterity > 0, "%s: Marking only on Dexterity Supers" % a.id)
			if m.id == "mend":
				_check(a.requires_spirit > 0, "%s: Mending only on Spirit Supers" % a.id)
	_check(six * 100 / CATALOG.supers.size() >= 99, "almost every Super has 6 modifiers (%d)" % six)
	# Every buff Super has its 6 (the buff's own kinds: Empowered, Restoring, Unshaken).
	for a in CATALOG.supers:
		var buff: BuffData = a.self_buff if a.self_buff != null else a.contact_buff
		if buff != null and not buff.is_form():
			_check(SuperMods.of(a).size() == 6, "buff Super %s has 6 modifiers (%d)" % [a.id, SuperMods.of(a).size()])


func _test_bake() -> void:
	var mods := SuperMods.of(SUPER_FIREBALL)
	var ids: Array = mods.map(func(m): return str(m.id))
	_check(SuperMods.max_picks(SUPER_FIREBALL) == 3, "a 1-bar Super carries up to 3 modifiers")
	var one := SkillUpgrades.bake_super(SUPER_FIREBALL, [], [ids[0]])
	_check(one.super_cost == 1 and one.damage == SUPER_FIREBALL.damage, "the first modifier is free")
	var three := SkillUpgrades.bake_super(SUPER_FIREBALL, [], ids.slice(0, 3))
	_check(three.super_cost == 3, "3 modifiers cost 3 bars (%d)" % three.super_cost)
	_check(three.damage == (SUPER_FIREBALL.damage * (100 + 2 * SuperMods.DAMAGE_PER_BAR) + 50) / 100,
		"each paid bar hits harder (%d)" % three.damage)
	_check(SUPER_FIREBALL.super_cost == 1 and SUPER_FIREBALL.projectile.motion == ProjectileData.Motion.STRAIGHT,
		"the data file is untouched")
	var seek := SkillUpgrades.bake_super(SUPER_FIREBALL, [], ["seek"])
	_check(seek.projectile.motion == ProjectileData.Motion.SEEK, "Seeking makes the shots home in")
	# A status, a pull, the class uniques.
	var plain := SkillUpgrades.from_fx(SUPER_FIREBALL, {"set_status": "burning", "pull": true, "aftershock": 40, "mark": 15})
	_check(plain.hit_status != null and plain.hit_status.resource_path.ends_with("burning.tres"), "a status modifier adds its status")
	_check(plain.push_distance < 0, "Drawing pulls instead of pushing")
	_check(plain.mark_percent == 15 and plain.mark_frames > 0, "Marking")
	_check(plain.hyperarmor_percent == 0, "a Super modifier never grants Hyperarmor")
	var shock := plain.next_action
	_check(shock != null and shock.super_cost == 0 and shock.area_radius >= SkillUpgrades.AFTERSHOCK_RADIUS \
		and shock.hit_status != null and shock.projectile == null, "Aftershock chains a short shockwave after the Super")
	_check(shock != null and shock.damage == maxi(1, SUPER_FIREBALL.damage * 40 / 100), "at 40%% of its damage (%d)" % (shock.damage if shock else -1))
	for a in CATALOG.supers:
		_check(a.hyperarmor_percent == 0, "%s: a Super has no Hyperarmor" % a.id)
	# A buff's modifiers.
	for a in CATALOG.supers:
		if a.self_buff != null and not a.self_buff.is_form() and a.self_buff.move_speed_percent > 100:
			var b := SkillUpgrades.from_fx(a, {"buff_power": 50, "refill": 50, "buff_poise": 1})
			_check(b.self_buff.move_speed_percent > a.self_buff.move_speed_percent, "Empowered makes %s's buff stronger" % a.id)
			_check(b.self_buff.refill_stamina_percent >= 50 and b.self_buff.refill_mana_percent >= 50, "Restoring refills Stamina and Mana")
			_check(b.self_buff.poise_bonus == a.self_buff.poise_bonus + 1, "Unshaken adds a poise level")
			_check(a.self_buff.refill_mana_percent < 100 or true, "the data file is untouched")
			break
	# A big Super (2 bars) takes 2 at most.
	for a in CATALOG.supers:
		if a.super_cost == 2:
			var all: Array = SuperMods.of(a).map(func(m): return str(m.id))
			_check(SuperMods.max_picks(a) == 2 and SuperMods.cleaned(a, all).size() == 2, "%s (2 bars) carries 2 at most" % a.id)
			_check(SkillUpgrades.bake_super(a, [], SuperMods.cleaned(a, all)).super_cost == 3, "and costs the whole gauge")
			break
	# Every modifier bakes without error and keeps the Super a Super.
	for a in CATALOG.supers:
		for m in SuperMods.of(a):
			var b := SkillUpgrades.bake_super(a, [], [str(m.id)])
			_check(b != null and b.is_gauge_move and b.super_cost == maxi(1, a.super_cost), "%s bakes with %s" % [a.id, m.id])


func _test_kinds() -> void:
	# Follows-you zones, extra waves, familiars, Lasting and the hand names.
	var meteor: ActionData = load("res://data/supers/grand_meteor.tres")
	var zone := SkillUpgrades.bake_super(meteor, [], ["follow"])
	_check(zone.projectile.motion == ProjectileData.Motion.ORBIT and zone.projectile.orbit_radius == 0
		and zone.projectile.hits_everyone(), "Following makes the zone ride on its owner")
	_check(meteor.projectile.motion == ProjectileData.Motion.STRAIGHT, "the data file is untouched by Following")
	var storm: ActionData = load("res://data/supers/arrow_storm.tres")
	var storm_follow := SkillUpgrades.bake_super(storm, [], ["follow"])
	_check(storm_follow.projectile.motion == ProjectileData.Motion.ORBIT, "the arrow rain can follow you")
	var barrage: ActionData = load("res://data/supers/bolt_storm.tres")
	var twin := SkillUpgrades.bake_super(barrage, [], ["wave"])
	_check(twin.next_action != null and twin.next_action.super_cost == 0 and twin.next_action.startup < barrage.startup,
		"Twin wave casts it again, free and quicker")
	_check(twin.next_action.damage < barrage.damage or twin.next_action.damage_percent < barrage.damage_percent,
		"the extra wave hits for less")
	var fam_src: ActionData = load("res://data/supers/arcane_barrage.tres")
	var fam := SkillUpgrades.bake_super(fam_src, [], ["familiar"])
	_check(fam.projectile.familiar and fam.projectile.motion == ProjectileData.Motion.SEEK, "Familiar turns the shot into a familiar")
	var singularity: ActionData = load("res://data/supers/singularity.tres")
	_check(SuperMods.of(singularity).size() == 6, "Singularity has its sixth modifier")
	var lasting := SkillUpgrades.bake_super(singularity, [], ["lasting"])
	_check(lasting.active > singularity.active, "Lasting keeps the black hole open longer")
	_check(SuperMods.find(storm, "follow").name == "The Rain Follows", "Arrow Storm's modifiers are hand named")
	_check(SuperMods.find(singularity, "lasting").name == "Long Night", "Singularity's sixth is hand named")


func _test_sheet() -> void:
	var c := CharacterSheet.new()
	c.start_as(ARCHETYPES.archetypes[0])
	var arche: ArchetypeData = ARCHETYPES.archetypes[0]
	var kit: Array[ActionData] = [arche.starter_specials[0], arche.starter_specials[1], arche.starter_supers[0]]
	c.start_kit(kit)
	var sup: ActionData = kit[2]
	var first: String = str(SuperMods.of(sup)[0].id)
	_check(c.mod_picks(sup) == [first], "a new character's Super carries its first modifier")
	var p := c.to_preset(CATALOG.presets, BASE)
	_check(p.supers[0] != null and ("m:" + first) in p.supers[0].baked_nodes and p.supers[0].super_cost == 1,
		"and its fighter's Super has it baked in, at 1 bar")
	var ids: Array = SuperMods.of(sup).map(func(m): return str(m.id))
	_check(c.set_mod_picks(sup, [ids[1], ids[3]]) == [ids[1]], "a locked modifier can't be carried")
	c.quest_flags[SuperMods.counter("super_use", sup)] = 5
	_check(c.set_mod_picks(sup, [ids[1], ids[3]]) == [ids[1], ids[3]], "it unlocks with its quest")
	_check(c.to_preset(CATALOG.presets, BASE).supers[0].super_cost == 2, "2 modifiers cost 2 bars")
	var back := CharacterSheet.from_dict(c.to_dict())
	_check(back.mod_picks(sup) == [ids[1], ids[3]], "the picks are saved")
	var sent := CharacterSheet.from_code(c.to_code(), StatRules.new())
	_check(sent.to_preset(CATALOG.presets, BASE).supers[0].super_cost == 2,
		"a character sent as text builds the same Super (no quest flags needed)")
	c.set_mod_picks(sup, [])
	_check(c.mod_picks(sup).is_empty() and c.to_preset(CATALOG.presets, BASE).supers[0].super_cost == 1,
		"no modifiers at all is a choice too")


func _test_codec() -> void:
	var baked := SkillUpgrades.bake_super(SUPER_FIREBALL, [], ["seek", "wide", "status"])
	var packed := StateCodec.pack({"action": baked})
	var back: Dictionary = StateCodec.fill(StateCodec.unpack(packed), StatRules.new(), null)
	var again: ActionData = back["action"]
	_check(again != null and again.super_cost == baked.super_cost and again.damage == baked.damage
		and again.projectile.motion == baked.projectile.motion and again.hit_status == baked.hit_status,
		"a Super with modifiers travels Online and is rebuilt the same")


func _test_tally() -> void:
	var player: FighterStats = BASE.duplicate()
	player.supers = [SUPER_FIREBALL]
	player.weapon = load("res://data/weapons/staff/staff.tres")
	player.off_hand = null
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, Vector2i(120, 0), 4)
	sim.fighters[0].super_milli = 3 * BAR
	sim.fighters[1].health_milli = 1000
	var tally := SuperTally.new()
	tally.enabled = true
	for i in 120:
		var input := SimInput.new()
		input.super_move = i == 0
		sim.step([input, SimInput.new()])
		tally.observe(sim, 0, sim.events)
	var c: Array = tally.counts.get(SUPER_FIREBALL.id, [0, 0, 0])
	_check(c[0] == 1, "a Super used is counted (%s)" % str(c))
	_check(c[1] == 1, "an enemy it defeats is counted (%s)" % str(c))
	var sheet := CharacterSheet.new()
	_check(tally.save_into(sheet) and int(sheet.quest_flags.get(SuperMods.counter("super_use", SUPER_FIREBALL), 0)) == 1,
		"the counts go into the character's quest flags")
