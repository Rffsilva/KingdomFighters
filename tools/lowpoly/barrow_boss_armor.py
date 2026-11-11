"""The Barrowfields bosses' armor (docs/design/barrowfields.md): a head piece and a body piece for each of the
four field bosses and Morwen, on the skeleton's body like the Graveyard bosses (grave_boss_armor.py), so the
shapes are big, simple and chunky. Hands and legs stay the soldiers' bone.

  choir_*         the Hollow Choir: a faded choirmaster's hood with a ring of four tiny skulls; a cream
                  surplice over a black cassock, a violet stole hung with four skulls
  knell_*         Knell, the gravedigger: a wide brimmed hat and a mud-caked coat with a bell on a chain
  marrow_*        Sir Marrow-and-Wren: a cavalier hat with a long white plume, a faded blue doublet, lace
                  and a short cape
  cartographer_*  the Bone Cartographer: a scholar's cap with a glowing lens, an ink-black coat, a satchel
                  of scrolls and a brass compass at the chest
  morwen_*        Morwen, the Hollow Queen: a ring of hollow light over a veiled crown of spikes, a black
                  gown with a boned bodice and a long ash train

armor.py merges SETS from here. Skeletons have no hair, so nothing is added to HIDE_HAIR.
"""
import math

from grave_boss_armor import *  # noqa: F401,F403 (the helpers, shapes, colors and the human's measures)
from grave_boss_armor import _cut_front, at_skull, bone_horn, glowing, head_band, tatter, torso_ring
from boss_armor import ragged_skirt, strip

# --- Colors ---
CREAM = "#d8d0b4"
CREAM_DARK = "#a8a088"
CASSOCK = "#1d1c24"
CASSOCK_LIGHT = "#34323f"
STOLE = "#5a3a86"
STOLE_LIGHT = "#8062b0"
MUD = "#4a3a2c"
MUD_DARK = "#2e241b"
MUD_LIGHT = "#6e5740"
BRASS = "#b9923c"
BRASS_DARK = "#7e6224"
FADED_BLUE = "#3d5578"
FADED_BLUE_DARK = "#26364f"
FADED_BLUE_LIGHT = "#5f7ea6"
LACE = "#e9e4d2"
PLUME = "#f2eee0"
PLUME_SHADE = "#c7c1ab"
INK = "#14121c"
INK_LIGHT = "#2c2a3e"
INK_GLOW = "#6fd6ff"
PARCHMENT = "#cdb98a"
PARCHMENT_DARK = "#9a8860"
HOLLOW_LIGHT = "#d8f4ff"
HOLLOW_LIGHT_DARK = "#7fb8d8"
GOWN = "#15131c"
GOWN_LIGHT = "#2a2736"
ASH = "#8a8794"


def skull_charm(c, size=1.0, rot=0.0):
    """A tiny skull ornament, facing front."""
    m = sphere(c, (2.2 * size, 1.9 * size, 2.3 * size), 5, 3, OSSEOUS)
    m += box((c[0], c[1] + 0.2 * size, c[2] - 2.0 * size), (2.4 * size, 1.8 * size, 1.4 * size), OSSEOUS_SHADE)
    for sx in (-1, 1):
        m += sphere((c[0] + sx * 0.9 * size, c[1] + 1.5 * size, c[2] + 0.3 * size), (0.65 * size, 0.4 * size, 0.7 * size),
                    3, 2, HOLLOW)
    return m


# =====================================================================
# The Hollow Choir
# =====================================================================

def choir_hood():
    """A tall faded cream hood, cut open at the face, a ring of four tiny skulls round the brow, a black
    lining and a ragged tail down the back."""
    rx, ry = H.skull_radius(hz(0), 3.0)
    rings = [ring(0, -1.0, NECK_Z - 2.5, 13.2, 9.6, 10), ring(0, -1.4, hz(-6), rx + 1.0, ry + 0.9, 10),
             ring(0, -0.8, hz(3), rx + 0.8, ry + 0.7, 10), ring(0, -1.2, hz(9), rx - 0.8, ry - 0.7, 10)]
    m = loft(rings, CREAM, cap_bottom=False, cap_top=False)
    m = _cut_front(m, hz(-6.5), hz(5.8), 52).jitter(0.25, 6)
    # A rounded peak.
    m += tube([(0, -1.4, hz(8.5)), (0, -2.0, hz(14.0)), (0, -4.0, hz(19.0)), (0, -8.0, hz(20.0))],
              [rx - 1.2, 5.4, 3.6, 0.0], 7, CREAM).jitter(0.25, 9)
    for side in (-1, 1):
        m += tube([at_skull(side * 56, 6.0, 3.4), at_skull(side * 60, 0.0, 3.5), at_skull(side * 64, -6.4, 3.3)],
                  [1.7, 1.8, 1.6], 4, CASSOCK)
    m += tube([at_skull(-55, 6.2, 3.4), at_skull(-28, 6.6, 3.6), at_skull(0, 6.8, 3.7), at_skull(28, 6.6, 3.6),
               at_skull(55, 6.2, 3.4)], [1.6] * 5, 4, CASSOCK)
    # The band and the four little skulls that sing.
    m += head_band(6.6, 7.8, 3.4, STOLE)
    for k, a in enumerate((-70, -24, 24, 70)):
        m += skull_charm(at_skull(a, 7.2, 5.0), 1.1)
        m += sphere(at_skull(a, 9.6, 3.2), (0.9, 0.9, 0.9), 4, 2, STOLE_LIGHT)
    # Cloth tails behind.
    for x, ln in ((-7.0, 18), (0.0, 24), (7.0, 16)):
        m += tatter(x, -10.4, NECK_Z + 2.0, ln, 6.0, CREAM_DARK, seed=int(x) + 3, thick=0.9)
    return m


