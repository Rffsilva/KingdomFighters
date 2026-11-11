"""The Cinder Spine's four field bosses and Aurelion, the Sky-Father: five sets of four pieces on the humans'
sprite contract (docs/design/dragonkin-lands.md), worn on the dragonkin head and drawn bigger for a boss. Each has
a silhouette of its own, not a recolor of a dungeon boss:

  skaldrake_*   Skaldrake, the storm drake: violet scales veined with lightning, a swept crest of fins with a bolt
                of a spike, fin-blade pauldrons and a thundercloud cape
  emberquill_*  Emberquill, the cinder bird-drake: a crest of long ember quills, a breastplate of overlapping
                feathers tipped with fire, quill wings, ember-claw boots
  ossuun_*      Wyrm-Priest Ossuun: a venom-green robe to the ground, a tall mitre of fangs, a necklace of teeth, a
                glowing skull on the breast, a cowl of bone
  vael_*        Glacial Vael: faceted white-blue ice plate, a crown of ice spears, shoulder glaciers, a cold glow
  aurelion_*    Aurelion, the Sky-Father: a gold-white radiant crown with a halo of rays, a breastplate with a sun
                at its heart, great feathered wings, a gold-hemmed white tabard

armor.py merges SETS from here.
"""
import math

from late_boss_armor import *  # noqa: F401,F403 (the helpers, the shapes, the colors and the human's measures)
from late_boss_armor import scale_rows, spike_ring
from boss_armor import ragged_skirt, strip

# --- Skaldrake: storm violet, lightning blue, cloud grey ---
STORM = "#4a3a8a"
STORM_DARK = "#2a2058"
STORM_LIGHT = "#7a6ac8"
BOLT = "#8fe4ff"
BOLT_WHITE = "#e6faff"
CLOUD = "#5a5e78"
CLOUD_DARK = "#3a3c52"

# --- Emberquill: cinder black, ember orange, flame yellow ---
CINDER = "#2e2422"
CINDER_LIGHT = "#54403a"
QUILL = "#d8501c"
QUILL_DARK = "#8e2c12"
QUILL_LIGHT = "#ff9a3a"
FLAME = "#ffd860"

# --- Ossuun: venom green, bone, dark robe ---
VENOM = "#6ab83a"
VENOM_DARK = "#3a6a22"
VENOM_GLOW = "#b8ff6a"
ROBE = "#2c3a26"
ROBE_DARK = "#1a2418"
ROBE_LIGHT = "#4a5c3a"
FANG = "#ece2c4"
FANG_DARK = "#b9ac88"

# --- Vael: ice, frost, deep blue ---
ICE_PLATE = "#cfe6f4"
ICE_MID = "#8cb8d8"
ICE_DEEP = "#3e6a98"
ICE_WHITE = "#f4fbff"
ICE_GLOW = "#9fe8ff"

# --- Aurelion: radiant gold, white, sun ---
SUN_GOLD = "#f0c040"
SUN_GOLD_DARK = "#a47a22"
SUN_WHITE = "#fff4d0"
SUN_CORE = "#fff0a0"
SUN_FEATHER = "#f6ecd4"
SUN_FEATHER_DARK = "#cdbf98"
SUN_RED = "#d8502a"


def _wing(color, color2, spread, seed, bottom=8.0):
    m = cape(color, top=SHOULDER_Z, bottom=bottom, spread=spread, rows=6, cols=9, back=1.3, seed=seed)
    m += cape(color2, top=SHOULDER_Z - 4.0, bottom=bottom + 8.0, spread=spread * 0.7, rows=5, cols=7, back=1.0, seed=seed + 3).move(0, -1.2, 0)
    return m


def _gauntlet(sleeve, fore, trim, claw, glow=False, size=(6.2, 5.6)):
    m = arm_sleeve(sleeve, size)
    m += cuff(-4.6, size[0], trim, 1.8, 0.5)
    m += forearm(fore, (size[0] - 0.2, size[1] - 0.2), z=(-10.0, -17.4))
    m += fist(fore, 1.8)
    m += box((0, 4.8, FIST_Z + 0.8), (9.0, 2.2, 3.4), trim)
    for x in (-3.0, 0.0, 3.0):
        c = cone((x, 5.6, FIST_Z + 0.8), (x, 9.6, FIST_Z + 1.2), 1.3, 4, claw)
        m += glowing(c) if glow else c
    return m


