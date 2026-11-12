#!/usr/bin/env python3
"""Writes the Deepmoss (the troll lands, docs/design/troll-lands.md): the four field bosses Mossback, Boulderchin, Old
Greasetooth and Stalagmaw, the god Ulgrim, their helpers (moss patch, boulder, cauldron, grease blob), the region
data (data/world/regions/deepmoss.tres, ulgrim_arena.tres) and the god's numbers (data/world/gods/ulgrim.tres). The
signature mechanics are not data: they are `TrollBoss` and `UlgrimFight` (scripts/sim/); this file writes the kits
(weapon, Skills, AI) and the Health. Every number is a **Proposed** baseline.

  python3 tools/gen_troll_lands.py
  python3 tools/gen_boss_motions.py        # then, for the moves' motions (MAP has their ids)

Built on the helpers of gen_goblin_bosses.py and gen_late_bosses.py (slow, telegraphed, heavy hitting).
"""
import os
import re
import shutil
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_goblin_bosses import (ROOT, STATUS, TELEGRAPH, Res, action, ai, buff, melee, name, phase,  # noqa: E402
                               projectile, unit, weapon)
from gen_late_bosses import insert_after, kit  # noqa: E402

# Health: a troll at 100% of the race has 784 Health at level 21 (measured); the fight lasts `target` seconds for one
# player who deals ASSUMED_DPS a second (Proposed: tune with a bot sim, docs/todo.md).
HEALTH_PER_100_PERCENT = 784
ASSUMED_DPS = 70
TARGET_SECONDS_SOLO = 900

# The art of each boss's four pieces (helm, gloves, chest, pants): models of their own in tools/lowpoly/troll_boss_armor.py.
PIECES = {"mossback": ("mossback_crown", "mossback_gauntlets", "mossback_plate", "mossback_greaves"),
          "boulderchin": ("boulderchin_brow", "boulderchin_gauntlets", "boulderchin_plate", "boulderchin_greaves"),
          "greasetooth": ("greasetooth_pot", "greasetooth_gloves", "greasetooth_apron", "greasetooth_greaves"),
          "stalagmaw": ("stalagmaw_crown", "stalagmaw_gauntlets", "stalagmaw_plate", "stalagmaw_greaves"),
          "ulgrim": ("ulgrim_peak", "ulgrim_cairns", "ulgrim_cliff", "ulgrim_foothills")}
TITLES = {"mossback": ("Moss Crown", "Mossy Fists", "Peat Plate", "Root Greaves"),
          "boulderchin": ("Boulder Brow", "Rock Fists", "Scree Plate", "Cobble Greaves"),
          "greasetooth": ("Grease Cap", "Slick Fists", "Tallow Apron", "Grimy Greaves"),
          "stalagmaw": ("Maw Crown", "Pale Fists", "Limestone Plate", "Chalk Greaves"),
          "ulgrim": ("The Mountain's Brow", "Cairn Fists", "Mountainside", "Foothills")}
STATS = {"defense": (2, 1, 5, 2), "weight": (3, 2, 6, 3)}

MOTIONS = {}  # action id -> arm motion (see MAP in gen_boss_motions.py)


def gear(key, big=1):
    out = {}
    for i, slot in enumerate(("helm", "gloves", "chest", "pants")):
        pid = f"{key}_{slot}"
        art = PIECES[key][i]
        r = Res("ArmorData", "res://scripts/sim/armor_data.gd", f"res://data/armor/bosses/{pid}.tres")
        r.set("id", name(pid)).set("art_id", name(art)).set("display_name", TITLES[key][i]).set("slot", i).set("rarity", 0)
        r.set("soldier_gear", True).set("defense", STATS["defense"][i] * big).set("weight", STATS["weight"][i] * big)
        r.write()
        icon = os.path.join(ROOT, "art/icons/armor/%s.png")
        if art != pid and os.path.exists(icon % art):
            shutil.copy(icon % art, icon % pid)
        out[slot] = f"res://data/armor/bosses/{pid}.tres"
    return out


