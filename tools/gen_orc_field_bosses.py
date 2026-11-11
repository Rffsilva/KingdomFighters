#!/usr/bin/env python3
"""Writes the Warcamp marches' four field bosses and the orcs' god (docs/design/orc-lands.md): Brakka Skullbanner,
Urzha Warchanter, Gorrek Cleaver-Twin and Bloodrage Hakka, the helpers they keep, and Gor'Thak, the Red Maw, with the
formations he sends. Their signature mechanics are not data: they are `OrcBoss` (scripts/sim/orc_boss.gd) and
`GorthakFight` (scripts/sim/gorthak_fight.gd); this file writes the kits (weapon, Skills, AI, phases) and the buffs.
Every number is a **Proposed** baseline.

  python3 tools/gen_orc_field_bosses.py

Writes data/bosses/<boss>/ and data/units/orc_*.tres (plus the helpers). Each boss, the god and the formation helms have armor of their
own (tools/lowpoly/orc_boss_armor.py, written by write_armor()).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_goblin_bosses import (STATUS, TELEGRAPH, Res, action, ai, buff, melee, name, phase, projectile, unit,  # noqa: E402
                               weapon)


# The bosses' and the god's own armor sets (tools/lowpoly/orc_boss_armor.py): set -> (title, defense, weight).
OWN_SETS = {"brakka": ("Skullbanner", 8, 8), "urzha": ("Warchanter", 5, 5), "gorrek": ("Cleaver-Twin", 8, 8),
            "twin": ("Cleaver-Twin's Brother", 8, 8), "hakka": ("Bloodrage", 6, 6), "gorthak": ("Red Maw", 12, 12)}
OWN_PIECES = (("helm", "Helm", 0), ("gauntlets", "Gauntlets", 1), ("harness", "Harness", 2), ("greaves", "Greaves", 3))
FORMATION_HELMS = {"shieldbearer": "Shieldbearer's Barbute", "pikeman": "Pikeman's Kettle Hat", "standard": "Standard Bearer's Mask",
                   "wolfrider": "Wolf-Hide Hood"}


def write_armor():
    """The ArmorData of every piece of the sets above (the art is the folder of the same id in art/armor/)."""
    def piece(pid, title, slot, defense, weight):
        r = Res("ArmorData", "res://scripts/sim/armor_data.gd", "res://data/armor/bosses/%s.tres" % pid)
        r.set("id", name(pid)).set("display_name", title).set("slot", slot).set("rarity", 0)
        r.set("soldier_gear", True).set("defense", defense).set("weight", weight)
        r.write()
    for sid, (title, defense, weight) in OWN_SETS.items():
        for part, label, slot in OWN_PIECES:
            piece("%s_%s" % (sid, part), "%s %s" % (title, label), slot, defense, weight)
    for sid, title in FORMATION_HELMS.items():
        piece("%s_helm" % sid, title, 0, 4, 4)


def gear(set_id, helm=None):
    base = "res://data/armor/bosses/%s_%s.tres"
    return {"helm": base % (helm or set_id, "helm"), "gloves": base % (set_id, "gauntlets"),
            "chest": base % (set_id, "harness"), "pants": base % (set_id, "greaves")}


STILL = dict(aggro_range=1, spacing=0, spacing_tolerance=0, light_weight=0, medium_weight=0, heavy_weight=0,
             special_weight=0, attack_cooldown_min=9999, attack_cooldown_max=9999)

BOSS = dict(allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False, uses_skills=True, has_mana=False,
            has_super_gauge=False, potion_drop_percent=100, rank=3)
HELPER = dict(damage_percent=0, speed_percent=1, rank=0, potion_drop_percent=0, allow_medium=False,
              allow_heavy=False, can_block=False, can_dodge=False, uses_skills=False, has_mana=False,
              has_super_gauge=False)


def inert(uid, title, desc, hp, size, set_id="warchief", weapon_path=None, path_d="res://data/bosses/gorthak/", helm=None):
    unit(uid, title, desc, 0, health_percent=hp, size_percent=size, gear=gear(set_id, helm), weapon=weapon_path,
         ai=ai(path_d + "still_ai.tres", **STILL), **HELPER)


# --- Brakka Skullbanner: Rally Banner ---

def brakka():
    d = "res://data/bosses/brakka/"
    pole = weapon(
        d + "pole.tres", "skullbanner_pole", "The Skullbanner",
        melee(d + "light.tres", "brakka_light", "Haft Jab", 26, 4, 32, 80, 100, 62, 34, "medium"),
        melee(d + "medium.tres", "brakka_medium", "Pole Sweep", 38, 6, 44, 120, 170, 76, 60, "medium", push=40),
        melee(d + "heavy.tres", "brakka_heavy", "Banner Slam", 56, 8, 54, 200, 190, 58, 46, "heavy", push=54),
        damage=32, weight=12, requirement=0, melee=True, two_handed=True, soldier_unit="orc_brakka")
    rally = action(
        d + "rally_cry.tres", "rally_cry", "Rally Cry", "Bellows for his guards: two orcs run to the banner.",
        startup=56, active=6, recovery=40, no_hitbox=True, is_special=True, mana_cost=0,
        summon_unit="orc_guard", summon_count=2, **TELEGRAPH)
    stomp = action(
        d + "standard_stomp.tres", "standard_stomp", "Standard Stomp", "Drives the pole into the ground: a ring of force.",
        startup=62, active=6, recovery=50, damage=40, hitstun=30, blockstun=14, poise="super", hitstop=14,
        area_radius=140, push_distance=90, push_frames=10, is_special=True, mana_cost=0, **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=130, spacing_tolerance=30, light_weight=18, medium_weight=16,
                 heavy_weight=18, special_weight=20, attack_cooldown_min=90, attack_cooldown_max=150)
    unit("orc_brakka", "Brakka Skullbanner",
         "A one-eyed orc who carries the war banner of a dead tribe. The banner rallies every orc that stands near it: "
         "stand at its post for three seconds and it falls.",
         2, health_percent=900, damage_percent=100, speed_percent=80, size_percent=165, gear=gear("brakka"),
         weapon=pole, specials=[rally, stomp], ai=profile,
         phases=[phase(d + "phase_1.tres", 60, rally), phase(d + "phase_2.tres", 30, rally)], **BOSS)
    gcl = melee(d + "guard_light.tres", "guard_light", "Cleaver Chop", 24, 4, 30, 70, 70, 40, 24, "light")
    cleaver = weapon(d + "guard_cleaver.tres", "guard_cleaver", "Guard Cleaver", gcl, gcl, gcl, damage=12, weight=2,
                     requirement=0, melee=True, soldier_unit="orc_guard")
    gai = ai(d + "guard_ai.tres", aggro_range=800, spacing=60, spacing_tolerance=15, light_weight=40, medium_weight=0,
             heavy_weight=0, special_weight=0, attack_cooldown_min=50, attack_cooldown_max=90)
    unit("orc_guard", "Banner Guard", "One of Brakka's guards. It hits harder in the banner's light.", 0,
         health_percent=140, damage_percent=100, speed_percent=100, size_percent=100, rank=0, potion_drop_percent=0,
         allow_medium=False, allow_heavy=False, can_block=False, can_dodge=False, uses_skills=False, has_mana=False,
         has_super_gauge=False, gear=gear("warchief"), weapon=cleaver, ai=gai)
    buff(d + "rallied.tres", "rallied", "Rallied", duration=60, hit_bonus_damage=10, action_speed_percent=125)


# --- Urzha Warchanter: Drum Chant ---

def urzha():
    d = "res://data/bosses/urzha/"
    sticks = weapon(
        d + "drumsticks.tres", "warchanter_sticks", "The Warchanter's Sticks",
        melee(d + "light.tres", "urzha_light", "Stick Rap", 22, 3, 28, 80, 90, 58, 30, "medium"),
        melee(d + "medium.tres", "urzha_medium", "Beat Sweep", 34, 5, 38, 120, 150, 70, 56, "medium"),
        melee(d + "heavy.tres", "urzha_heavy", "Skin Splitter", 50, 6, 48, 180, 170, 52, 40, "heavy", push=44),
        damage=24, weight=6, requirement=0, melee=True, two_handed=True, soldier_unit="orc_urzha")
    skull = projectile(d + "skull_bolt_projectile.tres", speed=220, lifetime=110, radius=18, spawn_distance=44)
    bolt = action(
        d + "skull_bolt.tres", "skull_bolt", "Skull Bolt", "A howling skull down the line: it burns.",
        startup=50, active=4, recovery=50, damage=40, hitstun=28, blockstun=14, poise="heavy", hitstop=14,
        is_special=True, mana_cost=0, projectile=skull, hit_status=STATUS("burning"), **TELEGRAPH)
    beat = action(
        d + "drum_beat.tres", "drum_beat", "Drum Beat", "Pounds a drum: a ring of thunder shoves you away.",
        startup=58, active=6, recovery=48, damage=34, hitstun=30, blockstun=14, poise="super", hitstop=14,
        area_radius=120, push_distance=90, push_frames=10, is_special=True, mana_cost=0, **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=240, spacing_tolerance=30, light_weight=10, medium_weight=8, heavy_weight=6,
                 special_weight=36, attack_cooldown_min=70, attack_cooldown_max=120)
    unit("orc_urzha", "Urzha Warchanter",
         "An orc shaman who drums the horde into a frenzy. Every beat of the chant makes her stronger, and at six beats "
         "the whole yard shakes: stand by a drum, or break the drums.",
         2, health_percent=820, damage_percent=100, speed_percent=90, size_percent=135, gear=gear("urzha"),
         weapon=sticks, specials=[bolt, beat], ai=profile, hover_px=0, **BOSS)
    for n, (hit, spd) in enumerate([(6, 110), (12, 122), (18, 135)], 1):
        buff(d + "chant_%d.tres" % n, "chant_%d" % n, "Chant %d" % n, duration=60, hit_bonus_damage=hit,
             action_speed_percent=spd)
    inert("war_drum", "War Drum", "One of Urzha's drums. Three hits break it; stand beside one when the chant ends.",
          800, 80, "bonecaller", sticks, d)


# --- Gorrek Cleaver-Twin: Blood Bond ---

def gorrek():
    d = "res://data/bosses/gorrek/"
    light = melee(d + "light.tres", "gorrek_light", "Cleave", 22, 4, 28, 80, 90, 60, 28, "medium")
    medium = melee(d + "medium.tres", "gorrek_medium", "Cross Cleave", 32, 5, 36, 120, 130, 78, 54, "medium", push=36)
    heavy = melee(d + "heavy.tres", "gorrek_heavy", "Twin Chop", 46, 6, 44, 180, 160, 54, 38, "heavy", push=44)
    cleavers = weapon(d + "cleavers.tres", "twin_cleavers", "The Twin Cleavers", light, medium, heavy,
                      damage=22, weight=6, requirement=0, melee=True, two_handed=True, soldier_unit="orc_gorrek")
    # The brother's own weapon (art: twin_brother_cleavers, the colors the other way and hooked): the same moves.
    brother = weapon(d + "twin_cleavers.tres", "twin_brother_cleavers", "The Brother's Cleavers", light, medium, heavy,
                     damage=22, weight=6, requirement=0, melee=True, two_handed=True, soldier_unit="orc_twin")
    whirl = action(
        d + "bladestorm.tres", "bladestorm", "Bladestorm", "Spins both cleavers: a ring of steel.",
        startup=56, active=8, recovery=50, damage=36, hitstun=30, blockstun=14, poise="super", hitstop=14,
        area_radius=110, push_distance=70, push_frames=10, is_special=True, mana_cost=0, **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=100, spacing_tolerance=26, light_weight=20, medium_weight=16,
                 heavy_weight=14, special_weight=14, attack_cooldown_min=80, attack_cooldown_max=130)
    common = dict(damage_percent=100, speed_percent=95, size_percent=140, gear=gear("gorrek"), weapon=cleavers,
                  specials=[whirl], ai=profile, **BOSS)
    unit("orc_gorrek", "Gorrek Cleaver-Twin",
         "One of two orc brothers who share a single life. Cut one down and the other has five seconds to follow, "
         "or the first rises again.", 2, health_percent=520, **common)
    unit("orc_twin", "Gorrek's Twin",
         "The other brother, a mirror in red war paint. If he falls, kill Gorrek within five seconds.", 2,
         health_percent=520, **dict(common, gear=gear("twin"), weapon=brother))
    buff(d + "blood_bond.tres", "blood_bond", "Blood Bond", duration=60, move_speed_percent=125,
         action_speed_percent=140, hit_bonus_damage=12)


# --- Bloodrage Hakka: Escort Rage ---

def hakka():
    d = "res://data/bosses/hakka/"
    axes = weapon(
        d + "axes.tres", "bloodrage_axes", "The Bloodrage Axes",
        melee(d + "light.tres", "hakka_light", "Axe Rake", 28, 4, 32, 80, 100, 62, 32, "medium"),
        melee(d + "medium.tres", "hakka_medium", "Reaping Arc", 40, 6, 44, 125, 160, 90, 58, "medium", push=40),
        melee(d + "heavy.tres", "hakka_heavy", "Rage Cleave", 58, 7, 52, 200, 180, 60, 42, "heavy", push=54),
        damage=30, weight=12, requirement=0, melee=True, two_handed=True, soldier_unit="orc_hakka")
    toss = projectile(d + "axe_toss_projectile.tres", speed=240, lifetime=100, radius=20, spawn_distance=44)
    throw = action(
        d + "axe_toss.tres", "axe_toss", "Axe Toss", "Hurls an axe down the line.", startup=50, active=4,
        recovery=52, damage=44, hitstun=28, blockstun=14, poise="heavy", hitstop=14, is_special=True, mana_cost=0,
        projectile=toss, **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=120, spacing_tolerance=26, light_weight=18, medium_weight=16,
                 heavy_weight=18, special_weight=14, attack_cooldown_min=80, attack_cooldown_max=140)
    unit("orc_hakka", "Bloodrage Hakka",
         "An orc berserker with five escorts. Every Health his escorts lose feeds his rage, but while they stand they "
         "feed his Barrier: choose which to pay.",
         2, health_percent=850, damage_percent=100, speed_percent=85, size_percent=155, gear=gear("hakka"),
         weapon=axes, specials=[throw], ai=profile, ward_unit="orc_escort", ward_gain_per_second=30, ward_max=400,
         **BOSS)
    ecl = melee(d + "escort_light.tres", "escort_light", "Escort Chop", 26, 4, 32, 75, 80, 44, 26, "medium")
    ecl2 = melee(d + "escort_heavy.tres", "escort_heavy", "Escort Smash", 40, 5, 44, 110, 90, 50, 36, "medium")
    esw = weapon(d + "escort_axe.tres", "escort_axe", "Escort Axe", ecl, ecl, ecl2, damage=16, weight=4,
                 requirement=0, melee=True, soldier_unit="orc_escort")
    eai = ai(d + "escort_ai.tres", aggro_range=800, spacing=70, spacing_tolerance=15, light_weight=30, medium_weight=0,
             heavy_weight=12, special_weight=0, attack_cooldown_min=60, attack_cooldown_max=100)
    unit("orc_escort", "Hakka's Escort", "One of Hakka's five escorts. It feeds his Barrier while it stands, and "
         "his rage when it is hurt.", 1, health_percent=300, damage_percent=100, speed_percent=100, size_percent=115,
         rank=1, potion_drop_percent=0, allow_medium=False, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=False, has_mana=False, has_super_gauge=False, gear=gear("siegebreaker"), weapon=esw, ai=eai)
    for n in range(1, 6):
        buff(d + "rage_%d.tres" % n, "rage_%d" % n, "Bloodrage %d" % n, duration=60, hit_bonus_damage=6 * n,
             action_speed_percent=100 + 6 * n, move_speed_percent=100 + 5 * n)


# --- Gor'Thak, the Red Maw ---

TARGET_SECONDS_SOLO = 900
ASSUMED_DPS = 70
# The fraction of the fight a god can be hurt (its windows open): the rest of the time it is guarded.
UPTIME_PERCENT = 45
HEALTH_PER_100_PERCENT = 420


def gorthak():
    d = "res://data/bosses/gorthak/"
    maul = weapon(
        d + "maul.tres", "red_maw_maul", "The Maul of the Red Maw",
        melee(d + "light.tres", "gorthak_light", "Maul Swat", 40, 5, 44, 90, 170, 70, 34, "medium"),
        melee(d + "medium.tres", "gorthak_medium", "Maul Sweep", 50, 7, 54, 130, 190, 120, 62, "medium", push=50),
        melee(d + "heavy.tres", "gorthak_heavy", "Red Slam", 70, 8, 64, 210, 200, 110, 46, "heavy", push=60),
        damage=34, weight=16, requirement=0, melee=True, two_handed=True, soldier_unit="orc_gorthak")
    spit_shot = projectile(d + "bloodfire_projectile.tres", speed=220, lifetime=120, radius=24, spawn_distance=100)
    spit = action(
        d + "bloodfire.tres", "bloodfire", "Bloodfire", "Spits a gout of burning blood down the line.",
        startup=56, active=4, recovery=58, damage=42, hitstun=26, blockstun=12, poise="heavy", hitstop=12,
        is_special=True, mana_cost=0, projectile=spit_shot, hit_status=STATUS("burning"), **TELEGRAPH)
    roar = action(
        d + "maw_roar.tres", "maw_roar", "Maw Roar", "The god roars: a ring of force shoves you out of reach.",
        startup=64, active=8, recovery=56, damage=38, hitstun=32, blockstun=14, poise="super", hitstop=14,
        area_radius=240, push_distance=110, push_frames=12, is_special=True, mana_cost=0, **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=220, spacing_tolerance=40, light_weight=14, medium_weight=14,
                 heavy_weight=18, special_weight=24, attack_cooldown_min=100, attack_cooldown_max=170)
    health = TARGET_SECONDS_SOLO * ASSUMED_DPS * 100 // HEALTH_PER_100_PERCENT * UPTIME_PERCENT // 100
    unit("orc_gorthak", "Gor'Thak, the Red Maw",
         "The war god of the orcs: a horned beast whose chest is a mouth, in iron his worshippers forged for him. "
         "Armies march at his call, and he can only be hurt when you break their formation. Five phases; the war never stops.",
         2, health_percent=health, damage_percent=100, speed_percent=30, size_percent=340,
         gear=gear("gorthak"), weapon=maul, specials=[spit, roar], ai=profile, **BOSS)
    for uid, title, desc, hp, size, set_id, helm in (
            ("orc_shieldbearer", "Shieldbearer", "One of the shield wall. Break three of five and the wall falls.", 100, 110, "siegebreaker", "shieldbearer"),
            ("orc_pikeman", "Pikeman", "A pikeman of the square. Its pike reaches out in four directions.", 100, 105, "warchief", "pikeman"),
            ("orc_standard", "Standard Bearer", "The standard of the pike square. It falls, the square falls.", 150, 115, "siegebreaker", "standard"),
            ("orc_catapult", "Siege Catapult", "A catapult on the rim. It throws a boulder where the ring shows.", 250, 150, "bonecaller", None),
            ("orc_wolfrider", "Wolf Rider", "A rider of the charge. The column breaks when three fall.", 100, 120, "warchief", "wolfrider")):
        inert(uid, title, desc, hp, size, set_id, maul, d, helm)


if __name__ == "__main__":
    write_armor()
    brakka()
    urzha()
    gorrek()
    hakka()
    gorthak()
    print("wrote data/bosses/{brakka,urzha,gorrek,hakka,gorthak} and data/units/orc_*, war_drum")