def choir_surplice():
    """A black cassock to the floor and over it a short cream surplice with a ragged hem, a long violet stole
    down the front hung with four skulls, a rope belt and bone buttons."""
    m = torso(CASSOCK, pad=1.2)
    m += ragged_skirt(HIP_Z + 5, 6.0, (12.8, 9.0), (15.6, 13.0), CASSOCK, n=12, depth=6.0, seed=4, back=1.1)
    # The surplice: wide at the hem, cut in rags, stopping at the hip.
    m += ragged_skirt(SHOULDER_Z - 4.0, HIP_Z - 4.0, (14.6, 9.6), (17.4, 12.6), CREAM, n=12, depth=5.0, seed=1, rows=3)
    m += column([(SHOULDER_Z + 0.5, 15.2, 9.2, 0, 0), (SHOULDER_Z + 3.4, 11.0, 7.4, 0, 0),
                 (SHOULDER_Z + 4.8, 6.4, 5.0, 0, -0.6)], 10, CREAM_DARK)
    # The stole: two violet bands falling from the neck, gold trim, skulls hanging along it.
    for side in (-1, 1):
        x = side * 4.6
        m += box((x, front(30.0, 2.2)[1], 38.0), (4.4, 1.2, 40.0), STOLE, top_scale=(1.0, 1.0))
        m += box((x + side * 2.0, front(30.0, 2.5)[1], 38.0), (0.8, 1.4, 40.0), TRIM_GOLD)
    for z in (46.0, 38.0, 30.0, 22.0):
        m += skull_charm((0, front(z, 3.8)[1], z), 1.3)
    # The belt of rope, and bone buttons down the cassock.
    m += torso_band(HIP_Z + 2.0, HIP_Z + 4.0, 2.4, BRASS_DARK)
    for z in (50.0, 44.0, 38.0, 32.0, 26.0):
        m += sphere((0, front(z, 1.6)[1], z), (0.9, 0.6, 0.9), 4, 2, OSSEOUS)
    # Pauldrons of cloth, a back panel with a faded cross.
    for side in (-1, 1):
        m += pauldron(side, CREAM_DARK, 1.0, CASSOCK, layers=2)
    m += strip(0, -10.4, SHOULDER_Z, 10.0, 12.0, CREAM_DARK, points=3, thick=1.0, seed=2)
    m += glowing(box((0, -11.0, 34.0), (1.0, 0.6, 14.0), HOLLOW_LIGHT_DARK))
    m += glowing(box((0, -11.0, 38.0), (8.0, 0.6, 1.0), HOLLOW_LIGHT_DARK))
    return m


# =====================================================================
# Knell
# =====================================================================

def knell_hat():
    """A wide brimmed, battered gravedigger's hat: a mud brown crown with a dent, a drooping brim, a
    black band with a buckle and a hanging rag."""
    rx, ry = H.skull_radius(hz(6), 1.5)
    m = column([(hz(5.0), rx + 1.8, ry + 1.6, 0, -0.4), (hz(15.0), rx + 0.6, ry + 0.5, 0, -0.4),
                (hz(17.2), rx - 1.8, ry - 1.6, 0, -0.4), (hz(17.2), 0, 0, 0, -0.4)], 12, MUD).jitter(0.25, 4)
    # The brim: a flat wide disc, drooping at the edge.
    m += column([(hz(5.4), rx + 11.0, ry + 10.0, 0, -0.4), (hz(5.0), rx + 12.4, ry + 11.4, 0, -0.4),
                 (hz(3.6), rx + 12.6, ry + 11.6, 0, -0.4)], 14, MUD_DARK).jitter(0.3, 8)
    m += column([(hz(5.6), rx + 2.0, ry + 1.8, 0, -0.4), (hz(5.4), rx + 11.0, ry + 10.0, 0, -0.4)], 14, MUD)
    m += head_band(6.0, 8.4, 2.6, CASSOCK)
    m += box(at_skull(0, 7.2, 4.0), (3.4, 1.0, 3.2), BRASS)
    m += box(at_skull(0, 7.2, 4.5), (1.8, 0.8, 1.6), BRASS_DARK)
    # A tear in the crown and a dangling rag.
    m += box(at_skull(40, 12.0, 0.6), (3.0, 1.0, 2.2), MUD_DARK)
    m += tatter(8.0, -9.0, hz(5.0), 12, 4.0, MUD_DARK, seed=3, thick=0.8)
    return m


