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

# action id -> arm motion, effect look: (element, projectile shape or None, area shape or None)
MOTIONS = {}
LOOKS = {}


def look(action_id, motion, element, projectile_shape=None, area_shape=None):
    MOTIONS[action_id] = motion
    LOOKS[action_id] = (element, projectile_shape, area_shape)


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
        hit_status=STATUS("staggered"), **TELEGRAPH)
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
    # Blood Moon (docs/design/boss-uniques.md): three heavy swings in a row, then he stands exhausted for 3 s,
    # the window to punish him in.
    moon3 = action(
        d + "blood_moon_3.tres", "blood_moon_3", "Blood Moon: Exhausted",
        "The last swing of the blood moon. Then he can barely stand: hit him now.",
        startup=40, active=8, recovery=180, damage=70, hitstun=44, blockstun=18, poise="super", hitstop=18,
        reach=52, half_width=70, push_distance=70, push_frames=10, is_special=True, mana_cost=0, **TELEGRAPH)
    moon2 = action(
        d + "blood_moon_2.tres", "blood_moon_2", "Blood Moon: Second Swing", "",
        startup=34, active=8, recovery=10, damage=64, hitstun=44, blockstun=18, poise="heavy", hitstop=16,
        reach=52, half_width=70, push_distance=60, push_frames=10, is_special=True, mana_cost=0,
        next_action=moon3, **TELEGRAPH)
    moon = action(
        d + "blood_moon.tres", "blood_moon", "Blood Moon",
        "The arena turns red. Three heavy swings in a row, then Throk is exhausted for a moment.",
        startup=70, active=8, recovery=26, damage=64, hitstun=44, blockstun=18, poise="heavy", hitstop=16,
        reach=52, half_width=70, push_distance=60, push_frames=10, is_special=True, mana_cost=0,
        next_action=moon2, **TELEGRAPH)
    # The thrown axe (boss-uniques.md, 33%): after the Blood Roar he hurls the greataxe; it turns at the end of its
    # flight and comes back to his hand, hitting again on the way.
    axe_flight = projectile(d + "hurled_axe_projectile.tres", speed=340, lifetime=150, radius=40, spawn_distance=70,
                            max_hits=3, hit_interval=20, pierce=True, returns=True)
    hurl = action(
        d + "hurl_the_axe.tres", "hurl_the_axe", "Hurl the Axe",
        "Throws the greataxe the length of the room. It turns in the air and comes back to his hand: mind your back.",
        startup=56, active=4, recovery=64, damage=58, hitstun=38, blockstun=16, poise="heavy", hitstop=14,
        is_special=True, mana_cost=0, projectile=axe_flight, min_boss_phase=3, **TELEGRAPH)
    # Bare hands (boss-uniques.md): while the axe is in the air he fights on with his fists: shorter, quicker, lighter.
    fists = weapon(
        d + "warchief_fists.tres", "warchief_fists", "Throk's Fists",
        melee(d + "fist_light.tres", "warchief_fist_light", "Backhand", 22, 4, 26, 70, 52, 34, 24, "medium"),
        melee(d + "fist_medium.tres", "warchief_fist_medium", "Hook", 30, 5, 32, 95, 50, 70, 30, "medium", push=40),
        melee(d + "fist_heavy.tres", "warchief_fist_heavy", "Hammer Fist", 42, 6, 42, 150, 56, 44, 40, "heavy",
              push=50, move_distance=30, move_start=0, move_frames=18, stop_in_range=True),
        damage=30, weight=0, requirement=0, melee=True, two_handed=False, soldier_unit="orc_warchief")
    look("warchief_fist_light", "boss_jab", "blunt")
    look("warchief_fist_medium", "boss_sweep", "blunt")
    look("warchief_fist_heavy", "boss_smash", "blunt")
    profile = ai(d + "ai.tres", spacing=64, light_weight=30, medium_weight=30, heavy_weight=20,
                 special_weight=25, attack_cooldown_min=70, attack_cooldown_max=130)
    gear = {
        "helm": armor("warchief_helm", "Bull-Horned Helm", 0, 8, 8),
        "gloves": armor("warchief_gauntlets", "Spiked Gauntlets", 1, 5, 5),
        "chest": armor("warchief_harness", "Studded Harness", 2, 14, 18),
        "pants": armor("warchief_greaves", "Warchief's Greaves", 3, 8, 10),
    }
    phases = [phase(d + "phase_1.tres", 66, cry), phase(d + "phase_3.tres", 50, moon), phase(d + "phase_2.tres", 33, bloodrage)]
    unit("orc_warchief", "Throk Bloodaxe",
         "The Warchief of the orcs: a hulking, horned brute with a greataxe as wide as a door. Every swing is slow "
         "and heavy, and the more he bleeds, the harder he hits. He calls the horde to his side.",
         2, health_percent=900, damage_percent=100, speed_percent=75, size_percent=170, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False,
         gear=gear, weapon=axe, specials=[whirl, leap, cry, hurl], ai=profile, phases=phases, hunts=True, hunt_seconds=12,
         ramp_step_percent=10, ramp_damage_percent=4, ramp_area_percent=3, unarmed_weapon=fists)
    look("warchief_light", "halberd_thrust", "slash")
    look("warchief_medium", "axe_cleave", "slash")
    look("warchief_heavy", "hammer_crush", "slash")
    look("whirling_axes", "slam", "slash", area_shape="spin")
    look("savage_leap", "dash", "slash")
    look("war_cry", "roar", "blunt")
    for k in ("blood_moon", "blood_moon_2", "blood_moon_3"):
        look(k, "axe_cleave", "slash")
    look("blood_roar", "roar", "blunt")
    look("hurl_the_axe", "throw", "slash", projectile_shape="axe")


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
    shell = buff(d + "stone_shell_buff.tres", "stone_shell", "Stone Shell", duration=1800, poise_bonus=2,
                 damage_taken_percent=60, crack_percent=4)
    pound = action(
        d + "ground_pound.tres", "ground_pound", "Ground Pound",
        "Brings both fists down: the floor heaves in a wide ring and staggers everything in it. Then his skin hardens "
        "into a shell that takes 40% less damage until enough hits crack it.",
        startup=66, active=6, recovery=56, damage=66, hitstun=42, blockstun=16, poise="super", hitstop=16,
        area_radius=132, push_distance=70, push_frames=10, is_special=True, mana_cost=0,
        hit_status=STATUS("staggered"), self_buff=shell, **TELEGRAPH)
    stone_skin = buff(d + "stoneskin_buff.tres", "stoneskin", "Stoneskin", duration=900, poise_bonus=2,
                      move_speed_percent=105)
    deep = action(
        d + "call_of_the_deep.tres", "call_of_the_deep", "Call of the Deep",
        "Bellows into the caves: troll grunts lumber in, and his skin hardens for a while.",
        startup=78, active=6, recovery=50, no_hitbox=True, is_special=True, mana_cost=0,
        summon_unit="grunt", summon_count=3, self_buff=stone_skin, **TELEGRAPH)
    rage = buff(d + "cave_fury_buff.tres", "cave_fury", "Cave Fury", duration=3600, move_speed_percent=120,
                action_speed_percent=125)
    # Avalanche (docs/design/boss-uniques.md): at 33% a wall of boulders rolls across the room from where he stands,
    # with two openings to run through; where the boulders stop they stay as rubble. He calls no more trolls.
    wall_shot = projectile(d + "avalanche_projectile.tres", speed=190, lifetime=220, radius=30, spawn_distance=90,
                           pierce=True, max_hits=8, rolls=True, rain_count=14, rain_lane_px=62, rain_lane_turn=2,
                           rain_lane_wall=True, rain_gaps=2, rain_gap_width=2,
                           rubble_px=56, rubble_seconds=25, rubble_max=10)
    avalanche = action(
        d + "avalanche.tres", "mogrash_avalanche", "Avalanche",
        "Tears the cave wall down: a wall of boulders rolls across the room. Run for one of its two openings; the "
        "boulders stay where they stop, as rubble. He fights faster from now on.",
        startup=84, active=4, recovery=60, damage=70, hitstun=40, blockstun=18, poise="heavy", hitstop=14,
        is_special=True, mana_cost=0, projectile=wall_shot, self_buff=rage, min_boss_phase=2, **TELEGRAPH)
    # Rockfall (docs/design/boss-uniques.md): boulders drop from the ceiling, one on each fighter and more at random.
    fall_shot = projectile(d + "rockfall_projectile.tres", speed=0, lifetime=66, radius=20, spawn_distance=0,
                           burst_radius=90, rain_count=6, rain_radius=420,
                           rubble_px=56, rubble_seconds=25, rubble_max=6)
    rockfall = action(
        d + "rockfall.tres", "rockfall", "Rockfall",
        "Roars at the ceiling: boulders fall, one on each of you and more across the room. The rings show where, "
        "and the rubble stays: use it as cover.",
        startup=70, active=4, recovery=60, damage=60, hitstun=36, blockstun=16, poise="heavy", hitstop=14,
        is_special=True, mana_cost=0, projectile=fall_shot, **TELEGRAPH)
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
         gear=gear, weapon=maul, specials=[boulder, pound, deep, rockfall, avalanche], ai=profile, phases=phases)
    look("mogrash_light", "maul_shove", "blunt")
    look("mogrash_medium", "maul_sweep", "blunt")
    look("mogrash_heavy", "maul_smash", "blunt")
    look("boulder_throw", "throw", "blunt", projectile_shape="boulder")
    look("rockfall", "roar", "blunt", projectile_shape="boulder")
    look("ground_pound", "slam", "blunt", area_shape="quake")
    look("call_of_the_deep", "roar", "blunt")
    look("mogrash_avalanche", "slam", "blunt", projectile_shape="boulder")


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
        "Stamps the floor: imps climb out of the cracks, and their claws burn. While one of his anvils stands they "
        "come tempered, in armor: break the anvils first.",
        startup=76, active=6, recovery=48, no_hitbox=True, is_special=True, mana_cost=0,
        summon_unit="grunt", summon_count=3, summon_temper_at="forge_anvil", summon_tempered_unit="champion",
        **TELEGRAPH)
    # Unbound (docs/design/boss-uniques.md): at 30% he tears off his helm. Every blow heats his armor twice as fast,
    # and a full gauge fires the Unbound Vent: a bigger ring and a flood of lava that stays far longer.
    unbound_buff = buff(d + "unbound_buff.tres", "unbound", "Unbound", duration=36000,
                        move_speed_percent=120, action_speed_percent=125)
    unbound = action(
        d + "unbound.tres", "unbound", "Unbound",
        "Tears off his helm: the forge lights the whole room, every blow heats his armor twice as fast, and each vent "
        "is bigger and floods more of the floor.",
        startup=60, active=6, recovery=40, no_hitbox=True, is_special=True, mana_cost=0,
        self_buff=unbound_buff, **TELEGRAPH)
    look("unbound", "roar", "fire")
    # Forge Anvils (docs/design/boss-uniques.md): burning ground opens on each fighter and across the room and stays.
    anvil_shot = projectile(d + "forge_anvil_projectile.tres", speed=0, lifetime=420, radius=70, spawn_distance=0,
                            max_hits=20, hit_interval=30, rain_count=3, rain_radius=350)
    # The anvils stay (docs/design/boss-uniques.md): two stand where he hammers them and spit a fireball at the
    # nearest fighter every few seconds until they are broken.
    spit_shot = projectile(d + "anvil_fireball_projectile.tres", speed=210, lifetime=110, radius=16, spawn_distance=30)
    spit = action(d + "anvil_fireball.tres", "anvil_fireball", "Anvil Fireball", "A fireball spat by a forge anvil.",
                  startup=46, active=3, recovery=70, damage=22, hitstun=18, blockstun=8, poise="light", hitstop=8,
                  is_special=True, mana_cost=0, projectile=spit_shot, hit_status=STATUS("burning"))
    look("anvil_fireball", "roar", "fire", projectile_shape="fireball")
    anvil_ai = ai(d + "anvil_ai.tres", aggro_range=900, spacing=450, spacing_tolerance=450, light_weight=0,
                  medium_weight=0, heavy_weight=0, special_weight=50, attack_cooldown_min=150, attack_cooldown_max=220)
    unit("forge_anvil", "Forge Anvil",
         "An anvil from Azrakul's forge, still white-hot. It spits a fireball at whoever is nearest every few "
         "seconds. Break it.",
         0, health_percent=70, damage_percent=100, speed_percent=1, size_percent=110, rank=0,
         potion_drop_percent=0, allow_medium=False, allow_heavy=False, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False,
         gear={s: f"res://data/armor/soldier/grunt_{s}.tres" for s in ("gloves", "chest", "pants")},
         weapon=hammer, specials=[spit], ai=anvil_ai, stands_still=True)
    anvils = action(d + "forge_anvils.tres", "forge_anvils", "Forge Anvils",
                    "Hurls anvils from the forge: the ground burns where they land, and two of them stay and spit "
                    "fireballs until you break them.",
                    startup=70, active=4, recovery=60, damage=14, hitstun=10, blockstun=6, poise="light", hitstop=6,
                    is_special=True, mana_cost=0, projectile=anvil_shot, hit_status=STATUS("burning"),
                    summon_unit="forge_anvil", summon_count=2, **TELEGRAPH)
    # Heat gauge (docs/design/boss-uniques.md): every hit he lands adds heat; at full he vents a big Molten Vent ring and
    # lava patches open on each fighter and across the room.
    lava_shot = projectile(d + "lava_tiles_projectile.tres", speed=0, lifetime=420, radius=70, spawn_distance=0,
                           max_hits=20, hit_interval=30, rain_count=4, rain_radius=360)
    lava = action(d + "lava_tiles.tres", "lava_tiles", "Lava Tiles",
                  "The vent's heat cracks the floor: lava opens under each of you and across the room, and stays.",
                  startup=30, active=4, recovery=60, damage=14, hitstun=10, blockstun=6, poise="light", hitstop=6,
                  is_special=True, mana_cost=0, projectile=lava_shot, hit_status=STATUS("burning"), **TELEGRAPH)
    vent = action(d + "molten_vent.tres", "molten_vent", "Molten Vent",
                  "His armor is at full heat: he vents it in a huge ring of fire, and lava breaks through the floor after.",
                  startup=72, active=8, recovery=14, damage=76, hitstun=44, blockstun=18, poise="super", hitstop=18,
                  area_radius=190, push_distance=80, push_frames=10, is_special=True, mana_cost=0,
                  hit_status=STATUS("burning"), next_action=lava, **TELEGRAPH)
    flood_shot = projectile(d + "lava_flood_projectile.tres", speed=0, lifetime=1500, radius=80, spawn_distance=0,
                            max_hits=50, hit_interval=30, rain_count=5, rain_radius=420)
    flood = action(d + "lava_flood.tres", "lava_flood", "Lava Flood",
                   "The floor gives way: lava floods up under each of you and across the room, and stays a long time.",
                   startup=30, active=4, recovery=60, damage=16, hitstun=10, blockstun=6, poise="light", hitstop=6,
                   is_special=True, mana_cost=0, projectile=flood_shot, hit_status=STATUS("burning"), **TELEGRAPH)
    big_vent = action(d + "unbound_vent.tres", "unbound_vent", "Unbound Vent",
                      "Nothing holds the heat in any more: a ring of fire far wider than before, and the floor floods with lava.",
                      startup=78, active=8, recovery=14, damage=88, hitstun=44, blockstun=18, poise="super", hitstop=18,
                      area_radius=260, push_distance=80, push_frames=10, is_special=True, mana_cost=0,
                      hit_status=STATUS("burning"), next_action=flood, **TELEGRAPH)
    look("unbound_vent", "slam", "fire", area_shape="flames")
    look("lava_flood", "roar", "fire", projectile_shape="flames")
    look("molten_vent", "slam", "fire", area_shape="flames")
    look("lava_tiles", "roar", "fire", projectile_shape="flames")
    profile = ai(d + "ai.tres", spacing=64, light_weight=25, medium_weight=30, heavy_weight=20,
                 special_weight=30, attack_cooldown_min=70, attack_cooldown_max=130)
    gear = {
        "helm": armor("forgelord_helm", "Horned Visor", 0, 9, 8),
        "gloves": armor("forgelord_gauntlets", "Forge Gauntlets", 1, 6, 5),
        "chest": armor("forgelord_plate", "Molten Plate", 2, 16, 20),
        "pants": armor("forgelord_greaves", "Slag Greaves", 3, 9, 10),
    }
    phases = [phase(d + "phase_1.tres", 66, imps), phase(d + "phase_2.tres", 30, unbound)]
    unit("demon_forgelord", "Azrakul the Forgelord",
         "The demon who keeps the forge: black plate cracked with molten fire, and a hammer that glows. Every blow "
         "is slow and heavy, and his fire sticks. His imps burn too.",
         2, health_percent=850, damage_percent=100, speed_percent=72, size_percent=170, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False,
         gear=gear, weapon=hammer, specials=[slam, wave, imps, anvils], ai=profile, phases=phases,
         heat_max=100, heat_per_hit=20, heat_vent=vent, unbound_phase=2, unbound_heat_percent=200, unbound_vent=big_vent)
    look("forgelord_light", "maul_shove", "blunt")
    look("forgelord_medium", "maul_sweep", "blunt")
    look("forgelord_heavy", "maul_smash", "fire")
    look("molten_slam", "slam", "fire", area_shape="flames")
    look("fire_wave", "throw", "fire", projectile_shape="flames")
    look("forge_anvils", "roar", "fire", projectile_shape="flames")
    look("summon_imps", "roar", "fire")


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
    # Dragonfire that sweeps (docs/design/boss-uniques.md): the breath starts where he faces and turns a quarter of
    # the room, an eighth at a time, toward the side you stand on. Run the other way, or get behind him.
    breath = action(
        d + "fire_breath.tres", "fire_breath", "Dragonfire Sweep",
        "Draws a deep breath, then burns a long cone in front of him and sweeps it slowly across the room, toward "
        "the side you stand on. Run against the sweep, or get behind him. Whoever it hits burns.",
        startup=66, active=54, recovery=60, damage=70, hitstun=40, blockstun=18, poise="super", hitstop=14,
        reach=260, half_width=70, push_distance=40, push_frames=8, is_special=True, mana_cost=0,
        sweep_turns=2, hit_status=STATUS("burning"), **TELEGRAPH)
    tail = action(
        d + "tail_sweep.tres", "tail_sweep", "Tail Sweep",
        "Spins and sweeps his tail round in a wide ring: jump back or be knocked flat.",
        startup=56, active=8, recovery=50, damage=58, hitstun=38, blockstun=16, poise="heavy", hitstop=14,
        area_radius=140, push_distance=80, push_frames=10, is_special=True, mana_cost=0,
        hit_status=STATUS("staggered"), **TELEGRAPH)
    gust_shot = projectile(d + "wing_gust_projectile.tres", speed=340, lifetime=70, radius=36, spawn_distance=50)
    gust = action(
        d + "wing_gust.tres", "wing_gust", "Wing Gust",
        "Beats his wings: a cold gust rolls down the line and slows whoever it hits.",
        startup=50, active=4, recovery=48, damage=40, hitstun=30, blockstun=14, poise="medium", hitstop=12,
        is_special=True, mana_cost=0, projectile=gust_shot, hit_status=STATUS("slowed"), **TELEGRAPH)
    # Flight (docs/design/boss-uniques.md): at each phase he takes off, untargetable, and rains fire in a lane down the
    # room and then one across it, then comes down on whoever he picked. At 33% the flight is the Dragonstorm: he comes
    # down faster for the rest of the fight and the edge of the arena catches fire and closes in (UnitData.ring_*).
    lane_shot = projectile(d + "fire_lane_projectile.tres", speed=0, lifetime=70, radius=20, spawn_distance=0,
                           burst_radius=90, rain_count=9, rain_lane_px=120, rain_lane_turn=0)
    cross_shot = projectile(d + "fire_cross_projectile.tres", speed=0, lifetime=70, radius=20, spawn_distance=0,
                            burst_radius=90, rain_count=9, rain_lane_px=120, rain_lane_turn=2)
    fall = action(
        d + "wyrmfall.tres", "wyrmfall", "Wyrmfall",
        "Folds his wings and drops on one of you: a wide ring where he lands. Watch his shadow.",
        startup=60, active=8, recovery=56, damage=84, hitstun=44, blockstun=18, poise="super", hitstop=18,
        area_radius=170, push_distance=80, push_frames=10, is_special=True, mana_cost=0,
        invulnerable_from=0, invulnerable_frames=60, move_distance=420, move_start=14, move_frames=44,
        fly_from_px=150, fly_to_px=0, hit_status=STATUS("staggered"), **TELEGRAPH)
    cross = action(
        d + "fire_cross.tres", "fire_cross", "Crossing Fire",
        "Wheels overhead and burns a second lane across the first.",
        startup=40, active=4, recovery=30, damage=60, hitstun=36, blockstun=16, poise="heavy", hitstop=14,
        invulnerable_from=0, invulnerable_frames=74, is_special=True, mana_cost=0, projectile=cross_shot,
        fly_from_px=150, fly_to_px=150, hit_status=STATUS("burning"), next_action=fall, **TELEGRAPH)
    flight = action(
        d + "take_flight.tres", "take_flight", "Take Flight",
        "Beats his wings and is gone into the dark above (nothing can reach him): fire falls in a lane down the room, "
        "then one across it, and then he comes down.",
        startup=50, active=4, recovery=30, damage=60, hitstun=36, blockstun=16, poise="heavy", hitstop=14,
        invulnerable_from=0, invulnerable_frames=84, is_special=True, mana_cost=0, projectile=lane_shot,
        fly_from_px=0, fly_to_px=150, hit_status=STATUS("burning"), next_action=cross, **TELEGRAPH)
    wrath_buff = buff(d + "elder_wrath_buff.tres", "elder_wrath", "Elder Wrath", duration=36000,
                      move_speed_percent=120, action_speed_percent=130)
    rising = action(
        d + "dragonstorm_rising.tres", "dragonstorm_rising", "Dragonstorm",
        "Takes off again and the edge of the roost catches fire: the ring closes while he circles, fire falls in "
        "lanes, and he comes down faster than before.",
        startup=50, active=4, recovery=30, damage=60, hitstun=36, blockstun=16, poise="heavy", hitstop=14,
        invulnerable_from=0, invulnerable_frames=84, is_special=True, mana_cost=0, projectile=lane_shot,
        fly_from_px=0, fly_to_px=150, hit_status=STATUS("burning"), self_buff=wrath_buff, next_action=cross, **TELEGRAPH)
    for flown in ("take_flight", "dragonstorm_rising", "fire_cross"):
        look(flown, "roar", "fire", projectile_shape="flames")
    look("wyrmfall", "slam", "fire", area_shape="flames")
    # Dragonstorm (docs/design/boss-uniques.md): fire rains in lanes on each fighter and across the room.
    storm_shot = projectile(d + "dragonstorm_projectile.tres", speed=0, lifetime=66, radius=20, spawn_distance=0,
                            burst_radius=100, rain_count=7, rain_radius=480)
    storm = action(d + "dragonstorm.tres", "dragonstorm", "Dragonstorm",
                   "Takes off (untargetable) and the sky burns: fire falls on each of you and across the whole room.",
                   startup=72, active=4, recovery=62, damage=66, hitstun=38, blockstun=16, poise="heavy", hitstop=14,
                   invulnerable_from=0, invulnerable_frames=76, is_special=True, mana_cost=0, projectile=storm_shot, hit_status=STATUS("burning"), **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=80, light_weight=25, medium_weight=25, heavy_weight=20,
                 special_weight=35, attack_cooldown_min=70, attack_cooldown_max=130)
    gear = {
        "helm": armor("wyrm_crown", "Crown of the Wyrm", 0, 10, 8),
        "gloves": armor("wyrm_gauntlets", "Scaled Gauntlets", 1, 6, 5),
        "chest": armor("wyrm_scales", "Wyrm Scale Mail", 2, 18, 20),
        "pants": armor("wyrm_greaves", "Scaled Greaves", 3, 10, 10),
    }
    phases = [phase(d + "phase_1.tres", 66, flight), phase(d + "phase_2.tres", 33, rising)]
    unit("dragonkin_wyrm", "Vyrathax the Elder Wyrm",
         "The oldest of the dragonkin: golden crown, teal scales no blade has scratched, and a glaive of dragonbone. "
         "He breathes a cone of fire, sweeps his tail and calls his kin. Every blow is slow and heavy.",
         2, health_percent=900, damage_percent=100, speed_percent=70, size_percent=175, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False,
         gear=gear, weapon=glaive, specials=[breath, tail, gust, storm], ai=profile, phases=phases,
         ring_phase=2, ring_start_px=560, ring_end_px=280, ring_seconds=50, ring_damage=30, ring_status=STATUS("burning"))
    look("wyrm_light", "halberd_thrust", "pierce")
    look("wyrm_medium", "halberd_sweep", "slash")
    look("wyrm_heavy", "hammer_crush", "slash")
    look("fire_breath", "spear_lunge", "fire")
    look("tail_sweep", "slam", "slash", area_shape="sweep")
    look("dragonstorm", "roar", "fire", projectile_shape="flames")
    look("wing_gust", "throw", "nature", projectile_shape="tornado")


