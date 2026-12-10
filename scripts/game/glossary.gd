extends RefCounted
## The Info screen's Glossary tab: the game's mechanics in plain words, as
## BBCode for a RichTextLabel. The numbers come from the game data (SimConfig,
## StatRules, the Fists, the War Hammer, the dodge), so the text stays true
## when they're retuned.

const FISTS_LIGHT: ActionData = preload("res://data/weapons/fists/light.tres")
const FISTS_HEAVY: ActionData = preload("res://data/weapons/fists/heavy.tres")
const SHIELD_BLOCK: ActionData = preload("res://data/weapons/shield_guard/guard.tres")
const KINGDOM_CONFIG: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const BATTLE_CONFIG: BattleConfig = preload("res://data/battles/battle_config.tres")
const CASTLE_CONFIG: CastleConfig = preload("res://data/kingdom/castle_config.tres")
const REALM_CONFIG: RealmConfig = preload("res://data/kingdom/realm_config.tres")
const DODGE: ActionData = preload("res://data/actions/dodge.tres")
const WAR_HAMMER: WeaponData = preload("res://data/weapons/war_hammer/war_hammer.tres")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const BuffIcons := preload("res://scripts/game/buff_icons.gd")
const XP_CONFIG: XpConfig = preload("res://data/xp_config.tres")
const CHEST_CONFIG: ChestConfig = preload("res://data/loot/chest_config.tres")
const RACES_DIR := "res://data/races/"
const UNITS_DIR := "res://data/units/"
## The races in the order the Glossary lists them (the others follow by id).
const RACE_ORDER: Array[StringName] = [&"human", &"goblin", &"skeleton", &"orc", &"troll", &"demon", &"dragonkin"]
## The unit types a soldier can be, weakest first.
const UNIT_ORDER: Array[StringName] = [&"grunt", &"champion", &"elite"]

## Strength in the worked damage example, and the armor defense it hits.
const EXAMPLE_STRENGTH := 40
const EXAMPLE_DEFENSE := 30
## The base damage of the example spell.
const EXAMPLE_SPELL := 40


## The whole Glossary. Section headings are drawn in `heading`.
static func text(config: SimConfig, heading: Color) -> String:
	var r: StatRules = config.stat_rules if config.stat_rules else StatRules.new()
	var parts := PackedStringArray()
	parts.append(_basics(r, heading) + "\n" + _resources(config, r, heading))
	parts.append(_skills(config, heading) + "\n" + _buffs(heading))
	parts.append(_stats(config, r, heading) + "\n" + _power(r, heading) + "\n" + _damage(config, r, heading) + "\n" + _defenses(config, r, heading))
	parts.append(_frame_data(config, heading))
	parts.append(_defending(config, r, heading) + "\n" + _poise(config, heading))
	parts.append(_attributes(heading) + "\n" + _gear_levels(heading))
	parts.append(_kingdom(heading) + "\n" + _dungeons(r, heading) + "\n" + _open_world(heading) + "\n" + _battles(heading) + "\n" + _castle(heading) + "\n" + _realm(heading) + "\n" + _trades(heading))
	parts.append(_races(heading))
	return "\n\n".join(parts)


## The Skills part alone (kinds, types, purposes, upgrades), for the level-up
## screen's Help (BBCode).
static func skills_help(config: SimConfig, heading: Color) -> String:
	return _skills(config, heading)


## Every part the "?" buttons can open (`topic`), with the title the popup shows.
const TOPICS := {
	&"basics": "The basics",
	&"resources": "Resources",
	&"skills": "Skills",
	&"buffs": "Buffs",
	&"stats": "Stats",
	&"power": "Power",
	&"damage": "Damage",
	&"defenses": "Defenses",
	&"frame_data": "Frame data",
	&"defending": "Blocking and dodging",
	&"poise": "Poise",
	&"attributes": "Attributes",
	&"gear_levels": "Upgrade levels",
	&"kingdom": "The Kingdom",
	&"dungeons": "Dungeons",
	&"open_world": "The Open World",
	&"battles": "Battles",
	&"castle": "The castle",
	&"realm": "The realm",
	&"trades": "Trades",
	&"races": "Races",
}


## One part of the Glossary by its id in `TOPICS` (BBCode, "" for an unknown id): the
## text a "?" next to a tile, a card or a menu title opens (`HelpPopup`).
static func topic(id: StringName, config: SimConfig, heading: Color) -> String:
	var r: StatRules = config.stat_rules if config.stat_rules else StatRules.new()
	match id:
		&"basics": return _basics(r, heading)
		&"resources": return _resources(config, r, heading)
		&"skills": return _skills(config, heading)
		&"buffs": return _buffs(heading)
		&"stats": return _stats(config, r, heading)
		&"power": return _power(r, heading)
		&"damage": return _damage(config, r, heading)
		&"defenses": return _defenses(config, r, heading)
		&"frame_data": return _frame_data(config, heading)
		&"defending": return _defending(config, r, heading)
		&"poise": return _poise(config, heading)
		&"attributes": return _attributes(heading)
		&"gear_levels": return _gear_levels(heading)
		&"kingdom": return _kingdom(heading)
		&"dungeons": return _dungeons(r, heading)
		&"open_world": return _open_world(heading)
		&"battles": return _battles(heading)
		&"castle": return _castle(heading)
		&"realm": return _realm(heading)
		&"trades": return _trades(heading)
		&"races": return _races(heading)
	return ""


## One part as blocks for the picture view (`GlossaryView`, polish round 7): the part's own BBCode
## (`topic`), cut where it already breaks, never reworded. Each block is {kind, title, text}:
## &"heading" (a section or sub heading, `title`), &"summary" (the one-line summary, `text`),
## &"entry" (a term in bold and what it means: `title`, `text`), &"para" (`text`), &"table"
## (a table, `text` is its BBCode; the Buffs and Attributes parts' tables are &"buff_rows" and
## &"attribute_rows", drawn as picture rows from the data) and, in the Open World under its summary, &"lands" (the lands strip, from
## `WorldRun.REGIONS`). Bulleted and indented lines join the block above them.
static func blocks(id: StringName, config: SimConfig, heading: Color) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var entry_re := RegEx.create_from_string("^\\[b\\]([^\\[]+)\\[/b\\](.*)$")
	var heading_re := RegEx.create_from_string("^\\[font_size=\\d+\\]\\[color=#\\w+\\]\\[b\\](.+)\\[/b\\]\\[/color\\]\\[/font_size\\]$")
	var open := false
	for line in topic(id, config, heading).split("\n"):
		if line.strip_edges() == "":
			open = false
			continue
		var h := heading_re.search(line)
		if h != null:
			out.append({"kind": &"heading", "title": h.get_string(1), "text": ""})
			open = false
			continue
		if line.begins_with("[i]") and line.ends_with("[/i]") and not out.is_empty() and out[-1].kind == &"heading":
			out.append({"kind": &"summary", "title": "", "text": line.trim_prefix("[i]").trim_suffix("[/i]")})
			continue
		if line.begins_with("[table"):
			# The Buffs and Attributes tables are drawn as picture rows from the data (to-do sweep, 2026-11-12).
			var rows: StringName = {&"buffs": &"buff_rows", &"attributes": &"attribute_rows"}.get(id, &"table")
			out.append({"kind": rows, "title": "", "text": line})
			open = false
			continue
		if line.begins_with("    ") and not out.is_empty() and out[-1].kind in [&"entry", &"para"]:
			out[-1].text += "\n" + line
			continue
		var e := entry_re.search(line)
		if e != null:
			var rest := e.get_string(2)
			if rest.begins_with(":"):
				out.append({"kind": &"entry", "title": e.get_string(1), "text": rest.substr(1).strip_edges()})
				open = false
				continue
			if rest == "" or rest.begins_with(" (") or rest.begins_with("  "):
				# "[b]Name[/b] (Archetype): bio" keeps its bracket; "[b]Name[/b]  chips" and a lone
				# "[b]Goblin Fighters[/b]" take the next plain line, or stand as a heading.
				out.append({"kind": &"entry", "title": e.get_string(1), "text": rest.strip_edges()})
				open = not rest.begins_with(" (")
				continue
		if open and not out.is_empty() and out[-1].kind == &"entry":
			out[-1].text = (out[-1].text + "\n" + line).strip_edges()
			open = false
			continue
		out.append({"kind": &"para", "title": "", "text": line})
		open = false
	# A term defined inside another's sentence ("... [b]Whiff[/b]: ...") gets an entry of its own.
	var inner := RegEx.create_from_string("\\. \\[b\\]([^\\[]+)\\[/b\\]: ")
	var split: Array[Dictionary] = []
	for b in out:
		if b.kind == &"entry" and b.text == "":
			b.kind = &"heading"
		while b.kind == &"entry":
			var m := inner.search(b.text)
			if m == null:
				break
			split.append({"kind": &"entry", "title": b.title, "text": b.text.left(m.get_start() + 1)})
			b = {"kind": &"entry", "title": m.get_string(1), "text": b.text.substr(m.get_end())}
		split.append(b)
	out = split
	if id == &"open_world":
		# The lands as pictures, first thing under the summary.
		var at := 0
		while at < out.size() and out[at].kind in [&"heading", &"summary"]:
			at += 1
		out.insert(at, {"kind": &"lands", "title": "The lands", "text": ""})
	return out


## Puts each "{s:<status id>}" token's icon in the text: the status glyph
## tinted with its look's glow (EffectLooks.status_types).
static func _status_icons(text: String) -> String:
	var re := RegEx.create_from_string("\\{s:(\\w+)\\}")
	for m in re.search_all(text):
		var id := StringName(m.get_string(1))
		var glow: Color = STYLE.aura_colors(SkillIcons.LOOKS.status_type(id))[1]
		text = text.replace(m.get_string(), "[img=18 color=#%s]%sstatus/%s.png[/img] " % [glow.lightened(0.2).to_html(false),
			SkillIcons.GLYPH_DIR.trim_suffix("skills/"), id])
	return text


## A section's big heading and its one-sentence summary.
static func _section(title: String, heading: Color, summary: String) -> String:
	return "[font_size=21][color=#%s][b]%s[/b][/color][/font_size]\n[i]%s[/i]\n" % [heading.to_html(false), title, summary]


## A smaller heading for a part of a section.
static func _part(title: String, heading: Color) -> String:
	return "\n[font_size=17][color=#%s][b]%s[/b][/color][/font_size]\n" % [heading.to_html(false), title]


## A number in thousandths, written plainly: 125 -> "0.125", 5500 -> "5.5",
## 24000 -> "24".
static func _milli(v: int) -> String:
	return _num(v / 1000.0, 3)


## `v` with up to `decimals` decimals and no trailing ".0".
static func _num(v: float, decimals: int) -> String:
	var t := String.num(v, decimals)
	return t.left(-2) if t.ends_with(".0") else t


## Frame advantage written with its sign: +2, -3, 0.
static func _signed(v: int) -> String:
	return "+%d" % v if v > 0 else str(v)


## Frames left for the attacker after a hit on the first active frame:
## the rest of the AF and all of the RF.
static func _frames_after_contact(a: ActionData) -> int:
	return a.active - 1 + a.recovery


static func _sf_af_rf(a: ActionData) -> String:
	return "%d / %d / %d" % [a.startup, a.active, a.recovery]


