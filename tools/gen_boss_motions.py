#!/usr/bin/env python3
"""Writes the boss and god arm-and-body motions into art/human/rig.tres (art pass 2026-11-07).

Bosses move with weight (docs/design/art.md, skill boss-animation): each move of a boss, a god or a
Skill they use plays one of the `boss_*` motions below, with a bigger wind-up, a body move of its own
(crouch, hop, lean, stride, spin) and poses that read from the body. Poses are (forward, outward, up)
as in rig.tres; the keys are explained in scripts/game/sprite_rig.gd.

  python3 tools/gen_boss_motions.py          # rewrite the block in art/human/rig.tres
  python3 tools/gen_boss_motions.py --check  # fail when a boss action has no boss motion

Idempotent: it removes its own `boss_*` motions and the action ids it maps, then writes them again.
Weapon attacks (light, medium, heavy) of bosses that already have a motion fitting their weapon's
class (halberd, maul, staff) keep it; the others get the ones below.
"""
import re, sys, glob, os

V = lambda a, b, c: "Vector3(%s, %s, %s)" % (a, b, c)

MOTIONS = {
    # A heavy overhead smash: rears up on the toes, comes down with the whole body.
    "boss_smash": {"both": True, "crouch": 10.0, "lean": 11.0, "wrist": 0.1, "windup": V(-0.9, 0.15, 1.0), "strike": [V(0.85, 0, -0.8), V(0.9, 0, -0.95)]},
    # A leaping pound: jumps, lands with both fists on the ground.
    "boss_pound": {"both": True, "hop": 12.0, "crouch": 6.0, "lean": 8.0, "wrist": 0.15, "windup": V(0.3, 0.4, 1.0), "strike": [V(0.55, 0.3, -0.9)]},
    # A roar: the chest swells back, then the arms fling up and out.
    "boss_roar": {"both": True, "crouch": 5.0, "hop": 4.0, "windup": V(0.5, -0.55, -0.45), "strike": [V(0.2, 0.75, 1.0)]},
    # Calling something up: arms low, then lifted slowly over the head.
    "boss_call": {"both": True, "crouch": 8.0, "hop": 6.0, "windup": V(0.35, 0.6, -0.6), "strike": [V(0.1, 0.5, 1.0)]},
    # Stamping the ground for a lasting zone: a stomp with a hop and a slam of both hands.
    "boss_stomp": {"both": True, "hop": 10.0, "crouch": 8.0, "stride": True, "wrist": 0.2, "windup": V(0.1, 0.5, 0.9), "strike": [V(0.7, 0.4, -0.95)]},
    # A boulder or a bone hurled overhead with the whole back.
    "boss_hurl": {"both": True, "crouch": 8.0, "lean": 9.0, "wrist": 0.25, "windup": V(-0.75, 0.25, 1.0), "strike": [V(0.9, 0.1, 0.4), V(1, 0, -0.1)]},
    # An underhand lob (bombs, gears, gravy): the arms swing low and scoop up.
    "boss_lob": {"both": True, "crouch": 6.0, "lean": 5.0, "wrist": 0.4, "windup": V(-0.3, 0.2, -0.85), "strike": [V(0.8, 0.1, 0.65)]},
    # Breath: the head and chest rear back, then the whole body pitches forward, arms spread.
    "boss_breath": {"both": True, "stride": True, "crouch": 4.0, "lean": 9.0, "windup": V(0.3, 0.85, 0.5), "strike": [V(0.75, 0.25, 0.1)]},
    # A spell: one arm high, the other steadying it, a short crouch to cast.
    "boss_cast": {"off": V(0.7, 0.3, 0.6), "crouch": 3.0, "windup": V(0.1, 0.3, 1.0), "strike": [V(1, 0, 0.3)]},
    # A ring of power: crouched with the arms across, thrown wide and up.
    "boss_ring": {"both": True, "crouch": 11.0, "windup": V(0.4, 0.7, -0.75), "strike": [V(0.2, 1.0, 0.25)]},
    # A charge: head down, shoulders forward, the legs planted wide.
    "boss_charge": {"both": True, "stride": True, "crouch": 8.0, "lean": 16.0, "windup": V(-0.5, 0.5, -0.4), "strike": [V(0.5, 0.6, -0.3)]},
    # A leap: springs up high and comes down on the target.
    "boss_leap": {"both": True, "hop": 22.0, "crouch": 7.0, "lean": 10.0, "windup": V(-0.4, 0.4, 0.5), "strike": [V(0.8, 0.3, -0.6)]},
    # A whirl or a tail sweep: crouched, the whole body turns.
    "boss_spin": {"both": True, "spin": True, "crouch": 7.0, "windup": V(0.3, 0.7, -0.1), "strike": [V(0.1, 1, -0.05)]},
    # A wide sweeping blow (a boss's medium): coils away, sweeps across low.
    "boss_sweep": {"wrist": 0.35, "crouch": 6.0, "lean": 9.0, "windup": V(-0.6, 1, 0.4), "strike": [V(1, 0, -0.1), V(0.15, -1, -0.35)]},
    # A quick jab (a boss's light): short, the shoulder behind it.
    "boss_jab": {"lean": 8.0, "windup": V(-0.6, 0.2, 0.1), "strike": [V(1, 0, 0.0)]},
    # Beating a drum or blowing a horn: the arms take turns over the chest.
    "boss_drum": {"barrage": True, "crouch": 4.0, "hop": 3.0, "windup": V(-0.2, 0.3, -0.5), "strike": [V(0.9, 0.2, -0.3)]},
    # A shield wall: down on one knee behind the shield.
    "boss_brace": {"crouch": 9.0, "windup": V(0.7, -0.2, 0.2), "strike": [V(0.8, -0.1, 0.1)]},
    # A shriek or a wail: the head thrown back, the arms clawed out wide.
    "boss_wail": {"both": True, "crouch": 3.0, "hop": 5.0, "windup": V(0.4, 0.5, 0.6), "strike": [V(0.5, 1, 0.5)]},
}