def _legs(frame, thigh_c, shin_c, knee_c, boot_c, toe_c, claw_c, hip_c, hang, glow_claw=False, spike=None):
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 7.2, 6.2, thigh_c)
        knee = sphere((x, 3.8, KNEE_Z + 0.5), (5.2, 3.6, 4.4), 6, 3, knee_c)
        if spike:
            knee += cone((x, 6.0, KNEE_Z + 0.6), (x, 11.5, KNEE_Z + 2.2), 2.0, 4, spike)
        shin = shin_tube(side, 6.1, 5.1, shin_c) + knee
        shin += box((x, 4.4, KNEE_Z - 5.0), (6.2, 2.0, 7.6), knee_c, top_scale=(0.8, 1.0))
        foot = boot_mesh(boot_c, (10.0, 13.6, 6.8), toe=toe_c)
        for dx in (-2.8, 0.0, 2.8):
            c = cone((dx, 9.0, -1.0), (dx, 13.6, -0.6), 1.4, 4, claw_c)
            foot += glowing(c) if glow_claw else c
        return thigh, shin, foot
    hips = H.pelvis(hip_c, 1.7)
    hips += hang(hips)
    return legs_piece(frame, per_leg, hips)


# =====================================================================
# Skaldrake
# =====================================================================

def skaldrake_crown():
    m = Mesh()
    m += head_band(5.0, 8.0, 2.1, STORM_DARK)
    m += head_band(8.0, 8.8, 2.4, STORM_LIGHT)
    # A swept crest of fins, tall at the brow and falling to the back, edged with lightning.
    for k in range(7):
        t = k / 6.0
        y = 4.0 - t * 12.0
        h = 12.0 - 5.0 * abs(t - 0.2)
        z = SKULL_TOP + 1.0 - t * 2.0
        m += blade_fin(y, z, h, STORM if k % 2 else STORM_LIGHT)
        m += glowing(cone((0, y - 0.2, z + h - 1.0), (0, y - 1.4, z + h + 3.0), 1.0, 3, BOLT))
    for side in (-1, 1):
        b = at_skull(side * 70, 6.0, 1.6)
        m += bone_horn(b, (b[0] + side * 9.0, b[1] - 7.0, b[2] + 5.0), 2.6, STORM_LIGHT, bend=(side * 3.0, -2.0, 4.0))
    # A zig-zag bolt of a spike on the brow.
    c = at_skull(0, 7.4, 2.2)
    m += glowing(tube([(c[0] - 1.6, c[1] + 0.4, c[2] + 5.0), (c[0] + 1.4, c[1] + 0.8, c[2] + 2.4), (c[0] - 1.2, c[1] + 1.0, c[2] + 0.8),
                      (c[0] + 0.6, c[1] + 1.2, c[2] - 1.6)], [0.7, 0.8, 0.8, 0.6], 3, BOLT))
    return m


def blade_fin(y, z, h, color):
    """A flat triangular fin standing on the skull's midline."""
    return Mesh() + box((0, y, z + h * 0.5), (1.1, 3.4, h), color, top_scale=(1.0, 0.25))


