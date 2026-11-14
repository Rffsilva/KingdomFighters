"""The boss uniques' own armor (docs/design/boss-uniques.md; to-do "Own art for the uniques", 2026-11-12): until now a
unique was a copy of an archetype's piece and looked like it, icon and sprite. Each now has a model of its own on the
humans' sprite contract, made the same way for all of them so they stay one family:

  * the shape of the archetype's piece it was built on (data/uniques/<id>.tres names it), so it still reads as its slot
    and its archetype at icon size and on the fighter;
  * re-toned into its boss's material (`retone`: the piece's colors, darkest to lightest, laid onto the boss's own ramp,
    taken from the boss's armor in tools/lowpoly/*boss_armor.py), so the material says where it came from;
  * one bold mark of the boss, modeled here (Gruk's nails, Boom's lit fuse, the Bone King's ribs, Knell's bell...),
    kept plain: a single shape that holds its outline, never the boss's name drawn literally.

Skin, cloth and hair keys (human.TINTS) are never re-toned, so a sleeve that shows the arm still takes the fighter's
skin. armor.py merges SETS and HIDE_HAIR from here (the helms that cover the hair are in the rig's hair_hidden_by too);
`FAMILIES` names each dungeon's or land's uniques, a group of gen_lowpoly_art.py and gen_item_icons.py:

    python3 tools/gen_lowpoly_art.py uniques            # every unique piece (or uniques_<family>)
    python3 tools/gen_item_icons.py uniques             # their icons
"""
import math

import numpy as np

import human as H
from late_boss_armor import *  # noqa: F401,F403 (the helpers, shapes, colors and the human's measures)
from late_boss_armor import at_skull, bone_horn, glowing, head_band, rib_arc, spike_ring, torso_ring
from boss_armor import bomb, strip
from mesh import rgb

# Colors never re-toned: the fighter's skin, cloth, hair and eyes keys (the game tints them).
_KEEP = {c.lower() for _, keys in H.TINTS for c in keys}


def _lum(c):
    return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]


def retone(m, ramp, glow=None, drop=()):
    """`m` with every color laid onto `ramp` (hex colors, darkest first) by its rank in lightness among the piece's
    colors, so the piece keeps its light and shade in the boss's material. Glowing triangles take `glow` (or keep
    theirs); the fighter's skin and cloth keys are left alone. `drop` names colors of the base piece to leave out
    (another archetype's own mark, like the druid's antlers)."""
    m = m.copy()
    keys = np.round(m.cols[:, :3]).astype(int)
    if drop:
        gone = np.zeros(len(keys), bool)
        for c in drop:
            gone |= np.all(np.abs(keys - np.array(rgb(c)[:3])) < 1, axis=1)
        m = Mesh(m.tris[~gone], m.cols[~gone], m.glow[~gone], m.hold[~gone])
        keys = keys[~gone]
    names = ["#%02x%02x%02x" % tuple(k) for k in keys]
    lit = sorted({n for n, g in zip(names, m.glow) if not g and n not in _KEEP}, key=lambda n: _lum(rgb(n)))
    rank = {n: (i / (len(lit) - 1) if len(lit) > 1 else 0.5) for i, n in enumerate(lit)}
    for i, (n, g) in enumerate(zip(names, m.glow)):
        if g:
            if glow:
                m.cols[i] = rgb(glow)
        elif n in rank:
            m.cols[i] = rgb(ramp[min(len(ramp) - 1, int(round(rank[n] * (len(ramp) - 1))))])
    return m


def _base(folder):
    """The model function of an archetype piece by its art folder (armor.SETS)."""
    import armor
    import tier_armor
    if folder.endswith("_legacy"):      # a look kept only for the uniques built on it (tier_armor.py)
        return getattr(tier_armor, folder)
    for slots in armor.SETS.values():
        for f, fn in slots.values():
            if f == folder:
                return fn
    raise KeyError(folder)


def reach(m, z, angle=0.0, band=2.0, spread=30.0, out=0.0):
    """The point of `m`'s outer surface at height `z`, `angle` degrees round from the front (+x to the left, like
    on_skull), `out` further: where a mark sits on a piece without sinking into it, whatever its base's bulk."""
    p = m.tris.reshape(-1, 3)
    near = np.abs(p[:, 2] - z) <= band
    ang = np.degrees(np.arctan2(p[:, 0], p[:, 1]))
    diff = np.abs((ang - angle + 180.0) % 360.0 - 180.0)
    sel = p[near & (diff <= spread)]
    r = float(np.max(np.hypot(sel[:, 0], sel[:, 1]))) if len(sel) else 10.0
    a = math.radians(angle)
    return ((r + out) * math.sin(a), (r + out) * math.cos(a), z)


def lit_(mesh):
    """`mesh` glowing (embers, ice, ghost light): unshaded."""
    return glowing(mesh)


def pants_of(frame, folder, ramp, per_leg=None, hips=None, glow=None):
    """A unique's pants: the base pants re-toned, plus marks per leg (`per_leg(side)` -> thigh, shin, foot meshes at
    rest, posed for the frame like the pants) and on the hips."""
    m = retone(_base(folder)(frame), ramp, glow)
    if per_leg or hips:
        m += legs_piece(frame, per_leg or (lambda side: (None, None, None)), hips)
    return m


def knee(side, z=KNEE_Z + 0.6, out=4.4):
    """The front of a leg at the knee (rest pose)."""
    return (side * HIP_X, out, z)


# =====================================================================
# The Crypt (goblins)
# =====================================================================

GRUK = ["#1b1a20", "#34343c", "#4a4a54", "#8e8e9c"]
NAIL = "#a8a8b4"
WAR_BANNER = "#9a1f26"


def crown_of_nails():
    """Gruk's crown: the gladiator's helm in black iron with a red war band, a ring of tall nails driven up through
    the brow, longer at the back."""
    m = retone(_base("pit_fighter_helm")(), GRUK)
    m += head_band(4.2, 6.4, 2.5, WAR_BANNER)
    for k in range(9):
        a = -150 + k * 37.5
        base = at_skull(a, 5.4, 2.4)
        out = (math.sin(math.radians(a)), math.cos(math.radians(a)))
        ln = 9.0 + 4.0 * (abs(a) / 150.0)
        tip = (base[0] + out[0] * 1.6, base[1] + out[1] * 1.6, base[2] + ln)
        m += tube([base, tip], [1.0, 0.85], 4, NAIL)
        m += cone(tip, (tip[0], tip[1], tip[2] + 2.2), 0.85, 4, NAIL)
        m += box((base[0], base[1], base[2] - 0.4), (2.6, 2.6, 1.0), GRUK[3])
    return m


