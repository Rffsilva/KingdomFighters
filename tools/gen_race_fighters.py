#!/usr/bin/env python3
"""Writes the named Fighters of every race (data/race_fighters/<race>/<id>.tres)
and the rules that grow them with the monster level (data/race_fighters/rules.tres).

Docs: docs/design/races.md, Race Fighters. Run: python3 tools/gen_race_fighters.py
It checks every Skill is one the Fighter's weapons can use and every gem fits.
"""
import glob
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "data", "race_fighters")

# Stat weights in CharacterSheet.STAT_KEYS order: Strength, Intelligence, Precision, Spirit, Dexterity, Carry Weight.
# A fighter's archetype stat(s) take most of the points; heavy armor wants some Carry Weight.
STATS = {
    "assassin": [0, 45, 45, 0, 10, 0],
    "barbarian": [70, 0, 0, 0, 0, 30],
    "cleric": [0, 0, 0, 80, 0, 20],
    "crusader": [35, 0, 0, 35, 0, 30],
    "druid": [40, 40, 0, 0, 0, 20],
    "gladiator": [40, 0, 40, 0, 0, 20],
    "monk": [0, 0, 45, 45, 10, 0],
    "ranger": [0, 0, 85, 0, 15, 0],
    "scholar": [0, 45, 0, 45, 0, 10],
    "wizard": [0, 85, 0, 0, 0, 15],
}

