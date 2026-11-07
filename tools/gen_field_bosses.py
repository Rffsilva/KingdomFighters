#!/usr/bin/env python3
"""Writes the Scrapmoor's four field bosses (docs/design/goblin-lands.md, section 4): Snaggle the Pit Queen,
Old Fenwick Trapwright, Gutrot the Cart Baron and Mazka Flamecaller, plus the piglets Snaggle calls and the
ritual fires Mazka keeps. Their signature mechanics are not data: they are `FieldBoss` (scripts/sim/field_boss.gd);
this file writes the kits (weapon, Skills, AI, phases). Every number is a **Proposed** baseline.

  python3 tools/gen_field_bosses.py

Writes data/bosses/<boss>/, data/armor/bosses/ (the helms) and data/units/goblin_<boss>.tres, piglet.tres and
ritual_fire.tres. Built on the helpers of gen_goblin_bosses.py (slow, telegraphed, heavy hitting).
"""
import os
import shutil
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_goblin_bosses import (STATUS, TELEGRAPH, ROOT, Res, action, ai, buff, melee, name, phase,  # noqa: E402
                               projectile, unit, weapon)

SOLDIER = "res://data/armor/soldier/grunt_%s.tres"


# The helms borrow the look (art_id) and icon of an existing boss piece until the field bosses get models of
# their own (docs/todo.md, Open World).
LOOKS = {"skrabba_crown": "skrabba_crown", "cart_cap": "hexmaster_hood", "larva_cap": "hexmaster_hood",
         "hand_cap": "hexmaster_hood", "plate_cap": "hexmaster_hood", "piglet_cap": "hexmaster_hood",
         "fire_cap": "hexmaster_hood"}


def helm(id, title, defense, weight):
    path = f"res://data/armor/bosses/{id}.tres"
    r = Res("ArmorData", "res://scripts/sim/armor_data.gd", path)
    r.set("id", name(id)).set("art_id", name(LOOKS.get(id, id))).set("display_name", title).set("slot", 0).set("rarity", 0)
    r.set("soldier_gear", True).set("defense", defense).set("weight", weight)
    r.write()
    icon = os.path.join(ROOT, "art/icons/armor/%s.png")
    if LOOKS.get(id, id) != id and os.path.exists(icon % LOOKS[id]):
        shutil.copy(icon % LOOKS[id], icon % id)
    return path


def piece(id, title, slot, defense, weight):
    """A piece of a god's own set (tools/lowpoly/god_armor.py): its art is the set's folder of the same id."""
    path = f"res://data/armor/bosses/{id}.tres"
    r = Res("ArmorData", "res://scripts/sim/armor_data.gd", path)
    r.set("id", name(id)).set("display_name", title).set("slot", slot).set("rarity", 0)
    r.set("soldier_gear", True).set("defense", defense).set("weight", weight)
    r.write()
    return path


def god_gear(helm_id, helm_title, pieces, defense=4, weight=4):
    """A full set of the god's own: pieces is [(id, title, slot)] for gloves (1), chest (2) and pants (3)."""
    gear = {"helm": helm(helm_id, helm_title, defense, weight)}
    for pid, title, slot in pieces:
        gear[{1: "gloves", 2: "chest", 3: "pants"}[slot]] = piece(pid, title, slot, 2, 2)
    return gear


def kit_gear(helm_id, helm_title, defense=2, weight=2):
    return {"helm": helm(helm_id, helm_title, defense, weight), "gloves": SOLDIER % "gloves",
            "chest": SOLDIER % "chest", "pants": SOLDIER % "pants"}