BOOM = ["#26242a", "#3a2a22", "#5a3a22", "#8a5a34"]
BOOM_BRASS = "#d3a23a"


def helm_of_bombardment():
    """Boom's helm: the ranger's hood as scorched leather with a brass band, crowned by a black bomb with its fuse
    alight."""
    m = retone(_base("poacher_helm")(), BOOM)
    m += head_band(1.6, 3.0, 2.8, BOOM_BRASS)
    m += bomb((0, -1.0, SKULL_TOP + 5.5), 8.0, fuse=True, lit=True)
    return m


# =====================================================================
# The Graveyard (skeletons)
# =====================================================================

BONE_KING = ["#2f1848", "#4d2670", "#70452f", "#97742a"]
BONE = "#e9e1c9"
BONE_DARK = "#bdb292"


def ribcage_of_the_bone_king():
    """The Bone King's ribcage: the barbarian's mantle in royal violet and old gold, a cage of white ribs over the
    chest from a breastbone, the spine down the back."""
    m = retone(_base("fur_mantle")(), BONE_KING)
    m += tube([front(SHOULDER_Z - 1.0, 2.6), front(HIP_Z + 6.0, 2.6)], [1.4, 1.2], 5, BONE)
    for k, z in enumerate((46.0, 41.0, 36.0, 31.5)):
        m += rib_arc(z, 2.2, 1.25 - k * 0.08, BONE, span=78 - k * 6)
    for k in range(6):
        z = SHOULDER_Z - 2.0 - k * 4.0
        m += sphere(back(z, 2.2), (1.6, 1.2, 1.4), 5, 3, BONE if k % 2 else BONE_DARK)
    return m


LICH = ["#251a44", "#3c2a66", "#5f4a92", "#c4bc98"]
LICH_GLOW = "#7dffa0"


def gloves_of_the_grasping_dead():
    """The Lich's hands: the scholar's gloves in grave violet, a ghost-green rune band at the wrist, and long bone
    fingers grasping out and down past the fist."""
    m = retone(_base("inkbound_gloves")(), LICH)
    m += lit_(cuff(-12.0, 5.6, LICH_GLOW, 1.2, 0.4))
    for k, x in enumerate((-3.6, -1.2, 1.2, 3.6)):
        a = (x, 1.6, FIST_Z - 2.0)
        b = (x * 2.0, 3.4, FIST_Z - 6.6 + abs(x) * 0.4)
        m += bone_horn(a, b, 1.3, BONE, bend=(x * 0.3, 1.0, 0.8), n=4)
    return m


# =====================================================================
# The Warcamp (orcs)
# =====================================================================

GRASHA = ["#2a2a3a", "#3a2c20", "#5a4632", "#b9ab8c"]
GRASHA_GLOW = "#a070ff"


def bonecallers_skullmask():
    """Grasha's mask: the scholar's cowl in grave cloth, and over the face a big skull with violet light in its eyes
    and a broken jaw."""
    m = retone(_base("runescribe_cowl")(), GRASHA)
    face = at_skull(0, 0.5, 0.0)
    y = face[1] + 3.6
    m += sphere((0, y, face[2] + 1.6), (7.0, 2.6, 7.6), 8, 4, BONE)
    m += sphere((0, y + 0.6, face[2] - 5.4), (4.8, 1.8, 2.4), 6, 2, BONE_DARK)
    for side in (-1, 1):
        m += sphere((side * 2.8, y + 1.8, face[2] + 2.4), (2.2, 0.8, 2.0), 5, 2, "#2a2a3a")
        m += lit_(sphere((side * 2.8, y + 2.4, face[2] + 2.4), (1.2, 0.5, 1.1), 5, 2, GRASHA_GLOW))
    m += box((0, y + 2.4, face[2] - 1.6), (1.4, 0.6, 2.2), "#2a2a3a")
    return m


DUKAR = ["#15161c", "#1c3a68", "#3a4250", "#6a7484"]
RAM_IRON = "#c4ccda"
RAM_HORN = "#d3a23a"
TIMBER = "#6a4a2c"


def siegebreaker_greaves(frame):
    """Dukar's greaves: the templar's greaves in dark siege iron with blue straps, and on each knee a battering ram's
    head of bright iron, horns curled back."""
    def per_leg(side):
        k = knee(side, out=5.2)
        ram = box(k, (6.4, 5.4, 7.6), RAM_IRON, top_scale=(0.7, 0.8))
        ram += box((k[0], k[1] + 2.8, k[2] - 1.2), (4.0, 1.6, 4.6), "#5a6270")
        for s in (-1, 1):
            b = (k[0] + s * 2.6, k[1] + 0.6, k[2] + 3.0)
            ram += bone_horn(b, (b[0] + s * 1.6, b[1] + 2.2, b[2] - 4.6), 1.6, RAM_HORN, bend=(s * 2.2, 1.0, 1.6), n=4)
        return None, ram, None
    return pants_of(frame, "templar_greaves", DUKAR, per_leg)


# =====================================================================
# The Troll Caverns
# =====================================================================

MOGRASH = ["#3e3c38", "#5c5e5c", "#8a8c88", "#b4b6b0"]
CRYSTAL = "#7dffa0"