def knell_coat():
    """A heavy mud-caked long coat with a high collar, rope across the chest, a bell on a chain at the
    chest, a short shoulder cape and a shovel loop on the back."""
    m = torso(MUD, pad=1.4)
    m += ragged_skirt(HIP_Z + 6, 4.0, (13.0, 9.2), (16.0, 13.4), MUD, n=12, depth=7.0, seed=2, back=1.2)
    m += ragged_skirt(HIP_Z + 3, 8.0, (13.4, 9.6), (15.2, 14.2), MUD_DARK, n=10, depth=5.0, seed=7, cy=-1.6)
    # Mud to the knee.
    m += column([(HIP_Z - 6, 15.4, 12.2, 0, 0), (HIP_Z - 14, 16.2, 13.0, 0, 0)], 12, MUD_DARK).jitter(0.35, 3)
    # The shoulder cape and the collar.
    m += column([(SHOULDER_Z + 0.5, 15.8, 9.8, 0, 0), (SHOULDER_Z + 3.8, 11.6, 7.8, 0, 0),
                 (SHOULDER_Z + 5.2, 6.6, 5.2, 0, -0.6)], 10, MUD_LIGHT).jitter(0.3, 7)
    for k in range(10):
        a = math.radians(-150 + k * 33)
        m += cone((15.0 * math.sin(a), 8.8 * math.cos(a), SHOULDER_Z + 0.6),
                  (16.4 * math.sin(a), 9.6 * math.cos(a), SHOULDER_Z - 7.0 - 3.0 * (k % 3)), 3.2, 3, MUD, squash=0.5)
    # Rope across the chest and a belt with a hook.
    m += tube([torso_ring(SHOULDER_Z - 6, 2.4, -80), torso_ring(SHOULDER_Z - 14, 2.8, -20), torso_ring(SHOULDER_Z - 22, 2.8, 30),
               torso_ring(SHOULDER_Z - 30, 2.4, 80)], [1.1] * 4, 4, PARCHMENT_DARK)
    m += torso_band(HIP_Z + 2.0, HIP_Z + 4.4, 2.6, CASSOCK)
    m += box(front(HIP_Z + 3.2, 3.2), (3.4, 1.4, 3.0), BRASS)
    # The bell: on a chain from the collar to the chest.
    m += tube([(0, front(51.0, 2.4)[1], 52.0), (0, front(44.0, 3.6)[1], 44.0)], [0.5, 0.5], 3, BRASS_DARK)
    m += cone((0, front(40.0, 4.4)[1], 42.0), (0, front(40.0, 5.2)[1], 33.0), 4.6, 7, BRASS)
    m += column([(33.0, 4.6, 4.2, 0, front(33.0, 4.4)[1]), (32.0, 4.8, 4.4, 0, front(33.0, 4.4)[1])], 7, BRASS_DARK)
    m += sphere((0, front(31.0, 4.4)[1], 31.0), (1.4, 1.4, 1.4), 4, 2, BRASS_DARK)
    # Pauldrons of mud-stiff leather, the shovel loop on the back.
    for side in (-1, 1):
        m += pauldron(side, MUD_DARK, 1.0, MUD_LIGHT, layers=2)
    m += box((0, -11.4, 30.0), (3.0, 1.2, 28.0), CASSOCK)
    m += box((0, -11.8, 40.0), (7.0, 1.6, 2.0), BRASS_DARK)
    return m


# =====================================================================
# Sir Marrow-and-Wren
# =====================================================================

def marrow_plume():
    """A cavalier's hat: a faded blue crown and a rolled brim pinned up at the side, a gold band and a
    huge white plume sweeping back, a small wren perched at the brim."""
    rx, ry = H.skull_radius(hz(6), 1.5)
    m = column([(hz(5.0), rx + 1.6, ry + 1.4, 0, -0.4), (hz(13.0), rx + 0.4, ry + 0.3, 0, -0.4),
                (hz(14.4), rx - 1.8, ry - 1.6, 0, -0.4), (hz(14.4), 0, 0, 0, -0.4)], 12, FADED_BLUE).jitter(0.2, 5)
    m += column([(hz(5.4), rx + 8.6, ry + 7.8, 0, -0.4), (hz(5.0), rx + 9.8, ry + 8.8, 0, -0.4),
                 (hz(4.0), rx + 9.4, ry + 8.4, 0, -0.4)], 14, FADED_BLUE_DARK).jitter(0.25, 9)
    m += column([(hz(5.6), rx + 1.8, ry + 1.6, 0, -0.4), (hz(5.4), rx + 8.6, ry + 7.8, 0, -0.4)], 14, FADED_BLUE)
    m += head_band(5.6, 7.6, 2.4, TRIM_GOLD)
    # A brooch pinning the brim up, and a pearl.
    c = at_skull(-70, 7.0, 3.2)
    m += sphere(c, (2.6, 1.4, 2.6), 5, 3, TRIM_GOLD)
    m += glowing(sphere((c[0] - 0.6, c[1] + 1.0, c[2]), (1.1, 0.7, 1.1), 4, 2, HOLLOW_LIGHT))
    # The plume: a long sweep of feathers, base at the brooch, tips curling behind the shoulder.
    base = at_skull(-70, 9.5, 3.0)
    for k, (lift, back, drop, r) in enumerate(((10.0, 6.0, 4.0, 3.2), (12.0, 10.0, 0.0, 3.0), (9.0, 14.0, -6.0, 2.8),
                                                (6.0, 16.0, -12.0, 2.4))):
        tip = (base[0] - 2.0 - k * 0.9, base[1] - back, base[2] + drop)
        mid = (base[0] - 1.0 - k * 0.5, base[1] - back * 0.45, base[2] + lift)
        m += tube([base, mid, tip], [r, r * 1.1, 0.0], 5, PLUME if k % 2 == 0 else PLUME_SHADE).jitter(0.2, 5 + k)
    # The wren, perched on the brim: a round brown body, a cocked tail.
    w = at_skull(60, 4.6, 8.0)
    m += sphere(w, (2.6, 2.2, 2.2), 5, 3, "#8a5a36")
    m += sphere((w[0] + 0.4, w[1] + 2.2, w[2] + 1.6), (1.4, 1.2, 1.3), 4, 3, "#a06a40")
    m += cone((w[0] + 0.4, w[1] + 3.2, w[2] + 1.6), (w[0] + 0.4, w[1] + 5.6, w[2] + 1.2), 0.5, 3, "#c8943a")
    m += cone((w[0] - 1.2, w[1] - 1.8, w[2] + 0.8), (w[0] - 1.6, w[1] - 5.0, w[2] + 3.6), 0.9, 3, "#6e4326")
    return m


