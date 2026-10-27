#!/usr/bin/env python3
"""Writes the bosses of the dungeons from level 11 to 30 (docs/design/bosses.md): Throk Bloodaxe the Orc
Warchief (Warcamp), Mogrash the Mountain Troll (Troll Caverns), Azrakul the Demon Forgelord (Ember Forge)
and Vyrathax the Elder Wyrm (Dragon's Roost). Every number is a **Proposed** baseline, tweakable here
(then rerun this).

  python3 tools/gen_late_bosses.py

Writes data/bosses/<boss>/ (moves, projectiles, buffs, weapon, AI, phases), data/armor/bosses/ (16
pieces) and data/units/<race>_<boss>.tres, and the moves' arm motions and effect looks
(art/human/rig.tres, art/style/effects.tres). Builds on the helpers of gen_goblin_bosses.py.

The design rule (Ricardo, 2026-10-25): a boss is **slow, telegraphed and heavy hitting**. Frame numbers
are in 60ths of a second. Each boss has the race's passive on top (the unit stacks on the race).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_goblin_bosses import (ROOT, STATUS, TELEGRAPH, action, ai, armor, buff, melee, phase,  # noqa: E402
                               projectile, unit, weapon)

# action id -> arm motion, effect look: (damage type, projectile shape or None, area shape or None)
MOTIONS = {}
LOOKS = {}


def look(action_id, motion, damage_type, projectile_shape=None, area_shape=None):
    MOTIONS[action_id] = motion
    LOOKS[action_id] = (damage_type, projectile_shape, area_shape)


# --- Throk Bloodaxe, the Orc Warchief -------------------------------------------------------

def warchief():
    d = "res://data/bosses/warchief/"
    axe = weapon(
        d + "warchief_greataxe.tres", "warchief_greataxe", "Warchief's Greataxe",
        melee(d + "light.tres", "warchief_light", "Axe Jab", 26, 4, 30, 100, 70, 34, 28, "medium",
              move_distance=24, move_start=0, move_frames=12, stop_in_range=True),
        melee(d + "medium.tres", "warchief_medium", "Cleaving Swing", 38, 6, 38, 135, 62, 84, 34, "medium", push=44),
        melee(d + "heavy.tres", "warchief_heavy", "Skull Splitter", 54, 8, 50, 215, 78, 48, 44, "heavy",
              push=56, move_distance=36, move_start=0, move_frames=20, stop_in_range=True),
        damage=30, weight=12, requirement=0, melee=True, two_handed=True, soldier_unit="orc_warchief")
    whirl = action(
        d + "whirling_axes.tres", "whirling_axes", "Whirling Axes",
        "Spins with the greataxe held out: a ring around him after a long wind-up, and he staggers whoever it hits.",
        startup=62, active=8, recovery=56, damage=62, hitstun=40, blockstun=16, poise="super", hitstop=16,
        area_radius=112, push_distance=70, push_frames=10, is_special=True, mana_cost=0,
        hit_status=STATUS("dazed"), **TELEGRAPH)
    leap = action(
        d + "savage_leap.tres", "savage_leap", "Savage Leap",
        "Crouches, then leaps a long way at whoever stands far from him and lands with the axe.",
        startup=54, active=14, recovery=70, damage=60, hitstun=40, blockstun=16, poise="heavy", hitstop=16,
        reach=44, half_width=54, push_distance=80, push_frames=10, is_special=True, mana_cost=0,
        move_distance=380, move_start=54, move_frames=14, **TELEGRAPH)
    rally = buff(d + "war_cry_buff.tres", "war_cry_rally", "Warband Rallied", duration=900, move_speed_percent=110,
                 action_speed_percent=110)
    cry = action(
        d + "war_cry.tres", "war_cry", "War Cry",
        "Bellows an order: orc grunts run in from the walls and fight harder while the Warchief lives.",
        startup=80, active=6, recovery=50, no_hitbox=True, is_special=True, mana_cost=0,
        summon_unit="grunt", summon_count=3, self_buff=rally, **TELEGRAPH)
    fury = buff(d + "blood_fury_buff.tres", "blood_fury", "Blood Fury", duration=3600,
                move_speed_percent=115, action_speed_percent=125)
    bloodrage = action(
        d + "blood_roar.tres", "blood_roar", "Blood Roar",
        "Roars with his own blood in his mouth and calls more of the horde: faster for the rest of the fight.",
        startup=60, active=6, recovery=40, no_hitbox=True, is_special=True, mana_cost=0,
        summon_unit="grunt", summon_count=4, self_buff=fury, **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=64, light_weight=30, medium_weight=30, heavy_weight=20,
                 special_weight=25, attack_cooldown_min=70, attack_cooldown_max=130)
    gear = {
        "helm": armor("warchief_helm", "Bull-Horned Helm", 0, 8, 8),
        "gloves": armor("warchief_gauntlets", "Spiked Gauntlets", 1, 5, 5),
        "chest": armor("warchief_harness", "Studded Harness", 2, 14, 18),
        "pants": armor("warchief_greaves", "Warchief's Greaves", 3, 8, 10),
    }
    phases = [phase(d + "phase_1.tres", 66, cry), phase(d + "phase_2.tres", 33, bloodrage)]
    unit("orc_warchief", "Throk Bloodaxe",
         "The Warchief of the orcs: a hulking, horned brute with a greataxe as wide as a door. Every swing is slow "
         "and heavy, and the more he bleeds, the harder he hits. He calls the horde to his side.",
         2, health_percent=900, damage_percent=100, speed_percent=75, size_percent=170, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False,
         gear=gear, weapon=axe, specials=[whirl, leap, cry], ai=profile, phases=phases)
    look("warchief_light", "halberd_thrust", "slash")
    look("warchief_medium", "axe_cleave", "slash")
    look("warchief_heavy", "hammer_crush", "slash")
    look("whirling_axes", "slam", "slash", area_shape="spin")
    look("savage_leap", "dash", "slash")
    look("war_cry", "roar", "blunt")
    look("blood_roar", "roar", "blunt")


# --- Mogrash, the Mountain Troll -----------------------------------------------------------

def mountain_troll():
    d = "res://data/bosses/mogrash/"
    maul = weapon(
        d + "mountain_maul.tres", "mountain_maul", "Mogrash's Maul",
        melee(d + "light.tres", "mogrash_light", "Slab Shove", 30, 4, 34, 100, 70, 40, 28, "medium",
              move_distance=24, move_start=0, move_frames=14, stop_in_range=True),
        melee(d + "medium.tres", "mogrash_medium", "Boulder Sweep", 42, 6, 42, 135, 64, 90, 34, "medium", push=50),
        melee(d + "heavy.tres", "mogrash_heavy", "Mountain Smash", 60, 8, 56, 220, 80, 54, 44, "heavy",
              push=60, move_distance=32, move_start=0, move_frames=22, stop_in_range=True),
        damage=30, weight=14, requirement=0, melee=True, two_handed=True, soldier_unit="troll_mountain")
    rock_shot = projectile(d + "boulder_projectile.tres", speed=220, lifetime=100, radius=30, spawn_distance=60,
                           burst_radius=90)
    boulder = action(
        d + "boulder_throw.tres", "boulder_throw", "Boulder Throw",
        "Heaves a boulder: it rolls to a stop, and bursts into stone where the ring shows.",
        startup=54, active=4, recovery=54, damage=64, hitstun=36, blockstun=16, poise="heavy", hitstop=14,
        is_special=True, mana_cost=0, projectile=rock_shot, **TELEGRAPH)
    pound = action(
        d + "ground_pound.tres", "ground_pound", "Ground Pound",
        "Brings both fists down: the floor heaves in a wide ring and staggers everything in it.",
        startup=66, active=6, recovery=56, damage=66, hitstun=42, blockstun=16, poise="super", hitstop=16,
        area_radius=132, push_distance=70, push_frames=10, is_special=True, mana_cost=0,
        hit_status=STATUS("dazed"), **TELEGRAPH)
    stone_skin = buff(d + "stoneskin_buff.tres", "stoneskin", "Stoneskin", duration=900, poise_bonus=2,
                      move_speed_percent=105)
    deep = action(
        d + "call_of_the_deep.tres", "call_of_the_deep", "Call of the Deep",
        "Bellows into the caves: troll grunts lumber in, and his skin hardens for a while.",
        startup=78, active=6, recovery=50, no_hitbox=True, is_special=True, mana_cost=0,
        summon_unit="grunt", summon_count=3, self_buff=stone_skin, **TELEGRAPH)
    rage = buff(d + "cave_fury_buff.tres", "cave_fury", "Cave Fury", duration=3600, move_speed_percent=120,
                action_speed_percent=125)
    avalanche = action(
        d + "cave_in.tres", "cave_in", "Cave-In",
        "Roars the ceiling down on his own horde's heads: more trolls rise from the rubble, and he fights faster.",
        startup=70, active=6, recovery=40, no_hitbox=True, is_special=True, mana_cost=0,
        summon_unit="grunt", summon_count=4, self_buff=rage, **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=70, light_weight=25, medium_weight=30, heavy_weight=25,
                 special_weight=25, attack_cooldown_min=80, attack_cooldown_max=140)
    gear = {
        "helm": armor("mountain_crown", "Stone Crown", 0, 8, 10),
        "gloves": armor("mountain_gauntlets", "Rock Fists", 1, 5, 6),
        "chest": armor("mountain_slab", "Slab Breastplate", 2, 16, 24),
        "pants": armor("mountain_greaves", "Boulder Greaves", 3, 8, 12),
    }
    phases = [phase(d + "phase_1.tres", 66, deep), phase(d + "phase_2.tres", 33, avalanche)]
    unit("troll_mountain", "Mogrash the Mountain",
         "A troll as big as a hill, with stone for armor and a slab of rock for a maul. Slow, and he hits like a "
         "landslide; his wounds close on their own, so keep hitting him.",
         2, health_percent=1100, damage_percent=100, speed_percent=65, size_percent=185, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False,
         gear=gear, weapon=maul, specials=[boulder, pound, deep], ai=profile, phases=phases)
    look("mogrash_light", "maul_shove", "blunt")
    look("mogrash_medium", "maul_sweep", "blunt")
    look("mogrash_heavy", "maul_smash", "blunt")
    look("boulder_throw", "throw", "blunt", projectile_shape="boulder")
    look("ground_pound", "slam", "blunt", area_shape="quake")
    look("call_of_the_deep", "roar", "blunt")
    look("cave_in", "roar", "blunt")


# --- Azrakul, the Demon Forgelord ------------------------------------------------------------

def forgelord():
    d = "res://data/bosses/forgelord/"
    hammer = weapon(
        d + "forgelord_hammer.tres", "forgelord_hammer", "Forgelord's Hammer",
        melee(d + "light.tres", "forgelord_light", "Hammer Knock", 26, 4, 32, 100, 66, 38, 28, "medium",
              move_distance=24, move_start=0, move_frames=12, stop_in_range=True),
        melee(d + "medium.tres", "forgelord_medium", "Anvil Swing", 40, 6, 40, 135, 62, 84, 34, "medium", push=44),
        melee(d + "heavy.tres", "forgelord_heavy", "Molten Crush", 56, 8, 52, 215, 76, 50, 44, "heavy",
              push=56, move_distance=36, move_start=0, move_frames=20, stop_in_range=True),
        damage=30, weight=12, requirement=0, melee=True, two_handed=True, soldier_unit="demon_forgelord")
    slam = action(
        d + "molten_slam.tres", "molten_slam", "Molten Slam",
        "Drives the hammer into the floor: a ring of fire around him after a long wind-up, and whoever it touches burns.",
        startup=64, active=6, recovery=54, damage=62, hitstun=40, blockstun=16, poise="super", hitstop=16,
        area_radius=125, push_distance=70, push_frames=10, is_special=True, mana_cost=0,
        hit_status=STATUS("burning"), **TELEGRAPH)
    wave_shot = projectile(d + "fire_wave_projectile.tres", speed=300, lifetime=80, radius=34, spawn_distance=60)
    wave = action(
        d + "fire_wave.tres", "fire_wave", "Fire Wave",
        "Sweeps the hammer along the floor: a wall of fire runs down the line, slow to start and heavy to catch.",
        startup=50, active=4, recovery=52, damage=56, hitstun=34, blockstun=16, poise="heavy", hitstop=14,
        is_special=True, mana_cost=0, projectile=wave_shot, hit_status=STATUS("burning"), **TELEGRAPH)
    imps = action(
        d + "summon_imps.tres", "summon_imps", "Summon Imps",
        "Stamps the floor: imps climb out of the cracks, and their claws burn.",
        startup=76, active=6, recovery=48, no_hitbox=True, is_special=True, mana_cost=0,
        summon_unit="grunt", summon_count=3, **TELEGRAPH)
    overheat_buff = buff(d + "overheat_buff.tres", "overheated", "Overheated", duration=3600,
                         move_speed_percent=120, action_speed_percent=125)
    overheat = action(
        d + "overheat.tres", "overheat", "Overheat",
        "Opens the vents of his armor: the forge roars, two more imps climb out, and he fights faster.",
        startup=60, active=6, recovery=40, no_hitbox=True, is_special=True, mana_cost=0,
        summon_unit="grunt", summon_count=2, self_buff=overheat_buff, **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=64, light_weight=25, medium_weight=30, heavy_weight=20,
                 special_weight=30, attack_cooldown_min=70, attack_cooldown_max=130)
    gear = {
        "helm": armor("forgelord_helm", "Horned Visor", 0, 9, 8),
        "gloves": armor("forgelord_gauntlets", "Forge Gauntlets", 1, 6, 5),
        "chest": armor("forgelord_plate", "Molten Plate", 2, 16, 20),
        "pants": armor("forgelord_greaves", "Slag Greaves", 3, 9, 10),
    }
    phases = [phase(d + "phase_1.tres", 66, imps), phase(d + "phase_2.tres", 30, overheat)]
    unit("demon_forgelord", "Azrakul the Forgelord",
         "The demon who keeps the forge: black plate cracked with molten fire, and a hammer that glows. Every blow "
         "is slow and heavy, and his fire sticks. His imps burn too.",
         2, health_percent=850, damage_percent=100, speed_percent=72, size_percent=170, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False,
         gear=gear, weapon=hammer, specials=[slam, wave, imps], ai=profile, phases=phases)
    look("forgelord_light", "maul_shove", "blunt")
    look("forgelord_medium", "maul_sweep", "blunt")
    look("forgelord_heavy", "maul_smash", "fire")
    look("molten_slam", "slam", "fire", area_shape="flames")
    look("fire_wave", "throw", "fire", projectile_shape="flames")
    look("summon_imps", "roar", "fire")
    look("overheat", "roar", "fire")


# --- Vyrathax, the Elder Wyrm ------------------------------------------------------------------

def wyrm():
    d = "res://data/bosses/wyrm/"
    glaive = weapon(
        d + "wyrm_glaive.tres", "wyrm_glaive", "Wyrm Glaive",
        melee(d + "light.tres", "wyrm_light", "Glaive Thrust", 28, 4, 32, 100, 90, 34, 28, "medium",
              move_distance=24, move_start=0, move_frames=14, stop_in_range=True),
        melee(d + "medium.tres", "wyrm_medium", "Wing Sweep", 40, 6, 40, 135, 70, 94, 34, "medium", push=46),
        melee(d + "heavy.tres", "wyrm_heavy", "Dragon's Rend", 58, 8, 54, 225, 100, 52, 44, "heavy",
              push=56, move_distance=36, move_start=0, move_frames=20, stop_in_range=True),
        damage=30, weight=12, requirement=0, melee=True, two_handed=True, soldier_unit="dragonkin_wyrm")
    breath = action(
        d + "fire_breath.tres", "fire_breath", "Fire Breath",
        "Draws a deep breath, then burns a long cone in front of him. Slow to start, and whoever it hits burns.",
        startup=66, active=20, recovery=60, damage=70, hitstun=40, blockstun=18, poise="super", hitstop=14,
        reach=240, half_width=70, push_distance=40, push_frames=8, is_special=True, mana_cost=0,
        hit_status=STATUS("burning"), **TELEGRAPH)
    tail = action(
        d + "tail_sweep.tres", "tail_sweep", "Tail Sweep",
        "Spins and sweeps his tail round in a wide ring: jump back or be knocked flat.",
        startup=56, active=8, recovery=50, damage=58, hitstun=38, blockstun=16, poise="heavy", hitstop=14,
        area_radius=140, push_distance=80, push_frames=10, is_special=True, mana_cost=0,
        hit_status=STATUS("dazed"), **TELEGRAPH)
    gust_shot = projectile(d + "wing_gust_projectile.tres", speed=340, lifetime=70, radius=36, spawn_distance=50)
    gust = action(
        d + "wing_gust.tres", "wing_gust", "Wing Gust",
        "Beats his wings: a cold gust rolls down the line and slows whoever it hits.",
        startup=50, active=4, recovery=48, damage=40, hitstun=30, blockstun=14, poise="medium", hitstop=12,
        is_special=True, mana_cost=0, projectile=gust_shot, hit_status=STATUS("chilled"), **TELEGRAPH)
    fire_buff = buff(d + "dragonfire_buff.tres", "dragonfire", "Dragonfire", duration=900, move_speed_percent=110,
                     action_speed_percent=115)
    roar = action(
        d + "dragon_roar.tres", "dragon_roar", "Dragon's Roar",
        "Throws back his head and roars: dragonkin grunts drop from the ceiling and the dragonfire burns hotter.",
        startup=80, active=6, recovery=50, no_hitbox=True, is_special=True, mana_cost=0,
        summon_unit="grunt", summon_count=3, self_buff=fire_buff, **TELEGRAPH)
    wrath_buff = buff(d + "elder_wrath_buff.tres", "elder_wrath", "Elder Wrath", duration=3600,
                      move_speed_percent=120, action_speed_percent=130)
    wrath = action(
        d + "elder_wrath.tres", "elder_wrath", "Elder Wrath",
        "The Elder Wyrm wakes fully: more dragonkin rise to his side and he fights faster for the rest of the fight.",
        startup=64, active=6, recovery=40, no_hitbox=True, is_special=True, mana_cost=0,
        summon_unit="grunt", summon_count=4, self_buff=wrath_buff, **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=80, light_weight=25, medium_weight=25, heavy_weight=20,
                 special_weight=35, attack_cooldown_min=70, attack_cooldown_max=130)
    gear = {
        "helm": armor("wyrm_crown", "Crown of the Wyrm", 0, 10, 8),
        "gloves": armor("wyrm_gauntlets", "Scaled Gauntlets", 1, 6, 5),
        "chest": armor("wyrm_scales", "Wyrm Scale Mail", 2, 18, 20),
        "pants": armor("wyrm_greaves", "Scaled Greaves", 3, 10, 10),
    }
    phases = [phase(d + "phase_1.tres", 66, roar), phase(d + "phase_2.tres", 33, wrath)]
    unit("dragonkin_wyrm", "Vyrathax the Elder Wyrm",
         "The oldest of the dragonkin: golden crown, teal scales no blade has scratched, and a glaive of dragonbone. "
         "He breathes a cone of fire, sweeps his tail and calls his kin. Every blow is slow and heavy.",
         2, health_percent=900, damage_percent=100, speed_percent=70, size_percent=175, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False,
         gear=gear, weapon=glaive, specials=[breath, tail, gust, roar], ai=profile, phases=phases)
    look("wyrm_light", "halberd_thrust", "pierce")
    look("wyrm_medium", "halberd_sweep", "slash")
    look("wyrm_heavy", "hammer_crush", "slash")
    look("fire_breath", "spear_lunge", "fire")
    look("tail_sweep", "slam", "slash", area_shape="sweep")
    look("wing_gust", "throw", "nature", projectile_shape="tornado")
    look("dragon_roar", "roar", "fire")
    look("elder_wrath", "roar", "fire")


def insert_after(path, anchor, lines, marker):
    full = os.path.join(ROOT, path)
    with open(full) as f:
        text = f.read()
    if marker in text:
        return
    i = text.index(anchor)
    j = text.index("\n", i) + 1
    with open(full, "w") as f:
        f.write(text[:j] + lines + text[j:])


# How the bosses' weapons rest when the boss stands, and how far the grip is behind the hand.
REST = {"warchief_greataxe": ("shoulder", 0.2), "mountain_maul": ("shoulder", 0.2), "forgelord_hammer": ("shoulder", 0.2),
        "wyrm_glaive": ("lean", 0.3)}


def patch_art_data():
    insert_after("art/human/rig.tres", "rest_hold_of = {",
                 "".join('&"%s": "%s",\n' % (w, h) for w, (h, _) in REST.items()), '&"warchief_greataxe": "shoulder"')
    insert_after("art/human/rig.tres", "grip_behind = {",
                 "".join('&"%s": %s,\n' % (w, g) for w, (_, g) in REST.items()), '&"warchief_greataxe": 0.2')
    motions = "".join('&"%s": "%s",\n' % (a, m) for a, m in MOTIONS.items())
    insert_after("art/human/rig.tres", "attack_motions = {", motions, '&"whirling_axes"')
    for section, index in (("damage_types = {", 0), ("projectile_shapes = {", 1), ("area_shapes = {", 2)):
        lines = ""
        for a, values in LOOKS.items():
            if values[index]:
                lines += '&"%s": &"%s",\n' % (a, values[index])
        insert_after("art/style/effects.tres", section, lines, '&"whirling_axes"' if index == 0 else
                     ('&"boulder_throw": &"boulder"' if index == 1 else '&"molten_slam": &"flames"'))


if __name__ == "__main__":
    warchief()
    mountain_troll()
    forgelord()
    wyrm()
    patch_art_data()
    print("wrote data/bosses/, data/armor/bosses/ and data/units/{orc_warchief,troll_mountain,demon_forgelord,"
          "dragonkin_wyrm}.tres")