static func _basics(r: StatRules, h: Color) -> String:
	return _section("The basics and resources", h, "Who you play, your buttons, and the bars that every action spends or fills.") + """[b]Level[/b]: every member of your family starts at level 1 as a blank shell and grows to their peak at level %d. Each level gives %d stat points to spend (your archetype spends level 1's), and each level past the first +%d Health, +%d Mana and +%d carry capacity.
[b]Archetype[/b]: a new character picks one of 10: a Barbarian, a Wizard, a Ranger, a Cleric or one of the six hybrids between them. It spends your first stat points and gives your starting gear. After that nothing locks you in: your stats and weapons decide what you become.
[b]Your kit[/b]: seven fighting buttons. The [b]Combo[/b] attack, the [b]Unique[/b] attack (with a shield weapon, a [b]Block[/b]), [b]Dodge[/b] (the dash), three [b]Specials[/b] (LB, RB and LT) and a [b]Super[/b]; an eighth, [b]Interact[/b], uses the world. You carry one weapon: there is no weapon swap and no off hand.
[b]Combo and Unique attacks[/b]: the Combo is the weapon's quick attack and chains into itself when it connects. The Unique is the weapon family's own attack (a bow fires an arrow). With a shield weapon [b]tap Y strikes, hold Y blocks[/b]: a tap is the Unique, holding raises the shield for as long as you hold.
[b]Contact[/b]: an attack that hits or is blocked. [b]Whiff[/b]: an attack that connects with nothing.
[b]Add, Reduce, Increase and Decrease[/b]: the game's wording for bonuses. [b]Add[/b] and [b]Reduce[/b] are flat amounts ("Add 20 Health", "Reduce the cost by 2"). [b]Increase[/b] and [b]Decrease[/b] are percentages of what you already have ("Increase attack speed by 10%%", "Decrease the cost by 10%%").""" % [
		r.max_level, r.stat_points_per_level, r.health_per_level, r.mana_per_level,
		r.carry_capacity_per_level]


## The dodge's Stamina cost, read from its data.
static func _dodge_stamina() -> int:
	return (load("res://data/actions/dodge.tres") as ActionData).stamina_cost


static func _resources(c: SimConfig, r: StatRules, h: Color) -> String:
	return _part("Resources", h) + """[b]Health[/b]: at zero, you're down.
Combo attacks cost nothing: only their frames limit them (startup, active, recovery). Specials are paid in Mana.
[b]Stamina[/b] (the green bar under your Mana): the Unique and the dodge cost it (%d for a dodge), and a held Block needs at least %d to go up and takes more for each hit it stops (%d from a Combo hit, %d from a Unique or heavy hit, %d from a Special, a Super or a boss move). With too little you cannot start the move, and a Block that cannot pay does not hold: the hit lands and the guard drops. It refills with time only, empty to full in %d seconds, and not while you are in a move that cost it or while your guard is up. Hits give none. Bosses and gods never tire.
[b]Mana[/b] (the blue bar under your Health): every Special costs Mana, shown on its button as a blue drop and a number, and the button is dim while you hold too little. Each point of damage your Combo and Unique hits deal gives %s Mana back (Special and Super damage gives none), and the bar also refills by itself, empty to full in %d seconds. Intelligence only makes the bar bigger. Supers never cost Mana. A [b]Mana potion[/b] refills %d%% of the bar. A Special that Stuns, Roots, Knocks back or Interrupts also waits on a short [b]cooldown[/b] (a dark sweep on its button) so it cannot be repeated.
[b]SG[/b] (the Super gauge): %d bars of %d points each, spent by Supers (1 or 2 bars). It fills from damage dealt with attacks and Specials, and a little from damage taken: %s points per point of damage you deal, %s per point you take. Low levels deal and take less damage, so they fill it faster: %s as fast at level 1, sliding down to normal at level %d. Supers fill no one's gauge. Spirit makes it fill faster and hold more than %d bars.""" % [
		_dodge_stamina(), r.block_min_stamina, r.block_stamina_combo, r.block_stamina_unique, r.block_stamina_skill, r.stamina_regen_seconds, _num(c.mana_gain_percent / 100.0, 2), r.mana_regen_seconds, c.loot.mana_restore_percent, c.super_bars, c.super_bar_size,
		_milli(c.super_gain_milli_per_damage), _milli(c.super_taken_milli_per_damage),
		"%s×" % _num(r.super_gain_percent_at_first_level / 100.0, 2), r.max_level,
		c.super_bars] + _signature_uniques()


## The signature Uniques (2026-12-09, Proposed): each weapon family's default Unique, its rule in one plain sentence and its
## Stamina, read from the data (the shield families too: tap Y strikes with them, hold Y blocks).
static func _signature_uniques() -> String:
	var text := "\n[b]Signature Uniques[/b]: the Unique of every weapon family has one rule that no other family has (the shield families too: tap Y strikes with their Unique, hold Y raises the shield), and costs Stamina to start (some are held: keep Y down and they go on, taking Stamina a second). The Weapon Master lists the ones you can pick."
	var index: WeaponMoveIndex = load("res://data/weapon_moves/index.tres")
	for ms: WeaponMoveSet in index.sets:
		# The default Unique and the two alternatives (the Weapon Master's picks, "Three signatures per weapon").
		for k in 3:
			var u: ActionData = ms.unique(k)
			if u != null and u.description != "":
				text += "\n[b]%s[/b] (%s, %d%s Stamina): %s" % [u.display_name, ms.display_name, u.stamina_cost, "+" if u.sig_spend_damage > 0 else "", u.description]
	return text


## Skill levels, trees and the budget (SkillUpgrades, trinity step 6b).
static func _super_mods() -> String:
	var r: Dictionary = SkillUpgrades.data()
	return "\n[b]Skill levels and trees[/b]: a Skill earns experience when it hits or heals (the damage or healing it does), from level 1 to %d, and a Survivor run counts a quarter. Every Skill has a tree of about 8 nodes, each changing how it plays (more area, a second hit, a status, a quicker cast, a heal), and every level gives a point for one. A node needs the one before it, and a node can hold more than one point. Points you do not spend follow a default path by themselves, so you never have to open the tree; a tree can be reset for free. Every Skill opens at a low base requirement (a quarter of the stats it used to ask, at least %d). Each [b]active node[/b] costs %d points of one [b]budget[/b] shared by all your equipped Skills: your Strength, Agility, Intelligence and Spirit added up. The budget is a threshold, never spent: when it is short the nodes taken last go inactive, and the tree shows it. A Super's six modifiers are nodes of its tree." % [SkillUpgrades.max_level(), ActionData.BASE_REQ_MIN, SkillUpgrades.node_cost()]


static func _skills(c: SimConfig, h: Color) -> String:
	return _section("Skills and buffs", h, "Specials and Supers are your special moves, and some of them give a short boost called a buff.") + """[b]Skills[/b] is the name for both kinds of special moves: Specials and Supers. You carry 2 Specials and 1 Super, and start with the three you pick when you make your character. At each Skill level-up you either learn a new Skill (1 of 3 random offers, weighted by your stats) or upgrade one you already have.
[b]Specials[/b]: your three Special buttons (LB, RB and LT on a gamepad). They cost Mana, so a fight reads hit, hit, Special: your Combo and Unique hits refill the bar. Only the ones that control (Stun, Root, Knockback, Interrupt) also wait on a cooldown. Spells, dashes, projectiles: the moves you build your game around.
[b]Casting[/b]: a Skill goes off when you let go of its button. A quick tap casts at once; hold it and a shape on the floor shows where it will go (a line for a shot, a circle for an area, a cone, an arrow for a dash) while you keep walking. Point the stick (on a phone, drag your thumb off the button) and let go to cast that way. Pressing the Combo, the Unique or a dodge while you hold cancels the aim. A single-target heal with no direction held lands on you; with a direction it lands on the ally that way (a ring marks them), and a heal over an area follows the aim.
[b]Supers[/b]: cost bars of SG (RT on a gamepad). They carry more poise than any attack (super poise) and you're invulnerable during their startup, so they work as reversals. A 1-bar Super is a tool you fire often. A 2-bar Super (the [b]big Supers[/b]) is invulnerable through its startup and active frames and can cancel anything, at any time, even a whiff. A Boss is never stunned or moved, even by it.
[b]Skill types[/b]: a Skill is [b]Melee[/b], [b]Ranged[/b], [b]Magic[/b] or [b]Holy[/b], and needs a weapon of that type in either hand of the current set to be used (Fists count as Melee). [b]Neutral[/b] Skills need no weapon. The screen marks the Skills your weapons in hand can't use.
[b]Skill icons[/b]: an icon is the shape of the Skill's effect, in its element's colors. A small mark at the top right is the stat the Skill needs most (a block for Strength, a four-pointed star for Intelligence, a target for Agility, a flame for Spirit), and a mark at the bottom right is the status it puts on a hit. A Neutral Skill has no stat mark.
[b]Stat requirements[/b]: each Skill lists the stats it asks for. They're shown on the card.""" + _super_mods() + _purposes() + _upgrades()


## Where Skills come from (skill rework 2 step 3, 2026-11-03).
static func _upgrades() -> String:
	return "\n[b]Your Skills[/b]: a new character starts with its archetype's kit, 2 Specials and a Super ready whatever their stat requirements; the Super is the class's early one. Each class keeps 12 Specials and 5 Supers in all. Levels give stat points only: every other Skill is learned by a [b]Skill quest[/b]. There are themes (the weapon types, Bare hands, and the class uniques: Hyperarmor, Familiars, Mark and Healing), each a ladder of Skills in order of their stat requirements, shown once your stats meet its first Skill. Each step asks for something that fits the Skill it teaches and that you can already do: the first comes with its stats, the next asks you to practise the Skill you just learned, then the act the next Skill is for (Perfect Blocks for a reversal, dodging for a dash, finishing Combo chains, hitting 3 or more enemies with one move, breaking the poise of Champions, Elites or Fighters, burning or rooting with a Skill that does, healing once a Skill heals), a level (a milestone: about where an hour or two of play takes you), the theme's own act (hits with its weapons, a two-type weapon counting for both; hits taken in Hyperarmor, hits on Marked enemies, familiar hits, Health healed) and a feat (the most of something in one run, the enemies one use of your Super defeats, or dungeon floors cleared without falling). No step asks for a heal, a Mark or a status before the ladder has taught one. They count in dungeons, Survivor runs (a quarter: their hordes are far thicker) and the Duel Pit, and the next Skill is learned when its step is done, equipped if a slot is free. The [b]Skill book[/b] (a lectern in the courtyard) equips your 3 Specials and your Super, opens each Skill's tree, and shows every theme, its next quest and its progress. Each archetype also has a [b]transformation[/b], its pinnacle 3-bar Super, learned the moment your archetype's stats reach 122 (61 in each for a hybrid, its Ascension page), whatever your level: that is what 4 points a level gives by level 30: for 12 seconds your Combo and Unique become the form's own moves, 20% stronger, and the form's Unique has no cooldown. Every character can also learn the [b]race and boss Skills[/b], the bosses' own moves at a player's pace and open to any build: defeat 100 of a race for its Special, 25 of its Champions or Elites for its Super and 1000 of the race for its 3-bar Super, and beat a boss once for its trophy. Three [b]deeds[/b] teach more: Perfect Blocks, minutes survived in Survivor runs and Duel Pit wins. Skills grow by use instead of at level-ups (see Skill levels and trees); Survivor runs still offer upgrade cards, for that run only."


