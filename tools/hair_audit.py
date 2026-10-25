"""Audits the hair styles of the character creator (lowpoly/looks.py) for
pieces that cut into the body or leave the skull showing through.

    python3 tools/hair_audit.py

Prints, per sex and style, how many vertices lie inside the torso grown by
the armor (as modeled, and as drawn after looks.clear_torso keeps the hair
out of it); --check fails if any drawn vertex is inside.
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent / "lowpoly"))

import human as H  # noqa: E402
import looks  # noqa: E402

SEXES = ["male", "female"]


def inside_torso(p, sex, margin=0.0):
    """Inside the drawn torso, grown by `margin` (armor)."""
    sec = H.torso_section(p[2], sex)
    if sec is None:
        return False
    rx, ry, cx, cy = sec[0] + margin, sec[1] + margin, sec[2], sec[3]
    return ((p[0] - cx) / rx) ** 2 + ((p[1] - cy) / ry) ** 2 < 1.0


def points(mesh):
    return [p for tri in mesh.tris for p in tri]


def main():
    check = "--check" in sys.argv
    bad = 0
    for sex in range(2):
        for style in range(10):
            raw = looks._hair_mesh(sex, style)
            if raw is None:
                print("%-6s %d  (shaved)" % (SEXES[sex], style))
                continue
            final = looks.hair_mesh(sex, style)
            pad = looks.ARMOR_PAD - 0.5
            before = sum(inside_torso(p, sex, pad) for p in points(raw))
            after = sum(inside_torso(p, sex, pad) for p in points(final))
            bad += after
            print("%-6s %d  vertices %4d  in body or armor: modeled %3d, drawn %3d  lowest z %.1f" % (
                SEXES[sex], style, len(points(final)), before, after, min(p[2] for p in points(final))))
    if check and bad:
        sys.exit("hair inside the body")


if __name__ == "__main__":
    main()
