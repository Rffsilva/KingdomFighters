"""The gods' echoes beyond the soldiers (specs/god-echoes.md, step 2, Ricardo 2026-11-12): a small token of each
race's god worn on a figure that wears no soldier gear, as a body overlay drawn over whatever chest it has
(CharacterPainter.ECHO_CHARMS, `echo`). One bold shape, at the belt, facing the camera.

  echo_<race>_charm   a Race Fighter's belt charm, a made piece in its god's colors (about Champion strength)
  echo_<race>_paint   a camp civilian's daub in whitewash and soot on its apron or vest (Grunt strength: never gold,
                      never glowing), worn by about half of a crowd (NpcFigures.VARIANTS `devout`)

  goblin      Skrabba's hand          skeleton   Morwen's broken clock dial    orc        Gor'Thak's fanged maw
  troll       Ulgrim's crystal / cap  demon      Zul'Vahar's upright eye      dragonkin  Aurelion's sun disc

Only the chest slot: armor.py renders them as art/armor/<id>/body_<dir>.png. No data, no icon, no catalog.
"""
import math

import race_soldier_armor as R
from human import HIP_Z
from mesh import Mesh, box, cone, slab, sphere

RACES = ("goblin", "skeleton", "orc", "troll", "demon", "dragonkin")
# Where a token hangs: the belt's front, a little over the buckle, out from the torso so a coat does not swallow it.
BELT_Z = HIP_Z + 4.0
BELT_OUT = 4.2


def _belt_y(out=BELT_OUT, z=BELT_Z):
    return R._a().front(z, out)[1]


def _dial(rim, face, hand, s, y, cz, broken=True):
    """Morwen's clock as a round dial: a rim with a wedge broken out, a face, two hands."""
    m = Mesh()
    gap = (20, 70) if broken else (0, 0)
    steps = 9
    for k in range(steps):
        a0 = gap[1] + (360 - (gap[1] - gap[0])) * k / steps
        a1 = gap[1] + (360 - (gap[1] - gap[0])) * (k + 1) / steps
        pts = []
        for a in (a0, a1):
            r = math.radians(a)
            pts.append((4.0 * s * math.cos(r), 4.0 * s * math.sin(r)))
        for a in (a1, a0):
            r = math.radians(a)
            pts.append((2.7 * s * math.cos(r), 2.7 * s * math.sin(r)))
        m += slab([(x, cz + z) for x, z in pts], 0.8, rim, axis="y", center=(0, y, 0))
    m += R._disc(0, cz, y + 0.3, 2.8 * s, 0.5, face, n=10)
    m += box((0, y - 0.3, cz + 1.0 * s), (0.7 * s, 0.4, 2.2 * s), hand)
    m += box((0.9 * s, y - 0.3, cz), (1.9 * s, 0.4, 0.7 * s), hand)
    return m


def _crystal(color, light, s, y, cz):
    """Ulgrim's crystal: a long shard point down and a short one up, cut in four faces."""
    m = cone((0, y, cz), (0, y, cz - 6.0 * s), 2.2 * s, 4, color)
    m += cone((0, y, cz), (0, y, cz + 3.4 * s), 2.2 * s, 4, light)
    return m


def _mushroom(cap, stalk, s, y, cz):
    """A mushroom daubed flat: a dome of a cap over a stub of a stalk."""
    pts = [(5.0 * s * math.cos(t), cz + 0.8 * s + 3.6 * s * math.sin(t)) for t in [k * math.pi / 8 for k in range(9)]]
    m = slab(pts, 0.4, cap, axis="y", center=(0, y, 0))
    m += box((0, y, cz - 1.0 * s), (2.0 * s, 0.4, 3.6 * s), stalk)
    return m


def _painted_sun(s, color, y, cz):
    m = R._disc(0, cz, y, 2.4 * s, 0.4, color, n=10)
    for k in range(8):
        a = k * math.pi / 4
        m += box((3.7 * s * math.cos(a), y, cz + 3.7 * s * math.sin(a)), (1.0 * s, 0.4, 1.0 * s), color)
    return m


def charm(race):
    """A Race Fighter's token: a made piece in the god's colors, at the belt."""
    y = _belt_y()
    z = BELT_Z
    m = Mesh()
    if race == "goblin":
        m += R._bold_hand(R.SKRABBA_GOLD, R.SKRABBA_GOLD_DARK, 0.9, (0, y, z - 2.6))
    elif race == "skeleton":
        m += _dial(R.BONE, "#22303a", R.MORWEN_ICE, 1.15, y, z)
    elif race == "orc":
        m += R._maw(1.02, R.GORTHAK_BLOOD_DARK, R.GORTHAK_BLOOD, R.BONE, (0, y, z))
    elif race == "troll":
        # The crystal hung under a little indigo cap, the cap its binding.
        m += _crystal(R.ULGRIM_CYAN, R.ULGRIM_CYAN_LIGHT, 1.2, y + 0.4, z - 0.6)
        m += sphere((0, y - 0.2, z + 1.6), (3.4, 2.4, 1.3), 8, 3, R.ULGRIM_INDIGO)
    elif race == "demon":
        m += R._upright_eye(0.8, R.ZUL_ORANGE, R.ZUL_BLACK, R.ZUL_ORANGE, False, R.ZUL_BLACK, y, z - 1.8)
    elif race == "dragonkin":
        m += R._sun(0.68, R.GOLD, R.SUN_WHITE, R.GOLD, (0, y, z))
    return m


def paint(race):
    """A camp civilian's token: a daub of whitewash and soot on the vest or apron, at the belt."""
    y = _belt_y(BELT_OUT - 0.6)
    z = BELT_Z + 0.6
    m = Mesh()
    if race == "goblin":
        m += R._hand(R.PAINT, 0.78, 0.4).move(0, y, z - 2.4)
    elif race == "skeleton":
        m += _dial(R.PAINT, R.PAINT, R.PAINT_DARK, 1.0, y, z)
    elif race == "orc":
        m += R._maw(0.85, R.PAINT_DARK, R.PAINT, R.PAINT, (0, y, z))
    elif race == "troll":
        m += _mushroom(R.PAINT, R.PAINT, 0.9, y, z)
    elif race == "demon":
        m += R._upright_eye(0.72, R.PAINT, R.PAINT_DARK, R.PAINT, False, R.PAINT, y, z - 1.6)
    elif race == "dragonkin":
        m += _painted_sun(0.9, R.PAINT, y, z)
    return m


CORD = "#3a2a20"


def _knot():
    """The cord the token hangs from, tied off at the back of the belt (so the back view has its piece too)."""
    b = R._a().back(BELT_Z, 0.8)
    return box(b, (2.6, 1.2, 1.8), CORD) + box((b[0] + 1.0, b[1], b[2] - 2.0), (1.0, 1.0, 2.6), CORD)


SETS = {}
for _race in RACES:
    for _kind, _build in (("charm", charm), ("paint", paint)):
        _id = f"echo_{_race}_{_kind}"

        def _fn(*_args, race=_race, build=_build):
            return build(race) + _knot()
        _fn.__name__ = _id
        globals()[_id] = _fn
        SETS[_id] = {"chest": (_id, _fn)}
