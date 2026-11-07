#!/usr/bin/env python3
"""Writes the Ember Marches' four field bosses and their god (docs/design/ember-marches.md): Cinderwick the
Contractor, Lady Brimstone, the Ashen Magistrate and Forgeborn Axel, plus Zul'Vahar, the Ember Crown, and the
collector imps his third clause sends. Their signature mechanics are not data: they are `DemonBoss`
(scripts/sim/demon_boss.gd) and `ZulVaharFight` (scripts/sim/zul_vahar_fight.gd); this file writes the kits (weapon,
Skills, AI, phases) and the two buff sets the mechanics use. Every number is a **Proposed** baseline.

  python3 tools/gen_demon_field_bosses.py

Writes data/bosses/<boss>/, data/armor/bosses/ (the helms) and data/units/demon_<boss>.tres and collector.tres.
Built on the helpers of gen_goblin_bosses.py (slow, telegraphed, heavy hitting) and copied from gen_field_bosses.py.
"""
import os
import shutil
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_goblin_bosses import (STATUS, TELEGRAPH, ROOT, Res, action, ai, buff, melee, name, phase,  # noqa: E402
                               projectile, unit, weapon)

# The bodies borrow the dungeon demon bosses' sets (data/armor/bosses/); each boss has a helm of its own id whose
# look is borrowed until its model exists (tools/lowpoly/ember_boss_armor.py when it is written).
BODY = {
    "cinderwick": ("vexara_gauntlets", "vexara_plate", "vexara_greaves"),
    "brimstone": ("vexara_gauntlets", "vexara_plate", "vexara_greaves"),
    "magistrate": ("malphas_gauntlets", "malphas_plate", "malphas_greaves"),
    "axel": ("forgelord_gauntlets", "forgelord_plate", "forgelord_greaves"),
    "zulvahar": ("forgelord_gauntlets", "malphas_plate", "forgelord_greaves"),
    "collector": ("malphas_gauntlets", "vexara_plate", "vexara_greaves"),
}
LOOKS = {"cinderwick_hat": "vexara_helm", "brimstone_crown": "vexara_helm", "magistrate_wig": "malphas_helm",
         "axel_helm": "forgelord_helm", "zul_crown": "forgelord_helm", "collector_cap": "vexara_helm"}


def helm(id, title, defense, weight):
    path = f"res://data/armor/bosses/{id}.tres"
    r = Res("ArmorData", "res://scripts/sim/armor_data.gd", path)
    r.set("id", name(id)).set("art_id", name(LOOKS[id])).set("display_name", title).set("slot", 0).set("rarity", 0)
    r.set("soldier_gear", True).set("defense", defense).set("weight", weight)
    r.write()
    icon = os.path.join(ROOT, "art/icons/armor/%s.png")
    if os.path.exists(icon % LOOKS[id]):
        shutil.copy(icon % LOOKS[id], icon % id)
    return path


def piece(id, title, slot, defense, weight):
    """A piece of a boss's own set (tools/lowpoly/ember_boss_armor.py): its art is the folder of the same id."""
    path = f"res://data/armor/bosses/{id}.tres"
    r = Res("ArmorData", "res://scripts/sim/armor_data.gd", path)
    r.set("id", name(id)).set("display_name", title).set("slot", slot).set("rarity", 0)
    r.set("soldier_gear", True).set("defense", defense).set("weight", weight)
    r.write()
    return path


# Each boss's own set: helm, chest, gloves, pants (id, title). The helm is a piece too (slot 0).
OWN = {
    "cinderwick": (("cinderwick_hat", "Contractor's Hat"), ("cinderwick_coat", "Contractor's Coat"),
                   ("cinderwick_cuffs", "Inked Cuffs"), ("cinderwick_trousers", "Clerk's Trousers")),
    "brimstone": (("brimstone_crown", "Duchess's Crown"), ("brimstone_gown", "Molten Gown"),
                  ("brimstone_gloves", "Glass Gloves"), ("brimstone_skirt", "Lava Skirt")),
    "magistrate": (("magistrate_wig", "Burning Wig"), ("magistrate_robe", "Judge's Robe"),
                   ("magistrate_cuffs", "Bench Cuffs"), ("magistrate_hem", "Robe Hem")),
    "axel": (("axel_helm", "Smith's Helm"), ("axel_apron", "Forge Apron"),
             ("axel_gauntlets", "Tong Gauntlets"), ("axel_boots", "Slag Boots")),
    "zulvahar": (("zul_crown", "The Ember Crown"), ("zul_robe", "Robe of Terms"),
                 ("zul_claws", "Glass Claws"), ("zul_hem", "Ember Hem")),
}


