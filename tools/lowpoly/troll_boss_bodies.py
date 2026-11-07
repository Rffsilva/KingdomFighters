"""A body of its own for each troll boss (docs/design/troll-lands.md), built on the trolls' (race_bodies.py) and
to match the armor in troll_boss_armor.py. Same sizes and places as the troll's, so every armor piece and weapon
still fits; the files go in art/human/<unit id>/ (body_<dir>, arm, legs_<dir>_<frame>) and the painter draws a
unit's folder when it exists.

  troll_mossback     a mossy hump on the back, moss all over the chest and arms, a mushroom or two
  troll_boulderchin  slabs of grey rock grown over the shoulders, chest and forearms, a stone fist
  troll_greasetooth  a vast tallow-slick belly with drips, a greasy apron of fat
  troll_stalagmaw    pale limestone spikes down the ribs and spine, a blue crystal at the shoulder
  troll_ulgrim       strata bands over the torso, snow on the shoulders, ore flecks
"""
import armor  # noqa: F401  (loads the armor modules in their order)
import human as H
import race_bodies as R
import troll_boss_armor as A
from mesh import cone, sphere, tube, box


def _mossback_body():
    m = R.troll_body()
    m += sphere((0, -8.0, 46.0), (13.0, 7.0, 8.0), 7, 5, R.MOSS_DARK)
    m += sphere((0, -9.0, 50.0), (10.0, 5.0, 4.5), 6, 4, A.MOSS_LIGHT)
    for side in (-1, 1):
        m += sphere((side * 9.0, 8.0, 46.0), (6.0, 3.5, 4.0), 6, 4, R.MOSS)
    m += sphere((-6.0, 10.0, 40.0), (5.0, 3.0, 3.6), 6, 4, R.MOSS_DARK)
    for x, z in ((-7, 56), (4, 58), (10, 52)):
        m += cone((x, -6.0, z), (x + 0.5, -6.5, z + 4.5), 1.8, 4, A.FUNGUS)
        m += sphere((x + 0.5, -6.5, z + 4.8), (2.8, 2.8, 1.2), 5, 3, A.FUNGUS_LIGHT)
    return m


def _mossback_arm():
    m = R.troll_arm()
    m += sphere((0.2, 0.6, -6.0), (5.6, 5.2, 3.6), 6, 4, R.MOSS_DARK)
    m += sphere((0.0, 0.8, -12.0), (4.4, 4.2, 2.6), 6, 4, R.MOSS)
    return m


def _boulderchin_body():
    m = R.troll_body()
    for side in (-1, 1):
        m += sphere((side * 14.0, 0.0, 51.0), (7.6, 7.0, 5.4), 6, 4, A.ROCK)
        m += sphere((side * 15.0, 0.6, 54.0), (4.6, 4.2, 3.0), 5, 3, A.ROCK_LIGHT)
    m += sphere((0, 9.0, 44.0), (9.5, 2.6, 6.0), 6, 4, A.ROCK)
    m += sphere((0, 10.4, 47.0), (6.5, 1.6, 3.0), 6, 4, A.ROCK_LIGHT)
    m += sphere((-6.0, 9.0, 36.0), (4.2, 2.4, 3.0), 5, 3, A.ROCK_DARK)
    m += sphere((8.0, 8.4, 34.0), (3.4, 2.2, 2.6), 5, 3, A.ROCK)
    m += sphere((0, -8.4, 46.0), (10.0, 4.8, 6.0), 6, 4, A.ROCK_DARK)
    return m


def _boulderchin_arm():
    m = R.troll_arm()
    m += sphere((0.0, 0.6, -11.0), (5.6, 5.4, 3.8), 6, 4, A.ROCK)
    m += sphere((0.0, 4.0, H.FIST_Z + 2.0), (6.0, 5.0, 5.0), 6, 4, A.ROCK_DARK)
    return m


