class_name CutData
extends Resource
## One cut: a class play style stamped on a piece of class armor (docs/content/gear-cuts-spec.md). It adds two
## lines (a main one and a small one, see GearCuts) and, at 2 and 4 pieces of the cut worn, a set bonus. Written by
## tools/gen_cuts.py into data/loot/cut_table.tres.

@export var id: StringName
@export var archetype: StringName
@export var display_name := ""
## The line names (GearCuts.LINES): the main line at the table's full-set percent, the small one at half of it.
@export var main_line: StringName
@export var small_line: StringName
## The cut the class's armor carries in its data files (and in a chest when none is worn).
@export var is_default := false
## The set bonus at 2 pieces: a line and a percent (`bonus_two_line`, `bonus_two_percent`), or a rule
## (`bonus_two_rule` with `bonus_two_values`); the sentence on the card, {0} {1} take the values.
@export var bonus_two_line: StringName = &""
@export var bonus_two_percent := 0
@export var bonus_two_rule: StringName = &""
@export var bonus_two_values: Array[int] = []
@export var bonus_two_text := ""
## The set bonus at 4 pieces: a rule, its values and its sentence. Empty rule = none built yet.
@export var bonus_four_rule: StringName = &""
@export var bonus_four_values: Array[int] = []
@export var bonus_four_text := ""


static func fill(text: String, values: Array[int]) -> String:
	var out := text
	for i in values.size():
		out = out.replace("{%d}" % i, str(values[i]))
	return out


func two_text() -> String:
	if bonus_two_text == "":
		return ""
	if bonus_two_line != &"":
		return bonus_two_text.replace("{0}", str(bonus_two_percent))
	return fill(bonus_two_text, bonus_two_values)


func four_text() -> String:
	return fill(bonus_four_text, bonus_four_values) if bonus_four_text != "" else ""
