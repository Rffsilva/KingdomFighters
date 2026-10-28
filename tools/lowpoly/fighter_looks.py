"""The faces of the 24 named race Fighters (docs/design/races.md, Race Fighters):
each wears its race's head with something of its own on it (a scar, an eyepatch,
goggles, war paint, gold on the tusks, a circlet, ...) and a hair piece of its own
(a braid, a crest, a mohawk, a headband, a halo of horns, ...). The head is
art/human/<race>/head_<n>_<dir>.png and the hair hair_<n>_<dir>.png, n being the
Fighter's place (1 to 4) in its race's roster (RaceFighterData.face / hair); the
race's plain head and hair stay head_0 / hair_0. Skin, eye, hair and mark colors
are tinted in the game (RaceFighterData), the rest here is fixed color.
"""
import math

import human as H
from human import HEAD_Z, hz, on_skull
from mesh import Mesh, box, cone, sphere, tube

GOLD = "#d9a93a"
STEEL = "#8d939c"
LEATHER = "#5a3c28"
CLOTH = "#a43a32"
BONE = "#e6dcc4"
SCAR = "#8a3a3a"
SOOT = "#2b2425"
ICE = "#9fd8ee"
FIRE = "#ff7a22"
FIRE_HOT = "#ffc24a"
MOSS = "#5f8c3a"
CAP = "#b8302a"


def _out(piece, angle, push):
    a = math.radians(angle)
    return piece.move(push * math.sin(a), push * math.cos(a), 0)


def _band(dz, out, r, color, back=True):
    """A band round the head at height `dz`, as a tube along the skull."""
    pts = []
    for k in range(0, 21):
        ang = -180 + k * 18
        pts.append(on_skull(ang, hz(dz), out))
    return tube(pts, [r] * len(pts), 4, color)


# --- Things on the face (added to the head) ---

def scar(side=1, dz=0.0, color=SCAR):
    """A slash down the cheek."""
    m = box((0, 0, 0), (0.9, 0.6, 7.0), color).rot("y", side * 25)
    return _out(m.move(*on_skull(side * 24, hz(dz - 1.0), 0.45)).rot("z", 0), side * 24, 0.2)


def brow_scar(side=1, color=SCAR):
    m = box((0, 0, 0), (0.9, 0.6, 6.0), color).rot("y", side * -20)
    return _out(m.move(*on_skull(side * 26, hz(2.2), 0.5)), side * 26, 0.2)


def eyepatch(side=1):
    ang = side * 27
    patch = box((0, 0, 0), (5.2, 0.9, 4.8), SOOT).rot("z", -ang)
    m = _out(patch.move(*on_skull(ang, hz(0.2), 0.7)), ang, 0.3)
    return m + _band(1.2, 0.5, 0.55, SOOT)


def goggles(lens=ICE):
    m = Mesh()
    for side in (-1, 1):
        ang = side * 24
        rim = sphere(on_skull(ang, hz(0.6), 0.9), (3.1, 1.2, 3.1), 6, 3, LEATHER)
        glass = sphere(on_skull(ang, hz(0.6), 1.5), (2.2, 0.8, 2.2), 6, 3, lens, glow=True)
        m += _out(rim, ang, 0.3) + _out(glass, ang, 0.4)
    m += box(on_skull(0, hz(0.6), 1.0), (2.4, 0.9, 0.9), LEATHER)
    return m + _band(0.6, 0.9, 0.7, LEATHER)


def monocle(side=1, color=GOLD):
    ang = side * 26
    ring = sphere(on_skull(ang, hz(0.4), 1.0), (3.2, 0.7, 3.2), 8, 3, color)
    lens = sphere(on_skull(ang, hz(0.4), 1.3), (2.4, 0.6, 2.4), 6, 3, ICE, glow=True)
    chain = tube([on_skull(ang, hz(-1.8), 0.9), on_skull(side * 55, hz(-4.4), 0.9), on_skull(side * 85, hz(-6.0), 0.3)],
                 [0.3, 0.3, 0.3], 3, color)
    return _out(ring + lens, ang, 0.2) + chain


