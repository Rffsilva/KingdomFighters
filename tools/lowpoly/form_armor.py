"""The transformations' own looks (to-do sweep 2026-11-12, "Step 5 follow-ups"): each of the ten forms (a 3-bar
Super whose buff swaps the moves, BuffData.form_moves) puts a crown of its own on the fighter's head while it lasts,
in place of the helm, instead of only tinting the body. One head piece per form keeps it inside the art budget
(art/ was at 157 of 160 MB): the body keeps its gear, a faint tint of the form's colors and the ring of light.

  jotun_wrath            Barbarian: a frost giant's crown of jagged ice shards and two great curled horns
  archon                 Wizard: a crystal diadem under a floating ring of glowing runes
  wild_hunt              Ranger: a stag's skull hood with tall antlers
  avatar_of_light        Cleric: a radiant halo of rays over a white veil
  umbral_ascension       Assassin: a shadow cowl with two burning eye slits and smoke horns
  sun_champion           Crusader: a gold helm crowned with a blazing sun disc
  primal_ascension       Druid: a bark mask with branching antlers in leaf
  champion_of_the_sands  Gladiator: a gold crested galea with a laurel wreath
  thousand_palms         Monk: a floating ring of praying hands and prayer beads
  living_grimoire        Scholar: a crown of floating open pages round a glowing glyph

Drawn by CharacterPainter while the form's buff is on (`form_crown`, data/form_gear/<form>_crown.tres written by
tools/gen_npc_gear.py). View only. armor.py merges SETS and WIDE from here.
"""
import math

from grave_boss_armor import *  # noqa: F401,F403 (the helpers, shapes, colors and the human's measures)
from grave_boss_armor import at_skull, glowing, head_band

ICE = "#bfe8f4"
ICE_DARK = "#6fb0cc"
HORN_F = "#d8ccb0"
HORN_FD = "#8a7a60"
ARCANE = "#9a7cff"
ARCANE_DARK = "#4a3a8a"
CRYSTAL = "#d6c8ff"
BONE_F = "#efe6cc"
BONE_FD = "#b0a48a"
ANTLER = "#8a6a4a"
LIGHT_F = "#fff4c0"
GOLD_F = "#f0c040"
GOLD_FD = "#a07a20"
WHITE_F = "#f4f0e6"
SHADOW = "#1c1428"
SHADOW_MID = "#3a2a4a"
VIOLET_GLOW = "#c060ff"
SUN = "#ffb030"
BARK = "#5a4028"
LEAF = "#5ea040"
LEAF_DARK = "#3a6a2a"
LAUREL = "#8ab040"
RED_F = "#b0302a"
SKIN_F = "#e0b080"
BEAD = "#6a3a20"
PAGE = "#f2e8cc"
INK_F = "#3a2a1a"
SOOT = "#2c2628"


def _ring_pts(cx, cy, z, r, n, rz=0.0):
    return [(cx + r * math.cos(2 * math.pi * k / n), cy + r * math.sin(2 * math.pi * k / n) * 0.9,
             z + rz * math.sin(2 * math.pi * k / n)) for k in range(n + 1)]


def _horn(side, base, color, tip_color, length=1.0):
    x, y, z = base
    pts = [(x, y, z), (x + side * 5.0 * length, y - 1.0, z + 3.0 * length), (x + side * 8.0 * length, y - 2.0, z + 8.0 * length),
           (x + side * 6.0 * length, y - 1.0, z + 12.0 * length)]
    m = tube(pts[:3], [2.4, 1.9, 1.3], 5, color)
    m += tube(pts[2:], [1.3, 0.3], 4, tip_color)
    return m


def jotun_wrath_crown():
    m = Mesh()
    m += helm_shell(1.0, hz(1.6), ICE_DARK, top_extra=0.4)
    m += head_band(2.0, 4.6, 2.0, ICE_DARK)
    for k, a in enumerate(range(-80, 81, 32)):
        base = at_skull(a, 4.6, 2.0)
        h = 6.0 if k % 2 == 0 else 4.0
        m += cone(base, (base[0] * 1.08, base[1], base[2] + h + (2.0 if a == 0 else 0.0)), 1.8, 4, ICE)
    for side in (-1, 1):
        m += _horn(side, at_skull(side * 90, 3.0, 1.0), HORN_F, HORN_FD, 1.0)
    m += glowing(sphere(at_skull(0, 3.4, 2.6), (1.4, 0.6, 1.4), 5, 3, ICE))
    return m