# --- The other two bosses of each dungeon ---------------------------------------------------------
# Every race has 3 bosses (Ricardo, 2026-10-27), like the goblins and the skeletons. Their armor and
# weapons are recolors of the race's first boss's models (late_boss_armor.py, late_boss_weapons.py).

def kit(d, key, wid, wname, unit_id, moves, long=False, damage=30, weight=12):
    """A boss's weapon with its 3 chain moves: moves = [(name, startup, active, recovery, ., hitstun, ., poise)] x3;
    `long` gives the reach of a glaive (like the Wyrm's) instead of an axe's."""
    percents = (100, 135, 215)
    shapes = ((90, 34), (70, 94), (100, 48)) if long else ((70, 34), (62, 84), (78, 48))
    out = []
    for i, (nm, sf, af, rf, _, stun, _, poise) in enumerate(moves):
        slot = ("light", "medium", "heavy")[i]
        if i == 1:
            extra = dict(push=44)
        elif i == 0:
            extra = dict(move_distance=24, move_start=0, move_frames=12, stop_in_range=True)
        else:
            extra = dict(push=56, move_distance=36, move_start=0, move_frames=20, stop_in_range=True)
        out.append(melee(d + slot + ".tres", f"{key}_{slot}", nm, sf, af, rf, percents[i], shapes[i][0], shapes[i][1],
                         stun, poise, **extra))
    return weapon(d + wid + ".tres", wid, wname, *out, damage=damage, weight=weight, requirement=0, melee=True,
                  two_handed=True, soldier_unit=unit_id)