# action id -> motion. Skills first, then the goblin bosses' weapon attacks (no motion before).
MAP = {
    # Vexara
    "cinder_ring": "boss_ring", "call_the_cinders": "boss_call", "ashfall": "boss_stomp", "ash_doubles": "boss_call", "ash_bolt": "boss_cast",
    # Forgelord
    "molten_slam": "boss_pound", "fire_wave": "boss_hurl", "summon_imps": "boss_call", "forge_anvils": "boss_stomp",
    # Malphas
    "chain_lash": "whip_overhead", "hellfire_slam": "boss_smash", "wardens_whistle": "boss_wail", "executioners_verdict": "boss_stomp",
    # Skarn, Nyssara, the Elder Wyrm
    "ember_breath": "boss_breath", "drake_roar": "boss_roar", "ember_floor": "boss_stomp",
    "frost_breath": "boss_breath", "ice_shards": "boss_hurl", "winter_roar": "boss_roar", "frost_crystals": "boss_stomp", "frost_beam": "boss_breath", "raise_crystals": "boss_call", "raise_more_crystals": "boss_call", "clutch": "boss_call", "submerge": "boss_pound", "molten_vent": "boss_pound", "lava_tiles": "boss_stomp",
    "fire_breath": "boss_breath", "tail_sweep": "boss_spin", "wing_gust": "boss_ring", "dragonstorm": "boss_call",
    # The boss reworks of 2026-11-11 (Warcamp, Troll Caverns, Ember Forge, Dragon's Roost)
    "hurl_the_axe": "boss_hurl", "raise_the_fallen": "boss_call", "ghost_walk": "boss_wail", "siege_gate": "boss_brace",
    "gate_charge": "boss_charge", "rot_frenzy_walk": "boss_roar", "whiteout_shatter": "boss_smash",
    "unbound": "boss_roar", "unbound_vent": "boss_pound", "lava_flood": "boss_stomp",
    "twin_chains": "whip_overhead", "twin_chains_second": "whip_overhead", "verdict_for_all": "boss_stomp",
    "take_flight": "boss_roar", "dragonstorm_rising": "boss_roar", "fire_cross": "boss_call", "wyrmfall": "boss_pound",
    "inferno": "boss_roar", "deep_winter": "boss_roar",
    # The Cinder Spine: Skaldrake, Emberquill, Ossuun, Vael, Aurelion
    "skaldrake_light": "boss_jab", "skaldrake_medium": "boss_sweep", "skaldrake_heavy": "boss_leap", "gale_cry": "boss_roar",
    "emberquill_light": "boss_jab", "emberquill_medium": "boss_sweep", "emberquill_heavy": "boss_smash", "ember_spit": "boss_hurl",
    "ossuun_light": "boss_jab", "ossuun_medium": "boss_sweep", "ossuun_heavy": "boss_cast", "brood_call": "boss_call", "scale_hex": "boss_cast",
    "vael_light": "boss_jab", "vael_medium": "boss_sweep", "vael_heavy": "boss_pound", "rime_shard": "boss_hurl", "glacial_stomp": "boss_stomp",
    "aurelion_light": "boss_jab", "aurelion_medium": "boss_sweep", "aurelion_heavy": "boss_pound", "dawn_breath": "boss_breath", "skyfall_ring": "boss_ring",
    # Goblins
    "bomb_lob": "boss_lob", "bomb_line": "boss_lob", "chain_blast": "boss_spin",
    "gear_lob": "boss_lob", "net_shot": "boss_hurl", "wind_up": "boss_drum",
    "gravy_splash": "boss_lob", "hex_bolt": "boss_cast", "curse_circle": "boss_ring", "call_acolytes": "boss_call",
    "ember_bolt": "boss_cast", "flame_ring": "boss_ring", "mud_glob": "boss_lob", "mud_spit": "boss_hurl", "squeal": "boss_wail",
    "skull_crusher": "boss_smash", "warlords_charge": "boss_charge", "war_drum": "boss_drum",
    # Orcs
    "bone_volley": "boss_hurl", "ghost_wail": "boss_wail", "call_the_fallen": "boss_call",
    "ram_charge": "boss_charge", "breaching_slam": "boss_pound", "battle_horn": "boss_drum",
    "whirling_axes": "boss_spin", "savage_leap": "boss_leap", "war_cry": "boss_roar",
    # Skeletons
    "rise_again": "boss_call", "grave_slam": "boss_pound", "bone_toss": "boss_hurl", "bone_roar": "boss_roar", "bone_spires": "boss_stomp",
    "shield_wall": "boss_brace", "grave_charge": "boss_charge", "dread_rend": "boss_sweep",
    "soul_orb": "boss_cast", "grave_circle": "boss_ring", "raise_thralls": "boss_call",
    # Trolls
    "bog_spit": "boss_hurl", "mire_pound": "boss_pound", "swamp_call": "boss_call", "bog_flood": "boss_stomp",
    "ice_boulder": "boss_hurl", "frost_pound": "boss_pound", "glacier_call": "boss_call", "ice_spikes": "boss_stomp",
    "boulder_throw": "boss_hurl", "ground_pound": "boss_pound", "call_of_the_deep": "boss_call", "rockfall": "boss_stomp",
    "mogrash_avalanche": "boss_pound",
    # The four yard bosses and the goddess had no weapon motions at all
    "fenwick_light": "boss_jab", "fenwick_medium": "boss_sweep", "fenwick_heavy": "boss_smash",
    "gutrot_light": "boss_jab", "gutrot_medium": "boss_sweep", "gutrot_heavy": "boss_smash",
    "mazka_light": "boss_jab", "mazka_medium": "boss_sweep", "mazka_heavy": "boss_cast",
    "snaggle_light": "boss_jab", "snaggle_medium": "boss_sweep", "snaggle_heavy": "boss_leap",
    "skrabba_light": "boss_jab", "skrabba_medium": "boss_sweep", "skrabba_heavy": "boss_pound",
    # The Barrowfields' four yard bosses: the Choir sings (wail, ring), Knell digs (stomp, lob), Marrow fences
    # (charge, spin), the Cartographer draws (cast, ring)
    "choir_light": "boss_jab", "choir_medium": "boss_sweep", "choir_heavy": "boss_wail",
    "dirge": "boss_ring", "high_note": "boss_cast",
    "knell_light": "boss_jab", "knell_medium": "boss_sweep", "knell_heavy": "boss_smash",
    "toll": "boss_stomp", "grave_clod": "boss_lob",
    "marrow_light": "boss_jab", "marrow_medium": "boss_sweep", "marrow_heavy": "boss_leap",
    "marrow_lunge": "boss_charge", "flourish": "boss_spin",
    "cartographer_light": "boss_jab", "cartographer_medium": "boss_sweep", "cartographer_heavy": "boss_smash",
    "ink_blot": "boss_cast", "legend_sweep": "boss_ring",
    "morwen_light": "boss_jab", "morwen_medium": "boss_sweep", "morwen_heavy": "boss_smash", "grave_wail": "boss_wail",
    # The Ember Marches' four yard bosses and their god (docs/design/ember-marches.md): each moves its own way
    "cinderwick_light": "boss_jab", "cinderwick_medium": "boss_sweep", "cinderwick_heavy": "boss_leap",
    "brand": "boss_hurl", "interest": "boss_ring",
    "brimstone_light": "boss_jab", "brimstone_medium": "boss_sweep", "brimstone_heavy": "boss_cast",
    "magma_lob": "boss_lob", "pyre_ring": "boss_ring",
    "magistrate_light": "boss_jab", "magistrate_medium": "boss_sweep", "magistrate_heavy": "boss_smash",
    "sentence": "boss_cast", "contempt": "boss_stomp",
    "axel_light": "boss_jab", "axel_medium": "boss_spin", "axel_heavy": "boss_smash",
    "sparks": "boss_stomp", "slag_lob": "boss_lob",
    "zul_light": "boss_jab", "zul_medium": "boss_sweep", "zul_heavy": "boss_pound", "crown_fire": "boss_cast",
    # The Bloodfields: the four orc yard bosses and Gor'Thak (no two move alike: a banner, a drum, twin blades, a berserker, a god)
    "brakka_light": "boss_jab", "brakka_medium": "boss_sweep", "brakka_heavy": "boss_smash", "rally_cry": "boss_roar", "standard_stomp": "boss_stomp",
    "urzha_light": "boss_drum", "urzha_medium": "boss_sweep", "urzha_heavy": "boss_smash", "skull_bolt": "boss_cast", "drum_beat": "boss_drum",
    "gorrek_light": "boss_jab", "gorrek_medium": "boss_spin", "gorrek_heavy": "boss_smash", "bladestorm": "boss_spin",
    "hakka_light": "boss_sweep", "hakka_medium": "boss_spin", "hakka_heavy": "boss_leap", "axe_toss": "boss_hurl",
    "gorthak_light": "boss_jab", "gorthak_medium": "boss_sweep", "gorthak_heavy": "boss_pound", "bloodfire": "boss_breath", "maw_roar": "boss_roar",
    # Trolls of the Deepmoss and Ulgrim (tools/gen_troll_lands.py)
    "boulderchin_heavy": "boss_smash",
    "boulderchin_light": "boss_jab",
    "boulderchin_medium": "boss_sweep",
    "cavern_roar": "boss_roar",
    "grease_slop": "boss_lob",
    "greasetooth_heavy": "boss_smash",
    "greasetooth_light": "boss_jab",
    "greasetooth_medium": "boss_sweep",
    "mossback_heavy": "boss_smash",
    "mossback_light": "boss_jab",
    "mossback_medium": "boss_sweep",
    "mountain_slam": "boss_pound",
    "rock_hurl": "boss_hurl",
    "root_slam": "boss_pound",
    "rubble_breath": "boss_breath",
    "rubble_spit": "boss_hurl",
    "shoulder_charge": "boss_charge",
    "spore_puff": "boss_breath",
    "stalagmaw_heavy": "boss_smash",
    "stalagmaw_light": "boss_jab",
    "stalagmaw_medium": "boss_sweep",
    "stir_the_pot": "boss_call",
    "ulgrim_heavy": "boss_smash",
    "ulgrim_light": "boss_jab",
    "ulgrim_medium": "boss_sweep",
}


