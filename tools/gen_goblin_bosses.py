#!/usr/bin/env python3
"""Writes the Crypt's three goblin bosses (docs/design/bosses.md): the Warlord, the
Hexmaster and the Bomb King, and the Hex Acolytes the Hexmaster calls. Every
number is a **Proposed** baseline, tweakable here (then rerun this).

  python3 tools/gen_goblin_bosses.py

Writes data/bosses/<boss>/ (the moves, their projectiles and buffs, the weapon,
the AI profile and the phases), data/armor/bosses/ (12 pieces),
data/units/goblin_*.tres and data/units/hex_acolyte.tres.

The design rule (Ricardo, 2026-10-25): a boss is **slow, telegraphed and heavy
hitting**: long startups (every hit is seen coming), long recoveries (every
miss can be punished), big damage. Frame numbers are in 60ths of a second.
"""
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
POISE = {"light": 0, "medium": 1, "heavy": 2, "super": 3, "ultimate": 4}
STATUS = lambda n: f"res://data/statuses/{n}.tres"


class Res:
    """One .tres file: a resource with its script and its references."""

    def __init__(self, cls, script, path):
        self.cls, self.script, self.path = cls, script, path
        self.props = []        # (name, value) in order
        self.exts = []         # (type, path)

    def ext(self, kind, path):
        for i, (k, p) in enumerate(self.exts):
            if p == path:
                return f"ExtResource(\"{i + 2}_r\")"
        self.exts.append((kind, path))
        return f"ExtResource(\"{len(self.exts) + 1}_r\")"

    def set(self, name, value):
        self.props.append((name, self.value(value)))
        return self

    def ref(self, name, res_path):
        self.props.append((name, self.ext("Resource", res_path)))
        return self

    def refs(self, name, script_path, res_paths):
        if not res_paths:
            return self
        script = self.ext("Script", script_path)
        items = ", ".join(self.ext("Resource", p) for p in res_paths)
        self.props.append((name, f"Array[{script}]([{items}])"))
        return self

    @staticmethod
    def value(v):
        if isinstance(v, bool):
            return "true" if v else "false"
        if isinstance(v, int):
            return str(v)
        if isinstance(v, tuple) and v and v[0] == "name":
            return f'&"{v[1]}"'
        return '"%s"' % v.replace('"', '\\"')

    def write(self):
        full = os.path.join(ROOT, self.path.replace("res://", ""))
        os.makedirs(os.path.dirname(full), exist_ok=True)
        lines = [f'[gd_resource type="Resource" script_class="{self.cls}" format=3]', "",
                 f'[ext_resource type="Script" path="{self.script}" id="1_script"]']
        # The script's id is "1_script"; the others are numbered in order.
        for i, (kind, path) in enumerate(self.exts):
            lines.append(f'[ext_resource type="{kind}" path="{path}" id="{i + 2}_r"]')
        lines += ["", "[resource]", 'script = ExtResource("1_script")']
        for k, v in self.props:
            lines.append(f"{k} = {v}")
        with open(full, "w") as f:
            f.write("\n".join(lines) + "\n")


def name(s):
    return ("name", s)


def action(path, id, title, desc="", **kw):
    """An ActionData. kw: the fields; `projectile`, `hit_status`, `self_buff` and
    `next_action` are resource paths."""
    r = Res("ActionData", "res://scripts/sim/action_data.gd", path)
    r.set("id", name(id)).set("display_name", title)
    if desc:
        r.set("description", desc)
    r.set("kind", 0)
    refs = {k: kw.pop(k) for k in ("projectile", "hit_status", "self_buff", "next_action") if k in kw}
    for k, v in kw.items():
        if k == "poise":
            v = POISE[v]
        if k in ("summon_unit", "beam_unit", "summon_temper_at", "summon_tempered_unit"):
            v = name(v)
        r.set(k, v)
    for k, v in refs.items():
        r.ref(k, v)
    r.write()
    return path


def projectile(path, **kw):
    r = Res("ProjectileData", "res://scripts/sim/projectile_data.gd", path)
    for k, v in kw.items():
        r.set(k, v)
    r.write()
    return path