def finish(unit_id, title, desc, d, gear_defs, w, specials, profile, phases, hp, speed, size, ward=None, extra=None):
    gear = {slot: armor(*vals) for slot, vals in gear_defs.items()}
    extra = dict(extra or {})
    if ward:
        extra = dict(ward_unit=ward[0], ward_gain_per_second=ward[1], ward_max=ward[2])
    unit(unit_id, title, desc, 2, health_percent=hp, damage_percent=100, speed_percent=speed, size_percent=size, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False,
         gear=gear, weapon=w, specials=specials, ai=profile, phases=phases, **extra)


def summon_pair(d, base, cname, ctext, ename, etext, status_buff, kind, n1=3, n2=4, sf1=78, sf2=62):
    """The call that opens phase 1 (a few grunts and a short buff) and the one that opens phase 2."""
    b1 = buff(d + base + "_buff.tres", base, cname, duration=900, move_speed_percent=108, action_speed_percent=110)
    call = action(d + base + ".tres", base, cname, ctext, startup=sf1, active=6, recovery=50, no_hitbox=True,
                  is_special=True, mana_cost=0, summon_unit="grunt", summon_count=n1, self_buff=b1, **TELEGRAPH)
    b2 = buff(d + status_buff + "_buff.tres", status_buff, ename, duration=3600, move_speed_percent=118,
              action_speed_percent=125)
    last = action(d + status_buff + ".tres", status_buff, ename, etext, startup=sf2, active=6, recovery=40, no_hitbox=True,
                  is_special=True, mana_cost=0, summon_unit="grunt", summon_count=n2, self_buff=b2, **TELEGRAPH)
    look(base, "roar", kind)
    look(status_buff, "roar", kind)
    return call, last


