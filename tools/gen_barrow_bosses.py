#!/usr/bin/env python3
"""Writes the Barrowfields' four field bosses (docs/design/barrowfields.md, section 3): the Hollow Choir, Knell the
Gravedigger, Sir Marrow-and-Wren and the Bone Cartographer, plus the open grave Knell digs. Their signature mechanics
are not data: they are `BarrowBoss` (scripts/sim/barrow_boss.gd); this file writes the kits (weapon, Skills, AI,
phases). Every number is a **Proposed** baseline.

  python3 tools/gen_barrow_bosses.py

Writes data/bosses/<boss>/, data/armor/bosses/ (the helms) and data/units/skeleton_<boss>.tres and open_grave.tres.
Built on the helpers of gen_goblin_bosses.py (slow, telegraphed, heavy hitting).
"""
import os
import shutil
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_goblin_bosses import (STATUS, TELEGRAPH, ROOT, Res, action, ai, buff, melee, name, phase,  # noqa: E402
                               projectile, unit, weapon)

GLOVES_SLOT, PANTS_SLOT = 1, 3
SOLDIER = "res://data/armor/soldier/grunt_%s.tres"

# The five bosses wear a head piece and a body piece of their own (tools/lowpoly/barrow_boss_armor.py); the open grave's
# cap still borrows the Graveyard knight's helm.
LOOKS = {"choir_hood": "choir_hood", "knell_hat": "knell_hat", "marrow_plume": "marrow_plume",
         "cartographer_cowl": "cartographer_cowl", "morwen_crown": "morwen_crown", "grave_cap": "grave_knight_helm",
         "choir_surplice": "choir_surplice", "knell_coat": "knell_coat", "marrow_doublet": "marrow_doublet",
         "cartographer_coat": "cartographer_coat", "morwen_gown": "morwen_gown",
         "choir_cuffs": "choir_cuffs", "choir_hem": "choir_hem", "knell_gloves": "knell_gloves", "knell_boots": "knell_boots",
         "marrow_cuffs": "marrow_cuffs", "marrow_breeches": "marrow_breeches", "cartographer_gloves": "cartographer_gloves",
         "cartographer_leggings": "cartographer_leggings", "morwen_gauntlets": "morwen_gauntlets", "morwen_hem": "morwen_hem"}
BODY = {"choir_hood": ("choir_surplice", "Choirmaster's Surplice"), "knell_hat": ("knell_coat", "Gravedigger's Coat"),
        "marrow_plume": ("marrow_doublet", "Duellist's Doublet"), "cartographer_cowl": ("cartographer_coat", "Cartographer's Coat"),
        "morwen_crown": ("morwen_gown", "The Hollow Gown")}
# helm id -> (gloves id, title, legs id, title)
LIMBS = {"choir_hood": ("choir_cuffs", "Choirmaster's Cuffs", "choir_hem", "Choirmaster's Hem"),
         "knell_hat": ("knell_gloves", "Gravedigger's Gloves", "knell_boots", "Gravedigger's Boots"),
         "marrow_plume": ("marrow_cuffs", "Duellist's Cuffs", "marrow_breeches", "Duellist's Breeches"),
         "cartographer_cowl": ("cartographer_gloves", "Cartographer's Gloves", "cartographer_leggings", "Cartographer's Leggings"),
         "morwen_crown": ("morwen_gauntlets", "The Hollow Gauntlets", "morwen_hem", "The Hollow Hem")}


def helm(id, title, defense, weight):
    path = f"res://data/armor/bosses/{id}.tres"
    r = Res("ArmorData", "res://scripts/sim/armor_data.gd", path)
    r.set("id", name(id)).set("art_id", name(LOOKS[id])).set("display_name", title).set("slot", 0).set("rarity", 0)
    r.set("soldier_gear", True).set("defense", defense).set("weight", weight)
    r.write()
    icon = os.path.join(ROOT, "art/icons/armor/%s.png")
    if LOOKS[id] != id and os.path.exists(icon % LOOKS[id]):
        shutil.copy(icon % LOOKS[id], icon % id)
    return path


def body(id, title, defense, weight, slot=2):
    path = f"res://data/armor/bosses/{id}.tres"
    r = Res("ArmorData", "res://scripts/sim/armor_data.gd", path)
    r.set("id", name(id)).set("art_id", name(LOOKS[id])).set("display_name", title).set("slot", slot).set("rarity", 0)
    r.set("soldier_gear", True).set("defense", defense).set("weight", weight)
    r.write()
    return path