def spectacles():
    m = Mesh()
    for side in (-1, 1):
        ang = side * 24
        m += _out(sphere(on_skull(ang, hz(0.4), 1.0), (3.0, 0.6, 3.0), 8, 3, STEEL)
                  + sphere(on_skull(ang, hz(0.4), 1.2), (2.3, 0.5, 2.3), 6, 3, ICE, glow=True), ang, 0.2)
    m += box(on_skull(0, hz(0.5), 1.0), (2.0, 0.6, 0.6), STEEL)
    return m


def earrings(count=2, color=GOLD):
    m = Mesh()
    for side in (-1, 1):
        for k in range(count):
            m += sphere(on_skull(side * 92, hz(-1.0 - 1.5 * k), 1.2), (0.9, 0.9, 0.9), 4, 2, color)
    return m


def war_paint(color=H.MARK, stripes=3):
    """Stripes across the cheeks and the nose, in the Fighter's mark color."""
    m = Mesh()
    for side in (-1, 1):
        for k in range(stripes):
            s = box((0, 0, 0), (5.2, 0.5, 0.9), color).rot("y", side * -8)
            m += _out(s.move(*on_skull(side * 22, hz(-1.4 - k * 1.6), 0.5)), side * 22, 0.2)
    return m


def forehead_mark(color=H.MARK, glow=False):
    """A vertical slash and a dot on the brow."""
    m = box(on_skull(0, hz(5.2), 0.5), (0.8, 0.5, 4.6), color, glow=glow)
    m += box(on_skull(0, hz(8.0), 0.5), (0.8, 0.5, 0.8), color, glow=glow)
    return m


def gem(color=ICE):
    return sphere(on_skull(0, hz(5.6), 0.8), (1.5, 0.8, 1.9), 5, 3, color, glow=True)


def gold_caps():
    """Gold capped tusks and a gold tooth."""
    m = Mesh()
    for side in (-1, 1):
        b = on_skull(side * 12, hz(-8.4), 1.0)
        m += cone((b[0], b[1], b[2] + 3.0), (b[0], b[1] + 0.1, b[2] + 5.4), 1.3, 4, GOLD)
    return m


def beard(color=BONE, length=14.0):
    """A long beard that hangs from the chin."""
    b = on_skull(0, hz(-9.6), 0.6)
    return tube([(0, b[1] - 0.5, b[2] + 2.0), (0, b[1] + 1.8, b[2] - 3.0), (0, b[1] + 1.6, b[2] - length)],
                [3.8, 3.0, 0.4], 5, color)


def stubble_scars():
    return scar(1, 0.0) + scar(-1, -1.0, SOOT)


def circlet(color=GOLD, points=0):
    m = _band(5.4, 0.9, 0.8, color)
    for k in range(points):
        ang = -60 + k * (120 / max(points - 1, 1))
        b = on_skull(ang, hz(5.4), 0.9)
        m += cone(b, (b[0], b[1], b[2] + 3.4), 0.9, 4, color)
    return m


def hood_wrap(color=CLOTH):
    return _band(3.6, 1.1, 1.0, color) + _band(2.6, 1.0, 1.0, color)


# --- Hair pieces ---

def _spike(ang, dz, length, r, lean=(0.0, 0.0), color=H.HAIR, out=0.3):
    b = on_skull(ang, hz(dz), out)
    return cone(b, (b[0] + lean[0], b[1] + lean[1], b[2] + length), r, 4, color, phase=0.5)


def mohawk(color=H.HAIR, length=7.0, n=6):
    m = Mesh()
    for k in range(n):
        ang = 180 if k >= n // 2 else 0
        dz = 9.4 - (k - n / 2) * 0.1
        z = 10.8 - k * (3.4 / n)
        b = on_skull(0, hz(10.6), 0.2)
        y = b[1] - 6.4 + k * 2.6
        m += cone((0, y, hz(10.6)), (0, y - 1.2, hz(10.6) + length - abs(k - n / 2) * 0.5), 1.7, 4, color, phase=0.5)
    return m


