extends SceneTree
## Writes data/super_modifiers.json: the 6 modifiers of every Super in the
## Training Room catalog (skill rework 2, step 2b, docs/design/skill-rework.md
## section 10; numbers Proposed). Each Super gets the 6 kinds that suit its
## shape, picked in a fixed order from a shared list: its class unique first
## (Aftershock for Strength, Mark for Dexterity, Mending for Spirit), then the
## shape ones. The first 3 come with the Super, the other 3 unlock through its
## own quests (use it, kill with it, land it on a boss). Run with:
##   godot --headless --path . --script res://tools/gen_super_modifiers.gd

const CATALOG := "res://data/training_catalog.tres"
const OUT := "res://data/super_modifiers.json"
## Hand-written names and sentences (Super file -> modifier id -> {name, text}):
## they replace the generator's shared ones. Every Super has its own names; a
## name without a "text" keeps the shared sentence (which already names the Super).
const NAMES := "res://data/super_modifier_names.json"
const COUNT := 6
## Supers whose modifiers stay as the file has them: their sources changed after the list was
## written (the Skill look pass moved Shadow Dance's, Harvest of Souls' and Eye of the Storm's
## element, and Grasping Dead became a shot), and the new kinds change gameplay, so they wait for
## a decision (docs/todo.md). A rerun keeps the stored list (2026-11-13, generator drift).
const KEEP_STORED := [
	"res://data/supers/shadow_dance.tres",
	"res://data/supers/harvest_of_souls.tres",
	"res://data/supers/eye_of_the_storm.tres",
	"res://data/supers/trophies/grave_circle_skill.tres",
]
## The quests of the locked modifiers (section 11's pace: about 10, 20 and
## 30 minutes of using that Super).
const UNLOCKS := [
	{"key": "super_use", "count": 5, "text": "Use it %d times"},
	{"key": "super_kill", "count": 15, "text": "Defeat %d enemies with it"},
	{"key": "super_boss", "count": 1, "text": "Land it on a boss"},
]
## The status a "status" modifier adds, by element.
const ELEMENT_STATUS := {
	&"fire": ["burning", "Searing", "sets who it hits Burning"],
	&"nature": ["poisoned", "Venomous", "Poisons who it hits"],
	&"slash": ["bleeding", "Rending", "makes who it hits Bleed"],
	&"pierce": ["bleeding", "Piercing", "makes who it hits Bleed"],
	&"ice": ["slowed", "Frostbite", "Slows who it hits"],
	&"arcane": ["slowed", "Weighing", "Slows who it hits"],
	&"holy": ["rooted", "Binding", "Roots who it hits"],
	&"sacred": ["rooted", "Binding", "Roots who it hits"],
	&"lightning": ["staggered", "Shocking", "Staggers who it hits"],
	&"ki": ["staggered", "Jarring", "Staggers who it hits"],
	&"blunt": ["staggered", "Jarring", "Staggers who it hits"],
}


func _init() -> void:
	var catalog: TrainingCatalog = load(CATALOG)
	var out := {}
	var names := {}
	if FileAccess.file_exists(NAMES):
		names = JSON.parse_string(FileAccess.get_file_as_string(NAMES))
	var stored := {}
	if FileAccess.file_exists(OUT):
		stored = JSON.parse_string(FileAccess.get_file_as_string(OUT))
	var renamed := 0
	for a in catalog.supers:
		if a == null:
			continue
		var list := modifiers(a)
		var own: Dictionary = names.get(a.resource_path, {})
		for m in list:
			if own.has(m.id):
				m.name = own[m.id].name
				m.text = own[m.id].get("text", m.text)
				renamed += 1
		out[a.resource_path] = _ints(stored[a.resource_path]) if a.resource_path in KEEP_STORED and stored.has(a.resource_path) else list
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "\t", false) + "\n")
	f.close()
	print("Wrote %d Supers' modifiers to %s (%d hand named)" % [out.size(), OUT, renamed])
	quit()


## JSON reads every number as a float; the whole ones go back to ints so the file is written as it was.
static func _ints(v: Variant) -> Variant:
	if v is float and v == floorf(v):
		return int(v)
	if v is Array:
		return v.map(_ints)
	if v is Dictionary:
		var d := {}
		for k in v:
			d[k] = _ints(v[k])
		return d
	return v