def archon_crown():
    m = Mesh()
    m += helm_shell(1.0, hz(1.6), ARCANE_DARK, top_extra=0.4)
    m += head_band(2.4, 4.0, 1.6, ARCANE_DARK)
    gem = at_skull(0, 3.2, 2.4)
    m += glowing(cone((gem[0], gem[1], gem[2] - 1.6), (gem[0], gem[1], gem[2] + 4.0), 1.6, 4, CRYSTAL))
    # A ring of runes floating over the head, tilted toward the camera.
    z = hz(14.0)
    pts = _ring_pts(0, -0.4, z, 11.0, 18, 1.2)
    m += glowing(tube(pts, [1.1] * len(pts), 4, ARCANE))
    for k in range(6):
        a = 2 * math.pi * k / 6
        m += glowing(box((11.0 * math.cos(a), -0.4 + 9.9 * math.sin(a), z + 1.2 * math.sin(a)), (1.8, 1.8, 2.4), CRYSTAL))
    return m


def wild_hunt_crown():
    m = Mesh()
    m += helm_shell(1.6, hz(1.0), BONE_F, top_extra=0.6)
    m += head_band(1.0, 2.6, 2.0, BONE_FD)
    # The stag's snout over the brow, eye holes dark.
    m += box(at_skull(0, 3.0, 3.6), (4.0, 4.0, 2.4), BONE_F)
    for side in (-1, 1):
        m += sphere(at_skull(side * 22, 4.0, 2.2), (1.0, 0.6, 1.0), 4, 2, SOOT)
        root = at_skull(side * 40, 8.0, 0.6)
        tip = (root[0] + side * 8.0, root[1] - 2.0, root[2] + 12.0)
        m += tube([root, (root[0] + side * 4.0, root[1] - 1.0, root[2] + 6.0), tip], [1.4, 1.1, 0.5], 4, ANTLER)
        m += tube([(root[0] + side * 3.6, root[1] - 1.0, root[2] + 5.0), (root[0] + side * 1.0, root[1] - 1.6, root[2] + 11.0)],
                  [0.9, 0.4], 3, ANTLER)
        m += tube([(root[0] + side * 6.0, root[1] - 1.6, root[2] + 9.0), (root[0] + side * 11.0, root[1] - 2.0, root[2] + 11.0)],
                  [0.8, 0.3], 3, ANTLER)
    return m


def avatar_of_light_crown():
    m = Mesh()
    m += helm_shell(1.2, hz(-1.0), WHITE_F, top_extra=0.6)
    m += head_band(2.0, 3.4, 1.6, GOLD_F)
    # A halo behind the head with short rays.
    # A halo standing over and behind the head, with rays, seen from every side.
    c = (0.0, -5.0, hz(12.0))
    pts = [(c[0] + 12.0 * math.cos(2 * math.pi * k / 24), c[1], c[2] + 12.0 * math.sin(2 * math.pi * k / 24)) for k in range(25)]
    m += glowing(tube(pts, [1.8] * len(pts), 4, LIGHT_F))
    for k in range(10):
        a = 2 * math.pi * k / 10 + 0.3
        if math.sin(a) < -0.5:
            continue
        p0 = (c[0] + 13.0 * math.cos(a), c[1], c[2] + 13.0 * math.sin(a))
        p1 = (c[0] + 18.0 * math.cos(a), c[1], c[2] + 18.0 * math.sin(a))
        m += glowing(cone(p0, p1, 1.6, 3, GOLD_F))
    return m


def umbral_ascension_crown():
    m = Mesh()
    m += helm_shell(2.2, hz(-3.0), SHADOW, top_extra=1.4)
    m += cone(at_skull(180, 3.0, 2.0), (0, -9.0, hz(6.0)), 2.6, 5, SHADOW)
    m += head_band(-0.6, 2.4, 2.6, SHADOW_MID)
    for side in (-1, 1):
        m += glowing(box(at_skull(side * 20, 1.0, 2.8), (3.2, 0.6, 0.9), VIOLET_GLOW))
        base = at_skull(side * 60, 8.0, 1.6)
        m += tube([base, (base[0] + side * 3.0, base[1] - 2.0, base[2] + 5.0), (base[0] + side * 1.0, base[1] - 3.0, base[2] + 11.0)],
                  [1.8, 1.2, 0.3], 4, SHADOW_MID)
    return m


def sun_champion_crown():
    m = Mesh()
    m += helm_shell(1.6, hz(0.0), GOLD_FD, top_extra=0.4)
    m += head_band(0.0, 2.6, 2.0, GOLD_F)
    m += box(at_skull(0, 1.6, 3.0), (1.6, 1.0, 6.0), GOLD_FD)
    c = (0.0, -1.0, hz(15.0))
    m += glowing(sphere(c, (4.6, 1.6, 4.6), 10, 4, SUN))
    for k in range(10):
        a = 2 * math.pi * k / 10
        p0 = (c[0] + 4.6 * math.cos(a), c[1], c[2] + 4.6 * math.sin(a))
        p1 = (c[0] + 8.5 * math.cos(a), c[1], c[2] + 8.5 * math.sin(a))
        m += glowing(cone(p0, p1, 1.4, 3, GOLD_F))
    return m