def skaldrake_scales():
    m = Mesh()
    m += column([(SHOULDER_Z - 2.0, 14.4, 8.6, 0, 0), (SHOULDER_Z - 12.0, 12.8, 8.0, 0, 0), (HIP_Z + 6.0, 11.6, 7.6, 0, 0)], 10, STORM_DARK)
    m += scale_rows(SHOULDER_Z - 3.0, HIP_Z + 8.0, 7, STORM, STORM_LIGHT, edge=BOLT)
    # Lightning veins down the chest.
    m += glowing(tube([front(52.0, 1.8, -6.0), front(46.0, 2.4, -2.0), front(41.0, 2.6, -6.0), front(35.0, 2.8, 0.0)], [0.6] * 4, 3, BOLT))
    m += glowing(tube([front(52.0, 1.8, 7.0), front(45.0, 2.4, 3.0), front(39.0, 2.7, 7.0)], [0.6] * 3, 3, BOLT))
    m += torso_band(HIP_Z + 1.4, HIP_Z + 5.0, 2.4, CLOUD_DARK)
    m += glowing(sphere(front(HIP_Z + 3.2, 4.0), (2.2, 1.2, 2.4), 5, 3, BOLT_WHITE))
    for side in (-1, 1):
        m += pauldron(side, STORM_DARK, 1.5, STORM_LIGHT, layers=3)
        x = side * (SHOULDER_X + 2.5)
        for k in range(3):
            m += blade_fin_side(x + side * k * 3.0, SHOULDER_Z + 4.0 - k, 9.0 - k * 2.0, side, STORM_LIGHT if k % 2 else STORM)
    # A thundercloud for a cape, lit with bolts.
    m += _wing(CLOUD, CLOUD_DARK, 1.6, 17)
    for sx in (-1, 1):
        m += glowing(tube([(sx * 4.0, -11.5, SHOULDER_Z - 4.0), (sx * 8.0, -11.5, 40.0), (sx * 5.0, -11.5, 34.0), (sx * 10.0, -11.5, 22.0)],
                          [0.6] * 4, 3, BOLT))
    return m


def blade_fin_side(x, z, h, side, color):
    return Mesh() + box((x, 0.4, z + h * 0.5), (3.4, 1.1, h), color, top_scale=(0.25, 1.0))


def skaldrake_gauntlets():
    return _gauntlet(STORM, STORM_DARK, CLOUD_DARK, BOLT, glow=True)


def skaldrake_greaves(frame):
    def hang(h):
        m = tatter(0, 8.8, HIP_Z - 2.0, 12.0, 6.0, CLOUD, seed=2, thick=1.0)
        m += tatter(-8.0, -8.0, HIP_Z + 1.0, 14.0, 7.0, CLOUD_DARK, seed=1, thick=0.9)
        m += tatter(8.0, -8.0, HIP_Z + 1.0, 14.0, 7.0, CLOUD_DARK, seed=3, thick=0.9)
        return m
    return _legs(frame, STORM, STORM_DARK, STORM_LIGHT, STORM_DARK, CLOUD_DARK, BOLT, STORM_DARK, hang, glow_claw=True, spike=BOLT)


# =====================================================================
# Emberquill
# =====================================================================

def emberquill_crown():
    m = Mesh()
    m += head_band(5.0, 7.6, 2.0, CINDER)
    m += head_band(7.6, 8.2, 2.3, QUILL_DARK)
    # A fan of long quills swept up and back, orange at the root and flame at the tip.
    for k in range(9):
        a = -70 + k * 17.5
        base = at_skull(a, 8.0, 1.4)
        ln = 15.0 - 5.0 * abs(a) / 70.0
        back = 0.5 + 0.5 * abs(a) / 70.0
        tip = (base[0] * (1.0 + 0.35 * back), base[1] * 0.6 - 4.0 * back, base[2] + ln)
        m += cone(base, tip, 2.0, 4, QUILL if k % 2 else QUILL_DARK)
        m += glowing(cone((tip[0], tip[1], tip[2] - 3.0), (tip[0] * 1.03, tip[1] - 0.8, tip[2] + 1.8), 1.0, 3, FLAME))
    for side in (-1, 1):
        b = at_skull(side * 60, 5.5, 1.6)
        m += bone_horn(b, (b[0] + side * 4.0, b[1] + 7.0, b[2] + 1.6), 1.9, CINDER_LIGHT, bend=(0.0, 1.0, 1.0))
    m += glowing(sphere(at_skull(0, 7.0, 2.6), (1.5, 0.9, 1.8), 4, 3, FLAME))
    return m


