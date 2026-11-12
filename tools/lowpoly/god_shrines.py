"""The gods' shrines (specs/god-echoes.md step 2, Ricardo 2026-11-12): one small shrine a land, made by the god's
own race in its own materials round the god's one bold shape (the same shapes the soldiers wear,
race_soldier_armor.py). They stand in the camps as set dressing (`shrine_<race>` decor kinds in the regions' data,
drawn by WorldPainter._draw_shrine) and are never as big or as bright as a god: a prop a little taller than a fighter.

  shrine_goblin     a gold-painted hand nailed up on a scrap pole over a heap of offerings (coins, pots, a bone)
  shrine_skeleton   a broken stone clock arc on a plinth, its hour marks in Morwen's ice blue, candles at its foot
  shrine_orc        a horned bull skull on a post over a ring of fangs round a dark pit (Gor'Thak's maw)
  shrine_troll      a cairn of stones under an indigo mushroom cap, a cyan crystal grown out of its side
  shrine_demon      a black stele with Zul'Vahar's upright eye inlaid in ember orange, lash spikes over it
  shrine_dragonkin  Aurelion's sun disc held in a stone claw on a perch

The origin is the foot, in the middle; +y is toward the camera. tools/gen_terrain_art.py (`shrines`) renders them to
art/terrain/prop_shrine_<race>.png (SHRINES: canvas size and anchor, also in TerrainArt.PROP_ANCHORS).
"""
import math

import race_soldier_armor as R
from mesh import Mesh, box, cone, column, slab, sphere, tube  # noqa: F401

RUST = "#7a4a2a"
RUST_DARK = "#4a2c1a"
SCRAP = "#6a6a70"
WOOD_DARK = "#4e3826"
STONE = "#8d8f98"
STONE_DARK = "#5f616a"
OBSIDIAN = "#221a20"
OBSIDIAN_EDGE = "#3a2c34"
CANDLE = "#e8dcc0"
FLAME = "#ffb040"
COIN = "#e0ac34"
MOSS = "#4a6a3a"


def _flame(x, y, z, h=4.0):
    return tube([(x, y, z), (x, y, z + h)], [1.3, 0.0], 4, FLAME, glow=True)


def goblin():
    m = Mesh()
    # A heap of scrap and offerings at the foot.
    m += sphere((0, 0, 2.0), (16.0, 10.0, 4.0), 8, 2, RUST_DARK)
    for k, (x, y) in enumerate(((-11, 5), (9, 6), (-4, 9), (13, -2))):
        m += column([(3.0, 2.6, 2.6), (8.0, 3.0, 3.0), (9.0, 2.0, 2.0)], 6, ("#8a5a3a", "#6a6a70")[k % 2]).move(x, y, 0)
    for x, y in ((2, 9), (5, 11), (-8, 11), (-1, 12)):
        m += R._disc(x, 4.6, y, 1.8, 0.6, COIN, n=8).rot("x", 70, about=(x, y, 4.6))
    m += tube([(-14.0, 8.0, 5.0), (-4.0, 12.0, 5.5)], [1.2, 1.0], 4, R.BONE)
    m += sphere((-15.0, 8.0, 5.5), (1.8, 1.8, 1.8), 4, 2, R.BONE)
    # The scrap pole, leaning a little, with a crossbar lashed on.
    m += tube([(0.0, 0.0, 2.0), (1.5, 0.0, 30.0), (2.4, 0.0, 50.0)], [2.4, 2.1, 1.8], 5, RUST)
    m += box((1.8, 0.6, 40.0), (16.0, 1.6, 2.0), SCRAP)
    # The hand, palm out and fingers up, gold paint with a dark rim.
    m += R._bold_hand(R.SKRABBA_GOLD, R.SKRABBA_GOLD_DARK, 2.3, (2.4, 2.4, 47.0))
    return m


def _stone_arc(r_out, r_in, a0, a1, thick, y, cz, color, steps):
    m = Mesh()
    for k in range(steps):
        b0 = math.radians(a0 + (a1 - a0) * k / steps)
        b1 = math.radians(a0 + (a1 - a0) * (k + 1) / steps)
        pts = [(r_out * math.cos(b0), cz + r_out * math.sin(b0)), (r_out * math.cos(b1), cz + r_out * math.sin(b1)),
               (r_in * math.cos(b1), cz + r_in * math.sin(b1)), (r_in * math.cos(b0), cz + r_in * math.sin(b0))]
        m += slab(pts, thick, color, axis="y", center=(0, y, 0))
    return m