## The Skill purposes (data/skill_purposes.json): one line each.
static func _purposes() -> String:
	var text := "\n[b]Purposes[/b]: every Skill has one purpose, the job it does in a fight, shown on its card."
	for id in SkillPurposes.ids():
		text += "\n    • [b]%s[/b]: %s" % [SkillPurposes.name_of(id), SkillPurposes.text_of(id)]
	return text


static func _stats(c: SimConfig, r: StatRules, h: Color) -> String:
	var bars_per_point := _milli(r.super_capacity_milli_per_point * 1000 / (c.super_bar_size * 1000))
	return _section("Stats, damage and defenses", h, "Your stats and weapons decide how hard you hit, and your armor decides how much you survive.") + """Every stat starts at 0 and there's no limit on where points go. There are four [b]combat stats[/b] (Strength, Agility, Intelligence, Spirit), one for each school of damage, and two stats that help every build (Carry Weight, Health).
[b]Every point counts the same[/b]: there are no diminishing returns, so the 100th point in a stat is worth as much as the first. Pure builds (one school) scale harder; hybrid builds (two schools) start higher and scale lower.
[b]Schools[/b]: every attack belongs to a school, and the stat of that school grows its damage by %s%% per point. A hybrid action (a hybrid weapon's own moves, or a Skill that needs two stats) is grown by both its stats at %s%% a point each, on a %d%% base: ahead of a pure build at low points, behind past about 100. Melee (Strength), Ranged (Agility), Spells (Intelligence) and Incantations (Spirit). A weapon's Combo and Unique use the school of the weapon; a Skill uses its own type.
[b]Strength[/b]: Melee damage, and %d%% more max poise and poise damage dealt per point.
[b]Agility[/b]: Ranged damage, and your Stamina bar holds %d more per point (the size of the bar only: it does not refill faster).
[b]Intelligence[/b]: Spell damage, and your Mana bar holds %s more per point (the size of the bar only: it does not refill faster).
[b]Spirit[/b]: Incantation damage, more healing (%s%% per point), and the Super gauge holds %s more gauge points per point (%s of a bar), so it can go past %d bars. A bigger gauge fills just as fast per bar: gauge gained is the damage times the gauge's size over the base size.
[b]Regeneration[/b]: no stat changes it. Health refills from empty in {health} seconds and Mana in {mana}, for everyone.
[b]Carry Weight[/b]: +%d carry capacity per point. Capacity is how much weight you can carry, armor and your weapon together (a weapon weighs 3 to 12 by its tier): a piece that would take you over it cannot be put on, and Reset points takes armor off (never the weapon), helm first, until you fit. Heavier armor protects more, and a higher tier weapon asks for more room, so Carry Weight is how you wear the best of both. You start with %d, plus %d per level.
[b]Health[/b]: +%d max Health per point. It is flat Health, added to your base Health and your levels; armor that gives Percent Health then multiplies the total.""".replace("{health}", str(r.health_regen_seconds)).replace("{mana}", str(r.mana_regen_seconds)) % [
		_num(r.school_damage_tenths_per_point / 10.0, 1),
		_num(r.hybrid_damage_tenths_per_point / 10.0, 2), r.hybrid_base_percent,
		r.poise_percent_per_point,
		r.stamina_per_point,
		str(r.mana_per_point),
		_num(r.school_damage_tenths_per_point / 10.0, 1),
		_milli(r.super_capacity_milli_per_point), bars_per_point, c.super_bars,
		r.carry_capacity_per_point, r.base_carry_capacity, r.carry_capacity_per_level, r.health_per_point]


static func _power(r: StatRules, h: Color) -> String:
	return _part("Weapons and schools", h) + """[b]Weapon types[/b]: a weapon is Melee, Ranged, Magic or Holy, or several of them (a throwing axe can be Melee and Ranged). Its types decide which Skills it lets you use.
[b]Base damage[/b]: every weapon has one. Its Combo hits and its Unique deal a percent of it (the chain's hits less than 100%% to a bit over, the Unique more), and so do Melee and Ranged Skills. Caster weapons have a low base damage: their strength is in their spells.
[b]School[/b]: each weapon has one school for its Combo and Unique, Melee, Ranged, Spells or Incantations, and the stat of that school grows the damage (%s%% per effective point). Weapons carry no scaling weights any more. A hybrid weapon (two types) grows its own moves by both of its stats, at a lower rate and a higher base.
[b]Spell power[/b]: the weapon's number for casting. Every point makes your Spells, Incantations and heals {sp}%% stronger (20 Spell power is {ex}%% stronger), on top of the Skill's own base. It grows with the weapon's tier (10 to 40 on a Wizard, Cleric or Scholar weapon, 6 to 24 on a hybrid weapon) and the upgrade level makes the result bigger. Barbarian, Ranger and Gladiator weapons have none.
[b]Weight[/b]: a weapon weighs, like armor (3 to 6 for the classes without a shield, 6 to 12 for those with one, more with its tier). It counts against your carry capacity, so a heavy weapon is locked ("Too heavy") until you have the room: Carry Weight, or lighter armor.
[b]One weapon, two styles[/b]: the Ranger, Wizard, Cleric, Assassin, Scholar and Monk have one weapon in two styles, with the same damage, Spell power, requirement and weight at each tier; only the moves differ. The Barbarian, Crusader, Druid and Gladiator choose between a shield weapon and a two-hander.
[b]Hybrid weapons[/b] (Flail, Morning Star, Club, Spear, Ritual Dagger, Spellblade, Spirit Fists, Scythe) carry both: weapon damage for the Combo and Unique, and a smaller Spell power for the spell half of a Skill.
[b]Shield weapons[/b]: the Hammer, Axe, Flail and Club families come with a shield attached. tap Y strikes with the weapon's Unique and hold Y raises the shield (you walk at half speed, each blocked hit costs Stamina), the shield doubles your threat, and the weapon still deals its damage. Two-handers give up the shield for damage. There is no off hand, no dual wielding and no separate Shield, Seal, Catalyst or Buckler. You pick your starting weapon when you create a character. Your damage bonus is shown in the Training Room's Character tab.
[b]Weapon readout[/b]: the Armory and the Celestial Blacksmith show each weapon's base damage, its Spell power and weight, its school, your damage bonus with it and the damage its Combo chain and its Unique deal you now (upgrade level included, before the target's armor). The Blacksmith also shows what the next level would deal.
[b]Neutral Skills[/b] have their own damage, grown by the stat they require.""".replace("{sp}", _num(r.spell_power_tenths_per_point / 10.0, 1)).replace("{ex}", str((r.spell_power_permille(20, 100) - 1000) / 10)) % [_num(r.school_damage_tenths_per_point / 10.0, 1)]


static func _damage(c: SimConfig, r: StatRules, h: Color) -> String:
	# The worked example, computed with the real rules and data.
	var s := FighterStats.new()
	s.strength = EXAMPLE_STRENGTH
	var medium := WAR_HAMMER.medium_attack
	var base := WAR_HAMMER.attack_damage(medium) * 1000
	var hit := r.grow(base, s, &"strength")
	var armored := hit * c.defense_scale / (c.defense_scale + EXAMPLE_DEFENSE)
	var spell := r.grow(EXAMPLE_SPELL * 1000, s, &"intelligence")
	return _part("How damage is calculated", h) + """[b]Attacks[/b] (your weapon's Combo chain and Unique, and Melee and Ranged Skills):
    weapon base damage × attack percent × (1 + school stat bonus)
[b]Spells, Incantations and heals[/b] (Magic and Holy Skills) use their own base instead of the weapon's. The weapon brings its Spell power:
    Skill base × (1 + Spell power × {sp}%%) × (1 + Intelligence or Spirit bonus)
[b]Then defenses[/b]: Armor cuts what's left, then the Barrier soaks it, then Health takes the rest, and Delayed damage put a share of that off as Delayed damage.

[b]Example[/b]: %d Strength counts as %s and gives a %s a Melee bonus of +%s%%. Its medium (%d%% of %d) deals %d × %d%% × %s = %s. Against %d Armor that becomes %s. A %d damage spell with the same points in Intelligence deals %s.
[b]The Super gauge and Mana[/b] are counted on the damage actually dealt.""".replace("{sp}", _num(r.spell_power_tenths_per_point / 10.0, 1)) % [
		EXAMPLE_STRENGTH, _milli(r.effective_milli(EXAMPLE_STRENGTH)), WAR_HAMMER.display_name,
		_num((r.school_permille(s, &"strength") - 1000) / 10.0, 1),
		medium.damage_percent, WAR_HAMMER.damage, WAR_HAMMER.damage, medium.damage_percent,
		_num(r.school_permille(s, &"strength") / 1000.0, 3), _num(hit / 1000.0, 1),
		EXAMPLE_DEFENSE, _num(armored / 1000.0, 1), EXAMPLE_SPELL, _num(spell / 1000.0, 1)]


static func _defenses(c: SimConfig, r: StatRules, h: Color) -> String:
	var cut := 100 - 100 * c.defense_scale / (c.defense_scale + EXAMPLE_DEFENSE)
	return _part("Defenses", h) + """Defenses come from armor, not stats. The armor you wear can't weigh more than your carry capacity, and heavier pieces give more.
[b]Gear tiers[/b]: each archetype's weapons and armor come in 4 tiers, each with its own look. A tier needs points in its stat before the Armory lets you equip it (tier 1 needs the points your archetype starts with). A higher tier has a higher base damage (a Magic or Holy weapon, whose spells don't use its base, gets more Spell power instead), so it pulls ahead once you meet its needs, and tiered armor gives a little more with every point in its stat.
[b]Armor[/b] (Plate armor): cuts every hit. Damage taken is multiplied by %d / (%d + Armor), so %d Armor takes about %d%% off. The most reliable defense, and the heaviest.
[b]Barrier[/b] (Arcane armor): a shield on top of your Health, the violet band over the Health bar. Hits empty it first. After %s seconds without taking damage it refills, full in %s seconds. A hit bigger than what's left breaks it and the rest goes into Health, so it soaks pokes, not big hits.
[b]Delayed damage[/b] (Duelist armor): a share of the Health damage from each hit is put off as [b]Delayed damage[/b], shown at the end of the Health bar. Every %s s you take %d%% of it (at least %d) as damage, Barrier first (it doesn't hold back its refill), and every hit you land takes %d%% of its damage off it. It only works on Health: what the Barrier soaks from a hit is never staggered.
[b]Percent Health[/b] (Vestments): an Increase to your max Health, a share of the whole bar rather than a flat amount, so it keeps its worth at every level. It is the defense that grows with the fight's length and your Health bar.
[b]Hybrid armor[/b] (Brigandine, Templar Mail, Barkhide, Shadowweave, Runecloth, Pilgrim Wraps) needs both of its stats and gives both of their defenses, about half of each.
[b]Health regeneration[/b]: every fighter refills Health from empty in {regen} seconds, even mid-fight, whatever their stats and armor. Good against small hits, weak against bursts.
[b]Blocked hits[/b] deal no damage at all.""".replace("{regen}", str(r.health_regen_seconds)) % [
		c.defense_scale, c.defense_scale, EXAMPLE_DEFENSE, cut,
		_num(r.barrier_delay_ticks / 60.0, 1), _num(r.barrier_refill_ticks / 60.0, 1),
		_num(r.stagger_interval_ticks / 60.0, 1), r.stagger_tick_percent, r.stagger_min_tick_damage,
		r.stagger_recovery_percent]


