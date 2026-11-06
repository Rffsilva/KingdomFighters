"""A tiny low-poly modeler and flat-shaded renderer for the sprite art.

Every sprite part is built from a few 3D primitives (lofts of n-gon rings,
boxes, cones, extruded slabs) and rendered with one flat color per triangle,
lit from the top left, so the art comes out faceted like a low-poly model
(the art style, docs/design/art-style.md). A z-buffer sorts the triangles,
so shapes may overlap freely.

Coordinates are in screen pixels: x to the right, y toward the camera
(south), z up. Models are built facing the camera (+y, the "S" direction)
and turned for the other directions. The view is an oblique projection that
keeps heights 1:1 (so `z` is the height on screen) and shows the ground
squashed by DEPTH: a point at (x, y, z) lands at (x, y * DEPTH - z).
"""
import math

import numpy as np
from PIL import Image, ImageFilter

# File pixels per screen pixel (the rig's art_scale is 1 / RES).
RES = 3
# Supersampling: rendered this many times larger, then scaled down.
SS = 3
# How much of the ground's depth shows (the camera's tilt).
DEPTH = 0.5
# Light from the top left, a bit toward the camera.
LIGHT = np.array([-0.55, 0.45, 0.75])
LIGHT = LIGHT / np.linalg.norm(LIGHT)
# Shading: ambient + diffuse * lambert, then clamped.
AMBIENT = 0.4
DIFFUSE = 0.78
# A slight random change of value per facet, so flat areas still read faceted.
FACET_JITTER = 0.035
# The outline around each sprite's silhouette, in screen pixels, and its color.
OUTLINE = 0.9
INK = (22, 18, 22, 255)

# A rim light from behind the far side (0 = off): facets turned away from the
# camera's side catch a thin bright edge, so a figure lifts off the ground.
RIM = 0.0
RIM_LIGHT = np.array([0.6, -0.7, 0.35])
RIM_LIGHT = RIM_LIGHT / np.linalg.norm(RIM_LIGHT)

# Style frames (the style-frames skill): KF_MESH='{"AMBIENT": 0.32, "OUTLINE": 1.4}'
# overrides any of the numbers above for one render, without editing this file.
import json as _json  # noqa: E402
import os as _os  # noqa: E402
for _k, _v in _json.loads(_os.environ.get("KF_MESH", "{}")).items():
    globals()[_k] = tuple(_v) if isinstance(_v, list) else _v

# Facing name -> how far the model turns (degrees): its front, built toward
# +y, ends up pointing that way.
YAW = {"S": 0, "SE": 45, "E": 90, "NE": 135, "N": 180}


def rgb(hex_or_tuple, a=255):
    if isinstance(hex_or_tuple, str):
        h = hex_or_tuple.lstrip("#")
        return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)
    return tuple(hex_or_tuple[:3]) + (a,)