def stoneskin_slab():
    """Mogrash's slab: the cleric's vestments gone to stone, a single slab of rock over the chest split by green
    crystal that grows out at the shoulders."""
    base = _base("hierophant_chest")()
    m = retone(base, MOGRASH)
    c = reach(base, 40.0, 0, out=1.2)
    m += box(c, (18.0, 3.0, 16.0), MOGRASH[3], top_scale=(0.9, 0.8)).jitter(0.6, 3)
    m += box((c[0] - 2.0, c[1] + 1.4, c[2] + 2.0), (8.0, 1.0, 6.0), "#d4d6d0").jitter(0.4, 4)
    for x, z, h in ((-4.0, 42.0, 6.0), (-1.4, 44.0, 8.0), (1.6, 41.0, 5.0)):
        b = (x, c[1] + 1.4, z)
        m += lit_(cone(b, (b[0] + x * 0.3, b[1] + 2.0, b[2] + h), 1.6, 4, CRYSTAL))
    for side in (-1, 1):
        s = (side * 14.0, 0.0, SHOULDER_Z + 1.6)
        m += lit_(cone(s, (s[0] + side * 3.4, s[1] - 0.6, s[2] + 7.0), 2.0, 4, CRYSTAL))
    return m


MURKGUT = ["#2a2a18", "#3a3a22", "#5a5a34", "#8a8a52"]
BOG_GLOW = "#b8ff4a"


def bogrot_gauntlets():
    """Murkgut's gauntlets: the assassin's gloves in bog-sodden leather, swollen with glowing poison blisters all
    round the forearm and knuckles."""
    m = retone(_base("frostfang_gloves")(), MURKGUT)
    for x, y, z, r in ((-4.4, 2.0, -11.0, 1.8), (3.6, 3.0, -13.6, 2.2), (-1.0, 4.8, -16.0, 1.6), (2.0, 5.0, FIST_Z, 1.6),
                       (-3.0, 4.6, FIST_Z - 1.6, 1.3), (1.0, -5.0, -12.0, 1.9), (-2.4, -4.8, -17.0, 1.6),
                       (2.6, -4.4, FIST_Z + 0.6, 1.4)):
        m += lit_(sphere((x, y, z), (r, r * 0.8, r), 5, 3, BOG_GLOW))
    return m


FROSTGRIM = ["#3e6a98", "#5a98c0", "#aab8c8", "#e8eef4"]
ICE = "#bfeaff"


def bracers_of_the_ice_troll():
    """Frostgrim's bracers: the assassin's gloves frozen pale blue, a crown of ice shards jutting back from the
    forearm."""
    m = retone(_base("frostfang_gloves")(), FROSTGRIM)
    for k, (z, ln) in enumerate(((-9.0, 7.0), (-12.0, 9.0), (-15.0, 6.0))):
        for s in (-1, 1):
            b = (s * 3.8, -1.0, z)
            m += lit_(cone(b, (b[0] + s * 3.0, b[1] - ln * 0.7, b[2] + ln * 0.5), 1.6 - k * 0.2, 4, ICE))
    return m


# =====================================================================
# The Ember Forge (demons)
# =====================================================================

VEXARA = ["#1a1418", "#2a2630", "#4a4458", "#7a7490"]
VEX_GLOW = "#b25aff"


def ashen_step_boots(frame):
    """Vexara's boots: the wizard's leggings in ash and soot, a hem of violet blink sigils and, at each heel, a curl
    of ash."""
    base0 = _base("starweaver_pants")(0)
    hips = Mesh()
    for a in range(-150, 181, 30):
        p = reach(base0, KNEE_Z + 1.0, a, out=0.4)
        hips += lit_(box(p, (2.2, 2.2, 3.4), VEX_GLOW).rot("z", -a, about=p))

    def per_leg(side):
        ash = Mesh()
        for k in range(3):
            ash += sphere((side * 2.6 - side * k * 1.6, -4.4 - k * 2.2, -0.4 + k * 2.2), (3.0 - k * 0.6,) * 3, 5, 3,
                          "#8c8884" if k % 2 else "#5a5652")
        return None, None, ash
    return pants_of(frame, "starweaver_pants", VEXARA, per_leg, hips=hips, glow=VEX_GLOW)


WYRM_RED = "#a82a24"


# =====================================================================
# The Dragon's Roost (dragonkin)
# =====================================================================

WYRM = ["#1d4c42", "#2f7a68", "#4fa88e", "#e0b440"]
WYRM_GOLD = "#e0b440"


def wyrmwing_mantle():
    """Vyrathax's mantle: the ranger's coat in teal scale edged with gold, two red dragon wings folded on the back on
    golden bones."""
    base = _base("stormfeather_chest")()
    m = retone(base, WYRM)
    for side in (-1, 1):
        root = reach(base, SHOULDER_Z - 3.0, 180 - side * 25, out=1.0)
        tip = (side * 17.0, root[1] - 4.0, SHOULDER_Z + 12.0)
        m += tube([root, tip], [1.6, 1.0], 4, WYRM_GOLD)
        wing = [(0.0, 0.0), (side * 15.0, 12.0), (side * 13.0, -6.0), (side * 8.0, -18.0), (side * 2.0, -22.0)]
        m += slab(wing, 1.0, WYRM_RED, axis="y").move(root[0], root[1] - 1.2, root[2])
        for (u, v) in ((side * 13.0, -6.0), (side * 8.0, -18.0)):
            m += tube([tip, (root[0] + u, root[1] - 1.6, root[2] + v)], [0.8, 0.5], 3, WYRM_GOLD)
    return m


SKARN = ["#3a0e08", "#661810", "#a8301e", "#e0603a"]
EMBER = "#ffb030"


def drakeheel_greaves(frame):
    """Skarn's greaves: the monk's trousers in ember-red scale, each foot a dragon's heel: three gold claws forward
    and a spur behind, embers in the scales of the shin."""
    def per_leg(side):
        shin = Mesh()
        for k in range(3):
            shin += box((side * HIP_X, 4.0, KNEE_Z - 2.0 - k * 3.2), (4.6 - k * 0.6, 1.2, 2.6), SKARN[2 + k % 2])
        shin += lit_(sphere((side * HIP_X, 4.8, KNEE_Z - 5.2), (0.9, 0.5, 0.9), 4, 2, EMBER))
        foot = Mesh()
        for x in (-2.4, 0.0, 2.4):
            foot += bone_horn((x, 5.4, -1.6), (x * 1.3, 10.4, -3.6), 1.2, WYRM_GOLD, bend=(0, 0.6, 1.2), n=4)
        foot += bone_horn((0, -3.2, 0.0), (0, -7.4, -2.6), 1.3, WYRM_GOLD, bend=(0, -0.6, 1.0), n=4)
        return None, shin, foot
    return pants_of(frame, "ascended_pants", SKARN, per_leg, glow=EMBER)