static func _frame_data(c: SimConfig, h: Color) -> String:
	var light := FISTS_LIGHT
	var heavy := FISTS_HEAVY
	return _section("Frame data", h, "Every action is measured in frames: how long it takes to start, to hit and to finish.") + """The game runs at 60 frames per second, and everything except walking is an [b]action[/b] measured in frames: attacks, Skills, parries, blocks and dodges.
[b]Startup (SF)[/b]: frames before the action does anything. The shorter, the harder to react to.
[b]Active (AF)[/b]: frames where it does its thing: the attack can hit, the Block catches, the dodge is invulnerable.
[b]Recovery (RF)[/b]: frames after that, before you can act again. This is when you're open.
Written [b]SF / AF / RF[/b]: the Fists' first Combo hit is %s, their last %s.
[b]Hits do not interrupt[/b]: a hit deals damage and fills the target's poise bar, and that is all. Nobody is frozen or knocked out of an action by an ordinary hit. A fighter stops only when its poise bar is full (a [b]Stun[/b]) or when a control Skill lands.
[b]Punish[/b]: hitting someone during their recovery, while they cannot act. [b]Safe[/b]: an attack the opponent can't punish after blocking it.
[b]Hitstop[/b]: the short hold of the picture when a hit lands, which gives it weight. It is only a look: nobody is frozen, and buttons pressed during it count.
[b]Input buffer[/b]: press an action up to %d frames before you're allowed (the dodge up to %d) and it comes out on the first frame it can.
[b]Cancel[/b]: cutting an action short to start another. Nothing waits for a hit. The cancels:
    • a dodge cancels any recovery (it costs its Stamina); a Skill pressed during an action waits (about 0.4 seconds) and starts when the action ends
    • a dash's recovery cancels into an attack (a [b]dash cancel[/b])
    • a Super pressed during another action's startup replaces it, and its cost is given back
    • anything cancels into a big Super (2 bars), even a whiff
[b]Combo chain[/b]: press the Combo again in the window after a swing, whether or not it hit, and it continues: about 3 hits, each with its own animation,. It is a cone, so it hits every enemy inside it.
[b]Combo[/b]: hits landing close together, counted on screen as "N HITS".
[b]Invulnerable frames (i-frames)[/b]: frames where attacks pass through you, shown by a white tint.""" % [
		_sf_af_rf(light), _sf_af_rf(heavy),
		c.input_buffer_frames_early, c.dodge_buffer_frames_early]


static func _defending(c: SimConfig, r: StatRules, h: Color) -> String:
	return _section("Block, dodge and poise", h, "How to stop or avoid a hit, how a full poise bar stuns a fighter, and the effects that last after a hit.") + """[b]Block[/b] (the Unique button, with a [b]shield weapon[/b]: a tap strikes, holding Y raises the shield): while the shield is up you walk at half speed and it stops hits for Stamina (%d to raise it, then %d, %d or %d for each hit it stops: see Stamina). A Block that cannot pay does not hold. A blocked hit deals no damage and adds %d%% of its poise damage to the attacker's poise bar (a full bar stuns them); a blocked projectile just disappears. A Block fills the Super gauge as if you had dealt %d%% of the hit's damage. Nothing else happens: there is no Perfect Block. A Block doesn't push the attacker away: they're left right in front of you.
[b]Dodge[/b]: a dash in any of the 8 directions, invulnerable from its very first frame (%s, fixed length). It costs %d Stamina. Projectiles pass through a dodging fighter.
[b]Dash attack[/b]: press the Combo in the last %d frames of a dodge: it cancels the rest of the dodge and hits at once.""" % [
		r.block_min_stamina, r.block_stamina_combo, r.block_stamina_unique, r.block_stamina_skill,
		c.block_poise_percent, c.block_gauge_percent,
		_sf_af_rf(DODGE), _dodge_stamina(), c.dash_attack_window_frames]


static func _poise(c: SimConfig, h: Color) -> String:
	return _status_icons(_part("Poise, push and status effects", h) + """[b]Poise bar[/b]: every fighter has one. Each hit adds poise damage (light %d, medium %d, heavy %d, Super %d, big Super %d, plus your Strength). When the bar is full the fighter is Stunned and the bar empties. It waits %d frames after a hit, then drains %d a second. Yours holds %d; tougher enemies have bigger bars (Champion %d, Elite %d, Boss %d). A Boss's bar fills but never stuns it.
[b]Stun[/b] ({s:stunned}Stunned): a stunned fighter can't move or act. It lasts %d frames for a player, %d for a Champion and %d for an Elite. Right after it the fighter is immune for a while (%d frames for a player), and its bar does not fill, so nobody can be stun-locked.
[b]Stagger[/b]: a Grunt's small stun (%d frames, no immunity). Its bar is tiny, so one medium hit or two lights make it stumble. That is why Grunts stay easy to push around.
[b]Hits never push or flinch you by themselves[/b]: only a hit that stuns pushes. You don't get pushed off a target pinned against a wall, so walls are where big combos happen.
[b]Painted attacks[/b]: a monster's strong attack (a heavy, its Unique or a Skill) shows its shape on the ground and fills it while it winds up, for at least %d frames. Step out of the shape and it misses. Quick swings are small and not painted; armor and healing soak those up.
[b]Skill queue[/b]: press a Skill while another action is still going and it waits (about %d frames) and starts the moment the action ends. Press the dodge any time to cancel a recovery.
[b]Hyperarmor[/b] (Barbarian Skills only): while the Skill lasts you take less of every hit's damage (half, on most) and the poise bar can't stun you. An iron sheen shows it. Supers do not carry it (they are invulnerable while they start and run); a Strength Super can take the Aftershock modifier instead.
[b]Mark[/b] (Ranger Skills only): a marked enemy, with a turning sigil over its head, takes more damage from every hit of you and your party for a few seconds. A new Mark never stacks: the stronger one stays.
[b]Familiars[/b] (Wizard Skills only): a spirit animal that stays on the battlefield for a while and does one job on its own (hunting, guarding, circling you). You keep %d at most: a new one sends the oldest away.
[b]Heals[/b] (Cleric Skills only): some heal only you; a [b]party heal[/b] sends a ring of light out and heals every ally inside it by the same amount; a [b]healing zone[/b] stays on the ground and heals you and every ally standing in it every second. Heals grow with your stats like damage.
[b]Hybrid signatures[/b]: a class that fuses two schools has Skills of its own that use both. The Crusader's [b]Consecration[/b] is ground that taunts the enemies on it, heals the allies on it and gives you hyperarmor while you stand on it. The Druid's [b]Bear Shape[/b] gives more Health and a roar that taunts; its [b]Wolf Form[/b] is the damage shape: faster steps and Skills, a bite of extra damage on every hit. The Gladiator's [b]Champion's Gambit[/b] makes the enemy attack only you while the whole party hits it harder, and the [b]Emperor's Decree[/b] hits an enemy under a third of its Health half as hard again. The Assassin's [b]Shades[/b] hunt the Marked enemy first and [b]Umbral Step[/b] blinks to one. The Monk's [b]Mark of Life[/b] mends whoever hits the marked enemy and [b]Incense Trail[/b] mends the allies you dash through. The Scholar's [b]Familiar Tome[/b] circles your most hurt ally and mends it, and its [b]Burning Familiar[/b] hunts and burns.
[b]Proximity lock[/b]: there's no lock-on, but every attack and Skill turns you toward a close opponent: the one nearest the direction you hold, or the nearest one if you hold none. Blocks and dodges go where the stick points.
[b]Threat[/b]: a monster goes for whoever has earned the most. Every hit counts its damage times its poise damage (heavy hits count most), and a heal on an ally adds some on every monster already fighting; a shield weapon doubles all of it. It fades by a tenth every second, and a monster changes target only when another's threat is a tenth higher. Bosses follow threat too (they are still never stunned or moved). [b]Taunt[/b]: a few Strength and hybrid Skills (War Stomp, Primal Roar, Vow of the Martyr, Champion's Gambit, Consecration, Bear Shape) put you on top and hold what they hit on you for a few seconds; a taunted monster shows a mark over its head. [b]Roles[/b]: a small icon by a party member's name: a shield for a tank (a shield in hand), a cross for a healer (a healing Skill with Spirit as the top stat), a sword for the rest. Bosses hit harder in a party of three or more, so roles matter; playing solo never asks for one.
[b]Status effects[/b]: some attacks leave a lasting effect on a hit (not on a block). [b]Slow[/b] ({s:slowed}Slowed): you walk slower and your attacks and Specials take longer. [b]Staggered[/b] ({s:staggered}Staggered): a harder and shorter slow than Slowed, left by some heavy hits. [b]Knockback[/b] ({s:knockback}): a Skill that throws its target back. [b]Root[/b] ({s:rooted}Rooted): you can't walk, but you can still turn, attack, use Skills and dodge; after a root you're immune to roots for %d frames. Bosses are never stunned. [b]Damage over time[/b] ({s:burning}Burning, {s:poisoned}Poisoned, {s:bleeding}Bleeding): a little damage every few frames, which can knock you out. Tougher enemies shake effects off faster (%d%% shorter per rank above Normal).""" % [
		c.poise_damage[0], c.poise_damage[1], c.poise_damage[2], c.poise_damage[3], c.poise_damage[4],
		c.poise_drain_delay_frames, c.poise_drain_per_second, c.player_poise_max,
		c.rank_poise_max[1], c.rank_poise_max[2], c.rank_poise_max[3],
		c.player_stun_frames, c.rank_stun_frames[1], c.rank_stun_frames[2], c.player_stun_immunity_frames,
		c.rank_stun_frames[0], c.telegraph_min_frames, c.skill_queue_frames,
		c.familiars_per_player,
		c.root_immunity_frames, c.status_rank_cut_percent]) + _status_icons(_casts(c))


## Cast, Channel and Interrupt (online combat, step 3).
static func _casts(c: SimConfig) -> String:
	return ("\n[b]Cast[/b]: strong spells, heals and shots take time. A bar over your head fills while you cast; you walk at %d%% speed meanwhile, and a dodge cancels the cast and gives the Skill back for free. The longer the cast, the harder it hits or heals (25%% more for each second). Being hit does not stop a cast: only an Interrupt or a Stun does. Monsters cast too, with a bar over their heads: stop them with your Interrupt.\n"
		+ "[b]Channel[/b]: a Skill that works while you stand still. You can't walk, and a dodge ends it early (the Skill is spent). A Stun or an Interrupt stops it too.\n"
		+ "[b]Interrupt[/b] ({s:interrupted}): each class has one Skill that stops a cast or a channel it hits, and the stopped Skill is locked for %d frames (a few seconds).  Bosses can't be interrupted.") % [
		c.cast_walk_percent, c.interrupt_lock_frames]


## How each buff effect's tier value reads, in BuffTiers.Effect order.
const BUFF_FORMATS := ["+%d poise", "+%d%%", "+%d%%", "+%d damage", "%d%% of the Stamina", "%d%% faster"]