def marrow_doublet():
    """A faded blue fencing doublet with a gold button line, a stiff lace collar, slashed shoulders, a short
    cape on one shoulder and a basket-hilt sash."""
    m = torso(FADED_BLUE, pad=1.3)
    m += ragged_skirt(HIP_Z + 3, 6.0, (12.6, 8.8), (14.4, 11.6), FADED_BLUE_DARK, n=12, depth=4.0, seed=3, back=1.05)
    # The button line and the waist.
    for z in (50.0, 45.0, 40.0, 35.0, 30.0, 25.0):
        m += sphere((0, front(z, 1.6)[1], z), (1.0, 0.7, 1.0), 4, 2, TRIM_GOLD)
    m += strip(0, front(32.0, 1.4)[1], 52.0, 14.0, 2.0, TRIM_GOLD_DARK, points=1, thick=0.6)
    m += torso_band(HIP_Z + 3.0, HIP_Z + 5.0, 2.4, FADED_BLUE_DARK)
    # The lace collar: a ruff of points all round the neck.
    for k in range(14):
        a = math.radians(k * 360 / 14)
        m += cone((7.2 * math.sin(a), 5.0 * math.cos(a) - 0.4, SHOULDER_Z + 4.6),
                  (10.2 * math.sin(a), 7.0 * math.cos(a) - 0.4, SHOULDER_Z + 3.4 + (k % 2) * 1.4), 1.6, 3, LACE, squash=0.6)
    m += column([(SHOULDER_Z + 3.8, 8.0, 5.6, 0, -0.4), (SHOULDER_Z + 5.0, 7.0, 5.0, 0, -0.4)], 10, LACE)
    # Slashed puffed shoulders.
    for side in (-1, 1):
        x = side * (SHOULDER_X + 1.0)
        m += sphere((x, 0.4, SHOULDER_Z + 0.4), (7.0, 6.2, 5.6), 6, 4, FADED_BLUE_LIGHT)
        for dz in (-2.0, 0.6, 3.0):
            m += box((x, 5.4, SHOULDER_Z + dz), (5.4, 1.0, 0.8), FADED_BLUE_DARK)
    # The short cape on the left shoulder and the sash.
    m += cape(FADED_BLUE_DARK, top=SHOULDER_Z + 1.0, bottom=22.0, spread=0.7, rows=5, cols=6, back=1.0, seed=5)
    m += tube([torso_ring(SHOULDER_Z - 4, 2.6, 70), torso_ring(SHOULDER_Z - 16, 3.0, 30), torso_ring(HIP_Z + 6, 3.0, -20),
               torso_ring(HIP_Z + 1, 3.0, -50)], [1.6] * 4, 4, TRIM_GOLD_DARK)
    m += sphere(torso_ring(HIP_Z + 2, 4.0, -50), (3.0, 1.4, 3.0), 5, 3, TRIM_GOLD)
    return m


# =====================================================================
# The Bone Cartographer
# =====================================================================

def cartographer_cowl():
    """A flat scholar's cap over an ink-black cowl, a brass-rimmed lens swung over one socket glowing cold
    blue, a pen feather in the band and a rolled map tucked behind."""
    rx, ry = H.skull_radius(hz(0), 3.0)
    rings = [ring(0, -1.0, NECK_Z - 2.5, 13.0, 9.4, 10), ring(0, -1.4, hz(-6), rx + 1.0, ry + 0.9, 10),
             ring(0, -0.8, hz(3), rx + 0.8, ry + 0.7, 10), ring(0, -1.2, hz(9), rx - 0.6, ry - 0.5, 10)]
    m = loft(rings, INK, cap_bottom=False, cap_top=False)
    m = _cut_front(m, hz(-6.5), hz(5.8), 50).jitter(0.25, 6)
    # The flat cap.
    m += column([(hz(7.0), rx + 2.4, ry + 2.2, 0, -0.4), (hz(10.0), rx + 3.6, ry + 3.2, 0, -0.4),
                 (hz(11.0), rx + 2.6, ry + 2.4, 0, -0.4), (hz(11.0), 0, 0, 0, -0.4)], 12, INK_LIGHT)
    m += head_band(6.6, 7.8, 3.2, BRASS_DARK)
    # The lens over the right socket: a brass ring on an arm, glowing glass.
    c = at_skull(-22, 1.0, 4.4)
    m += tube([(c[0], c[1], c[2] - 0.2), (c[0] - 1.0, c[1] - 0.4, c[2] - 0.2)], [2.6, 2.6], 10, BRASS)
    m += glowing(sphere((c[0], c[1] + 0.8, c[2]), (2.0, 0.6, 2.0), 6, 3, INK_GLOW))
    m += tube([at_skull(-40, 3.0, 3.6), at_skull(-60, 5.0, 3.8)], [0.5, 0.5], 3, BRASS_DARK)
    # The pen feather in the band and the map behind.
    m += bone_horn(at_skull(50, 7.4, 3.0), (at_skull(50, 7.4, 3.0)[0] + 3.0, at_skull(50, 7.4, 3.0)[1] - 3.0,
                                              at_skull(50, 7.4, 3.0)[2] + 16.0), 1.4, PLUME, bend=(2.0, -2.0, 0.0))
    m += tube([(-6.0, -10.0, NECK_Z + 4.0), (6.0, -10.0, NECK_Z + 4.0)], [2.8, 2.8], 8, PARCHMENT)
    m += glowing(tube([(-6.4, -10.0, NECK_Z + 4.0), (-6.5, -10.0, NECK_Z + 4.0)], [2.2, 2.2], 8, INK_GLOW))
    return m


