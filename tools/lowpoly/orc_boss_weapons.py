"""The orcs' field bosses' and Gor'Thak's weapons (models of their own, 2026-11-07), drawn like the other held
weapons (grip at the top, modeled along -z). weapons.py merges WEAPONS from here.

  skullbanner_pole  Brakka: a tall pole with a skull on top and a dead tribe's red banner on a cross bar
  warchanter_sticks Urzha: a heavy drumstick of bone and hide with a rattle of bones and a drum-hide head
  twin_cleavers     Gorrek: a double cleaver, one blade each way, split in blue steel and crimson
  bloodrage_axes    Hakka: a double-bit axe studded with spikes, chains and blood
  red_maw_maul      Gor'Thak: a maul whose head is a jaw of red iron with fangs and a furnace glow
"""
import math

from weapons import *  # noqa: F401,F403 (the shapes and the colors)

BONE = "#e8dcc0"
BONE_DARK = "#bba98a"
BANNER = "#9a1f26"
BANNER_DARK = "#5e1216"
SOOT = "#1c1a1e"
IRON_DARK = "#3a3c44"
IRON_LIGHT = "#8e929e"
BLUE = "#4d6680"
BLUE_LIGHT = "#8aa4be"
CRIMSON = "#8a2c30"
CRIMSON_LIGHT = "#c0585c"
RED_IRON = "#7a2a22"
RED_IRON_DARK = "#451812"
RED_IRON_LIGHT = "#b04a38"
FURNACE = "#ff5a1e"
FURNACE_LIGHT = "#ffc060"
HIDE = "#d8c49a"
HIDE_DARK = "#a88c5e"
CORD = "#d8402e"
FEATHER = "#2f8f86"


def skullbanner_pole():
    """A tall iron-shod pole, a great horned skull on its top and under it a cross bar with the dead tribe's
    red banner, ragged at the hem, a skull mark in the cloth."""
    L = 132
    m = shaft(1, -L, 2.6, WOOD_DARK, r1=3.0)
    m += bands([-6, -9.5, -40, -44], 3.4, STRAP, 2.4)
    m += cone((0, 0, 2.0), (0, 0, 10.0), 3.0, 5, IRON_LIGHT)
    m += cone((0, 0, -L - 1.0), (0, 0, -L - 9.0), 2.6, 5, IRON_LIGHT)
    # The skull on the top.
    top = -L + 4.0
    m += sphere((0, 0, top + 6.0), (7.2, 6.4, 6.4), 7, 4, BONE)
    m += box((0, 3.4, top + 1.8), (5.6, 3.2, 3.2), BONE_DARK)
    m += sphere((-3.0, 5.4, top + 7.0), (1.7, 1.0, 1.9), 5, 3, SOOT)
    m += sphere((3.0, 5.4, top + 7.0), (1.7, 1.0, 1.9), 5, 3, SOOT)
    for sx in (-1, 1):
        m += tube([(sx * 5.0, 0, top + 8.0), (sx * 12.0, 0, top + 10.0), (sx * 15.0, 0, top + 18.0), (sx * 12.0, 0, top + 24.0)],
                  [2.6, 2.2, 1.6, 0.2], 5, BONE)
    # The cross bar and the banner.
    bar = -L + 24.0
    m += tube([(-18, 0, bar), (18, 0, bar)], [1.5, 1.5], 5, WOOD_DARK)
    for sx in (-1, 1):
        m += sphere((sx * 19.0, 0, bar), (2.2, 2.2, 2.2), 5, 3, IRON_LIGHT)
    cloth = [(-17, bar - 1), (17, bar - 1), (17, bar - 40), (12, bar - 36), (8, bar - 46), (3, bar - 38), (-2, bar - 48),
             (-7, bar - 37), (-12, bar - 44), (-17, bar - 38)]
    m += blade(cloth, 1.1, BANNER, inset=0.1)
    m += blade([(-17, bar - 24), (17, bar - 24), (17, bar - 40), (12, bar - 36), (8, bar - 46), (3, bar - 38), (-2, bar - 48),
                (-7, bar - 37), (-12, bar - 44), (-17, bar - 38)], 0.9, BANNER_DARK, inset=0.1).move(0, -0.5, 0)
    m += sphere((0, 1.0, bar - 16.0), (4.2, 0.9, 4.6), 5, 3, BONE)
    m += box((0, 1.4, bar - 21.0), (2.4, 0.6, 2.4), BONE)
    return m