## Buffs: the 6 effects, each with its icon and its 3 tiers' values.
static func _buffs(h: Color) -> String:
	var t := BuffIcons.TIERS
	var text := _part("Buffs", h) + """Some Skills give a [b]buff[/b]: a boost that lasts a few seconds. Every buff is made of up to 6 effects, each at tier 1, 2 or 3. While a buff lasts, each of its effects shows as an icon next to your Health, with 1 to 3 arrows up for its tier. An effect that works against you (a few buffs trade speed for poise) shows red arrows down instead. You hold one buff at a time: a new one replaces the old one.
[table=4][cell][b]Effect[/b]   [/cell][cell][b]Tier 1[/b] %s   [/cell][cell][b]Tier 2[/b] %s   [/cell][cell][b]Tier 3[/b] %s[/cell]""" % [
		BuffIcons.arrows_bbcode(STYLE, 1), BuffIcons.arrows_bbcode(STYLE, 2), BuffIcons.arrows_bbcode(STYLE, 3)]
	for effect in BuffTiers.Effect.values():
		text += "[cell]%s %s   [/cell]" % [BuffIcons.bbcode(STYLE, effect), BuffIcons.NAMES[effect]]
		for v in t.steps(effect):
			text += "[cell]%s   [/cell]" % (BUFF_FORMATS[effect] % v)
	text += "[/table]\n\n"
	text += """[b]Poise[/b] makes your poise bar bigger (a few points per tier) so it takes more hits to make you flinch. [b]Movement speed[/b] makes you walk faster. [b]Attack speed[/b] plays the startup and recovery of your attacks and Specials faster (not Supers or defense). [b]Bonus damage on hit[/b] adds a small lightning strike to every hit of a weapon attack or Special. The [b]Stamina refill[/b] gives back part of your Stamina once, when the buff starts. [b]Faster Mana refill[/b] makes your Mana bar (and any running control cooldown) refill faster while the buff lasts."""
	return text


## The Open World: the road out of the castle, regions, camps, chests, falling (numbers from the region's data).
static func _open_world(h: Color) -> String:
	var region: WorldRegion = WorldRun.REGIONS[0]
	return _section("The Open World", h, "A walk outside the castle: no timer, no set path, camps of soldiers to find and wake.") + """The south gate of the courtyard leads to the [b]Marches[/b], a region at a time. The first is [b]%s[/b], the goblin lands, for levels %d to %d: one button, [b]Go[/b], and the monsters are as strong as you (kept inside the region's levels). You arrive inside the castle gate at the land's south end; roads run from it through wild country that cannot be crossed, to the clearing of the god's portal and four branches that each end at a field boss. [b]Interact[/b] at the castle gate brings you home. A beaten boss's flame carries the party to its brazier in the clearing, and back.
Soldiers sleep in [b]camps[/b] and are only there while you are near. Step close (or hit one) and the camp wakes; win, and its [b]chest[/b] is yours: a piece of gear, a jewel (Upgrade and Shuffle are twice as likely as in a dungeon) and some gold. A chest you open is paid into the Armory at once. If you fall, you wake at the outpost: the coins you picked up and the experience stay, but the chests of camps you cleared and did not open are lost. The [b]Beacon Mast[/b] shows every camp on the minimap and the [b]Soak Spring[/b] heals you.
[b]Patrols[/b] walk a loop between camps and hunt you if they spot you from afar. At the outpost the [b]Quartermaster[/b] refills Health and Mana for gold, and the [b]bounty board[/b] pays gold and a jewel for jobs. The [b]Crypt's mouth[/b] banks your outing and starts the Crypt. Online, the party at the gate goes out together (up to 4), and a player at the gate can join an outing under way.
Four [b]field bosses[/b] hold yards of their own, each with a trick no one else has: [b]Snaggle[/b] burrows and bursts up under whoever stood still longest (keep moving when the bell rings), [b]Old Fenwick[/b] lays trap plates that stay all fight, [b]Gutrot[/b]'s throne charges in a line (step aside toward a post and a wheel breaks) and [b]Mazka[/b] keeps six ritual fires that shield her (three hits put one out). Each boss you beat lights a [b]brazier[/b] at the outpost and its chest holds two pieces of gear and two jewels; beaten, they stay beaten until you rewind them. The [b]Timeline Manager[/b], at his counter west of the Open World gate, rewinds one boss's yard (the boss stands again with a full chest and its brazier goes cold) or a whole region (every boss, and the Hoard Gate shuts again); it is free. Four braziers open the [b]Hoard Gate[/b], and through it lies the [b]Great Midden[/b], the arena of [b]Skrabba, the Hoard Mother[/b], the goblins' god. Her fight has five phases with a rest between them (the whole party is healed): carts to break before she eats them, a pit of slime geysers (stay on the planks) with bomb larvae, six hands to dismantle, a gold-plated phase (break the plate that glints; a coin makes you [b]Shiny[/b]: your hits hurt more, but her slams hunt you) and a last one where the arena shrinks and she can only be hurt while the lullaby plays, inside the ring of light. If the whole party falls, the phase starts again, three times; her chest holds a Rare. %s Settings, Display, [b]Reduced effects[/b] turns down the animals, folk and weather on slow devices.""" % [region.name, region.levels.x, region.levels.y, _lands()]

## One sentence on every land after the first: where [b]Go[/b] leads at which levels, and its god (from the data).
static func _lands() -> String:
	var parts: PackedStringArray = []
	for i in range(1, WorldRun.REGIONS.size()):
		var r: WorldRegion = WorldRun.REGIONS[i]
		var god := ""
		if r.arena != null and r.arena.god != null:
			god = ", ruled by [b]%s[/b]" % r.arena.god.display_name
		parts.append("[b]%s[/b] (levels %d to %d%s)" % [r.name, r.levels.x, r.levels.y, god])
	return "As you level, [b]Go[/b] leads to the next land: %s. Each has four field bosses with a trick of its own and a god behind its gate of braziers, and each god you beat gives you a title. The Open World also has a side questline in your quest log." % ", ".join(parts)


## Attributes: how many a piece has and the weapon and armor attributes, with their values.
static func _attributes(h: Color) -> String:
	var t: AttributeTable = GearAttributes.TABLE
	var text := _section("Attributes and upgrade levels", h, "Gear gives its own values (damage, defense, Barrier, Health...), and its attributes and the levels the Celestial Blacksmith adds make it stronger.") + """Armor gives defense, Barrier, Delayed damage or Health by its type, and weapons their damage; [b]attributes[/b] are what makes two pieces of one tier differ. Gear comes in three rarities: [b]Normal[/b] has %d attributes, [b]Uncommon[/b] %d and [b]Rare[/b] %d. A piece rolls its attributes when it drops and keeps them.
There are twelve attributes, six for weapons and six for armor. [b]Weapon attributes[/b] Increase something about your attacks and Skills alike (damage, healing, speed, threat) and are worth %d%% on a two-handed weapon. [b]Armor attributes[/b] Add something you have little of (Health, Mana) or Increase how fast it comes back, and work whichever piece they are on; [b]Bulwark[/b] Increases everything the piece gives (its Armor, Barrier, Delayed damage and Health). Each comes small, medium or large. A drop leans toward attributes that go with its cut (a Damage cut rolls Power more often, a Health cut Vitality and Regrowth), and a weapon toward the cut you wear most. Pieces you already own that had an older attribute show its heir at the same size.
[table=4][cell][b]Attribute[/b]   [/cell][cell][b]Works on[/b]   [/cell][cell][b]Effect[/b]   [/cell][cell][b]Small, medium, large[/b][/cell]""" % [
		t.slots(0), t.slots(1), t.slots(2), t.two_handed_percent]
	for g in t.attributes:
		if g.retired_into != &"":
			continue
		var scope := "Weapon" if g.face == AttributeData.Face.WEAPON else "Armor"
		var values := PackedStringArray()
		for k in AttributeTable.SIZES:
			values.append(g.value_text(k))
		text += "[cell]%s   [/cell][cell]%s   [/cell][cell]%s   [/cell][cell]%s[/cell]" % [g.display_name, scope,
			g.description.replace("{v}", "X"), " / ".join(values)]
	text += "[/table]\n\n"
	text += """[b]Add[/b] and [b]Reduce[/b] are flat amounts and [b]Increase[/b] and [b]Decrease[/b] percentages, so Add Health is a number of Health and Decrease the Mana cost is a percent."""
	text += "\n\n[b]Uniques[/b]: a rare piece that only a boss drops (Legendary and unique pieces drop from nowhere else), with an effect no attribute gives (a helm that drops bombs where enemies fall, a crown that rallies your party) and one attribute of its own. It cannot be raised in rarity; upgrade levels make the effect's numbers bigger, and effects work in every mode. Each boss has its own:"
	for u in Uniques.TABLE.uniques:
		var needs := StatMarks.bbcode(StatMarks.requirements_of(u.piece)) if u.piece != null else ""
		text += "\n[b]%s[/b]  %s\n%s" % [u.display_name, needs, u.plain()]
	return text


## Upgrade levels: what a level is worth and the jewels' ladder, from the jewel table.
## Races, their passives and the soldier unit types, written from
## data/races/ and data/units/.
static func _races(h: Color) -> String:
	var text := _section("Races and unit types", h, "Monsters are other races with their own bodies and passives, and their rank decides how tough they are.") + "A [b]race[/b] is a body type, written as percents of a human (humans are 100% in everything): Health, Mana, Dodge, Spirit, Damage, Speed, Size and Carry Weight. Size also scales how far attacks reach. Each race may have one [b]passive[/b]. Fighters you make are human; the monsters of the dungeons are other races.\n"
	for race in _races_in_order():
		text += "\n[b]%s[/b]: %s" % [race.display_name, race.description]
		var differs := PackedStringArray()
		for pair in [["Health", race.health_percent], ["Mana", race.mana_percent], ["Dodge", race.dodge_percent],
				["Spirit", race.spirit_percent], ["Damage", race.damage_percent], ["Speed", race.speed_percent],
				["Size", race.size_percent], ["Carry Weight", race.carry_weight_percent]]:
			if pair[1] != 100:
				differs.append("%s %d%%" % pair)
		if not differs.is_empty():
			text += " (%s.)" % ", ".join(differs)
		if race.passive_name != "":
			text += " [b]Passive, %s[/b]: %s" % [race.passive_name, race.passive_text]
	text += "\n\nA [b]unit type[/b] is the rank of a monster, stacked on its race's percents. Soldiers are weaker than fighters: they have no Skills or Super gauge, carry gear of their own and grow stronger with their level.\n"
	for unit in _units_in_order():
		text += "\n[b]%s[/b]: %s" % [unit.display_name, unit.description]
	text += "\n\n[b]Bones[/b]: a defeated Skeleton falls in a pile of bones. Any hit on the pile breaks it for good; left alone, it rises again."
	text += _fighters()
	text += _bosses()
	return text