def bonecaller():
    d = "res://data/bosses/bonecaller/"
    w = kit(d, "bonecaller", "bonecaller_spear", "Bonecaller's Spear", "orc_bonecaller",
            [("Bone Prod", 26, 4, 32, 36, 28, 0, "medium"), ("Skull Sweep", 38, 6, 38, 82, 34, 0, "medium"),
             ("Spirit Thrust", 54, 8, 50, 48, 44, 0, "heavy")], long=True)
    bolt = projectile(d + "bone_volley_projectile.tres", speed=300, lifetime=80, radius=30, spawn_distance=60)
    volley = action(d + "bone_volley.tres", "bone_volley", "Bone Volley",
                    "Hurls a bone spear down the line, slow to throw and heavy to catch.",
                    startup=52, active=4, recovery=52, damage=58, hitstun=34, blockstun=16, poise="heavy", hitstop=14,
                    is_special=True, mana_cost=0, projectile=bolt, **TELEGRAPH)
    wail = action(d + "ghost_wail.tres", "ghost_wail", "Ghost Wail",
                  "Shrieks with the dead in his throat: a ring around him that staggers whoever it hits. The dead he "
                  "raised fall into it, and each one makes it hit harder.",
                  startup=60, active=8, recovery=54, damage=60, hitstun=40, blockstun=16, poise="super", hitstop=16,
                  area_radius=122, push_distance=60, push_frames=10, is_special=True, mana_cost=0,
                  hit_status=STATUS("staggered"), sacrifice_raised_percent=25, sacrifice_max=4, **TELEGRAPH)
    call, last = summon_pair(d, "call_the_fallen", "Call the Fallen",
                             "Chants over a pile of bones: orc grunts rise from the dirt and fight harder.",
                             "Bloodmoon Rite", "Paints his face in blood: more of the horde and a faster Grasha.",
                             "bloodmoon_rite", "blunt", 3, 4)
    # Spirit Totems (docs/design/boss-uniques.md): three bone pillars that shield him (every living totem feeds
    # his Ward Barrier) and fire slow bolts. Break them to reach him.
    totem_bolt_shot = projectile(d + "totem_bolt_projectile.tres", speed=150, lifetime=100, radius=14, spawn_distance=30)
    totem_bolt = action(d + "totem_bolt.tres", "totem_bolt", "Totem Bolt", "A slow bolt of purple ghost-light.",
                        startup=44, active=3, recovery=70, damage=16, hitstun=16, blockstun=8, poise="light", hitstop=8,
                        is_special=True, mana_cost=0, projectile=totem_bolt_shot, hit_status=STATUS("slowed"))
    totem_ai = ai(d + "totem_ai.tres", aggro_range=800, spacing=400, spacing_tolerance=400, light_weight=0,
                  medium_weight=0, heavy_weight=0, special_weight=50, attack_cooldown_min=90, attack_cooldown_max=150)
    totem_gear = {s: f"res://data/armor/soldier/grunt_{p}.tres" for s, p in
                  (("gloves", "gloves"), ("chest", "chest"), ("pants", "pants"))}
    totem_gear["helm"] = "res://data/armor/bosses/bonecaller_helm.tres"
    unit("spirit_totem", "Spirit Totem",
         "A pillar of orc bones and skulls that glows with ghost-light. It shields Grasha while it stands and "
         "spits slow bolts. Break it.",
         0, health_percent=80, damage_percent=100, speed_percent=1, size_percent=120, rank=0,
         potion_drop_percent=0, allow_medium=False, allow_heavy=False, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False, gear=totem_gear,
         weapon=w, specials=[totem_bolt], ai=totem_ai, stands_still=True)
    totems = action(d + "raise_totems.tres", "raise_totems", "Raise Totems",
                    "Drives bone pillars into the ground. While they stand they shield him: break them first.",
                    startup=70, active=6, recovery=46, no_hitbox=True, is_special=True, mana_cost=0,
                    summon_unit="spirit_totem", summon_count=3, **TELEGRAPH)
    # The fallen (boss-uniques.md): only corpses on the floor rise, as ghosts, once each. At 50% he raises them where
    # they lie; at 33% he walks as a fast ghost for 8 s, raises every corpse and plants new totems.
    raise_dead = action(d + "raise_the_fallen.tres", "raise_the_fallen", "Raise the Fallen",
                        "Calls the dead on the floor back up as ghosts. Only what lies there can rise.",
                        startup=66, active=6, recovery=44, no_hitbox=True, is_special=True, mana_cost=0,
                        raise_fallen=3, raise_health_percent=50, **TELEGRAPH)
    ghost = buff(d + "ghost_walk_buff.tres", "ghost_walk", "Ghost Walk", duration=480, move_speed_percent=170,
                 action_speed_percent=115)
    totems_again = action(d + "raise_totems_again.tres", "raise_totems_again", "Raise Totems", "",
                          startup=40, active=6, recovery=36, no_hitbox=True, is_special=True, mana_cost=0,
                          summon_unit="spirit_totem", summon_count=3, **TELEGRAPH)
    ghost_walk = action(d + "ghost_walk.tres", "ghost_walk", "Ghost Walk",
                        "Steps out of his body: a fast ghost for a few seconds, and every corpse in the room rises.",
                        startup=58, active=6, recovery=30, no_hitbox=True, is_special=True, mana_cost=0,
                        self_buff=ghost, raise_fallen=6, raise_health_percent=40, next_action=totems_again, **TELEGRAPH)
    look("raise_the_fallen", "roar", "arcane")
    look("ghost_walk", "roar", "arcane")
    look("raise_totems_again", "roar", "arcane")
    look("raise_totems", "roar", "arcane")
    look("totem_bolt", "throw", "arcane", projectile_shape="orb")
    profile = ai(d + "ai.tres", spacing=140, light_weight=25, medium_weight=25, heavy_weight=20,
                 special_weight=35, attack_cooldown_min=70, attack_cooldown_max=130)
    phases = [phase(d + "phase_0.tres", 100, totems), phase(d + "phase_1.tres", 66, call),
              phase(d + "phase_3.tres", 50, raise_dead), phase(d + "phase_2.tres", 33, ghost_walk)]
    finish("orc_bonecaller", "Grasha the Bonecaller",
           "A shaman of the horde, hung with skulls and wrapped in purple ghost-light. He keeps his distance with a "
           "bone spear and throws volleys of bone, and the dead answer when he calls.",
           d, {"helm": ("bonecaller_helm", "Skull Mask", 0, 7, 6), "gloves": ("bonecaller_gauntlets", "Bone Bracers", 1, 4, 4),
               "chest": ("bonecaller_harness", "Ghost Harness", 2, 12, 14), "pants": ("bonecaller_greaves", "Bone Greaves", 3, 7, 8)},
           w, [volley, wail, call], profile, phases, 700, 78, 150, ward=("spirit_totem", 30, 400))
    look("bonecaller_light", "halberd_thrust", "pierce")
    look("bonecaller_medium", "halberd_sweep", "pierce")
    look("bonecaller_heavy", "spear_lunge", "pierce")
    look("bone_volley", "throw", "pierce", projectile_shape="spear")
    look("ghost_wail", "slam", "arcane", area_shape="shockwave")


def siegebreaker():
    d = "res://data/bosses/siegebreaker/"
    w = kit(d, "siegebreaker", "siege_hammer", "Siege Hammer", "orc_siegebreaker",
            [("Gate Knock", 28, 4, 34, 40, 28, 0, "medium"), ("Ram Swing", 42, 6, 42, 90, 34, 0, "medium"),
             ("Wall Crusher", 60, 8, 56, 54, 44, 0, "heavy")])
    charge = action(d + "ram_charge.tres", "ram_charge", "Ram Charge",
                    "Lowers his shoulder and charges the length of the room, knocking down whatever is in the way.",
                    startup=58, active=16, recovery=72, damage=66, hitstun=42, blockstun=16, poise="heavy", hitstop=16,
                    reach=50, half_width=58, push_distance=90, push_frames=10, is_special=True, mana_cost=0,
                    move_distance=420, move_start=58, move_frames=16, wall_crash_frames=180, max_boss_phase=1, **TELEGRAPH)
    # Siege Gate (boss-uniques.md, 50%): he tears a slab of a gate loose and carries it as a shield. The charge
    # behind it is faster and guards his front, and a wall stops him for longer (4 s).
    gate_buff = buff(d + "siege_gate_buff.tres", "siege_gate", "Siege Gate", duration=36000, move_speed_percent=112)
    gate = action(d + "siege_gate.tres", "siege_gate", "Siege Gate",
                  "Tears a slab of the gate loose and holds it before him: hits from the front barely reach him "
                  "while he charges.",
                  startup=70, active=6, recovery=40, no_hitbox=True, is_special=True, mana_cost=0, self_buff=gate_buff,
                  **TELEGRAPH)
    gate_charge = action(d + "gate_charge.tres", "gate_charge", "Gate Charge",
                         "Charges behind the slab of the gate, faster than before. Get out of the lane: if he meets a "
                         "wall he is down for longer.",
                         startup=44, active=18, recovery=72, damage=72, hitstun=42, blockstun=16, poise="heavy",
                         hitstop=16, reach=54, half_width=66, push_distance=100, push_frames=10, is_special=True,
                         mana_cost=0, move_distance=470, move_start=44, move_frames=18, wall_crash_frames=240,
                         guard_cut_percent=70, block_arc=1, min_boss_phase=2, **TELEGRAPH)
    breach = action(d + "breaching_slam.tres", "breaching_slam", "Breaching Slam",
                    "Brings the hammer down like a battering ram: the floor cracks in a wide ring.",
                    startup=68, active=6, recovery=58, damage=68, hitstun=42, blockstun=16, poise="super", hitstop=16,
                    area_radius=130, push_distance=70, push_frames=10, is_special=True, mana_cost=0,
                    hit_status=STATUS("staggered"), **TELEGRAPH)
    call, last = summon_pair(d, "battle_horn", "Battle Horn",
                             "Blows the horn of the siege: orc grunts pour in from the gate.",
                             "Break the Line", "Throws away the shield wall: more of the horde, and Dukar fights faster.",
                             "break_the_line", "blunt", 3, 4)
    profile = ai(d + "ai.tres", spacing=64, light_weight=25, medium_weight=30, heavy_weight=25,
                 special_weight=25, attack_cooldown_min=80, attack_cooldown_max=140)
    phases = [phase(d + "phase_1.tres", 66, call), phase(d + "phase_3.tres", 50, gate), phase(d + "phase_2.tres", 33, last)]
    finish("orc_siegebreaker", "Dukar Ironjaw the Siege Breaker",
           "An orc in steel plate with an iron jaw, who broke the gates of a hundred keeps. His hammer is a ram, "
           "and he charges with it.",
           d, {"helm": ("siegebreaker_helm", "Iron Jaw Helm", 0, 9, 9), "gloves": ("siegebreaker_gauntlets", "Ram Gauntlets", 1, 6, 6),
               "chest": ("siegebreaker_harness", "Siege Harness", 2, 16, 22), "pants": ("siegebreaker_greaves", "Breaker's Greaves", 3, 9, 11)},
           w, [charge, breach, call, gate_charge], profile, phases, 1000, 68, 175)
    look("siegebreaker_light", "maul_shove", "blunt")
    look("siegebreaker_medium", "maul_sweep", "blunt")
    look("siegebreaker_heavy", "maul_smash", "blunt")
    look("ram_charge", "dash", "blunt")
    look("gate_charge", "dash", "blunt")
    look("siege_gate", "roar", "blunt")
    look("breaching_slam", "slam", "blunt", area_shape="quake")