def kit_gear(boss, helm_id, helm_title, defense=4, weight=4):
    if boss in OWN:
        names = ("helm", "chest", "gloves", "pants")
        slots = {"helm": 0, "gloves": 1, "chest": 2, "pants": 3}
        return {n: piece(i, t, slots[n], defense if n == "helm" else 2, weight if n == "helm" else 2)
                for n, (i, t) in zip(names, OWN[boss])}
    gloves, chest, pants = BODY[boss]
    p = "res://data/armor/bosses/%s.tres"
    return {"helm": helm(helm_id, helm_title, defense, weight), "gloves": p % gloves, "chest": p % chest,
            "pants": p % pants}


def cinderwick():
    d = "res://data/bosses/cinderwick/"
    lance = weapon(
        d + "lance.tres", "contractors_quill_lance", "The Contractor's Quill-Lance",
        melee(d + "light.tres", "cinderwick_light", "Quill Jab", 26, 3, 30, 80, 130, 36, 24, "medium"),
        melee(d + "medium.tres", "cinderwick_medium", "Fine Print", 36, 5, 38, 120, 150, 40, 30, "medium", push=36),
        melee(d + "heavy.tres", "cinderwick_heavy", "Signature Strike", 52, 6, 46, 180, 180, 46, 38, "heavy",
              push=44, move_distance=26, move_start=0, move_frames=16, stop_in_range=True),
        damage=26, weight=6, requirement=0, melee=True, two_handed=True, soldier_unit="demon_cinderwick")
    brand_shot = projectile(d + "brand_projectile.tres", speed=240, lifetime=100, radius=16, spawn_distance=44)
    brand = action(
        d + "brand.tres", "brand", "Brand", "Throws a burning brand down the line: whoever it hits burns.",
        startup=46, active=4, recovery=50, damage=40, hitstun=26, blockstun=12, poise="heavy", hitstop=12,
        is_special=True, mana_cost=0, projectile=brand_shot, hit_status=STATUS("burning"), **TELEGRAPH)
    interest = action(
        d + "interest.tres", "interest", "Interest", "A ring of ledger-fire bursts round him.",
        startup=60, active=6, recovery=48, damage=36, hitstun=28, blockstun=14, poise="super", hitstop=14,
        area_radius=130, push_distance=80, push_frames=10, is_special=True, mana_cost=0,
        hit_status=STATUS("burning"), **TELEGRAPH)
    for n in (1, 2, 3):
        buff(d + f"debt_{n}.tres", f"debt_{n}", f"Debt Collected {n}", duration=60,
             hit_bonus_damage=8 * n, action_speed_percent=100 + 8 * n if n < 3 else 125)
    profile = ai(d + "ai.tres", spacing=170, spacing_tolerance=30, light_weight=20, medium_weight=16, heavy_weight=12,
                 special_weight=30, attack_cooldown_min=70, attack_cooldown_max=120)
    unit("demon_cinderwick", "Cinderwick the Contractor",
         "A thin demon in a red coat with a quill-lance and a ledger of souls. Every fourteen seconds he names one of "
         "you in a contract: pay it with eight blows or it falls due, and if you die or it falls due he grows "
         "stronger.",
         2, health_percent=720, damage_percent=100, speed_percent=95, size_percent=140, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False,
         gear=kit_gear("cinderwick", "cinderwick_hat", "Contractor's Hat", 3, 3), weapon=lance,
         specials=[brand, interest], ai=profile,
         phases=[phase(d + "phase_1.tres", 66, interest), phase(d + "phase_2.tres", 33, brand)])


