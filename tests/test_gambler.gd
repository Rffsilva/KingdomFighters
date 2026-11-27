extends SceneTree
## Headless tests for the Gambler (docs/design/loot-drops.md, the Gambler, 2026-11-11): her page takes the gold,
## puts a piece of the chosen slot in the Armory, refuses when the gold is short, and the stop opens at level 5.
## Run with: godot --headless --path . --script res://tests/test_gambler.gd

const CHEST_CONFIG: ChestConfig = preload("res://data/loot/chest_config.tres")
const ARCHETYPES: ArchetypeList = preload("res://data/archetypes/all.tres")
const LAYOUT: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")
const ACCOUNT := "user://test_gambler_account.json"

var _failures: PackedStringArray = []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _run() -> void:
	var sheet := CharacterSheet.new()
	sheet.name = "Dice"
	sheet.start_as(ARCHETYPES.archetypes[0])
	sheet.level = 12
	var account := AccountChest.new()
	account.gold = 3000
	AccountStore.save(account, ACCOUNT)
	var page := Gambler.new()
	page.account_path = ACCOUNT
	get_root().add_child(page)
	var changes := [0]
	page.changed.connect(func(): changes[0] += 1)
	page.open(sheet)
	await process_frame
	_check(page.is_open() and page.price() == CHEST_CONFIG.gamble_price(12) and page.price() == 1200, "a level 12 character pays 1200 gold a piece")
	_check(page._tiles.size() == 5 and not page._tiles[0].disabled, "five slots to pick from, open while the gold is enough")
	_check(page._tiles[0].has_focus(), "the first slot is focused when the page opens")
	_check(page.gamble(ChestRoller.Gamble.HELM, 4), "a gamble with enough gold goes through")
	_check(page.account.gold == 1800 and page.account.pieces.size() == 1, "the gold is paid and the piece is in the Armory")
	var won: LootItem = page.account.pieces[0]
	_check(won.item is ArmorData and won.item.slot == ArmorData.Slot.HELM and won.archetype == sheet.archetype, "a helm of the character's own archetype")
	_check(won == page.won and changes[0] == 1 and int(sheet.quest_flags.get("gambles_done", 0)) == 1, "the page shows it, tells the courtyard and counts it")
	var saved := AccountStore.load_saved(ACCOUNT)
	_check(saved.gold == 1800 and saved.pieces.size() == 1, "the account is saved at once")
	await process_frame
	_check(page._tiles[ChestRoller.Gamble.HELM].has_focus(), "the focus stays on the slot just bought")
	_check(page.gamble(ChestRoller.Gamble.MAIN_HAND, 9) and page.account.gold == 600, "a second piece")
	_check(not page.gamble(ChestRoller.Gamble.PANTS, 2) and page.account.gold == 600 and page.account.pieces.size() == 2, "no gold, no piece")
	await process_frame
	_check(page._tiles[0].disabled, "the slots close when the gold is short")
	var closed := [0]
	page.closed.connect(func(): closed[0] += 1)
	page.close()
	_check(not page.is_open() and closed[0] == 1, "Close leaves the page")
	page.queue_free()
	# The stop.
	var low := CharacterSheet.new()
	low.start_as(ARCHETYPES.archetypes[0])
	low.level = 4
	_check(not StopReveal.is_open(&"gambler", low), "the Gambler is closed below level 5")
	low.level = 5
	_check(StopReveal.is_open(&"gambler", low), "and open from level 5")
	_check(LAYOUT.spots().any(func(s): return s.id == &"gambler"), "she is a courtyard stop")
	_check(QuestGuide.NAMES.has(&"gambler") and NpcMotion.DEFS.has(&"gambler") and NpcMotion.LOOKS.has(&"gambler"), "the guide names her and she has an idle of her own")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ACCOUNT))
	if _failures.is_empty():
		print("test_gambler: all passed")
		quit(0)
	else:
		for f in _failures:
			print("FAIL: ", f)
		quit(1)