def fmt(m):
    parts = []
    for k, v in m.items():
        if k in ("windup", "off"):
            s = v
        elif k == "strike":
            s = "[" + ", ".join(v) + "]"
        elif isinstance(v, bool):
            s = "true" if v else "false"
        else:
            s = repr(v)
        parts.append('"%s": %s' % (k, s))
    # keep the order windup/strike last, as the other motions
    return "{" + ", ".join(parts) + "}"


def boss_actions():
    """Every action id a boss unit can use, read from the data (units of category Boss and Fighter-boss)."""
    out = set()
    seen = set()
    def walk(p):
        if p in seen or not os.path.exists(p): return
        seen.add(p)
        t = open(p).read()
        for r in re.findall(r'path="res://(data/[^"]+\.tres)"', t):
            if "ai.tres" in r or "projectile" in r or r.startswith(("data/armor", "data/units")) or "buff" in r: continue
            if not os.path.exists(r): continue
            tt = open(r).read()
            if 'script_class="ActionData"' in tt:
                out.add(re.search(r'^id = &"([^"]+)"', tt, re.M).group(1))
            elif 'script_class="WeaponData"' in tt:
                walk(r)
    for u in glob.glob("data/units/*.tres"):
        if re.search(r"category = [23]", open(u).read()):
            walk(u)
    return out


def main():
    path = "art/human/rig.tres"
    t = open(path).read()
    existing = dict(re.findall(r'&"([^"]+)": "([^"]+)"', re.search(r"attack_motions = \{(.*?)\n\}", t, re.S).group(1)))
    if "--check" in sys.argv:
        missing = sorted(a for a in boss_actions() if a not in MAP and a not in existing)
        print("boss actions without a motion:", missing)
        sys.exit(1 if missing else 0)
    # strip what this script owns
    t = re.sub(r'\n"boss_[a-z_]+": \{[^\n]*\},?(?=\n)', "", t)
    for a in MAP:
        t = re.sub(r'\n&"%s": "[^"]+",?(?=\n)' % re.escape(a), "", t)
    block = "".join('\n"%s": %s,' % (n, fmt(m)) for n, m in MOTIONS.items())
    t = t.replace("\nmotions = {", "\nmotions = {" + block, 1)
    amap = "".join('\n&"%s": "%s",' % (a, m) for a, m in MAP.items())
    t = t.replace("attack_motions = {", "attack_motions = {" + amap, 1)
    open(path, "w").write(t)
    print("wrote %d motions, %d mapped actions" % (len(MOTIONS), len(MAP)))


main()