def warchanter_sticks():
    """A heavy drumstick: a bone shaft wrapped in hide, a big drum-hide mallet head painted with a red ring,
    a string of small bones and a feather tied below the head."""
    L = 100
    m = shaft(1, -L, 2.4, BONE, r1=2.8)
    m += bands([-6, -10, -14, -20, -26], 3.0, HIDE_DARK, 2.8)
    m += sphere((0, 0, 2.0), (3.8, 3.8, 3.2), 5, 3, BONE_DARK)
    hz = -L + 14
    m += tube([(0, 0, hz - 8), (0, 0, hz + 8)], [8.6, 8.6], 10, HIDE_DARK, phase=0.5)
    m += tube([(0, 0, hz + 8), (0, 0, hz + 11)], [8.8, 8.8], 10, HIDE, phase=0.5)
    m += tube([(0, 0, hz - 8), (0, 0, hz - 11)], [8.8, 8.8], 10, HIDE, phase=0.5)
    m += bands([hz + 11.2], 6.0, BANNER, 0.6, n=10)
    m += sphere((0, 0, hz + 11.6), (3.0, 3.0, 0.8), 6, 3, BANNER)
    for k in range(4):
        a = k * math.pi / 2
        m += tube([(0, 0, hz + 6), (4.0 * math.cos(a), 4.0 * math.sin(a), hz + 14)], [0.7, 0.2], 3, WOOD_DARK)
    # The string of bones and the feather.
    m += tube([(3.4, 0, hz - 10), (7.0, 2.0, hz - 18), (3.0, 3.0, hz - 26)], [0.5, 0.5, 0.5], 3, STRAP)
    for t in (0.3, 0.6, 0.9):
        m += box((3.4 + 3.0 * t, 1.0 + 2.0 * t, hz - 12 - 14 * t), (1.2, 1.0, 3.2), BONE)
    m += tube([(-3.4, 0, hz - 10), (-6.0, 1.0, hz - 22), (-4.0, 2.0, hz - 36)], [1.6, 1.8, 0.0], 4, FEATHER)
    return m


def twin_cleavers():
    """A double cleaver: one broad notched blade of blue steel one way, one of crimson the other, on a short
    haft with a red cord wound round it."""
    L = 100
    m = shaft(1, -L + 18, 2.4, WOOD_DARK, r1=2.8)
    m += bands([-4, -8, -12, -40, -44], 3.2, STRAP, 2.2)
    m += tube([(2.6, 0.0, -14), (-2.6, 0.4, -22), (2.6, 0.8, -30), (-2.6, 1.2, -38)], [0.8] * 4, 3, CORD)
    m += sphere((0, 0, 1.0), (3.8, 3.8, 3.0), 5, 3, IRON_DARK)
    hz = -L + 20
    # The blue blade, out to the left of the haft's end, the crimson one to the right.
    for sx, col, light in ((-1, BLUE, BLUE_LIGHT), (1, CRIMSON, CRIMSON_LIGHT)):
        outline = [(sx * 2, hz + 10), (sx * 12, hz + 14), (sx * 22, hz + 9), (sx * 30, hz + 12), (sx * 33, hz + 4), (sx * 27, hz + 1),
                   (sx * 33, hz - 6), (sx * 27, hz - 10), (sx * 31, hz - 17), (sx * 18, hz - 18), (sx * 2, hz - 14)]
        m += blade(outline, 5.0, col, inset=0.34)
        edge = [(sx * 33, hz + 4), (sx * 27, hz + 1), (sx * 33, hz - 6), (sx * 27, hz - 10), (sx * 31, hz - 17)]
        for (x0, z0), (x1, z1) in zip(edge, edge[1:]):
            m += tube([(x0, 3.0, z0), (x1, 3.0, z1)], [0.5, 0.5], 3, light)
        m += sphere((sx * 8, 3.0, hz - 2), (1.2, 1.2, 1.2), 4, 2, light)
        m += sphere((sx * 8, 3.0, hz - 9), (1.2, 1.2, 1.2), 4, 2, light)
    m += tube([(-3, 0, hz + 12), (3, 0, hz + 12)], [3.0, 3.0], 6, IRON_DARK)
    m += tube([(-3, 0, hz - 16), (3, 0, hz - 16)], [3.0, 3.0], 6, IRON_DARK)
    return m