def moves(d, key, wid, wname, names, soldier, long=False):
    """The weapon and its 3 chain moves (names: light, medium, heavy)."""
    m = [(names[0], 30, 4, 34, 38, 28, 0, "medium"), (names[1], 42, 6, 42, 88, 34, 0, "medium"),
         (names[2], 62, 8, 56, 52, 44, 0, "heavy")]
    return kit(d, key, wid, wname, soldier, m, long=long)


def still_ai(path):
    return ai(path, aggro_range=1, spacing=0, spacing_tolerance=0, light_weight=0, medium_weight=0, heavy_weight=0,
              special_weight=0, attack_cooldown_min=9999, attack_cooldown_max=9999)


def helper(uid, title, desc, hp, size, key, w, d, speed=1):
    unit(uid, title, desc, 0, health_percent=hp, damage_percent=0, speed_percent=speed, size_percent=size, rank=0,
         potion_drop_percent=0, allow_medium=False, allow_heavy=False, can_block=False, can_dodge=False,
         uses_skills=False, has_mana=False, has_super_gauge=False, gear=gear(key, 0), weapon=w, ai=still_ai(d + f"{uid}_ai.tres"))


def mossback():
    d = "res://data/bosses/mossback/"
    w = moves(d, "mossback", "mossback_club", "Mossback's Club", ("Branch Rap", "Mossy Sweep", "Trunk Smash"), "troll_mossback")
    slam_buff = None
    root = action(d + "root_slam.tres", "root_slam", "Root Slam", "Slams the club into the ground: roots burst up in a ring and hold whoever they catch.",
                  startup=66, active=6, recovery=56, damage=54, hitstun=36, blockstun=16, poise="super", hitstop=16,
                  area_radius=130, push_distance=40, push_frames=8, is_special=True, mana_cost=0, hit_status=STATUS("rooted"), **TELEGRAPH)
    shot = projectile(d + "spore_projectile.tres", speed=200, lifetime=100, radius=26, spawn_distance=60, burst_radius=90)
    spore = action(d + "spore_puff.tres", "spore_puff", "Spore Puff", "Coughs a cloud of spores: it bursts where the ring shows and poisons.",
                   startup=52, active=4, recovery=54, damage=40, hitstun=30, blockstun=14, poise="heavy", hitstop=14,
                   is_special=True, mana_cost=0, projectile=shot, hit_status=STATUS("poisoned"), **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=90, spacing_tolerance=30, light_weight=20, medium_weight=22, heavy_weight=18,
                 special_weight=24, attack_cooldown_min=90, attack_cooldown_max=150)
    unit("troll_mossback", "Mossback",
         "A troll so old that moss grows where he walks. The moss heals him while he stands near it: cut it (three hits "
         "a patch) or drag him away from it.",
         2, health_percent=1000, damage_percent=100, speed_percent=60, size_percent=185, rank=3, potion_drop_percent=100,
         allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False, uses_skills=True, has_mana=False,
         has_super_gauge=False, gear=gear("mossback"), weapon=w, specials=[root, spore], ai=profile)
    helper("moss_patch", "Moss Patch", "Living moss that heals Mossback while he stands near it. Three hits cut it.", 800, 70,
           "mossback", w, d)
    for a, m in (("mossback_light", "boss_jab"), ("mossback_medium", "boss_sweep"), ("mossback_heavy", "boss_smash"),
                 ("root_slam", "boss_pound"), ("spore_puff", "boss_breath")):
        MOTIONS[a] = m


