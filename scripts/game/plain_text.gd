class_name PlainText
extends RefCounted
## One plain sentence for a Skill or a piece of gear (2026-11-02, docs/design/guidance.md),
## built from its data, to open a card before the numbers: "Hits everything
## around you and leaves the target Burning. Cooldown 12 s." It reads the
## resource and never a hand written line, so a retuned Skill stays true and
## every new one has a sentence; tests/test_guidance.gd checks that none is empty.

const STAT_NAMES := {&"strength": "Strength", &"intelligence": "Intelligence", &"dexterity": "Precision",
	&"spirit": "Spirit"}
const SLOT_WORDS := ["helm", "gloves", "chest piece", "pants"]


## What a Skill does and what it costs, in one or two short sentences.
static func skill(a: ActionData) -> String:
	if a == null:
		return ""
	var text := _skill_does(a)
	var status := a.hit_status.display_name if a.hit_status != null else ""
	if status != "" and (a.damage > 0 or a.damage_percent > 0 or a.projectile != null):
		text += " and leaves the target %s" % status
	text += "."
	var cost := _skill_cost(a)
	if cost != "":
		text += " " + cost + "."
	return text


static func _skill_does(a: ActionData) -> String:
	var p := a.projectile
	if a.heal > 0 or (p != null and p.heal_pulse > 0):
		if p != null and p.heal_pulse > 0:
			return "Leaves a healing zone on the ground"
		return "Heals you and the allies near you" if a.heal_radius > 0 else "Heals you"
	if a.summon_unit != &"" and a.summon_count > 0:
		return "Calls %d helpers to fight beside you" % a.summon_count
	if p != null:
		if p.familiar:
			return "Sends out a familiar that fights on its own"
		if p.motion == ProjectileData.Motion.ORBIT:
			return "Sets shots circling round you"
		if p.motion == ProjectileData.Motion.SEEK:
			return "Fires shots that hunt the nearest enemy"
		if p.speed == 0:
			return "Calls a strike down in front of you"
		if p.burst_radius > 0:
			return "Throws a shot that bursts on impact"
		return "Fires a shot down the line"
	if a.self_buff != null and a.damage <= 0 and a.damage_percent <= 0:
		return "Gives you %s for a short while" % _with_article(a.self_buff.display_name)
	if a.trail_action != null:
		return "Runs forward and leaves a trail that keeps hurting"
	if a.area_radius > 0:
		return "Hits everything around you"
	if a.move_distance > 0 and a.damage <= 0 and a.damage_percent <= 0:
		return "Moves you quickly"
	if a.damage > 0 or a.damage_percent > 0:
		return "Strikes whatever is close in front of you"
	return "Prepares a defense"


static func _skill_cost(a: ActionData) -> String:
	if a.super_cost > 0:
		return "Costs %d %s of the Super gauge" % [a.super_cost, "bar" if a.super_cost == 1 else "bars"]
	var parts := PackedStringArray()
	if a.cooldown_ticks > 0:
		parts.append("%d s cooldown" % ((a.cooldown_ticks + 59) / 60))
	if a.stamina_cost > 0:
		parts.append("%d Stamina" % a.stamina_cost)
	return "Costs " + " and ".join(parts) if not parts.is_empty() else ""


## "a Rage", "an Aegis": the buff's name with its article.
static func _with_article(word: String) -> String:
	if word == "":
		return "a boost"
	return ("an " if word[0].to_lower() in "aeiou" else "a ") + word


## What a weapon or an armor piece is for, in one sentence.
static func gear(item) -> String:
	if item != null and item.unique_id != &"":
		var u := Uniques.TABLE.of_id(item.unique_id)
		if u != null:
			return u.plain(int(item.gear_level))
	if item is WeaponData:
		return _weapon(item)
	if item is ArmorData:
		return _armor(item)
	return ""


static func _weapon(w: WeaponData) -> String:
	if w.is_off_hand():
		return "Held in the off hand: it gives you the block, and a little more."
	var grip := "two-handed" if w.two_handed else "one-handed"
	var kinds := w.types_text().to_lower().replace(" / ", " and ")
	var text := "A %s %s weapon" % [grip, kinds if kinds != "" else "melee"]
	var stats := PackedStringArray()
	for key in w.required_stats():
		stats.append(STAT_NAMES.get(key, String(key)))
	if not stats.is_empty():
		text += " that grows with " + " and ".join(stats)
	text += "."
	if w.unique != null and w.unique.display_name != "":
		text += " Its Unique attack is %s." % w.unique.display_name
	return text


static func _armor(p: ArmorData) -> String:
	var gives := PackedStringArray()
	if p.defense > 0:
		gives.append("defense")
	if p.barrier > 0:
		gives.append("a Barrier that soaks hits")
	if p.glancing_percent > 0:
		gives.append("Delayed damage, so hits land more slowly")
	if p.health > 0 or p.health_percent > 0:
		gives.append("Health")
	var slot: String = SLOT_WORDS[clampi(p.slot, 0, SLOT_WORDS.size() - 1)]
	var text := "A %s" % slot
	if not gives.is_empty():
		text += " that gives " + " and ".join(gives)
	elif p.weight <= 0:
		text += " that gives no defense of its own"
	if p.weight > 0:
		text += ". It weighs %d, and your carry capacity limits what you can wear" % p.weight
	return text + "."


## `text` (a card whose first line is the name) with `sentence` as the line under
## the name; the card unchanged for an empty sentence.
static func under_name(text: String, sentence: String) -> String:
	if sentence == "":
		return text
	var lines := text.split("\n", true, 1)
	return lines[0] + "\n" + sentence + ("\n" + lines[1] if lines.size() > 1 else "")