def bloodrage_axes():
    """A double-bit axe of dark iron, each bit hooked and set with spikes along the back, chains hanging
    from the haft, rust-brown with old blood."""
    L = 118
    m = shaft(1, -L + 22, 2.5, WOOD_DARK, r1=3.0)
    m += bands([-5, -9, -13, -50, -54, -58], 3.4, STRAP, 2.4)
    m += cone((0, 0, 2.0), (0, 0, 10.0), 3.0, 5, IRON_LIGHT)
    hz = -L + 22
    for sx in (-1, 1):
        outline = [(sx * 3, hz + 12), (sx * 14, hz + 18), (sx * 26, hz + 12), (sx * 36, hz + 18), (sx * 38, hz + 4),
                   (sx * 34, hz - 6), (sx * 38, hz - 16), (sx * 28, hz - 14), (sx * 14, hz - 20), (sx * 3, hz - 14)]
        m += blade(outline, 4.6, IRON_DARK, inset=0.34)
        m += blade([(sx * 30, hz + 12), (sx * 36, hz + 18), (sx * 38, hz + 4), (sx * 34, hz - 6), (sx * 38, hz - 16), (sx * 28, hz - 14),
                    (sx * 31, hz - 2)], 3.2, RED_IRON, inset=0.2).move(0, 0.6, 0)
        for k, z in enumerate((hz + 8, hz, hz - 8)):
            m += cone((sx * 6, 2.0, z), (sx * 6 + sx * 2, 9.0, z + 1.5), 1.4, 4, IRON_LIGHT)
        m += cone((sx * 14, 0, hz + 18), (sx * 15, 0, hz + 26), 2.2, 4, IRON_LIGHT)
    m += tube([(-3, 0, hz + 14), (3, 0, hz + 14)], [3.2, 3.2], 6, IRON_DARK)
    m += tube([(-3, 0, hz - 16), (3, 0, hz - 16)], [3.2, 3.2], 6, IRON_DARK)
    m += sphere((0, 0, hz - 1), (4.6, 4.6, 4.6), 6, 4, IRON_LIGHT)
    # Chains and a hooked scrap of red from the haft.
    m += chain(-70, -92, link=3.0, color=IRON_LIGHT).move(4.5, 0, 0)
    m += tube([(-4.0, 0, -60), (-8.0, 1.0, -70), (-6.0, 2.0, -84)], [1.4, 1.2, 0.0], 4, BANNER)
    return m


def red_maw_maul():
    """Gor'Thak's maul: a huge haft and a head that is a jaw of red iron, fangs top and bottom, a furnace glow
    in the throat, cracks of fire across the cheeks."""
    L = 126
    m = shaft(1, -L + 30, 3.4, RED_IRON_DARK, r1=3.9)
    m += bands([-6, -10, -14, -46, -50, -54], 4.4, SOOT, 2.6)
    m += cone((0, 0, 2.0), (0, 0, 11.0), 3.6, 5, IRON_LIGHT)
    m += sphere((0, 0, 1.0), (5.0, 5.0, 3.4), 5, 3, RED_IRON)
    hz = -L + 18
    # The jaw: a block across the haft, a dark mouth, the glow inside.
    m += box((0, 0, hz), (52.0, 26.0, 36.0), RED_IRON, top_scale=(0.94, 0.96))
    m += box((0, 0, hz + 18.5), (46.0, 22.0, 4.0), RED_IRON_LIGHT)
    m += box((0, 0, hz - 18.5), (46.0, 22.0, 4.0), RED_IRON_DARK)
    m += box((0, 11.0, hz), (40.0, 6.0, 15.0), SOOT)
    m += glowing_box((0, 12.2, hz), (34.0, 3.0, 9.0), FURNACE)
    m += glowing_box((0, 13.0, hz), (20.0, 2.0, 4.6), FURNACE_LIGHT)
    for k in range(7):
        x = -21 + k * 7.0
        m += cone((x, 12.0, hz + 7.6), (x, 13.0, hz + 1.0), 2.0, 4, BONE)
        m += cone((x + 3.0, 12.0, hz - 7.6), (x + 3.0, 13.0, hz - 1.0), 1.8, 4, BONE)
    for sx in (-1, 1):
        m += cone((sx * 26, 0, hz), (sx * 40, 0, hz), 7.0, 6, RED_IRON_LIGHT)
        for a in range(0, 360, 90):
            r = math.radians(a + 45)
            m += cone((sx * 26, 9.0 * math.cos(r), hz + 9.0 * math.sin(r)), (sx * 32, 15.0 * math.cos(r), hz + 15.0 * math.sin(r)), 2.4, 4, IRON_LIGHT)
    for x in (-18, 0, 18):
        m += tube([(x - 1.2, 0, hz), (x + 1.2, 0, hz)], [19.0, 19.0], 4, IRON_DARK)
    m += glowing_box((-10, 13.2, hz + 14), (1.2, 0.6, 10.0), FURNACE)
    m += glowing_box((12, 13.2, hz - 12), (1.2, 0.6, 9.0), FURNACE)
    return m


def glowing_box(center, size, color):
    m = box(center, size, color)
    m.glow[:] = True
    return m


WEAPONS = {
    "skullbanner_pole": (skullbanner_pole, (80, 150), False),
    "warchanter_sticks": (warchanter_sticks, (40, 118), False),
    "twin_cleavers": (twin_cleavers, (80, 122), False),
    "bloodrage_axes": (bloodrage_axes, (86, 136), False),
    "red_maw_maul": (red_maw_maul, (90, 144), False),
}