def emberquill_scales():
    m = Mesh()
    m += column([(SHOULDER_Z - 2.0, 14.0, 8.4, 0, 0), (SHOULDER_Z - 12.0, 12.4, 7.8, 0, 0), (HIP_Z + 6.0, 11.4, 7.4, 0, 0)], 10, CINDER)
    # Feathers: overlapping downward-pointing quills in rows, ember-tipped.
    for r, z in enumerate((54.0, 49.0, 44.0, 39.0, 34.0, 29.0)):
        for k in range(7):
            a = -66 + k * 22 + (11 if r % 2 else 0)
            if abs(a) > 70:
                continue
            x, y, _ = torso_ring(z, 1.2, a)
            m += cone((x, y, z + 2.0), (x, y + 0.8, z - 4.4), 2.0, 4, QUILL if (r + k) % 2 else QUILL_DARK)
            if r % 2 == 0:
                m += glowing(cone((x, y + 0.4, z - 2.4), (x, y + 0.9, z - 4.8), 0.9, 3, FLAME))
    m += torso_band(HIP_Z + 1.4, HIP_Z + 5.0, 2.4, CINDER_LIGHT)
    m += glowing(sphere(front(HIP_Z + 3.2, 4.0), (2.6, 1.2, 2.8), 5, 3, QUILL_LIGHT))
    for side in (-1, 1):
        m += pauldron(side, CINDER, 1.5, QUILL_DARK, layers=2)
        x = side * (SHOULDER_X + 2.0)
        for k in range(4):
            m += cone((x + side * k * 1.2, 0.4, SHOULDER_Z + 4.0), (x + side * (4.0 + k * 3.4), 0.4, SHOULDER_Z + 14.0 - k * 2.0), 1.7, 4,
                      QUILL if k % 2 else QUILL_LIGHT)
    # Quill wings: layers of long feathers fanning out down the back.
    m += _wing(QUILL_DARK, CINDER_LIGHT, 1.7, 29)
    for k in range(7):
        sx = (-1, 1)[k % 2]
        x = sx * (4.0 + k * 2.0)
        m += cone((x, -11.4, SHOULDER_Z - 3.0), (x * 2.0, -12.0, 14.0 + k * 3.0), 2.0, 4, QUILL if k % 2 else QUILL_LIGHT)
    return m


def emberquill_gauntlets():
    return _gauntlet(CINDER, CINDER_LIGHT, QUILL_DARK, FLAME, glow=True)


def emberquill_greaves(frame):
    def hang(h):
        m = Mesh()
        for k in range(5):
            x = -8.0 + k * 4.0
            m += cone((x, 8.6 - abs(x) * 0.15, HIP_Z - 1.0), (x, 9.2, HIP_Z - 11.0 - (k % 2) * 3.0), 2.2, 4, QUILL if k % 2 else QUILL_DARK)
        return m
    return _legs(frame, CINDER, CINDER_LIGHT, QUILL_DARK, CINDER, QUILL_DARK, FLAME, CINDER, hang, glow_claw=True, spike=QUILL)


# =====================================================================
# Wyrm-Priest Ossuun
# =====================================================================

def ossuun_crown():
    m = Mesh()
    m += head_band(4.4, 8.6, 2.4, ROBE_DARK)
    # A cowl of bone ribs round the brow and a tall mitre of fangs.
    for k in range(8):
        a = 360.0 * k / 8 + 22.0
        away = abs(((a + 180) % 360) - 180)
        if away < 40:
            continue
        base = at_skull(a, 8.4, 2.0)
        m += cone((base[0], base[1], base[2]), (base[0] * 0.85, base[1] * 0.85, base[2] + 13.0 + 4.0 * (away / 180.0)), 2.0, 4, FANG if k % 2 else FANG_DARK)
    m += column([(SKULL_TOP - 1.0, 8.2, 7.0, 0, -0.4), (SKULL_TOP + 8.0, 5.0, 4.4, 0, -1.0), (SKULL_TOP + 17.0, 1.6, 1.4, 0, -1.4)], 8, ROBE)
    m += column([(SKULL_TOP + 5.0, 6.6, 5.6, 0, -0.8), (SKULL_TOP + 6.4, 6.8, 5.8, 0, -0.8)], 8, VENOM_DARK)
    m += cone((0, -1.4, SKULL_TOP + 17.0), (0, -1.6, SKULL_TOP + 24.0), 1.4, 4, FANG)
    m += glowing(sphere(at_skull(0, 8.0, 3.0), (2.0, 1.0, 2.4), 5, 3, VENOM_GLOW))
    return m


