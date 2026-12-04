class_name GearCuts
extends RefCounted
## What the cuts of the worn armor add up to (docs/content/gear-cuts-spec.md). A piece's cut (ArmorData.cut) gives
## two lines: its main line at the table's full-set percent for the piece's tier, its small line at half of that,
## each times the slot's share and the piece's upgrade level. Lines are in hundredths of a percent. A cut worn on
## two or four pieces (any tier, uniques too) adds its set bonus. Integer math, the same for every fighter; a fighter
## with no cut armor gets nothing.

const TABLE: CutTable = preload("res://data/loot/cut_table.tres")

const DAMAGE := &"damage"
const HEALING := &"healing"
const GUARD := &"guard"
const THREAT := &"threat"
const HEALTH := &"health"
const MANA := &"mana"
const HASTE := &"haste"
const CONTROL := &"control"
const SUMMONS := &"summons"
const LINES: Array[StringName] = [DAMAGE, HEALING, GUARD, THREAT, HEALTH, MANA, HASTE, CONTROL, SUMMONS]

## 100% in hundredths of a percent.
const FULL := 10000


## The cut of `piece` (an ArmorData), or null.
static func cut_of(piece) -> CutData:
	if piece == null or not "cut" in piece:
		return null
	return TABLE.of(piece.cut)


## `piece`'s main line in hundredths of a percent (0 for a piece with no cut or no tier).
static func main_hundredths(piece) -> int:
	if cut_of(piece) == null or piece.tier < 1:
		return 0
	var tiers := TABLE.full_set_percent_by_tier
	var full := tiers[mini(piece.tier, tiers.size()) - 1]
	var share: int = TABLE.slot_share[clampi(int(piece.slot), 0, TABLE.slot_share.size() - 1)]
	return full * 100 * share / 100 * GearLevels.percent(piece) / 100


## `piece`'s small line in hundredths of a percent.
static func small_hundredths(piece) -> int:
	if cut_of(piece) == null or piece.tier < 1:
		return 0
	var tiers := TABLE.full_set_percent_by_tier
	var full := tiers[mini(piece.tier, tiers.size()) - 1]
	var share: int = TABLE.slot_share[clampi(int(piece.slot), 0, TABLE.slot_share.size() - 1)]
	return full * 100 * share / 100 * TABLE.small_line_percent / 100 * GearLevels.percent(piece) / 100


## What `piece` alone adds to `line`.
static func piece_line(piece, line: StringName) -> int:
	var c := cut_of(piece)
	if c == null:
		return 0
	var total := 0
	if c.main_line == line:
		total += main_hundredths(piece)
	if c.small_line == line:
		total += small_hundredths(piece)
	return total


## How many of `pieces` (ArmorData, nulls skipped) carry cut `id`.
static func count(pieces: Array, id: StringName) -> int:
	var n := 0
	for p in pieces:
		if p != null and p.cut == id:
			n += 1
	return n


## The cuts worn on at least `need` pieces.
static func cuts_with(pieces: Array, need: int) -> Array[CutData]:
	var out: Array[CutData] = []
	var seen := {}
	for p in pieces:
		var c := cut_of(p)
		if c == null or seen.has(c.id):
			continue
		seen[c.id] = true
		if count(pieces, c.id) >= need:
			out.append(c)
	return out


## The total of `line` over `pieces`, in hundredths of a percent: every piece's lines plus the 2-piece bonuses that
## are lines.
static func line_total(pieces: Array, line: StringName) -> int:
	var total := 0
	var any := false
	for p in pieces:
		if p != null and p.cut != &"":
			any = true
			total += piece_line(p, line)
	if not any:
		return 0
	for c in cuts_with(pieces, 2):
		if c.bonus_two_line == line:
			total += c.bonus_two_percent * 100
	return total


## The value `index` of the set-bonus rule `rule` worn on `pieces` (summed over the cuts whose bonus is on), 0 when
## none is.
static func rule_value(pieces: Array, rule: StringName, index := 0) -> int:
	var total := 0
	for c in cuts_with(pieces, 2):
		if c.bonus_two_rule == rule and index < c.bonus_two_values.size():
			total += c.bonus_two_values[index]
	for c in cuts_with(pieces, 4):
		if c.bonus_four_rule == rule and index < c.bonus_four_values.size():
			total += c.bonus_four_values[index]
	return total


## Whether set-bonus `rule` is on for `pieces`.
static func rule_on(pieces: Array, rule: StringName) -> bool:
	for c in cuts_with(pieces, 2):
		if c.bonus_two_rule == rule:
			return true
	for c in cuts_with(pieces, 4):
		if c.bonus_four_rule == rule:
			return true
	return false


## `value` raised by `hundredths` of a percent.
static func more(value: int, hundredths: int) -> int:
	return value * (FULL + hundredths) / FULL


## `value` lowered by `hundredths` of a percent (never below nothing).
static func less(value: int, hundredths: int) -> int:
	return value * maxi(0, FULL - hundredths) / FULL


## The cut ids of the class `base` (an ArmorData) belongs to: its data cut's archetype (empty for a piece with none).
static func archetype_of(base) -> StringName:
	var c := cut_of(base)
	return c.archetype if c != null else &""


## `wanted` when it is a cut of `base`'s class, else `base`'s own cut (the default one in its data file).
static func valid_cut(base, wanted: StringName) -> StringName:
	var own := cut_of(base)
	if own == null:
		return &""
	var c := TABLE.of(wanted)
	return wanted if c != null and c.archetype == own.archetype else base.cut