def cartographer_coat():
    """An ink-black long coat, a brass compass hung at the chest, a satchel on a strap with scrolls sticking
    out, a map tacked across the back and ink drips on the hem."""
    m = torso(INK, pad=1.3)
    m += ragged_skirt(HIP_Z + 5, 4.0, (12.8, 9.0), (15.8, 13.2), INK, n=12, depth=6.0, seed=5, back=1.15)
    m += ragged_skirt(HIP_Z + 2, 8.0, (13.2, 9.4), (15.0, 14.0), INK_LIGHT, n=10, depth=5.0, seed=8, cy=-1.6)
    # Ink drips: glowing blue stripes on the hem.
    for k in range(7):
        a = math.radians(-120 + k * 40)
        m += glowing(box((14.4 * math.sin(a), 11.0 * math.cos(a), 10.0), (1.0, 0.8, 4.0 + (k % 3) * 2.0), INK_GLOW))
    # The collar and the shoulders.
    m += column([(SHOULDER_Z + 0.5, 15.4, 9.4, 0, 0), (SHOULDER_Z + 3.6, 11.2, 7.6, 0, 0),
                 (SHOULDER_Z + 5.0, 6.4, 5.0, 0, -0.6)], 10, INK_LIGHT)
    for side in (-1, 1):
        m += pauldron(side, INK_LIGHT, 1.0, BRASS_DARK, layers=2)
    # The compass at the chest: brass ring, glass, a needle.
    c = (0, front(42.0, 4.0)[1], 42.0)
    m += tube([(c[0], c[1], c[2]), (c[0], c[1] + 1.4, c[2])], [4.8, 4.8], 12, BRASS).rot("x", 90, about=c)
    m += glowing(sphere((c[0], c[1] + 1.4, c[2]), (3.4, 0.5, 3.4), 7, 3, INK_GLOW))
    m += box((c[0], c[1] + 2.0, c[2]), (0.8, 0.6, 5.6), "#c8402e").rot("y", 28, about=c)
    m += tube([(0, front(51.0, 2.2)[1], 52.0), (0, c[1], c[2] + 4.8)], [0.5, 0.5], 3, BRASS_DARK)
    # The satchel at the hip, strap across, scrolls sticking out.
    sc = (-12.0, 3.0, HIP_Z + 4.0)
    m += box(sc, (9.0, 4.0, 10.0), MUD)
    m += box((sc[0], sc[1] + 2.2, sc[2] + 3.0), (9.4, 1.0, 4.0), MUD_DARK)
    for dx, dz in ((-2.0, 9.0), (1.0, 11.0), (3.0, 8.0)):
        m += tube([(sc[0] + dx, sc[1], sc[2] + 4.0), (sc[0] + dx + 0.6, sc[1], sc[2] + dz + 4.0)], [1.3, 1.3], 6, PARCHMENT)
    m += tube([torso_ring(SHOULDER_Z - 2, 2.6, 60), torso_ring(SHOULDER_Z - 16, 3.0, 20), torso_ring(HIP_Z + 8, 3.0, -30),
               (sc[0] + 3.0, sc[1] + 1.0, sc[2] + 4.0)], [1.0] * 4, 4, MUD_DARK)
    # A map tacked across the back, its lines lit.
    m += box((0, -11.6, 36.0), (16.0, 0.8, 18.0), PARCHMENT)
    for dz in (-5.0, 0.0, 5.0):
        m += glowing(box((0, -12.1, 36.0 + dz), (12.0 - abs(dz), 0.4, 0.7), INK_GLOW))
    m += glowing(box((2.0, -12.1, 36.0), (0.7, 0.4, 12.0), INK_GLOW))
    return m


# =====================================================================
# Morwen, the Hollow Queen
# =====================================================================

