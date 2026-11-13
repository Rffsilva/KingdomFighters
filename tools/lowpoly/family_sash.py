"""The family sash: one neutral cloth band across the chest, from one shoulder
to the opposite hip, with a knot and two tails at the hip. It is drawn over the
armor of every character of an account, tinted at draw time with the account's
family color (docs/design/art-style.md, Family color), so one grey-white set
(5 facings) serves every family. Only the body canvas is used: the sash is
modelled a little outside the thickest chest armor and ends under the
pauldrons, so it never reaches a helm, a crown or a god mark."""
import math

import human as H
from mesh import Mesh, box, loft

CLOTH = "#e6e6e6"      # light grey; the game multiplies it by the family color
CLOTH_DARK = "#c4c4c4"
PAD = 3.4              # how far outside the bare torso the band lies (past plate and robes)
WIDTH = 6.4            # the band's height on the torso
Z_MID = 40.0           # the band's height at the chest's side
SWING = 6.5            # how far it rises to the shoulder and falls to the hip
N = 16


def _section(z):
    for a, b in zip(H.TORSO, H.TORSO[1:]):
        if a[0] <= z <= b[0]:
            t = (z - a[0]) / (b[0] - a[0])
            return tuple(a[i] + (b[i] - a[i]) * t for i in (1, 2, 4))
    return H.TORSO[0][1], H.TORSO[0][2], H.TORSO[0][4]


def _band(color, grow=0.0):
    rings = []
    for edge in (-1, 1):
        pts = []
        for k in range(N):
            a = 2 * math.pi * k / N
            # a = 0 is the front; the band rises toward the model's +x shoulder and falls toward -x.
            z = Z_MID + SWING * math.sin(a) + edge * WIDTH / 2
            rx, ry, cy = _section(z)
            x = (rx + PAD + grow) * math.sin(a)
            y = cy + (ry + PAD + grow) * math.cos(a)
            pts.append((x, y, z))
        rings.append(pts)
    return loft(rings, color, cap_bottom=False, cap_top=False)


def sash():
    m = _band(CLOTH)
    # The knot and two tails at the hip side, in front.
    rx, ry, cy = _section(Z_MID - SWING * 0.8)
    kx = -(rx + PAD) * 0.72
    ky = cy + (ry + PAD) * 0.74
    kz = Z_MID - SWING * 0.8
    m += box((kx, ky, kz), (4.2, 3.0, 4.2), CLOTH_DARK)
    m += box((kx - 1.2, ky + 0.4, kz - 5.2), (2.4, 1.2, 6.5), CLOTH).rot("y", 8, about=(kx, ky, kz))
    m += box((kx + 1.4, ky + 0.4, kz - 4.4), (2.4, 1.2, 5.0), CLOTH_DARK).rot("y", -10, about=(kx, ky, kz))
    return m


def _job_sash(d):
    import gen_lowpoly_art as G
    layers = G.render_part("body", sash(), d)
    G.save(layers, "human", "sash", "sash_%s.png" % d)


def jobs():
    return [(_job_sash, (d,)) for d in H.DIRS]