AURELION = ["#a47a22", "#cdbf98", "#f0c040", "#fff4d0"]
SUN = "#fff4d0"


def skyfathers_crown():
    """Aurelion's crown: the druid's circlet without its antlers, in sun gold, rising into a fan of golden feathers
    like spread wings, a sun stone at the brow."""
    m = retone(_base("worldroot_antlers_legacy")(), AURELION, glow=SUN, drop=("#e6dcc0", "#f0a8c8", "#fde0ee"))
    for k in range(9):
        a = -88 + k * 22
        base = at_skull(a, 5.6, 2.4)
        ln = 13.0 + 7.0 * (1 - abs(a) / 88.0)
        feather = slab([(-2.4, 0.0), (2.4, 0.0), (1.8, ln * 0.7), (0.0, ln), (-1.8, ln * 0.7)], 1.0,
                       AURELION[2] if k % 2 else AURELION[3], axis="y")
        m += feather.rot("y", a * 0.55).rot("z", -a, about=(0, 0, 0)).move(base[0], base[1], base[2])
    m += lit_(sphere(at_skull(0, 4.6, 3.2), (2.4, 1.2, 2.4), 5, 3, SUN))
    return m


SKALDRAKE = ["#2a2058", "#3a3c52", "#4a3a8a", "#7a6ac8"]
STORM = "#8fe4ff"


def stormcallers_wraps():
    """Skaldrake's wraps: the monk's wraps in storm-dark violet, a bolt of lightning down the forearm to the
    knuckles, front and back."""
    m = retone(_base("ascended_gloves")(), SKALDRAKE)
    for f in (1, -1):
        bolt = [(0.0, f * 5.8, -6.0), (2.6, f * 5.6, -10.6), (-1.8, f * 5.8, -12.6), (1.8, f * 5.6, -17.0),
                (-0.8, f * 6.0, FIST_Z - 1.0)]
        m += lit_(tube(bolt, [1.3, 1.2, 1.2, 1.0, 0.7], 4, STORM))
    return m


EMBERQUILL = ["#2e2422", "#54403a", "#8e2c12", "#d8501c"]
QUILL_TIP = "#ffd860"


def cinder_quill_gloves():
    """Emberquill's gloves: the ranger's gloves in soot and cinder, a fan of long quills along the back of the
    forearm, their tips smouldering."""
    m = retone(_base("stormfeather_gloves")(), EMBERQUILL, glow=QUILL_TIP)
    for k in range(4):
        z = -8.0 - k * 2.8
        b = (2.6 + k * 0.2, -2.6, z)
        tip = (b[0] + 6.0 - k * 0.6, b[1] - 4.0, b[2] + 6.0 - k * 0.4)
        m += tube([b, tip], [0.9, 0.5], 4, EMBERQUILL[3])
        m += lit_(cone(tip, (tip[0] + 1.2, tip[1] - 0.8, tip[2] + 1.2), 0.7, 4, QUILL_TIP))
    return m


OSSUUN = ["#1a2418", "#2c3a26", "#3a6a22", "#b9ac88"]
VENOM = "#b8ff6a"


def priests_venom_vestment():
    """Ossuun's vestment: the scholar's robe in venom green and bone, a great fang hung on the chest dripping
    venom, the serpent's eye on the back."""
    m = retone(_base("runescribe_robe")(), OSSUUN)
    c = front(43.0, 3.0)
    m += tube([front(SHOULDER_Z, 2.2, -7.0), (0, c[1], c[2] + 1.0), front(SHOULDER_Z, 2.2, 7.0)], [0.7] * 3, 4, OSSUUN[3])
    m += bone_horn((0, c[1] + 0.4, c[2]), (0.8, c[1] + 1.4, c[2] - 10.0), 2.2, BONE, bend=(1.2, 0.4, 0), n=5)
    m += lit_(sphere((1.0, c[1] + 1.6, c[2] - 11.6), (0.9, 0.9, 1.3), 4, 2, VENOM))
    e = back(41.0, 2.4)
    m += sphere(e, (4.0, 1.0, 2.6), 6, 2, OSSUUN[3])
    m += lit_(box((e[0], e[1] - 0.9, e[2]), (1.0, 0.5, 4.0), VENOM))
    return m


VAEL = ["#3e6a98", "#8cb8d8", "#cfe6f4", "#f4fbff"]
VAEL_ICE = "#9fe8ff"


def glacial_grasp():
    """Glacial Vael's grasp: the cleric's gloves in glacier blue and white, the fist grown over with a crown of ice
    crystals."""
    m = retone(_base("hierophant_gloves")(), VAEL, glow=VAEL_ICE)
    for k in range(7):
        a = math.radians(k * 360 / 7 + 10)
        b = (4.0 * math.sin(a), 4.0 * math.cos(a), FIST_Z + 1.0)
        tip = (9.0 * math.sin(a), 9.0 * math.cos(a), FIST_Z - 1.6 - (k % 2) * 2.0)
        m += lit_(cone(b, tip, 1.8, 4, VAEL_ICE))
    m += cuff(-10.0, 5.8, VAEL[3], 1.6, 0.9)
    return m


# =====================================================================
# The Ember Marches (demons' land)
# =====================================================================

ZUL = ["#121014", "#1d1a24", "#34303f", "#5a5470"]
ZUL_EMBER = "#ff7a22"
ZUL_GOLD = "#c8982e"


def ash_contract_gloves():
    """Zul'Vahar's gloves: the monk's wraps in black, ember seams round the wrist, and on the hand the upright eye of
    the law in gold, front and back."""
    m = retone(_base("ascended_gloves")(), ZUL, glow=ZUL_EMBER)
    m += lit_(cuff(-11.6, 5.4, ZUL_EMBER, 1.0, 0.4))
    for f in (1, -1):
        e = (0.0, f * 5.0, FIST_Z + 0.6)
        m += sphere(e, (3.2, 1.2, 4.6), 6, 3, ZUL_GOLD)
        m += lit_(sphere((e[0], e[1] + f * 0.9, e[2]), (1.1, 0.5, 2.8), 4, 2, ZUL_EMBER))
    return m