## The named Fighters of each race, from RaceFighters: who they are, the archetype they fight as and
## what the monster level changes in them.
static func _fighters() -> String:
	var rules := RaceFighters.RULES
	var text := "\n\n[b]Fighters[/b]: AI fighters built like players, four for each race, each with a name and a character. A Fighter guards the end of a dungeon's second floor (which one is drawn from the dungeon's seed) and comes mid-act in Survivor mode. They grow with the monster level, as you do: they wear gear tier %s at levels %s, with attributes and a +level that climb, learn newer Skills, and upgrade them from level %s." % [
		"1 to 4", ", ".join(rules.tier_levels.map(func(l): return str(l))),
		", ".join(rules.upgrade_levels.map(func(l): return str(l)))]
	for race in _races_in_order():
		var list := RaceFighters.of_race(race.id)
		if list.is_empty():
			continue
		text += "\n\n[b]%s Fighters[/b]" % race.display_name
		for f in list:
			var archetype: ArchetypeData = load("res://data/archetypes/%s.tres" % f.archetype)
			text += "\n[b]%s, %s[/b] (%s): %s" % [f.display_name, f.epithet, archetype.display_name, f.bio]
	return text


## The dungeon bosses: how they fight, and the bosses themselves from data/units.
static func _bosses() -> String:
	var text := "\n\n[b]Bosses[/b]: the monster at the end of a dungeon. A boss is slow and hits very hard: every move it opens with has a long startup and a long recovery, so you can see it coming and punish it. It only flinches from big Supers. [b]Telegraph[/b]: before a boss swings, the floor shows where it will land, a red lane or ring that fills as the move winds up; a gold ring means the move hurts nobody but does something else (a roar, a call for help). Monsters' heavy attacks and Skills are painted the same way for at least 0.6 s: step out of the red shape to avoid the blow; quick swings are not painted. [b]Phases[/b]: the notches on a boss's Health bar are health points where it does something new, such as calling its soldiers or roaring itself into a rage; it finishes what it is doing first. [b]Ward[/b]: a Barrier over the boss's Health bar, fed by its living soldiers: kill them to let it run dry. [b]Bombs[/b]: a thrown or planted bomb lands where the ring shows and bursts when its fuse runs out, hurting everyone in the ring, so step out of it. [b]Guard[/b]: some moves hold a shield up (the Grave Knight's Shield Wall): hits from the front bounce off and do nothing, so walk around it. [b]Rising bones[/b]: a boss that falls into a pile of bones (the Bone King) takes several hits to break and, if you are too slow, gets up with half his Health and calls the dead, a few times."
	for id in BOSS_ORDER:
		var unit: UnitData = load(UNITS_DIR + "%s.tres" % id)
		text += "\n[b]%s[/b]: %s" % [unit.display_name, unit.description]
	return text


static func _races_in_order() -> Array[RaceData]:
	var out: Array[RaceData] = []
	var ids := PackedStringArray()
	for f in DirAccess.get_files_at(RACES_DIR):
		if f.ends_with(".tres"):
			ids.append(f.get_basename())
	for id in RACE_ORDER:
		if ids.has(String(id)):
			out.append(load(RACES_DIR + "%s.tres" % id))
	for id in ids:
		if StringName(id) not in RACE_ORDER and load(RACES_DIR + "%s.tres" % id) is RaceData:
			out.append(load(RACES_DIR + "%s.tres" % id))
	return out


const BOSS_ORDER: Array[StringName] = [&"goblin_warlord", &"goblin_hexmaster", &"goblin_bomb_king",
	&"skeleton_bone_king", &"skeleton_lich", &"skeleton_grave_knight", &"orc_warchief", &"troll_mountain", &"demon_forgelord",
	&"dragonkin_wyrm", &"orc_bonecaller", &"orc_siegebreaker", &"troll_bog", &"troll_frost", &"demon_ashwitch",
	&"demon_pitwarden", &"dragonkin_ember", &"dragonkin_frost"]


static func _units_in_order() -> Array[UnitData]:
	var out: Array[UnitData] = []
	for id in UNIT_ORDER:
		out.append(load(UNITS_DIR + "%s.tres" % id))
	return out


static func _kingdom(h: Color) -> String:
	return _section("Your Kingdom: what to do", h, "Your castle is where you get ready, and the Dungeon and Survivor mode are where you grow.") + """[b]The loop[/b]: fight in a Dungeon or Survivor mode, take the XP and loot, wear the gear and spend your levels in the castle, then go deeper. Levels go from 1 to 30.
[b]Where things are[/b]: the [b]Armory[/b] holds your gear; the [b]Skill book[/b] picks your Skills; the [b]Trainer[/b] spends your levels; the [b]Celestial Blacksmith[/b] makes gear stronger (his top levels can destroy a piece, unless you pay gold to insure the try) and the [b]Kingdom Bank[/b] stores pieces; the [b]Wardrobe[/b] switches characters; the [b]Timeline Manager[/b] in the Clock tower brings beaten field bosses back; the [b]Gambler[/b] in the Tavern sells a piece of gear for gold, in the slot you pick (from level 5); the [b]training pen[/b] tests your build on a dummy; the [b]Herald[/b] takes you online. The castle is one open place in six quarters round the well square where you arrive: the Keep in the north, the Work yards in the north-west, the Friends' yard (the Herald's tower and the tiltyard) in the north-east, Fighters' row in the west (the training pen, the Armory, the barracks), the Market in the east (the Smithy, the Tavern, the Bank) and the Gates in the south (the Descent, the sally port, the Clock tower and the big [b]Open World gate[/b] in the south wall, open from level 3 or your first loot: one press, then Go).
[b]Weapon Master[/b]: south of the road in Fighters' row. Each weapon family has 3 Combo enders (the chain's third hit) and 3 Uniques, equally strong with different purposes. You never need to touch them: the weapon plays with its own moves. All of them are open from the start; he equips the ones you pick for your main hand. Picks are free and change any time.
[b]Quests[/b]: the Quests button in the menu (Esc) opens a chain of %d quests that walks you through the whole Kingdom, from the tutorial to a level 30 character in maxed out gear, and the top of the screen names the one to do now. Finished quests pay a little gold and a few jewels. Side quests for friends (Online, co-op, the Duel Pit) never hold the chain up. Progress is saved with each character.
[b]Kingdom level, Renown and the Treasury[/b]: everything that grows besides a character belongs to the Kingdom (alone, a Kingdom of one). A fighter below the highest level also gives the Kingdom %d%% of the XP it earns as [b]Renown[/b], and experience earned at the highest level is not lost: it becomes Renown (%d%% of it). A field boss gives %d Renown and a god %d. A character hands its Renown in when it walks into the courtyard. Leaving Kingdom level L takes %d x L Renown, up to level %d, and each level pays every member a jewel (a pick of %d kinds) at the [b]Kingdom Bank[/b]'s Treasury page, which a member who joins later can still take. The page also holds the [b]Treasury[/b]: members give gold (%s), it never goes back to a purse, it is kept for soldiers and buildings to come, and its ledger shows the last %d lines. Nothing here is needed to reach level 30.
[b]Party colors[/b]: in an Online party every player has a color (Blue, Green, Violet or Ice). It rings your spot at the gate, your teammates' names and their minimap dots, and a ring under your feet and a line in the corner show yours.
[b]The tour[/b]: the Helper (west of where you arrive) walks you through all of this in the Kingdom tour, and teaches the fighting in its three levels. You can take them again any time.""" % [QuestBook.main_chain().size(), KINGDOM_CONFIG.renown_share_percent, KINGDOM_CONFIG.xp_renown_percent, KINGDOM_CONFIG.field_boss_renown, KINGDOM_CONFIG.god_renown,
		KINGDOM_CONFIG.renown_per_level, KINGDOM_CONFIG.max_level, KINGDOM_CONFIG.reward_choices,
		", ".join(KINGDOM_CONFIG.gift_sizes.map(func(g): return str(g))) + " gold",
		KINGDOM_CONFIG.ledger_lines] + "\n"


## The castle (docs/design/castle.md), numbers read from CastleConfig.
## The realm map (docs/design/realm.md): numbers from the realm's data.
static func _realm(h: Color) -> String:
	var c := REALM_CONFIG
	var plain := c.pay_of(0)
	return _section("The realm", h, "The map table in the keep's great hall shows the land around your castle. Take it from the races and it pays the Kingdom gold.") + """[b]The map[/b]: %d territories, six in each of the six lands, with the race's [b]capital[/b] in the middle of its land. The whole Kingdom shares one map.
[b]Taking land[/b]: you may attack a territory that touches your castle or land you hold. An attack is a siege: your army and you push the three lanes to [b]their[/b] gate. Break it and the land is yours; soldiers who fall are lost. The skulls on a territory's card show how hard it is, from 1 at the rim to 5 at a capital. One attack at a time.
[b]Gold[/b]: each territory pays %d gold an hour into its chest (a market town twice that, a capital four times), also while you are away, for up to %d hours. [b]Collect[/b] at the map empties every chest into the treasury.
[b]How much land[/b]: the Kingdom holds at most %d territories plus its Keep's level, so a bigger castle means a bigger realm.
[b]Upgrades[/b]: each held territory has three tracks of %d levels, bought at its card with gold and goods and capped by the Keep's level. [b]Yield[/b] pays %d%% more gold a level and the land's goods by the hour (farmland Food, forest Timber, hills Stone, a shrine Renown). [b]Fort[/b] is its wall and gate. [b]Garrison[/b] is soldiers who live there, apart from your army. A sworn fighter stationed as [b]governor[/b] leads its defence and the land pays %d%% more.
[b]Hold[/b]: the ring round a territory's banner, 0 to %d. It starts at %d, rises %d a day and %d when a raid is beaten. Land is lost only when Hold reaches 0; it goes back to the race and each track drops a level.
[b]Raids[/b]: the races strike back at [b]border[/b] land, the land that still touches theirs: at most one raid a day, announced %d hours ahead on the map, as hard as that land was to take. Ride out with [b]Defend[/b] and play it, or let the land hold itself: its defence (%d a Fort level, %d a Garrison level, %d for a governor) is weighed against the raid (%d for each skull). A lost raid costs %d Hold and half the gold waiting there. Land with no race beside it is never raided.
[b]The Steward's advice[/b]: the line at the foot of the map names the best thing to do now, and its button does it.
""" % [c.territory_count(), plain, c.chest_hours, c.land_limit(0), c.max_track_level, c.yield_percent_per_level, c.governor_percent,
	c.hold_max, c.hold_start, c.hold_per_day, c.hold_beaten, c.raid_notice_hours, c.defence_per_fort, c.defence_per_garrison, c.defence_governor, c.strength_of(1), c.hold_lost]