def braid(color=H.HAIR, length=22.0, side=0, bead=GOLD):
    """A braid down the back (side 0), or over one shoulder."""
    b = on_skull(180, hz(9.0), 0.2)
    x = side * 5.0
    pts = [(x * 0.5, b[1] + 0.4, hz(9.4)), (x, b[1] - 2.8, hz(3.0)), (x * 1.2, b[1] - 3.8, hz(-4.0)),
           (x * 1.3, b[1] - 3.2, hz(-4.0) - length * 0.5), (x * 1.3, b[1] - 2.6, hz(-4.0) - length)]
    m = tube(pts, [3.2, 2.6, 2.4, 2.0, 0.8], 5, color)
    m += sphere(pts[-1], (1.6, 1.6, 1.6), 4, 2, bead)
    return m + _crown(color, 0.8)


def _crown(color, thick=1.0, to=9.8):
    """A cap of hair on the skull's top, to hold a piece on."""
    m = Mesh()
    for ang in (0, 60, -60, 120, -120, 180):
        b = on_skull(ang, hz(to), 0.1)
        m += sphere(b, (3.2 * thick, 3.2 * thick, 1.5 * thick), 5, 2, color)
    return m


def long_hair(color=H.HAIR, length=16.0, wild=0.0):
    """Hair falling down the back and the sides."""
    m = _crown(color, 1.2)
    for ang in (150, 180, -150, 120, -120):
        b = on_skull(ang, hz(8.0), 0.2)
        a = math.radians(ang)
        drift = wild * math.sin(a)
        m += tube([b, (b[0] * 1.1 + drift, b[1] * 1.1 - 1.2, hz(1.0)), (b[0] * 1.15 + drift * 2, b[1] * 1.1 - 2.4, hz(-2.0) - length)],
                  [2.2, 2.4, 0.5], 4, color)
    return m


def wild_tufts(color=H.HAIR, length=9.0, n=14, seed=3):
    """Hair sticking out every which way."""
    m = Mesh()
    for k in range(n):
        ang = -180 + k * (360 / n)
        dz = 7.4 + (k * 7) % 4
        a = math.radians(ang)
        b = on_skull(ang, hz(dz), 0.2)
        ln = length * (0.7 + 0.6 * ((k * 5 + seed) % 7) / 7)
        m += cone(b, (b[0] + math.sin(a) * ln * 0.55, b[1] + math.cos(a) * ln * 0.55, b[2] + ln * 0.75), 1.8, 4, color, phase=0.5)
    return m


def topknot(color=H.HAIR, band=CAP):
    b = on_skull(180, hz(10.0), 0.2)
    m = tube([(0, b[1] + 1.2, hz(10.4)), (0, b[1] - 0.4, hz(15.2)), (0, b[1] - 3.2, hz(16.4)), (0, b[1] - 5.6, hz(13.4))],
             [2.6, 2.4, 2.0, 0.6], 5, color)
    return m + _band(8.8, 0.3, 0.6, band) + _crown(color, 0.9)


def flame_crest(height=12.0):
    """A crest of flames, glowing, from the brow to the nape."""
    m = Mesh()
    for k in range(7):
        y = 6.0 - k * 2.0
        h = height - abs(k - 3) * 1.6
        c = FIRE_HOT if k % 2 else FIRE
        m += cone((0, y, hz(10.2) - abs(k - 3) * 0.5), (0, y - 1.6, hz(10.2) + h), 2.4, 4, c, phase=0.5)
    return m


def spine_crest(color, height=8.0, n=6, glow=False):
    m = Mesh()
    for k in range(n):
        y = 5.0 - k * 2.2
        h = height - abs(k - n / 2 + 0.5) * 1.0
        m += cone((0, y, hz(10.0) - abs(k - n / 2) * 0.3), (0, y - 2.0, hz(10.0) + h), 1.8, 4, color, phase=0.5)
    return m


def horns(color="#2c2326", spread=52, length=14.0, curl=4.0, hook=0.0):
    """A pair of horns swept back from the temples."""
    m = Mesh()
    for side in (-1, 1):
        b = on_skull(side * spread, hz(8.0), 0.4)
        mid = (b[0] + side * (curl + 1.0), b[1] - 3.0, b[2] + length * 0.55)
        tip = (b[0] + side * (curl + 2.0 + hook), b[1] - 7.0, b[2] + length)
        m += tube([b, mid, tip], [2.8, 2.0, 0.0], 5, color)
    return m