def buff(path, id, title, **kw):
    r = Res("BuffData", "res://scripts/sim/buff_data.gd", path)
    r.set("id", name(id)).set("display_name", title)
    for k, v in kw.items():
        r.set(k, v)
    r.write()
    return path


def weapon(path, id, title, light, medium, heavy, **kw):
    r = Res("WeaponData", "res://scripts/sim/weapon_data.gd", path)
    r.set("id", name(id)).set("display_name", title)
    soldier_unit = kw.pop("soldier_unit")
    for k, v in kw.items():
        r.set(k, v)
    r.ref("light_attack", light).ref("medium_attack", medium).ref("heavy_attack", heavy)
    r.set("soldier_unit", name(soldier_unit))
    r.write()
    return path


def ai(path, **kw):
    r = Res("AiProfile", "res://scripts/sim/ai_profile.gd", path)
    merged = dict(BASE_AI)
    merged.update(kw)
    for k, v in merged.items():
        r.set(k, v)
    r.write()
    return path


def phase(path, percent, action_path):
    r = Res("BossPhase", "res://scripts/sim/boss_phase.gd", path)
    r.set("health_percent", percent).ref("action", action_path)
    r.write()
    return path


def armor(id, title, slot, defense, weight):
    path = f"res://data/armor/bosses/{id}.tres"
    r = Res("ArmorData", "res://scripts/sim/armor_data.gd", path)
    r.set("id", name(id)).set("display_name", title).set("slot", slot).set("rarity", 0)
    r.set("soldier_gear", True).set("defense", defense).set("weight", weight)
    r.write()
    return path


def unit(id, title, desc, category, **kw):
    r = Res("UnitData", "res://scripts/sim/unit_data.gd", f"res://data/units/{id}.tres")
    r.set("id", name(id)).set("display_name", title).set("category", category).set("description", desc)
    gear = kw.pop("gear", {})
    weapon_path = kw.pop("weapon", None)
    specials = kw.pop("specials", [])
    ai_path = kw.pop("ai", None)
    phases = kw.pop("phases", [])
    ward = kw.pop("ward_unit", None)
    rise = kw.pop("rise_action", None)
    banner = kw.pop("banner_buff", None)
    vent = kw.pop("heat_vent", None)
    plague = kw.pop("plague_status", None)
    pool = kw.pop("frenzy_pool", None)
    more_refs = {k: kw.pop(k) for k in ("unbound_vent", "blink_cloud", "ring_status", "floor_status", "beam_move", "unarmed_weapon") if k in kw}
    for k, v in kw.items():
        r.set(k, v)
    if ward:
        r.set("ward_unit", name(ward))
    for slot in ("helm", "gloves", "chest", "pants"):
        if slot in gear:
            r.ref(slot, gear[slot])
    if weapon_path:
        r.ref("weapon", weapon_path)
    if rise:
        r.ref("rise_action", rise)
    if banner:
        r.ref("banner_buff", banner)
    if vent:
        r.ref("heat_vent", vent)
    if plague:
        r.ref("plague_status", plague)
    if pool:
        r.ref("frenzy_pool", pool)
    for k, v in more_refs.items():
        r.ref(k, v)
    r.refs("specials", "res://scripts/sim/action_data.gd", specials)
    if ai_path:
        r.ref("ai", ai_path)
    r.refs("phases", "res://scripts/sim/boss_phase.gd", phases)
    r.write()


# The AI profile every boss starts from: slow and deliberate. Cooldowns are long
# (a boss breathes between moves), it never parries or dodges (it can't), it
# doesn't chain, never retreats for Stamina (its moves cost none).
BASE_AI = dict(aggro_range=900, spacing=70, spacing_tolerance=20, reach_margin=8,
               combo_percent=0, dash_in_percent=0, dash_attack_percent=0, reaction_frames=8,
               parry_percent=0, dodge_percent=0, projectile_warning_ticks=0, punish_percent=25,
               super_combo_percent=0, special_combo_percent=0, super_reversal_percent=0,
               super_ranged_percent=0, big_super_percent=0, followup_percent=0,
               retreat_stamina=0, engage_stamina=0)