def kit_gear(helm_id, helm_title, defense=2, weight=2):
    chest = SOLDIER % "chest"
    if helm_id in BODY:
        chest = body(BODY[helm_id][0], BODY[helm_id][1], defense, weight)
    gloves, pants = SOLDIER % "gloves", SOLDIER % "pants"
    if helm_id in LIMBS:
        g, gt, p, pt = LIMBS[helm_id]
        gloves, pants = body(g, gt, defense, weight, GLOVES_SLOT), body(p, pt, defense, weight, PANTS_SLOT)
    return {"helm": helm(helm_id, helm_title, defense, weight), "gloves": gloves,
            "chest": chest, "pants": pants}


def choir():
    d = "res://data/bosses/choir/"
    rod = weapon(
        d + "rod.tres", "choirmaster_rod", "Choirmaster's Rod",
        melee(d + "light.tres", "choir_light", "Baton Rap", 26, 4, 30, 80, 70, 34, 26, "medium"),
        melee(d + "medium.tres", "choir_medium", "Tuning Sweep", 38, 5, 38, 118, 66, 70, 32, "medium", push=40),
        melee(d + "heavy.tres", "choir_heavy", "Final Chord", 54, 7, 48, 175, 72, 50, 40, "heavy", push=50),
        damage=24, weight=6, requirement=0, magic=True, two_handed=True, soldier_unit="skeleton_choir")
    dirge = action(
        d + "dirge.tres", "dirge", "Dirge", "A low note rolls out from the choirmaster in a ring.",
        startup=62, active=6, recovery=50, damage=40, hitstun=30, blockstun=14, poise="super", hitstop=14,
        area_radius=130, push_distance=70, push_frames=10, is_special=True, mana_cost=0, **TELEGRAPH)
    note_shot = projectile(d + "high_note_projectile.tres", speed=240, lifetime=100, radius=16, spawn_distance=44)
    note = action(
        d + "high_note.tres", "high_note", "High Note", "A shrill note down the line: it slows.",
        startup=46, active=4, recovery=50, damage=32, hitstun=24, blockstun=12, poise="heavy", hitstop=12,
        is_special=True, mana_cost=0, projectile=note_shot, hit_status=STATUS("slowed"), **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=180, spacing_tolerance=40, light_weight=14, medium_weight=12,
                 heavy_weight=10, special_weight=40, attack_cooldown_min=80, attack_cooldown_max=140)
    unit("skeleton_choir", "The Hollow Choir",
         "A choirmaster of bone before four singing skulls. Each skull sings in turn, and the song decides which "
         "kind of hit hurts him: iron, arrows, runes or light. Sing the wrong one and the note heals him back.",
         2, health_percent=700, damage_percent=100, speed_percent=80, size_percent=140, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False, revives=0,
         gear=kit_gear("choir_hood", "Choirmaster's Hood", 1, 1), weapon=rod, specials=[dirge, note], ai=profile)


def knell():
    d = "res://data/bosses/knell/"
    spade = weapon(
        d + "spade.tres", "gravedigger_spade", "Gravedigger's Spade",
        melee(d + "light.tres", "knell_light", "Spade Chop", 28, 4, 32, 82, 66, 34, 26, "medium"),
        melee(d + "medium.tres", "knell_medium", "Shovel Sweep", 40, 6, 40, 122, 62, 74, 32, "medium", push=44),
        melee(d + "heavy.tres", "knell_heavy", "Bury", 56, 7, 50, 185, 66, 50, 40, "heavy", push=50),
        damage=26, weight=10, requirement=0, melee=True, two_handed=True, soldier_unit="skeleton_knell")
    clod_shot = projectile(d + "grave_clod_projectile.tres", speed=230, lifetime=90, radius=18, spawn_distance=44)
    clod = action(
        d + "grave_clod.tres", "grave_clod", "Grave Clod", "Flings a clod of grave dirt: it slows.",
        startup=48, active=4, recovery=52, damage=34, hitstun=26, blockstun=12, poise="heavy", hitstop=12,
        is_special=True, mana_cost=0, projectile=clod_shot, hit_status=STATUS("slowed"), **TELEGRAPH)
    toll = action(
        d + "toll.tres", "toll", "Toll", "Strikes the spade on the ground: a ring of shock round him.",
        startup=60, active=6, recovery=48, damage=38, hitstun=30, blockstun=14, poise="super", hitstop=14,
        area_radius=120, push_distance=70, push_frames=10, is_special=True, mana_cost=0, **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=120, spacing_tolerance=30, light_weight=18, medium_weight=16,
                 heavy_weight=16, special_weight=26, attack_cooldown_min=90, attack_cooldown_max=150)
    unit("skeleton_knell", "Knell the Gravedigger",
         "A gravedigger who never finished a grave. He digs open graves round the yard, and each one raises a "
         "Champion when its bell rings. Hit a grave three times to fill it before it does.",
         2, health_percent=720, damage_percent=100, speed_percent=75, size_percent=150, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False, revives=0,
         gear=kit_gear("knell_hat", "Gravedigger's Hat", 2, 2), weapon=spade, specials=[clod, toll], ai=profile)

    still = ai(d + "grave_ai.tres", aggro_range=1, spacing=0, spacing_tolerance=0, light_weight=0, medium_weight=0,
               heavy_weight=0, special_weight=0, attack_cooldown_min=9999, attack_cooldown_max=9999)
    unit("open_grave", "Open Grave",
         "An open grave. Something is climbing out of it. It takes three hits to fill it in before the bell.",
         0, health_percent=800, damage_percent=0, speed_percent=1, size_percent=70, rank=0,
         potion_drop_percent=0, allow_medium=False, allow_heavy=False, can_block=False, can_dodge=False,
         uses_skills=False, has_mana=False, has_super_gauge=False, revives=0,
         gear=kit_gear("grave_cap", "Grave Cap", 0, 0), weapon=spade, ai=still)