def one_horn(color="#2c2326", side=1, length=13.0, broken=False):
    b = on_skull(side * 52, hz(8.0), 0.4)
    top = (b[0] + side * 4.0, b[1] - 5.0, b[2] + length * (0.45 if broken else 1.0))
    return tube([b, (b[0] + side * 2.5, b[1] - 2.2, b[2] + length * 0.4), top], [2.8, 2.2, 1.8 if broken else 0.0], 5, color)


def antlers(color=BONE):
    """Bone antlers, branching up from the temples."""
    m = Mesh()
    for side in (-1, 1):
        b = on_skull(side * 48, hz(8.0), 0.4)
        stem = (b[0] + side * 3.0, b[1] - 2.0, b[2] + 12.0)
        m += tube([b, (b[0] + side * 1.6, b[1] - 1.0, b[2] + 6.0), stem], [2.0, 1.6, 0.9], 4, color)
        for t in (0.4, 0.75):
            p = tuple(b[i] + (stem[i] - b[i]) * t for i in range(3))
            m += cone(p, (p[0] + side * 4.0, p[1] - 0.8, p[2] + 5.0), 1.2, 4, color)
        m += cone(stem, (stem[0] + side * 1.0, stem[1] - 1.0, stem[2] + 4.0), 1.0, 4, color)
    return m


def mushrooms():
    m = Mesh()
    for ang, dz, s in ((0, 10.2, 1.0), (60, 9.0, 0.7), (-70, 9.0, 0.8), (180, 10.2, 0.9)):
        b = on_skull(ang, hz(dz), 0.2)
        m += tube([b, (b[0], b[1], b[2] + 2.6 * s)], [1.1 * s, 0.9 * s], 4, BONE)
        m += sphere((b[0], b[1], b[2] + 3.0 * s), (3.0 * s, 3.0 * s, 1.8 * s), 6, 3, CAP)
        m += sphere((b[0] + 0.4, b[1] + 0.4, b[2] + 4.2 * s), (0.7 * s, 0.7 * s, 0.4 * s), 4, 2, BONE)
    return m


def moss_tuft(color=MOSS):
    return sphere(on_skull(180, hz(8.5), 0.8), (5.6, 4.0, 3.4), 5, 3, color) + sphere(on_skull(0, hz(10.5), 0.4), (4.4, 3.0, 2.0), 5, 3, color)


def headband(color=CLOTH, tails=True):
    m = _band(3.2, 1.0, 1.1, color)
    if tails:
        b = on_skull(180, hz(3.2), 1.0)
        for side in (-1, 1):
            m += tube([b, (b[0] + side * 2.0, b[1] - 3.0, b[2] - 5.0), (b[0] + side * 3.4, b[1] - 3.4, b[2] - 11.0)],
                      [1.2, 1.2, 0.4], 4, color)
    return m


def cap(color=H.HAIR, flat=False):
    """A flat scholar's cap."""
    m = sphere(on_skull(0, hz(10.4), 0.8), (7.4, 7.4, 1.4), 8, 3, color)
    return m + sphere(on_skull(0, hz(11.6), 0.8), (5.2, 5.2, 1.2), 8, 3, color)


def veil(color="#6d6f78"):
    """A hood and veil that frame the skull, hanging down the sides and back."""
    m = Mesh()
    for ang in (90, -90, 130, -130, 180):
        b = on_skull(ang, hz(8.0), 1.4)
        m += tube([b, (b[0] * 1.1, b[1] * 1.05 - 0.4, hz(1.0)), (b[0] * 1.15, b[1] * 1.05 - 0.8, hz(-6.0))], [2.8, 3.0, 1.6], 4, color)
    return m + _band(5.2, 1.6, 1.6, color)


def halo(color=GOLD):
    """A halo of short golden rays round the head."""
    m = Mesh()
    for k in range(9):
        ang = -90 + k * 22.5
        b = on_skull(ang + 180 if False else ang, hz(8.4), 0.6)
        m += cone(b, (b[0] * 1.5, b[1] * 1.4 - 1.0, b[2] + 8.0), 1.4, 4, color)
    return m


