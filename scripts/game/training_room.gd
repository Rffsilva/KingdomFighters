extends Node2D
## The Training Room: the player against a dummy of their choice. Reads the
## controls once per physics tick, steps the sim and hands the result to the
## view. Esc (or the gamepad's Menu button, or the touch Menu button) opens
## the training menu and pauses.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const BRIGAND: FighterStats = preload("res://data/fighters/brigand.tres")
## The Training Room's starting loadout: the Barbarian preset.
const DEFAULT_PRESET: FighterStats = preload("res://data/presets/barbarian_war_hammer.tres")
## What the Character tab can put on the player.
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const ArenaView := preload("res://scripts/game/arena_view.gd")
const TouchControls := preload("res://scripts/game/touch_controls.gd")
const TrainingMenu := preload("res://scripts/game/training_menu.gd")

## The races and unit types the dummy can be (docs/design/races.md). The
## first unit is a plain Fighter: no unit type.
const RACES: Array[RaceData] = [preload("res://data/races/human.tres"), preload("res://data/races/goblin.tres"),
	preload("res://data/races/skeleton.tres"), preload("res://data/races/orc.tres"), preload("res://data/races/troll.tres"),
	preload("res://data/races/demon.tres"), preload("res://data/races/dragonkin.tres")]
const UNITS: Array[UnitData] = [null, preload("res://data/units/grunt.tres"),
	preload("res://data/units/champion.tres"), preload("res://data/units/elite.tres"),
	preload("res://data/units/goblin_warlord.tres"), preload("res://data/units/goblin_hexmaster.tres"),
	preload("res://data/units/goblin_bomb_king.tres"), preload("res://data/units/hex_acolyte.tres"),
	preload("res://data/units/skeleton_bone_king.tres"), preload("res://data/units/skeleton_lich.tres"),
	preload("res://data/units/skeleton_grave_knight.tres"), preload("res://data/units/lich_thrall.tres"),
	preload("res://data/units/orc_warchief.tres"), preload("res://data/units/troll_mountain.tres"),
	preload("res://data/units/demon_forgelord.tres"), preload("res://data/units/dragonkin_wyrm.tres"),
	preload("res://data/units/orc_bonecaller.tres"), preload("res://data/units/orc_siegebreaker.tres"), preload("res://data/units/troll_bog.tres"), preload("res://data/units/troll_frost.tres"), preload("res://data/units/demon_ashwitch.tres"), preload("res://data/units/demon_pitwarden.tres"), preload("res://data/units/dragonkin_ember.tres"), preload("res://data/units/dragonkin_frost.tres")]
enum DropMode { OFF, BY_UNIT, MINI_BOSS }
const DROP_NAMES := ["Off", "By unit", "Mini-boss"]
## A mini-boss dummy's drops: coins, each coin's worth, and potions.
const MINI_BOSS_COINS := 10
const MINI_BOSS_COIN_VALUE := 8
const MINI_BOSS_POTIONS := 2
const FIGHTER_NAMES := ["Plain", "Race Fighter 1", "Race Fighter 2", "Race Fighter 3", "Race Fighter 4"]
const UNIT_NAMES := ["Fighter", "Grunt", "Champion", "Elite", "Boss: Warlord", "Boss: Hexmaster",
	"Boss: Bomb King", "Hex Acolyte", "Boss: Bone King", "Boss: Lich", "Boss: Grave Knight", "Soul Thrall",
	"Boss: Warchief", "Boss: Mountain Troll", "Boss: Forgelord", "Boss: Elder Wyrm"]
## A boss dummy and the soldiers it calls are on one team (the player is on
## nobody's), so they never hurt each other.
const BOSS_TEAM := 2
## Soldiers wear their unit's armor and carry their race's weapon (the first
## one of their unit type); the menu can hand the dummy any soldier weapon.
const SOLDIER_WEAPONS: Array[WeaponData] = [
	preload("res://data/weapons/goblin_cleaver/goblin_cleaver.tres"),
	preload("res://data/weapons/scrap_bow/scrap_bow.tres"),
	preload("res://data/weapons/notched_cleaver/notched_cleaver.tres"),
	preload("res://data/weapons/warcleaver/warcleaver.tres"),
	preload("res://data/weapons/rusted_sword/rusted_sword.tres"),
	preload("res://data/weapons/bone_bow/bone_bow.tres"),
	preload("res://data/weapons/grave_blade/grave_blade.tres"),
	preload("res://data/weapons/bone_halberd/bone_halberd.tres"),
	preload("res://data/weapons/orc_hatchet/orc_hatchet.tres"), preload("res://data/weapons/orc_waraxe/orc_waraxe.tres"),
	preload("res://data/weapons/orc_greataxe/orc_greataxe.tres"), preload("res://data/weapons/troll_club/troll_club.tres"),
	preload("res://data/weapons/troll_maul/troll_maul.tres"), preload("res://data/weapons/troll_treetrunk/troll_treetrunk.tres"),
	preload("res://data/weapons/demon_cinderblade/demon_cinderblade.tres"), preload("res://data/weapons/demon_hellblade/demon_hellblade.tres"),
	preload("res://data/weapons/demon_glaive/demon_glaive.tres"), preload("res://data/weapons/drake_fang/drake_fang.tres"),
	preload("res://data/weapons/drake_saber/drake_saber.tres"), preload("res://data/weapons/drake_wyrmspear/drake_wyrmspear.tres"),
	preload("res://data/weapons/orc_hornbow/orc_hornbow.tres"), preload("res://data/weapons/troll_stakebow/troll_stakebow.tres"),
	preload("res://data/weapons/demon_hellbow/demon_hellbow.tres"), preload("res://data/weapons/drake_recurve/drake_recurve.tres")]