def boulderchin():
    d = "res://data/bosses/boulderchin/"
    w = moves(d, "boulderchin", "boulderchin_sling", "Boulderchin's Sling", ("Rock Jab", "Scree Sweep", "Boulder Drop"), "troll_boulderchin")
    shot = projectile(d + "rock_hurl_projectile.tres", speed=230, lifetime=100, radius=30, spawn_distance=60, burst_radius=90)
    hurl = action(d + "rock_hurl.tres", "rock_hurl", "Rock Hurl", "Hurls a rock down the line: it bursts where the ring shows.",
                  startup=56, active=4, recovery=56, damage=50, hitstun=34, blockstun=16, poise="heavy", hitstop=14,
                  is_special=True, mana_cost=0, projectile=shot, **TELEGRAPH)
    charge = action(d + "shoulder_charge.tres", "shoulder_charge", "Shoulder Charge", "Lowers his head and charges a short lane.",
                    startup=54, active=14, recovery=70, damage=52, hitstun=38, blockstun=16, poise="heavy", hitstop=16,
                    reach=40, half_width=54, push_distance=70, push_frames=10, is_special=True, mana_cost=0,
                    move_distance=300, move_start=54, move_frames=14, **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=200, spacing_tolerance=40, light_weight=14, medium_weight=14, heavy_weight=14,
                 special_weight=36, attack_cooldown_min=80, attack_cooldown_max=130)
    unit("troll_boulderchin", "Boulderchin",
         "A troll with a jaw like a quarry. He throws boulders from a stock; the ones that land are cover for a while "
         "and then roll home. Break them and, empty-handed, he is easy to hit.",
         2, health_percent=900, damage_percent=100, speed_percent=65, size_percent=180, rank=3, potion_drop_percent=100,
         allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False, uses_skills=True, has_mana=False,
         has_super_gauge=False, gear=gear("boulderchin"), weapon=w, specials=[hurl, charge], ai=profile)
    helper("troll_boulder", "Boulder", "A thrown boulder at rest: cover from Boulderchin's throws. Four hits break it.", 1000, 100,
           "boulderchin", w, d)
    for a, m in (("boulderchin_light", "boss_jab"), ("boulderchin_medium", "boss_sweep"), ("boulderchin_heavy", "boss_smash"),
                 ("rock_hurl", "boss_hurl"), ("shoulder_charge", "boss_charge")):
        MOTIONS[a] = m


def greasetooth():
    d = "res://data/bosses/greasetooth/"
    w = moves(d, "greasetooth", "greasetooth_ladle", "Greasetooth's Ladle", ("Ladle Bonk", "Stew Sweep", "Pot Slam"), "troll_greasetooth")
    stir = action(d + "stir_the_pot.tres", "stir_the_pot", "Stir the Pot", "Stirs the cauldron: the gas rises and two grease blobs bubble up.",
                  startup=70, active=6, recovery=48, no_hitbox=True, is_special=True, mana_cost=0,
                  summon_unit="grease_blob", summon_count=2, **TELEGRAPH)
    shot = projectile(d + "slop_projectile.tres", speed=210, lifetime=100, radius=28, spawn_distance=60, burst_radius=100)
    slop = action(d + "grease_slop.tres", "grease_slop", "Grease Slop", "Lobs a ladle of grease: it bursts where the ring shows and slows.",
                  startup=54, active=4, recovery=54, damage=42, hitstun=30, blockstun=14, poise="heavy", hitstop=14,
                  is_special=True, mana_cost=0, projectile=shot, hit_status=STATUS("slowed"), **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=140, spacing_tolerance=30, light_weight=14, medium_weight=16, heavy_weight=14,
                 special_weight=36, attack_cooldown_min=80, attack_cooldown_max=130)
    unit("troll_greasetooth", "Old Greasetooth",
         "A troll cook who never stopped stirring. His cauldron fills with gas that poisons in a growing cloud and "
         "boils over at the top: hit the cauldron to vent it.",
         2, health_percent=900, damage_percent=100, speed_percent=70, size_percent=170, rank=3, potion_drop_percent=100,
         allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False, uses_skills=True, has_mana=False,
         has_super_gauge=False, gear=gear("greasetooth"), weapon=w, specials=[stir, slop], ai=profile)
    helper("troll_cauldron", "Cauldron", "Greasetooth's cauldron. It cannot be broken: a hit lets some gas out.", 5000, 110,
           "greasetooth", w, d)
    helper("grease_blob", "Grease Blob", "A blob of grease. It bursts when hit.", 40, 60, "greasetooth", w, d, speed=100)
    for a, m in (("greasetooth_light", "boss_jab"), ("greasetooth_medium", "boss_sweep"), ("greasetooth_heavy", "boss_smash"),
                 ("stir_the_pot", "boss_call"), ("grease_slop", "boss_lob")):
        MOTIONS[a] = m