def snaggle():
    d = "res://data/bosses/snaggle/"
    ladle = weapon(
        d + "ladle.tres", "pit_queen_ladle", "Pit Queen's Ladle",
        melee(d + "light.tres", "snaggle_light", "Ladle Bonk", 28, 4, 32, 80, 62, 34, 26, "medium"),
        melee(d + "medium.tres", "snaggle_medium", "Tusk Gore", 38, 5, 40, 120, 60, 60, 32, "medium", push=40),
        melee(d + "heavy.tres", "snaggle_heavy", "Boar Stomp", 54, 7, 50, 180, 66, 50, 40, "heavy", push=50,
              move_distance=28, move_start=0, move_frames=18, stop_in_range=True),
        damage=24, weight=10, requirement=0, melee=True, two_handed=True, soldier_unit="goblin_snaggle")
    spit_shot = projectile(d + "mud_spit_projectile.tres", speed=230, lifetime=100, radius=18, spawn_distance=44)
    spit = action(
        d + "mud_spit.tres", "mud_spit", "Mud Spit", "Spits a glob of mud down the line: it slows.",
        startup=46, active=4, recovery=50, damage=34, hitstun=26, blockstun=12, poise="heavy", hitstop=12,
        is_special=True, mana_cost=0, projectile=spit_shot, hit_status=STATUS("slowed"), **TELEGRAPH)
    squeal = action(
        d + "squeal.tres", "squeal", "Squeal", "Calls two piglets. When one is hit it bursts into mud.",
        startup=60, active=6, recovery=40, no_hitbox=True, is_special=True, mana_cost=0,
        summon_unit="piglet", summon_count=2, **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=140, spacing_tolerance=30, light_weight=22, medium_weight=16,
                 heavy_weight=14, special_weight=24, attack_cooldown_min=80, attack_cooldown_max=140)
    phases = [phase(d + "phase_1.tres", 70, squeal), phase(d + "phase_2.tres", 35, squeal)]
    unit("goblin_snaggle", "Snaggle the Pit Queen",
         "A goblin queen on a boar. Her boar digs under the mud and bursts up beneath whoever stood still longest: "
         "keep moving when the bell rings.",
         2, health_percent=700, damage_percent=100, speed_percent=85, size_percent=150, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False,
         gear=god_gear("snaggle_crown", "Pit Queen's Crown", [("snaggle_mantle", "Pit Queen's Mantle", 2), ("snaggle_wraps", "Pit Queen's Wraps", 1), ("snaggle_skirt", "Pit Queen's Skirt", 3)], 2, 2), weapon=ladle, specials=[spit, squeal], ai=profile,
         phases=phases)

    nip = melee(d + "piglet_light.tres", "piglet_nip", "Nip", 20, 3, 24, 60, 40, 24, 16, "light")
    nipper = weapon(d + "piglet_nip.tres", "piglet_nip_weapon", "Piglet Nip", nip, nip, nip, damage=10, weight=1,
                    requirement=0, melee=True, soldier_unit="piglet")
    pig_ai = ai(d + "piglet_ai.tres", aggro_range=800, spacing=50, spacing_tolerance=15, light_weight=40,
                medium_weight=0, heavy_weight=0, special_weight=0, attack_cooldown_min=50, attack_cooldown_max=90)
    unit("piglet", "Piglet",
         "A squealing piglet. Hit it and it bursts into a patch of mud that slows whoever stands in it.",
         0, health_percent=30, damage_percent=100, speed_percent=125, size_percent=60, rank=0,
         potion_drop_percent=0, allow_medium=False, allow_heavy=False, can_block=False, can_dodge=False,
         uses_skills=False, has_mana=False, has_super_gauge=False,
         gear=kit_gear("piglet_cap", "Piglet Cap", 0, 0), weapon=nipper, ai=pig_ai)