def bog_troll():
    d = "res://data/bosses/murkgut/"
    w = kit(d, "murkgut", "murkgut_log", "Murkgut's Log", "troll_bog",
            [("Log Shove", 30, 4, 34, 38, 28, 0, "medium"), ("Mire Sweep", 42, 6, 42, 88, 34, 0, "medium"),
             ("Swamp Smash", 60, 8, 56, 52, 44, 0, "heavy")])
    spit_shot = projectile(d + "bog_spit_projectile.tres", speed=240, lifetime=90, radius=30, spawn_distance=60,
                           burst_radius=80)
    spit = action(d + "bog_spit.tres", "bog_spit", "Bog Spit",
                  "Spits a ball of bog muck: it bursts where the ring shows, and whoever it touches is poisoned.",
                  startup=52, active=4, recovery=54, damage=58, hitstun=34, blockstun=16, poise="heavy", hitstop=14,
                  is_special=True, mana_cost=0, projectile=spit_shot, hit_status=STATUS("poisoned"), **TELEGRAPH)
    mire = action(d + "mire_pound.tres", "mire_pound", "Mire Pound",
                  "Slams both fists into the muck: a wide ring of poisonous mud.",
                  startup=66, active=6, recovery=56, damage=62, hitstun=40, blockstun=16, poise="super", hitstop=16,
                  area_radius=130, push_distance=60, push_frames=10, is_special=True, mana_cost=0,
                  hit_status=STATUS("poisoned"), **TELEGRAPH)
    call, last = summon_pair(d, "swamp_call", "Swamp Call",
                             "Bellows over the water: troll grunts wade out of the swamp.",
                             "Rot Frenzy", "The swamp fever takes him: more trolls, and a faster Murkgut.",
                             "rot_frenzy", "nature", 3, 4)
    # Bog Flood: pools of poisonous bog open on each fighter and across the room, and stay.
    pool_shot = projectile(d + "bog_pool_projectile.tres", speed=0, lifetime=480, radius=85, spawn_distance=0,
                           max_hits=30, hit_interval=30, rain_count=5, rain_radius=400)
    flood = action(d + "bog_flood.tres", "bog_flood", "Bog Flood",
                   "Stamps in the muck: pools of poisonous bog open under you and across the room, and they stay.",
                   startup=70, active=4, recovery=60, damage=12, hitstun=10, blockstun=6, poise="light", hitstop=6,
                   is_special=True, mana_cost=0, projectile=pool_shot, hit_status=STATUS("poisoned"), **TELEGRAPH)
    # Submerge: he sinks (ripple, then untargetable), travels under the muck toward the nearest fighter and erupts
    # there after a long telegraph.
    submerge = action(d + "submerge.tres", "submerge", "Submerge",
                      "Sinks into the muck and disappears: he cannot be hit while he swims. Watch the ripple, "
                      "because he bursts out where it stops.",
                      startup=100, active=8, recovery=70, damage=72, hitstun=42, blockstun=16, poise="super", hitstop=16,
                      area_radius=135, push_distance=80, push_frames=10, is_special=True, mana_cost=0,
                      hit_status=STATUS("poisoned"), invulnerable_from=28, invulnerable_frames=80,
                      move_distance=380, move_start=36, move_frames=60, pass_through=True, **TELEGRAPH)
    # Rot Frenzy (boss-uniques.md, 33%): no more trolls from the swamp. He is a walking poison cloud: faster, and every
    # few steps he leaves a pool of bog behind him. Plague: his poison jumps between fighters who stand together.
    frenzy_buff = buff(d + "rot_frenzy_walk_buff.tres", "rot_frenzy_walk", "Rot Frenzy", duration=36000,
                       move_speed_percent=118, action_speed_percent=120)
    frenzy = action(d + "rot_frenzy_walk.tres", "rot_frenzy_walk", "Rot Frenzy",
                    "The swamp fever takes him: he is faster, and wherever he walks he leaves a pool of poison. "
                    "Keep to the dry stone.",
                    startup=62, active=6, recovery=40, no_hitbox=True, is_special=True, mana_cost=0, self_buff=frenzy_buff,
                    **TELEGRAPH)
    step_shot = projectile(d + "rot_step_projectile.tres", speed=0, lifetime=600, radius=60, spawn_distance=0,
                           max_hits=40, hit_interval=30)
    step_pool = action(d + "rot_step.tres", "rot_step", "Rot Pool", "A pool of poison where Murkgut walked.",
                       startup=1, active=1, recovery=1, damage=10, hitstun=8, blockstun=6, poise="light", hitstop=4,
                       is_special=True, mana_cost=0, projectile=step_shot, hit_status=STATUS("poisoned"))
    look("rot_frenzy_walk", "roar", "nature")
    look("rot_step", "roar", "nature", projectile_shape="boulder")
    look("submerge", "slam", "nature", area_shape="quake")
    profile = ai(d + "ai.tres", spacing=72, light_weight=25, medium_weight=30, heavy_weight=20,
                 special_weight=30, attack_cooldown_min=80, attack_cooldown_max=140)
    phases = [phase(d + "phase_1.tres", 66, call), phase(d + "phase_2.tres", 33, frenzy)]
    finish("troll_bog", "Murkgut the Bog Troll",
           "A troll grown fat on the swamp, mossy and dripping, who fights with a rotten log and spits bog muck. "
           "Everything he touches is poisoned.",
           d, {"helm": ("murkgut_crown", "Reed Crown", 0, 7, 9), "gloves": ("murkgut_gauntlets", "Mossy Fists", 1, 4, 5),
               "chest": ("murkgut_slab", "Peat Breastplate", 2, 14, 22), "pants": ("murkgut_greaves", "Mud Greaves", 3, 7, 11)},
           w, [spit, mire, call, flood, submerge], profile, phases, 1000, 70, 180,
           extra=dict(plague_status=STATUS("poisoned"), plague_radius_px=110, plague_seconds=2,
                      frenzy_phase=2, frenzy_step_px=90, frenzy_pool=step_pool,
                      # Dry stone: three slabs round where the fever took him; his pools never reach them.
                      floor_phase=2, floor_islands=3, floor_island_px=95, floor_spread_px=240, floor_warn_seconds=0,
                      floor_damage=0, floor_dry=True, floor_look="bog"))
    look("murkgut_light", "maul_shove", "blunt")
    look("murkgut_medium", "maul_sweep", "blunt")
    look("murkgut_heavy", "maul_smash", "nature")
    look("bog_spit", "throw", "nature", projectile_shape="boulder")
    look("bog_flood", "roar", "nature", projectile_shape="boulder")
    look("mire_pound", "slam", "nature", area_shape="quake")


def frost_troll():
    d = "res://data/bosses/frostgrim/"
    w = kit(d, "frostgrim", "frostgrim_maul", "Frostgrim's Maul", "troll_frost",
            [("Icicle Shove", 30, 4, 34, 38, 28, 0, "medium"), ("Glacier Sweep", 42, 6, 42, 88, 34, 0, "medium"),
             ("Avalanche Smash", 60, 8, 56, 52, 44, 0, "heavy")])
    shard_shot = projectile(d + "ice_boulder_projectile.tres", speed=260, lifetime=90, radius=30, spawn_distance=60,
                            burst_radius=90)
    shard = action(d + "ice_boulder.tres", "ice_boulder", "Ice Boulder",
                   "Heaves a block of ice: it shatters where the ring shows, and whoever it touches is slowed.",
                   startup=54, active=4, recovery=54, damage=60, hitstun=36, blockstun=16, poise="heavy", hitstop=14,
                   is_special=True, mana_cost=0, projectile=shard_shot, hit_status=STATUS("slowed"), **TELEGRAPH)
    frost = action(d + "frost_pound.tres", "frost_pound", "Frost Pound",
                   "Pounds the floor: frost races out in a wide ring and chills everything in it.",
                   startup=66, active=6, recovery=56, damage=62, hitstun=40, blockstun=16, poise="super", hitstop=16,
                   area_radius=132, push_distance=60, push_frames=10, is_special=True, mana_cost=0,
                   hit_status=STATUS("slowed"), **TELEGRAPH)
    call, last = summon_pair(d, "glacier_call", "Glacier Call",
                             "Bellows into the cold: troll grunts climb out of the ice.",
                             "Whiteout", "The blizzard answers him: more trolls, and a faster Frostgrim.",
                             "whiteout", "ice", 3, 4)
    # Whiteout (boss-uniques.md, 33%): no more trolls from the ice. Every wall in the room bursts into shrapnel at
    # once, then the blizzard closes in (the view shrinks) and he fights faster.
    white_buff = buff(d + "whiteout_storm_buff.tres", "whiteout_storm", "Whiteout", duration=36000,
                      move_speed_percent=118, action_speed_percent=125)
    whiteout = action(d + "whiteout_shatter.tres", "whiteout_shatter", "Whiteout",
                      "Roars, and every wall of ice in the room bursts into shrapnel: stand clear of them. Then the "
                      "blizzard closes in.",
                      startup=80, active=6, recovery=44, no_hitbox=True, is_special=True, mana_cost=0,
                      self_buff=white_buff, shatter_walls=True, shatter_damage=60, shatter_radius=150, **TELEGRAPH)
    look("whiteout_shatter", "roar", "ice")
    # Ice Spikes: spikes erupt under each fighter and across the room, chilling whoever they touch.
    spike_shot = projectile(d + "ice_spikes_projectile.tres", speed=0, lifetime=54, radius=20, spawn_distance=0,
                            burst_radius=70, rain_count=6, rain_radius=420)
    spikes = action(d + "ice_spikes.tres", "ice_spikes", "Ice Spikes",
                    "Drives his maul into the ice: spikes erupt under each of you and across the room, and chill.",
                    startup=66, active=4, recovery=60, damage=44, hitstun=30, blockstun=14, poise="heavy", hitstop=12,
                    is_special=True, mana_cost=0, projectile=spike_shot, hit_status=STATUS("slowed"), **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=72, light_weight=25, medium_weight=30, heavy_weight=20,
                 special_weight=30, attack_cooldown_min=80, attack_cooldown_max=140)
    phases = [phase(d + "phase_1.tres", 66, call), phase(d + "phase_2.tres", 33, whiteout)]
    finish("troll_frost", "Frostgrim the Ice Troll",
           "A troll of the high caves, blue as a glacier, with a maul of ice. Every step frosts the floor, and the "
           "cold slows whoever he hits.",
           d, {"helm": ("frostgrim_crown", "Rime Crown", 0, 8, 10), "gloves": ("frostgrim_gauntlets", "Ice Fists", 1, 5, 6),
               "chest": ("frostgrim_slab", "Glacier Breastplate", 2, 16, 24), "pants": ("frostgrim_greaves", "Rime Greaves", 3, 8, 12)},
           w, [shard, frost, call, spikes], profile, phases, 1050, 66, 185, extra=dict(chill_freezes=True, wall_seconds=14, wall_life_seconds=12, wall_length_px=280, wall_thick_px=36, wall_max=3, blizzard_phase=2))
    look("frostgrim_light", "maul_shove", "blunt")
    look("frostgrim_medium", "maul_sweep", "ice")
    look("frostgrim_heavy", "maul_smash", "ice")
    look("ice_boulder", "throw", "ice", projectile_shape="boulder")
    look("ice_spikes", "slam", "ice", projectile_shape="boulder")
    look("frost_pound", "slam", "ice", area_shape="quake")