class Mesh:
    """Triangles (N, 3, 3), a color per triangle (N, 4) and flags: `glow`
    triangles skip the shading (eyes, gems, embers), `hold` triangles only
    hide what is behind them (the base body under an armor piece)."""

    def __init__(self, tris=None, cols=None, glow=None, hold=None):
        self.tris = np.zeros((0, 3, 3)) if tris is None else np.asarray(tris, dtype=float).reshape(-1, 3, 3)
        n = len(self.tris)
        self.cols = np.zeros((0, 4)) if cols is None else np.asarray(cols, dtype=float).reshape(-1, 4)
        self.glow = np.zeros(n, bool) if glow is None else np.asarray(glow, bool)
        self.hold = np.zeros(n, bool) if hold is None else np.asarray(hold, bool)

    @staticmethod
    def of(tris, color, glow=False):
        tris = np.asarray(tris, dtype=float).reshape(-1, 3, 3)
        n = len(tris)
        return Mesh(tris, np.tile(np.array(rgb(color), float), (n, 1)), np.full(n, glow), np.zeros(n, bool))

    def __add__(self, other):
        if other is None:
            return self
        return Mesh(np.concatenate([self.tris, other.tris]), np.concatenate([self.cols, other.cols]),
                    np.concatenate([self.glow, other.glow]), np.concatenate([self.hold, other.hold]))

    __radd__ = lambda self, other: self if other in (0, None) else other + self

    def copy(self):
        return Mesh(self.tris.copy(), self.cols.copy(), self.glow.copy(), self.hold.copy())

    # --- Transforms (each returns a new mesh) ---

    def apply(self, fn):
        m = self.copy()
        m.tris = fn(m.tris.reshape(-1, 3)).reshape(-1, 3, 3)
        return m

    def move(self, dx=0.0, dy=0.0, dz=0.0):
        return self.apply(lambda p: p + np.array([dx, dy, dz]))

    def scale(self, sx=1.0, sy=None, sz=None, about=(0, 0, 0)):
        sy = sx if sy is None else sy
        sz = sx if sz is None else sz
        a = np.array(about, float)
        m = self.apply(lambda p: (p - a) * np.array([sx, sy, sz]) + a)
        if sx * sy * sz < 0:
            m.tris = m.tris[:, ::-1]
        return m

    def rot(self, axis, deg, about=(0, 0, 0)):
        """Turns the mesh `deg` degrees about the x, y or z axis through `about`."""
        c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
        r = {"x": [[1, 0, 0], [0, c, -s], [0, s, c]],
             "y": [[c, 0, s], [0, 1, 0], [-s, 0, c]],
             "z": [[c, -s, 0], [s, c, 0], [0, 0, 1]]}[axis]
        r = np.array(r)
        a = np.array(about, float)
        return self.apply(lambda p: (p - a) @ r.T + a)

    def jitter(self, amount, seed=0):
        """Nudges every vertex by up to `amount`, the same way wherever it is
        shared, for a hand-cut, uneven look (hair, fur, rock, bark)."""
        def fn(p):
            key = np.round(p * 8).astype(np.int64)
            h = (key[:, 0] * 73856093) ^ (key[:, 1] * 19349663) ^ (key[:, 2] * 83492791) ^ (seed * 2654435761)
            out = p.copy()
            for k in range(3):
                h = (h * 1103515245 + 12345) & 0x7FFFFFFF
                out[:, k] += ((h % 10007) / 10007.0 - 0.5) * 2 * amount
            return out
        return self.apply(fn)

    def holdout(self):
        m = self.copy()
        m.hold[:] = True
        return m

    def recolor(self, color):
        m = self.copy()
        m.cols[:] = rgb(color)
        return m


# --- Primitives ---

def ring(cx, cy, z, rx, ry, n, phase=0.0):
    """An n-gon around (cx, cy) at height z, radii rx, ry, starting at the
    front (+y) and going counterclockwise seen from above."""
    pts = []
    for k in range(n):
        a = math.pi / 2 + 2 * math.pi * (k + phase) / n
        pts.append((cx + rx * math.cos(a), cy + ry * math.sin(a), z))
    return pts


def loft(rings, color, cap_bottom=True, cap_top=True, glow=False):
    """Side faces between consecutive rings (same vertex count), and caps.
    A ring can be a single point (a tip)."""
    tris = []
    for a, b in zip(rings, rings[1:]):
        na, nb = len(a), len(b)
        n = max(na, nb)
        for k in range(n):
            a0, a1 = a[k % na], a[(k + 1) % na]
            b0, b1 = b[k % nb], b[(k + 1) % nb]
            if na > 1:
                tris.append((a0, a1, b1 if nb > 1 else b0))
            if nb > 1:
                tris.append((a0 if na > 1 else a0, b1, b0))
    for r, top in ((rings[0], False), (rings[-1], True)):
        if len(r) < 3 or (top and not cap_top) or (not top and not cap_bottom):
            continue
        c = tuple(np.mean(np.array(r), axis=0))
        for k in range(len(r)):
            p, q = r[k], r[(k + 1) % len(r)]
            tris.append((c, p, q) if top else (c, q, p))
    return Mesh.of(tris, color, glow)


def column(sections, n, color, phase=0.0, **kw):
    """A vertical loft: sections are (z, rx, ry) or (z, rx, ry, cx, cy)."""
    rings = []
    for s in sections:
        z, rx, ry = s[0], s[1], s[2]
        cx, cy = (s[3], s[4]) if len(s) > 3 else (0.0, 0.0)
        rings.append([(cx, cy, z)] if rx == 0 and ry == 0 else ring(cx, cy, z, rx, ry, n, phase))
    return loft(rings, color, **kw)


