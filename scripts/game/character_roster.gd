class_name CharacterRoster
extends RefCounted
## The Characters screen's slots: up to SLOTS characters, each saved after
## every level so a character can be levelled up over several visits. On the
## web build user:// lives in the browser's storage.

const SLOTS := 5
const SAVE_PATH := "user://characters.json"

## One entry per slot: a CharacterSheet, or null for an empty slot.
var slots: Array = []
var path := SAVE_PATH
## True for the characters in use: only they wear the chest in use's family color.
var _own_chest := true


## `save_path` "" is the characters in use (SavePaths).
func _init(save_path := "") -> void:
	_own_chest = save_path == ""
	path = SavePaths.characters_or(save_path)
	slots.resize(SLOTS)


func load_saved() -> void:
	slots.fill(null)
	if not FileAccess.file_exists(path):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		return
	var saved: Array = data.get("slots", [])
	for i in mini(saved.size(), SLOTS):
		if saved[i] is Dictionary and CharacterSheet.is_current(saved[i]):
			slots[i] = CharacterSheet.from_dict(saved[i])
	_take_retired_gold()
	stamp_family()


## Retired pieces (RetiredGear) a character's save held were turned into gold: the account takes it in once and
## the characters are saved without them.
func _take_retired_gold() -> void:
	var gold := 0
	var count := 0
	for c in slots:
		if c and c.retired_count > 0:
			gold += c.retired_gold
			count += c.retired_count
			c.retired_gold = 0
			c.retired_count = 0
	if count == 0:
		return
	RetiredGear.note(count, gold)
	if _own_chest:
		var chest := AccountStore.load_saved()
		chest.gold += gold
		AccountStore.save(chest)
	save()


## Every character wears the account's family color (the chest's, FamilyColor): view data on the sheet.
func stamp_family() -> void:
	if not _own_chest:
		return
	var hex := FamilyColor.saved_hex()
	for c in slots:
		if c:
			c.family_color = hex
			c.appearance.family = FamilyColor.parse(hex)


func save() -> void:
	var before := _saved_slots()
	var out := []
	for i in slots.size():
		var c: CharacterSheet = slots[i]
		if c:
			var old: Variant = before[i] if i < before.size() else null
			c.saved_at = VaultMerge.stamp_for(old if old is Dictionary else {}, VaultMerge.fingerprint(c.to_dict()), VaultMerge.fingerprint)
		out.append(c.to_dict() if c else null)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"slots": out}, "\t"))


## The slots as the file holds them now, to see which characters changed.
func _saved_slots() -> Array:
	if not FileAccess.file_exists(path):
		return []
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data.get("slots", []) if data is Dictionary and data.get("slots", []) is Array else []


## The saved characters as fighters for the Training Room and the Duel Pit (see
## CharacterSheet.to_preset), slot order, empty slots skipped.
static func playable(presets: Array[FighterStats], base: FighterStats = null, save_path := "") -> Array[FighterStats]:
	var roster := CharacterRoster.new(save_path)
	roster.load_saved()
	var out: Array[FighterStats] = []
	for c in roster.slots:
		if c:
			out.append(c.to_preset(presets, base))
	return out