def brimstone():
    d = "res://data/bosses/brimstone/"
    fan = weapon(
        d + "fan.tres", "cinder_fan", "The Cinder Fan",
        melee(d + "light.tres", "brimstone_light", "Fan Flick", 24, 3, 28, 80, 120, 40, 24, "medium"),
        melee(d + "medium.tres", "brimstone_medium", "Ash Sweep", 34, 5, 36, 120, 140, 80, 30, "medium", push=40),
        melee(d + "heavy.tres", "brimstone_heavy", "Lava Fling", 50, 6, 46, 170, 170, 60, 38, "heavy", push=50),
        damage=24, weight=3, requirement=0, magic=True, two_handed=True, soldier_unit="demon_brimstone")
    lob_shot = projectile(d + "magma_lob_projectile.tres", speed=220, lifetime=80, radius=16, spawn_distance=50,
                          burst_radius=96, hit_back_percent=0, hit_back_speed=0, hit_back_fuse=0)
    lob = action(
        d + "magma_lob.tres", "magma_lob", "Magma Lob", "Lobs a blob of magma: it bursts where the ring shows.",
        startup=50, active=4, recovery=54, damage=44, hitstun=30, blockstun=14, poise="heavy", hitstop=14,
        is_special=True, mana_cost=0, projectile=lob_shot, hit_status=STATUS("burning"), **TELEGRAPH)
    pyre = action(
        d + "pyre_ring.tres", "pyre_ring", "Pyre Ring", "A ring of flame bursts round her and shoves you away.",
        startup=60, active=6, recovery=48, damage=36, hitstun=30, blockstun=14, poise="super", hitstop=14,
        area_radius=130, push_distance=90, push_frames=10, is_special=True, mana_cost=0,
        hit_status=STATUS("burning"), **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=260, spacing_tolerance=40, light_weight=12, medium_weight=10, heavy_weight=6,
                 special_weight=42, attack_cooldown_min=70, attack_cooldown_max=120)
    unit("demon_brimstone", "Lady Brimstone",
         "A demon duchess who floats over a lake of fire. The lava tide rises and falls on a clock: when the floor "
         "glows, run for one of the two lit islands, for the pair shifts every time.",
         2, health_percent=680, damage_percent=100, speed_percent=85, size_percent=135, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False, hover_px=40,
         gear=kit_gear("brimstone", "brimstone_crown", "Duchess's Crown", 2, 2), weapon=fan,
         specials=[lob, pyre], ai=profile, phases=[phase(d + "phase_1.tres", 40, pyre)])


def magistrate():
    d = "res://data/bosses/magistrate/"
    gavel = weapon(
        d + "gavel.tres", "judges_gavel", "The Judge's Gavel",
        melee(d + "light.tres", "magistrate_light", "Gavel Rap", 30, 4, 34, 90, 120, 40, 28, "medium"),
        melee(d + "medium.tres", "magistrate_medium", "Bench Sweep", 40, 6, 42, 130, 140, 70, 34, "medium", push=44),
        melee(d + "heavy.tres", "magistrate_heavy", "Order in Court", 58, 7, 54, 200, 170, 80, 42, "heavy", push=56),
        damage=28, weight=12, requirement=0, melee=True, two_handed=True, soldier_unit="demon_magistrate")
    sentence_shot = projectile(d + "sentence_projectile.tres", speed=250, lifetime=90, radius=18, spawn_distance=44)
    sentence = action(
        d + "sentence.tres", "sentence", "Sentence", "A bolt of ash down the line: it burns.",
        startup=48, active=4, recovery=52, damage=40, hitstun=28, blockstun=14, poise="heavy", hitstop=14,
        is_special=True, mana_cost=0, projectile=sentence_shot, hit_status=STATUS("burning"), **TELEGRAPH)
    contempt = action(
        d + "contempt.tres", "contempt", "Contempt of Court", "The gavel comes down: a ring of ash shoves you away.",
        startup=64, active=6, recovery=50, damage=40, hitstun=32, blockstun=14, poise="super", hitstop=14,
        area_radius=140, push_distance=90, push_frames=10, is_special=True, mana_cost=0,
        hit_status=STATUS("slowed"), **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=120, spacing_tolerance=30, light_weight=18, medium_weight=16,
                 heavy_weight=18, special_weight=20, attack_cooldown_min=90, attack_cooldown_max=150)
    unit("demon_magistrate", "The Ashen Magistrate",
         "A judge of grey ash in a burning wig. He reads a verdict and holds it for three seconds: stand still, "
         "lower your weapons or put your guard down. Whoever breaks it pays; a court that keeps it is overruled.",
         2, health_percent=780, damage_percent=100, speed_percent=70, size_percent=165, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False,
         gear=kit_gear("magistrate", "magistrate_wig", "Burning Wig", 4, 4), weapon=gavel,
         specials=[sentence, contempt], ai=profile, phases=[phase(d + "phase_1.tres", 50, contempt)])