CINDERWICK = ["#121014", "#34303f", "#6a1a1c", "#a32a2a"]
PARCHMENT = "#e9dfc2"


def cinderwicks_ledger():
    """Cinderwick's gloves: the wizard's gloves in contract red, a parchment cuff rolled round the forearm with a wax
    seal front and back, its edge burning."""
    m = retone(_base("starweaver_gloves")(), CINDERWICK)
    m += column([(-16.0, 6.6, 6.6), (-10.0, 6.8, 6.8)], 8, PARCHMENT)
    m += lit_(column([(-16.6, 6.7, 6.7), (-15.8, 6.9, 6.9)], 8, "#ff4a30"))
    for f in (1, -1):
        m += sphere((0, f * 7.2, -13.0), (2.4, 1.2, 2.4), 6, 3, "#a32a2a")
        m += sphere((0, f * 8.2, -13.0), (1.0, 0.5, 1.0), 4, 2, ZUL_GOLD)
    return m


AXEL = ["#2e231d", "#4a5262", "#7a8498", "#a8b0c0"]
BRIMSTONE = ["#1d1a24", "#34303f", "#5a5470", "#c4441a"]
LAVA = "#ff7a22"


def brimstone_veil():
    """Lady Brimstone's veil: the cleric's vestments in cooled black rock, lava running down from the collar in
    bright channels."""
    m = retone(_base("hierophant_chest")(), BRIMSTONE, glow=LAVA)
    for x, z1 in ((-7.0, 34.0), (-2.4, 30.0), (2.6, 33.0), (7.4, 37.0)):
        pts = [front(SHOULDER_Z - 1.0, 2.8, x * 0.8), front((SHOULDER_Z + z1) / 2, 2.8, x * 1.05), front(z1, 2.8, x)]
        m += lit_(tube(pts, [1.1, 0.9, 0.6], 4, LAVA))
    m += lit_(torso_band(SHOULDER_Z - 2.2, SHOULDER_Z - 0.8, 2.6, "#ffc060"))
    return m


MAGISTRATE = ["#121014", "#1c1a1e", "#2e2b32", "#8a877f"]
LAW_GREEN = "#6fe052"


def magistrates_gavel_helm():
    """The Ashen Magistrate's helm: the templar's great helm in ash grey, and for a crest the scales of judgement,
    a beam on a post with two pans, the eye slit burning green."""
    m = retone(_base("templar_great_helm")(), MAGISTRATE, glow=LAW_GREEN)
    top = SKULL_TOP + 1.6
    m += column([(top, 0.9, 0.9), (top + 7.0, 0.7, 0.7)], 5, "#bdbab2")
    m += box((0, -0.4, top + 7.0), (14.0, 1.2, 1.0), "#bdbab2")
    for s in (-1, 1):
        m += tube([(s * 6.6, -0.4, top + 6.6), (s * 6.6, -0.4, top + 3.2)], [0.3, 0.3], 3, "#8a877f")
        m += column([(top + 1.8, 2.8, 2.8, s * 6.6, -0.4), (top + 3.2, 3.2, 3.2, s * 6.6, -0.4)], 7, "#bdbab2")
    m += lit_(box(at_skull(0, 1.6, 2.6), (8.0, 0.8, 1.0), LAW_GREEN))
    return m


WELD = "#5ab4ff"


def axels_reforged_greaves(frame):
    """Forgeborn Axel's greaves: the gladiator's greaves in reforged steel, every seam a fresh blue-hot weld, a
    bright riveted knee plate."""
    def per_leg(side):
        k = knee(side, out=5.0)
        plate = box(k, (7.4, 2.6, 7.0), "#d4dae6", top_scale=(0.85, 0.9))
        for s in (-1, 1):
            plate += sphere((k[0] + s * 2.4, k[1] + 1.6, k[2] + 2.2), (0.9,) * 3, 4, 2, "#5a6270")
        weld = lit_(box((side * HIP_X, 4.8, KNEE_Z - 5.0), (6.0, 1.0, 1.2), WELD))
        weld += lit_(box((side * HIP_X, 4.6, KNEE_Z + 5.0), (6.4, 1.0, 1.2), WELD))
        return None, plate + weld, None
    return pants_of(frame, "imperator_pants", AXEL, per_leg, glow=WELD)


# =====================================================================
# The Barrowfields (skeletons' land)
# =====================================================================

MORWEN = ["#15131c", "#2a2736", "#8a8794", "#bdb292"]
VEIL_LIGHT = "#d8f4ff"


def veil_of_the_hollow_queen():
    """Morwen's veil: the assassin's coat in black lace, her hollow clock on the back (a pale ring with a single
    hand), a small one as a brooch at the throat, the veil falling from the shoulders."""
    base = _base("frostfang_chest")()
    m = retone(base, MORWEN, glow="#7fb8d8")

    def clock(c, r, face):
        out = Mesh()
        n = 14
        for k in range(n):
            a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
            out += tube([(c[0] + r * math.cos(a0), c[1], c[2] + r * math.sin(a0)),
                         (c[0] + r * math.cos(a1), c[1], c[2] + r * math.sin(a1))], [r * 0.15] * 2, 4, BONE)
        out += lit_(tube([(c[0], c[1] + face * 0.6, c[2]), (c[0] + r * 0.4, c[1] + face * 0.6, c[2] + r * 0.7)],
                         [r * 0.1, r * 0.07], 3, VEIL_LIGHT))
        out += sphere((c[0], c[1] + face * 0.4, c[2]), (r * 0.16,) * 3, 4, 2, BONE)
        return out
    m += clock(reach(base, 41.0, 180, out=0.8), 6.4, -1)
    m += clock(reach(base, 46.0, 0, out=0.8), 3.4, 1)
    for side in (-1, 1):
        m += tatter(side * 9.0, -9.0, SHOULDER_Z, 18.0, 6.0, MORWEN[1], seed=3 + side, thick=0.7)
    return m


CHOIR = ["#8a8270", "#a8a088", "#d8d0b4", "#e9e1c9"]
PIPE = "#b9923c"