def tube(points, radii, n, color, phase=0.0, squash=1.0, **kw):
    """A loft along a path of 3D points with a radius at each one (an arm, a
    horn, a shaft). `squash` flattens the cross section."""
    pts = [np.array(p, float) for p in points]
    rings = []
    for i, p in enumerate(pts):
        d = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
        d /= np.linalg.norm(d)
        ref = np.array([0, 0, 1.0]) if abs(d[2]) < 0.9 else np.array([0, 1.0, 0])
        u = np.cross(d, ref)
        u /= np.linalg.norm(u)
        v = np.cross(d, u)
        r = radii[i]
        if r == 0:
            rings.append([tuple(p)])
            continue
        ring_pts = []
        for k in range(n):
            a = 2 * math.pi * (k + phase) / n
            ring_pts.append(tuple(p + u * r * math.cos(a) + v * r * squash * math.sin(a)))
        rings.append(ring_pts)
    return loft(rings, color, **kw)


def box(center, size, color, top_scale=(1.0, 1.0), glow=False):
    """A box (sx, sy, sz) around `center`; its top face scaled by top_scale."""
    cx, cy, cz = center
    sx, sy, sz = size[0] / 2, size[1] / 2, size[2] / 2
    tx, ty = sx * top_scale[0], sy * top_scale[1]
    bottom = [(cx - sx, cy - sy, cz - sz), (cx + sx, cy - sy, cz - sz), (cx + sx, cy + sy, cz - sz),
              (cx - sx, cy + sy, cz - sz)]
    top = [(cx - tx, cy - ty, cz + sz), (cx + tx, cy - ty, cz + sz), (cx + tx, cy + ty, cz + sz),
           (cx - tx, cy + ty, cz + sz)]
    tris = []
    for k in range(4):
        a, b = bottom[k], bottom[(k + 1) % 4]
        c, d = top[(k + 1) % 4], top[k]
        tris += [(a, b, c), (a, c, d)]
    tris += [(bottom[0], bottom[2], bottom[1]), (bottom[0], bottom[3], bottom[2])]
    tris += [(top[0], top[1], top[2]), (top[0], top[2], top[3])]
    return Mesh.of(tris, color, glow)


def sphere(center, radii, n, rows, color, glow=False, phase=0.0):
    """A low-poly ellipsoid: `rows` bands of `n`-gons."""
    cx, cy, cz = center
    rx, ry, rz = radii if isinstance(radii, (tuple, list)) else (radii, radii, radii)
    rings = [[(cx, cy, cz - rz)]]
    for i in range(1, rows):
        t = math.pi * i / rows
        rings.append(ring(cx, cy, cz - rz * math.cos(t), rx * math.sin(t), ry * math.sin(t), n,
                          phase + (0.5 if i % 2 else 0.0)))
    rings.append([(cx, cy, cz + rz)])
    return loft(rings, color, glow=glow)


def cone(base, tip, r, n, color, phase=0.0, squash=1.0):
    return tube([base, tip], [r, 0], n, color, phase=phase, squash=squash)


def slab(outline, thick, color, axis="y", inset=0.0, glow=False, center=(0, 0, 0)):
    """A flat shape extruded `thick` deep: `outline` is a 2D polygon (u, v)
    in the plane across `axis` (for axis y: u = x, v = z). With `inset`, the
    faces shrink toward the middle so the edge is a ridge (a blade's bevel).
    Faces are fans from the centroid, so outlines should be star-shaped."""
    pts = np.array(outline, float)
    c = pts.mean(axis=0)

    def place(uv, w):
        u, v = uv
        if axis == "y":
            p = (u, w, v)
        elif axis == "x":
            p = (w, u, v)
        else:
            p = (u, v, w)
        return tuple(np.array(p) + np.array(center, float))

    front = [c + (p - c) * (1 - inset) for p in pts]
    tris = []
    n = len(pts)
    rings = [(front, thick / 2), (list(pts), 0.0), (front, -thick / 2)] if inset else \
        [(list(pts), thick / 2), (list(pts), -thick / 2)]
    layers = [[place(p, w) for p in r] for r, w in rings]
    for a, b in zip(layers, layers[1:]):
        for k in range(n):
            tris += [(a[k], a[(k + 1) % n], b[(k + 1) % n]), (a[k], b[(k + 1) % n], b[k])]
    for layer, sign in ((layers[0], 1), (layers[-1], -1)):
        cc = tuple(np.mean(np.array(layer), axis=0))
        for k in range(n):
            p, q = layer[k], layer[(k + 1) % n]
            tris.append((cc, p, q) if sign > 0 else (cc, q, p))
    return Mesh.of(tris, color, glow)