# id, race, archetype, name, epithet, bio, main, off, weapon gems, armor gems, upgrade path,
# specials (6, in the order learned), supers (3), ultimates (2)
FIGHTERS = [
    # --- Goblins, the Crypt (levels 1-5) ---
    ("nix_knifewhisper", "goblin", "assassin", "Nix Knifewhisper", "the Ratcatcher",
     "Nix hunts the Crypt's rats, and anyone who steps on the Crypt's rats. Small, quiet and cold as the stones, they leave the lamp-lit corridors to the others and wait in the dark behind you.",
     "gloamfrost_spellblade", "", ["frost", "rending"], ["nimble", "fleetfoot"], "b1m",
     ["knifepoint_rush", "viper_knife", "shadewalk", "phantom_backstab", "nightblade_dance", "glacial_assassination"],
     ["nightshade_volley", "night_ambush", "deathfrost_requiem"], ["moonlit_javelin", "thousand_shadows"]),
    ("brindle_longshot", "goblin", "ranger", "Brindle Longshot", "Eyes-of-the-Marsh",
     "A goblin sniper who counts every arrow and has never admitted to missing. Brindle keeps to the far end of a room and expects you to come to them. You will not enjoy it.",
     "galewing_recurve", "", ["fleetshot", "reach"], ["nimble", "regrowth"], "a2n",
     ["hamstring_shot", "barbed_quarrel", "crippling_quarrel", "snare_line", "impaling_shot", "killshot"],
     ["opening_shot", "barbed_downpour", "hunters_requiem"], ["siege_volley", "apex_predator"]),
    ("mizzle_sparkfinger", "goblin", "wizard", "Mizzle Sparkfinger", "the Fuse-Witch",
     "The Crypt's bomb-maker turned sorcerer: Mizzle found out the fuse is optional. Loud, delighted and a little singed, they cast first and apologize never.",
     "wand", "catalyst", ["cinder", "quickcast"], ["ward", "soul_vessel"], "a1m",
     ["force_wave", "wall_of_fire", "inferno", "quickcast", "comet", "oblivion_ray"],
     ["concussion", "blazing_pyre", "dragons_breath"], ["wrath_of_the_storm", "sunlance"]),
    ("grubnok_pitbrawler", "goblin", "gladiator", "Grubnok Pitbrawler", "Ten-Teeth",
     "Grubnok won ten fights in the Crypt's bone pit and kept a tooth from each loser. Grubnok smiles a lot. The smile is the part to worry about.",
     "bloodsand_axe", "", ["rending", "executioner"], ["thorns", "steadfast"], "a1m",
     ["hamstring_cut", "sand_toss", "ankle_hook", "hatchet_fan", "death_spiral", "spectacle_of_blades"],
     ["crimson_triad", "hatchet_hail", "wall_of_hatchets"], ["blood_games", "morituri"]),
    # --- Skeletons, the Graveyard (levels 6-10) ---
    ("sir_vael_hollowheart", "skeleton", "crusader", "Sir Vael Hollowheart", "the Oathless",
     "A knight who swore to guard the Graveyard until the last of the dead was at rest, and who is now the last of the dead. Vael still keeps the oath, in the only way left.",
     "dawnbreaker", "", ["breaker", "momentum"], ["steadfast", "thorns"], "a2m",
     ["ember_toss", "binding_chain", "chastise", "brand_of_heaven", "tolling_bell", "hallowed_inferno"],
     ["chains_of_heaven", "iron_penance", "descent_of_dawn"], ["final_inquisition", "day_of_judgment"]),
    ("sister_mourn", "skeleton", "cleric", "Sister Mourn", "Bride of Bells",
     "She rings the Graveyard bell at the hour of every burial, and the bell has not stopped ringing since. Mourn means it kindly. The kindness is the dangerous part: she is here to give you the last rites.",
     "penitent_lash", "sunward_seal", ["mending", "warding_cast"], ["vitality", "medic"], "b1n",
     ["scourging_lash", "rebuking_palm", "martyrs_vow", "fetters_of_heaven", "final_rites", "celestial_judgment"],
     ["bell_of_judgment", "divine_shackles", "gates_of_dawn"], ["halo_of_judgment", "apotheosis"]),
    ("archivist_ossian", "skeleton", "scholar", "Archivist Ossian", "the Last Reader",
     "Ossian kept the Graveyard's register of the dead, name by name, and read the register aloud every night. Now they read it to you, and your name is in it.",
     "codex_of_ages", "", ["quickcast", "resonance"], ["ward", "mana_font"], "a1m",
     ["warding_word", "frostbitten_page", "beckoning_sigil", "delayed_verdict", "lance_of_scripture", "grand_treatise"],
     ["rimebound_thesis", "doomsday_clause", "winters_codex"], ["seventh_seal", "stilled_eternity"]),
    ("wen_dusthand", "skeleton", "monk", "Wen Dusthand", "Silent Reaper",
     "Wen took a vow of silence and a vow of the scythe, and death kept the second. They harvest the Graveyard's overgrowth in slow, even arcs and have never once been rushed.",
     "windreaper", "", ["swiftness", "momentum"], ["nimble", "stoic"], "b2m",
     ["crane_hook", "temple_bell", "harvest_moon", "lotus_reaping", "twin_moon_reap", "severing_moon"],
     ["monsoon_scythe", "crescent_moon_execution", "moon_reapers_pursuit"], ["nine_bells_of_heaven", "final_harvest"]),
    # --- Orcs, the Warcamp (levels 11-15) ---
    ("rukka_skullsplitter", "orc", "barbarian", "Rukka Skullsplitter", "Blood-Drum",
     "Rukka beats the war drum with a greatmaul, and the camp marches to the rhythm. When the drum goes quiet the maul is already swinging.",
     "greatmaul", "", ["breaker", "executioner"], ["thorns", "bulwark"], "a1m",
     ["trample", "clothesline", "bloodletter", "battering_shove", "rampage", "blood_frenzy"],
     ["stampede_charge", "war_drums", "wrath_of_the_ancients"], ["avalanche_of_iron", "berserkers_end"]),
    ("dagmar_redsand", "orc", "gladiator", "Dagmar Redsand", "the Pit Champion",
     "Dagmar fights for the Warcamp's coin and for the roar of the crowd, and does both well. A showman with a halberd: if the crowd cheers, you are already losing.",
     "colosseum_halberd", "", ["reach", "rending"], ["steadfast", "reprisal"], "b1m",
     ["sidestep_slash", "pit_javelin", "butchers_dance", "decapitator", "whirling_glaive", "champions_gambit"],
     ["halberd_maelstrom", "champions_charge", "bloodbath"], ["sentence_of_the_sands", "morituri"]),
    ("gorlag_barkspeaker", "orc", "druid", "Gorlag Barkspeaker", "Shaman of the Three Fires",
     "The Warcamp's shaman speaks to the old trees, and the trees answer in a voice of roots. Gorlag sells the Horde a little luck before every raid. The price is paid in other people's blood.",
     "elderthorn_spear", "", ["venom", "mending"], ["regrowth", "thorns"], "a2n",
     ["oaken_swat", "grasping_vine", "ursine_maul", "leafstorm", "felled_oak", "bramble_burst"],
     ["vine_lasso", "wolfpack_frenzy", "elder_treants_grasp"], ["call_of_the_great_herd", "avatar_of_the_wild"]),
    ("taz_ironfist", "orc", "monk", "Taz Ironfist", "Fist of the Horde",
     "Taz took the Horde's rage and bent it inward until it was a discipline. Calm, small movements, and a punch that counts the days since the last one landed.",
     "dawnfist_wraps", "", ["swiftness", "concussion"], ["nimble", "enduring"], "b1n",
     ["chain_sash", "saffron_ember", "storm_lotus", "lotus_breath", "inner_sun", "monastery_bell"],
     ["heavens_gong", "prayer_wheel", "lightning_lotus"], ["western_wind_dragon", "nine_bells_of_heaven"]),
    # --- Trolls, the Troll Caverns (levels 16-20) ---
    ("boulderhand_tuk", "troll", "barbarian", "Boulderhand Tuk", "the Mountain's Son",
     "Tuk was born holding a rock and has been throwing them ever since. He is not clever and does not need to be: he is the size of a doorway and a shield is a lid on a pot.",
     "war_hammer", "round_shield", ["breaker", "poise"], ["bulwark", "vitality"], "a1m",
     ["rock_throw", "spinning_hurl", "thick_hide", "boulder_volley", "unbreakable", "godfall"],
     ["crushing_grip", "landslide", "earth_shaker"], ["avalanche_of_iron", "mountain_toss"]),
    ("mossmother_gurl", "troll", "druid", "Mossmother Gurl", "Hag of the Bog",
     "Gurl keeps the Caverns' mushroom beds and the Caverns' secrets. She heals anything that bleeds near her, which includes the things that came to bleed on you.",
     "thornroot_cudgel", "", ["venom", "mending"], ["regrowth", "quickmend"], "b1m",
     ["thornshot", "sap_mend", "venom_barb", "thornspire", "verdant_bloom", "heart_of_the_wild"],
     ["bramble_maelstrom", "sporeburst", "moonwell_renewal"], ["verdant_cataclysm", "avatar_of_the_wild"]),
    ("old_knobb", "troll", "scholar", "Old Knobb", "the Riddler",
     "Old Knobb guards the bridge into the Caverns and asks every traveler three riddles. The scroll in his hand has the answers. He has never shown anyone the scroll and nobody who has asked has asked twice.",
     "litany_scroll", "", ["quickcast", "siphon_soul"], ["ward", "soul_vessel"], "a2m",
     ["chilling_footnote", "crawling_script", "sealing_word", "palimpsest", "gale_of_pages", "stillness_rune"],
     ["scholars_rebuke", "quill_barrage", "expulsion_clause"], ["boundless_verse", "seventh_seal"]),
    ("brom_ridgehunter", "troll", "ranger", "Brom Ridgehunter", "the Cave-Stalker",
     "Brom hunts the ridges above the Caverns with a belt of throwing knives and a patience no troll should have. He knows every shadow in the mine and he is always standing in one.",
     "kestrel_knives", "wasp_buckler", ["fleetshot", "rending"], ["nimble", "fleetfoot"], "a1n",
     ["caltrop_scatter", "leaping_kunai", "knife_ring", "tumbling_throw", "storm_of_knives", "chakram_ring"],
     ["chakram_throw", "fan_of_knives", "whirling_chakrams"], ["blade_tempest", "apex_predator"]),
    # --- Demons, the Ember Forge (levels 21-25) ---
    ("zelthara_cindermind", "demon", "wizard", "Zel'thara Cindermind", "Mistress of the Pyre",
     "Zel'thara tends the Forge's furnaces, and the furnaces tend her. She speaks softly, in perfect sentences, and every word costs the room a degree of its warmth, then returns it with interest.",
     "staff", "", ["cinder", "quickcast"], ["ward", "mana_font"], "a1m",
     ["wall_of_fire", "mana_ward", "inferno", "arcane_tether", "comet", "oblivion_ray"],
     ["blazing_pyre", "rift_strike", "falling_heavens"], ["wrath_of_the_storm", "sunlance"]),
    ("vex_silkblade", "demon", "assassin", "Vex Silkblade", "the Pact-Breaker",
     "Vex broke a contract with the Forge's masters, and was marked as the only demon who ever lived to say so. The knife is thin, the smile is thinner. The price is, you have no idea who she works for now.",
     "rimeblood_kris", "", ["rending", "executioner"], ["nimble", "fleetfoot"], "b1m",
     ["nightfrost_burst", "shadow_hook", "crimson_kris", "witchfire_knife", "rimeblade_flurry", "eclipse_step"],
     ["shadowrend", "death_lotus", "winters_verdict"], ["thousand_shadows", "the_long_night"]),
    ("karzul_oathbreaker", "demon", "crusader", "Karzul Oathbreaker", "the Hellbound Knight",
     "Karzul once guarded a heaven. Now he swings a censer on a chain through the Forge's halls, in a perfect ritual of a rite nobody believes in anymore. He still believes in it.",
     "censer_flail", "", ["cinder", "breaker"], ["steadfast", "thorns"], "a1n",
     ["flail_snap", "searing_brand", "kindle_blade", "penance_hook", "censer_comet", "hallowed_inferno"],
     ["ember_rain", "wings_of_flame", "seraphs_wrath"], ["suns_judgment", "final_inquisition"]),
    ("mammon_ledgerhorn", "demon", "scholar", "Mammon Ledgerhorn", "the Collector of Debts",
     "Mammon keeps the Forge's books, and the books say you owe. The codex is a ledger. Every spell is a line item, and every line item comes due.",
     "codex_of_ages", "", ["quickcast", "resonance"], ["ward", "soul_vessel"], "a2m",
     ["studied_focus", "searing_psalter", "sealing_word", "burning_lattice", "lance_of_scripture", "magnum_opus"],
     ["flash_annotation", "gilded_manuscript", "omniscient_index"], ["boundless_verse", "stilled_eternity"]),
    # --- Dragonkin, the Dragon's Roost (levels 26-30) ---
    ("syrah_windtalon", "dragonkin", "ranger", "Syrah Windtalon", "Skyshot",
     "Syrah rides the Roost's thermals and shoots from above. The scales are ember-bright and her arrows are quicker than the wind that carries them.",
     "galewing_recurve", "", ["fleetshot", "reach"], ["nimble", "fleetfoot"], "a2n",
     ["quickdraw", "tether_bolt", "point_blank_shot", "pinning_volley", "hunters_reprisal", "killshot"],
     ["charging_shot", "ballista_bolt", "hunters_requiem"], ["siege_volley", "apex_predator"]),
    ("drakkon_scalewarden", "dragonkin", "barbarian", "Drakkon Scalewarden", "Wyrm-Shield",
     "Drakkon is the Roost's gatekeeper, and he is the gate. Scales like plate, a hammer like a landslide, and a shield that has turned back three armies and one very confident dragon.",
     "war_hammer", "round_shield", ["breaker", "executioner"], ["bulwark", "thorns"], "a1m",
     ["clothesline", "fault_line", "hammer_sweep", "meteor_hammer", "worldbreaker", "giant_hurl"],
     ["skull_cracker", "colossus_swing", "titan_toss"], ["mountain_toss", "berserkers_end"]),
    ("sunjael_dawnscale", "dragonkin", "cleric", "Sunjael Dawnscale", "the Flame-Priest",
     "Sunjael tends the Roost's sacred hearth. The flame they carry never goes out, and they say the dragon who lit it never really left.",
     "penitent_lash", "sunward_seal", ["mending", "cinder"], ["vitality", "medic"], "a1m",
     ["halo_toss", "lance_of_dawn", "votive_flames", "dawnbreaker_beam", "wrathful_sun", "wings_of_wrath"],
     ["spear_of_the_sun", "sacrament_of_flame", "gates_of_dawn"], ["lance_of_heaven", "apotheosis"]),
    ("ilvane_frostbrand", "dragonkin", "wizard", "Ilvane Frostbrand", "the Winter Wyrmling",
     "Ilvane hatched in the Roost's coldest cave, and never learned that dragons are meant to be warm. A frost wyrmling in a robe: the room gets quiet when she enters, and then colder.",
     "wand", "catalyst", ["frost", "quickcast"], ["ward", "soul_vessel"], "a1m",
     ["frost_snare", "frost_nova", "hailstorm", "rime_shard", "frost_ray", "oblivion_ray"],
     ["glacial_wave", "polar_vortex", "event_horizon"], ["winters_lance", "wrath_of_the_storm"]),
]