TELEGRAPH = dict(telegraphed=True)


def melee(path, id, title, startup, active, recovery, percent, reach, half_width, hitstun, poise,
          push=30, **kw):
    """A boss weapon attack: slow, telegraphed, no Stamina."""
    return action(path, id, title, startup=startup, active=active, recovery=recovery,
                  stamina_cost=0, damage_percent=percent, hitstun=hitstun, blockstun=14, poise=poise,
                  hitstop=14, reach=reach, half_width=half_width, push_distance=push, push_frames=8,
                  **TELEGRAPH, **kw)


# --- The Warlord: Gruk Crown-of-Nails ---------------------------------------

def warlord():
    d = "res://data/bosses/warlord/"
    cleaver = weapon(
        d + "warlord_cleaver.tres", "warlord_cleaver", "Warlord's Cleaver",
        melee(d + "light.tres", "warlord_light", "Cleaver Chop", 24, 4, 28, 100, 66, 34, 28, "medium",
              move_distance=24, move_start=0, move_frames=12, stop_in_range=True),
        melee(d + "medium.tres", "warlord_medium", "Wide Cleave", 36, 6, 36, 130, 60, 78, 34, "medium",
              push=44),
        melee(d + "heavy.tres", "warlord_heavy", "Crown Smash", 52, 8, 48, 210, 74, 46, 44, "heavy",
              push=56, move_distance=40, move_start=0, move_frames=20, stop_in_range=True),
        damage=28, weight=10, requirement=0, melee=True, two_handed=True, soldier_unit="goblin_warlord")
    crusher = action(
        d + "skull_crusher.tres", "skull_crusher", "Skull Crusher",
        "Raises the cleaver and slams it into the floor: a ring around him, with a long wind-up.",
        startup=60, active=6, recovery=56, damage=64, hitstun=40, blockstun=16, poise="super", hitstop=16,
        area_radius=100, push_distance=70, push_frames=10, is_special=True, mana_cost=0,
        hit_status=STATUS("staggered"), **TELEGRAPH)
    charge = action(
        d + "warlords_charge.tres", "warlords_charge", "Warlord's Charge",
        "Lowers a shoulder and runs a long lane through whatever is in the way, then stands staggered.",
        startup=50, active=14, recovery=72, damage=56, hitstun=40, blockstun=16, poise="heavy", hitstop=16,
        reach=40, half_width=52, push_distance=80, push_frames=10, is_special=True, mana_cost=0,
        move_distance=360, move_start=50, move_frames=14, **TELEGRAPH)
    rally_buff = buff(d + "rallied_buff.tres", "rallied", "Rallied", duration=900, move_speed_percent=110,
                      action_speed_percent=110)
    drum = action(
        d + "war_drum.tres", "war_drum", "War Drum",
        "Beats the war drum: grunts run in, one carries his banner. While the bearer lives Gruk is Rallied: break the bearer.",
        startup=80, active=6, recovery=50, no_hitbox=True, is_special=True, mana_cost=0,
        summon_unit="grunt", summon_count=3, **TELEGRAPH)
    bloodied_buff = buff(d + "bloodied_buff.tres", "bloodied", "Bloodied", duration=3600,
                         move_speed_percent=120, action_speed_percent=130)
    roar = action(
        d + "bloodied_roar.tres", "bloodied_roar", "Bloodied Roar",
        "Roars in pain and fury: faster for the rest of the fight.",
        startup=60, active=4, recovery=40, no_hitbox=True, is_special=True, mana_cost=0,
        self_buff=bloodied_buff, **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=60, light_weight=30, medium_weight=30, heavy_weight=20,
                 special_weight=25, attack_cooldown_min=70, attack_cooldown_max=130)
    gear = {
        "helm": armor("warlord_crown", "Crown of Nails", 0, 6, 8),
        "gloves": armor("warlord_gauntlets", "Spiked Gauntlets", 1, 3, 5),
        "chest": armor("warlord_plate", "Warlord's Plate", 2, 12, 20),
        "pants": armor("warlord_greaves", "Iron Greaves", 3, 6, 10),
    }
    phases = [phase(d + "phase_1.tres", 66, drum), phase(d + "phase_2.tres", 33, drum),
              phase(d + "phase_3.tres", 15, roar)]
    unit("goblin_warlord", "Gruk Crown-of-Nails",
         "The goblins' Warlord: a huge chieftain in black iron with a cleaver as long as a man. Every blow is "
         "slow and heavy, and he beats a war drum to call his horde.",
         2, health_percent=1000, damage_percent=100, speed_percent=70, size_percent=200, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False,
         gear=gear, weapon=cleaver, specials=[crusher, charge, drum], ai=profile, phases=phases, banner_buff=rally_buff)


