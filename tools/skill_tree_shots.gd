extends SceneTree
## Screenshots of the Skill tree screen (trinity step 6b). Needs a display:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --script res://tools/skill_tree_shots.gd -- out.png [level=12] [budget=40] [super=1] [spent=1] [class=cleric] [skill=0] [capstone=chain_light]
## A Wizard (or `class`, its Special number `skill`, a `capstone` id taken) with its first Special at `level`, `budget` points in the school stats (a short budget
## shows nodes gone inactive), `spent=1` to put two points of its own in the first root, `super=1`
## for the first Super's tree.

const ARCHETYPES: ArchetypeList = preload("res://data/archetypes/all.tres")
const POOLS := "res://data/skill_pools.json"

var _args := {}
var _out := "skill_tree.png"
var _frames := 0
var _screen: SkillTreeScreen


func _initialize() -> void:
	var user := OS.get_cmdline_user_args()
	_out = user[0] if user.size() > 0 else _out
	for a in user.slice(1):
		var kv := a.split("=", true, 1)
		_args[kv[0]] = kv[1]
	get_root().size = Vector2i(844, 390) if _args.get("phone", "") == "1" else Vector2i(1280, 720)
	var pools: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(POOLS))
	var cls: String = _args.get("class", "wizard")
	var path: String = pools[cls].super[0] if _args.get("super", "") == "1" else pools[cls].special[int(_args.get("skill", "0"))]
	var skill: ActionData = load(path)
	var hero := CharacterSheet.new()
	hero.name = "Brann"
	hero.start_as(ARCHETYPES.archetypes[0])
	hero.specials.append(skill)
	hero.add_skill_xp(path, SkillUpgrades.xp_at(int(_args.get("level", "12"))) + 1400)
	if _args.get("capstone", "") != "":
		hero.pick_toward(skill, _args.capstone)
	if _args.get("spent", "") == "1":
		var open := SkillUpgrades.choices(skill, [])
		hero.pick_upgrade(skill, open[open.size() - 1])
		hero.pick_upgrade(skill, open[open.size() - 1])
	var roster := CharacterRoster.new("user://shots_roster.json")
	roster.slots[0] = hero
	var fighter := hero.fighter_stats(FighterStats.new())
	var budget := int(_args.get("budget", "40"))
	fighter.strength = budget / 4
	fighter.intelligence = budget / 4
	fighter.dexterity = budget / 4
	fighter.spirit = budget / 4
	fighter.specials = [skill] as Array[ActionData]
	_screen = SkillTreeScreen.new()
	get_root().add_child(_screen)
	_screen.open(hero, roster, skill, fighter)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 12:
		get_root().get_texture().get_image().save_png(_out)
		quit(0)
	return false
