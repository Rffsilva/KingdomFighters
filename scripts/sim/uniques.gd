class_name Uniques
extends RefCounted
## What boss uniques (docs/design/boss-uniques.md) do in the sim. A fighter's
## worn pieces that carry a `unique_id` give effects; `mask_of` is computed
## when the fighter enters the sim, so a fighter without uniques pays nothing.

const TABLE: UniqueTable = preload("res://data/loot/uniques.tres")
## The rules, in bit order of FighterState.unique_mask.
const RALLY := &"rally"
const HEX_SIPHON := &"hex_siphon"
const BOMBARDMENT := &"bombardment"
const RISE_AGAIN := &"rise_again"
const GRASPING_HANDS := &"grasping_hands"
const MIRROR_WALL := &"mirror_wall"
const BLOODRAGE := &"bloodrage"
const RAISE_FALLEN := &"raise_fallen"
const RAM := &"ram"
const WINGS := &"wings"
const EMBER_TRAIL := &"ember_trail"
const WHITEOUT := &"whiteout"
const SKYFALL := &"skyfall"
const LINE_BREAK := &"line_break"
const HOLD_LINE := &"hold_line"
const DRUMBEAT := &"drumbeat"
const BLOOD_BOND := &"blood_bond"
const FEAST := &"feast"
const STORM_ARC := &"storm_arc"
const QUILL_BURN := &"quill_burn"
const VENOM_HEX := &"venom_hex"
const RIME := &"rime"
const COLLECT := &"collect"
const BLACK_VEIL := &"black_veil"
const DIRGE := &"dirge"
const DEATH_KNELL := &"death_knell"
const PLUME := &"plume"
const INK_BURN := &"ink_burn"
const BRAND := &"brand"
const MOLTEN := &"molten"
const VERDICT := &"verdict"
const REFORGE := &"reforge"
const CAIRN := &"cairn"
const REGROWTH := &"regrowth"
const ROCKHIDE := &"rockhide"
const SLICK := &"slick"
const CAVE_IN := &"cave_in"
const HEAT := &"heat"
const ASH_STEP := &"ash_step"
const HOOK := &"hook"
const STAND_GROUND := &"stand_ground"
const PLAGUE := &"plague"
const FREEZE := &"freeze"
const EFFECTS: Array[StringName] = [RALLY, HEX_SIPHON, BOMBARDMENT, RISE_AGAIN, GRASPING_HANDS, MIRROR_WALL, BLOODRAGE, RAISE_FALLEN, RAM, STAND_GROUND, PLAGUE, FREEZE, HEAT, ASH_STEP, HOOK, WINGS, EMBER_TRAIL, WHITEOUT, SKYFALL, STORM_ARC, QUILL_BURN, VENOM_HEX, RIME, COLLECT, BLACK_VEIL, DIRGE, DEATH_KNELL, PLUME, INK_BURN, LINE_BREAK, BRAND, MOLTEN, VERDICT, REFORGE, CAIRN, HOLD_LINE, DRUMBEAT, BLOOD_BOND, FEAST]


static func bit(effect: StringName) -> int:
	return 1 << EFFECTS.find(effect)


## The worn pieces of `stats` that carry a unique, as [UniqueData, level].
static func worn(stats: FighterStats) -> Array:
	var out := []
	var pieces: Array = []
	for a in stats.active_armor():
		pieces.append(a)
	for w in [stats.main_hand(), stats.off_hand]:
		if w:
			pieces.append(w)
	for p in pieces:
		if p.unique_id != &"":
			var u := TABLE.of_id(p.unique_id)
			if u != null:
				out.append([u, int(p.gear_level)])
	return out


static func mask_of(stats: FighterStats) -> int:
	var mask := 0
	for entry in worn(stats):
		mask |= bit(entry[0].effect)
	return mask


## Value `index` of `effect` summed over the worn pieces (0 when none).
static func value(stats: FighterStats, effect: StringName, index: int) -> int:
	var total := 0
	for entry in worn(stats):
		if entry[0].effect == effect:
			total += entry[0].value(index, entry[1])
	return total