def axel():
    d = "res://data/bosses/axel/"
    hammer = weapon(
        d + "hammer.tres", "forgeborn_hammer", "The Forgeborn Hammer",
        melee(d + "light.tres", "axel_light", "Hammer Tap", 30, 4, 34, 90, 120, 44, 28, "medium"),
        melee(d + "medium.tres", "axel_medium", "Tong Swing", 40, 6, 42, 130, 140, 70, 34, "medium", push=44),
        melee(d + "heavy.tres", "axel_heavy", "Anvil Smash", 60, 8, 54, 210, 160, 90, 44, "heavy", push=58),
        damage=30, weight=14, requirement=0, melee=True, two_handed=True, soldier_unit="demon_axel")
    sparks = action(
        d + "sparks.tres", "sparks", "Sparks", "A ring of sparks bursts off the anvil.",
        startup=58, active=6, recovery=48, damage=34, hitstun=28, blockstun=14, poise="super", hitstop=14,
        area_radius=120, push_distance=80, push_frames=10, is_special=True, mana_cost=0,
        hit_status=STATUS("burning"), **TELEGRAPH)
    slag_shot = projectile(d + "slag_projectile.tres", speed=210, lifetime=80, radius=16, spawn_distance=50,
                           burst_radius=90, hit_back_percent=0, hit_back_speed=0, hit_back_fuse=0)
    slag = action(
        d + "slag_lob.tres", "slag_lob", "Slag Lob", "Flings a gob of slag: it bursts where the ring shows.",
        startup=52, active=4, recovery=54, damage=46, hitstun=30, blockstun=14, poise="heavy", hitstop=14,
        is_special=True, mana_cost=0, projectile=slag_shot, **TELEGRAPH)
    buff(d + "cold_armor.tres", "cold_armor", "Cold Armor", duration=60, damage_taken_percent=50)
    buff(d + "cold_armor_2.tres", "cold_armor_2", "Cold Armor, Twice Forged", duration=60, damage_taken_percent=25)
    profile = ai(d + "ai.tres", spacing=110, spacing_tolerance=30, light_weight=16, medium_weight=16,
                 heavy_weight=20, special_weight=20, attack_cooldown_min=90, attack_cooldown_max=150)
    unit("demon_axel", "Forgeborn Axel",
         "A demon smith in armor he forged on his own back. His plate cools: when the anvil rings, six blows reforge "
         "it. Miss, and it comes back twice as hard.",
         2, health_percent=850, damage_percent=100, speed_percent=68, size_percent=175, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False,
         gear=kit_gear("axel", "axel_helm", "Smith's Helm", 5, 5), weapon=hammer, specials=[sparks, slag],
         ai=profile, phases=[phase(d + "phase_1.tres", 66, sparks), phase(d + "phase_2.tres", 33, slag)])