static func modifiers(a: ActionData) -> Array:
	var name := a.display_name
	var hits := not a.no_hitbox
	var shot := a.projectile != null
	var list: Array = []
	# Class uniques first (class identity: only their stat's Supers carry them).
	var uniques := []
	if a.requires_strength > 0:
		uniques.append([a.requires_strength, {"id": "aftershock", "name": "Aftershock",
			"text": "When %s ends, a shockwave bursts around you for 40%% of its damage and staggers." % name, "fx": {"aftershock": 40}}])
	if a.requires_dexterity > 0 and hits:
		uniques.append([a.requires_dexterity, {"id": "mark", "name": "Marking",
			"text": "%s Marks who it hits: the whole party hits them 15%% harder for 5 seconds." % name,
			"fx": {"mark": 15}}])
	if a.requires_spirit > 0:
		uniques.append([a.requires_spirit, {"id": "mend", "name": "Mending",
			"text": "%s heals you as you cast it." % name, "fx": {"mend": 16}}])
	if a.requires_intelligence > 0 and shot and not a.projectile.familiar and a.projectile.speed > 0 \
			and a.projectile.motion == ProjectileData.Motion.STRAIGHT:
		uniques.append([a.requires_intelligence, {"id": "familiar", "name": "Familiar",
			"text": "%s's shot becomes a familiar that hunts the nearest enemy." % name, "fx": {"familiar": true}}])
	uniques.sort_custom(func(x, y): return x[0] > y[0])
	for u in uniques.slice(0, 2):
		list.append(u[1])
	# The shape ones, in order.
	if shot and a.projectile.motion == ProjectileData.Motion.STRAIGHT:
		list.append({"id": "seek", "name": "Seeking", "text": "%s's shots home in on the nearest enemy." % name,
			"fx": {"seek": true}})
	if shot and a.projectile.speed == 0 and a.projectile.max_hits > 1 and a.projectile.burst_radius == 0 \
			and a.projectile.motion == ProjectileData.Motion.STRAIGHT and not a.projectile.familiar:
		list.append({"id": "follow", "name": "Following", "text": "%s's zone follows you instead of staying where it landed." % name,
			"fx": {"follow": true}})
	if shot and a.projectile.speed > 0 and not a.projectile.familiar and a.projectile.burst_radius == 0 \
			and a.projectile.motion == ProjectileData.Motion.STRAIGHT:
		list.append({"id": "wave", "name": "Twin wave", "text": "%s is cast again right after, for 60%% of the damage." % name,
			"fx": {"wave": true}})
	if a.area_radius > 0 or a.half_width > 0 or shot:
		list.append({"id": "wide", "name": "Sweeping", "text": "%s covers 30%% more ground." % name, "fx": {"span": 30}})
	if hits and a.hit_status == null:
		var st: Array = ELEMENT_STATUS.get(SkillIcons.element(a), ELEMENT_STATUS[&"blunt"])
		list.append({"id": "status", "name": st[1], "text": "%s %s." % [name, st[2]], "fx": {"set_status": st[0]}})
	if shot or a.hit_status != null:
		list.append({"id": "linger", "name": "Lingering", "text": "%s's shots and what it inflicts last 50%% longer." % name,
			"fx": {"duration": 50, "status": 50}})
	if shot or a.reach > 0 or a.move_distance > 0:
		list.append({"id": "far", "name": "Far-reaching", "text": "%s reaches 30%% farther." % name, "fx": {"range": 30}})
	if hits and a.push_distance > 4:
		list.append({"id": "pull", "name": "Drawing", "text": "%s pulls enemies in instead of knocking them away." % name,
			"fx": {"pull": true}})
	if hits and a.hitstun > 0:
		list.append({"id": "stun", "name": "Stunning", "text": "Who %s hits is stunned 10 frames longer." % name,
			"fx": {"hitstun": 10}})
	list.append({"id": "swift", "name": "Swift", "text": "%s starts and recovers faster." % name,
		"fx": {"startup": -maxi(2, a.startup / 4), "recovery": -maxi(3, a.recovery / 5)}})
	if not a.cancels_anything:
		list.append({"id": "guard", "name": "Guarded", "text": "You are invulnerable 12 frames longer in %s." % name,
			"fx": {"invuln": 12}})
	if hits and a.push_distance > 0:
		list.append({"id": "knock", "name": "Crushing", "text": "%s knocks enemies 60%% farther." % name, "fx": {"knock": 60}})
	if a.self_buff != null or a.contact_buff != null:
		list.append({"id": "enduring", "name": "Enduring", "text": "%s's buff lasts twice as long." % name,
			"fx": {"buff": 100}})
	if hits:
		list.append({"id": "brutal", "name": "Brutal", "text": "%s deals 20%% more damage." % name, "fx": {"damage": 20}})
	# A buff's own (after every other kind, so the Supers that hit keep theirs).
	var buff: BuffData = a.self_buff if a.self_buff != null else a.contact_buff
	if buff != null and not buff.is_form():
		list.append({"id": "empowered", "name": "Empowered", "text": "%s's buff is 50%% stronger." % name,
			"fx": {"buff_power": 50}})
		list.append({"id": "restoring", "name": "Restoring", "text": "%s refills half your Stamina and Mana as it starts." % name,
			"fx": {"refill": 50}})
		list.append({"id": "unshaken", "name": "Unshaken", "text": "While %s's buff lasts, you have one more level of poise." % name,
			"fx": {"buff_poise": 1}})
	if list.size() < COUNT and a.active > 1:
		list.append({"id": "lasting", "name": "Lasting", "text": "%s stays up 40%% longer." % name, "fx": {"lasting": 40}})
	list = list.slice(0, COUNT)
	for i in list.size():
		if i >= COUNT - UNLOCKS.size():
			var u: Dictionary = UNLOCKS[i - (COUNT - UNLOCKS.size())]
			list[i]["unlock"] = {"key": u.key, "count": u.count, "text": u.text % u.count if "%d" in u.text else u.text}
	return list