## Standing still, attacking on a fixed interval (defense practice), or the
## full AI (the Brigand).
enum DummyType { STANDING, INTERVAL, FULL_AI }
const DUMMY_TYPE_NAMES := ["Standing", "Attacks every 2 s", "Full AI (Brigand)"]
## Ticks between the interval dummy's attacks.
const INTERVAL_TICKS := 120

var sim: CombatSim
var view: ArenaView
var bindings := InputBindings.new()
var touch: TouchControls
var menu: TrainingMenu

# Training options, set from the menu.
var dummy_type := DummyType.STANDING
var dummy_rank := FighterStats.Rank.NORMAL
## Indexes into RACES and UNITS.
var dummy_race := 0
var dummy_unit := 0
## 0 a plain Fighter; 1 to 4 the race's named Fighter of that place in its roster
## (RaceFighters), when the unit is Fighter.
var dummy_fighter := 0
## The dummy's level (soldiers' damage and everyone's Health grow with it).
var dummy_level := 1
## What the dummy drops when it dies (DROP_NAMES): nothing, what its unit type
## drops, or a mini-boss's burst of coins and potions.
var dummy_drops := DropMode.OFF
## 0 = the unit's own weapon, then an index into SOLDIER_WEAPONS plus 1.
var dummy_weapon := 0
var infinite_stamina := false
var infinite_specials := false
## The Super gauge: empty or full at the start of each round (both
## fighters), or infinite (the player only).
enum SuperMode { EMPTY, FULL, INFINITE }
const SUPER_MODE_NAMES := ["Empty at start", "Full at start", "Infinite"]
var super_mode := SuperMode.FULL
## The player's loadout, chosen in the Character tab or the Presets tab.
## Starts as the default preset; applied at every reset. Empty entries mean
## nothing in that slot (no weapon = Fists).
var loadout_weapon: WeaponData
var loadout_off_hand: WeaponData
var loadout_armor: Array[ArmorData] = []
var loadout_specials: Array[ActionData] = []
var loadout_supers: Array[ActionData] = []
## The 4 combat stats, then Carry Weight and Health, in that order (Precision is the `dexterity` key).
const STAT_NAMES := ["Strength", "Intelligence", "Precision", "Spirit", "Carry Weight", "Health"]
const STAT_KEYS := [&"strength", &"intelligence", &"dexterity", &"spirit",
	&"carry_weight", &"vitality"]
var loadout_stats: Array[int] = []
var loadout_level := 1
## The preset's learned Skills, kept for the HUD and menu (not equipped).
var loadout_learned: FighterStats
## When on, the game only advances one frame per "Step one frame" press.
var frame_by_frame := false


func _init() -> void:
	load_preset(DEFAULT_PRESET)


func _ready() -> void:
	SoundPlayer.music(&"training")
	# The sim counts frames in physics ticks.
	Engine.physics_ticks_per_second = CombatSim.TICKS_PER_SECOND
	_fit_screen()
	get_tree().root.size_changed.connect(_fit_screen)
	bindings.load_saved()
	view = ArenaView.new()
	view.light_scene(ArenaView.ARENA_AMBIENT)
	view.bindings = bindings
	add_child(view)
	touch = TouchControls.new()
	touch.bindings = bindings
	touch.menu_pressed.connect(func(): menu.open())
	add_child(touch)
	menu = TrainingMenu.new()
	menu.room = self
	add_child(menu)
	reset()