# How much Health the god has so that the fight lasts its target (RaceGod.target_seconds_solo) for a solo player:
# seconds x an assumed damage a second x 100 / the Health 100% of a demon gives at the region's top level. Proposed:
# tune with a bot sim (docs/todo.md).
TARGET_SECONDS_SOLO = 900
ASSUMED_DPS = 25
# The god: tuned with tools/god_sim.gd region=ember_arena (2026-11-07): the level 25 bot dealt 207 a second in reach and killed
# him in 6 minutes on 25 a second; phases 1 to 4 end on mechanics, so the Health is scaled until the bot takes about 10 minutes (it never dodges, so a player takes longer; 45 and up stalled the bot in phase 5).
GOD_DPS = 33
HEALTH_PER_100_PERCENT = 455


def zulvahar():
    d = "res://data/bosses/zulvahar/"
    scepter = weapon(
        d + "scepter.tres", "ember_scepter", "The Ember Sceptre",
        melee(d + "light.tres", "zul_light", "Sceptre Rap", 36, 4, 40, 90, 150, 60, 30, "medium"),
        melee(d + "medium.tres", "zul_medium", "Terms Sweep", 46, 6, 48, 130, 150, 110, 36, "medium", push=50),
        melee(d + "heavy.tres", "zul_heavy", "Decree", 66, 8, 60, 200, 170, 100, 46, "heavy", push=60),
        damage=32, weight=14, requirement=0, melee=True, two_handed=True, soldier_unit="demon_zulvahar")
    brand_shot = projectile(d + "crown_fire_projectile.tres", speed=220, lifetime=110, radius=22, spawn_distance=90,
                            burst_radius=100, hit_back_percent=0, hit_back_speed=0, hit_back_fuse=0)
    crown_fire = action(
        d + "crown_fire.tres", "crown_fire", "Crown Fire", "Hurls fire from his crown: it bursts where the ring shows.",
        startup=56, active=4, recovery=56, damage=46, hitstun=28, blockstun=12, poise="heavy", hitstop=12,
        is_special=True, mana_cost=0, projectile=brand_shot, hit_status=STATUS("burning"), **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=220, spacing_tolerance=40, light_weight=14, medium_weight=14,
                 heavy_weight=18, special_weight=26, attack_cooldown_min=100, attack_cooldown_max=170)
    health = TARGET_SECONDS_SOLO * GOD_DPS * 100 // HEALTH_PER_100_PERCENT
    unit("demon_zulvahar", "Zul'Vahar, the Ember Crown",
         "A demon king of black glass and ember, taller than the keep, wearing a crown of flame that is a contract "
         "with every soul it has burned. He does not shout: he reads the terms. Five clauses, and each one is a "
         "rule.",
         2, health_percent=health, damage_percent=100, speed_percent=30, size_percent=340, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False,
         gear=kit_gear("zulvahar", "zul_crown", "The Ember Crown", 5, 5), weapon=scepter, specials=[crown_fire],
         ai=profile)
    still = ai(d + "still_ai.tres", aggro_range=1, spacing=0, spacing_tolerance=0, light_weight=0, medium_weight=0,
               heavy_weight=0, special_weight=0, attack_cooldown_min=9999, attack_cooldown_max=9999)
    # The inert helper: the fight moves it (a collector runs for the weakest player) and breaks it when it grabs.
    unit("collector", "Collector",
         "An imp of the Ember Crown's debt office. It runs for the weakest of you and takes what is owed: break it "
         "before it arrives.",
         0, health_percent=450, damage_percent=0, speed_percent=1, size_percent=85, rank=0,
         potion_drop_percent=0, allow_medium=False, allow_heavy=False, can_block=False, can_dodge=False,
         uses_skills=False, has_mana=False, has_super_gauge=False,
         gear=kit_gear("collector", "collector_cap", "Collector's Cap", 0, 0), weapon=scepter, ai=still)


if __name__ == "__main__":
    cinderwick()
    brimstone()
    magistrate()
    axel()
    zulvahar()
    print("wrote data/bosses/{cinderwick,brimstone,magistrate,axel,zulvahar}, helms and data/units/ "
          "(4 field bosses, the god, the collector)")