def choirmasters_mantle():
    """The Hollow Choir's mantle: the wizard's hat as a tall choir hood in pale cloth over violet, a row of organ
    pipes rising from the back of the head."""
    m = retone(_base("archmage_hat_legacy")(), CHOIR)
    for k, (x, h) in enumerate(((-6.0, 7.0), (-3.0, 10.0), (0.0, 13.0), (3.0, 10.0), (6.0, 7.0))):
        b = at_skull(180 - x * 6, 7.0, 2.0)
        m += column([(b[2], 1.3, 1.3, b[0], b[1] - 1.2), (b[2] + h, 1.3, 1.3, b[0], b[1] - 1.2)], 6, PIPE)
        m += column([(b[2] + h, 1.5, 1.5, b[0], b[1] - 1.2), (b[2] + h + 0.8, 1.5, 1.5, b[0], b[1] - 1.2)], 6, "#7e6224")
    return m


KNELL = ["#1d1c24", "#34343e", "#565866", "#8a8c98"]
BELL = "#d4a640"


def knells_tolling_gauntlets():
    """Knell's gauntlets: the crusader's gauntlets in dark bronze-banded leather, a big bronze bell hung on the
    outside of the wrist."""
    m = retone(_base("templar_gauntlets")(), KNELL)
    b = (-8.6, 0.0, -8.0)
    m += tube([(-5.0, 0.0, -7.6), b], [0.7, 0.7], 3, "#7e6224")
    m += column([(b[2] - 0.2, 1.4, 1.4, b[0], b[1]), (b[2] - 2.6, 3.2, 3.2, b[0], b[1]), (b[2] - 6.4, 4.0, 4.0, b[0], b[1]),
                 (b[2] - 7.8, 5.2, 5.2, b[0], b[1])], 8, BELL)
    m += sphere((b[0], b[1], b[2] - 8.4), (1.3,) * 3, 4, 2, "#7e6224")
    return m


MARROW = ["#26364f", "#3d5578", "#5f7ea6", "#d6aa42"]
PLUME = "#e9e4d2"


def marrows_plume():
    """Sir Marrow-and-Wren's helm: the gladiator's galea in knight's blue and gold, and a great bone-white plume
    sweeping back over it."""
    m = retone(_base("crested_galea")(), MARROW)
    pts = [(0, 3.4, SKULL_TOP + 1.0), (0, 1.6, SKULL_TOP + 9.0), (0, -5.0, SKULL_TOP + 13.0), (0, -13.0, SKULL_TOP + 9.0),
           (0, -17.0, SKULL_TOP - 1.0)]
    m += tube(pts, [2.6, 4.2, 4.6, 3.6, 1.2], 7, PLUME)
    m += box((0, 3.4, SKULL_TOP + 0.6), (3.0, 3.0, 2.4), MARROW[3])
    return m


CARTOGRAPHER = ["#14121c", "#2c2a3e", "#4a3a2c", "#7e6224"]
INK = "#6fd6ff"


def cartographers_inked_vestments():
    """The Bone Cartographer's vestments: the druid's hauberk in ink black, a compass rose glowing on the chest and
    a rolled map slung across the back."""
    m = retone(_base("worldroot_hauberk_legacy")(), CARTOGRAPHER)
    c = front(42.0, 3.2)
    for a in (0, 90):
        m += lit_(box(c, (9.0, 0.6, 1.0), INK).rot("y", a, about=c))
    for a in (45, 135):
        m += lit_(box(c, (5.0, 0.6, 0.8), INK).rot("y", a, about=c))
    m += sphere((c[0], c[1] + 0.3, c[2]), (1.2, 0.6, 1.2), 4, 2, "#cdb98a")
    a_, b_ = back(HIP_Z + 8.0, 3.0, -9.0), back(SHOULDER_Z - 1.0, 3.0, 9.0)
    m += tube([a_, b_], [2.6, 2.6], 7, "#cdb98a")
    for p_ in (a_, b_):
        m += sphere(p_, (2.9, 2.9, 2.9), 6, 3, "#7e6224")
    return m


# =====================================================================
# The Bloodfields (orcs' land)
# =====================================================================

GORTHAK = ["#1e1b20", "#2c262c", "#451812", "#7a2a22"]
MAW_GLOW = "#ff3a2a"
TOOTH = "#ece0c4"


def red_maw_gauntlets():
    """Gor'Thak's gauntlets: the monk's wraps in the Maw's black iron and old blood, a ring of fangs round the wrist
    like a closing maw, red light between them."""
    m = retone(_base("ascended_gloves")(), GORTHAK, glow=MAW_GLOW)
    m += lit_(cuff(-11.4, 5.6, MAW_GLOW, 1.0, 0.3))
    m += cuff(-10.4, 6.2, GORTHAK[3], 1.4, 0.6)
    for k in range(8):
        a = math.radians(k * 45 + 22)
        b = (6.0 * math.sin(a), 6.0 * math.cos(a), -11.0)
        m += cone(b, (6.4 * math.sin(a), 6.4 * math.cos(a), -16.4 - (k % 2) * 1.4), 1.4, 4, TOOTH)
    return m


BRAKKA = ["#3a2a1a", "#4a4c46", "#6a6e62", "#9a9e8c"]


def skullbanner_helm():
    """Brakka's helm: the barbarian's horned helm in war iron, and on a pole behind it the rally banner, red, with a
    white skull."""
    m = retone(_base("horned_helm")(), BRAKKA)
    p0 = at_skull(180, 2.0, 2.0)
    top = (p0[0] + 1.0, p0[1] - 2.0, SKULL_TOP + 20.0)
    m += tube([p0, top], [1.0, 0.8], 4, "#6a4a2c")
    flag = [(0, 0), (15.0, 0), (15.0, -13.0), (7.5, -9.6), (0, -13.0)]
    m += slab(flag, 0.9, WAR_BANNER, axis="y").move(top[0], top[1], top[2] - 0.6)
    m += sphere((top[0] + 7.5, top[1] + 0.6, top[2] - 5.2), (2.8, 0.8, 2.8), 5, 2, BONE)
    for s in (-1, 1):
        m += sphere((top[0] + 7.5 + s * 1.1, top[1] + 1.3, top[2] - 4.8), (0.7, 0.3, 0.7), 4, 2, "#2a2a26")
    return m


