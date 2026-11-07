#!/usr/bin/env python3
"""Writes the Cinder Spine's four field bosses and its god (docs/design/dragonkin-lands.md): Skaldrake the Storm
Drake, Emberquill the Cinder Mother, Wyrm-Priest Ossuun and Glacial Vael, and Aurelion, the Sky-Father, plus the
helpers they bring (dragon eggs, wyrmlings, storm rods, wing pinions). Their signature mechanics are not data: they
are `DragonkinBoss` and `AurelionFight`; this file writes the kits (weapon, Skills, AI). Every number is **Proposed**.

  python3 tools/gen_lowpoly_art.py skaldrake emberquill ossuun vael aurelion skaldrake_spear emberquill_axe ossuun_staff vael_glaive aurelion_glaive && python3 tools/gen_item_icons.py <the same ids> && python3 tools/gen_dragonkin_bosses.py

Writes data/bosses/<boss>/, data/armor/bosses/<boss>_*.tres and data/units/dragonkin_*.tres plus the helper units.
Built on the helpers of gen_goblin_bosses.py (slow, telegraphed, heavy hitting).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_goblin_bosses import (STATUS, TELEGRAPH, action, ai, armor, melee, name, phase,  # noqa: E402
                               projectile, unit, weapon, buff)

# How much Health a boss has so its fight lasts `seconds` for a solo player who deals ASSUMED_DPS a second:
# Health percent = seconds x dps x 100 / what 100% of a dragonkin gives at level 30 (measured: a level 30 dragonkin boss has 985
# Health a percent; tests/test_dragonkin.gd prints it). Proposed: tune with a bot sim (docs/todo.md).
ASSUMED_DPS = 120
HEALTH_PER_100_PERCENT = 985
FIELD_SECONDS = 210
GOD_SECONDS_SOLO = 900
# Aurelion's Health comes from the bot sim (tools/god_sim.gd region=sky_roost, 2026-11-07): phases 1 to 4 end on mechanics in
# 4 minutes and take 4% of the Health; phase 5 is the damage race, where the level 30 Greatmaul bot (no dodging, always in
# reach) deals GOD_DPS a second on average (176 in reach, about half of the phase open). Health = the seconds phase 5 should
# last x GOD_DPS; the fight is then about GOD_SECONDS_SOLO long for that bot. A player who dodges loses uptime.
GOD_DPS = 90
GOD_PHASE5_SECONDS = 640


def percent_for(seconds, dps=None):
    return seconds * (dps or ASSUMED_DPS) * 100 // HEALTH_PER_100_PERCENT


SOLDIER = {"helm": "res://data/armor/soldier/grunt_helm.tres", "gloves": "res://data/armor/soldier/grunt_gloves.tres",
           "chest": "res://data/armor/soldier/grunt_chest.tres", "pants": "res://data/armor/soldier/grunt_pants.tres"}


def gear(boss, title, defense, weight):
    out = {}
    for slot, (piece, label, d, w) in enumerate((("crown", title + " Crown", defense, weight),
                                               ("gauntlets", title + " Gauntlets", defense * 2 // 3, weight * 2 // 3),
                                               ("scales", title + " Scales", defense * 2, weight * 2),
                                               ("greaves", title + " Greaves", defense, weight))):
        out[("helm", "gloves", "chest", "pants")[slot]] = armor(f"{boss}_{piece}", label, slot, d, w)
    return out


def still_ai(d):
    return ai(d + "still_ai.tres", aggro_range=1, spacing=0, spacing_tolerance=0, light_weight=0, medium_weight=0,
              heavy_weight=0, special_weight=0, attack_cooldown_min=9999, attack_cooldown_max=9999)


def moves(d, prefix, titles, damage, light, medium, heavy, weapon_id, weapon_title, soldier, **kw):
    a = melee(d + "light.tres", f"{prefix}_light", titles[0], *light, "medium")
    b = melee(d + "medium.tres", f"{prefix}_medium", titles[1], *medium, "medium")
    c = melee(d + "heavy.tres", f"{prefix}_heavy", titles[2], *heavy, "heavy", push=48)
    return weapon(d + weapon_id + ".tres", weapon_id, weapon_title, a, b, c, damage=damage, requirement=0,
                  melee=True, two_handed=True, soldier_unit=soldier, **kw)


def skaldrake():
    d = "res://data/bosses/skaldrake/"
    spear = moves(d, "skaldrake", ("Talon Jab", "Wing Slash", "Stoop Strike"), 30,
                  (4, 4, 34, 90, 70, 36, 26), (5, 6, 42, 140, 66, 70, 34), (7, 8, 54, 200, 70, 56, 42),
                  "skaldrake_spear", "Skaldrake's Stormspear", "dragonkin_skaldrake")
    gale = action(d + "gale_cry.tres", "gale_cry", "Gale Cry", "A shriek that throws a ring of wind round him.",
                  startup=58, active=6, recovery=46, damage=34, hitstun=28, blockstun=14, poise="super", hitstop=14,
                  area_radius=150, push_distance=120, push_frames=10, is_special=True, mana_cost=0, **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=130, spacing_tolerance=30, light_weight=20, medium_weight=16, heavy_weight=18,
                 special_weight=14, attack_cooldown_min=80, attack_cooldown_max=140)
    unit("dragonkin_skaldrake", "Skaldrake the Storm Drake",
         "A drake the size of a barn that lives in the clouds above the Spine. He climbs out of sight and drops his "
         "shadow on you: watch the ground, and when he lands, hit him while he catches his breath.",
         2, health_percent=percent_for(FIELD_SECONDS), damage_percent=100, speed_percent=85, size_percent=210, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False, gear=gear("skaldrake", "Skaldrake's", 8, 6),
         weapon=spear, specials=[gale], ai=profile)


def emberquill():
    d = "res://data/bosses/emberquill/"
    axe = moves(d, "emberquill", ("Quill Rake", "Ember Cleave", "Cinder Slam"), 30,
                (4, 4, 34, 90, 70, 36, 26), (5, 6, 44, 140, 66, 72, 34), (7, 8, 56, 200, 70, 56, 44),
                "emberquill_axe", "Emberquill's Hearth Axe", "dragonkin_emberquill")
    spit_shot = projectile(d + "ember_spit_projectile.tres", speed=230, lifetime=100, radius=18, spawn_distance=44)
    spit = action(d + "ember_spit.tres", "ember_spit", "Ember Spit", "Spits a slow bolt of embers: it burns.",
                  startup=46, active=4, recovery=50, damage=38, hitstun=26, blockstun=12, poise="heavy", hitstop=12,
                  is_special=True, mana_cost=0, projectile=spit_shot, hit_status=STATUS("burning"), **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=220, spacing_tolerance=40, light_weight=14, medium_weight=12, heavy_weight=12,
                 special_weight=26, attack_cooldown_min=80, attack_cooldown_max=140)
    unit("dragonkin_emberquill", "Emberquill the Cinder Mother",
         "A hen-drake of coals and quills. She breathes cones of fire and every cone leaves the ground burning for "
         "half a minute: the yard fills up, and the party must keep finding a way round the flames.",
         2, health_percent=percent_for(FIELD_SECONDS), damage_percent=100, speed_percent=80, size_percent=190, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False, gear=gear("emberquill", "Emberquill's", 8, 6),
         weapon=axe, specials=[spit], ai=profile)


def ossuun():
    d = "res://data/bosses/ossuun/"
    staff = moves(d, "ossuun", ("Rite Rap", "Censer Swing", "Hatching Slam"), 26,
                  (4, 4, 32, 80, 66, 34, 24), (5, 6, 40, 130, 62, 66, 30), (7, 8, 50, 190, 66, 52, 40),
                  "ossuun_staff", "Ossuun's Brood Staff", "dragonkin_ossuun")
    call = action(d + "brood_call.tres", "brood_call", "Brood Call", "Calls two wyrmlings to his side.",
                  startup=60, active=6, recovery=40, no_hitbox=True, is_special=True, mana_cost=0,
                  summon_unit="wyrmling", summon_count=2, **TELEGRAPH)
    hex_shot = projectile(d + "scale_hex_projectile.tres", speed=240, lifetime=100, radius=16, spawn_distance=40)
    hexa = action(d + "scale_hex.tres", "scale_hex", "Scale Hex", "A green hex: it slows whoever it strikes.",
                  startup=48, active=4, recovery=52, damage=28, hitstun=22, blockstun=10, poise="heavy", hitstop=10,
                  is_special=True, mana_cost=0, projectile=hex_shot, hit_status=STATUS("slowed"), **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=260, spacing_tolerance=40, light_weight=8, medium_weight=6, heavy_weight=6,
                 special_weight=46, attack_cooldown_min=70, attack_cooldown_max=120)
    unit("dragonkin_ossuun", "Wyrm-Priest Ossuun",
         "A priest of the old eggs. His clutch grows all fight: an egg left whole hatches into a wyrmling, and "
         "living wyrmlings feed his Barrier. Break the eggs early.",
         2, health_percent=percent_for(FIELD_SECONDS), damage_percent=100, speed_percent=75, size_percent=160, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False, ward_unit="wyrmling", ward_gain_per_second=40,
         ward_max=500, gear=gear("ossuun", "Ossuun's", 6, 4), weapon=staff, specials=[call, hexa], ai=profile)


def vael():
    d = "res://data/bosses/vael/"
    glaive = moves(d, "vael", ("Rime Poke", "Glacier Sweep", "Avalanche Slam"), 32,
                   (4, 4, 36, 90, 72, 36, 26), (5, 6, 44, 150, 68, 74, 34), (8, 8, 58, 220, 72, 58, 46),
                   "vael_glaive", "Vael's Rimeglaive", "dragonkin_vael")
    shard_shot = projectile(d + "rime_shard_projectile.tres", speed=240, lifetime=100, radius=16, spawn_distance=44)
    shard = action(d + "rime_shard.tres", "rime_shard", "Rime Shard", "A shard of ice down the line: it slows.",
                   startup=46, active=4, recovery=52, damage=34, hitstun=24, blockstun=12, poise="heavy", hitstop=12,
                   is_special=True, mana_cost=0, projectile=shard_shot, hit_status=STATUS("slowed"), **TELEGRAPH)
    stomp = action(d + "glacial_stomp.tres", "glacial_stomp", "Glacial Stomp", "Stamps the ice: a ring of frost.",
                   startup=62, active=6, recovery=48, damage=36, hitstun=30, blockstun=14, poise="super", hitstop=14,
                   area_radius=140, push_distance=70, push_frames=10, is_special=True, mana_cost=0,
                   hit_status=STATUS("slowed"), **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=150, spacing_tolerance=30, light_weight=16, medium_weight=14, heavy_weight=16,
                 special_weight=22, attack_cooldown_min=90, attack_cooldown_max=150)
    unit("dragonkin_vael", "Glacial Vael",
         "A white drake frozen into the mountain. His yard is ice that listens: stand still and the cold takes you; "
         "run and the ice cracks under you. Keep walking.",
         2, health_percent=percent_for(FIELD_SECONDS), damage_percent=100, speed_percent=70, size_percent=215, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False, gear=gear("vael", "Vael's", 10, 8),
         weapon=glaive, specials=[shard, stomp], ai=profile)


def aurelion():
    d = "res://data/bosses/aurelion/"
    glaive = moves(d, "aurelion", ("Sunblade Jab", "Sunblade Sweep", "Sunfall Slam"), 34,
                   (5, 4, 40, 100, 160, 64, 30), (6, 6, 50, 150, 160, 120, 36), (8, 8, 64, 220, 170, 110, 48),
                   "aurelion_glaive", "The Sunblade", "dragonkin_aurelion")
    breath_shot = projectile(d + "dawn_breath_projectile.tres", speed=220, lifetime=120, radius=26, spawn_distance=100)
    breath = action(d + "dawn_breath.tres", "dawn_breath", "Dawn Breath", "A bolt of golden fire: it burns.",
                    startup=54, active=4, recovery=56, damage=40, hitstun=28, blockstun=14, poise="heavy", hitstop=14,
                    is_special=True, mana_cost=0, projectile=breath_shot, hit_status=STATUS("burning"), **TELEGRAPH)
    skyfall = action(d + "skyfall_ring.tres", "skyfall_ring", "Skyfall Ring", "Slams the roost: a ring of light.",
                     startup=66, active=6, recovery=50, damage=42, hitstun=32, blockstun=14, poise="super", hitstop=14,
                     area_radius=200, push_distance=100, push_frames=10, is_special=True, mana_cost=0, **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=220, spacing_tolerance=40, light_weight=12, medium_weight=12, heavy_weight=16,
                 special_weight=28, attack_cooldown_min=100, attack_cooldown_max=170)
    unit("dragonkin_aurelion", "Aurelion, the Sky-Father",
         "The god of the dragonkin: gold and white, wings that cover the roost, a voice like a coming storm. He "
         "fights from the sky, in the storm, on his own wing, with his brood and in the last light. Five phases; "
         "nothing he does is a hurry.",
         2, health_percent=percent_for(GOD_PHASE5_SECONDS, GOD_DPS), damage_percent=100, speed_percent=35, size_percent=380,
         rank=3, potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False, hover_px=24, gear=gear("aurelion", "Aurelion's", 12, 10),
         weapon=glaive, specials=[breath, skyfall], ai=profile)
    helpers(d)


def helpers(d):
    """Inert helpers: the fight moves them or does what they do (eggs, rods, pinions); wyrmlings bite."""
    nip = melee(d + "wyrmling_light.tres", "wyrmling_nip", "Snap", 22, 3, 26, 70, 50, 26, 18, "light")
    biter = weapon(d + "wyrmling_snap.tres", "wyrmling_snap_weapon", "Wyrmling Snap", nip, nip, nip, damage=14,
                   weight=1, requirement=0, melee=True, soldier_unit="wyrmling")
    bite_ai = ai(d + "wyrmling_ai.tres", aggro_range=900, spacing=50, spacing_tolerance=15, light_weight=40,
                 medium_weight=0, heavy_weight=0, special_weight=0, attack_cooldown_min=50, attack_cooldown_max=90)
    unit("wyrmling", "Wyrmling", "A hatchling, all teeth and hurry. Living wyrmlings feed Ossuun's Barrier.", 0,
         health_percent=140, damage_percent=100, speed_percent=125, size_percent=70, rank=0, potion_drop_percent=0,
         allow_medium=False, allow_heavy=False, can_block=False, can_dodge=False, uses_skills=False, has_mana=False,
         has_super_gauge=False, gear=SOLDIER, weapon=biter, ai=bite_ai)
    still = still_ai(d)
    for uid, title, desc, hp, size in (
            ("dragon_egg", "Dragon Egg", "A clutch egg. Break it before it hatches.", 90, 80),
            ("frost_crystal", "Frost Crystal", "A crystal of Nyssara's cold. Her beam bounces from crystal to crystal: break one to cut the chain.", 220, 90),
            ("storm_rod", "Storm Rod", "A rod of the Sky-Father's storm. Lightning arcs between the rods that stand.", 160, 90),
            ("wing_pinion", "Wing Pinion", "A great feather of Aurelion's wing. Break it and its strikes stop.", 260, 150)):
        unit(uid, title, desc, 0, health_percent=hp, damage_percent=0, speed_percent=1, size_percent=size, rank=0,
             potion_drop_percent=0, allow_medium=False, allow_heavy=False, can_block=False, can_dodge=False,
             uses_skills=False, has_mana=False, has_super_gauge=False, gear=SOLDIER, weapon=biter,
             ai=still)


if __name__ == "__main__":
    skaldrake()
    emberquill()
    ossuun()
    vael()
    aurelion()
    print("wrote data/bosses/{skaldrake,emberquill,ossuun,vael,aurelion}, helms and data/units/ (5 bosses, 4 helpers)")