def stalagmaw():
    d = "res://data/bosses/stalagmaw/"
    w = moves(d, "stalagmaw", "stalagmaw_pick", "Stalagmaw's Pick", ("Spike Jab", "Drip Sweep", "Pick Drop"), "troll_stalagmaw", long=True)
    shot = projectile(d + "rubble_projectile.tres", speed=220, lifetime=100, radius=26, spawn_distance=60, burst_radius=90)
    spit = action(d + "rubble_spit.tres", "rubble_spit", "Rubble Spit", "Spits a mouthful of rubble: it bursts where the ring shows.",
                  startup=52, active=4, recovery=54, damage=44, hitstun=32, blockstun=14, poise="heavy", hitstop=14,
                  is_special=True, mana_cost=0, projectile=shot, **TELEGRAPH)
    fury = buff(d + "cavern_fury_buff.tres", "cavern_fury", "Cavern Fury", duration=3600, move_speed_percent=115, action_speed_percent=115)
    roar = action(d + "cavern_roar.tres", "cavern_roar", "Cavern Roar", "Roars at the ceiling: faster for the rest of the fight.",
                  startup=60, active=4, recovery=40, no_hitbox=True, is_special=True, mana_cost=0, self_buff=fury, **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=110, spacing_tolerance=30, light_weight=20, medium_weight=18, heavy_weight=18,
                 special_weight=22, attack_cooldown_min=90, attack_cooldown_max=150)
    unit("troll_stalagmaw", "Stalagmaw",
         "A troll that is more cave than troll, teeth like stalagmites. He brings the ceiling down in patterns shown on "
         "the floor a beat before: read them, and move.",
         2, health_percent=950, damage_percent=100, speed_percent=62, size_percent=190, rank=3, potion_drop_percent=100,
         allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False, uses_skills=True, has_mana=False,
         has_super_gauge=False, gear=gear("stalagmaw"), weapon=w, specials=[spit, roar], ai=profile,
         phases=[phase(d + "phase_1.tres", 50, roar)])
    for a, m in (("stalagmaw_light", "boss_jab"), ("stalagmaw_medium", "boss_sweep"), ("stalagmaw_heavy", "boss_smash"),
                 ("rubble_spit", "boss_hurl"), ("cavern_roar", "boss_roar")):
        MOTIONS[a] = m


def ulgrim():
    d = "res://data/bosses/ulgrim/"
    w = moves(d, "ulgrim", "ulgrim_cairn", "Ulgrim's Cairn", ("Cairn Shove", "Ridge Sweep", "Mountain Fall"), "troll_ulgrim", long=True)
    shot = projectile(d + "rubble_breath_projectile.tres", speed=230, lifetime=110, radius=34, spawn_distance=100, burst_radius=110)
    breath = action(d + "rubble_breath.tres", "rubble_breath", "Rubble Breath", "Breathes a gout of rubble: it bursts where the ring shows.",
                    startup=60, active=4, recovery=60, damage=56, hitstun=34, blockstun=16, poise="heavy", hitstop=14,
                    is_special=True, mana_cost=0, projectile=shot, **TELEGRAPH)
    slam = action(d + "mountain_slam.tres", "mountain_slam", "Mountain Slam", "Brings a fist the size of a hill down on the floor: a wide ring.",
                  startup=72, active=6, recovery=62, damage=68, hitstun=42, blockstun=16, poise="super", hitstop=18,
                  area_radius=160, push_distance=60, push_frames=10, is_special=True, mana_cost=0,
                  hit_status=STATUS("staggered"), **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=220, spacing_tolerance=40, light_weight=14, medium_weight=14, heavy_weight=16,
                 special_weight=28, attack_cooldown_min=100, attack_cooldown_max=170)
    health = TARGET_SECONDS_SOLO * ASSUMED_DPS * 100 // HEALTH_PER_100_PERCENT
    unit("troll_ulgrim", "Ulgrim, the Mountain",
         "The troll god: the old thing under the mountain that the trolls worship, a vast, sleepy toad beneath a mushroom cap, hung with their charms and cairns. The room is his body: slabs heave, walls close, the "
         "floor tilts and sinks. Five phases; nothing he does is a hurry.",
         2, health_percent=health, damage_percent=100, speed_percent=30, size_percent=360, rank=3, potion_drop_percent=100,
         allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False, uses_skills=True, has_mana=False,
         has_super_gauge=False, gear=gear("ulgrim", 2), weapon=w, specials=[breath, slam], ai=profile)
    # The troll passive (1% of his Health a second) would outheal any player: the god does not regenerate.
    ulgrim_path = ROOT + "/data/units/troll_ulgrim.tres"
    text = open(ulgrim_path).read()
    if "race_regen" not in text:
        open(ulgrim_path, "w").write(text.rstrip("\n") + "\nrace_regen = false\n")
    for a, m in (("ulgrim_light", "boss_jab"), ("ulgrim_medium", "boss_sweep"), ("ulgrim_heavy", "boss_smash"),
                 ("rubble_breath", "boss_breath"), ("mountain_slam", "boss_pound")):
        MOTIONS[a] = m


