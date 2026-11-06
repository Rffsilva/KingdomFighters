extends SceneTree
## Headless tests for the Info screen's Glossary. Run with:
##   godot --headless --path . --script res://tests/test_glossary.gd

const Glossary := preload("res://scripts/game/glossary.gd")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")

var _failures: Array[String] = []


func _init() -> void:
	var text := Glossary.text(CONFIG, Color.WHITE)
	if OS.get_cmdline_user_args().has("--print"):
		print(text)
	# Every topic the player asked about is covered.
	for term in ["Skills", "Specials", "Supers", "big Supers", "Super gauge", "Strength", "Intelligence",
			"Dexterity", "Spirit", "Speed", "Carry Weight", "Health", "Power",
			"How damage is calculated", "Armor", "Barrier", "Delayed damage", "Health regeneration",
			"Frame data", "Startup (SF)", "Active (AF)", "Recovery (RF)", "Frame advantage", "Link",
			"Combo chain", "Cancel", "Poise", "Add, Reduce, Increase and Decrease", "Gemsmith", "Lifesteal", "Fleetfoot",
			"Upgrade levels and jewels", "Jewel of Power", "Jewel of Chance", "Jewel of Chaos", "Celestial Blacksmith", "Races and unit types", "Goblin", "Skeleton",
			"Slippery", "Rattling Bones", "Grunt", "Champion", "Elite", "pile of bones", "Bosses", "Telegraph", "Phases", "Ward", "Bombs", "Gruk Crown-of-Nails", "Zhog the Hexmaster", "Boom the Bomb King", "The Bone King", "The Lich", "The Grave Knight", "Guard", "Rising bones", "Purposes", "Your Skills", "Super modifiers", "Resonance", "Combo finisher", "Displacement", "Reversal"]:
		_check(text.contains(term), "mentions %s" % term)
	# The numbers come from the data, not the text.
	var r: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	_check(text.contains("level %d" % r.max_level), "max level from StatRules")
	_check(text.contains("multiplied by %d / (%d + Armor)" % [CONFIG.defense_scale, CONFIG.defense_scale]),
		"armor formula from SimConfig")
	# Every format placeholder was filled.
	for placeholder in ["%d", "%s", "%%"]:
		_check(not text.contains(placeholder), "no leftover %s" % placeholder)
	# Every unique's entry names what its piece needs.
	var attributes := Glossary.topic(&"attributes", CONFIG, Color.WHITE)
	for u in Uniques.TABLE.uniques:
		var needs := StatMarks.bbcode(StatMarks.requirements_of(u.piece))
		_check(needs != "" and attributes.contains("[b]%s[/b]  %s" % [u.display_name, needs]), "unique %s shows its requirement" % u.display_name)
	# Buffs: every effect's icon and its tiers' values, from data/buff_tiers.tres.
	var tiers: BuffTiers = preload("res://data/buff_tiers.tres")
	_check(text.contains("Buffs") and text.contains("art/ui/buffs/poise.svg") and text.contains("art/ui/buffs/mana.svg"),
		"buff icons")
	_check(text.contains("%d%% cheaper" % tiers.cost_cut[2]) and text.contains("+%d damage" % tiers.hit_damage[0]),
		"buff tier values from BuffTiers")
	# The Fists light: 4 / 3 / 6 with 10 hitstun is +2 on hit.
	var light: ActionData = Glossary.FISTS_LIGHT
	var advantage := light.hitstun - (light.active - 1 + light.recovery)
	_check(text.contains("first Combo hit is %s on hit" % Glossary._signed(advantage)), "first hit advantage")

	if _failures.is_empty():
		print("test_glossary: all passed")
		quit(0)
	else:
		for f in _failures:
			print("FAILED: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
