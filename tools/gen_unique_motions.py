#!/usr/bin/env python3
"""Gives each Unique its own arm motion (art/human/rig.tres): a `unique_<family>`
motion in `motions` and the `<family>_unique` entry in `attack_motions`
pointing to it (they used to borrow the family heavy's). Poses are
(forward, outward, up). Idempotent: rerun after editing MOTIONS.

    python3 tools/gen_unique_motions.py
"""
import re
from pathlib import Path

RIG = Path(__file__).resolve().parent.parent / "art" / "human" / "rig.tres"


def v(x, y, z):
    return "Vector3(%s, %s, %s)" % (x, y, z)


def motion(windup, strike, **flags):
    keys = []
    for k, val in flags.items():
        keys.append('"%s": %s' % (k, ("true" if val else "false") if isinstance(val, bool) else val))
    keys.append('"windup": ' + v(*windup))
    keys.append('"strike": [' + ", ".join(v(*s) for s in strike) + "]")
    return "{" + ", ".join(keys) + "}"


MOTIONS = {
    "war_hammer": motion((0.3, 0.2, 1), [(0.9, 0.1, -0.9), (0.7, 0.1, -1)], both=True, wrist=0.2),
    "greatmaul": motion((-0.9, 0.3, 1), [(0.7, 0, -0.9), (0.9, 0, -1)], both=True, wrist=0.1),
    "bloodsand_axe": motion((-0.3, 1, 0.2), [(0.8, 0.3, 0), (0.4, -1, -0.1)], wrist=0.4),
    "colosseum_halberd": motion((-1, 0.3, 0.1), [(1, 0, 0)], both=True),
    "elderthorn_spear": motion((-0.9, 0.2, 0.1), [(1, 0, -0.1)], stride=True, crouch=3.0, lean=8.0),
    "dawnbreaker": motion((-0.3, 0.2, 1), [(0.9, 0, -0.8), (1, 0, -0.5)], both=True, wrist=0.1),
    "censer_flail": motion((0.4, 0.6, 0.2), [(0.2, 1, 0.1)], both=True, spin=True),
    "thornroot_cudgel": motion((-0.5, 0.8, 0.5), [(1, 0, 0), (0.5, -0.8, -0.2)], wrist=0.8),
    "penitent_lash": motion((-0.9, 0.3, 1), [(0.8, 0, 0.4), (1, 0.2, -0.4)], wrist=1.5),
    "dawnfist_wraps": motion((0.2, 0.3, 0.1), [(1, 0.1, 0.15), (1, -0.1, -0.05)], both=True),
    "rimeblood_kris": motion((-0.6, 0.1, 0), [(1, 0, 0)], stride=True, crouch=2.5, lean=6.0),
    "gloamfrost_spellblade": motion((-0.5, -0.5, 0.9), [(0.9, 0.3, 0.1), (0.4, 1, -0.4)], wrist=0.45),
    "windreaper": motion((0.3, 0.7, 0.5), [(0.1, 1, 0.2)], spin=True, wrist=0.3),
    "kestrel_knives": motion((-0.2, 0.2, 0.5), [(1, 0, 0.1)], releases=True, wrist=0.5),
    "galewing_recurve": motion((-0.4, -0.3, 0.15), [(-0.9, 0.4, 0.05)], off=v(1, 0, 0.15)),
    "staff": motion((0.5, -0.2, 0.9), [(0.1, 1, 0.5)], both=True),
    "wand": motion((0.3, 0.1, 0.4), [(1, 0, 0.2)], wrist=0.2),
    "last_rite_sceptre": motion((0.5, 0.1, 1), [(0.8, 0.1, 0.3)]),
    "litany_scroll": motion((0.6, -0.4, 0.3), [(0.8, -0.2, 0.5)], both=True),
    "codex_of_ages": motion((0.6, 0.1, 1), [(0.8, 0.1, -0.7)], both=True),
}


def main():
    text = RIG.read_text()
    for family, body in MOTIONS.items():
        name = "unique_" + family
        line = '"%s": %s,\n' % (name, body)
        if '\n"%s":' % name in text:
            text = re.sub(r'\n"%s": [^\n]*\n' % name, "\n" + line, text, count=1)
        else:
            i = text.index("\nmotions = {\n") + len("\nmotions = {\n")
            text = text[:i] + line + text[i:]
        key = '&"%s_unique":' % family
        text, n = re.subn(r'%s "[^"]*"' % re.escape(key), '%s "%s"' % (key, name), text)
        assert n == 1, family
    RIG.write_text(text)


if __name__ == "__main__":
    main()