# --- Looks: elements and shapes of the moves' effects (art/style/effects.tres) ---
LOOKS = {"root_slam": ("nature", None, "quake"), "spore_puff": ("nature", "boulder", None),
         "rock_hurl": ("blunt", "boulder", None), "shoulder_charge": ("blunt", None, None),
         "stir_the_pot": ("nature", None, None), "grease_slop": ("nature", "boulder", None),
         "rubble_spit": ("blunt", "boulder", None), "cavern_roar": ("blunt", None, None),
         "rubble_breath": ("blunt", "boulder", None), "mountain_slam": ("blunt", None, "quake")}


def patch_looks():
    for section, index, marker in (("elements = {", 0, '&"boulder_throw"'), ("projectile_shapes = {", 1, '&"boulder_throw"'),
                                   ("area_shapes = {", 2, '&"ground_pound"')):
        lines = "".join('&"%s": &"%s",\n' % (a, v[index]) for a, v in LOOKS.items() if v[index])
        insert_after("art/style/effects.tres", section, lines, marker)
    rest = "".join('&"%s": ("shoulder", 0.2),\n' % w for w in ())
    return rest


def patch_rest():
    holds = ("mossback_club", "boulderchin_sling", "greasetooth_ladle", "stalagmaw_pick", "ulgrim_cairn")
    insert_after("art/human/rig.tres", "rest_hold_of = {", "".join('&"%s": "shoulder",\n' % w for w in holds), '&"mountain_maul"')
    insert_after("art/human/rig.tres", "grip_behind = {", "".join('&"%s": 0.2,\n' % w for w in holds), '&"mountain_maul"')


# --- Region and god data ---

PALETTE = {
    "void": (0.04, 0.06, 0.07), "moss": (0.16, 0.31, 0.24), "mud": (0.22, 0.19, 0.17), "water": (0.06, 0.13, 0.18),
    "reeds": (0.3, 0.27, 0.45), "rocks": (0.28, 0.29, 0.32), "midden": (0.33, 0.31, 0.27),
    "goblin": (0.5, 0.58, 0.45), "goblin_dark": (0.33, 0.4, 0.3), "dusk": (0.3, 0.5, 0.7), "firefly": (0.5, 1.0, 0.85),
    "stone": (0.4, 0.42, 0.45), "smoke": (0.6, 0.65, 0.68),
}


def palette_text():
    base = open(os.path.join(ROOT, "data/world/regions/scrapmoor.tres")).read()
    body = base[base.index("palette = {"):]
    for key, (r, g, b) in PALETTE.items():
        body = re.sub(r'(&"%s": )Color\([^)]*\)' % key, r"\g<1>Color(%s, %s, %s, 1)" % (r, g, b), body)
    return body


def write(path, text):
    with open(os.path.join(ROOT, path), "w") as f:
        f.write(text)