def ossuun_scales():
    m = column([(SHOULDER_Z - 2.0, 14.2, 8.6, 0, 0), (SHOULDER_Z - 12.0, 12.6, 8.0, 0, 0), (HIP_Z + 6.0, 12.0, 7.8, 0, 0)], 10, ROBE)
    # A stole of dark venom down the front with a hem of bone.
    m += strip(-3.0, 8.2, SHOULDER_Z - 1.0, HIP_Z - 4.0, 4.2, VENOM_DARK, points=2, thick=0.9, seed=2)
    m += strip(3.0, 8.2, SHOULDER_Z - 1.0, HIP_Z - 4.0, 4.2, VENOM_DARK, points=2, thick=0.9, seed=5)
    # A necklace of fangs and a glowing skull on the breast.
    for k in range(9):
        a = -62 + k * 15.5
        x, y, _ = torso_ring(52.0 - 4.0 * (1 - abs(a) / 70.0), 1.4, a)
        m += cone((x, y, 53.0 - 5.0 * (1 - abs(a) / 70.0)), (x, y + 0.6, 47.0 - 5.0 * (1 - abs(a) / 70.0)), 1.6, 4, FANG)
    sk = front(40.0, 2.4)
    m += sphere(sk, (3.6, 2.0, 3.8), 6, 4, FANG_DARK)
    m += glowing(sphere((sk[0] - 1.2, sk[1] + 1.4, sk[2] + 0.6), (0.8, 0.4, 0.9), 4, 2, VENOM_GLOW))
    m += glowing(sphere((sk[0] + 1.2, sk[1] + 1.4, sk[2] + 0.6), (0.8, 0.4, 0.9), 4, 2, VENOM_GLOW))
    m += torso_band(HIP_Z + 1.4, HIP_Z + 4.4, 2.2, FANG_DARK)
    for side in (-1, 1):
        x = side * (SHOULDER_X + 1.0)
        m += pauldron(side, ROBE_DARK, 1.3, FANG, layers=2)
        for k in range(3):
            m += bone_horn((x, 0.4, SHOULDER_Z + 4.0), (x + side * (3.0 + k * 3.0), 0.4, SHOULDER_Z + 12.0 + k * 2.0), 1.8, FANG, bend=(side * 2.0, 0, 0))
    # A hanging cloak of dark robe.
    m += cape(ROBE_DARK, top=SHOULDER_Z, bottom=4.0, spread=1.1, rows=6, cols=8, back=1.1, seed=11)
    return m


def ossuun_gauntlets():
    return _gauntlet(ROBE, ROBE_DARK, FANG_DARK, FANG, size=(6.0, 5.4))


def ossuun_greaves(frame):
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 7.0, 6.0, ROBE)
        shin = shin_tube(side, 5.8, 5.0, ROBE_DARK)
        foot = boot_mesh(ROBE_DARK, (9.4, 13.0, 6.4), toe=FANG_DARK)
        return thigh, shin, foot
    hips = H.pelvis(ROBE, 1.6)
    # The robe: a long skirt of two layers to the shins, a hem of green and bone.
    hips += ragged_skirt(HIP_Z + 3.0, KNEE_Z - 6.0, (13.0, 9.8), (17.0, 14.0), ROBE, n=12, depth=5.0, seed=4, rows=3)
    hips += ragged_skirt(HIP_Z + 1.0, KNEE_Z - 10.0, (13.4, 10.0), (16.0, 14.6), ROBE_DARK, n=10, depth=4.0, seed=9, cy=-1.4, rows=3)
    for k in range(12):
        a = math.radians(k * 30)
        hips += cone((16.4 * math.sin(a), 0.3 + 13.6 * math.cos(a), KNEE_Z - 6.0), (16.4 * math.sin(a), 0.3 + 13.6 * math.cos(a), KNEE_Z - 11.0), 1.5, 3,
                     VENOM if k % 2 else FANG)
    return legs_piece(frame, per_leg, hips)