GEM_FACE = {}
for block in open(os.path.join(ROOT, "data/gems/gem_table.tres")).read().split("[sub_resource")[1:]:
    gid = re.search(r'id = &"(\w+)"', block)
    face = re.search(r"face = (\d)", block)
    if gid and face:
        GEM_FACE[gid.group(1)] = int(face.group(1))


def find_one(pattern):
    hits = glob.glob(os.path.join(ROOT, pattern))
    return hits[0] if hits else None


def weapon_classes(family):
    """The weapon classes (1 melee, 2 magic, 3 holy, 4 ranged) of the family's tier 2 weapon."""
    path = find_one("data/weapons/*/%s.tres" % family)
    if path is None:
        sys.exit("no weapon %s" % family)
    text = open(path).read()
    out = set()
    for cls, key in ((1, "melee"), (2, "magic"), (3, "holy"), (4, "ranged")):
        if re.search(r"^%s = true" % key, text, re.M):
            out.add(cls)
    return out


def skill_path(kind, name):
    sub = {"special": "specials", "super": "supers", "ultimate": "supers"}[kind]
    path = "data/%s/%s.tres" % (sub, name)
    if not os.path.exists(os.path.join(ROOT, path)):
        sys.exit("no Skill %s" % path)
    return path


def skill_class(path):
    m = re.search(r"^required_class = (\d)", open(os.path.join(ROOT, path)).read(), re.M)
    return int(m.group(1)) if m else 0