# --- The Hexmaster: Zhog -----------------------------------------------------

def hexmaster():
    d = "res://data/bosses/hexmaster/"
    staff = weapon(
        d + "hexmaster_staff.tres", "hexmaster_staff", "Hexmaster's Staff",
        melee(d + "light.tres", "hexmaster_light", "Staff Rap", 20, 3, 26, 80, 60, 30, 24, "medium"),
        melee(d + "medium.tres", "hexmaster_medium", "Skull Sweep", 30, 5, 34, 120, 56, 62, 30, "medium"),
        melee(d + "heavy.tres", "hexmaster_heavy", "Skull Slam", 44, 6, 44, 170, 64, 40, 38, "heavy",
              push=44),
        damage=20, weight=4, requirement=0, magic=True, two_handed=True, soldier_unit="hex_acolyte")
    bolt_shot = projectile(d + "hex_bolt_projectile.tres", speed=220, lifetime=110, radius=20,
                           spawn_distance=40)
    bolt = action(
        d + "hex_bolt.tres", "hex_bolt", "Hex Bolt",
        "Gathers a slow, heavy bolt of curse and sends it down the line; it poisons.",
        startup=50, active=4, recovery=52, damage=46, hitstun=30, blockstun=14, poise="heavy", hitstop=14,
        is_special=True, mana_cost=0, projectile=bolt_shot, hit_status=STATUS("poisoned"), **TELEGRAPH)
    circle = action(
        d + "curse_circle.tres", "curse_circle", "Curse Circle",
        "A ring of curse bursts around him, slowing everyone in it. A hexed fighter's blows feed his Barrier for six seconds.",
        startup=64, active=6, recovery=50, damage=38, hitstun=32, blockstun=14, poise="super", hitstop=14,
        area_radius=120, push_distance=90, push_frames=10, is_special=True, mana_cost=0, hex_frames=360, hex_ward_percent=50,
        hit_status=STATUS("slowed"), **TELEGRAPH)
    call = action(
        d + "call_acolytes.tres", "call_acolytes", "Call Acolytes",
        "Calls two Hex Acolytes. While they live, they feed him a Barrier.",
        startup=72, active=6, recovery=44, no_hitbox=True, is_special=True, mana_cost=0,
        summon_unit="hex_acolyte", summon_count=2, **TELEGRAPH)
    frenzy_buff = buff(d + "frenzied_buff.tres", "frenzied", "Frenzied", duration=3600,
                       move_speed_percent=120, action_speed_percent=130)
    frenzy = action(
        d + "frenzied_hex.tres", "frenzied_hex", "Frenzied Hex",
        "Howls the last of his curses: faster for the rest of the fight.",
        startup=50, active=4, recovery=36, no_hitbox=True, is_special=True, mana_cost=0,
        self_buff=frenzy_buff, **TELEGRAPH)
    profile = ai(d + "ai.tres", aggro_range=900, spacing=260, spacing_tolerance=30,
                 light_weight=10, medium_weight=8, heavy_weight=4, special_weight=40,
                 attack_cooldown_min=60, attack_cooldown_max=110, punish_percent=10)
    gear = {
        "helm": armor("hexmaster_hood", "Hexmaster's Hood", 0, 1, 1),
        "gloves": armor("hexmaster_wraps", "Charm Wraps", 1, 0, 1),
        "chest": armor("hexmaster_robe", "Hexmaster's Robe", 2, 2, 3),
        "pants": armor("hexmaster_skirt", "Tattered Skirt", 3, 1, 2),
    }
    phases = [phase(d + "phase_1.tres", 100, call), phase(d + "phase_2.tres", 55, call),
              phase(d + "phase_3.tres", 25, frenzy)]
    unit("goblin_hexmaster", "Zhog the Hexmaster",
         "A frail goblin shaman who floats above the floor. Slow curses, a ring that shoves you away, and "
         "acolytes that feed him a Barrier: break the acolytes first.",
         2, health_percent=600, damage_percent=100, speed_percent=90, size_percent=110, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False, hover_px=36,
         ward_unit="hex_acolyte", ward_gain_per_second=30, ward_max=400,
         gear=gear, weapon=staff, specials=[bolt, circle, call], ai=profile, phases=phases)

    # The acolytes: Grunt-sized casters of small, slow curses.
    curse_shot = projectile(d + "curse_bolt_projectile.tres", speed=180, lifetime=90, radius=12,
                            spawn_distance=30)
    curse = action(
        d + "curse_bolt.tres", "curse_bolt", "Curse Bolt",
        "A small, slow curse that slows whoever it hits.",
        startup=40, active=3, recovery=60, damage=14, hitstun=16, blockstun=8, poise="light", hitstop=8,
        is_special=True, mana_cost=0, projectile=curse_shot, hit_status=STATUS("slowed"))
    acolyte_ai = ai(d + "acolyte_ai.tres", aggro_range=700, spacing=220, spacing_tolerance=30,
                    light_weight=20, medium_weight=0, heavy_weight=0, special_weight=45,
                    attack_cooldown_min=90, attack_cooldown_max=150, projectile_warning_ticks=0)
    pieces = {s: f"res://data/armor/soldier/grunt_{p}.tres" for s, p in
              (("gloves", "gloves"), ("chest", "chest"), ("pants", "pants"))}
    pieces["helm"] = "res://data/armor/bosses/hexmaster_hood.tres"
    unit("hex_acolyte", "Hex Acolyte",
         "One of the Hexmaster's acolytes: a goblin in a pointed hood that throws small, slow curses. Every "
         "living acolyte feeds the Hexmaster a Barrier.",
         0, health_percent=40, damage_percent=100, speed_percent=100, size_percent=85, rank=0,
         potion_drop_percent=10, allow_medium=False, allow_heavy=False, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False,
         gear=pieces, weapon=staff, specials=[curse], ai=acolyte_ai)