def morwen_crown():
    """A veil of ash grey, a crown of tall thin spikes of black iron and over it, floating, a great ring of
    hollow light, a cold stone in the brow."""
    rx, ry = H.skull_radius(hz(0), 3.0)
    rings = [ring(0, -1.0, NECK_Z - 2.5, 13.4, 9.8, 10), ring(0, -1.4, hz(-6), rx + 1.0, ry + 0.9, 10),
             ring(0, -0.8, hz(3), rx + 0.8, ry + 0.7, 10), ring(0, -1.2, hz(8), rx - 1.0, ry - 0.9, 10)]
    m = loft(rings, GOWN, cap_bottom=False, cap_top=False)
    m = _cut_front(m, hz(-6.5), hz(5.8), 52).jitter(0.25, 6)
    m += head_band(6.4, 8.0, 3.2, GOWN_LIGHT)
    m += head_band(7.8, 8.6, 3.4, ASH)
    # Tall thin spikes of black iron, longer at the back, with a pale tip.
    n = 11
    for k in range(n):
        a = 360.0 * k / n + 12.0
        away = abs(((a + 180) % 360) - 180)
        ln = 10.0 + 16.0 * (away / 180.0) + (3.0 if k % 2 else 0.0)
        base = at_skull(a, 8.0, 2.0)
        out = (math.sin(math.radians(a)), math.cos(math.radians(a)))
        tip = (base[0] + out[0] * 2.0, base[1] + out[1] * 2.0, base[2] + ln)
        m += cone(base, tip, 1.7, 4, GOWN_LIGHT)
        m += glowing(cone((tip[0], tip[1], tip[2] - 2.0), (tip[0], tip[1], tip[2] + 1.0), 0.8, 3, HOLLOW_LIGHT_DARK))
    # The ring of hollow light: a thin glowing torus-like band above the crown, tilted a little.
    ringm = Mesh()
    pts = [(9.0 * math.sin(math.radians(t)), 9.0 * math.cos(math.radians(t)) - 0.4, hz(30.0)) for t in range(0, 361, 30)]
    ringm += glowing(tube(pts, [1.5] * len(pts), 5, HOLLOW_LIGHT))
    pts2 = [(7.6 * math.sin(math.radians(t)), 7.6 * math.cos(math.radians(t)) - 0.4, hz(30.0)) for t in range(0, 361, 30)]
    ringm += glowing(tube(pts2, [0.8] * len(pts2), 4, HOLLOW_LIGHT_DARK))
    m += ringm
    for t in range(0, 360, 90):
        a = math.radians(t)
        m += glowing(tube([(9.0 * math.sin(a), 9.0 * math.cos(a) - 0.4, hz(30.0)), at_skull(t, 12.0, 2.6)], [0.6, 0.6], 3,
                          HOLLOW_LIGHT_DARK))
    # The stone in the brow.
    c = at_skull(0, 7.2, 3.0)
    m += glowing(sphere((c[0], c[1] + 0.6, c[2]), (1.8, 1.0, 2.4), 4, 3, HOLLOW_LIGHT))
    # A veil of ash hanging from the band behind, and ash cloth at the sides.
    for x, ln in ((-8.0, 22), (-3.0, 28), (3.0, 26), (8.0, 20)):
        m += tatter(x, -10.4, NECK_Z + 2.0, ln, 5.4, ASH, seed=int(x) + 3, thick=0.8)
    return m


def morwen_gown():
    """A black gown to the floor with a long ragged ash train, a boned bodice (ribs of pale bone over black),
    a wide cold collar of spikes and a cold light in the chest."""
    m = torso(GOWN, pad=1.3)
    m += ragged_skirt(HIP_Z + 5, 2.0, (12.8, 9.0), (17.4, 15.0), GOWN, n=14, depth=7.0, seed=3, back=1.35)
    m += ragged_skirt(HIP_Z + 2, 6.0, (13.2, 9.4), (16.0, 15.8), GOWN_LIGHT, n=12, depth=6.0, seed=6, cy=-1.8, back=1.2)
    # The bodice's ribs.
    for z in (48.0, 43.0, 38.0, 33.0, 28.0):
        m += rib_arc(z, 2.0, 1.2, OSSEOUS, span=62, n=8, lift=1.0)
    m += box((0, front(38.0, 2.6)[1], 38.0), (1.4, 1.2, 24.0), OSSEOUS_SHADE)
    m += glowing(sphere((0, front(40.0, 3.2)[1], 40.0), (2.0, 0.8, 2.6), 5, 3, HOLLOW_LIGHT))
    m += torso_band(HIP_Z + 2.0, HIP_Z + 4.4, 2.4, ASH)
    # The collar: a fan of black spikes standing up behind the head, a cold glow at their feet.
    for k in range(9):
        a = math.radians(-100 + k * 25)
        m += cone((9.0 * math.sin(a), -6.0 - 3.0 * math.cos(a), SHOULDER_Z + 3.0),
                  (13.0 * math.sin(a), -9.0 - 4.0 * math.cos(a), SHOULDER_Z + 16.0 + 5.0 * math.cos(a * 1.2)), 2.2, 4, GOWN_LIGHT)
    m += glowing(column([(SHOULDER_Z + 3.0, 8.6, 6.4, 0, -4.4), (SHOULDER_Z + 3.8, 8.2, 6.0, 0, -4.4)], 10, HOLLOW_LIGHT_DARK))
    # Pauldrons of black iron with a pale rib spike.
    for side in (-1, 1):
        x = side * (SHOULDER_X + 1.6)
        m += pauldron(side, GOWN_LIGHT, 1.2, ASH, layers=2)
        m += bone_horn((x + side * 1.0, 0.6, SHOULDER_Z + 4.0), (x + side * 7.0, 0.6, SHOULDER_Z + 15.0), 2.2, OSSEOUS,
                       bend=(side * 1.6, 0.0, 0.0))
    # The train: long ragged ash strips from the back to the floor.
    for x, ln, seed in ((-9.0, 40, 1), (-4.0, 46, 3), (1.0, 44, 2), (6.0, 48, 4), (10.0, 38, 5)):
        m += tatter(x, -12.0, 40.0, ln, 5.4, ASH if seed % 2 else GOWN_LIGHT, seed=seed, thick=0.9)
    # A hollow clock face on the back, lit.
    m += glowing(slab([(5.0 * math.cos(math.radians(t)), 5.0 * math.sin(math.radians(t))) for t in range(0, 360, 30)], 0.7,
                       HOLLOW_LIGHT_DARK, axis="y", center=(0, -12.6, 40.0)))
    m += box((0, -13.0, 42.0), (0.7, 0.5, 4.0), GOWN)
    m += box((1.4, -13.0, 40.0), (3.0, 0.5, 0.7), GOWN)
    # The Hollow clock (art review 2026-11-11, on the gods' wide canvas): a great broken ring of bone stands behind
    # her, twelve ticks round it and two cold hands, so her outline is a clock face before it is a queen.
    cz, cy, rad = SHOULDER_Z + 14.0, -13.0, 40.0
    for k in range(24):
        if k in (4, 5, 17):  # the ring is broken
            continue
        a0, a1 = math.radians(k * 15), math.radians(k * 15 + 15)
        m += tube([(rad * math.sin(a0), cy, cz + rad * math.cos(a0)), (rad * math.sin(a1), cy, cz + rad * math.cos(a1))],
                  [1.9, 1.9], 4, OSSEOUS if k % 2 else OSSEOUS_SHADE)
    for k in range(12):
        a = math.radians(k * 30)
        ln = 7.0 if k % 3 == 0 else 4.0
        m += cone((rad * math.sin(a), cy, cz + rad * math.cos(a)), ((rad + ln) * math.sin(a), cy, cz + (rad + ln) * math.cos(a)), 1.8, 4, GOWN_LIGHT)
    for a_deg, ln in ((-38, 34.0), (64, 22.0)):
        a = math.radians(a_deg)
        m += glowing(tube([(0, cy - 0.6, cz), (ln * math.sin(a), cy - 0.6, cz + ln * math.cos(a))], [1.5, 0.3], 4, HOLLOW_LIGHT))
    m += glowing(sphere((0, cy - 0.6, cz), (2.4, 1.0, 2.4), 6, 3, HOLLOW_LIGHT_DARK))
    return m