def ash_witch():
    d = "res://data/bosses/vexara/"
    w = kit(d, "vexara", "vexara_scythe", "Vexara's Scythe", "demon_ashwitch",
            [("Ash Cut", 26, 4, 32, 36, 28, 0, "medium"), ("Reaping Arc", 38, 6, 38, 84, 34, 0, "medium"),
             ("Cinder Rend", 54, 8, 50, 50, 44, 0, "heavy")], long=True)
    bolt = projectile(d + "ash_bolt_projectile.tres", speed=320, lifetime=80, radius=30, spawn_distance=60)
    ash = action(d + "ash_bolt.tres", "ash_bolt", "Ash Bolt",
                 "Flicks a bolt of violet fire down the line: slow to start, and whoever it hits burns.",
                 startup=50, active=4, recovery=50, damage=54, hitstun=34, blockstun=16, poise="heavy", hitstop=14,
                 is_special=True, mana_cost=0, projectile=bolt, hit_status=STATUS("burning"), **TELEGRAPH)
    ring = action(d + "cinder_ring.tres", "cinder_ring", "Cinder Ring",
                  "Spins the scythe: a ring of cinders around her after a long wind-up, and whoever it touches burns.",
                  startup=62, active=8, recovery=54, damage=60, hitstun=40, blockstun=16, poise="super", hitstop=16,
                  area_radius=120, push_distance=60, push_frames=10, is_special=True, mana_cost=0,
                  hit_status=STATUS("burning"), **TELEGRAPH)
    call, last = summon_pair(d, "call_the_cinders", "Call the Cinders",
                             "Whispers over the ashes: imps crawl out of the embers.",
                             "Ashen Ascension", "Burns away her robes: more imps, and a faster Vexara.",
                             "ashen_ascension", "arcane", 3, 3)
    # Ashfall: clouds of burning ash settle on each fighter and across the room and stay.
    ashfall_shot = projectile(d + "ashfall_projectile.tres", speed=0, lifetime=420, radius=75, spawn_distance=0,
                              max_hits=20, hit_interval=30, rain_count=4, rain_radius=380)
    ashfall = action(d + "ashfall.tres", "ashfall", "Ashfall",
                     "Lets go of her ash: clouds settle on each of you and across the room, and burn whoever stays.",
                     startup=66, active=4, recovery=60, damage=12, hitstun=10, blockstun=6, poise="light", hitstop=6,
                     is_special=True, mana_cost=0, projectile=ashfall_shot, hit_status=STATUS("burning"), **TELEGRAPH)
    # Ash doubles (docs/design/boss-uniques.md): frail copies that burst when they fall, so hitting the wrong
    # one near others costs.
    double_ai = ai(d + "double_ai.tres", aggro_range=800, spacing=60, light_weight=30, medium_weight=0, heavy_weight=0,
                   special_weight=0, attack_cooldown_min=60, attack_cooldown_max=100)
    double_gear = {s_: f"res://data/armor/soldier/grunt_{p_}.tres" for s_, p_ in
                   (("gloves", "gloves"), ("chest", "chest"), ("pants", "pants"))}
    double_gear["helm"] = "res://data/armor/bosses/vexara_helm.tres"
    unit("ash_double", "Ash Double",
         "A copy of Vexara made of ash. It fights beside her and bursts into burning ash when it falls: do not stand next to it.",
         0, health_percent=40, damage_percent=100, speed_percent=115, size_percent=100, rank=0,
         potion_drop_percent=0, allow_medium=False, allow_heavy=False, can_block=False, can_dodge=False,
         uses_skills=False, has_mana=False, has_super_gauge=False, gear=double_gear, weapon=w, specials=[],
         ai=double_ai, death_burst_radius=110, death_burst_damage=40)
    doubles = action(d + "ash_doubles.tres", "ash_doubles", "Ash Doubles",
                     "Splits into three copies of ash that rush you. Each bursts when it falls.",
                     startup=70, active=6, recovery=46, no_hitbox=True, is_special=True, mana_cost=0,
                     summon_unit="ash_double", summon_count=3, **TELEGRAPH)
    look("ash_doubles", "roar", "fire")
    # The blink (docs/design/boss-uniques.md): come close and she is gone, 380 px away; a double and a cloud of
    # burning ash stand where she was. From 66% she leaves two doubles; at 33% the Veil of Ash darkens the room.
    cloud_shot = projectile(d + "ash_cloud_projectile.tres", speed=0, lifetime=240, radius=70, spawn_distance=0,
                            max_hits=8, hit_interval=30)
    cloud = action(d + "ash_cloud.tres", "ash_cloud", "Ash Cloud",
                   "Where she vanished the ash still hangs, and burns whoever stands in it.",
                   startup=1, active=1, recovery=1, damage=12, hitstun=10, blockstun=6, poise="light", hitstop=6,
                   is_special=True, mana_cost=0, projectile=cloud_shot, hit_status=STATUS("burning"))
    look("ash_cloud", "roar", "fire", projectile_shape="flames")
    profile = ai(d + "ai.tres", spacing=120, light_weight=25, medium_weight=25, heavy_weight=20,
                 special_weight=35, attack_cooldown_min=70, attack_cooldown_max=130)
    phases = [phase(d + "phase_0.tres", 100, doubles), phase(d + "phase_1.tres", 66, call), phase(d + "phase_2.tres", 33, last)]
    finish("demon_ashwitch", "Vexara the Ashen Witch",
           "A demon sorceress in ash-grey robes and violet fire. She keeps her distance with a scythe and bolts of "
           "ash-fire, and her imps burn.",
           d, {"helm": ("vexara_helm", "Ashen Crown", 0, 8, 7), "gloves": ("vexara_gauntlets", "Cinder Gloves", 1, 5, 4),
               "chest": ("vexara_plate", "Ashen Robes", 2, 14, 16), "pants": ("vexara_greaves", "Ash Greaves", 3, 8, 8)},
           w, [ash, ring, call, ashfall, doubles], profile, phases, 700, 78, 150,
           extra=dict(blink_range_px=130, blink_seconds=7, blink_distance_px=380, blink_cloud=cloud,
                      blink_double="ash_double", blink_doubles=1, blink_late_phase=2, veil_phase=3))
    look("vexara_light", "halberd_thrust", "slash")
    look("vexara_medium", "halberd_sweep", "slash")
    look("vexara_heavy", "hammer_crush", "fire")
    look("ash_bolt", "throw", "fire", projectile_shape="flames")
    look("ashfall", "roar", "fire", projectile_shape="flames")
    look("cinder_ring", "slam", "fire", area_shape="flames")