# --- The Bomb King: Boom -----------------------------------------------------

def bomb_king():
    d = "res://data/bosses/bomb_king/"
    maul = weapon(
        d + "bomb_king_maul.tres", "bomb_king_maul", "Bomb King's Maul",
        melee(d + "light.tres", "bomb_king_light", "Maul Swing", 30, 4, 34, 90, 64, 36, 28, "medium",
              move_distance=24, move_start=0, move_frames=14, stop_in_range=True),
        melee(d + "medium.tres", "bomb_king_medium", "Fuse Slam", 40, 6, 40, 140, 58, 70, 34, "medium",
              push=40),
        melee(d + "heavy.tres", "bomb_king_heavy", "Crater Smash", 58, 8, 52, 220, 70, 50, 44, "heavy",
              push=50, move_distance=30, move_start=0, move_frames=20, stop_in_range=True),
        damage=30, weight=12, requirement=0, melee=True, two_handed=True, soldier_unit="goblin_bomb_king")
    lob_shot = projectile(d + "bomb_lob_projectile.tres", speed=240, lifetime=62, radius=14, spawn_distance=50,
                          burst_radius=90, hit_back_percent=200, hit_back_speed=300, hit_back_fuse=30)
    lob = action(
        d + "bomb_lob.tres", "bomb_lob", "Bomb Lob",
        "Lobs a lit bomb: it lands where the ring shows and bursts after its fuse.",
        startup=44, active=4, recovery=52, damage=60, hitstun=34, blockstun=16, poise="heavy", hitstop=14,
        is_special=True, mana_cost=0, projectile=lob_shot, hit_status=STATUS("burning"), **TELEGRAPH)
    plant = []
    for k, (dist, startup, recovery) in enumerate(((110, 50, 1), (230, 8, 1), (350, 8, 62))):
        shot = projectile(d + f"bomb_line_{k + 1}_projectile.tres", speed=0, lifetime=72, radius=14,
                          spawn_distance=dist, burst_radius=80, hit_back_percent=200, hit_back_speed=300,
                          hit_back_fuse=30)
        plant.append((shot, startup, recovery))
    line3 = action(
        d + "bomb_line_3.tres", "bomb_line_3", "Bomb Line", startup=plant[2][1], active=3,
        recovery=plant[2][2], damage=52, hitstun=34, blockstun=16, poise="heavy", hitstop=14, is_special=True,
        mana_cost=0, projectile=plant[2][0], hit_status=STATUS("burning"))
    line2 = action(
        d + "bomb_line_2.tres", "bomb_line_2", "Bomb Line", startup=plant[1][1], active=3,
        recovery=plant[1][2], damage=52, hitstun=34, blockstun=16, poise="heavy", hitstop=14, is_special=True,
        mana_cost=0, projectile=plant[1][0], hit_status=STATUS("burning"), next_action=line3)
    line = action(
        d + "bomb_line.tres", "bomb_line", "Bomb Line",
        "Plants three bombs in a row in front of him, and they go off one after another.",
        startup=plant[0][1], active=3, recovery=plant[0][2], damage=52, hitstun=34, blockstun=16,
        poise="heavy", hitstop=14, is_special=True, mana_cost=0, projectile=plant[0][0],
        hit_status=STATUS("burning"), next_action=line2, **TELEGRAPH)
    blast = action(
        d + "chain_blast.tres", "chain_blast", "Chain Blast",
        "Sets off the vat on his back: a huge burning ring, after the longest wind-up he has.",
        startup=80, active=8, recovery=60, damage=90, hitstun=44, blockstun=18, poise="super", hitstop=18,
        area_radius=190, push_distance=80, push_frames=10, is_special=True, mana_cost=0,
        hit_status=STATUS("burning"), **TELEGRAPH)
    lit_buff = buff(d + "lit_buff.tres", "lit_fuse", "Lit Fuse", duration=3600, move_speed_percent=130,
                    action_speed_percent=120)
    lit = action(
        d + "light_the_fuse.tres", "light_the_fuse", "Light the Fuse",
        "Lights his own fuse: faster for the rest of the fight.",
        startup=56, active=4, recovery=40, no_hitbox=True, is_special=True, mana_cost=0, self_buff=lit_buff,
        **TELEGRAPH)
    profile = ai(d + "ai.tres", spacing=200, spacing_tolerance=30, light_weight=20,
                 medium_weight=15, heavy_weight=15, special_weight=30, attack_cooldown_min=80,
                 attack_cooldown_max=140)
    gear = {
        "helm": armor("bomb_king_crown", "Bomb Crown", 0, 3, 4),
        "gloves": armor("bomb_king_gloves", "Scorched Gloves", 1, 2, 3),
        "chest": armor("bomb_king_vest", "Bomber's Vest", 2, 7, 10),
        "pants": armor("bomb_king_boots", "Patched Trousers", 3, 3, 5),
    }
    phases = [phase(d + "phase_1.tres", 60, lit), phase(d + "phase_2.tres", 25, blast)]
    unit("goblin_bomb_king", "Boom the Bomb King",
         "A fat goblin king with a vat of bombs on his back. Slow, with bombs that show where they will land, "
         "and a fuse he lights when he is hurt.",
         2, health_percent=900, damage_percent=100, speed_percent=60, size_percent=170, rank=3,
         potion_drop_percent=100, allow_medium=True, allow_heavy=True, can_block=False, can_dodge=False,
         uses_skills=True, has_mana=False, has_super_gauge=False,
         gear=gear, weapon=maul, specials=[lob, line, blast], ai=profile, phases=phases)


if __name__ == "__main__":
    warlord()
    hexmaster()
    bomb_king()
    print("wrote data/bosses/, data/armor/bosses/ and data/units/goblin_*.tres, hex_acolyte.tres")
