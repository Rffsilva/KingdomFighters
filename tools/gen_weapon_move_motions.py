#!/usr/bin/env python3
"""Gives each of the 80 new weapon moves (the 2 extra Combo enders and 2 extra
Uniques of every main hand family, tools/gen_weapon_moves.py) an arm motion of
its own in art/human/rig.tres: a `move_<id>` motion in `motions` and the move's
entry in `attack_motions` pointing to it (they used to borrow the heavy's or the
Unique's). Each is written from the motion the move borrowed, so the family's
grip and weapon handling stay, changed by the template: a breaker winds up high
and drops its weight, a rush strides, a shot flicks the weapon out, a smite
raises it and brings it down, a lunge crouches and drives, a cleave sweeps, a
nova spins, a hook draws back and pulls, a repel shoves with both hands.
The final strike pose (the reach the hitbox audit checks) is kept; the windup,
the keys and the follow through change. A move whose template does not fit its
weapon has a hand-made motion in OWN_MOTIONS instead (the Censer Flail's
Impale, 2026-11-04).

Idempotent: reads the borrowed motion from `base_<name>` when it has already
been run. Rerun after gen_weapon_moves.py:

    python3 tools/gen_weapon_moves.py && python3 tools/gen_weapon_move_motions.py
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RIG = ROOT / "art" / "human" / "rig.tres"
sys.path.insert(0, str(ROOT / "tools"))
from gen_weapon_moves import FAMILIES, move_of, parse, field_id  # noqa: E402

VEC = re.compile(r"Vector3\(([^)]*)\)")


def parse_motion(line):
    """'{"both": true, "windup": Vector3(..), "strike": [..]}' -> dict."""
    body = line.strip().rstrip(",")
    flags = {}
    windup = [float(n) for n in VEC.search(re.search(r'"windup": Vector3\([^)]*\)', body).group(0)).group(1).split(",")]
    strike_src = re.search(r'"strike": \[(.*?)\]', body).group(1)
    strike = [[float(n) for n in m.split(",")] for m in VEC.findall(strike_src)]
    rest = re.sub(r'"windup": Vector3\([^)]*\)', "", body)
    rest = re.sub(r'"strike": \[.*?\]', "", rest)
    off = re.search(r'"off": Vector3\(([^)]*)\)', rest)
    if off:
        flags["off"] = [float(n) for n in off.group(1).split(",")]
        rest = re.sub(r'"off": Vector3\([^)]*\)', "", rest)
    for k, val in re.findall(r'"(\w+)": ([\w.\-]+)', rest):
        flags[k] = True if val == "true" else False if val == "false" else float(val)
    return {"flags": flags, "windup": windup, "strike": strike}


def num(n):
    n = round(n, 2)
    return str(int(n)) if n == int(n) else str(n)


def vec(p):
    return "Vector3(%s)" % ", ".join(num(c) for c in p)


def clamp(p):
    return [max(-1.0, min(1.0, c)) for c in p]


def shift(p, d):
    p = clamp([a + b for a, b in zip(p, d)])
    if all(abs(c) < 0.01 for c in p):  # never a zero pose
        p = [0.0, 0.0, 0.1]
    return p


def emit(m):
    keys = []
    for k, val in m["flags"].items():
        if k == "off":
            keys.append('"off": ' + vec(val))
        elif isinstance(val, bool):
            keys.append('"%s": %s' % (k, "true" if val else "false"))
        else:
            keys.append('"%s": %s' % (k, num(val)))
    keys.append('"windup": ' + vec(m["windup"]))
    keys.append('"strike": [' + ", ".join(vec(s) for s in m["strike"]) + "]")
    return "{" + ", ".join(keys) + "}"


# template: (windup shift (forward, outward, up), shift of the last strike key
# (outward, up only: the reach stays), flags to set, extra strike keys)
def transform(m, template):
    f = dict(m["flags"])
    w, s = list(m["windup"]), [list(k) for k in m["strike"]]
    if template == "breaker":    # high, slow wind up; the weight drops
        w = shift(w, (-0.2, 0, 0.4)); f.update(lean=8.0, crouch=1.5)
        s[-1] = shift(s[-1], (0, 0, -0.2))
    elif template == "rush":     # a stride: back foot loaded, the hit carries forward
        w = shift(w, (-0.5, 0, 0)); f.update(stride=True, crouch=3.0, lean=8.0)
    elif template == "shot":     # a flick: short wind up, the weapon snaps out
        w = shift(w, (0.4, 0, -0.1)); f.update(wrist=max(f.get("wrist", 0.0), 0.5))
        s.append(shift(s[-1], (0, 0, 0.1)))
    elif template == "smite":    # raised high with the free hand, brought down
        w = shift(w, (-0.1, 0, 0.6)); f.update(lean=5.0, wrist=max(f.get("wrist", 0.0), 0.6))
        s[-1] = shift(s[-1], (0, 0, -0.25))
    elif template == "impale":   # drawn far back, driven in low
        w = shift(w, (-0.7, 0, -0.1)); f.update(stride=True, crouch=3.0, lean=6.0)
    elif template == "lunge":    # a crouched dash into the hit
        w = shift(w, (-0.6, 0, -0.2)); f.update(stride=True, crouch=3.5, lean=10.0)
    elif template == "cleave":   # a wide sweep across the front
        w = shift(w, (0, 0.8, 0.1)); s.append(shift(s[-1], (0, -1.2, 0)))
    elif template == "nova":     # a turn all the way round
        w = shift(w, (0.1, 0.6, 0.2)); f.update(spin=True)
        s[-1] = shift(s[-1], (0, 0.4, 0))
    elif template == "hook":     # reaches out and pulls back
        w = shift(w, (0.3, 0.5, 0)); s.append(shift(s[-1], (-0.9, -0.1, 0)))
        f.update(lean=-4.0)
    elif template == "volley":   # quick: arm snaps out, then back
        w = shift(w, (0.3, 0, 0.1)); f.update(wrist=max(f.get("wrist", 0.0), 0.3))
        s.append(shift(s[-1], (-0.3, 0, 0.05)))
    elif template == "bolt":     # braced, both hands, a slow heavy push
        w = shift(w, (-0.5, 0, 0.3)); f.update(lean=6.0, crouch=1.5)
    elif template == "repel":    # a shove
        w = shift(w, (-0.4, 0, 0)); f.update(lean=8.0)
        s[-1] = shift(s[-1], (0, 0, -0.1))
    else:
        raise KeyError(template)
    return {"flags": f, "windup": w, "strike": s}


# Moves whose template does not fit their weapon get a motion made by hand
# instead (written as is, in place of the template's change).
OWN_MOTIONS = {
    # The Censer Flail's Impale borrowed the flail Unique's two-handed spin and
    # held the head down behind the fighter (seen on the Mac 2026-11-04). A
    # flail drives its head at the target: cocked high over the shoulder in
    # SF, flung straight ahead along the narrow box in AF, dropping after it.
    "censer_flail_unique_impale": {
        "flags": {"wrist": 0.4, "stride": True, "crouch": 3.0, "lean": 6.0},
        "windup": [-0.6, 0.35, 0.9],
        "strike": [[1.0, 0.0, 0.0], [1.0, -0.05, -0.15]],
    },
    # Polish round 6 (2026-11-11): the moves tools/animation_audit.gd flagged
    # (movesets=1), each given a motion that travels along its hit box in AF.
    # "twist" sets the torso's coil (SF) and its unwind past the facing (AF):
    # a throw or thrust that needs the shoulder behind it turns more, a
    # straight lunge stays square.
    #
    # Hooks reach out ALONG the line (the box is a forward line, not a side
    # swing), catch past the target and drag back toward the fighter.
    # Flail: cocked high and wide, flung straight ahead, then yanked back low.
    "censer_flail_unique_hook": {
        "flags": {"wrist": 0.4, "lean": -4.0, "stride": True, "crouch": 2.0, "twist": 0.3},
        "windup": [-0.5, 0.5, 0.8],
        "strike": [[1.0, 0.0, 0.05], [1.0, 0.0, -0.1], [0.4, 0.15, -0.5]],
    },
    # Axe: a bearded axe hooks over the target's guard: raised over the
    # shoulder, the shoulder thrown in so the beard reaches the far end of
    # the line, then dragged down and back to the hip.
    "bloodsand_axe_unique_hook": {
        "flags": {"wrist": 0.6, "lean": -4.0, "twist": 1.5},
        "windup": [-0.3, 0.6, 0.9],
        "strike": [[1.0, 0.0, -0.1], [0.9, 0.0, -0.25], [0.3, 0.1, -0.6]],
    },
    # Pole (staff, scythe): the shaft is run out level along the line in both
    # hands, the head dips to catch, then hauls back to the hip.
    "staff_unique_hook": {
        "flags": {"both": True, "wrist": 0.6, "lean": -4.0, "twist": 1.0},
        "windup": [-0.6, 0.5, 0.6],
        "strike": [[1.0, 0.0, 0.0], [1.0, 0.0, -0.1], [0.3, 0.2, -0.4]],
    },
    "windreaper_unique_hook": {
        "flags": {"both": True, "wrist": 0.6, "lean": -4.0, "twist": 1.0},
        "windup": [-0.6, 0.5, 0.6],
        "strike": [[1.0, 0.0, 0.0], [1.0, 0.0, -0.1], [0.3, 0.2, -0.4]],
    },
    # Book: the codex is thrust out at arm's length, open face first, and
    # drawn back to the chest (the pull is the book's, not a swing).
    "codex_of_ages_unique_hook": {
        "flags": {"both": True, "lean": -4.0, "twist": 0.0},
        "windup": [-0.2, 0.3, 0.6],
        "strike": [[1.0, 0.0, 0.1], [1.0, 0.0, 0.0], [0.4, 0.1, -0.3]],
    },
    # Breakers come down over the head onto the box.
    # Flail: overhead, the head falls on the near half of the line (it used
    # to be flung past it).
    "censer_flail_ender_breaker": {
        "flags": {"wrist": 0.4, "lean": 8.0, "crouch": 1.5, "twist": 0.0},
        "windup": [-0.95, 0.2, 1.0],
        "strike": [[1.0, 0.0, -0.2], [1.0, 0.0, -0.3]],
    },
    # Lash: overhead, cracked down level in front (a shorter throw, so the
    # lash ends in the box and not past it).
    "penitent_lash_ender_breaker": {
        "flags": {"wrist": 1.0, "lean": 8.0, "crouch": 1.5, "twist": 0.2},
        "windup": [-1.0, 0.2, 1.0],
        "strike": [[0.6, 0.0, 0.1], [0.65, 0.0, -0.55]],
    },
    "penitent_lash_ender_smite": {
        "flags": {"wrist": 1.3, "lean": 5.0, "twist": 0.2},
        "windup": [-0.9, 0.2, 1.0],
        "strike": [[0.6, 0.0, 0.1], [0.65, 0.0, -0.55]],
    },
    # Book: raised overhead in both hands and slammed forward and down.
    "codex_of_ages_ender_breaker": {
        "flags": {"both": True, "lean": 8.0, "crouch": 1.5, "twist": -1.0},
        "windup": [0.1, 0.1, 1.0],
        "strike": [[1.0, 0.0, 0.1], [1.0, 0.0, -0.15]],
    },
    # Staff and wand: the head over the head, brought down level along the line.
    "staff_ender_breaker": {
        "flags": {"both": True, "wrist": 0.4, "lean": 8.0, "crouch": 1.5, "twist": 1.0},
        "windup": [-0.4, 0.15, 1.0],
        "strike": [[1.0, 0.0, 0.05], [1.0, 0.0, -0.15]],
    },
    "wand_ender_breaker": {
        "flags": {"off": [0.5, 0.4, 0.3], "wrist": 0.4, "lean": 8.0, "crouch": 1.5, "twist": 1.0},
        "windup": [-0.4, 0.15, 1.0],
        "strike": [[1.0, 0.0, 0.05], [1.0, 0.0, -0.15]],
    },
    # Impales thrust straight along the line.
    # War hammer: the top spike, drawn back at the hip and driven in level.
    "war_hammer_unique_impale": {
        "flags": {"wrist": 0.6, "stride": True, "crouch": 3.0, "lean": 6.0, "twist": 0.3},
        "windup": [-0.7, 0.35, 0.25],
        "strike": [[1.0, 0.0, 0.05], [1.0, 0.0, -0.1]],
    },
    # Scroll: rolled tight and driven low and straight, the shoulder behind it.
    "litany_scroll_unique_impale": {
        "flags": {"both": True, "stride": True, "crouch": 3.0, "lean": 6.0, "twist": 1.0},
        "windup": [-0.6, 0.15, 0.1],
        "strike": [[1.0, 0.0, -0.15]],
    },
    # Wraps: a straight punch from the hip, the shoulder turned into it.
    "dawnfist_wraps_unique_impale": {
        "flags": {"off": [0.2, 0.3, 0.1], "stride": True, "crouch": 3.0, "lean": 8.0, "twist": 1.0},
        "windup": [-0.8, 0.3, 0.0],
        "strike": [[1.0, 0.05, 0.05], [1.0, 0.0, 0.0]],
    },
    # Greatmaul cleave: from high over the right shoulder, the head enters the
    # box at its front and sweeps through it to the left, low.
    "greatmaul_unique_cleave": {
        "flags": {"both": True, "wrist": 0.2},
        "windup": [-0.5, 0.9, 0.8],
        "strike": [[1.0, 0.3, -0.2], [1.0, 0.0, -0.35], [0.5, -0.9, -0.4]],
    },
    # Spellblade lunge: square to the line, the point driven down into the
    # target so the long blade ends inside the box, not past it.
    "gloamfrost_spellblade_unique_lunge": {
        "flags": {"wrist": 0.2, "stride": True, "crouch": 3.5, "lean": 10.0, "twist": 0.0},
        "windup": [-0.9, 0.3, 0.4],
        "strike": [[0.9, 0.0, -0.4]],
    },
}


def main():
    text = RIG.read_text()
    attack = {}
    for m in re.finditer(r'\n&"([^"]+)": "([^"]+)",', text):
        attack[m.group(1)] = m.group(2)
    n = 0
    for family, (enders, uniques) in FAMILIES.items():
        heavy = attack[field_id(parse((ROOT / move_of(family, "heavy_attack")).read_text())[1])]
        unique = attack[field_id(parse((ROOT / move_of(family, "unique")).read_text())[1])]
        todo = [("ender_" + t, heavy, t) for t, _ in enders] + \
               [("unique_" + t, unique, t) for t, _, _ in uniques]
        for suffix, source_motion, template in todo:
            move_id = "%s_%s" % (family, suffix)
            name = "move_" + move_id
            sm = re.search(r'\n"%s": (\{[^\n]*\}),\n' % re.escape(source_motion), text)
            assert sm, source_motion
            motion = OWN_MOTIONS.get(move_id) or transform(parse_motion(sm.group(1)), template)
            line = '"%s": %s,\n' % (name, emit(motion))
            if '\n"%s":' % name in text:
                text = re.sub(r'\n"%s": [^\n]*\n' % name, "\n" + line, text, count=1)
            else:
                i = text.index("\nmotions = {\n") + len("\nmotions = {\n")
                text = text[:i] + line + text[i:]
            key = '&"%s":' % move_id
            text, c = re.subn(r'%s "[^"]*"' % re.escape(key), '%s "%s"' % (key, name), text)
            assert c == 1, move_id
            n += 1
    RIG.write_text(text)
    print(n, "motions written")


if __name__ == "__main__":
    main()