def pit_warden():
    d = "res://data/bosses/malphas/"
    w = kit(d, "malphas", "malphas_axe", "Malphas's Executioner", "demon_pitwarden",
            [("Chain Jab", 28, 4, 32, 38, 28, 0, "medium"), ("Warden's Cleave", 40, 6, 40, 88, 34, 0, "medium"),
             ("Pit Verdict", 58, 8, 54, 52, 44, 0, "heavy")])
    lash = action(d + "chain_lash.tres", "chain_lash", "Chain Lash",
                  "Cracks a burning chain down a long line, hooks whoever it catches and drags them to him (they move, he does not).",
                  startup=56, active=14, recovery=58, damage=64, hitstun=38, blockstun=16, poise="heavy", hitstop=14,
                  reach=250, half_width=52, push_distance=-170, push_frames=8, is_special=True, mana_cost=0,
                  hit_status=STATUS("burning"), **TELEGRAPH)
    slam = action(d + "hellfire_slam.tres", "hellfire_slam", "Hellfire Slam",
                  "Drives the axe into the floor: a ring of hellfire around him that burns everything it touches.",
                  startup=66, active=6, recovery=56, damage=64, hitstun=40, blockstun=16, poise="super", hitstop=16,
                  area_radius=126, push_distance=70, push_frames=10, is_special=True, mana_cost=0,
                  hit_status=STATUS("burning"), **TELEGRAPH)
    call, last = summon_pair(d, "wardens_whistle", "Warden's Whistle",
                             "Whistles for the pit's guard: imps drop from the chains.",
                             "Unchain the Pit", "Breaks his own shackles: more imps, and a faster Malphas.",
                             "unchain_the_pit", "fire", 3, 3)
    # Executioner's Verdict: an axe falls from above on a player after three seconds, in a wide ring.
    verdict_shot = projectile(d + "verdict_projectile.tres", speed=0, lifetime=180, radius=30, spawn_distance=0,
                              burst_radius=150, rain_count=1, rain_radius=1, rain_follow_ticks=60)
    verdict = action(d + "executioners_verdict.tres", "executioners_verdict", "Executioner's Verdict",
                     "Names one of you: the mark follows you for two seconds, then stops, and a second later an axe falls on it in a wide ring. Run late.",
                     startup=60, active=4, recovery=60, damage=84, hitstun=44, blockstun=18, poise="super", hitstop=18,
                     is_special=True, mana_cost=0, projectile=verdict_shot, max_boss_phase=1, **TELEGRAPH)
    # The last phase (docs/design/boss-uniques.md): two chains, one after the other, and a verdict on everyone.
    lash_again = action(d + "twin_chains_second.tres", "twin_chains_second", "Second Chain",
                        "The second chain follows the first down the same long line.",
                        startup=30, active=14, recovery=58, damage=64, hitstun=38, blockstun=16, poise="heavy", hitstop=14,
                        reach=250, half_width=52, push_distance=-170, push_frames=8, is_special=True, mana_cost=0,
                        hit_status=STATUS("burning"), min_boss_phase=2, **TELEGRAPH)
    twin = action(d + "twin_chains.tres", "twin_chains", "Twin Chains",
                  "Cracks one burning chain down a long line, then the other: dodge the first and the second is already coming.",
                  startup=56, active=14, recovery=26, damage=64, hitstun=38, blockstun=16, poise="heavy", hitstop=14,
                  reach=250, half_width=52, push_distance=-170, push_frames=8, is_special=True, mana_cost=0,
                  hit_status=STATUS("burning"), next_action=lash_again, min_boss_phase=2, **TELEGRAPH)
    all_shot = projectile(d + "verdict_all_projectile.tres", speed=0, lifetime=180, radius=30, spawn_distance=0,
                          burst_radius=150, rain_count=4, rain_radius=300, rain_follow_ticks=60)
    verdict_all = action(d + "verdict_for_all.tres", "verdict_for_all", "Verdict for All",
                         "Names every one of you: each mark follows its player for two seconds, then stops, and a second later an axe falls on it. Do not end up side by side.",
                         startup=60, active=4, recovery=60, damage=84, hitstun=44, blockstun=18, poise="super", hitstop=18,
                         is_special=True, mana_cost=0, projectile=all_shot, min_boss_phase=2, **TELEGRAPH)
    look("twin_chains", "spear_lunge", "fire")
    look("twin_chains_second", "spear_lunge", "fire")
    look("verdict_for_all", "roar", "fire", projectile_shape="flames")
    profile = ai(d + "ai.tres", spacing=64, light_weight=25, medium_weight=30, heavy_weight=20,
                 special_weight=30, attack_cooldown_min=70, attack_cooldown_max=130)
    phases = [phase(d + "phase_1.tres", 66, call), phase(d + "phase_2.tres", 30, last)]
    finish("demon_pitwarden", "Malphas the Pit Warden",
           "The jailer of the pit: crimson plate hung with chains and a headsman's axe. His chain lash reaches "
           "far, and what it touches burns.",
           d, {"helm": ("malphas_helm", "Warden's Visor", 0, 9, 8), "gloves": ("malphas_gauntlets", "Chained Gauntlets", 1, 6, 5),
               "chest": ("malphas_plate", "Crimson Plate", 2, 16, 20), "pants": ("malphas_greaves", "Warden's Greaves", 3, 9, 10)},
           w, [lash, slam, call, verdict, twin, verdict_all], profile, phases, 900, 72, 170,
           extra=dict(ring_phase=1, ring_start_px=520, ring_end_px=250, ring_seconds=45, ring_damage=30,
                      ring_status=STATUS("burning")))
    look("malphas_light", "axe_cleave", "slash")
    look("malphas_medium", "axe_cleave", "slash")
    look("malphas_heavy", "hammer_crush", "slash")
    look("executioners_verdict", "roar", "fire", projectile_shape="flames")
    look("chain_lash", "spear_lunge", "fire")
    look("hellfire_slam", "slam", "fire", area_shape="flames")


def ember_drake():
    d = "res://data/bosses/skarn/"
    w = kit(d, "skarn", "skarn_axe", "Skarn's Dragonbone Axe", "dragonkin_ember",
            [("Claw Chop", 28, 4, 32, 38, 28, 0, "medium"), ("Drake Sweep", 40, 6, 40, 90, 34, 0, "medium"),
             ("Ember Rend", 58, 8, 54, 54, 44, 0, "heavy")])
    breath = action(d + "ember_breath.tres", "ember_breath", "Ember Breath",
                    "Draws a deep breath, then burns a long cone in front of him: slow to start, and it burns.",
                    startup=64, active=20, recovery=60, damage=68, hitstun=40, blockstun=18, poise="super", hitstop=14,
                    reach=240, half_width=66, push_distance=40, push_frames=8, is_special=True, mana_cost=0,
                    hit_status=STATUS("burning"), **TELEGRAPH)
    buffet = action(d + "wing_buffet.tres", "wing_buffet", "Wing Buffet",
                    "Spreads his wings and beats them down: a wide ring knocks everyone back.",
                    startup=58, active=8, recovery=52, damage=58, hitstun=38, blockstun=16, poise="heavy", hitstop=14,
                    area_radius=138, push_distance=90, push_frames=10, is_special=True, mana_cost=0,
                    hit_status=STATUS("staggered"), **TELEGRAPH)
    call, last = summon_pair(d, "drake_roar", "Drake's Roar",
                             "Roars so the roost shakes: dragonkin grunts swoop down.",
                             "Inferno", "The fire inside him bursts out: more dragonkin, and a faster Skarn.",
                             "inferno", "fire", 3, 4)
    # Ember Floor: the floor catches fire in patches on each fighter and across the room, and stays alight.
    floor_shot = projectile(d + "ember_floor_projectile.tres", speed=0, lifetime=480, radius=80, spawn_distance=0,
                            max_hits=30, hit_interval=30, rain_count=5, rain_radius=420)
    embers = action(d + "ember_floor.tres", "ember_floor", "Ember Floor",
                    "Scatters embers as he beats past: the floor catches fire under each of you and across the room.",
                    startup=66, active=4, recovery=60, damage=12, hitstun=10, blockstun=6, poise="light", hitstop=6,
                    is_special=True, mana_cost=0, projectile=floor_shot, hit_status=STATUS("burning"), **TELEGRAPH)
    # Clutch (docs/design/boss-uniques.md): at half Health he lays eggs along the walls; each hatches into a wyrmling
    # in 10 seconds unless it is smashed first (DungeonRunner).
    clutch = action(d + "clutch.tres", "clutch", "Clutch",
                    "Crouches and lays a clutch: eggs appear along the walls, and each hatches into a wyrmling in ten "
                    "seconds unless you smash it first.",
                    startup=80, active=6, recovery=50, no_hitbox=True, is_special=True, mana_cost=0,
                    summon_unit="dragon_egg", summon_count=3, **TELEGRAPH)
    look("clutch", "roar", "fire")
    # Hit and run (docs/design/boss-uniques.md): from 66% he leaves embers wherever he has walked, so the room slowly
    # catches fire. At 25% the Inferno: the whole floor burns but for three islands of stone (UnitData.floor_*).
    trail_shot = projectile(d + "ember_trail_projectile.tres", speed=0, lifetime=420, radius=46, spawn_distance=0,
                            max_hits=14, hit_interval=30)
    trail = action(d + "ember_trail.tres", "ember_trail", "Ember Trail",
                   "Embers fall from his scales where he walks, and the floor keeps burning there.",
                   startup=1, active=1, recovery=1, damage=10, hitstun=8, blockstun=4, poise="light", hitstop=4,
                   is_special=True, mana_cost=0, projectile=trail_shot, hit_status=STATUS("burning"))
    look("ember_trail", "roar", "fire", projectile_shape="flames")
    inferno = action(d + "inferno.tres", "inferno", "Inferno",
                     "The fire inside him bursts out: in a few seconds the whole floor burns but for three islands of "
                     "stone. Get on one, and fight him from there.",
                     startup=62, active=6, recovery=40, no_hitbox=True, is_special=True, mana_cost=0,
                     self_buff=d + "inferno_buff.tres", **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=80, light_weight=25, medium_weight=25, heavy_weight=20,
                 special_weight=35, attack_cooldown_min=70, attack_cooldown_max=130)
    phases = [phase(d + "phase_1.tres", 66, call), phase(d + "phase_3.tres", 50, clutch), phase(d + "phase_2.tres", 25, inferno)]
    finish("dragonkin_ember", "Skarn the Ember Drake",
           "A young drake with red scales and the hottest fire in the roost. His breath burns in a long cone and "
           "his wings knock you flat.",
           d, {"helm": ("skarn_crown", "Ember Crown", 0, 9, 8), "gloves": ("skarn_gauntlets", "Red Gauntlets", 1, 5, 5),
               "chest": ("skarn_scales", "Ember Scale Mail", 2, 17, 20), "pants": ("skarn_greaves", "Red Greaves", 3, 9, 10)},
           w, [breath, buffet, call, embers], profile, phases, 850, 74, 170,
           extra=dict(frenzy_phase=1, frenzy_step_px=110, frenzy_pool=trail,
                      floor_phase=3, floor_islands=3, floor_island_px=110, floor_spread_px=260, floor_warn_seconds=4,
                      floor_damage=24, floor_status=STATUS("burning"), floor_look="embers",
                      # The molt: every 10 hits he takes crack his scales, five times; 6% faster a crack.
                      molt_hits=10, molt_max=5, molt_speed_percent=6))
    look("skarn_light", "axe_cleave", "slash")
    look("skarn_medium", "axe_cleave", "slash")
    look("skarn_heavy", "hammer_crush", "fire")
    look("ember_breath", "spear_lunge", "fire")
    look("ember_floor", "roar", "fire", projectile_shape="flames")
    look("wing_buffet", "slam", "slash", area_shape="sweep")