def primal_ascension_crown():
    m = Mesh()
    m += helm_shell(1.2, hz(1.0), LEAF_DARK, top_extra=0.6)
    m += head_band(0.0, 3.6, 2.2, BARK)
    m += box(at_skull(0, 1.6, 2.8), (9.0, 1.6, 6.0), BARK)
    for side in (-1, 1):
        m += glowing(sphere(at_skull(side * 18, 1.8, 3.8), (1.0, 0.5, 0.8), 4, 2, LEAF))
        root = at_skull(side * 50, 5.0, 1.0)
        mid = (root[0] + side * 5.0, root[1] - 1.0, root[2] + 7.0)
        tip = (root[0] + side * 3.0, root[1] - 2.0, root[2] + 14.0)
        m += tube([root, mid, tip], [1.6, 1.2, 0.5], 4, BARK)
        m += tube([mid, (mid[0] + side * 5.0, mid[1], mid[2] + 4.0)], [1.0, 0.4], 3, BARK)
        for p in (tip, (mid[0] + side * 5.0, mid[1], mid[2] + 4.0), mid):
            m += sphere(p, (2.2, 1.6, 1.6), 5, 3, LEAF if p is not mid else LEAF_DARK)
    return m


def champion_of_the_sands_crown():
    m = Mesh()
    m += helm_shell(1.6, hz(-1.0), GOLD_F, top_extra=0.6)
    for side in (-1, 1):
        m += box(at_skull(side * 70, -2.0, 1.4), (1.6, 4.0, 7.0), GOLD_FD)
    # A tall red crest from brow to nape and a laurel wreath round the brow.
    pts = [at_skull(0, 6.0, 2.0), (0, 0.0, hz(15.0)), (0, -6.0, hz(14.0)), at_skull(180, 6.0, 2.0)]
    m += tube(pts, [1.6, 2.6, 2.6, 1.4], 5, RED_F)
    for a in range(-90, 91, 30):
        p = at_skull(a, 3.4, 2.4)
        m += sphere(p, (1.8, 1.2, 1.0), 4, 2, LAUREL)
    return m


def thousand_palms_crown():
    m = Mesh()
    m += head_band(2.6, 4.0, 1.4, RED_F)
    # A wheel of praying hands floating behind the head, beads strung between them, the bald monk's head bare.
    c = (0.0, -6.0, hz(9.0))
    pts = [(c[0] + 14.0 * math.cos(2 * math.pi * k / 24), c[1], c[2] + 14.0 * math.sin(2 * math.pi * k / 24)) for k in range(25)]
    m += tube(pts, [1.0] * len(pts), 4, BEAD)
    for k in range(8):
        a = 2 * math.pi * k / 8
        p = (c[0] + 14.0 * math.cos(a), c[1], c[2] + 14.0 * math.sin(a))
        if k % 2 == 0:
            m += glowing(box(p, (3.6, 1.6, 6.0), SKIN_F))
            m += box((p[0], p[1] + 0.6, p[2] - 3.6), (4.0, 1.8, 1.4), GOLD_F)
        else:
            m += sphere(p, (2.4, 2.4, 2.4), 6, 3, GOLD_F)
    return m


def living_grimoire_crown():
    m = Mesh()
    m += helm_shell(1.2, hz(-1.0), INK_F, top_extra=0.8)
    m += head_band(2.2, 3.8, 1.6, INK_F)
    m += glowing(box(at_skull(0, 3.0, 2.0), (2.4, 0.6, 2.4), GOLD_F))
    z = hz(9.0)
    for k in range(7):
        a = 2 * math.pi * k / 7 + 0.3
        c = (14.0 * math.cos(a), -0.4 + 12.0 * math.sin(a), z + 2.0 * math.sin(3 * a))
        m += box(c, (7.0, 0.6, 8.0), PAGE)
        m += box((c[0], c[1] + (0.4 if math.sin(a) > 0 else -0.4), c[2]), (3.0, 0.4, 0.5), INK_F)
    m += glowing(sphere((0, -0.4, hz(16.0)), (1.8, 1.8, 1.8), 6, 3, GOLD_F))
    return m


FORMS = ["jotun_wrath", "archon", "wild_hunt", "avatar_of_light", "umbral_ascension", "sun_champion",
         "primal_ascension", "champion_of_the_sands", "thousand_palms", "living_grimoire"]
SETS = {f"form_{f}": {"helm": (f"form_{f}_crown", globals()[f"{f}_crown"])} for f in FORMS}
# Every crown hides the hair: the form's cap or hood covers it, and the Monk's form shows the bare head.
HIDE_HAIR = [f"form_{f}_crown" for f in FORMS]
# Crowns that reach past the head's canvas (halos, antlers, rings): (extra width, extra height) in px.
WIDE = {f"form_{f}_crown": (36, 36) for f in FORMS}