# =====================================================================
# Glacial Vael
# =====================================================================

def vael_crown():
    m = Mesh()
    m += head_band(5.0, 8.4, 2.2, ICE_MID)
    m += head_band(8.4, 9.0, 2.5, ICE_WHITE)
    # A crown of upright ice spears, tallest in the middle, each glowing at the core.
    for k in range(9):
        a = -80 + k * 20
        base = at_skull(a, 8.6, 1.6)
        ln = 15.0 - 8.0 * abs(a) / 80.0
        m += glowing(cone(base, (base[0] * 1.02, base[1] * 1.02, base[2] + ln), 2.0, 4, ICE_GLOW if k % 2 else ICE_PLATE))
    for side in (-1, 1):
        b = at_skull(side * 64, 6.0, 1.8)
        m += bone_horn(b, (b[0] + side * 7.0, b[1] - 12.0, b[2] + 6.0), 3.0, ICE_PLATE, bend=(side * 4.0, -3.0, 3.0))
    m += sphere(at_skull(0, 7.2, 3.0), (1.8, 1.0, 2.2), 5, 3, ICE_DEEP, glow=True)
    return m


def vael_scales():
    m = Mesh()
    m += torso(ICE_DEEP, pad=1.4)
    # Faceted ice plates in tilted rows.
    m += scale_rows(SHOULDER_Z - 3.0, HIP_Z + 8.0, 6, ICE_PLATE, ICE_MID, spread=1.3, pad=1.8, span=70, edge=ICE_WHITE)
    m += torso_band(HIP_Z + 1.0, HIP_Z + 3.8, 2.6, ICE_MID)
    m += sphere(front(HIP_Z + 2.4, 3.4), (2.6, 1.4, 2.8), 5, 3, ICE_GLOW, glow=True)
    for dx in (-5.0, 0.0, 5.0):
        m += glowing(cone(front(50.0, 1.8, dx), (dx * 1.1, front(50.0, 1.8, dx)[1] + 4.0, 56.0 + 2.0 * (dx == 0)), 2.0, 4, ICE_GLOW))
    # Shoulder glaciers: heaped ice with spears.
    for side in (-1, 1):
        x = side * (SHOULDER_X + 1.5)
        m += pauldron(side, ICE_MID, 1.7, ICE_WHITE, layers=3)
        for dx, ln in ((0.0, 14.0), (side * 3.5, 10.0), (-side * 2.5, 8.0), (side * 7.0, 7.0)):
            m += glowing(cone((x + dx, 0.4, SHOULDER_Z + 5.0), (x + dx + side * 2.5, 0.4, SHOULDER_Z + 5.0 + ln), 2.4, 4, ICE_PLATE))
    # Hanging icicles behind in place of a cape.
    for k in range(9):
        x = -16.0 + k * 4.0
        m += cone((x, -11.0, SHOULDER_Z - 4.0), (x, -11.6, 14.0 + 6.0 * ((k * 5) % 4)), 2.4, 4, ICE_PLATE if k % 2 else ICE_MID)
    return m


def vael_gauntlets():
    m = arm_sleeve(ICE_DEEP, (6.4, 5.6))
    m += forearm(ICE_MID, (6.0, 5.4), z=(-10.0, -17.4))
    for k in range(3):
        m += glowing(cone((0, 4.8, -8.0 - k * 3.2), (0, 9.6, -6.6 - k * 3.2), 2.0, 4, ICE_PLATE))
    m += cuff(-4.6, 6.4, ICE_WHITE, 2.0, 0.6)
    m += fist(ICE_DEEP, 1.4)
    for x in (-2.8, 0.0, 2.8):
        m += glowing(cone((x, 4.6, FIST_Z - 0.4), (x, 9.8, FIST_Z - 1.8), 1.4, 4, ICE_GLOW))
    return m