def fenwick():
    d = "res://data/bosses/fenwick/"
    wrench = weapon(
        d + "wrench.tres", "tinker_wrench", "Tinker's Wrench",
        melee(d + "light.tres", "fenwick_light", "Wrench Rap", 24, 3, 30, 80, 60, 32, 24, "medium"),
        melee(d + "medium.tres", "fenwick_medium", "Spanner Swing", 34, 5, 38, 120, 60, 62, 30, "medium"),
        melee(d + "heavy.tres", "fenwick_heavy", "Anvil Drop", 50, 6, 46, 170, 64, 46, 38, "heavy", push=44),
        damage=22, weight=8, requirement=0, melee=True, two_handed=True, soldier_unit="goblin_fenwick")
    lob_shot = projectile(d + "gear_lob_projectile.tres", speed=230, lifetime=70, radius=14, spawn_distance=50,
                          burst_radius=80, hit_back_percent=0, hit_back_speed=0, hit_back_fuse=0)
    lob = action(
        d + "gear_lob.tres", "gear_lob", "Gear Lob", "Lobs a spiked gear: it lands where the ring shows.",
        startup=48, active=4, recovery=54, damage=44, hitstun=30, blockstun=14, poise="heavy", hitstop=14,
        is_special=True, mana_cost=0, projectile=lob_shot, **TELEGRAPH)
    net_shot = projectile(d + "net_shot_projectile.tres", speed=260, lifetime=90, radius=16, spawn_distance=40)
    net = action(
        d + "net_shot.tres", "net_shot", "Net Shot", "Fires a weighted net: it roots whoever it hits.",
        startup=52, active=4, recovery=56, damage=20, hitstun=20, blockstun=10, poise="heavy", hitstop=10,
        is_special=True, mana_cost=0, projectile=net_shot, hit_status=STATUS("rooted"), **TELEGRAPH)
    wind_buff = buff(d + "wound_up.tres", "wound_up", "Wound Up", duration=3600, action_speed_percent=125)
    wind = action(
        d + "wind_up.tres", "wind_up", "Wind Up", "Winds himself up: faster for the rest of the fight.",
        startup=50, active=4, recovery=36, no_hitbox=True, is_special=True, mana_cost=0, self_buff=wind_buff,
        **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=300, spacing_tolerance=40, light_weight=8, medium_weight=6, heavy_weight=6,
                 special_weight=50, attack_cooldown_min=70, attack_cooldown_max=120)
    unit("goblin_fenwick", "Old Fenwick Trapwright",
         "A goblin tinkerer in a yard full of trap plates that stay for the whole fight: spikes, nets and "
         "springs. He holds his ground, so you must cross the floor to reach him.",
         2, health_percent=650, damage_percent=100, speed_percent=45, size_percent=120, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False,
         gear=god_gear("fenwick_goggles", "Trapwright's Goggles", [("fenwick_vest", "Trapwright's Vest", 2), ("fenwick_gloves", "Trapwright's Gloves", 1), ("fenwick_overalls", "Trapwright's Overalls", 3)], 2, 2), weapon=wrench, specials=[lob, net, wind],
         ai=profile, phases=[phase(d + "phase_1.tres", 50, wind)])


def gutrot():
    d = "res://data/bosses/gutrot/"
    scepter = weapon(
        d + "scepter.tres", "baron_scepter", "Baron's Scepter",
        melee(d + "light.tres", "gutrot_light", "Scepter Whack", 30, 4, 34, 90, 64, 36, 28, "medium"),
        melee(d + "medium.tres", "gutrot_medium", "Wheel Sweep", 40, 6, 42, 140, 62, 70, 34, "medium", push=44),
        melee(d + "heavy.tres", "gutrot_heavy", "Throne Slam", 58, 8, 54, 210, 70, 52, 44, "heavy", push=54),
        damage=28, weight=12, requirement=0, melee=True, two_handed=True, soldier_unit="goblin_gutrot")
    gravy = action(
        d + "gravy_splash.tres", "gravy_splash", "Gravy Splash", "Upends the tureen: a ring of scalding gravy.",
        startup=64, active=6, recovery=50, damage=40, hitstun=32, blockstun=14, poise="super", hitstop=14,
        area_radius=130, push_distance=80, push_frames=10, is_special=True, mana_cost=0,
        hit_status=STATUS("burning"), **TELEGRAPH)
    roar_buff = buff(d + "bellow.tres", "bellow", "Bellow", duration=3600, move_speed_percent=115,
                     action_speed_percent=115)
    roar = action(
        d + "bellow_move.tres", "bellow", "Bellow", "Bellows: faster for the rest of the fight.",
        startup=50, active=4, recovery=36, no_hitbox=True, is_special=True, mana_cost=0, self_buff=roar_buff,
        **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=110, spacing_tolerance=30, light_weight=18, medium_weight=16,
                 heavy_weight=18, special_weight=18, attack_cooldown_min=90, attack_cooldown_max=150)
    unit("goblin_gutrot", "Gutrot the Cart Baron",
         "A fat noble on a wheeled throne. The throne charges in straight lines: sidestep it into the arena "
         "posts, and a wheel breaks. Three wheels, and he is stuck.",
         2, health_percent=800, damage_percent=100, speed_percent=70, size_percent=170, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False,
         gear=god_gear("gutrot_helmet", "Baron's Helmet", [("gutrot_planks", "Baron's Planks", 2), ("gutrot_fists", "Baron's Banded Fists", 1), ("gutrot_chaps", "Baron's Chaps", 3)], 3, 4), weapon=scepter, specials=[gravy], ai=profile,
         phases=[phase(d + "phase_1.tres", 50, roar)])