def skeleton():
    m = Mesh()
    m += box((0, 0, 3.0), (34.0, 14.0, 6.0), STONE_DARK, top_scale=(0.94, 0.9))
    cz = 28.0
    # The ring broken: a long arc from the lower left over the top, and a stub on the right, the gap between.
    m += _stone_arc(21.0, 15.5, 146, 352, 5.0, 0.0, cz, STONE, 13)
    # The hour marks in her ice blue, and one hand left pointing up and over.
    for ang in (180, 210, 240, 270, 300):
        a = math.radians(ang)
        m += box((18.3 * math.cos(a), 2.8, cz + 18.3 * math.sin(a)), (2.0, 1.0, 2.0), R.MORWEN_ICE)
    m += tube([(0.0, 1.0, cz), (-6.0, 1.0, cz - 11.0)], [1.4, 0.8], 4, R.MORWEN_ICE)
    m += sphere((0.0, 1.0, cz), (1.8, 1.4, 1.8), 4, 2, R.BONE_DARK)
    # The arc's broken foot stands in a pile of its fallen stones.
    m += box((-17.0, 1.0, 7.0), (7.0, 6.0, 4.0), STONE)
    m += box((18.0, 4.0, 8.0), (8.0, 5.0, 4.0), STONE).rot("y", 24, about=(18, 4, 8))
    m += box((11.0, 7.0, 7.0), (4.0, 3.0, 2.4), STONE_DARK)
    # Candles along the plinth's front.
    for x, h in ((-10.0, 7.0), (-3.0, 4.5), (6.0, 6.0), (12.0, 3.5)):
        m += column([(6.0, 1.3, 1.3), (6.0 + h, 1.2, 1.2)], 6, CANDLE).move(x, 6.0, 0)
        m += _flame(x, 6.0, 6.0 + h, 3.6)
    return m


def orc():
    m = Mesh()
    # The maw: a dark pit ringed with fangs leaning in, the post standing at its back.
    m += R._disc(0, 0.4, 4.0, 15.0, 0.8, "#1a0e0c", n=12).rot("x", 90, about=(0, 4.0, 0.4))
    m += column([(0.0, 17.0, 12.0), (1.6, 16.0, 11.0)], 12, R.GORTHAK_BLOOD_DARK).move(0, 4.0, 0)
    for k in range(10):
        a = 2 * math.pi * k / 10
        x, y = 15.0 * math.cos(a), 4.0 + 10.0 * math.sin(a)
        tip = (x * 0.62, 4.0 + (y - 4.0) * 0.62, 11.0 if k % 2 else 8.0)
        m += cone((x, y, 0.5), tip, 2.4, 4, R.BONE)
    m += tube([(0.0, -4.0, 0.0), (0.0, -4.0, 46.0)], [3.0, 2.6], 5, WOOD_DARK)
    m += box((0.0, -4.0, 30.0), (3.0, 3.4, 3.0), R.GORTHAK_BLOOD)
    # The bull skull: a long face, the eye pits, the horns sweeping out and up.
    sk = Mesh()
    sk += box((0, 0, 0), (9.0, 7.0, 10.0), R.BONE, top_scale=(1.15, 1.0))
    sk += box((0, 2.0, -6.5), (6.4, 5.0, 6.0), R.BONE_DARK, top_scale=(1.3, 1.0))
    for side in (-1, 1):
        sk += box((side * 2.6, 3.7, 1.2), (2.4, 0.6, 2.4), R.GORTHAK_BLOOD_DARK)
        sk += tube([(side * 4.0, 0, 3.0), (side * 11.0, 0.5, 4.0), (side * 16.0, 1.5, 9.0), (side * 17.0, 2.0, 15.0)],
                   [2.6, 2.0, 1.3, 0.0], 5, R.BONE)
    m += sk.move(0, -1.0, 50.0)
    return m