# =====================================================================
# Hands and legs: one small recipe each, in the boss's own colors
# =====================================================================

def _gloves(sleeve, cuff_c, fist_c, trim, extra=None):
    """A sleeve to the elbow, two cuffs, a fist with a knuckle plate; `extra(m)` adds the boss's own detail."""
    m = arm_sleeve(sleeve, (6.2, 5.6))
    m += cuff(-4.4, 6.2, cuff_c, 1.8, 0.4)
    m += forearm(sleeve, (6.0, 5.6))
    for z in (-12.4, -15.0):
        m += cuff(z, 5.9, trim, 1.0, 0.5)
    m += fist(fist_c, 1.4)
    m += box((0, 4.8, FIST_Z + 0.8), (8.4, 2.2, 3.0), trim)
    if extra:
        m = extra(m)
    return m


def _legs(frame, thigh_c, shin_c, boot_c, trim, hips_c, hang=None, knee_c=None, toe=None):
    """Thigh and shin tubes, a knee cop, a boot, a pelvis and whatever hangs from the hips (`hang(hips)`)."""
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 7.2, 6.2, thigh_c)
        thigh += thigh_tube(side, 7.6, 6.6, trim, z0=KNEE_Z + 4.0, z1=KNEE_Z + 2.6)
        knee = sphere((x, 3.6, KNEE_Z + 0.5), (5.2, 3.6, 4.4), 6, 3, knee_c or shin_c)
        shin = shin_tube(side, 6.0, 5.0, shin_c) + knee
        shin += shin_tube(side, 6.4, 5.6, trim, z0=ANKLE_Z + 4.4, z1=ANKLE_Z + 2.8)
        foot = boot_mesh(boot_c, (9.6, 13.0, 7.0), toe=toe or trim)
        return thigh, shin, foot
    hips = H.pelvis(hips_c, 1.8)
    if hang:
        hips = hang(hips)
    return legs_piece(frame, per_leg, hips)


# The Hollow Choir: cream cuffs over black sleeves, a hem of cassock and rope.
def choir_cuffs():
    return _gloves(CASSOCK, CREAM, CREAM_DARK, STOLE,
                   lambda m: m + skull_charm((0, 5.0, -12.0), 0.9))


def choir_hem(frame):
    def hang(h):
        h += ragged_skirt(HIP_Z + 1, KNEE_Z - 2, (11.6, 8.6), (13.6, 10.8), CASSOCK, n=12, depth=4.0, seed=2)
        h += ring_band(HIP_Z + 1.4, HIP_Z + 3.4, 12.0, 9.0, BRASS_DARK)
        return h
    return _legs(frame, CASSOCK, CASSOCK, CASSOCK_LIGHT, CREAM_DARK, CASSOCK, hang)


# Knell: mud-stiff gloves, rope-wound shins, heavy boots.
def knell_gloves():
    def extra(m):
        for z in (-6.0, -9.0):
            m += tube([(-6.4, 0.6, z), (0, 6.6, z), (6.4, 0.6, z)], [0.8] * 3, 4, PARCHMENT_DARK)
        return m
    return _gloves(MUD, MUD_DARK, MUD_LIGHT, BRASS_DARK, extra)