def frost_wyrm():
    d = "res://data/bosses/nyssara/"
    w = kit(d, "nyssara", "nyssara_glaive", "Nyssara's Frostglaive", "dragonkin_frost",
            [("Rime Thrust", 28, 4, 32, 36, 28, 0, "medium"), ("Frost Sweep", 40, 6, 40, 88, 34, 0, "medium"),
             ("Winter's Rend", 58, 8, 54, 52, 44, 0, "heavy")], long=True)
    breath = action(d + "frost_breath.tres", "frost_breath", "Frost Breath",
                    "Draws a deep breath, then freezes a long cone in front of her: slow to start, and it chills.",
                    startup=64, active=20, recovery=60, damage=64, hitstun=38, blockstun=18, poise="super", hitstop=14,
                    reach=240, half_width=66, push_distance=40, push_frames=8, is_special=True, mana_cost=0,
                    hit_status=STATUS("slowed"), **TELEGRAPH)
    shard_shot = projectile(d + "ice_shards_projectile.tres", speed=340, lifetime=70, radius=34, spawn_distance=50)
    shards = action(d + "ice_shards.tres", "ice_shards", "Ice Shards",
                    "Beats her wings and throws a spray of ice down the line: it chills whoever it hits.",
                    startup=50, active=4, recovery=48, damage=44, hitstun=30, blockstun=14, poise="medium", hitstop=12,
                    is_special=True, mana_cost=0, projectile=shard_shot, hit_status=STATUS("slowed"), **TELEGRAPH)
    call, last = summon_pair(d, "winter_roar", "Winter's Roar",
                             "Roars and the air turns to snow: dragonkin grunts drop from the ceiling.",
                             "Deep Winter", "The roost freezes over: more dragonkin, and a faster Nyssara.",
                             "deep_winter", "ice", 3, 4)
    # Frost Crystals: crystals burst from the floor on each fighter and across the room, chilling whoever they touch.
    crystal_shot = projectile(d + "frost_crystals_projectile.tres", speed=0, lifetime=54, radius=20, spawn_distance=0,
                              burst_radius=80, rain_count=6, rain_radius=440)
    crystals = action(d + "frost_crystals.tres", "frost_crystals", "Frost Crystals",
                      "Breathes on the floor: crystals burst from it under each of you and across the room.",
                      startup=66, active=4, recovery=60, damage=48, hitstun=32, blockstun=14, poise="heavy", hitstop=12,
                      is_special=True, mana_cost=0, projectile=crystal_shot, hit_status=STATUS("slowed"), **TELEGRAPH)
    # Mirrors (docs/design/boss-uniques.md): Frost Crystals stand in the room and her Frost Beam bounces from crystal to
    # crystal, so the beam crosses the room in angles to read; break a crystal to cut the chain.
    stand = action(d + "raise_crystals.tres", "raise_crystals", "Raise Crystals",
                   "Plants her glaive: crystals of ice grow along the walls. Her beam will bounce between them.",
                   startup=70, active=6, recovery=46, no_hitbox=True, is_special=True, mana_cost=0,
                   summon_unit="frost_crystal", summon_count=3, **TELEGRAPH)
    stand2 = action(d + "raise_more_crystals.tres", "raise_more_crystals", "More Crystals",
                    "The cold deepens: more crystals grow, and the beam has more angles.",
                    startup=70, active=6, recovery=46, no_hitbox=True, is_special=True, mana_cost=0,
                    summon_unit="frost_crystal", summon_count=3, **TELEGRAPH)
    beam = action(d + "frost_beam.tres", "frost_beam", "Frost Beam",
                  "Gathers the cold in her glaive, then fires a beam down the line. It bounces off every crystal it meets "
                  "and bends on to the next, and chills whoever any of its lines crosses.",
                  startup=78, active=14, recovery=64, damage=58, hitstun=36, blockstun=16, poise="super", hitstop=14,
                  reach=520, half_width=34, is_special=True, mana_cost=0, hit_status=STATUS("slowed"),
                  beam_bounces=4, beam_unit="frost_crystal", beam_width_px=44, beam_damage=52, **TELEGRAPH)
    look("raise_crystals", "roar", "ice")
    # Absolute Zero (docs/design/boss-uniques.md): at 33% the cold takes the whole room. Only round the three warm
    # braziers can anyone stand; everywhere else chills and hurts every second (UnitData.floor_*).
    zero = action(d + "deep_winter.tres", "deep_winter", "Absolute Zero",
                  "The roost freezes over: in a few seconds the cold takes the whole room. Only by the three braziers "
                  "is it warm enough to stand.",
                  startup=62, active=6, recovery=40, no_hitbox=True, is_special=True, mana_cost=0,
                  self_buff=d + "deep_winter_buff.tres", **TELEGRAPH)
    look("raise_more_crystals", "roar", "ice")
    look("frost_beam", "spear_lunge", "ice")
    profile = ai(d + "ai.tres", spacing=84, light_weight=25, medium_weight=25, heavy_weight=20,
                 special_weight=35, attack_cooldown_min=70, attack_cooldown_max=130)
    phases = [phase(d + "phase_0.tres", 100, stand), phase(d + "phase_1.tres", 66, call), phase(d + "phase_3.tres", 50, stand2),
              phase(d + "phase_2.tres", 33, zero)]
    finish("dragonkin_frost", "Nyssara the Frost Wyrm",
           "A white-scaled wyrm of the high roost, with a glaive of ice. Her breath freezes, her wings throw "
           "shards, and the cold slows everything she touches.",
           d, {"helm": ("nyssara_crown", "Rime Crown", 0, 9, 8), "gloves": ("nyssara_gauntlets", "Frost Gauntlets", 1, 5, 5),
               "chest": ("nyssara_scales", "Frost Scale Mail", 2, 17, 20), "pants": ("nyssara_greaves", "White Greaves", 3, 9, 10)},
           w, [breath, shards, call, crystals, beam, stand], profile, phases, 850, 72, 170,
           extra=dict(floor_phase=4, floor_islands=3, floor_island_px=120, floor_spread_px=280, floor_warn_seconds=4,
                      floor_damage=14, floor_status=STATUS("slowed"), floor_look="frost",
                      # The beam never stops: in Absolute Zero she fires it again every 7 s, between her moves.
                      beam_phase=4, beam_seconds=7, beam_move=beam))
    look("nyssara_light", "halberd_thrust", "ice")
    look("nyssara_medium", "halberd_sweep", "ice")
    look("nyssara_heavy", "hammer_crush", "ice")
    look("frost_breath", "spear_lunge", "ice")
    look("frost_crystals", "roar", "ice", projectile_shape="ice")
    look("ice_shards", "throw", "ice", projectile_shape="ice")


def insert_after(path, anchor, lines, marker=None):
    """Adds each of `lines` (one dictionary entry per line) after the `anchor` line of a resource's dictionary,
    unless that dictionary already has its key."""
    full = os.path.join(ROOT, path)
    with open(full) as f:
        text = f.read()
    i = text.index(anchor)
    j = text.index("\n", i) + 1
    end = text.index("}", j)
    section = text[j:end]
    new = "".join(line + "\n" for line in lines.splitlines() if line.split(":")[0] + ":" not in section)
    if new:
        with open(full, "w") as f:
            f.write(text[:j] + new + text[j:])


# How the bosses' weapons rest when the boss stands, and how far the grip is behind the hand.
REST = {"warchief_greataxe": ("shoulder", 0.2), "mountain_maul": ("shoulder", 0.2), "forgelord_hammer": ("shoulder", 0.2),
        "wyrm_glaive": ("lean", 0.3),
        "bonecaller_spear": ("lean", 0.3), "siege_hammer": ("shoulder", 0.2), "murkgut_log": ("shoulder", 0.2),
        "frostgrim_maul": ("shoulder", 0.2), "vexara_scythe": ("lean", 0.3), "malphas_axe": ("shoulder", 0.2),
        "skarn_axe": ("shoulder", 0.2), "nyssara_glaive": ("lean", 0.3)}


def patch_art_data():
    insert_after("art/human/rig.tres", "rest_hold_of = {",
                 "".join('&"%s": "%s",\n' % (w, h) for w, (h, _) in REST.items()), '&"warchief_greataxe": "shoulder"')
    insert_after("art/human/rig.tres", "grip_behind = {",
                 "".join('&"%s": %s,\n' % (w, g) for w, (_, g) in REST.items()), '&"warchief_greataxe": 0.2')
    motions = "".join('&"%s": "%s",\n' % (a, m) for a, m in MOTIONS.items())
    insert_after("art/human/rig.tres", "attack_motions = {", motions, '&"whirling_axes"')
    for section, index in (("elements = {", 0), ("projectile_shapes = {", 1), ("area_shapes = {", 2)):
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
    for make in (bonecaller, siegebreaker, bog_troll, frost_troll, ash_witch, pit_warden, ember_drake, frost_wyrm):
        make()
    patch_art_data()
    print("wrote data/bosses/, data/armor/bosses/ and data/units/{orc_warchief,troll_mountain,demon_forgelord,"
          "dragonkin_wyrm}.tres")