def vael_greaves(frame):
    def hang(h):
        m = Mesh()
        for k in range(4):
            m += box((0, 9.0 - k * 0.3, HIP_Z + 2.0 - k * 2.4), (10.0 - k * 1.4, 1.0, 2.4), ICE_PLATE if k % 2 else ICE_MID, top_scale=(1.0, 0.6))
        for x in (-9.0, 9.0):
            m += glowing(cone((x, 2.0, HIP_Z - 4.0), (x * 1.1, 2.0, HIP_Z - 15.0), 2.4, 4, ICE_PLATE))
        return m
    return _legs(frame, ICE_DEEP, ICE_MID, ICE_PLATE, ICE_DEEP, ICE_PLATE, ICE_GLOW, ICE_DEEP, hang, glow_claw=True, spike=ICE_GLOW)


# =====================================================================
# Aurelion, the Sky-Father
# =====================================================================

def aurelion_crown():
    m = Mesh()
    m += head_band(4.8, 8.4, 2.4, SUN_GOLD)
    m += head_band(8.4, 9.2, 2.8, SUN_WHITE)
    # A halo of rays standing round the head, long and short, and a sun at the brow.
    for k in range(13):
        a = 360.0 * k / 13
        away = abs(((a + 180) % 360) - 180)
        base = at_skull(a, 8.8, 1.6)
        ln = (17.0 if k % 2 == 0 else 11.0) * (0.7 + 0.3 * (away / 180.0))
        tip = (base[0] * 1.5, base[1] * 1.5 - (2.0 if away < 60 else 0.0), base[2] + ln)
        m += glowing(cone(base, tip, 2.0, 4, SUN_GOLD if k % 2 == 0 else SUN_WHITE))
    for side in (-1, 1):
        b = at_skull(side * 60, 6.0, 1.8)
        m += bone_horn(b, (b[0] + side * 8.0, b[1] - 10.0, b[2] + 9.0), 3.4, SUN_WHITE, bend=(side * 3.0, -2.0, 3.0))
        m += bone_horn((b[0], b[1] + 1.0, b[2] - 1.0), (b[0] + side * 7.0, b[1] - 2.0, b[2] + 14.0), 2.2, SUN_GOLD, bend=(side * 2.0, 0.0, 0.0))
    c = at_skull(0, 7.0, 2.6)
    m += sphere((c[0], c[1] + 0.4, c[2]), (3.0, 1.2, 3.0), 6, 4, SUN_GOLD_DARK)
    m += glowing(sphere((c[0], c[1] + 1.2, c[2]), (2.0, 0.9, 2.0), 6, 4, SUN_CORE))
    return m