def _greasetooth_body():
    m = R.troll_body()
    m += sphere((0, 9.0, 33.0), (12.4, 6.4, 8.0), 7, 5, R.SKIN)
    m += sphere((0, 14.0, 31.0), (9.0, 3.0, 5.0), 6, 4, A.TALLOW)
    m += sphere((0, 14.0, 37.0), (6.0, 2.0, 2.0), 5, 3, A.TALLOW_DARK)
    for x, z in ((-7, 28), (-3, 27), (2, 28), (7, 27)):
        m += cone((x, 14.6, z), (x, 15.0, z - 4.5), 1.3, 3, A.TALLOW_DARK)
    m += sphere((0, 10.0, 44.0), (11.0, 3.0, 4.0), 6, 4, A.TALLOW)
    for p in ((-9, 6.4, 50), (8, 6.0, 52)):
        m += sphere(p, (2.2, 1.0, 1.6), 4, 3, A.GREASE)
    return m


def _greasetooth_arm():
    m = R.troll_arm()
    m += sphere((0.0, 1.0, -9.0), (5.0, 5.0, 3.0), 6, 4, A.TALLOW)
    m += sphere((0.0, 0.5, -15.0), (3.2, 3.2, 1.6), 5, 3, A.GREASE)
    return m


def _stalagmaw_body():
    m = R.troll_body()
    for k in range(4):
        z = 36.0 + k * 4.4
        for side in (-1, 1):
            m += cone((side * 8.0, 9.0, z), (side * 12.0, 12.4, z - 1.0), 1.6, 4, A.LIME)
    for k in range(5):
        z = 34.0 + k * 4.6
        m += cone((0, -8.6, z), (0, -13.4, z + 3.4), 2.0, 4, A.LIME_LIGHT)
    for side in (-1, 1):
        m += cone((side * 13.0, 1.0, 52.0), (side * 15.0, 1.0, 62.0), 2.8, 5, A.LIME_DARK)
    m += cone((-12.4, 0.6, 52.0), (-14.0, 1.4, 60.0), 2.0, 4, A.CAVE_BLUE)
    m += sphere((12.0, 2.0, 50.0), 2.4, 5, 3, A.CAVE_BLUE_DARK)
    return m


def _stalagmaw_arm():
    m = R.troll_arm()
    for dz in (-4.0, -9.0):
        m += cone((1.2, 4.6, dz), (2.4, 8.0, dz - 1.0), 1.4, 4, A.LIME)
    return m


def _ulgrim_body():
    m = R.troll_body()
    for k, c in enumerate((A.STRATA_A, A.STRATA_B, A.STRATA_C, A.STRATA_B)):
        m += sphere((0, 8.6 + k * 0.2, 31.0 + k * 5.0), (11.0 - k * 0.6, 1.3, 1.9), 6, 3, c)
    for side in (-1, 1):
        m += sphere((side * 14.4, 0.0, 52.0), (7.8, 7.2, 5.6), 6, 4, A.STRATA_B)
        m += sphere((side * 14.4, 0.0, 56.4), (6.4, 6.0, 2.6), 6, 4, A.SNOW)
    m += sphere((0, -8.0, 50.0), (11.0, 5.6, 7.0), 6, 4, A.STRATA_A)
    m += sphere((0, -8.0, 57.0), (7.0, 4.2, 2.6), 6, 4, A.SNOW)
    for p in ((-5, 10.6, 44), (6, 10.4, 40), (1, 10.8, 49)):
        m += sphere(p, 1.0, 4, 3, A.COPPER_LIGHT)
    return m


def _ulgrim_arm():
    m = R.troll_arm()
    m += sphere((0, 0.6, -6.0), (5.6, 5.2, 1.2), 6, 3, A.STRATA_B)
    m += sphere((0, 0.6, -10.0), (5.2, 4.8, 1.2), 6, 3, A.STRATA_C)
    m += sphere((0, 0.4, 1.4), (6.4, 6.0, 2.0), 6, 4, A.SNOW)
    return m


VARIANTS = {
    "troll_mossback": (_mossback_body, _mossback_arm),
    "troll_boulderchin": (_boulderchin_body, _boulderchin_arm),
    "troll_greasetooth": (_greasetooth_body, _greasetooth_arm),
    "troll_stalagmaw": (_stalagmaw_body, _stalagmaw_arm),
    "troll_ulgrim": (_ulgrim_body, _ulgrim_arm),
}

for _id, (_b, _a) in VARIANTS.items():
    R.BODIES[_id] = (_b, _a, R.troll_legs)