def troll():
    m = Mesh()
    # The cairn: big flat stones stacked smaller toward the top.
    for k, (rx, ry, h, dx) in enumerate(((15.0, 11.0, 6.0, 0.0), (12.0, 9.0, 5.5, 1.5), (9.5, 7.5, 5.0, -1.0),
                                       (7.0, 6.0, 4.5, 0.8))):
        z = sum(x[2] * 1.5 for x in ((15.0, 11.0, 6.0, 0.0), (12.0, 9.0, 5.5, 1.5), (9.5, 7.5, 5.0, -1.0))[:k])
        m += sphere((dx, 0, z + h * 0.75), (rx, ry, h * 0.8), 7, 2, STONE if k % 2 == 0 else STONE_DARK)
    m += sphere((-9.0, 7.0, 2.0), (3.0, 2.4, 2.4), 5, 2, MOSS)
    top = 30.0
    # The cap: a wide indigo dome on a pale stalk, cyan spots.
    m += column([(top - 4.0, 3.2, 3.0), (top + 3.0, 3.6, 3.4)], 8, R.BONE_DARK)
    m += sphere((0, 0, top + 4.0), (17.0, 13.0, 6.5), 10, 3, R.ULGRIM_INDIGO)
    m += column([(top + 1.0, 17.0, 13.0), (top + 2.0, 16.4, 12.4)], 10, R.ULGRIM_INDIGO_DARK)
    for ang, d in ((40, 9.0), (150, 10.0), (260, 7.0), (330, 11.0)):
        a = math.radians(ang)
        m += sphere((d * math.cos(a), d * math.sin(a) * 0.75, top + 4.0 + 6.0 * math.sqrt(max(0.0, 1 - (d / 17.0) ** 2))),
                    (2.0, 1.7, 0.9), 5, 2, R.ULGRIM_CYAN)
    # The crystal grown out of the cairn's side.
    m += cone((8.0, 4.0, 10.0), (19.0, 6.0, 24.0), 3.6, 4, R.ULGRIM_CYAN)
    m += cone((9.0, 5.0, 8.0), (16.0, 9.0, 14.0), 2.0, 4, R.ULGRIM_CYAN_LIGHT)
    return m


def demon():
    m = Mesh()
    m += box((0, 0, 2.5), (32.0, 16.0, 5.0), OBSIDIAN_EDGE, top_scale=(0.9, 0.86))
    m += box((0, 0, 29.0), (24.0, 8.0, 48.0), OBSIDIAN, top_scale=(0.72, 0.8))
    m += cone((0, 0, 53.0), (0, 0, 60.0), 4.4, 4, OBSIDIAN_EDGE)
    # The eye, inlaid on the face: an ember lid, a black iris, a slit that glows.
    m += R._upright_eye(2.05, R.ZUL_ORANGE, R.ZUL_BLACK, R.ZUL_ORANGE, True, OBSIDIAN_EDGE, 4.3, 26.0)
    return m


def dragonkin():
    m = Mesh()
    m += box((0, 0, 2.5), (26.0, 16.0, 5.0), STONE_DARK, top_scale=(0.9, 0.86))
    m += column([(5.0, 6.0, 6.0), (30.0, 4.4, 4.4), (34.0, 5.4, 5.4)], 8, STONE)
    # The claw: three talons from the perch's head curling up round the disc's foot.
    for dx, lean in ((-5.0, -1), (0.0, 0), (5.0, 1)):
        m += tube([(dx * 0.6, 1.0, 34.0), (dx, 2.6, 38.0), (dx + lean * 2.0, 3.2, 42.0)], [1.6, 1.3, 0.3], 4,
                  R.GOLD if dx == 0.0 else "#b08a2a")
    # The sun facing the camera: the gold rim and rays, the white face in front of them.
    m += R._disc(0, 52.0, 2.0, 11.2, 1.6, R.GOLD, n=12)
    m += R._disc(0, 52.0, 3.2, 7.4, 0.8, R.SUN_WHITE, n=10)
    for k in range(8):
        a = k * math.pi / 4 + math.pi / 8
        m += cone((10.6 * math.cos(a), 2.0, 52.0 + 10.6 * math.sin(a)),
                  (17.4 * math.cos(a), 2.0, 52.0 + 17.4 * math.sin(a)), 2.2, 3, R.GOLD)
    return m


# name -> (model, canvas size, anchor) in screen pixels, like gen_terrain_art.MODEL_PROPS.
SHRINES = {
    "prop_shrine_goblin": (goblin, (56, 92), (28, 76)),
    "prop_shrine_skeleton": (skeleton, (58, 70), (29, 56)),
    "prop_shrine_orc": (orc, (56, 92), (28, 76)),
    "prop_shrine_troll": (troll, (56, 66), (28, 50)),
    "prop_shrine_demon": (demon, (56, 92), (28, 76)),
    "prop_shrine_dragonkin": (dragonkin, (62, 96), (31, 80)),
}