def pool_check(archetype, kind, name):
    import json
    pool = json.load(open(os.path.join(ROOT, "data/skill_pools.json")))[archetype][kind]
    if not any(p.endswith("/%s.tres" % name) for p in pool):
        print("  note: %s is not in %s's %s pool" % (name, archetype, kind))


def write_fighter(f):
    (fid, race, arch, name, epithet, bio, main, off, wgems, agems, upath, sp, su, ul) = f
    classes = weapon_classes(main) | (weapon_classes(off) if off else set())
    ext = []
    refs = {}

    def ref(path):
        if path not in refs:
            refs[path] = "s%d" % len(refs)
            ext.append('[ext_resource type="Resource" path="res://%s" id="%s"]' % (path, refs[path]))
        return refs[path]

    lists = {}
    for kind, names in (("special", sp), ("super", su), ("ultimate", ul)):
        items = []
        for n in names:
            p = skill_path(kind, n)
            c = skill_class(p)
            if c and c not in classes:
                print("  %s: %s needs class %d, weapons give %s" % (fid, n, c, sorted(classes)))
            pool_check(arch, kind, n)
            items.append('ExtResource("%s")' % ref(p))
        lists[kind] = "[%s]" % ", ".join(items)
    for g, want in [(g, 0) for g in wgems] + [(g, 1) for g in agems]:
        if GEM_FACE.get(g) != want:
            sys.exit("%s: gem %s is not a %s gem" % (fid, g, "weapon" if want == 0 else "armor"))
    lines = ['[gd_resource type="Resource" script_class="RaceFighterData" format=3]', "",
             '[ext_resource type="Script" path="res://scripts/sim/race_fighter_data.gd" id="1_script"]',
             '[ext_resource type="Script" path="res://scripts/sim/action_data.gd" id="2_action"]']
    lines += ext
    lines += ["", "[resource]", 'script = ExtResource("1_script")', 'id = &"%s"' % fid, 'race = &"%s"' % race,
              'archetype = &"%s"' % arch, 'display_name = "%s"' % name.replace('"', '\\"'),
              'epithet = "%s"' % epithet, 'bio = "%s"' % bio.replace('"', '\\"'),
              'main_family = &"%s"' % main, 'off_family = &"%s"' % off,
              "stat_weights = Array[int](%s)" % STATS[arch],
              "weapon_gems = Array[StringName]([%s])" % ", ".join('&"%s"' % g for g in wgems),
              "armor_gems = Array[StringName]([%s])" % ", ".join('&"%s"' % g for g in agems),
              'specials = Array[ExtResource("2_action")](%s)' % lists["special"],
              'supers = Array[ExtResource("2_action")](%s)' % lists["super"],
              'ultimates = Array[ExtResource("2_action")](%s)' % lists["ultimate"],
              'upgrade_path = "%s"' % upath]
    path = os.path.join(OUT, race, fid + ".tres")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, "w").write("\n".join(lines) + "\n")
    return "data/race_fighters/%s/%s.tres" % (race, fid)


def write_rules(paths):
    lines = ['[gd_resource type="Resource" script_class="RaceFighterRules" format=3]', "",
             '[ext_resource type="Script" path="res://scripts/sim/race_fighter_rules.gd" id="1_script"]',
             '[ext_resource type="Script" path="res://scripts/sim/race_fighter_data.gd" id="2_data"]']
    for i, p in enumerate(paths):
        lines.append('[ext_resource type="Resource" path="res://%s" id="f%d"]' % (p, i))
    lines += ["", "[resource]", 'script = ExtResource("1_script")',
              'fighters = Array[ExtResource("2_data")]([%s])' % ", ".join('ExtResource("f%d")' % i for i in range(len(paths)))]
    open(os.path.join(OUT, "rules.tres"), "w").write("\n".join(lines) + "\n")


def main():
    os.makedirs(OUT, exist_ok=True)
    paths = [write_fighter(f) for f in FIGHTERS]
    write_rules(paths)
    print("Wrote %d Fighters" % len(paths))


if __name__ == "__main__":
    main()