URZHA = ["#473020", "#6a5238", "#a88c5e", "#d8c49a"]
DRUM = "#c28a3a"


def warchanters_greaves(frame):
    """Urzha's greaves: the cleric's cassock in drum hide, a war drum slung on the hip with two bone sticks."""
    base0 = _base("hierophant_pants")(0)
    hips = Mesh()
    p = reach(base0, HIP_Z - 4.0, 75, out=4.6)
    d = (p[0], p[1], p[2])
    hips += column([(d[2] - 4.0, 4.8, 4.8, d[0], d[1]), (d[2] + 4.0, 5.2, 5.2, d[0], d[1])], 9, DRUM)
    hips += column([(d[2] + 4.0, 5.3, 5.3, d[0], d[1]), (d[2] + 4.8, 5.3, 5.3, d[0], d[1])], 9, URZHA[3])
    hips += column([(d[2] - 4.6, 5.3, 5.3, d[0], d[1]), (d[2] - 4.0, 5.3, 5.3, d[0], d[1])], 9, URZHA[0])
    for s in (-1, 1):
        hips += tube([(d[0] + s * 1.8, d[1] + 1.0, d[2] + 5.0), (d[0] + s * 3.6, d[1] + 4.0, d[2] + 11.0)], [0.6, 0.5], 3, BONE)
    return pants_of(frame, "hierophant_pants", URZHA, hips=hips)


GORREK = ["#1c1a1e", "#2d3e52", "#4d6680", "#8aa4be"]
CLEAVER = "#c4ccda"


def cleaver_twins_gauntlets():
    """Gorrek's gauntlets: the gladiator's manica in the twins' blue steel and red, a cleaver blade bound along the
    outside of the forearm."""
    m = retone(_base("gladiator_manica")(), GORREK)
    blade = [(-5.0, -6.0), (-11.0, -5.0), (-12.4, -18.0), (-5.0, -16.0)]
    m += slab(blade, 1.4, CLEAVER, axis="y", inset=0.3)
    m += box((-5.4, 0.0, -11.0), (1.6, 3.0, 6.0), "#8a2c30")
    return m


HAKKA = ["#2a1c18", "#451812", "#473020", "#9a9e8c"]


def hakkas_feast_plate():
    """Hakka's plate: the ranger's coat in blood-dark hide, a great roast boar's jawbone hung on the chest with its
    tusks, a gnawed bone through the belt."""
    m = retone(_base("poacher_chest")(), HAKKA)
    c = front(42.0, 3.0)
    m += sphere(c, (6.4, 1.6, 3.6), 7, 3, BONE)
    for s in (-1, 1):
        b = (c[0] + s * 4.6, c[1] + 0.6, c[2] + 0.6)
        m += bone_horn(b, (b[0] + s * 2.6, b[1] + 1.6, b[2] + 6.4), 1.3, TOOTH, bend=(s * 1.6, 0.4, 0), n=4)
    m += tube([front(SHOULDER_Z, 1.6, -9.0), (c[0] - 5.0, c[1], c[2] + 1.0)], [0.6, 0.6], 3, HAKKA[2])
    m += tube([front(SHOULDER_Z, 1.6, 9.0), (c[0] + 5.0, c[1], c[2] + 1.0)], [0.6, 0.6], 3, HAKKA[2])
    b0, b1 = front(HIP_Z + 3.0, 3.4, -9.0), front(HIP_Z + 5.0, 3.4, 4.0)
    m += tube([b0, b1], [1.0, 1.0], 5, BONE)
    for p_ in (b0, b1):
        m += sphere(p_, (1.8, 1.4, 1.8), 5, 3, BONE)
    return m


# =====================================================================
# The Deepmoss (trolls' land)
# =====================================================================

MOSSBACK = ["#43301f", "#5a4630", "#6b4a30", "#8e6a46"]
MOSS = "#5f8c3a"
MOSS_LIGHT = "#8cc05a"


def mossback_bark_greaves(frame):
    """Mossback's greaves: the druid's leggings in thick bark plates, a cushion of moss growing over each knee."""
    def per_leg(side):
        k = knee(side, out=3.8)
        moss = sphere(k, (4.2, 2.6, 3.4), 7, 4, MOSS).jitter(0.5, 7 + side)
        moss += sphere((k[0] - side * 1.0, k[1] + 1.4, k[2] + 1.0), (2.2, 1.4, 1.8), 5, 3, MOSS_LIGHT).jitter(0.3, 9)
        return None, moss, None
    return pants_of(frame, "worldroot_leggings_legacy", MOSSBACK, per_leg)


BOULDERCHIN = ["#3a3a38", "#4c4c4a", "#7a7a76", "#a8a8a0"]


def boulderchin_rockhide_greaves(frame):
    """Boulderchin's greaves: the barbarian's iron greaves in dark rockhide, a pale boulder for each knee and a stone
    toe cap."""
    def per_leg(side):
        k = knee(side, out=4.2)
        rock = sphere(k, (5.4, 4.2, 5.2), 6, 4, "#a8a8a0").jitter(0.8, 3 + side)
        rock += sphere((k[0] - side * 1.2, k[1] + 2.0, k[2] + 1.6), (2.4, 1.6, 2.0), 5, 3, "#c8c8be").jitter(0.4, 5)
        toe = box((0, 5.8, -1.6), (7.4, 3.8, 3.8), "#8a8a84").jitter(0.5, 6 + side)
        return None, rock, toe
    return pants_of(frame, "iron_greaves", ["#1e1e1c", "#2a2a28", "#3a3a38", "#4c4c4a"], per_leg)


GREASETOOTH = ["#2a2218", "#3a3022", "#7a4222", "#b5683a"]
GREASE = "#e0d4b4"