## Trades (docs/design/trades.md, step 1). No numbers here: the pay rules and their numbers are the trade config's.
static func _trades(h: Color) -> String:
	return _section("Trades", h, "Work in the castle's yards and your Kingdom grows: goods for the stores, time off the order, Renown. It never makes anyone stronger in a fight.") + """[b]The yards[/b]: the threshing floor (Food), the woodyard (Timber), the stoneyard (Stone) and the scaffold (the order being built) stand in the Work yards, the north-west quarter, open to everyone from the start.
[b]Working[/b]: stand in a yard and press Interact. Every stroke takes about two seconds; a ring closes, and a second press while it is in the bright band makes a [b]clean[/b] stroke that pays more. Walking away or Dodge stops the work.
[b]Trades[/b]: the Field hand (the three yards), the Builder, the Cook, the Angler, the Merchant, the Armourer and the Smith grow by use, and the level belongs to your whole family, not one fighter.
[b]Friends[/b]: each friend working the same yard adds to everyone's pay there.
[b]Leave a hand[/b]: a shift at a yard that works while you are away, slower than working by hand; it is settled when you next look.
[b]This week[/b]: the throne's second page shows each member's Renown from fights, goods gathered, time built, feasts cooked, gold, siege kits and tempered steel.
[b]The Cook[/b]: at the hearth before the Cookhouse in the Work yards, press Interact and stir. Each stroke takes Food from the stores; when the pot is full it becomes a feast of four servings on the long table (at most three wait, and they never spoil). Pick the dish with the Special 1 button before the first stroke: a higher cook level opens more dishes, never stronger ones. The Cook levels by use, like the other trades.
[b]The Angler[/b]: the fish pond in the Work yards pays Food into the stores at the Farm's first level rate, with or without a Farm.
[b]The Merchant[/b]: the stall in the Market pays gold into the treasury, more for each market town the Kingdom holds on the map (a capital counts twice).
[b]The Armourer[/b]: the bench in the Work yards turns Timber and Stone into siege kits, at most three waiting. The next siege uses them all: a stronger gate in a defence and harder-hitting Kingdom archers in any siege. Never a stronger fighter.
[b]The Smith[/b]: the forge in the Work yards turns Timber and Stone into tempered steel, at most five waiting. The Celestial Blacksmith spends one steel on a free Recut of a piece (the gold stays home): another play style, never more power. A unique keeps its cut.
[b]Feasts[/b]: press Interact at the long table to eat one serving. You are fed with that dish, shown beside the Kingdom chip, and your next run pays a little more: Stew gold in chests, Pie goods in carts, Roast XP, Honey cake Renown. The dish is used up when that run pays, and eating again replaces it. It never changes a fight.
""" + "\n"


static func _castle(h: Color) -> String:
	var c := CASTLE_CONFIG
	var top := CastleConfig.MAX_LEVEL
	return _section("The castle", h, "In the keep's great hall, open at its front, the Kingdom grows its goods and its buildings.") + """[b]The great hall[/b]: the keep, up the road from the well square at the castle's north end, is open from level %d (the Marshal comes at level %d). Inside, the Steward watches three stations. The [b]throne[/b] shows the Kingdom's name, level, Renown, treasury and ledger, the reward to claim and who may do what. The [b]castle table[/b] is a model of the castle, a piece for each building that grows as it is built; pick one to see what it does and to build or upgrade it. The [b]roll of fighters[/b] is where you swear your fighters in. Nothing here is needed to reach level 30.
[b]Goods[/b]: [b]Food[/b], [b]Timber[/b] and [b]Stone[/b], beside gold. They belong to the Kingdom, never to a character. The Farm, the Lumber camp and the Quarry make them by the hour (%d to %d an hour for a Farm's food, from level 1 to %d), also while you are away, up to what the Storehouse holds (%d of each at level 1, %d at level %d). Being away is never punished: the stores only stop growing when they are full. Every chest from a dungeon, a land, a Survivor run, the Deep or a siege also carries a cart of goods home by the monsters' level, so playing always beats waiting; what does not fit the Storehouse is lost.
[b]Buildings[/b]: eight, each up to level %d, paid for with timber, stone and gold from the Kingdom's stores. Levels 1 to 3 are built at once; the next take time (see [b]Orders[/b]). The [b]Keep[/b] caps every other building, and the Kingdom's level caps the Keep. The [b]Farm[/b], [b]Lumber camp[/b] and [b]Quarry[/b] make the goods. The [b]Storehouse[/b] sets how much of each the Kingdom can hold. The [b]Barracks[/b] make soldiers fight %d level higher for every %d building levels and cost %d%% less gold for each. The [b]Walls and gate[/b] make the gate hold %d%% more for each level in a siege. The [b]Watchtower[/b] puts archers on the wall: %d at level %d. Buildings make no gold.
[b]Orders[/b]: from level 4 up a level takes time (%s for level 4, %s for level %d). It is paid when you place the order. One crew works one order at a time, %d more wait in the queue, and a second crew comes at Keep %d. The crew works while you are away, and every chest you open takes %d minutes times its depth off the running order. Called off before it starts, an order pays everything back; under way, %d%%.
[b]The estate[/b]: outside the walls are %d plots (they open at Keep %s) for %d outbuildings of %d levels, and a Kingdom cannot have them all. The [b]Mill[/b], [b]Sawmill[/b] and [b]Stonemason[/b] make %d%% more Food, Timber and Stone for each level; the [b]Granary[/b] holds %d%% more; the [b]Stables[/b] put %d%% more goods in every cart; the [b]Workshop[/b] takes %d%% off every order's time; the [b]Infirmary[/b] brings back %d%% of the fallen of a won siege for each level (at most %d%% with the Great Tree); the [b]Market[/b] swaps one good for another, %d for %d at level 1 up to %d for %d at level %d. An outbuilding of level L needs Keep %d x L. Clear a plot and half its timber and stone come back.
[b]Hiring[/b]: a soldier costs food as well as gold (Grunt %d, Archer %d, Champion %d, Elite %d food), spent once when he is hired. There is no upkeep and nobody deserts.
[b]Who may do what[/b]: every member gives gold, hires soldiers, builds, swaps goods at the Market and spends Great Tree points; only admins call off orders, clear plots, take tree points back and manage the roster. In a Kingdom of one you are the admin.
[b]Sworn fighters[/b]: on the roll, each member swears in up to %d of their characters of level %d or more. In a siege the Kingdom's sworn fighters lead the two side lanes, played by the AI with their gear and Skills as they were when sworn in; swear one again to renew it. A sworn fighter is not locked: you can still play it.""" % [
		CourtyardLayout.OPEN_LEVEL, Marshal.OPEN_LEVEL, c.production_at(&"food", 1), c.production_at(&"food", top), top, c.storage_at(1), c.storage_at(top), top,
		top, 1, c.barracks_levels_per_soldier_level, c.barracks_gold_percent_per_level, c.gate_percent_per_level, c.archers_at(top), top,
		RealmAdvice.time_text(c.castle_build_seconds(4)), RealmAdvice.time_text(c.castle_build_seconds(top)), top, c.queue_size, c.second_crew_keep,
		c.chest_seconds_per_depth / 60, c.cancel_running_refund_percent,
		c.plots(), ", ".join(c.plot_keep.map(func(k): return str(k))), CastleConfig.OUTBUILDINGS.size(), CastleConfig.MAX_OUT_LEVEL,
		c.out_percent_per_level(&"mill"), c.out_percent_per_level(&"granary"), c.out_percent_per_level(&"stables"), c.out_percent_per_level(&"workshop"),
		c.out_percent_per_level(&"infirmary"), c.fallen_cap_percent, int(c.swap_rate(1).give), int(c.swap_rate(1).get),
		int(c.swap_rate(5).give), int(c.swap_rate(5).get), CastleConfig.MAX_OUT_LEVEL, c.keep_per_out_level,
		c.food_of(&"grunt"), c.food_of(&"archer"), c.food_of(&"champion"), c.food_of(&"elite"), c.sworn_limit, c.sworn_min_level] + "\n" + _great_tree()


## The Great Tree's paragraph for the castle page, from PassiveTreeConfig.
static func _great_tree() -> String:
	var t: PassiveTreeConfig = PassiveEffects.CONFIG
	var names: Array[String] = []
	for b in t.branches:
		names.append("[b]%s[/b] (%s)" % [b.name, str(b.mode).to_lower()])
	return "[b]The Great Tree[/b]: the tapestry behind the throne shows once the Kingdom has a point or one of your characters reached level %d. There is [b]one tree for the whole Kingdom[/b], and every member gains from what it holds. The Kingdom earns [b]%d points[/b] for each of its levels, which Renown raises. There are %d branches, one for each way of playing: %s. A branch has five or six passives of %d ranks, one point a rank, and a passive opens when the one above it has %d ranks. No passive makes you stronger: they only make play pay better or cost less (more rare gear, jewels and gold, cheaper troops and repairs, better odds at the Blacksmith and the Gambler, more XP under level %d, more Bank slots). Any member spends the points; an admin's [b]Refund[/b] takes every point back, free, at any time, and [b]Recommended[/b] spends the waiting points evenly. A leaf on the throne room door shows while a point waits. Nothing needs a point.\n" % [
		t.open_level, t.points_per_kingdom_level, t.branches.size(), ", ".join(names), PassiveTreeConfig.MAX_RANK, t.gate_ranks, StatRules.new().max_level]


static func _battles(h: Color) -> String:
	var b := BATTLE_CONFIG
	var top := b.max_threat
	var spoils: PackedStringArray = []
	var repairs: PackedStringArray = []
	for t in range(1, top + 1):
		spoils.append(str(b.spoils_of(t)))
		repairs.append(str(b.repair_of(t)))
	return _section("Battles", h, "The Kingdom hires soldiers, and you lead them in the field to keep the castle gate standing.") + """[b]The army[/b]: the Kingdom's soldiers belong to the Kingdom, not to a character. Alone, a Kingdom of one. The [b]Marshal[/b], at his map table on the training yard (from level %d), hires them with the Kingdom's [b]treasury[/b] gold only, never a purse: Grunt %d gold, Archer %d, Champion %d, Elite %d. The army holds at most %d soldiers (%d battalions of %d); Archers at most one in %d, and one Elite for each battalion. Dead soldiers are gone and must be hired again; the survivors stay.
[b]A siege[/b]: the Marshal's Defend button sends you to the field outside your gate. A race lays siege, in waves (%d to %d of them, by threat) that end on a [b]warlord[/b], a named Fighter of that race with a war band. You and your soldiers fight on three lanes in front of the gate. Your soldiers stand in battalions on the lanes and answer your orders; you fight with your own fighter.
[b]Orders[/b]: [b]Push[/b] sends the soldiers up their lane to meet the enemy, [b]Hold[/b] keeps them on their line before the gate, and [b]Fall back to me[/b] brings them to you. Hold the Order button (R on the keyboard, a click of the right stick on a gamepad) and push the move direction: up for Push, left or right for Hold, down for Fall back; let go to give it. A tap with no direction passes to the next order. The keys 1, 2 and 3 give one at once, and touch has three buttons of its own. Your soldiers hold until you say otherwise.
[b]With friends[/b]: in an Online Kingdom, up to three friends standing round the Marshal's map table ride out together when one presses Defend. The one who pressed leads the middle lane, the others the left and right lanes; each gives orders to their own lane's soldiers, a label under the order icon says which lane is yours, and a lane with no player keeps its sworn fighter. Fall in the field and a friend can break your tombstone. A friend who leaves hands their lane to its soldiers. The Kingdom has one army and one gate: it is settled once, and each friend gets their own chest and XP.
[b]The gate[/b]: the castle gate has a strength bar at the top of the screen, and an arrow on the screen's edge points to it when it is out of view. Only the enemy can hurt it. If it falls, or the clock of %d minutes runs out and the final push breaks it, the siege is lost. If you fall, your soldiers run to raise you; if nobody does in %d seconds, the siege is lost.
[b]Threat[/b]: threat 1 to %d. The attackers are your level plus the threat, and a higher threat brings more waves, Champions and Elites, and a stronger gate to hold. A win opens the next threat, and you can fight any threat you have opened.
[b]A win pays[/b]: spoils of a full army's cost paid into the treasury (%s gold for threats 1 to %d), Renown for the Kingdom (%s) and a chest for you, with XP. [b]A loss costs[/b]: the soldiers that died, and a repair bill taken from the treasury (%s gold for threats 1 to %d, never more than the treasury holds). Giving up counts as a loss. Nothing here is needed to reach level 30.""" % [
		Marshal.OPEN_LEVEL, b.price_grunt, b.price_archer, b.price_champion, b.price_elite, b.army_cap(), b.max_battalions,
		b.battalion_size, b.archer_one_in, b.waves_of(1), b.waves_of(top), b.clock_ticks / CombatSim.TICKS_PER_SECOND / 60,
		b.tombstone_ticks / CombatSim.TICKS_PER_SECOND, top, ", ".join(spoils), top,
		", ".join(b.renown_per_win.map(func(n): return str(n))), ", ".join(repairs), top] + "\n"