func reset() -> void:
	# A new seed each match: the AI plays differently, but the match itself
	# stays deterministic.
	var config := CONFIG
	if dummy_drops == DropMode.OFF:
		config = CONFIG.duplicate()
		config.loot = null
	sim = CombatSim.new(config, randi())
	var player: FighterStats = PLAYER.duplicate()
	apply_loadout(player)
	sim.add_fighter(player, Vector2i(-120, 0), 0)
	var base: FighterStats = BRIGAND if dummy_type == DummyType.FULL_AI else DUMMY
	var opponent: FighterStats = base.with_race(RACES[dummy_race], UNITS[dummy_unit]).equipped_as_soldier()
	var named := RaceFighters.of_race(RACES[dummy_race].id)
	if dummy_unit == 0 and dummy_fighter > 0 and dummy_fighter <= named.size():
		opponent = RaceFighters.build(named[dummy_fighter - 1], dummy_level, base, RACES[dummy_race], UNITS[0])
	opponent.level = dummy_level
	if UNITS[dummy_unit] and UNITS[dummy_unit].category == UnitData.Category.BOSS:
		opponent.team = BOSS_TEAM
	if dummy_weapon > 0:
		opponent.weapon = SOLDIER_WEAPONS[dummy_weapon - 1]
		opponent.off_hand = null
	if dummy_type != DummyType.FULL_AI:
		opponent.ai_attack_interval = INTERVAL_TICKS if dummy_type == DummyType.INTERVAL else 0
	if dummy_drops == DropMode.MINI_BOSS:
		opponent.drop_coins = MINI_BOSS_COINS
		opponent.coin_value = MINI_BOSS_COIN_VALUE
		opponent.drop_potions = MINI_BOSS_POTIONS
	sim.add_fighter(opponent, Vector2i(80, 0), 4)
	apply_options()
	fill_super_gauges()
	view.sim = sim
	touch.sim = sim
	view.clear_popups()


## A boss dummy's call for soldiers (a `summon` event): they come in on its
## side, around it, of the dummy's race and its level less the boss's bonus.
func _call_reinforcements() -> void:
	reinforce(sim)


## Every `summon` event of `sim` this tick: the soldiers come in on the summoner's side.
static func reinforce(sim: CombatSim) -> void:
	for e in sim.events:
		if e.type != "summon":
			continue
		var boss := sim.fighters[e.fighter]
		var spots := [Vector2i(0, -260), Vector2i(240, 140), Vector2i(-240, 140), Vector2i(0, 260)]
		for k in e.count:
			var stats := DungeonRunner.soldier_stats(boss.stats.race, e.unit, maxi(1, boss.stats.level - 3), k)
			stats.team = BOSS_TEAM
			stats.refill_on_ko = true
			var at: Vector2i = boss.pos / CombatSim.UNITS_PER_PX + spots[(k + sim.tick) % spots.size()]
			if e.has("at"):
				at = e.at + Vector2i(k * 48, 0)
			sim.add_fighter(stats, at, 0)


func _fit_screen() -> void:
	TouchControls.fit_screen(get_tree().root)


## Puts the chosen loadout on the player's (duplicated) stats.
func apply_loadout(player: FighterStats) -> void:
	player.weapon = loadout_weapon
	player.off_hand = loadout_off_hand
	player.helm = loadout_armor[ArmorData.Slot.HELM]
	player.gloves = loadout_armor[ArmorData.Slot.GLOVES]
	player.chest = loadout_armor[ArmorData.Slot.CHEST]
	player.pants = loadout_armor[ArmorData.Slot.PANTS]
	player.specials = loadout_specials.duplicate()
	player.supers = loadout_supers.duplicate()
	for k in STAT_KEYS.size():
		player.set(STAT_KEYS[k], loadout_stats[k])
	player.level = loadout_level
	if loadout_learned:
		player.learned_specials = loadout_learned.learned_specials.duplicate()
		player.learned_supers = loadout_learned.learned_supers.duplicate()


## Takes a preset's weapons, armor, stats and Skills as the loadout (applied
## at the next reset).
func load_preset(p: FighterStats) -> void:
	loadout_weapon = WeaponPicks.baked(p.weapon, p.ender_pick, p.unique_pick)
	loadout_off_hand = p.off_hand
	loadout_armor = [p.helm, p.gloves, p.chest, p.pants]
	loadout_specials = _padded(p.specials, 3)
	loadout_supers = _padded(p.supers, 2)
	loadout_stats.clear()
	for key in STAT_KEYS:
		loadout_stats.append(int(p.get(key)))
	loadout_level = p.level
	loadout_learned = p


static func _padded(actions: Array[ActionData], size: int) -> Array[ActionData]:
	var out: Array[ActionData] = actions.duplicate()
	out.resize(size)
	return out


## Applies the options that don't need a reset.
func apply_options() -> void:
	var player := sim.fighters[0].stats
	player.infinite_stamina = infinite_stamina
	player.infinite_specials = infinite_specials
	player.infinite_super = super_mode == SuperMode.INFINITE
	sim.fighters[1].stats.rank = dummy_rank
	view.frame_by_frame = frame_by_frame


## Sets both fighters' Super gauge for the chosen mode: full (also for
## Infinite) or empty.
func fill_super_gauges() -> void:
	for f in sim.fighters:
		f.super_milli = 0 if super_mode == SuperMode.EMPTY else sim.super_max_milli(f)


func _physics_process(_delta: float) -> void:
	var state := bindings.poll()
	if state.reset.pressed:
		reset()
		return
	if frame_by_frame and not state.step_frame.pressed:
		return
	var inputs: Array[SimInput] = [bindings.sim_input(state)]
	sim.step(inputs)
	_call_reinforcements()
	view.on_step(sim.events)