def greasetooth_slick_apron(frame):
    """Greasetooth's apron: the assassin's leggings in kitchen leather, a long glossy cook's apron over the front,
    grease running down it, a ladle at the belt."""
    hips = Mesh()
    apron = [(-8.0, 0.0), (8.0, 0.0), (7.0, -18.0), (-7.0, -18.0)]
    hips += slab(apron, 1.0, "#8c7646", axis="y").move(0, 8.6, HIP_Z + 4.0).rot("x", 6, about=(0, 8.6, HIP_Z + 4.0))
    for x, ln in ((-3.4, 9.0), (1.0, 13.0), (4.6, 6.0)):
        hips += tube([(x, 9.6, HIP_Z + 1.0), (x, 10.2 + ln * 0.08, HIP_Z + 1.0 - ln)], [0.7, 0.9], 4, GREASE)
    hips += tube([(-10.0, 6.0, HIP_Z + 3.0), (-11.4, 7.0, HIP_Z - 9.0)], [0.5, 0.5], 3, "#8a8e96")
    hips += sphere((-11.6, 7.4, HIP_Z - 10.6), (2.0, 1.6, 1.4), 5, 3, "#8a8e96")
    return pants_of(frame, "frostfang_pants", GREASETOOTH, hips=hips)


STALAGMAW = ["#16141a", "#2a2722", "#3e3a32", "#5a5446"]
DRIP = "#8fd8ff"


def stalagmaw_cave_in_greaves(frame):
    """Stalagmaw's greaves: the scholar's breeches in cave stone, a belt of stalactites hanging round the hips, one
    dripping."""
    base0 = _base("runescribe_breeches")(0)
    hips = Mesh()
    for k in range(11):
        a = -150 + k * 30
        p = reach(base0, HIP_Z + 2.0, a, out=1.6)
        ln = 8.0 + 5.0 * ((k * 5) % 3) / 2.0
        hips += cone(p, (p[0] * 1.06, p[1] * 1.06, p[2] - ln), 2.6, 4, "#cfc8b4" if k % 2 else "#ece6d4")
    p = reach(base0, HIP_Z + 2.0, 0, out=1.2)
    hips += lit_(sphere((p[0] + 1.0, p[1] + 1.6, p[2] - 15.0), (1.3, 1.3, 1.8), 4, 2, DRIP))
    return pants_of(frame, "runescribe_breeches", STALAGMAW, hips=hips)


ULGRIM = ["#17142a", "#403e22", "#5d5b33", "#a1955c"]
ULGRIM_CRYSTAL = "#57f0cc"


def cairn_gauntlets():
    """Ulgrim's gauntlets: the monk's wraps in cave-toad olive, a cairn of three flat stones stacked on the outside of
    the forearm, a crystal on the top one."""
    m = retone(_base("ascended_gloves")(), ULGRIM, glow=ULGRIM_CRYSTAL)
    for k, (z, s) in enumerate(((-16.4, 5.6), (-12.4, 4.8), (-8.8, 3.8))):
        m += box((-6.6 - k * 0.3, 0.0, z), (s * 1.0, s * 2.0, 3.6), "#8a8a84" if k % 2 else "#c8c8be",
                 top_scale=(0.85, 0.85)).jitter(0.4, 11 + k)
    m += lit_(cone((-6.6, 0.0, -8.4), (-8.0, 0.0, -4.6), 1.6, 4, ULGRIM_CRYSTAL))
    return m


# --- The pieces: unique id -> (slot, builder), grouped by where they drop ---

FAMILIES = {
    "goblin": {"crown_of_nails": "helm", "helm_of_bombardment": "helm"},
    "skeleton": {"ribcage_of_the_bone_king": "chest", "gloves_of_the_grasping_dead": "gloves"},
    "orc": {"bonecallers_skullmask": "helm", "siegebreaker_greaves": "pants"},
    "troll": {"stoneskin_slab": "chest", "bogrot_gauntlets": "gloves", "bracers_of_the_ice_troll": "gloves"},
    "demon": {"ashen_step_boots": "pants"},
    "dragonkin": {"wyrmwing_mantle": "chest", "drakeheel_greaves": "pants", "skyfathers_crown": "helm",
                  "stormcallers_wraps": "gloves", "cinder_quill_gloves": "gloves", "priests_venom_vestment": "chest",
                  "glacial_grasp": "gloves"},
    "ember_marches": {"ash_contract_gloves": "gloves", "cinderwicks_ledger": "gloves", "brimstone_veil": "chest",
                      "magistrates_gavel_helm": "helm", "axels_reforged_greaves": "pants"},
    "barrowfields": {"veil_of_the_hollow_queen": "chest", "choirmasters_mantle": "helm",
                     "knells_tolling_gauntlets": "gloves", "marrows_plume": "helm",
                     "cartographers_inked_vestments": "chest"},
    "bloodfields": {"red_maw_gauntlets": "gloves", "skullbanner_helm": "helm", "warchanters_greaves": "pants",
                    "cleaver_twins_gauntlets": "gloves", "hakkas_feast_plate": "chest"},
    "deepmoss": {"mossback_bark_greaves": "pants", "boulderchin_rockhide_greaves": "pants",
                 "greasetooth_slick_apron": "pants", "stalagmaw_cave_in_greaves": "pants", "cairn_gauntlets": "gloves"},
}

def _named(uid):
    """The builder under the name armor._fn finds it by: `unique__<id>`, so a boss set's builder of the same name
    (Dukar's own siegebreaker_greaves) never stands in for the unique."""
    fn = globals()[uid]
    globals()["unique__" + uid] = fn
    return type(fn)(fn.__code__, fn.__globals__, "unique__" + uid, fn.__defaults__, fn.__closure__)


SETS = {"unique_" + uid: {slot: (uid, _named(uid))} for fam in FAMILIES.values() for uid, slot in fam.items()}


def groups(name):
    """The armor.SETS names a generator group stands for: `uniques` (all) or `uniques_<family>`."""
    if name == "uniques":
        return [s for fam in FAMILIES.values() for s in ("unique_" + u for u in fam)]
    if name.startswith("uniques_") and name[8:] in FAMILIES:
        return ["unique_" + u for u in FAMILIES[name[8:]]]
    return []


# Helms that cover the hair (as the pieces they were built on do; the Sky-Father's Crown is an open circlet).
HIDE_HAIR = ["crown_of_nails", "helm_of_bombardment", "bonecallers_skullmask", "magistrates_gavel_helm",
             "choirmasters_mantle", "marrows_plume", "skullbanner_helm"]