def marrow():
    d = "res://data/bosses/marrow/"
    rapier = weapon(
        d + "rapier.tres", "wren_rapier", "Wren, the Rapier",
        melee(d + "light.tres", "marrow_light", "Wren Jab", 22, 3, 26, 78, 92, 28, 24, "medium",
              move_distance=28, move_start=0, move_frames=12, stop_in_range=True),
        melee(d + "medium.tres", "marrow_medium", "Wren Slash", 32, 4, 32, 112, 84, 66, 30, "medium", push=36),
        melee(d + "heavy.tres", "marrow_heavy", "Wren's Thrust", 46, 6, 42, 170, 120, 40, 38, "heavy", push=48,
              move_distance=44, move_start=0, move_frames=18, stop_in_range=True),
        damage=24, weight=6, requirement=0, melee=True, soldier_unit="skeleton_marrow")
    lunge = action(
        d + "lunge.tres", "marrow_lunge", "Duellist's Lunge", "A long lunge across the floor.",
        startup=50, active=6, recovery=48, damage=44, hitstun=32, blockstun=14, poise="heavy", hitstop=14,
        reach=150, half_width=36, push_distance=60, push_frames=10, move_distance=120, move_start=0, move_frames=16,
        is_special=True, mana_cost=0, **TELEGRAPH)
    flourish = action(
        d + "flourish.tres", "flourish", "Flourish", "A sweeping flourish: a ring of cuts round him.",
        startup=56, active=6, recovery=44, damage=36, hitstun=28, blockstun=14, poise="heavy", hitstop=14,
        area_radius=110, push_distance=60, push_frames=10, is_special=True, mana_cost=0, **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=90, spacing_tolerance=25, light_weight=24, medium_weight=18,
                 heavy_weight=12, special_weight=26, attack_cooldown_min=60, attack_cooldown_max=110)
    unit("skeleton_marrow", "Sir Marrow-and-Wren",
         "A duellist skeleton with a wren on his shoulder. He wears the plume of the last kind of hit that landed. "
         "Hit him with that kind again, after a pause, and the wren parries and ripostes. Change your attack.",
         2, health_percent=650, damage_percent=100, speed_percent=95, size_percent=120, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False, revives=0,
         gear=kit_gear("marrow_plume", "Duellist's Plume", 2, 2), weapon=rapier, specials=[lunge, flourish],
         ai=profile)