# --- Rendering ---

def _shade(mesh):
    """One RGBA per triangle: lambert from LIGHT, glow triangles unlit."""
    t = mesh.tris
    n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
    norm = np.linalg.norm(n, axis=1, keepdims=True)
    norm[norm == 0] = 1
    n = n / norm
    # Face the camera (open surfaces like capes show either side).
    view = np.array([0.0, 1.0, DEPTH])
    flip = (n @ view) < 0
    n[flip] *= -1
    lam = np.clip(n @ LIGHT, 0, 1)
    k = AMBIENT + DIFFUSE * lam
    key = np.round(n * 50).astype(np.int64)
    h = ((key[:, 0] * 92821) ^ (key[:, 1] * 68917) ^ (key[:, 2] * 31337)) % 1000
    k = k * (1 + FACET_JITTER * (h / 500.0 - 1))
    if RIM > 0:
        k = k + RIM * np.clip(n @ RIM_LIGHT, 0, 1) ** 2
    k = np.where(mesh.glow, 1.0, k)
    cols = mesh.cols.copy()
    rgb_ = cols[:, :3] * k[:, None]
    # Shadows lean cool and darker, highlights warm (a painter's light).
    cool = np.clip(1 - k, 0, 1)[:, None] * np.array([-6, -2, 10])
    rgb_ = np.where(mesh.glow[:, None], cols[:, :3], rgb_ + cool)
    cols[:, :3] = np.clip(rgb_, 0, 255)
    return cols


def _rasterize(mesh, size, anchor, yaw, flat):
    """The z-buffer: the turned mesh, the (supersampled) canvas size and, per
    pixel, the index of the triangle seen there (-1 for none)."""
    k = RES * SS
    w, h = round(size[0] * k), round(size[1] * k)
    m = mesh.rot("z", -yaw) if yaw else mesh
    t = m.tris
    tilt = 0.0 if flat else DEPTH
    sx = (t[:, :, 0] + anchor[0]) * k
    sy = (t[:, :, 1] * tilt - t[:, :, 2] + anchor[1]) * k
    depth = t[:, :, 1] + t[:, :, 2] * tilt if not flat else t[:, :, 1]
    zbuf = np.full((h, w), -1e9)
    ids = np.full((h, w), -1, np.int64)
    for i in range(len(t)):
        x0, x1 = int(max(0, np.floor(sx[i].min()))), int(min(w - 1, np.ceil(sx[i].max())))
        y0, y1 = int(max(0, np.floor(sy[i].min()))), int(min(h - 1, np.ceil(sy[i].max())))
        if x1 < x0 or y1 < y0:
            continue
        ax, ay, bx, by, cx, cy = sx[i, 0], sy[i, 0], sx[i, 1], sy[i, 1], sx[i, 2], sy[i, 2]
        area = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax)
        if abs(area) < 1e-9:
            continue
        px, py = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
        w0 = ((bx - px) * (cy - py) - (by - py) * (cx - px)) / area
        w1 = ((cx - px) * (ay - py) - (cy - py) * (ax - px)) / area
        w2 = 1 - w0 - w1
        inside = (w0 >= -1e-6) & (w1 >= -1e-6) & (w2 >= -1e-6)
        if not inside.any():
            continue
        z = w0 * depth[i, 0] + w1 * depth[i, 1] + w2 * depth[i, 2]
        sub = zbuf[y0:y1 + 1, x0:x1 + 1]
        win = inside & (z > sub)
        sub[win] = z[win]
        ids[y0:y1 + 1, x0:x1 + 1][win] = i
    hold = np.zeros(len(t) + 1, bool)
    hold[:-1] = m.hold
    shown = (ids >= 0) & ~hold[ids]
    return m, (w, h), ids, shown


def _image(cols, ids, mask, w, h):
    img = np.zeros((h, w, 4), np.uint8)
    img[mask] = cols[ids[mask]].astype(np.uint8)
    return Image.fromarray(img, "RGBA")


def _ink(shown, outline, ink):
    k = RES * SS
    alpha = Image.fromarray((shown * 255).astype(np.uint8), "L")
    grow = alpha.filter(ImageFilter.MaxFilter(_odd(outline * k * 2)))
    back = Image.new("RGBA", alpha.size, ink)
    back.putalpha(grow)
    return back