def mazka():
    d = "res://data/bosses/mazka/"
    staff = weapon(
        d + "staff.tres", "flamecaller_staff", "Flamecaller's Staff",
        melee(d + "light.tres", "mazka_light", "Staff Rap", 20, 3, 26, 80, 60, 30, 24, "medium"),
        melee(d + "medium.tres", "mazka_medium", "Ember Sweep", 30, 5, 34, 120, 56, 62, 30, "medium"),
        melee(d + "heavy.tres", "mazka_heavy", "Cinder Slam", 44, 6, 44, 170, 64, 40, 38, "heavy", push=44),
        damage=20, weight=4, requirement=0, magic=True, two_handed=True, soldier_unit="goblin_mazka")
    bolt_shot = projectile(d + "ember_bolt_projectile.tres", speed=220, lifetime=110, radius=18, spawn_distance=40)
    bolt = action(
        d + "ember_bolt.tres", "ember_bolt", "Ember Bolt", "A slow bolt of cinders down the line: it burns.",
        startup=48, active=4, recovery=50, damage=40, hitstun=28, blockstun=14, poise="heavy", hitstop=14,
        is_special=True, mana_cost=0, projectile=bolt_shot, hit_status=STATUS("burning"), **TELEGRAPH)
    ring = action(
        d + "flame_ring.tres", "flame_ring", "Flame Ring", "A ring of flame bursts round her and shoves you away.",
        startup=60, active=6, recovery=48, damage=34, hitstun=30, blockstun=14, poise="super", hitstop=14,
        area_radius=120, push_distance=90, push_frames=10, is_special=True, mana_cost=0,
        hit_status=STATUS("burning"), **TELEGRAPH)
    buff(d + "fire_fury.tres", "fire_fury", "Fire Fury", duration=60, move_speed_percent=130,
         action_speed_percent=130)
    profile = ai(d + "ai.tres", spacing=250, spacing_tolerance=30, light_weight=10, medium_weight=8, heavy_weight=4,
                 special_weight=40, attack_cooldown_min=60, attack_cooldown_max=110, punish_percent=10)
    unit("goblin_mazka", "Mazka Flamecaller",
         "A hexing shaman, Zhog's cousin. Six ritual fires burn in her yard: while any is lit she is shielded "
         "and fast. Put the fires out; she relights one every twenty seconds.",
         2, health_percent=600, damage_percent=100, speed_percent=90, size_percent=110, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False, hover_px=30,
         ward_unit="ritual_fire", ward_gain_per_second=40, ward_max=400,
         gear=god_gear("mazka_headdress", "Flamecaller's Headdress", [("mazka_robe", "Flamecaller's Robe", 2), ("mazka_gloves", "Flamecaller's Gloves", 1), ("mazka_hem", "Flamecaller's Hem", 3)], 1, 1), weapon=staff, specials=[bolt, ring],
         ai=profile)

    still = ai(d + "fire_ai.tres", aggro_range=1, spacing=0, spacing_tolerance=0, light_weight=0, medium_weight=0,
               heavy_weight=0, special_weight=0, attack_cooldown_min=9999, attack_cooldown_max=9999)
    unit("ritual_fire", "Ritual Fire",
         "One of Mazka's six ritual fires. It takes three hits to put out; while it burns it feeds her a Barrier.",
         0, health_percent=800, damage_percent=0, speed_percent=1, size_percent=70, rank=0,
         potion_drop_percent=0, allow_medium=False, allow_heavy=False, can_block=False, can_dodge=False,
         uses_skills=False, has_mana=False, has_super_gauge=False,
         gear=kit_gear("fire_cap", "Fire Cap", 0, 0), weapon=staff, ai=still)


# How much Health the goddess has so that the fight lasts its target (RaceGod.target_seconds_solo) for a
# solo player: seconds x an assumed damage a second x 100 / the Health 100% of a goblin gives at the
# region's top level. Proposed: tune with a bot sim (docs/todo.md).
TARGET_SECONDS_SOLO = 900
ASSUMED_DPS = 25
HEALTH_PER_100_PERCENT = 167