static func _dungeons(r: StatRules, h: Color) -> String:
	var x := XP_CONFIG
	var ranks := PackedStringArray()
	for rank in [&"grunt", &"champion", &"elite", &"fighter", &"boss"]:
		ranks.append("%s %d" % [String(rank).capitalize(), x.rank_xp_per_level[rank]])
	var text := _section("Dungeons, experience and chests", h, "Dungeons are where you earn experience and loot, and the Armory and the Kingdom Bank keep what you win.") + """The Descent, in the Gates south-east of the well, leads to the gate hall, where the [b]Gatekeeper[/b] picks a dungeon, its [b]level[/b] (the layout and which monsters appear) and the [b]monster level[/b] (how strong they are; the party's average unless you change it). In Online mode everyone standing in the hall goes down together (four at most): you all play the same dungeon, each with your own chest and experience.
[b]Experience[/b]: every kill gives XP, the monster's rank times its level (%s per level; a mini-boss is worth %d%%), shared evenly by the whole party. It changes by %d%% for each level the monster is above you (or below), never under %d%% or over %d%%. You keep the XP of kills even if you fall. Going from level L to L + 1 takes %d x L XP (the first two levels take less), up to level %d.
[b]Level up[/b]: when XP raises your level, visit the [b]Trainer[/b] at his rack in your castle's training yard (by the pen's gate): [b]Level stats[/b] spends the %d stat points of each level (levels give stats only: Skills come with your archetype's starting kit and, later, from Skill quests).
[b]Reset points[/b]: the Trainer also takes back every stat point you have spent so you can spend them all again however you like. It is free for now, and the Skills you have learned are never taken back (one whose stats you no longer meet stays locked until you meet them).
[b]The exit gate[/b]: once the monsters of the last room are dead, the giant gate at the end of the room opens. Walk out through it (stand at it and press Use, or leave from the menu) and the run's loot is paid out; when you arrive in the courtyard a [b]loot summary[/b] shows everything you got. Survivor mode ends the same way. The loot holds gear (Uncommon and Rare pieces come with attributes), jewels and gold, goes to your [b]Armory[/b], which has no limit and gives %d x the monster level x the dungeon level in XP, not shared. The monsters' level sets the gear's tier and the size of the gold, and how deep you went the rarity and the jewels, the same in dungeons, the lands and Survivor mode; your own level changes nothing.
[b]Gold[/b] from mini-bosses is kept only if the dungeon is cleared.
[b]Combat options[/b]: in Settings (the Combat options tab) or from the [b]Trainer[/b] in the courtyard, pick which kinds of attack the game fires for you, in every mode: Combo, Unique, Specials and Supers, one box each. [b]Manual[/b] automates nothing (the default), [b]Survivor[/b] everything but the Super, [b]Fully[/b] everything, and [b]Custom[/b] is any other mix. An automated kind only goes off while an enemy is in range (a heal when it would heal) and its button does nothing. Moving, dashing and blocking are never automated. One setting for the whole account, and you can change it in the middle of a run.

[b]Survivor mode[/b]: the sally port's Warden in the courtyard. 20 minutes on open ground against endless monsters of the six races, act by act, a boss at the end of each; the last boss's death wins. It plays by your Combat options (the Survivor preset: your Combo, Unique and Specials fight by themselves while you move, dash, block and fire the Super). Kills drop soul shards, and each run level is a pick of 3 cards (a new Special, an upgrade, a stat, Magnet, Second Breath) for that run only. XP, gold, and after 5 minutes a chest.
[b]The Armory[/b] is your account's one normal chest, in your castle's courtyard: the loot from your runs lands in it, every character shares it (no limit on pieces), and you can wear anything in it from its Equipment tab (what it replaces goes back in). Your jewels are in it too (the Celestial Blacksmith uses them). Stat requirements still lock a piece until you meet them.
[b]The Kingdom Bank[/b] is a stone strongroom in your castle's courtyard, in the Market east of the well, for what you don't want (%d pieces, gear only, no gold). In a Kingdom on the game server it belongs to the Kingdom: every member puts pieces in and takes them out of the same bank, and the server moves each piece, so two members can't take the same one. In your own castle it is yours, shared by your characters. Pieces move between it and your [b]Armory[/b], one press each; a full chest keeps the piece where it was, and nothing is sold. The Armory is the account's, the Kingdom Bank is the Kingdom's.""" % [
		", ".join(ranks), x.mini_boss_percent, x.difference_percent_per_level, x.difference_min_percent,
		x.difference_max_percent, x.xp_to_next_per_level, r.max_level,
		r.stat_points_per_level, x.chest_xp_per_level,
		CHEST_CONFIG.kingdom_capacity]
	return text + _deep(h)


## The Deep (docs/design/the-deep.md), numbers read from DeepConfig.
static func _deep(h: Color) -> String:
	var d := DeepRules.CONFIG
	return _part("The Deep", h) + """At level %d, with the Dragon's Roost cleared, the Gatekeeper opens the [b]Deep[/b], a climb of [b]Depths[/b]. A Depth is one boss floor of a dungeon drawn at random from the six, with monsters at level %d plus the Depth (Depth 1 is level %d), and a [b]sand clock[/b] on the HUD: %d minutes. Clear it before the sand runs out and the next Depth opens; clear it late and the chest still pays, but nothing opens. A fall ends the run and the Depth stays open.
From Depth %d every pack holds an [b]Elite[/b], and one Grunt in %d is a Champion. Every %dth Depth ends on the boss and a [b]Race Fighter[/b] together.
[b]Pay[/b]: the chest of a boss floor at the monsters' level (gold is %d x that level), %d more jewel roll at Depth %s, the boss's unique at double the chance on every %dth Depth, and a [b]Jewel of Chaos[/b] the first time you clear each Depth. [b]Curses[/b]: from Depth %d a Depth carries one curse drawn from its seed (two from Depth %d): %s. The Gatekeeper's card shows it, and a cursed Depth pays %d%% more gold per curse and %d more jewel roll. [b]This week's Depth[/b]: under Advanced, a run at Depth %d on the seed of the week (the same floor for everyone, Monday to Sunday UTC); your best time of the week is kept on your character, and an Online Kingdom keeps its best %d times on a board the Gatekeeper's card lists. A [b]roaming Race Fighter[/b] walks the floor from Depth %d and hunts you once it sees you. Your best Depth shows on your banner. Go enters the highest Depth you have open; a lower one is picked under Advanced. A party plays the lowest Depth open to all its members. The Deep goes down to Depth %d for now; past Depth %d a first clear pays no new jewel, and from Depth %d a Depth carries two curses.""" % [
		d.open_level, d.base_level, d.base_level + 1, d.clock_ticks / (CombatSim.TICKS_PER_SECOND * 60), d.elite_from_depth,
		d.champion_every, d.fighter_every, CHEST_CONFIG.gold_per_level, d.extra_jewel_rolls,
		" and ".join(d.jewel_roll_depths.map(func(v): return str(v))), d.unique_every,
		d.curse_from_depth, d.second_curse_from_depth, ", ".join(d.curse_ids.map(func(id): return "%s (%s)" % [d.curse_name(id), d.curse_line(id).to_lower()])),
		d.curse_gold_percent, d.curse_jewel_rolls, d.weekly_depth, d.board_size, d.roam_from_depth, d.last_depth, d.first_clear_to_depth, d.second_curse_from_depth]


static func _gear_levels(h: Color) -> String:
	var t: JewelTable = GearLevels.TABLE
	var chaos_from := t.extra_jewels_from_level
	return _part("Upgrade levels and jewels", h) + """A piece of gear goes from +0 to +%d. Each [b]upgrade level[/b] Increases everything the piece gives by %d%%: a weapon's damage and the heals of its Skills, an armor piece's defense, Barrier, Delayed damage and Health (+%d is %d%%). The [b]Celestial Blacksmith[/b], at his counter in your castle's courtyard, raises it with [b]jewels[/b] from the chests, one per level:
[b]Jewel of Power[/b]: +1 to +%d, always works.
[b]Jewel of Chance[/b]: +%d to +%d, works %d%% of the time; a failure sends the piece back to +%d (a +%d piece stays +%d).
[b]Jewel of Chaos[/b]: +%d to +%d, works %d%% of the time; a failure [b]destroys the piece[/b]. Add more jewels of any kind to raise the chance (Power +%d%%, Chance +%d%%, Chaos +%d%% each), up to %d%%.
The jewel is spent whether it works or not.
[b]Insurance[/b]: before a Jewel of Chaos try you can pay gold to insure it (more for a higher tier and a higher level). The gold is spent either way, and a failure then leaves the piece as it was instead of destroying it.
[b]Jewel of Upgrade[/b] and [b]Jewel of Shuffle[/b], on the Blacksmith\'s Attributes tab: Upgrade adds one random attribute to a piece and raises its rarity by one (Normal to Uncommon to Rare); a Rare piece can\'t take it. Shuffle rerolls one attribute you pick into a new random one. They always work and are spent when used.
From +%d the piece's colors are at their most intense, from +%d a shine crosses it and from +%d it glows.""" % [
		t.max_level, t.percent_per_level, t.max_level, t.level_percent(t.max_level),
		t.intensity_until_level,
		t.intensity_until_level + 1, chaos_from - 1, t.success_percent[t.intensity_until_level], t.fail_to[t.intensity_until_level],
		t.intensity_until_level, t.intensity_until_level,
		chaos_from, t.max_level, t.success_percent[chaos_from - 1],
		t.extra_jewel_percent[0], t.extra_jewel_percent[1], t.extra_jewel_percent[2], t.max_success_percent,
		t.intensity_until_level, t.shine_from_level, t.glow_from_level] + "\n" + _cuts()


## The Cuts and set bonuses entry (docs/content/gear-cuts-spec.md): what a cut is, the set bonus, the Recut tab.
static func _cuts() -> String:
	var c: CutTable = GearCuts.TABLE
	return "[b]Cuts and set bonuses[/b]: class armor comes in cuts, one for each play style of the class. A cut adds two lines to a piece, such as Healing and Mana, as a share of a full set: %d%% to %d%% from tier 1 to tier 4 for the main line, half of that for the small one. Wear 2 or 4 pieces of one cut, whatever their tiers, for its set bonus. Your starting gear already has your class's own cut and Equip best keeps to the cut you wear most. The Celestial Blacksmith's Recut tab changes a piece to another cut of your class for %d gold a tier: its attributes, rarity and level stay. A boss unique keeps its cut." % [
		c.full_set_percent_by_tier[0], c.full_set_percent_by_tier[c.full_set_percent_by_tier.size() - 1], c.recut_gold_per_tier]
