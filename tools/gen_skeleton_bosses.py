#!/usr/bin/env python3
"""Writes the Graveyard's three skeleton bosses (docs/design/bosses.md): the Bone
King, the Lich and the Grave Knight, and the Lich Thralls the Lich calls. Every
number is a **Proposed** baseline, tweakable here (then rerun this).

  python3 tools/gen_skeleton_bosses.py

Writes data/bosses/<boss>/ (moves, projectiles, buffs, weapon, AI, phases),
data/armor/bosses/ (12 pieces) and data/units/skeleton_*.tres, lich_thrall.tres.
Builds on the helpers of gen_goblin_bosses.py.

The design rule (Ricardo, 2026-10-25): a boss is **slow, telegraphed and heavy
hitting**. Frame numbers are in 60ths of a second.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_goblin_bosses import (STATUS, TELEGRAPH, action, ai, armor, buff, melee, phase,  # noqa: E402
                               projectile, unit, weapon)


# --- The Bone King -------------------------------------------------------------

def bone_king():
    d = "res://data/bosses/bone_king/"
    halberd = weapon(
        d + "bone_king_halberd.tres", "bone_king_halberd", "Bone King's Halberd",
        melee(d + "light.tres", "bone_king_light", "Halberd Poke", 28, 4, 32, 100, 80, 30, 28, "medium",
              move_distance=24, move_start=0, move_frames=14, stop_in_range=True),
        melee(d + "medium.tres", "bone_king_medium", "Reaping Sweep", 40, 6, 40, 135, 74, 84, 34, "medium",
              push=44),
        melee(d + "heavy.tres", "bone_king_heavy", "Executioner's Drop", 56, 8, 52, 225, 78, 46, 44, "heavy",
              push=56, move_distance=36, move_start=0, move_frames=20, stop_in_range=True),
        damage=30, weight=12, requirement=0, melee=True, two_handed=True, soldier_unit="skeleton_bone_king")
    slam = action(
        d + "grave_slam.tres", "grave_slam", "Grave Slam",
        "Drives the halberd into the ground: a ring of bone around him, after a long wind-up.",
        startup=64, active=6, recovery=54, damage=66, hitstun=40, blockstun=16, poise="super", hitstop=16,
        area_radius=120, push_distance=70, push_frames=10, is_special=True, mana_cost=0,
        hit_status=STATUS("staggered"), **TELEGRAPH)
    toss_shot = projectile(d + "bone_toss_projectile.tres", speed=260, lifetime=80, radius=24,
                           spawn_distance=50)
    toss = action(
        d + "bone_toss.tres", "bone_toss", "Bone Toss",
        "Hurls a spinning thigh bone down the line: slow to throw, heavy to catch.",
        startup=48, active=4, recovery=50, damage=58, hitstun=34, blockstun=16, poise="heavy", hitstop=14,
        is_special=True, mana_cost=0, projectile=toss_shot, hit_status=STATUS("bleeding"), **TELEGRAPH)
    roar = action(
        d + "bone_roar.tres", "bone_roar", "Bone Roar",
        "Rattles his crown and roars: skeletons crawl out of the floor and join the fight.",
        startup=80, active=6, recovery=50, no_hitbox=True, is_special=True, mana_cost=0,
        summon_unit="grunt", summon_count=3, **TELEGRAPH)
    # Bone Spires (docs/design/boss-uniques.md): spires burst up under every fighter and across the room.
    spire_shot = projectile(d + "bone_spires_projectile.tres", speed=0, lifetime=60, radius=20,
                            spawn_distance=0, burst_radius=80, rain_count=5, rain_radius=380)
    spires = action(
        d + "bone_spires.tres", "bone_spires", "Bone Spires",
        "Stamps the halberd: spires of bone burst up under each of you and across the floor. The rings show where.",
        startup=70, active=4, recovery=60, damage=58, hitstun=34, blockstun=16, poise="heavy", hitstop=14,
        is_special=True, mana_cost=0, projectile=spire_shot, hit_status=STATUS("bleeding"), **TELEGRAPH)
    fury_buff = buff(d + "kingly_fury_buff.tres", "kingly_fury", "Kingly Fury", duration=3600,
                     move_speed_percent=115, action_speed_percent=115)
    rise = action(
        d + "rise_again.tres", "rise_again", "Rise Again",
        "Gets up from his bones in a rage and calls the dead to his side, faster than before.",
        startup=50, active=6, recovery=40, no_hitbox=True, is_special=True, mana_cost=0,
        summon_unit="grunt", summon_count=4, self_buff=fury_buff, **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=70, light_weight=30, medium_weight=30, heavy_weight=20,
                 special_weight=25, attack_cooldown_min=70, attack_cooldown_max=130)
    gear = {
        "helm": armor("bone_king_crown", "Crown of Bone", 0, 5, 6),
        "gloves": armor("bone_king_gauntlets", "Rusted Gauntlets", 1, 3, 5),
        "chest": armor("bone_king_mantle", "Tattered Mantle", 2, 9, 12),
        "pants": armor("bone_king_greaves", "Grave Greaves", 3, 5, 8),
    }
    phases = [phase(d + "phase_1.tres", 66, roar), phase(d + "phase_2.tres", 33, roar)]
    unit("skeleton_bone_king", "The Bone King",
         "A huge skeleton monarch with a halberd and a rusted crown. Every blow is slow and heavy. Defeated, he "
         "falls apart, and unless you break his bones fast he gets up again, angrier, with the dead at his side.",
         2, health_percent=700, damage_percent=100, speed_percent=65, size_percent=190, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False, revives=2, bones_hits=4, rise_action=rise,
         gear=gear, weapon=halberd, specials=[slam, toss, roar, spires], ai=profile, phases=phases)


# --- The Lich --------------------------------------------------------------------

def lich():
    d = "res://data/bosses/lich/"
    staff = weapon(
        d + "lich_staff.tres", "lich_staff", "Lich's Staff",
        melee(d + "light.tres", "lich_light", "Staff Rap", 22, 3, 28, 80, 62, 30, 24, "medium"),
        melee(d + "medium.tres", "lich_medium", "Bone Sweep", 32, 5, 34, 120, 58, 64, 30, "medium"),
        melee(d + "heavy.tres", "lich_heavy", "Soul Slam", 46, 6, 46, 170, 66, 40, 38, "heavy", push=44),
        damage=22, weight=4, requirement=0, magic=True, two_handed=True, soldier_unit="skeleton_lich")
    orb_shot = projectile(d + "soul_orb_projectile.tres", speed=130, lifetime=130, radius=20,
                          spawn_distance=60, burst_radius=75)
    orb = action(
        d + "soul_orb.tres", "soul_orb", "Soul Orb",
        "Lets a pale orb drift toward you: it bursts where the ring shows when its time is up.",
        startup=52, active=4, recovery=54, damage=56, hitstun=34, blockstun=16, poise="heavy", hitstop=14,
        is_special=True, mana_cost=0, projectile=orb_shot, hit_status=STATUS("slowed"), **TELEGRAPH)
    circle_zone = projectile(d + "grave_circle_zone.tres", speed=0, lifetime=330, radius=130, spawn_distance=0,
                             max_hits=5, hit_interval=60)
    circle = action(
        d + "grave_circle.tres", "grave_circle", "Grave Circle",
        "Bony hands claw out of the floor in a ring and stay there for a few seconds: they hold whoever stands "
        "in it, and keep clawing while you do.",
        startup=66, active=6, recovery=50, damage=32, hitstun=30, blockstun=14, poise="super", hitstop=14,
        is_special=True, mana_cost=0, projectile=circle_zone, hit_status=STATUS("rooted"), **TELEGRAPH)
    raise_thralls = action(
        d + "raise_thralls.tres", "raise_thralls", "Raise Thralls",
        "Calls three Soul Thralls. While they live, they feed him a Barrier.",
        startup=72, active=6, recovery=44, no_hitbox=True, is_special=True, mana_cost=0,
        summon_unit="lich_thrall", summon_count=3, **TELEGRAPH)
    soulfire = buff(d + "soulfire_buff.tres", "soulfire", "Soulfire", duration=3600,
                    move_speed_percent=120, action_speed_percent=125)
    storm = action(
        d + "soul_storm.tres", "soul_storm", "Soul Storm",
        "Tears open his own soul: four more thralls rise, and he casts faster for the rest of the fight.",
        startup=70, active=6, recovery=40, no_hitbox=True, is_special=True, mana_cost=0,
        summon_unit="lich_thrall", summon_count=4, self_buff=soulfire, **TELEGRAPH)
    profile = ai(d + "ai.tres", aggro_range=900, spacing=280, spacing_tolerance=30, light_weight=10,
                 medium_weight=8, heavy_weight=4, special_weight=40, attack_cooldown_min=60,
                 attack_cooldown_max=110, punish_percent=10)
    gear = {
        "helm": armor("lich_crown", "Lich's Crown", 0, 1, 2),
        "gloves": armor("lich_wraps", "Soul Wraps", 1, 0, 1),
        "chest": armor("lich_robe", "Lich's Robe", 2, 2, 3),
        "pants": armor("lich_skirt", "Tattered Skirt", 3, 1, 2),
    }
    phases = [phase(d + "phase_1.tres", 100, raise_thralls), phase(d + "phase_2.tres", 60, raise_thralls),
              phase(d + "phase_3.tres", 25, storm)]
    unit("skeleton_lich", "The Lich",
         "A skeletal sorcerer who floats above the floor. Slow orbs, a ring of grasping hands, and thralls that "
         "feed him a Barrier: break the thralls first.",
         2, health_percent=800, damage_percent=100, speed_percent=85, size_percent=115, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False, hover_px=40, revives=0,
         ward_unit="lich_thrall", ward_gain_per_second=24, ward_max=450,
         gear=gear, weapon=staff, specials=[orb, circle, raise_thralls], ai=profile, phases=phases)

    # The thralls: small floating casters of slow, weak bolts. No bones, no coming back.
    bolt_shot = projectile(d + "soul_bolt_projectile.tres", speed=170, lifetime=90, radius=12,
                           spawn_distance=30)
    bolt = action(
        d + "soul_bolt.tres", "soul_bolt", "Soul Bolt", "A small, slow bolt of cold that slows whoever it hits.",
        startup=40, active=3, recovery=60, damage=14, hitstun=16, blockstun=8, poise="light", hitstop=8,
        is_special=True, mana_cost=0, projectile=bolt_shot, hit_status=STATUS("slowed"))
    thrall_ai = ai(d + "thrall_ai.tres", aggro_range=700, spacing=220, spacing_tolerance=30, light_weight=20,
                   medium_weight=0, heavy_weight=0, special_weight=45, attack_cooldown_min=90,
                   attack_cooldown_max=150)
    pieces = {s: f"res://data/armor/soldier/grunt_{p}.tres" for s, p in
              (("gloves", "gloves"), ("chest", "chest"), ("pants", "pants"))}
    pieces["helm"] = "res://data/armor/bosses/lich_crown.tres"
    unit("lich_thrall", "Soul Thrall",
         "One of the Lich's thralls: a small skeleton that floats and throws slow bolts of cold. Every living "
         "thrall feeds the Lich a Barrier, and a thrall leaves no bones.",
         0, health_percent=45, damage_percent=100, speed_percent=100, size_percent=80, rank=0,
         potion_drop_percent=10, allow_medium=False, allow_heavy=False, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False, hover_px=26, revives=0,
         gear=pieces, weapon=staff, specials=[bolt], ai=thrall_ai)


# --- The Grave Knight ------------------------------------------------------------

def grave_knight():
    d = "res://data/bosses/grave_knight/"
    sword = weapon(
        d + "grave_knight_greatsword.tres", "grave_knight_greatsword", "Grave Knight's Greatsword",
        melee(d + "light.tres", "grave_knight_light", "Blade Jab", 28, 4, 32, 100, 78, 30, 28, "medium",
              move_distance=24, move_start=0, move_frames=14, stop_in_range=True),
        melee(d + "medium.tres", "grave_knight_medium", "Wide Slash", 40, 6, 40, 135, 70, 80, 34, "medium",
              push=44),
        melee(d + "heavy.tres", "grave_knight_heavy", "Overhead Cleave", 58, 8, 54, 230, 74, 48, 44, "heavy",
              push=56, move_distance=32, move_start=0, move_frames=20, stop_in_range=True),
        damage=30, weight=12, requirement=0, melee=True, two_handed=True, soldier_unit="skeleton_grave_knight")
    bash = action(
        d + "shield_bash.tres", "shield_bash", "Shield Bash",
        "Slams the shield into whoever is in front of him: slow, and it staggers.",
        startup=34, active=6, recovery=58, damage=74, hitstun=42, blockstun=16, poise="super", hitstop=16,
        reach=62, half_width=56, push_distance=70, push_frames=10, is_special=True, mana_cost=0,
        hit_status=STATUS("staggered"), **TELEGRAPH)
    wall = action(
        d + "shield_wall.tres", "shield_wall", "Shield Wall",
        "Raises the tower shield and walks forward: hits from the front bounce off. Go around, or wait for the bash.",
        startup=40, active=70, recovery=1, damage=22, hitstun=14, blockstun=10, poise="light", hitstop=8,
        reach=56, half_width=48, push_distance=40, push_frames=8, is_special=True, mana_cost=0,
        move_distance=160, move_start=40, move_frames=70, guard_cut_percent=100, max_boss_phase=0,
        next_action=bash, **TELEGRAPH)
    charge = action(
        d + "grave_charge.tres", "grave_charge", "Grave Charge",
        "Lowers the sword and charges in a straight line: whatever stands in the lane is run over.",
        startup=56, active=14, recovery=72, damage=62, hitstun=40, blockstun=16, poise="heavy", hitstop=16,
        reach=40, half_width=50, push_distance=80, push_frames=10, is_special=True, mana_cost=0,
        move_distance=380, move_start=56, move_frames=14, **TELEGRAPH)
    rend = action(
        d + "dread_rend.tres", "dread_rend", "Dread Rend",
        "With both hands on the greatsword, a long thrust that tears through everything in front of him.",
        startup=62, active=8, recovery=56, damage=84, hitstun=44, blockstun=18, poise="super", hitstop=18,
        reach=130, half_width=44, push_distance=80, push_frames=10, is_special=True, mana_cost=0,
        min_boss_phase=1, **TELEGRAPH)
    toss_shot = projectile(d + "shield_toss_projectile.tres", speed=320, lifetime=70, radius=30,
                           spawn_distance=50)
    unburdened = buff(d + "unburdened_buff.tres", "unburdened", "Unburdened", duration=3600,
                      move_speed_percent=115, action_speed_percent=125)
    toss = action(
        d + "shield_toss.tres", "shield_toss", "Shield Toss",
        "Flings the shield away: it flies down the line, and he fights faster without it.",
        startup=50, active=4, recovery=44, damage=64, hitstun=36, blockstun=16, poise="heavy", hitstop=14,
        is_special=True, mana_cost=0, projectile=toss_shot, self_buff=unburdened, **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=70, light_weight=25, medium_weight=25, heavy_weight=20,
                 special_weight=30, attack_cooldown_min=70, attack_cooldown_max=130)
    gear = {
        "helm": armor("grave_knight_helm", "Great Helm", 0, 7, 8),
        "gloves": armor("grave_knight_gauntlets", "Shield Gauntlets", 1, 5, 6),
        "chest": armor("grave_knight_plate", "Black Plate", 2, 14, 20),
        "pants": armor("grave_knight_greaves", "Plate Greaves", 3, 7, 10),
    }
    phases = [phase(d + "phase_1.tres", 50, toss)]
    unit("skeleton_grave_knight", "The Grave Knight",
         "A tall armored skeleton with a tower shield and a notched greatsword. He walks behind his shield, "
         "which turns every blow from the front, then bashes. At half Health the shield flies off.",
         2, health_percent=1000, damage_percent=100, speed_percent=75, size_percent=150, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False, revives=0, reflect_percent=100,
         gear=gear, weapon=sword, specials=[wall, charge, rend], ai=profile, phases=phases)


if __name__ == "__main__":
    bone_king()
    lich()
    grave_knight()
    print("wrote data/bosses/, data/armor/bosses/ and data/units/skeleton_*.tres, lich_thrall.tres")