def slick(color=H.HAIR):
    """Hair slicked back."""
    m = _crown(color, 1.5, 9.4)
    b = on_skull(180, hz(7.0), 0.3)
    return m + tube([b, (0, b[1] - 2.6, hz(1.0)), (0, b[1] - 3.6, hz(-4.0))], [3.4, 2.6, 0.8], 5, color)


def ice_crest():
    return spine_crest(ICE, 10.0, 6, True)


# --- The roster (id: (race, head pieces, hair piece)) ---

def _plain():
    return Mesh()


LOOKS = {
    # Goblins
    "nix_knifewhisper": (lambda: scar(1) + earrings(3), lambda: braid(length=18.0, side=0)),
    "brindle_longshot": (lambda: goggles(), lambda: headband(CLOTH)),
    "mizzle_sparkfinger": (lambda: earrings(2) + gem(FIRE_HOT), lambda: wild_tufts(length=11.0, n=14)),
    "grubnok_pitbrawler": (lambda: gold_caps() + brow_scar(-1), lambda: mohawk(length=6.0, n=5)),
    # Skeletons
    "sir_vael_hollowheart": (lambda: circlet(STEEL, 5) + brow_scar(1), lambda: None),
    "sister_mourn": (lambda: Mesh(), lambda: veil()),
    "archivist_ossian": (lambda: spectacles() + beard(BONE, 12.0), lambda: cap(SOOT)),
    "wen_dusthand": (lambda: forehead_mark(SOOT), lambda: topknot(BONE, CLOTH)),
    # Orcs
    "rukka_skullsplitter": (lambda: war_paint(H.MARK, 3), lambda: braid(length=14.0, side=0) + mohawk(length=4.0, n=4)),
    "dagmar_redsand": (lambda: eyepatch(1) + scar(-1), lambda: None),
    "gorlag_barkspeaker": (lambda: forehead_mark(H.MARK) + earrings(1, BONE), lambda: antlers() + long_hair(length=10.0)),
    "taz_ironfist": (lambda: forehead_mark(H.MARK) + gold_caps(), lambda: topknot(H.HAIR, STEEL)),
    # Trolls
    "boulderhand_tuk": (lambda: brow_scar(1) + brow_scar(-1), lambda: moss_tuft()),
    "mossmother_gurl": (lambda: war_paint(H.MARK, 2), lambda: mushrooms() + long_hair(length=14.0, wild=1.5)),
    "old_knobb": (lambda: spectacles() + beard(BONE, 16.0), lambda: wild_tufts(BONE, 6.0, 7)),
    "brom_ridgehunter": (lambda: scar(-1) + earrings(2, STEEL), lambda: headband(LEATHER)),
    # Demons
    "zelthara_cindermind": (lambda: circlet(GOLD, 3), lambda: flame_crest() + horns(length=11.0)),
    "vex_silkblade": (lambda: scar(1, 0.8, SOOT), lambda: one_horn(side=-1, broken=True) + long_hair(length=18.0, wild=-1.0)),
    "karzul_oathbreaker": (lambda: brow_scar(1) + scar(-1), lambda: horns(spread=60, length=17.0, curl=6.0, hook=2.0)),
    "mammon_ledgerhorn": (lambda: monocle(1) + earrings(3), lambda: slick() + horns("#d9a93a", length=9.0)),
    # Dragonkin
    "syrah_windtalon": (lambda: goggles(), lambda: spine_crest(CAP, 6.0, 5)),
    "drakkon_scalewarden": (lambda: scar(1) + brow_scar(-1), lambda: one_horn(side=1) + one_horn(side=-1, broken=True)),
    "sunjael_dawnscale": (lambda: gem(GOLD) + circlet(GOLD, 0), lambda: halo()),
    "ilvane_frostbrand": (lambda: gem(ICE), lambda: ice_crest() + horns(ICE, length=10.0)),
}


RACES = ["goblin", "skeleton", "orc", "troll", "demon", "dragonkin"]


def roster():
    """[(fid, race, n)]: the Fighters in roster order, n their place (1 to 4) in the race."""
    ids = list(LOOKS)
    return [(fid, RACES[k // 4], k % 4 + 1) for k, fid in enumerate(ids)]


def build(fid):
    """(extra pieces for the head, hair mesh or None) of a Fighter."""
    head, hair = LOOKS[fid]
    return head(), hair()