def _down(img, size):
    return img.resize((round(size[0] * RES), round(size[1] * RES)), Image.LANCZOS)


def render(mesh, size, anchor, yaw=0.0, outline=OUTLINE, ink=INK, flat=False):
    """Renders `mesh` turned `yaw` degrees into an RGBA image of `size`
    screen pixels (at RES file pixels each). `anchor` is where the origin
    lands, in screen pixels from the canvas's top left. With `flat`, the view
    looks straight on (no ground tilt): for arms and weapons, which the game
    turns itself."""
    m, (w, h), ids, shown = _rasterize(mesh, size, anchor, yaw, flat)
    out = _image(_shade(m), ids, shown, w, h)
    if outline:
        back = _ink(shown, outline, ink)
        back.alpha_composite(out)
        out = back
    return _down(out, size)


def render_split(mesh, size, anchor, tints, yaw=0.0, outline=OUTLINE, ink=INK, flat=False, force=False):
    """Like render, for a mesh with parts the game tints with the
    character's colors (skin, hair), each on a layer of its own. `tints` is
    [(suffix, {color: grey key})], in drawing order. Returns {suffix: image}:
    "" alone (as `render`) when no triangle has a tinted color (unless
    `force`), else "_ink" (the outline, drawn first), each tinted layer (its
    parts in the grey of their key) and "" (everything else, drawn last).
    A tinted layer also reaches a pixel into the layers drawn after it, so no
    ink shows through the seams."""
    m, (w, h), ids, shown = _rasterize(mesh, size, anchor, yaw, flat)
    cols = [tuple(int(v) for v in c[:3]) for c in m.cols]
    groups = []
    for suffix, keys in tints:
        key_of = {rgb(c)[:3]: rgb(v) for c, v in keys.items()}
        member = np.array([c in key_of for c in cols] + [False], bool)
        member[:-1] &= ~m.hold
        groups.append((suffix, keys, key_of, member))
    if not any(g[3].any() for g in groups) and not force:
        return {"": render(mesh, size, anchor, yaw, outline, ink, flat)}
    k = RES * SS
    out = {}
    later = shown.copy()  # pixels of this layer and the ones drawn after it
    for suffix, keys, key_of, member in groups:
        keyed = m.copy()
        for i in np.nonzero(member[:-1])[0]:
            keyed.cols[i] = key_of[cols[i]]
        px = shown & member[ids]
        later &= ~px
        near = np.asarray(Image.fromarray((px * 255).astype(np.uint8), "L").filter(
            ImageFilter.MaxFilter(_odd(k * 2)))) > 0
        # Bordering pixels take the plain key grey: a layer on top hides them.
        img = np.zeros((h, w, 4), np.uint8)
        img[px] = _shade(keyed)[ids[px]].astype(np.uint8)
        img[later & near] = np.array(rgb(next(iter(keys.values()))), np.uint8)
        out[suffix] = _down(Image.fromarray(img, "RGBA"), size)
    out[""] = _down(_image(_shade(m), ids, later, w, h), size)
    if outline:
        out["_ink"] = _down(_ink(shown, outline, ink), size)
    return out


def render_overlay(mesh, size, anchor, keys, yaw=0.0, flat=False):
    """Only the visible triangles whose color is one of `keys`, in the grey
    of their key ({color: grey}), for the game to draw tinted over the
    plain render (armor dye). None when none shows."""
    m, (w, h), ids, shown = _rasterize(mesh, size, anchor, yaw, flat)
    key_of = {rgb(c)[:3]: rgb(v) for c, v in keys.items()}
    cols = [tuple(int(v) for v in c[:3]) for c in m.cols]
    member = np.array([c in key_of for c in cols] + [False], bool)
    member[:-1] &= ~m.hold
    px = shown & member[ids]
    if not px.any():
        return None
    keyed = m.copy()
    for i in np.nonzero(member[:-1])[0]:
        keyed.cols[i] = key_of[cols[i]]
    return _down(_image(_shade(keyed), ids, px, w, h), size)


def _odd(v):
    v = max(3, int(round(v)))
    return v if v % 2 else v + 1


def project(p, anchor, flat=False):
    """Where a 3D point lands on the canvas, in screen pixels."""
    tilt = 0.0 if flat else DEPTH
    return (p[0] + anchor[0], p[1] * tilt - p[2] + anchor[1])