def aurelion_scales():
    m = Mesh()
    m += column([(SHOULDER_Z - 2.0, 14.6, 8.8, 0, 0), (SHOULDER_Z - 12.0, 13.0, 8.2, 0, 0), (HIP_Z + 6.0, 11.8, 7.8, 0, 0)], 10, SUN_FEATHER_DARK)
    m += scale_rows(SHOULDER_Z - 4.0, HIP_Z + 8.0, 6, SUN_WHITE, SUN_FEATHER, edge=SUN_GOLD)
    # A great gold sun at the heart: a disc, a ring of rays, a bright core.
    c = front(43.0, 2.8)
    m += sphere(c, (6.2, 1.6, 6.2), 8, 4, SUN_GOLD)
    for k in range(12):
        a = math.radians(k * 30)
        m += glowing(cone((c[0] + 6.0 * math.sin(a), c[1] + 0.6, c[2] + 6.0 * math.cos(a)),
                          (c[0] + 10.6 * math.sin(a), c[1] + 0.8, c[2] + 10.6 * math.cos(a)), 1.5, 4, SUN_GOLD if k % 2 else SUN_WHITE))
    m += glowing(sphere((c[0], c[1] + 1.2, c[2]), (3.6, 0.9, 3.6), 7, 4, SUN_CORE))
    m += torso_band(HIP_Z + 1.2, HIP_Z + 4.4, 2.5, SUN_GOLD_DARK)
    for side in (-1, 1):
        m += pauldron(side, SUN_GOLD, 1.7, SUN_WHITE, layers=3)
        x = side * (SHOULDER_X + 2.0)
        for k in range(4):
            m += glowing(cone((x + side * k * 1.4, 0.4, SHOULDER_Z + 5.0), (x + side * (3.0 + k * 3.6), 0.4, SHOULDER_Z + 15.0 - k * 2.4), 1.8, 4,
                              SUN_WHITE if k % 2 else SUN_GOLD))
    # Great wings of feathers, three tiers, white over gold, spreading wide behind him.
    m += _wing(SUN_FEATHER, SUN_FEATHER_DARK, 2.0, 37, bottom=2.0)
    for tier, (spreadx, z0, color) in enumerate(((6.0, 54.0, SUN_WHITE), (9.0, 46.0, SUN_FEATHER), (12.0, 38.0, SUN_GOLD))):
        for k in range(6):
            sx = (-1, 1)[k % 2]
            x = sx * (spreadx + (k // 2) * 5.0)
            m += cone((x * 0.5, -11.4, z0), (max(-35.0, min(35.0, x * 2.6)), -12.4, 8.0 + tier * 6.0 + (k // 2) * 4.0), 2.4, 4, color)
    # Wings spread (art review 2026-11-10): an arm of gold from each shoulder blade up and out, and long flight
    # feathers fanning from it, so he reads as winged from every side.
    for side in (-1, 1):
        root = (side * 5.0, -10.5, SHOULDER_Z - 4.0)
        elbow = (side * 26.0, -12.0, SHOULDER_Z + 30.0)
        wrist = (side * 44.0, -12.5, SHOULDER_Z + 22.0)
        m += tube([root, elbow, wrist], [3.0, 2.4, 1.4], 5, SUN_GOLD)
        arm = [root, elbow, wrist]
        for k in range(12):
            t = k / 11.0
            seg = 0 if t < 0.5 else 1
            u = t * 2.0 - seg
            b = tuple(arm[seg][i] + (arm[seg + 1][i] - arm[seg][i]) * u for i in range(3))
            tip = (b[0] + side * (3.0 + 17.0 * t), -13.0 - t, b[2] - 46.0 + 22.0 * t)
            m += cone(b, tip, 3.0, 4, (SUN_WHITE, SUN_FEATHER, SUN_GOLD)[k % 3])
        for k in range(6):  # short covert feathers over the arm
            u = k / 5.0
            b = tuple(elbow[i] + (wrist[i] - elbow[i]) * u for i in range(3))
            m += cone((b[0], b[1] - 0.8, b[2] + 1.0), (b[0] + side * 4.0, b[1] - 1.2, b[2] - 14.0), 2.0, 4, SUN_GOLD)
        m += glowing(sphere(wrist, (2.0, 2.0, 2.0), 5, 3, SUN_CORE))
    return m


def aurelion_gauntlets():
    return _gauntlet(SUN_FEATHER_DARK, SUN_WHITE, SUN_GOLD, SUN_GOLD, glow=True, size=(6.6, 6.0))


def aurelion_greaves(frame):
    def hang(h):
        m = ragged_skirt(HIP_Z + 3.0, KNEE_Z + 2.0, (13.0, 9.8), (16.0, 12.8), SUN_WHITE, n=12, depth=3.0, seed=6, rows=3)
        for k in range(12):
            a = math.radians(k * 30)
            m += glowing(sphere((16.2 * math.sin(a), 0.3 + 12.6 * math.cos(a), KNEE_Z + 1.0), (1.2, 0.6, 1.2), 4, 2, SUN_GOLD))
        return m
    return _legs(frame, SUN_FEATHER, SUN_WHITE, SUN_GOLD, SUN_FEATHER_DARK, SUN_GOLD, SUN_GOLD, SUN_FEATHER, hang, glow_claw=True, spike=SUN_GOLD)


# --- The sets (armor.py merges these) ---

DRAGONKIN_BOSS_SETS = ["skaldrake", "emberquill", "ossuun", "vael", "aurelion"]


def _set(name):
    return {"helm": (name + "_crown", globals()[name + "_crown"]), "chest": (name + "_scales", globals()[name + "_scales"]),
            "gloves": (name + "_gauntlets", globals()[name + "_gauntlets"]), "pants": (name + "_greaves", globals()[name + "_greaves"])}


SETS = {n: _set(n) for n in DRAGONKIN_BOSS_SETS}

DYES = {}