def regions():
    pal = palette_text()
    write("data/world/regions/deepmoss.tres", f'''[gd_resource type="Resource" script_class="WorldRegion" format=3]

[ext_resource type="Script" path="res://scripts/sim/world_region.gd" id="1_region"]
[ext_resource type="Resource" path="res://data/world/regions/ulgrim_arena.tres" id="2_arena"]
[ext_resource type="Script" path="res://scripts/sim/troll_boss.gd" id="3_boss"]

[resource]
script = ExtResource("1_region")
id = &"deepmoss"
name = "The Deepmoss"
theme = &"troll_caverns"
levels = Vector2i(16, 20)
half_px = 3000
cells = 5
camp_purposes = Array[StringName]([&"stew_pit", &"toll_bridge", &"quarry", &"moss_farm", &"bone_den"])
fighter_camp = &"bone_den"
music = &"troll_caverns"
arena = ExtResource("2_arena")
boss_script = ExtResource("3_boss")
unit_prefix = "troll_"
gate_name = "Mountain Gate"
dungeon_name = "Troll Caverns"
civilians = true
civilian_figure = &"troll"
civilian_cry = "Hrmph!"
boss_camps = Array[StringName]([&"mossback", &"boulderchin", &"greasetooth", &"stalagmaw"])
purpose_names = {{
&"stew_pit": "The stew pit",
&"toll_bridge": "The toll bridge",
&"quarry": "The quarry",
&"moss_farm": "The moss farm",
&"bone_den": "The bone den"
}}
boss_names = {{
&"mossback": "Mossback",
&"boulderchin": "Boulderchin",
&"greasetooth": "Greasetooth",
&"stalagmaw": "Stalagmaw"
}}
boss_music = {{
&"mossback": &"boss_mossback",
&"boulderchin": &"boss_boulderchin",
&"greasetooth": &"boss_greasetooth",
&"stalagmaw": &"boss_stalagmaw"
}}
{pal}''')
    write("data/world/regions/ulgrim_arena.tres", f'''[gd_resource type="Resource" script_class="WorldRegion" format=3]

[ext_resource type="Script" path="res://scripts/sim/world_region.gd" id="1_region"]
[ext_resource type="Resource" path="res://data/world/gods/ulgrim.tres" id="2_god"]

[resource]
script = ExtResource("1_region")
id = &"ulgrim_arena"
name = "The Mountain's Heart"
theme = &"troll_caverns"
levels = Vector2i(16, 20)
half_px = 1600
cells = 1
camp_purposes = Array[StringName]([])
boss_camps = Array[StringName]([])
boss_radius = 1400
spawn_px = 3000
despawn_px = 6000
fighter_camp = &""
music = &"ulgrim_1"
unit_prefix = "troll_"
gate_name = "Mountain Gate"
dungeon_name = "Troll Caverns"
civilians = false
god = ExtResource("2_god")
{pal}''')
    write("data/world/gods/ulgrim.tres", '''[gd_resource type="Resource" script_class="UlgrimGod" format=3]

[ext_resource type="Script" path="res://scripts/sim/ulgrim_god.gd" id="1_god"]
[ext_resource type="Script" path="res://scripts/sim/ulgrim_fight.gd" id="2_fight"]

[resource]
script = ExtResource("1_god")
id = &"ulgrim"
title = "Mountain-Breaker"
display_name = "Ulgrim, the Mountain"
unit = &"troll_ulgrim"
fight_script = ExtResource("2_fight")
phase_lines = Array[String](["1. The Heave: stay off the marked slabs; a risen slab stops his rubble.", "2. The Walls Close: keep to the middle as the walls move, and cross the quake lines.", "3. The Slope: the floor tilts: walk against the drift, away from the gutter, off the boulder lanes.", "4. The Four Quarters: stand in a raised quarter; the sunk ones hurt. Watch the flip.", "5. The Mountain Stands: hit his Heart while it is open, before the walls close in."])
down_line = "Ulgrim, the Mountain, is down. The mountain is still. His chest is open to you."
music = &"ulgrim_1"
phase_music = Array[StringName]([&"ulgrim_1", &"ulgrim_2", &"ulgrim_3", &"ulgrim_4", &"ulgrim_5"])
''')


def main():
    mossback()
    boulderchin()
    greasetooth()
    stalagmaw()
    ulgrim()
    patch_looks()
    patch_rest()
    regions()
    print("wrote the Deepmoss: 4 bosses, Ulgrim, helpers, regions, god data; motions to map:", ", ".join(sorted(MOTIONS)))


if __name__ == "__main__":
    main()