def knell_boots(frame):
    def hang(h):
        h += strip(0, 9.4, HIP_Z + 2.0, KNEE_Z + 2.0, 12.0, MUD_DARK, points=3, thick=1.2, seed=4)
        h += strip(0, -9.2, HIP_Z + 2.0, KNEE_Z, 14.0, MUD, points=3, thick=1.1, seed=2)
        return h
    return _legs(frame, MUD, MUD_DARK, MUD_DARK, PARCHMENT_DARK, MUD, hang, toe=CASSOCK)


# Sir Marrow-and-Wren: lace cuffs on blue, breeches and tall boots with turned tops.
def marrow_cuffs():
    def extra(m):
        for z in (-8.0, -10.6):
            m += column([(z, 7.2, 6.6), (z - 2.4, 5.8, 5.4)], 10, LACE)
        return m
    return _gloves(FADED_BLUE, FADED_BLUE_DARK, FADED_BLUE_LIGHT, TRIM_GOLD, extra)


def marrow_breeches(frame):
    def hang(h):
        h += ring_band(HIP_Z + 1.4, HIP_Z + 3.4, 12.0, 9.0, TRIM_GOLD_DARK)
        h += strip(0, 9.8, HIP_Z + 3.0, HIP_Z - 8.0, 8.0, FADED_BLUE_DARK, points=2, thick=1.0, seed=1)
        return h
    return _legs(frame, FADED_BLUE, FADED_BLUE_DARK, MUD_DARK, LACE, FADED_BLUE_DARK, hang, knee_c=FADED_BLUE_LIGHT,
                 toe=BRASS_DARK)


# The Bone Cartographer: ink gloves with brass thimbles, ink-stained leggings.
def cartographer_gloves():
    def extra(m):
        for x in (-3.0, 0.0, 3.0):
            m += box((x, 5.2, FIST_Z + 2.2), (1.8, 1.8, 1.8), BRASS)
        m += glowing(box((0, 5.4, FIST_Z - 2.0), (6.0, 0.6, 0.7), INK_GLOW))
        return m
    return _gloves(INK, INK_LIGHT, INK_LIGHT, BRASS_DARK, extra)


def cartographer_leggings(frame):
    def hang(h):
        for k in range(5):
            a = math.radians(-100 + k * 50)
            h += glowing(box((11.0 * math.sin(a), 8.0 * math.cos(a), HIP_Z - 4.0), (0.9, 0.7, 5.0), INK_GLOW))
        h += strip(0, 9.6, HIP_Z + 2.0, KNEE_Z + 4.0, 8.0, INK_LIGHT, points=2, thick=1.0, seed=3)
        return h
    return _legs(frame, INK, INK, INK_LIGHT, BRASS_DARK, INK, hang)


# Morwen: black gauntlets with a pale ring, a split gown over bone greaves.
def morwen_gauntlets():
    def extra(m):
        m += glowing(tube([(0, 5.0, FIST_Z + 3.0), (0, 5.4, FIST_Z + 3.0)], [3.0, 3.0], 10, HOLLOW_LIGHT_DARK))
        for x in (-3.3, -1.1, 1.1, 3.3):
            m += cone((x, 5.6, FIST_Z + 0.8), (x, 9.0, FIST_Z + 1.4), 1.1, 4, GOWN_LIGHT)
        return m
    return _gloves(GOWN, GOWN_LIGHT, GOWN_LIGHT, ASH, extra)


def morwen_hem(frame):
    def hang(h):
        h += ragged_skirt(HIP_Z + 1, 2.0, (11.8, 8.8), (15.0, 12.8), GOWN, n=14, depth=6.0, seed=5, back=1.3)
        h += ring_band(HIP_Z + 1.4, HIP_Z + 3.4, 12.0, 9.0, ASH)
        return h
    return _legs(frame, OSSEOUS_SHADE, OSSEOUS, GOWN_LIGHT, ASH, GOWN, hang, toe=GOWN)


# --- The sets (armor.py merges these) ---

BARROW_BOSS_SETS = ["choir", "knell", "marrow", "cartographer", "morwen"]

SETS = {
    "choir": {"helm": ("choir_hood", choir_hood), "chest": ("choir_surplice", choir_surplice),
             "gloves": ("choir_cuffs", choir_cuffs), "pants": ("choir_hem", choir_hem)},
    "knell": {"helm": ("knell_hat", knell_hat), "chest": ("knell_coat", knell_coat),
             "gloves": ("knell_gloves", knell_gloves), "pants": ("knell_boots", knell_boots)},
    "marrow": {"helm": ("marrow_plume", marrow_plume), "chest": ("marrow_doublet", marrow_doublet),
               "gloves": ("marrow_cuffs", marrow_cuffs), "pants": ("marrow_breeches", marrow_breeches)},
    "cartographer": {"helm": ("cartographer_cowl", cartographer_cowl), "chest": ("cartographer_coat", cartographer_coat),
                     "gloves": ("cartographer_gloves", cartographer_gloves),
                     "pants": ("cartographer_leggings", cartographer_leggings)},
    "morwen": {"helm": ("morwen_crown", morwen_crown), "chest": ("morwen_gown", morwen_gown),
               "gloves": ("morwen_gauntlets", morwen_gauntlets), "pants": ("morwen_hem", morwen_hem)},
}

DYES = {}