def skrabba():
    d = "res://data/bosses/skrabba/"
    maw = weapon(
        d + "maw.tres", "hoard_mother_hands", "The Hoard Mother's Hands",
        melee(d + "light.tres", "skrabba_light", "Hand Swat", 36, 4, 40, 90, 150, 60, 30, "medium"),
        melee(d + "medium.tres", "skrabba_medium", "Hand Sweep", 46, 6, 48, 130, 150, 110, 36, "medium", push=50),
        melee(d + "heavy.tres", "skrabba_heavy", "Midden Slam", 66, 8, 60, 200, 160, 100, 46, "heavy", push=60),
        damage=30, weight=14, requirement=0, melee=True, two_handed=True, soldier_unit="goblin_skrabba")
    glob = projectile(d + "mud_glob_projectile.tres", speed=210, lifetime=120, radius=24, spawn_distance=90)
    spit = action(
        d + "mud_glob.tres", "mud_glob", "Mud Glob", "Spits a glob of midden: it slows.",
        startup=54, active=4, recovery=56, damage=36, hitstun=26, blockstun=12, poise="heavy", hitstop=12,
        is_special=True, mana_cost=0, projectile=glob, hit_status=STATUS("slowed"), **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=200, spacing_tolerance=40, light_weight=14, medium_weight=14,
                 heavy_weight=18, special_weight=26, attack_cooldown_min=100, attack_cooldown_max=170)
    health = TARGET_SECONDS_SOLO * ASSUMED_DPS * 100 // HEALTH_PER_100_PERCENT
    unit("goblin_skrabba", "Skrabba, the Hoard Mother",
         "A hundred feet of living midden with a cracked porcelain and gold face, too beautiful for the body under "
         "it. She sings a lullaby, and is, for a god, almost kind. Five phases; nothing she does is a hurry.",
         2, health_percent=health, damage_percent=100, speed_percent=30, size_percent=320, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False,
         gear=god_gear("skrabba_crown", "The Hoard Mother's Crown", [
             ("skrabba_gloves", "The Hoard Mother's Rings", 1), ("skrabba_gown", "The Hoard Mother's Gown", 2),
             ("skrabba_skirt", "The Hoard Mother's Skirt", 3)]), weapon=maw, specials=[spit], ai=profile)
    still = ai(d + "still_ai.tres", aggro_range=1, spacing=0, spacing_tolerance=0, light_weight=0, medium_weight=0,
               heavy_weight=0, special_weight=0, attack_cooldown_min=9999, attack_cooldown_max=9999)
    # Inert helpers: the sim moves them (carts) or the fight does what they do (hands, larvae, plates).
    for uid, title, desc, hp, size in (
            ("offering_cart", "Offering Cart", "A goblin cart piled with shinies, rolling to the Hoard Mother's "
             "mouth. Break its wheel before it arrives.", 300, 100),
            ("bomb_larva", "Bomb Larva", "A larva from the Hoard Mother's skirts. It bursts when its fuse is "
             "out: break it first.", 120, 70),
            ("skrabba_hand", "Hand of the Heap", "A hand of rust and cart wheel. Break it and its pattern stops.",
             1500, 160),
            ("gold_plate", "Gold Plate", "A plate of gold on the Hoard Mother's skirts. Only the one that "
             "glints can be broken.", 400, 90)):
        unit(uid, title, desc, 0, health_percent=hp, damage_percent=0, speed_percent=1, size_percent=size, rank=0,
             potion_drop_percent=0, allow_medium=False, allow_heavy=False, can_block=False, can_dodge=False,
             uses_skills=False, has_mana=False, has_super_gauge=False,
             gear=kit_gear({"offering_cart": "cart_cap", "bomb_larva": "larva_cap", "skrabba_hand": "hand_cap",
                            "gold_plate": "plate_cap"}[uid], title, 0, 0),
             weapon=maw, ai=still)
    buff(d + "shiny.tres", "shiny", "Shiny", duration=600, hit_bonus_damage=10)


if __name__ == "__main__":
    skrabba()
    snaggle()
    fenwick()
    gutrot()
    mazka()
    print("wrote data/bosses/{skrabba,snaggle,fenwick,gutrot,mazka}, helms and data/units/ (4 bosses, piglet, ritual_fire)")