def cartographer():
    d = "res://data/bosses/cartographer/"
    compass = weapon(
        d + "compass.tres", "iron_compass", "Iron Compass",
        melee(d + "light.tres", "cartographer_light", "Compass Prick", 26, 4, 30, 80, 72, 30, 24, "medium"),
        melee(d + "medium.tres", "cartographer_medium", "Dividers", 38, 5, 38, 118, 66, 70, 30, "medium", push=40),
        melee(d + "heavy.tres", "cartographer_heavy", "Pin the Map", 54, 7, 48, 178, 70, 48, 38, "heavy", push=50),
        damage=24, weight=4, requirement=0, magic=True, two_handed=True, soldier_unit="skeleton_cartographer")
    blot_shot = projectile(d + "ink_blot_projectile.tres", speed=230, lifetime=100, radius=18, spawn_distance=40)
    blot = action(
        d + "ink_blot.tres", "ink_blot", "Ink Blot", "A blot of black ink down the line: it slows.",
        startup=46, active=4, recovery=50, damage=32, hitstun=24, blockstun=12, poise="heavy", hitstop=12,
        is_special=True, mana_cost=0, projectile=blot_shot, hit_status=STATUS("slowed"), **TELEGRAPH)
    sweep = action(
        d + "legend_sweep.tres", "legend_sweep", "Legend Sweep", "Sweeps the map's legend round him in a ring.",
        startup=60, active=6, recovery=48, damage=38, hitstun=30, blockstun=14, poise="super", hitstop=14,
        area_radius=120, push_distance=70, push_frames=10, is_special=True, mana_cost=0, **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=220, spacing_tolerance=40, light_weight=10, medium_weight=8,
                 heavy_weight=8, special_weight=46, attack_cooldown_min=70, attack_cooldown_max=120)
    unit("skeleton_cartographer", "The Bone Cartographer",
         "A mapmaker of bone who redraws the floor under you. Tiles turn to ink in a pattern, flickering one beat "
         "before they burn: read the pattern and stand on the white.",
         2, health_percent=680, damage_percent=100, speed_percent=85, size_percent=130, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False, revives=0,
         gear=kit_gear("cartographer_cowl", "Cartographer's Cowl", 1, 1), weapon=compass, specials=[blot, sweep],
         ai=profile)


# How much Health the god has so that the fight lasts its target for a solo player: seconds x an assumed damage a
# second x 100 / the Health 100% of a skeleton gives at the region's top level. ASSUMED_DPS is the average of the bot sim
# (tools/god_sim.gd region=hollow_arena, 2026-11-07: the level 10 Greatmaul bot dealt 30049 in 206 s, 146 a second over
# the whole fight, no dodging). A player who dodges loses uptime.
TARGET_SECONDS_SOLO = 900
ASSUMED_DPS = 140
HEALTH_PER_100_PERCENT = 190


def morwen():
    d = "res://data/bosses/morwen/"
    sceptre = weapon(
        d + "sceptre.tres", "hollow_sceptre", "The Hollow Sceptre",
        melee(d + "light.tres", "morwen_light", "Sceptre Rap", 34, 4, 38, 88, 140, 58, 28, "medium"),
        melee(d + "medium.tres", "morwen_medium", "Queen's Sweep", 44, 6, 46, 126, 140, 105, 34, "medium", push=50),
        melee(d + "heavy.tres", "morwen_heavy", "Death's Crown", 64, 8, 58, 195, 150, 95, 44, "heavy", push=60),
        damage=30, weight=10, requirement=0, magic=True, two_handed=True, soldier_unit="skeleton_morwen")
    wail_shot = projectile(d + "grave_wail_projectile.tres", speed=210, lifetime=120, radius=24, spawn_distance=90)
    wail = action(
        d + "grave_wail.tres", "grave_wail", "Grave Wail", "A wail of the dead down the line: it slows.",
        startup=54, active=4, recovery=56, damage=36, hitstun=26, blockstun=12, poise="heavy", hitstop=12,
        is_special=True, mana_cost=0, projectile=wail_shot, hit_status=STATUS("slowed"), **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=200, spacing_tolerance=40, light_weight=14, medium_weight=14,
                 heavy_weight=18, special_weight=26, attack_cooldown_min=100, attack_cooldown_max=170)
    health = TARGET_SECONDS_SOLO * ASSUMED_DPS * 100 // HEALTH_PER_100_PERCENT
    unit("skeleton_morwen", "Morwen, the Hollow Queen",
         "A queen of bone, forty feet tall, crowned in a ring of hollow light. She does not stay dead: she falls to "
         "a heap at the end of each of five phases and rises with a rule changed.",
         2, health_percent=health, damage_percent=100, speed_percent=30, size_percent=300, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False, revives=0,
         gear=kit_gear("morwen_crown", "The Hollow Crown", 4, 4), weapon=sceptre, specials=[wail], ai=profile)


if __name__ == "__main__":
    morwen()
    choir()
    knell()
    marrow()
    cartographer()
    print("wrote data/bosses/{choir,knell,marrow,cartographer}, helms and data/units/ (4 bosses, open_grave, Morwen)")
